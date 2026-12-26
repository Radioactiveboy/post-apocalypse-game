class_name LimpBody
extends SkeletonModifier3D
## Somebody going limp: a captured fall that turns, as they land, into a body
## with nobody holding it up. It drops onto whatever's there, slumps against
## a wall or over a step instead of going through it, and then lies still.
##
## The joints are points joined by sticks (a Verlet rope, in effect) with the
## level's collision under them. At first they're pulled along by the clip;
## drop() says when that lets go. It's light enough for the web, where a
## ragdoll of rigid bodies for everybody who falls over isn't.

## Points, in this order, and how thick the body is there (m).
const POINTS: Array[String] = ["pelvis", "neck_01", "head", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r",
	"thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"]
const THICK: Array[float] = [0.1, 0.085, 0.095, 0.08, 0.08, 0.05, 0.05, 0.04, 0.04, 0.095, 0.095, 0.062, 0.062, 0.055, 0.055]
## How much of a shove each of them takes.
const SHOVED: Array[float] = [0.9, 1.0, 1.0, 1.0, 1.0, 0.9, 0.9, 0.8, 0.8, 0.85, 0.85, 0.7, 0.7, 0.6, 0.6]
const PELVIS := 0
const NECK := 1
const HEAD := 2
## What's joined to what, and how firmly.
const STICKS: Array[Array] = [
	[0, 9, 1.0], [0, 10, 1.0], [9, 10, 1.0], [1, 3, 1.0], [1, 4, 1.0], [3, 4, 1.0], [0, 1, 1.0], [1, 2, 1.0],
	[3, 5, 1.0], [4, 6, 1.0], [5, 7, 1.0], [6, 8, 1.0], [9, 11, 1.0], [10, 12, 1.0], [11, 13, 1.0], [12, 14, 1.0],
	[3, 9, 0.5], [4, 10, 0.5], [3, 10, 0.45], [4, 9, 0.45],
]
## Never closer together than this share of how far apart they are at rest:
## knees and elbows don't fold flat, nor chins into chests.
const APART: Array[Array] = [[9, 13, 0.42], [10, 14, 0.42], [3, 7, 0.4], [4, 8, 0.4], [2, 3, 0.75], [2, 4, 0.75], [2, 0, 0.88], [11, 12, 0.5], [11, 1, 0.62], [12, 1, 0.62], [7, 0, 0.35], [8, 0, 0.35]]
const ROUNDS := 5
const GRAVITY := 9.8
## Speed kept from one tick to the next, and along the floor.
const DRAG := 0.985
const GRIP := 0.55
const FASTEST := 7.0
## The head bone's joint is at the top of the neck: the point's this far up it (m).
const HEAD_UP := 0.1
## It's come to rest once nothing's going faster than this (m/s) for so long
## (s), or when it's had this long.
const STILL := 0.06
const STILL_FOR := 0.35
const LONGEST := 4.5

var collision_mask := 1
## People aren't furniture.
var exclude: Array[RID] = []

var _index := PackedInt32Array()
var _spine := PackedInt32Array()
var _clip := PackedVector3Array()  # Where the clip has them, in the world.
var _now := PackedVector3Array()
var _was := PackedVector3Array()
var _rest := PackedFloat32Array()
var _rest_apart := PackedFloat32Array()
var _time := 0.0
var _loosens := 0.0
var _loose := 0.0
var _still := 0.0
var _asleep := false
var _amount := 0.0
var _release := 0.0
var _started := false
var _shove := Vector3.ZERO
var _shape := SphereShape3D.new()
## Lying as it did in a save: the points in the skeleton's own space.
var _kept := PackedVector3Array()
## Bone -> how it was last shown, in the skeleton's space. Between frames the
## skeleton only knows how the clip has it.
var _shown := {}


func setup(skeleton: Skeleton3D) -> bool:
	active = false
	for point in POINTS:
		_index.append(skeleton.find_bone(point))
	for bone: String in ["spine_01", "spine_02", "spine_03"]:
		_spine.append(skeleton.find_bone(bone))
	return not (-1 in _index or -1 in _spine)


## Goes with the clip that's playing until `loosens` seconds from now, and
## has let go of it altogether by `loose`. As it does, `shove` (m/s) throws the
## chest that way, and the rest of them after it.
func drop(loosens: float, loose: float, shove := Vector3.ZERO) -> void:
	_shove = shove
	_time = 0.0
	_loosens = loosens
	_loose = maxf(loose, loosens + 0.01)
	_still = 0.0
	_asleep = false
	_started = false
	_amount = 1.0
	_release = 0.0
	_kept.clear()
	active = true


## Eases back to whatever clip is playing over `seconds` (getting up).
func release(seconds: float) -> void:
	if not active:
		return
	_asleep = true
	_release = 1.0 / maxf(seconds, 0.01)


func stop() -> void:
	active = false
	_started = false
	_kept.clear()
	_shown.clear()


## How `bone` of a skeleton is really lying, in its own space: as the body on
## the floor has it, or whatever clip is playing.
static func pose_of(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var limp := skeleton.get_node_or_null("LimpBody") as LimpBody
	return limp._shown[bone] if limp and limp.active and limp._shown.has(bone) else skeleton.get_bone_global_pose(bone)


func is_still() -> bool:
	return _asleep


## Where a point is in the world, or Vector3.INF before it's started.
func where(point: int) -> Vector3:
	return _now[point] if active and _started else Vector3.INF


## True lying more on the back than on the front.
func on_back() -> bool:
	if not active or not _started:
		return true
	return _front(_now, 3, 4).y > 0.0


## How it lies, to save: empty if it isn't. Still falling, it's how it's going
## to lie.
func save_state() -> PackedVector3Array:
	if not active or not _started or not _kept.is_empty():
		return _kept
	var was := [_now.duplicate(), _was.duplicate(), _time, _still, _asleep, _shove]
	_time = maxf(_time, _loose)
	while not _asleep:
		_step(1.0 / 60.0)
	var into := get_skeleton().global_transform.affine_inverse()
	var points := PackedVector3Array()
	for point in _now:
		points.append(into * point)
	_now = was[0]
	_was = was[1]
	_time = was[2]
	_still = was[3]
	_asleep = was[4]
	_shove = was[5]
	return points


func load_state(points: PackedVector3Array) -> void:
	if points.size() != POINTS.size():
		return
	_kept = points
	_started = false
	_asleep = true
	_amount = 1.0
	_release = 0.0
	active = true


func _begin() -> void:
	var skeleton := get_skeleton()
	_now = _clip.duplicate()
	_started = true
	if not _kept.is_empty():
		for i in _now.size():
			_now[i] = skeleton.global_transform * _kept[i]
	_was = _now.duplicate()
	var size := skeleton.global_basis.get_scale().y
	var at_rest := PackedVector3Array()
	for i in _index.size():
		var pose := skeleton.get_bone_global_rest(_index[i])
		at_rest.append(pose.origin + (Vector3.UP * HEAD_UP if i == HEAD else Vector3.ZERO))
	_rest.clear()
	_rest_apart.clear()
	for stick in STICKS:
		_rest.append(at_rest[stick[0]].distance_to(at_rest[stick[1]]) * size)
	for pair in APART:
		_rest_apart.append(at_rest[pair[0]].distance_to(at_rest[pair[1]]) * size * float(pair[2]))


func _physics_process(delta: float) -> void:
	if not active or _asleep or _clip.is_empty():
		return
	if not _started:
		_begin()
	_step(delta)


func _step(delta: float) -> void:
	_time += delta
	var held := 1.0 - smoothstep(_loosens, _loose, _time)
	# Loosely held it follows the clip's shape late and heavily, not at all by the end.
	var follow := 0.75 * held * held
	var fastest := 0.0
	if _shove != Vector3.ZERO and _time >= _loosens:
		for i in _now.size():
			_was[i] -= _shove * SHOVED[i] * delta
		_shove = Vector3.ZERO
	for i in _now.size():
		var step := ((_now[i] - _was[i]) * DRAG).limit_length(FASTEST * delta)
		_was[i] = _now[i]
		_now[i] = (_now[i] + step + Vector3.DOWN * GRAVITY * delta * delta * (1.0 - held)).lerp(_clip[i], follow)
	for n in ROUNDS:
		_join()
		if n == ROUNDS - 1 or n == 1:
			for i in _now.size():
				_keep_out(i)
	for i in _now.size():
		fastest = maxf(fastest, _now[i].distance_to(_was[i]) / delta)
	_still = _still + delta if fastest < STILL and _time > _loose else 0.0
	if _still > STILL_FOR or _time > _loose + LONGEST:
		_asleep = true
		_was = _now.duplicate()


func _join() -> void:
	for i in STICKS.size():
		var a: int = STICKS[i][0]
		var b: int = STICKS[i][1]
		var between := _now[b] - _now[a]
		var length := between.length()
		if length > 0.0001:
			var shift := between * ((length - _rest[i]) / length * 0.5 * float(STICKS[i][2]))
			_now[a] += shift
			_now[b] -= shift
	for i in APART.size():
		var a: int = APART[i][0]
		var b: int = APART[i][1]
		var between := _now[b] - _now[a]
		var length := between.length()
		if length < _rest_apart[i] and length > 0.0001:
			var shift := between * ((length - _rest_apart[i]) / length * 0.5)
			_now[a] += shift
			_now[b] -= shift
	# Knees only bend the one way.
	var front := _front(_now, 9, 10)
	for i in 2:
		var hip := _now[9 + i]
		var ankle := _now[13 + i]
		var line := (ankle - hip).normalized()
		var ahead := front - line * front.dot(line)
		if ahead.length_squared() < 0.04:
			continue
		ahead = ahead.normalized()
		var off := (_now[11 + i] - hip).dot(ahead)
		if off < 0.0:
			_now[11 + i] -= ahead * off * 0.7
			_now[13 + i] += ahead * off * 0.3


## Which way the body's front faces between a left and a right point.
func _front(points: PackedVector3Array, left: int, right: int) -> Vector3:
	return (points[NECK] - points[PELVIS]).cross(points[left] - points[right]).normalized() * -1.0


## Out of the floor, and out of anything else that's in the way.
func _keep_out(i: int) -> void:
	var space := get_world_3d().direct_space_state
	var size := get_skeleton().global_basis.get_scale().y
	_shape.radius = THICK[i] * size
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _shape
	params.transform = Transform3D(Basis.IDENTITY, _now[i])
	params.collision_mask = collision_mask
	params.exclude = exclude
	var hit := space.get_rest_info(params)
	if hit.is_empty():
		return
	var normal: Vector3 = hit["normal"]
	var deep: float = _shape.radius - (_now[i] - (hit["point"] as Vector3)).dot(normal)
	if deep <= 0.0:
		return
	_now[i] += normal * minf(deep, 0.12)
	# It drags along what it lies on, and doesn't bounce.
	var step := _now[i] - _was[i]
	var along := step - normal * step.dot(normal)
	_was[i] = _now[i] - along * GRIP


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	var to_world := skeleton.global_transform
	_clip.resize(POINTS.size())
	for i in _index.size():
		var pose := skeleton.get_bone_global_pose(_index[i])
		_clip[i] = to_world * (pose.origin + (pose.basis.y.normalized() * HEAD_UP if i == HEAD else Vector3.ZERO))
	if not _started:
		if _kept.is_empty():
			return
		_begin()
	if _release > 0.0:
		_amount -= _release * delta
		if _amount <= 0.0:
			stop()
			return
	var part := Engine.get_physics_interpolation_fraction() if not _asleep else 1.0
	var weight := smoothstep(0.0, 1.0, _amount)
	var into := to_world.affine_inverse()
	var from := PackedVector3Array()
	var to := PackedVector3Array()
	for i in _now.size():
		from.append(into * _clip[i])
		to.append(into * _clip[i].lerp(_was[i].lerp(_now[i], part), weight))
	_pose(skeleton, from, to)
	for bone in _index + _spine:
		_shown[bone] = skeleton.get_bone_global_pose(bone)


## Moves the bones from where the clip has the points to where they are.
func _pose(skeleton: Skeleton3D, from: PackedVector3Array, to: PackedVector3Array) -> void:
	var was := {}
	for bone in _index + _spine:
		was[bone] = skeleton.get_bone_global_pose(bone).basis
	var hips := _frame(to, 9, 10) * _frame(from, 9, 10).inverse()
	var chest := _frame(to, 3, 4) * _frame(from, 3, 4).inverse()
	_turn_bone(skeleton, _index[PELVIS], hips * (was[_index[PELVIS]] as Basis), to[PELVIS])
	for i in 3:
		var turn := Basis(hips.get_rotation_quaternion().slerp(chest.get_rotation_quaternion(), (i + 1) / 3.0))
		_turn_bone(skeleton, _spine[i], turn * (was[_spine[i]] as Basis))
	var nod := _aim(chest, from[HEAD] - from[NECK], to[HEAD] - to[NECK])
	_turn_bone(skeleton, _index[NECK], Basis(chest.get_rotation_quaternion().slerp(nod.get_rotation_quaternion(), 0.6)) * (was[_index[NECK]] as Basis))
	_turn_bone(skeleton, _index[HEAD], nod * (was[_index[HEAD]] as Basis))
	for i in 2:
		for limb: Array in [[3, 5, 7, chest], [9, 11, 13, hips]]:
			var a: int = limb[0] + i
			var b: int = limb[1] + i
			var c: int = limb[2] + i
			var upper := _aim(limb[3], from[b] - from[a], to[b] - to[a])
			_turn_bone(skeleton, _index[a], upper * (was[_index[a]] as Basis))
			_turn_bone(skeleton, _index[b], _aim(upper, from[c] - from[b], to[c] - to[b]) * (was[_index[b]] as Basis))


static func _turn_bone(skeleton: Skeleton3D, bone: int, basis: Basis, origin := Vector3.INF) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = basis
	if origin != Vector3.INF:
		pose.origin = origin
	skeleton.set_bone_global_pose(bone, pose)


## `turn`, and then as little more as takes `from` the way of `to`.
static func _aim(turn: Basis, from: Vector3, to: Vector3) -> Basis:
	var there := (turn * from).normalized()
	var goal := to.normalized()
	if there.length_squared() < 0.5 or goal.length_squared() < 0.5 or there.dot(goal) < -0.9999:
		return turn
	return Basis(Quaternion(there, goal)) * turn


static func _frame(points: PackedVector3Array, left: int, right: int) -> Basis:
	var up := (points[NECK] - points[PELVIS]).normalized()
	var across := points[left] - points[right]
	across = (across - up * across.dot(up)).normalized()
	return Basis(across, up, across.cross(up)).orthonormalized()

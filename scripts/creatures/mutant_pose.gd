class_name MutantPose
extends SkeletonModifier3D
## How the mutants (MutantLook) hold themselves, over whatever clip they're
## playing: folded at the waist with their arms hanging to the floor, heads
## that loll and snap round, and, `crawl`ing, down on hands and feet with their
## knees over their backs, each one stepping where it has to. Goes last of the
## skeleton's modifiers.
##
## On all fours every hand and foot stays where it was put until the body's
## left it behind, so they scuttle as fast as they're moving, and stepped says
## where each comes down (for the sound of it).

signal stepped(at: Vector3, hand: bool)

const SPINE: Array[String] = ["spine_01", "spine_02", "spine_03"]
const LIMBS: Array = [["upperarm_l", "lowerarm_l", "hand_l"], ["upperarm_r", "lowerarm_r", "hand_r"], ["thigh_l", "calf_l", "foot_l"], ["thigh_r", "calf_r", "foot_r"]]
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky", "thumb"]
## Which two of LIMBS go at once.
const PAIR: Array[int] = [3, 2, 1, 0]
const DROP := 3.6

## 1 goes down on all fours, 0 stands up.
var crawl := 0.0
## On all fours it's on its back: chest to the ceiling, head hanging.
var flipped := false
## How far folded over, standing.
var hunch := 0.7
## How much it jerks.
var nerves := 1.0
## Mouth, 0 to 1.
var mouth := 0.0
## Screaming with it: bent over backwards and shaking, 0 to 1.
var agony := 0.0
## Let go of altogether, for a body the clips have to themselves (1 is none of this).
var limp := 0.0

var _model: CharacterModel
var _kind := ""
var _number := 0
var _low := 0.0
var _agony := 0.0
var _limp := 0.0
var _mouth := 0.0
var _time := 0.0
var _bones: Dictionary[String, int] = {}
var _rest: Array[Transform3D] = []
var _parent := PackedInt32Array()
var _global: Array[Transform3D] = []
var _long := PackedFloat32Array()
var _hands: Array[int] = []  # finger bones
var _spare: Array[int] = []  # the other arms' (x_)
var _planted: Array[Vector3] = []
var _from: Array[Vector3] = []
var _step := PackedFloat32Array([-1.0, -1.0, -1.0, -1.0])
var _was := Vector3.INF
var _going := Vector3.ZERO
var _snap := Vector3.ZERO
var _snap_to := Vector3.ZERO
var _snap_in := 1.0
var _jerk := 0.0
var _jerk_bone := 0
var _jerk_way := Vector3.RIGHT
var _jerk_in := 1.0
var _rng := RandomNumberGenerator.new()
var _seen := 0


func setup(model: CharacterModel, kind: String, number: int) -> void:
	_model = model
	_kind = kind
	_number = number
	_rng.seed = 880 + number
	_time = number * 3.7
	hunch = {"reacher": 0.95, "crawler": 0.8, "bloat": 0.4}[kind]
	var skeleton := get_skeleton()
	for bone in skeleton.get_bone_count():
		var called := skeleton.get_bone_name(bone)
		_bones[called] = bone
		_rest.append(skeleton.get_bone_rest(bone))
		_parent.append(skeleton.get_bone_parent(bone))
		_global.append(Transform3D.IDENTITY)
		if called.begins_with("x_"):
			_spare.append(bone)
		elif called.get_slice("_", 0) in FINGERS:
			_hands.append(bone)
	for limb: Array in LIMBS:
		_long.append(_rest[_bones[limb[1]]].origin.length())
		_long.append(_rest[_bones[limb[2]]].origin.length())
		_planted.append(Vector3.INF)
		_from.append(Vector3.ZERO)
	_low = crawl


## Straight down (or up), with no going there.
func snap_crawl(to: float) -> void:
	crawl = to
	_low = to


func _process_modification_with_delta(delta: float) -> void:
	if _model == null:
		return
	delta = minf(delta, 0.1)
	_time += delta
	_low = move_toward(_low, crawl, DROP * delta)
	_agony = move_toward(_agony, agony, delta * 3.0)
	_limp = move_toward(_limp, limp, delta * 2.5)
	_mouth = lerpf(_mouth, maxf(mouth, agony), 1.0 - exp(-14.0 * delta))
	var skeleton := get_skeleton()
	_seen += 1
	if _seen % 2 == _number % 2:
		MutantLook.howl(skeleton, clampf(_mouth + 0.05 * sin(_time * 2.1) + 0.3 * absf(_jerk), 0.0, 1.0))
	_twitch(delta)
	_walk_speed(skeleton, delta)
	var standing := (1.0 - _low) * (1.0 - _limp)
	if standing > 0.001:
		_fold(skeleton, standing)
	if _low > 0.001:
		_on_all_fours(skeleton, delta, smoothstep(0.0, 1.0, _low) * (1.0 - _limp))
	else:
		_planted[0] = Vector3.INF
	_paw(skeleton)


## Their heads go round in jerks, and now and then something else goes.
func _twitch(delta: float) -> void:
	_snap_in -= delta
	if _snap_in <= 0.0:
		_snap_in = _rng.randf_range(0.05, 0.12) if _rng.randf() < 0.45 else _rng.randf_range(0.5, 2.6) / maxf(nerves, 0.2)
		_snap_to = Vector3(_rng.randf_range(-0.25, 0.3), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.85, 0.85)) * (0.5 + 0.5 * nerves)
	_snap = _snap.lerp(_snap_to, 1.0 - exp(-38.0 * delta))
	_jerk_in -= delta
	if _jerk_in <= 0.0:
		_jerk_in = _rng.randf_range(0.7, 4.0) / maxf(nerves, 0.2)
		_jerk = _rng.randf_range(0.5, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
		_jerk_bone = _bones[["upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "spine_02", "spine_03"][_rng.randi() % 6]]
		_jerk_way = Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()).normalized()
	_jerk = lerpf(_jerk, 0.0, 1.0 - exp(-9.0 * delta))


func _walk_speed(skeleton: Skeleton3D, delta: float) -> void:
	var here := skeleton.global_position
	if _was != Vector3.INF and delta > 0.0:
		_going = _going.lerp((here - _was) / delta, 1.0 - exp(-12.0 * delta))
	if _was != Vector3.INF and here.distance_to(_was) > 1.5:
		_going = Vector3.ZERO
		_planted[0] = Vector3.INF
	_was = here


## Turns a bone about one of the skeleton's own axes, carrying what hangs off it.
func _turn(skeleton: Skeleton3D, bone: int, by: Basis) -> void:
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = by * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


func _shake(rate: float, k: float) -> float:
	return sin(_time * rate + k * 2.4) * 0.6 + sin(_time * rate * 1.73 + k * 5.1) * 0.4


func _fold(skeleton: Skeleton3D, by: float) -> void:
	var over := lerpf(hunch + 0.05 * sin(_time * 1.3), [-0.75, 0.9, -0.4][_number % 3] + 0.25 * sin(_time * 2.7), _agony) * by
	var side := (0.12 if _kind == "bloat" else 0.05) * sin(_time * 0.7 + _number) * by
	for k in 3:
		var shake := _shake(31.0, k) * 0.12 * _agony
		_turn(skeleton, _bones[SPINE[k]], Basis(Vector3.RIGHT, over * [0.34, 0.33, 0.33][k] + shake) * Basis(Vector3.BACK, side + _shake(23.0, k + 4.0) * 0.07 * _agony))
	# Hung from the shoulder, whatever way the back's going.
	for s in 2:
		var arm := _bones[LIMBS[s][0]]
		var out := -1.0 if s == 1 else 1.0
		# Some throw their arms up, and some have hold of their heads.
		var raised := _agony * ((1.9 if _number % 3 != 1 else 1.15) + 0.35 * _shake(17.0, s) - 0.5 * (s if _number % 4 == 2 else 0))
		_turn(skeleton, arm, Basis(Vector3.RIGHT, -over * 0.85 - raised) * Basis(Vector3.BACK, out * (0.05 * hunch * by + 0.35 * _agony)))
		if _agony > 0.0:
			_turn(skeleton, _bones[LIMBS[s][1]], Basis(Vector3.RIGHT, -_agony * ((1.1 if _number % 3 != 1 else 2.1) + 0.4 * _shake(13.0, s + 2.0))))
		elif _kind == "reacher":
			_turn(skeleton, _bones[LIMBS[s][1]], Basis(Vector3.RIGHT, -0.3 * by))
	_turn(skeleton, _bones["neck_01"], Basis(Vector3.RIGHT, -over * 0.35 - 0.3 * _agony + 0.15 * by))
	var snap := _snap * by * (1.0 - 0.6 * _agony)
	_turn(skeleton, _bones["head"], Basis(Vector3.BACK, snap.z + _shake(37.0, 1.0) * 0.3 * _agony) * Basis(Vector3.UP, snap.y * 0.6 + _shake(29.0, 2.0) * 0.4 * _agony) * Basis(Vector3.RIGHT, snap.x - over * 0.45 - 0.35 * _agony))
	if absf(_jerk) > 0.02:
		_turn(skeleton, _jerk_bone, Basis(_jerk_way, _jerk * 0.55 * nerves * by))
	for n in _hands.size():
		var bone := _hands[n]
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * Quaternion(Vector3.RIGHT, (-0.1 + 0.16 * sin(_time * (2.3 + n % 4) + n) + 0.5 * _agony * _shake(19.0, n)) * by))


# --- On all fours -------------------------------------------------------------------------

func _on_all_fours(skeleton: Skeleton3D, delta: float, by: float) -> void:
	var to_world := skeleton.global_transform
	var to_me := to_world.affine_inverse()
	var going := to_me.basis * _going
	var pace := going.length()
	var fast := clampf(pace / 4.0, 0.0, 1.0)
	var beat := _time * lerpf(2.0, 17.0, fast)
	var high := lerpf(0.55, 0.43, fast) + 0.018 * sin(beat * 2.0) + (0.1 if flipped else 0.0)
	# The body, belly down or belly up, going head first.
	var roll := 0.1 * sin(beat) * (0.4 + fast) + 0.12 * _snap.z
	var yaw := 0.16 * sin(beat + 0.8) * (0.25 + fast)
	var lie := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll) * Basis(Vector3.RIGHT, 1.5 if flipped else 1.42)
	if flipped:
		lie = lie * Basis(Vector3.UP, PI)
	for bone in _rest.size():
		_global[bone] = (_global[_parent[bone]] if _parent[bone] >= 0 else Transform3D.IDENTITY) * _rest[bone]
		var called := skeleton.get_bone_name(bone)
		match called:
			"pelvis":
				_global[bone] = Transform3D(lie * _global[bone].basis, Vector3(0.05 * sin(beat), high, -0.34))
			"spine_01", "spine_02", "spine_03":
				var arch := (0.16 if flipped else -0.02) + 0.05 * sin(beat * 2.0 + 1.0)
				_global[bone].basis = Basis(Vector3.BACK, 0.07 * sin(beat + 1.2)) * Basis(Vector3.RIGHT, arch * (-1.0 if flipped else 1.0)) * Basis(Vector3.UP, -yaw * 0.7) * _global[bone].basis
			"neck_01":
				_global[bone].basis = Basis(Vector3.UP, _snap.y * 0.4) * Basis(Vector3.RIGHT, 0.75 if flipped else -0.62) * _global[bone].basis
			"head":
				_global[bone].basis = Basis(Vector3.BACK, _snap.z * 1.1) * Basis(Vector3.UP, _snap.y * 0.8) * Basis(Vector3.RIGHT, (0.7 if flipped else -0.72) + _snap.x * 0.5) * _global[bone].basis
	# Where hands and feet want to be, and who has to move.
	var fresh := _planted[0] == Vector3.INF
	var period := lerpf(0.2, 0.095, fast)
	for k in 4:
		var hand := k < 2
		var shoulder := _global[_bones[LIMBS[k][0]]].origin
		var side := signf(shoulder.x)
		var home := Vector3(side * (0.44 if hand else 0.42), 0.0, shoulder.z + (0.3 if hand else 0.02))
		if flipped:
			home.z += -0.06 if hand else -0.16
		var lead := (going * period * 1.1).limit_length(0.5)
		lead.y = 0.0
		if fresh:
			_planted[k] = to_world * home
			_step[k] = -1.0
		var off := (to_world * home).distance_to(_planted[k])
		if _step[k] < 0.0 and _step[PAIR[k] ^ 1] < 0.0 and (off > lerpf(0.13, 0.3, fast) or pace < 0.1 and _rng.randf() < delta * 0.25 * nerves):
			_from[k] = _planted[k]
			_step[k] = 0.0
		var at := to_me * _planted[k]
		if _step[k] >= 0.0:
			_step[k] += delta / period
			var t := minf(_step[k], 1.0)
			at = (to_me * _from[k]).lerp(home + lead, smoothstep(0.0, 1.0, t)) + Vector3.UP * sin(t * PI) * lerpf(0.08, 0.15, fast)
			if t >= 1.0:
				_step[k] = -1.0
				at.y = 0.0
				_planted[k] = to_world * at
				stepped.emit(_planted[k], hand)
		_reach(k, at, side, hand)
	# And what hangs off those.
	for bone in _rest.size():
		var up := _parent[bone]
		if up >= 0 and not _is_set(bone):
			_global[bone] = _global[up] * _rest[bone]
	var every := by > 0.999
	for bone in _rest.size():
		var local := _global[_parent[bone]].affine_inverse() * _global[bone] if _parent[bone] >= 0 else _global[bone]
		var turn := local.basis.orthonormalized().get_rotation_quaternion()
		if every:
			skeleton.set_bone_pose(bone, Transform3D(Basis(turn), local.origin))
		else:
			skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(turn, by))
			skeleton.set_bone_pose_position(bone, skeleton.get_bone_pose_position(bone).lerp(local.origin, by))


var _set_bones: Dictionary[int, bool] = {}


func _is_set(bone: int) -> bool:
	if _set_bones.is_empty():
		for called: String in ["Root", "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle_l", "clavicle_r"]:
			_set_bones[_bones[called]] = true
		for limb: Array in LIMBS:
			for called: String in limb:
				_set_bones[_bones[called]] = true
	return _set_bones.has(bone)


## Bends limb `k` so its end is at `ground` (palm or toes on it), with the
## elbow or knee up over its back.
func _reach(k: int, ground: Vector3, side: float, hand: bool) -> void:
	var upper := _bones[LIMBS[k][0]]
	var lower := _bones[LIMBS[k][1]]
	var end := _bones[LIMBS[k][2]]
	var root := _global[upper].origin
	var at := ground + (Vector3(-side * 0.02, 0.055, -0.07) if hand else Vector3(0.0, 0.14, -0.06))
	var a := _long[k * 2]
	var b := _long[k * 2 + 1]
	var line := at - root
	var far := clampf(line.length(), absf(a - b) + 0.02, (a + b) * 0.995)
	line = line.normalized()
	var bend := Vector3(side * 0.75, 1.25, -0.25 if hand else 0.35)
	bend = (bend - line * bend.dot(line)).normalized()
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var joint := root + line * along + bend * sqrt(maxf(a * a - along * along, 0.0))
	_global[upper] = Transform3D(_aimed(_global[_parent[upper]].basis * _rest[upper].basis, joint - root), root)
	_global[lower] = Transform3D(_aimed(_global[upper].basis * _rest[lower].basis, root + line * far - joint), joint)
	var wrist := root + line * far
	if hand:
		# Spread, and turned out like a lizard's.
		var ahead := Vector3(side * 0.35, -0.12, 1.0).normalized()
		var palm := Vector3.DOWN if LIMBS[k][0] == "upperarm_l" else Vector3.UP
		palm = (palm - ahead * palm.dot(ahead)).normalized()
		_global[end] = Transform3D(Basis(palm, ahead, palm.cross(ahead)), wrist)
	else:
		_global[end] = Transform3D(_aimed(_global[lower].basis * _rest[end].basis, Vector3(side * 0.35, -0.75, 0.75)), wrist)


## `from` turned, by the shortest way, to point its length along `way`.
static func _aimed(from: Basis, way: Vector3) -> Basis:
	from = from.orthonormalized()
	return Basis(Quaternion(from.y, way.normalized())) * from


## The arms that shouldn't be there have their own ideas.
func _paw(skeleton: Skeleton3D) -> void:
	for n in _spare.size():
		var bone := _spare[n]
		var called := skeleton.get_bone_name(bone)
		var amount := 0.32 if called.contains("arm") else 0.22
		var rate := 2.2 + (n % 5) * 0.7
		var turn := Vector3(sin(_time * rate + n), sin(_time * rate * 0.7 + n * 1.7), sin(_time * rate * 1.3 + n * 2.9)) * amount * (1.0 - 0.9 * _limp)
		turn += _jerk_way * _jerk * 0.5 * (1.0 - _limp)
		skeleton.set_bone_pose_rotation(bone, _rest[bone].basis.get_rotation_quaternion() * Quaternion.from_euler(turn))

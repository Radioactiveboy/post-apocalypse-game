class_name Flinch
extends SkeletonModifier3D
## Makes a body give where it's struck, over whatever it's doing: the head
## snaps back or round from a punch in the face, the shoulders from one in the
## chest, the belly folds over a body blow, and the hips are knocked back over
## feet that stay where they are. Each part swings back like something on a
## spring, so blows on top of each other add up. CharacterModel makes one for
## every model; hit() sets it going.

const BONES: Array[String] = ["spine_01", "spine_02", "spine_03", "neck_01", "head"]
const HEAD := 0
const CHEST := 1
const BELLY := 2
const LEGS := 3
## How far each of BONES tips the way the blow goes (radians, for a force of
## 1); less than nothing is towards whoever threw it.
const TIPS: Array[Array] = [
	[0.02, 0.06, 0.12, 0.3, 0.42],
	[0.05, 0.1, 0.16, -0.16, -0.24],
	[-0.16, -0.2, -0.16, -0.04, 0.12],
	[-0.1, -0.08, -0.04, 0.0, 0.05],
]
## And how far it's turned round by one that lands off to the side.
const TURNS: Array[Array] = [
	[0.02, 0.05, 0.1, 0.28, 0.45],
	[0.08, 0.14, 0.2, -0.05, -0.1],
	[0.08, 0.08, 0.06, 0.0, 0.0],
	[0.0, 0.0, 0.0, 0.0, 0.0],
]
## Off to the side by this much (m) turns it all the way.
const WIDE := 0.09
## How far the hips go back, and down as the knees give (m).
const BACK: Array[float] = [0.035, 0.06, 0.11, 0.05]
const DOWN: Array[float] = [0.03, 0.025, 0.07, 0.12]
## The spring: how fast it swings (radians a second) and dies away. The hips are slower.
const SWING := 15.0
const SWING_HIPS := 10.0
const DAMPING := 0.55
## What a push has to be, so that it gets as far as TIPS before it comes back.
const PEAK := 1.75
const MOST := 0.8
const MOST_HIPS := 0.16

var character: Node3D

## How far each bone has been turned, as an axis times an angle, in the
## world, and how fast that's changing; the last is the hips' shift (m).
var _at := PackedVector3Array()
var _speed := PackedVector3Array()
var _bones := PackedInt32Array()
var _pelvis := -1
var _legs: Array[PackedInt32Array] = []


func setup(skeleton: Skeleton3D) -> bool:
	for bone_name in BONES:
		_bones.append(skeleton.find_bone(bone_name))
	_pelvis = skeleton.find_bone("pelvis")
	for side: String in ["l", "r"]:
		_legs.append(PackedInt32Array([skeleton.find_bone("thigh_" + side), skeleton.find_bone("calf_" + side), skeleton.find_bone("foot_" + side)]))
	_at.resize(BONES.size() + 1)
	_speed.resize(BONES.size() + 1)
	active = false
	return not (-1 in _bones or _pelvis == -1 or -1 in _legs[0] or -1 in _legs[1])


## A blow going `direction` that lands at `at` (both in the world; Vector3.INF
## for no idea where). A good punch is a `force` of 1.
func hit(direction: Vector3, at: Vector3, force: float) -> void:
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		direction = character.global_basis.z
	direction = direction.normalized()
	var place := HEAD if randf() < 0.55 else CHEST
	var aside := randf_range(-0.8, 0.8)
	if at != Vector3.INF:
		var up := (at.y - character.global_position.y) / character.global_basis.get_scale().y
		place = HEAD if up > 1.52 else (CHEST if up > 1.26 else (BELLY if up > 0.85 else LEGS))
		var middle := _where(_bones[4] if place == HEAD else _bones[1])
		aside = clampf((at - middle).dot(direction.cross(Vector3.UP)) / WIDE, -1.0, 1.0)
	var tip := Vector3.UP.cross(direction)
	for i in BONES.size():
		# Never twice quite the same.
		var share := force * randf_range(0.85, 1.15)
		_speed[i] += (tip * float(TIPS[place][i]) + Vector3.UP * float(TURNS[place][i]) * aside) * share * SWING * PEAK
	_speed[BONES.size()] += (direction * BACK[place] + Vector3.DOWN * DOWN[place]) * force * SWING_HIPS * PEAK
	active = true


func _where(bone: int) -> Vector3:
	var skeleton := get_skeleton()
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	var hips := BONES.size()
	var left := 0.0
	# Small enough steps that a slow frame doesn't fling them.
	var steps := clampi(ceili(delta * 120.0), 1, 12)
	var step := minf(delta, 0.1) / steps
	for i in hips + 1:
		var swing := SWING if i < hips else SWING_HIPS
		for n in steps:
			_speed[i] -= (_at[i] * swing * swing + _speed[i] * 2.0 * DAMPING * swing) * step
			_at[i] = (_at[i] + _speed[i] * step).limit_length(MOST if i < hips else MOST_HIPS)
		left = maxf(left, _at[i].length() + _speed[i].length() * 0.05)
	if left < 0.003:
		_at.fill(Vector3.ZERO)
		_speed.fill(Vector3.ZERO)
		active = false
		return
	var into := skeleton.global_basis.inverse()
	var feet: Array[Transform3D] = [skeleton.get_bone_global_pose(_legs[0][2]), skeleton.get_bone_global_pose(_legs[1][2])]
	var pelvis := skeleton.get_bone_global_pose(_pelvis)
	pelvis.origin += into * _at[hips]
	skeleton.set_bone_global_pose(_pelvis, pelvis)
	for i in 2:
		StrikeReach.bend(skeleton, _legs[i][0], _legs[i][1], _legs[i][2], feet[i].origin)
		var foot := skeleton.get_bone_global_pose(_legs[i][2])
		foot.basis = feet[i].basis
		skeleton.set_bone_global_pose(_legs[i][2], foot)
	for i in hips:
		var turn := into * _at[i]
		if turn.length_squared() > 0.0:
			var pose := skeleton.get_bone_global_pose(_bones[i])
			pose.basis = Basis(turn.normalized(), _at[i].length()) * pose.basis
			skeleton.set_bone_global_pose(_bones[i], pose)

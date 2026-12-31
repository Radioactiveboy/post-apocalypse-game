class_name WeaponArms
extends SkeletonModifier3D
## Carries a melee weapon over whatever the animation is doing: a bat or a
## pole over the shoulder, and in a fight up in front, in both hands if it
## takes two. The arms still ride on the captured body: the hands follow the
## shoulders and a share of the arms' own swing, and the weapon's head lags
## behind them by its weight.
##
## The player drives it: `raised`, `hold` and take(). It works like GunArms and
## has to come before the rest of the skeleton's modifiers. The swings
## themselves are whole-body clips (weapon_clips.glb) and need `hold` at 0.

## How each kind of weapon (its "hold" in Weapons.DEFS) is held: "carry" and
## "ready", each the right hand's place from between the shoulders (his left,
## up, ahead, in m), which way the weapon points, and what the left hand does:
## "on" the shaft too, "up" in front to guard, or nothing. With no "carry" the
## arm hangs as the animation has it. "view" is where it's held out to be seen
## from their own eyes (FirstPerson), in a fight or not.
const HOLDS := {
	"knife": {
		"ready": [Vector3(-0.19, -0.3, 0.3), Vector3(0.25, 0.3, 0.9), "up"],
		"view": [Vector3(-0.2, -0.13, 0.46), Vector3(0.3, 0.45, 0.85)],
		"heft": 0.3,
	},
	"club": {
		"ready": [Vector3(-0.27, -0.12, 0.24), Vector3(0.1, 0.85, 0.35), "up"],
		"view": [Vector3(-0.22, -0.13, 0.46), Vector3(0.2, 0.85, 0.4)],
		"heft": 0.7,
	},
	"heavy": {
		"carry": [Vector3(-0.17, -0.12, 0.25), Vector3(0.0, 0.255, -0.24), ""],
		"ready": [Vector3(-0.24, -0.16, 0.24), Vector3(-0.05, 0.95, -0.1), "up"],
		"view": [Vector3(-0.22, -0.13, 0.46), Vector3(0.15, 0.9, 0.3)],
		"heft": 1.0,
	},
	"bat": {
		"carry": [Vector3(-0.17, -0.12, 0.25), Vector3(0.0, 0.255, -0.24), ""],
		"ready": [Vector3(-0.17, -0.15, 0.27), Vector3(-0.3, 0.9, -0.3), "on"],
		"view": [Vector3(-0.14, -0.14, 0.45), Vector3(-0.15, 0.9, 0.25)],
		"heft": 1.0,
	},
	"pole": {
		"carry": [Vector3(-0.17, -0.12, 0.25), Vector3(0.0, 0.255, -0.24), ""],
		"ready": [Vector3(-0.1, -0.3, 0.4), Vector3(0.14, 0.2, 0.95), "on"],
		"view": [Vector3(-0.14, -0.2, 0.4), Vector3(0.14, 0.25, 0.95)],
		"heft": 1.2,
	},
}
## The free hand, guarding: from between the shoulders, and the way it points.
const GUARD_AT := Vector3(0.13, -0.17, 0.34)
const GUARD_WAY := Vector3(-0.35, 0.9, 0.3)
const RIGHT_ELBOW := Vector3(-0.55, -1.0, -0.1)
const LEFT_ELBOW := Vector3(0.55, -1.0, 0.1)
## Share of the captured arms' swing that comes through, and of the
## shoulders' turn.
const SWAY := 0.3
const FOLLOW_TURN := 0.6
## The weapon's head on its spring: stiffness, damping, and how far it's
## thrown for each metre a second its hand moves.
const SPRING := 90.0
const DAMPING := 13.0
const THROW := 5.0
const EASE := 7.0

## 1 with nothing better for the arms to do, 0 to leave them alone.
var hold := 0.0
## In a fight: the weapon comes up.
var raised := false
## Held out where their own eyes can see it.
var in_view := false

var _hold_eased := 0.0
var _ready_eased := 0.0
var _view_eased := 0.0
var _kind := {}
var _second_grip := 0.0
var _bones := {}
var _grips := {}  # side -> the grip in that hand
var _squares := {}  # side -> turns a grip so the hand's own way ahead is +X
var _rest_hands := {}  # side -> where the arm's swing centres, smoothed
var _tip := Vector3.ZERO
var _tip_speed := Vector3.ZERO
var _hand_was := Vector3.INF


func setup(skeleton: Skeleton3D) -> bool:
	for bone: String in ArmIk.BONES + (["middle_01_l", "middle_01_r"] as Array[String]):
		_bones[bone] = skeleton.find_bone(bone)
		if _bones[bone] == -1:
			return false
	for side: String in ["l", "r"]:
		var grip := Weapons.grip_in_hand(skeleton, side)
		_grips[side] = grip
		var ahead: Vector3 = grip.basis.inverse() * skeleton.get_bone_rest(_bones["middle_01_" + side]).origin
		ahead = ahead.slide(Vector3.UP).normalized()
		_squares[side] = Basis(ahead, Vector3.UP, ahead.cross(Vector3.UP)).inverse()
	return true


## Takes up a weapon (a Weapons id), or none with "".
func take(id: String) -> void:
	var def: Dictionary = Weapons.DEFS.get(id, {})
	_kind = HOLDS.get(def.get("hold", ""), {})
	_second_grip = def.get("second_grip", 0.0)
	_tip = Vector3.ZERO
	_tip_speed = Vector3.ZERO


## How much the left hand is on the weapon, for closing its fingers.
func left_on() -> float:
	return maxf(_ready_eased * _ready_eased, _view_eased) * _hold_eased if not _kind.is_empty() and _kind["ready"][2] == "on" else 0.0


func _process_modification_with_delta(delta: float) -> void:
	_hold_eased = move_toward(_hold_eased, hold, EASE * delta)
	_ready_eased = move_toward(_ready_eased, 1.0 if raised else 0.0, EASE * 0.6 * delta)
	_view_eased = move_toward(_view_eased, 1.0 if in_view else 0.0, EASE * 0.6 * delta)
	var skeleton := get_skeleton()
	if skeleton == null or _kind.is_empty():
		return
	var up := smoothstep(0.0, 1.0, _ready_eased)
	var seen := smoothstep(0.0, 1.0, _view_eased)
	var held_up := smoothstep(0.0, 1.0, _hold_eased)
	var weight := held_up * (1.0 if _kind.has("carry") else maxf(up, seen))
	if weight <= 0.001:
		return
	var before := {}
	for bone in ArmIk.BONES:
		before[bone] = skeleton.get_bone_pose_rotation(_bones[bone])
	var left := ArmIk.origin(skeleton, _bones, "upperarm_l")
	var right := ArmIk.origin(skeleton, _bones, "upperarm_r")
	var middle := (left + right) / 2.0
	var across := left - right
	var chest := Basis(Vector3.UP, atan2(-across.z, across.x) * FOLLOW_TURN)

	var ready_way: Array = _kind["ready"]
	var carry_way: Array = _kind.get("carry", ready_way)
	var at := (carry_way[0] as Vector3).lerp(ready_way[0], up)
	var shaft := (carry_way[1] as Vector3).normalized().slerp((ready_way[1] as Vector3).normalized(), up)
	if seen > 0.0:
		at = at.lerp(_kind["view"][0], seen)
		shaft = shaft.slerp((_kind["view"][1] as Vector3).normalized(), seen)
	var hand := middle + chest * at + _sway(skeleton, "r", middle, delta)
	shaft = _lag(hand - middle, (chest * shaft).normalized(), delta)
	var grip := _grip(skeleton, "r", hand, shaft, RIGHT_ELBOW)
	ArmIk.reach(skeleton, _bones, "r", grip * (_grips["r"] as Transform3D).affine_inverse(), chest * RIGHT_ELBOW)

	# Two hands on it as soon as it's up; a free one's only up in a fight.
	var left_weight := held_up * (maxf(up, seen) if ready_way[2] == "on" else up)
	if left_weight > 0.001:
		if ready_way[2] == "on":
			# On the shaft where the right hand has really got it.
			var held := skeleton.get_bone_global_pose(_bones["hand_r"]) * (_grips["r"] as Transform3D)
			var second := _grip(skeleton, "l", held * Vector3(0.0, _second_grip, 0.0), held.basis.y.normalized(), LEFT_ELBOW)
			ArmIk.reach(skeleton, _bones, "l", second * (_grips["l"] as Transform3D).affine_inverse(), chest * LEFT_ELBOW)
		else:
			var guard := middle + chest * GUARD_AT + _sway(skeleton, "l", middle, delta)
			var open := _grip(skeleton, "l", guard, (chest * GUARD_WAY).normalized(), LEFT_ELBOW)
			ArmIk.reach(skeleton, _bones, "l", open * (_grips["l"] as Transform3D).affine_inverse(), chest * LEFT_ELBOW)

	for bone in ArmIk.BONES:
		var share := weight if bone.ends_with("_r") else left_weight
		if share < 1.0:
			skeleton.set_bone_pose_rotation(_bones[bone], (before[bone] as Quaternion).slerp(skeleton.get_bone_pose_rotation(_bones[bone]), share))


## What's left of the captured arm's swing: how far its hand is from where it
## has lately been.
func _sway(skeleton: Skeleton3D, side: String, middle: Vector3, delta: float) -> Vector3:
	var now := ArmIk.origin(skeleton, _bones, "hand_" + side) - middle
	var centre: Vector3 = _rest_hands.get(side, now)
	centre = centre.lerp(now, 1.0 - exp(-1.5 * delta))
	_rest_hands[side] = centre
	return ((now - centre) * SWAY).limit_length(0.07)


## The shaft's way with its head trailing the hand, on a spring.
func _lag(hand: Vector3, shaft: Vector3, delta: float) -> Vector3:
	var moved := Vector3.ZERO
	if _hand_was != Vector3.INF and delta > 0.0:
		moved = ((hand - _hand_was) / delta).limit_length(2.0)
	_hand_was = hand
	var step := minf(delta, 0.05)
	_tip_speed += (-_tip * SPRING - _tip_speed * DAMPING - moved * THROW * float(_kind["heft"])) * step
	_tip = (_tip + _tip_speed * step).limit_length(0.3)
	return (shaft + _tip).normalized()


## A fist round a shaft at `at` pointing `shaft`, turned about it so the wrist
## bends least.
func _grip(skeleton: Skeleton3D, side: String, at: Vector3, shaft: Vector3, elbow_way: Vector3) -> Transform3D:
	var shoulder := ArmIk.origin(skeleton, _bones, "upperarm_" + side)
	# About where the elbow will be.
	var elbow := (shoulder + at) / 2.0 + elbow_way.slide((at - shoulder).normalized()).normalized() * 0.2
	var ahead := (at - elbow).slide(shaft).normalized()
	return Transform3D(Basis(ahead, shaft, ahead.cross(shaft)) * (_squares[side] as Basis), at)

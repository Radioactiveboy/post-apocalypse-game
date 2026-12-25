class_name GunArms
extends SkeletonModifier3D
## Holds a gun on a character, over whatever the animation is doing. A long
## gun is carried across the body in both hands; a pistol hangs in the right
## one. Raised, either comes up in front of the face, the back turns to carry
## it round to `aim`, and both arms reach for it.
##
## Gun drives it: `aim`, `raise`, `reloading` and `kick()`. It works like
## ShieldArm, and has to come before the rest of the skeleton's modifiers
## (ForearmTwist spreads the wrist's turn down the arm afterwards).

const SPINE: Array[String] = ["spine_01", "spine_02", "spine_03"]
## As far round as the back turns (radians), and its share of looking up and down.
const MAX_TWIST := 1.25
const PITCH_SHARE := 0.4
## The grip from between the shoulders, raised, for a gun with no stock: to
## his left, up and along the way it points (m).
const PISTOL_AT := Vector3(-0.03, 0.1, 0.46)
## And one with a stock, from the right shoulder; how far ahead is "stock".
const STOCK_AT := Vector2(0.075, 0.015)
## Carried: from between the shoulders, and the way it points.
const CARRY_AT := Vector3(-0.13, -0.34, 0.2)
const CARRY_AIM := Vector3(0.62, -0.55, 0.62)
## Where the left hand goes for the next magazine, from between the shoulders.
const POUCH := Vector3(0.17, -0.42, 0.1)
const RIGHT_ELBOW := Vector3(-0.8, -0.85, -0.15)
const LEFT_ELBOW := Vector3(0.6, -1.0, 0.0)
const KICK_BACK := 0.05
const KICK_UP := 0.16
const KICK_DECAY := 9.0

## Which way it's pointed (world space), and how far raised: 0 carried, 1 aimed.
var aim := Vector3.FORWARD
var raise := 0.0
## How far through changing the magazine, 0 to 1, or below 0 when not.
var reloading := -1.0
## 1 with a gun in hand and nothing better for the arms to do (a punch).
var hold := 0.0

var _def := {}
var _kick := 0.0
var _pump := 0.0
var _bones := {}
var _right_grip: Transform3D
var _left_grip: Transform3D


func setup(skeleton: Skeleton3D) -> bool:
	for bone: String in ["upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r"] + SPINE:
		_bones[bone] = skeleton.find_bone(bone)
		if _bones[bone] == -1:
			return false
	_right_grip = Weapons.grip_in_hand(skeleton, "r", 0.0).affine_inverse()
	_left_grip = Weapons.grip_in_hand(skeleton, "l", 0.0).affine_inverse()
	return true


## Takes up a gun (its Guns.DEFS), or none with {}.
func take(def: Dictionary) -> void:
	_def = def
	_kick = 0.0
	_pump = 0.0


## It goes off.
func kick(amount := 1.0) -> void:
	_kick = amount


## The left hand works the slide.
func pump() -> void:
	_pump = 1.0


func _process_modification_with_delta(delta: float) -> void:
	_kick = move_toward(_kick, 0.0, KICK_DECAY * delta * maxf(_kick, 0.15))
	_pump = move_toward(_pump, 0.0, delta / 0.35)
	var skeleton := get_skeleton()
	if skeleton == null or _def.is_empty():
		return
	var up := smoothstep(0.0, 1.0, raise)
	var long: bool = float(_def["stock"]) > 0.0
	var weight := hold * (1.0 if long else up)
	if weight <= 0.001:
		return
	var before := {}
	for bone: String in _bones:
		before[bone] = skeleton.get_bone_pose_rotation(_bones[bone])

	var way := (skeleton.global_basis.orthonormalized().inverse() * aim).normalized()
	var yaw := clampf(atan2(way.x, way.z), -MAX_TWIST, MAX_TWIST)
	var pitch := asin(clampf(way.y, -1.0, 1.0))
	_turn_back(skeleton, yaw * up, pitch * PITCH_SHARE * up)

	var left := _origin(skeleton, "upperarm_l")
	var right := _origin(skeleton, "upperarm_r")
	var middle := (left + right) / 2.0
	var ahead := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -pitch)
	var at := middle + ahead * PISTOL_AT
	if long:
		at = right + ahead * Vector3(STOCK_AT.x, STOCK_AT.y, _def["stock"])
	var gun := Transform3D(ahead, at)
	if long:
		var carried := Transform3D(Basis.looking_at(CARRY_AIM, Vector3.UP, true), middle + CARRY_AT)
		gun = carried.interpolate_with(gun, up)
	# Tipped over to see what he's doing while he feeds it.
	var busy := sin(clampf(reloading, 0.0, 1.0) * PI) if reloading >= 0.0 else 0.0
	busy = minf(busy * 2.0, 1.0)
	gun = gun.translated_local(Vector3(0.0, -0.05 * busy, -0.04 * busy - KICK_BACK * _kick))
	gun.basis = gun.basis * Basis(Vector3.RIGHT, -KICK_UP * _kick - 0.25 * busy) * Basis(Vector3.BACK, -0.45 * busy)
	_reach(skeleton, "r", gun * _right_grip, Basis(Vector3.UP, yaw * up) * RIGHT_ELBOW)

	# The left hand: on the gun, or going to his belt and back.
	var support: Vector3 = _def["support"]
	var held := Basis.IDENTITY
	if not _def["wraps"]:
		# Under the barrel, palm up: forefinger to the muzzle, knuckles to his right.
		held = Basis(Vector3.BACK.cross(Vector3.LEFT), Vector3.BACK, Vector3.LEFT)
		support.z -= 0.09 * sin(_pump * PI)
	var palm := gun * Transform3D(held, support)
	if reloading >= 0.0:
		var away := minf(busy * 1.4, 1.0) * (0.5 + 0.5 * cos(reloading * TAU * 2.0 + PI))
		palm.origin = palm.origin.lerp(middle + Basis(Vector3.UP, yaw * up) * POUCH, away)
	_reach(skeleton, "l", palm * _left_grip, Basis(Vector3.UP, yaw * up) * LEFT_ELBOW)

	if weight < 1.0:
		for bone: String in _bones:
			var index: int = _bones[bone]
			skeleton.set_bone_pose_rotation(index, (before[bone] as Quaternion).slerp(skeleton.get_bone_pose_rotation(index), weight))


func _turn_back(skeleton: Skeleton3D, yaw: float, pitch: float) -> void:
	var across := Basis(Vector3.UP, yaw) * Vector3.RIGHT
	for bone in SPINE:
		var pose := skeleton.get_bone_global_pose(_bones[bone])
		pose.basis = Basis(across, -pitch / SPINE.size()) * Basis(Vector3.UP, yaw / SPINE.size()) * pose.basis
		skeleton.set_bone_global_pose(_bones[bone], pose)


## Bends the arm so the hand gets to `hand`, or as near as it reaches, and
## turns it to match.
func _reach(skeleton: Skeleton3D, side: String, hand: Transform3D, elbow_way: Vector3) -> void:
	var shoulder := _origin(skeleton, "upperarm_" + side)
	var elbow_now := _origin(skeleton, "lowerarm_" + side)
	var wrist_now := _origin(skeleton, "hand_" + side)
	var a := shoulder.distance_to(elbow_now)
	var b := elbow_now.distance_to(wrist_now)
	var line := hand.origin - shoulder
	var length := clampf(line.length(), absf(a - b) + 0.01, a + b - 0.005)
	var ahead := line.normalized()
	var along := (a * a - b * b + length * length) / (2.0 * length)
	var out := sqrt(maxf(a * a - along * along, 0.0))
	var elbow := shoulder + ahead * along + elbow_way.slide(ahead).normalized() * out
	_point(skeleton, "upperarm_" + side, elbow_now - shoulder, elbow - shoulder)
	var lower_now := _origin(skeleton, "lowerarm_" + side)
	_point(skeleton, "lowerarm_" + side, _origin(skeleton, "hand_" + side) - lower_now, shoulder + ahead * length - lower_now)
	var pose := skeleton.get_bone_global_pose(_bones["hand_" + side])
	pose.basis = hand.basis.orthonormalized()
	skeleton.set_bone_global_pose(_bones["hand_" + side], pose)


func _origin(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.get_bone_global_pose(_bones[bone]).origin


func _point(skeleton: Skeleton3D, bone: String, now: Vector3, wanted: Vector3) -> void:
	var pose := skeleton.get_bone_global_pose(_bones[bone])
	pose.basis = Basis(Quaternion(now.normalized(), wanted.normalized())) * pose.basis
	skeleton.set_bone_global_pose(_bones[bone], pose)

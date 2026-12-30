class_name FoldRoom
extends SkeletonModifier3D
## Room for a big chest and big arms when they're folded. The clip was made on
## somebody slimmer: on a bruiser the forearms went into his chest and one hand
## into the other arm. His upper arms swing forward and out as far as the
## arms are folded, and back as they come apart.
##
## BodyShape adds it to whoever's broad enough to need it.

const NODE_NAME := "FoldRoom"
## How far the upper arms swing up and forward, and out to the sides, on a
## whole bruiser.
const FORWARD := deg_to_rad(14.0)
const OUT := deg_to_rad(9.0)
## Folded once each hand's this far past the middle (m), and altogether by the
## second.
const ACROSS := Vector2(0.0, 0.07)

var amount := 1.0

var _arms: Array[int] = []
var _elbows: Array[int] = []
var _hands: Array[int] = []
var _chest := -1


## For someone who's `broad` (0 to 1) of a bruiser; less than a little takes it off.
static func give(skeleton: Skeleton3D, broad: float) -> void:
	var room := skeleton.get_node_or_null(NODE_NAME) as FoldRoom
	if broad < 0.2:
		if room:
			skeleton.remove_child(room)
			room.queue_free()
		return
	if room == null:
		room = FoldRoom.new()
		room.name = NODE_NAME
		skeleton.add_child(room)
		skeleton.move_child(room, 0)
	room.amount = broad


func _ready() -> void:
	var skeleton := get_skeleton()
	for side: String in ["l", "r"]:
		_arms.append(skeleton.find_bone("upperarm_" + side))
		_elbows.append(skeleton.find_bone("lowerarm_" + side))
		_hands.append(skeleton.find_bone("hand_" + side))
	_chest = skeleton.find_bone("spine_03")


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _chest < 0 or -1 in _arms or -1 in _elbows or -1 in _hands:
		return
	var shoulders: Array[Vector3] = [skeleton.get_bone_global_pose(_arms[0]).origin, skeleton.get_bone_global_pose(_arms[1]).origin]
	var middle := (shoulders[0] + shoulders[1]) / 2.0
	var across := (shoulders[0] - shoulders[1]).normalized()
	var folded := 1.0
	for i in 2:
		var hand := skeleton.get_bone_global_pose(_hands[i]).origin
		var past := (hand - middle).dot(across) * (-1.0 if i == 0 else 1.0)
		folded *= smoothstep(ACROSS.x, ACROSS.y, past)
		if middle.y - hand.y > 0.42 or hand.y > middle.y + 0.05:
			return
	if folded <= 0.0:
		return
	var much := folded * amount
	for i in 2:
		var arm := skeleton.get_bone_global_pose(_arms[i])
		var outward := OUT * (1.0 if i == 0 else -1.0)
		var turn := Basis(Vector3.UP, outward * much) * Basis(across, -FORWARD * much)
		skeleton.set_bone_global_pose(_arms[i], Transform3D(turn * arm.basis, arm.origin))

class_name NpcCarry
extends BoneAttachment3D
## Something carried in the left hand: a sack of finds on the way to be sold,
## a carrier bag on the way back from the shops. Built from primitives, like
## NpcGear. It hangs straight down from the hand however the arm swings.

const KINDS: Array[String] = ["sack", "bag"]
const NODE_NAME := "Carried"

var _load: Node3D
var _model: Node3D


## Puts `kind` in their hand in place of whatever's there; "" for nothing.
static func give(model: CharacterModel, kind: String) -> void:
	var skeleton := model.get_skeleton() if model else null
	if skeleton == null:
		return
	var held := skeleton.get_node_or_null(NODE_NAME)
	if held:
		skeleton.remove_child(held)
		held.queue_free()
	if kind == "" or skeleton.find_bone("hand_l") == -1:
		return
	var carry := NpcCarry.new()
	carry.name = NODE_NAME
	carry.bone_name = "hand_l"
	carry._model = model
	carry._load = _build(kind)
	skeleton.add_child(carry)
	carry.add_child(carry._load)


func _process(_delta: float) -> void:
	# Upright, turned the way they're facing, a little below the wrist.
	var yaw := Basis(Vector3.UP, _model.global_rotation.y)
	_load.global_transform = Transform3D(yaw, global_position + Vector3.DOWN * 0.09)


static func _build(kind: String) -> Node3D:
	var root := Node3D.new()
	match kind:
		"sack":
			var cloth := NpcGear._cloth(Color(0.42, 0.34, 0.23))
			root.add_child(NpcGear._sphere(cloth, 0.13, Vector3(0.0, -0.2, 0.0), Vector3(0.85, 1.15, 1.0)))
			root.add_child(NpcGear._cylinder(cloth, 0.05, 0.075, 0.1, Vector3(0.0, -0.03, 0.0), Vector3.ZERO))
			root.add_child(NpcGear._cylinder(NpcGear._cloth(Color(0.2, 0.16, 0.11)), 0.055, 0.055, 0.02, Vector3(0.0, -0.05, 0.0), Vector3.ZERO))
		"bag":
			var plastic := NpcGear._cloth(Color(0.62, 0.6, 0.52), 0.55)
			root.add_child(NpcGear._box(plastic, Vector3(0.1, 0.24, 0.24), Vector3(0.0, -0.24, 0.0), Vector3.ZERO))
			root.add_child(NpcGear._box(NpcGear._cloth(Color(0.55, 0.16, 0.1), 0.6), Vector3(0.104, 0.07, 0.15), Vector3(0.0, -0.23, 0.0), Vector3.ZERO))
			for side: float in [-1.0, 1.0]:
				root.add_child(NpcGear._box(plastic, Vector3(0.012, 0.14, 0.025), Vector3(0.0, -0.06, side * 0.045), Vector3(side * 35.0, 0.0, 0.0)))
	return root

class_name NpcCarry
extends BoneAttachment3D
## Something in somebody's hands. Shopping, by the left hand: a sack of finds
## on the way to be sold, a carrier bag on the way back from the shops, or a
## crate in both arms (give()). And the thing they're using at a task: a
## hammer, a bowl of noodles, a walking stick (hold()). Built from primitives,
## like NpcGear.

const KINDS: Array[String] = ["sack", "bag", "crate"]
## Task things, and the hand they're in.
const TOOLS := {"hammer": "r", "screwdriver": "r", "ladle": "r", "knife": "r", "chopsticks": "r", "bowl": "l", "stick": "r"}
const NODE_NAME := "Carried"
const TOOL_NAME := "Tool"

## How it sits: "hang" straight down from the hand, "arms" between both
## hands, "level" on the palm, "grip" in the fist, "ground" from the fist to the floor.
var _way := "hang"
var _load: Node3D
var _model: Node3D
var _other_hand := -1


## Puts `kind` in their hand in place of whatever's there; "" for nothing.
static func give(model: CharacterModel, kind: String) -> void:
	_put(model, NODE_NAME, [kind] if kind != "" else [])


## Puts the things they need for a task (keys of TOOLS) in their hands, in
## place of the last ones.
static func hold(model: CharacterModel, tools: Array) -> void:
	_put(model, TOOL_NAME, tools)


static func _put(model: CharacterModel, slot: String, kinds: Array) -> void:
	var skeleton := model.get_skeleton() if model else null
	if skeleton == null:
		return
	for held in skeleton.get_children():
		if held is NpcCarry and held.get_meta("slot", "") == slot:
			skeleton.remove_child(held)
			held.queue_free()
	for kind: String in kinds:
		var bone := "hand_" + String(TOOLS.get(kind, "l"))
		if skeleton.find_bone(bone) == -1:
			continue
		var carry := NpcCarry.new()
		carry.name = slot
		carry.set_meta("slot", slot)
		carry.bone_name = bone
		carry._model = model
		carry._way = {"crate": "arms", "bowl": "level", "stick": "ground"}.get(kind, "grip" if TOOLS.has(kind) else "hang")
		if kind == "crate":
			carry._other_hand = skeleton.find_bone("hand_r")
		carry._load = _build(kind)
		skeleton.add_child(carry, true)
		carry.add_child(carry._load)


func _process(_delta: float) -> void:
	# Turned the way they're facing, and upright but for what's in a fist.
	var yaw := Basis(Vector3.UP, _model.global_rotation.y)
	var hand := global_basis.orthonormalized()
	# The hand bone points along the fingers.
	var fist := global_position + hand.y * 0.085
	match _way:
		"hang":
			_load.global_transform = Transform3D(yaw, global_position + Vector3.DOWN * 0.09)
		"arms":
			var skeleton := get_parent() as Skeleton3D
			var other := skeleton.global_transform * skeleton.get_bone_global_pose(_other_hand)
			var middle := (fist + other.origin + other.basis.orthonormalized().y * 0.085) * 0.5
			_load.global_transform = Transform3D(yaw, middle + Vector3.UP * 0.06)
		"level":
			_load.global_transform = Transform3D(yaw, fist + Vector3.UP * 0.03)
		"grip":
			# Across the palm, out by the thumb.
			_load.global_transform = Transform3D(Basis(hand.y, _thumbward(hand), hand.y.cross(_thumbward(hand))), fist)
		"ground":
			var foot := Vector3(fist.x, _model.global_position.y, fist.z) - yaw.z * 0.06
			var up := (fist - foot).normalized()
			var side := up.cross(yaw.z).normalized()
			_load.global_transform = Transform3D(Basis(side, up, side.cross(up)), fist)
			_load.scale.y = fist.distance_to(foot) / 0.9


## The way a fist's thumb side points, square to the fingers.
func _thumbward(hand: Basis) -> Vector3:
	var skeleton := get_parent() as Skeleton3D
	var side := "_" + bone_name.right(1)
	var index := skeleton.find_bone("index_01" + side)
	var pinky := skeleton.find_bone("pinky_01" + side)
	if index == -1 or pinky == -1:
		return hand.x
	var way := skeleton.global_basis * (skeleton.get_bone_global_pose(index).origin - skeleton.get_bone_global_pose(pinky).origin)
	return way.slide(hand.y).normalized()


static func _build(kind: String) -> Node3D:
	var root := Node3D.new()
	var steel := NpcGear._metal(Color(0.5, 0.5, 0.5))
	var wood := NpcGear._cloth(Color(0.36, 0.24, 0.13), 0.7)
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
		"crate":
			root.add_child(NpcGear._box(wood, Vector3(0.5, 0.26, 0.32), Vector3.ZERO, Vector3.ZERO))
			var slat := NpcGear._cloth(Color(0.46, 0.33, 0.19), 0.8)
			for y: float in [-0.085, 0.0, 0.085]:
				root.add_child(NpcGear._box(slat, Vector3(0.52, 0.07, 0.34), Vector3(0.0, y, 0.0), Vector3.ZERO))
		"hammer":
			root.add_child(NpcGear._cylinder(wood, 0.012, 0.015, 0.3, Vector3(0.0, 0.09, 0.0), Vector3.ZERO))
			root.add_child(NpcGear._cylinder(steel, 0.02, 0.02, 0.11, Vector3(0.0, 0.24, 0.0), Vector3(0.0, 0.0, 90.0)))
		"screwdriver":
			root.add_child(NpcGear._cylinder(NpcGear._cloth(Color(0.6, 0.12, 0.08), 0.5), 0.014, 0.014, 0.1, Vector3.ZERO, Vector3.ZERO))
			root.add_child(NpcGear._cylinder(steel, 0.004, 0.004, 0.14, Vector3(0.0, 0.12, 0.0), Vector3.ZERO))
		"ladle":
			root.add_child(NpcGear._cylinder(steel, 0.006, 0.006, 0.34, Vector3(0.0, -0.1, 0.0), Vector3.ZERO))
			root.add_child(NpcGear._sphere(steel, 0.04, Vector3(0.0, -0.28, 0.0), Vector3(1.0, 0.6, 1.0)))
		"knife":
			root.add_child(NpcGear._box(wood, Vector3(0.024, 0.11, 0.016), Vector3.ZERO, Vector3.ZERO))
			root.add_child(NpcGear._box(steel, Vector3(0.055, 0.17, 0.003), Vector3(0.012, 0.14, 0.0), Vector3.ZERO))
		"chopsticks":
			for x: float in [-0.006, 0.006]:
				root.add_child(NpcGear._cylinder(wood, 0.0035, 0.002, 0.22, Vector3(x, 0.07, 0.0), Vector3(0.0, 0.0, x * 400.0)))
		"bowl":
			root.add_child(NpcGear._cylinder(NpcGear._cloth(Color(0.5, 0.07, 0.05), 0.35), 0.075, 0.035, 0.06, Vector3(0.0, 0.03, 0.0), Vector3.ZERO))
			root.add_child(NpcGear._cylinder(NpcGear._cloth(Color(0.72, 0.52, 0.28), 0.3), 0.066, 0.066, 0.004, Vector3(0.0, 0.0605, 0.0), Vector3.ZERO))
		"stick":
			root.add_child(NpcGear._cylinder(wood, 0.013, 0.01, 0.9, Vector3(0.0, -0.45, 0.0), Vector3.ZERO))
			root.add_child(NpcGear._sphere(wood, 0.024, Vector3(0.0, 0.01, 0.0), Vector3.ONE))
	return root

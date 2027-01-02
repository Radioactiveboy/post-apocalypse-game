class_name DraxArmour
extends RefCounted
## What Drax Industries' contractors wear (DraxContractor): bone-painted ceramic
## plates strapped over a quilted black suit, a rubberised coat's tails down to
## the knee, two bottles on the back with their hoses in at the collar, and
## nothing at all on his head.
##
## It's all modelled and painted in tools/drax/armour.py, one mesh a piece, and
## every piece is hard and hangs off one bone. The other companies' armour
## (SecurityArmour) is cut from the body and stretches with it, which is right
## for that and was wrong for this: the name across his chest stretched too,
## and slid under his shoulder when he raised his arms. Here it's in the paint
## of the chest plate, and the two can't part.
##
## Everything's laid out where it is at rest, in the skeleton's space: y up
## from the floor, z ahead of him, x to his left.

const MODEL := "res://assets/drax/armour.glb"
## Bone -> the piece on it. The ones ending "_l" are on the right as well,
## turned over.
const PIECES := {
	"spine_03": ["drax_chest", "drax_pack"],
	"spine_02": ["drax_ribs"],
	"spine_01": ["drax_waist"],
	"pelvis": ["drax_belt"],
	"upperarm_l": ["drax_shoulder"],
	"lowerarm_l": ["drax_forearm"],
	"thigh_l": ["drax_tail"],
	"calf_l": ["drax_shin"],
}
## Piece -> its mesh, and "<piece>_over" for the other side's.
static var _meshes := {}


static func apply(model: CharacterModel) -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	if _meshes.is_empty():
		_load()
	for bone: String in PIECES:
		for piece: String in PIECES[bone]:
			if not _meshes.has(piece):
				push_warning("DraxArmour: no " + piece)
				continue
			SecurityArmour._fix(skeleton, bone, [_shown(_meshes[piece], piece)])
			if bone.ends_with("_l"):
				SecurityArmour._fix(skeleton, bone.trim_suffix("_l") + "_r", [_shown(_meshes[piece + "_over"], piece)])


static func _shown(mesh: Mesh, piece: String) -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.name = piece.to_pascal_case()
	shown.mesh = mesh
	return shown


static func _load() -> void:
	var scene := (load(MODEL) as PackedScene).instantiate()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		_meshes[String(node.name)] = (node as MeshInstance3D).mesh
	scene.free()
	for bone: String in PIECES:
		if bone.ends_with("_l"):
			for piece: String in PIECES[bone]:
				if _meshes.has(piece):
					_meshes[piece + "_over"] = MechanicatorGear._turned_over(_meshes[piece])

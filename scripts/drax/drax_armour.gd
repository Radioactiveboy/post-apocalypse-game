class_name DraxArmour
extends RefCounted
## What Drax Industries' contractors wear (DraxContractor): bone-painted ceramic
## plates strapped over a quilted black suit, a rubberised coat's tails down to
## the knee, two bottles on the back, and a six-sided hood with two lights and
## a green drop in it, which is the company's badge, and he's inside.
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
	"head": ["drax_hood"],
	"upperarm_l": ["drax_shoulder"],
	"lowerarm_l": ["drax_forearm"],
	"thigh_l": ["drax_tail"],
	"calf_l": ["drax_shin"],
}
## The middle of the hood, and how far to its points.
const HOOD := Vector3(0.0, 1.742, 0.0)
const HOOD_SIZE := 0.144
const LIGHT := Color(0.42, 0.85, 0.06)

## Piece -> its mesh, and "<piece>_over" for the other side's.
static var _meshes := {}
static var _eyes: Mesh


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
	var lights := _shown(_eyes, "Lights")
	lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	SecurityArmour._fix(skeleton, "head", [lights])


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
	_eyes = _make_eyes()


## Two drops, lit, in the sockets behind the glass.
static func _make_eyes() -> Mesh:
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		var away := Vector2(cos(PI / 6.0) * s, sin(PI / 6.0))
		var tip := away * 0.245 * HOOD_SIZE
		batch.prism(MegablockKit.glow(LIGHT, 1.1), _drop(0.042, 0.06), 0.006, Transform3D(Basis(Vector3.BACK, Vector2(0.0, -1.0).angle_to(away)), HOOD + Vector3(tip.x, tip.y, 0.1895)), false)
	var root := Node3D.new()
	var mesh := batch.build(root, "Lights", false).mesh
	root.free()
	return mesh


## A drop as an outline, point up, its round end at the bottom.
static func _drop(wide: float, tall: float) -> PackedVector2Array:
	var r := wide / 2.0
	var c := tall - r
	var sweep := PI - acos(r / c)
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 17:
		var t := lerpf(-sweep, sweep, i / 16.0)
		points.append(Vector2(r * sin(t), -c - r * cos(t)))
	return points

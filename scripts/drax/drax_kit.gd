class_name DraxKit
extends RefCounted
## What Drax Industries puts its name on, and what it takes it off: the badge
## (a six-sided cell with a leak; see tools/drax/make_badge.py), its adverts, its gas, and the
## bright patch of ground steel in the badge's own outline left on anything
## it would rather you didn't trace.

const BONE := Color(0.9, 0.92, 0.87)
const CHLORINE := Color(0.77, 0.94, 0.14)
const ART := "res://assets/drax/%s"
## The flag for knowing whose badge it is.
const KNOWN := "drax_known"

static var _made := {}


static func bone() -> StandardMaterial3D:
	return MegablockKit.flat(BONE.darkened(0.12), 0.38, 0.1)


## A picture as a material: cut out round its edges, or a solid sheet.
static func art(file: String, glow := 0.0, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s %s %s" % [file, glow, tint.to_html()]
	if _made.has(key):
		return _made[key]
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(ART % file)
	material.albedo_color = tint
	material.roughness = 0.6
	if file.ends_with(".png"):
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.4
	if file == "badge_ground_off.png":
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.metallic = 0.3
		material.roughness = 0.35
	if glow > 0.0:
		material.emission_enabled = true
		material.emission_texture = material.albedo_texture
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission = tint
		material.emission_energy_multiplier = glow
	_made[key] = material
	return material


## Sticks a picture up, its back to whatever's behind `pos`, facing `rot_y_deg`.
static func show(parent: Node3D, file: String, pos: Vector3, rot_y_deg: float, size: Vector2, glow := 0.0, tint := Color.WHITE) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var sheet := MeshInstance3D.new()
	sheet.name = file.get_basename().to_pascal_case()
	sheet.mesh = mesh
	sheet.material_override = art(file, glow, tint)
	sheet.position = pos
	sheet.rotation_degrees.y = rot_y_deg
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.visibility_range_end = 45.0
	parent.add_child(sheet)
	return sheet


## Where a badge was.
static func patch(parent: Node3D, pos: Vector3, rot_y_deg: float, size: float) -> MeshInstance3D:
	return show(parent, "badge_ground_off.png", pos, rot_y_deg, Vector2(size, size))


## One of their adverts in a steel frame, lit from behind.
static func advert(parent: Node3D, pos: Vector3, rot_y_deg: float, wide: float, file := "advert.jpg") -> void:
	var tall := wide * 1.5
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)), pos)
	var batch := MeshBatch.new()
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(wide + 0.12, tall + 0.12, 0.06), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.03)), 0.015, false)
	batch.build(parent, "DraxFrame", false)
	show(parent, file, frame * Vector3(0.0, 0.0, 0.064), rot_y_deg, Vector2(wide, tall), 0.55 if file == "advert.jpg" else 0.0)


## A gas cylinder, stood up (or lying, with `tilt`): bone white, a chlorine
## band, and either its label or what's left where the badge was.
static func cylinder(parent: Node3D, at: Transform3D, badged := false) -> void:
	var root := Node3D.new()
	root.name = "Cylinder"
	root.transform = at
	parent.add_child(root)
	var batch := MeshBatch.new()
	batch.cylinder(bone(), 0.13, 0.86, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.43, 0.0)), true, false, 20)
	batch.cylinder(MegablockKit.flat(CHLORINE.darkened(0.2), 0.5), 0.132, 0.07, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.76, 0.0)), false, false, 20)
	batch.lathe(bone(), PackedVector2Array([Vector2(0.13, 0.86), Vector2(0.11, 0.93), Vector2(0.05, 0.98), Vector2(0.035, 1.02)]), Transform3D.IDENTITY, 20)
	batch.cylinder(FurnitureKit.black_iron(), 0.04, 0.08, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.05, 0.0)), true, false, 10)
	batch.cylinder(FurnitureKit.bright_metal(), 0.055, 0.016, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.11, 0.0)), true, false, 12)
	batch.build(root, "Body")
	if badged:
		show(root, "label.png", Vector3(0.0, 0.45, 0.131), 0.0, Vector2(0.14, 0.105))
	else:
		patch(root, Vector3(0.0, 0.47, 0.131), 0.0, 0.15)

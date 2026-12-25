class_name NpcGear
extends RefCounted
## Small pieces of kit for NPCs, built from primitives (like the straw hat in
## GearVisuals) until there are real gear models, and fixed to the skeleton
## so they move with the body.
##
## Placements are written in the model's rest pose, in metres, facing +Z
## (the way glTF characters face): the top of the head is at about y 1.88,
## the eyes at y 1.745 and z 0.14, the back at z -0.1.

const KINDS: Array[String] = ["beanie", "cap", "hood_wrap", "headband", "goggles", "respirator", "scarf", "backpack", "satchel", "apron", "pauldron", "rebar_crown", "hair_bun", "spectacles",
	"strap_helmet", "pot_helmet", "headguard", "towel", "weight_belt", "face_rag"]


## The ones that are real meshes, wrapped to the body and skinned to it
## (tools/character/gear.py). The rest are primitives on a bone.
const FITTED: Array[String] = ["beanie", "hood_wrap", "headband", "scarf", "pauldron", "strap_helmet", "pot_helmet", "headguard", "towel", "weight_belt", "face_rag",
	"satchel", "goggles", "respirator"]
const PLATE := "res://assets/kit/textures/rusty_metal_02/rusty_metal_02_"
const KNIT := "res://assets/characters/player_shirt-knit-NORM.jpg"

static var _stuffs := {}

## On everything attach() adds, so NpcLook can take it off again.
const META := &"npc_gear"


## Builds gear `kind` in `color` and fixes it to the right bone.
static func attach(skeleton: Skeleton3D, kind: String, color: Color) -> void:
	if kind in FITTED:
		var piece := fitted(kind, color)
		if piece != null:
			piece.set_meta(META, true)
			skeleton.add_child(piece)
			piece.skeleton = piece.get_path_to(skeleton)
		return
	var parts := build(kind, color)
	if parts.is_empty():
		push_warning("NpcGear: unknown gear kind %s" % kind)
		return
	var bone_name: String = parts[0]
	var bone := skeleton.find_bone(bone_name)
	if bone == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = kind.to_pascal_case()
	attachment.bone_name = bone_name
	attachment.set_meta(META, true)
	skeleton.add_child(attachment)
	# Turn rest-pose placements into the bone's own space.
	var to_bone := skeleton.get_bone_global_rest(bone).affine_inverse()
	var holder := Node3D.new()
	holder.transform = to_bone
	attachment.add_child(holder)
	for i in range(1, parts.size()):
		holder.add_child(parts[i])


## A piece from GEAR_PATH in `color`, on the player's rig, or null. Skinned:
## it goes on the skeleton itself, not on a bone.
static func fitted(kind: String, color: Color) -> MeshInstance3D:
	var item := "gear_" + kind
	var mesh := NpcOutfit.mesh_of(item)
	if mesh == null:
		return null
	var piece := MeshInstance3D.new()
	piece.name = kind.to_pascal_case()
	piece.mesh = mesh
	piece.skin = NpcOutfit.skin_of(item)
	piece.set_meta("shaped_as", NpcOutfit.PREFIX + item)
	for s in mesh.get_surface_count():
		piece.set_surface_override_material(s, _stuff(mesh.surface_get_material(s).resource_name.trim_prefix("gear."), kind, color))
	return piece


## What a fitted piece's surfaces are made of, by the name of their material.
static func _stuff(what: String, kind: String, color: Color) -> StandardMaterial3D:
	# The colour of a pauldron, a pair of goggles or a respirator is the paint,
	# the lenses or the filters; what's bare metal is just that. A touch of
	# blue takes the yellow out of the scan.
	var bare := Color(0.55, 0.55, 0.55) if kind in ["pauldron", "goggles", "respirator"] else color * 1.4
	var plate := bare * Color(1.0, 1.07, 1.24)
	var key := "%s %s" % [what, plate if what in ["steel", "iron"] else color]
	if _stuffs.has(key):
		return _stuffs[key]
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	match what:
		"steel", "iron", "paint":
			material.albedo_texture = load(PLATE + "diff.jpg")
			material.normal_enabled = true
			material.normal_texture = load(PLATE + "nor_gl.jpg")
			material.normal_scale = 0.6
			material.uv1_scale = Vector3.ONE * 5.0
			material.metallic = 0.25 if what == "paint" else 0.6
			material.roughness = 0.6 if what == "paint" else 0.5
			material.albedo_color = {"steel": plate, "iron": plate.darkened(0.55), "paint": color}[what]
		"leather", "dark":
			material.albedo_color = {"leather": color if kind == "weight_belt" else Color(0.17, 0.11, 0.075), "dark": color.darkened(0.45) if kind != "pot_helmet" and kind != "strap_helmet" else Color(0.12, 0.1, 0.08)}[what]
			material.roughness = 0.62 if what == "leather" else 0.8
		"rubber":
			material.albedo_color = Color(0.08, 0.08, 0.085)
			material.roughness = 0.6
		"lens":
			material = _glass(color)
		"thread", "tape":
			material.albedo_color = Color(0.5, 0.48, 0.43)
			material.roughness = 0.95
		_:  # "cloth", "knit"
			material.albedo_color = color
			material.roughness = 0.95
			material.normal_enabled = true
			material.normal_texture = load(KNIT)
			material.uv1_scale = Vector3.ONE * (9.0 if what == "knit" else 16.0)
			material.normal_scale = 1.0 if what == "knit" else 0.4
	material.albedo_color.a = 1.0
	_stuffs[key] = material
	return material


## Returns [bone name, mesh nodes placed in rest-pose space...].
static func build(kind: String, color: Color) -> Array:
	var cloth := _cloth(color)
	var dark := _cloth(color.darkened(0.35))
	var metal := _metal(Color(0.42, 0.4, 0.36))
	var rubber := _cloth(Color(0.08, 0.08, 0.08), 0.6)
	match kind:
		"cap":
			return ["head",
				_sphere(cloth, 0.105, Vector3(0.0, 1.775, 0.06), Vector3(1.03, 1.02, 1.2), true),
				_box(dark, Vector3(0.17, 0.012, 0.1), Vector3(0.0, 1.785, 0.215), Vector3(-10.0, 0.0, 0.0))]
		"backpack":
			return ["spine_03",
				_box(cloth, Vector3(0.34, 0.42, 0.16), Vector3(0.0, 1.3, -0.19), Vector3(4.0, 0.0, 0.0)),
				_box(dark, Vector3(0.28, 0.16, 0.06), Vector3(0.0, 1.2, -0.29), Vector3(4.0, 0.0, 0.0)),
				_cylinder(_cloth(Color(0.32, 0.3, 0.22)), 0.075, 0.075, 0.38, Vector3(0.0, 1.56, -0.2), Vector3(0.0, 0.0, 90.0)),
				_box(dark, Vector3(0.05, 0.36, 0.02), Vector3(-0.1, 1.42, 0.12), Vector3(-10.0, 0.0, 0.0)),
				_box(dark, Vector3(0.05, 0.36, 0.02), Vector3(0.1, 1.42, 0.12), Vector3(-10.0, 0.0, 0.0))]
		"apron":
			return ["pelvis",
				_box(cloth, Vector3(0.4, 0.5, 0.012), Vector3(0.0, 0.82, 0.15), Vector3(-4.0, 0.0, 0.0)),
				_box(dark, Vector3(0.44, 0.035, 0.24), Vector3(0.0, 1.06, 0.03), Vector3.ZERO)]
		"hair_bun":
			# Long hair combed back and pinned up, with a lacquer stick through
			# it. The pole is under the bun, so the strands run to it, and the
			# hairline is where the forehead comes through.
			var strands := _strands(color)
			var swept := _sphere(strands, 0.1, Vector3(0.0, 1.787, 0.036), Vector3(0.97, 1.05, 1.14))
			swept.rotation_degrees.x = -30.0
			return ["head", swept,
				_sphere(strands, 0.047, Vector3(0.0, 1.885, -0.035), Vector3(1.1, 0.85, 1.0)),
				_cylinder(_cloth(Color(0.4, 0.05, 0.03), 0.4), 0.004, 0.004, 0.18, Vector3(0.0, 1.89, -0.035), Vector3(0.0, 0.0, 74.0))]
		"spectacles":
			var frames: Array = ["head"]
			for side: float in [-1.0, 1.0]:
				var rim := TorusMesh.new()
				rim.inner_radius = 0.021
				rim.outer_radius = 0.025
				rim.rings = 20
				rim.ring_segments = 6
				frames.append(_mesh(rim, _metal(color), Vector3(side * 0.033, 1.738, 0.172), Vector3(84.0, 0.0, 0.0)))
				frames.append(_box(_metal(color), Vector3(0.004, 0.004, 0.12), Vector3(side * 0.066, 1.742, 0.112), Vector3(0.0, side * -8.0, 0.0)))
			frames.append(_box(_metal(color), Vector3(0.018, 0.004, 0.004), Vector3(0.0, 1.742, 0.174), Vector3.ZERO))
			return frames
		"rebar_crown":
			# Rebar bent to fit and welded: a band and spikes, no two alike.
			var bar := _metal(color)
			var parts: Array = ["head",
				_ellipse_band(bar, 0.104, 1.2, 0.03, Vector3(0.0, 1.815, 0.062), -6.0),
				_ellipse_band(_metal(color.darkened(0.4)), 0.106, 1.2, 0.01, Vector3(0.0, 1.8, 0.062), -6.0)]
			for k in 7:
				var a := TAU * k / 7.0 + PI / 2.0
				var tall := 0.1 if k == 0 else 0.075 if k % 2 == 0 else 0.055
				parts.append(_cylinder(bar, 0.004, 0.009, tall, Vector3(cos(a) * 0.106, 1.825 + tall / 2.0 + sin(a) * 0.013, 0.062 + sin(a) * 0.127), Vector3(sin(a) * 9.0, 0.0, -cos(a) * 9.0)))
			return parts
	return []


static func _cloth(color: Color, roughness := 0.95) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, 1.0)
	material.roughness = roughness
	return material


## Hair: fine streaks from a sphere's pole to its rim.
static func _strands(color: Color) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	var streaks := NoiseTexture2D.new()
	streaks.width = 128
	streaks.height = 128
	streaks.seamless = true
	streaks.noise = noise
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.66, 0.66, 0.68))
	ramp.set_color(1, Color(1.0, 1.0, 1.0))
	streaks.color_ramp = ramp
	var material := _cloth(color, 0.6)
	material.albedo_texture = streaks
	material.uv1_scale = Vector3(14.0, 0.25, 1.0)
	return material


static func _metal(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.7
	material.roughness = 0.45
	return material


static func _glass(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.2
	material.roughness = 0.08
	material.emission_enabled = true
	material.emission = color * 0.25
	return material


static func _mesh(mesh: Mesh, material: Material, pos: Vector3, rotation_deg: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	instance.rotation_degrees = rotation_deg
	return instance


static func _box(material: Material, size: Vector3, pos: Vector3, rotation_deg: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, material, pos, rotation_deg)


static func _cylinder(material: Material, top: float, bottom: float, height: float, pos: Vector3, rotation_deg: Vector3) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	cylinder.radial_segments = 16
	cylinder.rings = 1
	return _mesh(cylinder, material, pos, rotation_deg)


## A flat ring round the head, stretched front to back like a skull.
static func _ellipse_band(material: Material, radius: float, depth_scale: float, height: float, pos: Vector3, tilt_deg: float) -> MeshInstance3D:
	var band := _cylinder(material, radius, radius, height, pos, Vector3(tilt_deg, 0.0, 0.0))
	band.scale = Vector3(1.0, 1.0, depth_scale)
	return band


static func _sphere(material: Material, radius: float, pos: Vector3, squash: Vector3, dome := false) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * (1.0 if dome else 2.0)
	sphere.is_hemisphere = dome
	sphere.radial_segments = 16
	sphere.rings = 6
	var instance := _mesh(sphere, material, pos, Vector3.ZERO)
	instance.scale = squash
	return instance

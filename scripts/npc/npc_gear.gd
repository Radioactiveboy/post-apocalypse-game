class_name NpcGear
extends RefCounted
## Small pieces of kit for NPCs, built from primitives (like the straw hat in
## GearVisuals) until there are real gear models, and fixed to the skeleton
## so they move with the body.
##
## Placements are written in the model's rest pose, in metres, facing +Z
## (the way glTF characters face): the top of the head is at about y 1.88,
## the eyes at y 1.745 and z 0.14, the back at z -0.1.

const KINDS: Array[String] = ["beanie", "cap", "hood_wrap", "headband", "goggles", "respirator", "scarf", "backpack", "satchel", "apron", "pauldron", "rebar_crown",
	"strap_helmet", "pot_helmet", "headguard", "towel", "weight_belt", "face_rag"]


## On everything attach() adds, so NpcLook can take it off again.
const META := &"npc_gear"


## Builds gear `kind` in `color` and fixes it to the right bone.
static func attach(skeleton: Skeleton3D, kind: String, color: Color) -> void:
	if kind == "face_rag":
		_face_rag(skeleton, color)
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


## The thug's rag over the nose and mouth, in any colour. It's made in the
## head bone's own space already.
static func _face_rag(skeleton: Skeleton3D, color: Color) -> void:
	var bone := skeleton.find_bone(ThugLook.FACE_BONE)
	if bone == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "FaceRag"
	attachment.bone_name = ThugLook.FACE_BONE
	attachment.set_meta(META, true)
	skeleton.add_child(attachment)
	attachment.add_child(ThugLook.face_rag(color))


## Returns [bone name, mesh nodes placed in rest-pose space...].
static func build(kind: String, color: Color) -> Array:
	var cloth := _cloth(color)
	var dark := _cloth(color.darkened(0.35))
	var metal := _metal(Color(0.42, 0.4, 0.36))
	var rubber := _cloth(Color(0.08, 0.08, 0.08), 0.6)
	match kind:
		"beanie":
			return ["head",
				_sphere(cloth, 0.105, Vector3(0.0, 1.765, 0.06), Vector3(1.03, 1.12, 1.2), true),
				_ellipse_band(dark, 0.108, 1.2, 0.04, Vector3(0.0, 1.775, 0.06), -4.0)]
		"cap":
			return ["head",
				_sphere(cloth, 0.105, Vector3(0.0, 1.775, 0.06), Vector3(1.03, 1.02, 1.2), true),
				_box(dark, Vector3(0.17, 0.012, 0.1), Vector3(0.0, 1.785, 0.215), Vector3(-10.0, 0.0, 0.0))]
		"hood_wrap":
			# A cloth wrapped over the head, hanging down the back of the neck.
			return ["head",
				_sphere(cloth, 0.11, Vector3(0.0, 1.762, 0.055), Vector3(1.06, 1.12, 1.22), true),
				_box(cloth, Vector3(0.2, 0.2, 0.03), Vector3(0.0, 1.68, -0.075), Vector3(14.0, 0.0, 0.0)),
				_box(dark, Vector3(0.21, 0.03, 0.04), Vector3(0.0, 1.765, -0.07), Vector3.ZERO)]
		"headband":
			return ["head",
				_ellipse_band(cloth, 0.098, 1.18, 0.035, Vector3(0.0, 1.8, 0.062), -6.0),
				_box(cloth, Vector3(0.03, 0.09, 0.01), Vector3(0.02, 1.75, -0.06), Vector3(20.0, 0.0, 10.0))]
		"goggles":
			var lens := _glass(color)
			return ["head",
				_ellipse_band(rubber, 0.106, 1.2, 0.025, Vector3(0.0, 1.81, 0.062), -8.0),
				_cylinder(metal, 0.026, 0.026, 0.03, Vector3(-0.036, 1.815, 0.19), Vector3(70.0, 0.0, 0.0)),
				_cylinder(metal, 0.026, 0.026, 0.03, Vector3(0.036, 1.815, 0.19), Vector3(70.0, 0.0, 0.0)),
				_cylinder(lens, 0.02, 0.02, 0.032, Vector3(-0.036, 1.816, 0.193), Vector3(70.0, 0.0, 0.0)),
				_cylinder(lens, 0.02, 0.02, 0.032, Vector3(0.036, 1.816, 0.193), Vector3(70.0, 0.0, 0.0))]
		"respirator":
			return ["head",
				_sphere(rubber, 0.062, Vector3(0.0, 1.68, 0.128), Vector3(1.0, 0.85, 0.85)),
				_cylinder(metal, 0.026, 0.024, 0.05, Vector3(-0.055, 1.665, 0.15), Vector3(80.0, -35.0, 0.0)),
				_cylinder(metal, 0.026, 0.024, 0.05, Vector3(0.055, 1.665, 0.15), Vector3(80.0, 35.0, 0.0)),
				_cylinder(_cloth(color), 0.017, 0.017, 0.052, Vector3(-0.06, 1.663, 0.155), Vector3(80.0, -35.0, 0.0)),
				_cylinder(_cloth(color), 0.017, 0.017, 0.052, Vector3(0.06, 1.663, 0.155), Vector3(80.0, 35.0, 0.0)),
				_cylinder(rubber, 0.104, 0.1, 0.02, Vector3(0.0, 1.71, 0.04), Vector3(18.0, 0.0, 0.0))]
		"scarf":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.055
			ring.outer_radius = 0.12
			ring.rings = 16
			ring.ring_segments = 8
			var torus := _mesh(ring, cloth, Vector3(0.0, 1.565, 0.025), Vector3(-20.0, 0.0, 0.0))
			torus.scale = Vector3(1.0, 0.9, 1.05)
			return ["neck_01", torus,
				_box(cloth, Vector3(0.06, 0.24, 0.02), Vector3(0.05, 1.42, 0.15), Vector3(-8.0, 0.0, -4.0)),
				_box(dark, Vector3(0.055, 0.17, 0.02), Vector3(-0.015, 1.45, 0.155), Vector3(-8.0, 0.0, 6.0))]
		"backpack":
			return ["spine_03",
				_box(cloth, Vector3(0.34, 0.42, 0.16), Vector3(0.0, 1.3, -0.19), Vector3(4.0, 0.0, 0.0)),
				_box(dark, Vector3(0.28, 0.16, 0.06), Vector3(0.0, 1.2, -0.29), Vector3(4.0, 0.0, 0.0)),
				_cylinder(_cloth(Color(0.32, 0.3, 0.22)), 0.075, 0.075, 0.38, Vector3(0.0, 1.56, -0.2), Vector3(0.0, 0.0, 90.0)),
				_box(dark, Vector3(0.05, 0.36, 0.02), Vector3(-0.1, 1.42, 0.12), Vector3(-10.0, 0.0, 0.0)),
				_box(dark, Vector3(0.05, 0.36, 0.02), Vector3(0.1, 1.42, 0.12), Vector3(-10.0, 0.0, 0.0))]
		"satchel":
			return ["spine_03",
				_box(cloth, Vector3(0.26, 0.2, 0.09), Vector3(0.24, 1.0, 0.03), Vector3(0.0, 0.0, 4.0)),
				_box(dark, Vector3(0.26, 0.08, 0.095), Vector3(0.24, 1.07, 0.03), Vector3(0.0, 0.0, 4.0)),
				_box(dark, Vector3(0.04, 0.62, 0.015), Vector3(0.03, 1.33, 0.155), Vector3(-8.0, 0.0, 38.0)),
				_box(dark, Vector3(0.04, 0.62, 0.015), Vector3(0.03, 1.33, -0.13), Vector3(6.0, 0.0, 38.0))]
		"apron":
			return ["pelvis",
				_box(cloth, Vector3(0.4, 0.5, 0.012), Vector3(0.0, 0.82, 0.15), Vector3(-4.0, 0.0, 0.0)),
				_box(dark, Vector3(0.44, 0.035, 0.24), Vector3(0.0, 1.06, 0.03), Vector3.ZERO)]
		"pauldron":
			return ["upperarm_l",
				_sphere(metal, 0.1, Vector3(0.21, 1.5, 0.02), Vector3(1.0, 0.7, 1.0), true),
				_box(_metal(color), Vector3(0.03, 0.12, 0.12), Vector3(0.28, 1.45, 0.02), Vector3(0.0, 0.0, 35.0))]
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
		"strap_helmet":
			# A skullcap of plate held together with strap iron.
			var plate := _metal(color)
			var strap := _metal(color.darkened(0.45))
			var cap := _sphere(plate, 0.104, Vector3(0.0, 1.785, 0.058), Vector3(1.02, 1.08, 1.26), true)
			(cap.mesh as SphereMesh).radial_segments = 9
			(cap.mesh as SphereMesh).rings = 3
			var helmet: Array = ["head", cap,
				_ellipse_band(strap, 0.108, 1.24, 0.034, Vector3(0.0, 1.792, 0.058), 0.0),
				_arch(strap, 0.11, 0.03, Vector3(0.0, 1.785, 0.058), Vector3(0.0, 0.0, 1.25)),
				_arch(strap, 0.111, 0.03, Vector3(0.0, 1.785, 0.058), Vector3(1.04, 0.0, 0.0)),
				_box(strap, Vector3(0.022, 0.085, 0.007), Vector3(0.0, 1.752, 0.197), Vector3(-6.0, 0.0, 0.0)),
				_box(plate, Vector3(0.15, 0.07, 0.008), Vector3(0.0, 1.745, -0.068), Vector3(12.0, 0.0, 0.0))]
			for side: float in [-1.0, 1.0]:
				helmet.append(_box(plate, Vector3(0.007, 0.115, 0.075), Vector3(side * 0.094, 1.73, 0.085), Vector3(0.0, side * 8.0, side * -7.0)))
				helmet.append(_sphere(strap, 0.008, Vector3(side * 0.108, 1.792, 0.09), Vector3.ONE))
				helmet.append(_sphere(strap, 0.008, Vector3(side * 0.045, 1.792, 0.186), Vector3.ONE))
			return helmet
		"pot_helmet":
			# The canteen's still looking for it.
			var pot := _metal(color)
			var rim := _metal(color.darkened(0.3))
			var webbing := _cloth(Color(0.12, 0.1, 0.08))
			var stewpot: Array = ["head",
				_ellipse_band(pot, 0.106, 1.2, 0.115, Vector3(0.0, 1.85, 0.058), -4.0),
				_ellipse_band(rim, 0.112, 1.19, 0.012, Vector3(0.0, 1.796, 0.062), -4.0),
				_ellipse_band(rim, 0.09, 1.2, 0.004, Vector3(0.0, 1.909, 0.054), -4.0)]
			for side: float in [-1.0, 1.0]:
				var handle := TorusMesh.new()
				handle.inner_radius = 0.018
				handle.outer_radius = 0.027
				handle.rings = 12
				handle.ring_segments = 6
				stewpot.append(_mesh(handle, rim, Vector3(side * 0.115, 1.85, 0.058), Vector3(0.0, 0.0, side * 20.0)))
				stewpot.append(_box(webbing, Vector3(0.004, 0.15, 0.018), Vector3(side * 0.083, 1.725, 0.085), Vector3(14.0, 0.0, side * -9.0)))
			stewpot.append(_box(webbing, Vector3(0.12, 0.004, 0.02), Vector3(0.0, 1.653, 0.105), Vector3.ZERO))
			return stewpot
		"headguard":
			# A boxer's, more tape than leather.
			var hide := _cloth(color, 0.6)
			var tape := _cloth(Color(0.5, 0.48, 0.43))
			var guard: Array = ["head",
				_ellipse_band(hide, 0.11, 1.24, 0.055, Vector3(0.0, 1.808, 0.058), -4.0),
				_ellipse_band(tape, 0.1115, 1.24, 0.014, Vector3(0.0, 1.812, 0.058), -4.0),
				_arch(hide, 0.1, 0.04, Vector3(0.0, 1.785, 0.05), Vector3(1.02, 0.0, 0.0)),
				_box(hide, Vector3(0.13, 0.09, 0.02), Vector3(0.0, 1.76, -0.075), Vector3(8.0, 0.0, 0.0))]
			for side: float in [-1.0, 1.0]:
				guard.append(_sphere(hide, 0.034, Vector3(side * 0.08, 1.728, 0.108), Vector3(0.55, 1.35, 1.25)))
				guard.append(_box(hide, Vector3(0.016, 0.11, 0.05), Vector3(side * 0.094, 1.745, 0.06), Vector3.ZERO))
			return guard
		"towel":
			var loop := TorusMesh.new()
			loop.inner_radius = 0.068
			loop.outer_radius = 0.12
			loop.rings = 16
			loop.ring_segments = 8
			var round_neck := _mesh(loop, cloth, Vector3(0.0, 1.57, 0.02), Vector3(18.0, 0.0, 0.0))
			round_neck.scale = Vector3(1.05, 0.85, 1.0)
			return ["spine_03", round_neck,
				_box(cloth, Vector3(0.085, 0.3, 0.014), Vector3(0.085, 1.43, 0.165), Vector3(-12.0, 0.0, 3.0)),
				_box(cloth, Vector3(0.085, 0.23, 0.014), Vector3(-0.085, 1.46, 0.16), Vector3(-12.0, 0.0, -3.0)),
				_box(dark, Vector3(0.086, 0.02, 0.016), Vector3(0.082, 1.31, 0.19), Vector3(-12.0, 0.0, 3.0)),
				_box(dark, Vector3(0.086, 0.02, 0.016), Vector3(-0.083, 1.37, 0.18), Vector3(-12.0, 0.0, -3.0))]
		"weight_belt":
			return ["spine_01",
				_ellipse_band(_cloth(color, 0.65), 0.184, 0.72, 0.095, Vector3(0.0, 1.135, 0.042), 3.0),
				_ellipse_band(_cloth(color.darkened(0.4), 0.7), 0.1855, 0.72, 0.03, Vector3(0.0, 1.135, 0.042), 3.0),
				_box(metal, Vector3(0.05, 0.06, 0.012), Vector3(0.0, 1.13, 0.176), Vector3(-3.0, 0.0, 0.0))]
	return []


static func _cloth(color: Color, roughness := 0.95) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color, 1.0)
	material.roughness = roughness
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


## Half a hoop of strap over the top of something: `radius`, stretched along
## the axis it runs in (`along`, x or z, has the stretch).
static func _arch(material: Material, radius: float, width: float, pos: Vector3, along: Vector3) -> MeshInstance3D:
	var way := along.normalized()
	var stretch := along.length()
	var side := Vector3.UP.cross(way)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 14
	for i in STEPS + 1:
		var angle := PI * i / STEPS
		var out := way * cos(angle) * radius * stretch + Vector3.UP * sin(angle) * radius * 1.06
		tool.set_normal(out.normalized())
		tool.add_vertex(out - side * width / 2.0)
		tool.set_normal(out.normalized())
		tool.add_vertex(out + side * width / 2.0)
	for i in STEPS:
		for index: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(i * 2 + index)
	var hoop := _mesh(tool.commit(), material.duplicate(), pos, Vector3.ZERO)
	(hoop.material_override as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return hoop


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

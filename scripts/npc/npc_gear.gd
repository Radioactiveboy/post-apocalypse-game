class_name NpcGear
extends RefCounted
## Small pieces of kit for NPCs, built from primitives (like the straw hat in
## GearVisuals) until there are real gear models, and fixed to the skeleton
## so they move with the body.
##
## Placements are written in the model's rest pose, in metres, facing +Z
## (the way glTF characters face): the top of the head is at about y 1.88,
## the eyes at y 1.745 and z 0.14, the back at z -0.1.

const KINDS: Array[String] = ["beanie", "cap", "hood_wrap", "headband", "goggles", "respirator", "scarf", "backpack", "satchel", "apron", "pauldron", "rebar_crown", "hair_bun", "spectacles"]


## Builds gear `kind` in `color` and fixes it to the right bone.
static func attach(skeleton: Skeleton3D, kind: String, color: Color) -> void:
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
	skeleton.add_child(attachment)
	# Turn rest-pose placements into the bone's own space.
	var to_bone := skeleton.get_bone_global_rest(bone).affine_inverse()
	var holder := Node3D.new()
	holder.transform = to_bone
	attachment.add_child(holder)
	for i in range(1, parts.size()):
		holder.add_child(parts[i])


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

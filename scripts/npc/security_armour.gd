class_name SecurityArmour
extends RefCounted
## Heavy corporate security plate for the Wesland guards: a thick orange
## cuirass over a dark undersuit, layered pauldrons, plated arms and legs,
## a power pack on the back, a shock maul on the hip and a full helmet with
## a smoked visor and a glowing sight slit. Built from primitives fixed to the
## skeleton (like NpcGear), so it moves with the body and costs no download.
##
## Placements are written in the survivor model's rest pose, in metres, facing
## +Z: pelvis y 1.015, chest y 1.24-1.5, shoulders x ±0.206 y 1.5, elbows
## x ±0.386 y 1.29, knees x ±0.157 y 0.538, eyes y 1.745 z 0.14. Limb plates
## are laid along the bone between two joints, so they fit however the rest
## pose holds the arms.

## Safety orange, scuffed.
const PLATE := Color(1.45, 0.62, 0.14)
## The dark rubberised trim and joints between plates.
const TRIM := Color(0.07, 0.07, 0.08)
const STEEL := Color(0.36, 0.36, 0.38)
## Hazard stripe yellow, and the visor's sight glow.
const HAZARD := Color(0.95, 0.72, 0.1)
const SIGHT := Color(1.0, 0.32, 0.08)
## Scan the plates are painted over (see GrimeMaterials).
const WORN_PAINT := "res://assets/kit/textures/concrete_wall_006"

## Joints in rest pose, from the skeleton (see the class notes).
const SHOULDER := Vector3(0.206, 1.496, 0.02)
const ELBOW := Vector3(0.386, 1.29, 0.022)
const WRIST := Vector3(0.525, 1.157, 0.22)
const HIP := Vector3(0.115, 1.006, -0.004)
const KNEE := Vector3(0.157, 0.538, 0.031)
const ANKLE := Vector3(0.205, 0.077, 0.013)


## Straps the whole suit onto `skeleton`. `stencil` is printed on the chest.
static func apply(skeleton: Skeleton3D, stencil := "WESLAND") -> void:
	if skeleton == null:
		return
	var plate := _plate(PLATE)
	var plate_dark := _plate(PLATE.darkened(0.25))
	var trim := _rubber(TRIM)
	var steel := _metal(STEEL)
	var hazard := _rubber(HAZARD)

	# Cuirass: a broad shell round the chest, a raised breastplate on the
	# front, a hazard stripe and the company stencil.
	_fix(skeleton, "spine_03", [
		_cylinder(plate, 0.215, 0.19, 0.34, Vector3(0.0, 1.35, -0.005), Vector3.ZERO, Vector3(1.3, 1.0, 0.82)),
		_sphere(plate_dark, 0.2, Vector3(0.0, 1.37, 0.05), Vector3(1.22, 0.95, 0.62)),
		_box(trim, Vector3(0.5, 0.035, 0.34), Vector3(0.0, 1.18, -0.005), Vector3.ZERO),
		_box(hazard, Vector3(0.2, 0.03, 0.02), Vector3(0.0, 1.27, 0.168), Vector3(-8.0, 0.0, 0.0)),
		_box(trim, Vector3(0.035, 0.031, 0.021), Vector3(-0.05, 1.27, 0.169), Vector3(-8.0, 0.0, 0.0)),
		_box(trim, Vector3(0.035, 0.031, 0.021), Vector3(0.05, 1.27, 0.169), Vector3(-8.0, 0.0, 0.0)),
		_stencil(stencil, Vector3(0.0, 1.43, 0.178), 0.0),
		# Power pack on the back, with two cooling fins.
		_box(trim, Vector3(0.3, 0.32, 0.12), Vector3(0.0, 1.33, -0.21), Vector3(4.0, 0.0, 0.0)),
		_box(plate, Vector3(0.32, 0.08, 0.13), Vector3(0.0, 1.45, -0.215), Vector3(4.0, 0.0, 0.0)),
		_box(steel, Vector3(0.025, 0.22, 0.05), Vector3(-0.09, 1.31, -0.29), Vector3(4.0, 0.0, 0.0)),
		_box(steel, Vector3(0.025, 0.22, 0.05), Vector3(0.09, 1.31, -0.29), Vector3(4.0, 0.0, 0.0)),
		_box(_glow(HAZARD, 1.5), Vector3(0.05, 0.02, 0.01), Vector3(0.0, 1.22, -0.275), Vector3(4.0, 0.0, 0.0)),
	])
	# A high collar standing round the neck, so the helmet sits into it.
	_fix(skeleton, "neck_01", [
		_cylinder(trim, 0.115, 0.16, 0.1, Vector3(0.0, 1.575, 0.0), Vector3(-6.0, 0.0, 0.0), Vector3(1.1, 1.0, 1.0)),
	])
	# Banded plates over the belly, and a heavy belt with pouches.
	_fix(skeleton, "spine_01", [
		_cylinder(plate, 0.18, 0.17, 0.08, Vector3(0.0, 1.13, 0.0), Vector3.ZERO, Vector3(1.25, 1.0, 0.85)),
		_cylinder(trim, 0.172, 0.172, 0.025, Vector3(0.0, 1.085, 0.0), Vector3.ZERO, Vector3(1.25, 1.0, 0.85)),
	])
	_fix(skeleton, "pelvis", [
		_cylinder(trim, 0.19, 0.19, 0.07, Vector3(0.0, 1.03, 0.0), Vector3.ZERO, Vector3(1.2, 1.0, 0.85)),
		_box(steel, Vector3(0.08, 0.05, 0.02), Vector3(0.0, 1.03, 0.165), Vector3.ZERO),
		_box(trim, Vector3(0.08, 0.1, 0.06), Vector3(0.15, 1.0, 0.12), Vector3(0.0, 30.0, 0.0)),
		_box(trim, Vector3(0.08, 0.1, 0.06), Vector3(0.0, 1.0, -0.17), Vector3.ZERO),
		# Tassets over the front of the thighs.
		_box(plate, Vector3(0.16, 0.17, 0.03), Vector3(0.12, 0.9, 0.14), Vector3(-10.0, 0.0, 6.0)),
		_box(plate, Vector3(0.16, 0.17, 0.03), Vector3(-0.12, 0.9, 0.14), Vector3(-10.0, 0.0, -6.0)),
		# Shock maul hung on the right hip, head down.
		_cylinder(trim, 0.018, 0.018, 0.42, Vector3(-0.245, 0.86, 0.02), Vector3(0.0, 0.0, -6.0), Vector3.ONE),
		_cylinder(steel, 0.04, 0.04, 0.11, Vector3(-0.252, 0.66, 0.02), Vector3(0.0, 0.0, -6.0), Vector3.ONE),
		_cylinder(_glow(Color(0.4, 0.7, 1.0), 2.0), 0.03, 0.03, 0.02, Vector3(-0.255, 0.6, 0.02), Vector3(0.0, 0.0, -6.0), Vector3.ONE),
	])

	for side: float in [1.0, -1.0]:
		var suffix := "_l" if side > 0.0 else "_r"
		var flip := Vector3(side, 1.0, 1.0)
		var shoulder := SHOULDER * flip
		var elbow := ELBOW * flip
		var wrist := WRIST * flip
		var hip := HIP * flip
		var knee := KNEE * flip
		var ankle := ANKLE * flip
		# Pauldron: a big dome over the shoulder and two lames below it.
		var out := (elbow - shoulder).normalized()
		_fix(skeleton, "upperarm" + suffix, [
			_sphere(plate, 0.135, shoulder + Vector3(side * 0.03, 0.03, 0.0), Vector3(1.0, 0.7, 1.08), true),
			_sphere(trim, 0.137, shoulder + Vector3(side * 0.03, 0.025, 0.0), Vector3(1.0, 0.12, 1.08), true),
			_segment(plate_dark, shoulder + out * 0.05, shoulder + out * 0.1, 0.1, 0.095),
			_segment(plate, shoulder + out * 0.1, shoulder + out * 0.15, 0.093, 0.088),
			_segment(trim, shoulder + out * 0.15, elbow - out * 0.05, 0.068, 0.064),
			_sphere(trim, 0.055, elbow, Vector3.ONE),
		])
		# Vambrace: a plated forearm tapering to the wrist.
		var fore := wrist - elbow
		_fix(skeleton, "lowerarm" + suffix, [
			_segment(plate, elbow + fore * 0.15, elbow + fore * 0.78, 0.08, 0.066),
			_segment(trim, elbow + fore * 0.78, elbow + fore * 0.88, 0.058, 0.055),
		])
		# Thigh plate and a knee cop.
		var thigh := knee - hip
		_fix(skeleton, "thigh" + suffix, [
			_segment(plate, hip + thigh * 0.28, hip + thigh * 0.86, 0.125, 0.105),
			_segment(trim, hip + thigh * 0.12, hip + thigh * 0.28, 0.122, 0.122),
		])
		# Greave down the shin, knee cop riding on top of it.
		var shin := ankle - knee
		_fix(skeleton, "calf" + suffix, [
			_sphere(plate_dark, 0.068, knee + Vector3(0.0, 0.0, 0.08), Vector3(1.0, 0.95, 0.55)),
			_segment(plate, knee + shin * 0.12, knee + shin * 0.66, 0.098, 0.085),
			_segment(trim, knee + shin * 0.66, knee + shin * 0.72, 0.088, 0.088),
		])
		# Armoured cuffs over the gloves.
		_fix(skeleton, "hand" + suffix, [
			_segment(trim, wrist - fore.normalized() * 0.02, wrist + fore.normalized() * 0.03, 0.05, 0.05),
		])

	# Helmet: a full shell over the head, a smoked visor with a sight slit,
	# a jaw guard, ear housings and a short antenna.
	_fix(skeleton, "head", [
		_sphere(plate, 0.145, Vector3(0.0, 1.74, 0.025), Vector3(1.0, 1.12, 1.14)),
		# Wrap-round smoked visor under a brow band, the sight slit across it.
		_sphere(_visor(), 0.134, Vector3(0.0, 1.735, 0.06), Vector3(1.06, 0.48, 1.06)),
		_cylinder(plate_dark, 0.146, 0.146, 0.02, Vector3(0.0, 1.795, 0.028), Vector3(-6.0, 0.0, 0.0), Vector3(1.01, 1.0, 1.15)),
		_box(_glow(SIGHT, 3.0), Vector3(0.16, 0.008, 0.01), Vector3(0.0, 1.742, 0.195), Vector3.ZERO),
		# Jaw guard with a breathing grille.
		_sphere(trim, 0.1, Vector3(0.0, 1.652, 0.085), Vector3(1.05, 0.62, 0.95)),
		_box(steel, Vector3(0.07, 0.04, 0.012), Vector3(0.0, 1.645, 0.175), Vector3(10.0, 0.0, 0.0)),
		# Ear housings, a crest ridge front to back, and an antenna.
		_cylinder(trim, 0.045, 0.045, 0.05, Vector3(0.145, 1.72, 0.02), Vector3(0.0, 0.0, 90.0), Vector3.ONE),
		_cylinder(trim, 0.045, 0.045, 0.05, Vector3(-0.145, 1.72, 0.02), Vector3(0.0, 0.0, 90.0), Vector3.ONE),
		_box(trim, Vector3(0.03, 0.025, 0.22), Vector3(0.0, 1.9, -0.005), Vector3(-6.0, 0.0, 0.0)),
		_cylinder(steel, 0.004, 0.004, 0.16, Vector3(-0.155, 1.81, -0.01), Vector3(-12.0, 0.0, 0.0), Vector3.ONE),
	])


## Fixes `parts`, placed in rest-pose space, to a bone (like NpcGear.attach).
static func _fix(skeleton: Skeleton3D, bone_name: String, parts: Array) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "Armour" + bone_name.to_pascal_case()
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.transform = skeleton.get_bone_global_rest(bone).affine_inverse()
	attachment.add_child(holder)
	for part: Node3D in parts:
		holder.add_child(part)


## Painted plate, stained and grimy: a stained concrete scan tinted, mapped
## in each piece's own space so the grime rides along as he moves.
static func _plate(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	var base := WORN_PAINT + "/" + WORN_PAINT.get_file()
	material.albedo_color = color
	material.albedo_texture = load(base + "_diff.jpg")
	material.normal_enabled = true
	material.normal_texture = load(base + "_nor_gl.jpg")
	material.normal_scale = 0.3
	material.roughness = 0.7
	material.metallic = 0.15
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 1.5
	return material


static func _rubber(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material


static func _metal(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.8
	material.roughness = 0.35
	return material


static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


## Smoked, glossy and nearly black, with a faint amber sheen.
static func _visor() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.03, 0.03, 0.035)
	material.metallic = 0.6
	material.roughness = 0.06
	material.emission_enabled = true
	material.emission = Color(0.25, 0.08, 0.02)
	material.emission_energy_multiplier = 0.4
	return material


## The company name in stencil letters, flat on the armour.
static func _stencil(text: String, pos: Vector3, tilt_deg: float) -> Label3D:
	var label := Label3D.new()
	label.name = "Stencil"
	label.text = text
	label.font_size = 40
	label.pixel_size = 0.0016
	label.outline_size = 0
	label.modulate = Color(0.06, 0.06, 0.06, 0.9)
	label.shaded = true
	label.double_sided = false
	label.position = pos
	label.rotation_degrees = Vector3(tilt_deg, 0.0, 0.0)
	return label


static func _mesh(mesh: Mesh, material: Material, pos: Vector3, rotation_deg: Vector3, scale_by := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	instance.rotation_degrees = rotation_deg
	instance.scale = scale_by
	return instance


static func _box(material: Material, size: Vector3, pos: Vector3, rotation_deg: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, material, pos, rotation_deg)


static func _cylinder(material: Material, top: float, bottom: float, height: float, pos: Vector3, rotation_deg: Vector3, scale_by: Vector3) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	cylinder.radial_segments = 18
	cylinder.rings = 1
	return _mesh(cylinder, material, pos, rotation_deg, scale_by)


## A tapered tube from `a` (radius `ra`) to `b` (radius `rb`).
static func _segment(material: Material, a: Vector3, b: Vector3, ra: float, rb: float) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = rb
	cylinder.bottom_radius = ra
	cylinder.height = a.distance_to(b)
	cylinder.radial_segments = 16
	cylinder.rings = 1
	var instance := MeshInstance3D.new()
	instance.mesh = cylinder
	instance.material_override = material
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	instance.transform = Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5)
	return instance


static func _sphere(material: Material, radius: float, pos: Vector3, squash: Vector3, dome := false) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * (1.0 if dome else 2.0)
	sphere.is_hemisphere = dome
	sphere.radial_segments = 32
	sphere.rings = 16
	return _mesh(sphere, material, pos, Vector3.ZERO, squash)

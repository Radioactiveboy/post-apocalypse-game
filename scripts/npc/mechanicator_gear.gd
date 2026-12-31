class_name MechanicatorGear
extends RefCounted
## What Jakob's Boyz have on over their clothes (BoyzLook), from when they were
## Mechanicators and kept the block running: welding masks, cutting gear,
## tools and shoulder plates cut out of machinery. And what Jakob's had made
## of the same: a helmet, shoulders and a boiler, over plate (SecurityArmour's
## "jakob").
##
## The models are PATHS, built where they're worn by
## tools/character/mechanicators.py. NpcGear puts these on like any other
## gear; the colour given is multiplied into the paint.

const PATHS: Array[String] = ["res://assets/characters/mechanicators.glb", "res://assets/characters/jakob_armour.glb"]
const PLATE := "jakob_plate"
## How a piece goes on: as it was built, pushed up on the mask's hinge, or
## turned over to do the other side.
enum Set {WORN, UP, OVER}
## kind -> the meshes it's made of, each with the bone it rides on and how.
const KINDS := {
	"weld_mask": [["weld_band", "head", Set.WORN], ["weld_mask", "head", Set.WORN]],
	"weld_mask_up": [["weld_band", "head", Set.WORN], ["weld_mask", "head", Set.UP]],
	"weld_plate": [["weld_band", "head", Set.WORN], ["weld_plate", "head", Set.WORN]],
	"weld_plate_up": [["weld_band", "head", Set.WORN], ["weld_plate", "head", Set.UP]],
	"torch_rig": [["torch_rig", "spine_03", Set.WORN]],
	"tool_belt": [["tool_belt", "pelvis", Set.WORN]],
	"cog_pad": [["cog_pad", "clavicle_l", Set.WORN]],
	"jakob_helm": [["jakob_helm", "head", Set.WORN]],
	"jakob_pads": [["jakob_pad_l", "clavicle_l", Set.WORN], ["jakob_pad_r", "clavicle_r", Set.WORN]],
	"jakob_pack": [["jakob_pack", "spine_03", Set.WORN]],
	# Armour out of the scrap bin (BoyzLook.SCRAP). Which ones is luck.
	"chest_sign": [["chest_sign", "spine_03", Set.WORN]],
	"chest_boiler": [["chest_boiler", "spine_03", Set.WORN]],
	"chest_grate": [["chest_grate", "spine_03", Set.WORN]],
	"arm_pipe_l": [["arm_pipe", "lowerarm_l", Set.WORN]],
	"arm_pipe_r": [["arm_pipe", "lowerarm_r", Set.OVER]],
	"arm_rebar_l": [["arm_rebar", "lowerarm_l", Set.WORN]],
	"arm_rebar_r": [["arm_rebar", "lowerarm_r", Set.OVER]],
	"arm_plate_l": [["arm_plate", "lowerarm_l", Set.WORN]],
	"arm_plate_r": [["arm_plate", "lowerarm_r", Set.OVER]],
	"shin_plate_l": [["shin_plate", "calf_l", Set.WORN]],
	"shin_plate_r": [["shin_plate", "calf_r", Set.OVER]],
	"shin_tread_l": [["shin_tread", "calf_l", Set.WORN]],
	"shin_tread_r": [["shin_tread", "calf_r", Set.OVER]],
	"pad_tread": [["pad_tread", "clavicle_r", Set.WORN]],
	"jakob_front": [["jakob_chest", "spine_03", Set.WORN], ["jakob_belly", "spine_01", Set.WORN]],
	"jakob_limbs": [
		["jakob_belt", "pelvis", Set.WORN],
		["jakob_thigh", "thigh_l", Set.WORN], ["jakob_thigh", "thigh_r", Set.OVER],
		["jakob_arm", "lowerarm_l", Set.WORN], ["jakob_arm", "lowerarm_r", Set.OVER],
		["jakob_shin", "calf_l", Set.WORN], ["jakob_shin", "calf_r", Set.OVER],
	],
	PLATE: [],
}
## The masks' hinge, over the ears (rest pose), and how far up they push.
const HINGE := Vector3(0.0, 1.775, 0.004)
const PUSHED_UP := -72.0
## The pieces are built round an ordinary man. How much more room the big
## bodies (BodyShape) need: across, away from a line through the first point
## along the second; or every way, if there's no line.
const ROOM := {
	"cog_pad": [Vector3(0.17, 1.47, 0.0), Vector3.ZERO, 0.34],
	"pad_tread": [Vector3(-0.17, 1.46, 0.0), Vector3.ZERO, 0.28],
	"chest_": [Vector3.ZERO, Vector3.UP, 0.27],
	"arm_": [Vector3(0.3862, 1.29, 0.0215), Vector3(0.1393, -0.133, 0.198), 0.42],
	"shin_": [Vector3(0.157, 0.538, 0.031), Vector3(0.048, -0.461, -0.018), 0.24],
}
const BIG := {"body-bruiser": 1.0, "body-heavy": 0.7}

## What burns behind Jakob's faceplate and in his boiler.
const FIRE := Color(0.08, 1.0, 0.5)
const COALS := Color(1.0, 0.36, 0.08)

## On each piece: [mesh, turned over, where it goes on an ordinary man].
const WORN_AT := &"mechanicator_worn_at"

static var _meshes := {}


static func has(kind: String) -> bool:
	return KINDS.has(kind)


static func attach(skeleton: Skeleton3D, kind: String, color: Color) -> void:
	if kind == PLATE:
		var plates := SecurityArmour.plates_on(skeleton, "jakob")
		if plates:
			plates.set_meta(NpcGear.META, true)
		return
	for part: Array in KINDS[kind]:
		var bone := skeleton.find_bone(part[1])
		var piece := _piece(part[0], color, part[2] == Set.OVER)
		if bone == -1 or piece == null:
			continue
		var on := BoneAttachment3D.new()
		on.name = String(part[0]).to_pascal_case()
		on.bone_name = part[1]
		on.set_meta(NpcGear.META, true)
		skeleton.add_child(on)
		var worn := Transform3D.IDENTITY
		if part[2] == Set.UP:
			worn = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(PUSHED_UP)), HINGE).translated_local(-HINGE)
		on.set_meta(WORN_AT, [part[0], part[2] == Set.OVER, worn])
		piece.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * worn
		on.add_child(piece)
		if part[0] == "jakob_helm":
			_eyes(piece)
		elif part[0] == "jakob_pack":
			_stacks(piece)


## Lets it all out for whoever's wearing it. `shapes` is BodyShape.of().
static func fit(skeleton: Skeleton3D, shapes: Dictionary) -> void:
	var big := 0.0
	for shape: String in BIG:
		big += float(shapes.get(shape, 0.0)) * float(BIG[shape])
	for on in skeleton.get_children():
		if not on.has_meta(WORN_AT):
			continue
		var how: Array = on.get_meta(WORN_AT)
		for start: String in ROOM:
			if not (how[0] as String).begins_with(start):
				continue
			var from: Vector3 = ROOM[start][0]
			var line: Vector3 = (ROOM[start][1] as Vector3).normalized()
			if how[1]:
				from.x = -from.x
				line.x = -line.x
			var more: float = ROOM[start][2] * big
			var grown := Basis(Vector3.RIGHT * (1.0 + more) - line * line.x * more, Vector3.UP * (1.0 + more) - line * line.y * more, Vector3.BACK * (1.0 + more) - line * line.z * more)
			var bone := skeleton.find_bone((on as BoneAttachment3D).bone_name)
			(on.get_child(0) as Node3D).transform = skeleton.get_bone_global_rest(bone).affine_inverse() * Transform3D(grown, from - grown * from) * (how[2] as Transform3D)


static func _piece(item: String, color: Color, over := false) -> MeshInstance3D:
	if _meshes.is_empty():
		for path in PATHS:
			var scene := (load(path) as PackedScene).instantiate()
			for node in scene.find_children("*", "MeshInstance3D", true, false):
				_meshes[String(node.name)] = (node as MeshInstance3D).mesh
			scene.free()
	if not _meshes.has(item):
		push_warning("MechanicatorGear: no " + item)
		return null
	var piece := MeshInstance3D.new()
	piece.name = "Piece"
	piece.mesh = _meshes[item]
	if over:
		var other := item + "_over"
		if not _meshes.has(other):
			_meshes[other] = _turned_over(piece.mesh)
		piece.mesh = _meshes[other]
	if color != Color.WHITE:
		for s in piece.mesh.get_surface_count():
			var paint := piece.mesh.surface_get_material(s).duplicate() as BaseMaterial3D
			paint.albedo_color = color
			piece.set_surface_override_material(s, paint)
	return piece


## The same mesh for the other side of the body. Made rather than scaled by -1,
## which leaves it inside out on a bone.
static func _turned_over(mesh: Mesh) -> ArrayMesh:
	var turned := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for i in points.size():
			points[i].x = -points[i].x
			normals[i].x = -normals[i].x
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays[Mesh.ARRAY_TANGENT] != null:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i in range(0, tangents.size(), 4):
				tangents[i] = -tangents[i]
				tangents[i + 3] = -tangents[i + 3]
			arrays[Mesh.ARRAY_TANGENT] = tangents
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, corners.size(), 3):
			var second := corners[i + 1]
			corners[i + 1] = corners[i + 2]
			corners[i + 2] = second
		arrays[Mesh.ARRAY_INDEX] = corners
		turned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		turned.surface_set_material(s, mesh.surface_get_material(s))
	return turned


## Two slits, low in the middle, lit from behind (mechanicators.py's prow()).
static func _eyes(helm: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var rows: Array[PackedVector3Array] = [[], []]
		for k in 7:
			var t := k / 6.0
			var u := lerpf(0.14, 0.68, t)
			rows[0].append(_prow(side * u, lerpf(1.7245, 1.7525, t)))
			rows[1].append(_prow(side * u, lerpf(1.7165, 1.7345, t)))
		for k in 6:
			for corner: Vector3 in [rows[0][k], rows[0][k + 1], rows[1][k], rows[0][k + 1], rows[1][k + 1], rows[1][k]]:
				tool.add_vertex(corner)
	tool.generate_normals()
	var eyes := MeshInstance3D.new()
	eyes.name = "Eyes"
	eyes.mesh = tool.commit()
	var lit := SecurityArmour._glow(FIRE, 0.45)
	lit.cull_mode = BaseMaterial3D.CULL_DISABLED
	eyes.material_override = lit
	eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	helm.add_child(eyes)


static func _prow(u: float, y: float) -> Vector3:
	var drop := (1.79 - y) / 0.2
	var wide := 0.136 - 0.038 * pow(maxf(drop, 0.0), 1.6)
	return Vector3(u * wide, y, 0.214 + 0.012 * sin(clampf(drop, 0.0, 1.0) * PI) - pow(absf(u), 1.35) * 0.125 - 0.012 * drop + 0.0165)


## Coals down both stacks, and a bit of smoke off them.
static func _stacks(pack: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var top := Vector3(side * 0.1435, 1.8, -0.2965)
		pack.add_child(SecurityArmour._cylinder(SecurityArmour._glow(COALS, 2.6), 0.023, 0.023, 0.004, top, Vector3(-4.0, 0.0, side * -2.8)))
		var smoke := CPUParticles3D.new()
		smoke.name = "Smoke"
		smoke.amount = 10
		smoke.lifetime = 1.7
		smoke.local_coords = false
		smoke.position = top + Vector3.UP * 0.04
		smoke.direction = Vector3.UP
		smoke.spread = 9.0
		smoke.gravity = Vector3(0.0, 0.25, 0.0)
		smoke.initial_velocity_min = 0.25
		smoke.initial_velocity_max = 0.45
		smoke.scale_amount_min = 0.7
		smoke.scale_amount_max = 1.3
		var swell := Curve.new()
		swell.add_point(Vector2(0.0, 0.25))
		swell.add_point(Vector2(1.0, 1.0))
		smoke.scale_amount_curve = swell
		var fade := Gradient.new()
		fade.set_color(0, Color(0.1, 0.1, 0.1, 0.4))
		fade.set_color(1, Color(0.16, 0.16, 0.16, 0.0))
		smoke.color_ramp = fade
		smoke.mesh = _puff()
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pack.add_child(smoke)


static func _puff() -> QuadMesh:
	var soft := GradientTexture2D.new()
	soft.width = 32
	soft.height = 32
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var material := StandardMaterial3D.new()
	material.albedo_texture = soft
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	quad.material = material
	return quad

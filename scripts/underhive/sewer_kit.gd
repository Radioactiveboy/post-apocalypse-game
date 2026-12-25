class_name SewerKit
extends RefCounted
## What the sewers under the hive are built of (Sewers): old engineering
## brick swept into vaults, slime at the waterline, the water itself, iron
## rails and rungs, wall lamps and the fungus that grows where there aren't
## any. The brick and slime are painted by tools/underhive/textures.py, the
## sounds by tools/audio/sewer_sounds.py.
##
## Long pieces are built in stretches of STRETCH metres, so no one mesh is lit
## by more lamps than the web renderer allows.

const TEXTURES := "res://assets/kit/textures/sewer_brick/"
const SOUNDS := "res://assets/audio/sewer/%s.ogg"
const STRETCH := 8.0
## The physics layer only the player bumps into: the camera and the rats
## ignore it (see Player.ENEMY_LAYER).
const PLAYER_ONLY := 2
const SODIUM := Color(1.0, 0.66, 0.32)
const RED := Color(1.0, 0.13, 0.06)
const GLOWCAP := Color(0.2, 0.9, 0.62)

static var _made := {}


# --- Materials ---------------------------------------------------------------------

## Brick, by a mesh's own UVs in metres.
static func brick(tint := Color(0.86, 0.84, 0.82)) -> StandardMaterial3D:
	var key := "brick_" + tint.to_html()
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		var arm: Texture2D = load(TEXTURES + "sewer_brick_arm.jpg")
		material.albedo_texture = load(TEXTURES + "sewer_brick_diff.jpg")
		material.albedo_color = tint
		material.normal_enabled = true
		material.normal_texture = load(TEXTURES + "sewer_brick_nor_gl.jpg")
		material.ao_enabled = true
		material.ao_texture = arm
		material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.roughness_texture = arm
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		material.uv1_scale = Vector3.ONE / 2.0
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_made[key] = material
	return _made[key]


static func stone() -> StandardMaterial3D:
	return GrimeMaterials.dirty_concrete(Color(0.38, 0.39, 0.34))


static func iron() -> StandardMaterial3D:
	return GrimeMaterials.rusted_metal(Color(0.66, 0.58, 0.52))


static func _tide_material() -> StandardMaterial3D:
	if not _made.has("tide"):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load("res://assets/kit/decals/sewer_tide.png")
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.22
		material.render_priority = 1
		_made["tide"] = material
	return _made["tide"]


## A new one each time: the level changes how it looks as it drains.
static func water_material(flow := Vector2(0.35, 0.0), foam := 0.5) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://shaders/sewer_water.gdshader")
	material.set_shader_parameter("ripples", load(TEXTURES + "sewer_water_nor.jpg"))
	material.set_shader_parameter("flow", flow)
	material.set_shader_parameter("foam", foam)
	return material


# --- Brickwork -----------------------------------------------------------------------

## An arch for sweep(): out to `half` either side, straight up to `spring`
## from `foot`, then over in a curve `rise` higher.
static func arch(half: float, spring: float, rise: float, foot := 0.0, steps := 16) -> PackedVector2Array:
	var points := PackedVector2Array()
	if spring > foot:
		points.append(Vector2(half, foot))
	for i in steps + 1:
		var a := PI * i / steps
		points.append(Vector2(cos(a) * half, spring + sin(a) * rise))
	if spring > foot:
		points.append(Vector2(-half, foot))
	return points


## Draws `profile` (x is across, along the frame's Z; y is up) out along the
## frame's X from `from` to `to`, seen from inside.
static func sweep(parent: Node3D, frame: Transform3D, from: float, to: float, profile: PackedVector2Array, material: Material, node_name: String) -> void:
	var normals := PackedVector2Array()
	for i in profile.size():
		var way := profile[mini(i + 1, profile.size() - 1)] - profile[maxi(i - 1, 0)]
		normals.append(Vector2(-way.y, way.x).normalized())
	var around := PackedFloat32Array([0.0])
	for i in range(1, profile.size()):
		around.append(around[i - 1] + profile[i].distance_to(profile[i - 1]))
	var faces := PackedVector3Array()
	var count := ceili((to - from) / STRETCH)
	for s in count:
		var a := lerpf(from, to, float(s) / count)
		var b := lerpf(from, to, float(s + 1) / count)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in profile.size() - 1:
			for corner: Array in [[a, i], [b, i], [b, i + 1], [a, i], [b, i + 1], [a, i + 1]]:
				var k: int = corner[1]
				st.set_normal((frame.basis * Vector3(0.0, normals[k].y, normals[k].x)).normalized())
				st.set_uv(Vector2(corner[0], -around[k]))
				var at := frame * Vector3(corner[0], profile[k].y, profile[k].x)
				st.add_vertex(at)
				faces.append(at)
		st.generate_tangents()
		var piece := MeshInstance3D.new()
		piece.name = "%s%d" % [node_name, s]
		piece.mesh = st.commit()
		piece.material_override = material
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(piece)
	var body := StaticBody3D.new()
	body.name = node_name + "Collision"
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


## A brick rib standing `deep` proud of an arch, from `from` to `to` along it.
static func rib(batch: MeshBatch, frame: Transform3D, from: float, to: float, profile: PackedVector2Array, deep: float) -> void:
	var material := brick(Color(0.66, 0.62, 0.6))
	var middle := Vector2.ZERO
	for p in profile:
		middle += p / profile.size()
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var out := Vector2(-(b - a).y, (b - a).x).normalized() * deep
		var a_in := a + out
		var b_in := b + out
		var at := func(x: float, p: Vector2) -> Vector3: return Vector3(x, p.y, p.x)
		batch.triangle(material, at.call(from, a_in), at.call(to, b_in), at.call(to, a_in), frame)
		batch.triangle(material, at.call(from, a_in), at.call(from, b_in), at.call(to, b_in), frame)
		batch.triangle(material, at.call(to, a), at.call(to, b_in), at.call(to, b), frame)
		batch.triangle(material, at.call(to, a), at.call(to, a_in), at.call(to, b_in), frame)
		batch.triangle(material, at.call(from, a), at.call(from, b), at.call(from, b_in), frame)
		batch.triangle(material, at.call(from, a), at.call(from, b_in), at.call(from, a_in), frame)


## Fills in between an arch and the square hole it sits in: `half` and `top`
## of the hole, in the frame's YZ plane at `x`, seen from both sides.
static func arch_face(batch: MeshBatch, frame: Transform3D, x: float, profile: PackedVector2Array, half: float, top: float) -> void:
	var material := brick()
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		var pieces: Array = []
		if is_equal_approx(a.x, b.x):  # Straight up the side.
			var edge := signf(a.x) * half
			pieces.append([Vector3(x, a.y, a.x), Vector3(x, b.y, b.x), Vector3(x, b.y, edge), Vector3(x, a.y, edge)])
		else:
			pieces.append([Vector3(x, a.y, a.x), Vector3(x, b.y, b.x), Vector3(x, top, b.x), Vector3(x, top, a.x)])
		for p: Array in pieces:
			for flip in 2:
				var c := [p[0], p[1], p[2], p[3]]
				if flip:
					c.reverse()
				batch.triangle(material, c[0], c[1], c[2], frame)
				batch.triangle(material, c[0], c[2], c[3], frame)
	# Over the haunches, out to the hole's sides.
	var spring := 0.0
	for p in profile:
		if absf(absf(p.x) - absf(profile[0].x)) < 0.001:
			spring = maxf(spring, p.y)
	var wide := half - absf(profile[0].x)
	if wide > 0.01:
		for s: float in [-1.0, 1.0]:
			batch.box(material, Vector3(0.02, top - spring, wide), frame * Transform3D(Basis.IDENTITY, Vector3(x, (top + spring) / 2.0, s * (half - wide / 2.0))), false)


## A wall `thick` metres deep standing along X from `from` to `to`, its face at
## `z` and its back `thick` away on the side `back` points to. `holes` are
## Rect2(left, bottom, width, height).
static func wall_x(batch: MeshBatch, from: float, to: float, z: float, back: float, bottom: float, top: float, holes: Array[Rect2] = [], thick := 1.0, tint := Color(0.86, 0.84, 0.82)) -> void:
	var material := brick(tint)
	var mid := z + back * thick / 2.0
	var cuts: Array[float] = [from, to]
	for hole in holes:
		cuts.append_array([hole.position.x, hole.end.x])
	var x := from
	while x + STRETCH / 2.0 < to:
		x += STRETCH / 2.0
		if holes.all(func(hole: Rect2) -> bool: return x < hole.position.x - 0.5 or x > hole.end.x + 0.5):
			cuts.append(x)
	cuts.sort()
	for i in cuts.size() - 1:
		var a := cuts[i]
		var b := cuts[i + 1]
		if b - a < 0.01:
			continue
		var gap := Vector2(top, top)
		for hole in holes:
			if hole.has_point(Vector2((a + b) / 2.0, hole.get_center().y)):
				gap = Vector2(hole.position.y, hole.end.y)
		if gap.x > bottom:
			batch.box_at(material, Vector3(b - a, gap.x - bottom, thick), Vector3((a + b) / 2.0, (gap.x + bottom) / 2.0, mid))
		if gap.y < top:
			batch.box_at(material, Vector3(b - a, top - gap.y, thick), Vector3((a + b) / 2.0, (top + gap.y) / 2.0, mid))


## A stone surround for a doorway in a wall_x() wall.
static func surround(batch: MeshBatch, x: float, z: float, wide: float, high: float, out: float) -> void:
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(stone(), Vector3(0.28, high, 0.16), Transform3D(Basis.IDENTITY, Vector3(x + s * (wide / 2.0 + 0.1), high / 2.0, z + out * 0.04)), 0.02, false)
	batch.bevel_box(stone(), Vector3(wide + 0.7, 0.34, 0.2), Transform3D(Basis.IDENTITY, Vector3(x, high + 0.15, z + out * 0.04)), 0.02, false)


## The band the water left on a wall: `line` is the waterline's height, on a
## face at `z` that looks along `out`.
static func tide(parent: Node3D, from: float, to: float, z: float, out: float, line: float, tall := 2.0) -> void:
	var count := ceili((to - from) / STRETCH)
	for i in count:
		var a := lerpf(from, to, float(i) / count)
		var b := lerpf(from, to, float(i + 1) / count)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var high := line + 0.16 * tall
		var corners: Array = [[a, high], [b, high], [b, high - tall], [a, high - tall]]
		for k: int in ([0, 1, 2, 0, 2, 3] if out > 0.0 else [0, 2, 1, 0, 3, 2]):
			st.set_normal(Vector3(0.0, 0.0, out))
			st.set_uv(Vector2(corners[k][0] / 4.0, (high - corners[k][1]) / tall))
			st.add_vertex(Vector3(corners[k][0], corners[k][1], z + out * 0.012))
		var strip := MeshInstance3D.new()
		strip.name = "Tide"
		strip.mesh = st.commit()
		strip.material_override = _tide_material()
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(strip, true)


# --- Iron ----------------------------------------------------------------------------

## A handrail along the edge of a drop, from one point on the floor to
## another: waist high to everyone, and a wall to the player, so nobody goes over.
static func rail(parent: Node3D, batch: MeshBatch, from: Vector3, to: Vector3) -> void:
	var way := to - from
	var length := way.length()
	if length < 0.1:
		return
	var posts := maxi(ceili(length / 1.7), 1)
	for i in posts + 1:
		var foot := from.lerp(to, float(i) / posts)
		batch.rod(iron(), 0.035, foot, foot + Vector3.UP * 1.05)
	for y: float in [0.55, 1.05]:
		batch.rod(iron(), 0.028, from + Vector3.UP * y, to + Vector3.UP * y, true)
	batch.add_solid(Vector3(absf(way.x) + 0.08, 1.05, absf(way.z) + 0.08), Transform3D(Basis.IDENTITY, (from + to) / 2.0 + Vector3.UP * 0.525))
	keep_back(parent, from, to)


## Stops the player, and nothing else, along a line.
static func keep_back(parent: Node3D, from: Vector3, to: Vector3) -> StaticBody3D:
	var way := to - from
	var wall := Scenery.blocker(parent, Vector3(absf(way.x) + 0.12, 5.0, absf(way.z) + 0.12), (from + to) / 2.0 + Vector3.UP * 2.5)
	wall.collision_layer = PLAYER_ONLY
	wall.collision_mask = 0
	return wall


## Rungs up a wall at `foot`, `out` being the way off the wall.
static func rungs(batch: MeshBatch, foot: Vector3, out: Vector3, high: float, wide := 0.44) -> void:
	var side := out.cross(Vector3.UP).normalized() * wide / 2.0
	var y := 0.3
	while y < high:
		var at := foot + Vector3.UP * y
		batch.rod(iron(), 0.016, at - side + out * 0.17, at + side + out * 0.17, true)
		for s: float in [-1.0, 1.0]:
			batch.rod(iron(), 0.016, at + side * s, at + side * s + out * 0.17, true)
		y += 0.31


## A lamp in a wire cage on a wall. `rot_y_deg` is the way it faces.
static func lamp(parent: Node3D, pos: Vector3, rot_y_deg: float, color := SODIUM, energy := 2.4, reach := 9.0, kind := PracticalLight.Kind.STEADY) -> void:
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)), pos)
	var bulb := MegablockKit.glow(color, 3.5).duplicate() as StandardMaterial3D
	var dark := FurnitureKit.black_iron()
	var batch := MeshBatch.new()
	batch.bevel_box(dark, Vector3(0.3, 0.42, 0.08), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.04)), 0.02, false)
	batch.bevel_box(bulb, Vector3(0.16, 0.26, 0.1), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.12)), 0.04, false)
	for x: float in [-0.11, 0.0, 0.11]:
		batch.rod(dark, 0.008, frame * Vector3(x, -0.18, 0.19), frame * Vector3(x, 0.18, 0.19))
	for y: float in [-0.17, 0.0, 0.17]:
		batch.rod(dark, 0.008, frame * Vector3(-0.12, y, 0.19), frame * Vector3(0.12, y, 0.19))
	batch.rod(dark, 0.02, frame * Vector3(0.0, 0.2, 0.04), frame * Vector3(0.0, 0.9, 0.04))
	batch.build(parent, "Lamp", false)
	if energy <= 0.0:
		bulb.emission_energy_multiplier = 0.0
		bulb.albedo_color = Color(0.12, 0.1, 0.08)
		return
	var light := OmniLight3D.new()
	light.name = "LampLight"
	light.light_color = color
	light.light_energy = energy * 1.7
	light.omni_range = reach
	light.position = frame * Vector3(0.0, 0.0, 0.55)
	parent.add_child(PracticalLight.make(light, kind, bulb))


## A soft light with no lamp to it: what bounces off wet brick, so that the
## dark between the lamps still has a shape.
static func fill(parent: Node3D, pos: Vector3, energy: float, reach: float, color := Color(0.78, 0.72, 0.5)) -> void:
	var light := OmniLight3D.new()
	light.name = "Fill"
	light.light_color = color
	light.light_energy = energy
	light.light_specular = 0.0
	light.omni_range = reach
	light.position = pos
	parent.add_child(light)


## A steel door in its frame, shut, with a number on it and a red light over
## it. `frame` is the foot of it, +Z out into the room.
static func numbered_door(parent: Node3D, frame: Transform3D, number: String, lit := true) -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.24, 0.27, 0.27))
	batch.bevel_box(steel, Vector3(1.2, 2.2, 0.1), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.06)), 0.02, false)
	for y: float in [0.35, 1.1, 1.85]:
		batch.bevel_box(steel, Vector3(1.1, 0.1, 0.05), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.12)), 0.015, false)
	for s: float in [-1.0, 1.0]:
		batch.box(FurnitureKit.black_iron(), Vector3(0.14, 2.36, 0.16), frame * Transform3D(Basis.IDENTITY, Vector3(s * 0.67, 1.18, 0.06)), false)
	batch.box(FurnitureKit.black_iron(), Vector3(1.48, 0.14, 0.16), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.29, 0.06)), false)
	batch.rod(FurnitureKit.steel(), 0.02, frame * Vector3(0.42, 0.98, 0.19), frame * Vector3(0.42, 1.24, 0.19), true)
	batch.build(parent, "Door", false)
	var yaw := rad_to_deg(frame.basis.get_euler().y)
	number_plate(parent, frame * Vector3(0.0, 1.5, 0.115), yaw, number)
	lamp(parent, frame * Vector3(0.0, 2.72, 0.0), yaw, RED, 1.5 if lit else 0.0, 5.0)


static func number_plate(parent: Node3D, pos: Vector3, rot_y_deg: float, number: String) -> void:
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)), pos)
	var batch := MeshBatch.new()
	batch.bevel_box(MegablockKit.flat(Color(0.62, 0.6, 0.5), 0.5), Vector3(0.86, 0.24, 0.03), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.015)), 0.008, false)
	batch.build(parent, "Plate", false)
	BoozerKit.text(parent, number, frame * Vector3(0.0, 0.0, 0.034), rot_y_deg, 64, Color(0.08, 0.06, 0.05))


# --- Water ----------------------------------------------------------------------------

## A stretch of water lying flat at y = 0 of the node it returns.
static func water(parent: Node3D, from: Vector2, to: Vector2, material: ShaderMaterial) -> Node3D:
	var root := Node3D.new()
	root.name = "Water"
	parent.add_child(root)
	var count := maxi(ceili((to.x - from.x) / STRETCH), 1)
	for i in count:
		var a := lerpf(from.x, to.x, float(i) / count)
		var b := lerpf(from.x, to.x, float(i + 1) / count)
		var plane := PlaneMesh.new()
		plane.size = Vector2(b - a, to.y - from.y)
		plane.material = material
		var piece := MeshInstance3D.new()
		piece.mesh = plane
		piece.position = Vector3((a + b) / 2.0, 0.0, (from.y + to.y) / 2.0)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(piece)
	return root


## Low mist hanging in a box round `pos`.
static func mist(parent: Node3D, pos: Vector3, extents: Vector3, count := 14, strength := 0.05) -> void:
	var fog := CPUParticles3D.new()
	fog.name = "Mist"
	fog.amount = count
	fog.lifetime = 12.0
	fog.preprocess = 12.0
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fog.emission_box_extents = extents
	fog.direction = Vector3.RIGHT
	fog.spread = 25.0
	fog.gravity = Vector3.ZERO
	fog.initial_velocity_min = 0.08
	fog.initial_velocity_max = 0.3
	fog.angle_max = 360.0
	fog.scale_amount_min = 1.6
	fog.scale_amount_max = 3.0
	fog.color_ramp = AtmosphereFx.fade_ramp(Color(0.5, 0.56, 0.46, strength), 0.3, 0.6)
	fog.mesh = AtmosphereFx.quad(1.5, AtmosphereFx.particle_material(AtmosphereFx.soft_dot()))
	fog.position = pos
	parent.add_child(fog)


# --- Things that live here ----------------------------------------------------------------

## Pale mushrooms that glow, in a clump on the floor at `pos`.
static func glowcaps(parent: Node3D, pos: Vector3, count: int, rng: RandomNumberGenerator, light := 0.9, spread := 0.45) -> void:
	var cap := MegablockKit.glow(GLOWCAP, 0.9)
	var stem := MegablockKit.flat(Color(0.5, 0.58, 0.5), 0.6)
	var batch := MeshBatch.new()
	for i in count:
		var out := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * spread
		var tall := rng.randf_range(0.06, 0.26) * (1.2 - out.length() / spread * 0.6)
		var foot := pos + Vector3(out.x, 0.0, out.y)
		var top := foot + Vector3(out.x * 0.25, tall, out.y * 0.25)
		batch.rod(stem, 0.008 + tall * 0.03, foot, top)
		_dome(batch, cap, top, tall * rng.randf_range(0.3, 0.5) + 0.015)
	batch.build(parent, "Glowcaps", false)
	if light > 0.0:
		var glow := OmniLight3D.new()
		glow.light_color = GLOWCAP
		glow.light_energy = light
		glow.omni_range = 3.6
		glow.position = pos + Vector3.UP * 0.45
		parent.add_child(glow)


static func _dome(batch: MeshBatch, material: Material, at: Vector3, radius: float) -> void:
	const AROUND := 8
	var rows: Array = [Vector2(1.0, -0.15), Vector2(0.82, 0.35), Vector2(0.42, 0.62), Vector2(0.0, 0.7)]
	var frame := Transform3D(Basis.IDENTITY, at)
	for r in rows.size() - 1:
		for k in AROUND:
			var p: Array = []
			for spec: Array in [[r, k], [r, k + 1], [r + 1, k + 1], [r + 1, k]]:
				var a: float = TAU * spec[1] / AROUND
				var row: Vector2 = rows[spec[0]] * radius
				p.append(Vector3(cos(a) * row.x, row.y, sin(a) * row.x))
			batch.triangle(material, p[0], p[2], p[1], frame)
			batch.triangle(material, p[0], p[3], p[2], frame)


## What Sub-Rats sleep on: rags, paper, wire and bones, heaped round `pos`
## with a hollow in the middle.
static func nest(parent: Node3D, pos: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var shreds: Array[Material] = []
	for color: Color in [Color(0.5, 0.47, 0.4), Color(0.36, 0.31, 0.24), Color(0.3, 0.07, 0.05), Color(0.1, 0.1, 0.1), Color(0.24, 0.2, 0.15), Color(0.16, 0.2, 0.26)]:
		shreds.append(MegablockKit.flat(color, 0.95))
	var bone := MegablockKit.flat(Color(0.7, 0.66, 0.54), 0.7)
	var batch := MeshBatch.new()
	for i in int(190 * radius):
		var a := rng.randf() * TAU
		var r := radius * clampf(rng.randfn(0.72, 0.24), 0.05, 1.5)
		var heap := maxf(0.42 * radius * (1.0 - absf(r / radius - 0.75) * 1.6), 0.02)
		var at := pos + Vector3(cos(a) * r, rng.randf() * heap, sin(a) * r)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6)))
		batch.box(shreds[rng.randi() % shreds.size()], Vector3(rng.randf_range(0.1, 0.42), 0.012, rng.randf_range(0.03, 0.12)), Transform3D(turn, at), false)
	for i in int(16 * radius):
		var a := rng.randf() * TAU
		var r := radius * rng.randf_range(0.2, 1.7)
		var at := pos + Vector3(cos(a) * r, 0.03 + rng.randf() * 0.1, sin(a) * r)
		var along := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.06, 0.2)
		batch.rod(bone, 0.013, at - along, at + along, true)
		for end: float in [-1.0, 1.0]:
			batch.box(bone, Vector3.ONE * 0.036, Transform3D(Basis(Vector3.UP, i), at + along * end), false)
	batch.build(parent, "Nest", false)


# --- Sound ------------------------------------------------------------------------------------

static func sound(parent: Node3D, file: String, pos: Vector3, volume_db := 0.0, reach := 40.0, loop := false) -> AudioStreamPlayer3D:
	var player := WorldSounds.emitter(parent, volume_db, 0.0, reach)
	player.position = pos
	var stream: AudioStream = load(SOUNDS % file)
	if loop:
		stream = stream.duplicate()
		(stream as AudioStreamOggVorbis).loop = true
	else:
		player.finished.connect(player.queue_free)
	player.stream = stream
	player.play()
	return player

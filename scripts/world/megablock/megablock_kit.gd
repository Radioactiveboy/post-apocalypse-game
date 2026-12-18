class_name MegablockKit
extends RefCounted
## Stand-ins for the shared grimy sci-fi kit (GrimeMaterials and GrimeKit)
## while it's being built. The functions use the kit's names and arguments,
## so switching the level over is a matter of pointing these at the kit.
## Everything here is plain StandardMaterial3D and primitive meshes, so it
## renders the same on desktop and the web.

const NOISE_SIZE := 256

static var _materials: Dictionary = {}
static var _textures: Dictionary = {}


# --- Materials -------------------------------------------------------------

static func concrete() -> StandardMaterial3D:
	return _surface("concrete", Color(0.5, 0.49, 0.46), 0.95, 0.0, 0.18, 3)


static func concrete_floor() -> StandardMaterial3D:
	return _surface("concrete_floor", Color(0.36, 0.35, 0.33), 0.9, 0.0, 0.12, 5)


static func metal_panel(tint := Color.WHITE) -> StandardMaterial3D:
	var key := "metal_panel_%s" % tint.to_html()
	if not _materials.has(key):
		var material := _surface("metal_panel_base", Color(0.4, 0.42, 0.42), 0.6, 0.55, 0.3, 7).duplicate() as StandardMaterial3D
		material.albedo_color *= tint
		_materials[key] = material
	return _materials[key]


static func rusted_metal() -> StandardMaterial3D:
	return _surface("rusted_metal", Color(0.42, 0.26, 0.17), 0.85, 0.35, 0.35, 9)


static func floor_grate() -> StandardMaterial3D:
	if not _materials.has("floor_grate"):
		var material := Scenery.chain_link(Vector2.ONE)
		material.albedo_color = Color(0.3, 0.3, 0.3)
		material.uv1_scale = Vector3(4.0, 4.0, 1.0)
		material.cull_mode = BaseMaterial3D.CULL_BACK
		_materials["floor_grate"] = material
	return _materials["floor_grate"]


static func hazard_stripes() -> StandardMaterial3D:
	if not _materials.has("hazard"):
		var image := Image.create(32, 32, false, Image.FORMAT_RGB8)
		for y in 32:
			for x in 32:
				var band := ((x + y) / 8) % 2 == 0
				image.set_pixel(x, y, Color(0.75, 0.55, 0.1) if band else Color(0.08, 0.08, 0.07))
		image.generate_mipmaps()
		var material := Scenery.flat(Color(0.85, 0.85, 0.85), 0.7, 0.2)
		material.albedo_texture = ImageTexture.create_from_image(image)
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * 1.2
		_materials["hazard"] = material
	return _materials["hazard"]


## Ribbed roller-shutter steel. Slats run horizontally.
static func shutter_metal() -> StandardMaterial3D:
	if not _materials.has("shutter"):
		var noise := FastNoiseLite.new()
		noise.seed = 21
		noise.frequency = 0.06
		var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
		for y in 64:
			var ridge := 0.6 + 0.3 * sin(float(y) / 64.0 * TAU * 6.0)
			for x in 64:
				var dirt := clampf(noise.get_noise_2d(x, y) * 0.8 + float(y) / 64.0 * 0.3, 0.0, 0.6)
				var shade := ridge * (1.0 - dirt * 0.6)
				image.set_pixel(x, y, Color(shade, shade * 0.97, shade * 0.92))
		image.generate_mipmaps()
		var material := Scenery.flat(Color(0.55, 0.55, 0.52), 0.65, 0.6)
		material.albedo_texture = ImageTexture.create_from_image(image)
		material.uv1_scale = Vector3(0.5, 0.5, 1.0)
		_materials["shutter"] = material
	return _materials["shutter"]


## Emissive window/panel light; the vertex colour picks the tint, so a
## whole facade of lit windows is one material.
static func window_glow() -> ShaderMaterial:
	if not _materials.has("window_glow"):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded;
uniform float energy = 1.4;
void fragment() {
	ALBEDO = COLOR.rgb * energy;
}
"""
		var material := ShaderMaterial.new()
		material.shader = shader
		_materials["window_glow"] = material
	return _materials["window_glow"]


static func glow(color: Color, strength := 2.0) -> StandardMaterial3D:
	var key := "glow_%s_%.2f" % [color.to_html(), strength]
	if not _materials.has(key):
		_materials[key] = Scenery.glow(color, strength)
	return _materials[key]


static func flat(color: Color, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
	var key := "flat_%s_%.2f_%.2f" % [color.to_html(), roughness, metallic]
	if not _materials.has(key):
		_materials[key] = Scenery.flat(color, roughness, metallic)
	return _materials[key]


# --- Props -----------------------------------------------------------------

## A heap of bin bags, scrap and boxes.
static func rubbish_pile(parent: Node3D, pos: Vector3, radius := 1.0, rng_seed := 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var batch := MeshBatch.new()
	var bags: Array[Material] = [flat(Color(0.06, 0.06, 0.06), 0.4), flat(Color(0.12, 0.14, 0.1), 0.45), flat(Color(0.2, 0.17, 0.12), 0.8)]
	for i in int(6 + radius * 8.0):
		var angle := rng.randf() * TAU
		var distance := sqrt(rng.randf()) * radius
		var size := Vector3(rng.randf_range(0.3, 0.7), rng.randf_range(0.2, 0.45), rng.randf_range(0.3, 0.6)) * (1.2 - distance / radius * 0.5)
		var y := size.y / 2.0 + (radius - distance) * 0.25 * rng.randf()
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3)))
		batch.box(bags[rng.randi() % bags.size()], size, Transform3D(basis, Vector3(cos(angle) * distance, y, sin(angle) * distance)), false)
	for i in 4:
		var length := rng.randf_range(0.6, 1.4)
		var start := Vector3(rng.randf_range(-radius, radius) * 0.6, 0.15, rng.randf_range(-radius, radius) * 0.6)
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.0, 0.6), rng.randf_range(-1.0, 1.0)).normalized()
		batch.rod(rusted_metal(), 0.03, start, start + dir * length)
	batch.add_solid(Vector3(radius * 1.4, 0.5, radius * 1.4), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.0)))
	batch.build(root, "Rubbish")
	return root


## Flat scraps of paper, packaging and foil scattered on the floor.
static func litter(parent: Node3D, center: Vector3, radius: float, count := 30, rng_seed := 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var batch := MeshBatch.new()
	var colors: Array[Color] = [Color(0.55, 0.52, 0.45), Color(0.4, 0.36, 0.3), Color(0.25, 0.3, 0.32), Color(0.5, 0.2, 0.15), Color(0.7, 0.68, 0.6)]
	var flat_down := Basis(Vector3.RIGHT, -PI / 2.0)
	for i in count:
		var angle := rng.randf() * TAU
		var distance := sqrt(rng.randf()) * radius
		var basis := Basis(Vector3.UP, rng.randf() * TAU) * flat_down
		var size := Vector2(rng.randf_range(0.08, 0.35), rng.randf_range(0.08, 0.3))
		var pos := center + Vector3(cos(angle) * distance, 0.012 + rng.randf() * 0.006, sin(angle) * distance)
		batch.quad(flat(colors[rng.randi() % colors.size()], 0.9), size, Transform3D(basis, pos))
	var root := Node3D.new()
	root.name = "Litter"
	parent.add_child(root)
	batch.build(root, "Scraps", false)
	return root


## A dark stain on the floor (or a wall, if rotated): a thin quad, since
## Decal nodes don't render on the web renderer.
static func decal(parent: Node3D, kind: String, pos: Vector3, size: Vector3, rot_y_deg := 0.0) -> Node3D:
	var colors := {"dirt": Color(0.1, 0.08, 0.05, 0.55), "oil": Color(0.02, 0.02, 0.02, 0.7), "puddle": Color(0.05, 0.06, 0.06, 0.8), "scorch": Color(0.03, 0.02, 0.02, 0.75)}
	var material := StandardMaterial3D.new()
	material.albedo_color = colors.get(kind, colors["dirt"])
	material.albedo_texture = _soft_blot()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.15 if kind == "puddle" or kind == "oil" else 0.95
	material.metallic_specular = 0.8 if kind == "puddle" else 0.5
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size.x, size.z)
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos + Vector3(0.0, 0.01, 0.0)
	instance.rotation_degrees.y = rot_y_deg
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


## A roller shutter curtain: origin at the bottom centre, closed, facing +Z,
## no collision. Slide or scale it yourself.
static func shutter(width: float, height: float) -> Node3D:
	var root := Node3D.new()
	var batch := MeshBatch.new()
	batch.box(shutter_metal(), Vector3(width, height, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, height / 2.0, 0.0)), false)
	# Heavy bottom bar with a padlock hasp.
	batch.box(metal_panel(Color(0.6, 0.6, 0.6)), Vector3(width, 0.12, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06, 0.0)), false)
	batch.box(rusted_metal(), Vector3(0.12, 0.18, 0.06), Transform3D(Basis.IDENTITY, Vector3(width * 0.3, 0.15, 0.08)), false)
	batch.build(root, "Curtain")
	return root


## The roll box over a shutter opening, with guide rails down each side.
static func shutter_housing(parent: Node3D, pos: Vector3, width: float, rot_y_deg := 0.0, height := 3.6) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var batch := MeshBatch.new()
	var steel := metal_panel(Color(0.55, 0.55, 0.52))
	batch.box(steel, Vector3(width + 0.3, 0.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.2)), false)
	for side: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.1, height, 0.16), Transform3D(Basis.IDENTITY, Vector3(side * (width / 2.0 + 0.05), -height / 2.0, 0.08)), false)
	batch.build(root, "Housing")
	return root


static func crate(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, kind := "cargo") -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var batch := MeshBatch.new()
	var size := Vector3(1.2, 1.0, 1.0) if kind == "cargo" else Vector3(0.6, 0.45, 0.5)
	var tint := Color(0.3, 0.36, 0.3) if kind == "cargo" else Color(0.5, 0.42, 0.3)
	batch.box(metal_panel(tint), size, Transform3D(Basis.IDENTITY, Vector3(0.0, size.y / 2.0, 0.0)))
	# Reinforced edges.
	var edge := metal_panel(tint.darkened(0.4))
	for dx: float in [-1.0, 1.0]:
		batch.box(edge, Vector3(0.06, size.y + 0.02, size.z + 0.02), Transform3D(Basis.IDENTITY, Vector3(dx * (size.x / 2.0 - 0.03), size.y / 2.0, 0.0)), false)
	batch.build(root, "Crate")
	return root


static func barrel(parent: Node3D, pos: Vector3, rusty := true) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var batch := MeshBatch.new()
	var paint := rusted_metal() if rusty else metal_panel(Color(0.3, 0.45, 0.55))
	batch.cylinder(paint, 0.3, 0.9, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)), true, true)
	for dy: float in [0.15, 0.75]:
		batch.cylinder(flat(Color(0.15, 0.12, 0.1), 0.7, 0.5), 0.31, 0.04, Transform3D(Basis.IDENTITY, Vector3(0.0, dy, 0.0)), false)
	batch.build(root, "Barrel")
	return root


static func pipe_run(parent: Node3D, from: Vector3, to: Vector3, radius := 0.08) -> Node3D:
	var batch := MeshBatch.new()
	batch.rod(metal_panel(Color(0.5, 0.48, 0.44)), radius, from, to)
	var root := Node3D.new()
	root.name = "Pipe"
	parent.add_child(root)
	batch.build(root, "Pipe", false)
	return root


## A bundle of cables sagging between two points.
static func cable_run(parent: Node3D, from: Vector3, to: Vector3, sag := 0.5, count := 3) -> Node3D:
	var batch := MeshBatch.new()
	var rubber := flat(Color(0.05, 0.05, 0.05), 0.6)
	const SEGMENTS := 10
	for c in count:
		var offset := Vector3(0.0, -c * 0.06, c * 0.05)
		var extra := sag * (1.0 + c * 0.25)
		var previous := from + offset
		for s in range(1, SEGMENTS + 1):
			var t := float(s) / SEGMENTS
			var point := from.lerp(to, t) + offset + Vector3(0.0, -4.0 * extra * t * (1.0 - t), 0.0)
			batch.rod(rubber, 0.02, previous, point)
			previous = point
	var root := Node3D.new()
	root.name = "Cables"
	parent.add_child(root)
	batch.build(root, "Cables", false)
	return root


static func vent(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, fan := true) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var batch := MeshBatch.new()
	var steel := metal_panel(Color(0.45, 0.45, 0.42))
	batch.box(steel, Vector3(1.2, 1.2, 0.15), Transform3D.IDENTITY, false)
	for i in 6:
		batch.box(flat(Color(0.08, 0.08, 0.08), 0.6, 0.5), Vector3(1.0, 0.06, 0.04), Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0.0, -0.45 + i * 0.18, 0.1)), false)
	if fan:
		batch.cylinder(flat(Color(0.12, 0.12, 0.12), 0.5, 0.6), 0.4, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.0, 0.05)), false)
	batch.build(root, "Vent")
	return root


## A glowing shop or warning sign: a dark backing box with lit text.
static func sign(parent: Node3D, pos: Vector3, text: String, color: Color, rot_y_deg := 0.0) -> Node3D:
	var root := Node3D.new()
	root.name = "Sign"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.outline_size = 18
	label.pixel_size = 0.006
	label.modulate = Color(color.r * 1.6, color.g * 1.6, color.b * 1.6)
	label.outline_modulate = Color(color.r, color.g, color.b, 0.35)
	label.position.z = 0.13
	root.add_child(label)
	var width := maxf(1.6, text.length() * 0.42 + 0.6)
	var batch := MeshBatch.new()
	batch.box(flat(Color(0.05, 0.05, 0.06), 0.5, 0.4), Vector3(width, 0.9, 0.22), Transform3D.IDENTITY, false)
	batch.box(glow(color, 0.6), Vector3(width + 0.04, 0.04, 0.24), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)), false)
	batch.box(glow(color, 0.6), Vector3(width + 0.04, 0.04, 0.24), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.45, 0.0)), false)
	batch.build(root, "Backing")
	return root


# --- Internals -------------------------------------------------------------

## A tinted, world-space triplanar material with a noise texture, so walls
## and floors don't need UVs and the pattern lines up across pieces.
static func _surface(key: String, color: Color, roughness: float, metallic: float, scale: float, noise_seed: int) -> StandardMaterial3D:
	if not _materials.has(key):
		var material := Scenery.flat(color * 1.6, roughness, metallic)
		material.albedo_texture = _noise(noise_seed)
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * scale
		_materials[key] = material
	return _materials[key]


static func _noise(noise_seed: int) -> ImageTexture:
	if not _textures.has(noise_seed):
		var noise := FastNoiseLite.new()
		noise.seed = noise_seed
		noise.frequency = 0.02
		noise.fractal_octaves = 5
		var image := noise.get_seamless_image(NOISE_SIZE, NOISE_SIZE)
		image.convert(Image.FORMAT_RGB8)
		# Squash the contrast so it reads as wear rather than camouflage.
		image.adjust_bcs(1.0, 0.45, 1.0)
		image.generate_mipmaps()
		_textures[noise_seed] = ImageTexture.create_from_image(image)
	return _textures[noise_seed]


static func _soft_blot() -> GradientTexture2D:
	if not _textures.has("blot"):
		var gradient := Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		texture.width = 64
		texture.height = 64
		_textures["blot"] = texture
	return _textures["blot"]

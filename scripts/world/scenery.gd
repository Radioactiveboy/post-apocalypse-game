class_name Scenery
extends RefCounted
## Small builders for placeholder scenery: boxes, cylinders and the few
## procedural textures (corrugated metal, planks, chain-link) the starting
## area is made of. Everything is plain meshes so it runs on the web renderer.

const TEXTURE_SIZE := 64

static var _corrugated: ImageTexture
static var _planks: ImageTexture
static var _chain_link: ImageTexture


## A box mesh at a local position, with a matching collision box unless
## `solid` is false. Returns the node that was added.
static func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, rot_deg := Vector3.ZERO, solid := true) -> Node3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var shape: Shape3D = null
	if solid:
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape = box_shape
	return _place(parent, mesh, shape, pos, rot_deg)


## An upright cylinder (or cone, with a different top radius).
static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material, rot_deg := Vector3.ZERO, solid := true, top_radius := -1.0) -> Node3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	mesh.material = material
	var shape: Shape3D = null
	if solid:
		var cylinder_shape := CylinderShape3D.new()
		cylinder_shape.radius = maxf(radius, mesh.top_radius)
		cylinder_shape.height = height
		shape = cylinder_shape
	return _place(parent, mesh, shape, pos, rot_deg)


## A plain invisible collision box, for props built from many small meshes.
static func blocker(parent: Node3D, size: Vector3, pos: Vector3, rot_deg := Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot_deg
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body


static func flat(color: Color, roughness := 0.95, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


## Glowing, unlit material for embers and flames.
static func glow(color: Color, strength := 2.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = strength
	return material


## Rusty corrugated sheet metal, tinted. Ridges run vertically on walls.
static func sheet_metal(tint: Color) -> StandardMaterial3D:
	if _corrugated == null:
		_corrugated = _make_corrugated()
	var material := flat(tint, 0.85, 0.35)
	material.albedo_texture = _corrugated
	material.set_meta(Surfaces.IS, Surfaces.SHEET)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.6
	return material


## Weathered planks. Boards run horizontally on walls.
static func wood(tint: Color) -> StandardMaterial3D:
	if _planks == null:
		_planks = _make_planks()
	var material := flat(tint, 0.95)
	material.albedo_texture = _planks
	material.set_meta(Surfaces.IS, Surfaces.WOOD)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.8
	return material


## See-through chain-link mesh for fences, tiled across a quad.
static func chain_link(tiles: Vector2) -> StandardMaterial3D:
	if _chain_link == null:
		_chain_link = _make_chain_link()
	var material := flat(Color(0.55, 0.53, 0.5), 0.6, 0.6)
	material.albedo_texture = _chain_link
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.5
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.uv1_scale = Vector3(tiles.x, tiles.y, 1.0)
	return material


static func _place(parent: Node3D, mesh: Mesh, shape: Shape3D, pos: Vector3, rot_deg: Vector3) -> Node3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	if shape == null:
		instance.position = pos
		instance.rotation_degrees = rot_deg
		parent.add_child(instance)
		return instance
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot_deg
	body.add_child(instance)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.set_meta(Surfaces.STUFF, mesh.surface_get_material(0))
	body.add_child(collision)
	parent.add_child(body)
	return body


static func _make_corrugated() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.08
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGB8)
	var rust := Color(0.55, 0.32, 0.18)
	for y in TEXTURE_SIZE:
		for x in TEXTURE_SIZE:
			# Eight ridges across the tile, lit on one side.
			var ridge := 0.72 + 0.2 * sin(float(x) / TEXTURE_SIZE * TAU * 8.0)
			var base := Color(ridge, ridge, ridge)
			# Rust blotches, heavier toward the bottom edge where water sits.
			var amount := clampf(noise.get_noise_2d(x, y) * 1.4 + float(y) / TEXTURE_SIZE * 0.4 - 0.25, 0.0, 0.8)
			image.set_pixel(x, y, base.lerp(rust * ridge, amount))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _make_planks() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.15
	var image := Image.create(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGB8)
	const BOARD := 16
	for y in TEXTURE_SIZE:
		var board := y / BOARD
		var shade := 0.82 + 0.06 * float((board * 37) % 5) / 4.0
		for x in TEXTURE_SIZE:
			var value := shade + noise.get_noise_2d(x * 0.25, y * 3.0 + board * 50) * 0.12
			if y % BOARD == 0:
				value *= 0.45  # Gap between boards.
			image.set_pixel(x, y, Color(value, value, value))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _make_chain_link() -> ImageTexture:
	const SIZE := 32
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	for i in SIZE:
		# Two diagonal wires make the diamond, wrapping so the tile repeats.
		for w in 2:
			image.set_pixel((i + w) % SIZE, i, Color.WHITE)
			image.set_pixel((SIZE - 1 - i + w) % SIZE, i, Color.WHITE)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

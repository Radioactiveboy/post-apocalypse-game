class_name FukuGrime
extends RefCounted
## What twenty years of steam, fat and hive air have done to Fuku-Man
## (FukuBuns): filthy versions of cloth, paint and plaster, the stains, the
## leaks and the rubbish, and what's hanging over the counter.

const PIXELS := 256

static var _made: Dictionary[String, Variant] = {}


## Anything of `color`, gone blotchy and streaked with grease. Mapped by
## where it is, so nothing repeats from one part to the next.
static func dirty(color: Color, roughness := 0.75) -> StandardMaterial3D:
	var key := "dirty_%s_%.2f" % [color.to_html(), roughness]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = _texture()
		material.albedo_color = color
		material.roughness = roughness
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.45
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_made[key] = material
	return _made[key]


static func _texture() -> ImageTexture:
	if not _made.has("texture"):
		var blotch := FastNoiseLite.new()
		blotch.seed = 77
		blotch.frequency = 0.013
		blotch.fractal_octaves = 5
		var streak := FastNoiseLite.new()
		streak.seed = 78
		streak.frequency = 0.05
		streak.fractal_octaves = 3
		var image := Image.create(PIXELS, PIXELS, false, Image.FORMAT_RGB8)
		for x in PIXELS:
			for y in PIXELS:
				# Folded at the middle, so it tiles.
				var u := absi(x * 2 - PIXELS)
				var v := absi(y * 2 - PIXELS)
				var level := 0.76 + blotch.get_noise_2d(u, v) * 0.55
				level -= maxf(streak.get_noise_2d(u * 1.4, v * 0.09), 0.0) * 0.6
				level = clampf(level, 0.3, 1.0)
				# Browner the dirtier it is.
				image.set_pixel(x, y, Color(level, level * lerpf(0.8, 1.0, level), level * lerpf(0.58, 0.98, level)))
		image.generate_mipmaps()
		_made["texture"] = ImageTexture.create_from_image(image)
	return _made["texture"]


## Stains, tags, pipes, cables and rubbish on and around the front.
static func dress_front(shop: Node3D) -> void:
	var wall := -0.012
	for stain: Array in [
		["leak", Vector3(-3.0, 6.7, wall), Vector2(1.5, 3.4)], ["leak", Vector3(1.6, 6.9, wall), Vector2(1.9, 3.0)],
		["rust_streak", Vector3(3.3, 6.6, wall), Vector2(1.2, 3.2)], ["scorch", Vector3(-0.7, 3.2, wall), Vector2(5.2, 1.5)],
		["dirt", Vector3(-1.9, 0.5, -0.045), Vector2(3.2, 1.0)], ["dirt", Vector3(0.6, 0.45, -0.045), Vector2(2.4, 0.95)],
		["leak", Vector3(-0.4, 0.6, -0.05), Vector2(1.3, 0.9)], ["graffiti_1", Vector3(-2.35, 0.55, -0.055), Vector2(1.5, 0.75)],
		["leak", Vector3(-1.6, 4.75, -0.285), Vector2(1.2, 1.2)], ["rust_streak", Vector3(2.4, 4.75, -0.285), Vector2(0.8, 1.2)],
		["dirt", Vector3(0.4, 4.75, -0.284), Vector2(3.8, 1.25)],
	]:
		MegablockKit.wall_decal(shop, stain[0], stain[1], stain[2], 180.0)
	for stain: Array in [
		["puddle", Vector3(-1.4, 0.0, -1.5), Vector3(2.4, 0.0, 1.4)], ["oil", Vector3(1.0, 0.0, -0.9), Vector3(2.2, 0.0, 1.3)],
		["dirt", Vector3(2.6, 0.0, -1.2), Vector3(2.4, 0.0, 2.2)], ["dirt", Vector3(-2.6, 0.0, -1.1), Vector3(3.0, 0.0, 2.0)],
	]:
		MegablockKit.decal(shop, stain[0], stain[1], stain[2], (stain[1] as Vector3).x * 40.0)
	GrimeKit.model(shop, "exterior_aircon_unit", Vector3(-3.0, 5.95, -0.32), 180.0, 1.0, false, "rusted")
	GrimeKit.vent(shop, Vector3(2.0, 6.75, -0.02), 180.0, true, 0.9)
	MegablockKit.pipe_run(shop, Vector3(-3.86, 0.0, -0.1), Vector3(-3.86, 7.6, -0.1), 0.07)
	MegablockKit.pipe_run(shop, Vector3(-3.86, 5.75, -0.12), Vector3(-2.2, 5.75, -0.12), 0.045)
	MegablockKit.cable_run(shop, Vector3(3.7, 6.3, -0.3), Vector3(-3.8, 6.1, -0.35), 0.75, 4)
	MegablockKit.cable_run(shop, Vector3(3.7, 5.9, -0.85), Vector3(0.4, 6.1, -0.6), 0.35, 2)
	MegablockKit.cable_run(shop, Vector3(1.7, 3.5, -0.2), Vector3(-3.7, 3.4, -0.3), 0.3, 3)
	# Tonight's bins, and last week's, up against the end of the hatch.
	var bins := Vector3(-3.35, 0.0, -0.95)
	for bag: Array in [[Vector3.ZERO, 20.0, 1.0], [Vector3(0.55, 0.0, -0.12), 140.0, 0.85], [Vector3(0.12, 0.0, -0.6), 250.0, 0.9]]:
		GrimeKit.model(shop, "trashbag", bins + (bag[0] as Vector3), bag[1], bag[2])
	GrimeKit.model(shop, "plastic_crate_03", bins + Vector3(0.95, 0.0, 0.12), 12.0)
	NpcNavigation.block(shop, bins + Vector3(0.3, 0.0, -0.2), 0.95)
	MegablockKit.litter(shop, Vector3(-1.8, 0.0, -1.6), 2.2, 34, 2931)
	MegablockKit.litter(shop, Vector3(2.4, 0.0, -1.0), 1.6, 14, 2932)


## The same indoors. `left` and `right` are the walls' faces, `back` the back
## wall's and `counter` the counter's line.
static func dress_inside(shop: Node3D, left: float, right: float, back: float, counter: float) -> void:
	for stain: Array in [
		["leak", Vector3(left + 0.025, 2.9, 1.3), Vector2(1.4, 2.6), 90.0], ["dirt", Vector3(left + 0.045, 0.9, 2.5), Vector2(2.8, 1.8), 90.0],
		["scorch", Vector3(left + 0.025, 3.4, 3.0), Vector2(2.2, 2.0), 90.0], ["leak", Vector3(right - 0.025, 2.9, 2.6), Vector2(1.8, 3.0), -90.0],
		["graffiti_3", Vector3(left + 0.027, 1.95, 2.2), Vector2(1.5, 1.0), 90.0], ["dirt", Vector3(right - 0.045, 0.7, 2.2), Vector2(3.2, 1.5), -90.0],
		["dirt", Vector3(-1.5, 0.5, counter - 0.31), Vector2(3.6, 0.95), 180.0], ["leak", Vector3(1.9, 0.5, counter - 0.31), Vector2(1.6, 0.9), 180.0],
		["scorch", Vector3(2.2, 1.7, back - 0.025), Vector2(3.4, 2.6), 180.0], ["leak", Vector3(0.2, 1.1, back - 0.025), Vector2(1.6, 2.2), 180.0],
		["leak", Vector3(right - 0.025, 1.0, 7.2), Vector2(1.4, 2.0), -90.0], ["rust_streak", Vector3(left + 0.025, 1.0, 7.6), Vector2(1.0, 2.0), 90.0],
		["dirt", Vector3(left + 0.025, 1.0, 5.6), Vector2(2.6, 2.0), 90.0],
	]:
		MegablockKit.wall_decal(shop, stain[0], stain[1], stain[2], stain[3])
	for stain: Array in [
		["dirt", Vector3(-1.4, 0.016, 1.6), Vector3(3.4, 0.0, 2.2), 15.0], ["oil", Vector3(1.6, 0.016, 2.9), Vector3(2.2, 0.0, 1.5), 70.0],
		["puddle", Vector3(2.4, 0.016, 1.2), Vector3(1.4, 0.0, 1.0), 30.0], ["dirt", Vector3(0.6, 0.016, 3.3), Vector3(3.6, 0.0, 1.2), 0.0],
		["oil", Vector3(2.0, 0.016, 7.0), Vector3(2.6, 0.0, 1.5), 5.0], ["dirt", Vector3(-1.8, 0.016, 6.3), Vector3(3.2, 0.0, 2.8), 50.0],
		["puddle", Vector3(2.7, 0.016, 5.4), Vector3(1.2, 0.0, 1.0), 80.0], ["scorch", Vector3(1.0, 0.016, 5.4), Vector3(1.6, 0.0, 1.2), 10.0],
	]:
		MegablockKit.decal(shop, stain[0], stain[1], stain[2], stain[3])
	MegablockKit.litter(shop, Vector3(-1.4, 0.014, 2.2), 1.5, 16, 2933)
	MegablockKit.litter(shop, Vector3(-1.9, 0.014, 6.9), 1.1, 10, 2934)
	MegablockKit.pipe_run(shop, Vector3(left, 4.2, 3.4), Vector3(right, 4.2, 3.4), 0.09)
	MegablockKit.cable_run(shop, Vector3(left + 0.1, 3.5, 1.3), Vector3(right - 0.1, 3.5, 2.8), 0.4, 3)
	GrimeKit.model(shop, "metal_trash_can", Vector3(left + 0.4, 0.0, 7.75), 40.0, 0.9, true, "rust")
	GrimeKit.model(shop, "trashbag", Vector3(left + 0.4, 0.0, 7.1), 75.0, 0.8, false)


## Vat meat and skinned sub-rat on hooks from a rail between `from` and `to`.
static func hang_meat(batch: MeshBatch, from: Vector3, to: Vector3, count: int, rng: RandomNumberGenerator) -> void:
	var iron := MegablockKit.rusted_metal()
	batch.rod(iron, 0.016, from, to, true)
	var flesh: Array[Material] = [dirty(Color(0.42, 0.11, 0.09), 0.35), dirty(Color(0.5, 0.3, 0.22), 0.4), dirty(Color(0.28, 0.07, 0.06), 0.3)]
	for i in count:
		var top := from.lerp(to, (i + 0.5) / count)
		var hook := top + Vector3.DOWN * 0.1
		batch.rod(iron, 0.006, top, hook)
		var meat := flesh[i % 3]
		var turn := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07))
		if i % 2 == 0:
			# A rat: haunches, ribs, no head, forelegs hanging, and the tail left on.
			var hang := Transform3D(turn, hook)
			batch.bevel_box(meat, Vector3(0.1, 0.12, 0.08), hang * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, 0.0)), 0.03, false)
			batch.bevel_box(meat, Vector3(0.085, 0.17, 0.09), hang * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.23, 0.0)), 0.035, false)
			for side: float in [-1.0, 1.0]:
				batch.rod(meat, 0.014, hang * Vector3(side * 0.04, -0.07, 0.0), hang * Vector3(side * 0.02, 0.02, 0.0), true)
				batch.rod(meat, 0.011, hang * Vector3(side * 0.035, -0.29, 0.0), hang * Vector3(side * 0.05, -0.39, 0.02), true)
			batch.rod(flesh[1], 0.006, hang * Vector3(0.0, -0.05, 0.045), hang * Vector3(0.03, -0.27, 0.07))
		else:
			var long := rng.randf_range(0.24, 0.36)
			batch.bevel_box(meat, Vector3(0.15, long, 0.06), Transform3D(turn, hook + Vector3.DOWN * long / 2.0), 0.025, false)
			batch.bevel_box(flesh[1], Vector3(0.155, long * 0.3, 0.065), Transform3D(turn, hook + Vector3.DOWN * long * 0.2), 0.02, false)

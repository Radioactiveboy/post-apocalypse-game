class_name TattooKit
extends RefCounted
## Parts for the Sumi-ba that nothing else in the hive needs: tatami, sheets
## of flash, a folding screen, ink stones with metal ground in them, a rack of
## needles, and a tiled eave.

## Lettering cut to the characters used here (tools/tattoo/fonts.py).
const SIGN_FONT := "res://assets/fonts/DelaGothicOne-SumiBa.ttf"
const BRUSH_FONT := "res://assets/fonts/YujiBoku-SumiBa.ttf"
const INDIGO := Color(0.055, 0.085, 0.2)
const VERMILION := Color(0.78, 0.12, 0.05)
const GOLD := Color(0.95, 0.74, 0.36)
const MOON := Color(1.0, 0.86, 0.64)
## The paper of its lanterns.
const PAPER := Color(0.78, 0.52, 0.27)
const TIMBER := Color(0.3, 0.23, 0.2)
## Sheets in assets/tattoo/flash.webp, across and down.
const SHEETS := Vector2i(4, 3)
const SHEET_SHAPE := 0.75
const MAT_PIXELS := 128

static var _made := {}


## `file` from assets/tattoo/, as paper or silk.
static func picture(file: String, double_sided := false) -> StandardMaterial3D:
	var key := "%s_%s" % [file, double_sided]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load("res://assets/tattoo/%s.webp" % file)
		material.roughness = 0.95
		material.metallic_specular = 0.2
		if double_sided:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_made[key] = material
	return _made[key]


## Dark, oiled boards.
static func timber() -> StandardMaterial3D:
	return BoozerKit.wood(TIMBER, 0.45)


## An old mirror: silver gone at the edges, the room a smear of lamplight in it.
static func looking_glass() -> StandardMaterial3D:
	if not _made.has("glass"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var spots: Array[Vector3] = []
		for k in 26:
			spots.append(Vector3(rng.randf() if k % 2 == 0 else float(rng.randi() % 2), rng.randf(), rng.randf_range(0.01, 0.05)))
		var size := Vector2i(64, 184)
		var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
		for y in size.y:
			for x in size.x:
				var at := Vector2(x, y) / Vector2(size)
				var lamps := 0.55 * exp(-18.0 * Vector2(at.x - 0.68, (at.y - 0.2) * 1.8).length_squared()) + 0.25 * exp(-30.0 * Vector2(at.x - 0.25, (at.y - 0.34) * 1.8).length_squared())
				var color := Color(0.1, 0.085, 0.065).lerp(Color(0.3, 0.24, 0.13), smoothstep(0.62, 0.95, at.y)) + Color(1.0, 0.72, 0.4) * lamps
				if absf(fposmod(at.x * 0.8 + at.y, 0.55) - 0.2) < 0.03:
					color = color.lightened(0.07)
				for spot in spots:
					if Vector2(at.x - spot.x, (at.y - spot.y) * 2.8).length() < spot.z * 2.0:
						color = color.darkened(0.5)
				image.set_pixel(x, y, color)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.1, 0.1, 0.1)
		material.roughness = 0.08
		material.metallic_specular = 0.9
		material.emission_enabled = true
		material.emission_texture = ImageTexture.create_from_image(image)
		material.emission_energy_multiplier = 0.55
		_made["glass"] = material
	return _made["glass"]


## Woven rush, trodden from green to straw.
static func rush() -> StandardMaterial3D:
	if not _made.has("rush"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		var image := Image.create_empty(MAT_PIXELS, MAT_PIXELS, true, Image.FORMAT_RGB8)
		for y in MAT_PIXELS:
			var stalk := rng.randf_range(0.86, 1.06)
			for x in MAT_PIXELS:
				var weave := 0.93 if (x / 8 + y / 2) % 2 == 0 else 1.0
				var shade := stalk * weave * (0.8 if y % 4 == 0 else 1.0) * rng.randf_range(0.95, 1.05)
				image.set_pixel(x, y, Color(0.33 * shade, 0.285 * shade, 0.17 * shade))
		image.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(image)
		material.roughness = 0.85
		material.metallic_specular = 0.25
		material.uv1_scale = Vector3(2.5, 2.5, 1.0)
		_made["rush"] = material
	return _made["rush"]


## One mat, `size` across X and Z, its top at `at`, bound in dark cloth along
## its long edges.
static func tatami(batch: MeshBatch, at: Vector3, size: Vector2) -> void:
	batch.box(rush(), Vector3(size.x - 0.012, 0.04, size.y - 0.012), Transform3D(Basis.IDENTITY, at - Vector3.UP * 0.02), false)
	var hem := FurnitureKit.cloth(Color(0.035, 0.045, 0.085))
	for side: float in [-1.0, 1.0]:
		var along := size.x > size.y
		var strip := Vector3(size.x - 0.012, 0.006, 0.035) if along else Vector3(0.035, 0.006, size.y - 0.012)
		var off := Vector3(0.0, 0.0, side * (size.y / 2.0 - 0.024)) if along else Vector3(side * (size.x / 2.0 - 0.024), 0.0, 0.0)
		batch.box(hem, strip, Transform3D(Basis.IDENTITY, at + off + Vector3.UP * 0.001), false)


## Sheet `index` of the flash, `height` metres tall, facing +Z of `at`.
static func flash(batch: MeshBatch, index: int, height: float, at: Transform3D, double_sided := false) -> void:
	var cell := Vector2.ONE / Vector2(SHEETS)
	var uv := Rect2(Vector2(index % SHEETS.x, index / SHEETS.x) * cell, cell).grow(-0.002)
	batch.quad_from_sheet(picture("flash", double_sided), Vector2(height * SHEET_SHAPE, height), at, uv)


## A wall of it, pinned edge over edge, `size` across and up from the middle
## of the wall at `at`, facing +Z.
static func flash_wall(batch: MeshBatch, at: Transform3D, size: Vector2, height: float, rng: RandomNumberGenerator) -> void:
	var step := Vector2(height * SHEET_SHAPE * 0.93, height * 0.94)
	var count := Vector2i(maxi(roundi(size.x / step.x), 1), maxi(roundi(size.y / step.y), 1))
	step = size / Vector2(count)
	var last := -1
	var pin := MegablockKit.flat(VERMILION, 0.4)
	for row in count.y:
		for column in count.x:
			var index := rng.randi() % (SHEETS.x * SHEETS.y)
			if index == last:
				index = (index + 5) % (SHEETS.x * SHEETS.y)
			last = index
			if index == 10 and rng.randf() < 0.75:
				index = 2  # Not many crowns. She takes them down.
			if rng.randf() < 0.1:
				continue
			var lift := 0.004 + 0.003 * rng.randi_range(0, 4) + 0.001 * (column % 2)
			var spot := Vector3((column + 0.5) * step.x - size.x / 2.0 + rng.randf_range(-0.03, 0.03), (row + 0.5) * step.y - size.y / 2.0 + rng.randf_range(-0.03, 0.03), lift)
			var tilt := Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05) if rng.randf() < 0.88 else rng.randf_range(-0.28, 0.28))
			var tall := height * rng.randf_range(0.88, 1.03)
			flash(batch, index, tall, at * Transform3D(tilt, spot))
			batch.box(pin, Vector3(0.012, 0.012, 0.012), at * Transform3D(tilt, spot + tilt * Vector3(0.0, tall / 2.0 - 0.025, 0.005)), false)


## The six-fold screen, standing on `at` and facing its +Z, `width` across.
static func folding_screen(batch: MeshBatch, at: Transform3D, width: float, height: float) -> void:
	var panels := 6
	var turn := 0.3
	var leaf := width / panels / cos(turn)
	var frame := MegablockKit.flat(Color(0.03, 0.02, 0.02), 0.25)
	for i in panels:
		var way := turn if i % 2 == 0 else -turn
		var middle := at * Transform3D(Basis(Vector3.UP, way), Vector3((i + 0.5) * width / panels - width / 2.0, height / 2.0 + 0.03, 0.0))
		batch.box(frame, Vector3(leaf, height + 0.05, 0.022), middle, false)
		batch.quad_from_sheet(picture("screen"), Vector2(leaf - 0.04, height - 0.01), middle * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0125)), Rect2(float(i) / panels, 0.0, 1.0 / panels, 1.0))
		for side: float in [-1.0, 1.0]:
			for y: float in [-0.47, 0.47]:
				batch.box(BoozerKit.brass(), Vector3(0.05, 0.05, 0.026), middle * Transform3D(Basis.IDENTITY, Vector3(side * (leaf / 2.0 - 0.025), y * height, 0.0)), false)


## The andon (a scanned lamp with black glass) on `pos`, with a flame in it.
static func andon(parent: Node3D, batch: MeshBatch, pos: Vector3, rot_y_deg: float) -> void:
	GrimeKit.model(parent, "wooden_lantern_01", pos, rot_y_deg, 1.0, false)
	var turn := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	batch.box(BoozerKit.lit_paper(PAPER, 1.3), Vector3(0.188, 0.255, 0.188), Transform3D(turn, pos + Vector3(0.0, 0.185, 0.0)), false)


## An ink stone with `color` ground wet in its well and the lump it came off
## beside it. It has a glow to it that ink shouldn't.
static func ink_stone(batch: MeshBatch, at: Transform3D, color: Color, strength := 0.75) -> void:
	var slate := MegablockKit.flat(Color(0.045, 0.045, 0.05), 0.35)
	batch.bevel_box(slate, Vector3(0.12, 0.028, 0.2), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.014, 0.0)), 0.008, false)
	batch.box(MegablockKit.glow(color, strength), Vector3(0.084, 0.003, 0.11), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0285, -0.025)), false)
	var lump := MegablockKit.flat(color.darkened(0.35), 0.3, 0.6)
	for k in 3:
		var tilt := Basis.from_euler(Vector3(k * 1.3, k * 0.9 + 0.4, k * 0.5))
		batch.box(lump, Vector3(0.05, 0.03, 0.036) * (1.0 - k * 0.2), at * Transform3D(tilt, Vector3(0.12 + (k % 2) * 0.03, 0.018 + k * 0.01, -0.03 + k * 0.035)), false)


## A lacquer tray of hand-poking needles: bamboo handles, steel in bundles.
static func needle_tray(batch: MeshBatch, at: Transform3D) -> void:
	batch.bevel_box(MegablockKit.flat(Color(0.2, 0.02, 0.015), 0.2), Vector3(0.5, 0.025, 0.3), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0125, 0.0)), 0.006, false)
	batch.box(FurnitureKit.cloth(Color(0.5, 0.47, 0.42)), Vector3(0.44, 0.004, 0.24), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.027, 0.0)), false)
	for k in 7:
		needle(batch, at * Transform3D(Basis(Vector3.UP, 0.03 * (k % 3 - 1)), Vector3(-0.17 + k * 0.055, 0.037, 0.0)))


## One needle along Z, its point at -Z.
static func needle(batch: MeshBatch, at: Transform3D) -> void:
	batch.rod(MegablockKit.flat(Color(0.5, 0.36, 0.17), 0.5), 0.0065, at * Vector3(0.0, 0.0, 0.1), at * Vector3(0.0, 0.0, -0.05), true)
	batch.rod(FurnitureKit.cloth(Color(0.55, 0.06, 0.04)), 0.0075, at * Vector3(0.0, 0.0, -0.03), at * Vector3(0.0, 0.0, -0.05), true)
	for k in 3:
		batch.rod(FurnitureKit.bright_metal(), 0.0012, at * Vector3((k - 1) * 0.003, 0.0, -0.05), at * Vector3((k - 1) * 0.002, 0.0, -0.09))


## A tiled eave coming off a wall at `at` (its top edge, facing +Z), `width`
## along it, `out` metres and `drop` down, its ends turned up.
static func eave(batch: MeshBatch, at: Transform3D, width: float, out: float, drop: float) -> void:
	var tile := MegablockKit.flat(Color(0.075, 0.095, 0.15), 0.3, 0.15)
	var pan := MegablockKit.flat(Color(0.045, 0.055, 0.085), 0.45)
	var slope := Basis(Vector3.RIGHT, atan2(drop, out))
	var run := Vector2(out, drop).length()
	batch.box(pan, Vector3(width, 0.05, run), at * Transform3D(slope, Vector3(0.0, -drop / 2.0 - 0.04, out / 2.0)), false)
	var count := roundi(width / 0.2)
	for i in count + 1:
		var x := i * width / count - width / 2.0
		var edge := absf(x) / (width / 2.0)
		var lift := 0.22 * pow(edge, 5.0)
		batch.rod(tile, 0.058, at * Vector3(x, 0.02 + lift * 0.4, 0.0), at * Vector3(x, -drop + 0.02 + lift, out + 0.03), true)
		batch.cylinder(tile, 0.075, 0.035, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, -drop + 0.02 + lift, out + 0.045)))
	batch.rod(tile, 0.1, at * Vector3(-width / 2.0, 0.07, 0.03), at * Vector3(width / 2.0, 0.07, 0.03), true)
	# Rafters under it.
	for i in 13:
		var x := (i + 0.5) * width / 13.0 - width / 2.0
		batch.box(timber(), Vector3(0.07, 0.09, run - 0.08), at * Transform3D(slope, Vector3(x, -drop / 2.0 - 0.11, out / 2.0)), false)
	batch.box(timber(), Vector3(width, 0.1, 0.06), at * Transform3D(Basis.IDENTITY, Vector3(0.0, -drop - 0.03, out - 0.04)), false)


## Lettering in the shop's own cut of the fonts (see BoozerKit.lettering()).
static func lettering(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, brush := false, upright := false) -> Label3D:
	var label := BoozerKit.lettering(parent, words, pos, rot_y_deg, size, color, brush, upright)
	label.font = load(BRUSH_FONT if brush else SIGN_FONT)
	return label


## Swaps every sign BoozerKit has made under `node` over to them too.
static func own_fonts(node: Node) -> void:
	for found in node.find_children("*", "Label3D", true, false):
		var label := found as Label3D
		if label.font == null:
			continue
		match label.font.resource_path:
			BoozerKit.SIGN_FONT:
				label.font = load(SIGN_FONT)
			BoozerKit.BRUSH_FONT:
				label.font = load(BRUSH_FONT)

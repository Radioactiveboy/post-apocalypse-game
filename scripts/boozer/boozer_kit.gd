class_name BoozerKit
extends RefCounted
## Parts for the Baseline Boozer that nothing else in the hive needs: charred
## planks, paper lanterns, door curtains, lit lattice screens, Japanese neon
## and lettering, glasses with drink in them, and bottles.
##
## The two Japanese fonts (assets/fonts/) hold only the characters the hive
## uses, so that they stay small. After writing new ones into any script,
## run tools/ui/boozer_fonts.py to add them.

const RED := Color(1.0, 0.13, 0.08)
const MAGENTA := Color(1.0, 0.16, 0.5)
const TEAL := Color(0.1, 0.85, 0.8)
const LANTERN := Color(1.0, 0.24, 0.1)
const PAPER := Color(1.0, 0.72, 0.42)
const GOLD := Color(0.86, 0.66, 0.28)
const AMBER := Color(1.0, 0.68, 0.32)
const OXBLOOD := Color(0.3, 0.05, 0.06)
## Heavy block lettering for signs, and a brush hand for cloth and paper.
const SIGN_FONT := "res://assets/fonts/DelaGothicOne-Boozer.ttf"
const BRUSH_FONT := "res://assets/fonts/YujiBoku-Boozer.ttf"
## What comes over the bar, by drink: the colour in the glass, its head, how
## tall the glass is (m).
const POURS := {
	"draft": {"liquid": Color(0.62, 0.34, 0.05), "head": Color(0.86, 0.8, 0.66), "height": 0.15},
	"sake": {"liquid": Color(0.6, 0.58, 0.46), "height": 0.11},
	"shochu": {"liquid": Color(0.5, 0.42, 0.2), "height": 0.085},
	"water": {"liquid": Color(0.45, 0.52, 0.46), "height": 0.15},
}
## How far lettering stands off a chalkboard's middle plane (m).
const CHALK_CLEAR := 0.05
const WOOD_PIXELS := 192
const TILE_PIXELS := 256

static var _made := {}


## Old varnished planks, six to the metre, running up the texture. `tint`
## multiplies the brown.
static func wood(tint := Color.WHITE, roughness := 0.5) -> StandardMaterial3D:
	var key := "wood_%s_%.2f" % [tint.to_html(), roughness]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = _wood_texture()
		material.set_meta(Surfaces.IS, Surfaces.WOOD)
		material.albedo_color = tint
		material.roughness = roughness
		_made[key] = material
	return _made[key]


## Grain, knots and the gaps between the boards, made once in code.
static func _wood_texture() -> ImageTexture:
	if not _made.has("wood_texture"):
		var grain := FastNoiseLite.new()
		grain.seed = 1911
		grain.frequency = 0.02
		grain.fractal_octaves = 4
		var image := Image.create(WOOD_PIXELS, WOOD_PIXELS, false, Image.FORMAT_RGB8)
		var board := WOOD_PIXELS / 6
		for x in WOOD_PIXELS:
			var plank := x / board
			var shade := 0.82 + 0.3 * absf(sin(plank * 12.9898))
			var edge := mini(x % board, board - 1 - x % board)
			for y in WOOD_PIXELS:
				# Stretched along the board, and wrapped so it tiles.
				var turn := TAU * y / WOOD_PIXELS
				var n := grain.get_noise_3d(x * 5.0 + plank * 400.0, cos(turn) * 22.0, sin(turn) * 22.0)
				var level := shade * (0.78 + n * 0.65)
				if edge < 1:
					level *= 0.25
				elif edge < 2:
					level *= 0.7
				image.set_pixel(x, y, Color(0.36 * level, 0.205 * level, 0.115 * level))
		image.generate_mipmaps()
		_made["wood_texture"] = ImageTexture.create_from_image(image)
	return _made["wood_texture"]


## Bare concrete that's been mopped, spilt on and mopped again: dark enough
## and slick enough to hold the lights.
static func wet_floor() -> StandardMaterial3D:
	if not _made.has("floor"):
		var material := MegablockKit.concrete_floor().duplicate() as StandardMaterial3D
		material.albedo_color = Color(0.4, 0.4, 0.44)
		material.roughness = 0.38
		_made["floor"] = material
	return _made["floor"]


## Glazed tiles, eight to 1.2 m, no two quite the same shade, in grout that
## gave up years ago. `tint` is the glaze.
static func tiles(tint: Color, roughness := 0.3) -> StandardMaterial3D:
	var key := "tiles_%s_%.2f" % [tint.to_html(), roughness]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = _tile_texture()
		material.set_meta(Surfaces.IS, Surfaces.CONCRETE)
		material.albedo_color = tint
		material.roughness = roughness
		material.uv1_scale = Vector3.ONE / 1.2
		_made[key] = material
	return _made[key]


static func _tile_texture() -> ImageTexture:
	if not _made.has("tile_texture"):
		var stains := FastNoiseLite.new()
		stains.seed = 404
		stains.frequency = 0.03
		stains.fractal_octaves = 3
		var rng := RandomNumberGenerator.new()
		rng.seed = 404
		var shades := PackedFloat32Array()
		for i in 64:
			# One in nine has lost its glaze.
			shades.append(rng.randf_range(0.8, 1.0) if rng.randf() > 0.11 else rng.randf_range(0.45, 0.65))
		var image := Image.create(TILE_PIXELS, TILE_PIXELS, false, Image.FORMAT_RGB8)
		var side := TILE_PIXELS / 8
		for x in TILE_PIXELS:
			for y in TILE_PIXELS:
				var edge := mini(mini(x % side, side - 1 - x % side), mini(y % side, side - 1 - y % side))
				var level := shades[(y / side) * 8 + x / side] * (0.94 + stains.get_noise_2d(x, y) * 0.3)
				if edge < 1:
					level = 0.16
				elif edge < 3:
					level *= 0.72
				image.set_pixel(x, y, Color(level, level * 0.985, level * 0.93))
		image.generate_mipmaps()
		_made["tile_texture"] = ImageTexture.create_from_image(image)
	return _made["tile_texture"]


static func brass() -> StandardMaterial3D:
	if not _made.has("brass"):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.78, 0.56, 0.24)
		material.metallic = 0.75
		material.roughness = 0.34
		_made["brass"] = material
	return _made["brass"]


## Clear glass with a bit of shine: tall glasses and tumblers.
static func clear_glass() -> StandardMaterial3D:
	if not _made.has("clear"):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.42, 0.48, 0.46, 0.14)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.08
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_made["clear"] = material
	return _made["clear"]


static func _drink(color: Color) -> StandardMaterial3D:
	var key := "drink_" + color.to_html()
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.2
		# Lit from within a little, as beer against a lamp is.
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.35
		_made[key] = material
	return _made[key]


## A glass of `drink` (a key of POURS), or an empty with "". It stands on
## its origin.
static func glass(drink: String) -> MeshInstance3D:
	var key := "glass_" + drink
	if not _made.has(key):
		var pour: Dictionary = POURS.get(drink, POURS["draft"])
		var h: float = pour["height"]
		var mesh := ArrayMesh.new()
		if drink != "":
			var top := h * 0.84
			var liquid := PackedVector2Array([Vector2(0.0, 0.012), Vector2(0.028, 0.012), Vector2(lerpf(0.028, 0.038, 0.84), top)])
			if not pour.has("head"):
				liquid.append(Vector2(0.0, top))
			_lathe(mesh, _drink(pour["liquid"]), liquid)
			if pour.has("head"):
				_lathe(mesh, _drink(pour["head"]), PackedVector2Array([Vector2(0.0365, top), Vector2(0.038, h * 0.97), Vector2(0.03, h * 1.01), Vector2(0.0, h * 1.02)]))
		_lathe(mesh, clear_glass(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.031, 0.0), Vector2(0.0415, h)]))
		_made[key] = mesh
	var instance := MeshInstance3D.new()
	instance.name = "Glass"
	instance.mesh = _made[key]
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


## Spins `profile` (radius, height; bottom to top) round Y.
static func _lathe(mesh: ArrayMesh, material: Material, profile: PackedVector2Array, sides := 14) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var low := profile[i]
		var high := profile[i + 1]
		var slope := (high - low).normalized()
		for s in sides:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for a: float in [TAU * s / sides, TAU * (s + 1) / sides]:
				var out := Vector3(cos(a), 0.0, sin(a))
				corners.append_array([out * low.x + Vector3.UP * low.y, out * high.x + Vector3.UP * high.y])
				normals.append(out * slope.y - Vector3.UP * slope.x)
			for k: int in [0, 2, 3, 0, 3, 1]:
				st.set_normal(normals[k / 2])
				st.add_vertex(corners[k])
	st.set_material(material)
	st.commit(mesh)


## A row of mixed bottles standing along X from `from`, `count` of them over
## `width` metres.
static func bottles(batch: MeshBatch, from: Vector3, width: float, count: int, rng: RandomNumberGenerator) -> void:
	var colors: Array[Color] = [Color(0.2, 0.1, 0.04), Color(0.06, 0.16, 0.09), Color(0.45, 0.3, 0.1), Color(0.3, 0.36, 0.34), Color(0.28, 0.05, 0.05), Color(0.08, 0.14, 0.26)]
	var labels: Array[Color] = [Color(0.78, 0.74, 0.62), Color(0.6, 0.08, 0.06), Color(0.8, 0.77, 0.68), Color(0.06, 0.05, 0.06)]
	for i in count:
		if rng.randf() < 0.12:
			continue  # Somebody's drunk it.
		var at := from + Vector3(width * (i + 0.5) / count + rng.randf_range(-0.012, 0.012), 0.0, rng.randf_range(-0.03, 0.03))
		var h := rng.randf_range(0.17, 0.27)
		var r := rng.randf_range(0.027, 0.038)
		var tint := _bottle_glass(colors[rng.randi() % colors.size()])
		batch.cylinder(tint, r, h, Transform3D(Basis.IDENTITY, at + Vector3.UP * h / 2.0), true, false, 10)
		batch.cylinder(tint, r * 0.4, 0.09, Transform3D(Basis.IDENTITY, at + Vector3.UP * (h + 0.045)), true, false, 8)
		batch.cylinder(MegablockKit.flat(labels[rng.randi() % labels.size()], 0.9), r + 0.001, h * 0.45, Transform3D(Basis.IDENTITY, at + Vector3.UP * h * 0.45), false, false, 10)


static func _bottle_glass(color: Color) -> StandardMaterial3D:
	var key := "bottle_" + color.to_html()
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.12
		material.metallic_specular = 0.8
		_made[key] = material
	return _made[key]


## A lattice screen facing +Z of `xform`, paper lit from behind: close upright
## bars with a few rails across, and the odd patched or dead sheet of paper.
static func lattice(batch: MeshBatch, xform: Transform3D, size: Vector2, light: Color, frame: Material, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var columns := maxi(int(roundf(size.x / 0.42)), 1)
	var rows := maxi(int(roundf(size.y / 0.5)), 2)
	var sheet := Vector2(size.x / columns, size.y / rows)
	for column in columns:
		for row in rows:
			var color := light * rng.randf_range(0.6, 1.0)
			if rng.randf() < 0.07:
				color = light * 0.12
			var at := Vector3((column + 0.5) * sheet.x - size.x / 2.0, (row + 0.5) * sheet.y - size.y / 2.0, 0.0)
			batch.quad(MegablockKit.window_glow(), sheet, xform * Transform3D(Basis.IDENTITY, at), color)
	var bars := maxi(int(roundf(size.x / 0.105)), 2)
	for bar in bars + 1:
		var thick := 0.06 if bar in [0, bars] else 0.02
		batch.box(frame, Vector3(thick, size.y + 0.06, 0.05), xform * Transform3D(Basis.IDENTITY, Vector3(bar * size.x / bars - size.x / 2.0, 0.0, 0.025)), false)
	for row in rows + 1:
		var thick := 0.06 if row in [0, rows] else 0.025
		batch.box(frame, Vector3(size.x + 0.06, thick, 0.04), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, row * sheet.y - size.y / 2.0, 0.025)), false)


## Paper with a lamp behind it.
static func lit_paper(color: Color, strength := 1.0) -> StandardMaterial3D:
	var key := "paper_%s_%.2f" % [color.to_html(), strength]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color.darkened(0.3)
		material.roughness = 0.9
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = strength
		_made[key] = material
	return _made[key]


## A ribbed paper lantern hanging from `pos` (its top), `height` tall, with
## `words` brushed down the front (+Z, turned by `rot_y_deg`) and back.
static func lantern(parent: Node3D, pos: Vector3, height: float, color: Color, words := "", rot_y_deg := 0.0) -> Node3D:
	var key := "lantern_" + color.to_html()
	if not _made.has(key):
		var mesh := ArrayMesh.new()
		var paper := PackedVector2Array()
		var ribs := 9
		for i in ribs * 2 + 1:
			# In at every hoop, out between them, over a barrel's curve.
			var t := float(i) / (ribs * 2)
			var belly := 0.21 + 0.13 * sin(PI * t)
			paper.append(Vector2(belly * (1.0 if i % 2 == 1 else 0.955), -0.93 + 0.86 * t))
		_lathe(mesh, lit_paper(color, 0.9), paper, 20)
		var cap := FurnitureKit.black_iron()
		_lathe(mesh, cap, PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.21, -1.0), Vector2(0.21, -0.92), Vector2(0.0, -0.92)]), 20)
		_lathe(mesh, cap, PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.21, -0.08), Vector2(0.21, 0.0), Vector2(0.0, 0.0)]), 20)
		_made[key] = mesh
	var root := Node3D.new()
	root.name = "Lantern"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var shell := MeshInstance3D.new()
	shell.mesh = _made[key]
	shell.scale = Vector3.ONE * height
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shell)
	if words != "":
		var size := 0.62 * height / words.length()
		for side: float in [1.0, -1.0]:
			lettering(root, words, Vector3(0.0, -height * 0.5, side * height * 0.352), 0.0 if side > 0.0 else 180.0, minf(size, 0.3 * height), Color(0.05, 0.015, 0.01), true, true)
	return root


## Japanese lettering, `size` metres to the character, centred on `pos` and
## facing `rot_y_deg`; read downward when `upright`. `brush` picks the hand.
static func lettering(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, brush := false, upright := false) -> Label3D:
	var lines := "\n".join(words.split("")) if upright else words
	var label := text(parent, lines, pos, rot_y_deg, 128, color, true, size / 128.0)
	label.font = load(BRUSH_FONT if brush else SIGN_FONT)
	if upright:
		# The fonts leave nearly half a character between lines.
		label.line_spacing = 128.0 - label.font.get_height(128)
	return label


## Lettering in neon. The bloom gives it its halo, so it's only a little
## paler than its colour.
static func neon(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, upright := false) -> Label3D:
	return lettering(parent, words, pos, rot_y_deg, size, color.lerp(Color.WHITE, 0.18), false, upright)


## A split door curtain hung from the middle of its rod at `xform`, facing
## +Z: `words` go one character to a panel.
static func noren(parent: Node3D, batch: MeshBatch, xform: Transform3D, size: Vector2, words: String, cloth: Color, ink: Color) -> void:
	var panels := words.length()
	var width := size.x / panels
	var strips := 6
	var material := FurnitureKit.cloth(cloth)
	batch.rod(FurnitureKit.black_iron(), 0.018, xform * Vector3(-size.x / 2.0 - 0.1, 0.0, 0.0), xform * Vector3(size.x / 2.0 + 0.1, 0.0, 0.0), true)
	for panel in panels:
		var left := panel * width - size.x / 2.0 + 0.012
		var step := (width - 0.024) / strips
		for strip in strips:
			# Hangs in soft folds, deeper toward the hem.
			var a := _fold(panel, strip)
			var b := _fold(panel, strip + 1)
			var x0 := left + strip * step
			var top_a := Vector3(x0, 0.0, 0.0)
			var top_b := Vector3(x0 + step, 0.0, 0.0)
			var low_a := Vector3(x0, -size.y, a)
			var low_b := Vector3(x0 + step, -size.y, b)
			batch.triangle(material, low_a, low_b, top_b, xform)
			batch.triangle(material, low_a, top_b, top_a, xform)
		var face := xform * Vector3(left + width / 2.0, -size.y * 0.5, 0.04)
		lettering(parent, words[panel], face, rad_to_deg(xform.basis.get_euler().y), width * 0.62, ink, true)


static func _fold(panel: int, strip: int) -> float:
	return 0.028 * sin(strip * 1.35 + panel * 2.1)


## A paper menu slip on a wall: its words downward, the price at the foot.
static func slip(parent: Node3D, batch: MeshBatch, pos: Vector3, rot_y_deg: float, words: String, tone: Color) -> void:
	var out := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	batch.quad(MegablockKit.flat(tone, 0.95), Vector2(0.13, 0.5), Transform3D(out, pos))
	lettering(parent, words, pos + out * Vector3(0.0, 0.0, 0.006), rot_y_deg, minf(0.095, 0.44 / words.length()), Color(0.06, 0.03, 0.02), true, true)


## Lettering at `pos`, facing `rot_y_deg`. `glow` false lets the lights fall on it.
static func text(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, font_size: int, color: Color, glow := false, pixel := 0.002) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font_size = font_size
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.shaded = not glow
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	parent.add_child(label)
	return label


## An A-board with `words` chalked on the side facing +Z of it, under a
## `heading` in Japanese.
static func chalkboard(parent: Node3D, pos: Vector3, rot_y_deg: float, words: String, heading := "") -> void:
	var board := GrimeKit.model(parent, "standing_chalkboard_01", Vector3.ZERO)
	if board == null:
		return
	# Leans back from its feet to the hinge at the top.
	var feet := GrimeKit.bounds_of(board).end
	var slope := atan2(feet.z, feet.y)
	var chalk := text(board, words, Vector3(0.0, feet.y * 0.56, feet.z * 0.44 + CHALK_CLEAR), 0.0, 44, Color(0.86, 0.85, 0.8), true, 0.0024)
	chalk.name = "Chalk"
	chalk.rotation.x = -slope
	if heading != "":
		chalk.position += Vector3(0.0, -0.1, 0.1 * tan(slope))
		var top := lettering(board, heading, Vector3(0.0, feet.y * 0.83, feet.z * 0.17 + CHALK_CLEAR), 0.0, 0.17, Color(0.95, 0.35, 0.28), true)
		top.rotation.x = -slope
	# Measured where it was made, then put in its place.
	board.position = pos
	board.rotation_degrees.y = rot_y_deg


## A looping sound at a point, or a one-shot that frees itself.
static func sound(parent: Node3D, file: String, pos: Vector3, volume_db := 0.0, loop := false, reach := 14.0) -> AudioStreamPlayer3D:
	var path := "res://assets/audio/boozer/%s.ogg" % file
	var player := AudioStreamPlayer3D.new()
	player.name = file.to_pascal_case()
	var stream := load(path) as AudioStreamOggVorbis
	if loop and stream:
		stream = stream.duplicate() as AudioStreamOggVorbis
		stream.loop = true
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.unit_size = 4.0
	player.max_distance = reach
	player.position = pos
	parent.add_child(player)
	if not loop:
		player.finished.connect(player.queue_free)
	player.play()
	return player

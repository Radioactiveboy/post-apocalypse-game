class_name LiftKit
extends RefCounted
## What the lift hall (LiftHall) is made of: machine paint, signal lamps, LED
## boards and signs. The colours are the lift company's own: a sour machine
## green, cream enamel and vermilion, under red lamps and what's left of the cyan ones.
##
## The Japanese lettering has a font of its own, cut down to the characters
## used in scripts/lifts. After writing new ones there, run
## tools/ui/lift_fonts.py to add them.

const GREEN := Color(0.2, 0.36, 0.3)
const CREAM := Color(0.74, 0.69, 0.54)
const VERMILION := Color(0.72, 0.16, 0.07)
const BRASS := Color(0.86, 0.62, 0.27)
const LAMP := Color(1.0, 0.7, 0.36)
const JADE := Color(0.32, 1.0, 0.62)
const RED := Color(1.0, 0.16, 0.08)
const INK := Color(0.09, 0.07, 0.06)
const SIGN_FONT := "res://assets/fonts/DelaGothicOne-Lift.ttf"
const CYAN := Color(0.2, 0.85, 1.0)
const BRUSH_FONT := "res://assets/fonts/YujiBoku-Lift.ttf"
const LED_FONT := "res://assets/fonts/DotGothic16-Lift.ttf"
const SOUNDS := "res://assets/audio/lift/%s.ogg"

static var _made := {}


# --- Materials -------------------------------------------------------------

static func green() -> StandardMaterial3D:
	return _worn(GREEN)


static func cream() -> StandardMaterial3D:
	return _worn(CREAM.darkened(0.12))


static func vermilion() -> StandardMaterial3D:
	return _worn(VERMILION.darkened(0.22))


static func brass() -> StandardMaterial3D:
	return BoozerKit.brass()


## Old paint: chipped to the rust, grubby where hands go, and never once
## done again. Lies on the thing itself, so it turns when a drum does.
static func _worn(color: Color) -> StandardMaterial3D:
	var key := "worn" + color.to_html()
	if _made.has(key):
		return _made[key]
	const SIZE := 192
	var chips := FastNoiseLite.new()
	chips.seed = 48
	chips.frequency = 0.05
	chips.fractal_octaves = 5
	var grime := FastNoiseLite.new()
	grime.seed = 14
	grime.frequency = 0.02
	grime.fractal_octaves = 4
	var chipped := chips.get_seamless_image(SIZE, SIZE)
	var dirty := grime.get_seamless_image(SIZE, SIZE)
	var image := Image.create(SIZE, SIZE, true, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var chip := chipped.get_pixel(x, y).r
			var paint := color * (0.24 + 0.5 * dirty.get_pixel(x, y).r)
			var rust := Color(0.16, 0.075, 0.04) * (0.4 + 0.7 * chip)
			var edge := smoothstep(0.74, 0.8, chip)
			# A dark lip where the paint's lifting.
			var lip := 1.0 - 0.3 * smoothstep(0.66, 0.74, chip) * (1.0 - edge)
			image.set_pixel(x, y, (paint * lip).lerp(rust, edge))
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.62
	material.roughness = 0.72
	material.metallic = 0.15
	_made[key] = material
	return material


static func dark() -> StandardMaterial3D:
	return FurnitureKit.black_iron()


## The black in a shaft: takes no light at all.
static func void_black() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.004, 0.004, 0.005), 1.0)


## A lamp that can be switched on and off: a material of its own each time.
static func bulb(color: Color, lit: bool, strength := 3.0) -> StandardMaterial3D:
	var material := MegablockKit.glow(color, strength).duplicate() as StandardMaterial3D
	material.set_meta("color", color)
	material.set_meta("strength", strength)
	light_bulb(material, lit)
	return material


static func light_bulb(material: StandardMaterial3D, lit: bool) -> void:
	var color: Color = material.get_meta("color")
	material.albedo_color = color if lit else Color(color.r * 0.16 + 0.03, color.g * 0.16 + 0.03, color.b * 0.16 + 0.03)
	material.emission_energy_multiplier = float(material.get_meta("strength")) if lit else 0.0


# --- Lettering ----------------------------------------------------------------

## Painted Japanese, `size` metres to the character, centred on `pos` and
## facing `rot_y_deg`; read downward when `upright`. `lit` ignores the lights.
static func lettering(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, upright := false, brush := false, lit := false) -> Label3D:
	var label := BoozerKit.text(parent, "\n".join(words.split("")) if upright else words, pos, rot_y_deg, 128, color, lit, size / 128.0)
	label.font = load(BRUSH_FONT if brush else SIGN_FONT)
	if upright:
		label.line_spacing = 128.0 - label.font.get_height(128)
	return label


## Small English, `size` metres high.
static func caption(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, lit := false) -> Label3D:
	return BoozerKit.text(parent, words, pos, rot_y_deg, 64, color, lit, size / 46.0)


## An enamel plate with painted kanji and the English under it, its back on
## the wall at `pos`.
static func plate(parent: Node3D, pos: Vector3, rot_y_deg: float, kanji: String, english: String, wide := 1.2, back := CREAM, ink := INK) -> void:
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)), pos)
	var high := wide * 0.42
	var batch := MeshBatch.new()
	batch.bevel_box(dark(), Vector3(wide + 0.05, high + 0.05, 0.03), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.015)), 0.01, false)
	batch.bevel_box(MegablockKit.flat(back, 0.45), Vector3(wide, high, 0.02), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.035)), 0.006, false)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		batch.cylinder(brass(), 0.014, 0.012, frame * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s.x * (wide / 2.0 - 0.05), s.y * (high / 2.0 - 0.05), 0.048)), true, false, 8)
	batch.build(parent, "Plate", false)
	var size := minf(high * 0.5, (wide - 0.2) / maxf(kanji.length(), 1.0))
	lettering(parent, kanji, frame * Vector3(0.0, high * 0.12, 0.05), rot_y_deg, size, ink)
	var small := caption(parent, english, frame * Vector3(0.0, -high * 0.33, 0.05), rot_y_deg, high * 0.13, ink)
	FurnitureKit.fit_label(small, Vector2(wide - 0.16, high * 0.18))


## A line on an LED board, `size` metres high.
static func led(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color) -> Label3D:
	var label := BoozerKit.text(parent, words, pos, rot_y_deg, 64, color, true, size / 64.0)
	label.font = load(LED_FONT)
	return label


## A sheet of paper stuck up: kanji in red over typed English.
static func notice(parent: Node3D, pos: Vector3, rot_y_deg: float, tilt: float, kanji: String, words: String, size := Vector2(0.46, 0.62)) -> void:
	var sheet := Node3D.new()
	sheet.name = "Notice"
	sheet.position = pos
	sheet.rotation_degrees = Vector3(0.0, rot_y_deg, tilt)
	parent.add_child(sheet)
	var batch := MeshBatch.new()
	batch.box_at(MegablockKit.flat(UnclaimedKit.PAPER, 0.95), Vector3(size.x, size.y, 0.006), Vector3.ZERO, false)
	batch.build(sheet, "Paper", false)
	var top := 0.0
	if kanji != "":
		lettering(sheet, kanji, Vector3(0.0, size.y * 0.31, 0.006), 0.0, minf(size.y * 0.2, size.x * 0.86 / kanji.length()), UnclaimedKit.RED, false, true)
		top = size.y * 0.11
	var lines := UnclaimedKit.words(sheet, words, Vector3(0.0, -top, 0.006), 0.0, 0.05, UnclaimedKit.INK, UnclaimedKit.TYPED)
	FurnitureKit.fit_label(lines, Vector2(size.x * 0.84, size.y * (0.62 if kanji != "" else 0.84)))


## Marks a node and all it holds as never left out for a wall being in the
## way (DrawDistance can't tell that it shows through a gate or a window),
## but still not drawn past `reach` metres.
static func keep(node: Node, reach := 62.0) -> void:
	node.add_to_group(DrawDistance.KEEP)
	for part: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		if part.visibility_range_end <= 0.0:
			part.visibility_range_end = reach


# --- Sound -----------------------------------------------------------------------

static func sound(parent: Node, file: String, pos: Vector3, volume_db := 0.0, reach := 30.0, loop := false) -> AudioStreamPlayer3D:
	var player := WorldSounds.emitter(parent, volume_db, 0.0, reach)
	player.position = pos
	player.stream = _stream(file, loop)
	if not loop:
		player.finished.connect(player.queue_free)
	player.play()
	return player


static func _stream(file: String, loop: bool) -> AudioStream:
	var stream := load(SOUNDS % file) as AudioStream
	if loop:
		stream = stream.duplicate() as AudioStream
		(stream as AudioStreamOggVorbis).loop = true
	return stream


class_name LiftKit
extends RefCounted
## What the lift works (LiftWorks) are made of: machine paint, dials that
## come alive, signal lamps, signs, and the pieces the front, the rooms and
## the landings share. The colours are the lift company's own: a sour machine
## green, cream enamel, vermilion and brass.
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
const BRUSH_FONT := "res://assets/fonts/YujiBoku-Lift.ttf"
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


## New cast bronze, brighter than anything else down here.
static func bronze() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.8, 0.46, 0.17), 0.3, 0.75)


static func dark() -> StandardMaterial3D:
	return FurnitureKit.black_iron()


static func rope() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.26, 0.24, 0.21), 0.5, 0.6)


## The black in a shaft: takes no light at all.
static func void_black() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.004, 0.004, 0.005), 1.0)


## Woven straw matting, gone the colour of tea.
static func tatami() -> StandardMaterial3D:
	if not _made.has("tatami"):
		var image := Image.create(64, 64, true, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var weave := 0.86 + 0.1 * float((x / 2 + (y / 4) % 2) % 2) + 0.05 * sin(y * 1.57)
				var stain := 0.94 + 0.06 * sin(x * 0.2 + sin(y * 0.13) * 2.0)
				image.set_pixel(x, y, Color(0.5, 0.44, 0.26) * weave * stain)
		image.generate_mipmaps()
		var material := StandardMaterial3D.new()
		material.albedo_texture = ImageTexture.create_from_image(image)
		material.uv1_scale = Vector3(4.0, 4.0, 4.0)
		material.roughness = 0.95
		_made["tatami"] = material
	return _made["tatami"]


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


# --- Instruments ----------------------------------------------------------------

## A round gauge on a panel, facing +Z of `xform`, lit from behind when
## `glow` is. Returns the needle: turn it about Z, 2.2 to -2.2 for empty to full.
static func gauge(parent: Node3D, batch: MeshBatch, xform: Transform3D, radius: float, face: Material) -> Node3D:
	var flat := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	batch.cylinder(brass(), radius * 1.16, 0.035, xform * flat, true, false, 24)
	batch.cylinder(face, radius, 0.04, xform * flat, true, false, 24)
	for i in 11:
		var a := lerpf(2.2, -2.2, i / 10.0)
		var long := radius * (0.24 if i % 5 == 0 else 0.14)
		var way := Vector3(-sin(a), cos(a), 0.0)
		batch.box(MegablockKit.flat(VERMILION if i > 7 else INK, 0.6), Vector3(radius * 0.05, long, 0.002), xform * Transform3D(Basis(Vector3.BACK, a), way * (radius * 0.9 - long / 2.0) + Vector3(0.0, 0.0, 0.0215)), false)
	var needle := Node3D.new()
	needle.name = "Needle"
	needle.transform = xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.026))
	parent.add_child(needle)
	var hand := MeshBatch.new()
	hand.box(MegablockKit.flat(Color(0.5, 0.05, 0.02), 0.5), Vector3(radius * 0.06, radius * 0.86, 0.003), Transform3D(Basis.IDENTITY, Vector3(0.0, radius * 0.3, 0.0)), false)
	hand.cylinder(dark(), radius * 0.11, 0.008, flat, true, false, 10)
	hand.build(needle, "Hand", false)
	return needle


## A knife switch or a control lever: a slotted brass quadrant with a handle
## that turns about X. Returns the handle. Stands on `xform`, worked from +Z.
static func lever(parent: Node3D, batch: MeshBatch, xform: Transform3D, long := 0.42, knob := VERMILION) -> Node3D:
	batch.bevel_box(dark(), Vector3(0.16, 0.05, 0.3), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.025, 0.0)), 0.01, false)
	for s: float in [-1.0, 1.0]:
		batch.box(brass(), Vector3(0.012, 0.09, 0.26), xform * Transform3D(Basis.IDENTITY, Vector3(s * 0.045, 0.08, 0.0)), false)
	var handle := Node3D.new()
	handle.name = "Lever"
	handle.transform = xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0))
	parent.add_child(handle)
	var stick := MeshBatch.new()
	stick.rod(FurnitureKit.bright_metal(), 0.014, Vector3.ZERO, Vector3(0.0, long, 0.0), true)
	stick.cylinder(MegablockKit.flat(knob, 0.3), 0.034, 0.11, Transform3D(Basis.IDENTITY, Vector3(0.0, long, 0.0)), true, false, 12)
	stick.build(handle, "Stick", false)
	return handle


## Ribs, rows and glass: a cabinet of relays standing with its back at
## `xform`, front along +Z. `lamps` gets one material for each row's tell-tale.
static func relay_rack(batch: MeshBatch, xform: Transform3D, wide: float, high: float, lamps: Array[StandardMaterial3D], open := false, rng_seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var paint := green()
	const DEEP := 0.46
	batch.box(paint, Vector3(wide, high, 0.05), xform * _at(0.0, high / 2.0, 0.025), false)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(paint, Vector3(0.05, high, DEEP), xform * _at(s * (wide / 2.0 - 0.025), high / 2.0, DEEP / 2.0), 0.01, false)
	batch.bevel_box(paint, Vector3(wide, 0.22, DEEP), xform * _at(0.0, 0.11, DEEP / 2.0), 0.015, false)
	batch.bevel_box(paint, Vector3(wide + 0.04, 0.16, DEEP + 0.04), xform * _at(0.0, high - 0.08, DEEP / 2.0), 0.02, false)
	batch.add_solid(Vector3(wide, high, DEEP), xform * _at(0.0, high / 2.0, DEEP / 2.0))
	var rows := lamps.size()
	var from := 0.32
	var step := (high - 0.5) / rows
	var body := MegablockKit.flat(Color(0.05, 0.045, 0.04), 0.5)
	var copper := MegablockKit.flat(Color(0.62, 0.3, 0.14), 0.4, 0.6)
	for row in rows:
		var y := from + (row + 0.4) * step
		batch.box(dark(), Vector3(wide - 0.1, 0.03, 0.22), xform * _at(0.0, y - step * 0.36, 0.16), false)
		var count := int((wide - 0.26) / 0.13)
		for i in count:
			if rng.randf() < 0.08:
				continue  # Pulled, for spares.
			var x := -wide / 2.0 + 0.14 + i * 0.13
			batch.box(body, Vector3(0.095, step * 0.6, 0.12), xform * _at(x, y, 0.12), false)
			batch.cylinder(copper, 0.03, step * 0.32, xform * _at(x, y - step * 0.06, 0.2), true, false, 8)
			batch.box(brass(), Vector3(0.07, 0.014, 0.03), xform * _at(x, y + step * 0.2, 0.19), false)
		batch.box(lamps[row], Vector3(0.045, 0.045, 0.03), xform * _at(wide / 2.0 - 0.1, y, 0.2), false)
	# Doors: glass in an iron frame, or folded back out of the way.
	var hang := xform * _at(0.0, 0.0, DEEP)
	for s: float in [-1.0, 1.0]:
		var door := hang * Transform3D(Basis(Vector3.UP, s * 1.9 if open else 0.0), Vector3(s * (wide / 2.0 - 0.02), 0.0, 0.0))
		var half := wide / 2.0 - 0.03
		for y: float in [0.26, high - 0.2]:
			batch.box(dark(), Vector3(half, 0.05, 0.03), door * _at(-s * half / 2.0, y, 0.01), false)
		for x: float in [0.02, half - 0.02]:
			batch.box(dark(), Vector3(0.04, high - 0.46, 0.03), door * _at(-s * x, high / 2.0 + 0.03, 0.01), false)
		batch.box(brass(), Vector3(0.02, 0.14, 0.03), door * _at(-s * (half - 0.05), high * 0.52, 0.035), false)
		batch.quad(FurnitureKit.glass(), Vector2(half - 0.06, high - 0.5), door * _at(-s * half / 2.0, high / 2.0 + 0.03, 0.012), Color.WHITE, true)


## A pair of lift doors in their surround, the front on z = 0 facing +Z of
## `xform`: cream enamel gone brown at the edges, brass trim, a half-round dial
## over it with a needle. Gives back "needle" (turn it about Z, 1.4 to -1.4,
## ground to top) and "leaves" (slide them along X; they start `gap` apart).
static func lift_front(parent: Node3D, xform: Transform3D, number: int, lamp: StandardMaterial3D, face: StandardMaterial3D, behind: Material, gap := 0.0) -> Dictionary:
	var batch := MeshBatch.new()
	var leaves: Array[Node3D] = []
	batch.box(behind, Vector3(2.4, 2.5, 0.02), xform * _at(0.0, 1.25, -0.09), false)
	var steel := FurnitureKit.paint(Color(0.34, 0.33, 0.3))
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(green(), Vector3(0.42, 3.0, 0.24), xform * _at(s * 1.42, 1.5, 0.0), 0.03, false)
		batch.bevel_box(brass(), Vector3(0.05, 2.5, 0.05), xform * _at(s * 1.2, 1.25, 0.1), 0.012, false)
		# Four panels to a leaf, a brass plate worn by shoulders at the edge.
		var leaf := Node3D.new()
		leaf.name = "Leaf"
		leaf.transform = xform * _at(s * gap, 0.0, 0.0)
		parent.add_child(leaf)
		leaves.append(leaf)
		var door := MeshBatch.new()
		door.box(cream(), Vector3(1.17, 2.5, 0.06), _at(s * 0.59, 1.25, -0.02), false)
		for k in 4:
			door.bevel_box(steel, Vector3(0.9, 0.5, 0.03), _at(s * 0.6, 0.34 + k * 0.6, 0.015), 0.012, false)
		door.box(brass(), Vector3(0.06, 2.46, 0.03), _at(s * 0.045, 1.25, 0.018), false)
		door.build(leaf, "Door", false)
	batch.bevel_box(green(), Vector3(3.26, 0.94, 0.26), xform * _at(0.0, 2.97, 0.0), 0.03, false)
	batch.box(brass(), Vector3(2.44, 0.05, 0.07), xform * _at(0.0, 2.52, 0.1), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(2.4, 0.02, 0.3), xform * _at(0.0, 0.01, 0.16), false)
	batch.add_solid(Vector3(3.26, 3.4, 0.24), xform * _at(0.0, 1.7, 0.0))
	# The dial: a fan of brass with floors round it.
	var middle := xform * _at(0.0, 2.62, 0.14)
	var fan := PackedVector2Array([Vector2(-0.62, 0.0)])
	for i in 17:
		var a := PI * i / 16.0
		fan.append(Vector2(-cos(a), sin(a)) * 0.62)
	batch.prism(brass(), fan, 0.03, middle, false)
	var inner := PackedVector2Array()
	for point in fan:
		inner.append(point * 0.91 + Vector2(0.0, 0.015))
	batch.prism(face, inner, 0.036, middle, false)
	for i in 9:
		var a := lerpf(1.4, -1.4, i / 8.0)
		batch.box(MegablockKit.flat(INK, 0.6), Vector3(0.014, 0.09, 0.004), middle * Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a), cos(a), 0.0) * 0.49 + Vector3(0.0, 0.0, 0.019)), false)
	batch.bevel_box(dark(), Vector3(0.22, 0.42, 0.06), xform * _at(1.42, 1.25, 0.14), 0.015, false)
	batch.bevel_box(brass(), Vector3(0.16, 0.34, 0.02), xform * _at(1.42, 1.25, 0.175), 0.008, false)
	batch.cylinder(lamp, 0.036, 0.03, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(1.42, 1.32, 0.19)), true, false, 14)
	batch.cylinder(dark(), 0.036, 0.03, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(1.42, 1.18, 0.19)), true, false, 14)
	batch.build(parent, "LiftFront", false)
	var needle := Node3D.new()
	needle.name = "Needle"
	needle.transform = middle * _at(0.0, 0.0, 0.024)
	parent.add_child(needle)
	var hand := MeshBatch.new()
	hand.box(vermilion(), Vector3(0.022, 0.46, 0.006), _at(0.0, 0.22, 0.0), false)
	hand.cylinder(brass(), 0.05, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 14)
	hand.build(needle, "Hand", false)
	var yaw := rad_to_deg(xform.basis.get_euler().y)
	lettering(parent, "%d号機" % number, xform * Vector3(-1.02, 2.9, 0.14), yaw, 0.2, CREAM)
	caption(parent, "LIFT %d" % number, xform * Vector3(1.02, 2.92, 0.14), yaw, 0.11, CREAM)
	return {"needle": needle, "leaves": leaves}


# --- Sound -----------------------------------------------------------------------

static func sound(parent: Node, file: String, pos: Vector3, volume_db := 0.0, reach := 30.0, loop := false) -> AudioStreamPlayer3D:
	var player := WorldSounds.emitter(parent, volume_db, 0.0, reach)
	player.position = pos
	player.stream = _stream(file, loop)
	if not loop:
		player.finished.connect(player.queue_free)
	player.play()
	return player


## Not from anywhere: for the panels on screen.
static func click(parent: Node, file: String, volume_db := 0.0, pitch := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.stream = _stream(file, false)
	player.finished.connect(player.queue_free)
	parent.add_child(player)
	player.play()


static func _stream(file: String, loop: bool) -> AudioStream:
	var stream := load(SOUNDS % file) as AudioStream
	if loop:
		stream = stream.duplicate() as AudioStream
		(stream as AudioStreamOggVorbis).loop = true
	return stream


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

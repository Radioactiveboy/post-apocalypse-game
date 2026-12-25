class_name GachaKit
extends RefCounted
## Shared looks for the gacha alley: its own bubble lettering (a font cut to
## the characters scripts/gacha uses, by tools/gacha/print.py), capsules by
## the hundred, the capsule machines themselves, and its sounds.

const FONT := "res://assets/fonts/MochiyPopOne-Gacha.ttf"
const INSERTS := "res://assets/gacha/inserts.png"
const SOUNDS := "res://assets/audio/gacha/%s.ogg"
## The window card (inserts.png) of a machine with nothing in it, and of the
## one that swaps spares.
const SOLD_OUT := 7
const SPARES := 6

const PINK := Color(1.0, 0.25, 0.52)
const TEAL := Color(0.12, 0.88, 0.82)
const YELLOW := Color(1.0, 0.74, 0.16)
const CREAM := Color(0.95, 0.88, 0.74)
const INK := Color(0.08, 0.04, 0.06)
const CAPSULES: Array[Color] = [
	Color(0.9, 0.12, 0.18), Color(0.98, 0.62, 0.08), Color(0.12, 0.62, 0.72),
	Color(0.35, 0.68, 0.18), Color(0.93, 0.32, 0.55), Color(0.3, 0.26, 0.72), Color(0.97, 0.82, 0.2),
]
const CAPSULE_RANGE := 26.0
const MODELLED := 0.1

static var _made := {}


# --- Words ------------------------------------------------------------------------

static func words(parent: Node3D, text: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, upright := false, glow := true) -> Label3D:
	var label := Label3D.new()
	label.font = load(FONT)
	label.text = "\n".join(text.split("")) if upright else text
	label.font_size = 96
	label.pixel_size = size / 96.0
	label.modulate = color
	label.outline_size = 0
	label.shaded = not glow
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if upright:
		label.line_spacing = 100.0 - label.font.get_height(96)
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	parent.add_child(label)
	return label


## The same lettering on a screen.
static func label(text: String, size: int, color: Color, outline := 0) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_override("font", load(FONT))
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	if outline > 0:
		result.add_theme_color_override("font_outline_color", INK)
		result.add_theme_constant_override("outline_size", outline)
	return result


static func button(text: String, tone: Color, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.focus_mode = Control.FOCUS_NONE
	result.custom_minimum_size = Vector2(0, 50)
	var normal := UiStyle.box(tone, tone.lightened(0.35), 2, 14, 0.0)
	normal.border_width_bottom = 6
	normal.border_color = tone.darkened(0.45)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = tone.lightened(0.15)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.border_width_bottom = 2
	pressed.border_width_top = 4
	var off := normal.duplicate() as StyleBoxFlat
	off.bg_color = Color(0.2, 0.18, 0.2)
	off.border_color = Color(0.11, 0.1, 0.11)
	for state: Array in [["normal", normal], ["hover", hover], ["pressed", pressed], ["disabled", off]]:
		result.add_theme_stylebox_override(state[0], state[1])
	result.add_theme_font_override("font", load(FONT))
	result.add_theme_font_size_override("font_size", 17)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		result.add_theme_color_override(state, Color(1.0, 0.98, 0.94))
	result.add_theme_color_override("font_disabled_color", Color(0.45, 0.42, 0.44))
	result.pressed.connect(action)
	return result


## The picture of a toy for a menu.
static func picture(id: String) -> Texture2D:
	return load("res://assets/gacha/toys/%s.png" % id)


static func stars(id: String) -> String:
	return "*".repeat(int(GachaSets.rarity(id)["stars"])).replace("*", "★")


# --- Materials --------------------------------------------------------------------

static func inserts() -> StandardMaterial3D:
	if not _made.has("inserts"):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(INSERTS)
		material.roughness = 0.5
		# Printed on a light box.
		material.emission_enabled = true
		material.emission_texture = material.albedo_texture
		material.emission_energy_multiplier = 0.4
		_made["inserts"] = material
	return _made["inserts"]


static func insert_uv(card: int) -> Rect2:
	return Rect2((card % 4) / 4.0, (card / 4) / 2.0, 0.25, 0.5)


## The clear plastic of the drums. Thin: it's mostly edges and glints.
static func clear() -> StandardMaterial3D:
	if not _made.has("clear"):
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.8, 0.93, 0.95, 0.1)
		material.roughness = 0.08
		_made["clear"] = material
	return _made["clear"]


## A machine's moulded plastic: bright, once, and rubbed dull.
static func enamel(tone: Color) -> StandardMaterial3D:
	var key := "enamel_" + tone.to_html()
	if not _made.has(key):
		var material := FurnitureKit.paint(Color(0.5, 0.5, 0.5)).duplicate() as StandardMaterial3D
		# Keeps the dents, loses the rust.
		material.albedo_texture = null
		material.albedo_color = tone.darkened(0.12)
		material.metallic = 0.0
		material.metallic_texture = null
		material.roughness = 0.45
		_made[key] = material
	return _made[key]


# --- Capsules -----------------------------------------------------------------------

## A capsule MODELLED metres across: the lower half takes the instance's colour, the
## top is milky.
static func capsule_mesh(sides := 10, rings := 3) -> ArrayMesh:
	var key := "capsule_%d" % sides
	if _made.has(key):
		return _made[key]
	var tinted := StandardMaterial3D.new()
	tinted.vertex_color_use_as_albedo = true
	tinted.vertex_color_is_srgb = true
	tinted.roughness = 0.25
	var milky := StandardMaterial3D.new()
	milky.albedo_color = Color(0.93, 0.92, 0.88)
	milky.roughness = 0.2
	var batch := MeshBatch.new()
	for half: Array in [[tinted, -90.0, 0.0], [milky, 0.0, 90.0]]:
		var profile := PackedVector2Array()
		for i in rings + 1:
			var a := deg_to_rad(lerpf(half[1], half[2], float(i) / rings))
			profile.append(Vector2(maxf(cos(a), 0.0001), sin(a)) * MODELLED / 2.0)
		batch.lathe(half[0], profile, Transform3D.IDENTITY, sides)
	var holder := Node3D.new()
	_made[key] = batch.build(holder, "Capsule").mesh
	holder.free()
	return _made[key]


## A heap of capsules as one MultiMesh: `places` are [Transform3D, Color],
## the transform's scale being how far across it is.
static func capsules(parent: Node3D, places: Array, node_name := "Capsules", sides := 10) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = capsule_mesh(sides)
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, (places[i][0] as Transform3D).scaled_local(Vector3.ONE / MODELLED))
		multi.set_instance_color(i, places[i][1])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = multi
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = CAPSULE_RANGE
	parent.add_child(instance)
	return instance


## Capsules `width` across, settled in a drum of `size` whose floor's middle
## is at `base`, two deep, all colours but mostly `tone`.
static func fill(places: Array, base: Transform3D, size: Vector3, width: float, tone: Color, rng: RandomNumberGenerator, level := 0.85) -> void:
	var across := int(size.x / width)
	var up := int(size.y * level / (width * 0.88))
	var pitch := size.x / across
	for row in up:
		for col in across:
			for deep in 2:
				if row == up - 1 and rng.randf() < 0.4:
					continue
				var shift := pitch * 0.25 * (1.0 if row % 2 == 0 else -1.0)
				var at := Vector3((col + 0.5) * pitch - size.x / 2.0 + clampf(shift, -0.5, 0.5) * (0.6 if size.x > across * width * 1.05 else 0.35), width * (0.5 + row * 0.88), size.z / 2.0 - width * (0.55 + deep * 0.95))
				at += Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.06, 0.06), rng.randf_range(-0.05, 0.0)) * width
				var turn := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
				places.append([base * Transform3D(turn.scaled(Vector3.ONE * width), at), tone if rng.randf() < 0.45 else CAPSULES[rng.randi() % CAPSULES.size()]])


# --- Machines -----------------------------------------------------------------------

## A small machine for making up a bank: 0.5 wide, 0.74 high, 0.46 deep,
## standing on `xform` and facing its +Z. `card` is its window card.
static func bank_machine(batch: MeshBatch, places: Array, xform: Transform3D, tone: Color, card: int, rng: RandomNumberGenerator) -> void:
	var paint := enamel(tone)
	var iron := FurnitureKit.black_iron()
	var at := func(x: float, y: float, z: float) -> Transform3D: return xform * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.bevel_box(paint, Vector3(0.49, 0.32, 0.44), at.call(0.0, 0.16, -0.02), 0.015, false)
	batch.box(paint, Vector3(0.49, 0.05, 0.44), at.call(0.0, 0.715, -0.02), false)
	batch.box(paint, Vector3(0.49, 0.4, 0.03), at.call(0.0, 0.5, -0.225), false)
	for s: float in [-1.0, 1.0]:
		batch.box(paint, Vector3(0.03, 0.38, 0.4), at.call(s * 0.23, 0.5, -0.02), false)
	batch.quad(clear(), Vector2(0.44, 0.37), at.call(0.0, 0.505, 0.185))
	# Its card, up against the glass on one side.
	batch.quad_from_sheet(inserts(), Vector2(0.2, 0.2), at.call(-0.115, 0.585, 0.178), insert_uv(card))
	if card != SOLD_OUT:
		fill(places, at.call(0.0, 0.325, 0.0), Vector3(0.42, 0.36, 0.34), 0.088, tone.lightened(0.2), rng, rng.randf_range(0.45, 0.95))
	batch.box(FurnitureKit.steel(), Vector3(0.2, 0.2, 0.02), at.call(-0.1, 0.17, 0.205), false)
	var knob: Transform3D = at.call(-0.1, 0.18, 0.23)
	knob = knob * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3)), Vector3.ZERO)
	batch.cylinder(FurnitureKit.bright_metal(), 0.06, 0.03, knob * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 14)
	batch.box(FurnitureKit.bright_metal(), Vector3(0.1, 0.024, 0.03), knob * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.025)), false)
	batch.box(iron, Vector3(0.15, 0.13, 0.02), at.call(0.13, 0.12, 0.206), false)
	batch.box(MegablockKit.flat(Color(0.02, 0.015, 0.02)), Vector3(0.12, 0.09, 0.02), at.call(0.13, 0.12, 0.212), false)


## The body of one of the machines you can play (GachaMachine): 0.86 wide,
## 1.72 high, standing at the origin and facing +Z. The crank's a separate
## node, "Crank", so that it can turn. Used in the alley and up close on
## GachaStage.
static func big_machine(parent: Node3D, set_id: String) -> void:
	var tone := Color(0.92, 0.36, 0.55)
	var card := SPARES
	var heading := "おまけ"
	var under := "SPARES"
	if set_id != "":
		var entry: Dictionary = GachaSets.SETS[set_id]
		tone = entry["tone"]
		card = entry["card"]
		heading = "ガチャ"
		under = "1 KIN"
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(set_id)
	var batch := MeshBatch.new()
	var paint := enamel(tone)
	var dark := enamel(tone.darkened(0.4))
	var chrome := FurnitureKit.bright_metal()
	batch.box(FurnitureKit.black_iron(), Vector3(0.78, 0.08, 0.5), _at(0.0, 0.04, -0.03), false)
	batch.bevel_box(paint, Vector3(0.86, 0.7, 0.58), _at(0.0, 0.42, 0.0), 0.03, false)
	# Coin plate, and the chute beside it.
	batch.bevel_box(dark, Vector3(0.78, 0.52, 0.03), _at(0.0, 0.46, 0.29), 0.012, false)
	batch.cylinder(FurnitureKit.steel(), 0.15, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.17, 0.48, 0.31)), true, false, 28)
	batch.box(BoozerKit.brass(), Vector3(0.1, 0.05, 0.03), _at(-0.17, 0.675, 0.31), false)
	batch.box(MegablockKit.flat(INK), Vector3(0.055, 0.01, 0.035), _at(-0.17, 0.68, 0.312), false)
	batch.lathe(chrome, PackedVector2Array([Vector2(0.105, 0.0), Vector2(0.135, 0.02), Vector2(0.135, 0.04), Vector2(0.105, 0.03)]), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.19, 0.4, 0.3)), 24)
	batch.cylinder(MegablockKit.flat(Color(0.015, 0.01, 0.015)), 0.112, 0.012, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.19, 0.4, 0.31)), true, false, 24)
	batch.box(chrome, Vector3(0.3, 0.02, 0.14), _at(0.19, 0.245, 0.36), false)
	batch.box(chrome, Vector3(0.3, 0.05, 0.015), _at(0.19, 0.265, 0.43), false)
	for s: float in [-1.0, 1.0]:
		batch.box(chrome, Vector3(0.015, 0.05, 0.14), _at(0.19 + s * 0.15, 0.265, 0.36), false)
	# The drum: a clear box on chrome corners, full to the top.
	batch.box(paint, Vector3(0.8, 0.6, 0.04), _at(0.0, 1.08, -0.25), false)
	batch.box(chrome, Vector3(0.84, 0.035, 0.56), _at(0.0, 0.785, 0.0), false)
	for x: float in [-0.4, 0.4]:
		for z: float in [-0.255, 0.255]:
			batch.box(chrome, Vector3(0.035, 0.6, 0.035), _at(x, 1.08, z), false)
	batch.quad(clear(), Vector2(0.78, 0.6), _at(0.0, 1.08, 0.262))
	for s: float in [-1.0, 1.0]:
		batch.quad(clear(), Vector2(0.5, 0.6), Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(s * 0.405, 1.08, 0.0)))
	batch.quad_from_sheet(inserts(), Vector2(0.34, 0.34), _at(-0.2, 1.2, 0.25), insert_uv(card))
	# The lit header.
	batch.bevel_box(paint, Vector3(0.88, 0.3, 0.6), _at(0.0, 1.53, 0.0), 0.05, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.93, 0.76), 0.7), Vector3(0.74, 0.2, 0.02), _at(0.0, 1.53, 0.297), false)
	for s: float in [-1.0, 1.0]:
		batch.box(MegablockKit.glow(TEAL if set_id != "" else YELLOW, 1.8), Vector3(0.02, 0.6, 0.015), _at(s * 0.395, 1.08, 0.283), false)
	batch.build(parent, "Body")
	var places: Array = []
	fill(places, _at(0.0, 0.805, 0.0), Vector3(0.76, 0.56, 0.48), 0.125, tone.lightened(0.15), rng, 0.86)
	capsules(parent, places, "Drum", 14)
	words(parent, heading, Vector3(-0.12, 1.53, 0.31), 0.0, 0.135, tone.darkened(0.2))
	words(parent, under, Vector3(0.245, 1.53, 0.31), 0.0, 0.052 if set_id != "" else 0.038, INK)
	words(parent, "まわす", Vector3(-0.31, 0.27, 0.31), 0.0, 0.05, CREAM)
	words(parent, "TURN", Vector3(-0.15, 0.268, 0.31), 0.0, 0.035, CREAM)
	var crank := Node3D.new()
	crank.name = "Crank"
	crank.position = Vector3(-0.17, 0.48, 0.33)
	parent.add_child(crank)
	var knob := MeshBatch.new()
	knob.cylinder(chrome, 0.1, 0.035, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 24)
	knob.bevel_box(chrome, Vector3(0.19, 0.045, 0.06), _at(0.0, 0.0, 0.04), 0.014, false)
	knob.box(FurnitureKit.paint(Color(0.75, 0.05, 0.05)), Vector3(0.03, 0.02, 0.01), _at(0.07, 0.0, 0.072), false)
	knob.build(crank, "Knob")


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


# --- Sound --------------------------------------------------------------------------

## A machine's jingle, going round and round.
static func jingle(parent: Node3D, tune: int, pos: Vector3) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.name = "Jingle"
	var stream := (load(SOUNDS % ("tune_%d" % tune)) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = -13.0
	player.unit_size = 1.6
	player.max_distance = 11.0
	player.position = pos
	parent.add_child(player)
	return player

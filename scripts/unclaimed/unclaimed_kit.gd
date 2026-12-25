class_name UnclaimedKit
extends RefCounted
## What Unclaimed Effects is made of: its three kinds of lettering (fonts cut
## by tools/unclaimed/print.py), the tin dispensers, walls of numbered
## drawers, dead people's work clothes, candles, and its sounds.

const BRUSH := "res://assets/fonts/YujiBoku-Unclaimed.ttf"
const STENCIL := "res://assets/fonts/SairaStencilOne-Unclaimed.ttf"
const TYPED := "res://assets/fonts/SpecialElite-Unclaimed.ttf"
const PORTRAITS := "res://assets/unclaimed/portraits.png"
const SOUNDS := "res://assets/audio/unclaimed/%s.ogg"

const SODIUM := Color(1.0, 0.62, 0.28)
const BONE := Color(0.72, 0.62, 0.45)
const INK := Color(0.09, 0.065, 0.05)
const RED := Color(0.42, 0.1, 0.06)
const PAPER := Color(0.5, 0.43, 0.31)
const AMBER := Color(1.0, 0.6, 0.2)
const DRAWER := Vector2(0.34, 0.25)
const NOTICES := 6

static var _made := {}


# --- Words ------------------------------------------------------------------------

## Painted lettering, lit only by whatever's near it.
static func words(parent: Node3D, text: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, font := BRUSH, upright := false) -> Label3D:
	var label := Label3D.new()
	label.font = load(font)
	label.text = "\n".join(text.split("")) if upright else text
	label.font_size = 96
	label.pixel_size = size / 96.0
	label.modulate = color
	label.outline_size = 0
	label.shaded = true
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if upright:
		label.line_spacing = 100.0 - label.font.get_height(96)
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	parent.add_child(label)
	return label


## The same on a form or a plate, on screen.
static func label(text: String, size: int, color: Color, font := TYPED) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_override("font", load(font))
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	return result


## A stencilled iron plate.
static func button(text: String, action: Callable) -> Button:
	var result := Button.new()
	result.text = text
	result.focus_mode = Control.FOCUS_NONE
	result.custom_minimum_size = Vector2(0, 46)
	var normal := UiStyle.box(Color(0.15, 0.105, 0.075), Color(0.42, 0.27, 0.14), 2, 2, 0.0)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.26, 0.165, 0.09)
	hover.border_color = SODIUM
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.08, 0.055, 0.04)
	var off := normal.duplicate() as StyleBoxFlat
	off.bg_color = Color(0.1, 0.085, 0.07)
	off.border_color = Color(0.2, 0.16, 0.12)
	for state: Array in [["normal", normal], ["hover", hover], ["pressed", pressed], ["disabled", off]]:
		result.add_theme_stylebox_override(state[0], state[1])
	result.add_theme_font_override("font", load(STENCIL))
	result.add_theme_font_size_override("font_size", 18)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		result.add_theme_color_override(state, Color(0.93, 0.74, 0.46))
	result.add_theme_color_override("font_disabled_color", Color(0.42, 0.35, 0.28))
	result.pressed.connect(action)
	return result


## A sheet of Dagbore's buff paper, long past its best.
static func form(margin := 16.0) -> StyleBoxTexture:
	if not _made.has("form"):
		var noise := FastNoiseLite.new()
		noise.seed = 90
		noise.frequency = 0.008
		noise.fractal_octaves = 5
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.45, 0.375, 0.26))
		ramp.set_color(1, Color(0.57, 0.49, 0.36))
		var texture := NoiseTexture2D.new()
		texture.width = 420
		texture.height = 600
		texture.noise = noise
		texture.color_ramp = ramp
		_made["form"] = texture
	var style := StyleBoxTexture.new()
	style.texture = _made["form"]
	style.set_content_margin_all(margin)
	return style


## The picture of a thing for a menu.
static func picture(id: String) -> Texture2D:
	return load("res://assets/unclaimed/things/%s.png" % id)


## The block's rusted steel, with none of the paint left on it.
static func rust() -> StandardMaterial3D:
	if not _made.has("rust"):
		var material := MegablockKit.rusted_metal().duplicate() as StandardMaterial3D
		material.albedo_color = Color(0.36, 0.27, 0.215)
		_made["rust"] = material
	return _made["rust"]


static func portrait_uv(hand: String) -> Rect2:
	return photo_uv(UnclaimedFiles.ids().find(hand))


## Which bit of portraits.png a photograph's on: the dead, in order, and then
## NOTICES more people that somebody's looking for.
static func photo_uv(cell: int) -> Rect2:
	return Rect2((cell % 4) / 4.0, (cell / 4) / 3.0, 0.25, 1.0 / 3.0)


## The photograph off somebody's file, for a menu.
static func portrait(hand: String) -> Texture2D:
	var picture := AtlasTexture.new()
	picture.atlas = load(PORTRAITS)
	picture.region = Rect2(portrait_uv(hand).position * picture.atlas.get_size(), portrait_uv(hand).size * picture.atlas.get_size())
	return picture


static func portraits() -> StandardMaterial3D:
	if not _made.has("portraits"):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(PORTRAITS)
		material.albedo_color = Color(0.85, 0.82, 0.78)
		material.roughness = 0.6
		_made["portraits"] = material
	return _made["portraits"]


# --- Drawers --------------------------------------------------------------------------

## A numbered drawer front, DRAWER in size with a gap round it, facing +Z.
static func _drawer_mesh() -> ArrayMesh:
	if not _made.has("drawer"):
		var batch := MeshBatch.new()
		batch.bevel_box(MegablockKit.flat(Color(0.26, 0.2, 0.15), 0.6, 0.5), Vector3(DRAWER.x - 0.018, DRAWER.y - 0.018, 0.3), _at(0.0, 0.0, -0.13), 0.008, false)
		batch.box(MegablockKit.flat(Color(0.42, 0.36, 0.25)), Vector3(0.13, 0.055, 0.006), _at(0.0, 0.045, 0.021), false)
		batch.box(MegablockKit.flat(INK), Vector3(0.07, 0.014, 0.007), _at(-0.015, 0.047, 0.022), false)
		batch.box(FurnitureKit.black_iron(), Vector3(0.09, 0.018, 0.03), _at(0.0, -0.035, 0.034), false)
		var holder := Node3D.new()
		_made["drawer"] = batch.build(holder, "Drawer").mesh
		holder.free()
	return _made["drawer"]


## A block of drawers, `cols` by `rows`, on `xform`'s plane with its bottom
## middle at the origin. Some stick out and some are gone.
static func drawers(parent: Node3D, batch: MeshBatch, xform: Transform3D, cols: int, rows: int, rng: RandomNumberGenerator) -> void:
	var size := Vector2(cols, rows) * DRAWER
	batch.box(MegablockKit.flat(Color(0.03, 0.025, 0.02)), Vector3(size.x, size.y, 0.02), xform * _at(0.0, size.y / 2.0, -0.02), false)
	var iron := rust()
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.05, size.y + 0.05, 0.12), xform * _at(s * size.x / 2.0, size.y / 2.0, 0.02), false)
	batch.box(iron, Vector3(size.x + 0.05, 0.05, 0.12), xform * _at(0.0, size.y + 0.02, 0.02), false)
	var places: Array[Transform3D] = []
	for col in cols:
		for row in rows:
			var roll := rng.randf()
			if roll < 0.035:
				continue
			var out := 0.16 * rng.randf() if roll > 0.9 else 0.0
			var tip := Basis(Vector3.RIGHT, 0.12 * out / 0.16) * Basis(Vector3.BACK, rng.randf_range(-0.012, 0.012))
			places.append(Transform3D(tip, Vector3((col + 0.5) * DRAWER.x - size.x / 2.0, (row + 0.5) * DRAWER.y - size.y / 2.0, out)))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _drawer_mesh()
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = "Drawers"
	instance.multimesh = multi
	instance.transform = xform * _at(0.0, size.y / 2.0, 0.0)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance, true)


# --- Dispensers -------------------------------------------------------------------------

## The body of a dispenser (UnclaimedDispenser): 0.92 wide and 2 high,
## standing at the origin and facing +Z. The lever's a separate node,
## "Lever", so that it can be pulled. With no `hand` it's the returns
## hopper. Used in the office and up close on UnclaimedStage.
static func dispenser(parent: Node3D, hand: String) -> void:
	var batch := MeshBatch.new()
	var plate_iron := rust()
	var body := FurnitureKit.paint(Color(0.27, 0.2, 0.15))
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.steel()
	var rivet := FurnitureKit.gunmetal()
	var black := MegablockKit.flat(Color(0.012, 0.01, 0.008))
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.12, 0.1, 0.5), _at(s * 0.36, 0.05, -0.03), false)
		batch.box(body, Vector3(0.05, 0.82, 0.56), _at(s * 0.435, 1.42, 0.0), false)
	batch.bevel_box(body, Vector3(0.92, 0.92, 0.58), _at(0.0, 0.55, 0.0), 0.02, false)
	batch.box(body, Vector3(0.92, 0.82, 0.05), _at(0.0, 1.42, -0.26), false)
	batch.bevel_box(plate_iron, Vector3(0.98, 0.2, 0.64), _at(0.0, 1.9, 0.0), 0.025, false)
	batch.box(plate_iron, Vector3(0.94, 0.07, 0.6), _at(0.0, 1.03, 0.0), false)
	for x: float in [-0.42, 0.42]:
		for k in 9:
			batch.cylinder(rivet, 0.012, 0.014, Transform3D(_facing(), Vector3(x, 0.17 + k * 0.1, 0.294)), true, false, 6)
	for k in 9:
		batch.cylinder(rivet, 0.012, 0.014, Transform3D(_facing(), Vector3(-0.44 + k * 0.11, 1.975, 0.32)), true, false, 6)
	# The coin plate, worn bright round the slot, with the bull over it.
	batch.box(plate_iron, Vector3(0.3, 0.5, 0.02), _at(0.22, 0.72, 0.296), false)
	batch.box(BoozerKit.brass(), Vector3(0.13, 0.17, 0.02), _at(0.22, 0.62, 0.304), false)
	batch.box(black, Vector3(0.012, 0.07, 0.02), _at(0.22, 0.64, 0.308), false)
	# A tray for it to land in.
	batch.box(black, Vector3(0.42, 0.25, 0.02), _at(-0.17, 0.4, 0.284), false)
	batch.box(iron, Vector3(0.48, 0.03, 0.2), _at(-0.17, 0.26, 0.37), false)
	batch.box(iron, Vector3(0.48, 0.08, 0.02), _at(-0.17, 0.29, 0.47), false)
	batch.box(iron, Vector3(0.48, 0.04, 0.05), _at(-0.17, 0.54, 0.3), false)
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.02, 0.1, 0.2), _at(-0.17 + s * 0.23, 0.3, 0.37), false)
	batch.cylinder(iron, 0.07, 0.09, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.5, 0.92, 0.2)), true, false, 16)
	# The bulb in its guard on top, still working.
	var bulb := MegablockKit.glow(AMBER, 1.5 if hand != "" else 1.0)
	batch.cylinder(iron, 0.06, 0.05, _at(-0.3, 2.02, 0.1))
	batch.cylinder(bulb, 0.03, 0.09, _at(-0.3, 2.08, 0.1))
	for k in 6:
		var a := TAU * k / 6.0
		batch.rod(iron, 0.004, Vector3(-0.3 + cos(a) * 0.05, 2.04, 0.1 + sin(a) * 0.05), Vector3(-0.3 + cos(a) * 0.022, 2.17, 0.1 + sin(a) * 0.022))
	if hand != "":
		_stock(batch, UnclaimedFiles.HANDS[hand]["tone"], hash(hand))
	else:
		# Down there it's only dark. It takes spoons.
		batch.box(black, Vector3(0.8, 0.76, 0.02), _at(0.0, 1.44, 0.1), false)
		for k in 5:
			var teeth := Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-0.3 + k * 0.15, 1.2, 0.16))
			batch.box(steel, Vector3(0.05, 0.2, 0.03), teeth, false)
			batch.box(steel, Vector3(0.05, 0.2, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(-0.23 + k * 0.15, 1.66, 0.16)), false)
	# Bars, and mesh behind them.
	batch.quad(MegablockKit.railing_mesh(), Vector2(0.82, 0.8), _at(0.0, 1.43, 0.262))
	for x: float in [-0.42, 0.42]:
		batch.box(plate_iron, Vector3(0.05, 0.8, 0.04), _at(x, 1.43, 0.28), false)
	for k in 2:
		batch.rod(iron, 0.011, Vector3(-0.42, 1.28 + k * 0.28, 0.285), Vector3(0.42, 1.28 + k * 0.28, 0.285))
	batch.build(parent, "Body")
	var plate := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.075), Vector3(0.22, 0.86, 0.31))
	var badge := MeshBatch.new()
	DagboreEmblem.add_cog(badge, plate, 0.14)
	DagboreEmblem.add_bull(badge, plate)
	badge.build(parent, "Badge", false)
	var kanji: String = UnclaimedFiles.HANDS[hand]["kanji"] if hand != "" else "返納口"
	var site: String = UnclaimedFiles.HANDS[hand]["site"] if hand != "" else "Returned issue"
	words(parent, kanji, Vector3(-0.17, 1.915, 0.327), 0.0, 0.115, BONE)
	words(parent, site.to_upper(), Vector3(0.28, 1.915, 0.327), 0.0, 0.036, BONE, STENCIL)
	words(parent, "1 KIN" if hand != "" else "5 PIECES", Vector3(0.22, 0.505, 0.309), 0.0, 0.045, BONE, STENCIL)
	words(parent, "無縁品", Vector3(-0.17, 0.72, 0.294), 0.0, 0.13, BONE)
	words(parent, "SOLD AS FOUND", Vector3(-0.17, 0.605, 0.294), 0.0, 0.034, BONE, STENCIL)
	var lever := Node3D.new()
	lever.name = "Lever"
	lever.position = Vector3(0.57, 0.92, 0.2)
	lever.rotation.x = -0.25
	parent.add_child(lever)
	var arm := MeshBatch.new()
	arm.rod(steel, 0.018, Vector3.ZERO, Vector3(0.0, 0.46, 0.0))
	arm.cylinder(plate_iron, 0.035, 0.16, _at(0.0, 0.48, 0.0))
	arm.cylinder(iron, 0.045, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), true, false, 14)
	arm.build(lever, "Arm")


## Tins in the cage, on their sides, their labels every which way.
static func _stock(batch: MeshBatch, tone: Color, which: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = which
	var metals: Array[Material] = [FurnitureKit.paint(Color(0.24, 0.21, 0.17)), rust(), FurnitureKit.gunmetal()]
	var band := MegablockKit.flat(tone, 0.8)
	var labels := UnclaimedThings.papers()
	for col in 3:
		for row in 5:
			if row == 4 and rng.randf() < 0.6:
				continue
			var at := Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), Vector3((col - 1) * 0.265 + rng.randf_range(-0.01, 0.01), 1.14 + row * 0.146, 0.02 + rng.randf_range(-0.05, 0.05)))
			batch.box(metals[rng.randi() % 3], Vector3(0.245, 0.136, 0.36), at, false)
			batch.box(band, Vector3(0.249, 0.05, 0.364), at, false)
			if rng.randf() < 0.75:
				batch.quad_from_sheet(labels, Vector2(0.1, 0.1), at * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.2, 0.2)), Vector3(rng.randf_range(-0.05, 0.05), 0.0, 0.185)), UnclaimedThings.paper_uv(UnclaimedThings.TIN_LABEL))


# --- Clothes and candles --------------------------------------------------------------------

## Somebody's working clothes on a hoist hook at the origin, hanging down
## about 1.7 m: coat, helmet, boots by their laces.
static func clothes(kind: int) -> ArrayMesh:
	var key := "clothes_%d" % kind
	if _made.has(key):
		return _made[key]
	var tones: Array[Color] = [Color(0.27, 0.2, 0.12), Color(0.14, 0.16, 0.17), Color(0.24, 0.13, 0.065), Color(0.2, 0.2, 0.14)]
	var cloth := MegablockKit.flat(tones[kind % 4], 0.95)
	var dark := MegablockKit.flat(tones[kind % 4].darkened(0.4), 0.95)
	var iron := MegablockKit.flat(Color(0.14, 0.12, 0.11), 0.5, 0.8)
	var batch := MeshBatch.new()
	batch.rod(iron, 0.01, Vector3.ZERO, Vector3(0.0, -0.2, 0.0))
	batch.rod(iron, 0.012, Vector3(-0.24, -0.27, 0.0), Vector3(0.0, -0.2, 0.0))
	batch.rod(iron, 0.012, Vector3(0.24, -0.27, 0.0), Vector3(0.0, -0.2, 0.0))
	var flat := Basis.from_scale(Vector3(1.0, 1.0, 0.5))
	var long := 1.25 if kind % 2 == 0 else 0.92
	batch.lathe(cloth, PackedVector2Array([Vector2(0.31, -0.2 - long), Vector2(0.29, -0.2 - long * 0.7), Vector2(0.235, -0.75), Vector2(0.26, -0.45), Vector2(0.25, -0.31), Vector2(0.1, -0.23), Vector2(0.09, -0.17)]), Transform3D(flat, Vector3.ZERO), 14)
	# Stiff with whatever's in it, and open down the front.
	batch.box(dark, Vector3(0.018, long - 0.1, 0.02), _at(0.01, -0.25 - long / 2.0, 0.142), false)
	batch.box(dark, Vector3(0.5, 0.045, 0.26), _at(0.0, -0.78, 0.0), false)
	for s: float in [-1.0, 1.0]:
		var arm := Transform3D(Basis(Vector3.BACK, s * 0.13) * Basis.from_scale(Vector3(0.9, 1.0, 1.1)), Vector3(s * 0.24, -0.29, 0.0))
		batch.lathe(cloth, PackedVector2Array([Vector2(0.062, -0.66), Vector2(0.075, -0.6), Vector2(0.07, -0.35), Vector2(0.088, -0.08), Vector2(0.05, 0.03)]), arm, 10)
		batch.box(dark, Vector3(0.13, 0.15, 0.02), _at(s * 0.13, -0.98, 0.135), false)
		# Boots, hung lower than the hem.
		var boot := Vector3(s * 0.09, -0.42 - long, 0.05 * s)
		batch.rod(dark, 0.006, Vector3(0.0, -0.2 - long + 0.1, 0.0), boot + Vector3(0.0, 0.12, 0.0))
		batch.lathe(dark, PackedVector2Array([Vector2(0.05, -0.1), Vector2(0.055, 0.0), Vector2(0.062, 0.14)]), Transform3D(Basis.IDENTITY, boot), 10)
		batch.bevel_box(dark, Vector3(0.09, 0.075, 0.22), _at(boot.x, boot.y - 0.11, boot.z + 0.06), 0.025, false)
	# The helmet, over the hook.
	var hat := MegablockKit.flat([Color(0.42, 0.28, 0.07), Color(0.3, 0.29, 0.26), Color(0.35, 0.12, 0.06), Color(0.42, 0.28, 0.07)][kind % 4], 0.6)
	batch.lathe(hat, PackedVector2Array([Vector2(0.18, -0.13), Vector2(0.175, -0.12), Vector2(0.135, -0.11), Vector2(0.125, -0.04), Vector2(0.08, 0.03), Vector2(0.0001, 0.05)]), Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0.0, 0.0, 0.02)), 16)
	batch.box(iron, Vector3(0.06, 0.06, 0.05), _at(0.0, -0.05, 0.155), false)
	_made[key] = UnclaimedThings.painted(batch)
	return _made[key]


## A stub of candle in its own wax. Its flame's part of the mesh, so
## unlit ones are made without.
static func candle(batch: MeshBatch, at: Vector3, tall: float, lit := true) -> void:
	var wax := MegablockKit.flat(Color(0.62, 0.52, 0.36), 0.7)
	batch.cylinder(wax, 0.036, 0.01, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.005, 0.0)), true, false, 9)
	batch.cylinder(wax, 0.017, tall, Transform3D(Basis.IDENTITY, at + Vector3(0.0, tall / 2.0, 0.0)), true, false, 8)
	if lit:
		batch.lathe(MegablockKit.glow(Color(1.0, 0.5, 0.13), 1.7), PackedVector2Array([Vector2(0.0001, 0.0), Vector2(0.009, 0.012), Vector2(0.006, 0.028), Vector2(0.0001, 0.046)]), Transform3D(Basis.IDENTITY, at + Vector3(0.0, tall + 0.006, 0.0)), 6)
	else:
		batch.rod(MegablockKit.flat(INK), 0.002, at + Vector3(0.0, tall, 0.0), at + Vector3(0.003, tall + 0.014, 0.0))


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _facing() -> Basis:
	return Basis(Vector3.RIGHT, PI / 2.0)

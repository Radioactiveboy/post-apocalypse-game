class_name NewsPress
extends Node3D
## Granny: the one press Fude got out of the fire, a treadle jobber run off a
## motor from something else. The bed stands still with the type in it. The
## platen opens like a jaw toward the shop with a sheet on it, the rollers
## come down off the ink disc and over the type while it's open, and it
## shuts. Built facing +Z, on the floor, and keeping time with its sound
## (press_loop.ogg, tools/audio/news_sounds.py).

## Seconds a sheet, and how many sheets the sound lasts.
const CYCLE := 2.4
const CYCLES := 4
const OPEN_ANGLE := 1.12
const HINGE := Vector3(0.0, 0.78, 0.16)
const ROLLER_PIVOT := Vector3(0.0, 1.35, -0.75)
const ROLLER_ARM := 0.82
const WHEEL := Vector3(0.78, 0.92, -0.42)
const WHEEL_RADIUS := 0.58
const PILE := Vector3(-0.98, 0.86, 0.35)
const PLATE := Vector2(0.86, 0.66)
## Beyond this it stands still, to save the work.
const SEEN := 30.0

var _phase := 0.0
var _platen: Node3D
var _rollers: Node3D
var _wheel: Node3D
var _pulley: Node3D
var _disc: Node3D
var _blank: Node3D
var _printed: Node3D
var _flying: Node3D
var _sound: AudioStreamPlayer3D
var _iron: Material
var _bright: Material


func _ready() -> void:
	_iron = FurnitureKit.paint(Color(0.08, 0.14, 0.11))
	_bright = FurnitureKit.bright_metal()
	_build_frame()
	_build_moving()
	_sound = NewsKit.sound(self, "press_loop", -9.0, 17.0, true)
	_sound.position = HINGE
	_pose()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > SEEN * SEEN:
		return
	_phase = fposmod(_phase + delta / CYCLE, CYCLES)
	if _sound.playing:
		# Ease toward where the sound's got to.
		var heard := _sound.get_playback_position() / CYCLE
		_phase = fposmod(_phase + wrapf(heard - _phase, -CYCLES / 2.0, CYCLES / 2.0) * minf(delta * 3.0, 1.0), CYCLES)
	_pose()


func _pose() -> void:
	var turn := fposmod(_phase, 1.0)
	var open := pow(0.5 + 0.5 * cos(turn * TAU), 0.85)
	_platen.rotation.x = open * OPEN_ANGLE
	# Down over the type and back up, while the jaw's wide enough.
	var down := smoothstep(0.35, 0.95, open)
	_rollers.rotation.x = lerpf(-0.82, 0.34, down)
	_wheel.rotation.x = _phase * TAU * 2.0
	_pulley.rotation.x = _phase * TAU * 9.0
	_disc.rotation.y = _phase * TAU / CYCLES
	_blank.visible = turn > 0.08 and turn < 0.5
	_printed.visible = turn >= 0.5 and turn < 0.88
	_flying.visible = turn >= 0.88
	if _flying.visible:
		var t := (turn - 0.88) / 0.12
		var from := _platen.transform * _printed.transform
		var to := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), PILE + Vector3(0.0, 0.19, 0.0))
		_flying.transform = from.interpolate_with(to, t)
		_flying.position.y += sin(t * PI) * 0.22


func _build_frame() -> void:
	var batch := MeshBatch.new()
	var stripe := MegablockKit.flat(Color(0.3, 0.2, 0.08), 0.8)
	# Two iron cheeks with a waist, picked out in red.
	var cheek := PackedVector2Array([Vector2(-0.82, 0.0), Vector2(-0.62, 0.16), Vector2(-0.44, 0.62), Vector2(-0.5, 1.3), Vector2(-0.3, 1.62), Vector2(-0.12, 1.62), Vector2(-0.02, 1.3), Vector2(0.06, 0.72), Vector2(0.34, 0.6), Vector2(0.42, 0.16), Vector2(0.62, 0.0)])
	var inner := PackedVector2Array()
	for p in cheek:
		inner.append(Vector2(-0.12, 0.75) + (p - Vector2(-0.12, 0.75)) * 0.82)
	for side: float in [-1.0, 1.0]:
		# The profile's X runs along the press (+Z), its Z across it.
		var flat := Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
		batch.prism(_iron, cheek, 0.07, Transform3D(flat, Vector3(side * 0.52, 0.0, 0.0)), false)
		for i in inner.size():
			var a := inner[i]
			var b := inner[(i + 1) % inner.size()]
			batch.rod(stripe, 0.011, Vector3(side * 0.557, a.y, a.x), Vector3(side * 0.557, b.y, b.x))
	for bar: Array in [[0.045, 0.12, -0.6], [0.045, 0.12, 0.4], [0.035, 0.62, -0.42], [0.04, 1.5, -0.24]]:
		batch.rod(_iron, bar[0], Vector3(-0.52, bar[1], bar[2]), Vector3(0.52, bar[1], bar[2]))
	# The bed, the forme locked up in it, and the type.
	batch.bevel_box(_iron, Vector3(0.96, 0.74, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.16, -0.08)), 0.015, false)
	batch.box(FurnitureKit.steel(), Vector3(0.84, 0.64, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.16, -0.015)), false)
	var lead := MegablockKit.flat(Color(0.16, 0.16, 0.17), 0.45, 0.7)
	batch.box(lead, Vector3(0.36, 0.22, 0.03), Transform3D(Basis.IDENTITY, Vector3(-0.1, 1.2, 0.005)), false)
	for row in 9:
		batch.box(lead, Vector3(0.36, 0.012, 0.03), Transform3D(Basis.IDENTITY, Vector3(-0.1, 1.06 - row * 0.02, 0.005)), false)
	for column in 5:
		batch.box(lead, Vector3(0.028, 0.5, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.14 + column * 0.045, 1.16, 0.005)), false)
	# Where the rollers go to be fed: the ink disc's bracket.
	batch.rod(_iron, 0.05, Vector3(0.0, 1.5, -0.2), Vector3(0.0, 1.72, -0.34))
	# The flywheel's shaft, and the motor off something else, with its belt.
	batch.rod(_bright, 0.035, Vector3(-0.6, WHEEL.y, WHEEL.z), Vector3(WHEEL.x + 0.09, WHEEL.y, WHEEL.z), true)
	batch.cylinder(FurnitureKit.paint(Color(0.16, 0.24, 0.2)), 0.17, 0.42, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.44, 0.2, -1.05)), true, false, 16)
	batch.box(BoozerKit.wood(Color(0.4, 0.34, 0.3), 0.9), Vector3(0.7, 0.05, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.5, 0.025, -1.05)), false)
	var rubber := MegablockKit.flat(Color(0.05, 0.035, 0.025), 0.8)
	batch.rod(rubber, 0.012, Vector3(WHEEL.x + 0.02, WHEEL.y + WHEEL_RADIUS * 0.8, WHEEL.z - WHEEL_RADIUS * 0.6), Vector3(WHEEL.x + 0.02, 0.27, -1.09))
	batch.rod(rubber, 0.012, Vector3(WHEEL.x + 0.02, WHEEL.y - WHEEL_RADIUS * 0.96, WHEEL.z - WHEEL_RADIUS * 0.2), Vector3(WHEEL.x + 0.02, 0.13, -1.02))
	# The delivery table and what's come off so far, and a feed board.
	var wood := BoozerKit.wood(Color(0.55, 0.46, 0.38), 0.8)
	batch.box(wood, Vector3(0.62, 0.04, 0.74), Transform3D(Basis.IDENTITY, PILE - Vector3(0.0, 0.02, 0.0)), false)
	for x: float in [-0.27, 0.27]:
		for z: float in [-0.32, 0.32]:
			batch.box(wood, Vector3(0.045, PILE.y - 0.04, 0.045), Transform3D(Basis.IDENTITY, Vector3(PILE.x + x, (PILE.y - 0.04) / 2.0, PILE.z + z)), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 6:
		batch.box(NewsKit.newsprint(), Vector3(NewsKit.SHEET.x, 0.028, NewsKit.SHEET.y), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)), PILE + Vector3(0.0, 0.016 + i * 0.03, 0.0)), false)
	NewsKit.front(batch, 0, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), PILE + Vector3(0.0, 0.186, 0.0)), NewsKit.SHEET)
	# It lived. It isn't as if you can't tell.
	batch.box(MegablockKit.flat(Color(0.035, 0.03, 0.028), 1.0), Vector3(0.02, 0.5, 0.3), Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.557, 1.2, -0.3)), false)
	batch.add_solid(Vector3(1.5, 1.7, 1.75), Transform3D(Basis.IDENTITY, Vector3(0.12, 0.85, -0.42)))
	batch.add_solid(Vector3(0.64, 1.05, 0.76), Transform3D(Basis.IDENTITY, Vector3(PILE.x, 0.52, PILE.z)))
	batch.add_solid(Vector3(1.0, 1.0, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.65)))
	# 婆: Granny.
	batch.box(BoozerKit.brass(), Vector3(0.44, 0.26, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.34, 0.44)), false)
	NewsKit.words(self, "婆", Vector3(-0.12, 0.34, 0.455), 0.0, 0.19, Color(0.12, 0.05, 0.02), NewsKit.BRUSH)
	NewsKit.words(self, "Granny", Vector3(0.09, 0.34, 0.455), 0.0, 0.075, Color(0.12, 0.05, 0.02), NewsKit.FRAKTUR)
	batch.build(self, "Frame")


func _build_moving() -> void:
	# The platen: a flat plate on a hinge at its foot, and the sheet on it.
	_platen = _part("Platen", HINGE)
	var batch := MeshBatch.new()
	batch.bevel_box(_iron, Vector3(PLATE.x, PLATE.y, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, -0.05)), 0.012, false)
	for x: float in [-0.28, 0.0, 0.28]:
		batch.box(_bright, Vector3(0.04, PLATE.y, 0.07), Transform3D(Basis.IDENTITY, Vector3(x, 0.38, 0.0)), false)
	batch.quad(MegablockKit.flat(Color(0.35, 0.29, 0.2), 0.95), PLATE * 0.96, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.38, -0.082)))
	for x: float in [-0.36, 0.36]:
		batch.rod(_bright, 0.012, Vector3(x, 0.1, -0.1), Vector3(x, 0.68, -0.1))
	batch.rod(_bright, 0.03, Vector3(-0.5, 0.0, 0.0), Vector3(0.5, 0.0, 0.0), true)
	batch.build(_platen, "Plate")
	# Its foot is toward you when the jaw's open.
	var lying := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.38, -0.088))
	_blank = _sheet(_platen, false)
	_blank.transform = lying
	_printed = _sheet(_platen, true)
	_printed.transform = lying
	_flying = _sheet(self, true)
	# The roller carriage, on two arms.
	_rollers = _part("Rollers", ROLLER_PIVOT)
	batch = MeshBatch.new()
	var ink := MegablockKit.flat(Color(0.015, 0.013, 0.013), 0.12)
	for side: float in [-1.0, 1.0]:
		batch.box(_iron, Vector3(0.035, 0.06, ROLLER_ARM + 0.1), Transform3D(Basis.IDENTITY, Vector3(side * 0.6, 0.0, ROLLER_ARM / 2.0)), false)
	for y: float in [-0.065, 0.065]:
		batch.rod(ink, 0.045, Vector3(-0.44, y, ROLLER_ARM), Vector3(0.44, y, ROLLER_ARM), true)
		batch.rod(_bright, 0.012, Vector3(-0.62, y * 0.4, ROLLER_ARM), Vector3(0.62, y * 0.4, ROLLER_ARM))
	batch.rod(_bright, 0.022, Vector3(-0.62, 0.0, 0.0), Vector3(0.62, 0.0, 0.0))
	batch.build(_rollers, "Carriage")
	_wheel = _part("Flywheel", WHEEL)
	batch = MeshBatch.new()
	_build_wheel(batch, WHEEL_RADIUS, 6)
	batch.build(_wheel, "Wheel")
	_pulley = _part("Pulley", Vector3(WHEEL.x + 0.02, 0.2, -1.05))
	batch = MeshBatch.new()
	_build_wheel(batch, 0.08, 3)
	batch.build(_pulley, "Wheel", false)
	# The ink disc, tipped back over the bed. It creeps round.
	var tray := _part("InkDisc", Vector3(0.0, 1.78, -0.3))
	tray.rotation.x = 0.82
	_disc = Node3D.new()
	tray.add_child(_disc)
	batch = MeshBatch.new()
	batch.cylinder(_iron, 0.37, 0.035, Transform3D.IDENTITY, true, false, 30)
	batch.cylinder(ink, 0.345, 0.01, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), true, false, 30)
	for k in 3:
		# Where it's been wiped.
		batch.box(MegablockKit.flat(Color(0.09, 0.08, 0.08), 0.3), Vector3(0.012, 0.002, 0.26), Transform3D(Basis(Vector3.UP, k * 2.0), Vector3(cos(k * 2.0) * 0.1, 0.0255, sin(k * 2.0) * 0.1)), false)
	batch.build(_disc, "Disc", false)


## A wheel turning about X.
func _build_wheel(batch: MeshBatch, radius: float, spokes: int) -> void:
	var sides := 32
	var rim := FurnitureKit.paint(Color(0.32, 0.09, 0.05))
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		batch.rod(rim, radius * 0.075, Vector3(0.0, cos(a), sin(a)) * radius * 0.96, Vector3(0.0, cos(b), sin(b)) * radius * 0.96, true)
	for i in spokes:
		var a := TAU * i / spokes
		batch.rod(_iron, radius * 0.04, Vector3.ZERO, Vector3(0.0, cos(a), sin(a)) * radius * 0.95)
	batch.rod(_iron, radius * 0.14, Vector3(-0.045, 0.0, 0.0), Vector3(0.045, 0.0, 0.0), true)


func _sheet(parent: Node3D, printed: bool) -> Node3D:
	var node := Node3D.new()
	node.name = "Printed" if printed else "Blank"
	parent.add_child(node)
	var batch := MeshBatch.new()
	# Turned on its side: the platen's wider than it's tall.
	var across := Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)
	if printed:
		NewsKit.front(batch, 0, across, NewsKit.SHEET, true)
	else:
		batch.quad(NewsKit.newsprint(), NewsKit.SHEET, across, Color.WHITE, true)
	batch.build(node, "Sheet", false)
	return node


func _part(node_name: String, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	node.position = pos
	add_child(node)
	return node

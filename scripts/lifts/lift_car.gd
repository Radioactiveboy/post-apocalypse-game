class_name LiftCar
extends Node3D
## The car of Lift 1, big enough to stand in with six other people: cream
## enamel and machine green over brass rails, blades of light up the walls
## that race while it moves, a ring of light overhead, an armoured window in
## the back on to the shaft, and in the corner a column of light with every
## floor of the block in it and the car going up and down between them.
##
## Only the thing itself. Where it goes is PassengerLift's business, which
## sets `gone`, `rush`, `height` and the words, and opens the doors.
##
## The middle of its floor is the origin; its doors face -Z.

## Half its inside, across and along, and how tall.
const HALF := Vector2(1.4, 1.35)
const TALL := 2.66
const DOOR := Vector2(2.2, 2.34)
const OPEN_TIME := 1.15
## The panel you press for a floor.
const PANEL := Vector3(1.24, 1.16, -0.86)
## The column of light: where it stands, and how tall for how many floors.
const COLUMN := Vector3(-1.14, 1.0, 1.06)
const COLUMN_TALL := 1.24
const COLUMN_FLOORS := 16

signal doors_moved(open: bool)

## 0 shut, 1 open.
var ajar := 0.0:
	set(value):
		ajar = value
		for leaf: Array in _leaves:
			(leaf[0] as Node3D).position.x = lerpf(leaf[1], leaf[2], ajar)

var _leaves: Array = []
var _barrier: CollisionShape3D
var _blades: ShaderMaterial
var _ring: StandardMaterial3D
var _number: Label3D
var _arrow: Label3D
var _words: LedTicker
var _marker: MeshInstance3D
var _light: OmniLight3D
var _base_energy := 3.0
var _door_sound: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	_blades = ShaderMaterial.new()
	_blades.shader = load("res://scripts/lifts/lift_blades.gdshader")
	_shell()
	_walls()
	_window()
	_ceiling()
	_front()
	_panel()
	_column()
	_clutter()
	LiftKit.keep(self, 60.0)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.light_color = Color(1.0, 0.9, 0.74)
	_light.light_energy = _base_energy
	_light.omni_range = 5.2
	_light.position = Vector3(0.0, 2.2, 0.0)
	add_child(_light)
	_door_sound = _speaker(-3.0, 24.0)
	_hum = _speaker(-60.0, 14.0)
	var loop := (load(LiftKit.SOUNDS % "winder_loop") as AudioStream).duplicate() as AudioStreamOggVorbis
	loop.loop = true
	_hum.stream = loop
	_set_solid(true)


func _speaker(volume_db: float, reach: float) -> AudioStreamPlayer3D:
	var speaker := WorldSounds.emitter(self, volume_db, 0.0, reach)
	speaker.position = Vector3(0.0, 2.3, -0.6)
	return speaker


# --- What PassengerLift tells it ---------------------------------------------------

## How far it's gone (m, down is less), how fast (0 to 1), and where it is
## among the floors (0 the ground, 1 the first...).
func show_motion(gone: float, rush: float, storey: float) -> void:
	_blades.set_shader_parameter("gone", gone)
	_blades.set_shader_parameter("rush", rush)
	_marker.position.y = (storey + 0.5) * COLUMN_TALL / COLUMN_FLOORS
	_light.light_energy = _base_energy * (1.0 - 0.18 * rush * (0.5 + 0.5 * sin(gone * 3.1)))
	_hum.pitch_scale = 0.7 + 0.5 * rush
	_hum.volume_db = lerpf(-40.0, -9.0, sqrt(rush))
	if rush > 0.01 and not _hum.playing:
		_hum.play()
	elif rush <= 0.01 and _hum.playing:
		_hum.stop()


## The board over the doors: a floor, an arrow (-1, 0, 1), and a line to run.
func show_floor(label: String, way: int, line: String) -> void:
	_number.text = label
	_arrow.text = "▲" if way > 0 else "▼" if way < 0 else ""
	if _words.message != line:
		_words.message = line


func move_doors(open: bool) -> void:
	_door_sound.stream = load("res://assets/audio/dagbore/gate_open.ogg" if open else "res://assets/audio/dagbore/gate_shut.ogg")
	_door_sound.pitch_scale = 1.5
	_door_sound.volume_db = -12.0
	_door_sound.play()
	if not open:
		_set_solid(true)
	var move := create_tween()
	move.tween_property(self, "ajar", 1.0 if open else 0.0, OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	await move.finished
	if open:
		_set_solid(false)
	doors_moved.emit(open)


## At once, for a car that's put somewhere.
func put_doors(open: bool) -> void:
	ajar = 1.0 if open else 0.0
	_set_solid(not open)


func _set_solid(solid: bool) -> void:
	_barrier.set_deferred("disabled", not solid)


func chime(at_rest := true) -> void:
	LiftKit.sound(self, "gear_home" if at_rest else "contactor", Vector3(0.0, 2.3, 0.0), -5.0, 20.0)


## Whether a point in the world is in it, and in the way of its doors.
func holds(point: Vector3) -> bool:
	var at := to_local(point)
	return absf(at.x) < HALF.x and at.z > -HALF.y - 0.02 and at.z < HALF.y and at.y > -0.6 and at.y < TALL


func blocks_doors(point: Vector3) -> bool:
	var at := to_local(point)
	return absf(at.x) < DOOR.x / 2.0 + 0.1 and at.z > -2.3 and at.z < -HALF.y + 0.28 and absf(at.y) < 1.5


# --- Its parts --------------------------------------------------------------------

func _shell() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	batch.box_at(iron, Vector3(HALF.x * 2.0 + 0.16, 0.16, HALF.y * 2.0 + 0.3), Vector3(0.0, -0.08, -0.02))
	# Its lip, proud of the floor slab it lands beside on the ground floor.
	batch.box_at(iron, Vector3(DOOR.x + 0.3, 0.006, 0.16), Vector3(0.0, 0.003, -HALF.y - 0.07), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.08, TALL, HALF.y * 2.0), Vector3(s * (HALF.x + 0.04), TALL / 2.0, 0.0))
		# The frame it hangs in, out in the shaft.
		batch.box_at(LiftKit.green(), Vector3(0.1, TALL + 0.5, 0.22), Vector3(s * (HALF.x + 0.12), TALL / 2.0, 0.1), false)
	batch.box_at(iron, Vector3(HALF.x * 2.0 + 0.16, 0.1, HALF.y * 2.0 + 0.1), Vector3(0.0, TALL + 0.05, 0.0))
	# Tread plate, and a brass line round it.
	batch.box_at(MegablockKit.floor_grate(), Vector3(HALF.x * 2.0, 0.012, HALF.y * 2.0), Vector3(0.0, 0.006, 0.0), false)
	batch.box_at(iron, Vector3(1.7, 0.014, 1.5), Vector3(0.0, 0.008, 0.1), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(LiftKit.brass(), Vector3(0.03, 0.018, 1.56), Vector3(s * 0.86, 0.009, 0.1), false)
		batch.box_at(LiftKit.brass(), Vector3(1.75, 0.018, 0.03), Vector3(0.0, 0.009, 0.1 + s * 0.77), false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(DOOR.x, 0.016, 0.16), Vector3(0.0, 0.01, -HALF.y + 0.1), false)
	batch.build(self, "Shell")
	LiftKit.lettering(self, "壱", Vector3(0.0, 0.021, 0.1), 180.0, 0.9, LiftKit.BRASS.darkened(0.45)).rotation_degrees.x = -90.0


## The two long sides, in three bays each with a blade of light between.
func _walls() -> void:
	var batch := MeshBatch.new()
	var cream := LiftKit.cream()
	var green := LiftKit.green()
	var brass := LiftKit.brass()
	var iron := LiftKit.dark()
	for s: float in [-1.0, 1.0]:
		var face := s * HALF.x
		for k in 3:
			var z := -0.86 + 0.86 * k
			batch.bevel_box(green, Vector3(0.05, 0.78, 0.7), Transform3D(Basis.IDENTITY, Vector3(face - s * 0.02, 0.5, z)), 0.02, false)
			batch.bevel_box(cream, Vector3(0.05, 1.28, 0.7), Transform3D(Basis.IDENTITY, Vector3(face - s * 0.02, 1.66, z)), 0.02, false)
			for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				batch.cylinder(brass, 0.014, 0.02, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(face - s * 0.048, 1.66 + c.y * 0.58, z + c.x * 0.29)), true, false, 8)
		for z: float in [-0.43, 0.43]:
			batch.box_at(iron, Vector3(0.05, 2.3, 0.14), Vector3(face - s * 0.02, 1.2, z), false)
			_blade(Vector3(face - s * 0.047, 1.2, z), -90.0 * s, 2.2)
		# Skirting, rail and its brackets.
		batch.bevel_box(iron, Vector3(0.07, 0.11, HALF.y * 2.0 - 0.05), Transform3D(Basis.IDENTITY, Vector3(face - s * 0.03, 0.06, 0.0)), 0.01, false)
		var from := -0.1 if s > 0.0 else -1.2
		batch.rod(brass, 0.021, Vector3(face - s * 0.12, 0.96, from), Vector3(face - s * 0.12, 0.96, 0.7), true)
		for z: float in [from + 0.06, 0.64]:
			batch.rod(brass, 0.012, Vector3(face - s * 0.03, 0.94, z), Vector3(face - s * 0.12, 0.96, z))
	batch.build(self, "Walls", false)


func _blade(pos: Vector3, rot_y_deg: float, tall: float, wide := 0.055) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(wide, tall)
	var blade := MeshInstance3D.new()
	blade.name = "Blade"
	blade.mesh = quad
	blade.material_override = _blades
	blade.position = pos
	blade.rotation_degrees.y = rot_y_deg
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blade)


## An armoured window the width of the back, from the rail to the roof.
func _window() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var green := LiftKit.green()
	var z := HALF.y
	batch.box_at(iron, Vector3(HALF.x * 2.0, 0.78, 0.08), Vector3(0.0, 0.39, z + 0.04))
	batch.box_at(iron, Vector3(HALF.x * 2.0, 0.3, 0.08), Vector3(0.0, TALL - 0.15, z + 0.04))
	for s: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.3, TALL, 0.08), Vector3(s * (HALF.x - 0.15), TALL / 2.0, z + 0.04))
		batch.bevel_box(green, Vector3(0.24, 1.66, 0.05), Transform3D(Basis.IDENTITY, Vector3(s * (HALF.x - 0.15), 1.6, z - 0.01)), 0.015, false)
		_blade(Vector3(s * (HALF.x - 0.15), 1.58, z - 0.04), 180.0, 1.5, 0.04)
	# What holds the glass, splayed like the block's own windows.
	for k in 2:
		var x := -0.37 + 0.74 * k
		batch.prism(green, PackedVector2Array([Vector2(-0.05, 0.0), Vector2(0.05, 0.0), Vector2(0.025, -0.09), Vector2(-0.025, -0.09)]), 1.58, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(x, 1.57, z + 0.02)), false)
	for k in 3:
		batch.bevel_box(LiftKit.vermilion(), Vector3(0.7, 0.5, 0.03), Transform3D(Basis.IDENTITY, Vector3(-0.74 + 0.74 * k, 0.42, z - 0.01)), 0.014, false)
	batch.rod(LiftKit.brass(), 0.024, Vector3(-1.12, 0.98, z - 0.1), Vector3(1.12, 0.98, z - 0.1), true)
	for s: float in [-1.0, 0.0, 1.0]:
		batch.rod(LiftKit.brass(), 0.013, Vector3(s * 1.04, 0.78, z), Vector3(s * 1.04, 0.98, z - 0.1))
	batch.box_at(LiftKit.brass(), Vector3(2.22, 0.03, 0.06), Vector3(0.0, 0.8, z - 0.01), false)
	batch.add_solid(Vector3(HALF.x * 2.0, TALL, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, TALL / 2.0, z + 0.05)))
	batch.build(self, "Back", false)
	var pane := MeshInstance3D.new()
	pane.name = "Glass"
	var quad := QuadMesh.new()
	quad.size = Vector2(2.2, 1.56)
	pane.mesh = quad
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.3, 0.62, 0.55, 0.13)
	glass.roughness = 0.08
	glass.metallic = 0.3
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	pane.material_override = glass
	pane.position = Vector3(0.0, 1.57, z + 0.03)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
	LiftKit.caption(self, "DO NOT LEAN ON THE GLASS.  DO NOT LOOK DOWN.", Vector3(0.0, 0.73, z - 0.03), 180.0, 0.04, LiftKit.CREAM)
	LiftKit.lettering(self, "機関士組合製", Vector3(0.0, 0.5, z - 0.03), 180.0, 0.15, LiftKit.CREAM)
	LiftKit.caption(self, "BUILT, RUN AND SWORN AT BY THE MECHANICATORS", Vector3(0.0, 0.34, z - 0.03), 180.0, 0.032, LiftKit.CREAM)


## A ring of light round a slow fan.
func _ceiling() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	_ring = LiftKit.bulb(Color(1.0, 0.9, 0.74), true, 4.2)
	const SIDES := 40
	for k in SIDES:
		var a := TAU * k / SIDES
		var turn := Basis(Vector3.UP, -a)
		var out := Vector3(cos(a), 0.0, sin(a))
		batch.box(_ring, Vector3(0.07, 0.03, 0.118), Transform3D(turn, Vector3(0.0, TALL - 0.07, 0.0) + out * 0.74), false)
		batch.box(LiftKit.brass(), Vector3(0.03, 0.06, 0.122), Transform3D(turn, Vector3(0.0, TALL - 0.05, 0.0) + out * 0.8), false)
		batch.box(iron, Vector3(0.06, 0.09, 0.11), Transform3D(turn, Vector3(0.0, TALL - 0.045, 0.0) + out * 0.68), false)
	batch.box_at(LiftKit.void_black(), Vector3(1.3, 0.01, 1.3), Vector3(0.0, TALL - 0.008, 0.0), false)
	for k in 9:
		var x := -0.6 + 0.15 * k
		var reach := sqrt(maxf(0.0, 0.62 * 0.62 - x * x))
		batch.rod(iron, 0.008, Vector3(x, TALL - 0.1, -reach), Vector3(x, TALL - 0.1, reach))
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		batch.bevel_box(LiftKit.green(), Vector3(0.5, 0.05, 0.5), Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(c.x * 1.14, TALL - 0.02, c.y * 1.09)), 0.015, false)
	batch.build(self, "Ceiling", false)
	var fan := CeilingFan.new()
	add_child(fan)


## Turns by itself.
class CeilingFan extends Node3D:
	func _ready() -> void:
		name = "Fan"
		position = Vector3(0.0, LiftCar.TALL - 0.05, 0.0)
		var batch := MeshBatch.new()
		for k in 5:
			batch.box(LiftKit.brass(), Vector3(0.52, 0.008, 0.16), Transform3D(Basis(Vector3.UP, TAU * k / 5.0) * Basis(Vector3.RIGHT, 0.4), Vector3.ZERO).translated_local(Vector3(0.3, 0.0, 0.0)), false)
		batch.build(self, "Blades", false)

	func _process(delta: float) -> void:
		rotation.y += delta * 2.6


## The doors, the wall either side of them, and the board over them.
func _front() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var z := -HALF.y
	var side := HALF.x - DOOR.x / 2.0
	for s: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(side + 0.08, TALL, 0.06), Vector3(s * (DOOR.x / 2.0 + side / 2.0 + 0.04), TALL / 2.0, z - 0.03))
		batch.bevel_box(LiftKit.green(), Vector3(0.2, 2.2, 0.03), Transform3D(Basis.IDENTITY, Vector3(s * (DOOR.x / 2.0 + side / 2.0 + 0.02), 1.16, z + 0.01)), 0.01, false)
		batch.box_at(LiftKit.brass(), Vector3(0.03, DOOR.y, 0.1), Vector3(s * (DOOR.x / 2.0 + 0.01), DOOR.y / 2.0, z - 0.03), false)
	batch.box_at(iron, Vector3(HALF.x * 2.0, TALL - DOOR.y, 0.06), Vector3(0.0, (TALL + DOOR.y) / 2.0, z - 0.03))
	# The board: leaning in over the doors.
	var tilt := Basis(Vector3.RIGHT, -0.2)
	batch.bevel_box(iron, Vector3(2.1, 0.34, 0.1), Transform3D(tilt, Vector3(0.0, 2.45, z + 0.1)), 0.03, false)
	batch.box(LiftKit.void_black(), Vector3(1.98, 0.26, 0.01), Transform3D(tilt, Vector3(0.0, 2.45, z + 0.1)).translated_local(Vector3(0.0, 0.0, 0.052)), false)
	batch.box(MegablockKit.glow(LiftKit.JADE, 1.4), Vector3(2.0, 0.012, 0.012), Transform3D(tilt, Vector3(0.0, 2.45, z + 0.1)).translated_local(Vector3(0.0, -0.145, 0.055)), false)
	batch.build(self, "Front")
	var face := Transform3D(tilt, Vector3(0.0, 2.45, z + 0.1))
	_number = LiftKit.led(self, "G", face * Vector3(-0.74, 0.0, 0.06), 0.0, 0.28, LiftKit.JADE)
	_arrow = LiftKit.caption(self, "", face * Vector3(-0.47, 0.0, 0.06), 0.0, 0.15, LiftKit.LAMP, true)
	_words = LedTicker.new()
	_words.name = "Words"
	_words.fit(0.15, 1.24)
	_words.modulate = Color(1.0, 0.62, 0.25)
	_words.position = face * Vector3(-0.32, 0.0, 0.06)
	add_child(_words)
	for label: Label3D in [_number, _arrow, _words]:
		label.rotation.x = -0.2
	# Two leaves a side, the inner sliding behind the outer.
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var leaf := _leaf(s, k)
			var shut := s * (0.275 + 0.55 * k)
			_leaves.append([leaf, shut, s * (1.375 + 0.03 * k)])
			leaf.position = Vector3(shut, 0.0, z - 0.09 - 0.05 * k)
	var body := StaticBody3D.new()
	body.name = "DoorBody"
	_barrier = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(DOOR.x, DOOR.y, 0.12)
	_barrier.shape = box
	_barrier.position = Vector3(0.0, DOOR.y / 2.0, z - 0.1)
	body.add_child(_barrier)
	add_child(body)


func _leaf(s: float, k: int) -> Node3D:
	var leaf := Node3D.new()
	leaf.name = "Leaf"
	add_child(leaf)
	var batch := MeshBatch.new()
	batch.bevel_box(LiftKit.cream(), Vector3(0.55, DOOR.y - 0.02, 0.035), Transform3D(Basis.IDENTITY, Vector3(0.0, DOOR.y / 2.0, 0.0)), 0.006, false)
	for face: float in [-1.0, 1.0]:
		batch.bevel_box(LiftKit.green(), Vector3(0.43, 0.84, 0.014), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, face * 0.018)), 0.006, false)
		batch.bevel_box(LiftKit.vermilion(), Vector3(0.43, 0.09, 0.014), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.04, face * 0.018)), 0.006, false)
	if k == 0:
		# A slit to see out of, and the strip where they meet.
		batch.box_at(LiftKit.void_black(), Vector3(0.1, 0.62, 0.042), Vector3(0.0, 1.62, 0.0), false)
		batch.box_at(MegablockKit.glow(LiftKit.JADE, 0.5), Vector3(0.05, 0.56, 0.046), Vector3(0.0, 1.62, 0.0), false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.05, DOOR.y - 0.03, 0.04), Vector3(-s * 0.25, DOOR.y / 2.0, 0.0), false)
	batch.build(leaf, "Steel", false)
	return leaf


## A console leaning off the wall by the doors: a live screen over four rows
## of brass buttons.
func _panel() -> void:
	var root := Node3D.new()
	root.name = "Panel"
	root.position = PANEL
	# It faces into the car, leaning back a little.
	root.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	add_child(root)
	var face := Transform3D(Basis(Vector3.RIGHT, -0.28), Vector3(0.0, 0.0, 0.05))
	var batch := MeshBatch.new()
	batch.bevel_box(LiftKit.dark(), Vector3(0.52, 0.92, 0.12), face, 0.03, false)
	batch.bevel_box(LiftKit.brass(), Vector3(0.47, 0.42, 0.02), face.translated_local(Vector3(0.0, 0.2, 0.06)), 0.01, false)
	batch.box(LiftKit.void_black(), Vector3(0.42, 0.37, 0.01), face.translated_local(Vector3(0.0, 0.2, 0.068)), false)
	for row in 4:
		for column in 4:
			var at := face.translated_local(Vector3(-0.15 + 0.1 * column, -0.1 - 0.085 * row, 0.062))
			batch.cylinder(LiftKit.brass(), 0.032, 0.02, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 14)
			var lit := row == 3
			batch.cylinder(MegablockKit.glow(LiftKit.LAMP if lit else LiftKit.RED, 1.6 if lit else 0.35), 0.022, 0.026, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 12)
	batch.bevel_box(LiftKit.dark(), Vector3(0.3, 0.5, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.62, 0.0)), 0.02, false)
	batch.build(root, "Console", false)
	# The block, floor by floor, on the glass.
	var screen := MeshBatch.new()
	for k in 14:
		var bright := k < 5
		screen.box(MegablockKit.glow(LiftKit.JADE if bright else LiftKit.RED, 1.5 if bright else 0.5), Vector3(0.13, 0.014, 0.004), face.translated_local(Vector3(-0.1, 0.05 + 0.0235 * k, 0.075)), false)
	screen.build(root, "Glass", false)
	for spec: Array in [["昇降", Vector3(0.09, 0.3, 0.077), 0.09, LiftKit.JADE], ["行先", Vector3(0.09, 0.19, 0.077), 0.07, LiftKit.LAMP]]:
		var label := LiftKit.led(root, spec[0], face * (spec[1] as Vector3), 0.0, spec[2], spec[3])
		label.rotation.x = -0.28


## The column of light in the corner.
func _column() -> void:
	var root := Node3D.new()
	root.name = "Column"
	root.position = COLUMN
	add_child(root)
	var batch := MeshBatch.new()
	for y: float in [-0.06, COLUMN_TALL + 0.06]:
		batch.cylinder(LiftKit.brass(), 0.15, 0.06, Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), true, false, 20)
		batch.cylinder(MegablockKit.glow(LiftKit.JADE, 2.0), 0.11, 0.064, Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), true, false, 20)
	batch.cylinder(LiftKit.dark(), 0.05, 0.94, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.53, 0.0)), true, false, 12)
	batch.build(root, "Ends", false)
	var floors := MeshBatch.new()
	var step := COLUMN_TALL / COLUMN_FLOORS
	for k in COLUMN_FLOORS:
		var known := k <= 4
		# Each floor a square ring round the atrium.
		var shade := MegablockKit.glow(LiftKit.JADE if known else LiftKit.CYAN.darkened(0.35), 1.1 if known else 0.35)
		for side in 4:
			floors.box(shade, Vector3(0.15, 0.007, 0.022), Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3(0.0, (k + 0.5) * step, 0.0)).translated_local(Vector3(0.0, 0.0, 0.066)), false)
	floors.build(root, "Floors", false)
	_marker = MeshInstance3D.new()
	_marker.name = "Here"
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.055, 0.05)
	_marker.mesh = box
	_marker.material_override = MegablockKit.glow(LiftKit.LAMP, 5.0)
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(_marker)


## What people have left on it over the years.
func _clutter() -> void:
	LiftKit.plate(self, Vector3(-HALF.x + 0.045, 1.95, 0.0), 90.0, "定員十二名", "TWELVE PERSONS OR ONE KING", 0.5)
	LiftKit.notice(self, Vector3(-HALF.x + 0.05, 1.42, -0.86), 90.0, 2.0, "注意", "HOLD THE DOORS\nFOR YOUR\nNEIGHBOURS.\n\nTHEY ARE WATCHING\nYOU NOT DO IT.", Vector2(0.3, 0.42))
	UnclaimedKit.words(self, "WE WAITED", Vector3(HALF.x - 0.048, 1.9, 0.86), -90.0, 0.085, Color(0.3, 0.07, 0.05), UnclaimedKit.STENCIL)
	GrimeKit.model(self, "vintage_suitcase", Vector3(-1.08, 0.015, -0.9), 84.0, 0.9, false)

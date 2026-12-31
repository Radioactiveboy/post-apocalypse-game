class_name SleepPod
extends Area3D
## One pod in the bank at the sleep pod shop (SleepPods): a bed in a
## drawer. Shut, it's a numbered enamel front, off the cold store this was,
## with a window that shows who's in, and a status lamp; rented to you, the interact key slides it out and you climb
## in (PodSleep).
##
## The node sits at the bottom centre of its opening in the bank, with the
## room toward -Z and the hole running back to +Z.

signal status_changed

enum Status { VACANT, OCCUPIED, BROKEN, YOURS }

const WIDTH := 1.1
const HEIGHT := 0.82
const DEPTH := 2.15
## How far the drawer runs out.
const TRAVEL := 1.75
const SLIDE_TIME := 1.05
const LAMP_COLORS: Array[Color] = [Color(0.25, 1.0, 0.45), Color(1.0, 0.16, 0.1), Color(1.0, 0.62, 0.1), Color(0.3, 0.85, 1.0)]
## Past this the numbers and lamps aren't worth drawing (m).
const DETAIL_DISTANCE := 24.0
const STENCIL := preload("res://assets/fonts/SairaStencilOne-Unclaimed.ttf")

const WINDOW := Vector2(0.64, 0.155)
const WINDOW_Y := 0.585

## One for each of the fronts' paint jobs, and each thing seen in a window.
static var _front_meshes: Dictionary[int, Mesh] = {}
static var _pane_meshes: Dictionary[int, Mesh] = {}
static var _lamp_materials: Array[StandardMaterial3D] = []

var number := 1
var status := Status.VACANT:
	set(value):
		status = value
		if _lamp:
			_lamp.material_override = lamp_material(value)
			_window.mesh = _pane(_showing())
		status_changed.emit()
## The light in the pod, and the window it shows through: SleepPods makes them
## stutter.
var glow: StandardMaterial3D
var pane: StandardMaterial3D
## How bright that light is now, 0 to 1 (SleepPods sets it).
var light_level := 1.0

var _front: Node3D
var _lamp: MeshInstance3D
var _window: MeshInstance3D
var _tray: Node3D
var _bulb: OmniLight3D
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	monitoring = false
	# From the floor up, so the top row can be reached as well.
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, position.y + HEIGHT, 0.9)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, (HEIGHT - position.y) / 2.0, -0.45)
	add_child(collision)
	_front = Node3D.new()
	_front.name = "Drawer"
	add_child(_front)
	var plate := MeshInstance3D.new()
	plate.name = "Front"
	plate.mesh = _front_plate((number * 5 + number / 4) % 6)
	_front.add_child(plate)
	_window = MeshInstance3D.new()
	_window.name = "Window"
	_window.mesh = _pane(_showing())
	_window.material_override = pane
	_window.position = Vector3(0.0, WINDOW_Y, -0.03)
	_window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_front.add_child(_window)
	_lamp = MeshInstance3D.new()
	_lamp.name = "Lamp"
	var bead := CylinderMesh.new()
	bead.top_radius = 0.02
	bead.bottom_radius = 0.028
	bead.height = 0.03
	bead.radial_segments = 12
	bead.rings = 1
	_lamp.mesh = bead
	_lamp.material_override = lamp_material(status)
	_lamp.position = Vector3(0.42, 0.33, -0.085)
	_lamp.rotation.x = -PI / 2.0
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.visibility_range_end = DETAIL_DISTANCE
	_front.add_child(_lamp)
	# Stencilled over whatever number it had before.
	var plaque := Label3D.new()
	plaque.text = "%02d" % number
	plaque.font = STENCIL
	plaque.font_size = 96
	plaque.pixel_size = 0.0021
	plaque.modulate = Color(0.05, 0.045, 0.05)
	plaque.outline_size = 0
	plaque.double_sided = false
	plaque.position = Vector3(-0.3, 0.33, -0.0625)
	plaque.rotation.y = PI
	plaque.visibility_range_end = DETAIL_DISTANCE
	_front.add_child(plaque)


func title() -> String:
	return "Pod %02d" % number


func prompt() -> String:
	return "[E] Get into pod %02d" % number if status == Status.YOURS else ""


func prompt_info() -> Dictionary:
	return {"verb": "Sleep in", "name": title(), "tag": "YOURS", "tag_color": LAMP_COLORS[Status.YOURS]}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 0.42, -0.12))


func marker_radius() -> float:
	return 0.5


func interact(player: Node) -> void:
	if status == Status.YOURS:
		PodSleep.begin(self, player)


## Runs the drawer out (or home), with its bed in it.
func slide(open: bool) -> Tween:
	_furnish()
	if _sound == null:
		_sound = WorldSounds.emitter(self, 0.0, 0.4, 24.0)
	_sound.stream = WorldSounds.one("pod_open" if open else "pod_close")
	_sound.play()
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_front, "position:z", -TRAVEL if open else 0.0, SLIDE_TIME)
	return tween


## The bed and the bulb go again once it's shut and nobody's in it.
func strip() -> void:
	for node: Node in [_tray, _bulb]:
		if is_instance_valid(node):
			node.queue_free()
	_tray = null
	_bulb = null


## The moving part: things fixed to it ride with the drawer.
func drawer() -> Node3D:
	return _front


func _process(_delta: float) -> void:
	if _bulb:
		_bulb.light_energy = 0.9 * light_level


## What's in the drawer is only built when it's opened: a steel tray, a
## thin mattress, a pillow at the deep end and a blanket, with a strip light
## and an air grille over your head.
func _furnish() -> void:
	if _tray:
		return
	var steel := FurnitureKit.steel()
	var batch := MeshBatch.new()
	var mid := DEPTH / 2.0
	batch.box(steel, Vector3(WIDTH - 0.06, 0.04, DEPTH - 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, mid)), false)
	for side: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.02, 0.24, DEPTH - 0.06), Transform3D(Basis.IDENTITY, Vector3(side * (WIDTH / 2.0 - 0.04), 0.17, mid)), false)
		batch.rod(FurnitureKit.bright_metal(), 0.012, Vector3(side * (WIDTH / 2.0 - 0.04), 0.3, 0.05), Vector3(side * (WIDTH / 2.0 - 0.04), 0.3, DEPTH - 0.08))
	batch.box(steel, Vector3(WIDTH - 0.06, 0.24, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, DEPTH - 0.05)), false)
	_tray = batch.build(_front, "Tray", false)
	# FurnitureKit's mattress has its pillow at -Z; here the head goes in first.
	var bed := MeshBatch.new()
	FurnitureKit._mattress(bed, Vector3.ZERO, WIDTH - 0.16, DEPTH - 0.16, Color(0.2, 0.24, 0.36))
	var mattress := bed.build(_tray, "Bed", false)
	mattress.position = Vector3(0.0, 0.07, mid)
	mattress.rotation.y = PI
	var fittings := MeshBatch.new()
	fittings.box(glow, Vector3(0.5, 0.02, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT - 0.015, 0.75)), false)
	for i in 5:
		fittings.box(FurnitureKit.black_iron(), Vector3(0.24, 0.012, 0.014), Transform3D(Basis.IDENTITY, Vector3(0.3, HEIGHT - 0.01, 1.1 + i * 0.035)), false)
	fittings.build(_tray, "Fittings", false).top_level = false
	_bulb = OmniLight3D.new()
	_bulb.name = "Bulb"
	_bulb.light_color = Color(0.62, 0.74, 1.0)
	_bulb.omni_range = 2.4
	_bulb.position = Vector3(0.0, HEIGHT - 0.16, 0.75)
	add_child(_bulb)


## What there is to see through the window.
func _showing() -> int:
	match status:
		Status.OCCUPIED:
			return PodKit.PANES_TAKEN[number % PodKit.PANES_TAKEN.size()]
		Status.BROKEN:
			return PodKit.PANE_BROKEN
	return PodKit.PANE_EMPTY


## The window, the same from inside.
static func _pane(which: int) -> Mesh:
	if not _pane_meshes.has(which):
		var batch := MeshBatch.new()
		var glass := FurnitureKit.black_iron()  # (Overridden by the pod's own.)
		for side: float in [-1.0, 1.0]:
			batch.quad_from_sheet(glass, WINDOW, PodKit.at(0.0, 0.0, side * 0.034, 0.0 if side > 0.0 else 180.0), PodKit.pane_uv(which))
		_pane_meshes[which] = _mesh_of(batch)
	return _pane_meshes[which]


## An enamelled front with paint job `which`: a pressed panel, a window in an
## iron frame, a cold-store latch, a grab rail and a caged lamp.
static func _front_plate(which: int) -> Mesh:
	if _front_meshes.has(which):
		return _front_meshes[which]
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	var bright := FurnitureKit.bright_metal()
	var edge := FurnitureKit.paint(PodKit.ENAMEL * 0.8)
	var w := WIDTH - 0.03
	var h := HEIGHT - 0.03
	var mid := h / 2.0 + 0.015
	batch.bevel_box(edge, Vector3(w, h, 0.05), PodKit.at(0.0, mid, -0.03), 0.014, false)
	PodKit.front(batch, which, Vector2(w - 0.03, h - 0.03), PodKit.at(0.0, mid, -0.057, 180.0))
	# The window's frame, proud of the glass, with a drip lip over it.
	var frame := WINDOW + Vector2(0.03, 0.03)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(iron, Vector3(frame.x + 0.05, 0.034, 0.036), PodKit.at(0.0, WINDOW_Y + side * frame.y / 2.0, -0.07), 0.008, false)
		batch.bevel_box(iron, Vector3(0.034, frame.y, 0.036), PodKit.at(side * frame.x / 2.0, WINDOW_Y, -0.07), 0.008, false)
		for x: float in [-0.24, 0.0, 0.24]:
			batch.cylinder(bright, 0.007, 0.008, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, WINDOW_Y + side * frame.y / 2.0, -0.09)), true, false, 6)
	batch.box(edge, Vector3(frame.x + 0.1, 0.012, 0.06), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.0, WINDOW_Y + frame.y / 2.0 + 0.026, -0.08)), false)
	PodKit.latch(batch, PodKit.at(-0.44, WINDOW_Y + 0.03, -0.057, 180.0), 0.2)
	# The rail everybody pulls it by.
	batch.rod(bright, 0.017, Vector3(-0.33, 0.15, -0.115), Vector3(0.33, 0.15, -0.115), true)
	for x: float in [-0.3, 0.3]:
		batch.bevel_box(iron, Vector3(0.05, 0.07, 0.014), PodKit.at(x, 0.15, -0.063), 0.004, false)
		batch.box(iron, Vector3(0.024, 0.024, 0.06), PodKit.at(x, 0.15, -0.09), false)
	# The lamp's socket.
	batch.cylinder(iron, 0.042, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.42, 0.33, -0.066)), true, false, 14)
	# A frame for a card, and the card, where nobody's written on the paint.
	if which in [0, 3]:
		batch.bevel_box(iron, Vector3(0.2, 0.1, 0.01), PodKit.at(0.14, 0.33, -0.06), 0.003, false)
		batch.box(MegablockKit.flat(Color(0.52, 0.47, 0.34), 0.95), Vector3(0.18, 0.08, 0.006), PodKit.at(0.14, 0.33, -0.066), false)
		for k in 3:
			batch.box(MegablockKit.flat(Color(0.10, 0.08, 0.07), 0.95), Vector3([0.13, 0.1, 0.14][k], 0.004, 0.002), PodKit.at(0.14, 0.352 - k * 0.022, -0.0695), false)
	for x: float in [-1.0, 1.0]:
		for y: float in [0.05, h - 0.02]:
			batch.cylinder(iron, 0.015, 0.014, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x * (w / 2.0 - 0.045), y, -0.062)), true, false, 6)
	_front_meshes[which] = _mesh_of(batch)
	return _front_meshes[which]


static func _mesh_of(batch: MeshBatch) -> Mesh:
	var holder := Node3D.new()
	var mesh := batch.build(holder, "Mesh", false).mesh
	holder.free()
	return mesh


## Also for the board that says who's in (SleepPods).
static func lamp_material(kind: int) -> StandardMaterial3D:
	if _lamp_materials.is_empty():
		for color in LAMP_COLORS:
			_lamp_materials.append(PodKit.bulb(Color(color.r * color.r, color.g * color.g, color.b * color.b), 0.9))
	return _lamp_materials[kind]

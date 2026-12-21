class_name SleepPod
extends Area3D
## One pod in the bank at the sleep pod shop (SleepPods): a bed in a
## drawer. Shut, it's a numbered steel front with a slot of light and a
## status lamp; rented to you, the interact key slides it out and you climb
## in (PodSleep).
##
## The node sits at the bottom centre of its opening in the bank, with the
## room toward -Z and the hole running back to +Z.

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

static var _front_mesh: Mesh
static var _lamp_materials: Array[StandardMaterial3D] = []

var number := 1
var status := Status.VACANT:
	set(value):
		status = value
		if _lamp:
			_lamp.material_override = _lamp_material(value)
## The light in the pod and its window: SleepPods makes it stutter.
var glow: StandardMaterial3D
## How bright that light is now, 0 to 1 (SleepPods sets it).
var light_level := 1.0

var _front: Node3D
var _lamp: MeshInstance3D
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
	plate.mesh = _front_plate()
	plate.layers = 1
	_front.add_child(plate)
	var window := MeshInstance3D.new()
	window.name = "Window"
	var pane := BoxMesh.new()
	pane.size = Vector3(0.62, 0.15, 0.056)
	window.mesh = pane
	window.material_override = glow
	window.position = Vector3(0.0, 0.58, -0.03)
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_front.add_child(window)
	_lamp = MeshInstance3D.new()
	_lamp.name = "Lamp"
	var bead := BoxMesh.new()
	bead.size = Vector3(0.09, 0.045, 0.03)
	_lamp.mesh = bead
	_lamp.material_override = _lamp_material(status)
	_lamp.position = Vector3(0.42, 0.34, -0.065)
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp.visibility_range_end = DETAIL_DISTANCE
	_front.add_child(_lamp)
	var plaque := Label3D.new()
	plaque.text = "%02d" % number
	plaque.font = MenuStyle.font(800)
	plaque.font_size = 64
	plaque.pixel_size = 0.0028
	plaque.modulate = Color(0.86, 0.88, 0.95)
	plaque.outline_size = 0
	plaque.double_sided = false
	plaque.position = Vector3(-0.4, 0.32, -0.062)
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


## The steel front, the same for every pod: a pressed panel with a slot for
## the window, a grab rail and four bolts.
static func _front_plate() -> Mesh:
	if _front_mesh:
		return _front_mesh
	var batch := MeshBatch.new()
	var shell := FurnitureKit.paint(Color(0.50, 0.55, 0.68))
	var dark := FurnitureKit.black_iron()
	var w := WIDTH - 0.03
	var h := HEIGHT - 0.03
	var at := func(p: Vector3) -> Transform3D: return Transform3D(Basis.IDENTITY, p)
	# Round the window slot, so its light shows on both faces.
	batch.bevel_box(shell, Vector3(w, 0.49, 0.05), at.call(Vector3(0.0, 0.26, -0.03)), 0.012, false)
	batch.bevel_box(shell, Vector3(w, h - 0.66, 0.05), at.call(Vector3(0.0, 0.665 + (h - 0.66) / 2.0, -0.03)), 0.012, false)
	for side: float in [-1.0, 1.0]:
		batch.box(shell, Vector3(w / 2.0 - 0.31, 0.17, 0.05), at.call(Vector3(side * (0.31 + (w / 2.0 - 0.31) / 2.0), 0.58, -0.03)), false)
	batch.box(dark, Vector3(0.66, 0.02, 0.07), at.call(Vector3(0.0, 0.495, -0.035)), false)
	batch.box(dark, Vector3(0.66, 0.02, 0.07), at.call(Vector3(0.0, 0.665, -0.035)), false)
	batch.rod(FurnitureKit.bright_metal(), 0.016, Vector3(-0.3, 0.16, -0.1), Vector3(0.3, 0.16, -0.1), true)
	for x: float in [-0.28, 0.28]:
		batch.box(dark, Vector3(0.03, 0.03, 0.07), at.call(Vector3(x, 0.16, -0.075)), false)
	for x: float in [-1.0, 1.0]:
		for y: float in [0.05, h - 0.03]:
			batch.box(dark, Vector3(0.025, 0.025, 0.012), at.call(Vector3(x * (w / 2.0 - 0.04), y, -0.06)), false)
	var holder := Node3D.new()
	var built := batch.build(holder, "Front", false)
	_front_mesh = built.mesh
	holder.free()
	return _front_mesh


static func _lamp_material(kind: int) -> StandardMaterial3D:
	if _lamp_materials.is_empty():
		for color in LAMP_COLORS:
			_lamp_materials.append(MegablockKit.glow(color, 3.5))
	return _lamp_materials[kind]

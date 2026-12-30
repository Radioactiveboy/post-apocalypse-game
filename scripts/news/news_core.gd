class_name NewsCore
extends Node3D
## Granny: the machine the Daily Tile goes out from. She was the print shop's
## job queue until the night it burned, and she's the one thing that came
## through: four racks in a frame like a shrine gate, two tape drums that
## never stop turning, and the paper's name hung in the air over her. Built
## facing +Z, on the floor.

const WIDTH := 1.9
const DEPTH := 0.85
const HEIGHT := 1.95
const DRUM := 0.25
const LACQUER := Color(0.36, 0.05, 0.03)
## Beyond this she stands still, to save the work.
const SEEN := 26.0

var sound: AudioStreamPlayer3D

var _drums: Array[Node3D] = []
var _name: Node3D
var _lamps: Array[MeshInstance3D] = []
var _time := 0.0
var _blink := 0.0


func _ready() -> void:
	_build_frame()
	_build_drums()
	_build_lamps()
	_name = Node3D.new()
	_name.name = "Name"
	_name.position = Vector3(0.0, HEIGHT + 0.56, 0.0)
	add_child(_name)
	for side: float in [0.0, 180.0]:
		NewsKit.words(_name, "瓦版", Vector3(0.0, 0.0, 0.01 if side == 0.0 else -0.01), side, 0.4, Color(NewsKit.TEAL, 0.8))
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.52
	cone.bottom_radius = 0.07
	cone.height = 0.5
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = MegablockKit.holo_material(NewsKit.TEAL, 0.16)
	beam.mesh = cone
	beam.position = Vector3(0.0, HEIGHT + 0.37, 0.0)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	sound = NewsKit.sound(self, "core_loop", -11.0, 15.0, true)
	sound.position.y = 1.0


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > SEEN * SEEN:
		return
	_time += delta
	for i in _drums.size():
		# They wind on in fits, one after the other.
		_drums[i].rotation.z -= delta * (0.5 + 4.5 * smoothstep(0.2, 0.7, sin(_time * 0.8 - i * 0.5)))
	_name.rotation.y = 0.32 * sin(_time * 0.5)
	_name.position.y = HEIGHT + 0.56 + 0.015 * sin(_time * 1.3)
	_blink -= delta
	if _blink <= 0.0:
		_blink = 0.13
		for i in _lamps.size():
			_lamps[i].visible = randf() < (0.75 if i % 3 == 0 else 0.45)


func _build_frame() -> void:
	var batch := MeshBatch.new()
	var lacquer := BoozerKit.wood(LACQUER * 2.2, 0.45)
	var black := NewsKit.casing()
	# The gate: two posts, and two beams across the top, the upper one swept.
	for side: float in [-1.0, 1.0]:
		batch.cylinder(lacquer, 0.075, HEIGHT + 0.05, Transform3D(Basis(Vector3.BACK, side * 0.03), Vector3(side * (WIDTH / 2.0 + 0.12), HEIGHT / 2.0, DEPTH / 2.0 - 0.02)), true, false, 14)
		batch.cylinder(MegablockKit.flat(Color(0.03, 0.028, 0.028), 0.6), 0.095, 0.2, Transform3D(Basis.IDENTITY, Vector3(side * (WIDTH / 2.0 + 0.15), 0.1, DEPTH / 2.0 - 0.02)), true, false, 14)
		batch.prism(lacquer, PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.28, 0.09), Vector2(1.34, 0.22), Vector2(0.0, 0.13)]) if side > 0.0 else PackedVector2Array([Vector2(0.0, 0.0), Vector2(-1.28, 0.09), Vector2(-1.34, 0.22), Vector2(0.0, 0.13)]), 0.17, Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT, DEPTH / 2.0 - 0.02)), false)
	batch.box(lacquer, Vector3(WIDTH + 0.46, 0.1, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT - 0.27, DEPTH / 2.0 - 0.02)), false)
	batch.bevel_box(black, Vector3(WIDTH, HEIGHT - 0.34, DEPTH - 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, (HEIGHT - 0.34) / 2.0, -0.07)), 0.02, false)
	# Four racks: drawers of boards below, the drums above the middle two.
	var steel := FurnitureKit.gunmetal()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var face := DEPTH / 2.0 - 0.14
	for rack in 4:
		var x := (rack - 1.5) * WIDTH / 4.0
		for shelf in 12:
			var y := 0.16 + shelf * 0.115
			if y > 0.86 and (rack == 1 or rack == 2):
				continue
			var out := 0.0 if rng.randf() > 0.12 else 0.05
			batch.bevel_box(steel if rng.randf() > 0.2 else NewsKit.rusty(), Vector3(WIDTH / 4.0 - 0.03, 0.098, 0.05), Transform3D(Basis.IDENTITY, Vector3(x, y, face + out)), 0.006, false)
			for slot in 5:
				batch.box(MegablockKit.flat(Color(0.01, 0.01, 0.012), 0.9), Vector3(0.036, 0.05, 0.004), Transform3D(Basis.IDENTITY, Vector3(x - 0.17 + slot * 0.05, y, face + out + 0.026)), false)
	# The burn, up one side of her.
	batch.box(MegablockKit.flat(Color(0.012, 0.01, 0.01), 1.0), Vector3(0.012, 1.3, 0.5), Transform3D(Basis.IDENTITY, Vector3(-WIDTH / 2.0 - 0.004, 0.75, -0.1)), false)
	# Cables, plaited like a shrine's rope, with tags hung off them.
	for k in 3:
		NewsKit.hang(batch, Vector3(-WIDTH / 2.0 - 0.1, HEIGHT - 0.3 - k * 0.02, DEPTH / 2.0 + 0.05 + k * 0.02), Vector3(WIDTH / 2.0 + 0.1, HEIGHT - 0.3 - k * 0.02, DEPTH / 2.0 + 0.05 + k * 0.02), 0.13 + 0.015 * k, 0.02, NewsKit.cable() if k != 1 else MegablockKit.flat(Color(0.42, 0.33, 0.16), 0.9))
	for k in 4:
		var x := -0.63 + k * 0.42
		var drop := HEIGHT - 0.46 + 0.1 * absf(k - 1.5) * 0.35
		for fold in 3:
			batch.box(MegablockKit.flat(Color(0.4, 0.42, 0.38), 0.95), Vector3(0.05, 0.075, 0.003), Transform3D(Basis(Vector3.UP, 0.4 if fold % 2 == 0 else -0.4), Vector3(x + (fold % 2) * 0.03, drop - 0.05 - fold * 0.07, DEPTH / 2.0 + 0.09)), false)
	# And the ones that do the work, out of her top and along the floor.
	for k in 6:
		NewsKit.hang(batch, Vector3(-0.8 + k * 0.32, HEIGHT - 0.36, -DEPTH / 2.0 + 0.1), Vector3(-1.4 + k * 0.5, 3.45, -DEPTH / 2.0 - 0.3), -0.1, 0.022 - (k % 3) * 0.005, NewsKit.cable() if k % 3 != 2 else MegablockKit.flat(Color(0.3, 0.05, 0.03), 0.8))
	batch.add_solid(Vector3(WIDTH + 0.4, 2.0, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0)))
	# 婆: Granny.
	batch.box(BoozerKit.brass(), Vector3(0.78, 0.17, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT - 0.27, DEPTH / 2.0 + 0.04)), false)
	NewsKit.words(self, "婆 GRANNY", Vector3(0.0, HEIGHT - 0.27, DEPTH / 2.0 + 0.053), 0.0, 0.1, Color(0.12, 0.05, 0.02), NewsKit.HEAVY, false, false)
	batch.build(self, "Frame")


func _build_drums() -> void:
	for side: float in [-1.0, 1.0]:
		var drum := Node3D.new()
		drum.name = "Drum%d" % (_drums.size() + 1)
		drum.position = Vector3(side * WIDTH / 8.0, 1.2, DEPTH / 2.0 - 0.1)
		add_child(drum)
		_drums.append(drum)
		var batch := MeshBatch.new()
		var facing := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		var full := DRUM * (0.9 if side < 0.0 else 0.66)
		batch.cylinder(MegablockKit.flat(Color(0.07, 0.04, 0.03), 0.35), full, 0.03, facing, true, false, 26)
		for z: float in [-0.022, 0.022]:
			for k in 3:
				var a := TAU * k / 3.0
				batch.box(FurnitureKit.bright_metal(), Vector3(0.07, DRUM, 0.006), Transform3D(Basis(Vector3.BACK, a), Basis(Vector3.BACK, a) * Vector3(0.0, DRUM / 2.0, z)), false)
		for k in 26:
			var a := TAU * k / 26.0
			var b := TAU * (k + 1) / 26.0
			batch.rod(FurnitureKit.bright_metal(), 0.009, Vector3(cos(a), sin(a), 0.0) * DRUM * 0.94 + Vector3(0.0, 0.0, 0.02), Vector3(cos(b), sin(b), 0.0) * DRUM * 0.94 + Vector3(0.0, 0.0, 0.02))
		batch.cylinder(NewsKit.casing(), 0.05, 0.08, facing, true, false, 14)
		batch.build(drum, "Reel", false)


## Little lights by the drawers, in a few lots that come and go.
func _build_lamps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for lot in 7:
		var batch := MeshBatch.new()
		var material := MegablockKit.glow([NewsKit.TEAL, NewsKit.AMBER, NewsKit.HOT][lot % 3], 1.0)
		for k in 9:
			var rack := rng.randi() % 4
			var shelf := rng.randi() % (6 if rack in [1, 2] else 12)
			batch.box(material, Vector3(0.02, 0.012, 0.004), Transform3D(Basis.IDENTITY, Vector3((rack - 1.5) * WIDTH / 4.0 + 0.12 + 0.035 * (rng.randi() % 3), 0.16 + shelf * 0.115 + rng.randf_range(-0.025, 0.025), DEPTH / 2.0 - 0.082)), false)
		_lamps.append(batch.build(self, "Lamps%d" % lot, false))

class_name RideTraffic
extends Node3D
## What flies up and down the canyon outside the carrier: skimmers, freight
## haulers and one Imperial patrol ship. They keep to lanes, going round and
## round, except the patrol ship, which CarrierRide moves.

## The run of canyon they fly, and how far it is from end to end (m).
const FROM := -760.0
const LENGTH := 1060.0

static var _paints: Dictionary = {}

var patrol: Node3D

## What's flying: [node, velocity (m/s), its lane's middle, phase].
var _flying: Array = []
var _strobes: Array[Node3D] = []
var _time := 0.0


func _init() -> void:
	name = "Traffic"


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var skimmers: Array[Mesh] = [skimmer(Color(0.36, 0.3, 0.24)), skimmer(Color(0.16, 0.27, 0.29)), skimmer(Color(0.42, 0.15, 0.09))]
	var hauler := _hauler()
	# Up one side of the canyon and down the other, faster the higher they are.
	for lane: Array in [[-17.0, 21.0, 34.0, 7], [-27.0, 40.0, 52.0, 8], [18.0, 27.0, -38.0, 7], [29.0, 47.0, -56.0, 8], [-9.0, 72.0, 64.0, 7], [12.0, 84.0, -66.0, 7]]:
		for i in int(lane[3]):
			var craft := MeshInstance3D.new()
			var freight := i % 4 == 3
			craft.mesh = hauler if freight else skimmers[rng.randi() % 3]
			_launch(craft, Vector3(float(lane[0]) + rng.randf_range(-3.0, 3.0), float(lane[1]) + rng.randf_range(-3.0, 3.0), FROM + LENGTH * (i + rng.randf_range(0.0, 0.7)) / int(lane[3])), Vector3(0.0, 0.0, float(lane[2]) * (0.8 if freight else 1.0)), rng.randf() * TAU)
	# And across the street by the gate, over the roofs.
	for i in 5:
		var craft := MeshInstance3D.new()
		craft.mesh = skimmers[i % 3]
		_launch(craft, Vector3(-260.0 + i * 105.0, 33.0 + (i % 2) * 11.0, 34.0 + (i % 2) * 14.0), Vector3(31.0 if i % 2 == 0 else -31.0, 0.0, 0.0), i * 1.3)
	patrol = _build_patrol()
	add_child(patrol)


func _launch(craft: MeshInstance3D, at: Vector3, velocity: Vector3, phase: float) -> void:
	craft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	craft.position = at
	craft.rotation.y = atan2(-velocity.x, -velocity.z)
	add_child(craft)
	_flying.append([craft, velocity, at, phase])


func _process(delta: float) -> void:
	_time += delta
	for flight: Array in _flying:
		var craft := flight[0] as Node3D
		var velocity: Vector3 = flight[1]
		var lane: Vector3 = flight[2]
		var phase: float = flight[3]
		craft.position += velocity * delta
		if velocity.z != 0.0:
			craft.position.z = wrapf(craft.position.z, FROM, FROM + LENGTH)
			craft.position.x = lane.x + sin(_time * 0.5 + phase) * 1.6
		else:
			craft.position.x = wrapf(craft.position.x, -265.0, 265.0)
		craft.position.y = lane.y + sin(_time * 0.8 + phase) * 0.9
		craft.rotation.z = cos(_time * 0.5 + phase) * 0.1
	for i in _strobes.size():
		_strobes[i].visible = fmod(_time * 1.7 + i * 0.5, 1.0) < 0.22


# --- The craft, noses to -Z ---------------------------------------------------------

## A family car, if the family's done well: a wedge on four thrusters.
static func skimmer(color: Color, running := true) -> Mesh:
	var batch := MeshBatch.new()
	var paint := _paint(color)
	var dark := MegablockKit.flat(Color(0.04, 0.04, 0.045), 0.3, 0.3)
	var side := Basis(Vector3.UP, PI / 2.0)
	batch.prism(paint, PackedVector2Array([Vector2(-3.1, 0.1), Vector2(2.6, 0.0), Vector2(3.4, 0.4), Vector2(1.5, 0.85), Vector2(0.5, 1.45), Vector2(-1.7, 1.5), Vector2(-3.1, 0.95)]), 2.1, Transform3D(side, Vector3.ZERO), false)
	batch.prism(dark, PackedVector2Array([Vector2(1.35, 0.92), Vector2(0.5, 1.4), Vector2(-1.5, 1.42), Vector2(-1.9, 0.98)]), 2.14, Transform3D(side, Vector3.ZERO), false)
	# Vents, a roof rack, an aerial and what's strapped on top.
	var worn := _paint(Color(0.2, 0.18, 0.16))
	for k in 4:
		batch.box(dark, Vector3(1.3, 0.05, 0.12), _put(0.0, 1.26 - k * 0.1, 2.1 + k * 0.24), false)
	for z: float in [-0.2, 1.2]:
		batch.box(worn, Vector3(1.9, 0.06, 0.08), _put(0.0, 1.6, z), false)
	batch.bevel_box(_paint(Color(0.3, 0.2, 0.12)), Vector3(1.1, 0.4, 1.2), _put(0.15, 1.82, 0.5), 0.08, false)
	batch.rod(dark, 0.02, Vector3(-0.8, 1.4, 1.4), Vector3(-0.9, 2.7, 1.9))
	batch.bevel_box(worn, Vector3(2.2, 0.26, 0.35), _put(0.0, 0.2, -3.15), 0.06, false)
	for s: float in [-1.0, 1.0]:
		batch.box(dark, Vector3(0.03, 0.62, 0.05), _put(s * 1.06, 0.62, -0.2), false)
		batch.box(worn, Vector3(0.05, 0.1, 4.2), _put(s * 1.07, 0.3, 0.0), false)
		for z: float in [-1.9, 2.0]:
			batch.bevel_box(dark, Vector3(0.7, 0.42, 1.5), _put(s * 1.35, 0.15, z), 0.12, false)
			batch.box(MegablockKit.glow(Color(0.35, 0.85, 1.0), 5.0 if running else 0.1), Vector3(0.46, 0.05, 1.1), _put(s * 1.35, -0.09, z), false)
		batch.box(MegablockKit.glow(Color(1.0, 0.92, 0.75), 8.0 if running else 0.2), Vector3(0.5, 0.14, 0.1), _put(s * 0.7, 0.42, -3.2), false)
		batch.box(MegablockKit.glow(Color(1.0, 0.1, 0.05), 6.0 if running else 0.3), Vector3(0.6, 0.16, 0.08), _put(s * 0.65, 0.7, 3.12), false)
	return _mesh(batch)


## Sixteen metres of somebody else's goods.
static func _hauler() -> Mesh:
	var batch := MeshBatch.new()
	var paint := _paint(Color(0.45, 0.27, 0.12))
	var dark := _paint(Color(0.16, 0.16, 0.16))
	batch.bevel_box(dark, Vector3(3.0, 0.8, 16.0), _put(0.0, 0.3, 0.0), 0.15, false)
	batch.bevel_box(paint, Vector3(3.2, 2.6, 3.0), _put(0.0, 1.8, -6.6), 0.4, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.75, 0.42), 2.5), Vector3(2.6, 0.6, 0.1), _put(0.0, 2.3, -8.1), false)
	for k in 3:
		batch.bevel_box(_paint([Color(0.3, 0.33, 0.24), Color(0.4, 0.2, 0.12), Color(0.26, 0.3, 0.34)][k]), Vector3(3.5, 3.0, 3.7), _put(0.0, 2.2, -2.8 + k * 4.0), 0.12, false)
	for k in 3:
		for n in 8:
			for s: float in [-1.0, 1.0]:
				batch.box(dark, Vector3(0.08, 2.6, 0.12), _put(s * 1.78, 2.2, -4.4 + k * 4.0 + n * 0.45), false)
		batch.box(dark, Vector3(3.6, 0.12, 0.2), _put(0.0, 3.72, -2.8 + k * 4.0), false)
	batch.cylinder(dark, 0.28, 1.8, _put(1.2, 3.6, -5.6), true, false, 10)
	batch.rod(dark, 0.03, Vector3(-1.2, 3.0, -6.0), Vector3(-1.3, 5.2, -5.6))
	for s: float in [-1.0, 1.0]:
		for z: float in [-5.0, 0.0, 5.5]:
			batch.bevel_box(dark, Vector3(1.1, 0.9, 2.6), _put(s * 2.3, 0.3, z), 0.2, false)
			batch.box(MegablockKit.glow(Color(1.0, 0.5, 0.16), 6.0), Vector3(0.8, 0.06, 2.0), _put(s * 2.3, -0.18, z), false)
		batch.box(MegablockKit.glow(Color(1.0, 0.92, 0.75), 8.0), Vector3(0.7, 0.3, 0.1), _put(s * 1.1, 0.9, -8.15), false)
		batch.box(MegablockKit.glow(Color(1.0, 0.1, 0.05), 6.0), Vector3(0.6, 0.4, 0.1), _put(s * 1.2, 0.6, 8.05), false)
	return _mesh(batch)


## The Prince's. Nobody looks up at it.
func _build_patrol() -> Node3D:
	var ship := Node3D.new()
	ship.name = "Patrol"
	var batch := MeshBatch.new()
	var black := _paint(Color(0.1, 0.1, 0.11))
	var red := _paint(Color(0.42, 0.05, 0.04))
	var gold := MegablockKit.glow(Color(1.0, 0.72, 0.28), 1.4)
	var side := Basis(Vector3.UP, PI / 2.0)
	batch.prism(black, PackedVector2Array([Vector2(-7.5, 0.6), Vector2(3.0, -0.6), Vector2(8.6, 0.5), Vector2(4.0, 1.9), Vector2(1.0, 2.9), Vector2(-6.5, 2.7)]), 3.2, Transform3D(side, Vector3.ZERO), false)
	batch.prism(MegablockKit.flat(Color(0.05, 0.02, 0.02), 0.2, 0.4), PackedVector2Array([Vector2(3.9, 1.95), Vector2(1.1, 2.84), Vector2(0.4, 2.2)]), 3.24, Transform3D(side, Vector3.ZERO), false)
	# Plates, belly guns, a sensor mast and the engine deck.
	var plate := _paint(Color(0.17, 0.165, 0.17))
	for k in 5:
		batch.box(plate, Vector3(3.3, 0.1, 1.5), _put(0.0, 2.86 - 0.02 * k, -0.2 + k * 1.75), false)
		batch.box(black, Vector3(2.4, 0.16, 0.22), _put(0.0, 2.94, 0.7 + k * 1.75), false)
	for k in 6:
		batch.box(plate, Vector3(2.6, 0.2, 0.9), _put(0.0, -0.36 + k * 0.17, -3.6 + k * 1.9), false)
	batch.bevel_box(plate, Vector3(1.3, 0.8, 1.6), _put(0.0, -0.75, -2.6), 0.2, false)
	for s: float in [-1.0, 1.0]:
		batch.rod(black, 0.09, Vector3(s * 0.3, -0.85, -3.2), Vector3(s * 0.3, -0.9, -5.6), true)
		batch.cylinder(black, 0.95, 0.5, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * 5.6, 1.0, -0.3)), true, false, 16)
		batch.cylinder(plate, 0.6, 0.56, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * 5.6, 1.0, -0.3)), true, false, 16)
		for k in 3:
			batch.box(plate, Vector3(1.62, 1.62, 0.18), _put(s * 5.6, 1.0, 1.2 + k * 1.5), false)
			batch.box(black, Vector3(0.12, 0.7, 0.8), _put(s * 1.66, 2.1, -1.4 + k * 1.9), false)
		batch.rod(plate, 0.16, Vector3(s * 1.5, 0.6, 1.4), Vector3(s * 5.0, 0.7, 1.4))
	batch.rod(black, 0.06, Vector3(0.0, 2.8, 1.0), Vector3(0.0, 5.0, 1.6))
	batch.box(plate, Vector3(1.6, 0.1, 0.2), _put(0.0, 4.6, 1.5), false)
	for s: float in [-1.0, 1.0]:
		batch.box(red, Vector3(4.6, 0.3, 5.0), Transform3D(Basis(Vector3.BACK, s * -0.32), Vector3(s * 3.4, 1.7, 2.6)), false)
		batch.box(gold, Vector3(0.06, 0.22, 11.0), _put(s * 1.64, 1.5, 0.2), false)
		batch.bevel_box(black, Vector3(1.5, 1.5, 6.0), _put(s * 5.6, 1.0, 2.8), 0.35, false)
		batch.box(MegablockKit.glow(Color(1.0, 0.32, 0.12), 8.0), Vector3(1.0, 1.0, 0.1), _put(s * 5.6, 1.0, 5.85), false)
		batch.box(MegablockKit.glow(Color(1.0, 0.92, 0.8), 9.0), Vector3(0.7, 0.24, 0.1), _put(s * 0.8, 0.45, -7.9), false)
		batch.box(red, Vector3(0.2, 3.2, 3.0), Transform3D(Basis(Vector3.RIGHT, -0.4), Vector3(s * 1.4, 4.0, 5.6)), false)
	batch.build(ship, "Hull", false)
	RideStage.pin(ship)
	for s: float in [-1.0, 1.0]:
		var strobe := MeshBatch.new()
		strobe.box(MegablockKit.glow(Color(1.0, 0.06, 0.04) if s < 0.0 else Color(1.0, 0.85, 0.6), 14.0), Vector3(0.7, 0.35, 0.7), _put(s * 5.6, 1.95, 1.0), false)
		var node := Node3D.new()
		ship.add_child(node)
		strobe.build(node, "Strobe", false)
		_strobes.append(node)
	return ship


## Paint whose grain goes along with what it's on.
static func _paint(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _paints.has(key):
		var paint := MegablockKit.metal_panel(color).duplicate() as StandardMaterial3D
		paint.uv1_world_triplanar = false
		_paints[key] = paint
	return _paints[key]


static func _mesh(batch: MeshBatch) -> Mesh:
	var bench := Node3D.new()
	var mesh := batch.build(bench, "Craft", false).mesh
	bench.free()
	return mesh


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

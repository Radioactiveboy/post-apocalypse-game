class_name UnclaimedRack
extends Area3D
## The rack at the back of Unclaimed Effects, which isn't Dagbore's: the
## block knocked it up out of pallets for the dead with nobody to remember
## them (無縁仏). A shelf each, with their photograph and their name, and
## places for the things you've bought back. When somebody's shelf is full
## there's a candle lit at the end of it, and when they all are, the whole
## altar's lit. The node's on the floor at the middle of its front, which
## faces +Z. The interact key opens UnclaimedBook.

const WIDTH := 3.5
const DEPTH := 0.5
const SHELF := 0.36
const FOOT := 0.52
const THING := 0.27
## Where a shelf's things start, past the photograph.
const FIRST := -0.98
const PITCH := 0.41

var _show: Node3D
var _shown := {}
var _lamp: OmniLight3D


func _ready() -> void:
	add_to_group(UnclaimedLedger.GROUP)
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, 2.0, 1.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.0, 0.0)
	add_child(collision)
	_build_rack()
	_lamp = OmniLight3D.new()
	_lamp.name = "Candlelight"
	_lamp.light_color = Color(1.0, 0.6, 0.27)
	_lamp.light_specular = 0.2
	_lamp.light_energy = 1.9
	_lamp.omni_range = 4.6
	_lamp.position = Vector3(0.0, 1.75, 0.95)
	add_child(PracticalLight.make(_lamp, PracticalLight.Kind.FIRE))
	_show = Node3D.new()
	_show.name = "OnShow"
	add_child(_show)
	refresh()


static func height() -> float:
	return FOOT + SHELF * UnclaimedFiles.HANDS.size()


func prompt() -> String:
	return "[E] Look at the rack"


func prompt_info() -> Dictionary:
	return {"verb": "Look at", "name": "The unclaimed", "tag": "%d OF %d" % [UnclaimedLedger.found(), UnclaimedLedger.size()], "tag_color": UnclaimedKit.SODIUM}


func marker_position() -> Vector3:
	return global_position + global_basis * Vector3(0.0, 1.45, 0.0)


func marker_radius() -> float:
	return 0.9


func interact(player: Node) -> void:
	UnclaimedBook.open_for(player)


## Puts out whatever's been found since last time, and takes in what's gone
## (a new run).
func refresh() -> void:
	var hands := UnclaimedFiles.ids()
	for row in hands.size():
		var y := _shelf_y(row)
		var things := UnclaimedFiles.items(hands[row])
		for col in things.size():
			var id: String = things[col]
			var here := UnclaimedLedger.has(id)
			if _shown.get(id) == here:
				continue
			_shown[id] = here
			var old := _show.get_node_or_null(id)
			if old:
				old.free()
			var piece: Node3D = _thing(id) if here else _gap()
			piece.name = id
			piece.position = Vector3(FIRST + col * PITCH, y, -DEPTH / 2.0 + 0.04)
			_show.add_child(piece)
		_light_up("candle_%d" % row, UnclaimedLedger.is_closed(hands[row]), _shelf_candles.bind(y))
	_light_up("altar", UnclaimedLedger.all_closed(), _altar_candles)


## The first of them's at the top.
func _shelf_y(row: int) -> float:
	return FOOT + SHELF * (UnclaimedFiles.HANDS.size() - 1 - row) + 0.012


func _light_up(key: String, due: bool, make: Callable) -> void:
	var node := _show.get_node_or_null(key)
	if due and node == null:
		node = make.call()
		node.name = key
		_show.add_child(node)
	elif not due and node:
		node.free()


func _thing(id: String) -> Node3D:
	var thing := UnclaimedThings.make(id)
	thing.scale = Vector3.ONE * THING
	thing.rotation.y = 0.12
	thing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	thing.visibility_range_end = 14.0
	return thing


## Where something ought to be: a square of cloth, less faded than the shelf.
func _gap() -> Node3D:
	var root := Node3D.new()
	var batch := MeshBatch.new()
	batch.box(MegablockKit.flat(Color(0.2, 0.05, 0.035), 0.95), Vector3(0.24, 0.005, 0.24), Transform3D(Basis(Vector3.UP, 0.06), Vector3(0.0, 0.001, 0.0)), false)
	var tag := Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0.0, 0.022, 0.07))
	batch.box(MegablockKit.flat(Color(0.44, 0.37, 0.25), 0.95), Vector3(0.09, 0.045, 0.003), tag, false)
	batch.box(MegablockKit.flat(UnclaimedKit.INK), Vector3(0.05, 0.006, 0.004), tag, false)
	batch.build(root, "Cloth", false).visibility_range_end = 14.0
	return root


func _shelf_candles(y: float) -> Node3D:
	var root := Node3D.new()
	var batch := MeshBatch.new()
	UnclaimedKit.candle(batch, Vector3(1.52, y, -0.14), 0.13)
	UnclaimedKit.candle(batch, Vector3(1.58, y, -0.27), 0.08)
	batch.build(root, "Candles", false)
	return root


## Every candle in the place, along the ledge and the top.
func _altar_candles() -> Node3D:
	var root := Node3D.new()
	var batch := MeshBatch.new()
	for k in 30:
		var x := -1.6 + k * 0.11
		if absf(x) < 0.42:
			continue
		UnclaimedKit.candle(batch, Vector3(x, FOOT - 0.09, 0.2 + 0.05 * sin(k * 2.7)), 0.05 + 0.05 * (k * 7 % 4))
	for k in 24:
		UnclaimedKit.candle(batch, Vector3(-1.62 + k * 0.141, height() + 0.1, -0.12 - 0.06 * (k % 3)), 0.06 + 0.04 * (k * 5 % 4))
	batch.build(root, "Candles", false)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.28)
	light.light_energy = 1.6
	light.omni_range = 5.0
	light.position = Vector3(0.0, height() + 0.4, 0.6)
	root.add_child(light)
	return root


func _build_rack() -> void:
	var batch := MeshBatch.new()
	var wood := BoozerKit.wood(Color(0.34, 0.22, 0.15), 0.85)
	var pale := BoozerKit.wood(Color(0.55, 0.42, 0.29), 0.9)
	var tall := height()
	var mid := -DEPTH / 2.0
	var hands := UnclaimedFiles.ids()
	batch.add_solid(Vector3(WIDTH, tall, DEPTH), _at(0.0, tall / 2.0, mid))
	# Back boards, none of them off the same pallet.
	for k in 14:
		batch.box(pale if k * 5 % 3 == 0 else wood, Vector3(WIDTH / 14.0 - 0.012, tall + 0.06 * (k * 7 % 3), 0.022), _at((k - 6.5) * WIDTH / 14.0, tall / 2.0, -DEPTH + 0.012), false)
	for s: float in [-1.0, 1.0]:
		batch.box(wood, Vector3(0.09, tall + 0.5, 0.09), _at(s * WIDTH / 2.0, (tall + 0.5) / 2.0, -0.05), false)
	# A lintel with a rope along it, and wards nobody can read any more.
	batch.box(wood, Vector3(WIDTH + 0.6, 0.12, 0.13), _at(0.0, tall + 0.46, -0.05), false)
	batch.box(wood, Vector3(WIDTH + 0.2, 0.07, 0.09), _at(0.0, tall + 0.26, -0.05), false)
	var rope := MegablockKit.flat(Color(0.34, 0.27, 0.16), 0.95)
	var last := Vector3(-WIDTH / 2.0, tall + 0.4, 0.05)
	for i in range(1, 25):
		var t := i / 24.0
		var to := Vector3((t - 0.5) * WIDTH, tall + 0.4 - 0.05 * absf(sin(t * TAU * 1.5)), 0.05)
		batch.rod(rope, 0.026 + 0.006 * (i % 2), last, to, true)
		last = to
	var paper := MegablockKit.flat(Color(0.5, 0.43, 0.31), 0.95)
	for k in 9:
		var x := (k - 4) * 0.4
		for j in 3:
			batch.box(paper, Vector3(0.05, 0.075, 0.003), Transform3D(Basis(Vector3.BACK, 0.25 * (1 if j % 2 == 0 else -1)), Vector3(x + 0.02 * (j % 2), tall + 0.33 - j * 0.065, 0.065)), false)
	batch.bevel_box(wood, Vector3(WIDTH + 0.14, 0.07, DEPTH + 0.06), _at(0.0, tall + 0.035, mid), 0.012, false)
	# The ledge in front, for what gets left.
	batch.bevel_box(pale, Vector3(WIDTH + 0.1, 0.05, 0.42), _at(0.0, FOOT - 0.115, 0.16), 0.01)
	batch.box(wood, Vector3(WIDTH, FOOT - 0.14, 0.05), _at(0.0, (FOOT - 0.14) / 2.0, 0.25), false)
	for row in hands.size():
		var y := _shelf_y(row)
		batch.box(pale if row % 2 == 0 else wood, Vector3(WIDTH - 0.1, 0.024, DEPTH - 0.05), _at(0.0, y - 0.012, mid), false)
		batch.box(wood, Vector3(WIDTH - 0.08, 0.05, 0.018), _at(0.0, y - 0.02, -0.02), false)
		batch.quad_from_sheet(UnclaimedKit.portraits(), Vector2(0.2, 0.267), Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(-1.44, y + 0.15, -0.16)), UnclaimedKit.portrait_uv(hands[row]))
		batch.box(FurnitureKit.black_iron(), Vector3(0.23, 0.297, 0.012), Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(-1.44, y + 0.148, -0.168)), false)
		batch.box(BoozerKit.brass(), Vector3(0.4, 0.052, 0.008), _at(-1.44, y - 0.018, -0.008), false)
		var plate := UnclaimedKit.words(self, (UnclaimedFiles.HANDS[hands[row]]["name"] as String).to_upper(), Vector3(-1.44, y - 0.018, -0.002), 0.0, 0.031, UnclaimedKit.INK, UnclaimedKit.STENCIL)
		plate.visibility_range_end = 8.0
	# A bowl of ash with sticks in it, a bell, a cup of something, and a few
	# candles that somebody keeps going.
	var bronze := DagboreEmblem.dark_bronze()
	batch.lathe(bronze, PackedVector2Array([Vector2(0.0001, 0.0), Vector2(0.08, 0.0), Vector2(0.13, 0.07), Vector2(0.12, 0.12), Vector2(0.105, 0.12), Vector2(0.0001, 0.1)]), _at(0.0, FOOT - 0.09, 0.2), 18)
	for k in 7:
		var foot := Vector3(sin(k * 2.2) * 0.06, FOOT + 0.01, 0.2 + cos(k * 2.2) * 0.05)
		var tip := foot + Vector3(sin(k * 1.3) * 0.03, 0.12 + 0.015 * (k % 4), 0.01)
		batch.rod(MegablockKit.flat(Color(0.26, 0.11, 0.06)), 0.0028, foot, tip)
		batch.box(MegablockKit.glow(Color(1.0, 0.3, 0.08), 2.0), Vector3.ONE * 0.006, Transform3D(Basis.IDENTITY, tip), false)
	batch.lathe(bronze, PackedVector2Array([Vector2(0.0001, 0.0), Vector2(0.06, 0.01), Vector2(0.085, 0.06), Vector2(0.08, 0.1), Vector2(0.07, 0.1), Vector2(0.0001, 0.03)]), _at(0.34, FOOT - 0.09, 0.2), 18)
	batch.lathe(MegablockKit.flat(Color(0.42, 0.4, 0.34), 0.6), PackedVector2Array([Vector2(0.0001, 0.0), Vector2(0.03, 0.0), Vector2(0.04, 0.05), Vector2(0.033, 0.05), Vector2(0.0001, 0.035)]), _at(-0.3, FOOT - 0.09, 0.24), 12)
	for spot: Array in [[-1.5, 0.11, true], [-1.38, 0.06, true], [-0.86, 0.09, false], [0.78, 0.07, true], [1.3, 0.12, false], [1.42, 0.05, true]]:
		UnclaimedKit.candle(batch, Vector3(spot[0], FOOT - 0.09, 0.22), spot[1], spot[2])
	batch.build(self, "Rack")


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

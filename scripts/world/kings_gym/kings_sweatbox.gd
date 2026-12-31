class_name KingsSweatbox
extends Node3D
## The Sweatbox: the wellness centre's old locker room, off the back corner of
## the Kings' gym (KingsGym) through a doorway hung with plastic. The Kings
## have put a wall of stolen speakers in it and it's where they go between
## pits: sofas round a crate, a bar on a locker bank laid on its back, the
## showers full of kegs, and a man in the sauna. Subs, on the decks, can be
## talked to.
##
## In the gym's own space, on the court's level:
##   doorway   in the gym's east wall, z DOOR_Z, DOOR wide and high
##   room      ROOM (x, z), HEIGHT high
##   lockers along the west wall, speakers along the east, sofas south of the
##   middle, bar and showers to the north-west, sauna to the north-east
## Built with the gym on every visit; it keeps no state of its own.

const DOOR_Z := -22.0
const DOOR := Vector2(1.8, 2.3)
const ROOM := Rect2(16.4, -23.6, 12.0, 14.0)
const HEIGHT := 3.4
const FLOOR_Y := KingsGym.COURT_Y
const WALL := 0.4
const TILED := 2.1
## The speakers' faces, and the middle of them.
const STACK_X := 27.45
const DECKS_Z := -17.4
const SHOWERS_Z := -12.9
const SAUNA := Rect2(24.6, -12.9, 3.8, 3.3)
## Nobody in here's drawn from further than this outside the door (m).
const SEEN_FROM := 15.0
const LOCKER := Color(0.2, 0.34, 0.34)
const SOFA := Color(0.4, 0.15, 0.11)
const BLACK := Color(0.1, 0.1, 0.105)
const WOOD := Color(0.36, 0.23, 0.13)
const RED := Color(1.0, 0.13, 0.07)
const SHOUT_EVERY := Vector2(5.0, 10.0)

var gym: KingsGym
var sound: SweatboxSound
var people: Array[Npc] = []
var subs: Npc

var _batches: Dictionary[Vector2i, MeshBatch] = {}
var _rng := RandomNumberGenerator.new()
var _cones: Node3D
## [light, its energy on the beat, how much of that's left between].
var _beat_lights: Array = []
var _neon: StandardMaterial3D
var _shout_in := 4.0
var _answer := ""
var _answer_in := 0.0
var _loaf: Npc
var _boxer: Npc
var _punched := -1


func _ready() -> void:
	_rng.seed = 2210
	add_to_group(DialogueBox.ACTION_GROUP)
	sound = SweatboxSound.new()
	sound.name = "Sound"
	sound.position = Vector3(STACK_X, FLOOR_Y + 1.5, DECKS_Z)
	sound.door = Vector3(ROOM.position.x, FLOOR_Y + 1.2, DOOR_Z)
	add_child(sound)
	_build_shell()
	_build_doorway()
	_build_lockers()
	_build_speakers()
	_build_decks()
	_build_sofas()
	_build_basins()
	_build_bar()
	_build_showers()
	_build_sauna()
	_dress()
	for key: Vector2i in _batches:
		_batches[key].build(self, "Part%d_%d" % [key.x, key.y])
	_build_lights()
	_add_people()


## Every few metres its own mesh, for the web renderer's limit on lights.
func _part(at: Vector3) -> MeshBatch:
	var key := Vector2i(floori((at.x - ROOM.position.x) / 6.1), floori((at.z - ROOM.position.y) / 4.8))
	if not _batches.has(key):
		_batches[key] = MeshBatch.new()
	return _batches[key]


static func _at(x: float, up: float, z: float, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(x, FLOOR_Y + up, z))


# --- The room ---------------------------------------------------------------------------

func _build_shell() -> void:
	var concrete := MegablockKit.concrete()
	var solid := MeshBatch.new()
	var middle := ROOM.get_center()
	# (The west wall's the gym's own.)
	solid.box(concrete, Vector3(WALL, HEIGHT + 0.4, ROOM.size.y + WALL * 2.0), _at(ROOM.end.x + WALL / 2.0, HEIGHT / 2.0, middle.y))
	for z: float in [ROOM.position.y - WALL / 2.0, ROOM.end.y + WALL / 2.0]:
		solid.box(concrete, Vector3(ROOM.size.x, HEIGHT + 0.4, WALL), _at(middle.x, HEIGHT / 2.0, z))
	solid.box(concrete, Vector3(ROOM.size.x + WALL, 0.4, ROOM.size.y + WALL * 2.0), _at(middle.x, -0.21, middle.y))
	solid.box(concrete, Vector3(ROOM.size.x + WALL, 0.3, ROOM.size.y + WALL * 2.0), _at(middle.x, HEIGHT + 0.15, middle.y))
	solid.build(self, "Shell")
	# Finished a few metres at a time: tiles to head height, filth over them.
	for i in 3:
		for j in 4:
			var area := Rect2(ROOM.position + Vector2(i * 4.0, j * 3.5), Vector2(4.0, 3.5))
			var mid := Vector3(area.get_center().x, 0.0, area.get_center().y)
			if j < 3:
				GymFinish.coat_floor(_part(mid), area, FLOOR_Y)
			else:
				_part(mid).quad_from_sheet(GymFinish.laid("TILES"), area.size, _at(mid.x, 0.006, mid.z) * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO), Rect2(area.position, area.size))
			GymFinish.coat_ceiling(_part(mid), area, FLOOR_Y + HEIGHT, FLOOR_Y)
	for i in 3:
		var x := ROOM.position.x + 4.0 * (i + 0.5)
		_finish_wall(4.0, Vector3(x, 0.0, ROOM.position.y), 0.0)
		_finish_wall(4.0, Vector3(x, 0.0, ROOM.end.y), PI)
	for j in 4:
		var z := ROOM.position.y + 3.5 * (j + 0.5)
		_finish_wall(3.5, Vector3(ROOM.end.x, 0.0, z), -PI / 2.0)
		if j > 0:
			_finish_wall(3.5, Vector3(ROOM.position.x, 0.0, z), PI / 2.0)
	# Round the doorway.
	var side := Vector2(DOOR_Z - DOOR.x / 2.0, DOOR_Z + DOOR.x / 2.0)
	for span: Vector2 in [Vector2(ROOM.position.y, side.x), Vector2(side.y, ROOM.position.y + 3.5)]:
		_finish_wall(span.y - span.x, Vector3(ROOM.position.x, 0.0, (span.x + span.y) / 2.0), PI / 2.0)
	GymFinish.coat_wall(_part(Vector3(17.0, 0.0, DOOR_Z)), Vector2(DOOR.x, HEIGHT - DOOR.y), _at(ROOM.position.x, (HEIGHT + DOOR.y) / 2.0, DOOR_Z, PI / 2.0), FLOOR_Y)


## Finishes a wall `wide` across, its foot in the middle at `foot`.
func _finish_wall(wide: float, foot: Vector3, yaw: float) -> void:
	var face := _at(foot.x, 0.0, foot.z, yaw)
	var batch := _part(foot + face.basis.z * 0.5)
	GymFinish.tile(batch, Vector2(wide, TILED), face * Transform3D(Basis.IDENTITY, Vector3(0.0, TILED / 2.0, 0.0)))
	GymFinish.coat_wall(batch, Vector2(wide, HEIGHT - TILED), face * Transform3D(Basis.IDENTITY, Vector3(0.0, (HEIGHT + TILED) / 2.0, 0.0)), FLOOR_Y)
	# The band along the top of the tiles, and a coved skirting.
	batch.box(GymFinish.worn(), Vector3(wide, 0.07, 0.03), face * Transform3D(Basis.IDENTITY, Vector3(0.0, TILED, 0.012)), false, Color(0.12, 0.3, 0.32))
	batch.box(GymFinish.worn(), Vector3(wide, 0.1, 0.03), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.012)), false, BLACK)


func _build_doorway() -> void:
	var batch := _part(Vector3(17.0, 0.0, DOOR_Z))
	var iron := FloorGrime.iron(Color(0.45, 0.4, 0.37))
	var middle := ROOM.position.x - WALL / 2.0
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(WALL + 0.1, DOOR.y, 0.08), _at(middle, DOOR.y / 2.0, DOOR_Z + s * (DOOR.x / 2.0 - 0.04)), false)
	batch.box(iron, Vector3(WALL + 0.1, 0.1, DOOR.x), _at(middle, DOOR.y - 0.05, DOOR_Z), false)
	StripCurtain.hang(self, Vector3(middle, FLOOR_Y + DOOR.y - 0.1, DOOR_Z), PI / 2.0, DOOR.x - 0.16, DOOR.y - 0.25, 2211)
	# The door they took off, stood against the wall inside.
	batch.box(GymFinish.worn(), Vector3(0.05, 2.1, 0.86), _at(16.62, 1.03, -20.55) * Transform3D(Basis(Vector3.BACK, 0.09), Vector3.ZERO), true, LOCKER)


# --- What was here ----------------------------------------------------------------------

func _build_lockers() -> void:
	var iron := FurnitureKit.black_iron()
	for bank in 3:
		var z := -18.6 + bank * 1.9
		var part := _part(Vector3(17.0, 0.0, z))
		for k in 4:
			_locker(part, _at(16.68, 0.0, z + (k - 1.5) * 0.46, PI / 2.0), _rng.randf_range(0.0, 1.0))
	# A bench down the front of them.
	var bench := _part(Vector3(17.9, 0.0, -16.0))
	for k in 3:
		bench.bevel_box(GymFinish.worn(), Vector3(0.1, 0.045, 3.4), _at(17.98 + k * 0.12, 0.45, -16.6), 0.01, false, WOOD.lightened(0.1 * k))
	for z: float in [-18.0, -16.6, -15.2]:
		bench.box(iron, Vector3(0.3, 0.43, 0.05), _at(18.1, 0.215, z), false)
	bench.add_solid(Vector3(0.36, 0.48, 3.4), _at(18.1, 0.24, -16.6))
	GymFinish.hung_cloth(bench, _at(18.1, 0.49, -17.6, 0.2), 0.34, 0.3, 0.22, Color(0.5, 0.46, 0.38))


## A locker facing +Z, its door as `luck` has it: shut, dented, open or gone.
func _locker(batch: MeshBatch, at: Transform3D, luck: float) -> void:
	var worn := GymFinish.worn()
	var tint := LOCKER.lightened(_rng.randf() * 0.12)
	var wide := 0.45
	var tall := 1.85
	for s: float in [-1.0, 1.0]:
		batch.box(worn, Vector3(0.018, tall, 0.48), at * Transform3D(Basis.IDENTITY, Vector3(s * (wide / 2.0 - 0.009), tall / 2.0 + 0.08, 0.0)), false, tint)
	batch.box(worn, Vector3(wide, tall, 0.018), at * Transform3D(Basis.IDENTITY, Vector3(0.0, tall / 2.0 + 0.08, -0.23)), false, tint.darkened(0.5))
	for y: float in [0.09, 1.52, tall + 0.07]:
		batch.box(worn, Vector3(wide, 0.018, 0.48), at * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false, tint)
	batch.box(worn, Vector3(wide, 0.08, 0.42), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, -0.02)), false, BLACK)
	batch.add_solid(Vector3(wide, tall + 0.1, 0.5), at * Transform3D(Basis.IDENTITY, Vector3(0.0, tall / 2.0, 0.0)))
	if luck > 0.86:
		# Off, with somebody's things in it.
		batch.bevel_box(worn, Vector3(0.3, 0.2, 0.3), at * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.0, 0.2, 0.0)), 0.06, false, Color(0.35, 0.1, 0.08))
		GymFinish.hung_cloth(batch, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, 0.05)), 0.3, 0.7, 0.6, Color(0.3, 0.3, 0.31))
		return
	var swung := -_rng.randf_range(1.2, 1.9) if luck > 0.62 else -0.06 if luck > 0.5 else 0.0
	var door := at * Transform3D(Basis(Vector3.UP, swung), Vector3(-wide / 2.0, tall / 2.0 + 0.08, 0.245))
	batch.bevel_box(worn, Vector3(wide - 0.02, tall - 0.03, 0.02), door * Transform3D(Basis.IDENTITY, Vector3(wide / 2.0, 0.0, 0.0)), 0.006, false, tint.lightened(0.05))
	for k in 5:
		for y: float in [0.62, -0.78]:
			batch.box(FurnitureKit.black_iron(), Vector3(0.22, 0.012, 0.006), door * Transform3D(Basis.IDENTITY, Vector3(wide / 2.0, y + k * 0.04, 0.012)), false)
	batch.box(FurnitureKit.bright_metal(), Vector3(0.028, 0.13, 0.03), door * Transform3D(Basis.IDENTITY, Vector3(wide - 0.07, 0.0, 0.02)), false)
	if luck < 0.22:
		# Somebody's head's been introduced to it.
		batch.lathe(MegablockKit.flat(Color(0.03, 0.05, 0.05), 0.7), PackedVector2Array([Vector2(0.11, 0.0), Vector2(0.0, 0.002)]), door * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(wide / 2.0, 0.36, 0.012)), 10)


func _build_basins() -> void:
	var batch := _part(Vector3(24.0, 0.0, -23.0))
	var glaze := MegablockKit.flat(Color(0.46, 0.45, 0.38), 0.25)
	var iron := FurnitureKit.black_iron()
	batch.bevel_box(glaze, Vector3(3.4, 0.09, 0.5), _at(24.6, 0.84, -23.33), 0.02)
	batch.bevel_box(glaze, Vector3(3.4, 0.2, 0.06), _at(24.6, 0.9, -23.09), 0.02, false)
	batch.box(MegablockKit.flat(Color(0.09, 0.1, 0.07), 0.1, 0.1), Vector3(3.3, 0.01, 0.4), _at(24.6, 0.9, -23.33), false)
	for k in 4:
		var x := 23.4 + k * 0.8
		batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(x, FLOOR_Y + 1.12, -23.6), Vector3(x, FLOOR_Y + 1.12, -23.42))
		batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(x, FLOOR_Y + 1.12, -23.42), Vector3(x, FLOOR_Y + 1.02, -23.42))
		if k == 2:
			continue  # That mirror's all over the floor.
		var mirror := _at(x, 1.62, -23.575)
		batch.bevel_box(FurnitureKit.gunmetal(), Vector3(0.66, 0.78, 0.03), mirror, 0.01, false)
		batch.quad(MegablockKit.flat(Color(0.4, 0.44, 0.45), 0.09, 0.9), Vector2(0.6, 0.72), mirror * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.017)))
		for ray in 5:
			var a := ray * 1.37 + k
			batch.rod(iron, 0.002, mirror * Vector3(0.08, 0.1, 0.018), mirror * Vector3(clampf(0.08 + cos(a) * 0.4, -0.29, 0.29), clampf(0.1 + sin(a) * 0.45, -0.35, 0.35), 0.018))
	for x: float in [23.1, 26.1]:
		batch.box(iron, Vector3(0.05, 0.8, 0.4), _at(x, 0.4, -23.36), false)
	batch.rod(MegablockKit.rusted_metal(), 0.035, Vector3(24.6, FLOOR_Y + 0.8, -23.4), Vector3(24.6, FLOOR_Y, -23.4))
	for k in 9:
		batch.box(MegablockKit.flat(Color(0.4, 0.44, 0.45), 0.09, 0.9), Vector3(_rng.randf_range(0.04, 0.14), 0.004, _rng.randf_range(0.03, 0.1)), _at(25.0 + _rng.randf_range(-0.4, 0.4), 0.015, -22.8 + _rng.randf_range(-0.2, 0.3), _rng.randf() * TAU), false)


## Three stalls of tiled wall along the back, plumbing and all. One has the
## kegs in it.
func _build_showers() -> void:
	var iron := MegablockKit.rusted_metal()
	for k in 5:
		var x := ROOM.position.x + 0.06 + k * 1.75
		var part := _part(Vector3(x, 0.0, -11.2))
		var tall := 1.95 if k != 2 else 0.7
		part.add_solid(Vector3(0.12, tall, 2.0), _at(x, tall / 2.0, -10.6))
		for s: float in [-1.0, 1.0]:
			GymFinish.tile(part, Vector2(2.0, tall), _at(x + s * 0.054, tall / 2.0, -10.6, s * PI / 2.0))
		GymFinish.tile(part, Vector2(0.12, tall), _at(x, tall / 2.0, -11.594, PI))
		part.box(GymFinish.worn(), Vector3(0.14, 0.05, 2.02), _at(x, tall, -10.6), false, Color(0.12, 0.3, 0.32))
	var pipes := _part(Vector3(19.0, 0.0, -10.0))
	pipes.rod(iron, 0.03, Vector3(16.4, FLOOR_Y + 2.45, -9.72), Vector3(23.4, FLOOR_Y + 2.45, -9.72))
	for k in 4:
		var x := 17.34 + k * 1.75
		var part := _part(Vector3(x, 0.0, -10.0))
		part.rod(iron, 0.018, Vector3(x, FLOOR_Y + 1.1, -9.68), Vector3(x, FLOOR_Y + 2.45, -9.68))
		part.rod(iron, 0.018, Vector3(x, FLOOR_Y + 2.3, -9.68), Vector3(x, FLOOR_Y + 2.22, -10.0))
		part.lathe(iron, PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.06, 0.03), Vector2(0.02, 0.06)]), _at(x, 2.15, -10.02), 12)
		part.cylinder(FurnitureKit.bright_metal(), 0.045, 0.03, _at(x, 1.15, -9.66) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true)
		part.cylinder(FurnitureKit.black_iron(), 0.07, 0.01, _at(x, 0.012, -10.5), true)
	# The kegs, and what's left of the ice.
	for spot: Array in [[17.0, 0.0, -10.2], [17.55, 0.0, -10.25], [17.25, 0.0, -10.8], [17.28, 0.62, -10.38]]:
		_keg(_part(Vector3(17.0, 0.0, -10.2)), _at(spot[0], spot[1], spot[2]))
	MegablockKit.decal(self, "puddle", Vector3(21.0, FLOOR_Y + 0.01, -11.0), Vector3(1.8, 0.0, 1.5), 15.0)
	MegablockKit.rubbish_pile(self, Vector3(22.6, FLOOR_Y, -10.4), 0.55, 2214)
	_hook("atmo_drip", Vector3(21.0, FLOOR_Y + 2.1, -10.02))
	_hook("atmo_drip", Vector3(19.1, FLOOR_Y + 2.1, -10.02))


func _keg(batch: MeshBatch, at: Transform3D) -> void:
	batch.lathe(FloorGrime.iron(Color(0.8, 0.78, 0.74)), PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.2, 0.02), Vector2(0.23, 0.08), Vector2(0.23, 0.2), Vector2(0.245, 0.22), Vector2(0.23, 0.24), Vector2(0.23, 0.38), Vector2(0.245, 0.4), Vector2(0.23, 0.42), Vector2(0.23, 0.52), Vector2(0.2, 0.58), Vector2(0.18, 0.62), Vector2(0.16, 0.56), Vector2(0.0, 0.55)]), at, 16)
	batch.add_solid(Vector3(0.42, 0.6, 0.42), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.3, 0.0)))


## The sauna: a slatted cabin with its front off, still hot.
func _build_sauna() -> void:
	var batch := _part(Vector3(26.0, 0.0, -11.0))
	var worn := GymFinish.worn()
	var tall := 2.35
	var x0 := SAUNA.position.x
	var z0 := SAUNA.position.y
	# Slats up the side, inside the back walls and over the top.
	for k in 13:
		var y := 0.1 + k * 0.18
		var tint := WOOD.lightened(_rng.randf() * 0.12)
		batch.box(worn, Vector3(0.05, 0.165, SAUNA.size.y), _at(x0, y, SAUNA.get_center().y), false, tint)
		batch.box(worn, Vector3(SAUNA.size.x, 0.165, 0.04), _at(SAUNA.get_center().x, y, SAUNA.end.y - 0.04), false, tint.darkened(0.2))
		batch.box(worn, Vector3(0.04, 0.165, SAUNA.size.y), _at(SAUNA.end.x - 0.04, y, SAUNA.get_center().y), false, tint.darkened(0.1))
		if k < 4 or k > 11:
			batch.box(worn, Vector3(1.1, 0.165, 0.05), _at(SAUNA.end.x - 0.55, y, z0), false, tint)
	batch.add_solid(Vector3(0.08, tall, SAUNA.size.y), _at(x0, tall / 2.0, SAUNA.get_center().y))
	batch.add_solid(Vector3(1.1, 0.8, 0.08), _at(SAUNA.end.x - 0.55, 0.4, z0))
	for k in 18:
		batch.box(worn, Vector3(SAUNA.size.x, 0.04, 0.17), _at(SAUNA.get_center().x, tall + 0.03, z0 + 0.09 + k * 0.184), false, WOOD.darkened(_rng.randf() * 0.3))
	for x: float in [x0 + 0.05, SAUNA.end.x - 1.1]:
		batch.box(worn, Vector3(0.09, tall, 0.09), _at(x, tall / 2.0, z0), false, WOOD.darkened(0.3))
	# Benches round the back, two high.
	for step: Array in [[0.45, 0.62, SAUNA.end.y - 0.95], [0.92, 0.5, SAUNA.end.y - 0.36]]:
		for k in 4:
			batch.box(worn, Vector3(SAUNA.size.x - 0.12, 0.035, float(step[1]) / 4.0 - 0.015), _at(SAUNA.get_center().x, step[0], float(step[2]) + (k - 1.5) * float(step[1]) / 4.0), false, WOOD.lightened(0.18))
		batch.box(worn, Vector3(SAUNA.size.x - 0.12, float(step[0]) - 0.02, 0.03), _at(SAUNA.get_center().x, float(step[0]) / 2.0 - 0.01, float(step[2]) - float(step[1]) / 2.0 + 0.02), false, WOOD.darkened(0.35))
		batch.add_solid(Vector3(SAUNA.size.x, step[0], step[1]), _at(SAUNA.get_center().x, float(step[0]) / 2.0, step[2]))
	# The stove: an oil drum of rocks.
	var stove := _at(SAUNA.end.x - 0.55, 0.0, z0 + 0.62)
	batch.cylinder(MegablockKit.rusted_metal(), 0.27, 0.6, stove * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.3, 0.0)), false, true)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.25, 0.06), 1.8), 0.25, 0.02, stove * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, 0.0)), true)
	for k in 14:
		var a := k * 2.4
		batch.bevel_box(MegablockKit.flat(Color(0.07, 0.065, 0.06), 0.95), Vector3(0.12, 0.09, 0.1), stove * Transform3D(Basis.from_euler(Vector3(a, a * 2.0, 0.3)), Vector3(cos(a) * 0.055 * sqrt(k), 0.6, sin(a) * 0.055 * sqrt(k))), 0.03, false)
	_hook("atmo_steam_vent", Vector3(SAUNA.end.x - 0.55, FLOOR_Y + 0.65, z0 + 0.62), {"direction": Vector3.UP, "strength": 0.35})


# --- What the Kings have put in it ------------------------------------------------------

## Whatever they could get off a ceiling, stacked and strapped along the wall.
func _build_speakers() -> void:
	var worn := GymFinish.worn()
	_cones = Node3D.new()
	_cones.name = "Cones"
	add_child(_cones)
	var cones := MeshBatch.new()
	var paper := MegablockKit.flat(Color(0.055, 0.052, 0.05), 0.75)
	var rim := MegablockKit.flat(Color(0.2, 0.2, 0.2), 0.4, 0.7)
	# [z, height of its middle, size (across, up), cones across, cones up].
	var boxes: Array = [
		[-20.7, 0.62, Vector2(1.3, 1.24), 1, 1], [-20.75, 1.82, Vector2(1.2, 1.1), 2, 2],
		[-19.35, 0.62, Vector2(1.25, 1.24), 1, 1], [-19.3, 1.6, Vector2(1.1, 0.7), 2, 1], [-19.45, 2.32, Vector2(1.3, 0.7), 2, 1],
		[-15.4, 0.62, Vector2(1.25, 1.24), 1, 1], [-15.5, 1.8, Vector2(1.15, 1.1), 2, 2],
		[-14.05, 0.62, Vector2(1.3, 1.24), 1, 1], [-14.1, 1.62, Vector2(1.2, 0.74), 2, 1], [-13.95, 2.34, Vector2(1.0, 0.66), 1, 1],
	]
	for k in boxes.size():
		var spec: Array = boxes[k]
		var size: Vector2 = spec[2]
		var deep := 0.86 - 0.05 * (k % 3)
		var at := _at(STACK_X + deep / 2.0, spec[1], spec[0], -PI / 2.0 + 0.03 * (k % 3 - 1))
		var part := _part(at.origin)
		var tint: Color = [BLACK, Color(0.16, 0.15, 0.13), Color(0.24, 0.22, 0.17), BLACK, Color(0.28, 0.09, 0.07)][k % 5]
		part.bevel_box(worn, Vector3(size.x, size.y, deep), at, 0.025, true, tint)
		for s: float in [-1.0, 1.0]:
			for y: float in [-1.0, 1.0]:
				part.box(rim, Vector3(0.09, 0.09, 0.09), at * Transform3D(Basis.IDENTITY, Vector3(s * (size.x / 2.0 - 0.04), y * (size.y / 2.0 - 0.04), deep / 2.0 - 0.038)), false)
		var across: int = spec[3]
		var up: int = spec[4]
		var radius := minf(size.x / across, size.y / up) * 0.42
		for i in across:
			for j in up:
				var hole := at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3((i - (across - 1) / 2.0) * size.x / across, (j - (up - 1) / 2.0) * size.y / up, deep / 2.0))
				part.lathe(rim, PackedVector2Array([Vector2(radius * 1.05, 0.002), Vector2(radius * 1.03, 0.018), Vector2(radius * 0.93, 0.016)]), hole, 24)
				part.cylinder(MegablockKit.flat(Color(0.012, 0.012, 0.012)), radius, 0.004, hole, true, false, 24)
				cones.lathe(paper, PackedVector2Array([Vector2(radius * 0.94, 0.012), Vector2(radius * 0.86, 0.022), Vector2(radius * 0.78, 0.01), Vector2(radius * 0.32, 0.004), Vector2(radius * 0.2, 0.024), Vector2(0.0, 0.032)]), hole, 24)
	cones.build(_cones, "Cones", false)
	# Horns on top, off the block's own PA.
	for z: float in [-20.6, -15.3, -14.0]:
		var top := _at(STACK_X + 0.35, 2.62 if z < -20.0 or z == -15.3 else 2.86, z, -PI / 2.0)
		var part := _part(top.origin)
		part.lathe(FloorGrime.iron(Color(0.6, 0.55, 0.5)), PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.06, 0.16), Vector2(0.11, 0.28), Vector2(0.22, 0.36)]), top * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 16)
		part.lathe(FloorGrime.iron(Color(0.3, 0.28, 0.26)), PackedVector2Array([Vector2(0.21, 0.36), Vector2(0.1, 0.27), Vector2(0.0, 0.2)]), top * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 16)
	# Ratchet straps, and the cables, which are a worry.
	for z: float in [-20.7, -19.35, -15.4, -14.05]:
		_part(Vector3(STACK_X, 0.0, z)).box(worn, Vector3(0.012, 2.5, 0.05), _at(STACK_X - 0.02, 1.25, z + 0.5), false, Color(0.55, 0.4, 0.08))
	for k in 7:
		var z := -20.2 + k * 1.05
		var from := Vector3(STACK_X + 0.05, FLOOR_Y + 0.05 + 0.02 * k, z)
		_part(from).rod(GrimeMaterials.rubber(), 0.014, from, Vector3(STACK_X - 0.45 - 0.08 * (k % 3), FLOOR_Y + 0.016, z + 0.4))
		_part(from).rod(GrimeMaterials.rubber(), 0.014, Vector3(STACK_X - 0.45 - 0.08 * (k % 3), FLOOR_Y + 0.016, z + 0.4), Vector3(26.3, FLOOR_Y + 0.016, DECKS_Z + 0.1 * (k - 3)))
	# The crown on the wall between them, in bent tube.
	_neon = GrimeMaterials.glow(RED, 3.1).duplicate() as StandardMaterial3D
	var tube := MeshBatch.new()
	var wall := _at(ROOM.end.x - 0.05, 2.25, DECKS_Z, -PI / 2.0)
	var points: Array[Vector2] = [Vector2(-0.55, -0.3), Vector2(-0.72, 0.42), Vector2(-0.3, 0.02), Vector2(0.0, 0.58), Vector2(0.3, 0.02), Vector2(0.72, 0.42), Vector2(0.55, -0.3), Vector2(-0.55, -0.3)]
	for k in points.size() - 1:
		tube.rod(_neon, 0.022, wall * Vector3(points[k].x, points[k].y, 0.0), wall * Vector3(points[k + 1].x, points[k + 1].y, 0.0))
	tube.rod(_neon, 0.022, wall * Vector3(-0.9, -0.52, 0.0), wall * Vector3(0.9, -0.52, 0.0))
	for s: float in [-1.0, 1.0]:
		tube.rod(_neon, 0.022, wall * Vector3(s * 0.7, -0.74, 0.0), wall * Vector3(s * 0.7, -0.3, 0.0))
		tube.rod(_neon, 0.022, wall * Vector3(s * 0.82, -0.66, 0.0), wall * Vector3(s * 0.82, -0.38, 0.0))
	tube.build(self, "NeonCrown", false)


## The decks, on the gym's old vaulting box.
func _build_decks() -> void:
	var part := _part(Vector3(26.0, 0.0, DECKS_Z))
	var worn := GymFinish.worn()
	var at := _at(25.95, 0.0, DECKS_Z, -PI / 2.0)
	for k in 4:
		var wide := 1.95 - k * 0.09
		part.bevel_box(worn, Vector3(wide, 0.2, 0.74 - k * 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.11 + k * 0.21, 0.0)), 0.012, false, WOOD.lightened(0.08 * (k % 2)))
	part.bevel_box(worn, Vector3(1.66, 0.09, 0.58), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.89, 0.0)), 0.035, false, Color(0.33, 0.17, 0.1))
	part.add_solid(Vector3(1.95, 0.95, 0.74), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.0)))
	var black := MegablockKit.flat(Color(0.05, 0.05, 0.055), 0.4, 0.3)
	for s: float in [-1.0, 1.0]:
		var deck := at * Transform3D(Basis.IDENTITY, Vector3(s * 0.5, 0.97, 0.0))
		part.bevel_box(worn, Vector3(0.46, 0.08, 0.38), deck, 0.012, false, Color(0.3, 0.3, 0.31))
		part.cylinder(black, 0.155, 0.018, deck * Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.05, 0.0)), true, false, 24)
		part.cylinder(MegablockKit.glow(BrutalistKit.KRONOS_AMBER, 0.9), 0.045, 0.004, deck * Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.061, 0.0)), true)
		part.rod(FurnitureKit.bright_metal(), 0.006, deck * Vector3(0.17, 0.09, -0.13), deck * Vector3(0.05, 0.07, 0.06))
	var mixer := at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.98, 0.0))
	part.bevel_box(black, Vector3(0.34, 0.1, 0.38), mixer, 0.012, false)
	for k in 12:
		part.cylinder(FurnitureKit.bright_metal(), 0.012, 0.025, mixer * Transform3D(Basis.IDENTITY, Vector3(-0.12 + (k % 4) * 0.08, 0.06, 0.02 - (k / 4) * 0.06)), true, false, 8)
	for k in 6:
		part.box(MegablockKit.glow(Color(0.3, 1.0, 0.3) if k < 4 else RED, 1.3), Vector3(0.016, 0.004, 0.02), mixer * Transform3D(Basis.IDENTITY, Vector3(-0.1 + k * 0.03, 0.052, 0.12)), false)
	MegablockKit.wall_decal(self, "kings_loud", Vector3(25.95 - 0.375, FLOOR_Y + 0.42, DECKS_Z), Vector2(1.1, 0.42), -90.0)


func _build_sofas() -> void:
	var rug := FurnitureKit.rug(self, Vector3(21.9, FLOOR_Y + 0.01, -18.6), Vector2(4.4, 3.4), 4.0, Color(0.24, 0.07, 0.06), Color(0.5, 0.38, 0.2))
	rug.name = "Rug"
	_sofa(_at(21.9, 0.0, -20.7), 2.3, SOFA)
	_sofa(_at(19.6, 0.0, -18.7, PI / 2.0), 2.0, Color(0.3, 0.29, 0.2))
	# A crate for a table, and what's on it.
	var part := _part(Vector3(21.9, 0.0, -18.8))
	var table := _at(21.9, 0.0, -18.9, 0.08)
	for k in 5:
		part.bevel_box(GymFinish.worn(), Vector3(1.4, 0.035, 0.15), table * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, (k - 2) * 0.165)), 0.006, false, WOOD.lightened(_rng.randf() * 0.15))
	for x: float in [-0.6, 0.0, 0.6]:
		part.box(GymFinish.worn(), Vector3(0.1, 0.4, 0.78), table * Transform3D(Basis.IDENTITY, Vector3(x, 0.2, 0.0)), false, WOOD.darkened(0.2))
	part.add_solid(Vector3(1.42, 0.44, 0.84), table * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.22, 0.0)))
	for k in 11:
		var spot := table * Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(_rng.randf_range(-0.6, 0.6), 0.44, _rng.randf_range(-0.32, 0.32)))
		_bottle(part, spot, k)
	KingsDistillery.pin_rack(part, table * Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.3, 0.45, 0.05)), 5)


func _sofa(at: Transform3D, wide: float, color: Color) -> void:
	var part := _part(at.origin)
	var worn := GymFinish.worn()
	part.bevel_box(worn, Vector3(wide, 0.24, 0.84), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, 0.0)), 0.03, false, color.darkened(0.3))
	var seats := 3 if wide > 2.1 else 2
	var each := (wide - 0.4) / seats
	for k in seats:
		var x := (k - (seats - 1) / 2.0) * each
		part.bevel_box(worn, Vector3(each - 0.015, 0.17, 0.66), at * Transform3D(Basis(Vector3.BACK, 0.02 * (k - 1)), Vector3(x, 0.37, 0.07)), 0.055, false, color)
		part.bevel_box(worn, Vector3(each - 0.02, 0.46, 0.17), at * Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(x, 0.64, -0.27)), 0.06, false, color.lightened(0.04))
	part.bevel_box(worn, Vector3(wide, 0.62, 0.12), at * Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(0.0, 0.5, -0.39)), 0.04, false, color.darkened(0.15))
	for s: float in [-1.0, 1.0]:
		part.bevel_box(worn, Vector3(0.2, 0.52, 0.84), at * Transform3D(Basis.IDENTITY, Vector3(s * (wide / 2.0 - 0.1), 0.34, 0.0)), 0.06, false, color)
	# Stuffing, where somebody's been bored with a knife.
	part.bevel_box(worn, Vector3(0.16, 0.03, 0.07), at * Transform3D(Basis(Vector3.UP, 0.4), Vector3(wide * 0.18, 0.455, 0.12)), 0.012, false, Color(0.7, 0.62, 0.42))
	part.add_solid(Vector3(wide, 0.44, 0.84), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.22, 0.0)))
	part.add_solid(Vector3(wide, 0.86, 0.2), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.43, -0.36)))


static func _bottle(batch: MeshBatch, at: Transform3D, k: int) -> void:
	if k % 3 == 2:
		batch.cylinder(FloorGrime.iron(Color(0.7, 0.4, 0.3)), 0.033, 0.11, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.055, 0.0)), true, false, 10)
		return
	var glass := MegablockKit.flat([Color(0.1, 0.055, 0.02), Color(0.05, 0.09, 0.05), Color(0.16, 0.15, 0.13)][k / 3 % 3], 0.12, 0.1)
	batch.lathe(glass, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.036, 0.0), Vector2(0.036, 0.15), Vector2(0.013, 0.2), Vector2(0.014, 0.26), Vector2(0.0, 0.26)]), at, 10)


## A bank of lockers on its back with a board along it.
func _build_bar() -> void:
	var part := _part(Vector3(21.0, 0.0, -13.6))
	var worn := GymFinish.worn()
	var at := _at(20.6, 0.0, -13.7)
	for k in 6:
		var box := at * Transform3D(Basis.IDENTITY, Vector3((k - 2.5) * 0.52, 0.5, 0.0))
		part.bevel_box(worn, Vector3(0.51, 0.92, 0.5), box, 0.01, false, LOCKER.lightened(0.1 * (k % 2)).darkened(0.1 * (k % 3)))
		for y in 4:
			part.box(FurnitureKit.black_iron(), Vector3(0.24, 0.012, 0.006), box * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.3 - y * 0.045, -0.252)), false)
	part.bevel_box(worn, Vector3(3.4, 0.07, 0.66), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0)), 0.015, false, WOOD.lightened(0.06))
	part.add_solid(Vector3(3.3, 1.04, 0.6), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.0)))
	for k in 12:
		_bottle(part, at * Transform3D(Basis.IDENTITY, Vector3(-1.5 + k * 0.26 + 0.05 * sin(k * 3.0), 1.035, 0.12 * cos(k * 2.0))), k)
	_keg(part, _at(22.7, 0.0, -13.6))
	part.box(MegablockKit.glow(BrutalistKit.KRONOS_AMBER, 1.6), Vector3(3.2, 0.03, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.93, -0.31)), false)
	for k in 3:
		GrimeKit.model(self, "metal_stool_02", Vector3(19.5 + k * 1.05, FLOOR_Y, -14.55 - 0.12 * (k % 2)), k * 40.0, 1.0, true)


func _dress() -> void:
	# (Clear of the coats on the walls.)
	var off := 0.014
	_sign("kings_no_slow", Vector3(ROOM.end.x - off, 2.68, -21.9), 1.9, -90.0)
	_sign("kings_towel", Vector3(ROOM.position.x + off, 1.6, -13.3), 1.0, 90.0)
	_sign("kings_showers", Vector3(ROOM.position.x + off, 2.5, -11.6), 1.5, 90.0)
	_sign("kings_scrawl_1", Vector3(20.2, 1.75, ROOM.position.y + off), 4.4, 0.0)
	_sign("kings_crown", Vector3(27.2, 2.2, ROOM.position.y + off), 1.3, 0.0)
	_sign("kings_count", Vector3(20.0, 2.75, ROOM.end.y - off), 1.6, 180.0)
	for spot: Array in [["leak", 28.4, 2.3, -22.8, -90.0], ["rust_streak", 16.4, 2.4, -15.0, 90.0]]:
		MegablockKit.wall_decal(self, spot[0], Vector3(float(spot[1]) - signf(float(spot[1]) - 20.0) * off, FLOOR_Y + float(spot[2]), spot[3]), Vector2(1.3, 1.7), spot[4])
	MegablockKit.litter(self, Vector3(21.5, FLOOR_Y + 0.02, -18.5), 3.4, 46, 2215)
	MegablockKit.litter(self, Vector3(24.8, FLOOR_Y + 0.02, -14.5), 2.6, 26, 2216)
	MegablockKit.decal(self, "dirt", Vector3(24.2, FLOOR_Y + 0.012, -17.4), Vector3(3.6, 0.0, 3.4), 30.0)
	MegablockKit.decal(self, "oil", Vector3(22.8, FLOOR_Y + 0.012, -14.9), Vector3(1.3, 0.0, 1.1), 70.0)
	GrimeKit.model(self, "old_military_crate", Vector3(26.9, FLOOR_Y, -22.7), 8.0)
	GrimeKit.model(self, "plastic_crate_03", Vector3(18.6, FLOOR_Y, -13.4), 20.0)
	GrimeKit.model(self, "Television_01", Vector3(26.9, FLOOR_Y + 0.3, -22.7), -50.0, 0.9, false)
	# Pipes and cables under the ceiling.
	var roof := _part(Vector3(20.0, 0.0, -16.0))
	for x: float in [18.9, 19.15]:
		roof.rod(MegablockKit.rusted_metal(), 0.055, Vector3(x, FLOOR_Y + HEIGHT - 0.16, ROOM.position.y), Vector3(x, FLOOR_Y + HEIGHT - 0.16, ROOM.end.y))
	FloorGrime.sling(roof, Vector3(16.6, FLOOR_Y + HEIGHT - 0.06, DECKS_Z), Vector3(28.2, FLOOR_Y + HEIGHT - 0.06, DECKS_Z + 0.6), 0.09, 4)
	FloorGrime.sling(_part(Vector3(24.0, 0.0, -21.0)), Vector3(23.0, FLOOR_Y + HEIGHT - 0.06, ROOM.position.y + 0.1), Vector3(24.4, FLOOR_Y + HEIGHT - 0.06, ROOM.end.y - 0.1), 0.07, 3)
	_hook("atmo_dust", Vector3(22.4, FLOOR_Y + 1.7, -17.0), {"extents": Vector3(5.5, 1.5, 6.5), "strength": 1.6})


func _sign(kind: String, at: Vector3, width: float, yaw_deg: float) -> void:
	MegablockKit.wall_decal(self, kind, at + Vector3.UP * FLOOR_Y, RoomGrid.painted_size(kind, width), yaw_deg)


func _hook(group: String, at: Vector3, metas := {}) -> void:
	KingsGym.hook(self, group, at, metas)


func _build_lights() -> void:
	_beat_light(Vector3(26.2, 2.7, -20.2), RED, 3.4, 7.5, 0.35)
	_beat_light(Vector3(26.2, 2.7, -14.6), Color(1.0, 0.5, 0.12), 3.2, 7.5, 0.35)
	_beat_light(Vector3(27.5, 2.3, DECKS_Z), RED, 2.0, 4.0, 0.5)
	_lamp(Vector3(21.4, HEIGHT - 0.12, -18.9), Color(1.0, 0.72, 0.42), 3.2, 8.5, PracticalLight.Kind.STEADY)
	_lamp(Vector3(18.0, HEIGHT - 0.12, -21.9), Color(0.75, 0.95, 0.85), 2.0, 6.5, PracticalLight.Kind.FLUORESCENT)
	_lamp(Vector3(19.8, HEIGHT - 0.12, -11.4), Color(0.7, 0.95, 0.85), 2.4, 7.0, PracticalLight.Kind.FLUORESCENT)
	var stove := OmniLight3D.new()
	stove.light_color = Color(1.0, 0.34, 0.1)
	stove.light_energy = 2.4
	stove.omni_range = 4.2
	stove.position = Vector3(26.9, FLOOR_Y + 1.1, -11.9)
	add_child(PracticalLight.make(stove, PracticalLight.Kind.FIRE))


func _lamp(at: Vector3, color: Color, energy: float, reach: float, kind: PracticalLight.Kind) -> void:
	var batch := MeshBatch.new()
	batch.box(FurnitureKit.black_iron(), Vector3(1.1, 0.07, 0.2), _at(at.x, at.y + 0.04, at.z), false)
	batch.box(MegablockKit.glow(color, 2.2), Vector3(1.0, 0.04, 0.07), _at(at.x, at.y - 0.01, at.z), false)
	batch.build(self, "Tube", false)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = Vector3(at.x, FLOOR_Y + at.y - 0.3, at.z)
	add_child(PracticalLight.make(light, kind))


## A can on the ceiling that goes with the beat: `rest` of it stays on between.
func _beat_light(at: Vector3, color: Color, energy: float, reach: float, rest: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at + Vector3.UP * FLOOR_Y
	add_child(light)
	_beat_lights.append([light, energy, rest])


# --- People -----------------------------------------------------------------------------

func _add_people() -> void:
	subs = gym.person({
		"id": "kings_subs", "name": "Subs", "role": "Kings Rep", "dialogue": "kings_subs", "idle": "Idle_Look_Around",
		"face": {"seed": 5711, "age": 0.35},
		"look": KingsLook.gym(8, {"height": 1.04, "build": 1.2, "gear": [["headband", BrutalistKit.KRONOS_AMBER]]}, false),
		"voice": {"pitch": 98.0, "vowels": "aoe", "rasp": 0.5, "rate": 1.0},
	}, _spot(26.75, DECKS_Z), _spot(22.0, DECKS_Z), self)
	people.append(subs)
	var dancer := _king("kings_sweat_dancer", 5721, _spot(23.6, -16.5), _spot(26.0, -17.2), "Idle_Tough")
	_king("kings_sweat_listener", 5722, _spot(24.3, -19.4), _spot(26.5, -18.0), "Idle_Arms_Crossed")
	_boxer = _king("kings_sweat_boxer", 5723, _spot(24.6, -15.0), _spot(23.2, -15.6), "Idle_Tough")
	Spar.ready(_boxer.model)
	_king("kings_sweat_bar", 5724, _spot(20.3, -12.95), _spot(20.3, -16.0), "Idle_Hands_On_Hips")
	var leaning := _king("kings_sweat_wall", 5725, _spot(19.4, -23.4), _spot(19.4, -20.0), "Idle_Smoke")
	leaning.perch(leaning.global_position, leaning.global_position + Vector3.BACK, "lean_foot", true)
	for seat: Array in [["kings_sweat_sofa_a", 5726, Vector3(21.3, 0.0, -20.65), Vector3.BACK, "sit"], ["kings_sweat_sofa_b", 5727, Vector3(19.65, 0.0, -18.3), Vector3.RIGHT, "sit_forward"]]:
		var middle: Vector3 = seat[2]
		var ahead: Vector3 = seat[3]
		var feet := middle + ahead * TailorHand.SEAT_BACK
		var sitter := _king(seat[0], seat[1], _spot(feet.x, feet.z), _spot(feet.x + ahead.x, feet.z + ahead.z), "Idle")
		sitter.perch(sitter.global_position, sitter.global_position + ahead, seat[4], true)
	var bench := Vector3(26.0, 0.0, SAUNA.end.y - 0.95)
	_loaf = _king("kings_sweat_loaf", 5728, _spot(bench.x, bench.z - TailorHand.SEAT_BACK), _spot(bench.x, bench.z - 3.0), "Idle", {"build": 1.4, "height": 1.02})
	_loaf.perch(_loaf.global_position, _loaf.global_position + Vector3.FORWARD, "sit_forward", true)
	for i in people.size():
		var npc := people[i]
		if npc == _loaf:
			continue
		var keen := 1.7 if npc == dancer else 1.3 if npc == subs else 0.8 + 0.08 * i
		BeatNod.give(npc.model, sound, 0.34 * keen, 0.1 * keen, 0.04 * (i % 3))


func _spot(x: float, z: float) -> Vector3:
	return Vector3(x, FLOOR_Y, z)


func _king(id: String, face_seed: int, at: Vector3, toward: Vector3, idle: String, more := {}) -> Npc:
	var look := {"height": _rng.randf_range(1.02, 1.1), "build": _rng.randf_range(1.12, 1.3)}
	look.merge(more, true)
	var npc := gym.person({
		"id": id, "name": "King", "role": "Kronos King", "dialogue": "", "idle": idle,
		"face": {"seed": face_seed, "age": _rng.randf_range(0.25, 0.6)},
		"look": KingsLook.gym(face_seed, look, id.ends_with("boxer")),
		"voice": {"pitch": _rng.randf_range(80.0, 115.0), "vowels": "aoe", "rasp": 0.5, "rate": 1.1},
	}, at, toward, self)
	people.append(npc)
	return npc


## "Put the other one on" (SweatboxLines).
func dialogue_action(action: String, _player: Node) -> String:
	if action == "sweatbox_next":
		sound.next()
	return ""


func _process(delta: float) -> void:
	var beat := sound.pulse()
	for entry: Array in _beat_lights:
		(entry[0] as OmniLight3D).light_energy = float(entry[1]) * lerpf(entry[2], 1.0, beat)
	_neon.emission_energy_multiplier = lerpf(1.4, 3.4, beat)
	_cones.position.x = -0.022 * beat
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := gym.to_local(camera.global_position)
	var near := at.x > ROOM.position.x - 0.5 or at.distance_to(sound.door) < SEEN_FROM
	if people[0].visible != near:
		for npc in people:
			npc.visible = near
	if sound.inside() < 0.5:
		return
	# Shadow boxing, on the beat.
	var bar := floori(sound.nods())
	if bar != _punched:
		_punched = bar
		if bar % 4 != 3:
			_boxer.model.play_action(["punch_jab", "punch_cross", "punch_hook", "punch_body"][bar % 4 if bar % 8 < 4 else (bar + 1) % 4], Fists.PLAYBACK)
	_shout(delta)


## They talk, in a manner of speaking.
func _shout(delta: float) -> void:
	if _answer != "":
		_answer_in -= delta
		if _answer_in <= 0.0:
			(_loaf if _answer.begins_with("I can see") else people[_rng.randi_range(4, 7)]).say(_answer, 1.8)
			_answer = ""
		return
	_shout_in -= delta
	if _shout_in > 0.0 or subs.in_conversation:
		return
	_shout_in = _rng.randf_range(SHOUT_EVERY.x, SHOUT_EVERY.y)
	var lines: Array = SweatboxLines.SHOUTS[_rng.randi() % SweatboxLines.SHOUTS.size()]
	people[_rng.randi_range(1, 3)].say(lines[0], 1.8)
	_answer = lines[1]
	_answer_in = 1.7

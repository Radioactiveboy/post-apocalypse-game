class_name DagMart
extends Node3D
## The Dag-Mart: Dagbore's convenience store, at the end of the south
## concourse. The one brightly lit shop on the floor, and the only one near the
## gate that never shuts, curfew or not: bento, tins, water, cells and
## bandages at any hour, at poor prices (Traders, "dagmart"). Built like the
## other single units (the node on the front line, centred, concourse toward
## -Z, the unit running back to +Z).
##
## Minato is on the till, on his ninth shift in a row. There's no robbing the
## place as such: ask him for the till and he hands it over, and it comes off
## his wages. The delivery comes as curfew lifts, and fills up what's sold.
##
## Through curfew the windows are shuttered (the door isn't), and two of the
## Dagbore Militia walk round the place (MilitiaPatrol). The staff door's on
## the service corridor (DagMartBackDoor): behind it a ladder (DagMartLadder)
## goes up to where the people who look after the shop live (DagMartFlat).
##
## The packets, posters and signs are DagMartKit's, the sliding doors are
## DagMartDoors, the filth is DagMartGrime's, and what he says is in
## DagMartLines.
##
## DialogueState flags: "met_dagmart", "dagmart_night" (it's curfew, for his
## greeting), "heard_dagmart_shifts", "dagmart_fed" (you brought him real
## food), "dagmart_till" (you took it), "met_dagmart_docked" (he's told you
## what it cost him), "dagmart_squared" (you gave it back),
## "dagmart_snuck" (you got in the back without being asked).

const GROUP := "dag_mart"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 0
const SLOT := 0
const TRADER := "dagmart"
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
## Inner faces of the two side walls, and under the ceiling tiles.
const LEFT := -WIDTH / 2.0 + SIDE_WALL
const RIGHT := WIDTH / 2.0
const HEIGHT := 3.3

## The corner by the staff door is walled off from the shop: from here (X and
## Z) to the back wall and the right.
const HALL := Vector2(2.0, 6.45)
const HALL_WALL := 0.1
const BACK_DOOR_X := 3.05
const BACK_DOOR_SIZE := Vector2(1.34, 2.35)
const LADDER := Vector3(2.62, 0.0, 6.55)

const DOOR := Vector2(0.1, 2.0)
const WINDOWS: Array[Vector2] = [Vector2(-3.65, 0.0), Vector2(2.1, 3.65)]
const SILL := 0.35
const HEAD := 2.8

## The chiller down the left wall, the two islands, and the drinks along the back.
const CHILLER_Z := Vector2(1.5, 6.5)
const CHILLER_DEPTH := 0.85
const ISLANDS: Array[float] = [-1.3, 0.62]
const ISLAND_Z := Vector2(2.5, 6.0)
const ISLAND_HALF := 0.36
const ISLAND_HEIGHT := 1.32
const FRIDGE_Z := 7.72
const FRIDGE_RIGHT := 1.9
const FRIDGE_DOORS := 7
## The counter runs back from near the door, with him on the +X side of it.
const COUNTER_X := 2.4
const COUNTER_DEPTH := 0.6
const COUNTER_Z := Vector2(1.6, 6.3)
const COUNTER_HEIGHT := 0.96
## Where he stands, between the hot case and the till.
const CLERK_Z := 3.3
const TILL_Z := 3.95

const FACING_STREET := PI
const FACING_RIGHT := PI / 2.0
const FACING_LEFT := -PI / 2.0

const DAYLIGHT := Color(0.9, 0.96, 0.84)
const DEAD_PANELS: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 1), Vector2i(3, 2), Vector2i(0, 0)]
## The fridge that's gone, counting from the staff door.
const DEAD_FRIDGE := 4
const FED_KARMA := 4
const TILL_KARMA := -5
const SQUARE_KARMA := 5
## What's lit in the shop itself, and off while you're out the back.
const SHOP_LIGHTS: Array[String] = ["FrontLight", "TillLight", "AisleLight", "StaffLight", "ColdLight"]

@export var frontage_height := Megablock.CEILING

var doors: DagMartDoors
var back_door: DagMartBackDoor
var flat: DagMartFlat
var shutters: Array[RollerShutter] = []
var patrol: MilitiaPatrol

var _player: Node3D
var _out_back := false
var _concrete: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if `px` along a side is on its front, or within `margin` of it.
static func covers(side: int, px: float, margin := 0.6) -> bool:
	return side == SIDE and absf(px - center_x()) < WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> DagMart:
	return tree.get_first_node_in_group(GROUP) as DagMart if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.seed = 2424
	_concrete = MegablockKit.old_concrete()
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Canopy", _build_canopy], ["Shell", _build_shell], ["Hall", _build_hall], ["Ceiling", _build_ceiling], ["Chiller", _build_chiller], ["Island0", _build_island.bind(0)], ["Island1", _build_island.bind(1)], ["Fridges", _build_fridges], ["Counter", _build_counter], ["BackShelf", _build_back_shelf], ["Magazines", _build_magazines], ["Posters", _build_posters], ["Spilt", _build_spilt], ["Smears", DagMartGrime.smear_glass]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0], not part[0] in ["Posters", "Smears"])
	_build_doors()
	_place_props()
	_build_lights()
	_build_sounds()
	_build_notices()
	_place_keeper()
	_build_shutters()
	_build_out_back()
	_bind_clock.call_deferred()
	_add_patrol.call_deferred()


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	var there := DagMartFlat.in_view(to_local(_player.global_position))
	if there != _out_back:
		_show_out_back(there)


# --- Out the back -------------------------------------------------------------------

## Only one of the shop and the rooms out the back is ever in sight, so only
## one's lit: neither shines through the other's floor.
func _show_out_back(there: bool) -> void:
	_out_back = there
	flat.visible = there
	(get_node("HallLight") as OmniLight3D).visible = there
	for lamp in SHOP_LIGHTS:
		(get_node(lamp) as OmniLight3D).visible = not there


func _build_out_back() -> void:
	back_door = DagMartBackDoor.new()
	back_door.name = "BackDoor"
	back_door.position = Vector3(BACK_DOOR_X, 0.0, DEPTH + BACK_WALL / 2.0)
	back_door.rotation.y = PI
	add_child(back_door)
	back_door.opened.connect(_on_back_door_opened)
	flat = DagMartFlat.new()
	flat.name = "Flat"
	flat.position.y = DagMartFlat.FLOOR
	add_child(flat)
	_lamp("HallLight", Vector3(3.3, 2.5, 7.5), Color(1.0, 0.74, 0.42), 1.1, 3.2)
	var up := DagMartLadder.new()
	up.name = "LadderUp"
	up.label = "Climb up"
	up.position = LADDER + Vector3(0.0, 0.0, 0.3)
	add_child(up)
	up.exit = to_global(Vector3(0.0, DagMartFlat.FLOOR, 0.0) + DagMartFlat.LANDING)
	var down := DagMartLadder.new()
	down.name = "LadderDown"
	down.label = "Climb down"
	down.position = Vector3(LADDER.x, DagMartFlat.FLOOR, LADDER.z)
	add_child(down)
	down.exit = to_global(LADDER + Vector3(0.25, 0.05, 1.15))
	_show_out_back(false)


## You're only welcome if you've been asked.
func _on_back_door_opened() -> void:
	if DialogueState.has_flag("dagmart_fed"):
		return
	DialogueState.set_flag("dagmart_snuck")
	if patrol:
		patrol.notice(back_door.global_position)


func _add_patrol() -> void:
	var level := get_parent()
	while level and not level is Megablock:
		level = level.get_parent()
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if level == null or player == null:
		return
	patrol = MilitiaPatrol.new()
	patrol.name = "MilitiaPatrol"
	add_child(patrol)
	patrol.bind(self, level as Node3D, player)


# --- Curfew ---------------------------------------------------------------------------

## Down over the glass at curfew. The door stays open: that's the rule.
func _build_shutters() -> void:
	for i in WINDOWS.size():
		var window := WINDOWS[i]
		var shutter := RollerShutter.new()
		shutter.name = "WindowShutter%d" % i
		shutter.scripted = true
		shutter.start_open = true
		shutter.width = window.y - window.x
		shutter.height = HEAD - SILL + 0.02
		shutter.locked_message = "Down till morning. There's a sticker: WE ARE OPEN. USE THE DOOR."
		shutter.position = Vector3((window.x + window.y) / 2.0, SILL - 0.04, -0.06)
		shutter.rotation.y = PI
		add_child(shutter)
		shutters.append(shutter)


# --- Trade ------------------------------------------------------------------------

## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	var karma: Karma = player.get("karma")
	match action:
		"dagmart_fed":
			DialogueState.set_flag("dagmart_fed")
			karma.record("Fed the clerk at the Dag-Mart", FED_KARMA)
			Apartments.state_of(DagMartBackDoor.UNIT)["unlocked"] = true
		"dagmart_till":
			DialogueState.set_flag("dagmart_till")
			karma.record("Took the Dag-Mart's till, and Minato's wages", TILL_KARMA)
			if patrol:
				patrol.notice(to_global(Vector3(COUNTER_X, 0.0, TILL_Z)), false)  # (It rings.)
		"dagmart_square":
			DialogueState.set_flag("dagmart_squared")
			karma.record("Paid Minato back", SQUARE_KARMA)
	return ""


func _bind_clock() -> void:
	var clock := HiveClock.find(get_tree())
	if clock == null:
		return
	clock.curfew_changed.connect(_on_curfew_changed)
	_note_night(clock.curfew, false)


func _on_curfew_changed(curfew: bool) -> void:
	_note_night(curfew)
	if not curfew:
		restock()


func _note_night(night: bool, animate := true) -> void:
	for shutter in shutters:
		shutter.set_open(not night, animate)
	(get_node("WindowLight") as OmniLight3D).visible = not night
	if night:
		DialogueState.set_flag("dagmart_night")
	else:
		DialogueState.clear_flag("dagmart_night")


## The morning's delivery.
static func restock() -> void:
	var stock := Traders.stock(TRADER)
	var usual: Dictionary = Traders.DEFS[TRADER]["stock"]
	for id: String in usual:
		if int(usual[id]) >= 0:
			stock[id] = maxi(int(stock.get(id, 0)), int(usual[id]))


# --- Front --------------------------------------------------------------------------

static func _at(x: float, y: float, z: float, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn), Vector3(x, y, z))


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), _at((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0))


func _build_frontage(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	_wall(batch, -half, WINDOWS[0].x, 0.0, HEAD)
	_wall(batch, WINDOWS[1].y, half, 0.0, HEAD)
	_wall(batch, -half, half, HEAD, frontage_height)
	var frame := FurnitureKit.bright_metal()
	var z := FRONT_WALL / 2.0
	for window in WINDOWS:
		var mid := (window.x + window.y) / 2.0
		var wide := window.y - window.x
		batch.box(DagMartKit.enamel(), Vector3(wide, SILL, FRONT_WALL), _at(mid, SILL / 2.0, z))
		for band: Array in [[DagMartKit.AMBER, 0.26, 0.09], [DagMartKit.OX, 0.19, 0.05], [DagMartKit.IRON, 0.15, 0.03]]:
			batch.box(DagMartKit.enamel(band[0]), Vector3(wide, band[2], 0.01), _at(mid, band[1], -0.004), false)
		batch.box(FurnitureKit.glass(), Vector3(wide, HEAD - SILL, 0.02), _at(mid, (HEAD + SILL) / 2.0, z), false)
		batch.add_solid(Vector3(wide, HEAD - SILL, 0.12), _at(mid, (HEAD + SILL) / 2.0, z))
		var panes := roundi(wide / 1.2)
		for i in panes + 1:
			batch.box(frame, Vector3(0.06, HEAD - SILL, 0.1), _at(lerpf(window.x, window.y, float(i) / panes), (HEAD + SILL) / 2.0, z), false)
		for y: float in [SILL + 0.03, HEAD - 0.03]:
			batch.box(frame, Vector3(wide, 0.06, 0.12), _at(mid, y, z), false)
	for x: float in [DOOR.x - 0.05, DOOR.y + 0.05]:
		batch.box(frame, Vector3(0.1, HEAD, 0.3), _at(x, HEAD / 2.0, 0.13))
	batch.box(frame, Vector3(DOOR.y - DOOR.x, HEAD - 2.45, 0.2), _at((DOOR.x + DOOR.y) / 2.0, (HEAD + 2.45) / 2.0, z), false)
	# A crack in the corner of the big window, taped, and taped again.
	var tape := MegablockKit.flat(Color(0.55, 0.5, 0.36), 0.6)
	for strip: Array in [[-3.2, 0.78, 0.8, 0.7], [-3.25, 0.95, 0.55, -0.35], [-2.98, 0.62, 0.42, 1.35]]:
		batch.box(tape, Vector3(strip[2], 0.05, 0.003), Transform3D(Basis(Vector3.BACK, strip[3]), Vector3(strip[0], strip[1], z - 0.014)), false)


## The lit fascia on its canopy, the blade that sticks out, the big lunch, and
## Dagbore's badge, so nobody's in any doubt.
func _build_canopy(batch: MeshBatch) -> void:
	batch.bevel_box(DagMartKit.enamel(DagMartKit.IRON), Vector3(WIDTH - 0.06, 1.36, 0.62), _at(0.0, 3.62, -0.3), 0.03, false)
	DagMartKit.sign_quad(batch, "fascia", 7.7, _at(0.0, 3.62, -0.616, FACING_STREET), 1.0)
	# Light in its underside, over the step.
	batch.box(MegablockKit.glow(DAYLIGHT, 1.6), Vector3(7.2, 0.02, 0.3), _at(0.0, 2.935, -0.32), false)
	var iron := FurnitureKit.black_iron()
	# The blade, seen from along the concourse both ways.
	var blade := Vector3(3.55, 6.15, -0.85)
	batch.bevel_box(DagMartKit.enamel(DagMartKit.IRON), Vector3(0.18, 2.86, 0.8), _at(blade.x, blade.y, blade.z), 0.02, false)
	for side: float in [-1.0, 1.0]:
		DagMartKit.sign_quad(batch, "blade", 0.73, _at(blade.x + side * 0.097, blade.y, blade.z, side * PI / 2.0), 0.95)
	for y: float in [5.1, 7.2]:
		batch.rod(iron, 0.035, Vector3(blade.x, y, 0.0), Vector3(blade.x, y, -0.46))
	# The billboard, on a frame, under two lamps.
	var board := Vector3(-1.75, 6.2, -0.05)
	DagMartKit.sign_box(batch, "billboard", 3.6, 0.12, _at(board.x, board.y, board.z, FACING_STREET), 0.42, 0.06)
	for x: float in [-1.1, 1.1]:
		batch.rod(iron, 0.022, Vector3(board.x + x, 7.75, 0.0), Vector3(board.x + x, 7.85, -0.75))
		batch.box(MegablockKit.glow(DAYLIGHT, 1.8), Vector3(0.6, 0.04, 0.1), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(board.x + x, 7.82, -0.77)), false)
	# The bull.
	var badge := Transform3D(Basis(Vector3.UP, FACING_STREET).scaled(Vector3.ONE * 0.5), Vector3(1.75, 6.1, -0.12))
	DagboreEmblem.add_cog(batch, badge)
	DagboreEmblem.add_bull(batch, badge)
	# Flex from everything to a box that hums.
	batch.box(FurnitureKit.steel(), Vector3(0.6, 0.8, 0.26), _at(1.75, 8.5, -0.13), false)
	for run: Array in [[Vector3(1.6, 8.1, -0.06), Vector3(1.2, 4.3, -0.06)], [Vector3(1.9, 8.1, -0.06), Vector3(3.5, 7.4, -0.06)], [Vector3(1.5, 8.4, -0.06), Vector3(-0.6, 7.8, -0.06)]]:
		batch.rod(MegablockKit.flat(Color(0.04, 0.04, 0.04), 0.7), 0.02, run[0], run[1])


func _build_shell(batch: MeshBatch) -> void:
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	var run := DEPTH - FRONT_WALL
	var mid_x := (LEFT + RIGHT) / 2.0
	var across := RIGHT - LEFT
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, run), _at(LEFT - SIDE_WALL / 2.0, frontage_height / 2.0, mid_z))
	# The back wall, round the staff door.
	var gap := Vector2(BACK_DOOR_X - BACK_DOOR_SIZE.x / 2.0, BACK_DOOR_X + BACK_DOOR_SIZE.x / 2.0)
	for part: Array in [[-WIDTH / 2.0, gap.x, 0.0], [gap.y, WIDTH / 2.0, 0.0], [gap.x, gap.y, BACK_DOOR_SIZE.y]]:
		var high: float = frontage_height - float(part[2])
		batch.box(_concrete, Vector3(float(part[1]) - float(part[0]), high, BACK_WALL), _at((float(part[0]) + float(part[1])) / 2.0, float(part[2]) + high / 2.0, DEPTH + BACK_WALL / 2.0))
	# Wipe-clean walls, with the three bands running round.
	var white := DagMartKit.enamel()
	for wall: Array in [[_at(LEFT + 0.012, 0.0, mid_z, FACING_RIGHT), run], [_at(RIGHT - 0.012, 0.0, (FRONT_WALL + HALL.y) / 2.0, FACING_LEFT), HALL.y - FRONT_WALL], [_at((LEFT + HALL.x) / 2.0, 0.0, DEPTH - 0.012, FACING_STREET), HALL.x - LEFT],
		[_at(HALL.x - 0.012, 0.0, (HALL.y + DEPTH) / 2.0, FACING_LEFT), DEPTH - HALL.y], [_at((HALL.x + RIGHT) / 2.0, 0.0, HALL.y - 0.012, FACING_STREET), RIGHT - HALL.x], [_at(mid_x, 0.0, FRONT_WALL + 0.012), 0.0]]:
		var on: Transform3D = wall[0]
		var length: float = wall[1]
		if length == 0.0:
			# Over the windows.
			batch.box(white, Vector3(across, HEIGHT - HEAD, 0.02), on * _at(0.0, (HEIGHT + HEAD) / 2.0, 0.0), false)
			continue
		batch.box(white, Vector3(length, HEIGHT, 0.02), on * _at(0.0, HEIGHT / 2.0, 0.0), false)
		for band: Array in [[DagMartKit.AMBER, 2.98, 0.12], [DagMartKit.OX, 2.89, 0.06], [DagMartKit.IRON, 2.845, 0.03]]:
			batch.box(DagMartKit.enamel(band[0]), Vector3(length, band[2], 0.01), on * _at(0.0, band[1], 0.014), false)
	# Vinyl tiles, the odd one replaced with whatever there was.
	var tiles: Array[Material] = [DagMartKit.enamel(Color(0.44, 0.43, 0.37), 0.6), DagMartKit.enamel(Color(0.34, 0.34, 0.3), 0.6), DagMartKit.enamel(Color(0.2, 0.23, 0.2), 0.6)]
	var size := Vector2(across / 15.0, run / 16.0)
	for i in 15:
		for j in 16:
			if _rng.randf() < 0.07:
				continue  # Down to the screed.
			var kind := 2 if _rng.randf() < 0.08 else (i + j) % 2
			batch.box(tiles[kind], Vector3(size.x - 0.004, 0.02, size.y - 0.004), _at(LEFT + size.x * (i + 0.5), 0.004, FRONT_WALL + size.y * (j + 0.5)), false)
	batch.box(DagMartKit.enamel(Color(0.13, 0.11, 0.09), 0.6), Vector3(across, 0.014, run), _at(mid_x, 0.003, mid_z), false)
	# The step, and a mat either side of it.
	batch.box(FurnitureKit.bright_metal(), Vector3(DOOR.y - DOOR.x, 0.018, FRONT_WALL), _at((DOOR.x + DOOR.y) / 2.0, 0.005, FRONT_WALL / 2.0), false)
	batch.box(FurnitureKit.vinyl(Color(0.05, 0.05, 0.05)), Vector3(1.6, 0.03, 0.8), _at(1.05, 0.012, -0.75), false)
	DagMartKit.sign_quad(batch, "mat", 1.56, Transform3D(Basis(Vector3.UP, FACING_STREET) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(1.05, 0.031, -0.75)))
	# The staff's way through, which is shut.
	var staff := _at(HALL.x - 0.04, 0.0, 7.08, FACING_LEFT)
	batch.box(DagMartKit.enamel(Color(0.5, 0.52, 0.5)), Vector3(0.95, 2.1, 0.05), staff * _at(0.0, 1.05, 0.0), false)
	batch.box(FurnitureKit.bright_metal(), Vector3(0.95, 0.3, 0.01), staff * _at(0.0, 0.2, 0.03), false)
	batch.cylinder(FurnitureKit.bright_metal(), 0.03, 0.09, staff * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.36, 1.02, 0.06)))
	# Round the back: a delivery hatch on the service corridor.
	batch.box(MegablockKit.hazard_stripes(), Vector3(1.7, 0.14, 0.08), _at(-1.6, 2.28, DEPTH + BACK_WALL + 0.03), false)
	DagMartKit.sign_quad(batch, "receiving", 1.9, _at(-1.6, 2.72, DEPTH + BACK_WALL + 0.02))


## The corner behind the staff door: partitions, a ladder, and bare plaster on
## the side the customers don't see.
func _build_hall(batch: MeshBatch) -> void:
	var white := DagMartKit.enamel()
	var top := DagMartFlat.FLOOR - DagMartFlat.SLAB - 0.02
	batch.box(white, Vector3(HALL_WALL, top, DEPTH - HALL.y), _at(HALL.x + HALL_WALL / 2.0, top / 2.0, (HALL.y + DEPTH) / 2.0))
	batch.box(white, Vector3(RIGHT - HALL.x, top, HALL_WALL), _at((HALL.x + RIGHT) / 2.0, top / 2.0, HALL.y + HALL_WALL / 2.0))
	var plaster := DagMartKit.enamel(DagMartFlat.WALL)
	var x0 := HALL.x + HALL_WALL
	var z0 := HALL.y + HALL_WALL
	batch.box(plaster, Vector3(DEPTH - z0, top, 0.012), _at(x0 + 0.007, top / 2.0, (z0 + DEPTH) / 2.0, FACING_RIGHT), false)
	batch.box(plaster, Vector3(DEPTH - z0, top, 0.012), _at(RIGHT - 0.007, top / 2.0, (z0 + DEPTH) / 2.0, FACING_LEFT), false)
	batch.box(plaster, Vector3(RIGHT - x0, top, 0.012), _at((x0 + RIGHT) / 2.0, top / 2.0, z0 + 0.007), false)
	batch.box(plaster, Vector3(RIGHT - x0, top - BACK_DOOR_SIZE.y, 0.012), _at((x0 + RIGHT) / 2.0, (top + BACK_DOOR_SIZE.y) / 2.0, DEPTH - 0.007, FACING_STREET), false)
	# The other side of the staff door, with a bolt on it.
	var staff := _at(x0 + 0.03, 0.0, 7.55, FACING_RIGHT)
	batch.box(DagMartKit.enamel(Color(0.36, 0.38, 0.35)), Vector3(0.95, 2.1, 0.04), staff * _at(0.0, 1.05, 0.0), false)
	batch.rod(FurnitureKit.black_iron(), 0.016, staff * Vector3(-0.42, 1.3, 0.04), staff * Vector3(-0.1, 1.3, 0.04))
	# Up through the ceiling, with the sides carried on up to hold on to.
	SewerKit.rungs(batch, LADDER, Vector3.BACK, DagMartFlat.FLOOR + 0.05)
	for side: float in [-0.22, 0.22]:
		batch.rod(FurnitureKit.black_iron(), 0.02, LADDER + Vector3(side, 0.1, 0.17), LADDER + Vector3(side, DagMartFlat.FLOOR + 0.95, 0.17))
	batch.box(MegablockKit.glow(Color(1.0, 0.74, 0.42), 1.6), Vector3(0.05, 0.14, 0.26), _at(RIGHT - 0.04, 2.55, 7.5), false)
	DagMartKit.sign_quad(batch, "rota", 0.42, _at(3.5, 1.55, z0 + 0.016))


## White tiles on a grid, with panels of light in it. One's gone.
func _build_ceiling(batch: MeshBatch) -> void:
	var tile := DagMartKit.enamel(Color(0.62, 0.63, 0.6))
	batch.box(tile, Vector3(RIGHT - LEFT, 0.04, HALL.y - FRONT_WALL), _at((LEFT + RIGHT) / 2.0, HEIGHT + 0.02, (HALL.y + FRONT_WALL) / 2.0))
	batch.box(tile, Vector3(HALL.x - LEFT, 0.04, DEPTH - HALL.y), _at((LEFT + HALL.x) / 2.0, HEIGHT + 0.02, (HALL.y + DEPTH) / 2.0))
	# Tiles that have come down, and what's up there.
	var dark := MegablockKit.flat(Color(0.012, 0.012, 0.011), 1.0)
	for gap: Array in [[1, 11], [2, 11], [2, 10], [5, 3], [8, 8], [9, 8]]:
		batch.box(dark, Vector3(0.58, 0.01, 0.58), _at(LEFT + 0.55 + int(gap[0]) * 0.6, HEIGHT - 0.007, FRONT_WALL + 0.55 + int(gap[1]) * 0.6), false)
	for flap: Array in [[Vector3(LEFT + 2.05, HEIGHT - 0.2, FRONT_WALL + 7.45), 0.75], [Vector3(LEFT + 3.55, HEIGHT - 0.13, FRONT_WALL + 2.55), 0.45]]:
		batch.box(DagMartKit.enamel(Color(0.42, 0.37, 0.27)), Vector3(0.57, 0.02, 0.57), Transform3D(Basis(Vector3.RIGHT, flap[1]), flap[0]), false)
	for wire: Array in [[LEFT + 1.4, 7.2, 0.7], [LEFT + 1.5, 7.3, 0.45], [LEFT + 5.7, 5.3, 0.5], [LEFT + 5.85, 5.4, 0.8]]:
		var hung := Vector3(wire[0], HEIGHT, wire[1])
		batch.rod(MegablockKit.flat(Color(0.04, 0.035, 0.03), 0.7), 0.008, hung, hung + Vector3(0.08, -float(wire[2]), 0.05))
	var grid := MegablockKit.flat(Color(0.3, 0.3, 0.29), 0.6)
	for i in 13:
		var x := LEFT + i * 0.6 + 0.25
		var end := DEPTH if x < HALL.x else HALL.y
		batch.box(grid, Vector3(0.02, 0.012, end - FRONT_WALL), _at(x, HEIGHT - 0.004, (end + FRONT_WALL) / 2.0), false)
	for j in 14:
		var z := FRONT_WALL + 0.25 + j * 0.6
		var end := RIGHT if z < HALL.y else HALL.x
		batch.box(grid, Vector3(end - LEFT, 0.012, 0.02), _at((LEFT + end) / 2.0, HEIGHT - 0.004, z), false)
	for i in 4:
		for j in 4:
			if i == 3 and j == 3:
				continue  # (That's the hall.)
			var lit := not (Vector2i(i, j) in DEAD_PANELS)
			var panel: Material = MegablockKit.glow(DAYLIGHT, 0.95) if lit else MegablockKit.flat(Color(0.2, 0.21, 0.2), 0.4)
			batch.box(panel, Vector3(0.56, 0.02, 1.16), _at(LEFT + 0.85 + i * 1.8, HEIGHT - 0.012, 1.55 + j * 1.8), false)
	# The speaker the tune comes out of.
	batch.cylinder(FurnitureKit.steel(), 0.13, 0.03, _at(0.62, HEIGHT - 0.02, 2.05))
	batch.cylinder(MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.8), 0.1, 0.034, _at(0.62, HEIGHT - 0.022, 2.05))


# --- The shop floor --------------------------------------------------------------------

## Shelves on a back panel: `on` is the bottom left of their front edge, on
## the floor, facing +Z. Each shelf is [height, how deep, cells].
func _shelves(batch: MeshBatch, on: Transform3D, length: float, back: float, shelves: Array[Array], metal: Material, gaps := 0.32) -> void:
	for shelf in shelves:
		var y: float = shelf[0]
		var reach: float = shelf[1]
		var front := back - reach
		batch.box(metal, Vector3(length, 0.025, reach), on * _at(length / 2.0, y - 0.0125, -front - reach / 2.0), false)
		batch.box(DagMartKit.enamel(DagMartKit.AMBER), Vector3(length, 0.045, 0.012), on * _at(length / 2.0, y - 0.022, -front + 0.004), false)
		var cells: Array[Vector2i] = []
		cells.assign(shelf[2])
		DagMartKit.stock_shelf(batch, _rng, on * _at(0.0, y, -front), length, cells, gaps)


static func _cells(row: int, from := 0, to := 7) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(from, to + 1):
		cells.append(Vector2i(x, row))
	return cells


## The open chiller down the left-hand wall: bento, sandwiches, rice balls.
func _build_chiller(batch: MeshBatch) -> void:
	var length := CHILLER_Z.y - CHILLER_Z.x
	var front := LEFT + CHILLER_DEPTH
	# (Facing +X, its left-hand end is the far one.)
	var on := _at(front, 0.0, CHILLER_Z.y, FACING_RIGHT)
	var white := DagMartKit.enamel()
	batch.bevel_box(white, Vector3(length, 0.42, CHILLER_DEPTH), on * _at(length / 2.0, 0.21, -CHILLER_DEPTH / 2.0), 0.02, false)
	batch.add_solid(Vector3(length, 2.3, CHILLER_DEPTH), on * _at(length / 2.0, 1.15, -CHILLER_DEPTH / 2.0))
	batch.box(DagMartKit.enamel(DagMartKit.IRON), Vector3(length, 0.1, 0.01), on * _at(length / 2.0, 0.05, 0.004), false)
	batch.box(MegablockKit.floor_grate(), Vector3(length - 0.1, 0.08, 0.012), on * _at(length / 2.0, 0.2, 0.004), false)
	batch.box(white, Vector3(length, 1.7, 0.06), on * _at(length / 2.0, 1.25, -CHILLER_DEPTH + 0.05), false)
	for x: float in [0.02, length - 0.02]:
		batch.box(white, Vector3(0.05, 1.75, CHILLER_DEPTH), on * _at(x, 1.27, -CHILLER_DEPTH / 2.0), false)
	batch.bevel_box(white, Vector3(length, 0.16, CHILLER_DEPTH - 0.05), on * _at(length / 2.0, 2.16, -CHILLER_DEPTH / 2.0), 0.02, false)
	batch.box(MegablockKit.glow(DAYLIGHT, 1.8), Vector3(length - 0.2, 0.02, 0.06), on * _at(length / 2.0, 2.07, -0.12), false)
	DagMartKit.sign_box(batch, "bento", 2.6, 0.08, on * _at(length / 2.0, 2.5, -0.2), 0.7)
	var lay := Basis(Vector3.RIGHT, -0.95)
	# Bento lie tipped toward you along the bottom, two deep.
	for row in 2:
		var x := 0.18
		while x < length - 0.15:
			if _rng.randf() > 0.4:
				var cell := Vector2i(_rng.randi() % 8, 2)
				DagMartKit.product(batch, cell, on * Transform3D(lay, Vector3(x, 0.46 + row * 0.13, -0.06 - row * 0.2)))
			x += 0.255
	var steel := FurnitureKit.bright_metal()
	_shelves(batch, on * _at(0.05, 0.0, 0.0), length - 0.1, CHILLER_DEPTH - 0.06, [[0.92, 0.48, _cells(3, 0, 3)], [1.27, 0.42, _cells(3, 4, 7)], [1.58, 0.38, _cells(2)], [1.84, 0.34, _cells(1, 6, 7) + _cells(3, 0, 1)]], steel, 0.42)


## A double-sided island, snacks and suppers one side, things for the home the
## other, with a pile of whatever's on offer at the end by the door.
func _build_island(batch: MeshBatch, which: int) -> void:
	var x := ISLANDS[which]
	var length := ISLAND_Z.y - ISLAND_Z.x
	var mid := (ISLAND_Z.x + ISLAND_Z.y) / 2.0
	var white := DagMartKit.enamel()
	batch.box(DagMartKit.enamel(DagMartKit.IRON), Vector3(ISLAND_HALF * 2.0, 0.12, length), _at(x, 0.06, mid), false)
	batch.box(white, Vector3(0.05, ISLAND_HEIGHT, length), _at(x, ISLAND_HEIGHT / 2.0, mid), false)
	batch.add_solid(Vector3(ISLAND_HALF * 2.0, ISLAND_HEIGHT, length + 0.3), _at(x, ISLAND_HEIGHT / 2.0, mid - 0.15))
	for z: float in [ISLAND_Z.x, ISLAND_Z.y]:
		batch.box(white, Vector3(0.09, ISLAND_HEIGHT + 0.05, 0.05), _at(x, ISLAND_HEIGHT / 2.0, z), false)
	var stock: Array = [
		[[_cells(5, 6, 7), _cells(4, 0, 3), _cells(4, 4, 7), _cells(4)], [_cells(5, 0, 1), _cells(6, 0, 3), _cells(5, 6, 7), _cells(6, 0, 3)]],
		[[_cells(6, 4, 7), _cells(5, 2, 5), _cells(6, 4, 6), _cells(5, 2, 5)], [_cells(5, 0, 1), _cells(4, 3, 7), _cells(6, 0, 3), _cells(0, 0, 3)]],
	][which]
	for side in 2:
		var left := side == 0
		var on := _at(x - ISLAND_HALF, 0.0, ISLAND_Z.x, FACING_LEFT) if left else _at(x + ISLAND_HALF, 0.0, ISLAND_Z.y, FACING_RIGHT)
		var cells: Array = stock[side]
		_shelves(batch, on, length, ISLAND_HALF - 0.03, [[0.145, 0.33, cells[0]], [0.46, 0.29, cells[1]], [0.78, 0.26, cells[2]], [1.09, 0.23, cells[3]]], white)
	# The end nearest the door.
	var end := _at(x + ISLAND_HALF, 0.0, ISLAND_Z.x - 0.3, FACING_STREET)
	batch.box(DagMartKit.enamel(DagMartKit.OX), Vector3(ISLAND_HALF * 2.0, 0.36, 0.28), _at(x, 0.18, ISLAND_Z.x - 0.16), false)
	var offer := _offer(which)
	for level in 4:
		DagMartKit.stock_shelf(batch, _rng, end * _at(0.0, 0.36 + level * (0.121 if which == 0 else 0.215), -level * 0.03), ISLAND_HALF * 2.0, offer, [0.0, 0.12, 0.35, 0.7][level], 2, false, level == 0)
	DagMartKit.sign_quad(batch, "talkers", 0.7, _at(x, ISLAND_HEIGHT + 0.09, ISLAND_Z.x - 0.03, FACING_STREET))
	# What's down here, hung from the ceiling.
	var hung := _at(x, 2.55, 3.1, FACING_STREET)
	DagMartKit.sign_box(batch, ["snacks", "goods"][which], 1.5, 0.05, hung, 0.55, 0.02)
	DagMartKit.sign_quad(batch, ["snacks", "goods"][which], 1.5, _at(x, 2.55, 3.13), 0.55)
	for side: float in [-0.6, 0.6]:
		batch.rod(FurnitureKit.bright_metal(), 0.006, Vector3(x + side, 2.68, 3.08), Vector3(x + side, HEIGHT, 3.08))


static func _offer(which: int) -> Array[Vector2i]:
	if which == 0:
		return [Vector2i(1, 0)]
	return [Vector2i(0, 4), Vector2i(4, 4)]


## Seven doors of cold drinks across the back.
func _build_fridges(batch: MeshBatch) -> void:
	var length := FRIDGE_RIGHT - LEFT
	var deep := DEPTH - FRIDGE_Z - 0.02
	var on := _at(FRIDGE_RIGHT, 0.0, FRIDGE_Z, FACING_STREET)
	var white := DagMartKit.enamel()
	var dark := DagMartKit.enamel(DagMartKit.IRON)
	batch.add_solid(Vector3(length, 2.75, deep), on * _at(length / 2.0, 1.375, -deep / 2.0))
	batch.box(dark, Vector3(length, 0.2, deep), on * _at(length / 2.0, 0.1, -deep / 2.0), false)
	batch.box(white, Vector3(length, 0.62, deep), on * _at(length / 2.0, 2.44, -deep / 2.0), false)
	batch.box(white, Vector3(0.04, 2.7, deep), on * _at(0.02, 1.35, -deep / 2.0), false)
	batch.box(DagMartKit.enamel(Color(0.03, 0.2, 0.42)), Vector3(length, 0.46, 0.02), on * _at(length / 2.0, 2.44, 0.0), false)
	for at: float in [0.25, 0.75]:
		DagMartKit.sign_quad(batch, "drinks", 2.55, on * _at(length * at, 2.44, 0.014), 0.7)
	var bay := length / FRIDGE_DOORS
	var steel := FurnitureKit.bright_metal()
	for i in FRIDGE_DOORS:
		var left := i * bay
		var dead := i == DEAD_FRIDGE
		var backing: Material = DagMartKit.enamel(Color(0.07, 0.065, 0.05)) if dead else MegablockKit.glow(Color(0.66, 0.84, 0.8), 0.32)
		batch.box(backing, Vector3(bay, 1.95, 0.02), on * _at(left + bay / 2.0, 1.17, -deep + 0.03), false)
		for level in 6:
			var y := 0.24 + level * 0.315
			batch.box(steel, Vector3(bay, 0.014, 0.4), on * _at(left + bay / 2.0, y - 0.007, -0.3), false)
			if dead and level != 1:
				continue
			var bottles := level in [0, 1, 2]
			var cells := _cells(1) if bottles else _cells(0)
			# Every door a couple of kinds, as if somebody had a plan.
			var from := (i * 2 + level) % 7
			cells = cells.slice(from, from + 2)
			DagMartKit.stock_shelf(batch, _rng, on * _at(left + 0.05, y, -0.11), bay - 0.08, cells, 0.34, 2)
			if not bottles and _rng.randf() < 0.4:
				DagMartKit.stock_shelf(batch, _rng, on * _at(left + 0.05, y + 0.118, -0.12), bay - 0.08, cells, 0.35, 2, false, false)
		batch.box(FurnitureKit.glass(), Vector3(bay - 0.08, 1.9, 0.012), on * _at(left + bay / 2.0, 1.17, 0.0), false)
		for x: float in [left + 0.025, left + bay - 0.025]:
			batch.box(dark, Vector3(0.05, 1.96, 0.04), on * _at(x, 1.17, 0.0), false)
		if dead:
			DagMartKit.sign_quad(batch, "closed", 0.34, on * Transform3D(Basis(Vector3.BACK, 0.09), Vector3(left + bay / 2.0, 1.5, 0.012)))
		for y: float in [0.215, 2.125]:
			batch.box(dark, Vector3(bay, 0.05, 0.04), on * _at(left + bay / 2.0, y, 0.0), false)
		batch.rod(steel, 0.014, on * Vector3(left + bay - 0.07, 0.9, 0.05), on * Vector3(left + bay - 0.07, 1.45, 0.05))


# --- The counter ------------------------------------------------------------------------

func _build_counter(batch: MeshBatch) -> void:
	var length := COUNTER_Z.y - COUNTER_Z.x
	var mid := (COUNTER_Z.x + COUNTER_Z.y) / 2.0
	var cx := COUNTER_X + COUNTER_DEPTH / 2.0
	var white := DagMartKit.enamel()
	batch.box(white, Vector3(COUNTER_DEPTH, COUNTER_HEIGHT - 0.04, length), _at(cx, (COUNTER_HEIGHT - 0.04) / 2.0, mid))
	batch.bevel_box(DagMartKit.enamel(Color(0.36, 0.35, 0.33)), Vector3(COUNTER_DEPTH + 0.1, 0.045, length + 0.06), _at(cx, COUNTER_HEIGHT - 0.02, mid), 0.012, false)
	DagMartKit.sign_quad(batch, "counter", length, _at(COUNTER_X - 0.006, 0.48, mid, FACING_LEFT))
	# Nobody behind it but him: a wall of a front end, and a gate at the back.
	batch.box(white, Vector3(RIGHT - COUNTER_X - COUNTER_DEPTH, COUNTER_HEIGHT, 0.06), _at((RIGHT + COUNTER_X + COUNTER_DEPTH) / 2.0, COUNTER_HEIGHT / 2.0, COUNTER_Z.x + 0.03))
	batch.box(DagMartKit.enamel(DagMartKit.AMBER), Vector3(RIGHT - COUNTER_X - COUNTER_DEPTH, 0.6, 0.04), _at((RIGHT + COUNTER_X + COUNTER_DEPTH) / 2.0, 0.6, COUNTER_Z.y - 0.03), false)
	batch.add_solid(Vector3(RIGHT - COUNTER_X, 2.4, 0.08), _at((RIGHT + COUNTER_X) / 2.0, 1.2, COUNTER_Z.y - 0.03))
	batch.add_solid(Vector3(0.1, 1.6, length), _at(cx, COUNTER_HEIGHT + 0.8, mid))
	# The hot case: glass, a lamp, and things on trays.
	var top := COUNTER_HEIGHT + 0.003
	var case_z := 2.3
	var case_long := 1.05
	batch.box(DagMartKit.enamel(DagMartKit.OX), Vector3(0.46, 0.1, case_long), _at(cx, top + 0.05, case_z), false)
	batch.box(DagMartKit.enamel(DagMartKit.OX), Vector3(0.46, 0.06, case_long), _at(cx, top + 0.62, case_z), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.55, 0.2), 1.6), Vector3(0.3, 0.015, case_long - 0.1), _at(cx, top + 0.585, case_z), false)
	batch.box(FurnitureKit.glass(), Vector3(0.44, 0.48, case_long - 0.02), _at(cx, top + 0.34, case_z), false)
	DagMartKit.sign_quad(batch, "hot", 0.92, _at(cx - 0.236, top + 0.78, case_z, FACING_LEFT), 0.8)
	batch.box(DagMartKit.enamel(DagMartKit.IRON), Vector3(0.05, 0.24, 0.98), _at(cx - 0.208, top + 0.78, case_z), false)
	var browns: Array[Color] = [Color(0.42, 0.17, 0.04), Color(0.5, 0.25, 0.06), Color(0.33, 0.11, 0.03)]
	for level in 2:
		var y := top + 0.11 + level * 0.23
		batch.box(FurnitureKit.bright_metal(), Vector3(0.38, 0.012, case_long - 0.08), _at(cx, y, case_z), false)
		for i in 7:
			for j in 3:
				if _rng.randf() < 0.2:
					continue
				var at := Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0.0)), Vector3(cx - 0.12 + j * 0.12, y + 0.04, case_z - 0.42 + i * 0.14))
				if level == 0:
					batch.bevel_box(MegablockKit.flat(browns[(i + j) % 3], 0.5), Vector3(0.09, 0.06, 0.075), at, 0.024, false)
				else:
					batch.rod(MegablockKit.flat(browns[i % 3], 0.4), 0.021, at.origin + Vector3(-0.045, -0.005, 0.0), at.origin + Vector3(0.05, -0.005, 0.0), true)
	# Till one, and till two, which is resting.
	_till(batch, TILL_Z, true)
	_till(batch, 5.35, false)
	# By the till: cells, gum, and a tray for your Kin.
	DagMartKit.stock_shelf(batch, _rng, _at(COUNTER_X + 0.08, top, TILL_Z + 0.42, FACING_LEFT), 0.62, [Vector2i(3, 5)], 0.1, 2)
	batch.box(DagMartKit.enamel(Color(0.05, 0.17, 0.28)), Vector3(0.16, 0.014, 0.24), _at(COUNTER_X + 0.14, top + 0.007, TILL_Z - 0.15), false)


## A screen for you, a screen for him, a drawer and a scanner.
func _till(batch: MeshBatch, z: float, working: bool) -> void:
	var top := COUNTER_HEIGHT
	var cx := COUNTER_X + 0.38
	var grey := DagMartKit.enamel(Color(0.12, 0.125, 0.125))
	batch.bevel_box(grey, Vector3(0.36, 0.11, 0.4), _at(cx, top + 0.055, z), 0.015, false)
	batch.box(grey, Vector3(0.05, 0.3, 0.06), _at(cx, top + 0.22, z), false)
	batch.bevel_box(grey, Vector3(0.05, 0.26, 0.34), _at(cx, top + 0.42, z), 0.012, false)
	if working:
		DagMartKit.sign_quad(batch, "screen", 0.28, _at(cx - 0.027, top + 0.42, z, FACING_LEFT), 1.1)
		batch.box(MegablockKit.glow(Color(0.45, 0.9, 0.7), 0.8), Vector3(0.004, 0.2, 0.28), _at(cx + 0.027, top + 0.42, z), false)
		batch.rod(MegablockKit.glow(Color(1.0, 0.12, 0.05), 2.0), 0.004, Vector3(cx - 0.2, top + 0.02, z - 0.1), Vector3(cx - 0.2, top + 0.02, z + 0.1))
	else:
		DagMartKit.sign_box(batch, "closed", 0.36, 0.02, _at(cx - 0.05, top + 0.36, z, FACING_LEFT), 0.0, 0.01)


## Behind him: hot kaff, a microwave, boxes to the ceiling, and where he sleeps.
func _build_back_shelf(batch: MeshBatch) -> void:
	var x := RIGHT - 0.03
	var white := DagMartKit.enamel()
	var z0 := 1.9
	var length := 3.3
	var on := _at(RIGHT - 0.36, 0.0, z0, FACING_LEFT)
	batch.box(white, Vector3(0.34, 0.86, length), _at(x - 0.17, 0.43, z0 + length / 2.0), false)
	batch.box(DagMartKit.enamel(Color(0.3, 0.3, 0.29)), Vector3(0.36, 0.03, length), _at(x - 0.17, 0.875, z0 + length / 2.0), false)
	# Two kaff machines and a microwave that's seen things.
	for k in 2:
		var z := z0 + 0.35 + k * 0.55
		batch.bevel_box(DagMartKit.enamel([DagMartKit.IRON, DagMartKit.OX][k]), Vector3(0.3, 0.52, 0.42), _at(x - 0.17, 1.15, z), 0.02, false)
		batch.box(DagMartKit.enamel(Color(0.02, 0.02, 0.02)), Vector3(0.02, 0.2, 0.2), _at(x - 0.325, 1.06, z), false)
		batch.box(MegablockKit.glow(Color(1.0, 0.6, 0.2), 1.2), Vector3(0.01, 0.05, 0.16), _at(x - 0.324, 1.31, z), false)
		batch.cylinder(white, 0.035, 0.09, _at(x - 0.33, 0.94, z))
	batch.bevel_box(FurnitureKit.steel(), Vector3(0.32, 0.3, 0.5), _at(x - 0.17, 1.04, z0 + 1.6), 0.015, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.62, 0.25), 0.45), Vector3(0.006, 0.19, 0.29), _at(x - 0.332, 1.04, z0 + 1.53), false)
	_shelves(batch, on, length, 0.33, [[1.52, 0.26, _cells(5, 2, 5)], [1.86, 0.26, _cells(0, 1, 3)], [2.1, 0.26, _cells(5, 0, 3)], [2.42, 0.26, _cells(6, 0, 6)]], white, 0.3)
	# His end: the rota, the notice, and a good bit of cardboard.
	DagMartKit.sign_quad(batch, "rota", 0.46, _at(x - 0.004, 1.62, 5.55, FACING_LEFT))
	var card := MegablockKit.flat(Color(0.42, 0.29, 0.16), 0.95)
	batch.box(card, Vector3(0.8, 0.025, 0.95), Transform3D(Basis(Vector3.UP, 0.05), Vector3(3.5, 0.03, 5.65)), false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.55, 0.3, 0.08)), Vector3(0.44, 0.1, 0.24), Transform3D(Basis(Vector3.UP, 0.15), Vector3(3.55, 0.09, 6.0)), 0.04, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.2, 0.22, 0.26)), Vector3(0.6, 0.07, 0.4), Transform3D(Basis(Vector3.UP, -0.2), Vector3(3.45, 0.07, 5.45)), 0.03, false)


## Under the window, covers in, where people stand and don't buy them.
func _build_magazines(batch: MeshBatch) -> void:
	var left := -3.4
	var length := 3.2
	var z := FRONT_WALL + 0.1
	var white := DagMartKit.enamel()
	batch.box(white, Vector3(length, 0.3, 0.42), _at(left + length / 2.0, 0.15, z + 0.21), false)
	batch.add_solid(Vector3(length, 0.95, 0.44), _at(left + length / 2.0, 0.475, z + 0.21))
	var lean := Basis(Vector3.RIGHT, -0.28)
	for tier in 2:
		var y := 0.31 + tier * 0.33
		var out := z + 0.37 - tier * 0.17
		batch.box(white, Vector3(length, 0.02, 0.16), _at(left + length / 2.0, y - 0.01, out - 0.06), false)
		batch.box(FurnitureKit.bright_metal(), Vector3(length, 0.05, 0.008), _at(left + length / 2.0, y + 0.03, out + 0.012), false)
		var x := left + 0.13
		var issue := _rng.randi() % 8
		while x < left + length - 0.1:
			if _rng.randf() > 0.35:
				for copy in 2:
					DagMartKit.product(batch, Vector2i(issue % 8, 7), Transform3D(lean * Basis(Vector3.BACK, _rng.randf_range(-0.04, 0.04)), Vector3(x + copy * 0.012, y, out - 0.012 - copy * 0.014)))
			issue += 1
			x += 0.235


## Bills in the windows, facing out, and the notices inside.
func _build_posters(batch: MeshBatch) -> void:
	var z := FRONT_WALL / 2.0 + 0.02
	var paper := MegablockKit.flat(Color(0.6, 0.58, 0.5), 0.95)
	for bill: Array in [["rice", -0.6, 1.95], ["overtime", -1.85, 1.95], ["hiring", -3.05, 2.0], ["law", 3.25, 1.95], ["overtime", 2.5, 1.95]]:
		DagMartKit.sign_quad(batch, bill[0], 0.62, _at(bill[1], bill[2], z, FACING_STREET), 0.28)
		batch.quad(paper, Vector2(0.62, 0.86), _at(bill[1], bill[2], z + 0.004))
	DagMartKit.sign_quad(batch, "law", 0.6, _at(2.36, 1.65, HALL.y - 0.028, FACING_STREET))
	DagMartKit.sign_quad(batch, "staff", 0.4, _at(HALL.x - 0.068, 1.6, 7.08, FACING_LEFT))
	DagMartKit.sign_quad(batch, "hiring", 0.55, _at(LEFT + 0.03, 1.7, 7.1, FACING_RIGHT))


## What's come off the shelves and stayed down.
func _build_spilt(batch: MeshBatch) -> void:
	for spot: Array in [[-2.35, 2.2, 5], [-2.3, 5.2, 6], [-0.35, 3.4, 5], [-0.3, 5.6, 4], [1.55, 4.9, 5], [1.45, 6.7, 4], [-1.9, 6.9, 5], [3.4, 5.5, 3]]:
		for i in int(spot[2]):
			var cell := Vector2i(_rng.randi() % 8, _rng.randi() % 7)
			var at := Vector3(float(spot[0]) + _rng.randf_range(-0.42, 0.42), 0.03, float(spot[1]) + _rng.randf_range(-0.6, 0.6))
			at.y = 0.016 + DagMartKit.size_of(cell).z
			DagMartKit.product(batch, cell, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0), at))


func _build_doors() -> void:
	doors = DagMartDoors.new()
	doors.name = "Doors"
	doors.width = DOOR.y - DOOR.x
	# (Just inside the windows, for the panes to slide behind.)
	doors.position = Vector3((DOOR.x + DOOR.y) / 2.0, 0.0, FRONT_WALL - 0.08)
	add_child(doors)


## What's been left about, and what the hive has done to the place.
func _place_props() -> void:
	GrimeKit.model(self, "WetFloorSign_01", Vector3(-0.35, 0.0, 7.4), 200.0)
	GrimeKit.decal(self, "puddle", Vector3(-0.2, 0.022, 7.2), Vector2(1.5, 0.8), 20.0)
	GrimeKit.model(self, "wall_clock", Vector3(3.4, 2.45, HALL.y - 0.05), 180.0, 1.0, false)
	GrimeKit.security_camera(self, Vector3(LEFT + 0.06, 2.75, 7.2), 90.0)
	GrimeKit.security_camera(self, Vector3(RIGHT - 0.06, 2.75, 1.0), -90.0)
	# The delivery, as far as he's got with it.
	GrimeKit.model(self, "plastic_crate_03", Vector3(3.68, 0.0, 6.85), 4.0)
	GrimeKit.model(self, "cardboard_box_01", Vector3(3.66, 0.32, 6.86), -12.0, 1.0, false)
	GrimeKit.model(self, "multi_cleaner_5_litre", Vector3(2.25, 0.0, 8.3), 30.0, 1.0, false)
	# Round the back.
	var hatch := GrimeKit.shutter(1.5, 2.2)
	hatch.position = Vector3(-1.6, 0.0, DEPTH + BACK_WALL + 0.03)
	add_child(hatch)
	GrimeKit.model(self, "plastic_crate_03", Vector3(-0.4, 0.0, DEPTH + BACK_WALL + 0.35), 12.0)
	# Out on the step.
	GrimeKit.model(self, "metal_trash_can", Vector3(-3.35, 0.0, -0.45), 15.0)
	GrimeKit.model(self, "plastic_crate_03", Vector3(-2.35, 0.0, -0.45), 4.0)
	GrimeKit.model(self, "plastic_crate_03", Vector3(-1.72, 0.0, -0.42), -7.0)
	GrimeKit.litter(self, Vector3(-1.5, 0.0, -1.4), 2.0, 14, 24)
	DagMartGrime.dress_front(self)
	DagMartGrime.dress_inside(self)


func _build_lights() -> void:
	for lamp: Array in [
		["FrontLight", Vector3(-1.9, 2.3, 2.2), DAYLIGHT, 0.95, 5.5], ["TillLight", Vector3(1.75, 2.3, 3.0), DAYLIGHT, 1.35, 5.5],
		["AisleLight", Vector3(-0.35, 2.3, 5.4), DAYLIGHT, 0.95, 5.5], ["StaffLight", Vector3(3.2, 2.2, 5.7), DAYLIGHT, 1.1, 4.0],
		["ColdLight", Vector3(-1.0, 1.5, 6.95), Color(0.6, 0.85, 1.0), 0.9, 3.2],
		["StepLight", Vector3(1.0, 2.7, -1.5), DAYLIGHT, 2.6, 6.5], ["WindowLight", Vector3(-2.2, 2.4, -1.5), DAYLIGHT, 2.0, 6.0],
	]:
		_lamp(lamp[0], lamp[1], lamp[2], lamp[3], lamp[4])
	PracticalLight.make(get_node("AisleLight") as OmniLight3D, PracticalLight.Kind.FLUORESCENT)
	PracticalLight.make(_lamp("BladeLight", Vector3(2.3, 6.2, -1.6), Color(1.0, 0.75, 0.45), 1.6, 5.0), PracticalLight.Kind.NEON)
	GrimeKit.cage_lamp(self, Vector3(-1.6, 3.7, DEPTH + BACK_WALL + 0.75))


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.25
	add_child(light)
	return light


func _build_sounds() -> void:
	for loop: Array in [["muzak", Vector3(0.62, HEIGHT - 0.1, 2.05), -21.0, 13.0], ["fridges", Vector3(-1.0, 1.4, FRIDGE_Z), -24.0, 8.0]]:
		var player := WorldSounds.emitter(self, loop[2], 0.0, loop[3])
		player.name = (loop[0] as String).to_pascal_case()
		player.position = loop[1]
		player.unit_size = 2.5
		var stream := (load("res://assets/audio/dagmart/%s.ogg" % loop[0]) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
		stream.loop = true
		player.stream = stream
		player.play()


func _build_notices() -> void:
	_notice("Read the notice", "NOTHING SOLD HERE IS FOOD, AS DEFINED BY THE FOOD (DEFINITION OF) DECREE. ENJOY YOUR MEAL.", Vector3(2.25, 0.0, HALL.y - 0.2), Vector3(0.5, 2.2, 0.5))
	_notice("Try the staff door", "Staff only, and under it, in biro: Minato. It's bolted from the other side. There'll be another way in, round the back.", Vector3(HALL.x - 0.2, 0.0, 7.08), Vector3(0.6, 2.2, 0.9))
	_notice("Try the bolt", "Rusted into the frame. He goes all the way round, then, every time.", Vector3(HALL.x + 0.3, 0.0, 7.95), Vector3(0.4, 2.2, 0.7))
	_notice("Look at the magazines", "Weekly Lifts (WHEN WILL THEY MEND THEM? Plus: stairs, a special). Miner (this month's rock). And Sky, a book of photographs, sealed.", Vector3(-1.8, 0.0, 0.9), Vector3(2.8, 1.6, 0.8))


func _notice(label: String, words: String, pos: Vector3, size: Vector3) -> void:
	var spot := AreaDoor.new()
	spot.name = label.to_pascal_case()
	spot.label = label
	spot.locked_message = words
	spot.position = pos
	spot.size = size
	add_child(spot)


func _place_keeper() -> void:
	var spot := Marker3D.new()
	spot.name = "Clerk"
	spot.position = Vector3(COUNTER_X + COUNTER_DEPTH + 0.36, 0.05, CLERK_Z)
	spot.set_meta("task", TRADER)
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(1.0, 1.6, CLERK_Z - 0.4)))
	spot.set_meta("customers", to_global(Vector3(COUNTER_X - 0.7, 1.6, CLERK_Z)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	var mid := (DOOR.x + DOOR.y) / 2.0
	NpcInterior.add(self, AABB(Vector3(LEFT, -0.5, FRONT_WALL), Vector3(COUNTER_X - LEFT, 3.0, FRIDGE_Z - FRONT_WALL)), Vector3(mid, 0.0, -1.4), Vector3(mid, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "dagmart_counter", Vector3(COUNTER_X - 0.6, 0.0, CLERK_Z + 0.1), Vector3(COUNTER_X + 0.9, 1.5, CLERK_Z))
	Townsfolk.add_spot(self, "browse", Vector3(-2.2, 0.0, 1.4), Vector3(-2.2, 0.8, 0.5))

class_name NewsShop
extends Node3D
## The Kawaraban (瓦版, "tile print"): Fude's news den on the west concourse,
## in the burnt-out PRINT SHOP between Dagbore's Employment Centre and
## RuneTech. There's no paper in it any more. The Daily Tile goes out from the
## one machine that came through the fire (NewsCore) to every tile in the
## block: a new edition every morning when curfew lifts, about what's gone on
## since the last one (NewsDesk). Tiles are sold over the counter (Traders,
## "news") and read out of the pack (NewsReader); the top story's on the
## screen outside for nothing (NewsBoard).
##
## Up the right-hand wall are the televisions (NewsTv), which only get one
## channel: the Zone I-22 Administration's newsreel, on every one of them.
##
## Built like the other single units: the node on the front line, centred,
## the concourse toward -Z, the unit running back to +Z.
##
## It keeps the hive's hours (ShopHours). At curfew the shutter comes down and
## Fude's gone, but Granny goes on: that's tomorrow's you can hear.
##
## Tell Fude something nobody else knows and it's in the next one (NewsLines).

const GROUP := "news_shop"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 3
const SLOT := 5
const TRADER := NewsDesk.TRADER
const KEEPER := "fude"
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
## The front's open from here to here.
const OPENING := Vector2(-3.3, 3.3)
const OPENING_HEIGHT := 2.7
const SHUTTER_WIDTH := 7.0
const SHUTTER_HEIGHT := 2.75
## The counter's front edge runs along here, on the left, and turns back at
## its open end.
const COUNTER_Z := 2.7
const COUNTER := Vector2(-3.7, -0.85)
const COUNTER_HEIGHT := 1.0
const CASES_Z := 5.05
const CORE := Vector3(2.25, 0.0, 5.55)
## The middle of the televisions, on the right-hand wall.
const SETS := Vector3(3.5, 1.75, 2.6)
## The raised, matted corner at the back where the writing gets done.
const MATS := Rect2(-3.7, 6.15, 4.3, 2.35)
const MATS_HEIGHT := 0.32
const BOARD := Vector3(2.75, 0.0, -1.15)
## Lines strung across with old front pages hung on them, on film: how far
## back, how high.
const LINES: Array[Vector2] = [Vector2(1.35, 3.3), Vector2(3.55, 3.4)]

const SOOT := Color(0.035, 0.03, 0.028)
const CREAM := Color(0.86, 0.8, 0.66)
const WARM := Color(1.0, 0.74, 0.45)

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var core: NewsCore
var sets: NewsTv
var board: NewsBoard
var keeper: Npc

var _player: Node3D
## Lights that go off when the shop shuts.
var _day_lights: Array[Light3D] = []
var _lines: Array[Node3D] = []
var _time := 0.0
var _look_in := 0.0
## The hour it was when the clock was last looked at, or -1.
var _hour := -1.0
var _concrete: Material
var _charred: Material
var _wood: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if `px` along `side` is in front of the shop or within `margin` of it.
static func covers(side: int, px: float, margin := 0.0) -> bool:
	return side == SIDE and absf(px - center_x()) < Megablock.SLOT_WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> NewsShop:
	return tree.get_first_node_in_group(GROUP) as NewsShop if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	_rng.seed = 4118
	_concrete = MegablockKit.concrete()
	_charred = BoozerKit.wood(Color(0.11, 0.1, 0.1), 0.95)
	_wood = BoozerKit.wood(Color(0.5, 0.42, 0.36), 0.8)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Fascia", _build_fascia], ["Boards", _build_boards], ["Aerials", _build_aerials], ["Shell", _build_shell], ["Beams", _build_beams], ["Street", _build_street], ["Counter", _build_counter], ["Cases", _build_cases], ["Bench", _build_bench], ["Mats", _build_mats], ["Cells", _build_cells]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	# The racks out on the concourse are at the height the camera follows at.
	get_node("StreetCollision").add_to_group(MeshBatch.CAMERA_IGNORES)
	_build_lines()
	_build_grime()
	_build_signs()
	_build_lights()
	core = NewsCore.new()
	core.name = "Granny"
	core.position = CORE
	core.rotation.y = PI
	add_child(core)
	_build_sets()
	board = NewsBoard.new()
	board.name = "Board"
	board.position = BOARD
	board.rotation.y = PI + 0.22
	add_child(board)
	_place_keeper()
	_build_hours()


func _process(delta: float) -> void:
	_time += delta
	for i in _lines.size():
		_lines[i].rotation.x = 0.05 * sin(_time * 0.9 + i * 1.7) + 0.02 * sin(_time * 2.3 + i)
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.5
	if keeper == null:
		keeper_in(hours.is_open)
	var clock := HiveClock.find(get_tree())
	if clock == null or find_player() == null:
		return
	# Not when the shutter goes up: that waits for people to get out from
	# under it, and a long sleep goes straight past the night.
	if _hour >= 0.0 and HiveClock._crossed(_hour, fposmod(clock.hour - _hour, 24.0), HiveClock.CURFEW_END):
		new_edition()
	_hour = clock.hour
	board.paste(NewsDesk.today(_player))
	sets.play(NewsDesk.today(_player))


## First thing in the morning: tomorrow's news is today's.
func new_edition() -> void:
	NewsDesk.publish(find_player())
	var stock := Traders.stock(TRADER)
	var usual: Dictionary = Traders.DEFS[TRADER]["stock"]
	for id: String in usual:
		stock[id] = maxi(int(stock.get(id, 0)), int(usual[id]))


func find_player() -> Node3D:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	return _player


## Fude's at the counter by day, and not there at all by night.
func keeper_in(here: bool) -> void:
	if keeper == null:
		for node in get_tree().get_nodes_in_group("npcs"):
			if node is Npc and (node as Npc).npc_id == KEEPER:
				keeper = node as Npc
	if keeper == null:
		return
	keeper.visible = here
	keeper.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


func _on_hours_changed(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	sets.muted = not open
	keeper_in(open)


# --- Front --------------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	_wall(batch, -half, OPENING.x, 0.0, frontage_height)
	_wall(batch, OPENING.y, half, 0.0, frontage_height)
	_wall(batch, OPENING.x, OPENING.y, OPENING_HEIGHT, frontage_height)
	# The old shop's posts, burnt to the shape of what was left.
	for side: float in [-1.0, 1.0]:
		batch.box(_charred, Vector3(0.24, 3.3, 0.16), Transform3D(Basis(Vector3.BACK, side * 0.012), Vector3(side * 3.76, 1.65, -0.08)), false)
		for k in 7:
			# Alligatored, where the fire sat longest.
			batch.box(MegablockKit.flat(SOOT, 1.0), Vector3(0.2, 0.2 + (k % 3) * 0.05, 0.02), Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05)), Vector3(side * 3.76, 0.35 + k * 0.42, -0.168)), false)
		# A tube let into each, in lengths. Not all of them light.
		for k in 5:
			batch.rod(MegablockKit.glow(NewsKit.TEAL, 0.8) if k != (1 if side < 0.0 else 3) else MegablockKit.flat(Color(0.07, 0.1, 0.1), 0.3), 0.016, Vector3(side * 3.63, 0.25 + k * 0.6, -0.17), Vector3(side * 3.63, 0.8 + k * 0.6, -0.17), true)


## The board, with a tiled eave over it, and what's still standing above.
func _build_fascia(batch: MeshBatch) -> void:
	var iron := FurnitureKit.black_iron()
	batch.bevel_box(_charred, Vector3(WIDTH - 0.3, 1.28, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, 4.02, -0.3)), 0.02, false)
	for x: float in [-3.86, 3.86]:
		batch.bevel_box(iron, Vector3(0.08, 1.4, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, 4.02, -0.32)), 0.01, false)
	for x: float in [-3.0, -1.0, 1.0, 3.0]:
		batch.box(_charred, Vector3(0.1, 0.12, 0.95), Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(x, 4.86, -0.4)), false)
	# Kawara are roof tiles. It would be a shame not to.
	tiled_roof(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 5.42, 0.02)), WIDTH - 0.1, 0.62, 0.82)
	# A beam that came down from somewhere and stayed.
	batch.box(_charred, Vector3(0.22, 3.9, 0.2), Transform3D(Basis(Vector3.BACK, 0.4), Vector3(-2.75, 7.6, -0.14)), false)
	batch.box(_charred, Vector3(0.18, 2.7, 0.16), Transform3D(Basis(Vector3.BACK, -0.3), Vector3(-3.1, 7.0, -0.32)), false)


## A slope of grey half-round tiles from its ridge at `xform` down toward +Z.
static func tiled_roof(batch: MeshBatch, xform: Transform3D, width: float, drop: float, out: float) -> void:
	var tile := FurnitureKit.paint(Color(0.3, 0.35, 0.42))
	var dark := MegablockKit.flat(Color(0.055, 0.06, 0.07), 0.7)
	var slope := Vector3(0.0, -drop, out)
	var tilt := Basis(Vector3.RIGHT, atan2(drop, out))
	batch.box(dark, Vector3(width, 0.05, slope.length()), xform * Transform3D(tilt, slope / 2.0 + Vector3(0.0, -0.05, 0.0)), false)
	var count := int(width / 0.17)
	for i in count:
		var x := (i + 0.5) * width / count - width / 2.0
		# A few have slipped, as they do.
		var slip := 0.05 if (i * 7) % 11 == 3 else 0.0
		var foot := slope * (1.0 + slip)
		batch.rod(tile, 0.044, xform * Vector3(x, 0.0, 0.0), xform * (foot + Vector3(x, 0.0, 0.0)))
		var end := xform * Transform3D(tilt * Basis(Vector3.RIGHT, PI / 2.0), foot + Vector3(x, 0.0, 0.0))
		batch.cylinder(tile, 0.054, 0.025, end, true, false, 10)
	for t: float in [0.3, 0.62, 0.94]:
		batch.box(tile, Vector3(width, 0.022, 0.05), xform * Transform3D(tilt, slope * t + Vector3(0.0, -0.012, 0.0)), false)
	batch.rod(tile, 0.07, xform * Vector3(-width / 2.0 - 0.03, 0.03, 0.0), xform * Vector3(width / 2.0 + 0.03, 0.03, 0.0), true)


## Three headlines a storey high on LED boards down the wall above, with
## what feeds them.
func _build_boards(batch: MeshBatch) -> void:
	var face := Basis(Vector3.UP, PI)
	for sign_board: Array in [[2, 2.95, 7.35], [1, 1.75, 7.1], [5, 0.55, 7.35]]:
		var at := Vector3(sign_board[1], sign_board[2], -0.3)
		NewsKit.strip(batch, sign_board[0], Transform3D(face, at), 3.5)
		for y: float in [-1.4, 1.4]:
			batch.box(FurnitureKit.black_iron(), Vector3(0.7, 0.06, 0.2), Transform3D(Basis.IDENTITY, at + Vector3(0.0, y, 0.2)), false)
		NewsKit.hang(batch, at + Vector3(0.2, -1.78, 0.12), Vector3(at.x - 0.5, 5.3, -0.05), 0.1, 0.02)
	NewsKit.hang(batch, Vector3(3.4, 9.0, -0.2), Vector3(-3.4, 8.3, -0.12), 0.5, 0.025)
	NewsKit.hang(batch, Vector3(3.4, 8.9, -0.2), Vector3(-1.6, 6.3, -0.12), 0.6, 0.018, MegablockKit.flat(Color(0.3, 0.05, 0.03), 0.8))


## How it gets out: two dishes and a rack of aerials, all of them borrowed.
func _build_aerials(batch: MeshBatch) -> void:
	var steel := FurnitureKit.steel()
	for dish: Array in [[Vector3(-3.0, 8.75, -0.55), 0.55, 0.5], [Vector3(-2.35, 6.05, -0.45), 0.34, -0.4]]:
		var out := Transform3D(Basis(Vector3.UP, dish[2]) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.35), dish[0])
		var wide: float = dish[1]
		var bowl := PackedVector2Array()
		for i in 7:
			var t := i / 6.0
			bowl.append(Vector2(wide * t, wide * 0.35 * t * t))
		batch.lathe(NewsKit.rusty(), bowl, out, 22)
		for i in range(6, -1, -1):
			bowl[6 - i] = Vector2(wide * i / 6.0, wide * 0.35 * i * i / 36.0 + 0.012)
		batch.lathe(FurnitureKit.paint(Color(0.34, 0.33, 0.3)), bowl, out, 22)
		batch.rod(steel, 0.012, out * Vector3(wide * 0.7, wide * 0.2, 0.0), out * Vector3(0.0, wide * 0.85, 0.0))
		batch.rod(steel, 0.012, out * Vector3(-wide * 0.7, wide * 0.2, 0.0), out * Vector3(0.0, wide * 0.85, 0.0))
		batch.box(MegablockKit.glow(NewsKit.HOT, 2.4), Vector3.ONE * 0.05, out * Transform3D(Basis.IDENTITY, Vector3(0.0, wide * 0.87, 0.0)), false)
		batch.rod(steel, 0.03, dish[0], Vector3((dish[0] as Vector3).x, (dish[0] as Vector3).y - 0.15, 0.0))
	for k in 3:
		var x := -0.2 + k * 0.28
		batch.rod(steel, 0.012, Vector3(x, 5.3, -0.25), Vector3(x, 6.4 + k * 0.35, -0.25))
		for rung in 5:
			var reach := 0.2 - rung * 0.025
			batch.rod(steel, 0.006, Vector3(x - reach, 5.75 + rung * 0.12 + k * 0.33, -0.25), Vector3(x + reach, 5.75 + rung * 0.12 + k * 0.33, -0.25))


func _build_shell(batch: MeshBatch) -> void:
	var x := -WIDTH / 2.0 + SIDE_WALL / 2.0
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, frontage_height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Boards, scrubbed since the fire, and never the same.
	batch.box(BoozerKit.wood(Color(0.34, 0.3, 0.28), 0.75), Vector3(WIDTH - SIDE_WALL, 0.02, DEPTH), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 0.004, DEPTH / 2.0)), false)


## What's holding the ceiling up, or was.
func _build_beams(batch: MeshBatch) -> void:
	for k in 5:
		var z := 0.9 + k * 1.75
		var sag := 0.0 if k != 2 else 0.05
		batch.box(_charred, Vector3(WIDTH - SIDE_WALL, 0.26, 0.2), Transform3D(Basis(Vector3.BACK, sag), Vector3(SIDE_WALL / 2.0, INSIDE_HEIGHT - 0.14 - sag * 2.0, z)), false)
	for x: float in [-3.6, 3.86]:
		for z: float in [0.9, 4.4]:
			batch.box(_charred, Vector3(0.2, INSIDE_HEIGHT - 0.2, 0.2), Transform3D(Basis.IDENTITY, Vector3(x, (INSIDE_HEIGHT - 0.2) / 2.0, z)), false)
	# One's had help: a steel prop, wound up tight.
	batch.cylinder(FurnitureKit.paint(Color(0.2, 0.08, 0.05)), 0.045, 2.3, Transform3D(Basis.IDENTITY, Vector3(0.75, 1.15, 4.4)), true, true)
	batch.cylinder(FurnitureKit.steel(), 0.032, 2.2, Transform3D(Basis.IDENTITY, Vector3(0.75, 3.2, 4.4)), true, false)
	batch.box(FurnitureKit.steel(), Vector3(0.28, 0.02, 0.28), Transform3D(Basis.IDENTITY, Vector3(0.75, 0.02, 4.4)), false)


## On the concourse: a stepped stand of tiles on charge, today's on every one
## of them, and two televisions on a crate for whoever can't afford either.
func _build_street(batch: MeshBatch) -> void:
	var at := Vector3(-2.75, 0.0, -0.95)
	for step in 3:
		var y := 0.42 + step * 0.36
		var z := at.z - 0.3 + step * 0.26
		var lean := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.4)
		batch.box(_wood, Vector3(1.5, 0.03, 0.3), Transform3D(Basis.IDENTITY, Vector3(at.x, y - 0.16, z)), false)
		batch.rod(MegablockKit.glow(NewsKit.HOT, 1.0), 0.008, Vector3(at.x - 0.74, y - 0.165, z - 0.155), Vector3(at.x + 0.74, y - 0.165, z - 0.155))
		for i in 5:
			# One's been had.
			if step == 1 and i == 3:
				continue
			var spot := Vector3(at.x - 0.58 + i * 0.29, y + 0.05, z + 0.02)
			NewsKit.tile(batch, i + step * 2 if step * 5 + i != 11 else -1, Transform3D(lean, spot))
			NewsKit.hang(batch, spot + Vector3(0.06, -0.16, 0.06), spot + Vector3(0.12, -0.2, 0.13), 0.02, 0.005)
	for x: float in [-0.76, 0.76]:
		batch.prism(_wood, PackedVector2Array([Vector2(-0.48, 0.0), Vector2(0.48, 0.0), Vector2(0.48, 1.3), Vector2(0.34, 1.3), Vector2(-0.48, 0.42)]), 0.04, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), at + Vector3(x, 0.0, 0.0)), false)
	batch.add_solid(Vector3(1.6, 1.3, 0.95), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.65, 0.0)))


# --- Inside -----------------------------------------------------------------------------

## Fude's booth: a counter of old type drawers, with everything on top of it
## that a print shop wouldn't know what to do with.
func _build_counter(batch: MeshBatch) -> void:
	var width := COUNTER.y - COUNTER.x
	var cx := (COUNTER.x + COUNTER.y) / 2.0
	var top := BoozerKit.wood(Color(0.62, 0.5, 0.4), 0.55)
	batch.box(_wood, Vector3(width, COUNTER_HEIGHT - 0.05, 0.5), Transform3D(Basis.IDENTITY, Vector3(cx, (COUNTER_HEIGHT - 0.05) / 2.0, COUNTER_Z + 0.27)))
	batch.box(top, Vector3(width + 0.06, 0.05, 0.64), Transform3D(Basis.IDENTITY, Vector3(cx, COUNTER_HEIGHT - 0.025, COUNTER_Z + 0.25)), false)
	batch.box(_wood, Vector3(0.5, COUNTER_HEIGHT - 0.05, 1.5), Transform3D(Basis.IDENTITY, Vector3(COUNTER.y - 0.25, (COUNTER_HEIGHT - 0.05) / 2.0, COUNTER_Z + 1.25)))
	batch.box(top, Vector3(0.62, 0.05, 1.55), Transform3D(Basis.IDENTITY, Vector3(COUNTER.y - 0.25, COUNTER_HEIGHT - 0.025, COUNTER_Z + 1.3)), false)
	# Nobody gets over it.
	batch.add_solid(Vector3(width, 1.6, 0.12), Transform3D(Basis.IDENTITY, Vector3(cx, COUNTER_HEIGHT + 0.8, COUNTER_Z + 0.3)))
	batch.add_solid(Vector3(0.12, 1.6, 1.5), Transform3D(Basis.IDENTITY, Vector3(COUNTER.y - 0.2, COUNTER_HEIGHT + 0.8, COUNTER_Z + 1.25)))
	_drawers(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(cx, 0.08, COUNTER_Z + 0.018)), Vector2(width - 0.1, 0.8), Vector2i(4, 6))
	_drawers(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(COUNTER.y + 0.002, 0.08, COUNTER_Z + 1.25)), Vector2(1.4, 0.8), Vector2i(2, 6))
	# Three to look at, stood up; one in bits; and the tin.
	for k in 3:
		NewsKit.tile(batch, k, Transform3D(Basis(Vector3.UP, PI + 0.25 - k * 0.2) * Basis(Vector3.RIGHT, -0.3), Vector3(-1.2 - k * 0.3, COUNTER_HEIGHT + 0.2, COUNTER_Z + 0.2)))
	batch.box(FurnitureKit.cloth(Color(0.05, 0.13, 0.12)), Vector3(0.62, 0.006, 0.36), Transform3D(Basis.IDENTITY, Vector3(-3.2, COUNTER_HEIGHT + 0.003, COUNTER_Z + 0.2)), false)
	NewsKit.tile(batch, -1, Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(-3.28, COUNTER_HEIGHT + 0.05, COUNTER_Z + 0.18)))
	_boards(batch, Vector3(-3.02, COUNTER_HEIGHT + 0.008, COUNTER_Z + 0.2), 5)
	batch.cylinder(FurnitureKit.paint(Color(0.45, 0.09, 0.05)), 0.075, 0.13, Transform3D(Basis.IDENTITY, Vector3(-2.55, COUNTER_HEIGHT + 0.065, COUNTER_Z + 0.14)), true, false, 16)
	# A strip of light under the lip, and one along the shelf.
	batch.rod(MegablockKit.glow(NewsKit.TEAL, 0.8), 0.01, Vector3(COUNTER.x + 0.05, COUNTER_HEIGHT - 0.07, COUNTER_Z - 0.055), Vector3(COUNTER.y - 0.02, COUNTER_HEIGHT - 0.07, COUNTER_Z - 0.055))
	batch.rod(MegablockKit.glow(NewsKit.HOT, 1.0), 0.012, Vector3(COUNTER.x + 0.15, 2.65, COUNTER_Z + 0.18), Vector3(COUNTER.y - 0.2, 2.65, COUNTER_Z + 0.18))
	# The shelf over it, and its posts.
	batch.box(_charred, Vector3(width, 0.12, 0.12), Transform3D(Basis.IDENTITY, Vector3(cx, 2.72, COUNTER_Z + 0.25)), false)
	for x: float in [COUNTER.x + 0.06, COUNTER.y - 0.1]:
		batch.box(_charred, Vector3(0.12, 1.75, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, COUNTER_HEIGHT + 0.85, COUNTER_Z + 0.25)), false)
	# On the return: Fude's own set, and a deck wired up out of three others.
	var deck := Vector3(COUNTER.y - 0.25, COUNTER_HEIGHT, COUNTER_Z + 1.3)
	batch.bevel_box(NewsKit.casing(), Vector3(0.36, 0.045, 0.7), Transform3D(Basis.IDENTITY, deck + Vector3(-0.06, 0.022, 0.0)), 0.01, false)
	for i in 5:
		for j in 11:
			var color := Color(0.42, 0.39, 0.33) if (i * 5 + j * 3) % 7 != 0 else Color(0.45, 0.1, 0.06)
			batch.bevel_box(MegablockKit.flat(color, 0.7), Vector3(0.046, 0.022, 0.046), Transform3D(Basis.IDENTITY, deck + Vector3(-0.18 + i * 0.058, 0.054, -0.29 + j * 0.058)), 0.006, false)
	NewsKit.tile(batch, 3, Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -0.25), deck + Vector3(0.19, 0.2, 0.24)))
	NewsKit.tile(batch, 4, Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -0.25), deck + Vector3(0.19, 0.2, -0.08)))
	NewsKit.hang(batch, deck + Vector3(0.0, 0.02, 0.35), Vector3(COUNTER.y - 0.4, 0.05, COUNTER_Z + 2.3), 0.1)
	# A cup of brushes, still. Some headlines want doing by hand first.
	batch.cylinder(FurnitureKit.paint(Color(0.1, 0.16, 0.3)), 0.045, 0.12, Transform3D(Basis.IDENTITY, Vector3(-3.55, COUNTER_HEIGHT + 0.06, COUNTER_Z + 0.44)), true, false, 12)
	for k in 5:
		var out := Vector3(cos(k * 1.3), 0.0, sin(k * 1.3)) * 0.04
		batch.rod(MegablockKit.flat(Color(0.45, 0.36, 0.18), 0.7), 0.006, Vector3(-3.55, COUNTER_HEIGHT + 0.05, COUNTER_Z + 0.44), Vector3(-3.55, COUNTER_HEIGHT + 0.27, COUNTER_Z + 0.44) + out)
		batch.rod(MegablockKit.flat(SOOT, 1.0), 0.01, Vector3(-3.55, COUNTER_HEIGHT + 0.26, COUNTER_Z + 0.44) + out * 0.97, Vector3(-3.55, COUNTER_HEIGHT + 0.31, COUNTER_Z + 0.44) + out * 1.15)


## A few circuit boards, dropped about `at`.
func _boards(batch: MeshBatch, at: Vector3, count: int) -> void:
	for k in count:
		var lie := Transform3D(Basis(Vector3.UP, _rng.randf_range(0.0, PI)), at + Vector3(_rng.randf_range(-0.14, 0.14), 0.004 * k, _rng.randf_range(-0.1, 0.1)))
		batch.box(MegablockKit.flat(Color(0.03, 0.16, 0.09) if k % 3 else Color(0.2, 0.1, 0.03), 0.5), Vector3(0.12, 0.004, 0.08), lie, false)
		for chip in 3:
			batch.box(MegablockKit.flat(Color(0.015, 0.015, 0.018), 0.4), Vector3(0.024, 0.008, 0.018), lie * Transform3D(Basis.IDENTITY, Vector3(-0.036 + chip * 0.034, 0.005, _rng.randf_range(-0.02, 0.02))), false)
		batch.box(BoozerKit.brass(), Vector3(0.1, 0.003, 0.006), lie * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.002, 0.036)), false)


## A face of shallow drawers with brass cups, facing +Z of `xform`, their foot at it.
func _drawers(batch: MeshBatch, xform: Transform3D, size: Vector2, grid: Vector2i) -> void:
	var each := size / Vector2(grid)
	for i in grid.x:
		for j in grid.y:
			var burnt := _rng.randf() < 0.18
			var at := Vector3((i + 0.5) * each.x - size.x / 2.0, (j + 0.5) * each.y, 0.0)
			# Some won't shut.
			var out := 0.05 if _rng.randf() < 0.12 else 0.0
			batch.box(_charred if burnt else _wood, Vector3(each.x - 0.02, each.y - 0.018, 0.035 + out), xform * Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, out / 2.0)), false)
			batch.box(BoozerKit.brass(), Vector3(0.07, 0.022, 0.02), xform * Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, 0.025 + out)), false)


## The wall of type behind the counter: a rack of every character there is,
## or was, on keys now, and lit. The gaps are the ones that melted.
func _build_cases(batch: MeshBatch) -> void:
	var width := COUNTER.y - COUNTER.x
	var cx := (COUNTER.x + COUNTER.y) / 2.0
	batch.box(_wood, Vector3(width, 0.95, 0.5), Transform3D(Basis.IDENTITY, Vector3(cx, 0.475, CASES_Z + 0.25)))
	_drawers(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(cx, 0.06, CASES_Z - 0.002)), Vector2(width - 0.08, 0.84), Vector2i(4, 7))
	# The rack itself leans back a little.
	var lean := Basis(Vector3.RIGHT, 0.1)
	var rack := Transform3D(lean, Vector3(cx, 0.95, CASES_Z + 0.12))
	batch.box(_charred, Vector3(width, 1.7, 0.05), rack * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.85, 0.09)))
	batch.quad_from_sheet(NewsKit.print_of("type.jpg", 0.9), Vector2(width - 0.06, 1.65), rack * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.85, 0.03)), Rect2(0.0, 0.0, 1.0, 1.0))
	for row in 14:
		batch.box(_wood, Vector3(width - 0.06, 0.012, 0.06), rack * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.025 + row * 1.65 / 13.0, 0.02)), false)
	for i in 5:
		batch.box(_wood, Vector3(0.022, 1.68, 0.08), rack * Transform3D(Basis.IDENTITY, Vector3((i / 4.0 - 0.5) * (width - 0.06), 0.85, 0.02)), false)


## Under the televisions: a bench of tiles waiting to be mended, or to be
## something else, and boxes of the ones that won't be.
func _build_bench(batch: MeshBatch) -> void:
	var at := Vector3(3.35, 0.0, 2.6)
	batch.bevel_box(FurnitureKit.steel(), Vector3(0.62, 0.04, 3.1), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.76, 0.0)), 0.01, false)
	batch.box(NewsKit.rusty(), Vector3(0.56, 0.03, 3.0), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.2, 0.0)), false)
	for x: float in [-0.27, 0.27]:
		for z: float in [-1.48, 0.0, 1.48]:
			batch.box(FurnitureKit.black_iron(), Vector3(0.05, 0.76, 0.05), Transform3D(Basis.IDENTITY, at + Vector3(x, 0.38, z)), false)
	batch.add_solid(Vector3(0.62, 0.8, 3.1), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.4, 0.0)))
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	for k in 4:
		var spot := at + Vector3(-0.08, 0.815, -1.1 + k * 0.62)
		batch.box(FurnitureKit.cloth(Color(0.05, 0.13, 0.12)), Vector3(0.36, 0.005, 0.5), Transform3D(Basis.IDENTITY, Vector3(spot.x, 0.783, spot.z)), false)
		NewsKit.tile(batch, k + 1 if k % 2 else -1, Transform3D(Basis(Vector3.UP, -PI / 2.0 + _rng.randf_range(-0.5, 0.5)) * flat, spot + Vector3(0.0, 0.008, -0.08)))
		_boards(batch, Vector3(spot.x, 0.788, spot.z + 0.16), 4)
	for k in 3:
		# Crates of them.
		var crate := at + Vector3(0.0, 0.36, -1.0 + k * 1.0)
		batch.box(NewsKit.casing(), Vector3(0.46, 0.27, 0.62), Transform3D(Basis.IDENTITY, crate), false)
		for i in 7:
			NewsKit.tile(batch, -1, Transform3D(Basis(Vector3.UP, 0.05 * (i % 3 - 1)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.15, 0.15)), crate + Vector3(_rng.randf_range(-0.04, 0.04), 0.06, -0.24 + i * 0.08)))


## A step up at the back, matted, with a low desk under a round window.
func _build_mats(batch: MeshBatch) -> void:
	var middle := MATS.get_center()
	batch.box(_wood, Vector3(MATS.size.x, MATS_HEIGHT, MATS.size.y), Transform3D(Basis.IDENTITY, Vector3(middle.x, MATS_HEIGHT / 2.0, middle.y)))
	var straw := FurnitureKit.cloth(Color(0.2, 0.17, 0.09))
	var edge := FurnitureKit.cloth(Color(0.08, 0.1, 0.16))
	for i in 2:
		var x := MATS.position.x + (i + 0.5) * MATS.size.x / 2.0
		batch.box(straw, Vector3(MATS.size.x / 2.0 - 0.02, 0.03, MATS.size.y - 0.08), Transform3D(Basis.IDENTITY, Vector3(x, MATS_HEIGHT + 0.015, middle.y)), false)
		for side: float in [-1.0, 1.0]:
			batch.box(edge, Vector3(0.05, 0.032, MATS.size.y - 0.08), Transform3D(Basis.IDENTITY, Vector3(x + side * (MATS.size.x / 4.0 - 0.035), MATS_HEIGHT + 0.0155, middle.y)), false)
	var floor_y := MATS_HEIGHT + 0.03
	# The desk, tomorrow's page on it, and an inkstone.
	var desk := Vector3(-1.0, floor_y, 7.55)
	batch.box(BoozerKit.wood(Color(0.45, 0.2, 0.14), 0.4), Vector3(1.25, 0.045, 0.6), Transform3D(Basis.IDENTITY, desk + Vector3(0.0, 0.32, 0.0)), false)
	for x: float in [-0.55, 0.55]:
		batch.box(_charred, Vector3(0.05, 0.3, 0.5), Transform3D(Basis.IDENTITY, desk + Vector3(x, 0.15, 0.0)), false)
	batch.add_solid(Vector3(1.25, 0.36, 0.6), Transform3D(Basis.IDENTITY, desk + Vector3(0.0, 0.18, 0.0)))
	# A low screen to write it on, and the one sheet of paper in the place:
	# the serial, as it came.
	NewsKit.tile(batch, 5, Transform3D(Basis(Vector3.UP, PI + 0.3) * Basis(Vector3.RIGHT, -0.35), desk + Vector3(-0.38, 0.55, 0.12)))
	NewsKit.tile(batch, 0, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -0.35), desk + Vector3(-0.09, 0.55, 0.16)))
	batch.bevel_box(NewsKit.casing(), Vector3(0.5, 0.03, 0.17), Transform3D(Basis(Vector3.UP, 0.08), desk + Vector3(-0.2, 0.36, -0.14)), 0.008, false)
	batch.box(MegablockKit.flat(CREAM, 0.95), Vector3(0.2, 0.003, 0.28), Transform3D(Basis(Vector3.UP, 0.2), desk + Vector3(0.24, 0.346, -0.1)), false)
	for k in 5:
		batch.box(MegablockKit.flat(Color(0.2, 0.2, 0.22), 1.0), Vector3(0.008, 0.002, _rng.randf_range(0.14, 0.23)), Transform3D(Basis(Vector3.UP, 0.2), desk + Vector3(0.31 - k * 0.034, 0.349, -0.1)), false)
	batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.035), 0.25), Vector3(0.11, 0.025, 0.17), Transform3D(Basis.IDENTITY, desk + Vector3(0.48, 0.355, 0.05)), false)
	batch.box(FurnitureKit.cloth(Color(0.16, 0.05, 0.045)), Vector3(0.52, 0.09, 0.5), Transform3D(Basis(Vector3.UP, 0.15), desk + Vector3(0.0, 0.045, -0.62)), false)
	# What feeds it all, over the mats in whatever way was shortest.
	for k in 4:
		NewsKit.hang(batch, desk + Vector3(-0.3 + k * 0.12, 0.3, 0.25), Vector3(0.7, floor_y + 0.02, 6.5 + k * 0.22), 0.22, 0.012 + 0.004 * (k % 2), NewsKit.cable() if k != 2 else MegablockKit.flat(Color(0.3, 0.05, 0.03), 0.8))
	# 丸窓: a round window, with a ring of red tube round it. It hasn't got
	# anything behind it but a lamp.
	var hub := Vector3(-1.0, 1.72, DEPTH - 0.03)
	var facing := Basis(Vector3.UP, PI)
	batch.cylinder(BoozerKit.lit_paper(Color(0.1, 0.36, 0.38), 0.75), 0.66, 0.02, Transform3D(facing * Basis(Vector3.RIGHT, PI / 2.0), hub), true, false, 36)
	for i in 30:
		var a := TAU * i / 30.0
		var b := TAU * (i + 1) / 30.0
		batch.rod(_charred, 0.045, hub + Vector3(cos(a), sin(a), -0.06) * Vector3(0.68, 0.68, 1.0), hub + Vector3(cos(b), sin(b), -0.06) * Vector3(0.68, 0.68, 1.0))
		if i % 10 != 7:
			batch.rod(MegablockKit.glow(NewsKit.HOT, 1.0), 0.014, hub + Vector3(cos(a), sin(a), -0.1) * Vector3(0.77, 0.77, 1.0), hub + Vector3(cos(b), sin(b), -0.1) * Vector3(0.77, 0.77, 1.0))
	for k: float in [-0.44, -0.22, 0.0, 0.22, 0.44]:
		var reach := sqrt(0.66 * 0.66 - k * k)
		batch.rod(_charred, 0.011, hub + Vector3(k, -reach, -0.03), hub + Vector3(k, reach, -0.03))
		if absf(k) > 0.1:
			batch.rod(_charred, 0.011, hub + Vector3(-reach, k, -0.03), hub + Vector3(reach, k, -0.03))
	# Two scrolls, either side. The pictures on them are only light.
	for x: float in [-2.95, 0.3]:
		batch.quad(FurnitureKit.cloth(Color(0.1, 0.11, 0.16)), Vector2(0.66, 1.75), Transform3D(facing, Vector3(x, 1.85, DEPTH - 0.012)))
		batch.quad_from_sheet(NewsKit.print_of("cuts/%s.png" % ("cat" if x < 0.0 else "lamp"), 0.8), Vector2(0.54, 0.72), Transform3D(facing, Vector3(x, 1.95, DEPTH - 0.02)), Rect2(0.22, 0.0, 0.56, 1.0))
		batch.rod(_charred, 0.022, Vector3(x - 0.37, 0.98, DEPTH - 0.03), Vector3(x + 0.37, 0.98, DEPTH - 0.03), true)
		batch.rod(_charred, 0.018, Vector3(x - 0.37, 2.72, DEPTH - 0.03), Vector3(x + 0.37, 2.72, DEPTH - 0.03), true)
	# A bed for the cat. It's never been slept in.
	batch.cylinder(FurnitureKit.cloth(Color(0.28, 0.16, 0.1)), 0.24, 0.09, Transform3D(Basis.IDENTITY, Vector3(-3.3, floor_y + 0.045, 6.6)), true, false, 16)


## Against the back wall behind Granny: a rack of accumulators to get her
## through a blackout.
func _build_cells(batch: MeshBatch) -> void:
	for i in 6:
		for j in 2:
			var at := Vector3(1.45 + i * 0.44, 0.24 + j * 0.5, 8.1)
			batch.bevel_box(FurnitureKit.paint(Color(0.16, 0.17, 0.13)), Vector3(0.38, 0.42, 0.5), Transform3D(Basis.IDENTITY, at), 0.015, false)
			for x: float in [-0.1, 0.1]:
				batch.cylinder(BoozerKit.brass(), 0.022, 0.05, Transform3D(Basis.IDENTITY, at + Vector3(x, 0.23, -0.12)), true, false, 8)
			batch.box(MegablockKit.glow(NewsKit.TEAL if (i + j) % 4 else NewsKit.HOT, 1.8), Vector3(0.05, 0.016, 0.004), Transform3D(Basis.IDENTITY, at + Vector3(0.1, 0.1, -0.252)), false)
			if i < 5:
				NewsKit.hang(batch, at + Vector3(0.1, 0.25, -0.12), at + Vector3(0.34, 0.25, -0.12), 0.05, 0.012, MegablockKit.flat(Color(0.3, 0.05, 0.03), 0.8))
	for y: float in [0.03, 0.49, 1.0]:
		batch.box(FurnitureKit.black_iron(), Vector3(2.75, 0.03, 0.56), Transform3D(Basis.IDENTITY, Vector3(2.55, y, 8.1)), false)
	batch.add_solid(Vector3(2.75, 1.1, 0.6), Transform3D(Basis.IDENTITY, Vector3(2.55, 0.55, 8.1)))


## The televisions: a wall of them over the bench, four of which make one big
## picture between them, two out on the concourse and one on the counter.
## They were all somebody's. They all get the one channel.
func _build_sets() -> void:
	sets = NewsTv.new()
	sets.name = "Televisions"
	sets.position = SETS
	add_child(sets)
	var toward := Basis(Vector3.UP, -PI / 2.0)
	var wall := WIDTH / 2.0
	var big := Vector2(0.76, 0.43)
	var batch := MeshBatch.new()
	for i in 4:
		var column := i % 2
		var row := i / 2
		# Looking at the wall, the picture's left is toward the street.
		var spot := Vector3(wall - 0.3, 2.42 - row * 0.54, 2.13 + column * 0.87)
		sets.set_at(batch, Transform3D(toward, spot), big, "", Rect2(column * 0.5, row * 0.5, 0.5, 0.5), 0.2)
	for one: Array in [
		# [height, how far back, width, fault, turned]
		[2.5, 3.98, 0.6, "teal", 0.0], [1.93, 3.95, 0.7, "slip", 0.04], [1.35, 3.82, 0.5, "", -0.06], [1.32, 3.15, 0.46, "amber", 0.05], [1.3, 2.52, 0.42, "dead", 0.0],
		[1.32, 1.92, 0.48, "teal", -0.04], [2.5, 1.28, 0.62, "amber", 0.0], [1.95, 1.3, 0.56, "snow", -0.05], [1.36, 1.27, 0.54, "", 0.06],
	]:
		var size := Vector2(one[2], one[2] * 0.68)
		sets.set_at(batch, Transform3D(toward * Basis(Vector3.UP, one[4]), Vector3(wall - 0.44, one[0], one[1])), size, one[3], Rect2(0.06, 0.0, 0.88, 1.0), 0.42)
	batch.build(self, "Sets")
	# The rack they're on, and what hangs out of the back of it.
	for z: float in [0.88, 1.66, 3.48, 4.34]:
		batch.box(FurnitureKit.black_iron(), Vector3(0.05, 2.2, 0.05), Transform3D(Basis.IDENTITY, Vector3(wall - 0.12, 1.86, z)), false)
	for y: float in [1.05, 1.64, 2.2, 2.8]:
		batch.box(FurnitureKit.black_iron(), Vector3(0.34, 0.03, 3.5), Transform3D(Basis.IDENTITY, Vector3(wall - 0.2, y, 2.61)), false)
	for k in 9:
		NewsKit.hang(batch, Vector3(wall - 0.12, 2.75 - (k % 3) * 0.55, 1.0 + k * 0.4), Vector3(wall - 0.16, 0.85, 1.3 + k * 0.33), 0.05 * (k % 3), 0.011, NewsKit.cable() if k % 4 else MegablockKit.flat(Color(0.3, 0.05, 0.03), 0.8))
	batch.build(self, "SetRack", false)
	# Out on the concourse, one on another on a crate, for the queue.
	var street := Transform3D(Basis(Vector3.UP, PI + 0.3), Vector3(-1.3, 0.0, -0.75))
	batch.box(_wood, Vector3(0.74, 0.5, 0.5), street * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, -0.2)), false)
	for y: float in [0.1, 0.4]:
		batch.box(_charred, Vector3(0.76, 0.06, 0.52), street * Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.2)), false)
	sets.set_at(batch, street * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.79, 0.02)), Vector2(0.6, 0.42), "", Rect2(0.06, 0.0, 0.88, 1.0), 0.42)
	sets.set_at(batch, street * Transform3D(Basis(Vector3.UP, -0.16), Vector3(0.03, 1.27, 0.0)), Vector2(0.44, 0.3), "teal", Rect2(0.06, 0.0, 0.88, 1.0), 0.36)
	batch.add_solid(Vector3(0.74, 1.45, 0.55), street * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, -0.15)))
	batch.build(self, "StreetSets")
	get_node("StreetSetsCollision").add_to_group(MeshBatch.CAMERA_IGNORES)
	# And Fude's, on the shelf over the counter, which Fude never looks at.
	sets.set_at(batch, Transform3D(Basis(Vector3.UP, PI - 0.25) * Basis(Vector3.RIGHT, 0.12), Vector3(-3.32, 2.99, COUNTER_Z + 0.2)), Vector2(0.5, 0.34), "", Rect2(0.06, 0.0, 0.88, 1.0), 0.38)
	batch.build(self, "ShelfSet")


## Old front pages on sheets of film, hung up over your head, moving in
## whatever air there is.
func _build_lines() -> void:
	for i in LINES.size():
		var line := Node3D.new()
		line.name = "Line%d" % (i + 1)
		line.position = Vector3(0.0, LINES[i].y, LINES[i].x)
		add_child(line)
		_lines.append(line)
		var batch := MeshBatch.new()
		NewsKit.hang(batch, Vector3(-3.7, 0.04, 0.0), Vector3(3.98, 0.04, 0.0), 0.02, 0.008)
		var sheet := Vector2(0.4, 0.55)
		var x := -2.9 + i * 0.45
		while x < 2.9:
			var curl := Basis(Vector3.UP, PI + _rng.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, _rng.randf_range(-0.04, 0.04))
			batch.quad_from_sheet(NewsKit.film(), sheet, Transform3D(curl, Vector3(x, -0.02 - sheet.y / 2.0, 0.0)), NewsKit.front_uv(_rng.randi() % 6))
			batch.box(NewsKit.casing(), Vector3(sheet.x + 0.02, 0.02, 0.02), Transform3D(curl, Vector3(x, -0.012, 0.0)), false)
			x += _rng.randf_range(0.9, 1.3)
		batch.build(line, "Sheets", false)


# --- Soot, ink and light ---------------------------------------------------------------------

func _build_grime() -> void:
	var left := -WIDTH / 2.0 + SIDE_WALL + 0.007
	# Where the fire came out: up over the shutter, and up the wall inside.
	for burn: Array in [
		[Vector3(-1.4, 6.6, 0.0), Vector2(5.0, 4.6), 180.0], [Vector3(2.3, 6.2, 0.0), Vector2(3.2, 3.4), 180.0], [Vector3(-3.72, 1.4, 0.0), Vector2(0.55, 2.6), 180.0], [Vector3(3.72, 1.4, 0.0), Vector2(0.55, 2.6), 180.0],
		[Vector3(left, 3.0, 1.6), Vector2(3.0, 2.8), 90.0], [Vector3(left, 2.8, 6.9), Vector2(2.8, 2.6), 90.0], [Vector3(2.6, 2.9, DEPTH), Vector2(2.6, 2.8), 180.0], [Vector3(-1.0, 3.5, DEPTH), Vector2(3.6, 1.8), 180.0],
	]:
		GrimeKit.decal(self, "scorch", burn[0], burn[1], burn[2], true)
	for stain: Array in [["scorch", Vector2(1.2, 2.2), Vector2(2.8, 2.4), 30.0], ["dirt", Vector2(0.2, 1.2), Vector2(4.6, 2.2), 0.0], ["oil", Vector2(1.3, 4.9), Vector2(1.6, 1.4), 60.0], ["scorch", Vector2(0.0, -0.9), Vector2(5.2, 1.7), 0.0], ["dirt", Vector2(1.0, 6.3), Vector2(2.4, 2.2), 0.0]]:
		GrimeKit.decal(self, stain[0], Vector3(stain[1].x, 0.018, stain[1].y), stain[2], stain[3])
	# There was ink in here for sixty years, and the cat still finds it.
	for spot: Array in [[Vector3(1.05, 0.021, 3.6), 1.1, 0.0], [Vector3(-0.2, 0.021, 4.9), 0.7, 2.0], [Vector3(2.0, 0.021, 3.5), 0.9, 4.0], [Vector3(0.1, 0.021, 1.9), 0.5, 1.0]]:
		_flat("splash.png", spot[0], Vector2.ONE * spot[1], spot[2])
	for track: Array in [[Vector3(0.45, 0.023, 3.0), 1.7, 1.9], [Vector3(-0.1, 0.023, 1.4), 1.7, 1.25], [Vector3(0.2, 0.023, 5.4), 1.7, 1.45], [Vector3(-0.7, MATS_HEIGHT + 0.036, 6.7), 1.7, 2.6]]:
		_flat("paws.png", track[0], Vector2(track[1], track[1] * 0.234), track[2])
	# What the firemen's water left, and what's come through since.
	var right := WIDTH / 2.0 - 0.007
	for stain: Array in [
		["leak", Vector3(left, 3.0, 2.4), Vector2(2.4, 3.0), 90.0], ["leak", Vector3(left, 2.8, 5.0), Vector2(2.0, 3.2), 90.0], ["rust_streak", Vector3(left, 2.9, 3.6), Vector2(1.2, 2.8), 90.0],
		["water_mould", Vector3(left, 0.6, 1.6), Vector2(2.6, 1.2), 90.0], ["water_mould", Vector3(left, 0.9, 7.4), Vector2(2.4, 1.2), 90.0], ["water_mould", Vector3(-2.6, 0.95, DEPTH), Vector2(2.4, 1.2), 180.0],
		["leak", Vector3(0.9, 2.8, DEPTH), Vector2(1.8, 3.2), 180.0], ["leak", Vector3(-2.2, 3.2, DEPTH), Vector2(2.2, 2.4), 180.0], ["rust_streak", Vector3(right, 3.4, 5.2), Vector2(1.6, 2.2), -90.0], ["leak", Vector3(right, 3.2, 7.2), Vector2(2.2, 2.6), -90.0],
		["scorch", Vector3(right, 3.4, 2.6), Vector2(4.4, 2.0), -90.0], ["water_mould", Vector3(right, 0.6, 6.6), Vector2(2.6, 1.2), -90.0],
		["rust_streak", Vector3(0.6, 6.4, 0.0), Vector2(1.6, 3.0), 180.0], ["leak", Vector3(3.4, 7.2, 0.0), Vector2(1.6, 4.0), 180.0],
	]:
		GrimeKit.decal(self, stain[0], stain[1], stain[2], stain[3], true)
	for stain: Array in [["dirt", Vector3(-1.6, MATS_HEIGHT + 0.033, 7.0), Vector2(3.6, 1.5), 8.0], ["scorch", Vector3(-0.1, MATS_HEIGHT + 0.034, 6.9), Vector2(1.4, 1.2), 50.0], ["puddle", Vector3(0.35, 0.019, 5.7), Vector2(1.4, 0.9), 30.0], ["dirt", Vector3(-2.0, 0.018, 1.6), Vector2(3.0, 1.8), 20.0], ["dirt", Vector3(2.0, 0.018, 3.0), Vector2(3.0, 2.0), 80.0], ["puddle", Vector3(1.0, 0.019, -1.5), Vector2(1.8, 1.0), 10.0]]:
		GrimeKit.decal(self, stain[0], stain[1], stain[2], stain[3])
	GrimeKit.litter(self, Vector3(0.6, 0.02, 3.2), 2.4, 26, 43)
	GrimeKit.litter(self, Vector3(1.2, 0.02, 6.6), 1.2, 14, 44)
	for spot: Array in [[1.75, 3.9, 1.1, 0.4], [1.1, 1.5, 0.8, 2.2], [2.0, 5.9, 0.9, 1.3]]:
		_stain("splash.png", Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, spot[3]), Vector3(left + 0.004, spot[0], spot[1])), Vector2.ONE * spot[2])
	_flat("splash.png", Vector3(-1.5, MATS_HEIGHT + 0.035, 6.75), Vector2.ONE * 0.6, 1.0)
	GrimeKit.litter(self, Vector3(0.0, 0.0, -1.2), 2.4, 18, 41)
	GrimeKit.cable_run(self, Vector3(-3.6, 3.5, 2.2), Vector3(3.8, 3.45, 5.6), 0.4, 4)
	GrimeKit.cable_run(self, Vector3(-3.6, 3.5, 5.0), Vector3(3.8, 3.4, 1.6), 0.45, 3)
	for thing: Array in [
		["metal_stool_01", Vector3(2.55, 0.0, 2.1), 30.0],
		["russian_food_cans_01", Vector3(-2.05, COUNTER_HEIGHT, COUNTER_Z + 0.4), 150.0],
		["pot_enamel_01", Vector3(0.35, 0.02, 5.55), 40.0],
		["trashbag", Vector3(3.5, 0.0, 0.7), 20.0],
		["trashbag", Vector3(-3.55, 0.0, -0.5), 110.0],
		["cardboard_box_01", Vector3(1.3, 0.0, 6.7), 12.0],
		["can_rusted", Vector3(1.25, 0.0, 4.15), 0.0],
		["bleach_bottle", Vector3(-3.2, 0.0, 4.0), 70.0],
		["portable_generator", Vector3(3.35, 0.0, 6.95), 90.0],
		["wall_clock", Vector3(-2.3, 3.45, CASES_Z + 0.18), 180.0],
	]:
		GrimeKit.model(self, thing[0], thing[1], thing[2], 1.0, false)


## One of the paper's own stains, on the floor.
func _flat(file: String, pos: Vector3, size: Vector2, turn: float) -> void:
	_stain(file, Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI / 2.0), pos), size)


func _stain(file: String, xform: Transform3D, size: Vector2) -> void:
	var batch := MeshBatch.new()
	batch.quad_from_sheet(NewsKit.print_of(file), size, xform, Rect2(0.0, 0.0, 1.0, 1.0))
	batch.build(self, "Ink", false)


func _build_signs() -> void:
	# Over the old PRINT SHOP board, in tube: 瓦版, KAWARABAN, The Daily Tile.
	var sign_quad := QuadMesh.new()
	sign_quad.size = Vector2(WIDTH - 0.4, (WIDTH - 0.4) / 6.0)
	sign_quad.material = NewsKit.print_of("sign.jpg", 1.15)
	var shop_sign := MeshInstance3D.new()
	shop_sign.name = "ShopSign"
	shop_sign.mesh = sign_quad
	shop_sign.position = Vector3(0.0, 4.02, -0.405)
	shop_sign.rotation.y = PI
	shop_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shop_sign)
	# 号外: an extra. There isn't one. 新聞: news.
	_neon("号外", Vector3(-1.0, 7.4, -0.25), 1.25, NewsKit.HOT)
	_lantern(Vector3(-2.35, 3.36, -0.78), "新聞", Color(0.72, 0.16, 0.07))
	# This one doesn't light.
	_lantern(Vector3(2.35, 3.36, -0.78), "新聞", Color(0.11, 0.05, 0.04))
	# Over the counter: two Kin an edition, no reading over shoulders, news
	# bought, and new cells fitted.
	var batch := MeshBatch.new()
	for slip: Array in [["一部二金", -1.2, NewsKit.AMBER], ["覗見厳禁", -1.75, NewsKit.HOT], ["情報買取", -2.3, NewsKit.TEAL], ["電池交換", -2.85, NewsKit.AMBER]]:
		var at := Vector3(slip[1], 2.36, COUNTER_Z + 0.17)
		batch.bevel_box(NewsKit.casing(), Vector3(0.19, 0.62, 0.03), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, 0.018)), 0.008, false)
		batch.rod(NewsKit.cable(), 0.005, at + Vector3(0.0, 0.3, 0.02), at + Vector3(0.0, 0.36, 0.06))
		NewsKit.words(self, slip[0], at + Vector3(0.0, 0.0, -0.004), 180.0, 0.135, slip[2], NewsKit.DOTS, true)
	batch.build(self, "Slips", false)


func _lantern(pos: Vector3, text: String, color: Color) -> void:
	var lantern := BoozerKit.lantern(self, pos, 0.72, color)
	for side: float in [1.0, -1.0]:
		NewsKit.words(lantern, text, Vector3(0.0, -0.36, side * 0.256), 0.0 if side > 0.0 else 180.0, 0.2, SOOT, NewsKit.BRUSH, true, true)


func _neon(text: String, pos: Vector3, size: float, color: Color) -> void:
	var tube := NewsKit.words(self, text, pos, 180.0, size, color.lerp(Color.WHITE, 0.18), NewsKit.HEAVY, true, true)
	tube.name = "Neon"
	var batch := MeshBatch.new()
	batch.bevel_box(MegablockKit.flat(SOOT, 0.9), Vector3(size * 1.2, size * text.length() * 1.12, 0.16), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.0, 0.1)), 0.02, false)
	batch.build(self, "NeonBoard", false)


func _build_lights() -> void:
	_day_lights.append(_lamp("ShopLight", Vector3(0.4, 2.75, 1.7), Color(1.0, 0.7, 0.46), 0.9, 5.5))
	_day_lights.append(_lamp("CounterLight", Vector3(-2.3, 2.45, 3.6), WARM, 1.5, 4.0))
	_lamp("SetsGlow", Vector3(2.5, 1.9, 2.6), Color(0.36, 0.72, 1.0), 2.4, 5.0)
	_lamp("CoreGlow", Vector3(2.1, 2.3, 4.4), Color(0.3, 0.95, 0.86), 2.2, 5.0)
	_lamp("WindowGlow", Vector3(-1.0, 1.9, 7.4), Color(1.0, 0.34, 0.2), 1.9, 4.8)
	_lamp("SignLight", Vector3(-1.4, 3.2, -1.9), Color(1.0, 0.36, 0.22), 1.7, 6.0)
	_lamp("BoardLight", Vector3(2.4, 2.4, -2.1), Color(0.35, 0.92, 0.88), 2.0, 5.5)
	for at: Vector3 in [Vector3(0.4, 3.0, 1.45), Vector3(-2.3, 2.75, 3.85)]:
		var batch := MeshBatch.new()
		batch.rod(FurnitureKit.black_iron(), 0.01, Vector3(at.x, INSIDE_HEIGHT, at.z), at + Vector3(0.0, 0.1, 0.0))
		batch.lathe(FurnitureKit.paint(Color(0.12, 0.17, 0.14)), PackedVector2Array([Vector2(0.2, -0.02), Vector2(0.09, 0.08), Vector2(0.03, 0.13)]), Transform3D(Basis.IDENTITY, at), 18)
		batch.cylinder(MegablockKit.glow(WARM, 2.6), 0.05, 0.08, Transform3D(Basis.IDENTITY, at), true, false, 12)
		batch.build(self, "Shade", false)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.2
	add_child(light)
	return light


# --- Fude and the hours -------------------------------------------------------------------

func _place_keeper() -> void:
	var spot := Townsfolk.add_spot(self, "news", Vector3(-2.3, 0.05, COUNTER_Z + 1.0), Vector3(-2.2, 1.6, 1.0))
	spot.set_meta("customers", to_global(Vector3(-2.1, 1.6, COUNTER_Z - 0.9)))
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, COUNTER_Z - FRONT_WALL)), Vector3(0.2, 0.0, -1.4), Vector3(0.2, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "news_counter", Vector3(-1.75, 0.0, COUNTER_Z - 0.75), Vector3(-2.2, 1.5, COUNTER_Z + 1.0))


func _build_hours() -> void:
	var shutter := RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = SHUTTER_WIDTH
	shutter.height = SHUTTER_HEIGHT
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Shut for curfew. The humming behind it is tomorrow's news."
	shutter.position = Vector3(0.0, 0.0, -0.16)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = TRADER
	hours.hurry_message = "\"Curfew! Out, out, it's not tomorrow yet, and I haven't written it.\""
	hours.shutters = [shutter]
	hours.keep_clear = AABB(Vector3(-WIDTH / 2.0, -1.0, -1.0), Vector3(WIDTH, 4.0, DEPTH + 1.0))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))

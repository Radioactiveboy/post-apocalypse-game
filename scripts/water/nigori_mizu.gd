class_name NigoriMizu
extends Node3D
## Nigori Mizu (濁り水, "cloudy water"): Genzo Shimizu's water shop on the
## south concourse, between the Pawn Brokers and the Baseline Boozer, where
## the WATER CREDITS sign was. Water that's been through people before, and
## water siphoned off somebody else's main: cheap, wet, and now and then a
## mistake (Items "foul"). Sold over the counter (Traders, "water").
##
## Built like the other single units: the node on the front line, centred,
## the concourse toward -Z, the unit running back to +Z.
##
## It keeps the hive's hours (ShopHours): at curfew the shutter comes down
## and Shimizu goes up to his bunk in the back room, where he sleeps. The back
## door on the service corridor (WaterBackDoor) can be picked then, but he's
## strung clappers across the floor and he has a hose (WaterWatch). In the
## morning he boards the door up. He can also be held up over the counter.
##
## By day things happen in here while you're about (WaterEvents).
##
## DialogueState flags: "water_barred" (he knows what you did, and you're not
## welcome), "water_robbed" (goods went in the night), "water_forced" (the
## door did, but nothing went), "water_told" (he's told you about it),
## "water_stuckup" (you've robbed him to his face), "water_saw_pipe" (you've
## read whose main he's on), "water_deal" (and had something for keeping
## quiet), "water_covered" (you lied to the inspector for him), "water_cut"
## (you didn't, and he's off the main for good).

const GROUP := "nigori_mizu"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 0
const SLOT := 6
const TRADER := "water"
const KEEPER := "shimizu"
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
## The front's open from here to here, under the curtain.
const OPENING := Vector2(-3.3, 3.3)
const OPENING_HEIGHT := 2.7
const SHUTTER_WIDTH := 7.0
const SHUTTER_HEIGHT := 2.75
const COUNTER_Z := 4.2
const COUNTER_HEIGHT := 1.0
const BACK_DOOR_X := -2.4
const BACK_DOOR_WIDTH := 1.3
const BACK_DOOR_HEIGHT := 2.35
const TUB := Vector3(0.3, 0.0, 6.9)
const TUB_RADIUS := 0.85
const LOFT_Y := 2.35
## Where the three settling tanks stand along the wall.
const TANK_X := 3.32
const TANK_ZS: Array[float] = [0.95, 2.05, 3.15]
## Alpha is how far you can see into it.
const TANK_COLORS: Array[Color] = [Color(0.3, 0.15, 0.03, 0.93), Color(0.1, 0.27, 0.05, 0.72), Color(0.06, 0.32, 0.36, 0.6)]
const TANK_RADIUS := 0.42
const TANK_HEIGHT := 2.1
const TANK_BASE := 0.45
## The burst (WaterEvents) comes out of this joint, over the shop floor.
const BURST := Vector3(-1.9, 3.1, 2.1)
const VALVE := Vector3(-3.6, 1.35, 3.55)

const TILL := 28
## In the back at night of the things he never runs out of.
const NIGHT_BOTTLES := {"recycled_water": 4, "siphoned_water": 3}
## What the main fed: gone for good once it's cut off.
const FROM_MAIN: Array[String] = ["siphoned_water", "water_jug"]
const TOOLBOX := {"pipe_wrench": 1, "scrap": 3}
const HOSE_SOAKING := 14.0
const STANDING := -12
const SQUARE_STANDING := 6
const BURGLARY_KARMA := -5
const STICK_UP_KARMA := -8

const INDIGO := Color(0.05, 0.09, 0.24)
const AQUA := Color(0.25, 0.85, 0.95)
const PALE := Color(0.82, 0.94, 0.92)
const WARM := Color(1.0, 0.74, 0.45)
const MURK := Color(0.5, 0.75, 0.35)

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var watch: WaterWatch
var back_door: WaterBackDoor
var events: WaterEvents
var keeper: Npc
var till: Stash
var shelves: Stash
var toolbox: Stash
## The tanks' water, for turning it other colours.
var tank_water: Array[StandardMaterial3D] = []

var _player: Node3D
## Lights that go off when he shuts.
var _day_lights: Array[Light3D] = []
## The lump in the bunk.
var _sleeper: Node3D
var _eel: Node3D
var _spout: Node3D
var _drip: AudioStreamPlayer3D
var _time := 0.0
var _spout_in := 6.0
## Set when he opens up: how the night's gone is settled once the player's
## clear of the back room.
var _morning := false
## He's had a night to fill bottles in.
var _slept := false
var _settle_in := 0.0
var _concrete: Material
var _planks: Material
var _bamboo: Material
var _copper: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


static func find(tree: SceneTree) -> NigoriMizu:
	return tree.get_first_node_in_group(GROUP) as NigoriMizu if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.seed = 7310
	_concrete = MegablockKit.old_concrete()
	_planks = BoozerKit.wood(Color(0.4, 0.42, 0.4), 0.85)
	_bamboo = MegablockKit.flat(Color(0.42, 0.36, 0.16), 0.55)
	_copper = MegablockKit.flat(Color(0.3, 0.19, 0.13), 0.6, 0.6)
	for color in TANK_COLORS:
		var water := StandardMaterial3D.new()
		water.roughness = 0.15
		water.emission_enabled = true
		water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		# Drawn before the glass round it.
		water.render_priority = -1
		tank_water.append(water)
	color_tanks()
	# First, so it's one of the lamps that light the back wall there.
	_lamp("BackDoorLamp", Vector3(BACK_DOOR_X + 0.5, 2.6, DEPTH + BACK_WALL + 0.8), WARM, 2.0, 5.0)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Fascia", _build_fascia], ["Shell", _build_shell], ["Back", _build_back_wall], ["Street", _build_street], ["Tanks", _build_tanks], ["Bottles", _build_bottle_wall], ["Pipes", _build_pipes], ["Counter", _build_counter], ["BackRoom", _build_back_room]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	# The stacked drums and the basin stand out on the concourse, and the top
	# drum is right at the height the camera follows at.
	get_node("StreetCollision").add_to_group(MeshBatch.CAMERA_IGNORES)
	_build_glass()
	_build_filth()
	_build_eel()
	_build_spout()
	_build_signs()
	_build_lights()
	_build_back_door()
	_build_watch()
	_build_stashes()
	_place_keeper()
	_build_hours()
	events = WaterEvents.new()
	events.name = "Events"
	events.shop = self
	add_child(events)
	_drip = WorldSounds.emitter(self, -12.0, 1.0, 9.0)


# --- Talking to him, and robbing him --------------------------------------------------

## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	if not action.begins_with("water_"):
		return ""
	match action:
		"water_hose":
			# He's only making a point.
			var stats: SurvivalStats = player.get("stats")
			watch.hose(player as Node3D, minf(HOSE_SOAKING, stats.health - 5.0))
		"water_stick_up":
			_stick_up(player)
		"water_bar":
			bar(player, false)
		"water_square":
			DialogueState.clear_flag("water_barred")
			DialogueState.set_flag("water_told")
			watch.calm_down()
			(player.get("relations") as Relations).change("heights_dwellers", SQUARE_STANDING)
		_:
			return events.dialogue_action(action.trim_prefix("water_"))
	return ""


func _stick_up(player: Node) -> void:
	DialogueState.set_flag("water_stuckup")
	var got := till.take(Traders.KIN, int(till.contents.get(Traders.KIN, 0)), player.get("inventory"))
	till.searched = true
	player.emit_signal("message", "Took %d Kin from the till" % got)
	(player.get("karma") as Karma).record("Held up Nigori Mizu", STICK_UP_KARMA)
	bar(player, true)


## He knows it was you. `robbed`: and it was more than talk.
func bar(player: Node, robbed: bool) -> void:
	if DialogueState.has_flag("water_barred") or Disguise.fooled("water", player):
		return
	DialogueState.set_flag("water_barred")
	(player.get("relations") as Relations).change("heights_dwellers", STANDING if robbed else STANDING / 3)


## Morami have found their leak (WaterInspector): nothing off the main, ever.
func cut_off() -> void:
	DialogueState.set_flag("water_cut")
	var stock := Traders.stock(TRADER)
	for id in FROM_MAIN:
		stock[id] = 0
	color_tanks()


## The tanks as they should be, or all `tint` (a bad batch).
func color_tanks(tint := Color.TRANSPARENT) -> void:
	for i in tank_water.size():
		var color := TANK_COLORS[i] if tint.a == 0.0 else tint
		# Nothing's coming in to clear it.
		var dry := i == 2 and DialogueState.has_flag("water_cut")
		if dry:
			color = Color(0.1, 0.08, 0.05, 0.9)
		tank_water[i].albedo_color = color
		tank_water[i].emission = color
		tank_water[i].emission_energy_multiplier = 0.1 if dry else 0.55


func _on_woken() -> void:
	keeper_in(true)
	if _sleeper:
		_sleeper.visible = false
	var player := find_player()
	keeper.face(player.global_position)
	bar(player, true)


## What he has laid out in the back after hours, from what's in stock
## (Traders), so what you take is what he's short of.
func _stock_up() -> void:
	shelves.contents.clear()
	var stock := Traders.stock(TRADER)
	for id: String in stock:
		var count := int(stock[id])
		if count < 0:
			count = NIGHT_BOTTLES.get(id, 0)
		if count > 0:
			shelves.contents[id] = count


## Through the night: anything that's gone from the shelves is gone from his
## stock. A stash that's emptied tells nobody, so this looks.
func _count_stock() -> void:
	var stock := Traders.stock(TRADER)
	var short := int(till.contents.get(Traders.KIN, 0)) < TILL and not DialogueState.has_flag("water_stuckup")
	for id: String in stock:
		var here := int(shelves.contents.get(id, 0))
		if int(stock[id]) < 0:
			short = short or here < int(NIGHT_BOTTLES.get(id, 0))
			continue
		short = short or here < int(stock[id])
		stock[id] = mini(int(stock[id]), here)
	short = short or toolbox.contents.size() < TOOLBOX.size()
	if short and not DialogueState.has_flag("water_robbed"):
		DialogueState.set_flag("water_robbed")
		(find_player().get("karma") as Karma).record("Burgled Nigori Mizu", BURGLARY_KARMA)


## Bottles filled overnight: back up to what he likes to have in.
func _refill() -> void:
	var stock := Traders.stock(TRADER)
	var usual: Dictionary = Traders.DEFS[TRADER]["stock"]
	for id: String in usual:
		if id in FROM_MAIN and DialogueState.has_flag("water_cut"):
			continue
		if int(stock.get(id, 0)) >= 0:
			stock[id] = maxi(int(stock.get(id, 0)), int(usual[id]))


func _on_hours_changed(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	keeper_in(open)
	_sleeper.visible = not open
	back_door.attended = open
	for stash: Stash in [till, shelves, toolbox]:
		stash.monitorable = not open
	_morning = open
	if not open:
		_slept = true
		_stock_up()
		watch.set_watch(true)
	_settle_in = 0.0


## Shimizu's at his counter by day, and up in his bunk by night.
func keeper_in(here: bool) -> void:
	if keeper == null:
		for node in get_tree().get_nodes_in_group("npcs"):
			if node is Npc and (node as Npc).npc_id == KEEPER:
				keeper = node as Npc
	if keeper == null:
		return
	keeper.visible = here
	keeper.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


## First thing: what he finds.
func _settle() -> void:
	var forced := back_door.is_open()
	if forced and _in_back(find_player()):
		# And you're still in there.
		if not DialogueState.has_flag("water_barred"):
			CombatText.say(keeper, "I come down my own ladder and there's a BURGLAR in my KITCHEN!")
			bar(find_player(), true)
		return
	_morning = false
	if forced and not DialogueState.has_flag("water_robbed"):
		DialogueState.set_flag("water_forced")
	elif _slept and not forced:
		_refill()
	_slept = false
	back_door.shut_up(forced)
	watch.set_watch(false)


func _process(delta: float) -> void:
	_time += delta
	_settle_in -= delta
	if _settle_in <= 0.0:
		_settle_in = 0.5
		if keeper == null:
			keeper_in(hours.is_open or watch.phase == WaterWatch.Phase.AWAKE)
		if find_player() == null:
			return
		if not hours.is_open:
			if back_door.is_open():
				_count_stock()
		elif _morning:
			_settle()
	if _player and _player.global_position.distance_squared_to(global_position) < 400.0:
		_run_water(delta)


## The eel going round his tank, and the bamboo spout out front filling,
## tipping and knocking on its stone.
func _run_water(delta: float) -> void:
	var turn := _time * 0.7
	_eel.position = Vector3(TANK_X + cos(turn) * 0.24, TANK_BASE + 1.0 + sin(_time * 0.31) * 0.6, TANK_ZS[1] + sin(turn) * 0.24)
	_eel.rotation = Vector3(sin(_time * 0.9) * 0.25, -turn, sin(_time * 3.0) * 0.12)
	_spout_in -= delta
	if _spout_in <= 0.0:
		_spout_in = _rng.randf_range(7.0, 10.0)
		var tip := _spout.create_tween()
		tip.tween_property(_spout, "rotation:x", -0.5, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tip.tween_interval(0.5)
		tip.tween_property(_spout, "rotation:x", 0.42, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tip.tween_callback(func() -> void: WaterSounds.play(_spout, "spout_knock", -6.0, 14.0))
		if _rng.randf() < 0.6:
			_drip.stream = load("res://assets/audio/ambience/drip_%d.ogg" % _rng.randi_range(1, 4))
			_drip.position = Vector3(_rng.randf_range(-2.0, 2.0), 0.4, _rng.randf_range(1.0, 7.0))
			_drip.play()


func find_player() -> Node3D:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	return _player


## Behind the counter, or in the way of the back door.
func _in_back(who: Node3D) -> bool:
	return AABB(Vector3(-WIDTH / 2.0, -0.5, COUNTER_Z), Vector3(WIDTH, 3.5, DEPTH + 1.3 - COUNTER_Z)).has_point(to_local(who.global_position))


# --- Front --------------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var h := frontage_height
	_wall(batch, -half, OPENING.x, 0.0, h)
	_wall(batch, OPENING.y, half, 0.0, h)
	_wall(batch, OPENING.x, OPENING.y, OPENING_HEIGHT, h)
	# Bamboo lashed up the piers either side.
	for side: float in [-1.0, 1.0]:
		for k in 5:
			var x := side * (3.63 + k * 0.075)
			var top := 3.3 + _rng.randf_range(-0.12, 0.1)
			batch.rod(_bamboo, 0.034, Vector3(x, 0.0, -0.05), Vector3(x, top, -0.05), true)
			for joint in 7:
				batch.cylinder(_bamboo, 0.039, 0.02, Transform3D(Basis.IDENTITY, Vector3(x, 0.3 + joint * 0.44 + (k % 3) * 0.13, -0.05)), false)
		for y: float in [0.6, 1.7, 2.8]:
			batch.box(MegablockKit.flat(Color(0.12, 0.09, 0.05), 0.95), Vector3(0.42, 0.05, 0.09), Transform3D(Basis.IDENTITY, Vector3(side * 3.78, y, -0.05)), false)
	# The curtain, hung just inside the shutter.
	BoozerKit.noren(self, batch, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, OPENING_HEIGHT - 0.06, 0.24)), Vector2(4.2, 0.62), "濁り水処", INDIGO, PALE)


## The board over the shutter, a wave in neon under it, and what's bolted to
## the wall above: his header tank, and a round lit sign.
func _build_fascia(batch: MeshBatch) -> void:
	var iron := FurnitureKit.black_iron()
	batch.bevel_box(_planks, Vector3(WIDTH - 0.3, 1.25, 0.24), Transform3D(Basis.IDENTITY, Vector3(0.0, 4.12, -0.36)), 0.02, false)
	for y: float in [3.47, 4.77]:
		batch.bevel_box(iron, Vector3(WIDTH - 0.16, 0.09, 0.32), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.37)), 0.01, false)
	for x: float in [-3.85, 3.85]:
		batch.bevel_box(iron, Vector3(0.09, 1.36, 0.32), Transform3D(Basis.IDENTITY, Vector3(x, 4.12, -0.37)), 0.01, false)
	for x: float in [-2.9, 0.0, 2.9]:
		batch.rod(iron, 0.03, Vector3(x, 5.4, 0.0), Vector3(x, 4.8, -0.36))
	# Two rolling waves, foot to foot along the board's lower edge.
	var tube := MegablockKit.glow(Color(0.12, 0.62, 0.8), 1.3)
	var steps := 72
	for i in steps:
		var a := _wave(float(i) / steps)
		var b := _wave(float(i + 1) / steps)
		batch.rod(tube, 0.016, a, b)
	# The header tank, on its side in iron straps, weeping rust.
	var lying := Basis(Vector3.BACK, PI / 2.0)
	batch.cylinder(MegablockKit.rusted_metal(), 0.55, 2.5, Transform3D(lying, Vector3(1.9, 6.5, -0.62)), true, false, 20)
	for x: float in [1.0, 2.8]:
		batch.cylinder(iron, 0.575, 0.09, Transform3D(lying, Vector3(x, 6.5, -0.62)), true, false, 20)
		batch.box(iron, Vector3(0.1, 0.12, 1.1), Transform3D(Basis.IDENTITY, Vector3(x, 5.88, -0.55)), false)
	batch.rod(_copper, 0.07, Vector3(2.2, 7.05, -0.62), Vector3(2.2, frontage_height, -0.62))
	batch.rod(_copper, 0.05, Vector3(1.3, 5.95, -0.62), Vector3(1.3, 5.4, -0.62))
	batch.rod(_copper, 0.05, Vector3(1.3, 5.4, -0.62), Vector3(1.3, 5.4, 0.1))
	# The round sign, on an arm.
	var facing := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(iron, 0.84, 0.2, Transform3D(facing, Vector3(-2.45, 6.35, -0.42)), true, false, 32)
	batch.cylinder(MegablockKit.glow(Color(0.1, 0.42, 0.62), 1.0), 0.76, 0.02, Transform3D(facing, Vector3(-2.45, 6.35, -0.53)), true, false, 32)
	batch.rod(iron, 0.04, Vector3(-2.45, 7.1, -0.4), Vector3(-2.45, 7.6, 0.0))


## A point along the neon wave, 0 to 1.
func _wave(t: float) -> Vector3:
	return Vector3(lerpf(-3.7, 3.7, t), 3.49 + 0.05 * sin(t * TAU * 9.0) * (0.6 + 0.4 * sin(t * TAU * 2.0)), -0.555)


func _build_shell(batch: MeshBatch) -> void:
	var x := -WIDTH / 2.0 + SIDE_WALL / 2.0
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, frontage_height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Concrete that never dries, falling to a drain down the middle; boards behind.
	batch.box(BoozerKit.wet_floor(), Vector3(WIDTH - SIDE_WALL, 0.02, COUNTER_Z), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 0.004, COUNTER_Z / 2.0)), false)
	batch.box(MegablockKit.flat(Color(0.012, 0.014, 0.014), 0.4), Vector3(0.3, 0.014, COUNTER_Z - 0.6), Transform3D(Basis.IDENTITY, Vector3(0.3, 0.012, COUNTER_Z / 2.0)), false)
	for k in 45:
		batch.box(FurnitureKit.gunmetal(), Vector3(0.36, 0.014, 0.035), Transform3D(Basis.IDENTITY, Vector3(0.3, 0.02, 0.32 + k * 0.081)), false)
	batch.box(BoozerKit.wood(Color(0.5, 0.48, 0.46), 0.6), Vector3(WIDTH - SIDE_WALL, 0.02, DEPTH - COUNTER_Z), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 0.005, (DEPTH + COUNTER_Z) / 2.0)), false)
	# Tiled to shoulder height, in a bathhouse blue.
	var tile := BoozerKit.tiles(Color(0.2, 0.28, 0.25))
	batch.quad(tile, Vector2(COUNTER_Z - FRONT_WALL, 1.9), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-WIDTH / 2.0 + SIDE_WALL + 0.006, 0.95, (COUNTER_Z + FRONT_WALL) / 2.0)))
	batch.quad(tile, Vector2(COUNTER_Z, 1.9), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(WIDTH / 2.0 - 0.006, 0.95, COUNTER_Z / 2.0)))


## The back wall, with the way out to the corridor and a sign over it.
func _build_back_wall(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var bz := DEPTH + BACK_WALL / 2.0
	var gap := Vector2(BACK_DOOR_X - BACK_DOOR_WIDTH / 2.0, BACK_DOOR_X + BACK_DOOR_WIDTH / 2.0)
	for span: Vector2 in [Vector2(-half, gap.x), Vector2(gap.y, half)]:
		batch.box(_concrete, Vector3(span.y - span.x, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, frontage_height / 2.0, bz)))
	var above := frontage_height - BACK_DOOR_HEIGHT
	batch.box(_concrete, Vector3(BACK_DOOR_WIDTH, above, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT + above / 2.0, bz)))
	batch.box(_planks, Vector3(1.7, 0.4, 0.08), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, 2.95, DEPTH + BACK_WALL + 0.04)), false)
	# Where it all comes from: a pipe that goes up the wall and out of sight.
	batch.rod(_copper, 0.08, Vector3(-3.55, 0.0, DEPTH + BACK_WALL + 0.1), Vector3(-3.55, frontage_height, DEPTH + BACK_WALL + 0.1))


## On the concourse: a stone basin under a bamboo spout, as outside a shrine
## but wetter than holy, and drums waiting to be filled.
func _build_street(batch: MeshBatch) -> void:
	var stone := MegablockKit.flat(Color(0.2, 0.21, 0.2), 0.95)
	var at := Vector3(2.75, 0.0, -1.0)
	batch.cylinder(stone, 0.4, 0.56, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.28, 0.0)), true, true, 9)
	batch.cylinder(stone, 0.46, 0.12, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.55, 0.0)), true, false, 9)
	batch.cylinder(MegablockKit.flat(Color(0.07, 0.12, 0.09), 0.08), 0.34, 0.012, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.612, 0.0)), true, false, 16)
	# A ladle across it.
	batch.rod(_bamboo, 0.012, at + Vector3(-0.42, 0.64, -0.16), at + Vector3(0.22, 0.64, 0.1))
	batch.cylinder(_bamboo, 0.055, 0.08, Transform3D(Basis.IDENTITY, at + Vector3(0.26, 0.65, 0.12)), true, false, 10)
	# The post the spout hangs from, and the stone it knocks on.
	for x: float in [-0.13, 0.13]:
		batch.rod(_bamboo, 0.03, at + Vector3(x, 0.0, 0.55), at + Vector3(x, 1.12, 0.55), true)
	batch.rod(_bamboo, 0.018, at + Vector3(-0.15, 0.98, 0.55), at + Vector3(0.15, 0.98, 0.55), true)
	batch.cylinder(stone, 0.13, 0.62, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.31, 0.78)), true, false, 7)
	# Blue drums by the other pier.
	var drum := FurnitureKit.paint(Color(0.07, 0.17, 0.34))
	for spot: Vector3 in [Vector3(-3.35, 0.45, -0.75), Vector3(-2.7, 0.45, -1.0), Vector3(-3.1, 1.36, -0.85)]:
		batch.cylinder(drum, 0.29, 0.88, Transform3D(Basis.IDENTITY, spot), true, true, 18)
		for y: float in [-0.43, -0.15, 0.15, 0.43]:
			batch.cylinder(drum, 0.305, 0.035, Transform3D(Basis.IDENTITY, spot + Vector3(0.0, y, 0.0)), true, false, 18)


# --- The shop floor --------------------------------------------------------------------

## Three tanks in a row, each supposed to be cleaner than the one before.
func _build_tanks(batch: MeshBatch) -> void:
	var iron := FurnitureKit.black_iron()
	var top := TANK_BASE + TANK_HEIGHT
	batch.box(_concrete, Vector3(1.1, TANK_BASE, 3.4), Transform3D(Basis.IDENTITY, Vector3(3.45, TANK_BASE / 2.0, TANK_ZS[1])))
	batch.add_solid(Vector3(1.1, 3.4, 3.4), Transform3D(Basis.IDENTITY, Vector3(3.45, 1.7, TANK_ZS[1])))
	for i in TANK_ZS.size():
		var z := TANK_ZS[i]
		batch.cylinder(tank_water[i], TANK_RADIUS - 0.03, TANK_HEIGHT * 0.88, Transform3D(Basis.IDENTITY, Vector3(TANK_X, TANK_BASE + TANK_HEIGHT * 0.44, z)), true, false, 24)
		for y: float in [TANK_BASE + 0.05, top - 0.03]:
			batch.cylinder(iron, TANK_RADIUS + 0.04, 0.1, Transform3D(Basis.IDENTITY, Vector3(TANK_X, y, z)), true, false, 24)
		# Sludge, less of it each time.
		batch.cylinder(MegablockKit.flat(Color(0.09, 0.07, 0.04), 1.0), TANK_RADIUS - 0.02, 0.34 - i * 0.12, Transform3D(Basis.IDENTITY, Vector3(TANK_X, TANK_BASE + 0.1 + (0.34 - i * 0.12) / 2.0, z)), true, false, 24)
		# Over the top to the next one, by way of a filter that was once a hat.
		batch.rod(_copper, 0.045, Vector3(TANK_X, top, z), Vector3(TANK_X, top + 0.35, z))
		if i < 2:
			batch.rod(_copper, 0.045, Vector3(TANK_X, top + 0.35, z), Vector3(TANK_X, top + 0.35, TANK_ZS[i + 1]))
			batch.cylinder(FurnitureKit.cloth(Color(0.4, 0.36, 0.26)), 0.13, 0.26, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(TANK_X, top + 0.35, (z + TANK_ZS[i + 1]) / 2.0)), true, false, 14)
		batch.box(_planks, Vector3(0.03, 0.26, 0.5), Transform3D(Basis.IDENTITY, Vector3(2.885, 0.24, z)), false)


func _build_glass() -> void:
	var batch := MeshBatch.new()
	for z in TANK_ZS:
		batch.cylinder(BoozerKit.clear_glass(), TANK_RADIUS, TANK_HEIGHT, Transform3D(Basis.IDENTITY, Vector3(TANK_X, TANK_BASE + TANK_HEIGHT / 2.0, z)), false, false, 24)
	batch.build(self, "Glass", false)
	# What's growing on the inside of it.
	var slime := GrimeMaterials.decal("water_slime").duplicate() as StandardMaterial3D
	slime.cull_mode = BaseMaterial3D.CULL_DISABLED
	slime.uv1_scale = Vector3(1.0, 2.0, 1.0)
	for i in 3:
		var film := CylinderMesh.new()
		film.top_radius = TANK_RADIUS - 0.012
		film.bottom_radius = film.top_radius
		film.height = TANK_HEIGHT - 0.1
		film.cap_top = false
		film.cap_bottom = false
		film.radial_segments = 24
		film.material = slime
		var ring := MeshInstance3D.new()
		ring.name = "Slime"
		ring.mesh = film
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = Vector3(TANK_X, TANK_BASE + TANK_HEIGHT / 2.0, TANK_ZS[i])
		ring.rotation.y = i * 2.1
		add_child(ring)


## Damp, and what comes of it: mould up the walls, rust down them, puddles,
## pots under the drips, and everything he's been meaning to throw out.
func _build_filth() -> void:
	var left := -WIDTH / 2.0 + SIDE_WALL + 0.007
	var right := WIDTH / 2.0 - 0.007
	var out_back := DEPTH + BACK_WALL
	# A tide line all the way round.
	for z: float in [1.6, 3.0, 5.4, 7.2]:
		GrimeKit.decal(self, "water_mould", Vector3(left, 0.6, z), Vector2(2.5, 1.2), 90.0, true)
		GrimeKit.decal(self, "water_mould", Vector3(right, 0.6 if z > COUNTER_Z else 1.0, z), Vector2(2.5, 1.2), -90.0, true)
	for x: float in [-0.3, 2.2]:
		GrimeKit.decal(self, "water_mould", Vector3(x, 0.6, DEPTH), Vector2(2.5, 1.2), 180.0, true)
	GrimeKit.decal(self, "water_mould", Vector3(-0.4, 0.55, out_back), Vector2(2.6, 1.1), 0.0, true)
	# Down the walls: kind, where, size, and which way it faces.
	for stain: Array in [
		["leak", Vector3(left, 2.9, 1.7), Vector2(2.0, 1.9), 90.0],
		["rust_streak", Vector3(left, 2.6, 3.4), Vector2(1.0, 2.2), 90.0],
		["leak", Vector3(left, 2.9, 6.6), Vector2(2.4, 1.9), 90.0],
		["rust_streak", Vector3(right, 3.0, 1.5), Vector2(1.4, 1.7), -90.0],
		["leak", Vector3(right, 2.9, 2.9), Vector2(2.2, 1.9), -90.0],
		["leak", Vector3(right, 3.2, 6.9), Vector2(2.4, 1.4), -90.0],
		["leak", Vector3(1.9, 2.9, DEPTH), Vector2(2.4, 2.0), 180.0],
		["rust_streak", Vector3(0.3, 2.9, DEPTH), Vector2(1.3, 2.0), 180.0],
		["leak", Vector3(-1.2, 3.2, DEPTH), Vector2(1.8, 1.4), 180.0],
		# Outside: under the header tank and round the back.
		["rust_streak", Vector3(1.7, 5.45, 0.0), Vector2(1.8, 1.3), 180.0],
		["leak", Vector3(-2.45, 5.2, 0.0), Vector2(1.8, 1.0), 180.0],
		["leak", Vector3(0.2, 6.6, 0.0), Vector2(2.6, 3.0), 180.0],
		["leak", Vector3(BACK_DOOR_X + 0.2, 3.9, out_back), Vector2(2.4, 1.6), 0.0],
		# Somebody's keeping count of the customers, and somebody remembers.
		["water_odds", Vector3(-0.75, 1.95, DEPTH), Vector2(1.15, 0.82), 180.0],
		["water_free", Vector3(0.35, 1.55, out_back), Vector2(1.5, 2.05), 0.0],
	]:
		GrimeKit.decal(self, stain[0], stain[1], stain[2], stain[3], true)
	# Underfoot.
	for stain: Array in [
		["puddle", Vector2(-1.6, 1.5), Vector2(2.6, 1.7), 20.0],
		["puddle", Vector2(1.8, 2.7), Vector2(1.9, 1.3), 100.0],
		["dirt", Vector2(0.2, 2.3), Vector2(4.2, 3.4), 65.0],
		["dirt", Vector2(-2.4, 3.0), Vector2(2.6, 2.0), 10.0],
		["oil", Vector2(2.2, 0.9), Vector2(1.2, 1.0), 0.0],
		["puddle", Vector2(-2.0, 6.9), Vector2(2.0, 1.6), 40.0],
		["dirt", Vector2(0.6, 5.4), Vector2(3.6, 1.6), 0.0],
		["dirt", Vector2(1.9, 7.8), Vector2(2.6, 1.6), 30.0],
		["puddle", Vector2(1.5, -1.2), Vector2(2.6, 1.6), 10.0],
		["dirt", Vector2(-1.5, -0.9), Vector2(3.4, 1.6), 0.0],
		["puddle", Vector2(-3.0, out_back + 0.8), Vector2(1.8, 1.2), 15.0],
	]:
		var spot: Vector2 = stain[1]
		GrimeKit.decal(self, stain[0], Vector3(spot.x, 0.026, spot.y), stain[2], stain[3])
	GrimeKit.litter(self, Vector3(-1.4, 0.03, 2.2), 1.9, 16, 6)
	GrimeKit.litter(self, Vector3(1.0, 0.02, -1.4), 2.4, 18, 7)
	GrimeKit.litter(self, Vector3(1.2, 0.03, 7.6), 1.4, 12, 8)
	# Pots for the drips, bin bags, and a tyre for no reason he can remember.
	for thing: Array in [
		["pot_enamel_01", Vector3(-2.75, 0.02, 1.0), 40.0],
		["pot_enamel_01", Vector3(2.3, 0.02, 3.55), 160.0],
		["pot_enamel_01", Vector3(1.75, 0.02, 5.15), 260.0],
		["trashbag", Vector3(-3.55, 0.0, -1.35), 20.0],
		["trashbag", Vector3(-2.35, 0.0, -0.55), 130.0],
		["cardboard_box_01", Vector3(-2.55, 0.0, -1.5), 35.0],
		["trashbag", Vector3(3.55, 0.0, -0.5), 75.0],
		["old_tyre", Vector3(3.5, 0.0, 5.3), 0.0],
		["cardboard_box_01", Vector3(3.45, 0.0, 6.0), 15.0],
		["trashbag", Vector3(-3.3, 0.0, 6.1), 200.0],
		["russian_food_cans_01", Vector3(0.75, COUNTER_HEIGHT, COUNTER_Z + 0.12), 40.0],
		["rusted_wheel_rim_01", Vector3(-0.9, 0.0, out_back + 0.35), 0.0],
	]:
		GrimeKit.model(self, thing[0], thing[1], thing[2], 1.0, false)
	# Wiring, all of it live, some of it wet.
	GrimeKit.cable_run(self, Vector3(-3.6, 3.6, 0.6), Vector3(3.8, 3.5, 3.9), 0.5, 4)
	GrimeKit.cable_run(self, Vector3(-3.6, 3.5, 5.0), Vector3(3.8, 3.7, 8.2), 0.45, 3)
	GrimeKit.cable_run(self, Vector3(-3.9, 5.3, -0.1), Vector3(3.8, 5.7, -0.12), 0.35, 3)
	# Every joint's been mended, and not one of them properly.
	var batch := MeshBatch.new()
	var tape := MegablockKit.flat(Color(0.2, 0.2, 0.19), 0.7)
	var rag := FurnitureKit.cloth(Color(0.26, 0.19, 0.13))
	for k in 5:
		var at := Vector3(-3.3 + k * 1.35, INSIDE_HEIGHT - 0.25 - (k % 2) * 0.16, 2.5 + (k * 7 % 5) * 0.9)
		batch.cylinder(tape if k % 2 == 0 else rag, 0.085, 0.24, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 + 0.08), at), true, false, 10)
	for k in 4:
		batch.cylinder(tape if k % 2 == 0 else rag, 0.063, 0.14, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-2.75 + k * 0.62, 1.72, COUNTER_Z)), true, false, 10)
	# Tiles that have come off.
	var bare := MegablockKit.flat(Color(0.06, 0.055, 0.045), 1.0)
	for k in 18:
		var spot := Vector3(left if k % 2 == 0 else right, 0.375 + _rng.randi_range(0, 9) * 0.15, 0.525 + _rng.randi_range(0, 22) * 0.15)
		batch.box(bare, Vector3(0.006, 0.145, 0.145), Transform3D(Basis.IDENTITY, spot), false)
	# The hose, coiled behind the counter.
	var rubber := MegablockKit.flat(Color(0.12, 0.05, 0.035), 0.7)
	for turn in 4:
		var hub := Vector3(-0.35 + turn * 0.02, 0.62, COUNTER_Z + 0.31 + turn * 0.03)
		var reach := 0.24 + turn * 0.018
		for i in 14:
			var a := TAU * i / 14.0
			var b := TAU * (i + 1) / 14.0
			batch.rod(rubber, 0.021, hub + Vector3(cos(a), sin(a), 0.0) * reach, hub + Vector3(cos(b), sin(b), 0.0) * reach, true)
	batch.build(self, "Mended", false)


## One of the hand-painted boards (tools/water/grime.py), facing +Z turned by
## `rot_y_deg`. `lit` is how much it glows by itself.
func _painted(file: String, pos: Vector3, size: Vector2, rot_y_deg: float, lit := 0.0) -> MeshInstance3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(GrimeMaterials.DECALS + file + ".jpg")
	paint.roughness = 0.75
	if lit > 0.0:
		paint.emission_enabled = true
		paint.emission_texture = paint.albedo_texture
		paint.emission_energy_multiplier = lit
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paint
	var board := MeshInstance3D.new()
	board.name = file.to_pascal_case()
	board.mesh = quad
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board.position = pos
	board.rotation_degrees.y = rot_y_deg
	add_child(board)
	return board


## Unagi. He lives in number two. He's part of the process.
func _build_eel() -> void:
	_eel = Node3D.new()
	_eel.name = "Unagi"
	add_child(_eel)
	var batch := MeshBatch.new()
	var skin := MegablockKit.flat(Color(0.02, 0.03, 0.02), 0.3)
	# Curved to the glass, pressed up against it so he shows.
	var last := Vector3.ZERO
	for i in 15:
		var a := (i - 7) * 0.16
		var p := Vector3(cos(a) * 0.17, sin(i * 0.8) * 0.03, sin(a) * 0.38)
		if i > 0:
			batch.rod(skin, 0.012 + 0.03 * sin(PI * minf(i / 11.0, 1.0)), last, p, true)
		last = p
	batch.build(_eel, "Body", false)


## Down the other wall: bottles that have all been something else, on steel
## shelves, with jerrycans underneath.
func _build_bottle_wall(batch: MeshBatch) -> void:
	var x := -WIDTH / 2.0 + SIDE_WALL + 0.22
	var tints: Array[Color] = [Color(0.3, 0.2, 0.08), Color(0.12, 0.25, 0.12), Color(0.12, 0.3, 0.34), Color(0.36, 0.3, 0.14), Color(0.1, 0.18, 0.3)]
	var paper := MegablockKit.flat(Color(0.74, 0.72, 0.6), 0.95)
	for y: float in [0.75, 1.25, 1.75, 2.25]:
		batch.box(FurnitureKit.steel(), Vector3(0.42, 0.035, 2.3), Transform3D(Basis.IDENTITY, Vector3(x, y, 1.8)), false)
		var z := 0.74
		while z < 2.88:
			if _rng.randf() > 0.1:
				var h := _rng.randf_range(0.18, 0.3)
				var r := _rng.randf_range(0.035, 0.055)
				var spot := Vector3(x + _rng.randf_range(-0.02, 0.1), y + 0.018, z)
				var glass := MegablockKit.flat(tints[_rng.randi() % tints.size()], 0.15)
				batch.cylinder(glass, r, h, Transform3D(Basis.IDENTITY, spot + Vector3.UP * h / 2.0), true, false, 9)
				batch.cylinder(glass, r * 0.4, 0.07, Transform3D(Basis.IDENTITY, spot + Vector3.UP * (h + 0.03)), true, false, 7)
				batch.cylinder(paper, r + 0.002, h * 0.4, Transform3D(Basis.IDENTITY, spot + Vector3.UP * h * 0.45), false, false, 9)
			z += _rng.randf_range(0.12, 0.16)
	for z: float in [0.68, 2.92]:
		for px: float in [x - 0.19, x + 0.19]:
			batch.box(FurnitureKit.gunmetal(), Vector3(0.035, 2.5, 0.035), Transform3D(Basis.IDENTITY, Vector3(px, 1.25, z)), false)
	batch.add_solid(Vector3(0.46, 2.5, 2.4), Transform3D(Basis.IDENTITY, Vector3(x, 1.25, 1.8)))
	for k in 4:
		GrimeKit.model(self, "plastic_jerrycan", Vector3(x, 0.0, 0.95 + k * 0.55), 90.0 + _rng.randf_range(-12.0, 12.0), 1.0, false)


## Copper, over everything, going everywhere, some of it dripping.
func _build_pipes(batch: MeshBatch) -> void:
	for k in 5:
		var y := INSIDE_HEIGHT - 0.25 - (k % 2) * 0.16
		var x := -3.3 + k * 1.35
		batch.rod(_copper, 0.045 + 0.012 * (k % 3), Vector3(x, y, FRONT_WALL), Vector3(x, y, DEPTH))
		batch.cylinder(BoozerKit.brass(), 0.085, 0.1, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, y, 1.2 + k * 0.6)))
	for z: float in [1.4, 3.4, 6.2]:
		batch.rod(_copper, 0.05, Vector3(-3.6, INSIDE_HEIGHT - 0.55, z), Vector3(3.9, INSIDE_HEIGHT - 0.55, z))
	# The run that bursts, and down the wall to its valve.
	batch.rod(_copper, 0.055, Vector3(-3.6, BURST.y, BURST.z), Vector3(TANK_X, BURST.y, BURST.z))
	batch.cylinder(MegablockKit.rusted_metal(), 0.095, 0.2, Transform3D(Basis(Vector3.BACK, PI / 2.0), BURST))
	batch.rod(_copper, 0.055, Vector3(-3.6, BURST.y, BURST.z), Vector3(-3.6, BURST.y, VALVE.z))
	batch.rod(_copper, 0.055, Vector3(-3.6, BURST.y, VALVE.z), Vector3(-3.6, 0.0, VALVE.z))
	hand_wheel(batch, FurnitureKit.paint(Color(0.55, 0.08, 0.05)), Transform3D(Basis(Vector3.BACK, PI / 2.0), VALVE + Vector3(0.12, 0.0, 0.0)), 0.14)


## A valve's hand wheel, its axle along `xform`'s Y.
static func hand_wheel(batch: MeshBatch, paint: Material, xform: Transform3D, radius: float) -> void:
	for i in 14:
		var a := TAU * i / 14.0
		var b := TAU * (i + 1) / 14.0
		batch.rod(paint, 0.014, xform * (Vector3(cos(a), 0.0, sin(a)) * radius), xform * (Vector3(cos(b), 0.0, sin(b)) * radius))
	for i in 2:
		var out := Vector3(cos(i * PI / 2.0), 0.0, sin(i * PI / 2.0)) * radius
		batch.rod(paint, 0.01, xform * out, xform * -out)
	batch.cylinder(BoozerKit.brass(), 0.028, 0.1, xform)


## The counter, what's left of a wave paper on the front, with a row of taps over it.
func _build_counter(batch: MeshBatch) -> void:
	var left := -WIDTH / 2.0 + SIDE_WALL
	var right := WIDTH / 2.0
	var width := right - left
	var cx := (left + right) / 2.0
	batch.box(_planks, Vector3(width, COUNTER_HEIGHT - 0.06, 0.55), Transform3D(Basis.IDENTITY, Vector3(cx, (COUNTER_HEIGHT - 0.06) / 2.0, COUNTER_Z)))
	batch.box(BoozerKit.wood(Color(0.55, 0.48, 0.4), 0.7), Vector3(width, 0.06, 0.74), Transform3D(Basis.IDENTITY, Vector3(cx, COUNTER_HEIGHT - 0.03, COUNTER_Z)), false)
	var panel := Vector2(width - 1.5, 0.76)
	_painted("water_panel", Vector3(cx - 0.4, 0.5, COUNTER_Z - 0.283), panel, 180.0)
	# Nobody gets over it.
	batch.add_solid(Vector3(width, INSIDE_HEIGHT - COUNTER_HEIGHT, 0.12), Transform3D(Basis.IDENTITY, Vector3(cx, (INSIDE_HEIGHT + COUNTER_HEIGHT) / 2.0, COUNTER_Z)))
	# Taps along the left of it, each with its tin cup on a chain.
	var brass := BoozerKit.brass()
	batch.rod(_copper, 0.045, Vector3(-3.5, 1.72, COUNTER_Z), Vector3(-0.3, 1.72, COUNTER_Z), true)
	for x: float in [-3.4, -0.4]:
		batch.rod(_copper, 0.04, Vector3(x, COUNTER_HEIGHT, COUNTER_Z), Vector3(x, 1.72, COUNTER_Z))
	for k in 5:
		var x := -3.0 + k * 0.56
		batch.rod(brass, 0.024, Vector3(x, 1.72, COUNTER_Z), Vector3(x, 1.68, COUNTER_Z - 0.2))
		batch.rod(brass, 0.022, Vector3(x, 1.69, COUNTER_Z - 0.2), Vector3(x, 1.52, COUNTER_Z - 0.2), true)
		batch.rod(FurnitureKit.paint([Color(0.6, 0.08, 0.05), Color(0.08, 0.25, 0.5)][k % 2]), 0.014, Vector3(x - 0.06, 1.79, COUNTER_Z - 0.09), Vector3(x + 0.06, 1.79, COUNTER_Z - 0.09), true)
		batch.cylinder(FurnitureKit.bright_metal(), 0.045, 0.09, Transform3D(Basis.IDENTITY, Vector3(x + 0.03, COUNTER_HEIGHT + 0.045, COUNTER_Z - 0.2)))
	# A lit board across the top, over the slips with the prices on.
	batch.box(FurnitureKit.black_iron(), Vector3(width, 0.52, 0.16), Transform3D(Basis.IDENTITY, Vector3(cx, 2.85, COUNTER_Z)), false)
	_painted("water_board", Vector3(cx, 2.85, COUNTER_Z - 0.09), Vector2(width - 0.4, 0.44), 180.0, 0.85)


# --- The back room ------------------------------------------------------------------------

func _build_back_room(batch: MeshBatch) -> void:
	var back := DEPTH
	var iron := FurnitureKit.black_iron()
	# A cedar tub in the middle of the floor. It's where "recycled" happens.
	batch.cylinder(BoozerKit.wood(Color(0.95, 0.85, 0.72)), TUB_RADIUS, 0.85, Transform3D(Basis.IDENTITY, TUB + Vector3(0.0, 0.425, 0.0)), true, true, 24)
	batch.cylinder(MegablockKit.flat(Color(0.2, 0.2, 0.1), 0.06), TUB_RADIUS - 0.07, 0.02, Transform3D(Basis.IDENTITY, TUB + Vector3(0.0, 0.855, 0.0)), true, false, 24)
	for y: float in [0.18, 0.66]:
		batch.cylinder(_copper, TUB_RADIUS + 0.015, 0.05, Transform3D(Basis.IDENTITY, TUB + Vector3(0.0, y, 0.0)), false, false, 24)
	batch.rod(_copper, 0.05, TUB + Vector3(0.0, 0.9, 0.0), Vector3(TUB.x, INSIDE_HEIGHT - 0.4, TUB.z))
	# The bunk over the shelves, with a ladder up to it.
	batch.box(BoozerKit.wood(Color(0.75, 0.68, 0.6)), Vector3(1.4, 0.1, 2.8), Transform3D(Basis.IDENTITY, Vector3(3.3, LOFT_Y, back - 1.4)))
	for z: float in [back - 2.75, back - 0.05]:
		batch.box(iron, Vector3(0.08, LOFT_Y, 0.08), Transform3D(Basis.IDENTITY, Vector3(2.64, LOFT_Y / 2.0, z)), false)
	batch.box(FurnitureKit.cloth(Color(0.55, 0.52, 0.42)), Vector3(0.95, 0.12, 2.1), Transform3D(Basis.IDENTITY, Vector3(3.4, LOFT_Y + 0.11, back - 1.2)), false)
	for px: float in [2.72, 3.12]:
		batch.rod(_bamboo, 0.03, Vector3(px, 0.0, back - 3.15), Vector3(px, LOFT_Y + 0.5, back - 2.8), true)
	for k in 7:
		var t := (k + 0.7) / 8.0
		var z := lerpf(back - 3.15, back - 2.8, t)
		batch.rod(_bamboo, 0.02, Vector3(2.7, t * (LOFT_Y + 0.5), z), Vector3(3.14, t * (LOFT_Y + 0.5), z))
	# Under it, what he's filled for tomorrow.
	for y: float in [0.35, 0.95, 1.55]:
		batch.box(FurnitureKit.steel(), Vector3(0.5, 0.04, 1.3), Transform3D(Basis.IDENTITY, Vector3(3.7, y, back - 0.75)), false)
		for k in 8:
			var h := _rng.randf_range(0.2, 0.3)
			batch.cylinder(MegablockKit.flat([Color(0.3, 0.2, 0.08), Color(0.12, 0.25, 0.12), Color(0.1, 0.28, 0.34)][_rng.randi() % 3], 0.15), 0.05, h, Transform3D(Basis.IDENTITY, Vector3(3.62 + (k % 2) * 0.14, y + 0.02 + h / 2.0, back - 1.3 + k * 0.155)), true, false, 9)
	batch.add_solid(Vector3(0.5, 1.7, 1.3), Transform3D(Basis.IDENTITY, Vector3(3.7, 0.85, back - 0.75)))
	# The main he's on: far too good a pipe for this room.
	var white := FurnitureKit.paint(Color(0.72, 0.75, 0.73))
	batch.rod(white, 0.11, Vector3(-3.55, 0.0, 7.15), Vector3(-3.55, INSIDE_HEIGHT, 7.15))
	for y: float in [0.5, 2.2, 3.6]:
		batch.cylinder(BoozerKit.brass(), 0.15, 0.07, Transform3D(Basis.IDENTITY, Vector3(-3.55, y, 7.15)), true, false, 16)
	batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.8), 0.05, Vector3(-3.55, 1.75, 7.1), Vector3(-3.5, 1.9, 6.4))
	batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.8), 0.05, Vector3(-3.5, 1.9, 6.4), Vector3(-3.3, INSIDE_HEIGHT - 0.55, 6.2))
	# The kettle he boils tea in, on its stove by the counter.
	batch.box(iron, Vector3(0.6, 0.7, 0.5), Transform3D(Basis.IDENTITY, Vector3(-3.35, 0.35, 5.2)))
	batch.box(MegablockKit.glow(Color(1.0, 0.35, 0.08), 1.6), Vector3(0.01, 0.12, 0.3), Transform3D(Basis.IDENTITY, Vector3(-3.045, 0.3, 5.2)), false)
	GrimeKit.model(self, "pot_enamel_01", Vector3(-3.35, 0.7, 5.2), 40.0, 1.0, false)


func _build_stashes() -> void:
	till = _stash("till", Vector3(2.35, 0.0, COUNTER_Z + 0.75), {Traders.KIN: TILL}, "A biscuit tin with a slot cut in the lid. 水代, water money, painted round it. It's damp inside, like everything else.", true, 1)
	# It was white once.
	var register := GrimeKit.model(self, "CashRegister_01", Vector3(2.35, COUNTER_HEIGHT, COUNTER_Z + 0.08), 0.0, 1.0, false)
	for part: MeshInstance3D in register.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var skin := part.get_active_material(i).duplicate() as BaseMaterial3D
			skin.albedo_color = Color(0.4, 0.36, 0.26)
			part.set_surface_override_material(i, skin)
	shelves = _stash("water shelves", Vector3(3.2, 0.0, DEPTH - 0.8), {}, "Tomorrow's water, filled and corked. Every bottle has been at least two other bottles.")
	toolbox = _stash("tool chest", Vector3(1.75, 0.0, DEPTH - 0.45), TOOLBOX.duplicate(), "Everything you'd need to get into a pipe that isn't yours, and to get out again quickly.", true, 1)
	GrimeKit.model(self, "metal_tool_chest", Vector3(1.75, 0.0, DEPTH - 0.32), 180.0)


func _stash(label: String, pos: Vector3, contents: Dictionary, description: String, locked := false, lock_level := 1) -> Stash:
	var stash := Stash.new()
	stash.name = label.to_pascal_case()
	stash.label = label
	stash.contents = contents
	stash.description = description
	stash.locked = locked
	stash.lock_level = lock_level
	stash.position = pos
	stash.monitorable = false
	add_child(stash)
	return stash


func _build_back_door() -> void:
	back_door = WaterBackDoor.new()
	back_door.name = "BackDoor"
	back_door.position = Vector3(BACK_DOOR_X, 0.0, DEPTH + BACK_WALL / 2.0)
	back_door.rotation.y = PI
	add_child(back_door)
	GrimeKit.model(self, "caged_hanging_light", Vector3(BACK_DOOR_X + 1.1, 2.6, DEPTH + BACK_WALL + 0.2), 0.0, 1.0, false)


func _build_watch() -> void:
	watch = WaterWatch.new()
	watch.name = "Watch"
	watch.shop = self
	watch.room = AABB(Vector3(-WIDTH / 2.0, -0.5, COUNTER_Z), Vector3(WIDTH, 4.0, DEPTH - COUNTER_Z))
	watch.woken.connect(_on_woken)
	add_child(watch)
	var stopcock := WaterStopcock.new()
	stopcock.name = "Stopcock"
	stopcock.position = Vector3(-3.4, 1.3, 7.15)
	stopcock.rotation.y = PI / 2.0
	stopcock.watch = watch
	add_child(stopcock)
	watch.stopcock = stopcock
	# Him, under a blanket.
	_sleeper = Node3D.new()
	_sleeper.name = "Sleeper"
	_sleeper.visible = false
	add_child(_sleeper)
	var batch := MeshBatch.new()
	var blanket := FurnitureKit.cloth(Color(0.12, 0.17, 0.32))
	var lying := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(blanket, 0.24, 1.15, Transform3D(lying, Vector3(3.4, LOFT_Y + 0.27, DEPTH - 1.35)), true, false, 14)
	batch.cylinder(blanket, 0.17, 0.5, Transform3D(lying, Vector3(3.4, LOFT_Y + 0.24, DEPTH - 0.6)), true, false, 14)
	batch.build(_sleeper, "Blanket", false)


# --- Signs and lights ------------------------------------------------------------------------

## The bamboo pipe out front. Fills, tips, knocks, over and over.
func _build_spout() -> void:
	_spout = Node3D.new()
	_spout.name = "Spout"
	_spout.position = Vector3(2.75, 0.98, -0.45)
	_spout.rotation.x = 0.42
	add_child(_spout)
	var batch := MeshBatch.new()
	batch.rod(_bamboo, 0.045, Vector3(0.0, 0.0, -0.42), Vector3(0.0, 0.0, 0.36), true)
	for z: float in [-0.2, 0.1]:
		batch.cylinder(_bamboo, 0.052, 0.025, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.0, z)), false)
	batch.build(_spout, "Bamboo", false)


func _build_signs() -> void:
	# Painted by hand over the old sign: 濁り水, NIGORI MIZU, 再生水 直取り水 麦茶.
	_painted("water_sign", Vector3(0.0, 4.12, -0.486), Vector2(WIDTH - 0.42, 1.16), 180.0, 0.4).name = "ShopSign"
	BoozerKit.lettering(self, "水", Vector3(-2.45, 6.35, -0.55), 180.0, 1.05, PALE, true)
	BoozerKit.neon(self, "一杯一金", Vector3(-0.55, 5.95, -0.06), 180.0, 0.36, Color(0.25, 0.9, 1.0), true)
	# 裏口: back door.
	_painted("water_back", Vector3(BACK_DOOR_X, 2.95, DEPTH + BACK_WALL + 0.085), Vector2(1.7, 0.4), 0.0, 0.15)
	# One of the lanterns still works.
	BoozerKit.lantern(self, Vector3(-2.2, 3.36, -0.72), 0.62, Color(0.05, 0.07, 0.08), "水", 180.0)
	BoozerKit.lantern(self, Vector3(2.2, 3.36, -0.72), 0.62, Color(0.2, 0.55, 0.85), "水", 180.0)
	# Inside: the tanks are 一番, 二番, 三番 (one, two, three), and the lit board
	# says 飲めます。たぶん。 (you can drink it, probably).
	for i in 3:
		GrimeKit.decal(self, "water_tank_%d" % (i + 1), Vector3(2.87, 0.24, TANK_ZS[i]), Vector2(0.46, 0.24), -90.0, true)
	var notice := GrimeKit.decal(self, "water_notice", Vector3(1.45, COUNTER_HEIGHT + 0.13, COUNTER_Z - 0.22), Vector2(0.68, 0.28), 180.0, true)
	notice.rotation_degrees.z = 4.0
	var batch := MeshBatch.new()
	batch.box(MegablockKit.flat(Color(0.2, 0.14, 0.08), 0.95), Vector3(0.6, 0.21, 0.01), Transform3D(notice.basis, notice.position + Vector3(0.0, 0.0, 0.012)), false)
	var tones: Array[Color] = [Color(0.5, 0.47, 0.32), Color(0.38, 0.44, 0.4), Color(0.52, 0.42, 0.24)]
	for k in 4:
		BoozerKit.slip(self, batch, Vector3(1.9 + k * 0.2, 2.3, COUNTER_Z - 0.03), 180.0, ["再生水", "直取り", "麦茶", "大瓶"][k], tones[k % 3])
	batch.build(self, "Slips", false)


func _build_lights() -> void:
	_day_lights.append(_lamp("ShopLight", Vector3(-0.8, 3.0, 1.9), Color(0.92, 0.86, 0.5), 2.5, 7.0))
	# It's wired up through the same wet wall as everything else.
	PracticalLight.make(_day_lights[0], PracticalLight.Kind.FLUORESCENT)
	_day_lights.append(_lamp("CounterLight", Vector3(0.9, 2.5, 3.3), Color(1.0, 0.85, 0.65), 0.8, 4.0))
	_day_lights.append(_lamp("BackLight", Vector3(0.0, 3.0, 6.2), WARM, 2.0, 6.0))
	# The tanks light themselves, night and day.
	_lamp("TankGlow", Vector3(2.4, 1.6, 2.1), MURK, 1.6, 4.0)
	_lamp("StoveGlow", Vector3(-2.7, 0.6, 5.3), Color(1.0, 0.45, 0.15), 1.4, 5.0)
	# He's not one for the dark: a lantern under his bunk, left lit all night.
	# Enough to see the cords by.
	_lamp("NightLight", Vector3(2.1, 1.75, 6.3), Color(1.0, 0.62, 0.3), 1.9, 6.5)
	BoozerKit.lantern(self, Vector3(2.45, 1.85, DEPTH - 2.75), 0.34, Color(0.95, 0.55, 0.2), "水", -90.0)
	_lamp("SignLight", Vector3(0.0, 4.7, -2.0), Color(0.5, 0.85, 1.0), 1.6, 6.5)
	for at: Vector3 in [Vector3(-0.8, 3.2, 1.9), Vector3(1.2, 3.5, 3.2)]:
		var batch := MeshBatch.new()
		batch.rod(FurnitureKit.black_iron(), 0.01, Vector3(at.x, INSIDE_HEIGHT, at.z), at)
		batch.cylinder(MegablockKit.glow(WARM, 2.6), 0.05, 0.1, Transform3D(Basis.IDENTITY, at))
		batch.build(self, "Bulb", false)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15
	add_child(light)
	return light


# --- Shimizu and his hours -------------------------------------------------------------------

func _place_keeper() -> void:
	var spot := Townsfolk.add_spot(self, "water", Vector3(1.0, 0.05, COUNTER_Z + 0.8), Vector3(0.4, 1.6, 1.0))
	spot.set_meta("customers", to_global(Vector3(1.0, 1.6, COUNTER_Z - 0.9)))
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, COUNTER_Z - FRONT_WALL)), Vector3(0.0, 0.0, -1.4), Vector3(0.0, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "water_counter", Vector3(0.2, 0.0, COUNTER_Z - 0.85), Vector3(1.0, 1.5, COUNTER_Z + 0.8))


func _build_hours() -> void:
	var shutter := RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = SHUTTER_WIDTH
	shutter.height = SHUTTER_HEIGHT
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Shut for curfew. Something in there drips, and somebody snores. There'll be a back door, on the service corridor."
	shutter.position = Vector3(0.0, 0.0, -0.16)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = TRADER
	hours.hurry_message = "\"Curfew! Everybody out. If you're still thirsty, dream about it.\""
	hours.shutters = [shutter]
	hours.keep_clear = AABB(Vector3(-WIDTH / 2.0, -1.0, -1.0), Vector3(WIDTH, 4.0, COUNTER_Z + 1.0))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))

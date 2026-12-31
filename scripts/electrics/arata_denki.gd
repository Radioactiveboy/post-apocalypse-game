class_name ArataDenki
extends Node3D
## Arata Denki (アラタ電気): Jiro Arata's electrical shop, round the corner
## from the sleep pods. Batteries, fuses, coils, boards and dead radios, sold
## through a mesh over the counter (Traders, "electrics"). Built like the
## other single units (the node on the front line, centred, concourse toward
## -Z, the unit running back to +Z).
##
## It keeps the hive's hours: at curfew the shutter comes down over the whole
## front (ShopHours) and Arata goes home.
##
## It can be robbed two ways:
##  - By night, through the back door on the service corridor (ArataBackDoor):
##    pick it, get to the alarm box or be quick, mind the live strips on the
##    floor (ArataAlarm), and what's in the till, the drawers and the cabinet
##    is yours. If the alarm rings, two Kings come running (AlarmThug) and a
##    camera has your face. Whatever happens, he welds the door afterwards.
##  - By day, to his face, in conversation (ArataLines). He has a switch
##    under the counter and a steel mat in front of it, and Dozer next door.
##
## If he knows it was you he won't serve you until you've paid for it.
##
## DialogueState flags: "electrics_barred" (he knows, and you're not
## welcome), "electrics_robbed" (goods went in the night), "electrics_forced"
## (the door did, but nothing went), "electrics_told" (he's told you about
## it), "electrics_stuckup" (you've robbed him to his face).

const GROUP := "arata_denki"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 1
const SLOT := 7
const TRADER := "electrics"
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
const DOOR := Vector2(-3.1, -1.7)
const DOOR_HEIGHT := 2.5
const WINDOW := Vector2(-1.1, 3.3)
const WINDOW_Y := Vector2(0.7, 2.5)
const SHUTTER_WIDTH := 7.2
const SHUTTER_HEIGHT := 2.75
const COUNTER_Z := 4.35
const COUNTER_HEIGHT := 1.02
const MESH_TOP := 2.7
## The hole in the mesh he serves through.
const HATCH := Vector2(0.1, 1.2)
const HATCH_TOP := 1.75
const BACK_DOOR_X := -2.4
const BACK_DOOR_WIDTH := 1.7
const BACK_DOOR_FRAME := 1.3
const BACK_DOOR_HEIGHT := 2.35

## What's kept where after hours; anything else he stocks is in the cabinet.
const DRAWER_GOODS: Array[String] = ["batteries", "fuse_pack", "copper_coil"]
const TILL := 46
const MAT_SHOCK := 32.0
## What it does to how people think of you, once it's known, and to your soul.
const STANDING := -15
const SQUARE_STANDING := 8
const BURGLARY_KARMA := -5
const STICK_UP_KARMA := -8
## Where the Kings come from, and where they wait, in the shop's space.
const CREW_START := Vector3(-19.0, 0.0, 10.4)
const CREW_HOME := Vector3(-4.5, 0.0, 10.4)
## Seconds from the siren to them setting off down the corridor.
const CREW_DELAY := 5.0
const DOZER_LINES: Array[String] = ["Oi! Arata's bell! ROUND THE BACK!", "That's coming from next door. Not my door."]

const YELLOW := Color(0.95, 0.7, 0.08)
const RED := Color(0.75, 0.07, 0.05)
const CYAN := Color(0.25, 0.85, 1.0)
const WARM := Color(1.0, 0.72, 0.42)

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var alarm: ArataAlarm
var back_door: ArataBackDoor
var keeper: Npc
var till: Stash
var drawers: Stash
var cabinet: Stash

var _crew: Array[AlarmThug] = []
var _player: Node3D
## Lights that go off when he does.
var _day_lights: Array[Light3D] = []
## Set when he opens up: how the night's gone is settled once the player's
## clear of the back room.
var _morning := false
var _settle_in := 0.0
## Dozer's on his way, as soon as you've finished talking.
var _shouted := false
## Until the Kings set off, or 0 if they aren't going to.
var _crew_in := 0.0
var _concrete: Material
var _dark: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X, for keeping rubbish out of its door.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


static func find(tree: SceneTree) -> ArataDenki:
	return tree.get_first_node_in_group(GROUP) as ArataDenki if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.seed = 5150
	_concrete = MegablockKit.old_concrete()
	_dark = MegablockKit.metal_panel(Color(0.17, 0.17, 0.18))
	# First, so it's one of the lamps that light the back wall there.
	_lamp("BackDoorLamp", Vector3(BACK_DOOR_X + 0.5, 2.5, DEPTH + BACK_WALL + 0.8), WARM, 2.2, 5.0)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Shell", _build_shell], ["Back", _build_back_wall], ["Window", _build_window_display], ["ShopFloor", _build_drawer_wall], ["Counter", _build_counter], ["Workshop", _build_workshop]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_signs()
	_build_lights()
	_build_back_door()
	_build_alarm()
	_build_stashes()
	_place_keeper()
	_build_hours()
	_add_crew.call_deferred()


# --- Robbing him ------------------------------------------------------------------

## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	match action:
		"electrics_shock":
			# He isn't trying to kill anyone. Not on the low setting.
			var stats: SurvivalStats = player.get("stats")
			alarm.shock(player as Node3D, minf(MAT_SHOCK, stats.health - 5.0), global_basis * Vector3.FORWARD)
		"electrics_stick_up":
			_stick_up(player)
		"electrics_bar":
			_bar(player, false)
		"electrics_square":
			DialogueState.clear_flag("electrics_barred")
			DialogueState.set_flag("electrics_told")
			(player.get("relations") as Relations).change("heights_dwellers", SQUARE_STANDING)
	return ""


func _stick_up(player: Node) -> void:
	DialogueState.set_flag("electrics_stuckup")
	var kin := int(till.contents.get(Traders.KIN, 0))
	var got := till.take(Traders.KIN, kin, player.get("inventory"))
	till.searched = true
	player.emit_signal("message", "Took %d Kin from the till" % got)
	(player.get("karma") as Karma).record("Held up Arata Denki", STICK_UP_KARMA)
	_bar(player, true)
	_shouted = true


## He knows it was you. `robbed`: and it was more than talk.
func _bar(player: Node, robbed: bool) -> void:
	if DialogueState.has_flag("electrics_barred") or Disguise.fooled("electrics", player):
		return
	DialogueState.set_flag("electrics_barred")
	(player.get("relations") as Relations).change("heights_dwellers", STANDING if robbed else STANDING / 3)


func _on_door_opened() -> void:
	alarm.trip()


func _on_rang() -> void:
	_crew_in = CREW_DELAY
	var pods := SleepPods.find(get_tree())
	if pods and is_instance_valid(pods.guard) and pods.guard.state == Thug.State.LURK:
		CombatText.say(pods.guard, DOZER_LINES.pick_random())


func _on_photographed() -> void:
	var player := _find_player()
	player.emit_signal("message", "A shutter clicks over the counter. It's got your %s." % ("face" if Disguise.mask(player) == "" else "mask"))
	_bar(player, true)


## His goods laid out where he keeps them after hours, from what he has in
## stock (Traders), so what you take is what he's short of.
func _stock_up() -> void:
	drawers.contents.clear()
	cabinet.contents.clear()
	var stock := Traders.stock(TRADER)
	for id: String in stock:
		if int(stock[id]) > 0:
			(drawers if id in DRAWER_GOODS else cabinet).contents[id] = int(stock[id])


## Through the night: anything that's gone from the shelves is gone from his
## stock. A stash that's emptied tells nobody, so this looks.
func _count_stock() -> void:
	var stock := Traders.stock(TRADER)
	var short := int(till.contents.get(Traders.KIN, 0)) < TILL and not DialogueState.has_flag("electrics_stuckup")
	for id: String in stock:
		var here := int(drawers.contents.get(id, 0)) + int(cabinet.contents.get(id, 0))
		short = short or here < int(stock[id])
		stock[id] = mini(int(stock[id]), here)
	if short and not DialogueState.has_flag("electrics_robbed"):
		DialogueState.set_flag("electrics_robbed")
		(_find_player().get("karma") as Karma).record("Burgled Arata Denki", BURGLARY_KARMA)


func _on_hours_changed(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	keeper_in(open)
	back_door.attended = open
	for stash: Stash in [till, drawers, cabinet]:
		stash.monitorable = not open
	if open:
		_morning = true
	else:
		_morning = false
		_stock_up()
		alarm.set_watch(true)
	_settle_in = 0.0


## Arata's at his counter by day and in his bed by night.
func keeper_in(here: bool) -> void:
	if keeper == null:
		keeper = _find_keeper()
	if keeper == null:
		return
	keeper.visible = here
	keeper.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


## First thing: what he finds.
func _settle() -> void:
	var forced := back_door.is_open()
	if forced and _in_back(_find_player()):
		# And you're still in there.
		if not DialogueState.has_flag("electrics_barred"):
			CombatText.say(keeper, "YOU! In my workshop! In my SHOES!")
			_bar(_find_player(), true)
		alarm.ring()
		return
	_morning = false
	if forced and not DialogueState.has_flag("electrics_robbed"):
		DialogueState.set_flag("electrics_forced")
	back_door.shut_up(forced)
	alarm.set_watch(false)


func _process(delta: float) -> void:
	if _shouted and _find_player() and not _player.get("input_locked"):
		_shouted = false
		var pods := SleepPods.find(get_tree())
		if pods and is_instance_valid(pods.guard):
			pods.guard.provoke()
	if _crew_in > 0.0:
		_crew_in -= delta
		if _crew_in <= 0.0:
			for i in _crew.size():
				_crew[i].send(to_global(CREW_START + Vector3(-1.4 * i, 0.0, 0.5 * i)))
	_settle_in -= delta
	if _settle_in > 0.0:
		return
	_settle_in = 0.5
	if keeper == null:
		keeper_in(hours.is_open)
	if _find_player() == null:
		return
	if not hours.is_open:
		if back_door.is_open():
			_count_stock()
	else:
		if _morning:
			_settle()
		_send_crew_home()


## The Kings go off when it's light, once you're not looking or fighting.
func _send_crew_home() -> void:
	for thug in _crew:
		if thug.visible and not thug.is_engaged() and thug.state != Thug.State.DOWN and thug.global_position.distance_to(_player.global_position) > 14.0:
			thug.stand_down()


func _find_player() -> Node3D:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	return _player


func _find_keeper() -> Npc:
	for node in get_tree().get_nodes_in_group("npcs"):
		if node is Npc and (node as Npc).npc_id == "arata":
			return node as Npc
	return null


## Behind the counter, or in the way of the back door.
func _in_back(who: Node3D) -> bool:
	return AABB(Vector3(-WIDTH / 2.0, -0.5, COUNTER_Z), Vector3(WIDTH, 3.5, DEPTH + 1.3 - COUNTER_Z)).has_point(to_local(who.global_position))


# --- Front --------------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var h := frontage_height
	for span: Vector2 in [Vector2(-half, DOOR.x), Vector2(DOOR.y, WINDOW.x), Vector2(WINDOW.y, half)]:
		_wall(batch, span.x, span.y, 0.0, h)
	_wall(batch, DOOR.x, DOOR.y, DOOR_HEIGHT, h)
	_wall(batch, WINDOW.x, WINDOW.y, 0.0, WINDOW_Y.x)
	_wall(batch, WINDOW.x, WINDOW.y, WINDOW_Y.y, h)
	var z := FRONT_WALL / 2.0
	var size := Vector2(WINDOW.y - WINDOW.x, WINDOW_Y.y - WINDOW_Y.x)
	var mid := Vector3((WINDOW.x + WINDOW.y) / 2.0, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, z)
	batch.box(FurnitureKit.glass(), Vector3(size.x, size.y, 0.03), Transform3D(Basis.IDENTITY, mid))
	var trim := FurnitureKit.paint(Color(0.5, 0.09, 0.06))
	for y: float in [WINDOW_Y.x, WINDOW_Y.y]:
		batch.box(trim, Vector3(size.x + 0.2, 0.09, FRONT_WALL + 0.08), Transform3D(Basis.IDENTITY, Vector3(mid.x, y, z)), false)
	for x: float in [WINDOW.x, WINDOW.y, WINDOW.x + size.x / 3.0, WINDOW.x + size.x * 2.0 / 3.0]:
		batch.box(trim, Vector3(0.07, size.y, 0.12 if x > WINDOW.x and x < WINDOW.y else FRONT_WALL + 0.08), Transform3D(Basis.IDENTITY, Vector3(x, mid.y, z)), false)
	for x: float in [DOOR.x + 0.03, DOOR.y - 0.03]:
		batch.box(trim, Vector3(0.1, DOOR_HEIGHT, FRONT_WALL + 0.08), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, z)), false)
	# Red tile up to the window, under the shutter's track.
	var tile := MegablockKit.flat(Color(0.34, 0.06, 0.05), 0.35)
	var grout := MegablockKit.flat(Color(0.12, 0.1, 0.09), 0.9)
	for span: Vector2 in [Vector2(-3.55, DOOR.x), Vector2(DOOR.y, 3.55)]:
		batch.box(grout, Vector3(span.y - span.x, 0.6, 0.03), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 0.3, -0.015)), false)
		var x := span.x + 0.1
		while x < span.y - 0.05:
			for row in 3:
				batch.box(tile, Vector3(0.185, 0.185, 0.02), Transform3D(Basis.IDENTITY, Vector3(x, 0.1 + row * 0.2, -0.035)), false)
			x += 0.2
	# The fascia: a long yellow box on brackets, over the shutter's housing.
	batch.bevel_box(FurnitureKit.paint(YELLOW), Vector3(WIDTH - 0.3, 1.25, 0.34), Transform3D(Basis.IDENTITY, Vector3(0.0, 4.05, -0.42)), 0.03, false)
	batch.box(MegablockKit.glow(YELLOW, 0.62), Vector3(WIDTH - 0.42, 0.98, 0.01), Transform3D(Basis.IDENTITY, Vector3(0.0, 4.14, -0.592)), false)
	batch.box(FurnitureKit.paint(RED), Vector3(WIDTH - 0.3, 0.2, 0.36), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.54, -0.42)), false)
	for y: float in [3.38, 4.72]:
		batch.box(MegablockKit.glow(CYAN, 2.4), Vector3(WIDTH - 0.4, 0.035, 0.035), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.6)), false)
	for x: float in [-3.3, 0.0, 3.3]:
		batch.rod(FurnitureKit.black_iron(), 0.03, Vector3(x, 5.4, 0.0), Vector3(x, 4.7, -0.42))
	# The tall sign for repairs, lit from inside, and a shorter one beside it.
	batch.box(_dark, Vector3(1.24, 2.5, 0.3), Transform3D(Basis.IDENTITY, Vector3(3.0, 6.4, -0.3)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.93, 0.8), 0.85), Vector3(1.12, 2.38, 0.02), Transform3D(Basis.IDENTITY, Vector3(3.0, 6.4, -0.46)), false)
	batch.box(_dark, Vector3(0.94, 1.8, 0.26), Transform3D(Basis.IDENTITY, Vector3(1.75, 6.05, -0.26)), false)
	batch.box(MegablockKit.glow(Color(0.85, 0.09, 0.05), 0.8), Vector3(0.84, 1.7, 0.02), Transform3D(Basis.IDENTITY, Vector3(1.75, 6.05, -0.4)), false)
	# Cable from everything to everything.
	var flex: Array[Material] = [MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.7), MegablockKit.flat(Color(0.4, 0.09, 0.07), 0.7), MegablockKit.flat(Color(0.45, 0.36, 0.1), 0.7)]
	for k in 7:
		var x := -3.6 + k * 0.13
		batch.rod(flex[k % 3], 0.018, Vector3(x, 4.7, -0.05), Vector3(x + _rng.randf_range(-0.05, 0.05), frontage_height, -0.05))
	batch.box(FurnitureKit.steel(), Vector3(0.95, 0.7, 0.3), Transform3D(Basis.IDENTITY, Vector3(-3.2, 5.8, -0.16)), false)


func _build_shell(batch: MeshBatch) -> void:
	var x := -WIDTH / 2.0 + SIDE_WALL / 2.0
	var inner := WIDTH / 2.0 - SIDE_WALL
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, frontage_height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Checked lino in front, rubber behind.
	var tiles: Array[Material] = [MegablockKit.flat(Color(0.1, 0.13, 0.13), 0.5), MegablockKit.flat(Color(0.3, 0.3, 0.26), 0.55)]
	for i in 15:
		for j in 8:
			batch.box(tiles[(i + j) % 2], Vector3(0.515, 0.02, 0.49), Transform3D(Basis.IDENTITY, Vector3(-inner + 0.26 + i * 0.515, 0.004, FRONT_WALL + 0.25 + j * 0.49)), false)
	batch.box(FurnitureKit.vinyl(Color(0.07, 0.075, 0.08)), Vector3(WIDTH - SIDE_WALL, 0.02, DEPTH - COUNTER_Z), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 0.005, (DEPTH + COUNTER_Z) / 2.0)), false)
	# The mat. Very clean.
	batch.bevel_box(FurnitureKit.bright_metal(), Vector3(2.3, 0.03, 1.0), Transform3D(Basis.IDENTITY, Vector3(0.65, 0.018, COUNTER_Z - 0.85)), 0.01, false)
	for i in 9:
		batch.box(FurnitureKit.steel(), Vector3(2.1, 0.012, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.65, 0.036, COUNTER_Z - 1.25 + i * 0.1)), false)
	# Conduit and hanks of cable along the ceiling.
	for k in 6:
		var cx := -2.9 + k * 1.1
		batch.rod(FurnitureKit.gunmetal(), 0.025, Vector3(cx, INSIDE_HEIGHT - 0.08, FRONT_WALL), Vector3(cx, INSIDE_HEIGHT - 0.08, DEPTH))
	var tones: Array[Color] = [Color(0.45, 0.08, 0.06), Color(0.06, 0.06, 0.07), Color(0.5, 0.38, 0.08), Color(0.08, 0.2, 0.42), Color(0.1, 0.3, 0.14)]
	for k in 16:
		var at := Vector3(-2.9 + (k % 6) * 1.1, INSIDE_HEIGHT - 0.1, 1.0 + (k / 6) * 1.1 + _rng.randf_range(-0.3, 0.3))
		var drop := _rng.randf_range(0.35, 0.95)
		var tone := MegablockKit.flat(tones[k % 5], 0.6)
		for turn in 3:
			var w := 0.07 + turn * 0.025
			batch.rod(tone, 0.013, at + Vector3(-w, 0.0, turn * 0.02), at + Vector3(-w * 0.8, -drop, turn * 0.02))
			batch.rod(tone, 0.013, at + Vector3(w, 0.0, turn * 0.02), at + Vector3(w * 0.8, -drop, turn * 0.02))
			batch.rod(tone, 0.013, at + Vector3(-w * 0.8, -drop, turn * 0.02), at + Vector3(w * 0.8, -drop, turn * 0.02))


## The back wall, with the way out to the corridor and a lit sign over it.
func _build_back_wall(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var bz := DEPTH + BACK_WALL / 2.0
	var gap := Vector2(BACK_DOOR_X - BACK_DOOR_WIDTH / 2.0, BACK_DOOR_X + BACK_DOOR_WIDTH / 2.0)
	for span: Vector2 in [Vector2(-half, gap.x), Vector2(gap.y, half)]:
		batch.box(_concrete, Vector3(span.y - span.x, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, frontage_height / 2.0, bz)))
	# Cheeks up to the door's frame. Not solid: the Kings need the elbow room
	# to find their way through (AlarmThug's navigation).
	for side: float in [-1.0, 1.0]:
		var cheek := (BACK_DOOR_WIDTH - BACK_DOOR_FRAME) / 2.0
		batch.box(_concrete, Vector3(cheek, BACK_DOOR_HEIGHT, BACK_WALL - 0.01), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X + side * (BACK_DOOR_FRAME + cheek) / 2.0, BACK_DOOR_HEIGHT / 2.0, bz)), false)
	var above := frontage_height - BACK_DOOR_HEIGHT
	batch.box(_concrete, Vector3(BACK_DOOR_WIDTH, above, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT + above / 2.0, bz)))
	batch.box(_dark, Vector3(1.5, 0.42, 0.14), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, 2.95, DEPTH + BACK_WALL + 0.07)), false)
	batch.box(MegablockKit.glow(YELLOW, 0.42), Vector3(1.4, 0.32, 0.01), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, 2.95, DEPTH + BACK_WALL + 0.145)), false)


## A wall of old sets in the window, all of them on, none of them agreeing.
func _build_window_display(batch: MeshBatch) -> void:
	batch.box(FurnitureKit.paint(Color(0.2, 0.2, 0.2)), Vector3(WINDOW.y - WINDOW.x, 0.08, 0.75), Transform3D(Basis.IDENTITY, Vector3((WINDOW.x + WINDOW.y) / 2.0, WINDOW_Y.x - 0.02, FRONT_WALL + 0.38)), false)
	batch.add_solid(Vector3(WINDOW.y - WINDOW.x, 1.6, 0.8), Transform3D(Basis.IDENTITY, Vector3((WINDOW.x + WINDOW.y) / 2.0, 0.8, FRONT_WALL + 0.4)))
	var screens: Array[Color] = [Color(0.45, 0.8, 1.0), Color(0.5, 1.0, 0.65), Color(1.0, 0.5, 0.3), Color(0.8, 0.85, 1.0), Color(1.0, 0.35, 0.5), Color(0.4, 0.95, 0.95), Color(0.95, 0.85, 0.5)]
	var shelf := WINDOW_Y.x + 0.02
	var sets: Array[Array] = [
		[-0.6, 0.0, 0.78, 0.6, 0], [0.22, 0.0, 0.7, 0.55, 1], [1.02, 0.0, 0.8, 0.66, 2], [1.85, 0.0, 0.72, 0.52, 3], [2.72, 0.0, 0.86, 0.68, 4],
		[-0.55, 0.61, 0.6, 0.48, 5], [0.16, 0.56, 0.56, 0.44, 6], [1.9, 0.53, 0.66, 0.5, 0], [2.74, 0.69, 0.6, 0.46, 1],
	]
	for tv in sets:
		_television(batch, Transform3D(Basis(Vector3.UP, PI + _rng.randf_range(-0.12, 0.12)), Vector3(tv[0], shelf + tv[1], FRONT_WALL + 0.42)), Vector2(tv[2], tv[3]), screens[tv[4]])
	# And one radio with pride of place.
	_radio(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(1.02, shelf + 0.67, FRONT_WALL + 0.32)))


## A cathode-ray set standing on `xform`, facing its +Z.
func _television(batch: MeshBatch, xform: Transform3D, size: Vector2, picture: Color) -> void:
	var case := FurnitureKit.paint([Color(0.24, 0.21, 0.18), Color(0.42, 0.4, 0.35), Color(0.14, 0.14, 0.15), Color(0.42, 0.16, 0.1)][_rng.randi() % 4])
	batch.bevel_box(case, Vector3(size.x, size.y, 0.36), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, size.y / 2.0, 0.0)), 0.03, false)
	batch.box(case, Vector3(size.x * 0.65, size.y * 0.65, 0.16), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, size.y * 0.45, -0.24)), false)
	var glass := Vector2(size.x * 0.7, size.y * 0.74)
	batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.03), 0.4), Vector3(glass.x + 0.05, glass.y + 0.05, 0.02), xform * Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.1, size.y / 2.0, 0.18)), false)
	batch.quad(FurnitureKit.screen(picture, 2.2), glass, xform * Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.1, size.y / 2.0, 0.195)))
	for k in 2:
		batch.cylinder(FurnitureKit.bright_metal(), 0.028, 0.03, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(size.x * 0.38, size.y * (0.72 - k * 0.2), 0.19)))


func _radio(batch: MeshBatch, xform: Transform3D) -> void:
	batch.bevel_box(FurnitureKit.paint(Color(0.5, 0.12, 0.08)), Vector3(0.52, 0.32, 0.2), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0)), 0.03, false)
	batch.cylinder(FurnitureKit.gunmetal(), 0.1, 0.02, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.12, 0.16, 0.105)))
	batch.box(MegablockKit.glow(Color(1.0, 0.7, 0.3), 1.6), Vector3(0.18, 0.05, 0.01), xform * Transform3D(Basis.IDENTITY, Vector3(0.12, 0.22, 0.103)), false)
	for k in 2:
		batch.cylinder(BoozerKit.brass(), 0.025, 0.03, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.07 + k * 0.1, 0.11, 0.11)))
	batch.rod(FurnitureKit.bright_metal(), 0.005, xform * Vector3(0.22, 0.31, 0.0), xform * Vector3(0.42, 0.85, 0.0))


# --- The shop floor --------------------------------------------------------------------

## Little drawers from the floor to over your head, down the left-hand wall.
func _build_drawer_wall(batch: MeshBatch) -> void:
	var x := -WIDTH / 2.0 + SIDE_WALL
	var z0 := 1.1
	var length := COUNTER_Z - 0.35 - z0
	var fronts: Array[Material] = [FurnitureKit.paint(Color(0.36, 0.42, 0.4)), FurnitureKit.paint(Color(0.42, 0.4, 0.33)), FurnitureKit.paint(Color(0.3, 0.35, 0.42)), FurnitureKit.paint(Color(0.5, 0.2, 0.12))]
	var paper := MegablockKit.flat(Color(0.8, 0.76, 0.62), 0.95)
	batch.box(_dark, Vector3(0.36, 2.3, length), Transform3D(Basis.IDENTITY, Vector3(x + 0.18, 1.15, z0 + length / 2.0)))
	var columns := 11
	var rows := 9
	var cell := Vector2(length / columns, 2.2 / rows)
	for c in columns:
		for r in rows:
			var out := 0.05 if _rng.randf() < 0.08 else 0.0
			var at := Vector3(x + 0.37 + out / 2.0, 0.07 + cell.y * (r + 0.5), z0 + cell.x * (c + 0.5))
			var front: Material = fronts[3] if _rng.randf() < 0.06 else fronts[(r / 3) % 3]
			batch.box(front, Vector3(0.03 + out, cell.y - 0.025, cell.x - 0.025), Transform3D(Basis.IDENTITY, at), false)
			batch.box(BoozerKit.brass(), Vector3(0.02, 0.015, 0.07), Transform3D(Basis.IDENTITY, at + Vector3(0.025 + out / 2.0, -0.05, 0.0)), false)
			batch.box(paper, Vector3(0.004, 0.05, 0.12), Transform3D(Basis.IDENTITY, at + Vector3(0.017 + out / 2.0, 0.045, 0.0)), false)
	# Boxes and dead sets on top.
	for k in 4:
		_television(batch, Transform3D(Basis(Vector3.UP, PI / 2.0 + _rng.randf_range(-0.2, 0.2)), Vector3(x + 0.25, 2.3, z0 + 0.4 + k * 0.72)), Vector2(0.56, 0.42), Color(0.1, 0.12, 0.13))
	# Down the other wall, racks of what's waiting to be mended.
	var far := WIDTH / 2.0
	for y: float in [0.45, 1.05, 1.65, 2.25]:
		batch.box(FurnitureKit.steel(), Vector3(0.5, 0.04, 2.5), Transform3D(Basis.IDENTITY, Vector3(far - 0.27, y, 2.75)), false)
		var z := 1.72
		while z < 3.8:
			var turn := Basis(Vector3.UP, -PI / 2.0 + _rng.randf_range(-0.2, 0.2))
			match _rng.randi() % 4:
				0:
					_radio(batch, Transform3D(turn, Vector3(far - 0.3, y + 0.02, z)))
				1:
					batch.bevel_box(FurnitureKit.gunmetal(), Vector3(0.4, 0.22, 0.3), Transform3D(turn, Vector3(far - 0.3, y + 0.13, z)), 0.02, false)
				2:
					batch.cylinder(MegablockKit.flat(Color(0.65, 0.33, 0.16), 0.35, 0.7), 0.13, 0.2, Transform3D(Basis.IDENTITY, Vector3(far - 0.28, y + 0.12, z)))
					batch.cylinder(_dark, 0.16, 0.02, Transform3D(Basis.IDENTITY, Vector3(far - 0.28, y + 0.23, z)))
				_:
					_television(batch, Transform3D(turn, Vector3(far - 0.27, y + 0.02, z)), Vector2(0.46, 0.38), Color(0.12, 0.14, 0.15) if _rng.randf() < 0.7 else CYAN)
			z += _rng.randf_range(0.5, 0.62)
	for z: float in [1.52, 3.98]:
		for px: float in [far - 0.5, far - 0.04]:
			batch.box(FurnitureKit.gunmetal(), Vector3(0.04, 2.5, 0.04), Transform3D(Basis.IDENTITY, Vector3(px, 1.25, z)), false)
	batch.add_solid(Vector3(0.52, 2.5, 2.5), Transform3D(Basis.IDENTITY, Vector3(far - 0.27, 1.25, 2.75)))


## The counter, with steel mesh up from it and a hatch to talk through.
func _build_counter(batch: MeshBatch) -> void:
	var left := -WIDTH / 2.0 + SIDE_WALL
	var right := WIDTH / 2.0
	var width := right - left
	var cx := (left + right) / 2.0
	batch.box(FurnitureKit.paint(Color(0.2, 0.24, 0.26)), Vector3(width, COUNTER_HEIGHT - 0.06, 0.55), Transform3D(Basis.IDENTITY, Vector3(cx, (COUNTER_HEIGHT - 0.06) / 2.0, COUNTER_Z)))
	batch.box(BoozerKit.wood(Color(0.9, 0.75, 0.6)), Vector3(width, 0.06, 0.72), Transform3D(Basis.IDENTITY, Vector3(cx, COUNTER_HEIGHT - 0.03, COUNTER_Z)), false)
	batch.box(FurnitureKit.paint(YELLOW), Vector3(width, 0.09, 0.02), Transform3D(Basis.IDENTITY, Vector3(cx, 0.75, COUNTER_Z - 0.285)), false)
	# Nobody gets over it.
	batch.add_solid(Vector3(width, INSIDE_HEIGHT - COUNTER_HEIGHT, 0.12), Transform3D(Basis.IDENTITY, Vector3(cx, (INSIDE_HEIGHT + COUNTER_HEIGHT) / 2.0, COUNTER_Z)))
	var iron := FurnitureKit.black_iron()
	var out := Basis(Vector3.UP, PI)
	for pane: Rect2 in [
		Rect2(left, COUNTER_HEIGHT, HATCH.x - left, MESH_TOP - COUNTER_HEIGHT),
		Rect2(HATCH.x, HATCH_TOP, HATCH.y - HATCH.x, MESH_TOP - HATCH_TOP),
		Rect2(HATCH.y, COUNTER_HEIGHT, right - HATCH.y, MESH_TOP - COUNTER_HEIGHT),
	]:
		var c := pane.get_center()
		batch.quad(MegablockKit.railing_mesh(), pane.size, Transform3D(out, Vector3(c.x, c.y, COUNTER_Z)), Color.WHITE, true)
	for x: float in [left + 0.03, -1.8, HATCH.x, HATCH.y, 2.6, right - 0.03]:
		batch.box(iron, Vector3(0.05, MESH_TOP - COUNTER_HEIGHT, 0.05), Transform3D(Basis.IDENTITY, Vector3(x, (MESH_TOP + COUNTER_HEIGHT) / 2.0, COUNTER_Z)), false)
	batch.box(iron, Vector3(HATCH.y - HATCH.x, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3((HATCH.x + HATCH.y) / 2.0, HATCH_TOP, COUNTER_Z)), false)
	# A lightbox along the top of the mesh.
	batch.box(_dark, Vector3(width, 0.5, 0.2), Transform3D(Basis.IDENTITY, Vector3(cx, MESH_TOP + 0.25, COUNTER_Z)), false)
	batch.box(MegablockKit.glow(YELLOW, 0.55), Vector3(3.4, 0.4, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.65, MESH_TOP + 0.25, COUNTER_Z - 0.11)), false)
	# On the counter: cells in a rack, a tester with its needle, a bell.
	for k in 12:
		batch.cylinder(FurnitureKit.paint([Color(0.85, 0.45, 0.1), Color(0.15, 0.15, 0.16)][k % 2]), 0.035, 0.13, Transform3D(Basis.IDENTITY, Vector3(-1.45 + (k % 6) * 0.09, COUNTER_HEIGHT + 0.07 + (k / 6) * 0.05, COUNTER_Z - 0.25 + (k / 6) * 0.1)))
	batch.bevel_box(FurnitureKit.paint(Color(0.12, 0.13, 0.13)), Vector3(0.24, 0.2, 0.16), Transform3D(Basis(Vector3.UP, 0.3), Vector3(1.55, COUNTER_HEIGHT + 0.1, COUNTER_Z - 0.2)), 0.015, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.9, 0.65), 0.9), Vector3(0.17, 0.09, 0.01), Transform3D(Basis(Vector3.UP, 0.3), Vector3(1.53, COUNTER_HEIGHT + 0.13, COUNTER_Z - 0.283)), false)


# --- The workshop ----------------------------------------------------------------------

func _build_workshop(batch: MeshBatch) -> void:
	var back := DEPTH
	# His bench along the back wall, clear of the strips' run by a hand.
	batch.box(BoozerKit.wood(Color(0.7, 0.6, 0.5)), Vector3(1.9, 0.07, 0.65), Transform3D(Basis.IDENTITY, Vector3(2.75, 0.92, back - 0.36)))
	for x: float in [1.88, 3.62]:
		batch.box(FurnitureKit.gunmetal(), Vector3(0.07, 0.88, 0.55), Transform3D(Basis.IDENTITY, Vector3(x, 0.44, back - 0.36)), false)
	batch.add_solid(Vector3(1.9, 0.9, 0.6), Transform3D(Basis.IDENTITY, Vector3(2.75, 0.45, back - 0.34)))
	# A set with its back off, an iron in its stand, boards and bobbins.
	_television(batch, Transform3D(Basis(Vector3.UP, PI + 0.5), Vector3(3.1, 0.955, back - 0.38)), Vector2(0.62, 0.5), Color(0.35, 1.0, 0.55))
	batch.box(MegablockKit.flat(Color(0.08, 0.34, 0.2), 0.5), Vector3(0.3, 0.012, 0.2), Transform3D(Basis(Vector3.UP, 0.25), Vector3(2.45, 0.965, back - 0.45)), false)
	for k in 5:
		batch.box(_dark, Vector3(0.04, 0.02, 0.03), Transform3D(Basis(Vector3.UP, 0.25), Vector3(2.35 + (k % 3) * 0.09, 0.98, back - 0.5 + (k / 3) * 0.09)), false)
	batch.rod(FurnitureKit.paint(Color(0.82, 0.36, 0.12)), 0.016, Vector3(2.05, 1.08, back - 0.4), Vector3(2.2, 0.98, back - 0.52))
	batch.rod(FurnitureKit.bright_metal(), 0.006, Vector3(2.2, 0.98, back - 0.52), Vector3(2.28, 0.94, back - 0.585))
	# Pegboard over it, tools in their outlines.
	batch.box(FurnitureKit.paint(Color(0.45, 0.38, 0.27)), Vector3(1.9, 1.0, 0.03), Transform3D(Basis.IDENTITY, Vector3(2.75, 1.95, back - 0.02)), false)
	for k in 9:
		var at := Vector3(1.98 + k * 0.19, 2.1 - (k % 2) * 0.3, back - 0.05)
		batch.box([FurnitureKit.bright_metal(), FurnitureKit.gunmetal()][k % 2], Vector3(0.03, 0.2, 0.015), Transform3D(Basis(Vector3.BACK, 0.05 * (k % 3 - 1)), at), false)
		batch.box(FurnitureKit.paint([Color(0.7, 0.12, 0.08), Color(0.85, 0.6, 0.1), Color(0.12, 0.3, 0.55)][k % 3]), Vector3(0.045, 0.12, 0.025), Transform3D(Basis.IDENTITY, at + Vector3(0.0, -0.15, 0.0)), false)
	# Shelves on the left, up to the ceiling with it.
	var left := -WIDTH / 2.0 + SIDE_WALL
	for y: float in [0.3, 0.95, 1.6, 2.25]:
		batch.box(FurnitureKit.steel(), Vector3(0.45, 0.04, 1.6), Transform3D(Basis.IDENTITY, Vector3(left + 0.24, y, 5.6)), false)
		for k in 3:
			var turn := Basis(Vector3.UP, PI / 2.0 + _rng.randf_range(-0.15, 0.15))
			var at := Vector3(left + 0.26, y + 0.02, 5.08 + k * 0.52)
			if _rng.randf() < 0.45:
				_radio(batch, Transform3D(turn, at))
			else:
				_television(batch, Transform3D(turn, at), Vector2(0.45, 0.42), Color(0.12, 0.14, 0.15))
	batch.add_solid(Vector3(0.5, 2.6, 1.6), Transform3D(Basis.IDENTITY, Vector3(left + 0.25, 1.3, 5.6)))


func _build_stashes() -> void:
	# Behind the counter by the hatch, his back turned to it all day.
	till = _stash("till", Vector3(2.35, 0.0, 5.0), {Traders.KIN: TILL}, "A mechanical till with brass keys. The bell inside it has been wrapped in a sock.", true, 1)
	GrimeKit.model(self, "CashRegister_01", Vector3(2.35, COUNTER_HEIGHT, COUNTER_Z + 0.08), 0.0, 1.0, false)
	drawers = _stash("stock drawers", Vector3(2.35, 0.0, DEPTH - 0.85), {}, "Rows of little drawers under the bench, every one labelled in the same small, patient hand.")
	cabinet = _stash("parts cabinet", Vector3(3.35, 0.0, 6.3), {}, "A steel cabinet for the things worth locking up.", true, 2)
	GrimeKit.model(self, "drawer_cabinet", Vector3(3.62, 0.0, 6.3), -90.0)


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
	back_door = ArataBackDoor.new()
	back_door.name = "BackDoor"
	back_door.position = Vector3(BACK_DOOR_X, 0.0, DEPTH + BACK_WALL / 2.0)
	back_door.rotation.y = PI
	back_door.opened.connect(_on_door_opened)
	add_child(back_door)
	# A lamp over it, or nobody would ever find the keyhole.
	GrimeKit.model(self, "caged_hanging_light", Vector3(BACK_DOOR_X + 1.1, 2.6, DEPTH + BACK_WALL + 0.2), 0.0, 1.0, false)


func _build_alarm() -> void:
	alarm = ArataAlarm.new()
	alarm.name = "Alarm"
	alarm.room = AABB(Vector3(-WIDTH / 2.0, -0.5, COUNTER_Z), Vector3(WIDTH, 4.0, DEPTH - COUNTER_Z))
	alarm.rang.connect(_on_rang)
	alarm.photographed.connect(_on_photographed)
	var box := AlarmBox.new()
	box.name = "AlarmBox"
	box.position = Vector3(-WIDTH / 2.0 + SIDE_WALL, 1.5, 7.2)
	box.rotation.y = PI / 2.0
	box.alarm = alarm
	alarm.box = box
	add_child(box)
	add_child(alarm)
	GrimeKit.model(self, "security_camera_01", Vector3(3.5, 3.3, COUNTER_Z + 0.4), -45.0, 1.0, false)


func _add_crew() -> void:
	var level := get_parent()
	while level and not level is Megablock:
		level = level.get_parent()
	if level == null or _find_player() == null:
		return
	var along := (global_basis * Vector3.RIGHT).normalized()
	for i in 2:
		var thug := AlarmThug.new()
		thug.name = "AlarmCrew%d" % (i + 1)
		thug.home = to_global(CREW_HOME + Vector3(1.2 * i, 0.0, 0.0))
		thug.lurk_facing = along
		thug.patrol = [thug.home, to_global(Vector3(-0.5 + i, 0.0, 10.4)), to_global(Vector3(-9.0 + i, 0.0, 10.4))]
		thug.position = thug.home
		thug.look = KingsLook.gym(1 + 4 * i, {"face": NpcCast.face_for({"seed": 6031 + 7 * i, "age": 0.3 + 0.1 * i}), "height": 1.05, "build": 1.17 + 0.05 * i})
		thug.mate = _crew[0] if i > 0 else null
		thug.hold_door = _hold_door
		level.add_child(thug, true)
		thug.bind(_player, _player.get("stats"))
		_crew.append(thug)


## For AlarmThug's baking.
func _hold_door(open: bool) -> void:
	if not back_door.is_open():
		back_door.lift_out(open)


# --- Signs and lights ------------------------------------------------------------------------

func _build_signs() -> void:
	var ink := Color(0.06, 0.04, 0.04)
	var sign_node := BoozerKit.lettering(self, "アラタ電気", Vector3(1.05, 4.13, -0.605), 180.0, 0.92, ink)
	sign_node.name = "ShopSign"
	BoozerKit.lettering(self, "ARATA DENKI", Vector3(-2.58, 4.3, -0.605), 180.0, 0.25, RED)
	BoozerKit.lettering(self, "電池・真空管・修理", Vector3(-2.58, 3.97, -0.605), 180.0, 0.22, ink)
	BoozerKit.lettering(self, "CELLS  FUSES  COILS  REPAIRS WHILE YOU WAIT", Vector3(0.0, 3.54, -0.605), 180.0, 0.13, Color(1.0, 0.9, 0.7))
	BoozerKit.lettering(self, "修理", Vector3(3.0, 6.4, -0.475), 180.0, 1.05, RED, false, true)
	BoozerKit.lettering(self, "電池", Vector3(1.75, 6.05, -0.415), 180.0, 0.76, Color(1.0, 0.92, 0.75), false, true)
	BoozerKit.neon(self, "営業中", Vector3(-1.4, 1.75, -0.05), 180.0, 0.24, Color(1.0, 0.25, 0.2), true)
	BoozerKit.lettering(self, "アラタ電気　裏口", Vector3(BACK_DOOR_X, 2.95, DEPTH + BACK_WALL + 0.155), 0.0, 0.16, ink)
	# Inside, along the top of the mesh, and what's written about the mat.
	BoozerKit.lettering(self, "電子部品　買取・販売", Vector3(0.65, MESH_TOP + 0.25, COUNTER_Z - 0.125), 180.0, 0.27, ink)
	BoozerKit.text(self, "NO CREDIT. NO KINGS. NO MAGNETS.", Vector3(-1.75, 0.45, COUNTER_Z - 0.29), 180.0, 40, Color(0.9, 0.82, 0.6), false, 0.0016)
	BoozerKit.lettering(self, "高圧注意", Vector3(2.4, 0.42, COUNTER_Z - 0.29), 180.0, 0.17, YELLOW)
	var batch := MeshBatch.new()
	var tones: Array[Color] = [Color(0.86, 0.8, 0.62), Color(0.9, 0.55, 0.45), Color(0.7, 0.82, 0.8)]
	for k in 4:
		BoozerKit.slip(self, batch, Vector3(1.6 + k * 0.19, 2.2, COUNTER_Z - 0.03), 180.0, ["電池", "中古品", "無線機", "真空管"][k], tones[k % 3])
	batch.build(self, "Slips", false)


func _build_lights() -> void:
	# The window's glow on the concourse, the shop, his bench.
	_day_lights.append(_lamp("WindowGlow", Vector3(1.1, 1.9, -0.9), Color(0.55, 0.82, 1.0), 1.6, 5.0))
	_day_lights.append(_lamp("ShopLight", Vector3(-0.9, 3.1, 2.2), WARM, 4.0, 7.5))
	_day_lights.append(_lamp("BenchLight", Vector3(1.6, 2.7, 6.4), Color(1.0, 0.85, 0.62), 3.2, 6.0))
	# The set on his bench is left on all night.
	_lamp("StandbyGlow", Vector3(2.5, 1.7, 7.2), Color(0.45, 1.0, 0.6), 0.9, 5.0)
	# The signs stay on. They're what the mains are for.
	_lamp("SignLight", Vector3(0.6, 4.6, -2.0), Color(1.0, 0.8, 0.45), 1.5, 6.0)
	for at: Vector3 in [Vector3(-0.6, 3.3, 2.4), Vector3(-2.2, 3.5, 1.7), Vector3(1.6, 3.4, 3.1)]:
		_bulb(at)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15  # No bare bulbs glaring back out of the window.
	add_child(light)
	return light


## A bare bulb on its flex.
func _bulb(at: Vector3) -> void:
	var batch := MeshBatch.new()
	batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.7), 0.01, Vector3(at.x, INSIDE_HEIGHT, at.z), at + Vector3.UP * 0.12)
	batch.cylinder(BoozerKit.brass(), 0.025, 0.07, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.09))
	batch.cylinder(MegablockKit.glow(WARM, 3.0), 0.045, 0.1, Transform3D(Basis.IDENTITY, at))
	batch.build(self, "Bulb", false)


# --- Arata and his hours --------------------------------------------------------------------------

func _place_keeper() -> void:
	var spot := Marker3D.new()
	spot.name = "ElectricsClerk"
	spot.position = Vector3(0.65, 0.05, COUNTER_Z + 0.8)
	spot.set_meta("task", "electrics")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(-0.4, 1.6, 1.0)))
	spot.set_meta("customers", to_global(Vector3(0.65, 1.6, COUNTER_Z - 0.9)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	var mid := (DOOR.x + DOOR.y) / 2.0
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, COUNTER_Z - FRONT_WALL)), Vector3(mid, 0.0, -1.4), Vector3(mid, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "electrics_counter", Vector3(0.0, 0.0, COUNTER_Z - 0.85), Vector3(0.65, 1.5, COUNTER_Z + 0.8))


func _build_hours() -> void:
	var shutter := RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = SHUTTER_WIDTH
	shutter.height = SHUTTER_HEIGHT
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Shut for curfew. Something behind it hums. He must have a back door, on the service corridor."
	shutter.position = Vector3(0.0, 0.0, -0.16)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = TRADER
	hours.hurry_message = "\"Curfew! Out, out. I'm turning the floor on, and I won't be asking who's standing on it.\""
	hours.shutters = [shutter]
	hours.keep_clear = AABB(Vector3(-WIDTH / 2.0, -1.0, -1.0), Vector3(WIDTH, 4.0, COUNTER_Z + 1.0))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))

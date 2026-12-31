class_name FukuBuns
extends Node3D
## Fuku-Man (福まん), Haru Fukuda's steamed bun shop: a street kitchen under a
## rotting awning, in what used to be STIMS, between Arata Denki and the empty
## unit. Buns, rice balls, skewers and barley tea over the counter (Traders,
## "buns"), fresh every morning. Built like the other single units (the node
## on the front line, centred, concourse toward -Z, the unit running back to
## +Z).
##
## It keeps the hive's hours: at curfew the shutter comes down over the whole
## front (ShopHours) and Fukuda goes home. His nephew Tetsu (KitchenHand)
## doesn't: he sleeps on the kitchen floor.
##
## It can be robbed two ways:
##  - By night, through the kitchen door on the service corridor
##    (FukuBackDoor): pick it, and get about while Tetsu's snoring without
##    waking him. What's in the till, the cold store and the shrine's
##    offering bowl is yours. The door has a better lock after that, but it
##    can be done again. If he wakes he's seen you.
##  - By day, to his face, in conversation (FukuLines). He has a ladle and a
##    pan of boiling broth, and Tetsu.
##
## If he knows it was you he won't serve you until you've paid for it. If
## you've killed Tetsu and he knows it, he never will.
##
## DialogueState flags: "food_barred" (he knows, and you're not welcome),
## "food_robbed" (goods went in the night), "food_forced" (the door did, but
## nothing went), "food_told" (he's told you about it), "food_stuckup"
## (you've robbed him to his face), "food_till_empty" (and it hasn't filled
## up since), "food_offering" (you took the shrine's), "food_tetsu_dead",
## "food_mourned" (he's told you so). For the night in hand: "food_tonight"
## (something's gone) and "food_seen" (Tetsu's seen you).

const GROUP := "fuku_buns"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 1
const SLOT := 6
const TRADER := "buns"
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
const DOOR := Vector2(1.9, 3.3)
const DOOR_HEIGHT := 2.6
## The street hatch, open to the concourse, with the steamers along its sill.
const HATCH := Vector2(-3.3, 1.4)
const HATCH_Y := Vector2(1.0, 2.5)
const SHUTTER_WIDTH := 7.2
const SHUTTER_HEIGHT := 2.75
const AWNING_HIGH := 3.8
const AWNING_LOW := 3.05
const AWNING_REACH := 2.2
const AWNING_WIDTH := 7.7
const STRIPES := 11
## Holes in the awning (stripe, and which sixth of the way down), and the
## stripes that have lost their edging.
const TEARS: Array[Vector2i] = [Vector2i(2, 4), Vector2i(2, 5), Vector2i(3, 4), Vector2i(7, 2), Vector2i(7, 3), Vector2i(9, 5)]
const BARE: Array[int] = [2, 3, 9]
const COUNTER_Z := 4.2
const COUNTER_HEIGHT := 1.02
## Bottom of the lattice over the counter: nobody gets over with this above.
const LATTICE_Y := 2.15
const BACK_DOOR_X := -2.4
const BACK_DOOR_WIDTH := 1.7
const BACK_DOOR_FRAME := 1.3
const BACK_DOOR_HEIGHT := 2.35

## Tetsu's feet when he's asleep, and which way they point; and where he
## stands by day.
const BED := Vector3(-0.35, 0.0, 6.55)
const BED_FEET := Vector3.LEFT
const POST := Vector3(3.35, 0.0, 3.2)
const POST_FACING := Vector3(-0.75, 0.0, -0.65)

const TILL := 34
const OFFERING := 12
const SCALD := 24.0
## What it does to how people think of you, once it's known, and to your soul.
const STANDING := -15
const SQUARE_STANDING := 8
const BURGLARY_KARMA := -5
const STICK_UP_KARMA := -8
const OFFERING_KARMA := -4
const KILLED_KARMA := -12

const RED := Color(0.34, 0.04, 0.03)
const CREAM := Color(0.5, 0.45, 0.32)
const GOLD := Color(1.0, 0.55, 0.16)
const WARM := Color(1.0, 0.58, 0.28)
## The tubes: cheap, cold and failing.
const SICKLY := Color(0.62, 0.95, 0.66)
const BAMBOO := Color(0.46, 0.33, 0.17)

@export var frontage_height := Megablock.CEILING

static var _bun_mesh: ArrayMesh

var hours: ShopHours
var back_door: FukuBackDoor
var keeper: Npc
var guard: KitchenHand
var till: Stash
var cold_store: Stash
var offering: Stash
var shutter: RollerShutter

var _player: Node3D
## Lights that go off when Fukuda does.
var _day_lights: Array[Light3D] = []
## And one that comes on.
var _night_light: OmniLight3D
var _steam: Array[SteamVent] = []
## Set when he opens up: how the night's gone is settled once the player's
## clear of the kitchen.
var _morning := false
## He's been shut since the level was built, so there's a fresh batch due.
var _was_shut := false
var _settle_in := 0.0
## Tetsu's put the cloth down, as soon as you've finished talking.
var _shouted := false
## Whether Tetsu's where he should be for the hour, and has been put
## anywhere yet at all.
var _guard_placed := false
var _guard_new := true
var _warned := false
var _concrete: Material
var _dark: Material
var _timber: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X, for keeping rubbish out of its door.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if `px` along a side is on its front, or within `margin` of it.
static func covers(side: int, px: float, margin := 0.6) -> bool:
	return side == SIDE and absf(px - center_x()) < WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> FukuBuns:
	return tree.get_first_node_in_group(GROUP) as FukuBuns if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.seed = 2929
	_concrete = MegablockKit.old_concrete()
	_dark = MegablockKit.metal_panel(Color(0.17, 0.17, 0.18))
	_timber = BoozerKit.wood(Color(0.62, 0.48, 0.38), 0.8)
	# First, so it's one of the lamps that light the back wall there.
	_lamp("BackDoorLamp", Vector3(BACK_DOOR_X + 0.5, 2.5, DEPTH + BACK_WALL + 0.8), WARM, 2.0, 5.0)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Shell", _build_shell], ["Back", _build_back_wall], ["Awning", _build_awning], ["Hatch", _build_hatch], ["Tables", _build_tables], ["Counter", _build_counter], ["Kitchen", _build_kitchen]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_signs()
	FukuGrime.dress_front(self)
	_build_lights()
	_build_back_door()
	_build_stashes()
	_place_keeper()
	_build_hours()
	_add_guard.call_deferred()


# --- Robbing him ------------------------------------------------------------------

## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	match action:
		"food_scald":
			_scald(player)
		"food_stick_up":
			_stick_up(player)
		"food_bar":
			_bar(player, false)
		"food_square":
			DialogueState.clear_flag("food_barred")
			DialogueState.set_flag("food_told")
			(player.get("relations") as Relations).change("heights_dwellers", SQUARE_STANDING)
	return ""


## A ladleful. It won't kill you.
func _scald(player: Node) -> void:
	var stats: SurvivalStats = player.get("stats")
	player.call("take_hit", minf(SCALD, stats.health - 5.0), self, global_basis * Vector3.FORWARD)
	var cloud := SteamVent.new()
	cloud.strength = 0.8
	cloud.pulse = false
	cloud.position = to_local((player as Node3D).global_position) + Vector3.UP * 1.1
	add_child(cloud)
	get_tree().create_timer(1.6).timeout.connect(cloud.queue_free)


func _stick_up(player: Node) -> void:
	DialogueState.set_flag("food_stuckup")
	DialogueState.set_flag("food_till_empty")
	var got := till.take(Traders.KIN, int(till.contents.get(Traders.KIN, 0)), player.get("inventory"))
	till.searched = true
	player.emit_signal("message", "Took %d Kin from the till" % got)
	(player.get("karma") as Karma).record("Held up Fuku-Man", STICK_UP_KARMA)
	_bar(player, true)
	_shouted = true


## He knows it was you. `robbed`: and it was more than talk.
func _bar(player: Node, robbed: bool) -> void:
	if DialogueState.has_flag("food_barred") or Disguise.fooled("food", player):
		return
	DialogueState.set_flag("food_barred")
	(player.get("relations") as Relations).change("heights_dwellers", STANDING if robbed else STANDING / 3)


## Tetsu's fighting. By day Fukuda can see that for himself; by night he'll
## hear about it in the morning, if there's anybody to tell him.
func _on_guard_engaged(engaged: bool) -> void:
	if not engaged:
		return
	if hours.is_open:
		_bar(_find_player(), true)
	elif not Disguise.fooled("food", _find_player()):
		DialogueState.set_flag("food_seen")


func _on_guard_down() -> void:
	DialogueState.set_flag("food_tetsu_dead")
	back_door.guarded = false
	(_find_player().get("karma") as Karma).record("Killed Tetsu, who washed pots", KILLED_KARMA)


## What's left of the day's cooking, put away for the night: from what he
## has in stock (Traders), so what you take is what he's short of.
func _put_away() -> void:
	cold_store.contents.clear()
	var stock := Traders.stock(TRADER)
	for id: String in stock:
		if int(stock[id]) > 0:
			cold_store.contents[id] = int(stock[id])


## Through the night: anything that's gone from the cold store is gone from
## his stock. A stash that's emptied tells nobody, so this looks.
func _count_stock() -> void:
	var stock := Traders.stock(TRADER)
	var short := int(till.contents.get(Traders.KIN, 0)) < TILL and not DialogueState.has_flag("food_till_empty")
	for id: String in stock:
		var here := int(cold_store.contents.get(id, 0))
		short = short or here < int(stock[id])
		stock[id] = mini(int(stock[id]), here)
	var karma: Karma = _find_player().get("karma")
	if short and not DialogueState.has_flag("food_tonight"):
		DialogueState.set_flag("food_tonight")
		karma.record("Burgled Fuku-Man", BURGLARY_KARMA)
	if int(offering.contents.get(Traders.KIN, 0)) < OFFERING and not DialogueState.has_flag("food_offering"):
		DialogueState.set_flag("food_offering")
		karma.record("Took the offering from Fuku-Man's shrine", OFFERING_KARMA)


## A fresh batch, and change in the till.
func _restock() -> void:
	var stock := Traders.stock(TRADER)
	var usual: Dictionary = Traders.DEFS[TRADER]["stock"]
	for id: String in usual:
		stock[id] = maxi(int(stock.get(id, 0)), int(usual[id]))
	till.contents = {Traders.KIN: TILL}
	till.locked = true
	till.picked = false
	till.searched = false
	cold_store.searched = false
	DialogueState.clear_flag("food_till_empty")


func _on_hours_changed(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	_night_light.visible = not open
	_keeper_in(open)
	_steam_up(open)
	back_door.attended = open
	for stash: Stash in [till, cold_store, offering]:
		stash.monitorable = not open
	_guard_placed = false
	_warned = false
	_morning = open
	if not open:
		_was_shut = true
		_put_away()
	_settle_in = 0.0


## Fukuda's at his counter by day and in his bed by night.
func _keeper_in(here: bool) -> void:
	if keeper == null:
		keeper = _find_keeper()
	if keeper == null:
		return
	keeper.visible = here
	keeper.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


## The steamers are on while he's in.
func _steam_up(on: bool) -> void:
	for vent in _steam:
		vent.queue_free()
	_steam.clear()
	if not on:
		return
	for at: Vector3 in [Vector3(-2.35, 1.85, 0.75), Vector3(0.45, 1.75, 0.75), Vector3(2.2, 1.5, 7.9)]:
		var vent := SteamVent.new()
		vent.name = "Steam"
		vent.strength = 0.22
		vent.position = at
		add_child(vent)
		_steam.append(vent)


## First thing: what he finds.
func _settle() -> void:
	var player := _find_player()
	var dead := DialogueState.has_flag("food_tetsu_dead")
	if back_door.is_open() and _in_kitchen(player):
		# And you're still in there.
		if not DialogueState.has_flag("food_barred"):
			CombatText.say(keeper, "Who's that in my KITCHEN? Tetsu! TETSU!")
			_bar(player, true)
		if guard and not dead:
			guard.provoke()
		return
	_morning = false
	var forced := back_door.is_open()
	if DialogueState.has_flag("food_tonight") or forced:
		DialogueState.set_flag("food_robbed" if DialogueState.has_flag("food_tonight") else "food_forced")
		DialogueState.clear_flag("food_told")
		DialogueState.clear_flag("food_tetsu_told")
	if DialogueState.has_flag("food_seen") and not dead:
		_bar(player, true)
	DialogueState.clear_flag("food_tonight")
	DialogueState.clear_flag("food_seen")
	back_door.shut_up(dead)
	if guard and guard.state == Thug.State.DOWN and guard.visible and _in_shop(guard):
		guard.cart_away()  # They've been for him already.
	if _was_shut:
		_was_shut = false
		_restock()


## Tetsu on his feet in the shop by day, or on the kitchen floor by night.
## False if it'll have to wait: he's busy, or you'd see him do it.
func _place_guard() -> bool:
	if guard == null or guard.state == Thug.State.DOWN:
		return true
	if guard.is_engaged() or guard.in_conversation:
		return false
	var player := _find_player()
	if hours.is_open:
		if _morning:
			return false
		guard.stand(to_global(POST), (global_basis * POST_FACING).normalized())
	else:
		if _in_shop(player) and not _guard_new:
			return false
		guard.sleep(to_global(BED), (global_basis * BED_FEET).normalized())
	_guard_new = false
	return true


func _process(delta: float) -> void:
	if _shouted and _find_player() and not _player.get("input_locked"):
		_shouted = false
		if guard:
			guard.provoke()
	_settle_in -= delta
	if _settle_in > 0.0:
		return
	_settle_in = 0.5
	if keeper == null:
		_keeper_in(hours.is_open)
	if _find_player() == null:
		return
	if hours.is_open and _morning:
		_settle()
	if not _guard_placed:
		_guard_placed = _place_guard()
	if not hours.is_open and back_door.is_open():
		_count_stock()
		if not _warned and guard and guard.asleep and _in_kitchen(_player):
			_warned = true
			_player.emit_signal("message", "Somebody's asleep in here. Move while he's snoring. Stand still when he stops.")


func _find_player() -> Node3D:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	return _player


func _find_keeper() -> Npc:
	for node in get_tree().get_nodes_in_group("npcs"):
		if node is Npc and (node as Npc).npc_id == "fukuda":
			return node as Npc
	return null


## Behind the counter, or in the way of the back door.
func _in_kitchen(who: Node3D) -> bool:
	return AABB(Vector3(-WIDTH / 2.0, -0.5, COUNTER_Z), Vector3(WIDTH, 3.5, DEPTH + 1.3 - COUNTER_Z)).has_point(to_local(who.global_position))


func _in_shop(who: Node3D) -> bool:
	return AABB(Vector3(-WIDTH / 2.0, -0.5, 0.0), Vector3(WIDTH, 3.5, DEPTH + 1.3)).has_point(to_local(who.global_position))


# --- Front --------------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var h := frontage_height
	for span: Vector2 in [Vector2(-half, HATCH.x), Vector2(HATCH.y, DOOR.x), Vector2(DOOR.y, half)]:
		_wall(batch, span.x, span.y, 0.0, h)
	_wall(batch, DOOR.x, DOOR.y, DOOR_HEIGHT, h)
	_wall(batch, HATCH.x, HATCH.y, 0.0, HATCH_Y.x)
	_wall(batch, HATCH.x, HATCH.y, HATCH_Y.y, h)
	var z := FRONT_WALL / 2.0
	# Timber round the openings.
	for y: float in [HATCH_Y.x, HATCH_Y.y]:
		batch.box(_timber, Vector3(HATCH.y - HATCH.x + 0.24, 0.12, FRONT_WALL + 0.1), Transform3D(Basis.IDENTITY, Vector3((HATCH.x + HATCH.y) / 2.0, y, z)), false)
	for x: float in [HATCH.x, HATCH.y]:
		batch.box(_timber, Vector3(0.12, HATCH_Y.y - HATCH_Y.x, FRONT_WALL + 0.1), Transform3D(Basis.IDENTITY, Vector3(x, (HATCH_Y.x + HATCH_Y.y) / 2.0, z)), false)
	for x: float in [DOOR.x + 0.03, DOOR.y - 0.03]:
		batch.box(_timber, Vector3(0.12, DOOR_HEIGHT, FRONT_WALL + 0.1), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, z)), false)
	batch.box(_timber, Vector3(DOOR.y - DOOR.x + 0.1, 0.12, FRONT_WALL + 0.1), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, DOOR_HEIGHT, z)), false)
	# The signboard over the awning: a slab of dark timber, framed in red, lit from below.
	batch.bevel_box(BoozerKit.wood(Color(0.32, 0.2, 0.14)), Vector3(6.3, 1.3, 0.16), Transform3D(Basis.IDENTITY, Vector3(-0.1, 4.75, -0.2)), 0.02, false)
	var trim := FukuGrime.dirty(RED)
	for y: float in [4.08, 5.42]:
		batch.bevel_box(trim, Vector3(6.6, 0.12, 0.26), Transform3D(Basis.IDENTITY, Vector3(-0.1, y, -0.2)), 0.02, false)
	for sx: float in [-3.3, 3.1]:
		batch.bevel_box(trim, Vector3(0.12, 1.4, 0.26), Transform3D(Basis.IDENTITY, Vector3(sx, 4.75, -0.2)), 0.02, false)
	batch.box(MegablockKit.glow(GOLD, 1.4), Vector3(2.6, 0.03, 0.03), Transform3D(Basis.IDENTITY, Vector3(1.5, 4.17, -0.34)), false)
	# A little tiled roof along the top of it, turned up at the ends.
	var tile := MegablockKit.flat(Color(0.09, 0.13, 0.13), 0.35, 0.2)
	for i in 34:
		var tx := -3.5 + i * 0.206
		var lift := 0.16 * pow(absf(tx + 0.1) / 3.4, 4.0)
		batch.rod(tile, 0.075, Vector3(tx, 5.92 + lift, 0.0), Vector3(tx, 5.52 + lift, -0.62), true)
	batch.bevel_box(_timber, Vector3(7.0, 0.08, 0.5), Transform3D(Basis(Vector3.RIGHT, -0.57), Vector3(-0.1, 5.63, -0.3)), 0.01, false)
	# The sign that sticks out, for people coming along the concourse.
	batch.bevel_box(_dark, Vector3(0.2, 2.1, 0.96), Transform3D(Basis.IDENTITY, Vector3(3.72, 5.0, -0.85)), 0.02, false)
	for side: float in [-1.0, 1.0]:
		batch.box(BoozerKit.lit_paper(Color(0.72, 0.62, 0.3), 0.32), Vector3(0.01, 1.96, 0.82), Transform3D(Basis.IDENTITY, Vector3(3.72 + side * 0.105, 5.0, -0.85)), false)
	for y: float in [4.3, 5.7]:
		batch.rod(FurnitureKit.black_iron(), 0.03, Vector3(3.72, y, 0.0), Vector3(3.72, y, -0.4))


## Red and cream canvas on iron arms, sagging a little between its bars,
## with a scalloped edge.
func _build_awning(batch: MeshBatch) -> void:
	var cloths: Array[Material] = [FukuGrime.dirty(RED, 1.0), FukuGrime.dirty(CREAM, 1.0)]
	var iron := MegablockKit.rusted_metal()
	var wide := AWNING_WIDTH / STRIPES
	var left := -AWNING_WIDTH / 2.0
	var bays := 6
	for i in STRIPES:
		var x0 := left + i * wide
		var x1 := x0 + wide
		var cloth := cloths[i % 2]
		for b in bays:
			if TEARS.has(Vector2i(i, b)):
				_rag(batch, cloth, x0, x1, float(b) / bays)
				continue
			var a := _awning_at(float(b) / bays)
			var c := _awning_at(float(b + 1) / bays)
			var corners: Array[Vector3] = [Vector3(x0, a.x, a.y), Vector3(x1, a.x, a.y), Vector3(x1, c.x, c.y), Vector3(x0, c.x, c.y)]
			batch.triangle(cloth, corners[0], corners[1], corners[2], Transform3D.IDENTITY)
			batch.triangle(cloth, corners[0], corners[2], corners[3], Transform3D.IDENTITY)
		if i in BARE:
			continue
		# The valance: a straight drop, then a half-round.
		var edge := -AWNING_REACH - 0.01
		var drop := AWNING_LOW - 0.2
		batch.triangle(cloth, Vector3(x0, AWNING_LOW, edge), Vector3(x1, AWNING_LOW, edge), Vector3(x1, drop, edge), Transform3D.IDENTITY)
		batch.triangle(cloth, Vector3(x0, AWNING_LOW, edge), Vector3(x1, drop, edge), Vector3(x0, drop, edge), Transform3D.IDENTITY)
		var mid := Vector3((x0 + x1) / 2.0, drop, edge)
		for s in 8:
			var a0 := PI * s / 8.0
			var a1 := PI * (s + 1) / 8.0
			batch.triangle(cloth, mid, mid + Vector3(cos(a0) * wide / 2.0, -sin(a0) * 0.2, 0.0), mid + Vector3(cos(a1) * wide / 2.0, -sin(a1) * 0.2, 0.0), Transform3D.IDENTITY)
	# Tarpaulin tied over the worst of it.
	var tarp := FukuGrime.dirty(Color(0.07, 0.13, 0.17), 0.45)
	for patch: Array in [[-2.9, -1.55, 0.3, 0.72, 0.06], [1.9, 2.75, 0.02, 0.45, -0.05]]:
		var high := _awning_at(patch[2])
		var low := _awning_at(patch[3])
		var skew: float = patch[4]
		var corners: Array[Vector3] = [Vector3(patch[0], high.x + 0.025, high.y), Vector3(patch[1], high.x + 0.025, high.y - skew), Vector3(patch[1] + skew, low.x + 0.03, low.y), Vector3(patch[0] + skew, low.x + 0.03, low.y - skew)]
		batch.triangle(tarp, corners[0], corners[1], corners[2], Transform3D.IDENTITY)
		batch.triangle(tarp, corners[0], corners[2], corners[3], Transform3D.IDENTITY)
	for x: float in [left, -1.4, 1.4, -left]:
		batch.rod(iron, 0.028, Vector3(x, AWNING_HIGH, 0.0), Vector3(x, AWNING_LOW, -AWNING_REACH))
		batch.rod(iron, 0.022, Vector3(x, 3.22, 0.0), Vector3(x, lerpf(AWNING_HIGH, AWNING_LOW, 0.6), -AWNING_REACH * 0.6))
	batch.rod(iron, 0.032, Vector3(left, AWNING_LOW, -AWNING_REACH), Vector3(-left, AWNING_LOW, -AWNING_REACH), true)


## What's left of the canvas round a hole: strips hanging off the top edge.
func _rag(batch: MeshBatch, cloth: Material, x0: float, x1: float, t: float) -> void:
	var top := _awning_at(t)
	for k in 4:
		var a := lerpf(x0, x1, k / 4.0)
		var b := lerpf(x0, x1, (k + 1) / 4.0)
		var fall := _rng.randf_range(0.1, 0.34)
		batch.triangle(cloth, Vector3(a, top.x, top.y), Vector3(b, top.x, top.y), Vector3(lerpf(a, b, _rng.randf()), top.x - fall, top.y - 0.08), Transform3D.IDENTITY)


## (height, z) of the canvas, 0 at the wall to 1 at the front bar.
func _awning_at(t: float) -> Vector2:
	return Vector2(lerpf(AWNING_HIGH, AWNING_LOW, t) - 0.13 * sin(PI * t), -AWNING_REACH * t)


## Inside the street hatch: a bench with the steamers on it, and today's
## tray. Also the boards under it, out where the awning's lamps catch them.
func _build_hatch(batch: MeshBatch) -> void:
	var boards: Array[Material] = [BoozerKit.wood(Color(0.72, 0.22, 0.16), 0.85), FukuGrime.dirty(Color(0.16, 0.05, 0.04), 0.85), BoozerKit.wood(Color(0.5, 0.42, 0.36), 0.9)]
	var x := -3.55
	var k := 0
	while x < DOOR.x - 0.1:
		# Some split off short, some hanging by a nail, one or two gone.
		if k not in [5, 17]:
			var tall := _rng.randf_range(0.7, 0.86) if k % 4 == 1 else 0.92
			batch.box(boards[2 if k % 7 == 3 else k % 2], Vector3(0.17, tall, 0.03), Transform3D(Basis(Vector3.BACK, 0.07 if k == 11 else _rng.randf_range(-0.008, 0.008)), Vector3(x + 0.09, 0.93 - tall / 2.0, -0.015)), false)
		x += 0.18
		k += 1
	var mid := (HATCH.x + HATCH.y) / 2.0
	var width := HATCH.y - HATCH.x
	batch.box(FurnitureKit.steel(), Vector3(width, 0.05, 0.7), Transform3D(Basis.IDENTITY, Vector3(mid, 1.02, FRONT_WALL + 0.35)), false)
	batch.box(BoozerKit.wood(Color(0.5, 0.36, 0.27)), Vector3(width, 0.96, 0.6), Transform3D(Basis.IDENTITY, Vector3(mid, 0.5, FRONT_WALL + 0.34)))
	var y := 1.045
	var z := FRONT_WALL + 0.36
	_steamers(batch, Vector3(-2.35, y, z), 0.31, 4)
	_steamers(batch, Vector3(-1.62, y, z), 0.27, 2, true)
	_steamers(batch, Vector3(0.45, y, z), 0.31, 3)
	_steamers(batch, Vector3(-0.28, y, z - 0.03), 0.27, 1, true)
	# Skewers on a rack over a tray of coals.
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.62, 0.12, 0.34), Transform3D(Basis.IDENTITY, Vector3(-0.98, y + 0.06, z - 0.04)), 0.015, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.3, 0.06), 1.8), Vector3(0.55, 0.01, 0.27), Transform3D(Basis.IDENTITY, Vector3(-0.98, y + 0.122, z - 0.04)), false)
	for i in 6:
		_skewer(batch, Vector3(-1.23 + i * 0.1, y + 0.155, z - 0.05))
	# A grille welded over half of it, after the last time.
	for i in 7:
		var gx := HATCH.x + 0.12 + i * 0.27
		batch.rod(MegablockKit.rusted_metal(), 0.012, Vector3(gx, HATCH_Y.x, 0.07), Vector3(gx, HATCH_Y.y, 0.07))
	for gy: float in [1.35, 2.2]:
		batch.rod(MegablockKit.rusted_metal(), 0.014, Vector3(HATCH.x, gy, 0.08), Vector3(-1.45, gy, 0.08))
	FukuGrime.hang_meat(batch, Vector3(-1.3, 2.44, 0.3), Vector3(1.3, 2.44, 0.3), 9, _rng)
	# Bottles and a crock at the end.
	batch.cylinder(FurnitureKit.paint(Color(0.24, 0.13, 0.08)), 0.13, 0.28, Transform3D(Basis.IDENTITY, Vector3(1.05, y + 0.14, z)))
	batch.cylinder(BoozerKit.wood(), 0.14, 0.03, Transform3D(Basis.IDENTITY, Vector3(1.05, y + 0.295, z)))


## A stack of `count` bamboo steamers `radius` across, with a lid, or with
## `open` the buns showing in the top one.
func _steamers(batch: MeshBatch, foot: Vector3, radius: float, count: int, open := false) -> void:
	var cane := FukuGrime.dirty(BAMBOO)
	var hoop := MegablockKit.flat(BAMBOO.darkened(0.45), 0.75)
	var tall := 0.13
	for i in count:
		var at := foot + Vector3(0.0, tall * (i + 0.5), 0.0)
		batch.cylinder(cane, radius, tall - 0.012, Transform3D(Basis(Vector3.UP, i * 0.7), at), true, false, 24)
		for edge: float in [-1.0, 1.0]:
			batch.cylinder(hoop, radius + 0.008, 0.022, Transform3D(Basis.IDENTITY, at + Vector3(0.0, edge * (tall / 2.0 - 0.02), 0.0)), true, false, 24)
	var top := foot.y + tall * count
	if not open:
		batch.cylinder(cane, radius + 0.012, 0.045, Transform3D(Basis.IDENTITY, Vector3(foot.x, top + 0.018, foot.z)), true, false, 24)
		batch.cylinder(hoop, radius * 0.6, 0.02, Transform3D(Basis.IDENTITY, Vector3(foot.x, top + 0.048, foot.z)), true, false, 20)
		batch.box(hoop, Vector3(0.12, 0.03, 0.025), Transform3D(Basis.IDENTITY, Vector3(foot.x, top + 0.07, foot.z)), false)
		return
	batch.cylinder(FurnitureKit.paint(Color(0.45, 0.36, 0.22)), radius - 0.02, 0.004, Transform3D(Basis.IDENTITY, Vector3(foot.x, top - 0.004, foot.z)), true, false, 20)
	var places: Array[Vector2] = [Vector2.ZERO]
	for i in 6:
		places.append(Vector2.from_angle(i * TAU / 6.0) * radius * 0.62)
	for place in places:
		_bun(Vector3(foot.x + place.x, top - 0.005, foot.z + place.y), radius * 0.3)


## One fat bun, `radius` across.
func _bun(at: Vector3, radius: float, glowing := false) -> MeshInstance3D:
	if _bun_mesh == null:
		var profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.8, 0.0)])
		for i in 11:
			var a := lerpf(-0.35, PI / 2.0 - 0.06, i / 10.0)
			profile.append(Vector2(pow(cos(a), 0.85), 0.42 + 0.72 * sin(a)))
		profile.append(Vector2(0.09, 1.24))
		profile.append(Vector2(0.0, 1.26))
		_bun_mesh = ArrayMesh.new()
		BoozerKit._lathe(_bun_mesh, MegablockKit.flat(Color(0.52, 0.48, 0.37), 0.6), profile, 18)
	var bun := MeshInstance3D.new()
	bun.name = "Bun"
	bun.mesh = _bun_mesh
	bun.position = at
	bun.scale = Vector3.ONE * radius
	bun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if glowing:
		bun.material_override = FukuGrime.dirty(Color(0.62, 0.55, 0.4))
	add_child(bun, true)
	return bun


func _skewer(batch: MeshBatch, at: Vector3) -> void:
	batch.rod(FurnitureKit.paint(BAMBOO), 0.005, at + Vector3(0.0, 0.0, -0.24), at + Vector3(0.0, 0.0, 0.17))
	for i in 4:
		batch.bevel_box(FurnitureKit.paint(Color(0.42, 0.15, 0.05) if i % 2 == 0 else Color(0.4, 0.42, 0.16)), Vector3(0.05, 0.04, 0.055), Transform3D(Basis(Vector3.UP, i * 0.3), at + Vector3(0.0, 0.0, -0.1 + i * 0.065)), 0.01, false)


func _build_shell(batch: MeshBatch) -> void:
	var inner := WIDTH / 2.0 - SIDE_WALL
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(-WIDTH / 2.0 + SIDE_WALL / 2.0, frontage_height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Red quarry tile in front, wet-look grey behind.
	var tiles: Array[Material] = [FukuGrime.dirty(Color(0.2, 0.09, 0.065), 0.4), FukuGrime.dirty(Color(0.14, 0.075, 0.06), 0.45), FukuGrime.dirty(Color(0.24, 0.12, 0.085), 0.4)]
	batch.box(MegablockKit.flat(Color(0.09, 0.075, 0.065), 0.9), Vector3(WIDTH - SIDE_WALL, 0.012, COUNTER_Z - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 0.003, (COUNTER_Z + FRONT_WALL) / 2.0)), false)
	for i in 19:
		for j in 9:
			if _rng.randf() < 0.06:
				continue  # Gone, down to the screed.
			batch.box(tiles[_rng.randi() % 3], Vector3(0.392, 0.02, 0.405), Transform3D(Basis.IDENTITY, Vector3(-inner + 0.205 + i * 0.405, 0.004, FRONT_WALL + 0.21 + j * 0.418)), false)
	batch.box(BoozerKit.tiles(Color(0.17, 0.19, 0.16), 0.3), Vector3(WIDTH - SIDE_WALL, 0.02, DEPTH - COUNTER_Z), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 0.005, (DEPTH + COUNTER_Z) / 2.0)), false)
	# Boards to waist height round the shop and nicotine above; what was white tile in the kitchen.
	var plaster := FukuGrime.dirty(Color(0.33, 0.31, 0.2), 0.9)
	var white := BoozerKit.tiles(Color(0.34, 0.37, 0.28), 0.35)
	for side: float in [-1.0, 1.0]:
		var wall := -inner if side < 0.0 else WIDTH / 2.0
		var run := COUNTER_Z - FRONT_WALL
		var z := FRONT_WALL + run / 2.0
		batch.box(plaster, Vector3(0.02, INSIDE_HEIGHT - 1.1, run), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.01, 1.1 + (INSIDE_HEIGHT - 1.1) / 2.0, z)), false)
		batch.box(_timber, Vector3(0.04, 1.1, run), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.02, 0.55, z)), false)
		batch.box(BoozerKit.wood(Color(0.4, 0.25, 0.17)), Vector3(0.07, 0.06, run), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.035, 1.12, z)), false)
		batch.box(white, Vector3(0.02, 2.0, DEPTH - COUNTER_Z), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.01, 1.0, (DEPTH + COUNTER_Z) / 2.0)), false)
	batch.box(white, Vector3(5.3, 2.0, 0.02), Transform3D(Basis.IDENTITY, Vector3(1.35, 1.0, DEPTH - 0.01)), false)
	FukuGrime.dress_inside(self, -inner, WIDTH / 2.0, DEPTH, COUNTER_Z)
	# Beams.
	for bz: float in [1.3, 2.8]:
		batch.box(BoozerKit.wood(Color(0.36, 0.23, 0.16)), Vector3(WIDTH - SIDE_WALL, 0.2, 0.16), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 3.6, bz)), false)


## The back wall, with the way out to the corridor and a lit sign over it.
func _build_back_wall(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var bz := DEPTH + BACK_WALL / 2.0
	var gap := Vector2(BACK_DOOR_X - BACK_DOOR_WIDTH / 2.0, BACK_DOOR_X + BACK_DOOR_WIDTH / 2.0)
	for span: Vector2 in [Vector2(-half, gap.x), Vector2(gap.y, half)]:
		batch.box(_concrete, Vector3(span.y - span.x, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, frontage_height / 2.0, bz)))
	# Cheeks up to the door's frame. Not solid: Tetsu needs the elbow room to
	# find his way through (his navigation).
	for side: float in [-1.0, 1.0]:
		var cheek := (BACK_DOOR_WIDTH - BACK_DOOR_FRAME) / 2.0
		batch.box(_concrete, Vector3(cheek, BACK_DOOR_HEIGHT, BACK_WALL - 0.01), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X + side * (BACK_DOOR_FRAME + cheek) / 2.0, BACK_DOOR_HEIGHT / 2.0, bz)), false)
	var above := frontage_height - BACK_DOOR_HEIGHT
	batch.box(_concrete, Vector3(BACK_DOOR_WIDTH, above, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT + above / 2.0, bz)))
	batch.box(_dark, Vector3(1.5, 0.42, 0.14), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, 2.95, DEPTH + BACK_WALL + 0.07)), false)
	batch.box(BoozerKit.lit_paper(Color(1.0, 0.82, 0.55), 0.6), Vector3(1.4, 0.32, 0.01), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, 2.95, DEPTH + BACK_WALL + 0.145)), false)


# --- The shop floor --------------------------------------------------------------------

## Two little tables under the hatch, bowls still on one of them.
func _build_tables(batch: MeshBatch) -> void:
	var wood := BoozerKit.wood(Color(0.72, 0.56, 0.42), 0.6)
	for x: float in [-2.55, -0.35]:
		var at := Vector3(x, 0.0, 2.15)
		batch.bevel_box(wood, Vector3(0.95, 0.05, 0.7), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.72, 0.0)), 0.012, false)
		for lx: float in [-0.4, 0.4]:
			for lz: float in [-0.28, 0.28]:
				batch.box(_timber, Vector3(0.05, 0.7, 0.05), Transform3D(Basis.IDENTITY, at + Vector3(lx, 0.35, lz)), false)
		batch.add_solid(Vector3(0.95, 0.75, 0.7), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.375, 0.0)))
		# Chopsticks in a pot, and the soy.
		batch.cylinder(FurnitureKit.paint(RED), 0.035, 0.11, Transform3D(Basis.IDENTITY, at + Vector3(0.3, 0.8, -0.2)))
		for k in 5:
			batch.rod(FurnitureKit.paint(BAMBOO), 0.004, at + Vector3(0.3, 0.8, -0.2), at + Vector3(0.27 + k * 0.016, 0.98, -0.22 + (k % 2) * 0.04))
		batch.cylinder(MegablockKit.flat(Color(0.05, 0.02, 0.015), 0.1), 0.026, 0.1, Transform3D(Basis.IDENTITY, at + Vector3(0.2, 0.795, -0.24)))
		for sx: float in [-0.75, 0.75]:
			var seat := at + Vector3(sx, 0.0, 0.0)
			batch.cylinder(FukuGrime.dirty([RED, Color(0.1, 0.13, 0.11)][int(sx > 0.0)], 0.5), 0.17, 0.06, Transform3D(Basis.IDENTITY, seat + Vector3(0.0, 0.45, 0.0)))
			batch.cylinder(FurnitureKit.gunmetal(), 0.03, 0.42, Transform3D(Basis.IDENTITY, seat + Vector3(0.0, 0.21, 0.0)))
			batch.cylinder(FurnitureKit.gunmetal(), 0.14, 0.02, Transform3D(Basis.IDENTITY, seat + Vector3(0.0, 0.01, 0.0)))
			batch.add_solid(Vector3(0.3, 0.48, 0.3), Transform3D(Basis.IDENTITY, seat + Vector3(0.0, 0.24, 0.0)))
			NpcNavigation.block(self, seat, 0.2)
	_bowl(batch, Vector3(-2.75, 0.745, 2.2))
	_bowl(batch, Vector3(-2.4, 0.745, 2.32))
	_bun(Vector3(-0.5, 0.755, 2.15), 0.06)
	NewsTv.put(self, Transform3D(Basis(Vector3.UP, PI - 0.7) * Basis(Vector3.RIGHT, 0.14), Vector3(-3.2, 2.5, 3.7)), INSIDE_HEIGHT, Vector2(0.62, 0.44), "amber")


func _bowl(batch: MeshBatch, at: Vector3) -> void:
	batch.cylinder(FurnitureKit.paint(Color(0.12, 0.2, 0.34)), 0.045, 0.02, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.01, 0.0)))
	batch.cylinder(FukuGrime.dirty(Color(0.45, 0.43, 0.35)), 0.085, 0.055, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.045, 0.0)))
	batch.cylinder(MegablockKit.flat(Color(0.3, 0.15, 0.05), 0.15), 0.075, 0.002, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.074, 0.0)))


## The counter, under a beam of lattice and lit paper that comes down too low
## to climb over.
func _build_counter(batch: MeshBatch) -> void:
	var left := -WIDTH / 2.0 + SIDE_WALL
	var right := WIDTH / 2.0
	var width := right - left
	var cx := (left + right) / 2.0
	batch.box(BoozerKit.wood(Color(0.55, 0.2, 0.15), 0.8), Vector3(width, COUNTER_HEIGHT - 0.06, 0.55), Transform3D(Basis.IDENTITY, Vector3(cx, (COUNTER_HEIGHT - 0.06) / 2.0, COUNTER_Z)))
	batch.bevel_box(BoozerKit.wood(Color(0.75, 0.58, 0.44), 0.4), Vector3(width, 0.06, 0.74), Transform3D(Basis.IDENTITY, Vector3(cx, COUNTER_HEIGHT - 0.03, COUNTER_Z)), 0.012, false)
	for i in 16:
		batch.box(_timber, Vector3(0.05, 0.8, 0.03), Transform3D(Basis.IDENTITY, Vector3(left + 0.25 + i * 0.48, 0.48, COUNTER_Z - 0.29)), false)
	var over := INSIDE_HEIGHT - LATTICE_Y
	batch.box(BoozerKit.wood(Color(0.3, 0.19, 0.13)), Vector3(width, over, 0.14), Transform3D(Basis.IDENTITY, Vector3(cx, LATTICE_Y + over / 2.0, COUNTER_Z)))
	BoozerKit.lattice(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(cx, 3.35, COUNTER_Z - 0.08)), Vector2(width - 0.3, 0.75), Color(0.5, 0.42, 0.2), _timber, 5)
	batch.box(BoozerKit.wood(Color(0.62, 0.42, 0.3)), Vector3(width, 0.1, 0.24), Transform3D(Basis.IDENTITY, Vector3(cx, LATTICE_Y, COUNTER_Z)), false)
	# On it: steamers, a glass case of rice balls, the tea urn and the cat.
	_steamers(batch, Vector3(-3.15, COUNTER_HEIGHT, COUNTER_Z - 0.03), 0.28, 5)
	_steamers(batch, Vector3(-2.5, COUNTER_HEIGHT, COUNTER_Z - 0.03), 0.28, 3, true)
	var case_at := Vector3(-0.95, COUNTER_HEIGHT, COUNTER_Z - 0.05)
	batch.box(FurnitureKit.bright_metal(), Vector3(0.8, 0.03, 0.4), Transform3D(Basis.IDENTITY, case_at + Vector3(0.0, 0.015, 0.0)), false)
	batch.box(FurnitureKit.glass(), Vector3(0.8, 0.3, 0.4), Transform3D(Basis.IDENTITY, case_at + Vector3(0.0, 0.18, 0.0)), false)
	batch.box(FurnitureKit.bright_metal(), Vector3(0.82, 0.02, 0.42), Transform3D(Basis.IDENTITY, case_at + Vector3(0.0, 0.34, 0.0)), false)
	for i in 5:
		for j in 2:
			_rice_ball(batch, case_at + Vector3(-0.29 + i * 0.145, 0.03, -0.09 + j * 0.16))
	batch.cylinder(FurnitureKit.bright_metal(), 0.15, 0.42, Transform3D(Basis.IDENTITY, Vector3(2.55, COUNTER_HEIGHT + 0.23, COUNTER_Z)), true, false, 20)
	batch.cylinder(FurnitureKit.black_iron(), 0.16, 0.04, Transform3D(Basis.IDENTITY, Vector3(2.55, COUNTER_HEIGHT + 0.02, COUNTER_Z)))
	batch.cylinder(FurnitureKit.black_iron(), 0.05, 0.05, Transform3D(Basis.IDENTITY, Vector3(2.55, COUNTER_HEIGHT + 0.46, COUNTER_Z)))
	batch.rod(BoozerKit.brass(), 0.012, Vector3(2.55, COUNTER_HEIGHT + 0.11, COUNTER_Z - 0.14), Vector3(2.55, COUNTER_HEIGHT + 0.1, COUNTER_Z - 0.22), true)
	for i in 6:
		batch.cylinder(FurnitureKit.paint(Color(0.16, 0.3, 0.27)), 0.034, 0.075, Transform3D(Basis.IDENTITY, Vector3(2.85 + (i % 3) * 0.08, COUNTER_HEIGHT + 0.038 + (i / 3) * 0.077, COUNTER_Z - 0.1)))
	_lucky_cat(batch, Vector3(1.75, COUNTER_HEIGHT, COUNTER_Z - 0.08))


func _rice_ball(batch: MeshBatch, at: Vector3) -> void:
	var outline := PackedVector2Array([Vector2(-0.05, 0.012), Vector2(-0.038, 0.0), Vector2(0.038, 0.0), Vector2(0.05, 0.012), Vector2(0.012, 0.086), Vector2(-0.012, 0.086)])
	batch.prism(MegablockKit.flat(Color(0.55, 0.53, 0.44), 0.7), outline, 0.045, Transform3D(Basis.IDENTITY, at), false)
	batch.box(MegablockKit.flat(Color(0.02, 0.045, 0.03), 0.5), Vector3(0.036, 0.04, 0.05), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.019, 0.0)), false)


## A beckoning cat, one paw up, a coin in the other. Faces the customers.
func _lucky_cat(batch: MeshBatch, at: Vector3) -> void:
	var fur := MegablockKit.flat(Color(0.46, 0.41, 0.31), 0.35)
	var red := FurnitureKit.paint(RED)
	var ink := MegablockKit.flat(Color(0.03, 0.03, 0.03), 0.3)
	var mesh := ArrayMesh.new()
	var body := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.1, 0.03), Vector2(0.1, 0.08), Vector2(0.075, 0.15), Vector2(0.06, 0.165)])
	for i in 9:
		var a := lerpf(-0.9, PI / 2.0, i / 8.0)
		body.append(Vector2(0.088 * cos(a), 0.235 + 0.072 * sin(a)))
	BoozerKit._lathe(mesh, fur, body, 20)
	var cat := MeshInstance3D.new()
	cat.name = "LuckyCat"
	cat.mesh = mesh
	cat.position = at
	add_child(cat)
	for side: float in [-1.0, 1.0]:
		batch.prism(fur, PackedVector2Array([Vector2(-0.032, 0.0), Vector2(0.032, 0.0), Vector2(0.0, 0.055)]), 0.025, Transform3D(Basis(Vector3.BACK, -side * 0.35), at + Vector3(side * 0.05, 0.285, 0.0)), false)
		batch.box(ink, Vector3(0.022, 0.007, 0.006), Transform3D(Basis(Vector3.BACK, side * 0.25), at + Vector3(side * 0.032, 0.25, -0.083)), false)
	batch.box(red, Vector3(0.014, 0.009, 0.008), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.23, -0.088)), false)
	batch.cylinder(red, 0.075, 0.018, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.17, 0.0)))
	batch.cylinder(BoozerKit.brass(), 0.016, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.158, -0.076)))
	batch.rod(fur, 0.024, at + Vector3(0.075, 0.13, -0.03), at + Vector3(0.105, 0.33, -0.05), true)
	batch.cylinder(BoozerKit.brass(), 0.045, 0.012, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(-0.03, 0.085, -0.1)))


# --- The kitchen -----------------------------------------------------------------------

func _build_kitchen(batch: MeshBatch) -> void:
	var back := DEPTH
	var left := -WIDTH / 2.0 + SIDE_WALL
	var right := WIDTH / 2.0
	var stove := FurnitureKit.cooking_range(self, Vector3(2.2, 0.0, back - 0.42), 180.0, 2.8, 3, true, INSIDE_HEIGHT)
	var burners: Array = stove.get_meta("burners")
	for i in burners.size():
		var at := stove.transform * (burners[i] as Vector3)
		if i == 1:
			_steamers(batch, at, 0.26, 4)
		else:
			GrimeKit.model(self, "pot_enamel_01", at, _rng.randf() * 360.0, 1.5, false)
	# The cold store: a tall steel cabinet, humming.
	var cold := Vector3(right - 0.4, 0.0, 5.65)
	batch.bevel_box(FurnitureKit.steel(), Vector3(0.76, 2.0, 1.2), Transform3D(Basis.IDENTITY, cold + Vector3(0.0, 1.02, 0.0)), 0.03)
	for dz: float in [-0.29, 0.29]:
		batch.bevel_box(FurnitureKit.paint(Color(0.62, 0.66, 0.62)), Vector3(0.03, 1.78, 0.55), Transform3D(Basis.IDENTITY, cold + Vector3(-0.39, 1.04, dz)), 0.012, false)
		batch.rod(FurnitureKit.bright_metal(), 0.014, cold + Vector3(-0.44, 0.85, dz * 0.2), cold + Vector3(-0.44, 1.35, dz * 0.2), true)
	batch.box(MegablockKit.glow(Color(0.35, 0.85, 1.0), 2.2), Vector3(0.01, 0.04, 0.14), Transform3D(Basis.IDENTITY, cold + Vector3(-0.408, 1.8, -0.29)), false)
	# Flour, piled against the back wall, and more for Tetsu's pillow.
	var sacking := FukuGrime.dirty(Color(0.4, 0.34, 0.24), 1.0)
	for k in 5:
		batch.bevel_box(sacking, Vector3(0.62, 0.2, 0.42), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12)), Vector3(-0.35 + (0.0 if k < 3 else 0.12), 0.1 + (k % 3) * 0.19, back - 0.28 - (0.44 if k >= 3 else 0.0))), 0.07, false)
	batch.add_solid(Vector3(0.75, 0.6, 0.9), Transform3D(Basis.IDENTITY, Vector3(-0.3, 0.3, back - 0.46)))
	var bed := BED - BED_FEET * 0.95
	batch.bevel_box(FukuGrime.dirty(Color(0.16, 0.2, 0.26), 1.0), Vector3(2.15, 0.07, 0.95), Transform3D(Basis.IDENTITY, bed + Vector3(0.0, 0.035, 0.0)), 0.03, false)
	batch.bevel_box(sacking, Vector3(0.36, 0.1, 0.6), Transform3D(Basis(Vector3.UP, 0.08), bed + Vector3(1.0, 0.1, 0.0)), 0.045, false)
	# The shrine on the left wall: a shelf, a little house, two candles, a bowl.
	var shrine := Vector3(left + 0.2, 1.3, 5.6)
	batch.bevel_box(_timber, Vector3(0.4, 0.05, 0.95), Transform3D(Basis.IDENTITY, shrine), 0.01, false)
	batch.box(BoozerKit.wood(Color(0.5, 0.16, 0.1)), Vector3(0.24, 0.34, 0.42), Transform3D(Basis.IDENTITY, shrine + Vector3(-0.05, 0.2, 0.0)), false)
	batch.box(BoozerKit.lit_paper(Color(1.0, 0.6, 0.25), 1.2), Vector3(0.01, 0.2, 0.2), Transform3D(Basis.IDENTITY, shrine + Vector3(0.073, 0.18, 0.0)), false)
	for lean: float in [-1.0, 1.0]:
		batch.box(BoozerKit.wood(Color(0.25, 0.15, 0.1)), Vector3(0.36, 0.035, 0.36), Transform3D(Basis(Vector3.RIGHT, lean * 0.6), shrine + Vector3(-0.03, 0.44, lean * 0.14)), false)
		batch.cylinder(MegablockKit.flat(Color(0.85, 0.78, 0.6)), 0.018, 0.11, Transform3D(Basis.IDENTITY, shrine + Vector3(0.1, 0.08, lean * 0.34)))
		batch.cylinder(MegablockKit.glow(GOLD, 4.0), 0.008, 0.03, Transform3D(Basis.IDENTITY, shrine + Vector3(0.1, 0.15, lean * 0.34)))
	batch.cylinder(BoozerKit.brass(), 0.075, 0.045, Transform3D(Basis.IDENTITY, shrine + Vector3(0.11, 0.048, 0.0)))
	# Under it, crates of onions.
	MegablockKit.crate(self, Vector3(left + 0.35, 0.0, 5.6), 90.0, "plastic")
	# Pans and ladles on a rail along the lattice's back, out of the way of his head.
	batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(-2.6, 2.6, COUNTER_Z + 0.2), Vector3(3.4, 2.6, COUNTER_Z + 0.2), true)
	for k in 8:
		var px := -2.3 + k * 0.75
		if k in [2, 3, 6]:
			continue
		batch.rod(FurnitureKit.black_iron(), 0.008, Vector3(px, 2.6, COUNTER_Z + 0.2), Vector3(px, 2.32, COUNTER_Z + 0.2))
		batch.cylinder(FurnitureKit.black_iron() if k % 2 == 0 else FurnitureKit.bright_metal(), 0.13 if k % 2 == 0 else 0.06, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(px, 2.24, COUNTER_Z + 0.2)))
	FukuGrime.hang_meat(batch, Vector3(-1.0, 2.58, COUNTER_Z + 0.24), Vector3(0.05, 2.58, COUNTER_Z + 0.24), 4, _rng)
	FurnitureKit.wall_shelf(self, Vector3(left, 1.75, 6.75), 90.0, 0.9, true, 63)


func _build_stashes() -> void:
	# Behind the counter by his elbow.
	till = _stash("cash drawer", Vector3(-1.75, 0.0, 4.9), {Traders.KIN: TILL}, "A wooden cash drawer under the counter, worn smooth. There's flour in the keyhole.", true, 1)
	GrimeKit.model(self, "CashRegister_01", Vector3(-1.75, COUNTER_HEIGHT, COUNTER_Z + 0.02), 0.0, 0.9, false)
	cold_store = _stash("cold store", Vector3(3.05, 0.0, 5.65), {}, "Two steel doors and a hum. Everything that didn't sell today, wrapped, labelled and waiting to be sold tomorrow as fresh.")
	offering = _stash("offering bowl", Vector3(-3.15, 0.0, 5.6), {Traders.KIN: OFFERING}, "A brass bowl in front of the kitchen shrine, a few Kin at the bottom of it. For luck. Not yours.")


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
	back_door = FukuBackDoor.new()
	back_door.name = "BackDoor"
	back_door.position = Vector3(BACK_DOOR_X, 0.0, DEPTH + BACK_WALL / 2.0)
	back_door.rotation.y = PI
	back_door.guarded = not DialogueState.has_flag("food_tetsu_dead")
	add_child(back_door)
	# A lamp over it, or nobody would ever find the keyhole.
	GrimeKit.model(self, "caged_hanging_light", Vector3(BACK_DOOR_X + 1.1, 2.6, DEPTH + BACK_WALL + 0.2), 0.0, 1.0, false)


func _add_guard() -> void:
	var level := get_parent()
	while level and not level is Megablock:
		level = level.get_parent()
	if level == null or _find_player() == null:
		return
	guard = KitchenHand.new()
	guard.name = "KitchenHand"
	guard.home = to_global(POST)
	guard.lurk_facing = (global_basis * POST_FACING).normalized()
	guard.position = guard.home
	guard.room = global_transform * AABB(Vector3(-WIDTH / 2.0, -0.5, COUNTER_Z), Vector3(WIDTH, 3.5, DEPTH - COUNTER_Z))
	guard.hold_open = _hold_open
	guard.add_to_group(GameMusic.ENEMY_GROUP)
	level.add_child(guard)
	guard.bind(_player, _player.get("stats"))
	guard.engaged_changed.connect(_on_guard_engaged)
	guard.defeated.connect(_on_guard_down)
	_guard_placed = false


## For KitchenHand's baking: both ways out, whatever the hour.
func _hold_open(open: bool) -> void:
	if not back_door.is_open():
		back_door.lift_out(open)
	shutter.position.y = 20.0 if open else 0.0


# --- Signs and lights ------------------------------------------------------------------------

func _build_signs() -> void:
	var ink := Color(0.08, 0.02, 0.015)
	# The last tube's gone in the big one.
	for i in 3:
		var tube := BoozerKit.lettering(self, "福まん"[i], Vector3(2.35 - i * 1.02, 4.76, -0.31), 180.0, 1.0, [Color(1.0, 0.16, 0.08), Color(1.0, 0.16, 0.08), Color(0.13, 0.04, 0.035)][i], true)
		tube.name = "ShopSign%d" % i
	BoozerKit.lettering(self, "FUKU-MAN", Vector3(-1.8, 5.0, -0.29), 180.0, 0.36, Color(0.62, 0.5, 0.3))
	BoozerKit.lettering(self, "LUCKY STEAMED BUNS", Vector3(-1.8, 4.66, -0.29), 180.0, 0.175, Color(0.34, 0.29, 0.2))
	BoozerKit.lettering(self, "饅頭・おにぎり・串焼き", Vector3(-1.8, 4.4, -0.29), 180.0, 0.2, Color(0.4, 0.27, 0.14))
	for side: float in [-1.0, 1.0]:
		BoozerKit.lettering(self, "饅頭", Vector3(3.72 + side * 0.115, 5.0, -0.85), side * 90.0, 0.8, Color(0.7, 0.05, 0.03), true, true)
	# "Freshly steamed buns", one to each red stripe of the awning.
	var wide := AWNING_WIDTH / STRIPES
	var words := "蒸したて饅頭"
	for i in words.length():
		# (Read from the front, so from +X down.)
		var stripe := STRIPES - 1 - i * 2
		if stripe in BARE:
			continue
		BoozerKit.lettering(self, words[i], Vector3(-AWNING_WIDTH / 2.0 + (stripe + 0.5) * wide, AWNING_LOW - 0.17, -AWNING_REACH - 0.025), 180.0, 0.27, Color(0.42, 0.36, 0.26), true)
	# The bun on the roof.
	var roof := Vector3(-0.1, 6.02, -0.62)
	var batch := MeshBatch.new()
	_steamers(batch, roof, 0.62, 2)
	batch.rod(FurnitureKit.black_iron(), 0.03, roof + Vector3(0.0, 0.02, 0.0), Vector3(-0.1, 5.7, 0.0))
	batch.build(self, "RoofBun", false)
	_bun(roof + Vector3(0.0, 0.3, 0.0), 0.6, true)
	BoozerKit.lettering(self, "福", roof + Vector3(0.0, 0.58, -0.64), 180.0, 0.42, Color(0.3, 0.03, 0.02), true)
	# Lanterns under the canvas, and a curtain in the doorway.
	var hang := ["福", "ま", "ん"]
	for i in 3:
		BoozerKit.lantern(self, Vector3([2.6, -0.95, -3.0][i], 3.0, -1.3), 0.56, Color(0.8, 0.09, 0.04) if i != 1 else Color(0.07, 0.03, 0.025), hang[i], 180.0)
	var cloth := MeshBatch.new()
	BoozerKit.noren(self, cloth, Transform3D(Basis(Vector3.UP, PI), Vector3((DOOR.x + DOOR.y) / 2.0, 2.52, 0.06)), Vector2(DOOR.y - DOOR.x - 0.16, 0.56), "福まん", Color(0.055, 0.075, 0.12), CREAM)
	# Paper menus along the lattice and up the wall.
	var tones: Array[Color] = [Color(0.46, 0.4, 0.26), Color(0.42, 0.22, 0.15), Color(0.36, 0.33, 0.22)]
	var menu: Array[String] = ["肉まん", "あんまん", "おにぎり", "串焼き", "麦茶", "福まん", "味噌汁", "本日休み"]
	for k in 7:
		BoozerKit.slip(self, cloth, Vector3(3.3 - k * 0.42, 2.55, COUNTER_Z - 0.09), 180.0, menu[k], tones[k % 3])
	for k in 4:
		BoozerKit.slip(self, cloth, Vector3(WIDTH / 2.0 - 0.04, 1.9, 1.3 + k * 0.32), -90.0, menu[(k * 2) % 6], tones[(k + 1) % 3])
	cloth.build(self, "Paper", false)
	BoozerKit.lettering(self, "福は内", Vector3(-1.7, 2.62, COUNTER_Z - 0.09), 180.0, 0.36, Color(0.55, 0.4, 0.2), true)
	BoozerKit.text(self, "BUN  3    RICE BALL  2    SKEWERS  5    TEA  2\nNO CREDIT.  NO STIMS.  NOT ANY MORE.", Vector3(0.2, 0.52, COUNTER_Z - 0.31), 180.0, 44, Color(0.95, 0.85, 0.62), false, 0.0019)
	BoozerKit.lettering(self, "福まん　勝手口", Vector3(BACK_DOOR_X, 2.95, DEPTH + BACK_WALL + 0.155), 0.0, 0.17, ink)


func _build_lights() -> void:
	# The awning's own glow, the shop, the stove.
	_day_lights.append(_lamp("AwningLight", Vector3(-0.4, 2.3, -1.5), Color(1.0, 0.2, 0.1), 2.6, 5.0))
	_day_lights.append(_lamp("DoorLight", Vector3(2.7, 2.6, -1.3), Color(1.0, 0.2, 0.1), 1.8, 4.0))
	_day_lights.append(_lamp("ShopLight", Vector3(-1.9, 2.9, 2.3), WARM, 1.3, 4.5))
	_day_lights.append(_lamp("HatchLight", Vector3(-0.9, 2.35, 0.55), SICKLY, 0.8, 3.0))
	_day_lights.append(_lamp("KitchenLight", Vector3(0.8, 3.0, 6.2), WARM, 1.8, 5.5))
	for at: Vector3 in [Vector3(1.2, 3.45, 2.05), Vector3(-0.8, 3.9, 6.0)]:
		var tube := GrimeKit.strip_light(self, at, 0.0 if at.z < 4.0 else 90.0, true, SICKLY)
		for light: Node in tube.find_children("*", "Light3D", true, false):
			_day_lights.append(light as Light3D)
	# The candles and the cold store's lamp burn all night.
	_lamp("ShrineGlow", Vector3(-3.0, 1.7, 5.7), Color(1.0, 0.55, 0.24), 4.5, 6.0)
	_lamp("ColdGlow", Vector3(2.7, 1.8, 5.5), Color(0.45, 0.8, 1.0), 3.0, 5.0)
	# On the kitchen door from across the corridor. A spot, since the web
	# renderer has used up its eight omnis a mesh by there.
	var spot := SpotLight3D.new()
	spot.name = "BackDoorSpot"
	spot.light_color = WARM
	spot.light_energy = 5.0
	spot.light_specular = 0.15
	spot.spot_range = 6.0
	spot.spot_angle = 42.0
	add_child(spot)
	var over := Vector3(BACK_DOOR_X + 0.6, 3.4, DEPTH + BACK_WALL + 2.0)
	spot.transform = Transform3D(Basis.looking_at(Vector3(BACK_DOOR_X, 1.2, DEPTH + BACK_WALL) - over), over)
	# Tetsu's afraid of the dark, so one's left on low over the range.
	_night_light = _lamp("NightLight", Vector3(0.9, 2.3, 7.0), Color(1.0, 0.62, 0.34), 3.0, 6.0)
	_night_light.visible = false
	# The sign's never off.
	PracticalLight.make(_lamp("SignLight", Vector3(1.0, 4.7, -1.6), Color(1.0, 0.16, 0.08), 2.4, 6.0), PracticalLight.Kind.NEON)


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


# --- Fukuda and his hours --------------------------------------------------------------------------

func _place_keeper() -> void:
	var spot := Marker3D.new()
	spot.name = "BunSeller"
	spot.position = Vector3(0.4, 0.05, COUNTER_Z + 0.78)
	spot.set_meta("task", "buns")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(-0.4, 1.6, 1.0)))
	spot.set_meta("customers", to_global(Vector3(0.4, 1.6, COUNTER_Z - 0.9)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	var mid := (DOOR.x + DOOR.y) / 2.0
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, COUNTER_Z - FRONT_WALL)), Vector3(mid, 0.0, -1.4), Vector3(mid, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "buns_counter", Vector3(-0.35, 0.0, COUNTER_Z - 0.85), Vector3(0.4, 1.5, COUNTER_Z + 0.8))


func _build_hours() -> void:
	shutter = RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = SHUTTER_WIDTH
	shutter.height = SHUTTER_HEIGHT
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Shut for curfew. It's still warm, and it smells of ginger. There'll be a kitchen door, on the service corridor."
	shutter.position = Vector3(0.0, 0.0, -0.16)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = TRADER
	hours.hurry_message = "\"Curfew! Out you go, take it with you, eat it on the way. Mind your head on the shutter!\""
	hours.shutters = [shutter]
	hours.keep_clear = AABB(Vector3(-WIDTH / 2.0, -1.0, -1.0), Vector3(WIDTH, 4.0, COUNTER_Z + 1.0))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))

class_name HallOfNames
extends Node3D
## The Hall of Names (慰霊堂), on the west concourse between an alley and the
## Dagbore Employment Centre, in what used to be the GRILL: wooden tags for
## the block's dead workers, hung by the hundred, and Ren Sogabe, who writes
## up the ones nobody's paid for. Built like the other single units (the node
## on the front line, centred, concourse toward -Z, the unit running back to
## +Z), out of HallFront and HallRoom. It has no door and never shuts.
##
##  - The offering box: light incense, pay for a name (it goes up on the rack
##    by the altar), or have the lid off it, once, and be cursed for it.
##  - The drawers: a Kin for a paper fortune, good or bad for a day (Luck,
##    which leans on karma). Bad ones can be tied to the wire.
##  - Ren and Harl Quill (NamesLines): Emric Sallow's name can go up, facing
##    out or facing the wall, and Crew 41's people can be told.
##
## It also keeps Luck's time by the hive's clock.
##
## DialogueState flags: "names_robbed" (you had the lid off), "names_squared"
## (you've paid it back), "names_sallow_wall" and "names_sallow_out" (how
## Emric's tag hangs), "names_crew_told" (Ren knows Crew 41 are alive),
## "names_quill_told" (Harl knows Tam is).

const GROUP := "hall_of_names"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 3
const SLOT := 2
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT

const INCENSE_PRICE := 1
const NAME_PRICE := 5
const DRAW_PRICE := 1
const LID_KIN := 18
const INCENSE_KARMA := 1
const NAME_KARMA := 3
const LID_KARMA := -8
const LID_STANDING := -5
const DWELLERS := "heights_dwellers"

const KEEPER_POST := Vector3(3.38, 0.05, 2.4)
const MOURNER_POST := Vector3(2.55, 0.05, 5.15)

var room: HallRoom

var _last_hour := -1.0


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if `px` along a side is on its front, or within `margin` of it.
static func covers(side: int, px: float, margin := 0.6) -> bool:
	return side == SIDE and absf(px - center_x()) < WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> HallOfNames:
	return tree.get_first_node_in_group(GROUP) as HallOfNames if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	var front := HallFront.new()
	front.name = "Front"
	add_child(front)
	room = HallRoom.new()
	room.name = "Room"
	add_child(room)
	_add_spot("OfferingBox", "Use", "Offering box", HallRoom.BOX + Vector3(0.0, 0.0, -0.75), Vector3(1.5, 2.0, 0.9), Vector3(0.0, 0.85, 0.7), _open_box)
	_add_spot("Fortunes", "Open", "Fortune drawers", HallRoom.CABINET + Vector3(0.75, 0.0, 0.0), Vector3(0.9, 2.0, 1.4), Vector3(-0.6, 1.35, -0.2), _open_drawers)
	_place_people()
	_follow_clock.call_deferred()
	refresh()


## Puts up what's been put up (after a load, or anything changing).
func refresh() -> void:
	room.show_paid(int(Luck.state.get("paid", 0)))
	room.show_sallow("wall" if DialogueState.has_flag("names_sallow_wall") else "out" if DialogueState.has_flag("names_sallow_out") else "")
	room.show_threads(DialogueState.has_flag("names_crew_told") and not DialogueState.has_flag("shaft_reported"))
	room.show_tied(bool(Luck.state.get("tied", false)))


func _add_spot(node_name: String, verb: String, label: String, pos: Vector3, size: Vector3, marker: Vector3, use: Callable) -> void:
	var spot := DagboreSpot.new()
	spot.name = node_name
	spot.verb = verb
	spot.label = label
	spot.size = size
	spot.marker = marker
	spot.position = pos
	spot.use = use
	add_child(spot)


func _place_people() -> void:
	var keeper := Townsfolk.add_spot(self, "names_desk", KEEPER_POST, Vector3(2.2, 1.2, 2.3))
	keeper.set_meta("customers", to_global(Vector3(1.2, 1.5, 2.4)))
	Townsfolk.add_spot(self, "names_board", MOURNER_POST, HallRoom.CREW_BOARD)
	Townsfolk.add_spot(self, "pay_respects", Vector3(-1.05, 0.0, 4.35), Vector3(-0.3, 1.6, 7.5))
	Townsfolk.add_spot(self, "pay_respects", Vector3(-1.75, 0.0, 1.5), Vector3(-3.7, 1.8, 1.6))
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, HallRoom.ALTAR_Z - FRONT_WALL)), Vector3(0.0, 0.0, -1.4), Vector3(0.0, 0.0, FRONT_WALL + 1.0))


# --- Time -------------------------------------------------------------------------

func _follow_clock() -> void:
	var clock := HiveClock.find(get_tree())
	if clock:
		clock.time_changed.connect(_on_time_changed)


## (The clock never jumps a whole day at once, sleep included.)
func _on_time_changed(hour: float) -> void:
	if _last_hour >= 0.0:
		var tied: bool = Luck.state.get("tied", false)
		Luck.pass_hours(fposmod(hour - _last_hour, 24.0))
		if tied and not Luck.has_fortune():
			refresh()
	_last_hour = hour


# --- The offering box ----------------------------------------------------------------

func _open_box(player: Node) -> void:
	var spec := {
		"kicker": "Hall of Names", "title": "Offering box", "status": "Pine, with slats across the top and a lot of coins under them.",
		"options": _box_options(player),
	}
	spec["on_choose"] = func(id: String) -> Variant:
		var said: Variant = _use_box(id, player)
		(ChoiceMenu.current(get_tree()) as ChoiceMenu).set_options(_box_options(player))
		return said
	ChoiceMenu.open_for(player, spec)


func _box_options(player: Node) -> Array:
	var kin := _kin(player)
	var options := [
		["incense", "Light incense (%d Kin)" % INCENSE_PRICE, kin >= INCENSE_PRICE and not Luck.state.has("grace")],
		["name", "Pay for a name (%d Kin)" % NAME_PRICE, kin >= NAME_PRICE],
	]
	if not DialogueState.has_flag("names_robbed"):
		options.append(["force", "Force the lid", true])
	options.append(["leave", "Leave it be", true])
	return options


func _use_box(id: String, player: Node) -> Variant:
	match id:
		"incense":
			return light_incense(player)
		"name":
			return pay_for_name(player)
		"force":
			_force_lid(player)
	return null


## It burns till you next draw a fortune. Once a day it's a good deed; after
## that it's only a nice smell.
func light_incense(player: Node) -> String:
	if Luck.state.has("grace") or not _spend(player, INCENSE_PRICE):
		return ""
	Luck.state["grace"] = Luck.INCENSE_GRACE
	HallKit.play(self, "bell", HallRoom.BURNER + Vector3.UP)
	if not Luck.state.has("incense"):
		Luck.state["incense"] = Luck.DAY
		(player.get("karma") as Karma).record("Lit incense in the Hall of Names", INCENSE_KARMA)
	return "You light one off its neighbour and stand it in the ash. The bell goes on longer than it should. Whatever you draw next, somebody's put a word in."


func pay_for_name(player: Node) -> String:
	if not _spend(player, NAME_PRICE):
		return ""
	var paid := int(Luck.state.get("paid", 0))
	Luck.state["paid"] = paid + 1
	if not Luck.state.has("name"):
		Luck.state["name"] = Luck.DAY
		(player.get("karma") as Karma).record("Paid for a name nobody had paid for", NAME_KARMA)
		(player.get("relations") as Relations).change(DWELLERS, 1)
	HallKit.play(self, "bell", HallRoom.BURNER + Vector3.UP, -4.0)
	room.show_paid(paid + 1)
	return "%s\n\nIt goes up on the rack by the altar, still wet." % NamesLines.UNPAID[paid % NamesLines.UNPAID.size()][1]


func _force_lid(player: Node) -> void:
	if DialogueState.has_flag("names_robbed"):
		return
	DialogueState.set_flag("names_robbed")
	(player.get("inventory") as Inventory).add(Traders.KIN, LID_KIN)
	(player.get("karma") as Karma).record("Robbed the dead", LID_KARMA)
	(player.get("relations") as Relations).change(DWELLERS, LID_STANDING)
	Luck.curse()
	room.show_tied(false)
	player.emit_signal("message", "%d Kin. Every tag in the hall turns over at once. There's no draught." % LID_KIN)
	var keeper := _find_keeper()
	if keeper:
		CombatText.say(keeper, "I'm not going to stop you. They might.")


# --- Fortunes ----------------------------------------------------------------------------

func _open_drawers(player: Node) -> void:
	var status := "Fifty-four little drawers, and a box of numbered sticks."
	if Luck.has_fortune():
		status = "%s, for another %d hours." % [Luck.title(), Luck.hours_left()]
	ChoiceMenu.open_for(player, {
		"kicker": "Hall of Names", "title": "Fortune drawers", "status": status,
		"options": [
			["draw", "Shake the box (%d Kin)" % DRAW_PRICE, not Luck.has_fortune() and _kin(player) >= DRAW_PRICE],
			["read", "Read yours again", Luck.has_fortune()],
			["tie", "Tie it to the wire", Luck.can_tie()],
			["leave", "Leave it be", true],
		],
		"on_choose": func(id: String) -> Variant:
			match id:
				"draw":
					draw_fortune.call_deferred(player)
				"read":
					FortuneSlip.open_for.call_deferred(player, tie_fortune)
				"tie":
					tie_fortune()
					return "Folded, knotted, and left with the rest. Some of it stays here. Some of it's got to go home with you."
			return null,
	})


## The stick comes out, and the paper out of its drawer.
func draw_fortune(player: Node) -> void:
	if Luck.has_fortune() or not _spend(player, DRAW_PRICE):
		return
	HallKit.play(self, "sticks", HallRoom.CABINET + Vector3.UP * 1.4)
	Luck.draw((player.get("karma") as Karma).tilt())
	FortuneSlip.open_for(player, tie_fortune, 1.7)


func tie_fortune() -> void:
	Luck.tie()
	refresh()


# --- Conversations ---------------------------------------------------------------------------

## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	if not action.begins_with("names_"):
		return ""
	var karma: Karma = player.get("karma")
	var relations: Relations = player.get("relations")
	match action:
		"names_sallow_wall":
			DialogueState.set_flag("names_sallow_wall")
			karma.record("Hung Emric Sallow's name where only his mother can read it", 4)
			relations.change(DWELLERS, 4)
		"names_sallow_out":
			DialogueState.set_flag("names_sallow_out")
			karma.record("Hung Emric Sallow's name for Dagbore to read", -4)
			relations.change(DWELLERS, -4)
		"names_sallow_late":
			DialogueState.set_flag("names_sallow_out")
			karma.record("Hung Emric Sallow's name", 3)
			relations.change(DWELLERS, 2)
		"names_sallow_turn":
			DialogueState.clear_flag("names_sallow_wall")
			DialogueState.set_flag("names_sallow_out")
		"names_crew_tell":
			DialogueState.set_flag("names_crew_told")
			karma.record("Told Ren Sogabe that Crew 41 are alive", 2)
		"names_quill_tell":
			DialogueState.set_flag("names_quill_told")
			karma.record("Told Harl Quill his boy's alive", 5)
			relations.change(DWELLERS, 6)
		"names_square":
			DialogueState.set_flag("names_squared")
			karma.record("Paid back the offering box", 3)
			relations.change(DWELLERS, 3)
	refresh()
	return ""


func _find_keeper() -> Npc:
	for node in get_tree().get_nodes_in_group("npcs"):
		if node is Npc and (node as Npc).npc_id == "sogabe":
			return node as Npc
	return null


func _kin(player: Node) -> int:
	return (player.get("inventory") as Inventory).count(Traders.KIN)


func _spend(player: Node, kin: int) -> bool:
	if _kin(player) < kin:
		return false
	(player.get("inventory") as Inventory).remove(Traders.KIN, kin)
	return true

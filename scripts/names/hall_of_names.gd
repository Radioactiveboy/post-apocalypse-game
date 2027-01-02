class_name HallOfNames
extends Node3D
## The Hall of Names (慰霊堂), on the west concourse between an alley and the
## Dagbore Employment Centre, in what used to be the GRILL: a drawer for each
## of the block's dead workers, with a face, a name and nine seconds of them
## talking, for as long as somebody pays. Ren Sogabe keeps it, and lives over
## it with Itsuki. Built like the other single units (the node on the front
## line, centred, concourse toward -Z, the unit running back to +Z), out of
## HallFront, HallRoom and HallLoft. It has no door and never shuts.
##
##  - The rack in arrears: sixteen people with nobody left to pay, wiped one
##    every second day (HallLedger). Play them on the projector (HallGhost),
##    pay to keep them lit, or have the core out and sell it.
##  - The offering box: light a joss stick, or have the lid off it, once, and
##    be cursed for it.
##  - The machine: a Kin for a printed fortune, or a kick for a worse one, good
##    or bad for a day (Luck, which leans on karma). Bad ones can be tied to
##    its cables.
##  - Ren, Itsuki and Harl Quill (NamesLines): Emric Sallow can be lit, with
##    his name on or without, and Brannick's crew's people can be told.
##
## It also keeps Luck's and the ledger's time by the hive's clock.
##
## DialogueState flags: "names_robbed" (you had the lid off), "names_squared"
## (you've paid it back), "names_sallow_wall" and "names_sallow_out" (Emric's
## lit without his name, or with it), "names_crew_told" (Ren knows Brannick's crew are
## alive), "names_quill_told" (Harl knows Tam is), "names_core_taken" (you've
## had a core out) and "names_core_told" (Ren's had a word about it).

const GROUP := "hall_of_names"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 3
const SLOT := 2
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL

const INCENSE_PRICE := 1
const NAME_PRICE := 5
const DRAW_PRICE := 1
const LID_KIN := 18
const INCENSE_KARMA := 1
const NAME_KARMA := 3
const LID_KARMA := -8
const LID_STANDING := -5
const CORE_KARMA := -5
const CORE_STANDING := -3
## How a kick leans the machine, next to Luck.INCENSE_GRACE.
const KICK_GRACE := -0.5
const DWELLERS := "heights_dwellers"

const KEEPER_POST := Vector3(3.38, 0.05, 2.4)
const MOURNER_POST := Vector3(2.5, 0.05, 4.5)

var room: HallRoom

var _last_hour := -1.0
## Which of NamesLines.UNPAID the rack's menu is on.
var _looking_at := 0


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
	# (Off to the left of it, or it gets in the way of talking to Ren.)
	_add_spot("OfferingBox", "Use", "Offering box", HallRoom.BOX + Vector3(-0.35, 0.0, -0.7), Vector3(1.3, 2.0, 0.9), Vector3(0.35, 0.85, 0.6), _open_box)
	_add_spot("Fortunes", "Use", "Fortune machine", HallRoom.MACHINE + Vector3(-0.75, 0.0, 0.0), Vector3(0.9, 2.0, 1.1), Vector3(0.35, 1.3, 0.0), _open_machine)
	_add_spot("Arrears", "Look through", "Drawers in arrears", HallRoom.RACK * Vector3(1.0, 0.0, 1.0) + Vector3(0.65, 0.0, 0.0), Vector3(1.1, 2.0, 1.7), Vector3(-0.5, 1.6, 0.0), _open_rack)
	_place_people()
	_follow_clock.call_deferred()
	refresh()


## Puts up what's been put up (after a load, or anything changing).
func refresh() -> void:
	room.show_rack()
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
	Townsfolk.add_spot(self, "names_loft", HallLoft.SPLICER_POST, HallLoft.TERMINAL)
	Townsfolk.add_spot(self, "pay_respects", Vector3(-1.35, 0.0, 3.3), HallRoom.PROJECTOR)
	Townsfolk.add_spot(self, "pay_respects", Vector3(-1.5, 0.0, 1.0), Vector3(-3.7, 1.8, 1.0))
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 2.4, 6.4)), Vector3(0.0, 0.0, -1.7), Vector3(0.0, 0.0, FRONT_WALL + 1.0))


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
		HallLedger.pass_hours(fposmod(hour - _last_hour, 24.0))
		if tied and not Luck.has_fortune():
			refresh()
		else:
			room.show_rack()
	_last_hour = hour


# --- The offering box ----------------------------------------------------------------

func _open_box(player: Node) -> void:
	var spec := {
		"kicker": "Hall of Names", "title": "Offering box", "status": "The old pine box, with a card reader taped to it and a lot of coins in the bottom.",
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
		["incense", "Light a joss stick (%d Kin)" % INCENSE_PRICE, kin >= INCENSE_PRICE and not Luck.state.has("grace")],
	]
	if not DialogueState.has_flag("names_robbed"):
		options.append(["force", "Force the lid", true])
	options.append(["leave", "Leave it be", true])
	return options


func _use_box(id: String, player: Node) -> Variant:
	match id:
		"incense":
			return light_incense(player)
		"force":
			_force_lid(player)
	return null


## It stays on till you next draw a fortune. Once a day it's a good deed; after
## that it's only a nice smell.
func light_incense(player: Node) -> String:
	if Luck.state.has("grace") or not _spend(player, INCENSE_PRICE):
		return ""
	Luck.state["grace"] = Luck.INCENSE_GRACE
	HallKit.play(self, "bell", HallRoom.BOX + Vector3.UP)
	if not Luck.state.has("incense"):
		Luck.state["incense"] = Luck.DAY
		(player.get("karma") as Karma).record("Lit incense in the Hall of Names", INCENSE_KARMA)
	return "You twist the end and it comes on, red, with all the others. The bell's a recording, and goes on longer than it should. Whatever you draw next, somebody's put a word in."


func _force_lid(player: Node) -> void:
	if DialogueState.has_flag("names_robbed"):
		return
	DialogueState.set_flag("names_robbed")
	(player.get("inventory") as Inventory).add(Traders.KIN, LID_KIN)
	(player.get("karma") as Karma).record("Robbed the dead", LID_KARMA)
	(player.get("relations") as Relations).change(DWELLERS, LID_STANDING)
	Luck.curse()
	room.show_tied(false)
	player.emit_signal("message", "%d Kin. Every face in the hall goes out, and comes back looking at you." % LID_KIN)
	var keeper := _find_keeper()
	if keeper:
		CombatText.say(keeper, "I'm not going to stop you. They might.")


# --- The rack in arrears --------------------------------------------------------------------

func _open_rack(player: Node) -> void:
	if HallLedger.of(_looking_at) != "" and HallLedger.next() >= 0:
		_looking_at = HallLedger.next()
	var spec := {
		"kicker": "Drawers in arrears", "title": NamesLines.UNPAID[_looking_at][1], "status": _rack_status(),
		"options": _rack_options(player),
	}
	spec["on_choose"] = func(id: String) -> Variant:
		if id == "play":
			play_recording.call_deferred(player)
			return null
		if id == "leave":
			return null
		var said := _use_rack(id, player)
		var menu := ChoiceMenu.current(get_tree())
		menu.set_heading(NamesLines.UNPAID[_looking_at][1], _rack_status())
		menu.set_options(_rack_options(player), id)
		return said
	ChoiceMenu.open_for(player, spec)


func _rack_status() -> String:
	var where := "%d of %d. " % [_looking_at + 1, NamesLines.UNPAID.size()]
	match HallLedger.of(_looking_at):
		HallLedger.KEPT:
			return where + "Paid up. That's your Kin."
		HallLedger.TAKEN:
			return where + "Empty. There's a socket, and it's still warm."
		HallLedger.WIPED:
			return where + "Wiped. The drawer's to let."
	return where + "Nobody's paying. Wiped in %d hours." % ceili(HallLedger.hours_for(_looking_at))


func _rack_options(player: Node) -> Array:
	var how := HallLedger.of(_looking_at)
	var options := [["play", "Play the recording", how == "" or how == HallLedger.KEPT]]
	if how == HallLedger.TAKEN:
		options.append(["return", "Put a core back", (player.get("inventory") as Inventory).count(HallLedger.CORE) > 0])
	else:
		options.append(["keep", "Keep them lit (%d Kin)" % NAME_PRICE, how == "" and _kin(player) >= NAME_PRICE])
		options.append(["take", "Take the core out", how == "" or how == HallLedger.KEPT])
	options.append(["next", "Next drawer", true])
	options.append(["leave", "Leave them be", true])
	return options


func _use_rack(id: String, player: Node) -> String:
	match id:
		"keep":
			return keep_lit(_looking_at, player)
		"take":
			return take_core(_looking_at, player)
		"return":
			return return_core(_looking_at, player)
		"next":
			_looking_at = (_looking_at + 1) % NamesLines.UNPAID.size()
	return ""


## Puts whoever it is up over the projector, and turns you round to see.
func play_recording(player: Node) -> void:
	var entry := NamesLines.UNPAID[_looking_at]
	room.ghost.play(int(entry[0]), '"%s"' % entry[2])


func keep_lit(who: int, player: Node) -> String:
	if HallLedger.of(who) != "" or not _spend(player, NAME_PRICE):
		return ""
	HallLedger.settle(who, HallLedger.KEPT)
	if not Luck.state.has("name"):
		Luck.state["name"] = Luck.DAY
		(player.get("karma") as Karma).record("Paid to keep somebody lit", NAME_KARMA)
		(player.get("relations") as Relations).change(DWELLERS, 1)
	HallKit.play(self, "bell", HallRoom.RACK, -4.0)
	room.show_rack()
	return "The red goes blue, and the picture stops shaking. They'll be here as long as the hall is."


func take_core(who: int, player: Node) -> String:
	var how := HallLedger.of(who)
	if how != "" and how != HallLedger.KEPT:
		return ""
	if (player.get("inventory") as Inventory).add(HallLedger.CORE) < 1:
		return "You've nowhere to put it."
	HallLedger.settle(who, HallLedger.TAKEN)
	DialogueState.set_flag("names_core_taken")
	(player.get("karma") as Karma).record("Took a recording of the dead to sell", CORE_KARMA)
	(player.get("relations") as Relations).change(DWELLERS, CORE_STANDING)
	HallKit.play(self, "core", HallRoom.RACK)
	if room.ghost.who == int(NamesLines.UNPAID[who][0]):
		room.ghost.stop()
	room.show_rack()
	return "It comes out with a click. The face looks at you a second longer than it's got the power to, and goes."


## Whoever's core it was, it goes back in the drawer you're at.
func return_core(who: int, player: Node) -> String:
	if HallLedger.of(who) != HallLedger.TAKEN or not (player.get("inventory") as Inventory).remove(HallLedger.CORE, 1):
		return ""
	HallLedger.settle(who, HallLedger.KEPT)
	(player.get("karma") as Karma).record("Put a recording back in its drawer", -CORE_KARMA - 2)
	(player.get("relations") as Relations).change(DWELLERS, -CORE_STANDING - 1)
	HallKit.play(self, "core", HallRoom.RACK)
	room.show_rack()
	return "It takes a moment to find its place. Then somebody's there, half way through a word, as if you'd only interrupted. Ren's written PAID on the front, in very small letters."


# --- Fortunes ----------------------------------------------------------------------------

func _open_machine(player: Node) -> void:
	var status := "It used to sell drinks. The screen says INSERT, and then thinks about it."
	if Luck.has_fortune():
		status = "%s, for another %d hours." % [Luck.title(), Luck.hours_left()]
	ChoiceMenu.open_for(player, {
		"kicker": "Hall of Names", "title": "Fortune machine", "status": status,
		"options": [
			["draw", "Put a coin in (%d Kin)" % DRAW_PRICE, not Luck.has_fortune() and _kin(player) >= DRAW_PRICE],
			["kick", "Kick it", not Luck.has_fortune()],
			["read", "Read yours again", Luck.has_fortune()],
			["tie", "Tie it to the cables", Luck.can_tie()],
			["leave", "Leave it be", true],
		],
		"on_choose": func(id: String) -> Variant:
			match id:
				"draw":
					draw_fortune.call_deferred(player)
				"kick":
					kick_machine.call_deferred(player)
				"read":
					FortuneSlip.open_for.call_deferred(player, tie_fortune)
				"tie":
					tie_fortune()
					return "Folded, knotted, and left with the rest. Some of it stays here. Some of it's got to go home with you."
			return null,
	})


## The drum turns, and it prints you one.
func draw_fortune(player: Node) -> void:
	if Luck.has_fortune() or not _spend(player, DRAW_PRICE):
		return
	HallKit.play(self, "sticks", HallRoom.MACHINE + Vector3.UP * 1.0)
	_print_fortune(player, 1.7)


## Free, and it holds it against you.
func kick_machine(player: Node) -> void:
	if Luck.has_fortune():
		return
	HallKit.play(self, "kick", HallRoom.MACHINE + Vector3.UP * 0.6)
	Luck.state["grace"] = float(Luck.state.get("grace", 0.0)) + KICK_GRACE
	_print_fortune(player, 1.5)


func _print_fortune(player: Node, wait: float) -> void:
	Luck.draw((player.get("karma") as Karma).tilt())
	HallKit.play(self, "print", HallRoom.MACHINE + Vector3.UP * 0.7)
	FortuneSlip.open_for(player, tie_fortune, wait)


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
			karma.record("Lit a drawer for Emric Sallow that only his mother can find", 4)
			relations.change(DWELLERS, 4)
		"names_sallow_out":
			DialogueState.set_flag("names_sallow_out")
			karma.record("Lit Emric Sallow's drawer for Dagbore to read", -4)
			relations.change(DWELLERS, -4)
		"names_sallow_late":
			DialogueState.set_flag("names_sallow_out")
			karma.record("Lit Emric Sallow's drawer", 3)
			relations.change(DWELLERS, 2)
		"names_sallow_turn":
			DialogueState.clear_flag("names_sallow_wall")
			DialogueState.set_flag("names_sallow_out")
		"names_crew_tell":
			DialogueState.set_flag("names_crew_told")
			karma.record("Told Ren Sogabe that the lost crew are alive", 2)
		"names_quill_tell":
			DialogueState.set_flag("names_quill_told")
			karma.record("Told Harl Quill his boy's alive", 5)
			relations.change(DWELLERS, 6)
		"names_core_tell":
			DialogueState.set_flag("names_core_told")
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

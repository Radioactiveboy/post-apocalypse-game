class_name FoundryShift
extends Node
## Runs a Dagbore hand's shifts at Foundry 9. The gate, the carrier and the
## depot are DagboreShift's; from there, hands on the foundry line
## (DagboreLabour.line()) draw an apron and go through the foundry's door to
## the FoundryFloor instead of down the shaft.
##
## A shift is HEATS heats of metal, each worked through four stations: melt
## it (BlastGame), skim it (SkimGame), pour it (PourGame) and stack what came
## out sound (StackGame). Between the heats something can go wrong. Berta
## Kolvane, the line foreman, pays you on what's on the pallets.
##
## The first shift is the quest "Number Two ladle": the last hand on it went
## in, his tally's in the slag, and who hears about it is up to you.
##
## Everything's kept in DialogueState.flags, so conversations can test it and
## it's saved with them:
##
##   dagbore_foundry   you're on this line (kept by DagboreLabour)
##   foundry_kit       you've an apron signed out, this shift
##   foundry_up        you last came into the depot by the foundry's door
##   foundry_order     which of FoundryKit.ORDERS it's for
##   foundry_heat      heats finished this shift (a number)
##   foundry_step      where this heat's got to (Step)
##   foundry_melt      how well it was melted, 0 to 1
##   foundry_skim      ...and skimmed
##   foundry_sound     castings waiting to be stacked
##   foundry_stacked   castings stacked this shift
##   foundry_incident  what's gone wrong this shift (Incident)
##   foundry_breaking  a breakout's running
##   foundry_docked    ...and somebody else had to stop it
##   foundry_helped    you gave the hand who fainted some water
##   foundry_luck      you touched the bull
##   foundry_good      the quota's stacked
##   foundry_done      both heats are over, pay owing
##   foundry_paid      this shift's been paid
##   foundry_tally     you've found the tally (kept)
##   foundry_told      Kolvane's had her answer: the story's over (kept)
##   foundry_kept      ...and it was that there was nothing in the slag
##   foundry_handed    ...or it was his tally
##   foundry_shifts    shifts paid for (a number, kept)

enum Step { BLAST, SKIM, POUR, STACK }
enum Incident { NONE, BREAKOUT, FAINT }

const QUEST := "number_two_ladle"
const LINE := "foundry"
const GROUP := "foundry_shift"
## Forgotten when you get home: they belong to one shift.
const SHIFT_FLAGS: Array[String] = ["foundry_kit", "foundry_up", "foundry_order", "foundry_heat", "foundry_step", "foundry_melt", "foundry_skim", "foundry_sound", "foundry_stacked", "foundry_incident", "foundry_breaking", "foundry_docked", "foundry_helped", "foundry_luck", "foundry_good", "foundry_done", "foundry_paid"]
const HEATS := 2
## Castings on the pallets that make a shift.
const QUOTA := 6
const PAY := 9
const PAY_TRUSTED := 11
const BOUNTY := 12
const PAY_OVER := 1
## For every last one sound and stacked.
const PAY_PERFECT := 3
const DOCKED := 3
## Standing with Dagbore, over a shift's usual (DagboreLabour): for every last
## one stacked, for having to be shoved aside, and for the tally.
const STANDING_PERFECT := 2
const STANDING_DOCKED := -2
const STANDING_HANDED := 8
## What foundry gauntlets add to how well you skim.
const GAUNTLETS := 0.08
const HOURS := 10.0
## Shifts until the line's running as fast as it goes.
const FULL_PACE := 8.0
const LUCK := 0.12
const CHECK_TIME := 0.25

var _player: Node3D
var _quests: QuestLog
var _tracker: QuestTracker
var _loader: AreaLoader
var _check_in := 0.0


static func find(tree: SceneTree) -> FoundryShift:
	return tree.get_first_node_in_group(GROUP) as FoundryShift if tree else null


# --- What's been done ----------------------------------------------------------

static func on_line() -> bool:
	return DagboreLabour.is_enrolled() and DagboreLabour.line() == LINE


static func flag(id: String) -> bool:
	return DialogueState.has_flag(id)


static func number(id: String) -> int:
	return int(DialogueState.flags.get(id, 0))


static func grade(id: String) -> float:
	return float(DialogueState.flags.get(id, 1.0))


static func step() -> Step:
	return number("foundry_step") as Step


## Still on the first shift's story.
static func is_story() -> bool:
	return not flag("foundry_told")


## Kolvane has your pay.
static func owes_word() -> bool:
	return flag("foundry_done") and not flag("foundry_paid")


static func order() -> Dictionary:
	return FoundryKit.ORDERS[number("foundry_order") % FoundryKit.ORDERS.size()]


## How hard the line's run, 0 to 1: it gets quicker the more shifts you do.
static func pace() -> float:
	return clampf(number("foundry_shifts") / FULL_PACE, 0.0, 1.0)


## What this shift's worth so far.
static func due() -> int:
	var stacked := number("foundry_stacked")
	var kin := stacked * PAY_OVER
	if flag("foundry_good"):
		kin = (PAY_TRUSTED if flag("foundry_handed") else PAY) + (stacked - QUOTA) * PAY_OVER
		if stacked >= HEATS * PourGame.MOULDS:
			kin += PAY_PERFECT
	return maxi(kin - (DOCKED if flag("foundry_docked") else 0), 0)


# --- Running it ----------------------------------------------------------------

func bind(player: Node3D, quests: QuestLog, tracker: QuestTracker, loader: AreaLoader) -> void:
	_player = player
	_quests = quests
	_tracker = tracker
	_loader = loader
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	loader.area_changed.connect(_on_area_changed)


func _process(delta: float) -> void:
	_check_in -= delta
	if _check_in > 0.0 or not DagboreLabour.is_enrolled():
		return
	_check_in = CHECK_TIME
	if on_line() and _quests.stage(QUEST) == "":
		_quests.start(QUEST)
	var here := _loader.current if _loader.current in [DagboreDepot.AREA, FoundryFloor.AREA] else "megablock"
	_tracker.set_waypoint(QUEST, _waypoint(), here)


func _waypoint() -> Variant:
	if not _quests.is_active(QUEST) or not on_line():
		return null
	match _loader.current:
		"megablock":
			return DagboreShift.BOSS_POST + Vector3.UP * 1.5
		DagboreDepot.AREA:
			var depot := DagboreDepot.find(get_tree())
			return depot.next_position() if depot else null
		FoundryFloor.AREA:
			var works := FoundryFloor.find(get_tree())
			return works.work_position() if works else null
	return null


func _on_area_changed(area: String) -> void:
	_check_in = 0.0
	match area:
		"megablock":
			for id in SHIFT_FLAGS:
				DialogueState.clear_flag(id)
		DagboreDepot.AREA:
			if on_line():
				_move_quest("kit")
				if not flag("foundry_up"):
					DagboreDepot.find(get_tree()).escort()
		FoundryFloor.AREA:
			_move_quest("first_heat")


func _move_quest(stage: String) -> void:
	if _quests.is_active(QUEST):
		_quests.set_stage(QUEST, stage)


func _say(text: String) -> void:
	_player.emit_signal("message", text)


# --- The depot -------------------------------------------------------------------

func draw_kit(player: Node) -> void:
	if flag("foundry_kit"):
		player.emit_signal("message", "You're wearing it. Pike has written down that you're wearing it")
		return
	if flag("foundry_paid"):
		player.emit_signal("message", "Your shift's over. Pike has already hung the apron up")
		return
	DialogueState.set_flag("foundry_kit")
	DialogueState.flags["foundry_order"] = randi() % FoundryKit.ORDERS.size()
	player.emit_signal("message", "Issued: one leather apron, one pair of gloves. There's a name inked out in the collar")
	_move_quest("door")
	var depot := DagboreDepot.find(get_tree())
	if depot:
		depot.escort()


func go_in(player: Node) -> void:
	if not on_line():
		player.emit_signal("message", "The lamp goes red when your card comes near it. Vetch can change your line, back at the gate")
	elif flag("foundry_paid"):
		player.emit_signal("message", "You've done your shift. The carrier home is by the roll door")
	elif not flag("foundry_kit"):
		player.emit_signal("message", "Not without an apron. The stores hatch is across the hall")
	else:
		_loader.travel(FoundryFloor.AREA)


func go_out(player: Node) -> void:
	if owes_word():
		player.emit_signal("message", "Kolvane has your pay. You're not leaving it with her")
		return
	DialogueState.set_flag("foundry_up")
	_loader.travel(DagboreDepot.AREA)


# --- The work ----------------------------------------------------------------------

func blasted(how_well: float) -> void:
	DialogueState.flags["foundry_melt"] = how_well
	_go_to(Step.SKIM)


func skimmed(how_well: float) -> void:
	DialogueState.flags["foundry_skim"] = minf(how_well + (LUCK if flag("foundry_luck") else 0.0) + (GAUNTLETS if _in_gauntlets() else 0.0), 1.0)
	_go_to(Step.POUR)


func _in_gauntlets() -> bool:
	return (_player.get("equipment") as Equipment).get_item("hands") == "foundry_gauntlets"


## Something in the slag that isn't slag.
func tally_found() -> void:
	if flag("foundry_tally"):
		return
	DialogueState.set_flag("foundry_tally")
	_say("There was a brass tally in the slag. SALLOW, E. No. 2 LADLE")


func poured(sound: int) -> void:
	DialogueState.flags["foundry_sound"] = sound
	if sound == 0:
		_say("Nothing worth stacking. It goes back in the furnace, and so does the time")
		_heat_over()
	else:
		_go_to(Step.STACK)


func stacked(castings: int) -> void:
	DialogueState.flags["foundry_stacked"] = number("foundry_stacked") + castings
	_heat_over()


func _go_to(next: Step) -> void:
	DialogueState.flags["foundry_step"] = next
	_check_in = 0.0


func _heat_over() -> void:
	AutoSave.request(get_tree())
	DialogueState.flags["foundry_sound"] = 0
	DialogueState.flags["foundry_heat"] = number("foundry_heat") + 1
	if number("foundry_stacked") >= QUOTA:
		DialogueState.set_flag("foundry_good")
	_go_to(Step.BLAST)
	if number("foundry_heat") >= HEATS:
		DialogueState.set_flag("foundry_done")
		_say("That's the shift. %d on the pallets. Kolvane's by the door with the pay book" % number("foundry_stacked"))
		_move_quest("tally")
	else:
		_go_wrong()


## Something always does.
func _go_wrong() -> void:
	var what := Incident.BREAKOUT
	if not is_story():
		var roll := randf()
		what = Incident.BREAKOUT if roll < 0.45 else (Incident.FAINT if roll < 0.8 else Incident.NONE)
	set_incident(what)


func set_incident(what: Incident) -> void:
	DialogueState.flags["foundry_incident"] = what
	match what:
		Incident.BREAKOUT:
			DialogueState.set_flag("foundry_breaking")
			_say("Number Two's let go! Get on the clay gun")
			_move_quest("breakout")
		Incident.FAINT:
			_say("Somebody's gone down over by the rail. It's the heat")
		_:
			_say("One heat done, one to go. The furnace is charged again")


func breakout_stopped(in_time: bool) -> void:
	DialogueState.clear_flag("foundry_breaking")
	if in_time:
		_say("The clay holds. Kolvane looks at the floor, then at you, and nods once")
	else:
		DialogueState.set_flag("foundry_docked")
		_say("Two hands shove you aside and ram it shut. That'll come out of your packet")
	_move_quest("second_heat")
	_check_in = 0.0
	AutoSave.request(get_tree())


## Everyone at the foundry says you should. Nobody does.
func touch_bull(player: Node) -> void:
	if flag("foundry_luck"):
		player.emit_signal("message", "Once was enough. Your palm agrees")
		return
	DialogueState.set_flag("foundry_luck")
	(player.get("stats") as SurvivalStats).damage(4.0)
	player.emit_signal("message", "It takes the print off your thumb. That's supposed to be the lucky part")


# --- Conversations -------------------------------------------------------------------

func dialogue_action(action: String, player: Node) -> String:
	match action:
		"line_foundry":
			DagboreLabour.transfer(LINE)
			_check_in = 0.0
		"line_shaft":
			DagboreLabour.transfer("shaft")
			_check_in = 0.0
		"foundry_pay":
			_pay(player, due())
		"foundry_water":
			(player.get("relations") as Relations).change("heights_dwellers", 3)
			(player.get("karma") as Karma).record("Gave your water to a hand who'd fainted at Foundry 9", 4)
		"foundry_keep":
			_settle(player, "foundry_kept", 0, "kept")
			(player.get("relations") as Relations).change("heights_dwellers", 10)
			(player.get("karma") as Karma).record("Kept a dead man's debt off his mother", 8)
		"foundry_hand":
			_settle(player, "foundry_handed", BOUNTY, "handed")
			(player.get("relations") as Relations).change("heights_dwellers", -10)
			(player.get("karma") as Karma).record("Handed in Emric Sallow's tally, and his debts with it", -8)
	return ""


func _settle(player: Node, how: String, extra: int, stage: String) -> void:
	var kin := due() + extra
	DialogueState.set_flag("foundry_told")
	DialogueState.set_flag(how)
	_pay(player, kin, STANDING_HANDED if how == "foundry_handed" else 0)
	_quests.set_stage(QUEST, stage)


func _pay(player: Node, kin: int, extra_standing := 0) -> void:
	DialogueState.set_flag("foundry_paid")
	var standing := (DagboreLabour.SHIFT_STANDING if flag("foundry_good") else DagboreLabour.SHORT_STANDING) + extra_standing
	if number("foundry_stacked") >= HEATS * PourGame.MOULDS:
		standing += STANDING_PERFECT
	if flag("foundry_docked"):
		standing += STANDING_DOCKED
	if kin > 0:
		(player.get("inventory") as Inventory).add("imperial_kin", kin)
	player.emit_signal("message", "Paid %d Kin" % kin + DagboreLabour.credit_shift(player, "foundry", standing))
	AutoSave.request(get_tree())

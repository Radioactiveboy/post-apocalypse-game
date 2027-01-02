class_name DagboreShift
extends Node
## Runs a Dagbore hand's shifts, from the transit gate to the bottom of Deep
## Shaft 7 and back. Once you've enrolled (DagboreLabour), Rurik Vetch
## (CrewBoss) waits at the gate (TransitGate); telling him you're ready opens
## it, and a crew carrier takes you to the DagboreDepot. You draw a pick at
## the stores, ride the cage down, do the work, and come back up to Vetch for
## your pay.
##
## The first shift is the quest "The lost crew" (QuestLog "shaft_seven"), in
## DeepShaft: the last crew aren't dead, they've walked off and walled
## themselves in, and what you tell Vetch about it is up to you. After that
## it's a job of work, as often as you like, in a different set of OreDrives
## each time: QUOTA pieces of ore out of the walls. Vetch weighs in what's in
## your pack, and you can try keeping the alien metals back to sell yourself.
##
## Hands on the foundry line come out the same way, and are FoundryShift's
## from the depot on.
##
## Everything's kept in DialogueState.flags, so conversations can test it and
## it's saved with them:
##
##   shaft_kit        you've a lamp and pick signed out, this shift
##   shaft_up         you last came into the depot by the cage
##   shaft_cleared    how many of the first shift's falls are gone (a number)
##   shaft_steam      its burst steam main is shut off
##   shaft_charge     you're carrying a cutting charge there
##   shaft_power      its generator's running, and the bridge is down
##   shaft_rats_dead  the first shift's Sub-Rats are dead
##   shaft_opened     you've dug through to the last crew
##   shaft_found      you've talked to them (conversation)
##   shaft_told       Vetch has had his answer: the story's over
##   shaft_covered    ...and it was that there's nobody down there
##   shaft_reported   ...or it was where they are
##   shaft_seed       a later shift's number: what OreDrives is built from
##   shaft_last       the kind of room that one starts with (kept)
##   shaft_seams      which of its seams are mined, as bits
##   shaft_events     which of OreDrives.Event have happened, as bits
##   shaft_mined      pieces of ore mined this shift
##   shaft_strange    ...and some of it was alien metal
##   shaft_done       the quota's met, pay owing
##   shaft_paid       this shift's been paid
##   shaft_shifts     shifts paid for (a number)

const QUEST := "shaft_seven"
const GROUP := "dagbore_shift"
## Forgotten when you get home: they belong to one shift.
const SHIFT_FLAGS: Array[String] = ["shaft_kit", "shaft_up", "shaft_done", "shaft_paid", "shaft_seed", "shaft_seams", "shaft_events", "shaft_mined", "shaft_strange"]
## Pieces of ore in a shift, once there's no story to it.
const QUOTA := 8
const PAY := 15
const BOUNTY := 25
## What a shift pays once Dagbore think you're theirs.
const PAY_TRUSTED := 18
## On top of that: a piece over the quota, and a piece of alien metal.
const PAY_OVER := 1
const PAY_STRANGE := 3
## What they dock you for having some in your boots, and how likely they are to
## look: this much, and this much more for every piece.
const DOCKED := 6
const SEARCHED := 0.1
const SEARCHED_PIECE := 0.09
## Standing with Dagbore, over a shift's usual (DagboreLabour): for telling
## them where the crew is, for bringing up this many over the quota, and for
## handing in metal they've no name for.
const STANDING_REPORT := 10
const STANDING_EXTRA := 1
const EXTRA_PIECES := 4
const HOURS_OUT := 2.0
const HOURS_WORKED := 14.0
## A shift makes you this many times as hungry and thirsty as idling would.
const EFFORT := 2.0
const BOSS_POST := Vector3(1.9, 0.0, 41.8)
const CHECK_TIME := 0.25

var _player: Node3D
var _quests: QuestLog
var _tracker: QuestTracker
var _loader: AreaLoader
var _boss: CrewBoss
var _check_in := 0.0
## Waiting for the conversation to finish: see dialogue_action().
var _boarding := false
var _riding := false


static func find(tree: SceneTree) -> DagboreShift:
	return tree.get_first_node_in_group(GROUP) as DagboreShift if tree else null


# --- What's been done ----------------------------------------------------------

static func flag(id: String) -> bool:
	return DialogueState.has_flag(id)


static func cleared() -> int:
	return int(DialogueState.flags.get("shaft_cleared", 0))


static func shifts() -> int:
	return int(DialogueState.flags.get("shaft_shifts", 0))


static func mined() -> int:
	return int(DialogueState.flags.get("shaft_mined", 0))


## Still on the first shift's story.
static func is_story() -> bool:
	return not flag("shaft_told")


## Vetch wants a word: an answer, or your pay's ready.
static func owes_word() -> bool:
	return flag("shaft_found") if is_story() else flag("shaft_done") and not flag("shaft_paid")


static func pay() -> int:
	return PAY_TRUSTED if flag("shaft_reported") else PAY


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
	if _boarding and not _talking() and not _loader.is_busy():
		_boarding = false
		_ride_out()
	_check_in -= delta
	if _check_in > 0.0 or not DagboreLabour.is_enrolled():
		return
	_check_in = CHECK_TIME
	if DagboreLabour.place_on_open_line():
		_player.message.emit("Dagbore have moved you to Deep Shaft 7. Your old line is pending open vacancies")
	var past := DagboreLabour.credit_past(_player)
	if past != "":
		_player.message.emit(past)
	if _quests.stage(QUEST) == "" and not FoundryShift.on_line():
		_quests.start(QUEST)
	if _boss == null:
		_post_boss()
	var here := _loader.current if _loader.current in [DagboreDepot.AREA, MineWorkings.AREA] else "megablock"
	_tracker.set_waypoint(QUEST, _waypoint(), here)


func _talking() -> bool:
	var box := get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	return box != null and box.is_open()


## Vetch, at the gate from the day you sign on.
func _post_boss() -> void:
	_boss = CrewBoss.new()
	_boss.name = "GateVetch"
	_boss.position = BOSS_POST
	_loader.megablock.add_child(_boss)
	_boss.face(Vector3(0.0, 1.5, 34.0))


func _waypoint() -> Variant:
	if not _quests.is_active(QUEST) or FoundryShift.on_line():
		return null
	match _loader.current:
		"megablock":
			return BOSS_POST + Vector3.UP * 1.5
		DagboreDepot.AREA:
			var depot := DagboreDepot.find(get_tree())
			return depot.next_position() if depot else null
		MineWorkings.AREA:
			var shaft := MineWorkings.find(get_tree())
			return shaft.work_position() if shaft else null
	return null


func _on_area_changed(area: String) -> void:
	_check_in = 0.0
	match area:
		"megablock":
			_clock_off()
		DagboreDepot.AREA when not FoundryShift.on_line():
			_move_quest("kit")
			if not flag("shaft_up") and not owes_word():
				DagboreDepot.find(get_tree()).escort()
		MineWorkings.AREA:
			_move_quest("dig")


## Home, however you got there: the pick's handed in, and next time's a
## fresh shift somewhere else.
func _clock_off() -> void:
	for id in SHIFT_FLAGS:
		DialogueState.clear_flag(id)


func _move_quest(stage: String) -> void:
	if _quests.is_active(QUEST):
		_quests.set_stage(QUEST, stage)


# --- Conversations -------------------------------------------------------------

func dialogue_action(action: String, player: Node) -> String:
	match action:
		"shaft_board":
			_boarding = true
		"shaft_cover":
			_settle(player, "shaft_covered", PAY, "covered")
			(player.get("relations") as Relations).change("heights_dwellers", 12)
			(player.get("karma") as Karma).record("Told Dagbore there was nobody left alive in Shaft 7", 8)
		"shaft_report":
			_settle(player, "shaft_reported", PAY + BOUNTY, "reported")
			(player.get("relations") as Relations).change("heights_dwellers", -15)
			(player.get("karma") as Karma).record("Told Dagbore where the last Shaft 7 crew were hiding", -10)
		"shaft_pay":
			_weigh_in(player, true)
		"shaft_hold":
			return _hold_back(player)
	return ""


## Hands over the ore in your pack for the shift's pay. `all` of it, or only
## what they've a name for.
func _weigh_in(player: Node, all: bool, docked := 0) -> void:
	var inventory := player.get("inventory") as Inventory
	var pieces := 0
	var strange := 0
	for id in Ores.all() if all else Ores.PLAIN:
		var count := inventory.count(id)
		if count > 0:
			inventory.remove(id, count)
			pieces += count
			strange += count if Ores.is_alien(id) else 0
	# Short of the quota, it's piece work.
	var kin := pay() + maxi(mined() - QUOTA, 0) * PAY_OVER if flag("shaft_done") else pieces * PAY_OVER
	var standing := DagboreLabour.SHIFT_STANDING if flag("shaft_done") else DagboreLabour.SHORT_STANDING
	if mined() >= QUOTA + EXTRA_PIECES:
		standing += STANDING_EXTRA
	if strange > 0:
		standing += STANDING_EXTRA
	# Caught with it in your boots, the shift does you no good at all.
	_pay(player, maxi(kin + strange * PAY_STRANGE - docked, 0), 0 if docked > 0 else standing)


## The odd metal stays in your boots, unless they look. The node to go to.
func _hold_back(player: Node) -> String:
	var kept := Ores.carried(player.get("inventory") as Inventory, true)
	if randf() >= Luck.bad(SEARCHED + SEARCHED_PIECE * kept):
		_weigh_in(player, false)
		return "kept"
	var inventory := player.get("inventory") as Inventory
	for id in Ores.ALIEN:
		inventory.remove(id, inventory.count(id))
	_weigh_in(player, false, DOCKED)
	(player.get("relations") as Relations).change("dagbore_industries", -4)
	return "searched"


func _settle(player: Node, how: String, kin: int, stage: String) -> void:
	DialogueState.set_flag("shaft_told")
	DialogueState.set_flag(how)
	for id: String in ["shaft_cleared", "shaft_steam", "shaft_charge", "shaft_power"]:
		DialogueState.clear_flag(id)
	_pay(player, kin, DagboreLabour.SHIFT_STANDING + (STANDING_REPORT if how == "shaft_reported" else 0))
	_quests.set_stage(QUEST, stage)


func _pay(player: Node, kin: int, standing: int) -> void:
	DialogueState.set_flag("shaft_paid")
	(player.get("inventory") as Inventory).add("imperial_kin", kin)
	player.emit_signal("message", "Paid %d Kin" % kin + DagboreLabour.credit_shift(player, "shaft", standing))


# --- Depot and shaft -------------------------------------------------------------

func draw_kit(player: Node) -> void:
	if flag("shaft_kit"):
		player.emit_signal("message", "You've a lamp and a pick already. Pike's counted them twice")
		return
	if flag("shaft_paid"):
		player.emit_signal("message", "Your shift's over. Pike has already put the pick back")
		return
	DialogueState.set_flag("shaft_kit")
	var flashlight := player.get("flashlight") as Flashlight
	if flashlight:
		flashlight.charge = Flashlight.FULL
	player.emit_signal("message", "Issued: one pick, and fresh cells for your lamp")
	_move_quest("cage")
	var depot := DagboreDepot.find(get_tree())
	if depot and not owes_word():
		depot.escort()


func ride_down(player: Node) -> void:
	if FoundryShift.on_line():
		player.emit_signal("message", "The wardens look at your card and don't move. You're foundry. It's the door on the right-hand wall")
	elif owes_word() and is_story():
		player.emit_signal("message", "Vetch is waiting to hear from you first")
	elif flag("shaft_paid"):
		player.emit_signal("message", "You've done your shift. The carrier home is by the roll door")
	elif not flag("shaft_kit"):
		player.emit_signal("message", "Not without a lamp and a pick. The stores hatch is on the left")
	else:
		var where := MineWorkings.SUBTITLE if is_story() else "Dagbore Industries // 11,000 m // " + OreDrives.drive_name()
		_loader.enter(MineWorkings.AREA, MineWorkings.today(), MineWorkings.TITLE, where, TransitGate.set_down(), "Back through the transit gate", RideScreen.cage(true))


func ride_up(_by: Node) -> void:
	DialogueState.set_flag("shaft_up")
	_loader.enter(DagboreDepot.AREA, DagboreDepot.new(), DagboreDepot.TITLE, DagboreDepot.SUBTITLE, TransitGate.set_down(), "Back through the transit gate", RideScreen.cage(false))


func ride_home(player: Node) -> void:
	if _riding or _loader.is_busy():
		return
	if owes_word() and not is_story():
		player.emit_signal("message", "Vetch has your pay. You're not leaving it with him")
		return
	_riding = true
	var gate := TransitGate.find(get_tree())
	gate.set_open(true)
	var worked := FoundryShift.HOURS if flag("foundry_paid") else HOURS_OUT
	_pass_time(HOURS_WORKED if flag("shaft_paid") else worked)
	await _loader.leave(RideScreen.carrier(false))
	await get_tree().create_timer(0.6).timeout
	await gate.close()
	_riding = false


func fall_cleared(count: int) -> void:
	DialogueState.flags["shaft_cleared"] = maxi(cleared(), count)
	match count:
		1:
			_player.message.emit("That's a way through. There's a noise like a kettle further in")
		2:
			DialogueState.clear_flag("shaft_charge")
			_player.message.emit("That's one way to do it. One more fall, and this one'll take a pick")
			_move_quest("last_fall")
	AutoSave.request(get_tree())


func steam_shut() -> void:
	DialogueState.set_flag("shaft_steam")
	_move_quest("power")
	AutoSave.request(get_tree())


func power_on() -> void:
	DialogueState.set_flag("shaft_power")
	_move_quest("blast")
	AutoSave.request(get_tree())


func charge_taken() -> void:
	DialogueState.set_flag("shaft_charge")
	_player.message.emit("Taken: one cutting charge. Set it on the big fall, then be somewhere else")


func lights_out() -> void:
	_move_quest("rats")


func rats_dead() -> void:
	DialogueState.set_flag("shaft_rats_dead")
	_player.message.emit("Quiet. Then, behind the rock at the far end: three knocks")
	_move_quest("tapping")


func crew_found() -> void:
	DialogueState.set_flag("shaft_opened")


# --- Ore ---------------------------------------------------------------------------

func ore_mined(seam: OreSeam) -> void:
	DialogueState.flags["shaft_seams"] = int(DialogueState.flags.get("shaft_seams", 0)) | (1 << seam.index)
	if Ores.is_alien(seam.ore):
		DialogueState.set_flag("shaft_strange")
	_count(seam.pieces, "%s%s" % [seam.label(), " x%d" % seam.pieces if seam.pieces > 1 else ""])


func shaft_event(event: int) -> void:
	DialogueState.flags["shaft_events"] = int(DialogueState.flags.get("shaft_events", 0)) | event
	AutoSave.request(get_tree())


## Dug somebody out. They've a piece of `gift` they don't want any more.
func hand_freed(gift: String) -> void:
	shaft_event(OreDrives.Event.HAND)
	(_player.get("relations") as Relations).change("heights_dwellers", 4)
	(_player.get("karma") as Karma).record("Dug a trapped hand out of Shaft 7", 5)
	if (_player.get("inventory") as Inventory).add(gift, 1) > 0:
		DialogueState.set_flag("shaft_strange")
		_count(1, "%s, from the hand you dug out" % Items.display_name(gift))


func _count(pieces: int, what: String) -> void:
	var before := mined()
	DialogueState.flags["shaft_mined"] = before + pieces
	if mined() >= QUOTA and before < QUOTA:
		DialogueState.set_flag("shaft_done")
		_player.message.emit("%s. That's the quota. Mine on for a bit extra, or take the cage up to Vetch" % what)
	else:
		_player.message.emit("%s. %d of %d" % [what, mined(), QUOTA] if mined() < QUOTA else what)
	AutoSave.request(get_tree())


# --- The carrier -------------------------------------------------------------------

## The gate opens, Vetch walks out to the carrier, and so do you.
func _ride_out() -> void:
	if _riding or _loader.current != "megablock":
		return
	_riding = true
	_player.set("input_locked", true)
	var gate := TransitGate.find(get_tree())
	var before := get_viewport().get_camera_3d()
	var camera := Camera3D.new()
	camera.name = "GateCamera"
	camera.fov = 58.0
	camera.far = 600.0
	get_parent().add_child(camera)
	camera.look_at_from_position(Vector3(-0.6, 2.2, 35.2), Vector3(0.0, 2.9, 46.0))
	camera.make_current()
	var dolly := camera.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	dolly.tween_property(camera, "global_position", Vector3(-0.4, 2.1, 38.2), 7.5)
	gate.sound_horn()
	await get_tree().create_timer(1.1).timeout
	await gate.open()
	_boss.add_collision_exception_with(gate.barrier)
	_boss.lead([Vector3(2.6, 0.0, 44.4), Vector3(4.6, 0.0, 47.4)])
	await get_tree().create_timer(2.6).timeout
	DialogueState.clear_flag("shaft_up")
	await _loader.enter(DagboreDepot.AREA, DagboreDepot.new(), DagboreDepot.TITLE, DagboreDepot.SUBTITLE, TransitGate.set_down(), "Back through the transit gate", RideScreen.carrier(true))
	if is_instance_valid(before):
		before.make_current()
	camera.queue_free()
	gate.set_open(false)
	_boss.queue_free()
	_boss = null
	_pass_time(HOURS_OUT)
	_riding = false


func _pass_time(hours: float) -> void:
	var clock := HiveClock.find(get_tree())
	if clock:
		clock.sleep(hours)
	(_player.get("stats") as SurvivalStats).work_hours(hours, EFFORT)

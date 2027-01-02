class_name LiftQuest
extends Node
## Runs "Hold the doors", the three quests that get the lift going and find
## out who stopped it (QuestLog.QUESTS):
##
##   motor_room   the key, the changed lock, a deck to hack it with, and what
##                to take the power from (MotorRoom, LiftPower)
##   every_floor  the landings, each with somebody on it (LiftStops)
##   who_signed   the cargo lift's last passenger, whose badge that is, and
##                who gets told (DraxVisit, CargoLift)
##
## Everything done is a flag, in any order: a quest's stage is the first thing
## that hasn't been. Conversations (LiftQuestLines) set most of them. What's
## come of it that isn't said to your face, this puts on the scales (DEEDS).

const MOTOR := "motor_room"
const LANDINGS := "every_floor"
const SIGNED := "who_signed"
const RIDDEN := "lift_ridden"
const TECH_FOUND := "tech_found"
const CHEMIST := "pell_told"
const PROOF := "proof_given"
## Quest -> [stage, the flag that finishes it].
const STEPS := {
	MOTOR: [["key", MotorRoom.KEY], ["lock", MotorRoom.TRIED], ["deck", "digi_deck_made"], ["hack", MotorRoom.OPEN], ["power", LiftStops.RUNNING], ["ride", RIDDEN]],
	LANDINGS: [["queue", LiftStops.QUEUE], ["two", "kings_lift_paid"], ["three", LiftStops.CUT]],
	SIGNED: [["meet", TECH_FOUND], ["badge", DraxKit.KNOWN], ["pell", CHEMIST], ["rep", PROOF]],
}
## Flag -> [what you did, and how it weighs (Karma)], once each.
const DEEDS := {
	LiftStops.QUEUE: ["Got a queue made for the lift", 4],
	LiftStops.CUT: ["Cut Floor 3's lift landing open", 2],
	"proof_jakob": ["Told Jakob's Boyz who gassed Floor 4", 16],
	"proof_kings": ["Told the Kings who gassed Floor 4", 16],
	"proof_fude": ["Gave the Daily Tile the proof about Drax", 12],
	"proof_morami": ["Sold the proof about Drax to Morami", -2],
	"proof_drax": ["Sold the proof back to Drax", -22],
}
const WEIGHED := "weighed:"
## A CHOOSE marker's over their name (m).
const OVERHEAD := 2.5

var _player: Node
var _quests: QuestLog
var _tracker: QuestTracker
var _loader: AreaLoader
var _look := 0.0
var _last := ""


func bind(player: Node, quests: QuestLog, tracker: QuestTracker) -> void:
	_player = player
	_quests = quests
	_tracker = tracker
	quests.updated.connect(func(quest_id: String, _started: bool) -> void:
		if STEPS.has(quest_id):
			_point(quest_id))
	quests.restored.connect(_point_all)
	_find_loader.call_deferred()


func _find_loader() -> void:
	_loader = get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if _loader:
		_loader.area_changed.connect(func(_area: String) -> void: _point_all())
	var lift := PassengerLift.find(get_tree())
	if lift:
		lift.arrived.connect(func(_floor: String) -> void:
			if lift.holds_player() and _quests.is_active(MOTOR):
				DialogueState.set_flag(RIDDEN))
	_point_all()


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or _player == null:
		return
	_look = 0.4
	if not DialogueState.has_flag(MotorRoom.KEY) and (_player.get("inventory") as Inventory).count(MotorRoom.KEY) > 0:
		DialogueState.set_flag(MotorRoom.KEY)
	for flag: String in DEEDS:
		if DialogueState.has_flag(flag) and not DialogueState.has_flag(WEIGHED + flag):
			DialogueState.set_flag(WEIGHED + flag)
			(_player.get("karma") as Karma).record(DEEDS[flag][0], DEEDS[flag][1])
	for quest: String in STEPS:
		_move_on(quest)
	# People walk about, and come and go.
	_point(SIGNED)


static func stage_now(quest: String) -> String:
	for step: Array in STEPS[quest]:
		if not DialogueState.has_flag(step[1]):
			return step[0]
	return "done"


func _move_on(quest: String) -> void:
	if not _quests.is_active(quest):
		return
	var now := stage_now(quest)
	if now == _quests.stage(quest):
		return
	_quests.set_stage(quest, now)
	if now != "done":
		return
	var relations := _player.get("relations") as Relations
	match quest:
		MOTOR:
			relations.change("jakobs_boyz", 6)
			_quests.set_stage(LANDINGS, stage_now(LANDINGS))
		LANDINGS:
			relations.change("heights_dwellers", 8)


# --- Where to go -----------------------------------------------------------------------

func _point_all() -> void:
	for quest: String in STEPS:
		_point(quest)


func _point(quest: String) -> void:
	if _tracker == null or _loader == null or not _quests.is_active(quest):
		return
	_tracker.set_choices(quest, _any_of(quest))
	var spot := _where(quest, _quests.stage(quest))
	if spot.is_empty():
		_tracker.set_waypoint(quest, null, _loader.current)
		return
	var area: String = spot[0]
	_tracker.set_waypoint(quest, spot[1] if _loader.current == area else null, area)


## [area, where in the world], or [] for wherever you like.
func _where(quest: String, stage: String) -> Array:
	var four := func(x: float, z: float) -> Vector3: return Megablock.side_frame(NorthDeck.SIDE) * Vector3(x, FourthFloor.FLOOR_Y + 1.4, z)
	var three := func(x: float, z: float) -> Vector3: return Megablock.side_frame(BoyzFront.SIDE) * Vector3(x, ThirdFloor.FLOOR_Y + 1.5, z)
	var hall := func(x: float, z: float) -> Vector3: return Megablock.side_frame(LiftCore.SIDE) * Vector3(x, 1.5, z)
	match [quest, stage]:
		[MOTOR, "key"]:
			if DialogueState.has_flag(WarCrew.JAKOB_DEAD):
				return [FloorFour.AREA, four.call(20.1, 27.2)]
			return [FloorThree.AREA, three.call(-1.4, 37.4)]
		[MOTOR, "lock"], [MOTOR, "hack"]:
			return [FloorFour.AREA, four.call(10.4, 50.2)]
		[MOTOR, "deck"]:
			return [FloorThree.AREA, three.call(12.3, 27.1)]
		[MOTOR, "power"]:
			return [FloorFour.AREA, four.call(MotorRoom.BOARD.x, MotorRoom.BOARD.z)]
		[MOTOR, "ride"]:
			return [FloorFour.AREA, four.call(LiftCore.ACROSS[0], 44.0)]
		[LANDINGS, "queue"]:
			return _person("hanada")
		[LANDINGS, "two"]:
			return [FloorTwo.AREA, Megablock.side_frame(LiftCore.SIDE) * Vector3(0.0, SecondFloor.FLOOR_Y + 1.5, 42.0)]
		[LANDINGS, "three"]:
			return [FloorThree.AREA, three.call(LiftCore.ACROSS[0], 44.0)]
		[SIGNED, "meet"]:
			return ["megablock", hall.call(CargoLift.CENTRE.x + 2.4, CargoLift.CENTRE.z)]
		[SIGNED, "badge"]:
			return ["megablock", hall.call(-7.4, 40.6)]
	return []


## Everybody it could be taken to, for QuestTracker.set_choices(): whoever sees
## the proof, or either of the two chemists.
func _any_of(quest: String) -> Array:
	var from: Array = []
	match [quest, _quests.stage(quest)]:
		[SIGNED, "rep"]:
			from = _quests.options(quest)
		[SIGNED, "pell"]:
			from = [{"who": "Doc Pell", "area": FloorTwo.AREA, "person": "kings_doc_pell"}, {"who": "Renji Seto", "area": "megablock", "person": "seto"}]
	var result: Array = []
	for each: Dictionary in from:
		var choice := {"name": each["who"], "area": each["area"], "at": null}
		if each.has("outcome"):
			choice["outcome"] = each["outcome"]
		if _loader.current == each["area"]:
			var who := _find(each["person"])
			if who:
				choice["at"] = who.global_position + Vector3.UP * OVERHEAD
			elif each["person"] == DraxRep.ID:
				# Where he'll be, in the morning.
				choice["at"] = Megablock.side_frame(LiftCore.SIDE) * (DraxVisit.REP + Vector3.UP * OVERHEAD)
		result.append(choice)
	return result


## Anybody at all who's about, by who they are.
func _find(id: String) -> Node3D:
	for node in get_tree().get_nodes_in_group(Nameplates.GROUP):
		if node.get("npc_id") == id:
			return node as Node3D
	return null


func _person(id: String) -> Array:
	var town := get_tree().current_scene.get_node_or_null("Megablock/Townsfolk") as Townsfolk
	var npc := town.person(id) if town else null
	return ["megablock", npc.global_position + Vector3.UP * 1.5] if npc else []

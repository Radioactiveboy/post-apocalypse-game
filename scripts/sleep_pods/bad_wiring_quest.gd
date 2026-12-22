class_name BadWiringQuest
extends Node
## Runs "Bad wiring" (QuestLog.QUESTS): Wendel Crake's pod lights are failing
## because Sub-Rats are eating the cable in the maintenance bay behind his
## shop. Crake's conversation (DialogueLibrary "pod_clerk") starts it, hands
## over the new cable and pays; this moves it on for what happens in between
## and keeps the flags his conversation reads:
##
##   pods_job        he's asked you (set by the conversation)
##   pods_rats_dead  both rats are dead, asked or not
##   pods_parts      he's given you the cable (conversation)
##   pods_short      you haven't enough cable left to finish
##   pods_fixed      both chewed lengths are replaced and the lights are on
##   pods_paid       he's paid you (conversation)

const QUEST := "bad_wiring"
const CHECK_TIME := 0.25

var _player: Node3D
var _quests: QuestLog
var _tracker: QuestTracker
var _pods: SleepPods
var _bay: PodMaintenance
var _check_in := 0.0


func bind(player: Node3D, quests: QuestLog, tracker: QuestTracker) -> void:
	_player = player
	_quests = quests
	_tracker = tracker
	quests.updated.connect(_on_updated)
	quests.restored.connect(_on_updated.bind(QUEST, false))
	_find_places.call_deferred()


func _find_places() -> void:
	_pods = SleepPods.find(get_tree())
	_bay = PodMaintenance.find(get_tree())
	if _bay:
		for cable in _bay.cables:
			cable.mended.connect(_on_mended)


func _process(delta: float) -> void:
	_check_in -= delta
	if _check_in > 0.0 or _bay == null or _pods == null or _bay.rats.is_empty():
		return
	_check_in = CHECK_TIME
	var stage := _quests.stage(QUEST)
	var alive := _bay.rats_alive()
	if alive == 0 and not DialogueState.has_flag("pods_rats_dead"):
		DialogueState.set_flag("pods_rats_dead")
	if stage == "investigate" and alive > 0 and _found_rats():
		_quests.set_stage(QUEST, "kill_rats")
	elif stage in ["investigate", "kill_rats"] and alive == 0:
		_quests.set_stage(QUEST, "report")
	var ready := stage == "rewire" and alive == 0
	for cable in _bay.cables:
		cable.can_mend = ready
	var inventory: Inventory = _player.get("inventory")
	if ready and inventory.count(ChewedCable.ITEM) < _left_to_mend():
		DialogueState.set_flag("pods_short")
	else:
		DialogueState.clear_flag("pods_short")


## You've seen them, or they've seen you.
func _found_rats() -> bool:
	if _bay.has_point(_player.global_position):
		return true
	return _bay.rats.any(func(rat: SubRat) -> bool: return rat.is_engaged())


func _left_to_mend() -> int:
	var left := 0
	for cable in _bay.cables:
		left += int(not cable.is_mended)
	return left


func _on_mended() -> void:
	var left := _left_to_mend()
	if left > 0:
		_player.message.emit("New cable clipped in. One more length to replace")
		_tracker.set_waypoint(QUEST, waypoint_for("rewire"))
		return
	_player.message.emit("The junction box stops spitting. Somewhere through the wall, somebody cheers")
	_pods.set_lights_fixed()
	DialogueState.set_flag("pods_fixed")
	_quests.set_stage(QUEST, "collect")


func _on_updated(quest_id: String, _started: bool) -> void:
	if quest_id != QUEST:
		return
	var stage := _quests.stage(QUEST)
	if stage == "investigate" and _pods:
		_pods.unlock_back()
	_check_in = 0.0
	_tracker.set_waypoint(QUEST, waypoint_for(stage))


## Where each stage's objective is, in world space, or null.
func waypoint_for(stage: String) -> Variant:
	if _bay == null or _pods == null:
		return null
	match stage:
		"investigate", "kill_rats":
			return _bay.to_global(Vector3(-2.5, 1.2, 1.5))
		"rewire":
			for cable in _bay.cables:
				if not cable.is_mended:
					return cable.marker_position()
		"report", "collect":
			return _pods.to_global(Vector3(-2.2, 1.4, SleepPods.COUNTER_Z))
	return null

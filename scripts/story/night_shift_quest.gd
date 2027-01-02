class_name NightShiftQuest
extends Node
## Runs "Night shift" (QuestLog.QUESTS): across the dark side of Floor 4, to
## start the fan and clear the gas, and back to tell the Boyz what it did to
## the night crew. Nan Tallow's conversation (FloorFourLines "four_tallow")
## starts it, and Ines Vold's ("four_dials") ends it, with what she wants next:
## the lifts. What's been done is
## in NightWatch's flags, in any order; the stage is the first thing that
## hasn't been.

const QUEST := "night_shift"
## Stage -> the flag that finishes it.
const STEPS: Array = [["run", "four_run"], ["light", "four_light"], ["crank", "four_crank"], ["air", "four_air"], ["report", "four_told_nan"]]

var _quests: QuestLog
var _tracker: QuestTracker
var _loader: AreaLoader


func bind(quests: QuestLog, tracker: QuestTracker) -> void:
	_quests = quests
	_tracker = tracker
	quests.updated.connect(func(quest_id: String, _started: bool) -> void:
		if quest_id == QUEST:
			_point())
	quests.restored.connect(_point)
	_find_loader.call_deferred()


func _find_loader() -> void:
	_loader = get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if _loader:
		_loader.area_changed.connect(_on_area_changed)
		_point()


func _on_area_changed(area: String) -> void:
	if area == FloorFour.AREA:
		var watch := NightWatch.find(get_tree())
		if watch and not watch.changed.is_connected(_move_on):
			watch.changed.connect(_move_on)
		_move_on()
	_point()


## The stage its flags say it's at.
static func stage_now() -> String:
	for step: Array in STEPS:
		if not DialogueState.has_flag(step[1]):
			return step[0]
	return "tell"


func _move_on() -> void:
	if _quests.is_active(QUEST):
		_quests.set_stage(QUEST, stage_now())
	_point()


func _point() -> void:
	var stage := _quests.stage(QUEST)
	if _tracker == null or _loader == null or stage in ["", "done"]:
		return
	if _loader.current != FloorFour.AREA:
		_tracker.set_waypoint(QUEST, null, FloorFour.AREA)
		return
	var floor_four := _loader.interior() as FloorFour
	if floor_four == null:
		return
	var target: Variant = null
	match stage:
		"run":
			target = floor_four.north.to_global(NorthDeck.HATCH + Vector3.UP * 1.3)
		"light":
			for k in Switchroom.BREAKERS.size():
				if not DialogueState.has_flag(NightWatch.ALL_BREAKERS[k]):
					target = floor_four.north.to_global(Switchroom.BREAKERS[k] + Vector3.UP * 1.5)
					break
		"crank":
			target = floor_four.south.to_global(SouthDeck.CRANK + Vector3.UP * 1.5)
		"air":
			target = floor_four.east.to_global(EastDeck.CRANK + Vector3.UP * 1.2)
		"report":
			target = floor_four.north.to_global(Vector3(20.1, 1.5, 27.2))
		"tell":
			target = floor_four.north.to_global(Vector3(11.6, 1.5, 35.0))
	_tracker.set_waypoint(QUEST, target, FloorFour.AREA)

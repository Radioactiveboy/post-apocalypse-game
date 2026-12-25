class_name BelowBaselineQuest
extends Node
## Runs "Below the Baseline" (QuestLog.QUESTS): what's sending the Sub-Rats up
## out of the Underhive. Goro starts it once he's bolted his plate down and
## something knocks on it (BoozerLines "boozer_landlord"), or you do by
## climbing down the hole before he can. This moves it on in the Sewers and
## keeps the waypoint right in whichever area you're in. The flags are listed in
## Sewers; sewers_paid is Goro's.

const QUEST := "below_baseline"

var _quests: QuestLog
var _tracker: QuestTracker
var _loader: AreaLoader
var _sewers: Sewers
var _look_in := 0.0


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


## The job moves about down there (wheels, steps, the mother), so it's looked
## at again now and then.
func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0 and is_instance_valid(_sewers):
		_look_in = 0.4
		_point()


func _on_area_changed(area: String) -> void:
	_sewers = Sewers.find(get_tree()) if area == Sewers.AREA else null
	if _sewers:
		DialogueState.set_flag("sewers_job")
		if not _sewers.drained.is_connected(_catch_up):
			_sewers.drained.connect(_catch_up)
			_sewers.nest_cleared.connect(_catch_up)
		_catch_up()
	_point()


## Puts the quest where the sewers say it's got to.
func _catch_up() -> void:
	if _quests.stage(QUEST) in ["report", "done"]:
		return
	var stage := "sluices"
	if DialogueState.has_flag("sewers_nest"):
		stage = "report"
	elif Sewers.is_drained():
		stage = "nest"
	if _quests.stage(QUEST) != stage:
		_quests.set_stage(QUEST, stage)


func _point() -> void:
	var stage := _quests.stage(QUEST)
	if _tracker == null or _loader == null or stage in ["", "done"]:
		return
	var area := _loader.current
	var origin := AreaLoader.INTERIOR_ORIGIN
	var report := stage == "report"
	var target: Variant = null
	match area:
		Sewers.AREA:
			if is_instance_valid(_sewers):
				target = _sewers.work_position()
		BoozerToilets.AREA:
			target = origin + (BoozerToilets.WAY_OUT if report else BoozerToilets.HOLE) + Vector3(0.0, 1.2, 0.0)
		BaselineBoozer.AREA:
			target = origin + (BaselineBoozer.LANDLORD + Vector3(0.0, 1.4, 0.8) if report else Vector3(BaselineBoozer.TOILETS_X, 1.2, -BaselineBoozer.DEPTH + 0.2))
		_:
			area = "megablock"
			target = BoozerFront.outside().origin + Vector3(0.0, 1.3, 0.0)
	_tracker.set_waypoint(QUEST, target, area)

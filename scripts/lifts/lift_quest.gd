class_name LiftQuest
extends Node
## Runs "Going up" (QuestLog.QUESTS): mending Lift 2. Dunmore starts it, or
## you do by walking into the lift works (LiftWorks). The work itself, and the
## flags for it, are LiftWorks'; this moves the quest along behind them and
## keeps the waypoint on the next thing to do. lift_told is Yone Kuramoto's,
## and lift_rode is LiftService's.

const QUEST := "going_up"

var _quests: QuestLog
var _tracker: QuestTracker
var _loader: AreaLoader
var _works: LiftWorks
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


## What's next in there depends on what you're carrying and which floor of it
## you're on, so it's looked at again now and then.
func _process(delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0 and is_instance_valid(_works):
		_look_in = 0.4
		_catch_up()
		_point()


func _on_area_changed(area: String) -> void:
	_works = LiftWorks.find(get_tree()) if area == LiftWorks.AREA else null
	if _works:
		_catch_up()
	_point()


## Puts the quest where the works say it's got to.
func _catch_up() -> void:
	var stage := LiftWorks.next_job()
	if stage == "":
		stage = "done" if DialogueState.has_flag("lift_rode") else "ride"
	elif stage == "gate" and not DialogueState.has_flag("lift_told"):
		stage = "attendant"
	if _quests.stage(QUEST) != stage:
		_quests.set_stage(QUEST, stage)


func _point() -> void:
	var stage := _quests.stage(QUEST)
	if _tracker == null or _loader == null or stage in ["", "done"]:
		return
	var area := "megablock"
	var target := LiftWorksFront.outside().origin + Vector3(0.0, 1.3, 0.0)
	if is_instance_valid(_works):
		area = LiftWorks.AREA
		if stage == "attendant":
			target = _works.to_global(LiftWorks.KEEPER_AT + Vector3(0.0, 1.4, 0.5))
		else:
			target = _works.work_position()
	elif stage == "ride":
		target = LiftFront.frame(2, 0) * Vector3(0.0, 1.4, 0.3)
	_tracker.set_waypoint(QUEST, target, area)

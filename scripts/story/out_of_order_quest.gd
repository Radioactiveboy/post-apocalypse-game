class_name OutOfOrderQuest
extends Node
## Runs "Out of order" (QuestLog.QUESTS): two Sub-Rats have come up through
## the floor of the Baseline Boozer's toilets. Goro's conversation
## (BoozerLines "boozer_landlord") starts it and pays; this moves it on when
## you go in and when they're both dead, and keeps the waypoint right in
## whichever area you're in. The flags:
##
##   toilets_job    he's asked you, and the bolts are off (conversation)
##   toilets_clear  both rats are dead
##   toilets_paid   he's paid you (conversation)

const QUEST := "out_of_order"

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
	if area == BoozerToilets.AREA:
		var toilets := BoozerToilets.find(get_tree())
		if toilets and not toilets.cleared.is_connected(_on_cleared):
			toilets.cleared.connect(_on_cleared)
		if _quests.stage(QUEST) == "go_in":
			_quests.set_stage(QUEST, "clear")
	_point()


func _on_cleared() -> void:
	DialogueState.set_flag("toilets_clear")
	if _quests.stage(QUEST) in ["go_in", "clear"]:
		_quests.set_stage(QUEST, "report")


func _point() -> void:
	var stage := _quests.stage(QUEST)
	if _tracker == null or _loader == null or stage in ["", "done"]:
		return
	var area := _loader.current
	var target: Variant = null
	match area:
		BoozerToilets.AREA:
			if stage == "report":
				target = AreaLoader.INTERIOR_ORIGIN + BoozerToilets.WAY_OUT + Vector3(0.0, 1.2, 0.0)
		BaselineBoozer.AREA:
			target = AreaLoader.INTERIOR_ORIGIN + (BaselineBoozer.LANDLORD + Vector3(0.0, 1.4, 0.8) if stage == "report" else Vector3(BaselineBoozer.TOILETS_X, 1.2, -BaselineBoozer.DEPTH + 0.2))
		_:
			area = "megablock"
			target = BoozerFront.outside().origin + Vector3(0.0, 1.3, 0.0)
	_tracker.set_waypoint(QUEST, target, area)

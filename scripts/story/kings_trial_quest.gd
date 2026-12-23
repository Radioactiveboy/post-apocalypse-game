class_name KingsTrialQuest
extends Node
## Points the way through "A place in the Kings" (QuestLog.QUESTS). Once Fenn's
## money is home, Brask offers you a place in the gang ("kings_crown" in
## DialogueLibrary), if you can stand up in a pit: a matched fight with
## Eleventy (KingsBout), then back to Brask. The flags:
##
##   kings_trial       you've said you want in (conversation)
##   kings_trial_lost  you've been put down at least once
##   kings_trial_won   you've put him down
##   kings_rep         Brask's made you a Rep: the pits are open to you

const QUEST := "kings_trial"

var _quests: QuestLog
var _tracker: QuestTracker
var _level: Node3D
var _loader: AreaLoader


func bind(quests: QuestLog, tracker: QuestTracker, level: Node3D) -> void:
	_quests = quests
	_tracker = tracker
	_level = level
	quests.updated.connect(func(quest_id: String, _started: bool) -> void:
		if quest_id == QUEST:
			_point())
	quests.restored.connect(_point)
	_find_loader.call_deferred()


func _find_loader() -> void:
	_loader = get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if _loader:
		_loader.area_changed.connect(func(_area: String) -> void: _point())
		_point()


func _point() -> void:
	if _loader == null or not _quests.is_active(QUEST):
		return
	if _loader.current == KingsGym.AREA:
		var target := KingsGym.BRASK if _quests.stage(QUEST) == "report" else KingsGym.pit_floor(KingsGym.BOUT_PIT)
		_tracker.set_waypoint(QUEST, AreaLoader.INTERIOR_ORIGIN + target + Vector3.UP * 1.5, KingsGym.AREA)
		return
	var stair := _level.get_node_or_null("KingsStair") as KingsStair if _level else null
	_tracker.set_waypoint(QUEST, stair.gym_exit().origin + Vector3.UP * 1.5 if stair else null)

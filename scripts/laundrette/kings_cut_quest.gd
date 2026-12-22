class_name KingsCutQuest
extends Node
## Runs "The Kings' cut" (QuestLog.QUESTS): Brask, Crown of the Kronos Kings,
## sends you to shake down Fenn at the laundrette on Floor 1 (Laundrette).
## The quest is moved on by what happens rather than by this node: Brask's
## conversation starts it and closes it, Fenn's refusal and his giving up
## (LaundretteKeeper) move it on. This just points the QuestTracker's
## waypoint at the next place to go.

const QUEST := "kings_cut"

var _quests: QuestLog
var _tracker: QuestTracker
var _level: Node3D


func bind(quests: QuestLog, tracker: QuestTracker, level: Node3D) -> void:
	_quests = quests
	_tracker = tracker
	_level = level
	quests.updated.connect(_on_updated)
	quests.restored.connect(_on_updated.bind(QUEST, false))


func _on_updated(quest_id: String, _started: bool) -> void:
	if quest_id != QUEST:
		return
	_tracker.set_waypoint(QUEST, waypoint_for(_quests.stage(QUEST)))


## Where each stage's objective is, in world space, or null.
func waypoint_for(stage: String) -> Variant:
	match stage:
		"collect", "break_in":
			return Laundrette.front_position()
		"return":
			var stair := _level.get_node_or_null("KingsStair") as KingsStair if _level else null
			if stair:
				return stair.gym_exit().origin + Vector3.UP * 1.5
	return null

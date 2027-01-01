class_name GetHomeQuest
extends Node
## Runs the first quest, "Get home" (see QuestLog.QUESTS): the survivor is
## back from a shift at the Dagbore foundry and heads for the family hab on
## Floor 15. It starts a moment after the game does; finding the lifts
## in the north hall out of service (LiftHall), or being told so by somebody
## there (LiftLines), moves it on to finding another way up,
## and climbing the east stair to the first floor moves it on again. Points
## the QuestTracker's waypoint at each objective.

const QUEST := "get_home"
## Seconds after the level loads before the quest comes up, so it lands
## after the screen has faded in.
const START_DELAY := 2.5
## Counts as being on the first floor above this height (m).
const FIRST_FLOOR_Y := EastStair.GALLERY_Y - 0.6

var _player: Node3D
var _quests: QuestLog
var _tracker: QuestTracker


func bind(player: Node3D, quests: QuestLog, tracker: QuestTracker) -> void:
	_player = player
	_quests = quests
	_tracker = tracker
	quests.updated.connect(_on_updated)
	quests.restored.connect(_on_updated.bind(QUEST, false))
	_begin.call_deferred()


## Once the opening film's over, if there is one, and the player's had a look round.
func _begin() -> void:
	await OpeningFilm.wait(get_tree())
	await get_tree().create_timer(START_DELAY).timeout
	_quests.start(QUEST)


func _physics_process(_delta: float) -> void:
	if _player == null or not _quests.is_active(QUEST):
		return
	var stage := _quests.stage(QUEST)
	if stage == "keep_climbing":
		set_physics_process(false)
		return
	var loader := get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if loader and loader.current != "megablock":
		return
	if _player.global_position.y > FIRST_FLOOR_Y:
		_quests.set_stage(QUEST, "keep_climbing")


func _on_updated(quest_id: String, _started: bool) -> void:
	if quest_id != QUEST:
		return
	_tracker.set_waypoint(QUEST, waypoint_for(_quests.stage(QUEST)))


## Where each stage's objective is, in world space, or null.
static func waypoint_for(stage: String) -> Variant:
	match stage:
		"take_lift":
			# The middle lift, in the north lobby.
			return Megablock.side_frame(2) * Vector3(0.0, 1.6, Megablock.OUTER - 1.0)
		"find_way_up":
			# The archway at the foot of the east stair.
			return Megablock.side_frame(EastStair.SIDE) * Vector3((EastStair.A_X.x + EastStair.A_X.y) / 2.0, 1.6, EastStair.FRONT_Z)
	return null

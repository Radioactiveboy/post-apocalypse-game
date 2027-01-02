class_name RingHomeQuest
extends Node
## "Ring home" (QuestLog.QUESTS): comes up when the survivor reaches the
## Wesland landing and sees that one of the pay phones (PayPhones) is lit,
## and is done once Mum and Dad have said what they had to (HomeCall). If the
## survivor was still waiting on a lift, being told they're out is as good as
## finding out.

const QUEST := "ring_home"
const NEAR := 5.5

var _player: Node3D
var _quests: QuestLog
var _tracker: QuestTracker
var _look := 0.0


func bind(player: Node3D, quests: QuestLog, tracker: QuestTracker) -> void:
	_player = player
	_quests = quests
	_tracker = tracker
	quests.updated.connect(_on_updated)
	quests.restored.connect(_on_updated.bind(QUEST, false))


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0 or _player == null:
		return
	_look = 0.4
	if _quests.is_complete(QUEST):
		set_process(false)
		return
	# Not over the top of the call itself.
	if get_tree().get_first_node_in_group(MachineScreen.GROUP) != null:
		return
	var called := DialogueState.has_flag(HomeCall.CALLED)
	if not _quests.is_active(QUEST):
		var phones := PayPhones.find(get_tree())
		if not called and (phones == null or not phones.is_visible_in_tree() or phones.global_position.distance_to(_player.global_position) > NEAR):
			return
		_quests.start(QUEST)
	if called:
		_quests.set_stage(QUEST, "done")
		if _quests.is_active("get_home") and _quests.stage("get_home") == "take_lift" and not DialogueState.has_flag("lift_running"):
			_quests.set_stage("get_home", "find_way_up")


func _on_updated(quest_id: String, _started: bool) -> void:
	if quest_id != QUEST:
		return
	var phones := PayPhones.find(get_tree())
	var at: Variant = null
	if phones and _quests.stage(QUEST) == "ring":
		at = phones.to_global(Vector3(PayPhones._x(PayPhones.WORKING), 1.5, 0.3))
	_tracker.set_waypoint(QUEST, at)

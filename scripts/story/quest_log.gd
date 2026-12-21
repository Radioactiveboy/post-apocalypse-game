class_name QuestLog
extends RefCounted
## The survivor's quests: what they're trying to do and the step they're on.
## Each quest is a list of stages; the current stage's objective is the call
## to action on screen (QuestTracker) and its text is the quest's entry in
## the Quests section of the journal, rewritten as the quest moves on.
##
## Stages only move forward: set_stage() ignores a stage that's already
## behind the current one, so the world can report what happened freely.

## A quest started or moved on. `started` is true for a brand new quest.
signal updated(quest_id: String, started: bool)

const CATEGORY := "Quests"

## Quests by id. Stages run in order; each has the on-screen objective, the
## place it's about and the journal text, in the survivor's own voice.
const QUESTS := {
	"get_home": {
		"title": "Get home",
		"stages": [
			{
				"id": "take_lift",
				"objective": "Take the hab lifts up to Floor 15",
				"place": "Hab lift lobby, north side",
				"text": "Twelve hours on the line at the Dagbore foundry, and the walk back across the Sector took another two. Home's up on Floor 15, where the family will be waiting up.\n\nThe hab lifts are across the atrium, in the lobby on the north side. Up, wash the soot off, eat, sleep. Same as every night.",
			},
			{
				"id": "find_way_up",
				"objective": "Find another way up to Floor 15",
				"place": "Hab lift lobby, north side",
				"text": "The lifts are dead. All three. No power, no hum in the shafts, one set of doors forced apart on a black drop. Fifteen floors up, and no way to get there that doesn't mean climbing.\n\nThere's a stair hall off the east concourse. If it isn't sealed, that's the way up.",
			},
			{
				"id": "keep_climbing",
				"objective": "Keep climbing to Floor 15",
				"place": "First floor gallery",
				"text": "Made it off the ground floor. Fourteen more to go, and everything up to floor three is Kings country.\n\nKeep moving, keep your head down and find the next stair. The family's waiting.",
			},
		],
	},
	# Brask's first job for the Kronos Kings (KingsCutQuest, Laundrette).
	"kings_cut": {
		"title": "The Kings' cut",
		"stages": [
			{
				"id": "collect",
				"objective": "Collect the Kings' money from the laundrette on Floor 1",
				"place": "Fenn's Wash & Fold, Floor 1, south gallery",
				"text": "Brask, the Crown who runs the Kronos Kings' gym, has a job for me. Fenn keeps the laundrette on the first floor, south side, and owes the Kings three weeks. He says the machines ate it.\n\nGo and get it. Do this right and the Kings might start treating me like something better than a rat.",
			},
			{
				"id": "break_in",
				"objective": "Pick the lock on Fenn's booth and take the money",
				"place": "Fenn's Wash & Fold, Floor 1, south gallery",
				"text": "Fenn won't pay. He sits behind armoured glass with a deadlock on his booth door and laughs at me through the grille.\n\nA lock's only a lock. Pick it, go in, and take the Kings' money off him.",
			},
			{
				"id": "return",
				"objective": "Take the laundrette takings to Brask in the gym",
				"place": "Kronos Kings' gym, Floor 2",
				"text": "Fenn's cash box: three weeks of dues and a tally slip with KINGS written across the bottom. He gave it up in the end.\n\nBrask is in the gym on Floor 2, up the Kings' stair.",
			},
			{
				"id": "done",
				"objective": "Come back to Brask soon for another job",
				"place": "Kronos Kings' gym, Floor 2",
				"text": "Brask took the money without counting it and paid me in Kronos, the Kings' own stim. One pin before a fight and I'll hit like a King, he says. It'll leave me parched after.\n\nHe told me to come back soon. There's always more work for someone who gets it done.",
			},
		],
	},
}

## The journal the quests are written into, if any.
var journal: Journal
## Quest id -> index of its current stage, in the order they were started.
var _stages := {}


## Starts a quest on its first stage. Does nothing if it's already going.
func start(quest_id: String) -> void:
	if _stages.has(quest_id) or not QUESTS.has(quest_id):
		return
	_stages[quest_id] = 0
	_write(quest_id)
	updated.emit(quest_id, true)


## Moves a quest on to a stage, starting it if need be. Returns false if
## the quest is already at or past that stage.
func set_stage(quest_id: String, stage_id: String) -> bool:
	var index := _stage_index(quest_id, stage_id)
	if index < 0:
		push_warning("QuestLog: no stage '%s' in quest '%s'" % [stage_id, quest_id])
		return false
	var started := not _stages.has(quest_id)
	if not started and int(_stages[quest_id]) >= index:
		return false
	_stages[quest_id] = index
	_write(quest_id)
	updated.emit(quest_id, started)
	return true


func is_active(quest_id: String) -> bool:
	return _stages.has(quest_id)


## The id of the stage a quest is on, or "" if it hasn't started.
func stage(quest_id: String) -> String:
	if not _stages.has(quest_id):
		return ""
	return _stage(quest_id)["id"]


func title(quest_id: String) -> String:
	return QUESTS[quest_id]["title"] if QUESTS.has(quest_id) else ""


## The call to action for the stage a quest is on.
func objective(quest_id: String) -> String:
	if not _stages.has(quest_id):
		return ""
	return _stage(quest_id)["objective"]


## Quests that have started, oldest first.
func active() -> Array[String]:
	var ids: Array[String] = []
	for id: String in _stages:
		ids.append(id)
	return ids


func _stage(quest_id: String) -> Dictionary:
	var stages: Array = QUESTS[quest_id]["stages"]
	return stages[int(_stages[quest_id])]


func _stage_index(quest_id: String, stage_id: String) -> int:
	if not QUESTS.has(quest_id):
		return -1
	var stages: Array = QUESTS[quest_id]["stages"]
	for i in stages.size():
		if stages[i]["id"] == stage_id:
			return i
	return -1


func _write(quest_id: String) -> void:
	if journal == null:
		return
	var current := _stage(quest_id)
	journal.write("quest_" + quest_id, CATEGORY, title(quest_id), current["text"], current["place"])

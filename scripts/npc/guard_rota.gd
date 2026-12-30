class_name GuardRota
extends Node
## Who's on a shop's door, and when. A post has two or three people who take
## it in turns: towards the end of a shift the one on it flags and grumbles,
## the next comes walking from wherever they rest, the two have a word, and
## the tired one walks back there and is gone till his turn comes round.
##
## The members are KingsEnforcers or SecurityOfficers, which both have what it
## asks of them:
##     report_in(at, facing)   on the post at once, fresh
##     turn_out(at)            up and about at `at`, not on the post yet
##     turn_in()               gone home: hidden, and out of everything
##     set_off(points, note)   walk through these; `note` for the nameplate
##     is_on_the_way()         still walking
##     is_spoken_for()         talking, fighting or down: leave him be
##     is_lost()               dead
##     tire(tired)             how he stands
##
## Nobody walks for changes that nobody could have seen: when the clock jumps
## (you slept, or loaded a save) whoever should be there is.
##
## Someone killed on the post leaves it empty till the next change; after
## that the others cover his turns. Which of them is on follows from the hour
## and who's alive, so all that's saved is whether the post's been left empty.

## `guard` has the post now.
signal changed(guard: Node3D)

const TICK := 0.25
## The clock going on by more than this at once (hours) is a jump.
const JUMP := 0.4
## How far through a shift he starts to flag.
const TIRED := 0.65
const TALK_TIME := 4.5
const EARSHOT := 11.0
const GRUMBLE_GAP := Vector2(25.0, 50.0)
## Not there after this long (real seconds), he's put there, if you're not near.
const OVERDUE := 240.0
const UNSEEN := 22.0
## Where the relief stops for a word: out in front of the post and to one side.
const MEET := Vector2(0.75, 1.3)
## The tired one's this far from the post before the relief takes a step.
const CLEAR := 1.7
const WALKING_DIALOGUE := "guard_off_post"

## Saved under this.
var id := ""
var members: Array[Node3D] = []
## The hour each member takes over, in order round the clock.
var hours: Array[float] = []
var post := Vector3.ZERO
## The way he faces on it (flat, world space).
var facing := Vector3.FORWARD
## From the post to where they rest, in world space, without the post itself.
var way_home: Array[Vector3] = []
## False while a change has to wait (the shop's shut). Optional.
var ready_to_change: Callable
## What the tired one mutters, and what's said at the change: [relief, tired].
var grumbles: Array = GuardLines.GRUMBLES
var handovers: Array = GuardLines.HANDOVERS
var note_on := "On his way to the door"
var note_off := "Off shift"

## Members, by index; -1 for nobody.
var on := -1
var coming := -1
var going := -1

var _clock: HiveClock
var _hour := -1.0
var _tick := 0.0
var _vacant := false
var _due := false
var _talk := 0.0
## The relief has the post but isn't stood on it yet.
var _stepping_up := false
## And is letting the tired one out first.
var _making_way := false
var _walked := {}  # member -> seconds since he set off
var _grumble := 0.0
var _dialogues: Array[String] = []


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	for i in members.size():
		_dialogues.append(members[i].get("dialogue_id"))
		members[i].connect("talk_started", _on_talk.bind(i))
	_grumble = randf_range(GRUMBLE_GAP.x, GRUMBLE_GAP.y)
	_tick = randf() * TICK
	settle()
	if _clock:
		_clock.time_changed.connect(func(_to: float) -> void: _catch_up())


## The member whose turn it is at `hour`: the last to have started, or if he's
## dead whoever was before him. -1 if they're all dead.
func rightful(hour: float) -> int:
	var turn := hours.size() - 1
	for i in hours.size():
		if fposmod(hour - hours[i], 24.0) < fposmod(hour - hours[turn], 24.0):
			turn = i
	for back in members.size():
		var i := posmod(turn - back, members.size())
		if not members[i].call("is_lost"):
			return i
	return -1


## Who's on the post, or null.
func guard() -> Node3D:
	return members[on] if on >= 0 else null


## Someone's on his way to the post or away from it.
func is_changing() -> bool:
	return coming >= 0 or going >= 0 or _stepping_up


## How far through his shift whoever's on is, 0 to 1. Over, he's at 1.
func tiredness() -> float:
	if on < 0 or _hour < 0.0:
		return 0.0
	if _due or coming >= 0:
		return 1.0
	var start := hours[on]
	return clampf(fposmod(_hour - start, 24.0) / maxf(_hours_until_change(start), 0.1), 0.0, 1.0)


## From `hour` to the next time somebody living takes over.
func _hours_until_change(hour: float) -> float:
	var soonest := 24.0
	for i in hours.size():
		var ahead := fposmod(hours[i] - hour, 24.0)
		if ahead > 0.001 and ahead < soonest and rightful(hours[i]) != on:
			soonest = ahead
	return soonest


## Everyone where he should be by now, with no walking about.
func settle() -> void:
	_clock = HiveClock.find(get_tree())
	_hour = _clock.hour if _clock else 12.0
	on = -1 if _vacant else rightful(_hour)
	coming = -1
	going = -1
	_due = false
	_talk = 0.0
	_stepping_up = false
	_making_way = false
	_walked.clear()
	for i in members.size():
		if i != on and not members[i].call("is_lost"):
			_own_words(i)
			members[i].call("turn_in")
	if on >= 0:
		_own_words(on)
		members[on].call("report_in", post, facing)
		changed.emit(members[on])


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	var step := TICK - _tick
	_tick = TICK
	if _clock == null or _catch_up():
		return
	var ahead := fposmod(_clock.hour - _hour, 24.0)
	for at in hours:
		if HiveClock._crossed(_hour, ahead, at):
			_vacant = false
			_due = true
	_hour = _clock.hour
	_move_on(step)
	_mutter(step)


## Settles if the clock's jumped, or a save's just been loaded. True if it has,
## even if that has to wait.
func _catch_up() -> bool:
	if _hour >= 0.0:
		_mind_the_dead()
	var ahead := fposmod(_clock.hour - _hour, 24.0) if _hour >= 0.0 else 24.0
	if ahead <= JUMP:
		return false
	# Not from under somebody you're talking to or fighting.
	if members.any(func(who: Node3D) -> bool: return who.visible and not who.call("is_lost") and who.call("is_spoken_for")):
		return true
	if _hour >= 0.0 and hours.any(func(at: float) -> bool: return HiveClock._crossed(_hour, ahead, at)):
		_vacant = false
	settle()
	return true


func _mind_the_dead() -> void:
	if on >= 0 and members[on].call("is_lost"):
		on = -1
		_stepping_up = false
		_vacant = coming < 0
	if coming >= 0 and members[coming].call("is_lost"):
		coming = -1
		_vacant = on < 0
	if going >= 0 and members[going].call("is_lost"):
		going = -1


func _move_on(step: float) -> void:
	if going >= 0 and _has_arrived(going, way_home.back() if not way_home.is_empty() else post, step):
		_own_words(going)
		members[going].call("turn_in")
		going = -1
	if _making_way:
		if going >= 0 and members[going].global_position.distance_to(post) < CLEAR and not members[going].call("is_spoken_for"):
			return
		_making_way = false
		if on >= 0:
			members[on].call("set_off", [post] as Array[Vector3], "")
			_walked[on] = 0.0
	if _stepping_up and on >= 0 and _has_arrived(on, post, step):
		_stepping_up = false
		if _can_change():
			members[on].call("report_in", post, facing)
	if coming >= 0:
		if _has_arrived(coming, _meeting_point(), step):
			_hand_over(step)
	elif _due and going < 0 and not _stepping_up and _can_change():
		_due = false
		var next := rightful(_hour)
		if next >= 0 and next != on:
			_send_relief(next)


func _can_change() -> bool:
	return not ready_to_change.is_valid() or ready_to_change.call()


func _send_relief(who: int) -> void:
	coming = who
	var way := way_home.duplicate()
	way.reverse()
	members[who].call("turn_out", way[0] if not way.is_empty() else _meeting_point())
	way.append(_meeting_point())
	_walk(who, way, note_on)


## The relief's here: a word, if there's anyone to have it with, then the
## post's his.
func _hand_over(step: float) -> void:
	var fresh := members[coming]
	if on >= 0:
		var tired := members[on]
		if tired.call("is_spoken_for") or fresh.call("is_spoken_for"):
			return
		if _talk <= 0.0:
			_talk = TALK_TIME
			fresh.call("face_toward", tired, TALK_TIME)
			tired.call("face_toward", fresh, TALK_TIME)
			var words: Array = handovers.pick_random()
			_say(fresh, words[0])
			get_tree().create_timer(TALK_TIME * 0.5).timeout.connect(func() -> void:
				if is_instance_valid(tired) and tired.visible and not tired.call("is_spoken_for"):
					_say(tired, words[1]))
		_talk -= step
		if _talk > 0.0:
			return
		_talk = 0.0
		going = on
		_walk(going, way_home.duplicate(), note_off)
	on = coming
	coming = -1
	_vacant = false
	_stepping_up = true
	_making_way = true
	_own_words(on)
	changed.emit(members[on])


func _walk(who: int, way: Array[Vector3], note: String) -> void:
	members[who].set("dialogue_id", WALKING_DIALOGUE)
	members[who].call("set_off", way, note)
	_walked[who] = 0.0


## He's got where he was going. One who's been far too long about it is put
## there, once you're too far off to see it.
func _has_arrived(who: int, at: Vector3, step: float) -> bool:
	var man := members[who]
	if man.call("is_spoken_for"):
		return false
	if not man.call("is_on_the_way"):
		return true
	_walked[who] = float(_walked.get(who, 0.0)) + step
	if _walked[who] < OVERDUE or _player_distance(man.global_position) < UNSEEN or _player_distance(at) < UNSEEN:
		return false
	man.call("turn_out", at)
	return true


func _meeting_point() -> Vector3:
	return post + facing * MEET.y + facing.cross(Vector3.UP) * MEET.x


## A sigh or a word about his feet, for whoever's near to hear.
func _mutter(step: float) -> void:
	if on < 0 or _stepping_up:
		return
	var tired := tiredness() >= TIRED
	members[on].call("tire", tired)
	if not tired or coming >= 0:
		return
	_grumble -= step
	if _grumble > 0.0 or members[on].call("is_spoken_for") or not members[on].is_visible_in_tree() or _player_distance(post) > EARSHOT:
		return
	_grumble = randf_range(GRUMBLE_GAP.x, GRUMBLE_GAP.y)
	_say(members[on], grumbles.pick_random())


func _own_words(who: int) -> void:
	members[who].set("dialogue_id", _dialogues[who])


## {relief} and {relief_at}, for the ones who'll tell you when they're off.
func _on_talk(_who: int) -> void:
	var soonest := 25.0
	for i in hours.size():
		var ahead := fposmod(hours[i] - _hour, 24.0)
		var next := rightful(hours[i])
		if ahead < soonest and next >= 0 and next != on:
			soonest = ahead
			DialogueState.words["relief"] = members[next].get("display_name")
			DialogueState.words["relief_at"] = HiveClock.format(hours[i])
	if soonest > 24.0:
		DialogueState.words["relief"] = "Nobody"
		DialogueState.words["relief_at"] = "never"


func _player_distance(from: Vector3) -> float:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	return player.global_position.distance_to(from) if player else INF


static func _say(who: Node3D, text: String) -> void:
	if who is Npc:
		(who as Npc).say(text)
	else:
		CombatText.say(who, text, 3.0)


# --- Saves (SaveGame) ---------------------------------------------------------------

func save_key() -> String:
	return "rota:" + id


func save_state() -> Dictionary:
	return {"vacant": _vacant}


## Settles again on the next tick, by when anyone dead has been put back so.
func load_state(state: Dictionary) -> void:
	_vacant = state.get("vacant", false)
	_hour = -1.0
	_tick = 0.0

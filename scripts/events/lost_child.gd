extends AtriumEvent
## Wick has lost a parent, who's calling from somewhere else on the ground
## floor. Say you'll help, and Wick follows you, not quite sure about it, till
## the two of them are in sight of each other.

## Where the parent's looking, and what Wick remembers of the place.
const PLACES: Array[Dictionary] = [
	{"at": Vector3(0.0, 0.0, -24.0), "hint": "It was by the big broken lifts."},
	{"at": Vector3(24.5, 0.0, 9.0), "hint": "There were stairs going up. On the east side."},
	{"at": Vector3(-24.0, 0.0, 9.0), "hint": "It was on the west side, with the bull on the sign."},
	{"at": Vector3(-5.0, 0.0, 24.5), "hint": "It was near the way in, by the pawn shop."},
]
const APART := 22.0
const WAITING := 70.0
const WALKING := 240.0
const REUNITED := 5.0
const FOLLOW_AT := 2.2

var _spot := Vector3.INF
var _wick: Npc
var _parent: Npc
var _place: Dictionary
var _sobs := 0.0


func can_start() -> bool:
	_spot = stage(1.2, 5.0, 14.0)
	return _spot != Vector3.INF


func run() -> void:
	var places := PLACES.filter(func(place: Dictionary) -> bool: return flat(place["at"], player.global_position) > APART)
	_place = places.pick_random() if not places.is_empty() else PLACES[0]
	DialogueState.words["event_hint"] = _place["hint"]
	_wick = spawn(EventLines.CHILD, entrance(_spot))
	# Taller than Wick, for the talk camera; Wick's own zone sits lower.
	(_wick.get_node("TalkZone") as NpcTalkZone).marker_height = 0.85
	_wick.model.get_skeleton().add_child(ChildProportions.new())
	await walk(_wick, _spot, true)
	if not await _wait_for_somebody():
		await _give_up()
		return
	await _walk_together()


## Stands there crying till you say something. True if you'll help.
func _wait_for_somebody() -> bool:
	var left := WAITING
	var next := 1.0
	while left > 0.0 and alive(_wick) and answer == "":
		await wait(0.25)
		if _wick.in_conversation:
			continue
		left -= 0.25
		next -= 0.25
		_cry(0.25)
		if next <= 0.0:
			next = _rng.randf_range(6.0, 9.0)
			_wick.say(EventLines.LINES["child_lost"].pick_random())
			_wick.face(_spot + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)))
	while alive(_wick) and _wick.in_conversation:
		await wait(0.2)
	if answer == "refuse":
		deed("Left a lost child to it", -2)
		await wait(6.0)
	return answer == "help"


func _cry(delta: float) -> void:
	_sobs -= delta
	if _sobs <= 0.0:
		_sobs = _rng.randf_range(3.5, 6.0)
		sound("child_sob_%d" % _rng.randi_range(1, 2), _wick.global_position + Vector3.UP, -2.0, 24.0)


func _find_parent() -> void:
	var at := on_mesh(_place["at"], 3.0)
	_parent = spawn(EventLines.PARENT, at if at != Vector3.INF else _place["at"])


func _walk_together() -> void:
	_find_parent()
	tell("Find Wick's mum. %s" % _place["hint"])
	var left := WALKING
	var call_in := 2.0
	var chat_in := 7.0
	while left > 0.0 and alive(_wick) and alive(_parent) and not player_down():
		await wait(0.25)
		left -= 0.25
		if _wick.in_conversation:
			continue
		if flat(_wick.global_position, _parent.global_position) < REUNITED:
			await _reunite()
			return
		var gap := to_player(_wick.global_position)
		if gap > FOLLOW_AT:
			_wick.walk_to(player.global_position, gap > 3.6)
		elif _wick.is_walking():
			_wick.stop()
			_wick.face(player.global_position)
		call_in -= 0.25
		chat_in -= 0.25
		if call_in <= 0.0:
			call_in = _rng.randf_range(5.0, 8.0)
			_parent.say(EventLines.LINES["parent_call"].pick_random(), 3.0)
			_parent.face(_parent.global_position + Vector3(randf_range(-3.0, 3.0), 1.5, randf_range(-3.0, 3.0)))
		if chat_in <= 0.0:
			chat_in = _rng.randf_range(11.0, 17.0)
			_wick.say(EventLines.LINES["child_follow"].pick_random())
	await _give_up()


func _reunite() -> void:
	hush(_wick)
	_wick.say("MUM!", 2.5)
	_parent.say(EventLines.LINES["parent_found"].pick_random(), 4.0)
	_parent.face(_wick.global_position)
	await walk(_wick, _parent.global_position + (_wick.global_position - _parent.global_position).normalized() * 0.8, true, 6.0)
	_parent.play_action("crouch")
	_wick.face(_parent.global_position)
	await wait(2.6)
	_parent.stop_action()
	_parent.face(player.global_position)
	await line(_parent, "You brought them all that way? People don't DO that here. Take this. Please.")
	_parent.play_action("interact")
	pay_player(6)
	deed("Walked a lost child back to their mum", 5, {"heights_dwellers": 5})
	await line(_wick, "Bye! I'm going to tell EVERYBODY about you!", 1.2)
	leave_together(_parent, _wick)


## Nobody helped, or you wandered off: the parent turns up in the end, and
## Wick runs over to them.
func _give_up() -> void:
	if not alive(_wick):
		return
	hush(_wick)
	if not alive(_parent):
		_place = PLACES[0]
		for place in PLACES:
			if to_player(place["at"]) > to_player(_place["at"]):
				_place = place
		_find_parent()
	_parent.say(EventLines.LINES["parent_call"].pick_random(), 3.0)
	await line(_wick, "I think I can hear her. MUM! WAIT!", 1.0)
	await walk(_wick, _parent.global_position, true, WALK_LIMIT, 1.4)
	leave_together(_parent, _wick)

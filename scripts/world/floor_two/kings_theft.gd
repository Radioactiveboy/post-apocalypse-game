class_name KingsTheft
extends Node
## What happens when you help yourself to the Kings' boxes on Floor 2
## (KingsStash.is_theirs). KingsCrew owns one and tells it who's about.
##
## - Open one with somebody of theirs in earshot and he tells you to take
##   your hand out of it. Take something and he shouts, whichever way he was
##   facing, and that whole post goes for you. The cooks and Tally shout too.
## - Take something with nobody about and it's missed later (MISSED_AFTER, or
##   by the next time you're up). From then on the first man off that post
##   to see you stops you and asks (the "kings_two_theft" conversation): pay
##   it back, deny it and have your pockets turned out, or fight.
##
## What's been missed and not settled is kept in FloorTwo.state under KEY, by
## post: {"owed": Kin, "what": item ids, "box": its name, "known": bool}.

const KEY := "missing"
## How near one of them has to be to hear you in a box, whichever way he
## faces, and the King over his own things. Creeping makes it that much less.
const EARSHOT := 7.0
const KINGS_EARSHOT := 11.0
const MISSED_AFTER := Vector2(20.0, 40.0)
## How near the one who stops you has to be.
const STOP_RANGE := 5.5
## What owning up or being let off costs with the Kings.
const PAID_STANDING := -2
const DENIED_STANDING := -4
## What gives you away if it's still on you.
const PROOF := "kronos"
const TALK := "kings_two_theft"

const HANDS_OFF: Array = ["Oi. That's a King's box. Hand out of it.", "You lost something? No? Then shut it.", "That's ours. Look at it, don't touch it."]
const HANDS_OFF_KING: Array = ["That's MY box. You're going to close it, aren't you?", "Looking's free. LOOKING."]
const THIEF: Array = ["THIEF! That's the KINGS'!", "He's got his hand in the box!", "Put it BACK!"]
const THIEF_KING: Array = ["From ME? From ME?!", "He's robbing the KING! In FRONT of the King!"]
const TOLD_ON: Array = ["He's in the box! Oi! He's in the BOX!", "Thief! Over here! THIEF!"]
const MISSED: Array = ["Who's been in the %s? WHO'S BEEN IN IT?", "Count's off. %s's light. Somebody's had it.", "There was more in the %s than that. I counted. Twice."]

var crew: KingsCrew

## [stash, what was in it when last looked, post].
var _watched: Array = []
## Post -> seconds till somebody looks in the box.
var _missed_in := {}
var _told_off: Stash
var _asking: KingsSentry
var _verdict := ""
var _his_own_talk := ""


## Every box the Kings call theirs, by whose post it's on, once they're as
## they were left (FloorTwo).
func settle() -> void:
	for home: RoomGrid in [crew.quarter, crew.south]:
		for node in home.find_children("*", "Area3D", true, false):
			var box := node as KingsStash
			if box and box.is_theirs:
				_watched.append([box, box.contents.duplicate(), _post_of(box, home)])
	# Long since noticed, if you've been away.
	for post: String in _ledger():
		_ledger()[post]["known"] = true


func _post_of(box: KingsStash, home: RoomGrid) -> String:
	if home == crew.south:
		return KingsCrew.SOUTH
	var at := Vector2(box.position.x, box.position.z)
	if LiftBay.RECT.has_point(at):
		return KingsCrew.LIFTS
	if KingsQuarter.DISTILLERY.has_point(at):
		return KingsCrew.STILL
	return KingsCrew.BARRACK if KingsQuarter.BARRACK.has_point(at) else KingsCrew.HALLS


func look(step: float) -> void:
	_warn_off()
	for post: String in _ledger().keys():
		if crew.is_fighting(post):
			forget(post)
	for entry: Array in _watched:
		_compare(entry)
	for post: String in _missed_in.keys():
		_missed_in[post] -= step
		if _missed_in[post] <= 0.0:
			_missed_in.erase(post)
			_miss(post)
	_stop_you()


## What a post is owed: 0 if they've nothing on you.
func owed(post: String) -> int:
	return int(_ledger()[post]["owed"]) if _ledger().has(post) else 0


## Whatever they had on you is settled, one way or another.
func forget(post: String) -> void:
	_ledger().erase(post)
	_missed_in.erase(post)


static func _ledger() -> Dictionary:
	if not FloorTwo.state.has(KEY):
		FloorTwo.state[KEY] = {}
	return FloorTwo.state[KEY]


# --- Caught at it ---------------------------------------------------------------------------

func _warn_off() -> void:
	var menu := get_tree().get_first_node_in_group(LootMenu.GROUP) as LootMenu
	var open: Stash = menu._stash if menu and menu.is_open() else null
	if open == null:
		_told_off = null
		return
	if open == _told_off:
		return
	for entry: Array in _watched:
		if entry[0] != open or crew.is_fighting(entry[2]):
			continue
		var witness := _witness(entry[2])
		if witness:
			_told_off = open
			witness.warn((HANDS_OFF_KING if witness is TheKing else HANDS_OFF).pick_random())


func _compare(entry: Array) -> void:
	var box: Stash = entry[0]
	var before: Dictionary = entry[1]
	if box.contents == before:
		return
	entry[1] = box.contents.duplicate()
	var worth := 0
	var gone: Array[String] = []
	for id: String in before.merged(box.contents):
		var less := int(before.get(id, 0)) - int(box.contents.get(id, 0))
		worth += less * _price(id)
		if less > 0:
			gone.append(id)
	var post: String = entry[2]
	if gone.is_empty():
		_put_back(post, -worth)
		return
	if crew.is_fighting(post) or not crew.guards.any(func(guard: KingsSentry) -> bool: return guard.crew == post and guard.is_up()):
		return
	var witness := _witness(post)
	if witness:
		witness.warn((THIEF_KING if witness is TheKing else THIEF).pick_random())
		forget(post)
		witness.provoke()
		return
	var tell := _tell_tale()
	var nearest := crew.nearest_guard(post)
	if tell and nearest:
		tell.say(TOLD_ON.pick_random())
		forget(post)
		nearest.provoke()
		return
	_note(post, box.title().to_lower() if box.label == box.label.to_lower() else box.label, worth, gone)


static func _price(id: String) -> int:
	return 1 if id == "imperial_kin" else maxi(Items.value(id), 1)


## One of the post who can see or hear you at it.
func _witness(post: String) -> KingsSentry:
	var quiet := Crouch.visibility(crew.player())
	for guard in crew.guards:
		if guard.crew != post or not guard.is_up() or guard.is_engaged():
			continue
		if guard.sees_player() or _in_earshot(guard, (KINGS_EARSHOT if guard is TheKing else EARSHOT) * quiet):
			return guard
	return null


## One of theirs who isn't a fighter.
func _tell_tale() -> Npc:
	var quiet := Crouch.visibility(crew.player())
	for person in crew.people:
		var asleep: bool = person.collision_layer == 0 or (person is KingsHand and (person as KingsHand).is_asleep())
		if person.faction == KingsCrew.FACTION and not asleep and _in_earshot(person, EARSHOT * quiet):
			return person
	return null


## Near enough, with no wall between. Their mates don't count as one.
func _in_earshot(who: Node3D, reach: float) -> bool:
	var player := crew.player()
	var to := player.global_position - who.global_position
	if to.length() > reach or not who.is_visible_in_tree():
		return false
	var ray := PhysicsRayQueryParameters3D.create(who.global_position + Vector3.UP * 1.6, player.global_position + Vector3.UP * Crouch.sight_height(player, 1.2), 1, crew.bodies())
	return who.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


# --- Missed later ------------------------------------------------------------------------------

func _note(post: String, box: String, worth: int, gone: Array[String]) -> void:
	var entry: Dictionary = _ledger().get(post, {"owed": 0, "what": [], "known": false})
	entry["owed"] = int(entry["owed"]) + maxi(worth, 1)
	entry["box"] = box
	for id in gone:
		if not id in entry["what"]:
			(entry["what"] as Array).append(id)
	_ledger()[post] = entry
	if not entry["known"] and not _missed_in.has(post):
		_missed_in[post] = randf_range(MISSED_AFTER.x, MISSED_AFTER.y)


## Put back before anyone's asked, it never happened.
func _put_back(post: String, worth: int) -> void:
	if not _ledger().has(post):
		return
	_ledger()[post]["owed"] = owed(post) - worth
	if owed(post) <= 0:
		forget(post)


func _miss(post: String) -> void:
	if not _ledger().has(post):
		return
	var finder := crew.nearest_guard(post)
	if finder == null:
		forget(post)
		return
	_ledger()[post]["known"] = true
	finder.shout(MISSED.pick_random() % _ledger()[post]["box"])


func _stop_you() -> void:
	var player := crew.player()
	if _asking or _ledger().is_empty() or player.get("input_locked") or player.get("stats").dead or crew.is_fighting():
		return
	for post: String in _ledger():
		if not _ledger()[post]["known"]:
			continue
		for guard in crew.guards:
			if guard.crew == post and not guard.is_spoken_for() and guard.global_position.distance_to(player.global_position) < STOP_RANGE and guard.sees_player():
				_ask(guard, post)
				return


func _ask(guard: KingsSentry, post: String) -> void:
	_asking = guard
	_verdict = ""
	_his_own_talk = guard.dialogue_id
	guard.dialogue_id = TALK
	DialogueState.words["theft_owed"] = owed(post)
	DialogueState.words["theft_box"] = _ledger()[post]["box"]
	guard.talk_ended.connect(_answered, CONNECT_ONE_SHOT)
	crew.player().set("velocity", Vector3.ZERO)
	DialogueBox.open_for(guard, crew.player())


## What they do about each answer. Returns where the conversation goes.
func answer(action: String) -> String:
	if _asking == null:
		return ""
	var player := crew.player()
	var post := _asking.crew
	var inventory: Inventory = player.get("inventory")
	var relations: Relations = player.get("relations")
	match action:
		"theft_pay":
			if inventory.count("imperial_kin") < owed(post):
				return "short"
			inventory.remove("imperial_kin", owed(post))
			relations.change(KingsCrew.FACTION, PAID_STANDING)
			_verdict = "settled"
			return "paid"
		"theft_deny":
			# Kin's Kin, and anyone might have a bandage. Their pins have a crown on.
			if PROOF in _ledger()[post]["what"] and inventory.count(PROOF) > 0:
				return "caught"
			relations.change(KingsCrew.FACTION, DENIED_STANDING)
			_verdict = "settled"
			return "let_off"
	return ""


## Walking off without an answer is an answer.
func _answered() -> void:
	var guard := _asking
	_asking = null
	guard.dialogue_id = _his_own_talk
	forget(guard.crew)
	if _verdict != "settled":
		guard.provoke()

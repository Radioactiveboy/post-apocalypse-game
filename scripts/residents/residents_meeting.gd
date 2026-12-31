class_name ResidentsMeeting
extends Node3D
## The Association's meeting, every evening in the hall upstairs
## (ResidentsHall): the three members who still come sit down at six and go
## through the agenda out loud until nine, whether or not anybody's listening.
## Hanada votes from her counter downstairs, by knocking on the ceiling.
##
## Sit through an item and you're in the minutes ("residents_sat_in", and the
## item in ResidentsErrands.book()["heard"], which is saved with the rest of
## it). They only come and go while the player's not up there to see.
##
## For quests: call_meeting("id") puts an item of TOPICS at the top of the
## agenda, in session at any hour the office is open, until it's been heard
## through; topic_done says when it has been.

## An item's been gone through. `heard` is whether the player was there for it.
signal topic_done(id: String, heard: bool)

const HOURS := Vector2(18.0, 21.0)
const LINE_TIME := 4.6
## Between items, while somebody finds the page.
const PAUSE := 9.0
## Who comes: which of ResidentsHall.SEATS they have, and the rest as in NpcCast.
const MEMBERS: Array[Dictionary] = [
	{
		"id": "aso", "name": "Hisae Aso", "role": "Minutes secretary", "dialogue": "residents_minutes", "seat": 1,
		"face": {"seed": 77, "race": "asian", "age": 0.9},
		"look": {
			"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"],
			"hair": Color(1.2, 1.2, 1.25), "top": Color(0.36, 0.42, 0.4), "legs": Color(0.34, 0.31, 0.3), "height": 0.88, "build": 0.86,
			"gear": [["hair_bun", Color(0.42, 0.42, 0.44)], ["spectacles", Color(0.2, 0.2, 0.22)]],
		},
		"voice": {"pitch": 196.0, "vowels": "aeo", "rasp": 0.35, "rate": 0.85},
	},
	{
		"id": "babb", "name": "Linton Babb", "role": "Member, biscuits", "dialogue": "residents_biscuits", "seat": 2,
		"face": {"seed": 15, "race": "caucasian", "age": 0.74},
		"look": {
			"outfit": ["male_casualsuit03", "shoes03", "rehmanpolanski_moustache_viking"],
			"hair": Color(0.85, 0.82, 0.78), "top": Color(0.52, 0.4, 0.28), "height": 0.95, "build": 1.2,
			"gear": [["cap", Color(0.2, 0.22, 0.2)]],
		},
		"voice": {"pitch": 104.0, "vowels": "oua", "rasp": 0.2, "rate": 0.95},
	},
	{
		"id": "tamsin", "name": "Tamsin Ferrel", "role": "Member, any other business", "dialogue": "residents_tamsin", "seat": 3,
		"face": {"seed": 23, "race": "caucasian", "age": 0.3},
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male"],
			"hair": Color(0.75, 0.45, 0.3), "top": Color(0.42, 0.38, 0.32), "height": 0.94, "build": 0.88,
			"gear": [["headband", Color(0.36, 0.09, 0.06)]],
		},
		"voice": {"pitch": 176.0, "vowels": "eai", "rasp": 0.15, "rate": 1.2},
	},
]
## The agenda: what each item's called, how it's minuted, and what's said about
## it, line by line, by whom ("chair" is Hanada, through the floor).
const TOPICS := {
	"bulb": {
		"title": "The bulb on the stairs", "minute": "Carried over. Forty-first time.",
		"lines": [
			["aso", "Item one. The bulb on the stairs."], ["tamsin", "It's one bulb. I'll buy the bulb."], ["aso", "You can't just buy it. It has to be requested."],
			["tamsin", "Who do we request it from?"], ["aso", "Us."], ["babb", "I second the biscuits."], ["aso", "Carried over."],
		],
	},
	"toll": {
		"title": "The Kings' toll", "minute": "A letter to be sent. Firmly.",
		"lines": [
			["aso", "The stair toll. We've had their reply to our letter."], ["babb", "What did they say?"], ["aso", "It's a drawing."],
			["tamsin", "There's eleven thousand of us in this block. There's about sixty of them."], ["babb", "They're a big sixty."],
			["tamsin", "I'm only saying. Somebody could count."], ["chair", "*knock*"], ["aso", "The chair says write them another letter."],
		],
	},
	"lifts": {
		"title": "The lifts", "minute": "Noted that they're lifts.",
		"lines": [
			["aso", "Lifts. Any movement?"], ["babb", "Not from the lifts."], ["tamsin", "My gran's on Nine. I've met her twice."],
			["aso", "I'll put that down as a no."], ["tamsin", "Somebody up there's still got power. You can hear it through the shaft."], ["babb", "That's wind."], ["tamsin", "Wind doesn't stop for lunch."],
		],
	},
	"walls": {
		"title": "Something in the walls", "minute": "Asked to keep it down.",
		"lines": [
			["babb", "It's back. In my wall. It goes along at about three in the morning."], ["aso", "Rats, Linton."], ["babb", "It says excuse me."],
			["tamsin", "...What do you say?"], ["babb", "I say, you're all right."], ["aso", "Well. It's got better manners than Two-Eleven."],
		],
	},
	"notices": {
		"title": "Notices, taken down", "minute": "More notices.",
		"lines": [
			["aso", "Thirty notices went up this week. Thirty came down."], ["babb", "That's a hundred per cent."], ["tamsin", "They've started reading them first. That's something."],
			["aso", "One came back with the spelling corrected."], ["chair", "*knock knock*"], ["aso", "The chair says he was always good at spelling."],
		],
	},
	"count": {
		"title": "How many of us there are", "minute": "Not agreed. Quorum not agreed either.",
		"lines": [
			["aso", "Membership. We've four, counting the chair."], ["tamsin", "There were six hundred in the book for the rent strike."], ["babb", "I remember that. We had sandwiches."],
			["tamsin", "What happened?"], ["babb", "We won."], ["aso", "Then they put the gym in."], ["tamsin", "We could ask people again. Properly. Door to door."], ["aso", "I'll put down that it was said."],
		],
	},
}
const MUTTERS: Array = [["babb", "Is there another one in that tin?"], ["aso", "How do you spell \"regrettable\"?"], ["tamsin", "Is it always like this?"], ["babb", "Good turnout tonight."], ["aso", "Where was I. No, where were we."]]

## (Residents.) Set before it's added.
var office: Residents
var members: Array[Npc] = []
var in_session := false

var _clock: HiveClock
var _open := true
var _topic := ""
var _line := -1
var _wait := PAUSE
var _heard_all := true
var _tick := 0.0
## Where Hanada's knock comes from.
var _knock: Node3D


func _ready() -> void:
	for spec in MEMBERS:
		members.append(_seat(spec))
	_knock = Node3D.new()
	_knock.name = "Knock"
	add_child(_knock)
	_knock.global_position = office.hall.seat(0)
	_present(false)
	_start_up.call_deferred()


func _start_up() -> void:
	_clock = HiveClock.find(get_tree())
	_choose()
	_settle()


## Puts `id` at the top of the agenda and calls everybody in for it.
func call_meeting(id: String) -> void:
	assert(TOPICS.has(id), "No such item: " + id)
	ResidentsErrands.book()["called"] = id
	_topic = id
	_line = -1
	_wait = PAUSE
	_write_up()
	_settle()


func keep_hours(open: bool) -> void:
	_open = open
	if _clock:
		_settle()


## What's on the agenda today, in order.
static func agenda() -> Array[String]:
	var ids: Array[String] = []
	var called := String(ResidentsErrands.book().get("called", ""))
	if TOPICS.has(called):
		ids.append(called)
	var all := TOPICS.keys()
	for i in 3:
		var id: String = all[(int(ResidentsErrands.book()["day"]) * 3 + i) % all.size()]
		if not id in ids:
			ids.append(id)
	return ids


## Items the player's sat through.
static func heard() -> Array:
	return ResidentsErrands.book().get("heard", [])


func _process(delta: float) -> void:
	if _clock == null:
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		_settle()
	if not in_session or not office.hall.visible:
		return
	for member in members:
		if member.in_conversation:
			return
		if not member.is_acting("sit_ground"):
			member.play_action("sit_ground")
	_wait -= delta
	if _wait <= 0.0:
		_next_line()


func _due() -> bool:
	if not _open:
		return false
	return String(ResidentsErrands.book().get("called", "")) != "" or (_clock.hour >= HOURS.x and _clock.hour < HOURS.y)


## In or out, when there's nobody watching.
func _settle() -> void:
	var due := _due()
	if due == in_session or (office.hall.has_player() and _open):
		return
	if due:
		_choose()
	_present(due)


func _present(here: bool) -> void:
	in_session = here
	office.hall.set_meeting(here)
	for i in members.size():
		var member := members[i]
		member.visible = here
		member.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED
		if here:
			member.play_action("sit_ground")


func _choose() -> void:
	_topic = agenda()[0]
	_line = -1
	_wait = 3.0
	_write_up()


func _next_line() -> void:
	var lines: Array = TOPICS[_topic]["lines"]
	_line += 1
	if _line == 0:
		_heard_all = true
	_heard_all = _heard_all and office.hall.has_player()
	if _line < lines.size():
		_say(lines[_line][0], lines[_line][1])
		_wait = LINE_TIME
		return
	_finish()


func _finish() -> void:
	var done := _topic
	var now := ResidentsErrands.book()
	if now.get("called", "") == done:
		now["called"] = ""
	if _heard_all:
		if not now.has("heard"):
			now["heard"] = []
		if not done in now["heard"]:
			(now["heard"] as Array).append(done)
			var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
			if player:
				player.emit_signal("message", "Minuted: \"%s\" You're down as also present." % TOPICS[done]["minute"])
		DialogueState.set_flag("residents_sat_in")
	var today := agenda()
	var all: Array = TOPICS.keys()
	_topic = today[today.find(done) + 1] if done in today and today.find(done) + 1 < today.size() else all[(all.find(done) + 1) % all.size()]
	_line = -1
	_wait = PAUSE
	_say.callv(MUTTERS.pick_random())
	topic_done.emit(done, _heard_all)


func _say(who: String, words: String) -> void:
	if who == "chair":
		BoozerKit.sound(self, "tap", to_local(_knock.global_position), 0.0)
		CombatText.say(_knock, words, 3.0)
		return
	for member in members:
		if member.npc_id == who:
			CombatText.say(member, words, LINE_TIME - 0.4)


## Chalks today's business up.
func _write_up() -> void:
	var rows: Array[String] = ["本日の議題　TONIGHT, SIX TILL NINE"]
	var today := agenda()
	for i in today.size():
		rows.append("%d. %s" % [i + 1, TOPICS[today[i]]["title"]])
	rows.append("%d. Any other business (no)" % (today.size() + 1))
	office.hall.chalk.text = "\n".join(rows)


func _seat(spec: Dictionary) -> Npc:
	var npc := Npc.new()
	npc.name = String(spec["id"]).to_pascal_case()
	npc.npc_id = spec["id"]
	npc.display_name = spec["name"]
	npc.role = spec["role"]
	npc.dialogue_id = spec["dialogue"]
	npc.voice = spec["voice"]
	var look: Dictionary = (spec["look"] as Dictionary).duplicate(true)
	look["face"] = NpcCast.face_for(spec["face"])
	npc.look = look
	npc.anchored = true
	add_child(npc)
	npc.global_position = office.hall.seat(spec["seat"])
	var ahead := office.hall.seat_facing(spec["seat"])
	npc.model.snap_facing((ahead - npc.global_position) * Vector3(1.0, 0.0, 1.0))
	npc.face(ahead)
	return npc

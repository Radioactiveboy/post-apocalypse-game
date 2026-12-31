class_name NpcRoutine
extends Node
## The brain of a townsperson: walks between spots in the level (Marker3Ds in
## the "npc_spot" group, handed out by Townsfolk) and does that spot's task
## for a while: warming hands at a fire, eating at the noodle counter,
## picking through rubbish, praying at the Tree, chatting. In between it
## wanders. It turns to look at the player passing close by and now and then
## calls something out (DialogueLibrary.BARKS).
##
## A dead body (a node in Thug.BODY_GROUP) in sight, or walked past, stops
## them for a moment: they turn to it and the first few to see it say
## something (Townsfolk keeps count): the first to speak up says someone
## should get a Recycler Crew to take it away. The first to spot it from close
## enough walks over for a look.
##
## At curfew Townsfolk sends them home (go_home()): they drop what they're
## doing, walk to a doorway off the concourse and are gone for the night;
## in the morning they come back out of it (come_back()).
##
## Someone with a `day` (NpcDay) breaks off for errands when the hour comes
## round (NpcErrands): they walk into the shop, say their piece, the keeper
## answers, the goods change hands, and they go back to what they like. Bed
## is an errand too: they pay Crake, climb into a drawer (NpcBed) and are out
## of sight till it's time to get up.
##
## AtriumEvents borrows people for a crowd: attend() sends them to stand
## somewhere and watch, dismiss() lets them get on.
##
## Add it as a child of an Npc. With `post` set, the NPC stays at that spot
## for good (a stall keeper) instead of wandering. One with a post who isn't
## anchored to it commutes: home at curfew, and back to it in the morning.

## What each task looks like: how long it lasts (seconds), a clip held
## throughout ("crouch"), a clip repeated every so often, and how chatty.
## "holds" are several to hold in turn (Npc.ACTIONS; "" stands about for a
## bit), swapped every HOLD_SPELL seconds.
const TASKS := {
	"warm": {"time": Vector2(18.0, 40.0), "holds": ["warm", "warm_rub", "warm", "warm_blow", ""], "mutter": 0.15},
	"eat": {"time": Vector2(15.0, 30.0), "holds": ["eat"], "mutter": 0.1},
	"browse": {"time": Vector2(8.0, 18.0), "repeat": "interact", "every": Vector2(3.5, 7.0), "mutter": 0.2},
	"scavenge": {"time": Vector2(12.0, 25.0), "holds": ["rummage"], "repeat": "pick_up", "every": Vector2(5.0, 8.0)},
	"fix": {"time": Vector2(20.0, 40.0), "holds": ["screw", "hammer", "crouch", "hammer"], "mutter": 0.1},
	"pray": {"time": Vector2(15.0, 30.0), "holds": ["kneel"], "mutter": 0.3},
	"squat": {"time": Vector2(15.0, 35.0), "holds": ["sit_ground"]},
	"chat": {"time": Vector2(15.0, 30.0), "chat": true},
	"watch": {"time": Vector2(8.0, 18.0)},
	"cook": {"time": Vector2(6.0, 12.0), "holds": ["stir", "chop", "stir", "counter"]},
	"pawn": {"time": Vector2(8.0, 16.0), "holds": ["counter", ""], "mutter": 0.1},
	"electrics": {"time": Vector2(8.0, 16.0), "holds": ["screw", "counter", ""], "mutter": 0.15},
	"water": {"time": Vector2(8.0, 16.0), "holds": ["counter", ""], "mutter": 0.15},
	"buns": {"time": Vector2(6.0, 12.0), "holds": ["counter", "chop", "counter"], "mutter": 0.1},
	"residents": {"time": Vector2(8.0, 16.0), "holds": ["counter", "", "counter"], "mutter": 0.15},
	"residents_wait": {"time": Vector2(20.0, 45.0), "mutter": 0.2},
	"masks": {"time": Vector2(8.0, 16.0), "holds": ["screw", "counter", "screw", ""], "mutter": 0.15},
	# In the Hall of Names: the keeper, the splicer upstairs, and somebody's father.
	"names_loft": {"time": Vector2(8.0, 16.0), "holds": ["counter", ""], "mutter": 0.12},
	"names_desk": {"time": Vector2(8.0, 16.0), "holds": ["counter", ""], "mutter": 0.1},
	"names_board": {"time": Vector2(20.0, 45.0), "mutter": 0.15},
	"pachinko": {"time": Vector2(8.0, 16.0), "holds": ["counter", ""], "mutter": 0.15},
	# On a bench, or against a wall (Townsfolk.add_perch).
	"sit": {"time": Vector2(35.0, 90.0), "perch": ["sit", "sit_forward"], "mutter": 0.05},
	"lean": {"time": Vector2(25.0, 70.0), "perch": ["lean", "lean_foot"], "mutter": 0.05},
	# Shifting crates from one stack to another.
	"haul": {"time": Vector2(1.6, 1.8), "repeat": "pick_up", "every": Vector2(9.0, 9.0)},
	# At the Dagbore Employment Centre: the clerk, and the people queueing.
	"jobs": {"time": Vector2(8.0, 16.0), "holds": ["type", ""], "mutter": 0.15},
	"outlet": {"time": Vector2(8.0, 16.0), "holds": ["counter", ""], "mutter": 0.1},
	"jobs_line": {"time": Vector2(20.0, 45.0), "mutter": 0.2},
	# Errands (NpcErrands).
	"lift_notice": {"time": Vector2(9.0, 14.0), "repeat": "interact", "every": Vector2(4.0, 7.0), "mutter": 0.3},
	"pawn_counter": {"time": Vector2(10.0, 15.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.3},
	"tailor": {"time": Vector2(8.0, 16.0), "holds": ["counter", ""], "mutter": 0.15},
	"tailor_counter": {"time": Vector2(10.0, 15.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.25},
	"runetech": {"time": Vector2(8.0, 16.0), "holds": ["type", "counter", ""], "mutter": 0.1},
	"rune_counter": {"time": Vector2(10.0, 15.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.2},
	"electrics_counter": {"time": Vector2(10.0, 15.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.25},
	"water_counter": {"time": Vector2(10.0, 15.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.25},
	"buns_counter": {"time": Vector2(9.0, 14.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.25},
	"residents_counter": {"time": Vector2(12.0, 18.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.25},
	"mask_counter": {"time": Vector2(12.0, 18.0), "repeat": "interact", "every": Vector2(5.0, 8.0), "mutter": 0.25},
	"dagmart": {"time": Vector2(9.0, 18.0), "repeat": "interact", "every": Vector2(5.0, 10.0), "mutter": 0.12},
	"dagmart_counter": {"time": Vector2(9.0, 14.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.25},
	"dagmart_flat": {"time": Vector2(10.0, 22.0), "holds": ["stir", "stir", ""], "mutter": 0.12},
	"pay_respects": {"time": Vector2(12.0, 20.0), "mutter": 0.1},
	"tattoo": {"time": Vector2(10.0, 20.0), "repeat": "interact", "every": Vector2(6.0, 11.0), "mutter": 0.08},
	"tattoo_counter": {"time": Vector2(12.0, 20.0), "mutter": 0.25},
	"depot_pot": {"time": Vector2(12.0, 18.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.25},
	"pachinko_play": {"time": Vector2(28.0, 50.0), "repeat": "interact", "every": Vector2(3.0, 5.0), "mutter": 0.35},
	"news": {"time": Vector2(8.0, 16.0), "holds": ["counter", "explain", ""], "mutter": 0.2},
	"news_counter": {"time": Vector2(9.0, 14.0), "repeat": "interact", "every": Vector2(4.0, 6.0), "mutter": 0.3},
	"vend": {"time": Vector2(7.0, 10.0), "repeat": "interact", "every": Vector2(2.5, 4.0)},
	"unclaimed": {"time": Vector2(9.0, 16.0), "repeat": "interact", "every": Vector2(2.5, 4.5), "mutter": 0.3},
	"pod_desk": {"time": Vector2(8.0, 10.0), "repeat": "interact", "every": Vector2(4.0, 6.0)},
	# Stood watching something going on (Townsfolk.loiter_point).
	"wander": {"time": Vector2(6.0, 14.0), "mutter": 0.1},
}
const HOLD_SPELL := Vector2(7.0, 16.0)
## People at a "chat" spot take turns: how long each talks (seconds), and how
## near the other has to be.
const TALK_TURN := 6.5
const CHAT_REACH := 2.2
const TALKING: Array[String] = ["talk", "explain", "talk", "argue"]
const NOTICE_RANGE := 3.2
const GLANCE_TIME := 3.0
const BARK_RANGE := 4.0
const BARK_COOLDOWN := 30.0
## How far off a body is noticed (with a clear line to it), and how often to look.
const BODY_SIGHT := 14.0
const BODY_CHECK := 0.5
## The first to see a body this close goes over for a look.
const BODY_APPROACH := 10.0
const BODY_REACT_TIME := 4.0
## Witness lines: the first to speak up, then the call for the Recyclers (the
## same person, a moment later), anyone after; then for a body that's been
## lying there a while.
const BODY_FIRST_LINES: Array[String] = [
	"Throne's teeth... they've killed him.",
	"Somebody finally put that thug down.",
	"Is he... yeah. He's not getting up.",
]
const BODY_RECYCLER_LINES: Array[String] = [
	"Someone ping a Recycler Crew before he starts to smell.",
	"I'll call the Recyclers. They'll have him rendered by shift change.",
	"Leave him. The Recycler Crew'll be round for the body.",
]
const BODY_OTHER_LINES: Array[String] = [
	"Another one. Don't look, just keep walking.",
	"His mates won't like this. Not one bit.",
	"Had it coming, that one.",
	"Emperor's mercy...",
]
const BODY_STALE_LINES: Array[String] = [
	"Recyclers still haven't come for him?",
	"He's still lying there. Typical.",
	"Nobody's even taken his boots yet?",
]
## After this many seconds dead, a body counts as old news.
const BODY_STALE_AFTER := 120.0
## Only this many witnesses speak up; the rest just stare.
const BODY_SPEAKERS := 4

## How long after an errand's asking line the keeper answers and the goods
## change hands, and how long they stay on after that at least.
const SERVE_AFTER := 3.6
const SERVED_LINGER := 3.0
## Shop talk is only said out loud with the player this close.
const EARSHOT := 14.0
const CLINK := "res://assets/audio/ui/kin_clink.ogg"
const WHIRR := "res://assets/audio/ui/vend_whirr.ogg"
## How often they'll try again to reach their pod before giving it up.
const POD_TRIES := 4

## Someone called to watch something wanders off by themselves after this long.
const ATTENTION := 150.0

## Longest they'll spend walking home before they're simply gone.
const HOME_TIMEOUT := 45.0
## A commuter this near their post is at it.
const AT_POST := 0.8
const HOME_LINES: Array[String] = [
	"Curfew. I'm off.",
	"Not getting caught out after dark.",
	"Shutters are coming down. Home.",
	"Kings come out at night. Not hanging about.",
]

## Spot tasks this person likes; repeat a task to make it likelier.
@export var likes: Array[String] = []
## Chance of wandering somewhere at random instead of going to a spot.
@export var wander_chance := 0.25
## A spot this NPC never leaves (a stall keeper), or null.
var post: Marker3D

## Their errands and when, or null for someone who only pleases themselves.
var day: NpcDay

var npc: Npc
var town: Townsfolk

var _state := "wait"
var _spot: Marker3D
## Where a wanderer looks once they get where they're going.
var _loiter_look := Vector3.INF
var _task := {}
var _timer := 0.0
var _next_gesture := 0.0
var _next_mutter := 0.0
var _glance := 0.0
var _next_bark := 0.0
var _turned_away := 0.0
## True while a repeated gesture interrupts a held pose.
var _gesturing := false
## Seconds till the next of the task's "holds", and which one it's on.
var _next_hold := 0.0
var _hold := ""
## Whose turn it is to talk, as last seen (-1 nobody's).
var _turn := -1
## The stack they've just picked a crate up from, or put one down at.
var _hauled: Marker3D
var _next_body_check := 0.0
var _seen_bodies := {}  # Node3D -> true
## Seconds left staring at a body; the body itself while walking over.
var _reacting := 0.0
var _body: Node3D
## Seconds until they say something about the body.
var _speak_in := -1.0
## Said a few seconds after `_line` (the Recyclers), or empty.
var _follow_up := ""
var _follow_in := -1.0
## What they were doing before the body: "task" (carry on) or anything else
## (find something new).
var _was := ""
## The errand they're on: its place in `day` (-1 for none) and its id.
var _errand := -1
var _errand_id := ""
## Seconds till they're served; -1 once they have been.
var _serve_in := -1.0
## The drawer that's theirs for the night.
var _pod: SleepPod
var _pod_tries := 0
var _shop_sound: AudioStreamPlayer3D
## The doorway they head home through.
var _door := Vector3.INF
## Where someone in a crowd stands, what they came to look at, and whether
## they ran.
var _attend_spot := Vector3.INF
var _attend_look := Vector3.INF
var _attend_run := false


func _ready() -> void:
	npc = get_parent() as Npc
	npc.arrived.connect(_on_arrived)
	npc.blocked.connect(_on_blocked)
	npc.talk_ended.connect(_on_talk_ended)
	_next_bark = randf_range(5.0, BARK_COOLDOWN)


## Starts at a spot already claimed for this NPC, as if they'd been there a
## while, so the level looks lived in from the first frame.
func begin_at(spot: Marker3D) -> void:
	_spot = spot
	_start_task(spot.get_meta("task", "watch"), true)


func _process(delta: float) -> void:
	if npc == null or npc.in_conversation or _state in ["away", "bed", "asleep"]:
		return
	if _state == "home":
		_timer -= delta
		if _timer <= 0.0:
			# Not getting there: slip off once the player isn't looking.
			if _out_of_sight():
				_vanish()
			else:
				_timer = 5.0
				npc.walk_to(_door)
		return
	if is_attending():
		_timer -= delta
		if _timer <= 0.0:
			dismiss()
		return
	_next_bark -= delta
	_next_body_check -= delta
	if _next_body_check <= 0.0 and _state != "inspect" and _reacting <= 0.0:
		_next_body_check = BODY_CHECK
		_look_for_bodies()
	if _reacting > 0.0:
		_react(delta)
		return
	if _state == "inspect":
		# Walking over: close enough (or long enough) is as good as arriving.
		_timer -= delta
		if not is_instance_valid(_body) or _timer <= 0.0 or npc.global_position.distance_to(_body.global_position) < 2.0:
			_stand_over_body()
		return
	_watch_player(delta)
	match _state:
		"wait":
			_timer -= delta
			if _timer <= 0.0:
				_choose_next()
		"task":
			_run_task(delta)


# --- Curfew (Townsfolk) ------------------------------------------------------

## Drops whatever they're doing and walks home through `door`, then is gone
## for the night. False (try again later) if they're in a conversation.
func go_home(door: Vector3) -> bool:
	if npc == null or npc.in_conversation:
		return false
	if _state in ["home", "away"] or is_abed() or _is_off_to_bed():
		return true
	npc.stop_action()
	_leave_spot()
	_body = null
	_reacting = 0.0
	_speak_in = -1.0
	_follow_in = -1.0
	_door = door
	_state = "home"
	_timer = HOME_TIMEOUT
	npc.walk_to(door)
	if randf() < 0.35 and town and town.can_bark():
		npc.say(HOME_LINES.pick_random())
	return true


## Out for the day again, from the doorway they went home through.
func come_back() -> void:
	if _state != "away":
		if _state == "home":
			_wait(randf_range(0.2, 1.0))
		return
	if _door != Vector3.INF:
		npc.global_position = _door
	npc.velocity = Vector3.ZERO
	npc.show()
	npc.process_mode = Node.PROCESS_MODE_INHERIT
	_wait(randf_range(0.2, 1.5))


## Has a post, but goes home from it at night.
func commutes() -> bool:
	return post != null and not npc.anchored


func _is_at_post() -> bool:
	return Vector2(npc.global_position.x - post.global_position.x, npc.global_position.z - post.global_position.z).length() < AT_POST


## Where a commuter should be by now, with no walking: the clock's jumped.
func settle(night: bool, door: Vector3) -> void:
	if npc.in_conversation or (night and _state == "away"):
		return
	if night:
		npc.stop_action()
		_leave_spot()
		_body = null
		_reacting = 0.0
		_door = door
		_vanish()
	elif _state == "away":
		_door = post.global_position
		come_back()
	elif not _is_at_post():
		npc.stop()
		npc.stop_action()
		npc.global_position = post.global_position
		_wait(0.2)


func is_home() -> bool:
	return _state in ["home", "away"]


# --- Crowds (AtriumEvents) ----------------------------------------------------

## Free to be called over: up and about, and not working, talking, on an
## errand or on the way home.
func is_free() -> bool:
	return npc != null and post == null and not npc.anchored and not npc.in_conversation and _state in ["wait", "walk", "task"] \
		and _errand == -1 and _pod == null and _reacting <= 0.0 and town != null and not town.is_out_late(self) and not in_shop()


## What they're at (a Townsfolk spot's "task"), or "" for nothing in particular.
func task_name() -> String:
	return str(_spot.get_meta("task", "")) if _state == "task" and _spot else ""


## Drops what they're doing and goes to stand at `spot`, looking at `look`,
## till dismiss().
func attend(spot: Vector3, look: Vector3, run := false) -> void:
	npc.stop_action()
	_leave_spot()
	_attend_spot = spot
	_attend_look = look
	_attend_run = run
	_state = "attend"
	_timer = ATTENTION
	npc.walk_to(spot, run)


func is_attending() -> bool:
	return _state in ["attend", "attending"]


## In the crowd and stood still.
func has_joined() -> bool:
	return _state == "attending"


func dismiss() -> void:
	if not is_attending():
		return
	npc.stop()
	npc.stop_action()
	_wait(randf_range(0.2, 2.5))


func _join() -> void:
	_state = "attending"
	npc.face(_attend_look)


# --- Errands (NpcDay, NpcErrands) --------------------------------------------

## Sets off on the errand that's due, if there is one, the place is open and
## there's nobody at the counter.
func _set_out() -> bool:
	if day == null:
		return false
	var clock := HiveClock.find(get_tree())
	var index := day.due(clock.hour) if clock else -1
	if index == -1:
		return false
	var id := day.errand(index)
	if not NpcErrands.is_open(get_tree(), id):
		return false
	var tasks: Array[String] = [NpcErrands.def(id)["task"]]
	var spot := town.claim_spot(tasks, npc)
	if spot == null:
		return false
	day.set_out(index)
	_errand = index
	_errand_id = id
	_serve_in = -1.0
	_spot = spot
	_state = "walk"
	npc.carry(NpcErrands.def(id).get("bring", ""))
	npc.walk_to(spot.global_position)
	return true


## At the counter: says what they've come for.
func _ask() -> void:
	_serve_in = SERVE_AFTER
	var errand := NpcErrands.def(_errand_id)
	# Talking to a machine can wait if somebody else is saying something.
	if errand.has("keeper") or town.can_bark():
		_say_in_shop(npc, (errand["ask"] as Array).pick_random())


func _wait_to_be_served(delta: float) -> void:
	var errand := NpcErrands.def(_errand_id)
	var keeper := town.person(errand["keeper"]) if errand.has("keeper") else null
	_timer = maxf(_timer, SERVED_LINGER)
	if (keeper and keeper.in_conversation) or _player_is_dealing():
		return  # The keeper's busy with you: they wait their turn.
	_serve_in -= delta
	if _serve_in > 0.0:
		return
	_serve_in = -1.0
	if errand.get("bed", false):
		var pods := SleepPods.find(get_tree())
		_pod = pods.check_in_guest() if pods else null
		if _pod == null:
			_say_in_shop(keeper, (errand["full"] as Array).pick_random())
			day.finish(_errand)
			return
	else:
		day.finish(_errand)
	var machine: VendingMachine = _spot.get_meta("machine") if _spot.has_meta("machine") else null
	NpcErrands.trade(_errand_id, machine)
	npc.carry(errand.get("take", ""))
	if machine == null:
		npc.play_action("pay")
	_play_in_shop(WHIRR if machine else CLINK)
	var answer := NpcErrands.reply(_errand_id)
	if keeper and answer != "":
		_say_in_shop(keeper, answer)


## Someone in a shop window, a menu or a conversation: stock shouldn't change
## under their nose.
func _player_is_dealing() -> bool:
	return town.player != null and bool(town.player.get("input_locked")) and _in_earshot()


func _in_earshot() -> bool:
	return town.player != null and npc.global_position.distance_to(town.player.global_position) < EARSHOT


func _say_in_shop(who: Npc, line: String) -> void:
	if who and line != "" and _in_earshot():
		who.say(line)
		town.hold_barks()


func _play_in_shop(path: String) -> void:
	if not _in_earshot():
		return
	if _shop_sound == null:
		_shop_sound = WorldSounds.emitter(npc, -8.0, 1.1, EARSHOT)
	_shop_sound.stream = load(path)
	_shop_sound.play()


## Forgets the errand; if it isn't finished they'll set out again.
func _drop_errand() -> void:
	_errand = -1
	_errand_id = ""
	_serve_in = -1.0


## True while they're off the concourse in one of the shops.
func in_shop() -> bool:
	return not is_home() and not town.bounds.has_point(npc.global_position)


# --- Bed ---------------------------------------------------------------------

func _go_to_pod() -> void:
	_state = "to_pod"
	npc.walk_to(NpcBed.beside(_pod))


## Paid for a drawer, or on the way to.
func _is_off_to_bed() -> bool:
	return _state == "to_pod" or (_errand != -1 and NpcErrands.def(_errand_id).get("bed", false))


func is_abed() -> bool:
	return _state in ["bed", "asleep"]


func _get_in() -> void:
	_state = "bed"
	day.finish(_errand)
	await NpcBed.get_in(npc, _pod)
	npc.hide()
	npc.process_mode = Node.PROCESS_MODE_DISABLED
	_state = "asleep"


## Up they get, once it's their hour (Townsfolk asks every second or so).
func check_bed(hour: float) -> void:
	if _state != "asleep" or not day.is_morning(_errand, hour) or NpcBed.is_blocked(_pod, town.player):
		return
	_state = "bed"
	npc.show()
	npc.process_mode = Node.PROCESS_MODE_INHERIT
	await NpcBed.get_up(npc, _pod)
	_leave_pod()
	_wait(randf_range(1.0, 2.0))


func _leave_pod() -> void:
	var pods := SleepPods.find(get_tree())
	if pods and _pod:
		pods.check_out_guest(_pod)
	_pod = null
	_drop_errand()


func _out_of_sight() -> bool:
	var player := town.player if town else null
	if player == null or npc.global_position.distance_to(player.global_position) > 20.0:
		return true
	var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.6, npc.global_position + Vector3.UP * 1.2, 1, [npc.get_rid()])
	if player is CollisionObject3D:
		query.exclude = [npc.get_rid(), (player as CollisionObject3D).get_rid()]
	return not npc.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Indoors: hidden, and out of the physics world and the player's way
## (disabling the Npc also stops this routine) till come_back().
func _vanish() -> void:
	_state = "away"
	npc.carry("")
	npc.stop()
	npc.forget_perch()
	npc.hide()
	# Not at once: this can be in the middle of the Npc's own physics step.
	npc.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)


func _choose_next() -> void:
	if post and (not commutes() or (not town.is_out_late(self) and _is_at_post())):
		_spot = post
		_start_task(post.get_meta("task", "watch"))
		return
	if town == null:
		return
	if town.is_out_late(self):
		go_home(town.nearest_door(npc.global_position))
		return
	if post:
		_spot = post
		_state = "walk"
		npc.walk_to(post.global_position)
		return
	if _set_out():
		return
	var hauling := npc.carried() == "crate"
	if hauling or (randf() >= wander_chance and not likes.is_empty()):
		var what: Array[String] = ["haul"]
		var spot := town.claim_spot(what if hauling else likes, npc, _hauled if hauling else null)
		if spot:
			_spot = spot
			_state = "walk"
			npc.walk_to(spot.global_position)
			return
	var loiter := town.loiter_point(npc.global_position)
	_loiter_look = loiter["look"]
	_state = "walk"
	npc.walk_to(loiter["point"])


func _on_arrived() -> void:
	if _state == "home":
		_vanish()
		return
	if _state == "inspect":
		_stand_over_body()
		return
	if _state == "to_pod":
		_get_in()
		return
	if _state == "attend":
		_join()
		return
	if _state != "walk":
		return
	if _spot:
		_start_task(_spot.get_meta("task", "watch"))
	else:
		_start_task("wander")


func _on_blocked() -> void:
	if _state == "home":
		# Stuck on the way: try again, and give it up soon.
		_timer = minf(_timer, 4.0)
		npc.walk_to(_door)
		return
	if _state == "inspect":
		_stand_over_body()
		return
	if _state == "attend":
		_join()  # Near enough to see.
		return
	if _state == "to_pod":
		_pod_tries += 1
		if _pod_tries < POD_TRIES:
			npc.walk_to(NpcBed.beside(_pod))
			return
		_leave_pod()
	_leave_spot()
	_wait(randf_range(0.5, 1.5))


func _on_talk_ended() -> void:
	# Pick up where we left off, or set off again.
	if _state == "home":
		npc.walk_to(_door)
	elif _state == "to_pod":
		npc.walk_to(NpcBed.beside(_pod))
	elif _state == "attend":
		npc.walk_to(_attend_spot, _attend_run)
	elif _state == "attending":
		npc.face(_attend_look)
	elif _state == "task":
		if _task_face() != Vector3.INF:
			npc.face(_task_face())
		_resume_hold()
	elif _state == "walk":
		_leave_spot()
		_wait(0.5)


func _start_task(kind: String, mid_way := false) -> void:
	_task = TASKS.get(kind, TASKS["watch"])
	_state = "task"
	var time: Vector2 = _task["time"]
	_timer = randf_range(time.x, time.y) * (randf_range(0.2, 1.0) if mid_way else 1.0)
	_next_gesture = randf_range(1.0, 3.0)
	_next_mutter = randf_range(2.0, 6.0)
	if _task_face() != Vector3.INF:
		npc.face(_task_face())
	_gesturing = false
	if _errand != -1:
		_ask()
	elif kind != "haul" and not mid_way:
		npc.carry("")  # Put the shopping down.
	if _task.has("perch") and _spot and _spot.has_meta("perch"):
		var ways: Array = _task["perch"]
		npc.perch(_spot.get_meta("perch"), _task_face(), ways.pick_random(), mid_way)
	if kind == "haul":
		npc.play_action("pick_up")
		_next_gesture = 99.0
	_next_hold = 0.0
	_turn = -1
	_resume_hold()


func _run_task(delta: float) -> void:
	_timer -= delta
	if _serve_in >= 0.0:
		_wait_to_be_served(delta)
	if _timer <= 0.0:
		npc.stop_action()
		if _pod:
			town.release_spot(_spot)
			_spot = null
			_pod_tries = 0
			_go_to_pod()
			return
		if post:
			_turn_to_customers()
			return
		_leave_spot()
		_wait(randf_range(0.5, 2.5))
		return
	if _turned_away > 0.0:
		_turned_away -= delta
		if _turned_away <= 0.0 and _task_face() != Vector3.INF:
			npc.face(_task_face())
	_change_hold(delta)
	if _task.get("chat", false):
		_chat()
	if _task == TASKS["haul"] and npc.is_action_done() and _hauled != _spot:
		_hauled = _spot
		npc.carry("" if npc.carried() == "crate" else "crate")
	var hold := _hold
	if _task.has("repeat"):
		_next_gesture -= delta
		# A held pose is interrupted; otherwise wait for the last gesture to end.
		if _next_gesture <= 0.0 and (hold != "" or npc.is_action_done()):
			var every: Vector2 = _task["every"]
			_next_gesture = randf_range(every.x, every.y)
			npc.play_action(_task["repeat"])
			_gesturing = true
	if _gesturing and npc.is_action_done():
		_gesturing = false
		if hold != "":
			npc.play_action(hold)
	var chatty: float = _task.get("mutter", 0.0)
	if chatty > 0.0:
		_next_mutter -= delta
		if _next_mutter <= 0.0:
			_next_mutter = randf_range(3.0, 8.0)
			if randf() < chatty:
				npc.mutter(randi_range(4, 12))


## Moves on to the next of the task's "holds" when it's time. Not while
## they're turned to the customers, being served or in the middle of something.
func _change_hold(delta: float) -> void:
	if not _task.has("holds"):
		return
	_next_hold -= delta
	if _next_hold > 0.0 or _gesturing or _turned_away > 0.0:
		return
	_next_hold = randf_range(HOLD_SPELL.x, HOLD_SPELL.y)
	var holds: Array = _task["holds"]
	# Something else each time, so nobody starts by standing about.
	var others := holds.filter(func(hold: String) -> bool: return hold != _hold)
	if not others.is_empty():
		_hold = others.pick_random()
	if _hold == "":
		npc.stop_action()
	else:
		npc.play_action(_hold)


## Back to the held pose after something else took over.
func _resume_hold() -> void:
	_hold = _task.get("hold", "")
	if _task.has("holds"):
		_next_hold = 0.0
	elif _hold != "":
		npc.play_action(_hold)


## Takes turns with whoever's at the other spot of the pair: one talks with
## their hands, the other listens. The clock says whose turn it is, so the two
## agree without asking each other.
func _chat() -> void:
	var other := _partner()
	if other == null:
		if _turn != -1:
			_turn = -1
			npc.stop_action()
			npc.attention = Vector3.INF
		return
	npc.attention = other.global_position + Vector3.UP * 1.6
	var mine := 0 if npc.get_instance_id() < other.get_instance_id() else 1
	var beat := int(Engine.get_physics_frames() / (TALK_TURN * Engine.physics_ticks_per_second))
	if beat == _turn:
		return
	_turn = beat
	if beat % 2 == mine:
		npc.play_action(TALKING.pick_random())
		npc.mutter(randi_range(8, 18))
	else:
		npc.stop_action()


## Whoever's chatting at the spot next to this one, or null.
func _partner() -> Npc:
	if town == null or _spot == null:
		return null
	for other in town.routines():
		if other != self and is_instance_valid(other) and other._state == "task" and other._spot and other._task.get("chat", false) \
			and not other.npc.in_conversation and other._spot.global_position.distance_to(_spot.global_position) < CHAT_REACH:
			return other.npc
	return null


## A stall keeper turns to the counter for a bit between jobs.
func _turn_to_customers() -> void:
	var facing: Vector3 = post.get_meta("customers", npc.global_position + Vector3.BACK)
	npc.stop_action()
	_turned_away = randf_range(3.0, 6.0)
	_start_task(post.get_meta("task", "watch"))
	npc.face(facing)


func _watch_player(delta: float) -> void:
	var player := town.player if town else null
	if player == null:
		return
	var distance := npc.global_position.distance_to(player.global_position)
	if _state == "task" and not _task.has("hold") and not _task.has("holds") and not npc.is_perched() and not _task.get("chat", false) and distance < NOTICE_RANGE:
		if _glance <= 0.0 and randf() < delta * 2.0:
			_glance = GLANCE_TIME
		if _glance > 0.0:
			npc.face(player.global_position)
	if _glance > 0.0:
		_glance -= delta
		if _glance <= 0.0 and _task_face() != Vector3.INF:
			npc.face(_task_face())
	if distance < BARK_RANGE and _next_bark <= 0.0 and town.can_bark():
		_next_bark = BARK_COOLDOWN * randf_range(1.0, 2.0)
		var line := DialogueLibrary.random_bark(npc.dialogue_id)
		if line != "":
			npc.say(line)


# --- Bodies ----------------------------------------------------------------

func _look_for_bodies() -> void:
	if town == null:
		return
	for node in get_tree().get_nodes_in_group(Thug.BODY_GROUP):
		var body := node as Node3D
		if body == null or _seen_bodies.has(body):
			continue
		var distance := npc.global_position.distance_to(body.global_position)
		if distance > BODY_SIGHT or not _can_see(body):
			continue
		_seen_bodies[body] = true
		_notice_body(body, distance)
		return


func _can_see(body: Node3D) -> bool:
	var from := npc.global_position + Vector3.UP * 1.6
	var to := body.global_position + Vector3.UP * 0.4
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, [npc.get_rid()])
	var hit := npc.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(to) < 0.6


## Stops what they're doing and turns to the body; the first witness close
## enough walks over to it first.
func _notice_body(body: Node3D, distance: float) -> void:
	_body = body
	_was = _state
	npc.stop_action()
	npc.attention = Vector3.INF
	if not npc.anchored and post == null and town.witness_count(body) == 0 and distance < BODY_APPROACH:
		var spot := _spot_by(body)
		if spot != Vector3.INF:
			town.witness(body)
			_state = "inspect"
			_timer = 15.0
			npc.walk_to(spot)
			return
	npc.stop()
	npc.face(body.global_position)
	town.witness(body)
	_speak_about(body, randf_range(0.4, 1.2))


## A reachable point a step from the body, on the near side; INF if there's none.
func _spot_by(body: Node3D) -> Vector3:
	var away := npc.global_position - body.global_position
	away.y = 0.0
	var target := body.global_position + away.normalized() * 1.6
	var point := NavigationServer3D.map_get_closest_point(npc.get_world_3d().navigation_map, target)
	return point if point.distance_to(target) < 1.0 else Vector3.INF


func _stand_over_body() -> void:
	_state = "react"
	_was = ""  # They've left wherever they were.
	npc.stop()
	if is_instance_valid(_body):
		npc.face(_body.global_position)
		_speak_about(_body, 0.3)
	else:
		_reacting = 0.01


func _speak_about(body: Node3D, delay: float) -> void:
	_reacting = BODY_REACT_TIME + delay
	_speak_in = delay
	_follow_up = ""
	_follow_in = -1.0


## Says something about the body. What depends on how many have spoken up
## before: the first is shocked and says to get the Recyclers in, the next
## few mutter about it, the rest just stare.
func _speak_now() -> void:
	if not is_instance_valid(_body) or town == null:
		return
	var spoken := town.speak_about(_body)
	if spoken >= BODY_SPEAKERS:
		npc.mutter(randi_range(2, 5))
		return
	var dead_for := (Time.get_ticks_msec() - int(_body.get_meta("died_at", Time.get_ticks_msec()))) / 1000.0
	var stale := dead_for > BODY_STALE_AFTER
	var line := ""
	if spoken == 0:
		line = town.pick_line(_body, _witness_lines("stale" if stale else "first"))
		if town.call_recyclers(_body):
			_follow_up = town.pick_line(_body, _witness_lines("recyclers"))
			_follow_in = 3.5
			_reacting += 3.5
	elif town.call_recyclers(_body):
		line = town.pick_line(_body, _witness_lines("recyclers"))
	else:
		line = town.pick_line(_body, _witness_lines("stale" if stale else "others"))
	npc.say(line, 4.0)
	town.hold_barks()


## What there is to say about this body: its own lines (meta "witness_lines",
## with any of these keys), else the ones for somebody killed in a fight.
func _witness_lines(when: String) -> Array[String]:
	var own: Dictionary = _body.get_meta("witness_lines", {})
	var lines: Array[String] = []
	match when:
		"first":
			lines.assign(own.get(when, BODY_FIRST_LINES))
		"others":
			lines.assign(own.get(when, BODY_OTHER_LINES))
		"recyclers":
			lines.assign(own.get(when, BODY_RECYCLER_LINES))
		_:
			lines.assign(own.get(when, BODY_STALE_LINES))
	return lines


func _react(delta: float) -> void:
	if _speak_in >= 0.0:
		_speak_in -= delta
		if _speak_in < 0.0:
			_speak_now()
	if _follow_in >= 0.0:
		_follow_in -= delta
		if _follow_in < 0.0 and _follow_up != "":
			npc.say(_follow_up, 4.0)
			town.hold_barks()
	_reacting -= delta
	if _reacting > 0.0:
		return
	# Back to it: a task picks up where it was, anything else starts afresh.
	_body = null
	if _was == "task" and _spot:
		_state = "task"
		if _task_face() != Vector3.INF:
			npc.face(_task_face())
		_resume_hold()
	else:
		_leave_spot()
		_wait(randf_range(0.5, 1.5))


## Where to face while at the task: the spot's "face" meta, or what a
## wanderer came to watch; INF if neither.
func _task_face() -> Vector3:
	if _spot:
		return _spot.get_meta("face", Vector3.INF)
	return _loiter_look


func _wait(seconds: float) -> void:
	_state = "wait"
	_timer = seconds


func _leave_spot() -> void:
	_loiter_look = Vector3.INF
	npc.attention = Vector3.INF
	if _pod:
		_leave_pod()
	_drop_errand()
	if _spot and town and _spot != post:
		town.release_spot(_spot)
	if _spot != post:
		_spot = null

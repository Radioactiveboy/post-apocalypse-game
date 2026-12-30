class_name TengokuMinder
extends PodGuard
## Bench, the Kronos King on Tengoku's step: what the flowers and the fifth at
## the hatch are for. He stands between the door and the window with a pipe
## wrench he calls Refund, and does for the parlour what Dozer does for the
## sleep pods: sees off any thugs who come near it, puts up with a clip or two
## from anyone helping, and can be beaten, if you're ready for him.
##
## Let a gun off in there (TengokuParlour.heard_shot()) and he comes in after
## you. Go by him with a good few balls and he'll mention it.
##
## His lines are "pachinko_minder" in TengokuLines. Killed, he stays dead
## (Thug.save_state()), and DEAD_FLAG has Banri asking for another.

const POST := Vector3(-0.42, 0.0, -0.98)
const FACING := Vector3(-0.25, 0.0, -1.0)
const DEAD_FLAG := "tengoku_minder_dead"
const REMARK_RANGE := 4.0
const REMARK_GAP := Vector2(25.0, 50.0)
## Balls in hand that he'd call doing well.
const FLUSH := 250

var _remark_in := 3.0


func _init() -> void:
	super._init()
	nameplate_detail = "Minding heaven"
	display_name = "Bench"
	npc_id = "bench"
	role = "Tengoku's minder"
	dialogue_id = "pachinko_minder"
	examine = "A wall in a red stringer, a pauldron on one shoulder, and on his head something that used to be a cooking pot. He keeps a pipe wrench across his fist the way other people hold a hat. His lips are moving. He's counting the lamps over the door, and he's lost his place."
	voice = {"pitch": 92.0, "vowels": "aou", "rasp": 0.5, "rate": 0.9}
	crew = "tengoku_minder"
	weapon = "pipe_wrench"
	body_description = "Bench, the Kronos King who minded Tengoku, on his back under the lanterns. Inside, nobody's stopped playing."
	loot = {"imperial_kin": 18, "kronos": 1, "pipe_wrench": 1}
	voice_pitch = 0.7
	look = KingsLook.guard(7, {"hair": Color(0.2, 0.16, 0.13), "height": 1.08, "build": 1.26, "face": NpcCast.face_for({"seed": 41, "race": "caucasian", "age": 0.4})})
	ambush_lines = ["You've had your go.", "Want a refund?", "Not in heaven, you don't."]
	hurt_lines = ["Ow. Cheeky.", "That's one to you.", "Do that again."]
	armor_lines = ["House wins.", "RIGHT.", "Now I'm cross."]
	taunt_lines = ["House always wins. I'm the house.", "Go on, pull the handle.", "Three alike! Me, me and me.", "I press people your size."]
	dodge_lines = ["Too soft.", "Rolled back down.", "Missed the pocket."]
	haymaker_lines = ["REFUND!", "JACKPOT!"]
	win_lines = ["Paid out.", "Shut till morning.", "Come again."]
	give_up_lines = ["And stay unlucky!", "Run along. We're open all night."]
	ruffian_lines = ["Not on this step.", "They're PLAYING in there!", "This is a Kings' house, lads.", "Oi! Hands off the punters!"]
	clip_lines = ["Oi! Him!", "Same side, same side!", "I'll let you have that one."]


## Puts him on the step. Returns null outside a Megablock (a preview).
static func on_the_door(parlour: TengokuParlour) -> TengokuMinder:
	var level := parlour.get_parent()
	while level and not level is Megablock:
		level = level.get_parent()
	if level == null:
		return null
	var minder := TengokuMinder.new()
	minder.name = "TengokuMinder"
	minder.home = parlour.to_global(POST)
	minder.lurk_facing = (parlour.global_basis * FACING).normalized()
	minder.position = minder.home
	minder.add_to_group(GameMusic.ENEMY_GROUP)
	level.add_child(minder)
	var player := parlour.get_tree().get_first_node_in_group("player") as Node3D
	if player:
		minder.bind(player, player.get("stats"))
	return minder


func _lurk() -> Vector3:
	_remark_in -= get_physics_process_delta_time()
	if _remark_in <= 0.0 and not in_conversation and _player_alive() and not _player.get("input_locked"):
		if _flat(_player.global_position - global_position).length() < REMARK_RANGE and _can_see_player():
			_remark_in = randf_range(REMARK_GAP.x, REMARK_GAP.y)
			face_toward(_player, 4.0)
			_say(TengokuLines.MINDER_FLUSH if Tengoku.balls() >= FLUSH else TengokuLines.MINDER_IDLE)
	return super._lurk()


func _on_died() -> void:
	super._on_died()
	DialogueState.set_flag(DEAD_FLAG)

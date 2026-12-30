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
## Shim relieves him in the small hours (RELIEF, GuardRota), and what's said of
## Bench above goes for Shim too, but for the wrench.
##
## Their lines are "pachinko_minder" and "pachinko_minder_relief" in
## TengokuLines. Killed, he stays dead
## (Thug.save_state()), and if it was Bench DEAD_FLAG has Banri asking for another.

const POST := Vector3(-0.42, 0.0, -0.98)
const FACING := Vector3(-0.25, 0.0, -1.0)
const DEAD_FLAG := "tengoku_minder_dead"
const REMARK_RANGE := 4.0
const REMARK_GAP := Vector2(25.0, 50.0)
## Balls in hand that he'd call doing well.
const FLUSH := 250
## When Bench starts, and when Shim does.
const HOURS: Array[float] = [14.0, 2.0]
## What's different about Shim.
const RELIEF := {
	"display_name": "Shim", "npc_id": "shim", "dialogue_id": "pachinko_minder_relief",
	"examine": "A long King, folded slightly to fit under the canopy. The steel helmet's been polished and nothing else has. There's a length of lead pipe down one leg, and a pachinko ball going back and forth across his knuckles. When it drops he looks at you as if you did it.",
	"voice": {"pitch": 108.0, "vowels": "iea", "rasp": 0.3, "rate": 0.95}, "voice_pitch": 0.82,
	"weapon": "lead_pipe",
	"loot": {"imperial_kin": 11, "kronos": 1, "lead_pipe": 1},
	"body_description": "Shim, the Kronos King who minded Tengoku in the small hours. There's a steel ball by his hand. It's stopped rolling.",
	"idle_lines": TengokuLines.RELIEF_IDLE, "flush_lines": TengokuLines.RELIEF_FLUSH,
	"ambush_lines": ["Bad luck.", "That's your last ball.", "You had to, didn't you."],
	"taunt_lines": ["Odds aren't good.", "I had a feeling about you.", "Seven years, this is."],
	"haymaker_lines": ["ALL IN!", "THREE SEVENS!"],
	"win_lines": ["Called it.", "Should've stayed in bed."],
	"give_up_lines": ["Quit while you're behind.", "Good. Go. Don't look back, it's unlucky."],
}

var idle_lines: Array[String] = TengokuLines.MINDER_IDLE.duplicate()
var flush_lines: Array[String] = TengokuLines.MINDER_FLUSH.duplicate()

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
	rest_dialogue = "pachinko_minder_resting"
	rest_examine = "%s, off shift, with his helmet in his lap. One foot's still tapping to a tune that's two floors down."
	rest_lines = ["I can still hear it. The music.", "Quiet up here. Don't like it.", "Somebody won. I felt it in the floor."]


## The rota for the step, Bench and then Shim. Null outside a Megablock (a
## preview). Add it to the tree once it's been listened to.
static func on_the_door(parlour: TengokuParlour) -> GuardRota:
	var bench := TengokuMinder.new()
	bench.name = "TengokuMinder"
	var shim := TengokuMinder.new()
	shim.name = "TengokuMinderShim"
	shim.look = KingsLook.guard(1, {"hair": Color(0.1, 0.09, 0.09), "height": 1.11, "build": 1.14, "face": NpcCast.face_for({"seed": 877, "race": "asian", "age": 0.3})})
	GuardCast.recast(shim, RELIEF)
	var rota := PodGuard.take_turns("tengoku", parlour, POST, FACING, [bench, shim] as Array[PodGuard], HOURS.duplicate())
	if rota:
		rota.name = "TengokuRota"
		rota.note_on = "On his way to heaven"
	return rota


func _lurk() -> Vector3:
	_remark_in -= get_physics_process_delta_time()
	if _remark_in <= 0.0 and not is_on_the_way() and not in_conversation and _player_alive() and not _player.get("input_locked"):
		if _flat(_player.global_position - global_position).length() < REMARK_RANGE and _can_see_player():
			_remark_in = randf_range(REMARK_GAP.x, REMARK_GAP.y)
			face_toward(_player, 4.0)
			_say(flush_lines if Tengoku.balls() >= FLUSH else idle_lines)
	return super._lurk()


func _on_died() -> void:
	super._on_died()
	if npc_id == "bench":
		DialogueState.set_flag(DEAD_FLAG)

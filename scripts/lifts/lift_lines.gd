class_name LiftLines
extends RefCounted
## Everybody in the lift hall (LiftCommotion) and what they say. CONVERSATIONS
## are DialogueLibrary's kind.
##
## What they know: the three hab lifts stopped together at ten past four in
## the morning, three nights ago, along with the air from Floor Four, where the
## Mechanicators work them from. What they don't: why. There are a few things
## somebody noticed (a smell down the shafts, men in masks with crates), and
## nobody's put them together. Keep it that way: nobody down here names anyone.
##
## People are specs as NpcCast's, and:
##   "post":  where they stand, in the north side's frame, and "look": at what
##   "acts":  what they do there (Npc.ACTIONS), on and off
##   "hold":  one of those they never stop doing
##   "stays": still comes after the first day
##   "lingers": and after there's a lift running again
##   "spare": left out on the web

const CLERK := {
	"id": "lift_clerk", "name": "Percy Lund", "role": "Lift clerk", "dialogue": "lift_clerk", "faction": "dagbore", "idle": "Idle",
	"face": {"seed": 6101, "race": "caucasian", "age": 0.46},
	"look": {"outfit": ["male_casualsuit03", "shoes03"], "top": Color(0.42, 0.5, 0.42), "hair": Color(0.55, 0.42, 0.3), "height": 0.96, "build": 0.9},
	"voice": {"pitch": 148.0, "vowels": "eia", "rasp": 0.1, "rate": 1.45, "wobble": 0.5},
	"acts": ["explain", "argue", "explain"],
}
const SUPERINTENDENT := {
	"id": "lift_super", "name": "Osgood Fell", "role": "Lift superintendent", "dialogue": "lift_super", "faction": "dagbore", "idle": "Idle",
	"face": {"seed": 6102, "race": "caucasian", "age": 0.68},
	"look": {"outfit": ["male_casualsuit05", "shoes03", "rehmanpolanski_moustache_viking"], "top": Color(0.4, 0.4, 0.46), "hair": Color(0.8, 0.78, 0.75), "height": 0.98, "build": 1.12},
	"voice": {"pitch": 100.0, "vowels": "oau", "rasp": 0.35, "rate": 0.95},
	"acts": ["crouch"], "hold": "crouch",
}

const PEOPLE: Array[Dictionary] = [
	{
		"id": "lift_maud", "name": "Maud Ilkley", "role": "Floor 22 resident", "dialogue": "lift_maud", "idle": "Idle_Hands_On_Hips",
		"face": {"seed": 6110, "race": "caucasian", "age": 0.7},
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(1.0, 0.4, 0.34), "legs": Color(0.42, 0.4, 0.42), "hair": Color(1.2, 1.15, 1.1), "height": 0.91, "build": 0.9, "gear": [["hair_bun", Color(0.5, 0.48, 0.47)], ["scarf", Color(0.2, 0.34, 0.36)]]},
		"voice": {"pitch": 182.0, "vowels": "eao", "rasp": 0.35, "rate": 1.35},
		"post": Vector3(6.2, 0.0, 36.72), "look_at": Vector3(8.4, 0.0, 36.95), "acts": ["argue", "argue", "explain"], "stays": true,
	},
	{
		"id": "lift_jory", "name": "Jory Penn", "role": "Night-shift packer", "dialogue": "lift_jory", "idle": "Idle_Check_Watch",
		"face": {"seed": 6111, "race": "african", "age": 0.24},
		"look": {"outfit": ["male_worksuit01", "shoes02", "jujube_newsboy_cap"], "top": Color(0.5, 0.6, 0.72), "hat": Color(0.35, 0.34, 0.36), "hair": Color(0.3, 0.27, 0.25), "height": 1.0, "build": 0.93, "gear": [["satchel", Color(0.4, 0.26, 0.14)]]},
		"voice": {"pitch": 138.0, "vowels": "aei", "rasp": 0.1, "rate": 1.5},
		"post": Vector3(6.25, 0.0, 35.6), "look_at": Vector3(8.4, 0.0, 36.2), "acts": ["argue", "interact", "talk"],
	},
	{
		"id": "lift_deke", "name": "Deke Rowan", "role": "Pipefitter's mate", "dialogue": "lift_deke", "idle": "Idle",
		"face": {"seed": 6112, "race": "caucasian", "age": 0.4},
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male"], "top": Color(0.75, 0.5, 0.28), "hair": Color(0.5, 0.3, 0.2), "height": 1.02, "build": 1.06, "gear": [["scarf", Color(0.24, 0.26, 0.3)]]},
		"voice": {"pitch": 112.0, "vowels": "oae", "rasp": 0.3, "rate": 1.05},
		"post": Vector3(2.75, 0.0, 41.0), "look_at": Vector3(1.9, 0.0, 40.2), "acts": ["talk", "explain"], "stays": true,
	},
	{
		"id": "lift_tolly", "name": "Tolly", "role": "Floor 9 resident", "dialogue": "lift_tolly", "idle": "Idle_Check_Watch",
		"face": {"seed": 6113, "race": "asian", "age": 0.5},
		"look": {"outfit": ["male_casualsuit01", "shoes03"], "top": Color(0.4, 0.44, 0.5), "hair": Color(0.4, 0.38, 0.36), "height": 0.95, "build": 0.95},
		"voice": {"pitch": 130.0, "vowels": "eoa", "rasp": 0.15, "rate": 1.2},
		"post": Vector3(1.85, 0.0, 40.15), "look_at": Vector3(2.75, 0.0, 41.0), "acts": ["talk", "argue"],
	},
	{
		"id": "lift_brack", "name": "Brack", "role": "Floor 30 resident", "dialogue": "lift_brack", "idle": "Idle_Hands_On_Hips",
		"face": {"seed": 6114, "race": "african", "age": 0.45},
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "toigo_ankle_boots_male"], "top": Color(0.34, 0.36, 0.32), "legs": Color(0.36, 0.34, 0.32), "bald": true, "height": 1.06, "build": 1.14},
		"voice": {"pitch": 92.0, "vowels": "oau", "rasp": 0.5, "rate": 1.0},
		"post": Vector3(0.62, 0.0, 43.05), "look_at": Vector3(0.62, 0.0, 44.4), "acts": [], "stays": true,
	},
	{
		"id": "lift_agnes", "name": "Agnes Coil", "role": "Old woman on a bedroll", "dialogue": "lift_agnes", "idle": "Idle",
		"face": {"seed": 6115, "race": "caucasian", "age": 0.9},
		"look": {"outfit": ["toigo_fisherman_sweater", "joggers", "shoes02"], "top": Color(0.75, 0.65, 0.95), "legs": Color(0.34, 0.32, 0.34), "hair": Color(1.4, 1.35, 1.3), "height": 0.88, "build": 0.84, "gear": [["hair_bun", Color(0.56, 0.56, 0.58)], ["spectacles", Color(0.6, 0.45, 0.2)], ["scarf", Color(0.5, 0.24, 0.3)]]},
		"voice": {"pitch": 172.0, "vowels": "aoe", "rasp": 0.5, "rate": 0.85, "wobble": 0.6},
		"post": Vector3(-6.45, 0.0, 40.25), "look_at": Vector3(-2.0, 0.0, 41.5), "acts": ["sit_ground"], "hold": "sit_ground", "stays": true, "lingers": true,
	},
	{
		"id": "lift_nessa", "name": "Nessa", "role": "Floor 15 resident", "dialogue": "lift_nessa", "idle": "Idle",
		"face": {"seed": 6116, "race": "asian", "age": 0.34},
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "toigo_ankle_boots_male"], "top": Color(0.5, 0.85, 0.8), "legs": Color(0.4, 0.38, 0.36), "hair": Color(0.3, 0.27, 0.25), "height": 0.92, "build": 0.84, "gear": [["hair_bun", Color(0.05, 0.045, 0.045)], ["satchel", Color(0.3, 0.24, 0.2)], ["scarf", Color(0.7, 0.5, 0.2)]]},
		"voice": {"pitch": 190.0, "vowels": "eia", "rasp": 0.05, "rate": 1.15},
		"post": Vector3(4.7, 0.0, 38.6), "look_at": Vector3(8.0, 0.0, 37.0), "acts": ["talk"],
	},
	# Faces in the crowd. They've one thing to say, and they're saying it.
	{"id": "lift_crowd_a", "spare": true, "seed": 771, "post": Vector3(6.2, 0.0, 38.5), "look_at": Vector3(8.4, 0.0, 37.0), "acts": ["argue", "interact"]},
	{"id": "lift_crowd_b", "spare": true, "seed": 812, "post": Vector3(5.2, 0.0, 36.2), "look_at": Vector3(8.4, 0.0, 36.9), "acts": ["argue", "talk"]},
	{"id": "lift_crowd_c", "spare": true, "seed": 853, "post": Vector3(5.1, 0.0, 37.5), "look_at": Vector3(8.4, 0.0, 36.9), "acts": ["argue", "explain"]},
	{"id": "lift_crowd_e", "spare": true, "seed": 935, "post": Vector3(4.15, 0.0, 35.3), "look_at": Vector3(8.4, 0.0, 36.6), "acts": ["argue", "explain"]},
	{"id": "lift_crowd_f", "spare": true, "seed": 977, "post": Vector3(4.1, 0.0, 42.75), "look_at": Vector3(4.3, 0.0, 44.4), "acts": ["interact", "argue"]},
	{"id": "lift_crowd_g", "spare": true, "seed": 1018, "post": Vector3(-1.35, 0.0, 41.6), "look_at": Vector3(0.3, 0.0, 44.0), "acts": ["argue", "talk"]},
	{"id": "lift_crowd_d", "spare": true, "seed": 894, "post": Vector3(-3.75, 0.0, 42.7), "look_at": Vector3(-4.5, 0.0, 44.4), "acts": ["kneel"], "hold": "kneel"},
]

## Said across the hall, in turn: [who, line] each. Each goes round once before
## any's heard again. An exchange with somebody missing isn't started.
const EXCHANGES: Array = [
	[["lift_maud", "Three days! Three days I've been stood here, Percy Lund!"], ["lift_clerk", "You went home for lunch, Mrs Ilkley."], ["lift_maud", "I went to SIT DOWN. I haven't GOT a home, have I? It's on TWENTY-TWO."]],
	[["lift_jory", "Just tell us when. Roughly. What day."], ["lift_clerk", "I don't know."], ["lift_jory", "What MONTH."], ["lift_clerk", "Please read the notice."]],
	[["lift_tolly", "My brother went up by the stairs. Tuesday."], ["lift_deke", "And?"], ["lift_tolly", "And it's Friday."]],
	[["lift_brack", "HELLO? ANYBODY? FLOOR FOUR!"], ["lift_maud", "Give it a rest, love. They can't hear you."], ["lift_brack", "Somebody keeps knocking back."]],
	[["lift_maud", "Who's in charge? I want whoever's in charge."], ["lift_clerk", "Mr Fell's in a meeting."], ["lift_maud", "I can see his FEET."]],
	[["lift_jory", "So we go up through the Kings, then. How bad can it be?"], ["lift_nessa", "And then floor three. They're shooting at each other on three."], ["lift_jory", "...We could go up through them quickly."]],
	[["lift_deke", "My cousin's on shift up there. Nights. He's not been home either."], ["lift_tolly", "They'll be mending it, then."], ["lift_deke", "They'd have said something. You can't stop Mechanicators saying something."]],
	[["lift_nessa", "The cargo lift works. Look at it. It's working NOW."], ["lift_clerk", "The cargo lift isn't for people."], ["lift_nessa", "It's got a MACHINE on it. With a BLANKET."]],
	[["lift_agnes", "It was all three at once. You don't get all three at once."], ["lift_tolly", "It's a fault, Agnes. It said."], ["lift_agnes", "It said stairs exist, as well."]],
	[["lift_jory", "How many of these tickets have you called?"], ["lift_clerk", "Thirty-one."], ["lift_jory", "I've got a ticket. Look at it. Look how many people are in front of me!"]],
	[["lift_maud", "Your sign says Entrapments. There's a whole BLOCK entrapped."], ["lift_clerk", "You have to be inside one for that, madam. There's a form."]],
]

## Said at the glass or the doors by whoever's near, one at a time.
const CRIES: Array[String] = [
	"Open the doors!", "My kids are up there!", "You work for US!", "Get somebody out here!", "There's people up there with no water!",
	"What's wrong with Floor Four? Just say!", "I'm not walking through Kings country for a bath!", "Ring them! Ring them AGAIN!",
]
const AFTER_PA: Array[String] = [
	"It said that YESTERDAY!", "What engineers? WHAT engineers?", "Stairs exist. I'll give them stairs exist.", "A technical matter! I'll give you a technical matter!",
]
## When you first walk into the office, in front of everyone.
const LET_IN: Array = [
	["lift_clerk", "Shut it! Shut it, shut it, SHUT it!"],
	["lift_maud", "How did THEY get in?"],
	["lift_clerk", "They've got an appointment, madam."],
]
const AFTER_KNOCK: Array = [
	["lift_brack", "There. You heard that. Tell me you heard that."],
	["lift_brack", "Four. Always four knocks. Then it stops."],
	["lift_agnes", "That's not pipes, pet. I know pipes."],
	["lift_tolly", "It's pipes. It's pipes. It's just pipes."],
]

const CONVERSATIONS := {
	"lift_clerk": {
		"openings": [{"if": "lift_running", "next": "running"}, {"if": "lift_rumour", "unless": "lift_clerk_asked", "next": "asked_about"}],
		"start": {
			"text": "Lift office. All hab lifts are out of service owing to a technical failure in Floor Four's systems. Engineers have been informed. Please form a... oh, what's the use.",
			"quest": ["get_home", "find_way_up"],
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still no. I'd have said. I'd have sung it.", "No change. I've looked at the board. It's red. It's all red.", "Please don't bang on the glass. Everyone bangs on the glass."],
			"choices_from": "menu",
		},
		"running": {"text": ["One's going. ONE is going! I've told everybody! I've told people I don't even KNOW!", "Lift one, in service. I've had it on the board all day. I keep looking at it.", "Mr Fell's come out of his meeting. He's told everybody he fixed it."]},
		"asked_about": {
			"text": "You've been talking to Deke Rowan. I can tell, it goes across people's faces. I can't discuss Floor Four. I'd LOVE to. I don't know anything.",
			"set": "lift_clerk_asked",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Ticket?",
			"choices": [
				{"text": "What's actually wrong with them?", "next": "wrong"},
				{"text": "When did they stop?", "next": "when"},
				{"text": "Has anybody spoken to Floor Four?", "next": "four"},
				{"text": "The cargo lift's working.", "next": "cargo"},
				{"text": "I need to get to Floor 15.", "next": "up"},
				{"text": "Who's that behind the cabinet?", "next": "fell"},
				{"text": "Let me in. I want to see that board.", "unless": "lift_office_code", "next": "let_in"},
				{"text": "What was that code again?", "if": "lift_office_code", "unless": "lift_office_entered", "next": "code_again"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"wrong": {
			"text": "A technical failure. That's what came down the wire, and that's the last thing that did. I open the doors. I shut the doors. Everything in between is Floor Four: the motors, the brakes, the air, all of it. It's the Mechanicators' deck. I've never been up there. You don't just GO up there.",
			"choices_from": "menu",
		},
		"when": {
			"text": "The middle of the night, three nights ago. All three lifts, in the same second. I was looking at the board. It didn't flicker, it just went red from the top down. And then the fan stopped. I'd never heard it stop. I didn't know it was a noise until it wasn't.",
			"set": "lift_when",
			"choices_from": "menu",
		},
		"four": {
			"text": "There's a speaking line. It rings. Somebody picked it up, the first night. I said, Floor Four, this is ground, what's your fault? And there was breathing. Nobody said anything. I've taken it off the hook now. I didn't like how it rang.",
			"set": "lift_line",
			"choices_from": "menu",
		},
		"cargo": {
			"text": "It's on Dagbore's own circuit. It goes to the bonded store and it comes back. There's a plant run above that, as far as Floor Four, for machinery. Hardly ever used, and it's been stuck since the same night. I don't run any of it. It weighs you, and if you're alive it won't shut the gate. Somebody tried being in a crate. It knew.",
			"choices_from": "menu",
		},
		"up": {
			"text": "Then it's stairs, and there's only one that isn't bricked up. Out of here, left round the concourse, the stair hall off the east side. That's the first floor. After that it's the Kings' floor, and after that they're shooting. I'm not supposed to say shooting. There's a leaflet.",
			"quest": ["get_home", "find_way_up"],
			"choices_from": "menu",
		},
		"let_in": {
			"text": "I can't open the door. If I open it for you, Mrs Ilkley's in here, and then it's all of them. It's a Digi-Lock. It's the only thing in this building that works.",
			"choices": [
				{"text": "You picked up that line and somebody was breathing. Don't you want to know who?", "if": "lift_line", "next": "code"},
				{"text": "Fair enough.", "next": "menu"},
			],
		},
		"code": {
			"text": "...Everybody else who comes to this window asks me when. It's nought, four, one, nought. I changed it the morning after. I wanted something I wouldn't forget. Don't let her see you press it, and shut it BEHIND you.",
			"set": "lift_office_code",
			"choices_from": "menu",
		},
		"code_again": {
			"text": "Ten past four in the morning. That's when they stopped. Please don't say it so loud.",
			"choices_from": "menu",
		},
		"fell": {
			"text": "There's nobody behind the cabinet. That's Mr Fell, the superintendent, and he's in a meeting. He's been in it since Tuesday.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Doors and enquiries. I'd nearly finished my probation. I was so close.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Mind how you go. NEXT. No, not you, madam."},
	},
	"lift_super": {
		"start": {
			"text": "Shh! I'm not here. If I'm not here they can't ask me. Go and ask Percy, he's paid to be asked.",
			"choices": [
				{"text": "What happened up there?", "next": "what"},
				{"text": "What are you going to do about it?", "next": "do"},
				{"text": "Who are you?", "next": "who"},
				{"text": "You're in a meeting. Got it.", "next": "bye"},
			],
		},
		"what": {
			"text": "I put in for a fitter. Dagbore say it's Floor Four's. Floor Four say nothing. So I sent a boy up with a note, and then I sent another boy up to find the first boy. I'm not sending any more boys.",
			"set": "lift_boys",
			"next": "start_menu",
		},
		"do": {"text": "This. I'm doing this. It's been working very well.", "next": "start_menu"},
		"who": {"text": "{name}. Superintendent of Lifts. It was ceremonial.", "intro": true, "next": "start_menu"},
		"start_menu": {
			"text": "Is that woman still out there?",
			"choices": [
				{"text": "What happened up there?", "next": "what"},
				{"text": "What are you going to do about it?", "next": "do"},
				{"text": "Yes.", "next": "bye"},
			],
		},
		"bye": {"text": "Then you haven't seen me."},
	},
	"lift_maud": {
		"start": {
			"text": "You're pushing in. There's a queue. I AM the queue.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["He's still in there. I can wait. I've buried two husbands, I know about waiting.", "Three days and not so much as a chair.", "You see him? Behind the glass? He's SWEATING. Good."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "What's going on?", "next": "what"},
				{"text": "Why not take the stairs?", "next": "stairs"},
				{"text": "Who's upstairs waiting for you?", "next": "waiting"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Good luck.", "next": "bye"},
			],
		},
		"what": {
			"text": "The lifts are off, all three, and nobody'll say why. A technical failure! When my knee goes, that's a technical failure. I still know which KNEE.",
			"quest": ["get_home", "find_way_up"],
			"choices_from": "menu",
		},
		"stairs": {
			"text": "Through the Kings, you mean? They wanted twenty Kin off Mr Abara for looking at a landing. And then it's floor three, and that's two lots of idiots with guns, and then it's FOUR, and there's no stair past four anyone'll tell you about. At my age! No. I'll stay and shout.",
			"choices_from": "menu",
		},
		"waiting": {
			"text": "Nobody. A kettle. It's MY kettle.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Floor twenty-two, window side. You can see the top of the fog. I'd like to see it again before I'm dead.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "I don't need luck. I need a brick."},
	},
	"lift_jory": {
		"start": {
			"text": "Have you got a ticket? I've got one. He's hardly started, and I'm thousands back. I tried working out how long that is, and I wish I hadn't.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still waiting. Still thousands in front of me. I could cry.", "Shift starts in an hour. On the eleventh floor. I've told them I'm nearly there."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "You're going to climb it, aren't you? You've got the look.",
			"choices": [
				{"text": "Is there another way up?", "next": "way"},
				{"text": "Come with me, then.", "next": "come"},
				{"text": "What have you heard about Floor Four?", "next": "four"},
				{"text": "Who are you?", "next": "who"},
				{"text": "See you up there.", "next": "bye"},
			],
		},
		"way": {
			"text": "Stair hall, off the east concourse. It's the only one they never bricked. Gets you to the gallery. Then there's the Kings' stair, and they don't mind you going up it. It's more what you've got on you by the top.",
			"quest": ["get_home", "find_way_up"],
			"choices_from": "menu",
		},
		"come": {
			"text": "I was going to! I got as far as the gallery. There was a fella on the next flight with a pipe, and he said good evening. That's all he said. I've thought about how he said it ever since.",
			"choices_from": "menu",
		},
		"four": {
			"text": "Nothing. That's what I've heard. You always used to hear them, in the shaft. Singing, some nights. You'd go past four with the doors shut and there'd be a bit of a song and it'd be gone. Talk to Deke, by the lifts. His cousin's one of them.",
			"set": "lift_ask_deke",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I put lids on things. Eleventh floor, nights. There'll be a lot of things up there by now with no lids on.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Somebody should. Tell them I'm nearly there."},
	},
	"lift_deke": {
		"openings": [{"if": "lift_rumour", "next": "since"}],
		"start": {
			"text": "Don't bother with the button. There's nobody on the other end of it.",
			"choices_from": "menu",
		},
		"since": {
			"text": ["I shouldn't have said all that. I keep saying it, though. It's better out.", "You heard anything? No. Nor me.", "If you go up that way, and you see a lad with a burnt eyebrow, tell him his tea's cold."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Nobody on Floor Four, you mean?", "next": "rumour", "unless": "lift_rumour"},
				{"text": "Tell me again about Floor Four.", "next": "rumour_again", "if": "lift_rumour"},
				{"text": "What's a Mechanicator?", "next": "mech"},
				{"text": "What do you think it was?", "next": "think", "if": "lift_rumour"},
				{"text": "There's a smell in the shaft. Sweet.", "next": "smell", "if": ["lift_smell", "lift_rumour"]},
				{"text": "An old woman saw crates go up there.", "next": "crates", "if": ["lift_crates", "lift_rumour"]},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll see you.", "next": "bye"},
			],
		},
		"rumour": {
			"text": "Keep your voice down. They're saying something terrible happened to them. The Mechanicators. Not a fault, something that happened TO them. They've not got hold of the lifts any more, because there's nobody there to have hold of them.",
			"next": "rumour_two",
		},
		"rumour_two": {
			"text": "My cousin Corrin's on nights up there. There's a whole crew of them on that deck. I've had no word, his girl's had no word. And Dagbore say 'technical failure' and won't look at you when they say it.",
			"choices": [
				{"text": "I'm heading up. I'll keep an eye out.", "next": "promise", "set": ["lift_rumour", "lift_promise"], "do": "lift_note"},
				{"text": "It's only a rumour.", "next": "only", "set": "lift_rumour", "do": "lift_note"},
			],
		},
		"promise": {
			"text": "Would you? He's got one eyebrow. There was a valve. ...If it's bad, just tell me it's bad.",
			"choices_from": "menu",
		},
		"only": {
			"text": "Aye. That's what I've been telling his girl.",
			"choices_from": "menu",
		},
		"rumour_again": {
			"text": "Something happened to the Mechanicators. All of them, the one night. The lifts stopped, the fan stopped, and nobody's come down. That's all anybody's got. The rest is people frightening each other.",
			"choices_from": "menu",
		},
		"mech": {
			"text": "Them that keep the block going. They've had the plant deck since before my dad. Lifts, air, water, the lot goes through Four. Bit odd. They oil a thing and say sorry to it. But I've never known them leave a thing broken. Not overnight.",
			"choices_from": "menu",
		},
		"think": {
			"text": "I thought fire. But you'd smell a fire. Then I thought a raid, only the Kings don't want it and the lot on Three can't get at it. So I've run out of things that go wrong, and I'm on to things somebody does.",
			"choices_from": "menu",
		},
		"smell": {
			"text": "Like pear drops. Aye. I've fitted pipe all my life and I can tell you what's in one with my eyes shut. That isn't oil and it isn't coolant. It's not anything of THEIRS.",
			"choices_from": "menu",
		},
		"crates": {
			"text": "Agnes told you that? She told me as well. I said she'd dreamt it. ...Nobody takes masks up to Four. They've got masks. They MAKE the masks.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I hold the other end of pipes.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Mind the third one. There's no car behind it."},
	},
	"lift_tolly": {
		"start": {
			"text": "It's just a fault. They'll have it going by tonight. That's what I said on Wednesday, and I'm standing by it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Tonight. I've a feeling.", "It'll be a fuse. You'll see. Three fuses."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Hm?",
			"choices": [
				{"text": "What if it isn't a fault?", "next": "isnt"},
				{"text": "Your brother went up the stairs?", "next": "brother"},
				{"text": "What was the knocking?", "next": "knock"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Bye, then.", "next": "bye"},
			],
		},
		"isnt": {
			"text": "Then the air's off as well, isn't it? It comes down from the same place. I've been breathing through my nose, to make it last. So it's a fault. I'd like it to be a fault.",
			"choices_from": "menu",
		},
		"brother": {
			"text": "Tuesday. He said he'd be half an hour. He's got my flask. He'll have stopped somewhere. He stops and talks to people.",
			"choices_from": "menu",
		},
		"knock": {"text": "Pipes.", "choices_from": "menu"},
		"who": {"text": "{name}. Floor nine. We've a balcony. It faces another balcony.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Tonight! You watch!"},
	},
	"lift_brack": {
		"start": {
			"text": "Ssh. I'm listening. I knock four, and I wait. And sometimes I get four back.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Hold on. ...No. Nothing that time.", "It's further up than it was. Or I'm going deaf."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Be quick. I don't want to miss it.",
			"choices": [
				{"text": "Who's knocking?", "next": "who_knocks"},
				{"text": "Is somebody stuck in a lift?", "next": "stuck"},
				{"text": "Who opened number three?", "next": "three"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Keep at it.", "next": "bye"},
			],
		},
		"who_knocks": {
			"text": "Somebody who can count to four. First night I thought, rescue. Now I've noticed they don't ever start it. They only do it back. Like a thing that's been taught.",
			"set": "lift_knock",
			"choices_from": "menu",
		},
		"stuck": {
			"text": "Car two's empty, you can see it is. Somebody's case and no somebody. Three's not there at all. It was at the top when it stopped, they reckon. One won't open. I've put my ear on it. It's warm.",
			"choices_from": "menu",
		},
		"three": {
			"text": "Me. With a bar. I thought I'd climb the cables. Then I got the doors open, and I had a sniff, and I thought I'd not.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Thirtieth. I carry things for people. It's harder when it's stairs.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "One. Two. Three. Four."},
	},
	"lift_agnes": {
		"openings": [{"if": "lift_running", "next": "running"}],
		"running": {"text": ["There, now. Doors open, doors shut. I've seen four people I know and one I owe money.", "It sounds different, pet. Not worse. It used to hum when it went by Four."]},
		"start": {
			"text": "Sit down if you're stopping. You're making the place look untidy.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back again. You've a kind face. Bit dirty.", "They've turned the heating off as well. I expect that's technical."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "I'm not going anywhere, pet.",
			"choices": [
				{"text": "How long have you been here?", "next": "long"},
				{"text": "Did you see anything odd before it happened?", "next": "odd", "unless": "lift_crates"},
				{"text": "Tell me about those crates again.", "next": "crates_again", "if": "lift_crates"},
				{"text": "It smells sweet by the doors.", "next": "smell", "if": "lift_smell"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Keep warm.", "next": "bye"},
			],
		},
		"long": {
			"text": "Since before it stopped. I like to come and watch the doors. You see everybody you know if you sit by a lift long enough. Nobody's come out since, of course. I've rather run out.",
			"choices_from": "menu",
		},
		"odd": {
			"text": "The day before, there were some men. Five or six, clean boots. They had masks on, hung round their necks, and they'd a lot of crates. They took them up in number three. It stopped at Four. I watched the lamp. Nobody gets off at Four.",
			"next": "odd_two",
		},
		"odd_two": {
			"text": "There wasn't a name on them. On the crates. I looked, because I like a label. They'd been scraped. And they came down with the masks ON. One of them held the door for me. Lovely manners.",
			"choices": [
				{"text": "Did you tell anybody?", "next": "tell", "set": "lift_crates", "do": "lift_note"},
				{"text": "It was probably a delivery.", "next": "delivery", "set": "lift_crates", "do": "lift_note"},
			],
		},
		"tell": {
			"text": "I told the boy in the office. He wrote it on a slip, and put it on the pile with the others. Did you see the pile?",
			"choices_from": "menu",
		},
		"delivery": {
			"text": "I expect so, pet. I just wondered who'd sent for it.",
			"choices_from": "menu",
		},
		"crates_again": {
			"text": "Five or six men, with masks, and crates with the names scraped off. Up to Four, the day before. And down again without the crates. That's all it was. It was only odd after.",
			"choices_from": "menu",
		},
		"smell": {
			"text": "Like the sweet shop, when I was little. I thought it was nice, the first night. I moved my blanket back after, and I couldn't tell you why.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I worked in the laundry till my hands went. I've smelt everything that comes off a person, and I've never smelt that.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "You too, pet. Don't stand near the doors."},
	},
	"lift_nessa": {
		"start": {
			"text": "Are you trying to get up to fifteen as well? I thought I knew you. You're from along our landing.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["I keep thinking I'll just go. And then I think about the third floor.", "If you get there, knock at ours, along from yours. Tell them I'm fine. Say I look fine."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Have they said anything?",
			"choices": [
				{"text": "Have you heard from fifteen?", "next": "fifteen"},
				{"text": "I'm going to climb.", "next": "climb"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll let you know.", "next": "bye"},
			],
		},
		"fifteen": {
			"text": "Not since it stopped. Before that it was all right. The water was on. Somebody was frying something. I only came down for bread. It's still in my bag, it's gone hard.",
			"choices_from": "menu",
		},
		"climb": {
			"text": "They all know whose stairs they are except us, don't they? You step on the wrong one, and you're somebody's. Keep to the wall. Don't look at their signs. That's what my mum says, and she's never been.",
			"quest": ["get_home", "find_way_up"],
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. From along your landing. You had our parcel once.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Please. Even if it's nothing."},
	},
}

## The journal's entry, as much of it as has been heard: flag -> what it adds.
const NOTES := {
	"lift_rumour": "They're saying something terrible happened to the Mechanicators on Floor 4, who work the lifts, and that's why nobody's got control of them any more. Deke Rowan's cousin Corrin is one of them. Nobody's had a word from any of them since ten past four in the morning, three nights ago. Dagbore call it a technical failure.",
	"lift_promise": "I told Deke I'd look out for Corrin. One eyebrow.",
	"lift_crates": "Agnes Coil, by the lifts, saw five or six men take crates up to Floor 4 the day before. They had masks, and the names had been scraped off.",
	"lift_log": "The lift office's night log has crates going up in lift 3 the night before, by arrangement. Four men in masks. The sender's name had been scraped off. The superintendent asked, and was told it was paid for.",
	"lift_line_heard": "I listened on the speaking line to Floor 4. It's open. Something turning over that won't catch, and then four knocks, right by the mouthpiece.",
	"lift_smell": "There's a smell coming down the shaft. Sweet, like fruit on the turn.",
}


static func journal_text() -> String:
	var parts: Array[String] = []
	for flag: String in NOTES:
		if DialogueState.has_flag(flag):
			parts.append(NOTES[flag])
	return "\n\n".join(parts)

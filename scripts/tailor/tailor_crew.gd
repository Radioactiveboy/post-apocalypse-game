class_name TailorCrew
extends Node3D
## The people who sew for Kasuga the tailor and live over the shop: five at
## the machines (TailorFloor), one at dinner and one asleep up in the loft
## (TailorLoft). Dagbore's inventory has them under "fittings". What they say
## is in CONVERSATIONS, which DialogueLibrary looks in too.
##
## They're only there while the shop's open and you're near enough to see.

## Beyond this from the middle of the shop they aren't drawn or run (m).
const SEEN := 19.0
const REMARK_GAP := Vector2(14.0, 30.0)
const REMARK_REACH := 9.0
const FLAGS_FREE := "tailor_free"

const PEOPLE: Array[Dictionary] = [
	{
		"id": "tailor_sumi", "name": "Sumi Arai", "role": "Machinist", "face": {"seed": 41, "race": "asian", "age": 0.86},
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"], "hair": Color(2.2, 2.2, 2.3), "top": Color(0.42, 0.3, 0.34), "legs": Color(0.2, 0.2, 0.24), "height": 0.88, "build": 0.84, "body": {"slight": 0.5, "old": 0.5}, "gear": [["goggles", Color(0.2, 0.75, 0.85)]]},
		"voice": {"pitch": 172.0, "vowels": "oea", "rasp": 0.3, "rate": 0.8},
		"examine": "Seventy if she's a day, with jeweller's loupes strapped over both eyes and a lamp wired to each. She isn't looking at the needle. She's looking at you, and the seam's still straight.",
		"lines": ["Straight, straight, straight, and turn.", "Who's got my small scissors?", "I can hear that bobbin going. Change it."],
	},
	{
		"id": "tailor_dov", "name": "Dov Perrin", "role": "Machinist", "face": {"seed": 63, "race": "caucasian", "age": 0.52},
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "wdg_scruffy_beard"], "hair": Color(0.5, 0.42, 0.36), "top": Color(0.34, 0.36, 0.34), "legs": Color(0.3, 0.3, 0.28), "height": 1.02, "build": 1.1, "gear": [["headband", Color(0.45, 0.1, 0.1)]]},
		"voice": {"pitch": 98.0, "vowels": "ouo", "rasp": 0.4, "rate": 0.85},
		"examine": "A docker's shoulders folded up behind a sewing machine. He holds the cloth as if it might be somebody's.",
		"lines": ["Sleeve. Sleeve. Sleeve.", "I used to lift things.", "Don't anybody say elevenses."],
	},
	{
		"id": "tailor_hana", "name": "Hana Okabe", "role": "Machinist", "face": {"seed": 77, "race": "asian", "age": 0.42},
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes02"], "hair": Color(0.3, 0.26, 0.3), "top": Color(0.2, 0.42, 0.42), "legs": Color(0.24, 0.24, 0.28), "height": 0.92, "build": 0.86, "body": {"slight": 0.8}, "gear": [["respirator", Color(0.3, 0.3, 0.32)]]},
		"voice": {"pitch": 188.0, "vowels": "iea", "rasp": 0.1, "rate": 1.15},
		"examine": "Quick, thin, and masked against the lint. There's a tally in marker pen up the side of her machine that doesn't match the one on the board.",
		"lines": ["It's missed one. That's one I've sewn and it hasn't counted!", "Lint's up again.", "Mind your thumbs, Dov."],
	},
	{
		"id": "tailor_ilya", "name": "Ilya Venn", "role": "Machinist", "face": {"seed": 85, "race": "caucasian", "age": 0.36},
		"look": {"outfit": ["male_worksuit01", "shoes02", "aethelraed_unraed_cloche_hat"], "hair": Color(0.8, 0.66, 0.5), "top": Color(0.5, 0.46, 0.4), "hat": Color(0.3, 0.12, 0.2), "height": 0.98, "build": 0.88},
		"voice": {"pitch": 128.0, "vowels": "aei", "rasp": 0.15, "rate": 1.2},
		"examine": "The fastest hands in the room, and a plaster on every finger of one of them.",
		"lines": ["Bet you I finish this before the light flickers.", "Is it soup? It smells like soup.", "Somebody's nicked my good chair again."],
	},
	{
		"id": "tailor_rosa", "name": "Rosa Quill", "role": "Machinist", "face": {"seed": 52, "race": "african", "age": 0.6},
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes03"], "hair": Color(0.3, 0.28, 0.28), "top": Color(0.5, 0.36, 0.16), "legs": Color(0.22, 0.24, 0.26), "height": 0.95, "build": 0.95, "gear": [["towel", Color(0.5, 0.48, 0.42)]]},
		"voice": {"pitch": 156.0, "vowels": "aoa", "rasp": 0.25, "rate": 0.95},
		"examine": "She hums while she works, always the same four bars. The others have stopped hearing it. Two of them are humming it too.",
		"lines": ["Mm, mm-mm, mm.", "Rice is on at six. Whoever's last washes up.", "Shoulders down, everybody. Down."],
	},
	{
		"id": "tailor_yun", "name": "Yun Castell", "role": "Presser", "face": {"seed": 34, "race": "asian", "age": 0.48},
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes02"], "hair": Color(0.24, 0.22, 0.26), "top": Color(0.45, 0.42, 0.38), "legs": Color(0.3, 0.26, 0.24), "height": 0.96, "build": 0.94},
		"voice": {"pitch": 140.0, "vowels": "aue", "rasp": 0.2, "rate": 1.0},
		"examine": "Off shift for exactly as long as it takes to eat a bowl of noodles, and making it last.",
		"lines": ["Nearly tea. Nearly tea.", "Keep it down. Teodor's asleep.", "Whose socks are on the line?"],
	},
	{
		"id": "tailor_teodor", "name": "Teodor Bask", "role": "Asleep", "face": {"seed": 19, "race": "caucasian", "age": 0.58},
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "wdg_scruffy_beard"], "hair": Color(0.4, 0.38, 0.36), "top": Color(0.28, 0.32, 0.4), "legs": Color(0.3, 0.3, 0.3), "height": 0.97, "build": 1.0},
	},
]

## In DialogueLibrary's format.
const CONVERSATIONS := {
	"tailor_sumi": {
		"start": {"text": "Sumi Arai. Don't lean on the bench, it's all one bench. You lean here, Hana's hem goes in Rosa's.", "intro": true, "choices_from": "menu"},
		"again": {"text": ["You're in my light. I've four of them, and you're in all of them.", "Yes, love? Talk while I sew. I can't stop, but I can listen."], "choices_from": "menu"},
		"menu": {"text": "Anything else? I'm on sleeves.", "choices": [
			{"text": "How long have you worked here?", "next": "long"},
			{"text": "What are you making?", "unless": FLAGS_FREE, "next": "quota"},
			{"text": "What are you making?", "if": FLAGS_FREE, "next": "ours"},
			{"text": "I'll leave you to it.", "next": "bye"},
		]},
		"long": {"text": "Since Orie's mother. I taught Orie buttonholes. She'll tell you she taught herself, and she'll tell you with me sat right behind her.", "choices_from": "menu"},
		"quota": {"text": "Overalls. Piles of them, for Dagbore, against what the shop owes. And every shift the interest comes to a bit more than we made. You needn't check it. I had Ilya check it.", "choices_from": "menu"},
		"ours": {"text": "A coat. One coat, for one person, who's coming in to try it on. I'd forgotten they had arms in them.", "choices_from": "menu"},
		"bye": {"text": ["Mind the cable.", "Pick your feet up. There's pins."]},
	},
	"tailor_dov": {
		"start": {"text": "Dov. Perrin. I'm not from here, I'm from Dock 7. I came in to have a pocket fixed and the gate shut.", "intro": true, "choices_from": "menu"},
		"again": {"text": ["Hello again. Can you hold this? No. Best not.", "Thought you were Dagbore. You walk heavier than them."], "choices_from": "menu"},
		"menu": {"text": "What?", "choices": [
			{"text": "You were a customer?", "next": "customer"},
			{"text": "Couldn't you break the gate?", "unless": FLAGS_FREE, "next": "break"},
			{"text": "The gate's open. Why are you still here?", "if": FLAGS_FREE, "next": "stay"},
			{"text": "See you.", "next": "bye"},
		]},
		"customer": {"text": "I was in the shop when they did the inventory. They count what's in the shop. I said I'm with a pocket. They put me down as one.", "choices_from": "menu"},
		"break": {"text": "I could. Then they'd charge her for the gate. We talked about it. We had a vote. I was the only one who wanted to, and I'm the only one who could, so.", "choices_from": "menu"},
		"stay": {"text": "I went out. I walked round the fountain. Then I thought, nobody's turned the collar on that grey one. So I came back and I turned it.", "choices_from": "menu"},
		"bye": {"text": ["Right.", "Sleeves don't sew themselves. I've waited."]},
	},
	"tailor_hana": {
		"start": {"text": "Hana Okabe. If you're here about the count, it's wrong. If you're not here about the count, it's still wrong.", "intro": true, "choices_from": "menu"},
		"again": {"text": ["Don't talk to me, I'll lose count.", "Quick, then. I'm between bobbins."], "choices_from": "menu"},
		"menu": {"text": "Go on.", "choices": [
			{"text": "What's wrong with the count?", "unless": FLAGS_FREE, "next": "count"},
			{"text": "The board's changed.", "if": FLAGS_FREE, "next": "board"},
			{"text": "What's it like living upstairs?", "next": "upstairs"},
			{"text": "I'll let you count.", "next": "bye"},
		]},
		"count": {"text": "The board drops one in every fifty. I thought it was a fault. Then I timed it. A fault doesn't stop for lunch when their clerk does.", "choices_from": "menu"},
		"board": {"text": "I rewired it. It still counts, but it only counts for us. It's very rude if you hold the reset button. Please don't, Sumi reads it out.", "choices_from": "menu"},
		"upstairs": {"text": "Six bunks, one ring to cook on and one window that isn't a window. Ilya snores. Dov prays. Rosa hums. I've a pair of earplugs I made out of shoulder pad.", "choices_from": "menu"},
		"bye": {"text": ["And that's... oh, for pity's sake. I've lost it.", "Shut the gate. There's a draught, and it moves the lint."]},
	},
	"tailor_ilya": {
		"start": {"text": "Ilya Venn. Fastest zip on the west side. That's a real thing, there's a certificate. I made the certificate.", "intro": true, "choices_from": "menu"},
		"again": {"text": ["Time me. Go on. Oh, you've put me off.", "You're back! Did you bring food? People always say they will."], "choices_from": "menu"},
		"menu": {"text": "Ask me something. It's this or zips.", "choices": [
			{"text": "What happened to your fingers?", "next": "fingers"},
			{"text": "Do they pay you?", "unless": FLAGS_FREE, "next": "pay"},
			{"text": "Do you get paid now?", "if": FLAGS_FREE, "next": "paid"},
			{"text": "Back to your zips.", "next": "bye"},
		]},
		"fingers": {"text": "The machine did. Once each. It learns where they are, and then it leaves them alone. We've an understanding, me and seven.", "choices_from": "menu"},
		"pay": {"text": "Two hundredths a piece. Then there's thread, needles, light, and the hire of the stool. Last month I came out owing them for the stool.", "choices_from": "menu"},
		"paid": {"text": "Orie splits the tin on the table every night, even shares, even hers. First time, I counted mine and there was a button in it. I'm keeping the button.", "choices_from": "menu"},
		"bye": {"text": ["Zip!", "Next time, dumplings. I'm only saying."]},
	},
	"tailor_rosa": {
		"start": {"text": "Mm, mm. Oh! Rosa. Rosa Quill. I do collars, and I do the rice.", "intro": true, "choices_from": "menu"},
		"again": {"text": ["Mm-mm. Hello, you.", "Sit down, if you can find one. No? Lean, then."], "choices_from": "menu"},
		"menu": {"text": "Mm?", "choices": [
			{"text": "What's that you're humming?", "next": "tune"},
			{"text": "Who looks after everyone?", "next": "after"},
			{"text": "Carry on.", "next": "bye"},
		]},
		"tune": {"text": "It's off the wall screen, an advert for floor wax. It's the only thing it plays. It's got a middle bit, I'm sure of it, but they cut it for time.", "choices_from": "menu"},
		"after": {"text": "Sumi does the telling off, Orie does the worrying, and I do the rice. Nobody's gone up those stairs hungry yet. Thin, some nights. Not hungry.", "choices_from": "menu"},
		"bye": {"text": ["Mm-mm, mm.", "Come at six. There's always one bowl over."]},
	},
	"tailor_yun": {
		"start": {"text": "Shh. He's on nights. I'm Yun. I do the pressing, and this is my dinner, and it's nine minutes long.", "intro": true, "choices_from": "menu"},
		"again": {"text": ["Six minutes. Be interesting.", "Shoes off next time. This is somebody's bedroom. It's everybody's."], "choices_from": "menu"},
		"menu": {"text": "Quietly.", "choices": [
			{"text": "You all live up here?", "next": "live"},
			{"text": "Who has which bunk?", "next": "bunks"},
			{"text": "Enjoy your noodles.", "next": "bye"},
		]},
		"live": {"text": "Eight of us and six bunks, so it goes by shifts. They're never cold, I'll say that. You get in and it's still warm from somebody, and you learn who.", "choices_from": "menu"},
		"bunks": {"text": "Pink light's Ilya, he says it's red. Blue's Hana's, with the earplugs. The green one's whoever's worst that week. We don't say why. You just find your pillow's been moved into it.", "choices_from": "menu"},
		"bye": {"text": ["Four minutes.", "Mind the third step. It isn't fixed. It's just used to us."]},
	},
}

var shop: KasugaTailor
var hands := {}

var _next := 6.0
var _check := 0.0
var _here := true


func _ready() -> void:
	for spec in PEOPLE:
		_add(spec)
	for i in TailorFloor.STATIONS.size():
		var who: String = TailorFloor.STATIONS[i]
		if who != "":
			(hands[who] as TailorHand).sew(TailorFloor.seat(i), TailorFloor.needle(i), i * 0.37)
	var eater := hands["tailor_yun"] as TailorHand
	eater.position = TailorLoft.EATER
	eater.model.snap_facing(global_basis * (TailorLoft.TABLE - TailorLoft.EATER).normalized())
	eater.play_action("eat")
	(hands["tailor_teodor"] as TailorHand).lie(TailorLoft.sleeper_head())


func _add(spec: Dictionary) -> void:
	var hand := TailorHand.new()
	hand.name = String(spec["name"]).to_pascal_case()
	hand.npc_id = spec["id"]
	hand.display_name = spec["name"]
	hand.role = spec["role"]
	hand.dialogue_id = spec["id"] if CONVERSATIONS.has(spec["id"]) else ""
	hand.idle = "Idle"
	hand.voice = spec.get("voice", {})
	hand.examine = spec.get("examine", "")
	hand.lines = spec.get("lines", [])
	var look := (spec["look"] as Dictionary).duplicate(true)
	look["face"] = NpcCast.face_for(spec["face"])
	hand.look = look
	hand.anchored = true
	if spec["id"] == "tailor_teodor":
		hand.position = TailorLoft.sleeper_feet()
	add_child(hand)
	# (Which way they face is worked out in the world's directions.)
	hand.global_rotation = Vector3.ZERO
	hands[spec["id"]] = hand


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.4
		_show_if_near()
	if not _here:
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = randf_range(REMARK_GAP.x, REMARK_GAP.y)
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	var near: Array = hands.values().filter(func(hand: TailorHand) -> bool:
		return player != null and hand.global_position.distance_to(player.global_position) < REMARK_REACH and absf(hand.global_position.y - player.global_position.y) < 2.0)
	near.shuffle()
	for hand: TailorHand in near:
		if hand.remark():
			return


func _show_if_near() -> void:
	var camera := get_viewport().get_camera_3d()
	var near := camera != null and camera.global_position.distance_to(to_global(Vector3(0.0, 2.0, 4.0))) < SEEN
	var here := near and shop.hours.is_open
	if here == _here:
		return
	_here = here
	for hand: TailorHand in hands.values():
		hand.visible = here
		hand.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED

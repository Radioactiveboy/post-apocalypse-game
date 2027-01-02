class_name HomeCall
extends RefCounted
## Ringing home: Mum and Dad, on Floor 15 (PhoneScreen plays it). They've
## something to show the survivor and won't say what over a line that's
## listened to, and what it is isn't decided anywhere here: keep it that way
## until Kai writes it. All the words are placeholders for him to change.
##
## NODES work like DialogueLibrary's: "who" says "text", then "choices" or
## "next", or the line goes dead. Besides: "mood" is how they look
## (CharacterFace.MOODS); "lost" has the line go, so what's said has to be
## found again with the dial. "ways" picks where to go next by flags.

const MUM := "mum"
const DAD := "dad"
const NAMES := {MUM: "MUM", DAD: "DAD"}
const VOICES := {
	MUM: {"pitch": 188.0, "vowels": "aeo", "rasp": 0.3, "rate": 1.05, "wobble": 0.65},
	DAD: {"pitch": 102.0, "vowels": "oau", "rasp": 0.5, "rate": 0.88, "wobble": 0.3},
}
## They've said what they had to, the first time.
const CALLED := "home_called"
## They picked up, and it was cut short.
const CUT_OFF := "home_cut_off"
const LIFT := "home_told_lift"
const COLD := "home_told_cold"
## Flag -> the flag that says it's been talked about. Any that hasn't been has
## them ringing the phones on the stairs (PayPhones).
const NEWS := {"lift_running": LIFT, "lift_power_heating": COLD}

const NODES := {
	# --- The first time -----------------------------------------------------------
	"hello": {
		"who": MUM, "mood": "scared",
		"text": "Hello? Hello, who is it? Say something, or I'm putting it down.",
		"choices": [
			{"text": "Mum. It's me.", "next": "its_me"},
			{"text": "(Say nothing.)", "next": "breathing"},
		],
	},
	"breathing": {
		"who": MUM, "mood": "scared",
		"text": "I can hear you breathing. ...Is that you? Please. Is it you?",
		"choices": [{"text": "It's me, Mum. I'm here.", "next": "its_me"}],
	},
	"its_me": {
		"who": MUM, "mood": "hurting", "set": [CUT_OFF],
		"text": "Oh, thank goodness. Oh, love. Come here, come and listen, quick, it's our kid! Eleven times I rang you. ELEVEN. It just kept ringing.",
		"next": "dad_on",
	},
	"dad_on": {
		"who": DAD, "mood": "scared",
		"text": "Let me hear. ...That's you. That's you all right. Are you hurt?",
		"choices": [
			{"text": "I'm fine. My handset's dead. I'm on a pay phone.", "next": "where"},
			{"text": "Four days on the line and not a word. What's wrong, Dad?", "next": "where"},
		],
	},
	"where": {
		"who": DAD, "mood": "stern",
		"text": "Where are you? Are you in the block?",
		"ways": [["lift_running", "lift_late"]],
		"next": "where_2",
	},
	"where_2": {
		"who": MUM, "mood": "scared",
		"text": "If you're in the block you'll have seen. The lifts stopped. Three nights ago, ten past four in the morning, all of them, and the air went with them.",
		"choices": [
			{"text": "I know. I'm on the stairs, under the first floor.", "next": "stairs", "set": ["home_on_stairs"]},
			{"text": "What do you mean, all of them?", "next": "all_of_them"},
		],
	},
	"all_of_them": {
		"who": DAD, "mood": "stern",
		"text": "All three. Nobody's come to mend them and nobody's coming. It's the stairs or it's nothing.",
		"next": "stairs",
	},
	"stairs": {
		"who": MUM, "mood": "scared",
		"text": "Fifteen floors. On FOOT. You can't walk about in here any more, love, it isn't safe. It isn't like it was when you left.",
		"next": "stairs_2",
	},
	"stairs_2": {
		"who": DAD, "mood": "stern",
		"text": "They're not stairs now, they're other people's front doors. It's Kings on two. Past that we don't know who's got what. We lie here and listen to it come up the shaft.",
		"next": "neighbour",
	},
	"neighbour": {
		"who": MUM, "mood": "hurting",
		"text": "Halloran next door went down for water, the first night. Only as far as ten. His tea's still on the side.",
		"choices": [
			{"text": "I can look after myself.", "next": "handle"},
			{"text": "Then I'll wait down here till they're mended.", "next": "wait"},
			{"text": "I'm scared too.", "next": "scared"},
		],
	},
	"handle": {
		"who": DAD, "mood": "calm",
		"text": "I know you can. I taught you. That isn't the same as me sitting up here thinking about it.",
		"next": "vital",
	},
	"wait": {
		"who": MUM, "mood": "scared",
		"text": "No. No, you can't. That's what I'm telling you. You can't wait.",
		"next": "vital",
	},
	"scared": {
		"who": DAD, "mood": "calm",
		"text": "Good. Stay that way. It's them who aren't that don't come back.",
		"next": "vital",
	},
	"vital": {
		"who": MUM, "mood": "hurting",
		"text": "Any other night I'd tell you to find a room with a lock on it and stop there. I'd BEG you. But you've got to come home. You've got to, and it's got to be soon.",
		"next": "show_you",
	},
	"show_you": {
		"who": DAD, "mood": "stern",
		"text": "There's something up here we have to show you.",
		"choices": [
			{"text": "Show me what?", "next": "not_here"},
			{"text": "Is one of you ill?", "next": "ill"},
			{"text": "Just tell me. Tell me now.", "next": "not_here"},
		],
	},
	"ill": {
		"who": MUM, "mood": "hurting",
		"text": "No. No, we're all right, it isn't that. I've half wished it was. I'd know what to do with ill.",
		"next": "not_here",
	},
	"not_here": {
		"who": DAD, "mood": "scared",
		"text": "Not on this. They listen. It says so on the box, they're not even shy about it.",
		"next": "lost",
	},
	"lost": {
		"who": DAD, "mood": "stern", "lost": true,
		"text": "We should have shown you before now. We kept waiting for a good day to do it. You have to see it with your own eyes, and you have to see it before anybody else does.",
		"choices": [
			{"text": "Who else is looking for it?", "next": "who_else"},
			{"text": "Am I in trouble?", "next": "trouble"},
		],
	},
	"who_else": {
		"who": DAD, "mood": "scared",
		"text": "I don't know that anybody is. I don't know that they aren't. That's three nights I've sat facing the door.",
		"next": "promise",
	},
	"trouble": {
		"who": MUM, "mood": "hurting",
		"text": "You've not done anything wrong. You never have. You remember that, whatever you hear. You've not done ANYTHING.",
		"next": "promise",
	},
	"promise": {
		"who": MUM, "mood": "hurting",
		"text": "Promise me you're coming. Say it so I can hear it.",
		"choices": [
			{"text": "I promise. I'm coming home.", "next": "promised", "set": ["home_promised"]},
			{"text": "I'll get as far as I can.", "next": "hedged"},
		],
	},
	"promised": {
		"who": MUM, "mood": "friendly",
		"text": "That's it. That's all I wanted. I'll leave the lamp on.",
		"next": "advice",
	},
	"hedged": {
		"who": MUM, "mood": "hurting",
		"text": "That's what Halloran said. ...I'll leave the lamp on. You'll see it from the gallery.",
		"next": "advice",
	},
	"advice": {
		"who": DAD, "mood": "stern", "set": [CALLED],
		"text": "Go up quiet. If they want paying, pay them. Don't be proud. And ring us, any time you pass one of these that works. Just so your mum can hear-",
	},
	# The lift was already mended by the time they first spoke.
	"lift_late": {
		"who": MUM, "mood": "scared", "set": [LIFT],
		"text": "We heard the lift go by. We thought, that's it, that's them home. It didn't stop, love. It went straight past.",
		"next": "lift_late_2",
	},
	"lift_late_2": {
		"who": DAD, "mood": "stern",
		"text": "Our landing's been bolted from this side since the air stopped. They're frightened up here, and they won't draw it for a knock. So it's as high as the lift'll take you, and then it's stairs. And I don't like the stairs.",
		"next": "vital",
	},
	# It went dead the last time, or the survivor hung up.
	"cut_back": {
		"who": MUM, "mood": "hurting",
		"text": "It went dead. I thought something had got you. Don't do that. Don't hang up on me.",
		"ways": [[LIFT, "vital"], ["lift_running", "lift_late"]],
		"next": "where_2",
	},

	# --- After that -----------------------------------------------------------------
	"again": {
		"who": MUM, "mood": "friendly",
		"text": ["Is that you? It's you. He's here, we're both here. Go on.", "I had my hand on it. I knew it'd be you.", "Hello? Oh, love. Say something else, let me hear you."],
		"choices_from": "menu",
	},
	"again_night": {
		"who": DAD, "mood": "calm",
		"text": ["Quietly. Your mum's only just dropped off.", "It's late. Are you somewhere with a door on it?", "I was up. I'm always up. Go on."],
		"choices_from": "menu",
	},
	"lift_news": {
		"who": MUM, "mood": "friendly", "set": [LIFT],
		"text": "It's going! The lift's GOING, we heard it in the wall! Somebody's mended it! I've had my ear to that shaft like a girl at a door.",
		"next": "lift_news_2",
	},
	"lift_news_2": {
		"who": DAD, "mood": "stern",
		"text": "It won't stop here. This landing's been bolted from our side since the air went, and they won't draw it. I've asked. I've shouted. Ride it as high as it goes, and be careful of what you step out into.",
		"choices": [
			{"text": "It was me. I got it running.", "next": "lift_me"},
			{"text": "Can't you get them to open it?", "next": "lift_open"},
		],
	},
	"lift_me": {
		"who": DAD, "mood": "friendly",
		"text": "You did? ...You hear that? Our kid did that. I'll not say it to anybody. But I'll be thinking it.",
		"ways": [["lift_power_heating", "cold_news"]], "next": "menu_mum",
	},
	"lift_open": {
		"who": DAD, "mood": "stern",
		"text": "There's forty families behind that door who've listened to three nights of what's down there. I'm working on them. Get close, and I'll work harder.",
		"ways": [["lift_power_heating", "cold_news"]], "next": "menu_mum",
	},
	"cold_news": {
		"who": MUM, "mood": "hurting", "set": [COLD],
		"text": "It's gone cold, love. The heating's off, all of it. We're in our coats in the one bed. They carried Mrs Oda out this morning, from the end flat.",
		"choices": [
			{"text": "That was me. I took the heating to run the lift.", "next": "confess", "set": ["home_confessed"]},
			{"text": "Stay under the blankets. I'm coming.", "next": "cold_hide"},
		],
	},
	"confess": {
		"who": DAD, "mood": "hurting",
		"text": "...So you could get up here. ...Don't you ever say that on a telephone again. Not to us. Not to anyone. Do you hear me?",
		"next": "confess_2",
	},
	"confess_2": {
		"who": MUM, "mood": "hurting",
		"text": "Just come home. Come home, and then it'll have been for something.",
		"choices_from": "menu",
	},
	"cold_hide": {
		"who": MUM, "mood": "friendly",
		"text": "We've the blankets. We've your blankets and all. They still smell of the foundry.",
		"choices_from": "menu",
	},
	"menu_mum": {
		"who": MUM, "mood": "friendly",
		"text": "Are you eating? You don't sound like you're eating.",
		"choices_from": "menu",
	},
	"menu": {
		"who": MUM, "text": "Go on, love.",
		"choices": [
			{"text": "Are you both all right?", "next": "all_right", "unless": "home_asked_well"},
			{"text": "Just give me a clue what it is.", "next": "clue", "unless": "home_asked_clue"},
			{"text": "How do I get past the Kings?", "next": "kings", "unless": "home_asked_kings"},
			{"text": "If you smell something sweet, get out of the room.", "next": "sweet", "if": "drax_known", "unless": "home_warned"},
			{"text": "Has the heating come back?", "next": "warm", "if": [COLD, "heating_mended"], "unless": "home_warm"},
			{"text": "I'm still coming. I just wanted to hear you.", "next": "hear"},
			{"text": "I've got to go.", "next": "bye"},
		],
	},
	"all_right": {
		"who": DAD, "mood": "calm", "set": ["home_asked_well"],
		"text": "We've water for a week if nobody washes. I've the wardrobe across the door. Your mum's moved it twice to clean behind it.",
		"choices_from": "menu",
	},
	"clue": {
		"who": MUM, "mood": "scared", "set": ["home_asked_clue"],
		"text": "Don't. Don't ask me on here. I've kept it this long. ...It's yours, that's all. It should've been yours already.",
		"choices_from": "menu",
	},
	"kings": {
		"who": DAD, "mood": "stern", "set": ["home_asked_kings"],
		"text": "They like money and they like being looked at. Give them the one and not the other. And don't laugh at the hats.",
		"choices_from": "menu",
	},
	"sweet": {
		"who": DAD, "mood": "scared", "set": ["home_warned"],
		"text": "Sweet? ...Right. Right. I'll put wet towels along the bottom of the door tonight. I won't tell your mum why. Is it bad? No. Don't tell me that either.",
		"choices_from": "menu",
	},
	"warm": {
		"who": MUM, "mood": "friendly", "set": ["home_warm"],
		"text": "It has! It came on in the night, banging like a drum. I cried on a radiator.",
		"choices_from": "menu",
	},
	"hear": {
		"who": MUM, "mood": "hurting",
		"text": ["Then hear me. We're here. We're not going anywhere. Keep going up.", "The lamp's on. I checked it just now. Keep going up.", "You're nearer than you were. That's all I let myself think. Keep going up."],
		"next": "bye",
	},
	"bye": {
		"who": DAD, "mood": "calm",
		"text": ["Mind how you go. And ring us.", "Keep to the wall. Ring us.", "Go on, then. Before it takes your last Kin."],
	},
}


## Where a call starts.
static func opening(tree: SceneTree) -> String:
	if not DialogueState.has_flag(CALLED):
		return "cut_back" if DialogueState.has_flag(CUT_OFF) else "hello"
	match news():
		"lift_running":
			return "lift_news"
		"lift_power_heating":
			return "cold_news"
	return "again_night" if HiveClock.is_curfew(tree) else "again"


## Something's happened they'd want to talk about: its flag, or "". Nothing
## before they've spoken at all, or about a cold that's over.
static func news() -> String:
	if not DialogueState.has_flag(CALLED):
		return ""
	for flag: String in NEWS:
		if DialogueState.has_flag(flag) and not DialogueState.has_flag(NEWS[flag]):
			if NEWS[flag] != COLD or LiftPower.is_cold():
				return flag
	return ""


## They'd ring, if they knew where you were: for news, or because it went dead.
static func wants_you() -> bool:
	return news() != "" or (DialogueState.has_flag(CUT_OFF) and not DialogueState.has_flag(CALLED))


## Where a node goes once it's said, when there's nothing to answer.
static func after(node: Dictionary) -> String:
	for way: Array in node.get("ways", []):
		if DialogueState.has_flag(way[0]) and not (way[1] == "cold_news" and (DialogueState.has_flag(COLD) or not LiftPower.is_cold())):
			return way[1]
	return node.get("next", "")


static func choices(node: Dictionary) -> Array[Dictionary]:
	var from: Dictionary = NODES[node["choices_from"]] if node.has("choices_from") else node
	var offered: Array[Dictionary] = []
	for choice: Dictionary in from.get("choices", []):
		if DialogueBox._is_offered(choice):
			offered.append(choice)
	return offered

class_name DenLines
extends RefCounted
## What the people in the Midnight say (DrugDen), in DialogueLibrary's format,
## which looks here for ids it doesn't have. The "do" actions are
## DrugDen.dialogue_action()'s, and the flags are listed there.

const CONVERSATIONS := {
	# Mama Suda, who runs it.
	"den_keeper": {
		"openings": [
			{"if": "den_smashed", "next": "smashed"},
			{"if": "den_saved", "unless": "den_trusted", "next": "thanks"},
			{"if": "den_hostile", "next": "hostile"},
			{"if": "den_beaten", "unless": "den_trusted", "next": "beaten"},
		],
		"start": {
			"text": "Shut the door, you're letting the light in. Sit, buy or go. Nobody stands about in the Midnight. It makes Tetch nervous, and he was nervous when he was born.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You came back. They do.", "Wipe your feet. It's a dump, but it's my dump.", "Quietly. Somebody's having a nice time and I'd like it to last."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "Show me what you've got.", "shop": "den"},
				{"text": "One for now. I'll have it here.", "next": "dosed", "do": "den_dose", "cost": {"imperial_kin": 8}, "unless": "den_high"},
				{"text": "What's wrong with the lad on the cot?", "next": "oren", "unless": "den_saved"},
				{"text": "What is Glim?", "next": "glim"},
				{"text": "What is this place?", "next": "place"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Can I sleep here?", "next": "sleep"},
				{"text": "What's in the cabinet?", "next": "cabinet", "unless": "den_trusted"},
				{"text": "You're killing these people.", "next": "judge"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Suda. Mama Suda, if you want something. Nineteen years a Medicae orderly, in this room, on that floor. Then the Medicae went upstairs with the electricity and nobody told the patients. Somebody had to stay.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "It was a clinic. Three beds, one cabinet, one doctor who drank. Now it's the Midnight. Always the same time in here. You'd be surprised what people will pay for that.",
			"choices_from": "menu",
		},
		"glim": {
			"text": "The dust out of dead light tubes, and some other things, and patience. Arata throws the tubes out, I bring them in. Nothing hurts, and everything has a little edge of gold on it. Then it stops, and you're thirsty and it's Tuesday. One at a time. Two at once and you'll be on the cot next to Oren.",
			"choices_from": "menu",
		},
		"oren": {
			"text": "Oren. Took two, then one more to be sure. He's breathing, if you're patient. A first aid kit would bring him round, or those green Morami tablets. I had some. I used them on the last one. Go on, look at him. I can't any more.",
			"set": "den_heard_oren",
			"choices_from": "menu",
		},
		"sleep": {
			"text": "There's a mattress. It's free, it's mostly dry. I don't promise your pockets will be as full when you get up. I don't promise anything about anyone in here.",
			"choices_from": "menu",
		},
		"cabinet": {
			"text": "What the Medicae left, and the key's round my neck. It's for when one of mine stops breathing. Put a pick near it and Tetch will put something near you.",
			"choices_from": "menu",
		},
		"judge": {
			"text": "The hive is killing them. I'm keeping them company. Break my still if it makes you feel clean, there it is. They'll be in some other hole by curfew, with somebody who doesn't check if they're breathing.",
			"choices_from": "menu",
		},
		"dosed": {
			"text": "Slowly. In, and hold it, and look at the lamp. There. See? It was never that dark.",
			"choices_from": "menu",
		},
		"thanks": {
			"text": "He sat up. He asked for noodles. Nobody has ever sat up. Here. The key to the cabinet. You take what you need out of it, and you sleep here as long as you like, and nobody will touch your pockets. I'll see to that.",
			"intro": true,
			"set": ["den_trusted", "den_thanked"],
			"choices_from": "menu",
		},
		"hostile": {
			"text": "Out! You'd steal from people with nothing? Get out! Come back when they've forgotten your face. By morning they'll have forgotten their own.",
		},
		"beaten": {
			"text": "You've made your point. You've made it on Tetch. Take what you want, I can't stop you, and if you want to buy something I can't afford to stop you doing that either.",
			"choices_from": "menu",
		},
		"smashed": {
			"text": ["That was a year's work. No, I'm not crying, it's the fumes. We'll be gone by the time you're back. I hope you've a bed for each of them, wherever you're from.", "Go on, then. Go and tell somebody you've done a good thing."],
		},
		"bye": {"text": ["Mind the step. There isn't one, but they all trip on it.", "It'll still be midnight."]},
	},

	# Tetch, who minds the door from beside the fire.
	"den_minder": {
		"openings": [{"if": "den_trusted", "next": "trusted"}],
		"start": {
			"text": "Who's that? Who's that. You're new. Are you new? You're standing like a warden. Stand differently.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["I know you. I do know you. Do I?", "Still here. You or me? Both. Fine."],
			"choices_from": "menu",
		},
		"trusted": {
			"text": "Mama says you're all right. So you're all right. I'm watching everybody else now. There's more of them than you'd think.",
			"choices_from": "menu",
		},
		"menu": {
			"text": "What? What.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What are you guarding?", "next": "guard"},
				{"text": "When did you last sleep?", "next": "slept"},
				{"text": "Here. Eat something.", "next": "fed", "cost": {"canned_food": 1}, "unless": "den_fed_tetch", "set": "den_fed_tetch"},
				{"text": "Easy. I'm going.", "next": "bye"},
			],
		},
		"who": {
			"text": "Tetch. I do the door. There's two doors. That's the problem with it, there's two doors and there's one of me.",
			"intro": true,
			"choices_from": "menu",
		},
		"guard": {
			"text": "Cabinet. Still. Mama. In that order. No. Mama, cabinet, still. She told me to say that one.",
			"choices_from": "menu",
		},
		"slept": {
			"text": "Sleep's for people who aren't being looked at.",
			"choices_from": "menu",
		},
		"fed": {
			"text": "Beans. These are beans. Is this a trick? ...It's not a trick. It's beans. Listen, the one on the sofa, Halo. She talks rubbish, but it's rubbish about something. You've got to be where she is to hear it.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Walk slower.", "I'll be here. I'm always here. It's awful."]},
	},

	# Halo, on the sofa. She only makes sense when you've had what she's had.
	"den_dreamer": {
		"openings": [
			{"if": ["den_high", "den_hollow"], "next": "clear_again"},
			{"if": "den_high", "next": "clear"},
		],
		"start": {
			"text": ["Shh. It's raining upwards.", "You've no edges. Poor thing. Somebody's rubbed your edges off.", "Nine, ten, eleven... there were more of these yesterday. Fingers. There were more."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Mm?",
			"choices": [
				{"text": "Are you all right?", "next": "fine"},
				{"text": "What are you looking at?", "next": "looking"},
				{"text": "Never mind.", "next": "bye"},
			],
		},
		"fine": {
			"text": "I'm lovely. I'm a lamp. Are you a lamp? You're not lit. You should get that seen to.",
			"choices_from": "menu",
		},
		"looking": {
			"text": "The wall. It's got a mouth and it's keeping it shut. You can't see it. You're too awake. Ask me when you're not.",
			"choices_from": "menu",
		},
		"clear": {
			"text": "Oh, there you are. You've got edges now. Gold ones. I'm Halo. It's restful, isn't it, being able to hear people?",
			"intro": true,
			"choices": [
				{"text": "What's the matter with the wall?", "next": "wall"},
				{"text": "It's very bright in here.", "next": "bright"},
			],
		},
		"bright": {
			"text": "It always was. They charge you extra to notice. Look at the wall, though. By the lane door. Look how it's holding its breath.",
			"next": "wall",
		},
		"wall": {
			"text": "The doctor who drank, he had to hide it from the one who didn't. Third block up, on the wall away from the beds. It isn't mortar, it's soap. He went upstairs and forgot it. Everybody forgets it. I forget it every day.",
			"set": "den_hollow",
			"choices": [
				{"text": "Why tell me?", "next": "why"},
				{"text": "Thank you, Halo.", "next": "bye"},
			],
		},
		"why": {"text": "I've told everyone. You're the first one who was listening in the right colour."},
		"clear_again": {
			"text": ["Hello, edges. Did you look in the wall?", "Stay a bit. It's nearly the good part."],
		},
		"bye": {"text": ["Mind the ceiling. It's low tide.", "Mm."]},
	},

	# Oren, once he's on his feet.
	"den_patient": {
		"openings": [{"if": "den_oren_gift", "next": "again"}],
		"start": {
			"text": "You're the one? Suda says I was blue. I don't remember blue. I remember somebody kneeling on my chest and swearing. Thank you. I think I'd like to not do that again.",
			"intro": true,
			"set": "den_oren_gift",
			"give": {"batteries": 2, "fuse_pack": 1},
			"next": "after",
		},
		"after": {
			"text": "Take those. I swept up for Arata, before. He gave me the dead tubes to throw away, and I brought them here instead. That's how it starts. You're being helpful.",
			"choices": [
				{"text": "Would he have you back?", "next": "arata"},
				{"text": "Stay off it, Oren.", "next": "bye"},
			],
		},
		"again": {
			"text": ["Still here. Still pink. That's two for two.", "Everything's very loud. Is it always this loud?"],
			"choices": [
				{"text": "Would Arata have you back?", "next": "arata"},
				{"text": "Stay off it, Oren.", "next": "bye"},
			],
		},
		"arata": {
			"text": "He never said I couldn't come back. He just started counting the soldering irons. When my hands stop shaking I'll go and ask him. You can't solder with these.",
		},
		"bye": {"text": "I'm off it this minute. Ask me again next minute."},
	},
}

## Called out when things happen.
const CALLS := {
	"welcome": ["In or out. In or out!", "New one. Shut the door."],
	"cabinet": ["The cabinet! TETCH!", "That's for the sick! Tetch!"],
	"skim": ["Hands off the pan! Tetch!", "Thief! At my own still!"],
	"rob": ["He's going through Oren's pockets! TETCH!", "He's DYING and you're robbing him?"],
	"smash": ["No! No no no, not the still!"],
	"fight": ["Not in here! Not by the glass!"],
}

class_name MaskLines
extends RefCounted
## What Isamu Kure says over the counter at Men-ya (MenYa), in
## DialogueLibrary's format, which looks here for ids it doesn't have. He
## can't tell one face from another, so he's always meeting you for the first
## time, unless you've a mask on (Disguise's "masks_on" and {mask}). The
## "masks_" flags are listed in MenYa and MaskWall.

const CONVERSATIONS := {
	"mask_maker": {
		"openings": [
			{"if": "masks_gift", "next": "gift"},
			{"if": "masks_on", "next": "known"},
			{"if": "masks_noticed", "unless": "masks_noticed_told", "next": "noticed"},
		],
		"start": {
			"text": "Welcome, welcome. First time in? Mind the step, and don't mind them. They look at everybody.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Welcome. First time in? ...No? I'm sorry. I'm sure it's a very good face.", "Good day. Have we met? Don't be offended. My wife used to wear a yellow scarf.", "Ah, a customer. Or my nephew. Say something, so I know which."],
			"choices_from": "menu",
		},
		# He knows the mask. He made it.
		"known": {
			"text": ["Ah! The {mask}. Now you, I know. Come in, come in, how's the strap?", "There you are, {mask}. You look well. You always look exactly this well.", "The {mask}! At last, somebody I recognise."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else can I tell you, whoever you are?",
			"choices": [
				{"text": "Show me the masks.", "shop": "masks"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What does the sign say?", "next": "sign"},
				{"text": "You don't remember faces?", "next": "faces"},
				{"text": "What are the filters for?", "next": "filters"},
				{"text": "Who wears a mask down here?", "next": "wearers"},
				{"text": "If I did something in one of these...", "next": "crime"},
				{"text": "One of those on the wall has moved.", "next": "moved"},
				{"text": "Can I see one of the old ones?", "next": "oldest", "if": "masks_noticed"},
				{"text": "I'll be going.", "next": "bye"},
			],
		},
		"who": {
			"text": "Isamu Kure. I carve, I paint, I fit the cans behind the teeth. I had a teacher, but don't ask me to describe him.",
			"intro": true,
			"choices_from": "menu",
		},
		"sign": {
			"text": "Men-ya. Mask shop. The long banner says fox, demon, old man, and the black one says 'faces sold here'. My landlord thought that was a joke. I said, no, it's a price list.",
			"choices_from": "menu",
		},
		"faces": {
			"text": "Not one. Not since I was a boy. You go out of that door and you're gone, all but the voice. So I started making faces that stay put. People said, those are very good, Kure, who are they? I said, I was hoping you'd tell me.",
			"choices_from": "menu",
		},
		"filters": {
			"text": "The sewers, the shafts, the foundry floor. You can breathe it. You can also drink out of a puddle. Put a filter on and you'll work longer and get your wind back sooner. The old man has the best one. He's been laughing in there for years and never coughed.",
			"set": "heard_filters",
			"choices_from": "menu",
		},
		"wearers": {
			"text": [
				"Miners, for the dust. Lovers, for the neighbours. A tall woman from upstairs who says it's for the theatre. There's no theatre.",
				"More than you'd think. Some of them go home in it. One man's been in the same fox so long he's forgotten it's on, and his children think he's handsome.",
			],
			"choices_from": "menu",
		},
		"crime": {
			"text": "Then they'll say, it was a fox. And who's the fox? I sell foxes to half the hive. Only don't go back in wearing it. You'd be surprised who does. And if they knew you before you tied it on, they'll know you after.",
			"set": "heard_disguise",
			"choices_from": "menu",
		},
		"moved": {
			"text": [
				"Yes. One of them does, whenever a person goes out and comes back. I don't do it. I used to put them straight, but they didn't care for it.",
				"Have you found which? Go and look. Look properly, they like that. I can't help you, they're all strangers to me. Isn't that funny? I made them.",
			],
			"choices_from": "menu",
		},
		"noticed": {
			"text": "You found it, didn't you? The one that's different. I heard you stop walking. Most people buy a fox and go. Come back, and see if you can do it again.",
			"set": "masks_noticed_told",
			"choices_from": "menu",
		},
		"oldest": {
			"text": "The maiden, second row. Or third. She was my teacher's. Some mornings she's been crying, and I say, what is it? And I mix a little white, and I paint it out, and she lets me.",
			"choices_from": "menu",
		},
		"gift": {
			"text": "Wait. Don't say anything. Three times now somebody's stood at that wall and found the right one, with that same walk. Heel, toe, and a bit of a drag. That's you. That's what you look like! I've been keeping this for whoever it was.",
			"choices": [
				{"text": "I don't know what to say.", "next": "gift_given", "do": "masks_gift"},
			],
		},
		"gift_given": {
			"text": "He's a fool. I wore him myself, before all this. He's got a good clean whistle on him and he's never been anybody's face but mine. There. Now I'll know you when you come in.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Goodbye. It was nice to meet you. Again, probably.", "Mind the step. They'll watch you out.", "Come back as anyone you like."]},
	},
}

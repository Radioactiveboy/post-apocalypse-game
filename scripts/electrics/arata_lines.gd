class_name ArataLines
extends RefCounted
## What Jiro Arata says over the counter at Arata Denki (ArataDenki), in
## DialogueLibrary's format, which looks here for ids it doesn't have. The
## "do" actions are ArataDenki.dialogue_action()'s, and the flags are listed
## there.

const CONVERSATIONS := {
	"electrician": {
		"openings": [
			{"if": "electrics_that_mask", "next": "that_mask"},
			{"if": "electrics_barred", "next": "barred"},
			{"if": "electrics_masked", "unless": "electrics_masked_told", "next": "masked"},
			{"if": "electrics_robbed", "unless": "electrics_told", "next": "burgled"},
			{"if": "electrics_forced", "unless": "electrics_told", "next": "forced"},
		],
		"start": {
			"text": "Mind the mat. Cells, fuses, coils, repairs. If it has a wire I sell it. If it has two wires I can fix it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. What have you broken?", "Welcome, welcome. Don't lean on that, it's live. Don't lean on that either.", "Ah. The one with the flashlight. How are the cells?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "Show me what you've got.", "shop": "electrics"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What does the sign say?", "next": "sign"},
				{"text": "Who buys all this?", "next": "trade"},
				{"text": "Aren't you worried about thieves?", "next": "thieves"},
				{"text": "What happens at curfew?", "next": "curfew"},
				{"text": "Who's in the old clinic, out the back?", "next": "clinic"},
				{"text": "This is a robbery. Empty the till.", "next": "threat", "unless": "electrics_stuckup"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Jiro Arata. My grandfather had this counter, and his grandfather had one just like it, somewhere with a sky. Four generations of being shocked by the same family of toaster.",
			"intro": true,
			"choices_from": "menu",
		},
		"sign": {
			"text": "Arata Denki. Arata Electric. The big one down the side says repairs. My father put that up so people would stop asking whether I do repairs. They ask.",
			"choices_from": "menu",
		},
		"trade": {
			"text": [
				"Dunmore, mostly. That man goes through fuses like other people go through noodles. The rest are drifters who want cells for a lamp, and children who want to know what happens if you lick one.",
				"Crake next door should. His pods flicker like a temple in a gale. I offered. He said it was atmosphere.",
			],
			"choices_from": "menu",
		},
		"thieves": {
			"text": "The Kings came, once. They stood just where you are standing. I have a switch under this counter, and that is a steel mat. They were very polite, afterwards.",
			"set": "heard_electrics_mat",
			"choices_from": "menu",
		},
		"clinic": {
			"text": "Suda and her sleepers. Across the service corridor, through the pump room. They take my dead tubes away, and I don't ask, because I know. There was a boy who swept up for me. If you go in there, count your pockets. If you see Oren, tell him the broom's where he left it.",
			"set": "heard_den",
			"choices_from": "menu",
		},
		"curfew": {
			"text": "Shutter down, power to the floor, home to bed. There's a door on the service corridor, and there's a bell on that door, and the Kings come running when it rings. I pay them to. If you hear it, you've about half a minute to be somebody else.",
			"set": "heard_electrics_alarm",
			"choices_from": "menu",
		},
		"bye": {"text": ["Keep it dry.", "Turn it off when you're not using it.", "If it smokes, it's finished. If it smokes blue, run."]},

		# Sticking him up.
		"threat": {
			"text": "Hm. Before you go on. That's a steel mat you're standing on. Ask yourself why it's so clean.",
			"choices": [
				{"text": "The till. Now.", "next": "shocked", "do": "electrics_shock"},
				{"text": "...It's a lovely mat. Forget I spoke.", "next": "backed_down"},
			],
		},
		"backed_down": {
			"text": "It is, isn't it? I polish it. What can I get you?",
			"choices_from": "menu",
		},
		"shocked": {
			"text": "That was the low setting. I'm old, and I've been awake since four, and I'd like to go on having a nice day. Shall we both?",
			"choices": [
				{"text": "I'm still standing. Empty it.", "next": "emptied", "do": "electrics_stick_up"},
				{"text": "All right! All right. I'm going.", "next": "out", "do": "electrics_bar"},
			],
		},
		"emptied": {
			"text": "...The fuse has gone. All these years, and the fuse has gone. Take it, then. That's a week's cells. DOZER! He's a heavy sleeper, that one. Not that heavy.",
		},
		"out": {
			"text": "Out. And don't touch the shutter, it's on the same circuit.",
		},

		# Afterwards.
		# Whoever it was had a mask on (Disguise).
		"that_mask": {
			"text": "That mask. The {electrics_mask}. I've had it in front of my eyes every night since. You didn't even change it? Seventy Kin, whoever you are under there.",
			"choices_from": "barred",
		},
		"masked": {
			"text": "I was robbed. By a mask! A {electrics_mask}. I told the Kings, look for a {electrics_mask}. They said, which one? The hive is full of them. So. If you see it, don't sell it anything.",
			"set": "electrics_masked_told",
			"choices_from": "menu",
		},
		"barred": {
			"text": "You. No. I know that face, and I know what it did. Seventy Kin for the damage, on the counter, or you can buy your cells from the Tree.",
			"choices": [
				{"text": "Seventy Kin. We're square.", "next": "square", "do": "electrics_square", "cost": {"imperial_kin": 70}},
				{"text": "Not today.", "next": "barred_bye"},
			],
		},
		"square": {
			"text": "Hm. It's all here. Then you were never anywhere near the place, and I never saw you, and I've moved the mat a little to the left. Now, what do you need?",
			"choices_from": "menu",
		},
		"barred_bye": {"text": "Then stand somewhere I can't see you."},
		"burgled": {
			"text": "I've been robbed! In the night, by the back. Cut my bell, walked round my floor, cleaned me out. A professional. I've welded the door. If anybody offers you a cheap soldering iron, you come and tell me.",
			"set": "electrics_told",
			"choices": [
				{"text": "Terrible. What's the hive coming to?", "next": "menu"},
				{"text": "I'll keep my ears open.", "next": "menu"},
			],
		},
		"forced": {
			"text": "Somebody had my back door open in the night. Nothing gone. Who breaks into a shop and takes nothing? It's insulting. I've welded it.",
			"set": "electrics_told",
			"choices_from": "menu",
		},
	},
}

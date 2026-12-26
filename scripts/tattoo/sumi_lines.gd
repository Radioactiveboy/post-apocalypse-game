class_name SumiLines
extends RefCounted
## What Sumire Onda says at the Sumi-ba (SumiBa), in DialogueLibrary's format,
## which looks here for ids it doesn't have. The "do" actions are
## SumiBa.dialogue_action()'s, and the flags are listed there. What each
## design costs and does is in Tattoos.DEFS.

const CONVERSATIONS := {
	"tattooist": {
		"start": {
			"text": "Shoes. Off. Then look at the walls for as long as you like. Looking's free. Everything after looking is forever.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You came back. Most of them only look.", "Mind the sheets, they're wet.", "Shoes. ...Good."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Hm?",
			"choices": [
				{"text": "I want one.", "next": "designs", "do": "sumi_ask", "unless": "inked"},
				{"text": "I want another one.", "next": "one_only", "if": "inked"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What does the sign say?", "next": "sign"},
				{"text": "What's glowing in the ink?", "next": "ink"},
				{"text": "Where would I find those metals?", "next": "where"},
				{"text": "You do the Kronos Kings, don't you?", "next": "kings"},
				{"text": "Does it hurt?", "next": "hurt", "unless": "inked"},
				{"text": "How's it healing?", "next": "healing", "if": "inked"},
				{"text": "Just looking.", "next": "bye"},
			],
		},
		"who": {
			"text": "Sumire Onda. I put pictures in people. By hand, with a stick, the slow way. There's a man on the third floor with a machine, if you're in a hurry to be sorry.",
			"intro": true,
			"choices_from": "menu",
		},
		"sign": {
			"text": "The big one says tattoo. The tall one's Sumi-ba, the ink place. The curtain says carved by hand. My teacher painted all three, and then she died, so nobody's allowed to touch them up.",
			"choices_from": "menu",
		},
		"ink": {
			"text": "Black is soot and glue, same as it ever was. The colour's metal, out of the bottom of a shaft that isn't on the maps. Veyrite, ossium, lachrym. I grind it wet for a day and a night. It never quite goes still. Nor will you, after. The people I put it in get hit less hard, or hit harder. I don't know why. I only draw.",
			"set": "sumi_ink",
			"choices_from": "menu",
		},
		"where": {
			"text": "Deep Shaft 7. Dagbore send people down and count them back up, mostly. Some of what comes up in the pockets isn't ore they'd put on a form. The teal's warm, the white grows in knuckles, and the violet won't lie flat. Don't sell them to Grue. Bring them here.",
			"choices_from": "menu",
		},
		"hurt": {
			"text": "Yes.",
			"choices_from": "menu",
		},
		"healing": {
			"text": "Let me see. ...Good. Keep it out of the reclamation showers for a week, don't pick at it, and don't let anybody tell you they know a person who could finish it. It's finished.",
			"choices_from": "menu",
		},
		"kings": {
			"text": "I did. Every crown on this floor, for eleven years. Three spikes and a barbell. Then one of them brought me a boy of about twelve, and held him down. So I put my needles away. He asked me again, louder. I'd still got them put away.",
			"next": "kings_after",
		},
		"kings_after": {
			"text": "They broke two of my fingers. The wrong hand. They were never good at details. Nobody's come since, and I'll still do the crown for a grown Rep who walks in on their own two feet and asks. It's a good design. It isn't the design's fault.",
			"set": "sumi_kings",
			"choices_from": "menu",
		},

		# Choosing one.
		"designs": {
			"text": "One each. That's the rule. One, the whole back and down both arms, and it's on you when they carry you out. It's most of a day on the mat and you'll be hungry after. So. Which of them's been looking at you?",
			"choices": [
				{"text": "The dragon. (Hit harder)", "next": "dragon"},
				{"text": "The carp. (Catch your breath faster)", "next": "carp"},
				{"text": "The tortoise. (Hits hurt less)", "next": "tortoise"},
				{"text": "The Kings' crown. (More health. The Kings will like it. Others won't)", "next": "crown", "if": "kings_rep"},
				{"text": "None of them, yet.", "next": "not_yet"},
			],
		},
		"dragon": {
			"text": "Going up. Always going up, on a back. Veyrite for the eyes and the edges of the scales. It'll put eight parts in a hundred on your fists. Four pieces, and forty Kin for my hands. There's no taking it off.",
			"choices": [
				{"text": "Do it.", "next": "", "do": "sumi_dragon", "cost": {"veyrite": 4, "imperial_kin": 40}},
				{"text": "Let me see the others.", "next": "designs"},
				{"text": "I need to think.", "next": "not_yet"},
			],
		},
		"carp": {
			"text": "Swims up the falls, and at the top it's a dragon. This one's not at the top. That's why I like it. I wear it myself. You'll get your wind back a sixth quicker. Three beads of lachrym, forty Kin. There's no taking it off.",
			"choices": [
				{"text": "Do it.", "next": "", "do": "sumi_carp", "cost": {"lachrym": 3, "imperial_kin": 40}},
				{"text": "Let me see the others.", "next": "designs"},
				{"text": "I need to think.", "next": "not_yet"},
			],
		},
		"tortoise": {
			"text": "Nobody ever asks for the tortoise, and the tortoise doesn't mind. Ossium, for the shell. What hits you hits you five parts in a hundred softer. Three knuckles of it, and forty Kin. There's no taking it off.",
			"choices": [
				{"text": "Do it.", "next": "", "do": "sumi_tortoise", "cost": {"ossium": 3, "imperial_kin": 40}},
				{"text": "Let me see the others.", "next": "designs"},
				{"text": "I need to think.", "next": "not_yet"},
			],
		},
		"crown": {
			"text": "Hm. You're grown, and nobody's holding your arms. All right. All three metals, two of each, and sixty Kin, because I don't enjoy it. It'll make you harder to kill, and people who live here will cross the floor when they see it. There's no taking it off.",
			"choices": [
				{"text": "Do it.", "next": "", "do": "sumi_crown", "cost": {"veyrite": 2, "ossium": 2, "lachrym": 2, "imperial_kin": 60}},
				{"text": "Let me see the others.", "next": "designs"},
				{"text": "I need to think.", "next": "not_yet"},
			],
		},
		"not_yet": {
			"text": "Good. The ones who think about it bleed less.",
			"choices_from": "menu",
		},
		"one_only": {
			"text": "No. One each. You've had yours, and it's better than you are. Look in the glass if you've forgotten it.",
			"choices_from": "menu",
		},
		"too_late": {
			"text": "Not today. It's five hours on the mat and I don't stop half way up a dragon because a siren's gone. Come in the morning. Before five in the evening, or don't bother.",
			"choices_from": "menu",
		},
		"trouble": {
			"text": "There's somebody trying to kill you. Go and settle that. I need you lying still.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Look as long as you like.", "They'll still be here. So will I.", "Shoes."]},
	},
}

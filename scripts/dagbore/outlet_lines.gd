class_name OutletLines
extends RefCounted
## What Orrin Pell says at Dagbore's company outlet (CompanyOutlet, which
## keeps the flags he goes by), in DialogueLibrary's format, which looks here
## for ids it doesn't have.

const CONVERSATIONS := {
	"outlet_clerk": {
		"openings": [
			{"if": "dagbore_barred", "next": "barred"},
		],
		"start": {
			"text": "Company outlet. Tools, kit, clothing. It's the same gear they issue below, only nobody's died in it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back again. Let's see your card. Yes, that's still you.", "What are we after?", "Mind the dummies. The one in black outranks you."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "Show me what you've got.", "shop": "dagbore"},
				{"text": "Why's half of it locked away?", "next": "locked"},
				{"text": "I've been putting the shifts in.", "next": "worked", "if": "dagbore_worked", "unless": "dagbore_liked"},
				{"text": "They seem to like me upstairs.", "next": "liked", "if": "dagbore_liked", "unless": "dagbore_trusted"},
				{"text": "What does being trusted get me?", "next": "trusted", "if": "dagbore_trusted", "unless": "dagbore_honoured"},
				{"text": "What's left to earn?", "next": "honoured", "if": "dagbore_honoured"},
				{"text": "Is your own pick any better than the issue one?", "next": "picks"},
				{"text": "Do I need a card to buy here?", "next": "card", "unless": "dagbore_enrolled"},
				{"text": "Who are you?", "next": "who"},
				{"text": "That's all.", "next": "bye"},
			],
		},
		"locked": {
			"text": [
				"Because you'd buy it. One shift, on either line, and you can have boots and trousers. Go down Seven and I'll sell you a pick. Work the foundry and there's gauntlets. The rest is up to the lamps.",
				"See the lamps over the counter? That's you. Fill your quota, get paid, and they come on one at a time. Get caught with ore in your boots and they go off again.",
			],
			"choices_from": "menu",
		},
		"worked": {
			"text": "It's on your record. Few more like that and the second lamp comes on. That's the jacket, and a proper first aid kit, and a bit off everything.",
			"choices_from": "menu",
		},
		"liked": {
			"text": "Liked. It's a word they use. Jacket's yours if you want it. Keep on, and there's a foreman's coat on that dummy, and a tempered pick if you've been down Seven enough to need one.",
			"choices_from": "menu",
		},
		"trusted": {
			"text": "The coat, for one. Put it on and see how fast a queue moves. And the blue pick. There's only the breastplate after that, and I've hardly sold one of those since I got here.",
			"choices_from": "menu",
		},
		"honoured": {
			"text": "Nothing. That's every lamp. I had to change the last bulb, it had never been on.",
			"choices_from": "menu",
		},
		"picks": {
			"text": "The issue ones have been round the block. Bring your own down the shaft and you'll be through the rock in half the blows. Tempered, one good one. Pike still makes you sign for the other. He likes signatures.",
			"choices_from": "menu",
		},
		"card": {
			"text": "No. You need Kin. But there's a price for hands and a price for people, and people pay more. There's terminals through in the office, the way you came.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Orrin Pell, Stores. I was down below for years, handing out lamps through a hatch. They brought me up here for my chest. It was going to be somewhere with a window. That's a poster.",
			"intro": true,
			"choices_from": "menu",
		},
		"barred": {
			"text": "Can't serve you. Your number comes up red. It isn't me, it's the lamp. Go and do some shifts, keep your hands out of your boots, and it'll come back on.",
			"choices": [
				{"text": "Fine.", "next": "bye"},
			],
		},
		"bye": {"text": ["Come back in one piece. I don't do parts.", "Mind how you go.", "Keep the receipt. It's admissible."]},
	},
}

class_name NewsLines
extends RefCounted
## What Fude says over the counter at the Kawaraban (NewsShop), in
## DialogueLibrary's format, which looks here for ids it doesn't have.
##
## Tell Fude something nobody else down here knows and it's in tomorrow's
## Daily Tile: each tip sets a "news_tip_..." flag, which NewsDesk looks for
## in the morning (the stories are in NewsStories.FLAGS). Each can be sold
## once. Two things are too dangerous to print, whoever asks.

const CONVERSATIONS := {
	"news_seller": {
		"start": {
			"text": "Mind the lines, it's all still wet. Two Kin, and it's true by the time you've read it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back for the serial. Don't pretend it's the news.", "You've got yesterday's on your chin. Hold still. No, leave it, it's a good paragraph.", "Today's is on top. What've you heard?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else? I've got a page to fill.",
			"choices": [
				{"text": "I'll take a paper.", "shop": "news"},
				{"text": "I've got something for you to print.", "next": "tips"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What does the sign say?", "next": "sign"},
				{"text": "What happened to this place?", "next": "fire"},
				{"text": "Does that press really work?", "next": "press"},
				{"text": "Is any of it true?", "next": "true"},
				{"text": "Who writes the serial?", "next": "serial"},
				{"text": "There's a cat walking through your ink.", "next": "cat"},
				{"text": "No news is good news.", "next": "bye"},
			],
		},
		"who": {
			"text": "Fude. It means a brush. I had a longer name, but it cost too much to set.",
			"intro": true,
			"choices_from": "menu",
		},
		"sign": {
			"text": "Kawaraban. Tile print. In the old days, when something burned down or somebody famous got stabbed, they'd cut it in clay, ink it, and be selling it in the street before the body was cold. I've got lead. Otherwise it's the same job.",
			"choices_from": "menu",
		},
		"fire": {
			"text": [
				"It printed notices. Forms, ration slips, a very dull calendar. Then one night it printed something it shouldn't have, and it burned. The two might not be connected. I say that because I've read what's left of the something.",
				"I got the roof, one press out of four, and all the lower-case letters. The capitals melted. Every headline you see, I carved.",
			],
			"choices_from": "menu",
		},
		"press": {
			"text": "Third from the left, when there were four. She'd fallen on her back with a beam across her, and the beam burned and she didn't. She misses every ninth sheet and she bites. I call her Granny.",
			"choices_from": "menu",
		},
		"true": {
			"text": "The corrections are true. The rest is what somebody told me, checked with somebody who disagreed. If they both shout the same thing, it goes on page one.",
			"choices_from": "menu",
		},
		"serial": {
			"text": "That'd be telling. Comes under the shutter in the night, one page at a time, in pencil. No name on it. It's always damp.",
			"choices_from": "menu",
		},
		"cat": {
			"text": "Page two. Always page two. I've started leaving a gap for it.",
			"choices_from": "menu",
		},
		# --- Selling a story ---------------------------------------------------------------
		"tips": {
			"text": "Go on, then. I pay for news. I don't pay for opinions, I've got a drawer of those.",
			"choices": [
				{"text": "It was rats that got at the sleep pods. Big as dogs.", "next": "tip_rats", "if": "pods_rats_dead", "unless": "news_tip_rats"},
				{"text": "I've stood in front of the King. I can tell you what he sits on.", "next": "tip_king", "if": "met_the_king", "unless": "news_tip_king"},
				{"text": "There's an old cooper on Floor 2, still behind his own door.", "next": "tip_osk", "if": "osk_paid", "unless": "news_tip_osk"},
				{"text": "There's one man left keeping the storm drains.", "next": "tip_flushers", "if": "nezu_told", "unless": "news_tip_flushers"},
				{"text": "The transit gate isn't welded shut.", "next": "tip_gate", "if": "shaft_told", "unless": "news_tip_gate"},
				{"text": "The transit gate isn't welded shut. I've been to the foundry and back.", "next": "tip_gate", "if": "foundry_told", "unless": ["news_tip_gate", "shaft_told"]},
				{"text": "I know whose main Nigori Mizu is on.", "next": "no_water", "if": "water_saw_pipe", "unless": "water_cut"},
				{"text": "About Crew 41...", "next": "no_crew", "if": "shaft_covered"},
				{"text": "I've got nothing. I just wanted to see your face light up.", "next": "nothing"},
			],
		},
		"tip_rats": {
			"text": "As dogs. What sort of dogs? No, don't tell me, I'll let the reader pick. That's tomorrow's, that is. Here.",
			"set": "news_tip_rats",
			"give": {"imperial_kin": 6},
			"choices_from": "menu",
		},
		"tip_king": {
			"text": "Weight plates. A chair made of weight plates. How do you get up out of a... no, I see, that's the point. Here, and you never told me. I'll say so in the paper.",
			"set": "news_tip_king",
			"give": {"imperial_kin": 8},
			"choices_from": "menu",
		},
		"tip_osk": {
			"text": "Forty-four years. And he sands it? ...Give me a minute. It's the ink. It gets in your eyes. Here.",
			"set": "news_tip_osk",
			"give": {"imperial_kin": 5},
			"choices_from": "menu",
		},
		"tip_flushers": {
			"text": "They had a band. My gran used to talk about the band. I thought she'd made it up, she made up most things. Page one, top right. Take this.",
			"set": "news_tip_flushers",
			"give": {"imperial_kin": 6},
			"choices_from": "menu",
		},
		"tip_gate": {
			"text": "It isn't... I have walked past that gate every day of my life. I've printed that it's welded. TWICE. Take the money. Take it. I've got a correction to write.",
			"set": "news_tip_gate",
			"give": {"imperial_kin": 8},
			"choices_from": "menu",
		},
		"no_water": {
			"text": "So do I. So does everyone who can read a pipe. Print that and by dinner time the whole south side's paying Morami prices. A paper can shut a tap as well as any wrench. No.",
			"choices_from": "menu",
		},
		"no_crew": {
			"text": "Forty names. I set them all, and I set them dead, because that's what the company's got in its book. And if I happened to hear any different, I'd hear it from someone with the sense to keep their voice down. ...Thank you. That's not for print either.",
			"choices_from": "menu",
		},
		"nothing": {
			"text": "That's my face lit up. You should see it when I'm cross.",
			"choices_from": "menu",
		},
		"bye": {"text": "Then buy it for the wrapping."},
	},
}

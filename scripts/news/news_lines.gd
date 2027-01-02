class_name NewsLines
extends RefCounted
## What Fude says over the counter at the Kawaraban (NewsShop), in
## DialogueLibrary's format, which looks here for ids it doesn't have.
##
## Tell Fude something nobody else down here knows and it's in tomorrow's
## Daily Tile: each tip sets a "news_tip_..." flag, which NewsDesk looks for
## in the morning (the stories are in NewsStories.FLAGS). Each can be sold
## once. Two things are too dangerous to put out, whoever asks.

const CONVERSATIONS := {
	"news_seller": {
		"start": {
			"text": "Mind the cables. Tiles are at the front, news is two Kin a day, and it's true by the time you've read it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back for the serial. Don't pretend it's the news.", "You've got a crack in that already? No, that's how I sold it to you. Suits you.", "Today's went out at first bell. What've you heard?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else? I've got tomorrow to fill.",
			"choices": [
				{"text": "Show me what you're selling.", "shop": "news"},
				{"text": "I've got something for you to put out.", "next": "tips"},
				{"text": "What's a tile?", "next": "tile"},
				{"text": "What are all the televisions for?", "next": "sets"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What does the sign say?", "next": "sign"},
				{"text": "What happened to this place?", "next": "fire"},
				{"text": "What is that machine?", "next": "granny"},
				{"text": "Is any of it true?", "next": "true"},
				{"text": "Who writes the serial?", "next": "serial"},
				{"text": "There's a cat asleep on your keyboard.", "next": "cat"},
				{"text": "No news is good news.", "next": "bye"},
			],
		},
		"tile": {
			"text": "That is. Slab of old slate, new glass, aerial off a crew carrier. The Daily Tile lands on it every morning, wherever you've ended up. The front's free. For the rest there's a slot in the side: two Kin, and it's yours for good. No paper. Paper burns. I checked.",
			"choices_from": "menu",
		},
		"sets": {
			"text": [
				"Company. I pulled them out of skips to see what I could get on them. What I can get is the Zone's Administration, saying everything's in order, on all of them, at once.",
				"I can't turn it off. I've tried. I had one in pieces on that bench and it told me the water was excellent. So I put them all up on one wall. You read mine, then you turn round and hear theirs. Saves me writing the jokes.",
			],
			"choices_from": "menu",
		},
		"who": {
			"text": "Fude. It means a brush. I had a longer name, but it didn't fit on the screen.",
			"intro": true,
			"choices_from": "menu",
		},
		"sign": {
			"text": "Kawaraban. Tile print. In the old days, when something burned down or somebody famous got stabbed, they'd cut it in clay, ink it, and be selling it in the street before the body was cold. I use a different sort of tile. Otherwise it's the same job.",
			"choices_from": "menu",
		},
		"fire": {
			"text": [
				"It printed notices. Forms, ration slips, a very dull calendar. Then one night it printed something it shouldn't have, and it burned. The two might not be connected. I say that because I've read what's left of the something.",
				"I got the roof, the type and the machine in the corner. Four thousand characters in lead, and nothing to print them on. So I put a lamp behind each one. It doesn't do anything. It's so they know we're still using them.",
			],
			"choices_from": "menu",
		},
		"granny": {
			"text": "She ran the queue for the presses. The presses burned round her and she went on sending them jobs. For a week. I thought, well, somebody ought to answer. She drops every ninth word and she gives you a shock if you're rude. I call her Granny.",
			"choices_from": "menu",
		},
		"true": {
			"text": "The corrections are true. The rest is what somebody told me, checked with somebody who disagreed. If they both shout the same thing, it goes on the front.",
			"choices_from": "menu",
		},
		"serial": {
			"text": "That'd be telling. Comes under the shutter in the night, one page at a time, in pencil. On PAPER. I don't know where they get it. I scan it, and I hang it up, because it's always damp.",
			"choices_from": "menu",
		},
		"cat": {
			"text": "That's the late shift. It sent out eight Js on Tuesday. Best-read thing I've ever published.",
			"choices_from": "menu",
		},
		# --- Selling a story ---------------------------------------------------------------
		"tips": {
			"text": "Go on, then. It's recording. I pay for news. I don't pay for opinions, I've got a drawer of those.",
			"choices": [
				{"text": "It was rats that got at the sleep pods. Big as dogs.", "next": "tip_rats", "if": "pods_rats_dead", "unless": "news_tip_rats"},
				{"text": "I've stood in front of the King. I can tell you what he sits on.", "next": "tip_king", "if": "met_the_king", "unless": "news_tip_king"},
				{"text": "There's an old cooper on Floor 2, still behind his own door.", "next": "tip_osk", "if": "osk_paid", "unless": "news_tip_osk"},
				{"text": "There's one man left keeping the storm drains.", "next": "tip_flushers", "if": "nezu_told", "unless": "news_tip_flushers"},
				{"text": "The transit gate isn't welded shut.", "next": "tip_gate", "if": "shaft_told", "unless": "news_tip_gate"},
				{"text": "The transit gate isn't welded shut. I've been to the foundry and back.", "next": "tip_gate", "if": "foundry_told", "unless": ["news_tip_gate", "shaft_told"]},
				{"text": "I know whose main Nigori Mizu is on.", "next": "no_water", "if": "water_saw_pipe", "unless": "water_cut"},
				{"text": "About the missing Shaft 7 crew...", "next": "no_crew", "if": "shaft_covered"},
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
			"text": "All those years in that flat. And he sands it? ...Give me a minute. It's the ink. It gets in your eyes. Here.",
			"set": "news_tip_osk",
			"give": {"imperial_kin": 5},
			"choices_from": "menu",
		},
		"tip_flushers": {
			"text": "They had a band. My gran used to talk about the band. I thought she'd made it up, she made up most things. Top of the front. Take this.",
			"set": "news_tip_flushers",
			"give": {"imperial_kin": 6},
			"choices_from": "menu",
		},
		"tip_gate": {
			"text": "It isn't... I have walked past that gate every day of my life. I've put out that it's welded. TWICE. Take the money. Take it. I've got a correction to write.",
			"set": "news_tip_gate",
			"give": {"imperial_kin": 8},
			"choices_from": "menu",
		},
		"no_water": {
			"text": "So do I. So does everyone who can read a pipe. Put that out and by dinner time the whole south side's paying Morami prices. A headline can shut a tap as well as any wrench. No.",
			"choices_from": "menu",
		},
		"no_crew": {
			"text": "A whole crew's names. I typed them all, and I typed them dead, because that's what the company's got in its book. And if I happened to hear any different, I'd hear it from someone with the sense to keep their voice down. ...Thank you. That's not going out either.",
			"choices_from": "menu",
		},
		"nothing": {
			"text": "That's my face lit up. You should see it when I'm cross.",
			"choices_from": "menu",
		},
		"bye": {"text": "Then keep it for the light."},
	},
}

class_name SewerLines
extends RefCounted
## What's said in the sewers (Sewers), in DialogueLibrary's format. Goro's side
## of it is in BoozerLines.

const CONVERSATIONS := {
	# Nezu, last of the flushers.
	"sewer_flusher": {
		"start": {
			"text": "Shut the door, you're letting the warm out. Boots on two feet. Well, that's a change. You came down my ladder?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You've still got all your fingers. Good. Keep count.", "Mind the kerb. It's a long way to the bottom and it isn't water.", "Ah. The one who came down on purpose."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What is this place?", "next": "place"},
				{"text": "Why are the Sub-Rats coming up?", "next": "why", "unless": "sewers_nest"},
				{"text": "How do I let the water out?", "next": "wheels", "unless": "sewers_drained"},
				{"text": "The water's down.", "next": "down", "if": "sewers_drained", "unless": "sewers_nest"},
				{"text": "The nest's dead. All of it.", "next": "dead", "if": "sewers_nest", "unless": "nezu_paid"},
				{"text": "Something called, down that shaft.", "next": "called", "if": "sewers_called"},
				{"text": "Who's been using the raise?", "next": "raise"},
				{"text": "What's behind the doors with numbers on?", "next": "doors"},
				{"text": "I'll let you sit.", "next": "bye"},
			],
		},
		"who": {
			"text": "{name}. Flusher, first class. There were sixty of us, with a band. You go down with a rake and a lamp and you keep it moving. They stopped paying us, years back. Nobody came down to tell me, so I've not officially heard.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "Sewerway B-417. Your block sits on it like a backside on a bucket. It joins four hundred others, and they run into old mineshafts nobody filled in, and those run into caves nobody dug. All of that's the Underhive. This is the nice end.",
			"choices_from": "menu",
		},
		"why": {
			"text": "Same reason you'd leave a flat. Water came in. An old shaft broke through at the far end, three weeks back, and what fell in jammed both my sluices. The main's been filling ever since. Their nest was down there in the dry. Now it isn't, so they went up. Pipes, drains, somebody's toilet.",
			"set": "nezu_told",
			"next": "why_more",
		},
		"why_more": {
			"text": "Let the water out and they'll go home. But they've had a taste of upstairs now, and there's a big one, a mother. While she's breeding they'll keep coming. I'd do it myself. I've one good knee, and it's the other one's fault.",
			"choices_from": "menu",
		},
		"wheels": {
			"text": "Two wheels. One in the filter hall, over the west bridge. One in the pump room, over the east. Three good turns each. The far walk's fallen in between them, so you'll come back across. Then it's down the steps and into the culvert. Take a lamp. Take two.",
			"set": "nezu_told",
			"choices_from": "menu",
		},
		"down": {
			"text": "I heard it go. Best sound there is. I'd forgotten what that sounded like. I'm not crying. It's damp. Go on, then. Steps at the east end, along the bottom, and in at the culvert. Don't stand still in there.",
			"choices_from": "menu",
		},
		"dead": {
			"text": "Her too? Well. I'll tell the band. Here, I kept these for whoever they sent to relieve me, and I've decided that's you. You'll still get the odd one up top, the daft ones. But nothing's pushing them now.",
			"set": "nezu_paid",
			"give": {"batteries": 2, "medkit": 1},
			"relation": {"heights_dwellers": 3},
			"choices_from": "menu",
		},
		"called": {
			"text": "...Did it. Low, was it? Goes on a bit? I tell people that's the wind. There's no wind down there. We had a line down that shaft once, two hundred metres, with a bell on the end. It came back up without the bell. A week later we heard the bell.",
			"choices_from": "menu",
		},
		"raise": {
			"text": "Miners. Two or three at a time, at night, grey as candles. They don't give names and I don't ask twice. I put soup out. They chalk an arrow for the next lot. If anybody from Dagbore wants to know, I'm a very old man and I saw a rat.",
			"choices_from": "menu",
		},
		"doors": {
			"text": "They go up by one, whichever way you walk. I've walked past more of them than I can count. I went back the other way once to find number one. It wasn't there. There was a door, though.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Keep it moving.", "Don't drink anything.", "Count the rungs. If it's more than last time, stop."]},
	},
}

const BARKS := {
	"sewer_flusher": ["Listen to her. Full to the brim.", "Sixty of us. With a band.", "That's not a rat. That's a pipe. That's a rat."],
}

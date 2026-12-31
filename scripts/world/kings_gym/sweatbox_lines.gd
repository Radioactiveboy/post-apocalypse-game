class_name SweatboxLines
extends RefCounted
## What's said in the Sweatbox, the Kings' old locker room (KingsSweatbox), in
## DialogueLibrary's format, which looks here for ids it doesn't have, and
## what they shout over the music.
##
## "sweatbox_next" puts the next track on (KingsSweatbox.dialogue_action).

const CONVERSATIONS := {
	"kings_subs": {
		"start": {
			"text": "WHAT? ...No, WHAT? Oh. You're talking. You have to do it BIGGER. Everyone in here's a bit deaf. That's how you know it's good.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["WHAT? Oh, it's you! WHAT?", "I felt you come in. Couldn't hear you. Felt you.", "Don't lean on that. That's the bass. It lives in there."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "WHAT?",
			"choices": [
				{"text": "PUT ANOTHER ONE ON.", "next": "next_one", "do": "sweatbox_next"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What is this place?", "next": "place"},
				{"text": "Could you turn it down a bit?", "next": "down"},
				{"text": "Where did you get the speakers?", "next": "speakers"},
				{"text": "Why's there a man in the sauna?", "next": "sauna"},
				{"text": "BYE.", "next": "bye"},
			],
		},
		"next_one": {
			"text": ["ANOTHER one? Good choice. There's four. That's nearly all the numbers.", "Yeah! This one! This is my favourite of all of them. So are the others.", "Coming up. Mind your fillings."],
			"choices_from": "menu",
		},
		"who": {
			"text": "Subs. I do the sound. I used to do pits, but I got hit in the ear, and it rang, and I thought: that's a tune, that is.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "Sweatbox. It was lockers, when it was a wellness. People put their shoes in a box and had a wash. Imagine having a WASH. Now it's where you go when you've done your reps. Or when you've done somebody else's reps, on them.",
			"choices_from": "menu",
		},
		"down": {
			"text": "Down? It doesn't go down. I took the down bit off. There was a knob, and it had a down, and Brask said what's that for, and I didn't know, so.",
			"choices_from": "menu",
		},
		"speakers": {
			"text": "Those ones told everybody when it was time for work. Off the ceiling downstairs. Those ones were for fires. If there's a fire now, nobody's going to know. But it'll sound AMAZING.",
			"choices_from": "menu",
		},
		"sauna": {
			"text": "That's Loaf. He's cutting weight. He went in Tuesday. He's allowed out when he fits in the small singlet.",
			"choices_from": "menu",
		},
		"bye": {"text": ["WHAT?", "PIE? Where?", "Yeah! You too! Whatever that was!"]},
	},
}

## [one of them, whoever answers].
const SHOUTS: Array = [
	["GOOD SONG!", "WHAT?"], ["I SAID GOOD SONG!", "HALF PAST NINE!"], ["WHO'S GOT THE PINS?", "MY SHINS ARE FINE!"], ["THIS IS THE GOOD BIT!", "IT'S ALL THE GOOD BIT!"],
	["LOAF! YOU DONE YET?", "I can see my nan!"], ["LIFT!", "LIFT!"], ["WHOSE TOWEL IS THIS?", "NOT ME!"], ["I LOVE YOU, BRO!", "ONE FORTY! EASY!"],
]

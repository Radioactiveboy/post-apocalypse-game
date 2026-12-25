class_name NamesLines
extends RefCounted
## What people say in the Hall of Names (HallOfNames), in DialogueLibrary's
## format, which looks here for ids it doesn't have. The "do" actions are
## HallOfNames.dialogue_action()'s, and the flags are listed there.

const CONVERSATIONS := {
	"name_keeper": {
		"openings": [
			{"if": ["names_robbed"], "unless": ["names_squared"], "next": "robbed"},
		],
		"start": {
			"text": "Shoes are fine. Everybody asks. Mind the wires, and don't blow anything out.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Hold on. I'm in the middle of somebody. ...There. That's them done.", "Evening. Or morning. There's no window, it's a lamp behind some paper.", "Come in. It's only us. Well."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What is this place?", "next": "place"},
				{"text": "Who are they all?", "next": "names"},
				{"text": "Who pays for it?", "next": "pays"},
				{"text": "What are the drawers for?", "next": "fortunes"},
				{"text": "What's it like next door to Dagbore?", "next": "dagbore"},
				{"text": "Is my name up here?", "next": "mine"},
				{"text": "What's the blue thing?", "next": "shard"},
				{"text": "Emric Sallow. He's not late.", "next": "sallow", "if": ["foundry_tally", "foundry_kept"], "unless": ["names_sallow_wall", "names_sallow_out"]},
				{"text": "Have you got a tag for Emric Sallow?", "next": "sallow_known", "if": ["foundry_tally", "foundry_handed"], "unless": ["names_sallow_out"]},
				{"text": "Turn Emric's name round the right way.", "next": "sallow_turned", "do": "names_sallow_turn", "if": ["names_sallow_wall"]},
				{"text": "Crew 41 aren't dead.", "next": "crew", "if": ["shaft_found"], "unless": ["shaft_reported", "names_crew_told"]},
				{"text": "What happens to Crew 41's board now?", "next": "crew_taken", "if": ["shaft_reported"]},
				{"text": "I'll let you write.", "next": "bye"},
			],
		},
		"who": {
			"text": "Ren Sogabe. I used to paint shop signs, till the shops shut. It's the same job. You put a name up and hope somebody comes in.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "It was a grill. It shut, and somebody left a lump of the Tree in here with nine candles round it. Then somebody left a name. I only came in to straighten it.",
			"choices_from": "menu",
		},
		"names": {
			"text": "Anybody who worked in this block and stopped. Pits, foundry, lifts, the laundry. A few cats. The basket by my foot is the ones nobody's paid for. I do those at night, when the ink's cheaper.",
			"choices_from": "menu",
		},
		"pays": {
			"text": "Five Kin a name, in the box. Mostly it's a wife, or a bunkmate. Dagbore gave us a quote for doing them in bulk. I think they thought we were a supplier.",
			"choices_from": "menu",
		},
		"fortunes": {
			"text": ["One Kin. Shake the box, a stick falls out, the stick's got a number, the number's got a drawer. It's good for a day. If it's bad, tie it on the wire and leave some of it here.", "Can't promise you a good one. People who've been decent seem to get them. People who've been otherwise say it's rigged."],
			"choices_from": "menu",
		},
		"dagbore": {
			"text": "Handy. They sign on there, and in the end they come here. It's eleven steps. I did ask the clerk if he'd send a list round. He said to put it in writing. I said that's what I DO.",
			"choices_from": "menu",
		},
		"mine": {
			"text": "Not yet. I looked, when you walked in. I always look. Don't take it personally.",
			"choices_from": "menu",
		},
		"shard": {
			"text": "A bit of the Tree. It was here first, so it gets the good shelf. It hums on the hour. Brother Aske says that's a hymn. I say it's five past.",
			"choices_from": "menu",
		},

		# Emric Sallow, who went in the ladle at Foundry 9 and owed Dagbore 400
		# Kin that his mother will owe if they find out.
		"sallow": {
			"text": "...No. I didn't think he was. His mum came in Tuesday. She didn't ask me anything. She asked if I was busy. What do you want me to do?",
			"choices": [
				{"text": "Hang him. Face to the wall, so nobody next door reads it.", "next": "sallow_wall", "do": "names_sallow_wall"},
				{"text": "Hang him with the rest, where people can see.", "next": "sallow_out", "do": "names_sallow_out"},
				{"text": "Nothing yet.", "next": "sallow_wait"},
			],
		},
		"sallow_wall": {
			"text": "There. That's a blank bit of wood to Dagbore, and four hundred Kin she doesn't owe. I'll tell her which one it is. She'll know which way round to hold it.",
			"choices_from": "menu",
		},
		"sallow_out": {
			"text": "Right you are. It's a good hook. Clerk comes past at noon for his bun, and he reads everything. I suppose somebody would have told her in the end.",
			"choices_from": "menu",
		},
		"sallow_wait": {"text": "Then I haven't heard it. I'm very deaf, on some days.", "choices_from": "menu"},
		"sallow_known": {
			"text": "Dagbore sent her the bill, so I expect she knows. I wrote him up that night. I couldn't think where he'd want to go. You worked his spot. You do it.",
			"choices": [
				{"text": "Give it here. By the light.", "next": "sallow_hung", "do": "names_sallow_late"},
				{"text": "I can't.", "next": "sallow_wait_known"},
			],
		},
		"sallow_hung": {"text": "He'd have complained about the draught. That's how you know it's right.", "choices_from": "menu"},
		"sallow_wait_known": {"text": "No. Well, he isn't going anywhere.", "choices_from": "menu"},
		"sallow_turned": {"text": "If you're sure. She did say she was tired of whispering at a plank.", "choices_from": "menu"},

		# Crew 41, who buried their own way in and are walking home from Shaft 7.
		"crew": {
			"text": "Forty tags. That board took me nine days. ...How many are walking about?",
			"choices": [
				{"text": "Nearly all of them. They're going home a few at a time.", "next": "crew_four", "do": "names_crew_tell"},
				{"text": "Forget I said it.", "next": "crew_forget"},
			],
		},
		"crew_four": {
			"text": "That explains the hats. Four men this week, hats right down, read one tag each and went out smiling. Then it stays up. Best place to hide a man is under his own name. I'll put red thread on the ones who've been in, and if anybody asks, it's the fashion. Harl's over there. That's Tam's father. It ought to be you that says it.",
			"choices_from": "menu",
		},
		"crew_forget": {"text": "Forgotten. I'll just sit here and be calm about it.", "choices_from": "menu"},
		"crew_taken": {
			"text": "Dagbore went down for the last of them. They've been reassigned. I asked where. It was a form. The ones who'd got home have stopped coming in to read their tags.",
			"choices_from": "menu",
		},

		# The offering box.
		"robbed": {
			"text": "I heard the lid. Everybody in here heard the lid. That was lamp oil, and a boy called Yutaka.",
			"choices": [
				{"text": "Here. What I took, and I'm sorry.", "next": "squared", "do": "names_square", "cost": {Traders.KIN: 18}},
				{"text": "Prove it.", "next": "prove"},
				{"text": "I'll go.", "next": "robbed_bye"},
			],
		},
		"prove": {"text": "I don't need to. Draw a fortune, see what they think."},
		"robbed_bye": {"text": "The way out's the same as the way in. It is for everybody."},
		"squared": {
			"text": "Eighteen. You counted it, then. I'll do Yutaka tonight. Go and light something. They don't hold a grudge for long. They haven't got the hands for it.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind how you go. I mean that professionally.", "Go carefully. I'm nearly out of wood.", "Come back on your feet."]},
	},

	# Harl Quill, at Crew 41's board, whose boy Tam is one of the four.
	"name_mourner": {
		"openings": [
			{"if": ["shaft_reported"], "next": "reported"},
			{"if": ["names_quill_told"], "next": "told_again"},
		],
		"start": {
			"text": "Third row down. T. Quill. They've done the Q lovely.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["I bring him a bun. Then I eat the bun. He'd want me to.", "Still here. So's he.", "They dusted. Somebody's dusted him. That's nice."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Yes, love?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What was he like?", "next": "boy"},
				{"text": "What did Dagbore tell you?", "next": "dagbore"},
				{"text": "Tam's alive. I've seen him.", "next": "alive", "if": ["shaft_found"], "do": "names_quill_tell"},
				{"text": "Sorry for your loss.", "next": "bye"},
			],
		},
		"who": {
			"text": "Harl Quill. Thirty years on the lifts. I told him, don't go down the pit, son, there's no future in it. I meant it as a joke.",
			"intro": true,
			"choices_from": "menu",
		},
		"boy": {
			"text": "Tam? He's nineteen. He puts a wedge under everything. Tables, doors, my dinner. Always did. They made it his job in the end, holding the roof up.",
			"choices_from": "menu",
		},
		"dagbore": {
			"text": "They sent a card. 'Your relative has exceeded his shift.' And a bill for the helmet.",
			"choices_from": "menu",
		},
		"alive": {
			"text": "...Don't. ...Is he eating?",
			"choices": [
				{"text": "He's eating. He's on his way home. Nobody can know.", "next": "alive_two"},
			],
		},
		"alive_two": {
			"text": "Right. Right. Then I'll have to keep coming, won't I? A man doesn't just stop. I'll cry a bit when the clerk walks past. I've got very good at it. ...Thank you. Go away now, before I laugh.",
		},
		"told_again": {
			"text": ["Terrible, it is. A tragedy. I had two helpings last night.", "Sssh. I'm grieving. How do I look? Sad?", "He sent me a wedge. In a parcel. No note, just the wedge. I've put it under the table."],
		},
		"reported": {
			"text": ["They found him, you know. He was alive the whole time. Then somebody told them where. I hope it was good money.", "They've reassigned him. That's what it says. I liked it better when he was only dead."],
		},
		"bye": {"text": ["Ta. Mind the candles.", "That's kind. He'd have said something rude."]},
	},
}

const BARKS := {
	"name_keeper": ["...and two dots on the end. There.", "Who's next? No, not you.", "Don't blow. Never blow."],
	"name_mourner": ["Third row down.", "Evening, son.", "Somebody's dusted."],
}

## People whose tags are waiting for somebody to pay for them, in the order
## they get done: which tag on the sheet (HallKit.any_tag()), and who it was.
const UNPAID: Array[Array] = [
	[22, "Yutaka Ishikawa. Laundry boy, floor 3. He could fold a sheet on his own."],
	[29, "T. Voss, lift winder. Went up to look at a noise."],
	[4, "Mitsu Ito. Packed ration bars for forty years and never ate one."],
	[28, "R. Okoro, rigger. Lent people things. Still has most of our ladders, somewhere."],
	[0, "Shoichi Tanaka, Shaft 7. His mates say he was a terrible singer, and that it's very quiet."],
	[31, "K. Adeyemi, pump hand. Kept a fern alive down there for two years."],
	[19, "Fumi Mori. Swept the west concourse. Nobody asked her to."],
	[26, "A. Holland, crane driver. Afraid of heights the entire time."],
	[13, "Susumu Matsumoto, night watch. Slept through it, which is what he'd have wanted."],
	[32, "P. Grell, slag end. Owed everybody a pint. Everybody came anyway."],
	[1, "Hana Sato. Ran the soup kitchen till it was only her in the queue."],
	[30, "B. Lindqvist, fitter. Fixed the big fan. It's the reason you can hear it."],
	[3, "Kiyoshi Takahashi, shot-firer. Very good at it. Very nearly always."],
	[27, "J. Marchetti, clerk. Found a mistake in the accounts and mentioned it."],
	[20, "Masaru Ikeda, hauler. Beat the lift to floor 9 once, on the stairs, for a bet."],
	[33, "S. Novak. Nobody knows what S. did. S. was on every list."],
]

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
			"text": "Shoes are fine. Everybody asks. Mind the cables, and if somebody lights up and talks to you, let them finish.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Hold on. I'm in the middle of somebody. ...There. That's them running.", "Evening. Or morning. There's no window, it's a sign off a bathhouse.", "Come in. It's only us. Well."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What is this place?", "next": "place"},
				{"text": "Who are they all?", "next": "names"},
				{"text": "What happens if nobody pays?", "next": "pays"},
				{"text": "I took somebody's core.", "next": "core_back", "do": "names_core_tell", "if": ["names_core_taken"], "unless": ["names_core_told"]},
				{"text": "What's that machine by the door?", "next": "fortunes"},
				{"text": "What's it like next door to Dagbore?", "next": "dagbore"},
				{"text": "Is my name in here?", "next": "mine"},
				{"text": "What's the blue thing?", "next": "shard"},
				{"text": "Emric Sallow. He's not late.", "next": "sallow", "if": ["foundry_tally", "foundry_kept"], "unless": ["names_sallow_wall", "names_sallow_out"]},
				{"text": "Have you got a drawer for Emric Sallow?", "next": "sallow_known", "if": ["foundry_tally", "foundry_handed"], "unless": ["names_sallow_out"]},
				{"text": "Put Emric's face back on.", "next": "sallow_turned", "do": "names_sallow_turn", "if": ["names_sallow_wall"]},
				{"text": "Brannick's crew aren't dead.", "next": "crew", "if": ["shaft_found"], "unless": ["shaft_reported", "names_crew_told"]},
				{"text": "What happens to the crew's board now?", "next": "crew_taken", "if": ["shaft_reported"]},
				{"text": "I'll let you work.", "next": "bye"},
			],
		},
		"who": {
			"text": "Ren Sogabe. I used to paint shop signs, till the shops shut. It's the same job. You put a name up and hope somebody comes in.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "It was a grill. It shut, and somebody left a lump of the Tree in here with nine candles round it. Then somebody left a name, on a bit of wood. Then somebody left a voice on a vox, and the lump of Tree started playing it. That's when we got the drawers in.",
			"choices_from": "menu",
		},
		"names": {
			"text": "Anybody who worked in this block and stopped. Pits, foundry, lifts, the laundry. A few cats. There's a face, and a name, and about nine seconds each. You'd be surprised what people do with nine seconds. Mostly it's directions.",
			"choices_from": "menu",
		},
		"pays": {
			"text": "Blue's paid. Amber's owing. Red, I'm sorry about. There's a rack of them at the back with nobody left to pay, and I need the drawers, so every second day I wipe one. I play them once first. It's five Kin to stop me.",
			"choices_from": "menu",
		},
		"fortunes": {
			"text": ["It sold drinks. Now it sells the future, a Kin a go. It's good for a day. If it's a bad one, tie it on the cables and leave some of it here.", "Can't promise you a good one. People who've been decent seem to get them. People who've been otherwise kick it. It does work if you kick it. It just isn't very pleased."],
			"choices_from": "menu",
		},
		"dagbore": {
			"text": "Handy. They sign on there, and in the end they come here. It's eleven steps. I did ask the clerk if he'd send a list round. He said to put it in writing. I said that's what I DO.",
			"choices_from": "menu",
		},
		"mine": {
			"text": "Not yet. I looked, when you walked in. I always look. If you want to do your nine seconds now, while you've got the face for it, Itsuki's upstairs.",
			"choices_from": "menu",
		},
		"shard": {
			"text": "A bit of the Tree. It was here first, so it gets the good shelf. Everything's plugged into it. I didn't plug it into anything. Brother Aske says it's remembering them. I say it's the wiring.",
			"choices_from": "menu",
		},
		"core_back": {
			"text": "I know. It clicks when one comes out. I hear it in bed. If you've still got it, put it back in the drawer. If you've sold it, somebody's got a very cheap lamp now, and it used to be a person.",
			"choices_from": "menu",
		},

		# Emric Sallow, who went in the ladle at Foundry 9 and owed Dagbore 400
		# Kin that his mother will owe if they find out.
		"sallow": {
			"text": "...No. I didn't think he was. His mum came in Tuesday. She'd got him on an old vox, asking if there was any soup. She didn't ask me anything. She asked if I was busy. What do you want me to do?",
			"choices": [
				{"text": "Light him with no face and no name, so nobody next door can read it.", "next": "sallow_wall", "do": "names_sallow_wall"},
				{"text": "Light him with the rest, where people can see.", "next": "sallow_out", "do": "names_sallow_out"},
				{"text": "Nothing yet.", "next": "sallow_wait"},
			],
		},
		"sallow_wall": {
			"text": "There. NO SIGNAL. That's a faulty drawer to Dagbore, and a debt his mum doesn't have to pay. I'll tell her which one it is. If she puts her ear to it, he still asks about the soup.",
			"choices_from": "menu",
		},
		"sallow_out": {
			"text": "Right you are. It's a good drawer. Clerk comes past at noon for his bun, and he reads everything. I suppose somebody would have told her in the end.",
			"choices_from": "menu",
		},
		"sallow_wait": {"text": "Then I haven't heard it. I'm very deaf, on some days.", "choices_from": "menu"},
		"sallow_known": {
			"text": "Dagbore sent her the bill, so I expect she knows. I've had him ready since that night. I couldn't think where he'd want to go. You worked his spot. You do it.",
			"choices": [
				{"text": "Give it here. By your lamp.", "next": "sallow_hung", "do": "names_sallow_late"},
				{"text": "I can't.", "next": "sallow_wait_known"},
			],
		},
		"sallow_hung": {"text": "He'd have complained about the draught. That's how you know it's right.", "choices_from": "menu"},
		"sallow_wait_known": {"text": "No. Well, he isn't going anywhere.", "choices_from": "menu"},
		"sallow_turned": {"text": "If you're sure. She did say she was tired of talking to a fault.", "choices_from": "menu"},

		# Brannick's crew, who buried their own way in and are walking home from Shaft 7.
		"crew": {
			"text": "They're alive? I made a drawer for every one of them. I cried over that board. ...How many are walking about?",
			"choices": [
				{"text": "Nearly all of them. They're going home a few at a time.", "next": "crew_four", "do": "names_crew_tell"},
				{"text": "Forget I said it.", "next": "crew_forget"},
			],
		},
		"crew_four": {
			"text": "That explains the hats. Four men this week, hats right down, looked at one drawer each and went out smiling. Then it stays lit. Best place to hide a man is behind his own face. I'll tie red thread on the ones who've been in, and if anybody asks, it's the fashion. Harl's over there. That's Tam's father. It ought to be you that says it.",
			"choices_from": "menu",
		},
		"crew_forget": {"text": "Forgotten. I'll just sit here and be calm about it.", "choices_from": "menu"},
		"crew_taken": {
			"text": "Dagbore went down for the last of them. They've been reassigned. I asked where. It was a form. The ones who'd got home have stopped coming in to look at themselves.",
			"choices_from": "menu",
		},

		# The offering box.
		"robbed": {
			"text": "I heard the lid. Everybody in here heard the lid. That was the current for the top two rows, and a boy called Yutaka.",
			"choices": [
				{"text": "Here. What I took, and I'm sorry.", "next": "squared", "do": "names_square", "cost": {Traders.KIN: 18}},
				{"text": "Prove it.", "next": "prove"},
				{"text": "I'll go.", "next": "robbed_bye"},
			],
		},
		"prove": {"text": "I don't need to. Ask the machine what sort of day you're having."},
		"robbed_bye": {"text": "The way out's the same as the way in. It is for everybody."},
		"squared": {
			"text": "It's all here. Every last Kin of it. Go and light something. They don't hold a grudge for long. They've only got nine seconds.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind how you go. I mean that professionally.", "Go carefully. I'm nearly out of drawers.", "Come back on your feet."]},
	},

	# Itsuki Sogabe, Ren's brother's child, up in the loft, who cleans up the
	# recordings and has started filling in the gaps.
	"name_splicer": {
		"start": {
			"text": "You came up the stairs. People don't come up the stairs. Mind the washing.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Shh. She's about to sneeze. ...There. I leave those in.", "If you smell burning, that's rack four. If you smell soup, that's Ren.", "Sit down if you like. Not on the bed, that's Ren's. Not on that bed, that's backups."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Mm?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What are you doing?", "next": "doing"},
				{"text": "You live up here?", "next": "live"},
				{"text": "Do they know they're dead?", "next": "know"},
				{"text": "Can you make them say anything?", "next": "anything"},
				{"text": "What are the cores worth?", "next": "cores"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Itsuki. Ren's my uncle's... Ren's family. Ren does the names and I do the breathing. You need a bit of breathing before the words or it sounds like an advert.",
			"intro": true,
			"choices_from": "menu",
		},
		"doing": {
			"text": "Taking the coughs out. They come in off voxes, lift alarms, somebody's door chime. One of them's only the end of an argument about a chair. I got nine seconds out of it. He sounds lovely now. He really wasn't.",
			"choices_from": "menu",
		},
		"live": {
			"text": "It's warm. The racks never go off. Ren sleeps like a plank and I've got a whole hall of people downstairs who can't interrupt. I've had worse flatmates. I've had Ren's brother.",
			"choices_from": "menu",
		},
		"know": {
			"text": "They're recordings. It's nine seconds and then it's the same nine seconds. ...One of them said good night to me on Thursday. I checked the file. It's not in the file. I said good night back. You would.",
			"choices_from": "menu",
		},
		"anything": {
			"text": "I could. Dagbore asked. They wanted them to say it was nobody's fault. I said I'd need a bigger rack. They sent one. That's the rack you're leaning on.",
			"choices_from": "menu",
		},
		"cores": {
			"text": "To you? Twelve, fifteen Kin, at Arata's, if you don't tell him where it's from. He'll know where it's from. To whoever's in it, it's a bit more than that.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Duck. Everyone forgets the pipe.", "Tell Ren the soup's on. Ren won't hear me, I'm always talking.", "Night. That's to you. They get their own."]},
	},

	# Harl Quill, at Brannick's crew's board, whose boy Tam is one of the four.
	"name_mourner": {
		"openings": [
			{"if": ["shaft_reported"], "next": "reported"},
			{"if": ["names_quill_told"], "next": "told_again"},
		],
		"start": {
			"text": "Third row down. T. Quill. They've got his ears just right.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["I bring him a bun. Then I eat the bun. He'd want me to.", "Still here. So's he.", "He flickers when the lift goes past. He never could sit still."],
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
			"text": "Harl Quill. I was on the lifts. I told him, don't go down the pit, son, there's no future in it. I meant it as a joke.",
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
		"bye": {"text": ["Ta. Mind the cables.", "That's kind. He'd have said something rude."]},
	},
}

const BARKS := {
	"name_keeper": ["...and two dots on the end. There.", "Who's next? No, not you.", "Nine seconds. Go on, then. What did you want to say?"],
	"name_splicer": ["Breathe... and in. There.", "Who left a cough in this?", "Ren! Rack four's humming again!"],
	"name_mourner": ["Third row down.", "Evening, son.", "You're flickering, lad."],
}

## People with nobody left to pay for their drawer, in the order they'll be
## wiped (HallLedger): which face (HallFaces), their name, and what they left.
const UNPAID: Array[Array] = [
	[22, "Yutaka Ishikawa", "Hello? Is it going? Mum, I folded a double on my own today. Nobody held the other end. Hello?"],
	[29, "T. Voss", "This is Voss, on the winder. There's a noise up top. I'm just going to have a look. Put the kettle on."],
	[4, "Mitsu Ito", "All my life I've packed those bars. I'll tell you what's in them. Come closer. No, closer."],
	[28, "R. Okoro", "Whoever's got my long ladder, keep it. Whoever's got my short ladder, I know who you are."],
	[0, "Shoichi Tanaka", "They say I can't sing. This is for the lads on Seven. Ahem. ...No, you've put me off now."],
	[31, "K. Adeyemi", "The fern's under pump two. It likes the steam. Half a cup, no more. And talk to it, it's not proud."],
	[19, "Fumi Mori", "I've done the west side. If anyone's looking for me I'll be doing it again, because look at it."],
	[26, "A. Holland", "I drove the crane. Do you want to know the secret? Don't look at anything. Anything at all."],
	[13, "Susumu Matsumoto", "All quiet. All... quiet. ...What? I was resting them. My eyes. All quiet."],
	[32, "P. Grell", "I owe Tommo a pint, I owe Big Sana two, I owe the Boozer eleven. Write that down. No, don't write it down."],
	[1, "Hana Sato", "There's plenty. Sit. You've not eaten, I can tell. There's always plenty, I only say there isn't."],
	[30, "B. Lindqvist", "Hear that? No. Exactly. That's the big fan, that is. I did that."],
	[3, "Kiyoshi Takahashi", "You light it, you count nine, you walk. You don't run. Never seen a good shot-firer run. One..."],
	[27, "J. Marchetti", "It's only a small mistake. It's in the third column. I've mentioned it to the Associate. He was very interested."],
	[20, "Masaru Ikeda", "Nine floors! Ha! Tell the lift! Tell the lift I... give me a minute. Tell the lift."],
	[33, "S. Novak", "You won't know me. I was on the list, though. I was on every list. Could you say it once? Just say it. Novak."],
]


## What to call whoever's up on the projector (HallFaces).
static func name_of(who: int) -> String:
	for entry in UNPAID:
		if entry[0] == who:
			return entry[1]
	return {HallFaces.BRANNICK: "D. Brannick", HallFaces.QUILL: "Tam Quill", HallFaces.SALLOW: "Emric Sallow"}.get(who, "A recording")

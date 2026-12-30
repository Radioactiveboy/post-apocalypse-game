class_name TailorLines
extends RefCounted
## What Orie Kasuga says through the grille, in DialogueLibrary's format,
## which looks here for ids it doesn't have. The "do" actions are
## KasugaTailor.dialogue_action()'s, and the flags are listed there.

const CONVERSATIONS := {
	"tailor": {
		"openings": [
			{"if": "tailor_free", "unless": "tailor_thanked", "next": "thanks"},
		],
		"start": {
			"text": "Pass it through the gap, sleeves first. If it's a social call, you'll have to stand there. They've repossessed the chair.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Mind the bars. What've you torn?", "You again. Turn round. Hm. Who did that seam?", "Sleeves first, through the gap.", "Let's see it. No, hold it up. Oh dear."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else wants mending?",
			"choices": [
				{"text": "I've got something for you to sew.", "do": "tailor_work"},
				{"text": "What have you got for sale?", "shop": "tailor"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Why are you in a cage?", "unless": "tailor_free", "next": "cage", "do": "tailor_debt_heard"},
				{"text": "How much is still owing?", "if": "tailor_asked", "unless": "tailor_free", "next": "owing"},
				{"text": "Why not leave?", "if": "tailor_asked", "unless": "tailor_free", "next": "leave"},
				{"text": "Has Dagbore been round?", "if": "tailor_free", "next": "since"},
				{"text": "What can you do to a jacket?", "next": "works"},
				{"text": "Who are all these people?", "next": "crew"},
				{"text": "Whose kimono is that upstairs?", "if": "tailor_free", "next": "kimono"},
				{"text": "What happens at curfew?", "next": "curfew"},
				{"text": "That's all.", "next": "bye"},
			],
		},
		"who": {
			"text": "Orie Kasuga. Kasuga the tailor, that's me, and it was my mother, and hers. Forty years on this row. I've let out every waistband in the Heights, and since the rations changed I've been taking them all in again.",
			"intro": true,
			"choices_from": "menu",
		},
		"cage": {
			"text": "I was a hundred and sixty Kin behind with Dagbore. They came to repossess the shop, stock and contents. I said, let me finish this hem. The lad had a form, and the form had a box for contents, and I was in it. So he ticked me.",
			"set": "tailor_asked",
			"next": "cage_2",
		},
		"cage_2": {
			"text": "It's all in the padlock. You put Kin in, the number goes down, and at nothing it opens. A little at a time is fine by me. It's a cheap thing, mind. Two pins, turns to the left. I only mention it because I've had time to listen to it.",
			"choices_from": "menu",
		},
		"owing": {
			"text": "{tailor_left} Kin, by the number on the front. I can't see it from in here. I ask the children to read it out. They round up.",
			"choices_from": "menu",
		},
		"leave": {
			"text": "And go where? My shears are here. Besides, I'm an asset now. If I walk out, that's theft, and I'd have to report myself.",
			"choices_from": "menu",
		},
		"since": {
			"text": "A young man came with a clipboard. He asked where the grille had gone. I said it was still there, it had just learned to open. He wrote that down. Then he asked if I did trousers.",
			"choices_from": "menu",
		},
		"works": {
			"text": [
				"Line it, and a fist lands softer and teeth don't reach. Plate it, if you bring me the scrap, and it'll turn a knife. Pockets, and you'll carry more than you ought. And I'll dye it, so at least you'll match.",
				"Vests I'll only put pockets on. Somebody at RuneTech was paid to do the rest of it, poor soul. Boots I don't do at all. Boots are carpentry.",
			],
			"choices_from": "menu",
		},
		"crew": {
			"text": [
				"Mine. Sumi taught me buttonholes, Dov came in for a pocket, and the rest had nowhere better. The form only had room for one name under contents, so they went down as fittings. They were very hurt.",
				"Five on the machines, Yun on the press and Teodor on nights. We all live up the stairs, eight of us to six bunks. There's a rota for the beds and a rota for the kettle, and nobody's ever read either.",
			],
			"choices": [
				{"text": "It looks like a sweatshop.", "unless": "tailor_free", "next": "sweatshop"},
				{"text": "Is it still Dagbore's work?", "if": "tailor_free", "next": "ours"},
				{"text": "I see.", "next": "again"},
			],
		},
		"sweatshop": {
			"text": "It is one, love. It didn't use to be. Dagbore put the meters on the machines and the board on the ceiling, and six hundred pieces a shift comes straight off what I owe. The interest goes straight back on. I sew at the front so there's something in here that isn't overalls.",
			"set": "tailor_asked",
			"choices_from": "menu",
		},
		"ours": {
			"text": "No. Hana turned the meters round, and we share what's in the tin. We make about a tenth as much and I've had to let two waistbands out. Mine and Dov's.",
			"choices_from": "menu",
		},
		"kimono": {
			"text": "My grandmother's. Waves at the hem and the sun coming up. Or going down. She never said, and I've never been outside to check. It's not for sale. Dagbore valued it at four Kin, as a curtain.",
			"choices_from": "menu",
		},
		"curfew": {
			"text": "The shutter comes down over the grille, so we're locked in twice. We go up, Rosa does the rice, and we count the needles before anyone lies down. Nobody in this hive is safer than we are.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind that hem.", "Bring it back if it goes. It won't go.", "Stand up straight. It hangs better."]},

		# The first time you speak to her with the gate open.
		"thanks": {
			"text": "I walked out to the front this morning and stood where you're standing. Forty years. I'd never seen my own sign from there. It's crooked. Here. I made this while I was contents. It ought to go to somebody who opens things.",
			"choices": [
				{"text": "It's beautiful. Thank you.", "next": "thanks_2", "do": "tailor_thanks"},
				{"text": "You don't owe me anything.", "next": "thanks_3", "do": "tailor_thanks"},
			],
		},
		"thanks_2": {
			"text": "It's warm, is what it is. Every line on it's a darn. Come in, come round, use the gate, I like to hear it. The good cloth's out, and I'll sew for you at three quarters.",
			"choices_from": "menu",
		},
		"thanks_3": {
			"text": "No. I've had enough of owing, that's why it's a present. Come in, use the gate, I like to hear it. The good cloth's out, and I'll sew for you at three quarters.",
			"choices_from": "menu",
		},
	},
}

## What she says over the sewing (TailorWindow).
const HELLO: Array[String] = ["Let's have it, then. What am I doing?", "Hold still. Not you, the jacket.", "Pins in my mouth, so nod."]
const DONE: Array[String] = ["There. You'd never know. Well, I would.", "Double-stitched. The hive will go before that does.", "Done. Try not to get stabbed in it straight away.", "That'll hold. Lift your arms. That'll hold."]
const BROKE := "That's not enough Kin. I can't work for nothing, look where it got me."
const NO_SCRAP := "I can sew it in, but I can't make it. Bring me scrap metal."
const TOO_HEAVY := "You'd not be able to carry it. Put something down first."
const NOTHING := "You've nothing on you I can put a needle in. I do coats, sweaters, trousers, gloves and vests."

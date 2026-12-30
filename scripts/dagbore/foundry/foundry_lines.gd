class_name FoundryLines
extends RefCounted
## What people say at Foundry 9 (FoundryFloor), in DialogueLibrary's format,
## which looks here for ids it doesn't have. The "do" actions are
## FoundryShift.dialogue_action()'s, and the flags are listed there.

const CONVERSATIONS := {
	"foundry_boss": {
		"openings": [
			{"if": ["foundry_breaking"], "next": "breaking"},
			{"if": ["foundry_paid"], "next": "over"},
			{"if": ["foundry_done", "foundry_tally"], "unless": ["foundry_told"], "next": "tally"},
			{"if": ["foundry_done", "foundry_good"], "next": "payday"},
			{"if": ["foundry_done"], "next": "short"},
			{"if": ["foundry_tally"], "unless": ["foundry_told"], "next": "jumpy"},
			{"if": ["foundry_told"], "next": "regular"},
		],
		"start": {
			"text": "I know you. Day chits, slag end, never late. Now you've got a card, so I have to learn your name. I'm Berta Kolvane. This is Number Two line, and that's Number Two ladle, and it's yours.",
			"intro": true,
			"choices_from": "menu",
		},
		"again": {
			"text": ["Two heats. Six good ones on the pallet. Then you can sit down.", "The furnace isn't going to work itself. We tried that. It did."],
			"choices_from": "menu",
		},
		"regular": {
			"text": ["Back again. Two heats, six on the pallet. New order's on the board.", "You've still got all your fingers. Management will want to know how.", "It's running quick today. Keep up with it."],
			"choices_from": "menu",
		},
		"jumpy": {
			"text": "You've gone a funny colour. Is it the heat? It's usually the heat. Finish the shift and we'll talk.",
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "What am I doing?", "next": "job"},
				{"text": "How do I keep the furnace right?", "next": "blast"},
				{"text": "Any trick to skimming?", "next": "skim"},
				{"text": "How full is full?", "next": "pour"},
				{"text": "And the crane?", "next": "stack"},
				{"text": "What does it pay?", "next": "pay"},
				{"text": "What happened to the last ladle hand?", "next": "last", "unless": "foundry_told"},
				{"text": "Can you cast a wheel for a lift?", "next": "wheel", "if": "lift_gear_wanted", "unless": "lift_geared"},
				{"text": "What's the bull for?", "next": "bull"},
				{"text": "I'll get on.", "next": "bye"},
			],
		},
		"job": {
			"text": "Melt it, skim it, pour it, stack it. The lamp's lit over whichever one it is. Do all four and that's a heat. Two heats is a shift. If the wall goes, there's a clay gun by the furnace. Don't paddle in it.",
			"choices_from": "menu",
		},
		"blast": {
			"text": "Ease it up and ease it off. It's slower than you are, both ways. Cold metal pours like porridge, and you'll be fighting the ladle all through the pour.",
			"choices_from": "menu",
		},
		"skim": {
			"text": "Get the rake behind it and walk it to the lip. Don't chase it, it likes that. Anything you leave goes in the casting, and then I have to be fussier about the rest.",
			"choices_from": "menu",
		},
		"pour": {
			"text": "Between the green marks. Let go before you think you should. A ladle's two tons. It doesn't stop because you've had second thoughts.",
			"choices_from": "menu",
		},
		"stack": {
			"text": "Wait for it to come to you. The first one's the one that matters. Put that down crooked and you'll be apologising to it all the way up.",
			"choices_from": "menu",
		},
		"pay": {
			"text": "Nine for six castings, and a Kin for each one over. Ten out of ten and there's three on top, which I've paid out once. Less than six and it's a Kin apiece and a look.",
			"choices_from": "menu",
		},
		"last": {
			"text": "Emric Sallow. He didn't clock off. Doesn't mean he's hurt. Means he didn't clock off. The ladle weighed eighty kilos heavy that night, and it passed inspection. If anything turns up, you bring it to me.",
			"choices_from": "menu",
		},
		# For Lift 2, back at the Heights (LiftWorks). She'll do another if
		# it's lost.
		"wheel": {
			"text": "Happy Heights, Lift 2? We cast the first one. The pattern's still on the wall, somebody's been keeping hats on it. It's not iron, it's bronze, so it's not Dagbore's, so it's not on the books. Four of scrap for the pot and fifteen Kin for my eyes being elsewhere.",
			"choices": [
				{"text": "Pour it.", "next": "wheel_cast", "cost": {"scrap": 4, "imperial_kin": 15}},
				{"text": "I'll come back.", "next": "wheel_later"},
			],
		},
		"wheel_cast": {
			"text": "There. Mind, it's still warm. Sixty teeth, and I've counted them. If anyone at the gate asks, it's a hat stand.",
			"give": {"lift_gear": 1},
			"choices_from": "menu",
		},
		"wheel_later": {"text": "It's a wheel. It'll come round again.", "choices_from": "menu"},
		"bull": {
			"text": "You touch it for luck. It's bolted to the back of the flue. Think about that before you do it, or after, like everyone else.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind the floor. All of it.", "Go on. It's only getting hotter."]},
		"breaking": {"text": "Why are you talking to me? CLAY!"},
		"over": {"text": ["You're done. Go and stand somewhere cold.", "Paid. Hang the apron up. Not there. It'll catch."]},
		"payday": {
			"text": ["That's a shift. I've counted them twice, because I didn't believe it. Hold your hand out.", "Six or better, and nobody on fire. I'll have that in writing. Here."],
			"choices": [
				{"text": "Thanks.", "next": "paid", "do": "foundry_pay"},
			],
		},
		"short": {
			"text": ["That's not six. That's scrap with ambition. I'll pay you by the piece.", "I've seen better come out of the canteen. A Kin for each one that's straight."],
			"choices": [
				{"text": "Fair enough.", "next": "paid_short", "do": "foundry_pay"},
			],
		},
		"paid": {"text": ["Same time tomorrow. The furnace will be here. It's got nowhere to be.", "Door's behind me. Drink something."]},
		"paid_short": {"text": "It's a knack. You'll get it, or you'll get something. Door's behind me."},
		"tally": {
			"text": "Two heats, and you've been holding that fist shut since the second one. What was in the slag?",
			"choices": [
				{"text": "Slag.", "next": "kept", "do": "foundry_keep"},
				{"text": "Sallow's tally. He went in the ladle.", "next": "handed", "do": "foundry_hand"},
				{"text": "What happens if it's him?", "next": "happens"},
				{"text": "Give me a minute.", "next": "wait"},
			],
		},
		"happens": {
			"text": "Then he's dead on shift, and I write it down. He owed the company four hundred. Clause five, it goes to the next of kin. That's his mother, on Floor 9. With no tally he's only late, and she only has to wonder. There's twelve Kin for whoever brings it to me. So. What was in the slag?",
			"choices_from": "tally",
		},
		"wait": {"text": "Take it. I've got the pay book open and I'm paid by the hour."},
		"kept": {
			"text": "Slag. Good. That's what I'd have said. I'll put him down as late. He can be late for as long as he likes. Here's your money.",
			"next": "kept_after",
		},
		"kept_after": {"text": "The furnace door's open, if you've anything you want to put in it. I'll be looking at the clock for a bit."},
		"handed": {
			"text": "Well. That's him, then. I'll send it up to Intake, and Intake will send somebody up to Floor 9. Here's your pay, and the twelve. It's a clean tally. You must have wiped it.",
			"next": "handed_after",
		},
		"handed_after": {"text": "They'll want you on eleven a shift now. They like a person who hands things in. Door's behind me."},
	},
	"foundry_hand": {
		"start": {
			"text": ["Don't lean on that. Don't lean on anything.", "Two heats, then I can feel my face again.", "You're on Number Two ladle? Oh. No, nothing. Good luck."],
			"choices": [
				{"text": "What was Sallow like?", "next": "sallow", "unless": "foundry_told"},
				{"text": "What are we making?", "next": "making"},
				{"text": "Does it ever stop?", "next": "stop"},
				{"text": "Back to it.", "next": "bye"},
			],
		},
		"sallow": {"text": ["Quiet. He wrote to his mum on the back of the order slips. She's on nine. He was behind with the company, but who isn't.", "Careful. That's what gets me. He was the careful one."]},
		"making": {"text": ["It's on the board. It's never for anyone you've met.", "Something heavy. It's always something heavy. I asked for a day on spoons once."]},
		"stop": {"text": ["The furnace went out for an hour, when I was new. A man came down from head office to stand near it.", "If it stops it sets, and if it sets they send somebody in with a chisel. So, no."]},
		"bye": {"text": ["Mind your eyebrows.", "Watch the floor."]},
	},
	"foundry_faint": {
		"openings": [{"if": ["foundry_helped"], "next": "better"}],
		"start": {
			"text": "I'm all right. I'm only looking at the floor. It's a good floor. I've been on since yesterday.",
			"choices": [
				{"text": "Here. Have my water.", "next": "water", "cost": {"water": 1}, "set": "foundry_helped", "do": "foundry_water"},
				{"text": "Can't you go home?", "next": "home"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"home": {"text": "I'm doing my brother's shift, and then I'm doing mine. If I clock off I've done neither. Have you got any water?", "choices_from": "start"},
		"water": {"text": "Oh, that's cold. That's lovely. I'm Ysolde, I'm on the moulds. If Kolvane asks, I was checking the rivets.", "intro": true},
		"better": {"text": ["I can see in colour again. Thank you.", "Go on, before she counts us."]},
		"bye": {"text": "Mm. Mind the third rivet. It's hotter than the others."},
	},
}

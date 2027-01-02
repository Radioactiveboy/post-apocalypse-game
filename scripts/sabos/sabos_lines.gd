class_name SabosLines
extends RefCounted
## What they say in Sabo's on Floor 2 (Sabos), in DialogueLibrary's format,
## which looks here for ids it doesn't have.
##
## Flags: sabos_week_paid once you've paid the Kings for them
## (Sabos.PAID_FLAG), sabos_minder_dead once Haunch is
## (Sabos.MINDER_DEAD_FLAG).

const CONVERSATIONS := {
	"sabos_ilka": {
		"openings": [{"if": "sabos_minder_dead", "next": "dead"}, {"if": "sabos_week_paid", "next": "thanks"}],
		"start": {
			"text": "Morning. Or whatever it is. Beans, rice, water, and the potatoes are today's. Not the red shelf. That's not for sale. That's not for anything.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["What can I get you?", "Back again. Wipe your feet for my dad, he listens for it.", "Potatoes are going quick."],
			"choices_from": "menu",
		},
		"thanks": {
			"text": ["It's you. I put a bit by for you. Don't look at the window when I say that.", "First Friday in six years I've slept. What can I get you?"],
			"choices_from": "menu",
		},
		"dead": {
			"text": ["You know they'll send another one. They'll send two. ...It's very quiet, though. Isn't it quiet.", "I've mopped it. I've mopped it twice. What can I get you?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Go on, then.",
			"choices": [
				{"text": "Show me what you've got.", "shop": "sabos"},
				{"text": "Who's he, by the window?", "next": "haunch", "unless": "sabos_minder_dead"},
				{"text": "What do the Kings take?", "next": "cut"},
				{"text": "Why's it dearer than downstairs?", "next": "dear"},
				{"text": "How do you get food up here at all?", "next": "supply"},
				{"text": "Who are you?", "next": "who"},
				{"text": "That's all, thanks.", "next": "bye"},
			],
		},
		"haunch": {
			"text": "That's our protection. He protects us. He protects us from the window, mostly, and he protects the pies.",
			"choices_from": "menu",
		},
		"cut": {
			"text": "Money in the tin every week, and a shelf. It was a corner of a shelf. Then he said it looked untidy, being just a corner.",
			"choices_from": "menu",
		},
		"dear": {
			"text": "Because you're paying for two shops. Mine, and the one standing over there with his mouth full. I'm sorry. I'd put it on the tickets if I was allowed.",
			"choices_from": "menu",
		},
		"supply": {
			"text": "Up their stair, past their gate, and they weigh it. A sack leaves the ground floor full. It's not full by the time it gets here. The stairs are very hard on potatoes.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. That's my dad through the curtain, it's his name over the door. That's my Vesna on the shelves. We've had offers to leave. We haven't had anywhere to go.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Mind how you go. Go left out the door, it's quieter."},
	},

	"sabos_old": {
		"start": {
			"text": "Is that a customer? Ilka! There's a customer. ...Good boots. I heard them. You can sell to boots like that.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Boots! Come in, come in.", "I've been adding up. It doesn't come out.", "Is it busy? It sounds busy."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Sit, sit. Well, stand.",
			"choices": [
				{"text": "How long have you had the shop?", "next": "long"},
				{"text": "What was it like before the Kings?", "next": "before"},
				{"text": "Did the lifts really bring the stock up?", "next": "lifts"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll let you count.", "next": "bye"},
			],
		},
		"long": {
			"text": "All my life, this shop. My wife painted the front. She did the S twice, and you can still see it if the light's kind. It isn't.",
			"choices_from": "menu",
		},
		"before": {
			"text": "Before them there was the Tenants' Fund, and they wanted ten a week. Before that it was a man called Pim, with a dog. Everybody's always wanted something. These ones just want it louder.",
			"choices_from": "menu",
		},
		"lifts": {
			"text": "Every morning, five o'clock. Anselm Dray held the doors with his foot and we'd have a tonne out before the bell. I still wake up at five. I listen for it.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. There was a young one, but he's gone now. It was me.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Tell her the scale's off. Tell her it's always been off. In our favour!"},
	},

	"sabos_vesna": {
		"start": {
			"text": "If I look busy he doesn't talk to me. So talk to my back, all right?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still busy. Look how busy I am.", "Is he looking? Don't look. Is he?", "I've faced this shelf up nine times today."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "Does he give you trouble?", "next": "trouble", "unless": "sabos_minder_dead"},
				{"text": "What would happen if you didn't pay?", "next": "unpaid"},
				{"text": "What's behind the shop?", "next": "behind"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"trouble": {
			"text": "He eats. He stands there and he eats, and he tells Mum it's a good job he's here. I timed him. He's never once gone an hour.",
			"choices_from": "menu",
		},
		"unpaid": {
			"text": "Go and look at thirty-seven, round the other side of the stair. They took the door first, so everyone could watch the rest.",
			"choices_from": "menu",
		},
		"behind": {
			"text": "Us. Then a wall. Then Hask's pipes. When I was little I thought the knocking was somebody asking to come in, and I used to knock back.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Sabo, obviously. I'm the one who's getting out. I've been the one who's getting out for four years.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Take the tin at the back. The front ones have been handled."},
	},

	"sabos_haunch": {
		"start": {
			"text": "Protected premises. You're safe in here. You're welcome. That's two Kin. ...Nah. I'm joking. It's in the beans.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still protecting.", "Nobody's robbed it. That's 'cause of me.", "You touch that red shelf?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "What are you protecting them from?", "next": "from"},
				{"text": "Here. Give them this, and tell them to leave you alone this week.", "next": "paid", "cost": {"imperial_kin": 40}, "set": "sabos_week_paid", "do": "sabos_week", "unless": "sabos_week_paid"},
				{"text": "What's the red shelf?", "next": "shelf"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Carry on.", "next": "bye"},
			],
		},
		"from": {
			"text": "Kings. Say some Kings come in here and there's no King here. What then? They'd have the lot. So there's a King here.",
			"choices_from": "menu",
		},
		"paid": {"text": "For THEM? ...What's in it for you? Nah, don't tell me, I'll lose count. Right. Week's paid. Oi, Ilka! You've got a mate!"},
		"shelf": {
			"text": "Kings' shelf. For Kings. It's so we don't have to take stuff off the other shelves. It's a system. I thought of it.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Used to do doors. They said I was eating on the door. So now I do here.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Mind the bell. It goes off when you open the door. I've had a look and I don't know how."},
	},
}

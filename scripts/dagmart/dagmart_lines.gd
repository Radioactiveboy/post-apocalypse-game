class_name DagMartLines
extends RefCounted
## What Minato says at the Dag-Mart (DagMart), in DialogueLibrary's format,
## which looks here for ids it doesn't have. The "do" actions are
## DagMart.dialogue_action()'s, and the flags are listed there.

const CONVERSATIONS := {
	"dagmart_clerk": {
		"openings": [
			{"if": ["dagmart_till", "met_dagmart_docked"], "unless": "dagmart_squared", "next": "docked_again"},
			{"if": "dagmart_till", "unless": ["dagmart_squared", "met_dagmart_docked"], "next": "docked"},
			{"if": ["dagmart_night", "met_dagmart"], "next": "night"},
		],
		"start": {
			"text": "Welcome to Dag-Mart, everything, always. Do you have a points card? There aren't any points. I still have to ask.",
			"set": "met_dagmart",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Welcome to Dag-Mart, everything, always. Oh, it's you. Sorry. That bit comes out by itself.", "Hello again. Or it's still the first time. Is it still the first time?", "Welcome to... yes. Hello. Mind the doors, they get excited."],
			"choices_from": "menu",
		},
		"night": {
			"text": ["Welcome to Dag-Mart. It's curfew. We don't have curfew, we've got a sign.", "Come in, come in. Stay in the light as long as you like. Nobody's ever told me to make people leave.", "Night, is it? The tubes look the same to me."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else I can help you with today, or tonight?",
			"choices": [
				{"text": "Show me what you've got.", "shop": "dagmart"},
				{"text": "Who are you?", "next": "who"},
				{"text": "How long have you been on?", "next": "shifts"},
				{"text": "Is any of this food?", "next": "food"},
				{"text": "What's in the mystery rice ball?", "next": "mystery"},
				{"text": "Don't you shut for curfew?", "next": "curfew"},
				{"text": "Here. It's a real bun. Eat it.", "next": "fed", "unless": "dagmart_fed", "if": "heard_dagmart_shifts", "do": "dagmart_fed", "cost": {"steamed_bun": 1}},
				{"text": "Open the till.", "next": "till", "unless": "dagmart_till"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Minato. It's on the badge. The badge says TRAINEE as well. I've asked about that.",
			"intro": true,
			"choices_from": "menu",
		},
		"shifts": {
			"text": "This is my ninth. In a row, yes. My relief's a man called Minato, and when I rang him the phone behind the counter went. I think they've filled the rota in wrong.",
			"set": "heard_dagmart_shifts",
			"choices": [
				{"text": "Why don't you just go home?", "next": "home"},
				{"text": "When do you sleep?", "next": "sleep"},
				{"text": "Something else.", "next": "menu"},
			],
		},
		"home": {
			"text": "The doors count you out. If there's nobody on the till they lock, and then there'd be people who couldn't get batteries. Also it's a forty Kin fine.",
			"choices_from": "menu",
		},
		"sleep": {
			"text": "Between chimes. There's a good bit of cardboard back here. If the door goes I'm up and saying welcome before I've opened my eyes. I've welcomed a mop.",
			"choices_from": "menu",
		},
		"food": {
			"text": "Not by law. There's a notice. Food's got to have been alive, or near something that was. This is all food-style. The bento's good, though. The rice is nearly warm, if you believe the poster.",
			"choices_from": "menu",
		},
		"mystery": {
			"text": "Nobody knows. That's not me being fun, the box just says FILLING. I had one on Tuesday, and it was sweet, and then it was a prawn. It was all right.",
			"choices_from": "menu",
		},
		"curfew": {
			"text": "Dagbore's curfew, Dagbore's shop. The men who come out at night don't much like it in here. Too bright. You can see what they look like. So if you're ever stuck out there, come and read a magazine. I won't say anything.",
			"choices_from": "menu",
		},
		"fed": {
			"text": "Is that... it's hot. It's got a real onion in it. Sorry. Sorry, I'm fine, it's the steam. Here, take these. They went out of date at midnight and I'm meant to bin them. I've been meant to bin them for a week.",
			"give": {"dag_bento": 1, "overtime_can": 1},
			"choices_from": "menu",
		},
		"bye": {"text": ["Thank you for shopping at Dag-Mart. Please come again. Please.", "Mind how you go. Mind the doors.", "Have a nice, um. Which is it out there?"]},

		# The till: he won't stop you. That's what's wrong with it.
		"till": {
			"text": "All right. It isn't my till. It's just that it knows what's in it, and whatever's short comes off my wages. It's only twelve Kin. That's a shift.",
			"choices": [
				{"text": "Hand it over.", "next": "taken", "do": "dagmart_till"},
				{"text": "Keep it. Forget I asked.", "next": "kept"},
			],
		},
		"taken": {
			"text": "There. Thank you for shopping at Dag-Mart. That's ten in a row, then.",
			"give": {"imperial_kin": 12},
		},
		"kept": {
			"text": "Oh. Thanks. People don't, usually. Forget, I mean.",
			"choices_from": "menu",
		},
		"docked": {
			"text": "Welcome to Dag-Mart. It's you. They took it off my wages. It's fine. I've still got to serve you, there's a policy.",
			"set": "met_dagmart_docked",
			"choices_from": "docked_menu",
		},
		"docked_again": {
			"text": ["Welcome to Dag-Mart. Everything. Always.", "Do you have a points card."],
			"choices_from": "docked_menu",
		},
		"docked_menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "Show me what you've got.", "shop": "dagmart"},
				{"text": "Here's your twelve back.", "next": "squared", "do": "dagmart_square", "cost": {"imperial_kin": 12}},
				{"text": "Nothing.", "next": "docked_bye"},
			],
		},
		"squared": {
			"text": "You came back. You came back and you brought it with you. I don't know which button that is. I'll find a button.",
			"choices_from": "menu",
		},
		"docked_bye": {"text": "Please come again."},
	},
}

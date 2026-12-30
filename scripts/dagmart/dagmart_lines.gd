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
				{"text": "What's behind the staff door?", "next": "upstairs"},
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
		"upstairs": {
			"text": "A ladder. Then upstairs, where we live. Me and Minato, and the other one. I haven't been up since my first shift. I'm told I've got a bed. You can't get to it from in here, the bolt's rusted. You have to go right round to the corridor.",
			"choices_from": "menu",
		},
		"fed": {
			"text": "Is that... it's hot. It's got a real onion in it. Sorry. Sorry, I'm fine, it's the steam. Here, take these. They went out of date at midnight and I'm meant to bin them. I've been meant to bin them for a week. And go up, if you like, if you want a sit down. Round the back, staff door. I'll take it off the latch. Tell Minato it's his turn.",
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
	# Upstairs (DagMartFlat): the relief.
	"dagmart_relief": {
		"openings": [{"if": "dagmart_snuck", "unless": ["dagmart_fed", "met_dagmart_relief"], "next": "burglar"}],
		"start": {
			"text": "Shoes. Never mind. You're the one who gave him a bun. He rang up. Well, he shouted. He cried a bit, he said it was steam.",
			"set": "met_dagmart_relief",
			"choices_from": "menu",
		},
		"burglar": {
			"text": "If you're robbing us, the locker's the good one, and I can't stop you, I've got a pan on. If you're from the company, I'm asleep.",
			"set": "met_dagmart_relief",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Mind the hatch. We've lost two Minatos down that.", "It's rice. It was rice. It's coming back round to rice.", "Sit anywhere. Not there. That's wet."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "He's on his ninth shift. Go down and relieve him.", "next": "relieve"},
				{"text": "What are you cooking?", "next": "cooking"},
				{"text": "Who sleeps in the fourth bed?", "next": "fourth"},
				{"text": "What about the two outside, at night?", "next": "militia"},
				{"text": "I'll get out of your way.", "next": "bye"},
			],
		},
		"who": {
			"text": "Minato. We all are. They only had the one badge done, and it was cheaper to hire to it.",
			"intro": true,
			"choices_from": "menu",
		},
		"relieve": {
			"text": "I would. I've got my cap on, look. But the rota says Minato's on, and Minato is on. If I go down there'll be two of us, and then one of us is stealing hours.",
			"choices_from": "menu",
		},
		"cooking": {
			"text": "Write-offs. You take everything that's gone off and you put it together, and it sort of cancels out. Don't lift the lid, it's holding something down.",
			"choices_from": "menu",
		},
		"fourth": {
			"text": "Nobody. It came with the job. We think it's for whoever's next. We don't sit on it.",
			"choices_from": "menu",
		},
		"militia": {
			"text": "Osk and Bray. They're all right. They're here for the windows. A window's ninety Kin. I looked up what I am, and I'm on the same page, but further down.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Down's quicker than up. Hold on, though.", "Tell him... no. Tell him well done."]},
	},
	# Outside, through curfew (MilitiaPatrol).
	"militia_osk": {
		"openings": [{"if": "dagmart_till", "unless": "dagmart_squared", "next": "till"}],
		"start": {
			"text": "Halt! Who goes... you can go. You're allowed, it's a shop. I just have to say the first bit.",
			"set": "met_militia_osk",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Halt. Hello.", "All quiet. I'm not meant to say that, Bray says it makes it stop."],
			"choices_from": "menu",
		},
		"till": {
			"text": "There was a report of a till. I'm meant to look for somebody who looks like you. I looked. I'm looking at the shutters now.",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Was there something? I've got to keep up, or I'm lost.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What are you guarding?", "next": "guarding"},
				{"text": "Is that a saucepan?", "next": "helmet"},
				{"text": "Carry on.", "next": "bye"},
			],
		},
		"who": {
			"text": "Private Osk, Dagbore Militia. I came in for batteries. They said sign here for your batteries.",
			"intro": true,
			"choices_from": "menu",
		},
		"guarding": {
			"text": "The windows. They put shutters on so nobody'd break the windows, and then somebody nicked a shutter. So now it's us, for the shutters.",
			"choices_from": "menu",
		},
		"helmet": {
			"text": "It's a helmet. It's got a handle so you can carry it. It was issued with a lid.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Yes. Carrying on. Which way were we going?", "Stay in the light. That's not an order. I can't do orders."]},
	},
	"militia_bray": {
		"start": {
			"text": "Dagbore Militia, night patrol. The shop's open, the shutters are shut, and it's curfew everywhere you're not standing on the mat. Any questions?",
			"set": "met_militia_bray",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Four corners, nine shutters, one Osk. All present.", "You again. Buy something or be somewhere."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Aren't you going to do me for curfew?", "next": "curfew"},
				{"text": "Do you get paid for this?", "next": "paid"},
				{"text": "What happens if there's trouble?", "next": "trouble"},
				{"text": "Night, then.", "next": "bye"},
			],
		},
		"who": {
			"text": "Lance-Private Bray. The stripe's marker pen, but they saw me do it and nobody said no.",
			"intro": true,
			"choices_from": "menu",
		},
		"curfew": {
			"text": "That's wardens. Harrow's got a baton and a form for it. We've got a pole each, and one form between us, and it's about shutters.",
			"choices_from": "menu",
		},
		"paid": {
			"text": "In points. For the card. I've got four thousand and there's nothing to spend them on. He told you about the points?",
			"choices_from": "menu",
		},
		"trouble": {
			"text": "Osk shouts halt, and I hit it. If that till rings, or we see somebody at the staff door who isn't staff, that's trouble. Otherwise I'd rather not. My shoulder's bad.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Night. Mind the thugs, they come out about now.", "Move along. Or don't, it's a shop."]},
	},
}

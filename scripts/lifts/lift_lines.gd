class_name LiftLines
extends RefCounted
## What's said in the lift works (LiftWorks), in DialogueLibrary's format.
## Dunmore's side of it is in DialogueLibrary ("mechanic"), and Berta
## Kolvane's in FoundryLines.

const CONVERSATIONS := {
	# Yone Kuramoto, the last lift attendant.
	"lift_attendant": {
		"openings": [
			{"if": ["lift_rode"], "next": "in_service"},
			{"if": ["lift_running"], "unless": ["lift_thanked"], "next": "runs"},
			{"if": ["lift_running"], "next": "in_service"},
		],
		"start": {
			"text": "Going up? I'm so sorry. The lifts are out of service. Please accept our apologies, and this boiled sweet, which is also out of service.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Welcome back. All floors are currently unavailable.", "Good shift. Mind the gap. There's only gap, at present.", "You came back. People do say they will."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "How may I help?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What happened to the lifts?", "next": "what", "unless": "lift_running"},
				{"text": "Can they be mended?", "next": "mend", "unless": ["lift_told", "lift_running"]},
				{"text": "How do I get through that gate?", "next": "gate", "if": "lift_told", "unless": "lift_gate"},
				{"text": "The gate's open. What first?", "next": "power", "if": "lift_gate", "unless": "lift_power"},
				{"text": "There's power. What now?", "next": "relays", "if": "lift_power", "unless": "lift_relays"},
				{"text": "The relays are clicking.", "next": "gear", "if": "lift_relays", "unless": "lift_geared"},
				{"text": "The wheel's in.", "next": "rope", "if": "lift_geared", "unless": "lift_roped"},
				{"text": "It's hanging on its rope.", "next": "test", "if": "lift_roped", "unless": "lift_running"},
				{"text": "I took the Kings' power for it.", "next": "fed_gym", "if": "lift_fed_gym"},
				{"text": "I took the bull's power for it.", "next": "fed_sign", "if": "lift_fed_sign"},
				{"text": "I took the heating for it.", "next": "fed_heat", "if": "lift_fed_heat"},
				{"text": "What about Lifts 1 and 3?", "next": "others"},
				{"text": "Who's the shrine for?", "next": "shrine", "if": "lift_gate"},
				{"text": "I'll get on.", "next": "bye"},
			],
		},
		"who": {
			"text": "{name}, lift attendant, Lift 2. Forty-one years. They let us all go by letter, and the letter was sent up to the top floor, by lift. So I've not had it. Until I have it, I'm on shift.",
			"intro": true,
			"choices_from": "menu",
		},
		"what": {
			"text": "One at a time, and then all at once. Dagbore took our feeder for the floors that pay. Somebody had the copper out of the relays. Then Lift 2 lost her wheel, and her rope had to come off before it came off by itself. I wrote each of them down in the fault book. Nobody's been to read it.",
			"choices_from": "menu",
		},
		"mend": {
			"text": "One could. Lift 2. She wants power, relays, a wheel for her gearbox and a rope, in that order, and then somebody with steady hands on the lever. It's all through the machine hall. I'd go myself, but I'm not permitted past the gate. It's a sign. I put it up.",
			"set": "lift_told",
			"choices_from": "gate_ask",
		},
		"gate_ask": {
			"text": "Well?",
			"choices": [
				{"text": "How do I get through the gate?", "next": "gate"},
				{"text": "I'll see what I can do.", "next": "hope"},
			],
		},
		"hope": {
			"text": "Oh. Nobody's said that since the last one, and he went for his lunch. Thank you. I'll hold the door. It's a figure of speech.",
			"choices_from": "menu",
		},
		"gate": {
			"text": "Properly, you'd have a permit from the Residents' Association. Improperly, it's an old lock, and I'm very deaf, and I'll be looking out of the window. There's no view. I shall be some time.",
			"choices_from": "menu",
		},
		"power": {
			"text": "Substation, on the left at the bottom. The fuse board's missing its fuses. Two packs from Mr Arata will fill it. Then there are three feeders, and every one of them is somebody's. You'll have to choose. I'm sorry. I only ever had to choose between up and down.",
			"choices_from": "menu",
		},
		"relays": {
			"text": "The tall racks behind me. Lift 2's is the middle one. Two coils and a board, all from Mr Arata, and then the traces want turning till the current gets from one side to the other. When it's right it'll sound like applause. I've missed it.",
			"choices_from": "menu",
		},
		"gear": {
			"text": "Then she'll want her wheel. Bronze, about so big, off the winding machine. Foundry 9 cast the first ones. Ask whoever runs Number Two line. Or there's Lift 1's, if you've the heart to. I've not. I used to say good night to her.",
			"set": "lift_gear_wanted",
			"choices_from": "menu",
		},
		"rope": {
			"text": "There's a new rope in the store, on the right. It's been there so long it's had birthdays. Hook the reel to the crane, let it swing over, and haul. Three good hauls. Say something nice to it. I always did.",
			"choices_from": "menu",
		},
		"test": {
			"text": "Then it's the lever on my desk. Bring her level with each floor and hold her there. Gently. She was never a lift for people in a hurry. I'll do the announcements.",
			"choices_from": "menu",
		},
		"fed_gym": {
			"text": "The gym. Well. They'll have to pick up things that aren't plugged in. I believe that was the original idea.",
			"choices_from": "menu",
		},
		"fed_sign": {
			"text": "That sign's shone in at my window every night for years. I'd forgotten it could be dark in here. I've had the best sleep of my life, and I was on shift.",
			"choices_from": "menu",
		},
		"fed_heat": {
			"text": "Ah. They'll be cold on one to four. I've a drawer of lost scarves. I'll take them round. In the lift, when there is one.",
			"choices_from": "menu",
		},
		"others": {
			"text": "Lift 1's seized solid. She's earned it. Lift 3 went down one night with nobody in her, and we never heard her land. We put a cone out.",
			"choices_from": "menu",
		},
		"shrine": {
			"text": "The lifts. And whoever's in them. You give an orange and you ask for an even number. It's silly. In forty-one years I've not dropped anybody.",
			"choices_from": "menu",
		},
		"runs": {
			"text": "Listen. No, listen. That's her. She's between two and three and there's nobody holding her up but a rope. Here. Forty-eight Kin, one for every floor. It was my retirement collection. I collected it.",
			"set": "lift_thanked",
			"give": {"imperial_kin": 48},
			"next": "runs_more",
		},
		"runs_more": {
			"text": "Ground, one and two, for now. The other floors will come when somebody mends their doors. Take her from the lobby. I'll be in the car. I've been practising.",
			"choices_from": "menu",
		},
		"in_service": {
			"text": ["Lift 2 is in service. I can say that now. Lift 2 is in service.", "Ground, one and two. Please have your floor ready.", "A gentleman said thank you yesterday. I've written it in the fault book."],
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind the doors, please.", "Thank you for not riding with us today.", "Watch your step. It's a big one."]},
	},
}

const BARKS := {
	"lift_attendant": ["Going up. In due course.", "Please stand clear of the doors.", "Third floor: linens, lamps, regret.", "We apologise for the delay."],
}

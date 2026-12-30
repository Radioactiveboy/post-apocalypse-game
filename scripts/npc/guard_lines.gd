class_name GuardLines
extends RefCounted
## What guards say about their shifts (GuardRota), and the conversations of
## the ones who relieve the guards you know (GuardCast, PodGuard.PEOPLE), in
## DialogueLibrary's format. {relief} and {relief_at} are whoever's on next and
## when; GuardRota fills them in.

const GRUMBLES: Array = [
	"Nearly there. Nearly there.", "My feet have clocked off already.", "Who designed these boots?", "Not long now.",
	"If I lean, I'm asleep.", "Same wall. Same bit of wall.",
]
## [the relief, the one going off]
const HANDOVERS: Array = [
	["You're relieved. Anything?", "Nothing. All day. Beautiful."],
	["My shift. Go and sit down.", "I'm going to lie down. In the plate."],
	["Post's mine.", "It's yours. Don't lean on it."],
	["You're late going off.", "You're late coming on."],
]
const KINGS_GRUMBLES: Array = [
	"Knees are going.", "Bat's getting heavy.", "Everybody's asleep but me.", "Where is he? He's late.",
	"Fifteen beds. Right there.", "I could eat a bench.",
]
const KINGS_HANDOVERS: Array = [
	["Go on. Bed. I've got it.", "Took you long enough."],
	["Anyone try it?", "Nobody worth a nail."],
	["You look dead.", "I feel dead. Don't let them wake up."],
	["King says you're on the bench at six.", "King can hold it for me."],
]

const CONVERSATIONS := {
	# Anybody on the way to a post or home from one.
	"guard_off_post": {
		"start": {"text": ["Not now. I'm walking.", "Talk to whoever's on the door.", "I'm between things. The things are standing up and sitting down.", "Off the clock. Or not on it yet. Either way."]},
		"again": {"text": ["Not now. I'm walking.", "Talk to whoever's on the door.", "You again. Door. Ask at the door."]},
	},

	# One of the pods' three upstairs, sat down (KingsCrew).
	"pod_guard_resting": {
		"start": {"text": ["Off shift. Pods are downstairs, and so's whoever's minding them.", "Sat down. First time today. Don't ruin it."]},
		"again": {"text": ["I know you. I know you from standing up.", "You came all the way up here to watch me sit?", "It's nice, isn't it. Sitting."]},
	},

	# Rivet: the early shift at the sleep pods.
	"pod_guard_rivet": {
		"start": {
			"text": "Morning! Is it morning? It's morning. You here to start something? You can say yes.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Anything happening? Tell me something's happening.", "You're up early. Or late. Which?", "Still here! Still standing!"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else? I've got hours.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Where's Dozer?", "next": "dozer"},
				{"text": "What did you do to the bat?", "next": "bat"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Rivet. Small, goes in hard, holds everything up. I thought of that. Slab said it was because I'm short.",
			"intro": true,
			"choices_from": "menu",
		},
		"dozer": {
			"text": "Dozer does nights. Nights is when it kicks off. I get the bit after, when they've all gone home and there's a tooth on the step. I've ASKED for nights.",
			"choices_from": "menu",
		},
		"bat": {
			"text": "Extra nail. There, near the end. Dozer says she was balanced before. I say now she's INTERESTING.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief} takes over at {relief_at}. Then it's up the Kings' stair, two eggs, and I fall over.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Come back if you see anyone suspicious! Or bring them!", "Fine. Fine. I'll just stand here.", "Mind the tooth."]},
	},

	# Gantry: days at the sleep pods.
	"pod_guard_gantry": {
		"start": {
			"text": "Afternoon. Beds are inside, trouble isn't. Let's keep the two apart.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Same boots as last time. Good boots.", "You're walking better than you were.", "Back again. I don't mind. It's company."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Go on. I'm not going anywhere.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "You're old, for a King.", "next": "old"},
				{"text": "See anything interesting?", "next": "seen"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "I'll let you stand.", "next": "bye"},
			],
		},
		"who": {
			"text": "Gantry. I was holding things up for this lot when they were lifting tins of beans.",
			"intro": true,
			"choices_from": "menu",
		},
		"old": {
			"text": "There's two ways to get old in the Kings. One's being very good. The other's standing outside a hotel. I've done both.",
			"choices_from": "menu",
		},
		"seen": {
			"text": "Everything. Nobody looks at the man with the bat's face, so they never notice it's looking at theirs. You'd be surprised who sleeps in a drawer. I won't tell you. That's why they keep coming.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief} comes down at {relief_at}. It's the stairs that hurt. Not the standing. Three flights up to the bunks, and every one of them's got longer.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Go steady.", "Eyes up, on the concourse.", "I'll be here. Till I'm not."]},
	},

	# Officer Pell: nights outside the Wesland Terminus.
	"wesland_guard_night": {
		"start": {
			"text": "Terminus is open. I'm awake. Those are the two facts I'm cleared to give you.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Citizen. It's late. It's always late.", "Still up? The ledgers will still be there tomorrow. They're always there.", "Hands visible. Thank you. Carry on."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else for the log?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What goes in the log?", "next": "log"},
				{"text": "I'm looking for work.", "next": "work"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "Nothing. Going.", "next": "bye"},
			],
		},
		"who": {
			"text": "Officer Pell, Wesland Security, badge four-five-zero. One after Vosk. In everything.",
			"intro": true,
			"choices_from": "menu",
		},
		"log": {
			"text": "Who comes up the stairs. Who goes down them. Noises. Last night there were nine noises. They asked me to be more specific, so tonight I'm drawing them.",
			"choices_from": "menu",
		},
		"work": {
			"text": "Clerk's inside. Check in, sit down, move numbers from one place to another. The night rate's the same as the day rate. I asked.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief} has the post from {relief_at}. To the minute. I've never once seen that officer sit down.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind the stairs. They're in the log.", "Noted.", "Move along. Quietly, if you can."]},
	},

	# Warden Tull: days at the Employment Centre.
	"dagbore_guard_day": {
		"start": {
			"text": "Signing on? Doors are behind me. Not signing on? The rest of the block's behind you.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["One queue, one direction.", "Mind the shield. I've just done the bronze.", "In you go, or along you go."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "And?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What are the scratches on the shield?", "next": "scratches"},
				{"text": "Where's the other warden?", "next": "harrow"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "Moving along.", "next": "bye"},
			],
		},
		"who": {
			"text": "Site Warden Tull. Two years on the slag gate, now this. There's a draught. I love the draught.",
			"intro": true,
			"choices_from": "menu",
		},
		"scratches": {
			"text": "One for everybody who goes in and signs. I thought I'd do another row for the ones who come back to say how it's going. There's room for it. There's a lot of room.",
			"choices_from": "menu",
		},
		"harrow": {
			"text": "Harrow has the nights, when the thugs are out. Asked for them. I clean up the step in the morning and we don't discuss it.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief}, {relief_at}. Then I take the helmet off and find out what shape my head is.",
			"choices_from": "menu",
		},
		"bye": {"text": ["The fire waits for no man.", "Off you go.", "Watch your fingers in the doors."]},
	},

	# Contractor Lisk: days at RuneTech.
	"rune_guard_day": {
		"start": {
			"text": "Hi, welcome to RuneTech, please don't. That's the short version. There's a long version, it's laminated.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Hi, welcome back, please still don't.", "No incidents today! I've got a chart.", "Scanner's in a mood. Walk through like you mean it."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else I'm allowed to help with?",
			"choices": [
				{"text": "What's the long version?", "next": "long"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Is it a good job?", "next": "job"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "I won't, then.", "next": "bye"},
			],
		},
		"long": {
			"text": "Please don't draw, point, brandish, demonstrate, re-enact or lick. Somebody licked one. That's why it's laminated.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Contractor Lisk. Day cover. I'm a contractor's contractor, so if you hit me it's three separate insurance claims.",
			"intro": true,
			"choices_from": "menu",
		},
		"job": {
			"text": "Ten per cent off guns and I'm not allowed one. The armour's mine to keep if I last a year. Nobody's told me how many people have worn it.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief}'s on from {relief_at}. Paid per incident, that one. I'm salaried. It makes us want very different things.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Have an adequate day!", "Thank you for not!", "Mind the scanner."]},
	},

	# Warden Sato: evenings outside the pharmacy, and shut in it all night.
	"morami_guard_night": {
		"start": {
			"text": "Good evening. You are standing on Morami's doorstep. Please be worthy of it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Good evening. Your pulse is up.", "You came back. They do.", "Hands, please. Lovely."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Do go on.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What are you humming?", "next": "hum"},
				{"text": "What's it like in there at night?", "next": "night"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "Moving along.", "next": "bye"},
			],
		},
		"who": {
			"text": "Warden Sato. I volunteered for the lower blocks. People always ask me to say that part again.",
			"intro": true,
			"choices_from": "menu",
		},
		"hum": {
			"text": "Was I? It's the tune the Mora-Doc plays before you go under. Four notes. I've never heard the fifth. Nobody has.",
			"choices_from": "menu",
		},
		"night": {
			"text": "White. Quiet. The shutters come down and it's the two of us, me and the vial. I keep to my side of the room.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief} relieves me at {relief_at}. We bow. It takes eleven seconds and it's the best part of the day.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Good health.", "Walk gently.", "Live long. It's encouraged."]},
	},
}

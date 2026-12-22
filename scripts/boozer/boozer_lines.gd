class_name BoozerLines
extends RefCounted
## What everyone in the Baseline Boozer says: conversations (in
## DialogueLibrary's format, which looks here for ids it doesn't have).
## The "do" actions are BaselineBoozer.dialogue_action()'s.

const CONVERSATIONS := {
	# Barlow, behind the bar.
	"boozer_landlord": {
		"start": {
			"text": "Mind the step, there isn't one. That's the baseline: nought point nought metres. Everything in this hive's measured up from my floor. What're you having?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Usual? You've not been in long enough to have a usual. What'll it be?", "You're letting the smell out. In or out. What're you having?", "Still standing, are you? We can fix that."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "Pint of Baseline Bitter.", "next": "poured", "do": "pour_bitter", "cost": {"imperial_kin": 2}, "unless": "boozer_cut_off"},
				{"text": "Sump Stout.", "next": "poured", "do": "pour_stout", "cost": {"imperial_kin": 3}, "unless": "boozer_cut_off"},
				{"text": "A Foundry Rotgut.", "next": "poured_rotgut", "do": "pour_rotgut", "cost": {"imperial_kin": 4}, "unless": "boozer_cut_off"},
				{"text": "Same again, Barlow. Go on.", "next": "cut_off", "if": "boozer_cut_off"},
				{"text": "Just water.", "next": "poured_water", "do": "pour_water", "cost": {"imperial_kin": 1}},
				{"text": "Anything to take away?", "shop": "barlow"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Why's it called the Baseline?", "next": "name"},
				{"text": "What's the word in here?", "next": "gossip"},
				{"text": "What about curfew?", "next": "curfew"},
				{"text": "I'm off.", "next": "bye"},
			],
		},
		"poured": {
			"text": ["There. Settle it a minute. Or don't, they never do.", "One on the bar. That's a clean glass, so show some respect.", "Get that down you. It's not getting any warmer."],
			"choices_from": "menu",
		},
		"poured_rotgut": {
			"text": ["Small glass, big mistake. On the bar.", "Don't breathe in while you're drinking it. Don't breathe out near the lamps."],
			"choices_from": "menu",
		},
		"poured_water": {
			"text": ["Water. Filtered twice. Don't ask what was in it the first time.", "Wise. Tell nobody I sold you that."],
			"choices_from": "menu",
		},
		"bar_full": {
			"text": "You've three on the bar already. Drink those, then we'll talk. Here's your Kin back.",
			"choices_from": "menu",
		},
		"cut_off": {
			"text": "No. You're holding my bar up, or it's holding you up, and either way that's enough. Water, or the door.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Twenty-six years on the docks till a pallet came down on my back. Loaders' Union paid out in kegs. So. I opened a pub.",
			"intro": true,
			"choices_from": "menu",
		},
		"name": {
			"text": "See the brass line on the wall by the darts? Survey mark. When they built the hive they needed a nought to count from, and this is it. Go up, you're a number. Down here you're a nothing, same as everyone. That's worth drinking to.",
			"choices_from": "menu",
		},
		"gossip": {
			"text": [
				"Water's up again, so the bitter's up again. No it isn't. I just like watching your face.",
				"Kings come in at the end of the week with their hand out. I put money in it and they go away. That's what's called a business relationship.",
				"The Employment Centre took on forty for the foundries. Thirty-one came back. The nine are doing better, the poster says.",
				"Lenk over there with the dice. Lovely lad. Count your fingers after.",
				"Tam swears he's seen the sky. Ask him about it when you've got an hour you don't want.",
			],
			"choices_from": "menu",
		},
		"curfew": {
			"text": "At curfew I bolt the door and it's not a public house any more, it's friends round. Wardens know. Wardens drink. You knock, I'll open.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind the step.", "Glass back on the bar.", "Go steady. Up's that way."]},
	},
	# Old Tam, at the bar since before the bar.
	"boozer_tam": {
		"start": {
			"text": "Sit, sit. No, not there, that's Horace's. He's dead, but it's his.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["There you are! Were you here before? I was.", "Ahh, my friend. My friend! What's your name?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "I've another one, if you've the time.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "They say you've seen the sky.", "next": "sky"},
				{"text": "What's under the ground floor?", "next": "under"},
				{"text": "Who was Horace?", "next": "horace"},
				{"text": "Let me get you a pint.", "next": "pint", "cost": {"imperial_kin": 2}, "do": "tam_pint", "unless": "tam_treated"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Tam. Old {name}, they say, but they said that when I was forty. I greased the lifts. All of them. When they went up they went up on my grease.",
			"intro": true,
			"choices_from": "menu",
		},
		"sky": {
			"text": "Once. A panel blew off on two-hundred-and-something and there it was. You know what it looked like? A ceiling. But further. I've never been right since. It just kept being further.",
			"choices_from": "menu",
		},
		"under": {
			"text": "Barlow says this is nought. Ha! There's stairs in the cellar going down. I went down eleven floors with a lamp. There's doors down there. With numbers on. Counting up.",
			"set": "tam_told_cellar",
			"choices_from": "menu",
		},
		"horace": {
			"text": "Best darts player on the ground floor. Threw a perfect finish, turned round to take a bow, and died. Barlow left the darts in the board a month. Best funeral I ever went to.",
			"choices_from": "menu",
		},
		"pint": {
			"text": "You're a prince. Not the prince. A better one. Here, I found this in a lift shaft. Fits something, everything fits something.",
			"set": "tam_treated",
			"give": {"lockpick": 1},
			"choices_from": "menu",
		},
		"bye": {"text": ["Leave the stool. That's Horace's.", "Going up? Tell them the grease wants doing."]},
	},
	# Lenk and his dice.
	"boozer_lenk": {
		"start": {
			"text": "You look like somebody whose luck's about to turn. Two dice each, high throw takes it. Friendly game. Everyone's friendly here.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["The champion returns. Same dice, same table.", "I was just saying, where's my favourite customer? Opponent. Opponent, I said."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Another throw?",
			"choices": [
				{"text": "I'll throw for two.", "do": "dice_2", "next": "win", "cost": {"imperial_kin": 2}, "unless": "lenk_done"},
				{"text": "I'll throw for five.", "do": "dice_5", "next": "win", "cost": {"imperial_kin": 5}, "unless": "lenk_done"},
				{"text": "I'll throw for ten.", "do": "dice_10", "next": "win", "cost": {"imperial_kin": 10}, "unless": "lenk_done"},
				{"text": "Let me see those dice.", "next": "caught", "if": "lenk_suspect", "unless": "lenk_done"},
				{"text": "Who are you, then?", "next": "who"},
				{"text": "What do you do when you're not losing?", "next": "trade"},
				{"text": "Not today.", "next": "bye"},
			],
		},
		"win": {
			"text": ["{you} to you, {me} to me. Well, look at that. Take it, take it. I'm smiling, aren't I?", "{you} beats {me}. It does, I checked. There's your money."],
			"choices_from": "menu",
		},
		"lose": {
			"text": ["{you} to you... and {me}. Oh, that's cruel. I hate to see it. Truly.", "You threw {you}, I threw {me}. Closer than it looked, and it didn't look close."],
			"choices_from": "menu",
		},
		"draw": {
			"text": "{you} all. Nobody's a winner, which makes it the most honest game in the hive. Have your stake back.",
			"choices_from": "menu",
		},
		"caught": {
			"text": "These? They're just... worn. On one side. Look, keep your voice down, Barlow's got a mallet back there. Five Kin and we never played. Alright? Alright.",
			"set": "lenk_done",
			"give": {"imperial_kin": 5},
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I'm in redistribution. Money comes in that door with people who don't deserve it, and I sit here and think about that.",
			"intro": true,
			"choices_from": "menu",
		},
		"trade": {
			"text": "I listen. Everybody down here's got one thing worth knowing and they'll tell it to a man who's just lost to them. Nix, now, he's got more than one. If he comes in with his coat on, buy something.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Luck keeps, you know. It doesn't. But it's nice to say.", "Table's always open."]},
	},
	# Two off the late shift at the Dagbore foundries.
	"boozer_dorn": {
		"start": {
			"text": "If you're from the foundry, we clocked off. If you're not, sit down, you're making the place look busy.",
			"choices_from": "menu",
		},
		"again": {"text": ["Back again? You must've had a worse shift than us.", "Hey. Still breathing. Good."], "choices_from": "menu"},
		"menu": {
			"text": "Go on, then.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What's the foundry like?", "next": "foundry"},
				{"text": "Is Dagbore hiring?", "next": "hiring"},
				{"text": "What happened to your hand?", "next": "hand"},
				{"text": "Enjoy your drink.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Ladle crew, number six furnace. This lump's Odd. He's on the hammers, so you'll have to shout.", "intro": true, "choices_from": "menu"},
		"foundry": {"text": "Hot. You sweat it all out in the first hour and then you're just cooking. They've a big brass bull on the wall. You're meant to touch it for luck. Nobody touches it. It's forty degrees too hot to touch.", "choices_from": "menu"},
		"hiring": {"text": "Always. Ask yourself why it's always. The Employment Centre's round the west side: sign there, mind what you sign. Read the back of the form. Odd didn't read the back of the form.", "choices_from": "menu"},
		"hand": {"text": "Splash. Three years back. They docked me for the metal. It was in my hand, see, so technically I'd removed it from the premises.", "choices_from": "menu"},
		"bye": {"text": ["We are.", "One more and home. That's what I said three ago."]},
	},
	"boozer_odd": {
		"start": {"text": "WHAT?", "choices_from": "menu"},
		"again": {"text": ["WHAT? Oh. You.", "EVENING. Is it evening?"], "choices_from": "menu"},
		"menu": {
			"text": "SAY AGAIN?",
			"choices": [
				{"text": "WHO ARE YOU?", "next": "who"},
				{"text": "Too many years on the hammers?", "next": "hammers"},
				{"text": "What was on the back of the form?", "next": "form"},
				{"text": "NEVER MIND.", "next": "bye"},
			],
		},
		"who": {"text": "{name}! It's short for something. I forget. IT WAS LONGER.", "intro": true, "choices_from": "menu"},
		"hammers": {"text": "Eleven! No, it's quiet, I like it. I feel it in my feet when it's my round. Everyone starts looking at me and the floor goes still.", "choices_from": "menu"},
		"form": {"text": "Forty years. On the back it says forty years. In little letters. Dorn reads me things now.", "choices_from": "menu"},
		"bye": {"text": ["YOU TOO.", "NO, IT'S DORN'S ROUND."]},
	},
	# A Wesland clerk who isn't here.
	"boozer_clerk": {
		"start": {"text": "I'm not here. If anybody from the Terminus asks. I'm in bed with a stomach.", "choices_from": "menu"},
		"again": {"text": ["Still not here.", "Did anyone ask? Nobody asked? Hm. Nobody asked."], "choices_from": "menu"},
		"menu": {
			"text": "Was there something?",
			"choices": [
				{"text": "Who isn't here?", "next": "who"},
				{"text": "What do you do at Wesland?", "next": "work"},
				{"text": "Why drink down here?", "next": "why"},
				{"text": "I never saw you.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Assistant Sub-Clerk, Discrepancies. Please don't write that down.", "intro": true, "choices_from": "menu"},
		"work": {"text": "When two numbers don't match I decide which one was a person. Mostly it's the smaller one. Would you mind if we talked about something else? Anything.", "choices_from": "menu"},
		"why": {"text": "On the mezzanine the drinks have a camera in the ceiling over them. Here, well, there's Tam. He sees everything. But he remembers it differently.", "choices_from": "menu"},
		"bye": {"text": "Thank you. Nor I you. Goodbye. Who said that?"},
	},
	# The two at the dartboard.
	"boozer_vosk": {
		"start": {"text": "Shh. He's throwing. Not that it matters. Not that it's ever mattered.", "choices_from": "menu"},
		"again": {"text": ["Winner stays on. That's me. I've been on nine days.", "Stand there. No, further. He pulls left."], "choices_from": "menu"},
		"menu": {
			"text": "Quick, it's nearly my throw.",
			"choices": [
				{"text": "Who are you two?", "next": "who"},
				{"text": "Who's winning?", "next": "score"},
				{"text": "Do you two ever fight?", "next": "fight"},
				{"text": "Good luck.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. That's Teller. We drive the ration haulers, him by day and me by night. This is the only hour we're both awake.", "intro": true, "choices_from": "menu"},
		"score": {"text": "Me. Four hundred and six games to three hundred and ninety. He says he's counted different. He counts like he throws.", "choices_from": "menu"},
		"fight": {"text": "Us? No. Couple of times a week. It's not a fight, it's a scoring dispute.", "choices_from": "menu"},
		"bye": {"text": "Don't need it. HE needs it."},
	},
	"boozer_teller": {
		"start": {"text": "Did you see that? That was in. Vosk'll say it was on the wire. You saw it, it was in.", "choices_from": "menu"},
		"again": {"text": ["You! You're a witness. Stand by the board.", "Four hundred to three-ninety-nine. To me. Don't ask him."], "choices_from": "menu"},
		"menu": {
			"text": "Make it quick, I'm in the zone.",
			"choices": [
				{"text": "What's your name?", "next": "who"},
				{"text": "What's that brass line on the wall?", "next": "line"},
				{"text": "It was on the wire.", "next": "wire"},
				{"text": "It was in.", "next": "in"},
				{"text": "I'll let you throw.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Day hauler, Depot 7. If your rations are ever late, it's him.", "intro": true, "choices_from": "menu"},
		"line": {"text": "The baseline. Nought. Board's hung off it, exact, one point seven three. Only thing in this whole hive anybody's measured properly.", "choices_from": "menu"},
		"wire": {"text": "He's paid you. How much? How much has he paid you?", "choices_from": "menu"},
		"in": {"text": "THANK you. Vosk! VOSK! Independent witness!", "choices_from": "menu"},
		"bye": {"text": "Watch and learn."},
	},
	# Gorrick, looking for a fight (BoozerBrawler).
	"boozer_trouble": {
		"start": {"text": "You. You're in my spot. You've been in my spot since... since I got 'ere. You laughing?", "choices_from": "menu"},
		"again": {"text": "You. AGAIN. Same face. I never forget... what was it?", "choices_from": "menu"},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Let me get you a drink.", "next": "drink", "do": "trouble_drink", "cost": {"imperial_kin": 2}},
				{"text": "My mistake. Have the spot.", "next": "sorry", "do": "trouble_sorry"},
				{"text": "Go home, big man. You're drunk.", "next": "home", "do": "trouble_home"},
				{"text": "Come on, then.", "next": "fight", "do": "trouble_fight"},
			],
		},
		"drink": {"text": "You'd... for me? Nobody... You're a good'un. I said that. Didn't I say that, when I came in? 'E's a good'un, I said."},
		"sorry": {"text": "Right. Well. Good. It's a good spot, is all. It's a good spot."},
		"sorry_bad": {"text": "Sorry? SORRY? I didn't come out for SORRY!"},
		"home": {"text": "...I am, aren't I. I am drunk. I live upstairs. I live SO far upstairs."},
		"home_bad": {"text": "Drunk? I'll show you drunk. 'Old still. All three of you."},
		"fight": {"text": "FINALLY!"},
	},
	# Nix, whose coat clinks.
	"boozer_fence": {
		"start": {
			"text": "Evening. Mind the coat, it's heavy. Funny thing about haulers: the back doors don't lock. You buying, or just standing near me? Buying's safer.",
			"choices_from": "menu",
		},
		"again": {"text": ["Quick, I'm not stopping.", "You've got honest eyes. We'll work round it."], "choices_from": "menu"},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Open the coat.", "shop": "boozer_fence"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Where's it all from?", "next": "from"},
				{"text": "Not for me.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Forget it as soon as you like. I would.", "intro": true, "choices_from": "menu"},
		"from": {"text": "From people who had two. Or one, and weren't looking after it.", "choices_from": "menu"},
		"bye": {"text": "Then you never saw a coat."},
	},
	# The Kings' collector, while he's in.
	"boozer_collector": {
		"start": {"text": "This is business. You're not business. Drink your drink.", "choices_from": "menu"},
		"again": {"text": "Still not business.", "choices_from": "menu"},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "What's Barlow paying you for?", "next": "what"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Nothing.", "next": "bye"},
			],
		},
		"what": {"text": "So nothing happens to his windows. Look at them. Lovely windows. Nothing's happened to them for years.", "choices_from": "menu"},
		"who": {"text": "{name}. Crown Brask's right hand. His left hand's worse.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Good answer."},
	},
}
## Lines said at large, by event or occasion.
const CHAT := {
	"greet": ["Shut the door, you're letting the hive in!", "Evening. Bar's here, trouble's outside.", "In you come. Wipe your feet. On the way out."],
	"lock_in": ["Bolt's on. This is a private party now.", "Curfew's gone. Nobody's here, alright? Nobody's ever here."],
}

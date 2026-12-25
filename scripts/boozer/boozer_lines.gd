class_name BoozerLines
extends RefCounted
## What everyone in the Baseline Boozer says: conversations (in
## DialogueLibrary's format, which looks here for ids it doesn't have).
## The "do" actions are BaselineBoozer.dialogue_action()'s.

const CONVERSATIONS := {
	# Goro, behind the bar.
	"boozer_landlord": {
		"start": {
			"text": "Mind the step, there isn't one. That's the baseline: nought point nought metres. Everything in this hive is measured up from my floor. What are you drinking?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Welcome back. You don't have a usual yet. Work on it.", "In or out, you're letting the smell escape. What are you drinking?", "Still on your feet? I can fix that."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "Baseline Draft.", "next": "poured", "do": "pour_draft", "cost": {"imperial_kin": 2}, "unless": "boozer_cut_off"},
				{"text": "Vat Sake, hot.", "next": "poured_sake", "do": "pour_sake", "cost": {"imperial_kin": 3}, "unless": "boozer_cut_off"},
				{"text": "Foundry Shochu.", "next": "poured_shochu", "do": "pour_shochu", "cost": {"imperial_kin": 4}, "unless": "boozer_cut_off"},
				{"text": "One more, Goro.", "next": "cut_off", "if": "boozer_cut_off"},
				{"text": "Just water.", "next": "poured_water", "do": "pour_water", "cost": {"imperial_kin": 1}},
				{"text": "Anything to take away?", "shop": "goro"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Why's it called the Baseline?", "next": "name"},
				{"text": "What's the word in here?", "next": "gossip"},
				{"text": "What about curfew?", "next": "curfew"},
				{"text": "What's wrong with the toilets?", "next": "toilets", "unless": "toilets_job"},
				{"text": "Your toilets are clear.", "next": "toilets_paid", "if": ["toilets_job", "toilets_clear"], "unless": "toilets_paid"},
				{"text": "Is that plate knocking?", "next": "plate", "if": "toilets_paid", "unless": "sewers_job"},
				{"text": "It's done. Nothing's coming up that hole.", "next": "sewers_paid", "if": "sewers_nest", "unless": "sewers_paid"},
				{"text": "I'll have that one on the house.", "next": "house", "do": "house_draft", "if": "toilets_paid", "unless": ["boozer_cut_off", "boozer_house_drink"]},
				{"text": "I should go.", "next": "bye"},
			],
		},
		"poured": {
			"text": ["There. The foam's most of it. That's not a mistake, that's the price.", "One on the bar. That's a clean glass, so show some respect.", "Cold as the pipes it came down."],
			"choices_from": "menu",
		},
		"poured_sake": {
			"text": ["Rice never saw a field. Grown in a vat on forty, brewed in a vat on nought. Drink it while it's hot.", "Two hands on the cup. We're not animals."],
			"choices_from": "menu",
		},
		"poured_shochu": {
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
			"text": "{name}. Twenty-six years on the freight docks, till a pallet came down on me. The Loaders' Union settled in barrels, not Kin. So I hung a lantern up and opened a bar.",
			"intro": true,
			"choices_from": "menu",
		},
		"name": {
			"text": "See the brass line on the wall past the dart machine? Survey mark. Zero. When they built the hive they needed somewhere to count from, and this is it. Go up, you're a number. Down here you're a nothing, same as everyone. That's worth drinking to.",
			"choices_from": "menu",
		},
		"gossip": {
			"text": [
				"Water's gone up, so the draft's gone up. No it hasn't. I just like watching your face.",
				"Kings come in at the end of the week with their hand out. I put money in it and they go away. That's what's called a business relationship.",
				"That portrait by the door? Law says every licence hangs the Prince. Law doesn't say I have to dust him.",
				"The Employment Centre took on forty for the foundries. Thirty-one came back. The nine are doing better, the poster says.",
				"Kenta, over there with the dice. Charming. Count your fingers after.",
				"Tamaki swears he's seen the sky. Ask him about it when you've got an hour you don't want.",
			],
			"choices_from": "menu",
		},
		"curfew": {
			"text": "At curfew I bolt the door and this isn't a bar any more, it's friends eating dinner. The wardens know. The wardens drink. Knock, and I'll open.",
			"choices_from": "menu",
		},
		"toilets": {
			"text": "Officially, plumbing. Between us, something came up through the floor, and it's the size of a dog. Two of them. I shot the bolt and turned the jukebox up. That was nine days ago, and there's only so long a room full of drinkers can hold it.",
			"choices": [
				{"text": "I'll clear them out. What's it worth?", "next": "toilets_job"},
				{"text": "Can't you call someone?", "next": "toilets_call"},
				{"text": "That sounds like your problem.", "next": "toilets_no"},
			],
		},
		"toilets_call": {
			"text": "I did. Pest Control say they need a form from Water. Water say it isn't water. The Kings offered to burn it, and I think they meant the bar.",
			"choices": [
				{"text": "Fine. I'll do it. What's it worth?", "next": "toilets_job"},
				{"text": "Good luck with that.", "next": "toilets_no"},
			],
		},
		"toilets_no": {
			"text": "Yes. It's been said. Bucket's by the crates.",
			"choices_from": "menu",
		},
		"toilets_job": {
			"text": "Thirty-five Kin, and the first drink's mine every time you walk in. Bolt's off. Back wall, left of the bar. Take this for afterwards. And shut the door behind you, people are eating.",
			"set": "toilets_job",
			"give": {"bandage_roll": 1},
			"quest": ["out_of_order", "go_in"],
			"choices_from": "menu",
		},
		"toilets_paid": {
			"text": "Both? You're sure? I heard the noise. I told them it was the pipes singing. Here, thirty-five, counted twice. I'll have a plate bolted over that hole by the time you've finished your drink. Which is on me.",
			"set": "toilets_paid",
			"give": {"imperial_kin": 35},
			"quest": ["out_of_order", "done"],
			"choices_from": "menu",
		},
		"plate": {
			"text": "You hear it too. Good, I thought it was the shochu. Ten bolts I put in that plate, and something's had three of them out. From underneath. There's more of them down there, and they're all trying to be up here.",
			"choices": [
				{"text": "I'll go down and see what's sending them.", "next": "plate_job"},
				{"text": "What is down there?", "next": "plate_what"},
				{"text": "Put more bolts in.", "next": "plate_no"},
			],
		},
		"plate_what": {
			"text": "Sewers, my uncle said. Then under the sewers, old mines. Then under those he'd change the subject. He called it the Underhive. I sell beer on top of it. I try not to think about the word under.",
			"choices": [
				{"text": "I'll go and look.", "next": "plate_job"},
				{"text": "Then I won't think about it either.", "next": "plate_no"},
			],
		},
		"plate_job": {
			"text": "Then I never bolted it. I'll put a hinge on, and you can knock when you want letting up. Sixty Kin if it stops. Take these, it's black as a boot down there. And if you meet anybody, the rent's due.",
			"set": "sewers_job",
			"give": {"batteries": 1},
			"quest": ["below_baseline", "go_down"],
			"choices_from": "menu",
		},
		"plate_no": {
			"text": "I'm out of bolts. I've started on the good chairs.",
			"choices_from": "menu",
		},
		"sewers_paid": {
			"text": "Nothing's knocked since. I put my ear to it, and there was only water going away. You went all the way down there for a bar. Sixty Kin. And I'm leaving the hinge on. I've a feeling you'll want it.",
			"set": "sewers_paid",
			"give": {"imperial_kin": 60},
			"quest": ["below_baseline", "done"],
			"relation": {"heights_dwellers": 5},
			"choices_from": "menu",
		},
		"house": {
			"text": ["For the hero of the plumbing. On the bar.", "On me. Don't tell the others, they'll all want rats."],
			"choices_from": "menu",
		},
		"house_full": {
			"text": "You've three on the bar already. It'll keep. I don't forget a debt.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind the step.", "Glass back on the bar.", "Walk safe. Up is that way."]},
	},
	# Tamaki, at the bar since before the bar.
	"boozer_tamaki": {
		"start": {
			"text": "Sit, sit. No, not there, that's Haruo's. He's dead, but it's his.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["There you are! Were you here before? I was.", "Ahh, my friend. My friend! What's your name?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "I have another one, if you have the time.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "They say you've seen the sky.", "next": "sky"},
				{"text": "What's under the ground floor?", "next": "under"},
				{"text": "Who was Haruo?", "next": "haruo"},
				{"text": "Let me fill your cup.", "next": "treat", "cost": {"imperial_kin": 2}, "do": "treat_tamaki", "unless": "tamaki_treated"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Old {name}, they say, but they said that when I was forty. I greased the lifts. All of them. When they went up they went up on my grease.",
			"intro": true,
			"choices_from": "menu",
		},
		"sky": {
			"text": "Once. A panel blew off on two-hundred-and-something and there it was. You know what it looked like? A ceiling. But further. I've never been right since. It just kept being further.",
			"choices_from": "menu",
		},
		"under": {
			"text": "Goro says this is zero. Ha! There's stairs in the cellar going down. I went down eleven floors with a lamp. There's doors down there. With numbers on. Counting up.",
			"set": "tamaki_told_cellar",
			"choices_from": "menu",
		},
		"haruo": {
			"text": "Best arm on the ground floor. Threw a perfect game on that machine, turned round to bow, and died. Goro left it switched on a month, with his score up. Best funeral I ever went to.",
			"choices_from": "menu",
		},
		"treat": {
			"text": "You're a prince. Not the prince. A better one. Here, I found this in a lift shaft. Fits something, everything fits something.",
			"set": "tamaki_treated",
			"give": {"lockpick": 1},
			"choices_from": "menu",
		},
		"bye": {"text": ["Leave the stool. That's Haruo's.", "Going up? Tell them the grease wants doing."]},
	},
	# Kenta and his dice.
	"boozer_kenta": {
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
				{"text": "I'll throw for two.", "do": "dice_2", "next": "win", "cost": {"imperial_kin": 2}, "unless": "kenta_done"},
				{"text": "I'll throw for five.", "do": "dice_5", "next": "win", "cost": {"imperial_kin": 5}, "unless": "kenta_done"},
				{"text": "I'll throw for ten.", "do": "dice_10", "next": "win", "cost": {"imperial_kin": 10}, "unless": "kenta_done"},
				{"text": "Let me see those dice.", "next": "caught", "if": "kenta_suspect", "unless": "kenta_done"},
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
			"text": "These? They're just... worn. On one side. Look, keep your voice down, Goro keeps an iron bar back there. Five Kin and we never played. Yes? Yes.",
			"set": "kenta_done",
			"give": {"imperial_kin": 5},
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I'm in redistribution. Money comes in that door with people who don't deserve it, and I sit here and think about that.",
			"intro": true,
			"choices_from": "menu",
		},
		"trade": {
			"text": "I listen. Everybody down here's got one thing worth knowing, and they'll tell it to somebody who's just lost to them. Nix, now, he's got more than one. If he comes in with his coat on, buy something.",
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
		"foundry": {"text": "Hot. You sweat it all out in the first hour and then you're just cooking. There's a big brass bull on the wall. You're meant to touch it for luck. Nobody touches it. It's forty degrees too hot to touch.", "choices_from": "menu"},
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
		"start": {"text": "I'm not here. If anybody from the Terminus asks. I'm at home with a fever.", "choices_from": "menu"},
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
		"why": {"text": "On the mezzanine the drinks have a camera in the ceiling over them. Here, well, there's Tamaki. He sees everything. But he remembers it differently.", "choices_from": "menu"},
		"bye": {"text": "Thank you. Nor I you. Goodbye. Who said that?"},
	},
	# The two at the dart machine.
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
		"who": {"text": "{name}. That's Jun. We drive the ration haulers, him by day and me by night. This is the only hour we're both awake.", "intro": true, "choices_from": "menu"},
		"score": {"text": "Me. Four hundred and six games to three hundred and ninety. He says he's counted different. He counts like he throws.", "choices_from": "menu"},
		"fight": {"text": "Us? No. Couple of times a week. It's not a fight, it's a scoring dispute.", "choices_from": "menu"},
		"bye": {"text": "Don't need it. HE needs it."},
	},
	"boozer_jun": {
		"start": {"text": "Did you see that? That was in. Vosk'll say it was on the line. You saw it, it was in.", "choices_from": "menu"},
		"again": {"text": ["You! You're a witness. Stand by the board.", "Four hundred to three-ninety-nine. To me. Don't ask him."], "choices_from": "menu"},
		"menu": {
			"text": "Make it quick, I'm in the zone.",
			"choices": [
				{"text": "What's your name?", "next": "who"},
				{"text": "What's that brass line on the wall?", "next": "line"},
				{"text": "It was on the line.", "next": "wire"},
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
	# Goda, looking for a fight (BoozerBrawler).
	"boozer_trouble": {
		"start": {"text": "You. You're in my spot. You've been in my spot since... since I got here. You laughing?", "choices_from": "menu"},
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
		"drink": {"text": "You'd... for me? Nobody... You're all right. I said that. Didn't I say that, when I came in? That one's all right, I said."},
		"sorry": {"text": "Right. Well. Good. It's a good spot, is all. It's a good spot."},
		"sorry_bad": {"text": "Sorry? SORRY? I didn't come out for SORRY!"},
		"home": {"text": "...I am, aren't I. I am drunk. I live upstairs. I live SO far upstairs."},
		"home_bad": {"text": "Drunk? I'll show you drunk. Hold still. All three of you."},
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
				{"text": "What's Goro paying you for?", "next": "what"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Nothing.", "next": "bye"},
			],
		},
		"what": {"text": "So nothing happens to his lanterns. Look at them. Paper. Paper burns so easily. Nothing's happened to them for years.", "choices_from": "menu"},
		"who": {"text": "{name}. Crown Brask's right hand. His left hand's worse.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Good answer."},
	},
}
## Lines said at large, by event or occasion.
const CHAT := {
	"greet": ["Shut the door, you're letting the hive in!", "Welcome! Bar's here, trouble's outside.", "Come in, come in. Wipe your feet on the way out."],
	"lock_in": ["Door's bolted. This is a private dinner now.", "It's past curfew. Nobody's here. Nobody was ever here."],
}

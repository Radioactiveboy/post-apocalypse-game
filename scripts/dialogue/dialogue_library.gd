class_name DialogueLibrary
extends RefCounted
## Every conversation in the game, by id (the Baseline Boozer's are in
## BoozerLines, Jiro Arata's in ArataLines, Fuku-Man's in FukuLines, the
## squatters' in DenLines, Nigori Mizu's in WaterLines, the Kawaraban's in
## NewsLines, the sewers' in
## SewerLines, Foundry 9's in FoundryLines, RuneTech's in
## RuneLines, the Dag-Mart's in DagMartLines, Dagbore's outlet's in OutletLines, the Residents'
## Association's in ResidentsLines, Floor 2's in FloorTwoLines, SouthLines and SabosLines, Floor 3's in FloorThreeLines, Kasuga the tailor's in TailorLines, the Hall of Names' in NamesLines, Isamu Kure's in MaskLines, Sumire Onda's in SumiLines).
## Ration Depot 7's are in DepotLines, the Kings' Sweatbox's in SweatboxLines, the people in Floor 1's flats' in FlatLines, and in the tunnels behind them in TunnelLines. An NPC's `dialogue_id` picks one.
##
## A conversation is a set of nodes by name. It opens at "start", or at
## "again" once the player knows the speaker's name. An "openings" Array of
## {"if", "unless", "next"} can send it to another node first, by flags (the
## first that fits wins). Each node can have:
##   "text": what the NPC says; an Array picks one line at random.
##           "{name}" becomes the speaker's name.
##   "choices": the player's replies (below). With none, the line ends the
##           conversation, or goes on to "next".
##   a choice's "option": [quest, option]: one of QuestLog's "options", whose
##       outcome is shown under it.
##   "choices_from": use another node's choices (a shared "menu").
##   "next": node to go to after this line, when it has no choices.
##   "intro": true when the speaker says who they are; their name shows
##           from then on.
##   "set": a flag (or Array of flags) to remember, see DialogueState.
##   "give": {item id: count} handed to the player.
##   "quest": [quest id, stage id] moves a quest on (QuestLog.set_stage).
##   "relation": {faction id: amount} changes standing (Relations.change).
## A choice can have:
##   "text": what the player says.  "next": the node it leads to ("" ends).
##   "if" / "unless": only shown when a flag is / isn't set (an Array: when
##           all of them are, or none of them is).
## Replies the player has already said to this NPC stay available, greyed
## out (except goodbyes and trades, which are meant to be repeated).
##   "cost": {item id: count} taken from the player; greyed out if they
##           can't pay.
##   "set": flag(s) to remember.
##   "do": something for the world to do, by name (DialogueBox.ACTION_GROUP).
##   "shop": a Traders id; picking it opens the ShopWindow onto that trader.
##   "quest" and "relation": as for nodes, when the reply is picked.

const CONVERSATIONS := {
	"cook": {
		"start": {
			"text": "Noodles! Hot, wet, mostly noodle. You eating or loitering?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back again! Ozzo never forgets a face. Mostly.", "Ah, my best customer. My only customer, but still."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What's in the noodles?", "next": "noodles"},
				{"text": "Let's trade. I've got Kin.", "shop": "ozzo"},
				{"text": "Here. Your takings back.", "if": "takings_ozzo", "next": "takings", "do": "event_takings_ozzo", "cost": {"till_takings": 1}},
				{"text": "I'll take a bowl.", "next": "bowl", "cost": {"scrap": 2}},
				{"text": "Heard anything lately?", "next": "gossip"},
				{"text": "Later.", "next": "bye"},
			],
		},
		"who": {
			"text": "Ozzo. Been running this stall since the lifts stopped at every floor. Ozzo's Synth Noodle, best in the Heights. Only in the Heights, but still the best.",
			"intro": true,
			"choices_from": "menu",
		},
		"noodles": {
			"text": "Synth starch, salt, and broth. The broth is a family secret. The family doesn't know either.",
			"choices_from": "menu",
		},
		"bowl": {
			"text": "Ha! Scrap's as good as credit down here. Here, hot from the pot. Bring the bowl back.",
			"give": {"noodle_bowl": 1},
			"choices_from": "menu",
		},
		"gossip": {
			"text": [
				"The Kronos Kings run the bottom floors. Big lads, pumped full of Kronos up in that gym of theirs on two. Pay them, nod at them, don't use long words. And stay out of the back alleys. Somebody's been jumping people back there.",
				"Water credits went up again. Fourth time this month. I put it in the broth. Don't tell anyone.",
			],
			"set": "heard_alley_rumour",
			"choices_from": "menu",
		},
		"takings": {
			"text": "You... brought it BACK? All of it? Nobody brings it back. Here. Ten for you, and I'll remember your face on purpose this time.",
			"choices_from": "menu",
		},
		"bye": {"text": "Come back hungry."},
	},

	"pawnbroker": {
		"start": {
			"text": "Speak up, the glass is thick. Buying or selling? Either way, keep your hands where I can see them.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. Hands on the counter.", "Back already? Something fall off a hauler?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Show me what you've got.", "shop": "pawnbroker"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Why all the bars?", "next": "bars"},
				{"text": "What's through the back?", "next": "back"},
				{"text": "Here. Your takings back.", "if": "takings_grue", "next": "takings", "do": "event_takings_grue", "cost": {"till_takings": 1}},
				{"text": "What's the machine sell?", "next": "machine"},
				{"text": "Never mind.", "next": "bye"},
			],
		},
		"who": {
			"text": "Silas Grue. Grue's Pawn Brokers, est. before you were born. I buy, I sell, I lend at very reasonable rates. Reasonable for me.",
			"intro": true,
			"choices_from": "menu",
		},
		"bars": {
			"text": "Three break-ins last cycle. Kronos Kings, twice. The third one was a rat, but a big one. The glass stops a slug pistol. I checked. Personally.",
			"choices_from": "menu",
		},
		"back": {
			"text": "Stock. Paperwork. My business. The door takes a card, and the card's on me, and I'm behind this glass. Work it out.",
			"set": "heard_pawn_back_door",
			"choices_from": "menu",
		},
		"machine": {
			"text": "Bars, kaff, bandages, the odd can. Kin in the slot, press the buttons, pray. If it sticks, give it a thump. Not too hard. I'll hear.",
			"choices_from": "menu",
		},
		"takings": {
			"text": "Hm. Counted it. All there. I had you down as the lookout. Ten Kin finder's fee, and that is the most painful sentence I've said this year.",
			"choices_from": "menu",
		},
		"bye": {"text": "Don't lean on the glass on your way out."},
	},

	# Wendel Crake at the sleep pods (SleepPods), and his bad wiring
	# (BadWiringQuest sets the pods_* flags).
	"pod_clerk": {
		"start": {
			"text": "Evening. Or morning. Hard to say from in here. You want lying down in the dark for a while? Course you do. Look at you.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back for another lie down?", "Mind your head on the way in. And the way out. Mostly the way out.", "Shh. Eleven's a light sleeper."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "It was Sub-Rats, chewing your cables. They're dead.", "if": ["pods_job", "pods_rats_dead"], "unless": "pods_parts", "next": "rats_dead"},
				{"text": "Your lights are fixed.", "if": "pods_fixed", "unless": "pods_paid", "next": "paid"},
				{"text": "I need more of that cable.", "if": "pods_short", "next": "more_cable"},
				{"text": "I'll take a pod. One sleep.", "next": "rented", "do": "rent_pod", "cost": {"imperial_kin": 10}, "unless": ["pod_rented", "pods_friend"]},
				{"text": "I'll take a pod. Friend's rate.", "next": "rented", "do": "rent_pod", "cost": {"imperial_kin": 5}, "if": "pods_friend", "unless": "pod_rented"},
				{"text": "Which pod was mine?", "next": "which", "if": "pod_rented"},
				{"text": "What's wrong with the lights?", "next": "lights", "unless": "pods_job"},
				{"text": "Remind me about the lights?", "next": "remind", "if": "pods_job", "unless": ["pods_rats_dead", "pods_parts"]},
				{"text": "What do I do with this cable?", "next": "how", "if": "pods_parts", "unless": "pods_fixed"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What is this place?", "next": "place"},
				{"text": "Why the King on the door?", "next": "king"},
				{"text": "Sleep well.", "next": "bye"},
			],
		},
		"who": {
			"text": "Wendel Crake. Proprietor, porter, laundry. I had a flat on nine with a window. Sold it for a wall of drawers. Best decision I ever made, I tell myself, about four every morning.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "Sleep pods. Bed in a drawer. You climb in, you slide shut, nobody bothers you till you slide out. They were cold storage once. We don't dwell on that. Sleep as long as you like. Wounds knit, clock goes round, you wake up hungry. Same as a bed, less floor.",
			"choices_from": "menu",
		},
		"king": {
			"text": "Dozer? People don't rob a man in his sleep if there's a bat outside. I pay the Kings, the Kings send Dozer for the nights and a couple of others for the rest, and everybody's boots are still there in the morning. Don't touch the bat.",
			"choices_from": "menu",
		},
		"rented": {
			"intro": true,
			"text": "Ta. Let's see what's free... You're in pod {pod}. {pod_where}. Lamp's gone blue, that's you. It's good for one sleep, as long as you like. Boots off.",
			"choices_from": "menu",
		},
		"pods_full": {
			"text": "Ah. Every drawer's got somebody in it. Come back in an hour. Somebody always wakes up screaming and leaves.",
		},
		"which": {
			"text": "Pod {pod}. {pod_where}, blue lamp. They're numbered. I numbered them.",
			"choices_from": "menu",
		},
		"lights": {
			"intro": true,
			"text": "You noticed. Everybody's noticed. Pod lights have been going on and off for a week. Try sleeping in that. It's the wiring out back, in the maintenance bay behind the shop. I went to look and I heard something. Scratching. Big scratching. So I came back in and bolted the shutter.",
			"choices": [
				{"text": "I'll go and look. What's it worth?", "next": "accept"},
				{"text": "Send Dozer.", "next": "dozer"},
				{"text": "Not my problem.", "next": "not_yet"},
			],
		},
		"dozer": {
			"text": "I did ask. He says he's front of house.",
			"choices": [
				{"text": "Fine. I'll look. What's it worth?", "next": "accept"},
				{"text": "Not my problem.", "next": "not_yet"},
			],
		},
		"accept": {
			"intro": true,
			"text": "Forty Kin if my lights stay on. I'll open the back shutter for you. Across the service corridor, door marked maintenance. Whatever's in there, I don't want to know how big it is. Just tell me when it isn't.",
			"set": "pods_job",
			"quest": ["bad_wiring", "investigate"],
			"choices_from": "menu",
		},
		"not_yet": {
			"text": "No. No, it's mine. It's all mine. Offer stands, if you change your mind.",
			"choices_from": "menu",
		},
		"remind": {
			"text": "Out the back shutter, across the corridor, the maintenance bay. Something's at the wiring. Make it stop being at the wiring.",
			"choices_from": "menu",
		},
		"rats_dead": {
			"text": "Sub-Rats. This far up? They live under the sumps. Under the sumps, that's the whole point of them. How big? No. Don't. Right. Here, two lengths of armoured cable, off the old cold plant. Put them in where it's chewed through and we might get a night's sleep out of this.",
			"give": {"cable_loom": 2},
			"set": "pods_parts",
			"quest": ["bad_wiring", "rewire"],
			"choices_from": "menu",
		},
		"how": {
			"text": "Two places they've had it through, you said. Pull the chewed bit, clip the new bit in. Red to red. If you smell burning, that's you, let go.",
			"choices_from": "menu",
		},
		"more_cable": {
			"text": "Lost it? Lost it. It's a metre long and it's orange. Here. That's the last of the cold plant.",
			"give": {"cable_loom": 2},
			"choices_from": "menu",
		},
		"paid": {
			"text": "Look at that. Steady as you like. Somebody in there cried. Here's your money, as agreed, and it's friend's rate on a drawer from now on. If you hear scratching... no. You know what, don't tell me.",
			"give": {"imperial_kin": 40},
			"set": ["pods_paid", "pods_friend"],
			"relation": {"heights_dwellers": 6},
			"quest": ["bad_wiring", "done"],
			"choices_from": "menu",
		},
		"bye": {"text": ["Quietly on the way out.", "Mind the bat."]},
	},

	"scavenger": {
		"start": {
			"text": "Oi! This pile's mine, I was here first. ...You're not a King, are you?",
			"choices": [
				{"text": "No. Just passing through.", "next": "not_king"},
				{"text": "What if I was?", "next": "if_king"},
			],
		},
		"again": {
			"text": ["Oh, it's you. Still not a King?", "Back for more of my rubbish? Fair enough."],
			"choices_from": "menu",
		},
		"not_king": {
			"text": "Good. Kings take a cut of everything. Even rubbish.",
			"choices_from": "menu",
		},
		"if_king": {
			"text": "Then I'd say this pile is yours, sir, and very fine rubbish it is. ...You're not though. Kings have better boots.",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well? I've got scavenging to do.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Found anything good?", "next": "finds"},
				{"text": "Want to trade?", "next": "trade"},
				{"text": "See you around.", "next": "bye"},
			],
		},
		"who": {
			"text": "Pip. I find things. Stuff falls down the shaft all day: cans, bottles, bits of people's flats. You just have to get there before the rats.",
			"intro": true,
			"choices_from": "menu",
		},
		"finds": {
			"text": [
				"Found a whole bottle of water once. Sealed! Check under the galleries, where the drips land. Things roll there.",
				"Some of the shops still have lockers in the back. Most are picked clean, but nobody checks properly. Except me.",
			],
			"choices_from": "menu",
		},
		"trade": {
			"text": "I've got a spare bottle of water. Three scrap and it's yours.",
			"choices": [
				{"text": "Deal.", "next": "traded", "cost": {"scrap": 3}},
				{"text": "Too steep.", "next": "no_trade"},
			],
		},
		"traded": {
			"text": "Pleasure doing business. Don't drink it all at once.",
			"give": {"water": 1},
			"choices_from": "menu",
		},
		"no_trade": {
			"text": "Suit yourself. Price goes up tomorrow.",
			"choices_from": "menu",
		},
		"bye": {"text": "Watch your feet. Glass everywhere."},
	},

	"mechanic": {
		"start": {
			"text": "Mind the hauler. Repulsors still hold a charge. Touch the wrong bit and you'll be cooked like one of Ozzo's noodles.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still alive, then. Good.", "Back again. Don't touch anything."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What do you want?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Why are the lifts down?", "next": "lifts"},
				{"text": "Can this hauler be fixed?", "next": "hauler"},
				{"text": "Need a hand?", "next": "job", "if": "asked_lifts"},
				{"text": "Take care.", "next": "bye"},
			],
		},
		"who": {
			"text": "Dunmore. I fix things. Used to fix them for Krylaton. Now I fix them for whoever pays, which is nobody.",
			"intro": true,
			"choices_from": "menu",
		},
		"lifts": {
			"text": "Three nights ago, all at once. They say it's a fault in Floor Four's systems. There's nothing wrong with the systems. I've gone to sleep to those motors all my life. Somebody let go of them. Ask at the lift office, if you can get near the glass.",
			"set": "asked_lifts",
			"choices_from": "menu",
		},
		"hauler": {
			"text": "Fixed? It's been stripped to the bones. Find me a crystal cell and I'll have it humming. A Krylaton crystal, down here. Ha. Might as well find a sunset.",
			"choices_from": "menu",
		},
		"job": {
			"text": "Bring me scrap. Five pieces, and I'll lever open the hauler's emergency locker. There's a first aid kit in there, corp issue.",
			"choices": [
				{"text": "Here's five.", "next": "paid", "cost": {"scrap": 5}},
				{"text": "I'll find some.", "next": "later"},
			],
		},
		"paid": {
			"text": "There. Old corp stock, probably still good. Probably.",
			"give": {"medkit": 1},
			"choices_from": "menu",
		},
		"later": {"text": "Locker's not going anywhere. Neither am I.", "choices_from": "menu"},
		"bye": {"text": "Always do."},
	},

	"devotee": {
		"start": {
			"text": "Peace, traveller. Sit a while with the Tree. It grows for all of us, though none of us can touch it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Welcome back. The Tree is still here. So are you. Both small miracles.", "Peace again, friend."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What troubles you?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "It's just a hologram.", "next": "hologram"},
				{"text": "What is the Chapel of the Shard?", "next": "chapel"},
				{"text": "Can you help me?", "next": "help"},
				{"text": "Goodbye.", "next": "bye"},
			],
		},
		"who": {
			"text": "Brother Aske, of the Chapel of the Shard. The chapel is shuttered now. The faith is not.",
			"intro": true,
			"choices_from": "menu",
		},
		"hologram": {
			"text": "So are most things, if you look closely enough. The corps sell us light and call it the sun. This, at least, is honest about what it is.",
			"choices_from": "menu",
		},
		"chapel": {
			"text": "We keep the memory of the first crystal: the Shard that let us cross the stars. They mine its children by the billion now and sell them by the tonne. We remember it was a gift.",
			"choices_from": "menu",
		},
		"help": {
			"text": "Take this. The faithful drink last, they say. Most of the faithful are dead, so I suppose it is your turn.",
			"give": {"water": 1},
			"choices_from": "menu",
		},
		"bye": {"text": "The Tree watches over you."},
	},

	"ganger": {
		"start": {
			"text": "Kings' turf. You walk here, you walk... careful. Yeah. Got it?",
			"choices": [
				{"text": "Got it.", "next": "got_it"},
				{"text": "Or what?", "next": "or_what"},
			],
		},
		"again": {
			"text": ["You again. Walking careful?", "Still here? Make it quick."],
			"choices_from": "menu",
		},
		"got_it": {"text": "Good. Then we got no problem.", "choices_from": "menu"},
		"or_what": {
			"text": "Or I fold you up. Small. Like a... small thing. Ask Ozzo. He's not using all his meat for the broth.",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Something else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Who runs this place?", "next": "runs"},
				{"text": "What's in the back alleys?", "next": "alleys"},
				{"text": "I'm leaving.", "next": "bye"},
			],
		},
		"who": {
			"text": "Who's asking? ...Rook. Kronos Kings. Biggest Kings. Ask anyone. Ask the gym.",
			"intro": true,
			"choices_from": "menu",
		},
		"runs": {
			"text": "We do. First floors are Kings' floors. Got the gym on two, got the Kronos, got the muscle. Saints tried us last winter. Saints don't lift. You pay the Kings.",
			"choices_from": "menu",
		},
		"alleys": {
			"text": "Rats. Pipes. And some freelancer who thinks he doesn't pay the Kings. Jumps people. He jumps you, you put him down. We won't mind. Saves me a walk.",
			"set": "rook_alley_warning",
			"choices_from": "menu",
		},
		"bye": {"text": "Yeah. You are."},
	},

	"kings_crown": {
		"openings": [
			{"if": "kings_trial_won", "unless": "kings_rep", "next": "trial_won"},
			{"if": "kings_trial_lost", "unless": "kings_rep", "next": "trial_lost"},
			{"if": "kings_rep", "next": "again_rep"},
		],
		"start": {
			"text": "You paid the toll. Good. Paying's the first thing a rat learns up here. Second thing is don't stare at the Kronos.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still here, rat? Watch, then. Watching's free.", "{name} sees you. {name} sees everything on two."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What is this place?", "next": "place"},
				{"text": "Can I fight in the pits?", "next": "pits", "unless": "kings_trial"},
				{"text": "What's Kronos?", "next": "kronos"},
				{"text": "Got any work for me?", "next": "job", "unless": "kings_job_taken"},
				{"text": "That job at the laundrette. I'll do it.", "next": "job_yes", "if": "kings_job_declined", "unless": "kings_job_taken", "set": "kings_job_taken", "quest": ["kings_cut", "collect"]},
				{"text": "Here's Fenn's money.", "next": "job_paid", "if": "kings_job_taken", "unless": "kings_job_done", "cost": {"kings_dues": 1}},
				{"text": "About Fenn...", "next": "job_status", "if": "kings_job_taken", "unless": "kings_job_done"},
				{"text": "Any more work? You said there might be a place.", "next": "offer", "if": "kings_job_done", "unless": "kings_trial"},
				{"text": "Any advice for the pit?", "next": "trial_advice", "if": "kings_trial", "unless": "kings_trial_won"},
				{"text": "Who do I fight next?", "next": "rep_next", "if": "kings_rep"},
				{"text": "What does a Rep do?", "next": "rep_what", "if": "kings_rep"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"job": {
			"text": "Work. Ha. Alright, rat. There's a laundrette on One, south side. Fenn. Washes every rag on the floor and owes the Kings three weeks. Says the machines ate it. Go and get our money. Do it right and the Kings'll know your face for the right reasons.",
			"choices": [
				{"text": "Consider it done.", "next": "job_yes", "set": "kings_job_taken", "quest": ["kings_cut", "collect"]},
				{"text": "Not my business.", "next": "job_no", "set": "kings_job_declined"},
			],
		},
		"job_yes": {
			"text": "Fenn sits behind his glass like it'll save him. It won't. However you get it, don't come back light.",
			"choices_from": "menu",
		},
		"job_no": {
			"text": "Then stop wasting my air. Offer stands. For now.",
			"choices_from": "menu",
		},
		"job_status": {
			"text": "Fenn's still breathing and I'm still not holding my money. Laundrette, Floor 1, south side. Glass won't stop you if you go round it.",
			"choices_from": "menu",
		},
		"job_paid": {
			"text": "Hm. All of it, too. Fenn'll be counting his teeth for a week. Here. Kronos, the good stuff. One pin before a fight and you'll hit like a King.",
			"give": {"kronos": 2},
			"set": "kings_job_done",
			"quest": ["kings_cut", "done"],
			"relation": {"kronos_kings": 15},
			"next": "offer",
		},
		# A place in the gang (KingsTrialQuest).
		"offer": {
			"text": "Now. I send ten rats for money, I get six stories, three limps and one lot of money. There's more work, if you want it. Real work. And there's a place in the Kings for whoever's doing it. So. You want in?",
			"choices": [
				{"text": "I want in.", "next": "offer_yes", "set": "kings_trial", "quest": ["kings_trial", "fight"]},
				{"text": "What would I have to do?", "next": "offer_what"},
				{"text": "What's in it for me?", "next": "offer_why"},
				{"text": "Not today.", "next": "offer_no"},
			],
		},
		"offer_what": {
			"text": "What everyone in this room did. Bleed a bit, in front of people. You don't set foot in the pits proper till I've seen you stand up in one.",
			"choices": [
				{"text": "I want in.", "next": "offer_yes", "set": "kings_trial", "quest": ["kings_trial", "fight"]},
				{"text": "Not today.", "next": "offer_no"},
			],
		},
		"offer_why": {
			"text": "Nobody on three floors lays a hand on you without asking whose you are. You eat. You fight. You get paid for both. What have you got now, a hat?",
			"choices": [
				{"text": "I want in.", "next": "offer_yes", "set": "kings_trial", "quest": ["kings_trial", "fight"]},
				{"text": "Not today.", "next": "offer_no"},
			],
		},
		"offer_no": {
			"text": "Your legs. Walk on 'em. The offer's not going anywhere, and neither am I.",
			"choices_from": "menu",
		},
		"offer_yes": {
			"text": "Ha. Wanting's free. The rest's in the end pit, there, by the wall. That's Eleventy. A Rep, about your weight. Matched fight, fists, no iron. He goes down, we talk. You go down, somebody mops, and you can go again. Tell him when you're ready.",
			"choices_from": "menu",
		},
		"trial_advice": {
			"text": "Let him swing, then hit him. That's all fighting is. And watch his hands. When he's losing he goes for a pin. Hit him while it's out and he'll drop it. Don't, and you'll wish you had, till it wears off.",
			"choices_from": "menu",
		},
		"trial_lost": {
			"text": ["You fold like a hab chair. Get your breath and go again.", "I've seen washing put up more of a fight. Again.", "You got up. That's half of it. The other half's him not getting up. Go on."],
			"choices_from": "menu",
		},
		"trial_won": {
			"text": "Look at that. He's counting the ceiling. Know what I saw? You got hit, and you didn't look at the door. I can teach a rat to punch. I can't teach that.",
			"next": "welcome",
		},
		"welcome": {
			"text": "So you're a Rep. Bottom of the ladder, but it's our ladder. Here, your colours, and your cut of what this lot bet on you losing. Reps fight Reps, so the pits are open to you. I'll find you a name. And the King'll hear yours. He's on this floor, with his stills. He hears everything, in the end.",
			"give": {"kings_rag": 1, "imperial_kin": 40},
			"set": "kings_rep",
			"quest": ["kings_trial", "done"],
			"relation": {"kronos_kings": 20},
			"choices_from": "menu",
		},
		"again_rep": {
			"text": ["Rep. Stand up straight, you're one of ours.", "There's the skinny that dropped Eleventy.", "Rep. Lift something while you're here."],
			"choices_from": "menu",
		},
		"rep_next": {
			"text": "I'm finding you somebody. Somebody who can count, for a change. Come back soon, and come back rested.",
			"choices_from": "menu",
		},
		"rep_what": {
			"text": "Collects. Carries. Gets hit so a King doesn't have to. Do it long enough and you get a port in your shoulder and somebody else gets hit. That's a career, that is.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Brask. Crown of Two. The King's across the floor in the Court, with his copper. In here, I'm what passes for him. Rook works for me. Everyone on this floor works for me.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "Corp built it so the shaft workers'd stay healthy enough to keep digging. Wellness centre. Ha. We kept the iron and dug up the floor. Every argument on our floors ends in one of those pits.",
			"choices_from": "menu",
		},
		"pits": {
			"text": "You? Reps fight Reps. Kings fight Kings. You're not even a Spotter. Put some meat on, come back, and maybe I'll let you bleed in the end pit for the lads.",
			"set": "kings_pits_asked",
			"choices_from": "menu",
		},
		"kronos": {
			"text": "Strength in a pin. Corp made it for the crystal mines, three shifts on, no sleep. Now it's ours. Touch a tank and you'll find out how strong.",
			"choices_from": "menu",
		},
		"bye": {"text": "Mind the toll on the way back up."},
	},

	# Eleventy, in the end pit of the gym (PitFighter, KingsBout).
	"kings_pit_rep": {
		"openings": [
			{"if": "kings_trial_won", "next": "beaten"},
			{"if": "kings_trial_lost", "next": "rematch"},
			{"if": "kings_trial", "next": "sent"},
		],
		"start": {
			"text": "Eight, nine, ten, eleventy. Oh. You're not a King. This is a pit. You can't be in the pit. Brask says who's in the pit.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still not a King. I checked.", "Eight, nine, ten... you made me lose it. From the top."],
			"choices_from": "menu",
		},
		"sent": {
			"text": "Brask's sent you? To fight me? Oh, brilliant. Nobody's fought me since the mop bucket. Fists. No iron. Bell goes, we go. You ready?",
			"choices_from": "menu",
		},
		"rematch": {
			"text": ["You came back! They don't always come back. Same again?", "That's one to me. Or eleventy. Want another?", "You were all floppy. It was great. Ready?"],
			"choices_from": "menu",
		},
		"beaten": {
			"text": ["There you are! I was asleep. You did that!", "My ear's still ringing. It's quite a nice note.", "I told my mum about you. She says well done."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "I'm ready. Ring the bell.", "do": "kings_bout", "if": "kings_trial", "unless": "kings_trial_won"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Why do they call you Eleventy?", "next": "why", "if": "met:kings_rep_eleventy"},
				{"text": "What are the rules?", "next": "rules", "if": "kings_trial", "unless": "kings_trial_won"},
				{"text": "No hard feelings?", "next": "feelings", "if": "kings_trial_won"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Eleventy. I'm a Rep. I'm getting my port soon. Brask said soon. He said it last year as well, so it's really soon now.",
			"intro": true,
			"choices_from": "menu",
		},
		"why": {
			"text": "It's how many I can lift. Doc says it's not a number. Doc can't lift it, though, can he?",
			"choices_from": "menu",
		},
		"rules": {
			"text": "Fists. No iron. You can't leave till one of us is lying down. That's all of them. There was a fourth one but somebody bled on it.",
			"choices_from": "menu",
		},
		"feelings": {
			"text": "What, about the pit? No! That's what it's for. You go in cross and you come out mates. Or on a trolley.",
			"choices_from": "menu",
		},
		"bye": {"text": ["All right. One, two, three...", "Mind the step. There's three. Or two."]},
	},

	# The two enforcers on the Kings' stair (KingsStair). KingsToll does
	# "kings_toll_pay" and sets the kings_toll_paid flag.
	"kings_enforcer": {
		"openings": [{"if": "kings_toll_paid", "next": "paid_again"}],
		"start": {
			"text": "Stop there, rat. Stair's the Kings'. Twenty Kin and you're a guest. Nothing, and you're a stain.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still twenty.", "Twenty Kin. Price hasn't moved. Neither have I.", "You find that twenty yet?"],
			"choices_from": "menu",
		},
		"paid_again": {
			"text": ["Brask wants a look at you. Gym, top of the stairs.", "You paid. Up you go. Hands to yourself.", "Gym doors, top of the stairs. Don't keep Brask waiting."],
			"set": "kings_sent_to_brask",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Here's your toll.", "next": "paid", "do": "kings_toll_pay", "cost": {"imperial_kin": 20}, "unless": "kings_toll_paid", "relation": {"kronos_kings": 3}},
				{"text": "Ten's all I've got.", "next": "haggle", "unless": "kings_toll_paid"},
				{"text": "I've got an exemption. It's been stamped.", "next": "exempt", "if": "permit_toll", "unless": "kings_toll_paid"},
				{"text": "Who's Brask?", "next": "brask", "if": "kings_toll_paid"},
				{"text": "What's up there?", "next": "upstairs", "unless": "kings_toll_paid"},
				{"text": "What's in the gym?", "next": "gym", "if": "kings_toll_paid"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What's in your shoulder?", "next": "port"},
				{"text": "I'm going.", "next": "bye"},
			],
		},
		"paid": {
			"text": "Pleasure. Gate's open. Now, Brask wants a look at every new face that pays its way up. Gym, top of the stairs, the doors with the crown on. Go and see him.",
			"set": "kings_sent_to_brask",
			"choices_from": "menu",
		},
		"haggle": {
			"text": "Ha! Ten gets you half way up, and then we throw you back down. Twenty. Come back with twenty.",
			"choices_from": "menu",
		},
		# With Kiku Hanada's toll exemption (ResidentsPermits).
		"exempt": {
			"text": "Give it here. \"The bearer need not pay.\" It's got a little sun on it. Aw. Hang on. There. Now it's got a crown on it as well. Twenty Kin. Say hello to Mrs Hanada, she taught me my letters.",
			"choices_from": "menu",
		},
		"brask": {
			"text": "Crown of Two. The King keeps to the Court, round the far side. On the stair and in the gym, Brask's what passes for him. Anyone new comes up our stair, Brask wants to see them.",
			"choices_from": "menu",
		},
		"upstairs": {
			"text": "The gym. Kings' gym. Pits, iron, Kronos. You want to see it, it's twenty. You want to fight in it, that's a different conversation, and you'll lose it.",
			"choices_from": "menu",
		},
		"gym": {
			"text": "Pits. Iron. Kronos. And Brask, who you're going to see. Don't touch the tanks.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Kronos Kings. I stand on the gate. You stand on that side of it. That's all of it.",
			"intro": true,
			"choices_from": "menu",
		},
		"port": {
			"text": "That's where the Kronos goes in. Two pins before a shift. Keeps you big. Keeps you awake. Stop looking at it.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Yeah. Go.", "Watch your step, rat.", "Mind the wire."]},
	},

	# Dozer, outside the sleep pods (PodGuard).
	"pod_guard": {
		"start": {
			"text": "Keep it down. People are sleeping. You after a pod, or a problem?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. Quietly.", "Still standing. Both of us.", "Mm. What."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "That it?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What's a King doing here?", "next": "job"},
				{"text": "Nice bat.", "next": "bat"},
				{"text": "What's up with the lights?", "next": "lights", "unless": "pods_fixed"},
				{"text": "I fixed the lights.", "next": "lights_done", "if": "pods_fixed"},
				{"text": "Do you ever sleep?", "next": "sleep"},
				{"text": "Do you get much trouble here?", "next": "trouble", "unless": "pod_raid_helped"},
				{"text": "About those thugs the other night.", "next": "raid", "if": "pod_raid_helped"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Dozer. Not because I sleep. Because of what's left of the wall after.",
			"intro": true,
			"choices_from": "menu",
		},
		"job": {
			"text": "Crake pays the Kings, the Kings send me. I stand here. Nobody goes through your pockets while you're snoring. That's the job.",
			"choices_from": "menu",
		},
		"bat": {
			"text": "This? This is Matron. Count the nails, if you like. She does the rounds.",
			"choices_from": "menu",
		},
		"lights": {
			"text": "Not my department. Something's scratching about in the maintenance bay behind the shop, and all. I'm not paid for behind the shop.",
			"choices_from": "menu",
		},
		"lights_done": {
			"text": "I heard. Rats that size, eh? Huh. Didn't think you had it in you.",
			"choices_from": "menu",
		},
		"sleep": {
			"text": "All those beds in there and I've never been in one. Crake says I'd break the drawer. He's right.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief}'s down at {relief_at}. Then it's up the stair, boots off, and I'm a different man. I snore. That's the difference.",
			"choices_from": "menu",
		},
		"trouble": {
			"text": "Every night. Shutters go down, and some lot of nobodies remember there's fifteen people in here with their boots off. Not Kings. Just thugs. Stand near me if you're out late.",
			"choices_from": "menu",
		},
		"raid": {
			"text": "You swung at the right people. Most don't. I told Crake it was all me, mind. I've got a name to keep up.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind how you go. Quietly.", "Night. Or whatever it is.", "Shh."]},
	},

	"launderer": {
		"start": {
			"text": "Machines take Kin, not conversation. Wash is three, dry is two. Booth's for me.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still here? Wash something or get out.", "If you're waiting on a machine, number two eats socks.", "{name}'s Wash & Fold. Talk through the grille, I can't hear you through the glass."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Brask sent me. The Kings want their money.", "next": "demand", "if": "kings_job_taken", "unless": "fenn_paid_up"},
				{"text": "Pay up, or I come in there and take it.", "next": "threat", "if": "fenn_refused", "unless": "fenn_paid_up"},
				{"text": "Nice glass.", "next": "glass"},
				{"text": "Never mind.", "next": "bye"},
			],
		},
		"who": {
			"text": "Fenn. Fenn's Wash & Fold, since before any King on this floor was born. The machines are older than me and better tempered.",
			"intro": true,
			"choices_from": "menu",
		},
		"demand": {
			"text": "Brask sent you? Course he did. Tell him the machines ate it. Tell him the Wardens put the water tithe up again. Tell him whatever you like. He's getting nothing through this glass.",
			"set": "fenn_refused",
			"quest": ["kings_cut", "break_in"],
			"choices_from": "menu",
		},
		"threat": {
			"text": "Ha! That's a Hessler deadlock on that door and armoured glass in front of me. Come in here? You'd need the key, and I've got the only one. Go on. Try.",
			"choices_from": "menu",
		},
		"glass": {
			"text": "Stops a slug. Stops a King. Stops you. Best Kin I ever spent.",
			"choices_from": "menu",
		},
		"bye": {"text": "Mind the wet floor."},
	},

	"launderer_beaten": {
		"start": {"text": ["You've got it. You've GOT it. Now get out of my shop.", "Tell Brask I'm paid up. Tell him that. Please.", "My whole life in this shop, and a Kings' errand boy picks my lock..."]},
	},

	"drifter": {
		"start": {
			"text": ["What? I'm not buying anything.", "Another face. Don't see many new ones down here.", "If you're selling, I've got nothing. If you're buying, I've got less."],
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again.", "Still wandering about?", "Oh. Hello."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What's there to do around here?", "next": "todo"},
				{"text": "Any news?", "next": "news"},
				{"text": "Bye.", "next": "bye"},
			],
		},
		"who": {
			"text": ["{name}. I'd a place of my own, back when I'd the rent. Now I sleep wherever it's dry.", "{name}. Used to work the crystal docks. Now I work at not starving."],
			"intro": true,
			"choices_from": "menu",
		},
		"todo": {
			"text": [
				"Ozzo's stall. The fire barrels. Staring at the Tree. Waiting for something good to fall down the shaft. That's the whole list.",
				"Stay out of the Kings' way and out of the back alleys. That's a full day's work.",
			],
			"choices_from": "menu",
		},
		"news": {
			"text": [
				"Somebody said the gate's opening next week. Somebody says that every week.",
				"Heard a whole skybridge came down, way up top. Didn't hear it land. That's the worrying bit.",
				"Kronos is getting scarce. The Kings are twitchy when it runs low. Twitchy and big. Bad mix.",
			],
			"choices_from": "menu",
		},
		"bye": {"text": ["Yeah.", "Mind how you go.", "Don't drink from the drains."]},
	},
	"wesland_guard": {
		"start": {
			"text": "Halt. This is a Wesland Working Terminus. State your business, citizen.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. Business.", "Citizen.", "Keep it short."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What is this place?", "next": "place"},
				{"text": "I'm looking for work.", "next": "work"},
				{"text": "Nice armour.", "next": "armour"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "Nothing. Going.", "next": "bye"},
			],
		},
		"shift": {
			"text": "{relief} takes the post at {relief_at}. Until then it is mine. After that it is still, in a sense, mine.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Officer Vosk, Wesland Security, badge four-four-nine. That is all you need to know.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "Wesland Working Terminus. Data. Records. Throughput. The Emperor's ledgers do not balance themselves, citizen.",
			"choices_from": "menu",
		},
		"work": {
			"text": "Check in with the clerk at the desk. Work your shift, get paid in Imperial Kin. Cause trouble, get paid in bruises.",
			"choices_from": "menu",
		},
		"armour": {
			"text": "Rated against stubber rounds, shiv work and riot crush. Rated against compliments too.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Move along.", "Keep your hands where I can see them.", "Wesland is watching."]},
	},

	# Renji Seto at the Morami pharmacy (MoramiKeeper).
	"pharmacist": {
		"start": {
			"text": "Welcome to Morami. You have been scanned, logged and lightly disinfected. How may we prolong you today?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Ah. Still alive. Our products do work.", "Welcome back. Your file has grown.", "Good health to you. Or shall we sell you some?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Will there be anything else?",
			"choices": [
				{"text": "Show me what you sell.", "shop": "morami"},
				{"text": "Can you patch me up?", "next": "moradoc", "unless": "moradoc_paid"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What is Morami?", "next": "morami"},
				{"text": "What's in the gold case?", "next": "reserve"},
				{"text": "Why open a shop down here?", "next": "why"},
				{"text": "Good health.", "next": "bye"},
			],
		},
		"moradoc": {
			"text": "The Mora-Doc can give you a quick once-over. Twenty-five Kin. It is a machine, it is very good, and it does not make conversation. Well. It does. Ignore it.",
			"choices": [
				{"text": "Go on, then.", "next": "moradoc_paid", "cost": {"imperial_kin": 25}, "set": "moradoc_paid"},
				{"text": "Is it safe?", "next": "safe"},
				{"text": "I'll walk it off.", "next": "menu"},
			],
		},
		"safe": {
			"text": "Nobody has complained. There is a form for complaints. One needs both hands to fill it in.",
			"next": "moradoc",
		},
		"moradoc_paid": {
			"text": "Splendid. The black chair, across the room. Lie back, breathe out, and do not try to help.",
		},
		"who": {
			"text": "Renji Seto, senior dispenser. A lifetime with the company, and I have not aged a day of it. Staff discount.",
			"intro": true,
			"choices_from": "menu",
		},
		"morami": {
			"text": "The Morami Corporation. Physicians to House Takahashi. Our founders gave the Emperor a second lifetime, their children gave him a third, and we have rather lost count since. He endures. We send the invoice.",
			"set": "heard_morami_emperor",
			"choices_from": "menu",
		},
		"reserve": {
			"text": "Takahashi Reserve. One vial, for display. What is in it adds a generation, and what it costs would buy this block, the block beside it and everyone asleep in both. Please do not breathe on the case.",
			"choices_from": "menu",
		},
		"why": {
			"text": "Compassion. Also data. People down here survive the most extraordinary things, and we do like to know how.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Live long. Spend well.", "Good health to you.", "Mind the doors. They mind you."]},
	},

	# Warden Ito, outside the Morami pharmacy (MoramiGuard).
	"morami_guard": {
		"start": {
			"text": "Morami premises. Hands visible, weapons away. Do that and we'll get on.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Hands. Good. Go on.", "You're on the list. The polite one, for now."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Something else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What do I need to get in?", "next": "entry"},
				{"text": "What are you guarding, exactly?", "next": "guarding"},
				{"text": "The Kings don't mind you here?", "next": "kings"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "Moving along.", "next": "bye"},
			],
		},
		"shift": {
			"text": "{relief} has it from {relief_at}, and gets shut in with the stock till morning. Volunteered. I don't ask.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Warden Ito, Morami Security. I was inner city till last spring. I asked a question about a patient.",
			"intro": true,
			"choices_from": "menu",
		},
		"entry": {
			"text": "Step in the box, let the first doors shut, stand still. Weapon in your hand and the second pair stays closed. Draw one inside and you'll meet the ceiling.",
			"choices_from": "menu",
		},
		"guarding": {
			"text": "Pills. A machine. One vial I'm told is worth more than my family line, both directions. I don't look at it.",
			"choices_from": "menu",
		},
		"kings": {
			"text": "They sent four lads the first week, to talk about rent. We gave them back.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Good health.", "Walk, don't run.", "Morami is watching over you. Literally."]},
	},

	# The reception clerk at the Wesland Working Terminus. Checking in sets
	# "wesland_checked_in", which opens the turnstile and the pod terminals
	# (see WeslandTerminus).
	"wesland_clerk": {
		"start": {
			"text": "Wesland Working Terminus. Name, hab number and purpose of visit. Quickly, there is a queue.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. The Administratum appreciates your continued existence. State your purpose.", "{name} speaking. Purpose of visit?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything further? The queue is not getting shorter.",
			"choices": [
				{"text": "I'm here for work. Check me in.", "next": "check_in", "unless": "wesland_checked_in"},
				{"text": "What do you do here?", "next": "what"},
				{"text": "What's Imperial Kin?", "next": "kin"},
				{"text": "Who are you?", "next": "who"},
				{"text": "How do I do the work?", "next": "how", "if": "wesland_checked_in"},
				{"text": "Never mind.", "next": "bye"},
			],
		},
		"check_in": {
			"text": "Labourer, unregistered... registered. Thumb here. *stamp* Temporary chit issued. Proceed through the turnstile and take any vacant pod. Your output will be measured. Your errors will be remembered.",
			"set": "wesland_checked_in",
			"next": "check_in_more",
		},
		"check_in_more": {
			"text": "Payment is in Imperial Kin, credited on completion of each task. Do not touch the cogitator banks. Do not speak to the Overseer. Do not look at the Overseer.",
			"choices_from": "menu",
		},
		"what": {
			"text": "Records. Tithes, deaths, conscriptions, relocations, denunciations. Every soul in Happy Heights is a line in a ledger, and every ledger must balance. When it doesn't, someone sits in a pod until it does.",
			"choices_from": "menu",
		},
		"kin": {
			"text": "Imperial Kin. Scrip of the Administratum, redeemable at approved vendors and at the Emperor's discretion. Not at the noodle stall. Ozzo takes it anyway.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Clerk Vashti, Fourth Grade, Reception and Intake. I have been at this desk for most of my life. I was promoted to it from the desk behind it.",
			"intro": true,
			"choices_from": "menu",
		},
		"how": {
			"text": "Sit at a terminal, follow the prompt, finish the task. Ledgers, filing, transcription, redaction. A literate rat could do it. Several have.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Next.", "Next!", "The Emperor protects. Next."]},
	},

	# The Dagbore Employment Centre: the clerk at window two, and the three in
	# the other queues. Enrolling is done at the terminals (EnrolmentTerminal),
	# which sets "dagbore_enrolled".
	"job_clerk": {
		"start": {
			"text": "Welcome to Dagbore Industries. You're in the correct queue. That already puts you ahead of most of our applicants.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Ah. Still with us. Splendid.", "Window two. New hands only. You have a new look about you.", "Good to see you upright."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Was there anything else? Do say no.",
			"choices": [
				{"text": "I want to sign on.", "next": "sign", "unless": "dagbore_enrolled"},
				{"text": "I've enrolled. Now what?", "next": "enrolled", "if": "dagbore_enrolled"},
				{"text": "I already work the foundry. Day chits.", "next": "chits", "unless": "dagbore_enrolled"},
				{"text": "I've lost my card.", "next": "lost", "if": "dagbore_enrolled"},
				{"text": "What work is there?", "next": "lines"},
				{"text": "I thought Dagbore had left the Heights.", "next": "left"},
				{"text": "Why is nobody at the other windows?", "next": "windows"},
				{"text": "Who are you?", "next": "who"},
				{"text": "No. That's all.", "next": "bye"},
			],
		},
		"sign": {
			"text": "Wonderful. Use one of the terminals along the wall there. It takes your likeness, asks you three questions and finds you a line. Then you put your thumb to the glass and we do the rest. We do all of the rest.",
			"choices_from": "menu",
		},
		"enrolled": {
			"text": "Now you're called. Transit gate, south side, ask for Vetch. He'll have the doors open and a carrier behind them. Do take a lamp. People will keep forgetting the lamp.",
			"choices_from": "menu",
		},
		"chits": {
			"text": "Worked. Past tense, I'm afraid. Day chits are withdrawn. It turned out people were using them to come in for a day. Everybody carries a card now, and the card is for always.",
			"choices_from": "menu",
		},
		"lost": {
			"text": "The terminals will print you another. No charge. Well. There's a charge, but you won't see it.",
			"choices_from": "menu",
		},
		"lines": {
			"text": "Deep Shaft 7, and as of this week the foundry, where a ladle has come free. Haulage, slag and site watch are pending open vacancies, which is to say people keep turning up to them alive. Shaft 7 always has openings. I'd ask you not to watch the board for too long.",
			"choices_from": "menu",
		},
		"left": {
			"text": "We built this block. We poured the floor you're standing on. One doesn't leave a thing like that, one steps out of the room for thirty years. And now there's a new shaft, and we find ourselves in need of company.",
			"choices_from": "menu",
		},
		"windows": {
			"text": "Pay and Dockage is awaiting a clerk. Injury and Loss had one. He's in the queue.",
			"set": "heard_oster_clerk",
			"choices_from": "menu",
		},
		"who": {
			"text": "Corvin Thrale, Intake. I've put half this block to work from this chair. I couldn't tell you a single name, but I'm told the numbers are very good.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": ["Mind the cutter head. It isn't plugged in, but it's never needed to be.", "Next. Oh. There's nobody. Lovely.", "The fire of industry waits for no man. Nor do I. Off you go."]},
	},
	# The guard on its door (DagboreGuard).
	"dagbore_guard": {
		"start": {
			"text": "Job lines are inside. Trouble's out here, with me.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still walking. Good.", "Hands where the shield can see them.", "In or out. Don't lean on the glass."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "What are you guarding?", "next": "what"},
				{"text": "What about the Kings?", "next": "kings"},
				{"text": "I've signed on.", "next": "signed", "if": "dagbore_enrolled"},
				{"text": "I've been down Shaft 7.", "next": "shaft", "if": "shaft_told"},
				{"text": "Does that shield get much use?", "next": "shield"},
				{"text": "Who are you?", "next": "who"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "Moving along.", "next": "bye"},
			],
		},
		"shift": {
			"text": "{relief}, {relief_at}. Counts things. Good warden. Bit clean.",
			"choices_from": "menu",
		},
		"what": {
			"text": "The door, the glass and the queue. People in the queue are company property once they've signed. Before that they're just in the way.",
			"choices_from": "menu",
		},
		"kings": {
			"text": "They run the floor. They don't run this bit of it. Any thug comes past my window looking for a fight, he gets one. If one's chasing you, run this way. I like the exercise.",
			"choices_from": "menu",
		},
		"signed": {
			"text": "Then I'm your guard as well. Don't let it go to your head. I'm the furnace's guard too, and I like the furnace.",
			"choices_from": "menu",
		},
		"shaft": {
			"text": "And back up. That's the half people get wrong. I'd count them all in, of a morning, and say hello. Then I'd count them out at night, and there'd be fewer. I stopped saying that bit out loud.",
			"choices_from": "menu",
		},
		"shield": {
			"text": "Every night, after curfew. I wash it in the morning.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Site Warden Harrow. I did years on the ore gate at Shaft 7, counting them in and counting them out. This is the quiet posting. They said I'd earned it.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": ["Fire's waiting.", "Go on, then.", "Mind how you go."]},
	},
	# A shift down Deep Shaft 7 (DagboreShift, which keeps the shaft_ flags):
	# Rurik Vetch at the transit gate, then in the depot; the depot's people;
	# and what's behind the rock.
	"crew_boss": {
		"openings": [
			{"if": ["shaft_found"], "unless": ["shaft_told"], "next": "unanswered"},
			{"if": ["dagbore_foundry"], "next": "foundry"},
			{"if": ["shaft_told"], "next": "regular"},
		],
		"start": {
			"text": "You're the new hand. Shaft 7. You've got both arms, that's a start. I'm Vetch. I take crews down and I bring up whatever there is.",
			"intro": true,
			"choices_from": "menu",
		},
		"again": {
			"text": ["Carrier's warm. Are you coming or posing?", "Still thinking? It isn't that sort of job.", "Ready? Nobody is. Get in."],
			"choices_from": "menu",
		},
		"regular": {
			"text": ["Back for more. I'd worry about you if I was paid to.", "They've opened another drive. They always open another drive. Fancy it?", "There you are. Same hole, different bit of it."],
			"choices_from": "menu",
		},
		"unanswered": {
			"text": "You came up without a word to me. I like a report. Get in, we'll talk at the depot.",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "I'm ready. Open it up.", "next": "board", "do": "shaft_board"},
				{"text": "Put me on the foundry instead.", "next": "to_foundry", "do": "line_foundry"},
				{"text": "I thought this gate was welded.", "next": "welded"},
				{"text": "What's the job?", "next": "job", "unless": "shaft_told"},
				{"text": "What's the job now?", "next": "job_ore", "if": "shaft_told"},
				{"text": "What does it pay?", "next": "pay"},
				{"text": "What happened to the last crew?", "next": "crew", "unless": "shaft_found"},
				{"text": "Not yet.", "next": "bye"},
			],
		},
		"to_foundry": {
			"text": "Foundry. Warmer, shorter, pays less. I'll change your card. Berta Kolvane has the line. Tell her I sent you, it won't help.",
			"choices_from": "foundry_menu",
		},
		"to_shaft": {
			"text": "Had enough of the light, have you. Fine. It's Shaft 7, then. I'll change your card.",
			"choices_from": "menu",
		},
		"foundry": {
			"text": ["Foundry card. I'm Vetch. I only drive you as far as the depot, after that you're Kolvane's.", "Foundry, is it. You can smell it on the seats. Are you coming?", "Carrier's warm. Not as warm as where you're going."],
			"intro": true,
			"choices_from": "foundry_menu",
		},
		"foundry_menu": {
			"text": "Well?",
			"choices": [
				{"text": "I'm ready. Open it up.", "next": "board", "do": "shaft_board"},
				{"text": "What's the job?", "next": "foundry_job"},
				{"text": "What does it pay?", "next": "foundry_pay"},
				{"text": "Put me on Shaft 7 instead.", "next": "to_shaft", "do": "line_shaft"},
				{"text": "Not yet.", "next": "bye"},
			],
		},
		"foundry_job": {
			"text": "Metal goes in hot and comes out square. Two heats to a shift. You'll want an apron off Pike, then it's the door on the right-hand wall with the green lamp.",
			"choices_from": "foundry_menu",
		},
		"foundry_pay": {
			"text": "Nine, off Kolvane, if there's six good ones on the pallet. I'd say it's safer than my end. I'd say it quietly.",
			"choices_from": "foundry_menu",
		},
		"board": {"text": ["Stand clear of the leaves. They don't stop for feet.", "Mind your toes. Horn first, then doors."]},
		"welded": {
			"text": "One bead down the middle, for show. If people knew it opened, they'd want to go somewhere. It opens for the carrier. You're carrier.",
			"choices_from": "menu",
		},
		"job": {
			"text": "Depot first, for a pick. Then the cage. There's three falls between the landing and the face and I want them gone. Nothing's running down there, so if it's got a handle, turn it. The rest is hitting rocks. You'll pick it up.",
			"choices_from": "menu",
		},
		"job_ore": {
			"text": "Ore. They don't want the drive clear any more, they want what's in the walls. Eight pieces is a shift. It's a different drive every time, so don't bother learning your way round.",
			"choices_from": "menu",
		},
		"pay": {
			"text": "Fifteen a shift, in your hand, when I've seen you upright. More if we get to like you. We have, once or twice.",
			"choices_from": "menu",
		},
		"crew": {
			"text": "A whole crew went down. Lamps are still lit at the face, so they can't have gone far. You find anything, a hat, a hand, you tell me first.",
			"choices_from": "menu",
		},
		"bye": {"text": ["I'll be here. So will the hole.", "Don't be long. It's you or somebody worse."]},
	},
	"crew_boss_depot": {
		"openings": [
			{"if": ["shaft_found"], "unless": ["shaft_told"], "next": "report"},
			{"if": ["foundry_paid"], "next": "foundry_over"},
			{"if": ["foundry_kit"], "next": "foundry_kitted"},
			{"if": ["dagbore_foundry"], "next": "foundry"},
			{"if": ["shaft_paid"], "next": "over"},
			{"if": ["shaft_done"], "next": "payday"},
			{"if": ["shaft_mined", "shaft_up"], "next": "short"},
			{"if": ["shaft_kit", "shaft_told"], "next": "kitted_ore"},
			{"if": ["shaft_kit"], "next": "kitted"},
		],
		"start": {"text": "Depot 9. Don't touch anything with a handle. Stores first, on the left, and ask Pike for a pick. Ask nicely, he counts them.", "intro": true, "choices_from": "menu"},
		"again": {"text": ["Stores, on the left. You can't dig with your opinions.", "Pick first. Then the cage."], "choices_from": "menu"},
		"foundry": {"text": ["Stores first, on the left. Pike will find you an apron. Don't ask whose.", "Apron, then the green lamp. She won't have you on the floor without one."], "intro": true, "choices_from": "menu"},
		"foundry_kitted": {"text": ["Through there. Two heats. If somebody shouts clay, run at it, not away from it.", "Green lamp. That's you. Try to come out the same shape."], "choices_from": "menu"},
		"foundry_over": {"text": ["You're steaming. Carrier's by the roll door. Sit at the back.", "Done? Go home. Leave the window open."], "choices_from": "menu"},
		"kitted": {"text": ["That's the cage. Get in, hold on, swallow.", "Three falls. Don't bring any more down than you have to."], "choices_from": "menu"},
		"kitted_ore": {"text": ["Eight pieces, out of the walls. If it glows, that counts. If it hums, that counts double.", "New drive, new walls. Eight pieces. Mind the ones that glow, I want those counted."], "choices_from": "menu"},
		"over": {"text": ["Shift's done. Carrier's by the roll door. Go and wash.", "Paid and breathing. Don't spoil it, go home."], "choices_from": "menu"},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "What's behind the other doors?", "next": "doors"},
				{"text": "What brings the roof down?", "next": "roof"},
				{"text": "How deep does it go?", "next": "deep"},
				{"text": "What's the stuff that glows?", "next": "strange", "if": "shaft_told"},
				{"text": "Nothing.", "next": "bye"},
			],
		},
		"doors": {
			"text": "Foundry, haulage, the tip, site watch. When somebody leaves, one way or another, the lamp goes green. The foundry's gone green. If you want it, tell me at the gate and I'll change your card.",
			"choices_from": "menu",
		},
		"roof": {
			"text": "Weight. That, and the cutter shaking everything loose. The last ones came down the same night, all at once. I've been at this since I was a boy, and rock isn't usually that punctual.",
			"choices_from": "menu",
		},
		"deep": {
			"text": "Eleven thousand metres to the landing. Head office want it deeper. They've never said what they're digging for, and I've stopped asking, because they looked pleased that I'd asked.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Good.", "Then off you go."]},
		"strange": {
			"text": "Three sorts. The green sings, the white looks like something's knees, and the purple won't hold still. There's three Kin a piece on top for it. It goes in its own box, and the box goes in its own lift. That's all I know, and I've tried to know less.",
			"choices_from": "menu",
		},
		"payday": {
			"text": ["Eight or better, by the tally. And you walked out of the cage. Turn your bag out.", "That's a shift. Let's see it, then. All of it, on the scale."],
			"choices": [
				{"text": "That's everything.", "next": "paid", "do": "shaft_pay"},
				{"text": "(Keep the strange metal in your boots.) That's everything.", "next": "kept", "do": "shaft_hold", "if": "shaft_strange"},
				{"text": "I'll do a bit more first.", "next": "more"},
			],
		},
		"more": {"text": ["Will you. Go on, then. It's your back.", "I've had two people say that to me. Mind the cage."]},
		"short": {
			"text": ["That's not eight. I can pay you by the piece, or you can get back in the cage.", "Is that it? A Kin a piece, that's what that's worth. Or go and find the rest."],
			"choices": [
				{"text": "I'm going back down.", "next": "bye"},
				{"text": "Pay me for what I've got.", "next": "paid_short", "do": "shaft_pay"},
				{"text": "(Keep the strange metal in your boots.) Pay me for what I've got.", "next": "kept", "do": "shaft_hold", "if": "shaft_strange"},
			],
		},
		"paid_short": {"text": "There. Don't spend it all on one noodle. Carrier's by the roll door."},
		"kept": {"text": ["Hm. The tally had you down for something shiny. Must be my eyes. Off you go.", "That's all of it, is it. You're walking a bit heavy. No? Off you go, then."]},
		"searched": {"text": "Boots off. No, both. There it is. That comes out of your packet, and I'll be writing it down. You're not the first. You're not even the first today."},
		"paid": {"text": "Carrier's by the roll door. There'll be another drive tomorrow. There always is."},
		"report": {
			"text": "Drive's open, then. You were a long time at the face. A lot of good hands went down that hole. What did you find?",
			"choices": [
				{"text": "Lamps. Rats. Nobody alive.", "next": "covered", "do": "shaft_cover", "option": ["shaft_seven", "cover"]},
				{"text": "They're alive. They're hiding behind the far fall.", "next": "reported", "do": "shaft_report", "option": ["shaft_seven", "report"]},
				{"text": "What happens to them, if they're alive?", "next": "happens"},
				{"text": "Give me a minute.", "next": "wait"},
			],
		},
		"happens": {
			"text": "They finish their contract. Then they finish the bit we add on. There's twenty-five Kin on top of your fifteen for whoever tells me where to look. Did you find something?",
			"choices_from": "report",
		},
		"wait": {"text": "Take two. I'll be stood here looking at you."},
		"covered": {
			"text": "Nobody. A whole crew, and not so much as a boot. Funny sort of rat, that. I'll write them all in the column, then. Nobody ever comes back from the column. Here's your fifteen.",
			"next": "covered_after",
		},
		"covered_after": {"text": "If you should bump into any of them, being dead, tell them to stay it. Carrier's by the roll door."},
		"reported": {
			"text": "Behind the far fall. Well, well. There's your money, in your hand. The wardens will take a cutter down. You did the right thing. That's what we call it, anyway.",
			"next": "reported_after",
		},
		"reported_after": {"text": "There'll be eighteen a shift for you from now on. Try not to look at the cage when it comes up. Carrier's by the roll door."},
	},
	"depot_stores": {
		"start": {
			"text": "Lamps, picks, rope. I issue them. What I'd like is for one to come back.",
			"choices_from": "menu",
		},
		"again": {"text": ["What have you broken?", "It's on the hook or it's on your bill."], "choices_from": "menu"},
		"menu": {
			"text": "Anything else? It'll be on credit.",
			"choices": [
				{"text": "I need a pick.", "next": "pick", "unless": ["shaft_kit", "dagbore_foundry"]},
				{"text": "I need an apron.", "next": "apron", "if": "dagbore_foundry", "unless": "foundry_kit"},
				{"text": "There's one hook empty.", "next": "hook"},
				{"text": "Did you know the last crew?", "next": "crew"},
				{"text": "Who are you?", "next": "who"},
				{"text": "That's all.", "next": "bye"},
			],
		},
		"pick": {"text": "They're on the counter. Take one from the hatch and I'll write you down.", "choices_from": "menu"},
		"apron": {"text": "On the counter. Leather, so it'll outlast you. That one was Sallow's spare. I've inked the name out. I didn't enjoy it.", "choices_from": "menu"},
		"hook": {"text": "Brannick's. Signed it out the day his crew went down, and nothing's been signed back in. He always wiped it down first. I notice that sort of thing.", "choices_from": "menu"},
		"crew": {
			"text": "Every lamp went out. Not one came back. And the week before, they had every scrap of tinned food off my shelf and two jerrycans of water. For a sixteen-hour shift. I didn't put that in the book. I'm only telling you because you asked about the hook.",
			"choices_from": "menu",
		},
		"who": {"text": "Ambrose Pike, Stores. I've been down there once. I came up and asked if there was anything with a counter.", "intro": true, "choices_from": "menu"},
		"bye": {"text": ["Bring it back.", "Mind the edge on that."]},
	},
	"depot_hand": {
		"start": {
			"text": ["Waiting on site watch. Foundry's gone green, but I've heard why.", "They said haulage. Then they said pending. So I'm pending.", "Shaft 7? I'll wait, thanks. I've got a bench."],
			"choices": [
				{"text": "Why not take Shaft 7?", "next": "why"},
				{"text": "Good luck.", "next": "bye"},
			],
		},
		"why": {"text": ["Because I'm not stupid. Look at the board. Look how many go down, and how many come up.", "My brother was on one of the crews before. He's one of the lucky ones. He came home. He doesn't go near drains now."]},
		"bye": {"text": ["You too. You more than me.", "Mm."]},
	},
	"depot_guard": {
		"start": {
			"text": ["Hands go down with a lamp and a pick. No lamp, no pick, no cage.", "Cage is built for a full crew. You'll have room to stretch."],
			"choices": [
				{"text": "Do you count them back up?", "next": "count"},
				{"text": "Right.", "next": "bye"},
			],
		},
		"count": {"text": "I count the cage. If the cage comes back, that's one cage. That's all they ask for."},
		"bye": {"text": ["Mind the gap.", "Fire waits for no man."]},
	},
	"shaft_crew": {
		"openings": [{"if": ["shaft_found"], "next": "found"}],
		"start": {
			"text": "You're not a warden. Wardens don't dig, they shout. Put the pick down a minute. Please. I'm Dov Brannick, and this is what's left of my crew.",
			"intro": true,
			"set": "shaft_found",
			"quest": ["shaft_seven", "answer"],
			"choices_from": "menu",
		},
		"found": {"text": ["Still here. So are we, for now.", "Is he waiting up there? He'll be waiting."], "choices_from": "menu"},
		"menu": {
			"text": "Ask. We've had nobody new to talk to since we came down here. I'm sick of the sound of Ferris.",
			"choices": [
				{"text": "Everyone thinks you're dead.", "next": "dead"},
				{"text": "Where are the rest of you?", "next": "rest"},
				{"text": "You brought the roof down yourselves.", "next": "roof"},
				{"text": "Why were you knocking?", "next": "knock"},
				{"text": "Here. Have my water.", "next": "water", "cost": {"water": 1}, "set": "shaft_water", "unless": "shaft_water", "relation": {"heights_dwellers": 3}},
				{"text": "What do you want me to say to Vetch?", "next": "vetch"},
				{"text": "I should go up.", "next": "bye"},
			],
		},
		"dead": {
			"text": "Good. That's the idea. You sign that glass and the only way off the books is a line through your name. So we drew it ourselves.",
			"choices_from": "menu",
		},
		"rest": {
			"text": "Home, most of them. There's an old air raise back there, from before Dagbore remembered they owned this. Goes up to the sumps under the Heights. Two days' climb. There's only a few of us left, and Ferris, whose leg won't have it yet.",
			"choices_from": "menu",
		},
		"roof": {
			"text": "Four of them, one after another. Tam set the wedges. Prettiest work we ever did for this company. We left the lamps lit so it'd look sudden.",
			"choices_from": "menu",
		},
		"knock": {
			"text": "Three knocks is men alive. You hear it, you answer it, that's older than Dagbore. Odo heard you fighting and couldn't help himself. I could have throttled him. I'm glad I didn't.",
			"choices_from": "menu",
		},
		"water": {
			"text": "That's. No, give it to Ferris first. All of it, Ferris, don't be polite. Thank you. I'll see that people know.",
			"choices_from": "menu",
		},
		"vetch": {
			"text": "Nothing. Rats and lamps. Two more days and Ferris can climb. But he'll offer you money, and I know what fifteen Kin buys up there, so I won't pretend it's nothing. You'll do what you do.",
			"choices_from": "menu",
		},
		"bye": {"text": "We'll drop this one behind you. Neatly. Go on, before he counts the minutes."},
	},
	"job_docked": {
		"start": {
			"text": "Back of the line's behind me. Not that it moves.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still here. Blind's still down.", "Number hasn't changed. I've been watching it."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "I'm not going anywhere.",
			"choices": [
				{"text": "What are you queueing for?", "next": "what"},
				{"text": "Is the work any good?", "next": "work"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Good luck.", "next": "bye"},
			],
		},
		"what": {
			"text": "They docked me a shift for standing about. I was standing about because the furnace had a man in it. I'd like the shift back.",
			"choices_from": "menu",
		},
		"work": {
			"text": "Foundry's hot and it's loud and the pay's nine Kin. But you know where you are with a furnace. Don't let them send you down Seven.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Tull. Furnace line. I was young when I started. You're on days, aren't you? I've seen the back of your head.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Luck's not the bit that's missing."},
	},
	"job_hurt": {
		"start": {
			"text": "If you're bleeding you're supposed to do it outside. There's a sign.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Thought you were the clerk. You'd have made a poor clerk.", "Any day now."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Go on.",
			"choices": [
				{"text": "What happened to you?", "next": "happened"},
				{"text": "The man at window two says you used to work here.", "next": "clerk", "if": "heard_oster_clerk"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"happened": {
			"text": "Night haulage. A crate shifted. Crushed my hand against the wagon wall, and it wasn't the wagon that moved, and it wasn't the road either. The crate shifted. I've written that on the form three times.",
			"choices_from": "menu",
		},
		"clerk": {
			"text": "Thrale says that, does he? I sat behind that blind for a year. Stamped every claim that came through it. They moved me to haulage the week I started reading them.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Bram Oster. I've got my number here. They'll be calling it any minute.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Mind your hands."},
	},
	"job_hopeful": {
		"start": {
			"text": "Is this the queue for jobs? I've been in it since first bell and I don't like to ask.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["It's moving, I think. I think he moved.", "Did they call me? Did you hear a Wick?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "I shouldn't lose my place.",
			"choices": [
				{"text": "This is Injury and Loss. You want the terminals.", "next": "wrong"},
				{"text": "Why Dagbore?", "next": "why"},
				{"text": "Who are you?", "next": "who"},
				{"text": "See you.", "next": "bye"},
			],
		},
		"wrong": {
			"text": "Oh. No, I'll stay. I reckon I'll need this one after, so I'll be ahead.",
			"choices_from": "menu",
		},
		"why": {
			"text": "My brother signed on. Shaft 7. He said he'd send word where to find him, and he hasn't, so I thought I'd go and work where he works. That'll find him.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Wick. Fifteen, but I put twenty. The machine said that was fine.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "If you see a Dagbore man, tell him I'm very keen."},
	},
}

## How often what they call out is about the lift, and what it's done.
const LIFT_TALK := 0.25
## Short lines an NPC calls out when the player walks past, by dialogue id.
const BARKS := {
	"mask_maker": ["Hold still. No, not you.", "Who moved the maiden?", "First time in? Mind the step.", "Smaller. The smile wants to be smaller."],
	"cook": ["Noodles! Hot noodles!", "Bowl for three Kin!", "Fresh broth! Fresh-ish!"],
	"scavenger": ["Finders keepers!", "Ooh, what's this...", "Rats got here first again."],
	"mechanic": ["Come on, you old wreck...", "Who took my spanner?", "Mind the repulsors."],
	"devotee": ["The Tree remembers.", "Peace be on you.", "Even false light is light."],
	"ganger": ["Eyes front.", "Kings' turf.", "Keep walking."],
	"wesland_guard": ["Move along.", "Keep the stairway clear.", "Papers ready for the clerk."],
	"wesland_clerk": ["Next.", "Form 7-Gamma is the blue one.", "Take a number."],
	"pawnbroker": ["Hands where I can see them.", "We buy anything. Almost.", "Don't tap the glass."],
	"electrician": ["Cells! Fuses! Dead radios raised!", "Don't touch the mat.", "It isn't broken. It's resting."],
	"water_seller": ["Water! Wet water! One Kin!", "Cloudy, siphoned, boiled!", "It was good enough for the last person!"],
	"news_seller": ["Daily Tile! Straight to your hand!", "News! It glows!", "Two Kin a day! Cheaper than finding out!", "Extra! Extra! Well, there isn't, but look at it!"],
	"rune_clerk": ["Adequate protection! Affordable price!", "No shooting in store, please.", "Ask me about helmets."],
	"tailor": ["Mending! Through the gap!", "Your hem's down, dear.", "I can see that seam from here."],
	"rune_guard": ["Mind the scanner.", "In or out.", "No incidents. Yet."],
	"dagmart_clerk": ["Welcome to Dag-Mart!", "Everything, always.", "Cells by the till.", "Zzz... welcome to Dag-Mart."],
	"bun_seller": ["Hot buns! Lucky buns!", "Fresh out of the steamer!", "You! Yes, you! You look hungry!"],
	"pod_clerk": ["Beds in drawers! Ten Kin a sleep!", "Boots off in the pods.", "Keep it down. People are paying to be unconscious."],
	"job_clerk": ["Window two is open.", "New hands this way.", "There is a place for you."],
	"outlet_clerk": ["Tools, kit, clothing.", "Better hands get better kit.", "That one's foremen only."],
	"job_docked": ["One shift. That's all I want back.", "That blind's painted on, I swear."],
	"job_hurt": ["They'll call me next. Any minute.", "The crate shifted."],
	"job_hopeful": ["Is it moving? I think it's moving.", "Did they call a Wick?"],
	"launderer": ["Three Kin a wash.", "Number two eats socks.", "Mind the wet floor."],
	"drifter": ["Spare a can?", "Cold today. Always cold.", "Don't drink from the drains.", "Seen anything fall lately?"],
}


## One person's, with whatever the lift's given them to say laid over it
## (LiftQuestLines).
static func get_conversation(id: String) -> Dictionary:
	if LiftQuestLines.CONVERSATIONS.has(id):
		return LiftQuestLines.CONVERSATIONS[id]
	return TunnelLines.added_to(id, LiftQuestLines.added_to(id, _lines_of(id)))


static func _lines_of(id: String) -> Dictionary:
	for lines: Dictionary in [CONVERSATIONS, BoozerLines.CONVERSATIONS, ArataLines.CONVERSATIONS, SumiLines.CONVERSATIONS, FukuLines.CONVERSATIONS, DenLines.CONVERSATIONS, WaterLines.CONVERSATIONS, SewerLines.CONVERSATIONS, FoundryLines.CONVERSATIONS, RuneLines.CONVERSATIONS, DagMartLines.CONVERSATIONS, OutletLines.CONVERSATIONS, EventLines.CONVERSATIONS, FloorTwoLines.CONVERSATIONS, FloorThreeLines.CONVERSATIONS, FloorFourLines.CONVERSATIONS, NewsLines.CONVERSATIONS, NamesLines.CONVERSATIONS, TengokuLines.CONVERSATIONS, TailorLines.CONVERSATIONS, TailorCrew.CONVERSATIONS, GuardLines.CONVERSATIONS, ResidentsLines.CONVERSATIONS, MaskLines.CONVERSATIONS, SouthLines.CONVERSATIONS, SabosLines.CONVERSATIONS, LiftLines.CONVERSATIONS, FlatLines.CONVERSATIONS]:
		if lines.has(id):
			return lines[id]
	if TunnelLines.CONVERSATIONS.has(id):
		return TunnelLines.CONVERSATIONS[id]
	if SweatboxLines.CONVERSATIONS.has(id):
		return SweatboxLines.CONVERSATIONS[id]
	# (On its own, so the next set of lines added above doesn't collide with it.)
	return DepotLines.CONVERSATIONS.get(id, {})


static func random_bark(id: String) -> String:
	if randf() < LIFT_TALK:
		var rumour := LiftQuestLines.rumour()
		if rumour != "":
			return rumour
	var lines: Array = BARKS.get(id, SewerLines.BARKS.get(id, NamesLines.BARKS.get(id, TengokuLines.BARKS.get(id, ResidentsLines.BARKS.get(id, [])))))
	return lines.pick_random() if not lines.is_empty() else ""

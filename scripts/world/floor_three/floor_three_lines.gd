class_name FloorThreeLines
extends RefCounted
## What the people on Floor 3 say (WarCrew), in DialogueLibrary's format,
## which looks here for ids it doesn't have.
##
## Flags: three_chair_freed (WarCrew.FREED) once Orrin Vale's been let out of
## the Boyz' store, and three_chair_seen if they saw you do it; tannis_dead and
## jakob_dead; met_tannis and met_jakob; three_nurse_helped for bandages.

const CONVERSATIONS := {
	# Tannis, the Crown the King sent up to hold three.
	"three_tannis": {
		"openings": [
			{"if": ["jakob_dead"], "unless": "tannis_told_jakob", "next": "jakob_down"},
			{"if": ["three_chair_freed"], "unless": "tannis_told_chair", "next": "chair_out"},
		],
		"start": {
			"text": "Head down. DOWN. Good. You're not a King and you're not one of those pipe rats, so you're either lost or you're Brick's idea of help. Which?",
			"set": "met_tannis",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still got your head. Good start.", "Talk quick. They've gone quiet, and they only go quiet to load.", "You came back up. Nobody comes back up."],
			"choices_from": "menu",
		},
		"jakob_down": {
			"text": "Say that again. Say it slow. Jakob's down? ...Huh. They haven't stopped shooting. I thought they'd stop. I thought it was HIM. Take this. The King would've given you more, if he'd remembered what for.",
			"set": "tannis_told_jakob",
			"give": {"imperial_kin": 60},
			"relation": {"kronos_kings": 12},
			"choices_from": "menu",
		},
		"chair_out": {
			"text": "Vale's sat in with Mirel, drinking her tea and calling me a disorder. That was you? He wrote the lift rota for this floor. When it's quiet, he's the only one who knows how it's meant to go. You've done us a turn.",
			"set": "tannis_told_chair",
			"relation": {"kronos_kings": 5},
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "What happened up here?", "next": "happened"},
				{"text": "Who are they?", "next": "boyz"},
				{"text": "I heard you came up with nine.", "next": "nine"},
				{"text": "Since when do Kings use guns?", "next": "guns"},
				{"text": "What does the King want with three?", "next": "king"},
				{"text": "How do I get to Floor 4?", "next": "four"},
				{"text": "Can I walk across the middle?", "next": "middle"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll keep my head down.", "next": "bye"},
			],
		},
		"happened": {
			"text": "Three ran itself. Paid the King his cut, and you got a RECEIPT. Then one night the plate comes off the stair from four, and there's men in welding masks, and a thing like a boiler with legs, shouting. We'd lads up here on the collection, pinned up to the eyeballs. Somebody threw a bench. Somebody's pipe went off. I've asked and asked, and nobody can tell me which was first.",
			"choices_from": "menu",
		},
		"boyz": {
			"text": "Jakob's Boyz. With a Z. I've seen it written, it's a Z. They were Mechanicators. They did the heat and the lights, and you never saw one, you just stopped being cold. Then they fell out with the committee, up on four, and shot the lot of them. So when they came through that door in masks, nobody thought they'd come to ASK for something. ...One of my lads swears the big one was shouting \"help\". You hear all sorts, on a pin.",
			"choices_from": "menu",
		},
		"nine": {
			"text": "Not enough. I came up with a full crew, and I kept losing them. Then the King sent me some lads up in the night, and I was that pleased. They'd gone by breakfast. I don't say it out loud now. I chalk it on the wall, and I don't look at the wall.",
			"choices_from": "menu",
		},
		"guns": {
			"text": "Since I got tired of carrying lads down that stair. We take them off theirs. They're rubbish. Dent had one go off in his hand and it took the hand. But you can't bench-press a man who's stood on the other side of a hole.",
			"choices_from": "menu",
		},
		"king": {
			"text": "Windows. He misses the windows. ...No. If three goes, two's next, and two's where it's cooked. No Kronos, no Kings. He knows that. He knew it when he sent me. I tell the lads it's the windows.",
			"choices_from": "menu",
		},
		"four": {
			"text": "North-west corner, round the back of their bit. That's the stair they came down. I've seen it the once, over somebody's shoulder. The door's on a hinge. Half of them still sleep up there. Then Dent got a look round the back of it, and there's ANOTHER wall, and that one's welded. From the inside. You think about that. I do.",
			"choices_from": "menu",
		},
		"middle": {
			"text": "You can. They might not shoot. You're not wide enough to be one of ours. Go round by the west when it's gone quiet, keep under the bags, and if you see lads running at each other, be somewhere else.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Crown of three. It was a promotion.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Under the bags. All of it, not just the head."},
	},

	# Jakob, who won't fit in the chair's chair.
	"three_jakob": {
		"openings": [
			{"if": "tannis_dead", "unless": "jakob_told_tannis", "next": "tannis_down"},
			{"if": ["three_chair_freed", "three_chair_seen"], "unless": "jakob_told_chair", "next": "chair_seen"},
			{"if": "three_chair_freed", "unless": "jakob_told_chair", "next": "chair_gone"},
		],
		"start": {
			"text": "Leave it, lads. It walked in. Nobody walks in. ...Stand on the carpet, where I can hear you over the boiler. You're no crown. You're not on my list. So you're either a part or you're a fault. Which?",
			"set": "met_jakob",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You. Still running, I see.", "Speak up. The boiler's hungry.", "Don't lean on that. That's Lunt's chair. I've not let anybody sit in it."],
			"choices_from": "menu",
		},
		"tannis_down": {
			"text": "Tannis is down? You did that? ...Every night I've put rivets in that one. I'd got to respect the workmanship. Here. Take it, it's wages. I always paid my lads, even when nobody paid me. Meeting's adjourned. LOAD UP!",
			"set": "jakob_told_tannis",
			"give": {"imperial_kin": 60},
			"relation": {"jakobs_boyz": 12},
			"choices_from": "menu",
		},
		"chair_seen": {
			"text": "You let my chair out. My lads watched you. I'm not angry. You'd know, there's a whistle on it. I wanted him for the forms. I know how a floor works, every pipe in it. He knows how to make it say thank you. Now I've only got the guns.",
			"set": "jakob_told_chair",
			"choices_from": "menu",
		},
		"chair_gone": {
			"text": "The old man's out of my store. I've seen the wire. Clean cut, right tool, one go. So it wasn't one of mine. I'd like to meet whoever it was. I'd offer them a job, and then I'd do the other thing.",
			"set": "jakob_told_chair",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Any other business?",
			"choices": [
				{"text": "Why did you come down here?", "next": "want"},
				{"text": "What's a Mechanicator?", "next": "from"},
				{"text": "What's on Floor 4?", "next": "four"},
				{"text": "What happened to the committee?", "next": "committee"},
				{"text": "That's a lot of armour.", "next": "armour"},
				{"text": "Your lads' guns are rubbish.", "next": "guns"},
				{"text": "What have you got against the Kings?", "next": "kings"},
				{"text": "What are the lifts plated over for?", "next": "lifts"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll see myself out.", "next": "bye"},
			],
		},
		"want": {
			"text": "For help. Go on, laugh. We'd people up there who couldn't breathe, and I couldn't mend it. Me. So I took a handful of lads and went down that stair to find a doctor, or clean air, or just somebody who'd KNOW. And there were the Kings, off their heads on that amber muck. I said please. I've not said please since I was a boy. They threw a bench at me. ...There's still help down there, somewhere. They're just stood in front of it.",
			"choices_from": "menu",
		},
		"from": {
			"text": "It's who you never thanked. Heat, light, water, air. We ran the lot off the plant deck on four, us and our fathers. Then the wages stopped, and we kept it running. Then the parts stopped, and we kept it running. Then one night something stopped that I couldn't get running again. ...Next item.",
			"choices_from": "menu",
		},
		"four": {
			"text": "You can go up. The families are up there, and number one wants feeding. Touch nothing with a dial on. ...And there's a wall. Next item. ...I said NEXT ITEM. I told them to shut it. They went over it three times, in the dark, holding the torch for each other. Best work they ever did.",
			"choices_from": "menu",
		},
		"committee": {
			"text": "They sat up on four, in the warm, and we kept it warm. No wages. No parts. Little ones asleep in their coats. I went in with my cap in my hand, and they put us under \"matters arising\". So I said, then I'll turn the heat off. And they sent men with guns to put us out of our beds. ...It went on for days. And when it stopped, I was the one still stood up. Everybody cheered. I never wanted the chair. I wanted VALVES.",
			"choices_from": "menu",
		},
		"armour": {
			"text": "Boiler plate. Inch thick, off number two, when she died. A man can't stand up in it, so I put a boiler on the back, and now it stands up and I go with it. The gun's a rivet gun. It hangs girders. We call it Final Notice. You get one.",
			"choices_from": "menu",
		},
		"guns": {
			"text": "They are. Now and then one goes off backwards. I've told them, that's a tolerance. You don't need good guns. You need a lot of men in masks, and the other fella not knowing who's got the one that works. Mine works. Ask Ma, next door, she'll sell you one that might.",
			"choices_from": "menu",
		},
		"kings": {
			"text": "I came down here begging, and they laughed, and then they broke a lad's back. He was carrying the flask. ...And somebody did that to my floor. I don't know who. But I know who was glad. So they're a blockage, and you clear a blockage, a bit at a time. They think it's a war. It's maintenance. It's got to be maintenance. I know how to do maintenance.",
			"choices_from": "menu",
		},
		"lifts": {
			"text": "Three shafts, and they go all the way up. ALL the way. I know what's meant to come down a lift shaft, and I know the sound it makes. So I had them plated. Think it through.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Mechanicator First Class, plant deck, Happy Heights. Struck off. As in \"Boyz\".",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Mind the hole in the floor. There's Kings under it. They think that's a ceiling."},
	},

	# Ma Spanner, who makes the guns.
	"three_spanner": {
		"start": {
			"text": "Don't touch that one, it's thinking. Hands. Show me your hands. Ten! Look at that. Well, you'd better buy something and spoil it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still ten? You're not using it, then.", "Mind the kettle. It isn't a kettle now.", "Shout up, dear, I've been stood next to these going off."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "What are you selling?", "shop": "three_spanner"},
				{"text": "What do you make them out of?", "next": "made"},
				{"text": "How often do they blow up?", "next": "often"},
				{"text": "Why do you do it?", "next": "why"},
				{"text": "Did you come down from four as well?", "next": "four"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"made": {
			"text": "Three-quarter inch water pipe for the pistols. That's why there's no water on this floor. Bed springs, door bolts, a nail. The shotgun's two pipes and a prayer. The rattler I'm proud of. That's a bread bin.",
			"choices_from": "menu",
		},
		"often": {
			"text": "Some don't go off. Some go off when they feel like it. I keep a list of who's lost what, and I make the grips to fit what's left. That's what they call aftercare.",
			"choices_from": "menu",
		},
		"why": {
			"text": "My whole life a Mechanicator, fitting valves so this place wouldn't leak. And not one thank you. Not a card. I make one pistol out of a towel rail and a boy cries and calls me Ma. You tell me which you'd do.",
			"choices_from": "menu",
		},
		"four": {
			"text": "I had the pump room, dear, on the plant deck. Jakob said we'd be an hour. Pop down, find somebody kind, and come back up with a doctor. I did a flask. ...I carried the toolbag. It wanted both hands, so I couldn't cover my ears. Go up and see Nan Tallow, if you must know. She stayed to listen.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. It's not my name, but nobody's called me anything as nice.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Point it away from you. Both ends."},
	},

	# Orrin Vale, chair of the floor committee, wired to a gas main.
	"three_chair": {
		"openings": [
			{"if": "three_chair_freed", "next": "free"},
		],
		"start": {
			"text": "Ah. At last. You'll be from the Association. No? Then I'll need you to sign in. There's no book. They've burned the book. I'm the chair of this floor, and I'd like it noted that I'm being held in a cupboard.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still in the cupboard. Still the chair.", "I've been minuting this in my head. You're in it.", "Quietly, please. One of them's only asleep."],
			"choices_from": "menu",
		},
		"free": {
			"text": ["Ms Sand has given me a stool and a cup of something brown. I consider this floor to be in session.", "There used to be a whole table of us on the committee. There's me, now. I'm calling it a sub-committee until I hear otherwise.", "I've seconded you. It was unanimous. It was me."],
			"choices": [
				{"text": "What will you do now?", "next": "now"},
				{"text": "What do you know about the lifts?", "next": "lifts_free"},
				{"text": "What do you know about Floor 4?", "next": "four_free"},
				{"text": "Look after yourself.", "next": "bye_free"},
			],
		},
		"menu": {
			"text": "Was there something else?",
			"choices": [
				{"text": "Hold still. I'll cut the wire.", "next": "freed", "do": "three_free_chair"},
				{"text": "What do they want you for?", "next": "forms"},
				{"text": "What happened between you and Jakob?", "next": "on_four"},
				{"text": "What happened, the night they came?", "next": "night"},
				{"text": "What are the lifts plated over for?", "next": "lifts"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I can't help you.", "next": "bye"},
			],
		},
		"freed": {
			"text": "Oh! Oh, that's... thank you. I'd forgotten that foot. No, don't help me up, they'll see. You go out first and make a noise about something, and I'll go round by the back hall. I know every door on this floor. I had them painted.",
			"set": "three_chair_freed",
			"relation": {"heights_dwellers": 8, "jakobs_boyz": -4},
		},
		"forms": {
			"text": "He wants the forms. He's not a stupid man. He's worked out that anyone can shoot a floor, but if you've got the rent book and the water rota, people do what you say and thank you for the receipt. I've told him they're in triplicate. It's the only threat I had.",
			"choices_from": "menu",
		},
		"on_four": {
			"text": "They wanted paying. And they were RIGHT. That's what keeps me awake. There wasn't any money, and I was too ashamed to say so, so I put them under matters arising. He said he'd turn the heat off. And Lunt said we couldn't have that, and sent some lads in with guns. I was in the chair. I could have said no. By the end of the week there was only me left, under the table, and Jakob bent down, and looked at me, and he said, \"Go home, Orrin.\"",
			"choices": [{"text": "And the night they came down here?", "next": "night"}, {"text": "Something else.", "next": "menu"}],
		},
		"night": {
			"text": "They knocked. People forget that. I'd come home from four and had that stair plated over, and I thought, well, that's the end of it. Then a few weeks on, in the middle of the night, there's knocking. It was Jakob. I'd never heard him say please. He said they'd people dying, and would I open the door. And all I could see was poor Lunt. So I sat there in the dark with my coat on, and I didn't make a sound. ...I should have opened the door.",
			"choices_from": "menu",
		},
		"lifts": {
			"text": "Three shafts, all the way up. This landing's been shut since before I was elected, and I've written every quarter. The cars went by regardless, until the other night. He's had plates on the doors since he got here. Not to stop anybody getting in, he told me. To stop hearing it.",
			"choices_from": "menu",
		},
		"now": {
			"text": "Reopen the minutes. Bury Deputy Lunt properly. Then write to both of those gangs, and give them notice. Somebody has to be the first person up here to behave as though it's a floor.",
			"choices": [{"text": "Good luck with that.", "next": "bye_free"}],
		},
		"lifts_free": {
			"text": "There's nothing wrong with the shafts. It's the cars, and the counterweights, and whoever's got the key to the motor room. If anybody ever gets them going, this floor's stop is just behind my chair. I've kept that bit of carpet clear all the years I've sat here. People laughed.",
			"choices": [{"text": "I'll remember that.", "next": "bye_free"}],
		},
		"four_free": {
			"text": "I sat up there every week for years, and I couldn't have told you one of their names. I knew who was behind with their dues. When it got bad I sent a boy up with a reminder. A REMINDER. I've told myself he took a job up there. If you're ever past the school, there was a boy with a satchel.",
			"choices": [{"text": "I'm sorry.", "next": "bye_free"}],
		},
		"who": {
			"text": "{name}. Chair, Residents' Committee, Three and Four, re-elected every time. It's on the badge.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Noted. I'll put down that you attended."},
		"bye_free": {"text": "Mind the bags on your way out. And thank you. I'll have that typed."},
	},

	# The nurse in the Kings' sick bay.
	"three_nurse": {
		"openings": [{"if": "three_nurse_helped", "next": "helped"}],
		"start": {
			"text": "Are you bleeding? No? Then you're in the way. Stand there. Hold this. ...You can put it down now, he's gone to sleep.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Not bleeding? Well done.", "If you're going to stand there, stand there quietly.", "Mind that one. He bites when he's coming round."],
			"choices_from": "menu",
		},
		"helped": {
			"text": ["That lad's sat up. He asked for his weights. That was your bandages.", "Oh, it's you. You can stand where you like."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Quickly, then.",
			"choices": [
				{"text": "Here. Clean bandages.", "next": "bandages", "cost": {"bandage_roll": 2}, "do": "three_bandage", "unless": "three_nurse_helped"},
				{"text": "Are you with the Kings?", "next": "side"},
				{"text": "Do you treat the Boyz too?", "next": "both"},
				{"text": "How bad is it?", "next": "bad"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll get out of your way.", "next": "bye"},
			],
		},
		"bandages": {
			"text": "These are NEW. They're still in the paper. Do you know what I've been using? Curtains. I've been boiling the curtains. ...Give me a minute. There's something in my eye, and I can't touch it with these hands.",
			"set": "three_nurse_helped",
			"relation": {"heights_dwellers": 4, "kronos_kings": 4},
			"choices_from": "menu",
		},
		"side": {
			"text": "I'm with whoever's on the bed. The Kings have the room with the tap. It hasn't got any water in it, but it's nice to have a tap.",
			"choices_from": "menu",
		},
		"both": {
			"text": "I taught half of them to blow their noses. You should see the size of the masks now. They leave them at the end of the west gallery at night, on a door, and somebody whistles. And I go. Tannis knows. Tannis carries the other end of the door.",
			"choices_from": "menu",
		},
		"bad": {
			"text": "Bullet wounds I can sew. It's what comes off the back of those guns. I had a boy yesterday with a bath tap in his shoulder. It still turned.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. School nurse. There was a school. It's the room with all the holes in.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Out by the left, and don't step in that."},
	},

	# Mirel Sand, one of the last tenants on the south side.
	"three_mirel": {
		"start": {
			"text": "Knock first! ...You're not either of them. Sorry. In, in, off the hall. There's nothing to take, and I'd like you to know that before you look.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["It's you. In, quick.", "Still here. So are we. That's the news.", "Shoes off. No, on. What am I saying?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What did you want?",
			"choices": [
				{"text": "Why are you still here?", "next": "still"},
				{"text": "Who's winning?", "next": "winning"},
				{"text": "Here. Get yourselves something to eat.", "next": "fed", "cost": {"canned_food": 2}, "unless": "three_mirel_fed"},
				{"text": "Who's the old man?", "next": "teo"},
				{"text": "Do you know a man called Orrin Vale?", "next": "vale", "unless": "three_chair_freed"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Keep safe.", "next": "bye"},
			],
		},
		"still": {
			"text": "Because it's my flat. Well, it's the Haddons' flat. Mine's the one that's on fire. Downstairs the Kings want rent, and outside there's outside. So we go from room to room, and we knock through ahead of them.",
			"choices_from": "menu",
		},
		"winning": {
			"text": "The wallpaper's losing. They fight over that gallery every night, and in the morning they're all back where they started, only fewer. I've stopped asking who's shooting. I ask which way.",
			"choices_from": "menu",
		},
		"fed": {
			"text": "Tins. With the labels ON. Teo! It's got a picture of a pear! ...Here, take this. It's his lucky one. He says he's had his share out of it.",
			"set": "three_mirel_fed",
			"give": {"brass_lighter": 1},
			"relation": {"heights_dwellers": 5},
			"choices_from": "menu",
		},
		"teo": {
			"text": "That's Teo. He was on the drills till they took his hearing. He can feel the shots in the table, so he keeps the tally. He says it's something to put in the paper, when there's a paper.",
			"choices_from": "menu",
		},
		"vale": {
			"text": "Mr Vale? He fined me for a plant pot. If they've got him, he's across the north side in their store, telling them they've filled it in wrong. ...He kept the lights on in this corridor for twenty years, though. I never thought who did that until they went out.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Hairdresser. I still do a trim, if you don't mind stopping in the middle.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "You too. Left at the door. The right's not there any more."},
	},
}

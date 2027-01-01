class_name FloorFourLines
extends RefCounted
## What people on Floor 4 say (FourCrew), in DialogueLibrary's format. Nan
## Tallow's gives you "Night shift" (NightShiftQuest) and hears how it went.
## The flags are NightWatch's.

const CONVERSATIONS := {
	# Nan Tallow, in 4-03.
	"four_tallow": {
		"openings": [
			{"if": "four_done", "next": "after"},
			{"if": "four_stair", "next": "report"},
			{"if": "four_asked", "next": "going"},
		],
		"start": {
			"text": "Not that chair, love. That one's Em's. You've come up the stair, so you've legs, and you're not one of ours, so nobody's told you to be frightened. Sit on the bed. Do you hear that?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Not that chair, love.", "There. Did you hear it? ...No. It's gone.", "You came back. That's more than most do for me."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "I've the kettle on. Ask.",
			"choices": [
				{"text": "What's behind the weld?", "next": "weld"},
				{"text": "Is there a way up to Floor 5?", "next": "five"},
				{"text": "I could go in and start the fan.", "if": "four_told", "next": "offer"},
				{"text": "Who's Em?", "next": "em"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you be.", "next": "bye"},
			],
		},
		"weld": {
			"text": "The rest of us. Forty-one. It was the spring, ten past four in the morning, and the big fan stopped. Nobody heard it. You don't hear a thing stop. Whoever was on shift got a headache. Whoever was in bed on the Rows slept right through. And then they got up, and went to work, and they wouldn't be spoken to.",
			"set": "four_told",
			"choices": [
				{"text": "What did you do?", "next": "weld_2"},
				{"text": "Something else.", "next": "menu"},
			],
		},
		"weld_2": {
			"text": "Jakob said shut it. So they shut it. Three times over. And the whole time they were welding there were people on the other side, knocking, quite politely, asking what the noise was. My Em was one. I know his knock. I held the torch.",
			"choices_from": "menu",
		},
		"five": {
			"text": "East side, past the fan. You'll not get up it. When the fan went, everything it used to take away had to sit somewhere, and it's sat on that stair ever since. You'd be dead by the landing. Get the fan going and it'd clear in a minute. But the fan's in there. With them.",
			"set": "four_told",
			"choices_from": "menu",
		},
		"offer": {
			"text": "Would you? ...No, you listen first, because I'll not have you on my ears as well. Peg minds the plate in the boiler hall. It lets you into the run, behind the lifts. Light comes first: three breakers, in the switchroom. Then the fan wants its hand crank, and that hangs on the wall in 4-31. That's Em's. Then you can turn her over.",
			"choices": [
				{"text": "And the forty-one?", "next": "rules"},
				{"text": "Maybe not today.", "next": "bye"},
			],
		},
		"rules": {
			"text": "Their masks are welded on. They did it to themselves, the first morning, so as not to be distracted. So they can't see you. They can't see your torch. But they can hear a shoelace. Go on your haunches, and go slow. If one stops tapping, you stop breathing. When the hooter goes they all stand still a bit: that's when you walk. And love? You can knock one down. Don't be there when it gets up.",
			"set": "four_asked",
			"quest": ["night_shift", "run"],
			"choices": [
				{"text": "I'll get it running.", "next": "promise"},
			],
		},
		"promise": {"text": "If you see Em... no. You just see to the fan."},
		"going": {
			"text": ["You're still in one piece. Light first, then the crank from 4-31, then the fan.", "On your haunches. And not that chair.", "I heard the breakers from here. Or I heard something."],
			"choices": [
				{"text": "Tell me again what to do.", "next": "remind"},
				{"text": "How do I stay alive in there?", "next": "remind_2"},
				{"text": "I'm going back in.", "next": "bye"},
			],
		},
		"remind": {
			"text": "Peg, at the plate in the boiler hall. Along the run, and you come out in the switchroom: three breakers. Out by the fuse store, and round the gallery to the south side. The Rows. Em's door is 4-31. The crank's on his wall. Then the east side, and the fan. The stair to five's just past it. There's a door in the west weld as well, and you can lift the bar from in there.",
			"choices": [{"text": "And how do I stay alive?", "next": "remind_2"}, {"text": "Right.", "next": "bye"}],
		},
		"remind_2": {
			"text": "Crouch. Creep. Stop when they stop. Wait for the hooter. There's buttons on posts that set the tannoy talking somewhere else, and they'll go to it every time. They never could ignore a tannoy. And anything that's running, stand next to it. They can't hear you over it, and it calms them.",
			"choices": [{"text": "Right.", "next": "bye"}],
		},
		"report": {
			"text": "I felt it. It moved the curtain. First air through that grille since the spring, and it smelt of oil and dust and them. You did that. ...Did you go in 4-31?",
			"choices": [
				{"text": "I've brought you his watch.", "if": "four_watch", "next": "watch"},
				{"text": "He wasn't there.", "next": "no_watch"},
			],
		},
		"watch": {
			"text": "Oh. ...Ten past four. He'd never take that off. He slept in it. I used to say, what do you need to know the time for, you're asleep. ...Was he sat down?",
			"choices": [
				{"text": "He was sat down. He looked comfortable.", "next": "sat"},
				{"text": "He was stood up. He's still going round.", "next": "stood"},
			],
		},
		"sat": {
			"text": "Good. That's good. He never would, you know. Forty years, I never got him to sit. ...Here. This was for a holiday. And go up that stair, love, when whoever's holding the door lets go of it. They'll have to sleep some time.",
			"set": "four_done", "quest": ["night_shift", "done"],
			"give": {"imperial_kin": 90, "fuse_pack": 1}, "relation": {"jakobs_boyz": 14},
		},
		"stood": {
			"text": "Checking on everybody. Yes. He would be. ...Thank you for not making it nice. Here. This was for a holiday. And go up that stair, love, when whoever's holding the door lets go of it.",
			"set": "four_done", "quest": ["night_shift", "done"],
			"give": {"imperial_kin": 90, "fuse_pack": 1}, "relation": {"jakobs_boyz": 14},
		},
		"no_watch": {
			"text": "No. He'd be working. He'll have been pleased about the fan. He'll have said it was late. ...Here. This was for a holiday. What about five? Did you get up to it?",
			"choices": [{"text": "Somebody's holding the door shut. From their side.", "next": "held"}],
		},
		"held": {
			"text": "Are they? Sensible. I'd hold it too.",
			"set": "four_done", "quest": ["night_shift", "done"],
			"give": {"imperial_kin": 70, "fuse_pack": 1}, "relation": {"jakobs_boyz": 12},
		},
		"after": {
			"text": ["I sat in his chair last night. Just to see. It's a terrible chair.", "They've gone quiet. They've still got the hammers, mind. But there's a tune in it now.", "He knocked. I knocked back. Three, and a gap, and one."],
			"choices": [
				{"text": "I've brought you his watch.", "if": "four_watch", "unless": "four_watch_given", "next": "late_watch", "set": "four_watch_given"},
				{"text": "What's three, and a gap, and one?", "next": "knock"},
				{"text": "Look after yourself.", "next": "bye"},
			],
		},
		"late_watch": {"text": "Ten past four. ...You went back in for that? For me? Put it on the saucer, love. By his cup."},
		"knock": {"text": "It's what you do on a boiler, to say you're out of it and they can light the fire. \"All clear. Nobody in here.\" He's been telling me for months, love. I didn't want to hear it."},
		"em": {
			"text": "My husband. Foreman on nights, and proud as a cat about it. He'd come off shift and sit in that chair, no, he'd stand by that chair, and tell me every bolt. He was having a lie down in 4-31 when the air stopped. I'd told him to. He looked tired.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Fifty-one years a Mechanicator. I taught Jakob to lag a pipe. He cried when he burned his thumb. He was thirty.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Mind the noise, love."},
	},

	# Peg, with her back against the plate.
	"four_peg": {
		"openings": [
			{"if": "four_done", "next": "after"},
			{"if": "four_asked", "next": "ready"},
		],
		"start": {
			"text": "Shh! ...Right. What? No. It's shut. It's shut because I'm sat on it. Nan Tallow says who goes through, and she's never said anybody.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still shut.", "Talk quieter. Talk like you're thinking it.", "That was you, wasn't it? Say that was you."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "What's through there?", "next": "through"},
				{"text": "Has anybody come back?", "next": "back"},
				{"text": "Who are you?", "next": "who"},
				{"text": "As you were.", "next": "bye"},
			],
		},
		"ready": {
			"text": ["She said YES? ...All right. I drop the bar behind you. It's not that I want to. Knock when you want back in, and if I can hear it, so can they.", "It's off the latch. Go low. Go slow. Don't run in the run.", "If I hear you running, I'm not opening it. I'm sorry. That's the rule."],
			"choices": [
				{"text": "What's through there?", "next": "through"},
				{"text": "Has anybody come back?", "next": "back"},
				{"text": "I'm going in.", "next": "go"},
			],
		},
		"through": {
			"text": "The run. It goes along behind the lifts, two metres wide, no lights. There's a bit in the middle where you feel like there's someone at the other end. There isn't. I've looked. And then sometimes there is.",
			"choices": [{"text": "Right.", "next": "bye"}],
		},
		"back": {
			"text": "Corrie went in to get her brother. I said I'd wait at the door. I heard her come back. I heard her feet, and I know her feet, and I'd got my hand on the bar. And she knocked. And she'd never knock. She'd shout. So I didn't open it.",
			"choices": [{"text": "You did right.", "next": "right"}, {"text": "...", "next": "bye"}],
		},
		"right": {"text": "That's what everybody says. They don't sit here, though."},
		"go": {"text": "Haunches. Haunches! ...Good luck."},
		"after": {
			"text": ["I still sit here. I've moved the cushion, though.", "You can hear the fan through it, if you put your head just here. It's nice, actually."],
			"choices": [{"text": "You can open it now and then.", "next": "no"}, {"text": "As you were.", "next": "bye"}],
		},
		"no": {"text": "No. But I might knock."},
		"who": {"text": "{name}. I'm the door.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Quiet feet."},
	},

	# Hobb, the stoker.
	"four_hobb": {
		"start": {
			"text": "Evening. Mind your sleeve. This is number one. Number one, this is... somebody. She likes to be told.",
			"choices_from": "menu",
		},
		"again": {"text": ["She's in a good mood. Stand there, you'll get the benefit.", "Back again? She said you would be."], "choices_from": "menu"},
		"menu": {
			"text": "Warm enough?",
			"choices": [
				{"text": "What happened to the other boiler?", "next": "two"},
				{"text": "Who does this heat?", "next": "heat"},
				{"text": "Why is everybody afraid of that wall?", "next": "wall"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll let you work.", "next": "bye"},
			],
		},
		"two": {"text": "Number two. She died, and Jakob's wearing her. He asked her first. I thought that was decent. Inch plate, she was. He'll be warm, anyway.", "choices_from": "menu"},
		"heat": {"text": "All of them. One to fifteen. The Kings down on two, as well, oh yes. They're shooting at us and I'm keeping their bench warm. Nobody's told me to stop, and I've not asked. You don't let a boiler out because you've had words.", "choices_from": "menu"},
		"wall": {"text": "It's not the wall. I shovel all night, and I get a rhythm up. One, and two, and one, and two. And there's somebody the other side keeping time. He's very good. He only goes wrong when I do it to catch him out.", "choices_from": "menu"},
		"who": {"text": "{name}. Stoker. I was a baker, but it's the same hours.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Shut the... there isn't a door. Never mind."},
	},

	# Ladle, in the mess.
	"four_cook": {
		"start": {"text": "Bowl? There's no bowls. There's bowls. Sit. It's hot and it's wet and I can name nearly all of it.", "choices_from": "menu"},
		"again": {"text": ["It's the same one. It's always been the same one. I just top it up.", "Sit! You're letting the cold in, just by looking like that."], "choices_from": "menu"},
		"menu": {
			"text": "More?",
			"choices": [
				{"text": "I'll have a bowl.", "unless": "four_fed", "next": "fed", "set": "four_fed"},
				{"text": "What's in it?", "next": "stew"},
				{"text": "Who do you cook for?", "next": "forty"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'm full.", "next": "bye"},
			],
		},
		"fed": {"text": "There. And one in a tin for later. Don't look at it in daylight. We've not got daylight, so that works out.", "give": {"canned_food": 1, "water": 1}, "relation": {"jakobs_boyz": 1}, "choices_from": "menu"},
		"stew": {"text": "Turnip. Kelp. The idea of a goat. A bolt, for the iron. You take the bolt OUT, I'm not an animal.", "choices_from": "menu"},
		"forty": {"text": "There's nineteen of us up here tonight. I do sixty bowls. It's habit. I leave them on the side, by the gate. In the morning there's two empty. Every morning. Washed. I've never told anybody that. Why did I tell you that?", "choices_from": "menu"},
		"who": {"text": "{name}. Because of the ladle. It broke. I kept the name.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Bowl back on the side. Washed, if you like. They do."},
	},

	# Ines Vold, in control.
	"four_dials": {
		"openings": [{"if": "four_air", "next": "air"}],
		"start": {"text": "Don't touch. Don't lean. Don't ask me if that one's meant to be lying down. This desk ran fifteen floors. Now it runs a boiler and my nerves.", "choices_from": "menu"},
		"again": {"text": ["Heat, nominal. That's the list. That's the whole list.", "It's still counting them. Forty-one of forty-one."], "choices_from": "menu"},
		"air": {"text": ["AIR says OK. It hasn't said OK since the spring. I've been sat here looking at two letters.", "Every needle on that row stood up at once. I screamed. I've apologised to Hobb."], "choices_from": "menu"},
		"menu": {
			"text": "Quickly. It might move.",
			"choices": [
				{"text": "What does the screen mean, forty-one of forty-one?", "next": "count"},
				{"text": "Could the lifts work again?", "next": "lifts"},
				{"text": "What stopped the air?", "next": "stopped"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you to watch it.", "next": "bye"},
			],
		},
		"count": {"text": "Crew on deck. They clock on. There's a card machine in there, and every morning at six, forty-one cards go in it. I can see it from here. Nobody's late. In the old days somebody was ALWAYS late.", "choices_from": "menu"},
		"lifts": {"text": "From here? Yes, that's the annoying thing. The shafts are behind you, and the drive's on this deck. It's light I haven't got, and a key to the motor room nobody'll own up to. Get me those and I'd have a car moving in an hour. Then we'd find out what's stood in it.", "choices_from": "menu"},
		"stopped": {"text": "Nothing broke. I've read the log forty times. Ten past four, somebody walked up to the big fan, and switched it off. In the proper order. And signed for it. It isn't any of our names.", "choices_from": "menu"},
		"who": {"text": "{name}. Plant control, nights. It's always nights.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Don't let the door bang."},
	},

	# Wick, the other side of it, whispering.
	"four_wick": {
		"openings": [{"if": "four_air", "next": "air"}],
		"start": {"text": "(Whispering.) Carpet. Get on the CARPET. ...There. They can't hear you on the carpet. I did the walls as well. Hello. You're the first one who's come in and not been counted.", "set": "four_met_wick", "choices_from": "menu"},
		"again": {"text": ["(Whispering.) Carpet!", "(Whispering.) I watched you come across. You step on your heels. Don't.", "(Whispering.) There's tins. Open them under the blanket."], "choices_from": "menu"},
		"air": {"text": ["(Whispering.) It's loud. Isn't it lovely? I talked out loud this morning. I said \"cheese\".", "(Whispering.) They're humming. Under the fan. Same note as it. I don't think they know."], "choices_from": "menu"},
		"menu": {
			"text": "(Whispering.) What?",
			"choices": [
				{"text": "How have you lasted in here?", "next": "last"},
				{"text": "What do I need to know about them?", "next": "rules"},
				{"text": "What's the telescope for?", "next": "scope"},
				{"text": "There's one in a black apron.", "next": "foreman"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'm off.", "next": "bye"},
			],
		},
		"last": {"text": "(Whispering.) I don't sleep on the Rows. I snore, they'd put me in here with the coats. So I woke up with a headache, and everybody else woke up with... that. And then I heard the welding, and I thought, I could shout. And then I saw what happened to the one who shouted.", "choices_from": "menu"},
		"rules": {"text": "(Whispering.) One noise, they wonder. Two, they come. Close, they RUN. They go where you WERE, so don't be there. When the hooter goes, they stand, seven seconds, and they don't hear a thing. I do my washing up. And if you've one right on top of you: don't. Move. It'll put its face in your face. It's only listening.", "choices_from": "menu"},
		"scope": {"text": "(Whispering.) I look across at the other floors. There's a preacher on two who waves. There's a woman on nine who waters a plastic plant. And I look up at five. There's somebody there with a telescope, looking at me.", "choices_from": "menu"},
		"foreman": {"text": "(Whispering.) ...In 4-31? Sat down? No. No, there's forty-one of them, and I've counted them every night since, and every one of them's got a grey apron. I don't know who that is. Was he looking at you?", "choices_from": "menu"},
		"who": {"text": "(Whispering.) {name}. I changed the lamps. I'm not one of them and I'm not one of the others. I'm just in here.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "(Whispering.) Toes first. TOES."},
	},
}

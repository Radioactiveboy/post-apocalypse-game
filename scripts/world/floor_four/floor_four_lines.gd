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
			{"if": "four_told_nan", "next": "to_ines"},
			{"if": "four_air", "next": "report"},
			{"if": "four_asked", "next": "going"},
		],
		"start": {
			"text": "Not that chair, love. That one's Em's. You've come up the stair, so you've legs, and you're not one of ours, so nobody's told you to be frightened. Sit on the bed. Do you hear that? In the wall. There. That's fingers.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Not that chair, love.", "There. Did you hear it? ...No. It's gone up on the ceiling.", "You came back. That's more than most do for me."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "I've the kettle on. Ask.",
			"choices": [
				{"text": "What's behind the weld?", "next": "weld"},
				{"text": "Is there a way up to Floor 5?", "next": "five"},
				{"text": "I could go in and start the fan.", "if": "four_told", "next": "offer"},
				{"text": "What happened with the committee?", "next": "committee"},
				{"text": "Who's Em?", "next": "em"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you be.", "next": "bye"},
			],
		},
		"committee": {
			"text": "They'd a nice room with a carpet, and we'd our coats on indoors. Em went in with Jakob to ask for the wages, and they laughed at his hands. Then it was shooting. In our corridor, love, where the little ones play. And when it was done they all cheered Jakob, and carried him about, and then he came in here and was sick in my sink. A few weeks it was quiet, after. I thought, well, that's the worst over.",
			"choices": [
				{"text": "Why did he go down to three?", "next": "went_down"},
				{"text": "Something else.", "next": "menu"},
			],
		},
		"went_down": {
			"text": "For help. The night it happened. He thought there'd be a doctor, or somebody'd know what it was. I said, take that plate off, you'll frighten them to death. He said, what if they don't listen, Nan? So he kept it on. ...And there were the Kings. I've sat here and thought about it. If he'd gone down in his shirt.",
			"choices_from": "menu",
		},
		"weld": {
			"text": "The rest of us. Everybody on nights. Husbands, mostly, and somebody's girl, and two lads who only swapped shifts for the money. Three nights ago, gone four in the morning, the big fan stopped, and so did the lifts. Then there was a smell down the grilles, sweet, like pear drops. Whoever was on shift started screaming. Whoever was in bed on the Rows slept right through, and that was worse. Because then they woke up.",
			"set": "four_told",
			"choices": [
				{"text": "Woke up how?", "next": "changed"},
				{"text": "What did you do?", "next": "weld_2"},
				{"text": "Something else.", "next": "menu"},
			],
		},
		"changed": {
			"text": "I looked, before they put the last plate on. I wish I hadn't. That was Corrie Pell. I've known her since she was a bump. Her arms came down to the floor, love. And she was the colour of candle wax, and there was just skin where her eyes go. And she turned round as if I'd called her.",
			"choices": [
				{"text": "What did you do?", "next": "weld_2"},
				{"text": "Something else.", "next": "menu"},
			],
		},
		"weld_2": {
			"text": "Jakob said shut it. So they shut it. Three times over. And when they started welding there were people the other side, knocking, quite politely, asking what the noise was. By the time they'd finished it wasn't knocking. My Em was one. I know his knock. I held the torch.",
			"choices_from": "menu",
		},
		"five": {
			"text": "East side, past the fan. You'll not get up it. Whatever that muck is, it's all over the deck, and it's sat on that stair thick as soup. It's the fan takes the air away, and the fan's stood still. Get her belt turning and it'd clear in a minute. But she's in there. With them.",
			"set": "four_told",
			"choices_from": "menu",
		},
		"offer": {
			"text": "Would you? ...No, you listen first, because I'll not have you on my ears as well. Peg minds the plate in the boiler hall. It lets you into the run, behind the lifts. Light comes first: three breakers, in the switchroom. Then the fan's belt wants winding on by hand, and the crank for it hangs on the wall in 4-31. That's Em's. Then you can start her.",
			"choices": [
				{"text": "And the gas?", "next": "mask"},
				{"text": "Maybe not today.", "next": "bye"},
			],
		},
		"mask": {
			"text": "Here. That's Em's spare. He'd want it used. It's good rubber, and there's four filters, and you get three or four minutes out of each. Less if you run. When it starts to tick, it's nearly done, so have the next one where your hand is. Out on the gallery it's thinner. There's more filters about in there, if you look where a fitter would look.",
			"choices": [
				{"text": "And the night crew?", "next": "rules"},
			],
		},
		"rules": {
			"text": "They can't see you. They've nothing to see with. But they can hear a shoelace. Go on your haunches, and go slow. If one stops, you stop breathing. When the hooter goes they all stand still a bit: that's when you walk. Some of them go about on their hands. Look up. Look down. And love? You can knock one over. It won't stay over. That muck won't let them lie down.",
			"set": "four_asked",
			"quest": ["night_shift", "run"],
			"give": {"plant_respirator": 1, "plant_filter": 4},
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
			"text": "Peg, at the plate in the boiler hall. Along the run, and you come out in the switchroom: three breakers. Out by the fuse store, and round the gallery to the south side. The Rows. Em's door is 4-31. The crank's on his wall. Then the east side, and the fan. There's a door in the west weld as well, and you can lift the bar from in there.",
			"choices": [{"text": "And how do I stay alive?", "next": "remind_2"}, {"text": "Right.", "next": "bye"}],
		},
		"remind_2": {
			"text": "Crouch. Creep. Stop when they stop. Wait for the hooter. There's buttons on posts that set the tannoy talking somewhere else, and they'll go to it every time. They never could ignore a tannoy. Keep your mask on, and if you're short of filters, Peg's a box by the hatch. She'll count them.",
			"choices": [{"text": "Right.", "next": "bye"}],
		},
		"report": {
			"text": "It moved the curtain. First clean air through that grille since it happened. And I'd got up to put the kettle on, and then I heard them. We all heard them. Right through the plate. ...And then we didn't. Tell it me straight, love. I'm too old to be spared.",
			"choices": [
				{"text": "The gas was all that was keeping them up. When it went, they died. All of them.", "next": "told"},
				{"text": "It's over for them. They're lying down.", "next": "told_soft"},
			],
		},
		"told": {
			"text": "All of them. ...Corrie, and Pell's two boys, and Dunmow who sang. I said all their names over last night, out loud, in case I'd started forgetting. I haven't. ...And I gave you the mask, and sent you in to do it. No. Don't. It was a kindness. It's only got a terrible face on.",
			"choices": [
				{"text": "I found this in 4-31. It's Em's.", "if": "four_watch", "next": "watch"},
				{"text": "I couldn't tell which was Em.", "next": "no_watch"},
			],
		},
		"told_soft": {
			"text": "Lying down. ...He never would, you know. All the years we were married, I never once got him to lie down when he was tired. ...You're kind. You needn't be. I heard it. I'll be hearing it. I gave you the mask, and sent you in to do it, and it was the right thing, and I'll thank you not to let me forget that.",
			"choices": [
				{"text": "I found this in 4-31. It's Em's.", "if": "four_watch", "next": "watch"},
				{"text": "I couldn't tell which was Em.", "next": "no_watch"},
			],
		},
		"watch": {
			"text": "Oh. Oh, that's his. He slept in it. I used to say, what do you need to know the time for, you're asleep. ...It's in a bag. It's got a number on it. Who puts a number on a man's watch? And this, this is somebody's sums. So many dead. So many still walking about. Like they were doing the stock. \"The client will be pleased.\" Somebody sat in my Em's chair and wrote that down. While they were...",
			"set": "four_watch_given",
			"choices": [
				{"text": "Somebody did this to them.", "next": "who_did"},
				{"text": "Who'd been up here, before it happened?", "next": "who_did"},
			],
		},
		"no_watch": {
			"text": "No. I don't suppose you could. I'd have known him by the knock. ...There was somebody else in there, though, wasn't there? Peg says she's heard shoes. Good shoes. Ours never had good shoes.",
			"choices": [
				{"text": "I saw somebody. In a suit. Watching.", "next": "who_did"},
				{"text": "Who'd been up here, before it happened?", "next": "who_did"},
			],
		},
		"who_did": {
			"text": "There were crates came up, the day before. No marks on, or there had been, and somebody'd had a scraper to them. Men with better masks than ours. We thought it was filters. ...There's talk. There's always talk. Some new firm that wants its name known, and thinks of us down here as so many head of cattle. I don't know what they're called, love. Nobody'll say it twice. I'd only be guessing, and they deserve better than a guess.",
			"choices": [
				{"text": "What happens now?", "next": "next"},
			],
		},
		"next": {
			"text": "Now Jakob cuts that weld down, and we go in and fetch them out, and wash them, and I say all the names. That's ours to do. You go and see Ines, on the dials. Tell her the deck's clear. She's not slept since the cars stopped, and there's a block full of people stood at those gates. ...Here. This was for a holiday. Go on.",
			"set": "four_told_nan", "quest": ["night_shift", "tell"],
			"give": {"imperial_kin": 90, "fuse_pack": 1}, "relation": {"jakobs_boyz": 10},
			"choices": [{"text": "I'm sorry about Em.", "next": "sorry"}, {"text": "I'll tell her.", "next": "bye"}],
		},
		"sorry": {"text": "So am I. He'd have been pleased about the fan. He'd have said it was late."},
		"to_ines": {
			"text": ["Ines, love. On the dials, just along the row. She'll want to hear it from somebody who's stood in there.", "I'm all right. I'm doing the names. You go and see Ines."],
			"choices": [
				{"text": "I've brought you his watch.", "if": "four_watch", "unless": "four_watch_given", "next": "late_watch", "set": "four_watch_given"},
				{"text": "I'm going.", "next": "bye"},
			],
		},
		"after": {
			"text": ["I sat in his chair last night. Just to see. It's a terrible chair.", "It's very quiet, isn't it? I keep listening. You get so you miss it.", "Corrie, and Dunmow, and the Pell boys... I say them in the order they'd come in for their tea."],
			"choices": [
				{"text": "I've brought you his watch.", "if": "four_watch", "unless": "four_watch_given", "next": "late_watch", "set": "four_watch_given"},
				{"text": "Who do you think did it?", "next": "who_again"},
				{"text": "Look after yourself.", "next": "bye"},
			],
		},
		"late_watch": {"text": "That's Em's watch. ...You went back in for that? For me? And it's got a number on. ...Put it on the saucer, love. By his cup. We'll take the number off."},
		"who_again": {"text": "Somebody who wanted to see what'd happen. That's the worst of it. Not cross with us. Not after anything. Just had a look, and wrote it down, and went home."},
		"em": {
			"text": "My husband. Foreman on nights, and proud as a cat about it. He'd come off shift and sit in that chair, no, he'd stand by that chair, and tell me every bolt. He was having a lie down in 4-31 when the air stopped. I'd told him to. He looked tired.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I was a Mechanicator before most of this lot were born. I taught Jakob to lag a pipe. He burned his thumb and he cried. Grown man. Don't tell him I told you.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Mind the noise, love."},
	},

	# Peg, with her back against the plate.
	"four_peg": {
		"openings": [
			{"if": "lift_running", "next": "lift"},
			{"if": "four_done", "next": "found"},
			{"if": "four_air", "next": "after"},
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
			"text": ["She said YES? ...All right. Mask on. There's filters in the box. I drop the bar behind you. It's not that I want to. Knock when you want back in, and if I can hear it, so can they.", "It's off the latch. Mask, filters, low, slow. Don't run in the run.", "If I hear you running, I'm not opening it. I'm sorry. That's the rule."],
			"choices": [
				{"text": "What's through there?", "next": "through"},
				{"text": "Has anybody come back?", "next": "back"},
				{"text": "I'm going in.", "next": "go"},
			],
		},
		"through": {
			"text": "The run. It goes along behind the lifts, two metres wide, no lights. Sometimes there's one in it. You hear it on the walls. And sometimes there's somebody in shoes. Good shoes. They don't hurry. I don't know which I like less.",
			"choices": [{"text": "Right.", "next": "bye"}],
		},
		"back": {
			"text": "Corrie went in to get her brothers, that first morning. I said I'd wait at the door. I heard her come back. I'd got my hand on the bar. And I thought, that's never two feet. That's four. And she knocked. And she'd never knock. She'd shout. So I didn't open it.",
			"choices": [{"text": "You did right.", "next": "right"}, {"text": "...", "next": "bye"}],
		},
		"right": {"text": "That's what everybody says. They don't sit here, though."},
		"go": {"text": "Haunches. Haunches! ...Good luck."},
		"after": {
			"text": ["I heard them. I'd my back to it. I felt it, in the plate. And I didn't open it then either.", "You can hear the fan through it, if you put your head just here. Just the fan."],
			"choices": [{"text": "You can open it now.", "next": "no"}, {"text": "As you were.", "next": "bye"}],
		},
		"found": {
			"text": ["I opened it. I went and found her. She was by the fan. She looked... she looked like somebody had put her down gently. That was you. So. Thank you.", "It's funny, not having my back to something. I keep looking round for the door."],
			"choices": [{"text": "You waited for her. That counts.", "next": "counts"}, {"text": "Look after yourself.", "next": "bye"}],
		},
		"counts": {"text": "...Yeah. Yeah, all right. If you say it, I'll have it. You're the only one who's been on both sides."},
		"lift": {"text": ["Ines says I can be on the lift. Doors. I'm good at doors. But these ones you OPEN for people.", "You want to go down? I'll hold it. I'll hold it as long as you like."], "choices": [{"text": "You'll be good at it.", "next": "counts_lift"}, {"text": "See you, Peg.", "next": "bye"}]},
		"counts_lift": {"text": "I know! Nine times I've been. I've only got stuck once, and that was me, I'd sat down."},
		"no": {"text": "I know. I'm going to. I'm going to go and find Corrie. In a minute."},
		"who": {"text": "{name}. I'm the door.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Quiet feet."},
	},

	# Hobb, the stoker.
	"four_hobb": {
		"openings": [{"if": "lift_running", "next": "lift"}, {"if": "four_done", "next": "saved"}],
		"saved": {"text": ["Here. Sit. No, there, that's the warm end, I keep it for people. You went in there and turned the air on, and nobody's knocked on my wall since. I'd give you something. I've only got coal.", "You again. Good. She likes you. I like you as well, but she's the one who matters."], "choices_from": "menu"},
		"lift": {"text": ["I can hear the car go by behind her. Number one sulked about it for a day. She's come round. We both have. Thank you.", "They brought my coal up in the lift. In the LIFT. I've carried that up on my back since I was a lad. Come here. No, all right, a handshake."], "choices_from": "menu"},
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
				{"text": "Why is everybody afraid of that wall?", "unless": "four_air", "next": "wall"},
				{"text": "Did you see anything, before it happened?", "next": "crates"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll let you work.", "next": "bye"},
			],
		},
		"two": {"text": "Number two. She died, and Jakob's wearing her. He asked her first. I thought that was decent. Inch plate, she was. He'll be warm, anyway.", "choices_from": "menu"},
		"heat": {"text": "All of them. One to fifteen. The Kings down on two, as well, oh yes. They're shooting at us and I'm keeping their bench warm. Nobody's told me to stop, and I've not asked. You don't let a boiler out because you've had words.", "choices_from": "menu"},
		"crates": {"text": "I saw the trolley. Six crates, steaming cold, and it isn't cold anywhere near me. Four of them pushing, in masks like fishbowls, and one in a suit who wasn't. I said, is that the new filters? And he looked at me the way I look at coal.", "choices_from": "menu"},
		"wall": {"text": "It's not the wall. I shovel all night, and I get a rhythm up. One, and two, and one, and two. And there's something the other side keeping time. Down by the skirting. It's very good. It only goes wrong when I do it to catch it out.", "choices_from": "menu"},
		"who": {"text": "{name}. Stoker. I was a baker, but it's the same hours.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Shut the... there isn't a door. Never mind."},
	},

	# Ladle, in the mess.
	"four_cook": {
		"openings": [{"if": "lift_running", "next": "lift"}, {"if": "four_done", "next": "saved"}],
		"saved": {"text": ["Everybody budge up! This is who did the fan. What do you want? You can have anything. It's stew. But you can have the GOOD end of it.", "I put a bowl out for every one of them last night. Nan said the names. Nobody ate. Then we washed them, and put them away. ...You should have been there. Next time, you sit with us."], "choices_from": "menu"},
		"lift": {"text": ["You! Do you know what came up in that lift this morning? Salt. I'd forgotten about salt. I cried in the pan, which was also salt.", "I've a cousin coming to dinner. From the docks. He's getting the lift. I've told him who mended it."], "choices_from": "menu"},
		"start": {"text": "Bowl? There's no bowls. There's bowls. Sit. It's hot and it's wet and I can name nearly all of it.", "choices_from": "menu"},
		"again": {"text": ["It's the same one. It's always been the same one. I just top it up.", "Sit! You're letting the cold in, just by looking like that."], "choices_from": "menu"},
		"menu": {
			"text": "More?",
			"choices": [
				{"text": "I'll have a bowl.", "unless": "four_fed", "next": "fed", "set": "four_fed"},
				{"text": "What's in it?", "next": "stew"},
				{"text": "Who do you cook for?", "next": "bowls"},
				{"text": "What are people saying about it?", "next": "rumour"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'm full.", "next": "bye"},
			],
		},
		"fed": {"text": "There. And one in a tin for later. Don't look at it in daylight. We've not got daylight, so that works out.", "give": {"canned_food": 1, "water": 1}, "relation": {"jakobs_boyz": 1}, "choices_from": "menu"},
		"stew": {"text": "Turnip. Kelp. The idea of a goat. A bolt, for the iron. You take the bolt OUT, I'm not an animal.", "choices_from": "menu"},
		"rumour": {"text": "People say all sorts. My cousin's on the docks. He says there's a new firm throwing money about, off-world, guns or chemicals or both, and already got a great House buying off them. He says you don't take a job in their sheds, because you don't come home from the sheds. He says they've a word for us lot down here. \"Stock.\" Like soup. ...I'm not saying it's them. I'm saying it's soup.", "choices_from": "menu"},
		"bowls": {"text": "Everybody. Still. I know half of them aren't coming, and I put their dinner out anyway, because the night I don't is the night I've given up on them. I leave it on the side, by the gate. And in the morning there's a couple of bowls been emptied. Licked clean. I've never told anybody that. Why did I tell you that?", "choices_from": "menu"},
		"who": {"text": "{name}. Because of the ladle. It broke. I kept the name.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Bowl back on the side. Washed, if you like."},
	},

	# Ines Vold, in control.
	"four_dials": {
		"openings": [
			{"if": "four_done", "next": "list"},
			{"if": "four_told_nan", "next": "news"},
			{"if": "four_air", "next": "air"},
		],
		"news": {
			"text": "AIR says OK. I've been sat here looking at two letters. ...Nan sent you. Go on. Say it. I heard it, I had the speaker up, I'd thought it might be a bearing. Say it anyway.",
			"choices": [
				{"text": "They're dead. All of them. The deck's clear.", "next": "news_2"},
			],
		},
		"news_2": {
			"text": "Right. ...Right. I did their cards, you know. I knew all their numbers. ...No, I want to work. If I stop I'll start. Ask me something with an answer.",
			"choices": [
				{"text": "What would it take to get the lifts back?", "next": "lead"},
				{"text": "Who turned the fan off?", "next": "signed"},
			],
		},
		"signed": {
			"text": "Nothing broke. I've read that log till I can see it with my eyes shut. Just gone four, somebody walked up to the big fan, and switched it off. In the proper order. Then the lift drive, in the proper order. And signed for it. It isn't any of our names. It isn't a name I know at all.",
			"choices": [{"text": "And the lifts? What would it take?", "next": "lead"}],
		},
		"lead": {
			"text": "Power. The cars are all right. They're hung in the shafts behind you with their doors shut, and there's nothing getting to them. The drive's on this deck, on your side of that weld, so for three nights it might as well have been on the moon. Now I can walk up to it. Only the motor room's locked, and the key isn't on its hook, and whatever fed that drive's been taken out, not tripped.",
			"choices": [{"text": "What do you need?", "next": "lead_2"}],
		},
		"lead_2": {
			"text": "A day, to put my hands on it and write a list. Then somebody to go and get what's on it. Think about it. The ground to the top, in a minute, and not one step of it through the Kings. If I had a car moving you could be anywhere in this block before your tea went cold. ...Jakob's lot'll be in there fetching ours out. I can't ask them. You go in places, and you come back. I'll want you.",
			"set": "four_done", "quest": ["night_shift", "done"], "relation": {"jakobs_boyz": 4},
			"choices": [{"text": "You know where I am.", "next": "lead_bye"}],
		},
		"lead_bye": {"text": "I don't, actually. Nobody does. Come and find ME."},
		"list": {
			"text": ["Still writing my list. Motor room key. Drive feed. Eight hours' sleep.", "I've been in and looked at her. The drive. I'd to step over... I've been in. I'm still writing it up.", "Not yet. Soon. When I know what she needs, you'll be sick of the sight of me."],
			"choices": [
				{"text": "Who turned the fan off?", "next": "signed_again"},
				{"text": "I'll look in again.", "next": "bye"},
			],
		},
		"signed_again": {"text": "I've the page here. Neat hand. Proper order. Whoever it was had read the manual, and I WROTE the manual, and there are two copies. I'd like to know who had the other one.", "choices_from": "list"},
		"start": {"text": "Don't touch. Don't lean. Don't ask me if that one's meant to be lying down. This desk used to run half the block. Now it runs a boiler and my nerves.", "choices_from": "menu"},
		"again": {"text": ["Heat, nominal. That's the list. That's the whole list.", "It still says they're all at work. Every one of them. Nobody's clocked off."], "choices_from": "menu"},
		"air": {"text": ["AIR says OK. And then the noise. ...Go and tell Nan. She should have it first. Then come back and tell me.", "Every needle on that row stood up at once. I cheered. And then I heard what was under it. Go and see Nan Tallow."], "choices_from": "menu"},
		"menu": {
			"text": "Quickly. It might move.",
			"choices": [
				{"text": "Why does the screen say everybody's still at work?", "next": "count"},
				{"text": "Could the lifts work again?", "next": "lifts"},
				{"text": "What stopped the air?", "next": "stopped"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you to watch it.", "next": "bye"},
			],
		},
		"count": {"text": "Because nobody told it. They all clocked on, that night, and not one of them's clocked off. So it thinks they're doing a very long shift. ...I could turn it off. I get as far as the switch. And then I think, well, that's them gone, then, isn't it. So I leave it.", "choices_from": "menu"},
		"lifts": {"text": "From here? Yes, that's the annoying thing. The shafts are behind you, and the drive's on this deck. But it's the far side of that weld, in that muck, with them. And there's a key to the motor room nobody'll own up to. All three cars stopped the same minute as the fan. That's not a fault. Faults don't keep time.", "choices_from": "menu"},
		"stopped": {"text": "Nothing broke. I've read that log till I can see it with my eyes shut. Just gone four, somebody walked up to the big fan, and switched it off. In the proper order. And signed for it. It isn't any of our names.", "choices_from": "menu"},
		"who": {"text": "{name}. Plant control, nights. It's always nights.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "Don't let the door bang."},
	},

	# Wick, the other side of it, whispering.
	"four_wick": {
		"openings": [{"if": "four_air", "next": "air"}],
		"start": {"text": "(Whispering.) In, in, shut it, mind the coats. Carpet. Get on the CARPET. ...There. They can't hear you on the carpet, and it can't get in past the coats. You can take that off your face. Hello. You're the first one who's come in on two legs.", "set": "four_met_wick", "choices_from": "menu"},
		"again": {"text": ["(Whispering.) Carpet!", "(Whispering.) I watched you come across. You step on your heels. Don't.", "(Whispering.) There's tins. Open them under the blanket."], "choices_from": "menu"},
		"air": {"text": ["They've stopped. I can hear the... is this me? Is this how loud I am? I can hear the fan. I can hear only the fan.", "I keep whispering. There's nobody to whisper for. I knew all their coughs."], "choices_from": "menu"},
		"menu": {
			"text": "(Whispering.) What?",
			"choices": [
				{"text": "How have you lasted in here?", "next": "last"},
				{"text": "What do I need to know about them?", "next": "rules"},
				{"text": "What's the telescope for?", "next": "scope"},
				{"text": "I saw somebody in a suit.", "next": "foreman"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'm off.", "next": "bye"},
			],
		},
		"last": {"text": "(Whispering.) I snore. They'd put me in here with the coats, and I'd stuffed the door so nobody'd complain. So I woke up with a headache, and everybody else woke up with... I watched it, through the hole. It took an hour. You could hear their bones going. And then I heard the welding, and I thought, I could shout. And then I saw what happened to the one who shouted.", "choices_from": "menu"},
		"rules": {"text": "(Whispering.) One noise, they wonder. Two, they come. Close, they RUN. They go where you WERE, so don't be there. When the hooter goes, they stand, seven seconds, and they don't hear a thing. I do my washing up. The low ones are fast, and then they're not, and you think they've gone. They've not gone. And if you've one right on top of you: don't. Move. It'll put its face in your face. It's only listening.", "choices_from": "menu"},
		"scope": {"text": "(Whispering.) I look across at the other floors. There's a preacher on two who waves. There's a woman on nine who waters a plastic plant. And I look up at five. There's somebody there with a telescope, looking at me.", "choices_from": "menu"},
		"foreman": {"text": "(Whispering.) You saw him? I thought I'd made him up. He came in after, when it was all yellow, with a little light and a mask like a fishbowl. He sits in Em's chair and writes. They don't go for him. He's got something on his belt that ticks, and they turn their heads away. He measured one. He had a TAPE. ...He goes up the stair to five, and somebody lets him in.", "choices_from": "menu"},
		"who": {"text": "(Whispering.) {name}. I changed the lamps. I'm not one of them and I'm not one of the others. I'm just in here.", "intro": true, "choices_from": "menu"},
		"bye": {"text": "(Whispering.) Toes first. TOES."},
	},
}

class_name FlatLines
extends RefCounted
## What people on Floor 1 say once they've let you into their flat
## (FlatTenants), in DialogueLibrary's format, which looks here for ids it
## doesn't have. All of it, names included, is a placeholder.

const CONVERSATIONS := {
	# Joss Pellow, 1-10.
	"flat_pellow": {
		"start": {"text": "You're not from the school, are you? No. Nobody's from the school. There isn't a school. Sit down.", "choices_from": "menu"},
		"again": {"text": ["Mind that, it's drying. Mind THAT, it's wet.", "They're out. Listen to it. Isn't it lovely?"], "choices_from": "menu"},
		"menu": {
			"text": "Go on, then.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "How many of you live here?", "next": "many"},
				{"text": "Where are the children?", "next": "where"},
				{"text": "What's through there?", "next": "room"},
				{"text": "You just leave the door open?", "next": "door"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {"text": "Joss. Joss Pellow. Mam, mostly. I answer to MAM through two walls and a pillow.", "intro": true, "choices_from": "menu"},
		"many": {"text": "Five. Two, if anybody official's asking. There's a man along the landing who likes to ask. If you've two children you get rations for two, and if you've four you get a letter about it.", "choices_from": "menu"},
		"where": {"text": "In the walls, I expect. There's tunnels behind the north flats and they know every inch. They come home black, and they come home hungry, and they do come home. I count them in. Every night, I count them.", "choices_from": "menu"},
		"room": {"text": "That's theirs. I don't go in without knocking. Tuck's drawn the whole block on the wall, from the bottom to the top. He's never been to the top. He's put a tree on it.", "choices_from": "menu"},
		"door": {"text": "If it's locked, it's locked with one of them on the wrong side. Anyway, what would you take? Boots? You'd never get a pair that matched.", "choices_from": "menu"},
		"bye": {"text": "Shut it behind you. And if you see any of mine, tell them it's getting cold. It isn't. Tell them anyway."},
	},

	# Harker Cole, 1-15, who thinks you're his son.
	"flat_cole": {
		"openings": [{"if": "cole_told", "next": "told_again"}, {"if": "cole_dav", "next": "dav_again"}],
		"start": {
			"text": "Dav. Sit yourself down, lad. You're cold, I can feel it coming off you. Is it raining at the pit head? It always rains, coming off.",
			"choices": [
				{"text": "I'm not Dav, Mr Cole.", "next": "told", "set": "cole_told"},
				{"text": "...Aye, Da. It's raining.", "next": "dav", "set": "cole_dav"},
				{"text": "I can't stop.", "next": "bye"},
			],
		},
		"dav": {"text": "I knew it. I said to your brothers, I said that's rain. They're asleep, don't wake them. They've an early start. You've all got an early start.", "intro": true, "choices_from": "dav_menu"},
		"dav_again": {"text": ["There he is. Is it still raining?", "Dav. I kept the lamp in for you."], "choices_from": "dav_menu"},
		"dav_menu": {
			"text": "What is it, lad?",
			"choices": [
				{"text": "What was it like, when you were down there?", "next": "down"},
				{"text": "Are the others all right?", "next": "others"},
				{"text": "You should get some sleep, Da.", "next": "sleep"},
			],
		},
		"down": {"text": "You know what it was like. You stood next to me. ...It was warm. People don't tell you that. Eleven kilometres down, it's as warm as a bed. You could always tell a man who'd been called up early, because he was shivering.", "choices_from": "dav_menu"},
		"others": {"text": "Ted's got a cough. Wil's got a girl. I made the beds this morning. They'd hardly been slept in.", "choices_from": "dav_menu"},
		"sleep": {"text": "I will. I will, in a minute. I'll just see you all in first."},
		"told": {
			"text": "No. ...No, you've not his step. I did know. It's only that when the door goes, I've generally said it before I've thought.",
			"intro": true, "choices_from": "menu",
		},
		"told_again": {"text": ["It's you. I know it's you, this time. Sit down.", "Not Dav. I've got it. Come in anyway."], "choices_from": "menu"},
		"menu": {
			"text": "It's good of you to stop.",
			"choices": [
				{"text": "What happened to him?", "next": "what"},
				{"text": "What are the three beds for?", "next": "beds"},
				{"text": "Is there anybody who looks in on you?", "next": "looks"},
				{"text": "Mind how you go, Mr Cole.", "next": "bye"},
			],
		},
		"what": {"text": "Shaft 7. All three, and not even the same year. They send you a slip, and there's a bit of Kin with it. I've never known what you'd spend it on.", "choices_from": "menu"},
		"beds": {"text": "I do them of a morning. It gets me up. If I stopped, there'd be a day I didn't do it, and then I'd have to know why.", "choices_from": "menu"},
		"looks": {"text": "Joss's lot, from the end. They come and read me the Tile, and they get the long words wrong, and I let them. Sister Oda for my chest. You'd be surprised who comes in, if you don't lock it.", "choices_from": "menu"},
		"bye": {"text": "Leave it on the latch, would you? In case."},
	},

	# Edda Finch, 1-20.
	"flat_finch": {
		"start": {"text": "If it's stopped, leave it on the side. If it's going, why are you here?", "choices_from": "menu"},
		"again": {"text": ["You've been three thousand and some seconds. I wasn't counting. They were.", "Well? Is it broken, or are you?"], "choices_from": "menu"},
		"menu": {
			"text": "Yes?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Why have all the clocks stopped?", "next": "stopped"},
				{"text": "Who needs a clock down here?", "next": "need"},
				{"text": "Have you lived here long?", "next": "long"},
				{"text": "I won't keep you.", "next": "bye"},
			],
		},
		"who": {"text": "Edda Finch. My father did the clock in the gate hall. It's a screen now. It's been wrong since the day they put it up, and I've written to them about it, annually.", "intro": true, "choices_from": "menu"},
		"stopped": {"text": "You noticed. Most people don't. The ones on that wall run off the block's mains, and they all stopped together, at ten past four in the morning. The same night as the lifts. Everything I've wound by hand is perfectly all right. I'd leave them, if I were you. I have.", "choices_from": "menu"},
		"need": {"text": "Everybody. There's no sun, there's no weather, the lights come on when somebody in an office says so. If you've your own clock, then it's ten to seven because it IS ten to seven, and not because you've been told.", "choices_from": "menu"},
		"long": {"text": "Sixty-one years, two months and a Tuesday. There was a family in every one of these, once. You could tell the time by the frying.", "choices_from": "menu"},
		"bye": {"text": "You won't. Nobody can. That's rather the point of it."},
	},

	# Lowry Speck, 1-21.
	"flat_speck": {
		"start": {"text": "Shh! Hello. Sorry. They were nearly asleep. You can talk, just do it like you're telling a secret.", "choices_from": "menu"},
		"again": {"text": ["That one's been doing your walk. Look. Look at him.", "Hello. They've had a good day. One of them learned a new swear."], "choices_from": "menu"},
		"menu": {
			"text": "What do you want to know?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Where did you get birds?", "next": "where"},
				{"text": "What do they sing?", "next": "sing"},
				{"text": "Do you ever let them out?", "next": "out"},
				{"text": "I'll go. Slowly.", "next": "bye"},
			],
		},
		"who": {"text": "Lowry. And this is Button, in the pocket. He had a bad wing, and now he's got a good wing and a bad attitude.", "intro": true, "choices_from": "menu"},
		"where": {"text": "They fall. Down the shaft, from the top. There must be a hole in something, up there. They come all that way down and there's nothing at the bottom but the fountain. So I get to them first, if I can. I've got quite a long net.", "choices_from": "menu"},
		"sing": {"text": "Whatever they've heard. So it's the Dag-Mart tune, mostly, and the curfew bell. But there's one, the grey one, she does something none of the others do. I think it's from before. I think it might be a real one.", "choices_from": "menu"},
		"out": {"text": "I did, once. I opened the cage and I opened the door, and they all sat there. Then one went out and sat on the railing, and looked up for ages. And then she came back in. I don't know what you do with that.", "choices_from": "menu"},
		"bye": {"text": "Quick-slow-quick on the door. That's it. You're good at this."},
	},

	# Sister Oda, 1-24. She'll patch you up once.
	"flat_oda": {
		"start": {"text": "Name? No, don't tell me. If I don't know it, I can't be asked. Where does it hurt?", "choices_from": "menu"},
		"again": {"text": ["Let me look at you. Hm. Carry on.", "You again. I keep the needle warm."], "choices_from": "menu"},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Could you spare anything for the road?", "unless": "oda_bandaged", "next": "spare"},
				{"text": "Where's it all come from?", "next": "supplies"},
				{"text": "Who comes to you?", "next": "patients"},
				{"text": "Don't the Kings mind?", "next": "kings"},
				{"text": "I'll get out of your way.", "next": "bye"},
			],
		},
		"who": {"text": "Oda. I'm not anybody's sister. I had eleven years on a Medicae ward, and then they moved it upstairs, and they didn't move me.", "intro": true, "choices_from": "menu"},
		"spare": {"text": "One roll. Keep it dry. If you use it on a cut you can see the bottom of, you've used it wrong and you should've come here.", "give": {"bandage_roll": 1}, "set": "oda_bandaged", "choices_from": "menu"},
		"supplies": {"text": "I boil what I can and I borrow what I can't. Somebody at the laundrette is two dozen sheets short, and I hope he never does the sum.", "choices_from": "menu"},
		"patients": {"text": "People who'd sooner not meet a Mora-Doc. It's very quick, the Mora-Doc. It's very clean. Then it sends you a bill, and the bill goes to Dagbore, and Dagbore asks why you weren't at work.", "choices_from": "menu"},
		"kings": {"text": "I've had half of them on that table, crying for their mothers. They hold the door for me on the stairs. They don't know why they do it. I do.", "choices_from": "menu"},
		"bye": {"text": "Eat something green. I know. I know there isn't any. Eat something, then."},
	},
}

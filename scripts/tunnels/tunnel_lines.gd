class_name TunnelLines
extends RefCounted
## What people say in the service ways behind Floor 1's flats (TunnelFolk), in
## DialogueLibrary's format, which looks here for ids it doesn't have. EXTRA is
## laid over people's lines elsewhere, as LiftQuestLines' is. CHATS are what
## they say to each other (TunnelLife). The "do" actions are
## TunnelLife.dialogue_action()'s; the flags are listed in TunnelQuests.

const CONVERSATIONS := {
	# --- The wash house ------------------------------------------------------------------
	"tun_bett": {
		"start": {"text": "Wipe your feet. No, on the way OUT. What've you brought me?", "choices_from": "menu"},
		"again": {"text": ["Oh, it's you. Mind the wet. It's all wet.", "You again. You want feeding or washing? I only do the one."], "choices_from": "menu"},
		"menu": {
			"text": "Well? My water's going cold.",
			"choices": [
				{"text": "I found this ticket on a dead man.", "if": "tun_body_found", "unless": "tun_bett_told", "next": "ticket"},
				{"text": "Tell me about Tesk again.", "if": "tun_bett_told", "unless": "tun_nell_settled", "next": "tesk"},
				{"text": "Nell told me what happened.", "if": "tun_nell_confessed", "unless": "tun_nell_settled", "next": "knew"},
				{"text": "How's Nell?", "if": "tun_nell_kept", "next": "nell_well"},
				{"text": "About Nell.", "if": "tun_nell_told", "next": "nell_gone"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Need a hand with anything?", "unless": "tun_bundle", "next": "work"},
				{"text": "I'll take that bundle round.", "if": "tun_bundle", "unless": "tun_bundle_done", "next": "bundle_where"},
				{"text": "Here. Oda says thank you.", "if": "tun_bundle_done", "unless": "tun_bundle_paid", "next": "bundle_paid"},
				{"text": "Who comes in here?", "next": "comes"},
				{"text": "Can you wash this?", "next": "wash", "cost": {"imperial_kin": 2}},
				{"text": "I'll let you get on.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Bett to people who pay. I've had my arms in hot water since I was a girl, and I've not been in any trouble. That's a joke. You're allowed.", "intro": true, "choices_from": "menu"},
		"work": {"text": "There's a bundle wants taking to Sister Oda on the west landing. Sheets, mostly. Don't unfold them. She's a nurse, love, you don't want to know and I don't want to have to get them clean again.", "set": "tun_bundle", "choices_from": "menu"},
		"bundle_where": {"text": "Sister Oda. West landing, white door, smells of carbolic. Just give it her, she'll know whose it is.", "choices_from": "menu"},
		"bundle_paid": {"text": "You actually went! Do you know how many of those end up on the night market? Here. And a biscuit. Don't tell Ivy there's biscuits.", "set": "tun_bundle_paid", "give": {"imperial_kin": 9, "ration_bar": 1}, "relation": {"heights_dwellers": 2}, "choices_from": "menu"},
		"comes": {"text": "Everybody. That's the beauty of it. You can hate your neighbour's guts all week, and come washday you're holding the other end of his sheet. I've had two fellas come in to fight and go out with their folding done.", "choices_from": "menu"},
		"wash": {"text": "Give it here. ...What did you do, roll in it? There. It's not clean, it's damp. But it's a better class of dirt.", "choices_from": "menu"},
		"ticket": {
			"text": "Where did you get that? ...Give it here. Oh. That's Corvin Tesk's good coat. Every other Thursday, and never a please. He collected the rents along this landing. Well. He collected.\n\nIn the CHUTE? No. No, I've no idea, love. I wash. I don't look.",
			"set": "tun_bett_told",
			"choices": [
				{"text": "You went white just then.", "next": "white"},
				{"text": "Did anybody want him dead?", "next": "want"},
			],
		},
		"white": {"text": "It's the steam. ...Ask the porters, if you must ask somebody. Nothing heavy moves in here without one of those two moaning about it. And go gently, will you? Whoever it was. You didn't know him.", "choices_from": "menu"},
		"want": {"text": "Want? Get in the queue. But there's wanting, and there's... Ask the porters. Nothing heavy moves in here without one of those two moaning about it.", "choices_from": "menu"},
		"tesk": {"text": "Rent-man. Good coat, clean hands. He'd keys to half the landing. \"For emergencies,\" he'd say, and jingle them at you. At the girls, mostly.", "choices_from": "menu"},
		"knew": {
			"text": "I know. I've known since she came in with that shirt. I've let her wash it every day for a week and I've not said one word, because what would I say?\n\nListen. There's a tin behind the soap. It's what I've got put by. You could take it, and you could forget where the chute is. I'd not think less of you. I'd just like to know which sort you are.",
			"choices": [
				{"text": "Give me the tin. I never saw a thing.", "option": ["do_not_feed", "money"], "next": "tin"},
				{"text": "Keep your tin, Bett.", "next": "no_tin"},
			],
		},
		"tin": {"text": "Right. There. That's every bit of it. ...So now we both know.", "set": ["tun_nell_paid", "tun_nell_settled"], "give": {"imperial_kin": 55}},
		"no_tin": {"text": "...Then go and say it to her. Not me. She's been waiting for somebody to come through that door, and I'd like it to be somebody kind.", "choices_from": "menu"},
		"nell_well": {"text": "She slept! All night, in a bed, on her own, with the chair where chairs go. She came in singing. She's a dreadful voice. I've told her to keep it up.", "choices_from": "menu"},
		"nell_gone": {"text": "Two of them came for her, in the middle of the morning, with her hands still wet. She asked me to finish the sheets.\n\nI'll wash your things. I'll take your Kin. But I've nothing to say to you, and I'd be glad if you'd not stand there."},
		"bye": {"text": "Go on, then. Shut the door, you're letting my steam out."},
	},
	"tun_ivy": {
		"start": {"text": "Hello, my love. Are you married? No? I can always tell. It's the elbows.", "choices_from": "menu"},
		"again": {"text": ["Come and hold this leg. I'll do the other leg.", "Ooh, it's you. Sit by me. I've heard something DREADFUL."], "choices_from": "menu"},
		"menu": {
			"text": "Go on, ask me. I know everybody's business. I've had it in my hands.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Go on, then. What's dreadful?", "next": "gossip"},
				{"text": "What's wrong with Nell?", "unless": ["tun_nell_told", "tun_nell_kept"], "next": "nell"},
				{"text": "Heard anything from the Kings' den?", "next": "den"},
				{"text": "Mind your hands, Ivy.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I was a dancer. Don't laugh! Floor 20, when there was a Floor 20 with a floor you could dance on. I'd legs. I've still got them, they're under here somewhere.", "intro": true, "choices_from": "menu"},
		"gossip": {"text": [
			"That Left Harry, on the market? He's got a BROTHER. Sells the rights. They've not spoken since their mother's funeral. They turned up in the one pair.",
			"The little chap in the den, with the clipboard. Cries. I've seen the hankies.",
			"There's a fella at the end of the landing, ever so ordinary. Never one stain. Not one, in all these years. You tell me what sort of man never spills anything.",
			"Madam Ito was engaged to a deep-sea diver. In a tower block! He said he'd bring her the sea. She got a postcard."],
			"choices_from": "menu"},
		"nell": {"text": "She's not been home. She thinks I haven't noticed. She sleeps on that bench with her shoes on. ...You get a feeling for it, at my age. Somebody's frightened her. I just hope it's over.", "choices_from": "menu"},
		"den": {"text": "They send their towels. They're very polite, one at a time. But have you felt the WALL down there? Warm as toast. And our coppers stone cold by supper. I say nothing. I say it quite loudly, though.", "choices_from": "menu"},
		"bye": {"text": "They're past minding, sweetheart. You mind yours."},
	},
	"tun_nell": {
		"openings": [{"if": "tun_nell_kept", "next": "free"}, {"if": "tun_nell_paid", "next": "paid"}, {"if": "tun_nell_confessed", "next": "waiting"}],
		"start": {"text": "We're... there's a queue. Bett does the tickets. Sorry. Sorry, did you want something?", "choices_from": "menu"},
		"again": {"text": ["Oh. It's only you.", "Is it... did somebody send you?"], "choices_from": "menu"},
		"menu": {
			"text": "What is it?",
			"choices": [
				{"text": "I've got your key, Nell. He had it.", "if": "tun_nell_door", "next": "key"},
				{"text": "Are you all right?", "next": "fine"},
				{"text": "Who are you?", "next": "who"},
				{"text": "That shirt looks clean to me.", "next": "shirt"},
				{"text": "I'll leave you be.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I do the small things. Cuffs and that. I'm careful.", "intro": true, "choices_from": "menu"},
		"fine": {"text": "I'm fine. I'm FINE. Everybody keeps... I didn't sleep. It's the pipes.", "choices_from": "menu"},
		"shirt": {"text": "It isn't. It looks it. You hold it up and it looks it, and then you put it down, and... It isn't.", "choices_from": "menu"},
		"key": {
			"text": "...He said it was for emergencies.\n\nThe first time I thought I'd dreamed it. Somebody sat on the end of my bed, just sat there, in a good coat. I put a chair against the door, and he moved the chair. I told him I'd scream and he said, go on, then, and we both listened to how nobody was coming.\n\nSo the next time I had the iron. The flat iron. It was still hot. I'd been doing his shirt.",
			"set": "tun_nell_confessed",
			"choices_from": "choose",
		},
		"waiting": {"text": "You came back. I've been stood here trying to guess which way you'd come back.", "choices_from": "choose"},
		"choose": {
			"text": "So that's it. That's what I did. What happens to me now?",
			"choices": [
				{"text": "Nothing. Here's your key. Nobody else has one now.", "option": ["do_not_feed", "key"], "next": "given", "do": "tun_give_key"},
				{"text": "I have to tell somebody, Nell.", "next": "telling"},
				{"text": "I need to think.", "next": "think"},
			],
		},
		"given": {"text": "...That's the only one?\n\nI'm going to go home. I'm going to shut the door, and I'm going to lock it, and I'll stand there, and it'll be locked. I don't even know what I'll do after that. Sleep, I think. I think I'll just sleep.\n\nThank you. I can't... thank you.", "set": ["tun_nell_kept", "tun_nell_settled"], "relation": {"heights_dwellers": 6}},
		"telling": {"text": "Yes. I thought so. It'll be Mrs Hanada at the Association, won't it? She's got a form for it, I expect. ...Could you let me finish these first? Only they're somebody's good sheets."},
		"think": {"text": "All right. I'm not going anywhere. I wouldn't know how."},
		"paid": {"text": "Bett told me. What it cost. That was for her knees. She was going to have her knees done.\n\nI'll pay her back. It's all right. You don't have to say anything."},
		"free": {"text": ["Listen to this. Ready? I went HOME last night. That's it. That's the whole story!", "I've bought a plant. It's in the window. I lock the door and I go and look at it.", "I burned the shirt. Coke let me use the boiler. We had toast."]},
		"bye": {"text": "All right. ...Was there anybody behind you? When you came in? No. All right."},
	},
	"tun_mags": {
		"start": {"text": "Eyes up, hands down. You touch it, you've bought it. You've worn it, I want it back.", "choices_from": "menu"},
		"again": {"text": ["That's not your shirt. I know it's not, because I know whose shirt it is.", "Duck. No, duck LOWER."], "choices_from": "menu"},
		"menu": {
			"text": "What've you lost?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Does anybody steal from you?", "next": "steal"},
				{"text": "Whose door is that?", "unless": "tun_nell_settled", "next": "door"},
				{"text": "What's with the long johns?", "next": "johns"},
				{"text": "I'll duck out.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I mind the Lines. Everybody hangs here, because the sun doesn't come in anybody's window, so why be proud? I know who's had a baby and who's had a falling out before they do.", "intro": true, "choices_from": "menu"},
		"steal": {"text": "Drove does. Along the south landing. He doesn't even wear them! He just likes having people round. ...That's sad, isn't it? I've never said it out loud before. That's really sad.", "choices_from": "menu"},
		"door": {"text": "Nell's, from the wash house. One room and a bed. She's not been through it in days, and I'll tell you what else, that's not her footprint on the bottom of it. That's a man's shoe. An expensive one.", "choices_from": "menu"},
		"johns": {"text": "They belonged to a fella called Big Dennis. He died. Nobody had the heart. So they just wave, every time the door goes. Say hello. Everybody does.", "choices_from": "menu"},
		"bye": {"text": "Mind Big Dennis."},
	},
	# --- Boiler 1-NE ---------------------------------------------------------------------
	"tun_coke": {
		"openings": [{"if": "tun_coke_told", "next": "after"}, {"if": "lift_power_heating", "unless": ["heating_mended", "met:tun_coke"], "next": "cold"}],
		"start": {"text": "There's nobody on shift! ...Sorry. Habit. If they come round and there's somebody in here, they've got to pay him.", "choices_from": "menu"},
		"cold": {"text": "She's out. She's OUT. Somebody's pulled the heating off her to run a lift, and there's old people on this landing with their coats on in bed. I've been talking to her. I don't think she can hear me.", "choices_from": "menu"},
		"again": {"text": ["Shh, shh. Put your hand there. Feel that? That's her thinking about it.", "You again! Shut the door. Not because of the heat. Because of the looks I get."], "choices_from": "menu"},
		"menu": {
			"text": "What do you need? Don't say hot water.",
			"choices": [
				{"text": "I know where your heat's going.", "if": "tun_tap_found", "unless": ["tun_tap_done", "tun_coke_told"], "next": "found"},
				{"text": "It's done. Look at your needle.", "if": "tun_tap_done", "unless": "tun_coke_told", "next": "done"},
				{"text": "Who are you, then?", "next": "who"},
				{"text": "What's wrong with the boiler?", "unless": "tun_coke_job", "next": "wrong"},
				{"text": "Which pipe do I follow?", "if": "tun_coke_job", "unless": "tun_tap_found", "next": "which"},
				{"text": "Why don't they just hire you?", "next": "hire"},
				{"text": "Keep her warm.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I was crew here. They cut the crew. I went home, and I sat down, and I thought, who's going to let her down gently at night? So I came back. That was years ago. Nobody's noticed. I get a bit scared, sometimes, that somebody will, and a bit more scared that they won't.", "intro": true, "choices_from": "menu"},
		"wrong": {
			"text": "Every night, just when folk want it, she drops. Like somebody's pulled a plug out. And it's Coke's fault, isn't it, it's always the man in the boiler room. I've had a pan of cold soup thrown at me. It had carrots in it! Who throws CARROTS?\n\nI've not touched her. I've been over every joint in this room on my hands and knees. It's going somewhere. I just can't leave her to go and look.",
			"choices": [
				{"text": "I'll go and look for you.", "next": "thanks", "set": "tun_coke_job"},
				{"text": "Sounds like a you problem.", "next": "rude"},
			],
		},
		"thanks": {"text": "You would? ...Right. Right! Out that far door, into the Bilge, and there's a pipe up on the wall in sacking. That's the warm one. It's meant to stop at the corner. Put your hand on it and keep walking until you find out who's enjoying themselves.", "choices_from": "menu"},
		"rude": {"text": "They all are, pal. They all are.", "choices_from": "menu"},
		"which": {"text": "The one in sacking, up on the wall in the Bilge. It's warm. Follow the warm.", "choices_from": "menu"},
		"hire": {"text": "If I'm on the books, I'm a cost. If I'm not, I'm a miracle. They like a miracle. You don't have to give a miracle a pension.", "choices_from": "menu"},
		"found": {
			"text": "The KINGS? They're sat in there, in the nude, in MY steam? I've been chipping ice off a baby's window, and they're having a SAUNA?\n\n...What do we do? I can't fight them. Look at me. I'm mostly cough.",
			"choices": [
				{"text": "I'll shut their tap off. Let them sweat about it.", "next": "go_shut"},
				{"text": "There's a junction in the Bilge. That scribe in 1-09 is never home to miss it.", "next": "go_scribe"},
				{"text": "Let's put it on paper. A stolen main wants a man on shift to watch it.", "option": ["nobody_on_shift", "books"], "next": "books"},
				{"text": "Leave it with me.", "next": "bye"},
			],
		},
		"go_shut": {"text": "There'll be a wheel on it, by the coil. Righty-tighty. And then, if I were you, leftie-leggy.", "choices_from": "menu"},
		"go_scribe": {"text": "Ha! Prakk? He sent me a bill once, for BREATHING near a gauge. The junction's halfway down the Bilge, behind the boards. Swing it over, and the Kings keep theirs, and he gets a cold bath, if he ever takes one.", "choices_from": "menu"},
		"books": {"text": "On... paper? With my name? They'd have to give me the coat. It's been on that hook the whole time. I iron it.\n\nThey'll send the Kings a bill, won't they. They'd bill their own mother. ...All right. ALL right. You write it. My hands are going.", "set": ["tun_tap_books", "tun_tap_done", "tun_coke_told"], "relation": {"dagbore_industries": 4, "kronos_kings": -3, "heights_dwellers": 3}, "give": {"imperial_kin": 10}},
		"done": {"text": "Look at her! LOOK at her go! That's right up in the black, that is! That's every tap on the landing!\n\n...Sorry. I've got something in my goggles. There's a lot of soot. Here. I want you to have this. No, go on. I've nobody else to give things to.", "set": "tun_coke_told", "give": {"pipe_wrench": 1, "imperial_kin": 12}, "relation": {"heights_dwellers": 5}},
		"after": {"text": ["Somebody brought me a PIE. They knocked first!", "Hear that? No? That's right. That's what she sounds like when she's happy.", "A lady kissed me on the head. She came away black. She didn't mind."]},
		"bye": {"text": "Always. Goodnight. Or whatever it is out there."},
	},
	# --- The shrine ------------------------------------------------------------------------
	"tun_ansel": {
		"openings": [{"if": "tun_wen_sold", "next": "sold"}, {"if": "tun_wen_home", "next": "home"}, {"if": "tun_wen_kept", "next": "kept"}],
		"start": {"text": "Come in, come in, bring your feet. Have you come about the knocking? Say you've come about the knocking.", "choices_from": "menu"},
		"again": {"text": ["Did you hear it? Just now? No. But did you FEEL like you might?", "Welcome back. He's quiet today. I think He's shy."], "choices_from": "menu"},
		"menu": {
			"text": "Ask me anything. I've been up all night, I'll tell you the truth.",
			"choices": [
				{"text": "What knocking?", "unless": "tun_knocked", "next": "knocking"},
				{"text": "I knocked. It knocked back.", "if": "tun_knocked", "unless": "tun_wen_met", "next": "answered"},
				{"text": "There's a man behind your wall, Brother.", "if": "tun_wen_met", "next": "man"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What is the Shard?", "next": "shard"},
				{"text": "Peace on you.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I sold insurance. Then one day I was at somebody's door, explaining what they weren't covered for, and I heard myself. So I came down here, and I lit a candle, and I've been saying sorry ever since. People started joining in.", "intro": true, "choices_from": "menu"},
		"shard": {"text": "It came down the Drip, one night, from the very top. Black glass, as long as your arm. It should have gone into a million pieces. It stood up. So either it's a bit of somebody's window, or it isn't. And I know which one I can get out of bed for.", "choices_from": "menu"},
		"knocking": {"text": "Three knocks! There, by the back pew, low down, always at night. I thought it was the pipes. So I knocked three times back. And it STOPPED. And then, ever so softly, it knocked again.\n\nI've been praying at that wall my whole life, friend. You've no idea what it does to a man when it says \"who's there?\"\n\nGo on. Try it. By the back pew.", "set": "tun_ansel_told", "choices_from": "menu"},
		"answered": {"text": "I KNOW. I know! I cried on a stranger! ...You've got a look on you. You want to take that panel off, don't you. Please. If it's Him, He'll keep. And if it isn't, could you... could you be careful how you tell me?", "choices_from": "menu"},
		"man": {
			"text": "...A man.\n\nI left bread there. I thought it was being ACCEPTED. I thought, He likes the crusts.\n\nIs he all right? Is he cold? Oh, that poor lad, and me singing at him all night. What does he need?",
			"choices": [
				{"text": "I'm going to try and walk him out.", "next": "man_walk"},
				{"text": "He could stay. People need it to knock.", "next": "man_keep"},
				{"text": "Not a word to anybody.", "next": "man_hush"},
			],
		},
		"man_walk": {"text": "There's a Dagbore man on the ways out. He stands at the Tile Street end through the day, and round at the north door of a night. I'd go whichever way he isn't. I'll sing something loud.", "choices_from": "menu"},
		"man_keep": {"text": "You mean, tell them it's Him? When I know it's a lad with a cough? ...Mrs Oduya hadn't spoken since her sister died. She's talking to that wall. She's LAUGHING at it. I don't know. I don't know what that makes me. Ask him. It's his wall.", "choices_from": "menu"},
		"man_hush": {"text": "I used to sell insurance. I can keep a straight face through anything.", "choices_from": "menu"},
		"home": {"text": ["It's stopped knocking. Some of them are ever so upset. I said, maybe He only needed to know somebody was in.", "I still leave the crusts out. You never know who's next."]},
		"kept": {"text": ["Standing room only last night! It said GOODNIGHT to them! ...He did, I mean. He's getting quite good at it.", "I take him his tea before I open up. We do the crossword through the wall. I've never lied so much or slept so well."]},
		"sold": {"text": "They came through my service. They walked down the aisle with their helmets on, and they took my miracle out by its arms. He said sorry to everybody, on the way past. For the disturbance.\n\nI know it was you. He'll forgive you. That's His job. I'm only the caretaker."},
		"bye": {"text": "And if you hear anything, on the way out, anything at all, knock."},
	},
	"tun_faithful": {
		"start": {"text": ["Shh. He's about to start. Or stop. I lose track.", "Is it your first time? You can have half my cushion.", "I asked it for a sign. Then I thought, what if it's a BAD sign? So now I just say hello."]},
	},
	"tun_wen": {
		"openings": [{"if": "tun_wen_kept", "next": "staying"}, {"if": "tun_wen_met", "next": "back"}],
		"start": {
			"text": "Don't. Don't, don't, please. Shut it. Is it just you? Shut it behind you.\n\n...You're not plated. You're just a person. Oh, thank God. I thought that was it. I knocked because... I don't know why I knocked. It'd been days. I just wanted something to knock back.",
			"set": "tun_wen_met",
			"choices_from": "menu",
		},
		"back": {"text": ["(Whispering.) It's you. Is he still out there?", "(Whispering.) I know your step now. You drag the one foot."], "choices_from": "menu"},
		"menu": {
			"text": "(Whispering.) What do we do?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "How did you get in here?", "next": "how"},
				{"text": "They think you're a god, through there.", "next": "god"},
				{"text": "Is there anybody we can take you to?", "next": "where", "unless": "tun_wen_where"},
				{"text": "Stay close. We're walking out of here.", "if": "tun_wen_where", "option": ["three_knocks", "home"], "next": "walk", "do": "tun_walk"},
				{"text": "What if you stayed? I'd see you were fed.", "if": "tun_wen_where", "option": ["three_knocks", "keep"], "next": "stay"},
				{"text": "Sit tight.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Wen. I was in the Deep Shaft, with Brannick's crew, the ones who put their lamps down. When they all went up the raise I went the wrong way in the dark, and I just kept going up, because up was up. Everybody else got home. I got a wall.", "intro": true, "choices_from": "menu"},
		"how": {"text": "That hole, there. It goes all the way down. I had my back on one side and my boots on the other, and I counted to keep from looking. When I put my hand out and it was FLOOR I kissed it. I've still got the splinter.", "choices_from": "menu"},
		"god": {"text": "I know. I can hear them. There's an old lady tells me about her sister. I knocked back once, just to be kind, and she cried for an hour. I didn't know it'd be like that. I didn't mean to be anybody.", "choices_from": "menu"},
		"where": {"text": "There's an old fella on the south landing. Harker Cole. I worked next to his eldest. Dav. I was next to him when it came down.\n\nHe wasn't on his own. I want somebody to tell his dad that. He'd hold of my sleeve and he was telling me about a lamp. How his old man leaves a lamp in the window, so they can find the door.\n\nI told him I'd go. It's the only thing I've been able to think about. It's right there. It's just along the landing. And I can't get out of this wall.", "set": "tun_wen_where", "choices_from": "menu"},
		"walk": {"text": "Now? Right now? All right. All right. You go first. If you stop, I'll stop. If he sees me I'll run, I can't help it, my legs just do it, but I'll run back HERE. So you'll know where to find me."},
		"stay": {
			"text": "Stay? In here? And... say goodnight to them?\n\n...It's warm. And nobody down there ever once told me I'd helped. That old lady says it every night.",
			"choices": [
				{"text": "I'll bring the tea. You do the knocking.", "next": "kept"},
				{"text": "No. You should have a door of your own.", "next": "menu"},
			],
		},
		"kept": {"text": "Then... would you put the panel back? And would you go and see Mr Cole, some time? Tell him about the sleeve. Tell him he wasn't on his own. I can do the rest from here.", "set": ["tun_wen_kept", "tun_cole_owed"], "do": "tun_panel_back"},
		"staying": {"text": ["(Whispering.) I did the long one last night. Goodnight, God bless, mind the step. They CLAPPED.", "(Whispering.) She told me her sister's name. So I said it back. I hope that was all right.", "(Whispering.) I'm all right. I'm warm. It's a funny sort of job."]},
		"bye": {"text": "(Whispering.) I'm good at that."},
	},
	"tun_wen_home": {
		"start": {"text": "I told him. About the sleeve, and the lamp. He didn't say anything for ever such a long time. Then he got up and made the spare bed.", "choices_from": "menu"},
		"again": {"text": ["He calls me Dav, some mornings. I answer. It's not a lie, it's more like holding something for somebody.", "There's a DOOR. I go in and out of it. I did it six times yesterday, he told me to sit down."], "choices_from": "menu"},
		"menu": {
			"text": "Sit down. It's allowed. I'm allowed to say that.",
			"choices": [
				{"text": "How is he?", "next": "how"},
				{"text": "Is anybody still looking for you?", "next": "looking"},
				{"text": "Look after each other.", "next": "bye"},
			],
		},
		"how": {"text": "He put the lamp out. Last night. He stood there with his hand on it, and he said, \"Well. That's everybody in.\"", "choices_from": "menu"},
		"looking": {"text": "Not for long. They've got me down as lost, and it's more paper to find me than to leave me. There's a drawer with my name on, over in the Hall. If you're passing, tell her she can switch it off.", "set": "tun_drawer", "choices_from": "menu"},
		"bye": {"text": "We do. We're terrible at it. It's brilliant."},
	},
	"tun_watcher": {
		"start": {"text": "Keep walking. Unless you've seen something. In which case, stop walking.", "choices_from": "menu"},
		"again": {"text": ["Still here. So are you.", "Well? Seen anything?"], "choices_from": "menu"},
		"menu": {
			"text": "I've not got all shift. I have, actually.",
			"choices": [
				{"text": "What are you looking for?", "next": "what"},
				{"text": "There's a man behind the wall in the shrine.", "if": "tun_wen_met", "unless": "tun_wen_kept", "option": ["three_knocks", "sell"], "next": "sell", "do": "tun_sell"},
				{"text": "How long are you on here?", "next": "shift"},
				{"text": "I'm walking.", "next": "bye"},
			],
		},
		"what": {"text": "Company property. About so high, answers to Harrow. He signed for a pair of boots, a lamp and a life, and he's brought back none of them. There's Kin in it for whoever points.", "choices_from": "menu"},
		"shift": {"text": "Days I'm on Tile Street. Nights I'm round by the north door, because of the draught. I asked for the other way about. I've got a chest.", "choices_from": "menu"},
		"sell": {"text": "In the... huh. All that singing. I thought they were just happy.\n\nHere. That's what he's worth. You'll feel funny about it for a day or two. Then you'll get something to eat.", "set": "tun_wen_sold", "give": {"imperial_kin": 45}, "relation": {"dagbore_industries": 6, "heights_dwellers": -6}},
		"bye": {"text": "That's it. One foot, then the other."},
	},
	# --- The den ------------------------------------------------------------------------------
	"tun_dregg": {
		"start": {"text": "Private gym. Members only. You bench?", "choices_from": "menu"},
		"again": {"text": ["You've not grown.", "You again. Feel that. No, go on, FEEL it."], "choices_from": "menu"},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "I'll throw you for it.", "next": "dice", "do": "tun_dice", "cost": {"imperial_kin": 5}},
				{"text": "Lovely and warm in here.", "unless": "tun_tap_done", "next": "warm"},
				{"text": "Cold in here, isn't it?", "if": "tun_tap_shut", "next": "cold"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll see myself out.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I spot for Brask. If it falls on him, it's me that's in trouble. It's the most important job there is. I've not slept since I got it.", "intro": true, "choices_from": "menu"},
		"dice": {"text": "Loser cries. Ready?", "choices_from": "menu"},
		"won": {"text": "No. NO! That was mine! That was... take it. Take it! I'm not crying, it's the steam!", "give": {"imperial_kin": 10}, "choices_from": "menu"},
		"lost": {"text": "YES! Oh, that's beautiful. Oh, look at your little face. Again! Do it again!", "choices_from": "menu"},
		"warm": {"text": "That's the sweat room, that is. Through there. You sit in the hot and all your weakness comes out of your skin. It's science. There's a pipe.", "choices_from": "menu"},
		"cold": {"text": "Some animal's turned our steam off! I had a towel on! I was RELAXED!", "choices_from": "menu"},
		"bye": {"text": "Shut the curtain. There's a draught on my delts."},
	},
	"tun_mott": {
		"start": {"text": "My heart goes like this. Look. Dugga dugga dugga. That's how you know it's working.", "choices_from": "menu"},
		"again": {"text": ["Dugga dugga dugga!", "I've not blinked today. Is that good? That's good."], "choices_from": "menu"},
		"menu": {
			"text": "You want something? I can hear COLOURS.",
			"choices": [
				{"text": "Should you be sitting down?", "next": "sit"},
				{"text": "What's Kronos actually like?", "next": "like"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Breathe, mate.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I was a clarinettist. I can't hold one now, they just go. Crunch. It's great. It's really great.", "intro": true, "choices_from": "menu"},
		"sit": {"text": "I AM sitting down. ...Am I? I've lost track of my legs. They're doing their own thing.", "choices_from": "menu"},
		"like": {"text": "You know when you were little, and somebody big picked you up, and nothing could get you? It's that. And then it stops. And you're just stood there. So you don't let it stop.", "choices_from": "menu"},
		"bye": {"text": "I am! I'm doing it loads!"},
	},
	"tun_tibbs": {
		"start": {"text": "Are you here about the position? No. Nobody's ever here about the position. I'm the position.", "choices_from": "menu"},
		"again": {"text": ["Oh good. Somebody who can form a sentence.", "Sit down. Don't touch the sofa. I don't want to have to explain the sofa."], "choices_from": "menu"},
		"menu": {
			"text": "How can Kronos help you grow?",
			"choices": [
				{"text": "Somebody told Dagbore where the market is.", "if": "tun_raided", "unless": ["tun_pride_known", "tun_market_done"], "next": "told"},
				{"text": "L. Pride, 1-25. He tells Dagbore everything.", "if": "tun_pride_known", "unless": "tun_market_done", "option": ["the_whistle", "kings"], "next": "deal"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Let's see what you've got.", "shop": "tun_tibbs"},
				{"text": "Why are you down here?", "next": "why"},
				{"text": "Chin up.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Regional. I had the whole of Two. I had a girl who brought the post.", "intro": true, "choices_from": "menu"},
		"why": {"text": "I said \"side effects\". In a meeting. I didn't even say it loudly! I said, \"should we have a page on side effects?\" and everyone stopped chewing. And now I live in a corridor with two men who eat with the same hand.", "choices_from": "menu"},
		"told": {"text": "Well, it wasn't us. We'd never! We were going to ask for a cut, and you can't have a cut of nothing, can you? We don't pay people to listen at walls. Dagbore does. By the name.\n\nIt'll be somebody you've seen and didn't notice. It'll be somebody with a very tidy mat. Ask the children. Nobody minds what they say in front of children.", "choices_from": "menu"},
		"deal": {"text": "Oh, that's GOOD. That's leverage. Right. He tells Dagbore the market's shut, or Mott explains things to him. Nobody raids it. And we take one in five, and put a man there, for... atmosphere.\n\nThis is going in my report. They'll have to read it. They might even have me BACK. Here. Finder's fee. I'm not crying, that's my allergies.", "set": ["tun_market_kings", "tun_market_done"], "give": {"imperial_kin": 30, "kronos": 1}, "relation": {"kronos_kings": 8, "heights_dwellers": -4}},
		"bye": {"text": "It's as up as it goes."},
	},
	"tun_king": {
		"start": {"text": ["That's right. Buy something. Everybody wins. Me first.", "You're the one who set this up, aren't you? Lovely little spot. Very grateful."]},
	},
	# --- The still -------------------------------------------------------------------------------
	"tun_ito": {
		"start": {"text": "Wait there. In the light. ...Show me your teeth. Hm. You've been drinking from the drains. Come in.", "choices_from": "menu"},
		"again": {"text": ["You've still got your teeth. Good. Come in.", "Drip's good today. Somebody upstairs must be having a bath."], "choices_from": "menu"},
		"menu": {
			"text": "Empties on the left. Questions on the right.",
			"choices": [
				{"text": "I'm thirsty.", "shop": "tun_ito"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Where does it all come from?", "next": "from"},
				{"text": "Ivy says you were engaged to a diver.", "if": "met:tun_ivy", "next": "diver"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Madam, please. I didn't marry anybody, and I'm not going to be called Miss by people with wet socks.", "intro": true, "choices_from": "menu"},
		"from": {"text": "It falls down the Drip. It runs along the Bilge. I catch it, and I frighten it with heat until it's honest. Everybody in this block has drunk everybody else. I find it quite romantic. Don't put that on your face, it's CLEAN.", "choices_from": "menu"},
		"diver": {"text": "That woman. ...He was. He went down in the flooded floors, at the bottom of the block, to see what was under. He had a brass hat. He said, \"Keep the kettle on.\"\n\nSo. That's the kettle.", "choices_from": "menu"},
		"bye": {"text": "Small sips."},
	},
	# --- Porters -----------------------------------------------------------------------------------
	"tun_garrow": {
		"start": {"text": "If you're not pushing, you're in the road.", "choices_from": "menu"},
		"again": {"text": ["Mind your toes. I mean it. I've had toes.", "You! Good. You're tall. Stand there and be a warning."], "choices_from": "menu"},
		"menu": {
			"text": "Quick, then. She rolls if I stop.",
			"choices": [
				{"text": "Did you move anything heavy lately? For the chute?", "if": "tun_bett_told", "unless": "tun_rug", "next": "rug"},
				{"text": "Tell me about that rug again.", "if": "tun_rug", "unless": "tun_nell_settled", "next": "rug_again"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What's wrong with Bolt?", "next": "bolt"},
				{"text": "Mind how you go.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. Garrow and Son. He left to be a dancer, and I painted him out. And then he came back with a bad hip, and I'd no white paint, so.", "intro": true, "choices_from": "menu"},
		"bolt": {"text": "He's fast, is what's wrong with him! There's no CRAFT in fast! I've been carrying things for longer than he's been alive, and I've never once said \"beep\".", "choices_from": "menu"},
		"rug": {
			"text": "Heavy? I had a RUG. Off the Lines, late on. Rolled up, tied with washing line, lovely knots. Nearly had my back out. I said, what's in it? She said, \"It's just a rug, Mr Garrow.\" Ever so quiet. Gave me all the Kin she had, and it was in little coins.\n\nFunny thing. I got home, and I thought, she's not got a rug. There's nobody down there got a rug.",
			"set": "tun_rug",
			"choices": [
				{"text": "Who was it?", "next": "rug_who"},
			],
		},
		"rug_who": {"text": "I don't... she's a nice girl. She did my son's shirts when his hip was bad, and never charged. I've got a bad knee and a worse memory, pal. There's only the one door on the Lines. You'll not hear it from me.", "choices_from": "menu"},
		"rug_again": {"text": "It was a rug. I've decided it was a rug. I sleep better.", "choices_from": "menu"},
		"bye": {"text": "I'll mind how I go when they mind where they stand! LEGS!"},
	},
	"tun_bolt": {
		"start": {"text": "Can't stop can't stop can't stop. What?", "choices_from": "menu"},
		"again": {"text": ["Beep beep! Oh, it's you. Beep.", "Time me. From now. ...Now!"], "choices_from": "menu"},
		"menu": {
			"text": "I'm technically still moving.",
			"choices": [
				{"text": "Did you take anything heavy to the chute?", "if": "tun_bett_told", "unless": "tun_rug", "next": "chute"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What's wrong with Garrow?", "next": "garrow"},
				{"text": "What do you carry?", "next": "carry"},
				{"text": "Go, go, go.", "next": "bye"},
			],
		},
		"who": {"text": "{name}! It's not my real name. My real name's Clive. If you tell anybody I'll run you over.", "intro": true, "choices_from": "menu"},
		"garrow": {"text": "He taught me everything. He carried me home in that cart once, when I'd a fever. Don't tell him I said. He thinks I think he's slow. He IS slow.", "choices_from": "menu"},
		"chute": {"text": "Not me. I don't do heavy, I do quick. Garrow does heavy. He was in a right state the other night about some rug.", "choices_from": "menu"},
		"carry": {"text": "Soup. Boots. A door, once. An old lady, twice. She's got my card. She wants the one with the flames.", "choices_from": "menu"},
		"bye": {"text": "I'm GONE!"},
	},
	# --- Children -----------------------------------------------------------------------------------
	"tun_tuck": {
		"start": {"text": "You're big. Are you a Dagbore? You've got to say if you are.", "choices_from": "menu"},
		"again": {"text": ["It's the big one! You're on our team. We need a wall.", "Look what I can do. ...Did you see? I'll do it again."], "choices_from": "menu"},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "I'm not a Dagbore.", "next": "not"},
				{"text": "Your mam says it's getting cold.", "if": "met:apartment_1-10", "next": "mam"},
				{"text": "What are you playing?", "next": "play"},
				{"text": "Did you see who used the chute?", "if": "tun_body_found", "unless": "tun_rug", "next": "chute"},
				{"text": "You're it.", "next": "bye"},
			],
		},
		"not": {"text": "That's what a Dagbore would say. Wren! WREN! Is this a Dagbore? ...She says no, your shoes are too sad. I'm Tuck.", "intro": true, "choices_from": "menu"},
		"mam": {"text": "It's NOT cold. She always says it's cold. ...Is she doing the dumplings? Did you smell dumplings?", "choices_from": "menu"},
		"play": {"text": "Lifts. I'm the lift. You get in and say a floor, and I say NO.", "choices_from": "menu"},
		"chute": {"text": "There's a man in it. He's not very good at hiding. Mr Garrow brought him in a rug. Is he a secret? We didn't tell anybody. We told Gerald.", "choices_from": "menu"},
		"bye": {"text": "I'm NOT! No tag-backs! NO TAG-BACKS!"},
	},
	"tun_wren": {
		"start": {"text": "Don't stand there. That's where I look.", "choices_from": "menu"},
		"again": {"text": ["I heard you from the Flues. You stomp.", "All clear. For now."], "choices_from": "menu"},
		"menu": {
			"text": "Be quick. I'm on.",
			"choices": [
				{"text": "What are you looking out for?", "next": "out"},
				{"text": "How do they know where the market is?", "if": "tun_raided", "unless": ["tun_pride_known", "tun_market_done"], "next": "informer"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Teach me the whistle.", "next": "whistle"},
				{"text": "Good work.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I do the whistle. There's people got away because of me. Real people, with their soup.", "intro": true, "choices_from": "menu"},
		"out": {"text": "Plate. You can hear it, it goes clink on the stairs. Then I do the whistle, and everybody's gone before you can say it. Dolly gives me a bowl. She says I'm staff.", "choices_from": "menu"},
		"informer": {
			"text": "I've thought about that. I think about it all the time. They never come when it's only us. They only come when he's been.\n\nThe humming man. He stands in the red bit, in the Alley, when the market's on. He says he's just passing. Nobody just passes for that long. And his coat clicks.\n\nI followed him. He lives up on the landing. It's the one with a very neat mat.",
			"set": "tun_pride_known",
			"choices_from": "menu",
		},
		"whistle": {"text": "You put your fingers like that. No. No, like THAT. ...That's just spit. Keep practising.", "choices_from": "menu"},
		"bye": {"text": "I know."},
	},
	"tun_moth": {
		"start": {"text": "This is Gerald.", "choices": [
			{"text": "Hello, Gerald.", "next": "hello"}, {"text": "Is he... all right?", "next": "asleep"}, {"text": "Very nice.", "next": "bye"}]},
		"hello": {"text": "He says hello. He says you can give us a biscuit.", "choices": [
			{"text": "Here. One for you, one for Gerald.", "cost": {"ration_bar": 1}, "next": "biscuit", "relation": {"heights_dwellers": 1}}, {"text": "I haven't got one.", "next": "none"}]},
		"biscuit": {"text": "...You're my best friend. You were a stranger and now you're my BEST friend. Gerald's too. I'm Moth.", "intro": true},
		"none": {"text": "That's all right. He had a button."},
		"asleep": {"text": "He's asleep. He's been asleep since yesterday. I'm keeping him warm for when he wakes up."},
		"again": {"text": ["You came BACK! Gerald! They came back!", "I lost another tooth. I've got more teeth out than in."]},
		"bye": {"text": "Yes."},
	},
	"tun_pip": {
		"start": {"text": "All right? Lost? Course you are. Lucky for you I sell maps.", "choices_from": "menu"},
		"again": {"text": ["Business is business. What do you want?", "Still not lost? Shame."], "choices_from": "menu"},
		"menu": {
			"text": "I'm a busy man.",
			"choices": [
				{"text": "Let's see this map.", "unless": "tun_map", "cost": {"imperial_kin": 6}, "next": "map", "set": "tun_map"},
				{"text": "What was your den behind the shrine?", "unless": "tun_wen_met", "next": "den"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Where do you all sleep?", "next": "sleep"},
				{"text": "Pleasure doing business.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I'm the oldest, so I'm in charge. I didn't want to be. Somebody had to know when dinner was.", "intro": true, "choices_from": "menu"},
		"map": {"text": "There. It's all to scale, apart from the sizes. Don't show a grown-up. ANOTHER grown-up.", "give": {"chalk_map": 1}, "choices_from": "menu"},
		"den": {"text": "There's a gap. Between the shrine and the next wall. The panel by the back pew comes off if you know how. We went in last week, and there was a MAN. He had Moth's blanket on. He put his finger on his lips, like that, and he was crying, so we left him the blanket.", "set": "tun_ansel_told", "choices_from": "menu"},
		"sleep": {"text": "Tuck's mam has us. She says she's only got the four. She counts us in every night, and she never gets it right, and she never says anything about it.", "choices_from": "menu"},
		"bye": {"text": "No refunds."},
	},
	# --- Hatches -------------------------------------------------------------------------------------
	"tun_dilys": {
		"start": {"text": "Bowl? You look like a bowl. Don't lean on that, that's my kitchen.", "choices_from": "menu"},
		"again": {"text": ["Back for more! Tell HIM that. Tell him they come back.", "There's my favourite. Don't tell the others. I say it to the others."], "choices_from": "menu"},
		"menu": {
			"text": "What'll it be?",
			"choices": [
				{"text": "What have you got on?", "shop": "tun_dilys"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What's going on next door?", "next": "next_door"},
				{"text": "Is Sal's better?", "next": "sal"},
				{"text": "Smells good.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. It started with my sister-in-law passing me a pan through a crack. Then somebody on this side said, \"What's that? Can I have some?\" And I thought, well, the crack's there.", "intro": true, "choices_from": "menu"},
		"next_door": {"text": "Odo and Fern. They had the best hatch on the street. Then he said something about her dumplings. That shutter's been down for a month. You can set your watch by them.", "choices_from": "menu"},
		"sal": {"text": "Sal cooks in a HAT. ...He came round when my mother died, and did my whole dinner service, and never said a word about it. So no, it isn't better. But I'd not have anybody else next to me.", "choices_from": "menu"},
		"bye": {"text": "It does, doesn't it? It's the onion. There's only one. I show it to the pot."},
	},
	"tun_sal": {
		"start": {"text": "You've been to Dilys first, haven't you. I can smell it on you.", "choices_from": "menu"},
		"again": {"text": ["There they are! Somebody with TASTE!", "Skewer. Don't ask. Just skewer."], "choices_from": "menu"},
		"menu": {
			"text": "Anything on a stick. That's my whole philosophy.",
			"choices": [
				{"text": "Go on, what's on the sticks?", "shop": "tun_sal"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Is that a helmet?", "next": "hat"},
				{"text": "Maybe later.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I was a welder. It's the same job. You want it brown, and you want it to stay stuck together.", "intro": true, "choices_from": "menu"},
		"hat": {"text": "It was my brother's. He didn't need it any more. He liked his dinner, my brother. He'd think it was funny. He WOULD.", "choices_from": "menu"},
		"bye": {"text": "You'll be back. You'll be over there, eating hers, and you'll be thinking about me."},
	},
	# --- The night market -------------------------------------------------------------------------------
	"tun_dolly": {
		"start": {"text": "You're not plated, you're not a King, and you look hungry. That'll do. What can I get you, quick?", "choices_from": "menu"},
		"again": {"text": ["Keep your head down, love. What'll it be?", "You came back. Good. I was starting to think it was the soup."], "choices_from": "menu"},
		"menu": {
			"text": "I've one eye on you and one on that arch.",
			"choices": [
				{"text": "What's hot?", "shop": "tun_dolly"},
				{"text": "That was close. Does it happen a lot?", "if": "tun_raided", "unless": ["tun_dolly_job", "tun_market_done"], "next": "raid"},
				{"text": "It's L. Pride, at 1-25. He's been telling them.", "if": "tun_pride_known", "unless": "tun_market_done", "option": ["the_whistle", "free"], "next": "named"},
				{"text": "It's L. Pride. But don't scare him off. Use him.", "if": "tun_pride_known", "unless": "tun_market_done", "option": ["the_whistle", "false"], "next": "false"},
				{"text": "How's business?", "if": "tun_market_done", "next": "business"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Why only at night?", "next": "night"},
				{"text": "I was never here.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I had a shop. A real one, downstairs, with a bell on the door. I had a letter about it. So now I've got a blanket. I've still got the bell.", "intro": true, "choices_from": "menu"},
		"night": {"text": "Because in the day it's Dagbore's stairs, and the Kings' landing, and somebody's permit. After curfew it's nobody's. For a few hours it's just us. You should see the kids. They think it's magic. I'm stood here in two coats, and they think it's MAGIC.", "choices_from": "menu"},
		"raid": {
			"text": "It never did! Not once a month! Now it's every night, and it's like they know where we've put our feet. And there's a lad from the den been round asking what we'd pay for it to stop.\n\nSomebody's talking. Somebody who's stood right here and eaten my soup.\n\nFind out who, will you? I'd do it. But I look at people now, and I think, is it YOU? And I've known them all my life. I hate it.",
			"set": "tun_dolly_job", "choices_from": "menu",
		},
		"named": {"text": "PRIDE? Mr Pride? I've let him off a bowl! I thought he was LONELY!\n\n...Right. No. Nobody's hitting anybody. He's going to find a note under his door with every single one of our names on it. That's all. Just so he knows we can write as well.\n\nHe'll be gone by morning. And we'll be here. Oh, come here. Come HERE. You smell awful. Thank you.", "set": ["tun_market_free", "tun_market_done", "tun_pride_out"], "give": {"noodle_bowl": 2}, "relation": {"heights_dwellers": 8}},
		"false": {"text": "...Use him. Oh, you're WICKED. So I tell him, all nice, over a bowl: \"We're moving, Mr Pride. Up by the lifts.\" And Dagbore sit by the lifts all night with their horns on. And we're down in the Sump, with our socks wet, laughing ourselves sick.\n\nIt's damp down there. But nobody, NOBODY goes to the Sump. Oh, I like you. Bring boots.", "set": ["tun_market_false", "tun_market_done"], "give": {"noodle_bowl": 1, "imperial_kin": 10}, "relation": {"heights_dwellers": 6, "dagbore_industries": -2}},
		"business": {"text": ["People are bringing their mothers. Their MOTHERS! It's nearly respectable.", "Good nights and bad nights. But nobody's run anywhere. My knees have noticed.", "I hung the bell up. Just on a bit of string. Listen."], "choices_from": "menu"},
		"bye": {"text": "Who said that?"},
	},
	"tun_harry": {
		"start": {"text": "Boots! Beautiful boots! What foot are you? ...Ah.", "choices": [
			{"text": "Show me the boots.", "shop": "tun_harry"}, {"text": "Why are they all lefts?", "next": "lefts"}, {"text": "Ivy says you've a brother.", "if": "met:tun_ivy", "next": "brother"}, {"text": "No thanks.", "next": "bye"}]},
		"lefts": {"text": "Because it was half the price! And I thought, who's going to check? ...Everybody. Everybody checks. I'm Harry. They call me Left Harry. I expect you can see why.", "intro": true},
		"brother": {"text": "Did she. ...He's got the rights. Same boots. If we just put the two blankets next to each other, we'd be rich. But he'd have to say sorry. Or I would. It's his turn. I'm nearly sure it's his turn."},
		"bye": {"text": "They stretch! They stretch over to the other side!"},
	},
	"tun_ruck": {
		"start": {"text": "Don't ask.", "choices": [
			{"text": "I wasn't going to. What've you got?", "shop": "tun_ruck"}, {"text": "Whose were these?", "next": "whose"}, {"text": "Right.", "next": "bye"}]},
		"whose": {"text": "I said don't ask. ...Fine. Lads who got let go. Dagbore takes the tools back when they're sacked. I take them back off Dagbore. If a fella wants his own hammer again, he gets it for nothing. I don't advertise that."},
		"bye": {"text": "Right."},
	},
	"tun_quill": {
		"start": {"text": "What hurts? Everything? I've something for everything. It's the same thing, but I've got a lot of it.", "choices": [
			{"text": "Let me see the tray.", "shop": "tun_quill"}, {"text": "Do you know what any of these are?", "next": "know"}, {"text": "I feel fine.", "next": "bye"}]},
		"know": {"text": "I know what they're FOR. They're for getting to tomorrow. ...I do throw the bad ones out. I want you to know that. I try them first. That's why I look like this."},
		"bye": {"text": "You don't look it. But good for you!"},
	},
	"tun_abel": {
		"start": {"text": "Take your time. Nobody else does.", "choices_from": "menu"},
		"again": {"text": ["Did it open anything? No. They never do. That's all right.", "Sit a while. I like a customer who sits."], "choices_from": "menu"},
		"menu": {
			"text": "See one that looks at you?",
			"choices": [
				{"text": "I'll take one. Any one.", "cost": {"imperial_kin": 3}, "next": "key", "do": "tun_abel_key"},
				{"text": "Do you have a key for L. Pride's door?", "if": "tun_pride_known", "next": "pride"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Why keys?", "next": "why"},
				{"text": "Goodnight.", "next": "bye"},
			],
		},
		"who": {"text": "{name}. I was the caretaker. The whole block. When the floors went dark they asked for the keys back, and I gave them the ring. I didn't say how many I'd in my pockets.", "intro": true, "choices_from": "menu"},
		"why": {"text": "A key's a promise, isn't it? Somebody said, \"You can come in. You, and not anybody else.\" You can't put that in the bin.", "choices_from": "menu"},
		"pride": {"text": "His is one of those with a light on. I don't hold with them. A lock ought to know you by the weight of your hand.", "choices_from": "menu"},
		"key": {"text": "That one? That's a cupboard. I think. A little cupboard, and somebody was very fond of what was in it. You have that.", "choices_from": "menu"},
		"bye": {"text": "Goodnight. I hope it opens something."},
	},
	"tun_pride": {
		"start": {"text": "Oh! You startled me. I'm only passing. Isn't it lively?", "choices_from": "menu"},
		"again": {"text": ["Hello again. Small world. Well, small corridor.", "Just passing!"], "choices_from": "menu"},
		"menu": {
			"text": "Was there something?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Your coat's clicking.", "next": "click"},
				{"text": "I know what you do, Mr Pride.", "if": "tun_pride_known", "unless": "tun_market_done", "next": "known"},
				{"text": "Nothing. Carry on.", "next": "bye"},
			],
		},
		"who": {"text": "Pride. L. Pride. Nobody ever asks what the L's for. You can ask, if you like. ...No. They never do.", "intro": true, "choices_from": "menu"},
		"click": {"text": "Is it? It does that. It's a... it's a watch. It's a very thorough watch.", "set": "tun_pride_known", "choices_from": "menu"},
		"known": {"text": "...Three Kin a name. It doesn't sound a lot. But they say thank you. On the slip. \"With thanks.\" I've kept them all.\n\nDo you know how long I've lived on this landing? Nobody's ever once knocked. I listen to all of them, every night. I know when they've had a bad day. I think I'm the only one who does.\n\nAre you going to tell them? I expect you should. I expect I'd write it down, if I were you.", "choices_from": "menu"},
		"bye": {"text": "Carrying on!"},
	},
}

## Laid over people elsewhere.
const EXTRA := {
	"residents_chair": {
		"menu": [
			{"text": "Nell Arkin killed Corvin Tesk. She's at the wash house.", "if": "tun_nell_confessed", "unless": "tun_nell_settled", "option": ["do_not_feed", "tell"], "next": "tun_tell"},
			{"text": "Did Nell get a hearing?", "if": "tun_nell_told", "next": "tun_hearing"},
		],
		"nodes": {
			"tun_tell": {"text": "Oh. Oh, dear. Mr Tesk was our collector, you know. We gave him those keys. I signed for them myself.\n\nThere's a form. I'll have to send it on, it isn't up to me. ...I do wish you'd come and asked me before you told me. I might have been out.", "set": ["tun_nell_told", "tun_nell_settled"], "give": {"imperial_kin": 20}, "relation": {"heights_dwellers": -5, "dagbore_industries": 4}, "choices_from": "menu"},
			"tun_hearing": {"text": "No, dear. They don't have hearings. They have a van. I've stopped giving out keys.", "choices_from": "menu"},
		},
	},
	"flat_oda": {
		"menu": [{"text": "Bett sent your sheets.", "if": "tun_bundle", "unless": "tun_bundle_done", "next": "tun_sheets"}],
		"nodes": {"tun_sheets": {"text": "Oh, bless her. Smell that. That's not blood, that's SOAP. You don't know what it does for somebody, a clean sheet. They come in here frightened to death, and they put their head down, and they think, well, somebody's done the washing. Tell her thank you. Tell her it was the big lad from the landing, and he's sitting up.", "set": "tun_bundle_done", "choices_from": "menu"}},
	},
	"flat_cole": {
		"openings": [{"if": "tun_wen_home", "next": "tun_in"}],
		"menu": [{"text": "Mr Cole. Dav wasn't on his own.", "if": "tun_cole_owed", "unless": "tun_cole_paid", "next": "tun_sleeve"}],
		"nodes": {
			"tun_in": {"text": ["Shh. The lad's asleep. He sleeps with his hand on the wall. Dav did that, when he was small.", "He had hold of his sleeve. Did they tell you? My Dav. Somebody was there. That's all I ever wanted to know.", "I've put the lamp out. Everybody's in."]},
			"tun_sleeve": {"text": "...Say that again?\n\nHe had hold of somebody's sleeve. And he was talking about the lamp.\n\nI've sat here every night. I thought it was daft. I thought, he's not coming, you daft old man, who's it for? And he was telling somebody about it. It was for THAT.\n\nThank you. You don't know. Thank you. I'll just sit here with it a while, if it's all the same.", "set": "tun_cole_paid", "relation": {"heights_dwellers": 4}},
		},
	},
	"flat_pellow": {
		"menu": [{"text": "I saw Tuck in the tunnels. He's fine.", "if": "met:tun_tuck", "next": "tun_kids"}],
		"nodes": {"tun_kids": {"text": "Filthy? Good. Filthy's fine. It's when they come home clean I worry, it means they've been sat somewhere. And there's a big one with a hat who isn't mine, and a tiny one with a rat. They're not mine either. I've bought them a toothbrush each.", "choices_from": "menu"}},
	},
	"name_keeper": {
		"menu": [{"text": "There's a drawer for Wen Harrow. He isn't dead.", "if": "tun_drawer", "unless": "tun_drawer_dark", "next": "tun_drawer"}],
		"nodes": {"tun_drawer": {"text": "Not... hold on. Hold on, let me sit down. Do you know how many of these I've lit? Do you know how many times I've got to do THIS?\n\nHarrow, Wendel. Here. Look at his little face. You want to do it? No, you do it. Just press it. Goodnight, Wendel. Go and get your tea.\n\n...Look at that. That's the nicest dark I've ever seen.", "set": "tun_drawer_dark", "relation": {"heights_dwellers": 3}, "choices_from": "menu"}},
	},
}

## What they say to each other: who (two people, or one of TunnelLife.VOICES),
## and the lines in turn. "if" and "unless" as in DialogueState.allows().
const CHATS: Array = [
	{"who": ["tun_bett", "tun_ivy"], "lines": [[1, "I'm only saying, I've seen his sheets."], [0, "Ivy."], [1, "I'm only SAYING."], [0, "You're saying it very loud, for only."]]},
	{"who": ["tun_bett", "tun_nell"], "unless": "tun_nell_settled", "lines": [[0, "That one's clean, love."], [1, "It isn't."], [0, "Nell. It's clean."], [1, "...I'll just do it once more."]]},
	{"who": ["tun_bett", "tun_nell"], "if": "tun_nell_kept", "lines": [[1, "La la LAAA, la..."], [0, "Is somebody standing on a cat?"], [1, "It's a love song!"], [0, "Poor love."]]},
	{"who": ["tun_ivy", "tun_nell"], "unless": "tun_nell_settled", "lines": [[0, "You can come to mine, you know. I've a chair."], [1, "I'm all right here, Ivy."], [0, "I know you are. It's just that I've got a chair."]]},
	{"who": ["tun_ivy", "tun_bett"], "lines": [[0, "What's this on his collar?"], [1, "Gravy."], [0, "It's LIPSTICK."], [1, "It's gravy, Ivy, if he asks. It's gravy."]]},
	{"who": ["tun_dregg", "tun_mott"], "lines": [[0, "Lowest drinks the bucket."], [1, "I'm not doing the bucket again."], [0, "Then don't be lowest!"], [1, "I think I can see through time, Dregg."]]},
	{"who": ["tun_dregg", "tun_mott"], "lines": [[1, "You moved it."], [0, "I never."], [1, "I SAW you move it!"], [0, "Say that again! Say it to my TRAPS!"], [1, "...They're looking really good."], [0, "...Thanks, man."]]},
	{"who": ["tun_dregg", "tun_mott"], "if": "tun_tap_shut", "lines": [[1, "I'm cold, Dregg."], [0, "You're not cold. You're a King."], [1, "I'm a cold King."]]},
	{"who": ["tun_tibbs", "tun_dregg"], "lines": [[0, "Did you fill in your form?"], [1, "I ate it."], [0, "You... which part?"], [1, "The signature."]]},
	{"who": ["tun_tibbs", "tun_mott"], "lines": [[0, "On a scale of one to five, how would you rate your wellbeing?"], [1, "Dugga dugga dugga!"], [0, "I'll put five."]]},
	{"who": ["tun_garrow", "tun_bolt"], "close": 7.0, "lines": [[0, "RIGHT OF WAY!"], [1, "Beep beep!"], [0, "Don't you beep at me! Loaded goes first!"], [1, "I AM loaded!"], [0, "With what?"], [1, "...Enthusiasm."], [0, "Get OUT of it!"]]},
	{"who": ["tun_garrow", "tun_bolt"], "close": 7.0, "lines": [[1, "You want a push, old man?"], [0, "I'd a cart when you were in nappies!"], [1, "You carried me in it!"], [0, "And I should have TIPPED!"]]},
	{"who": ["tun_ansel", "tun_faith_0"], "lines": [[1, "Did it knock, Brother?"], [0, "Not yet, Mrs Oduya."], [1, "I'll just sit."], [0, "You sit. I'll put a candle on for her."]]},
	{"who": ["tun_ansel", "tun_faith_1"], "close": 7.0, "lines": [[0, "And what do we say, when it's dark?"], [1, "Mind the step."], [0, "And what do we say to Him who sees through glass?"], [1, "...Mind the step?"], [0, "It'll do. It'll do!"]]},
	{"who": ["tun_faith_1", "tun_faith_2"], "close": 6.0, "lines": [[1, "Does it ever say anything back?"], [0, "No."], [1, "Then why do you come?"], [0, "Nobody else here does either. It's lovely."]]},
	{"who": ["tun_faith_3", "tun_faith_4"], "close": 7.0, "lines": [[0, "It said GOODNIGHT to me!"], [1, "It told me to mind the step!"], [0, "And DID you?"], [1, "I did! I nearly went!"]]},
	{"who": ["tun_dilys", "tun_sal"], "close": 8.0, "lines": [[1, "Yours is mostly water!"], [0, "It's SOUP, Sal!"], [1, "Mine's got a stick in it!"], [0, "So has your argument!"]]},
	{"who": ["tun_sal", "tun_dilys"], "close": 8.0, "lines": [[0, "Have you got any salt?"], [1, "You told that lad my dumplings were ballast."], [0, "...They're GOOD ballast."], [1, "Catch."]]},
	{"who": ["odo", "fern"], "lines": [[1, "I said they were FILLING!"], [0, "You said they could stop a door!"], [1, "A door's a BIG thing, Odo!"], [0, "My mother made those dumplings!"], [1, "I know! I've still got one!"]]},
	{"who": ["odo", "fern"], "lines": [[0, "Open the hatch, Fern."], [1, "Say it."], [0, "I'm not saying it with people listening."], [1, "Then it stays shut."], [0, "...They're very nice dumplings."], [1, "LOUDER."]]},
	{"who": ["tun_tuck", "tun_moth"], "close": 8.0, "lines": [[0, "You're the lift and I'm the lady."], [1, "I'm ALWAYS the lift."], [0, "Because you're good at it! Going UP!"], [1, "...Ding."]]},
	{"who": ["tun_wren", "tun_pip"], "close": 8.0, "lines": [[1, "Anything?"], [0, "Bolt. Garrow. That one, staring at us."], [1, "Are they plate?"], [0, "No. They're just like that."]]},
	{"who": ["tun_pip", "tun_tuck"], "close": 8.0, "lines": [[1, "Tell it again. About the top."], [0, "There's a roof. And on top of that there's no roof."], [1, "No roof AT ALL?"], [0, "It just keeps going."], [1, "I don't believe you. Say it again."]]},
	{"who": ["tun_harry", "tun_shop_1"], "lines": [[1, "These are both lefts."], [0, "They're both BOOTS."], [1, "I've a right foot."], [0, "Not with that attitude!"]]},
	{"who": ["tun_ruck", "tun_shop_2"], "lines": [[1, "This is my hammer."], [0, "Is it?"], [1, "It's got my teeth marks in it."], [0, "...Go on, then. Quick. Before anybody sees me being nice."]]},
	{"who": ["tun_dolly", "tun_shop_0"], "lines": [[1, "Is this the same as last night?"], [0, "It's the same PAN."], [1, "Ooh, go on then."], [0, "That's the spirit. Mind the bone."]]},
	{"who": ["tun_quill", "tun_shop_3"], "lines": [[1, "What does the red one do?"], [0, "What would you LIKE it to do?"], [1, "...I'd like to sleep."], [0, "Then that's what it does. Take half. I mean it, half."]]},
	{"who": ["tun_ito", "tun_bolt"], "close": 8.0, "lines": [[0, "You are dripping on my floor."], [1, "It's ALL dripping!"], [0, "That is professional dripping. Yours is amateur."]]},
	{"who": ["tun_folk_0", "tun_folk_1"], "lines": [[0, "You snore."], [1, "You TALK."], [0, "What do I say?"], [1, "\"Sorry,\" mostly."], [0, "...Right. Shift up, then."]]},
	{"who": ["tun_coke", "tun_garrow"], "close": 8.0, "lines": [[1, "Is she up?"], [0, "She's up! She's fine! Tell people she's fine!"], [1, "I've got a parcel of carrots here for you."], [0, "...Was there a note?"], [1, "It says \"sorry about your head\"."]]},
]

## The patrol, going through, and who they've just missed.
const PATROL: Array = [[0, "Nobody. Again."], [1, "That's warm, that soup."], [0, "What soup?"], [1, "...The puddle. The warm puddle."], [0, "Write it down."], [1, "I'm not writing down a puddle."]]
const SCATTER: Array = ["UP! Up up up!", "That's the whistle!", "Leave it, LEAVE it!", "Go go go!", "My soup!"]
const RETURN: Array = ["Have they gone?", "My heart. Feel my heart.", "Who's got my other left?", "Right. Where were we?"]


static func added_to(id: String, lines: Dictionary) -> Dictionary:
	if not EXTRA.has(id):
		return lines
	var extra: Dictionary = EXTRA[id]
	var result := lines.duplicate()
	result.merge(extra.get("nodes", {}), true)
	if extra.has("openings"):
		result["openings"] = (extra["openings"] as Array) + (lines.get("openings", []) as Array)
	var menu: Dictionary = (lines["menu"] as Dictionary).duplicate()
	menu["choices"] = (extra["menu"] as Array) + (menu["choices"] as Array)
	result["menu"] = menu
	return result

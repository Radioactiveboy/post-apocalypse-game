class_name ResidentsLines
extends RefCounted
## What Kiku Hanada, her one regular and the members upstairs say at the Residents' Association
## (Residents), in DialogueLibrary's format, which looks here for ids it
## doesn't have. The "do" actions are ResidentsErrands.dialogue_action()'s;
## the flags are listed in Residents, ResidentsPermits and ResidentsErrands.
##
## "heard_hanada_son" is that she's told you about hers.

const CONVERSATIONS := {
	"residents_chair": {
		"openings": [
			{"if": "residents_job_ready", "next": "job_done"},
			{"if": ["residents_torn", "residents_registered"], "next": "torn"},
		],
		"start": {
			"text": "Good morning, dear. Or whichever it is. Did you take a number? Never mind. There's a number for people who haven't.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Hello again, dear. Mind that pile, it's structural.", "There you are. Kettle's on. The kettle's always on.", "Oh good, it's you and not him. He's been here since the spring.", "Come in, come in. The forms don't bite. They used to staple."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Now then. What else?",
			"choices": [
				{"text": "Here's what you wanted.", "if": "residents_job_bring", "next": "paid", "do": "residents_bring"},
				{"text": "I'd like to go on the register.", "unless": "residents_registered", "next": "register"},
				{"text": "I need a permit.", "if": "residents_registered", "next": "permits"},
				{"text": "Is there any work going?", "unless": "residents_job", "next": "work"},
				{"text": "I can't finish that job.", "if": "residents_job", "unless": "residents_job_ready", "next": "drop"},
				{"text": "I've a complaint.", "next": "complain"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What does the Association do?", "next": "what"},
				{"text": "What about the Kings?", "next": "kings"},
				{"text": "One of the slips outside says Hanada.", "next": "son"},
				{"text": "Where are all the keys?", "next": "keys"},
				{"text": "What's upstairs?", "next": "upstairs"},
				{"text": "Thank you. I'll let you get on.", "next": "bye"},
			],
		},
		"who": {
			"text": "{name}. Chairwoman. Also treasurer, secretary, and whoever does the bins. I'm far too old for it. There was an election once. I didn't stand. Nobody else sat down quickly enough.",
			"intro": true,
			"choices_from": "menu",
		},
		"what": {
			"text": "We look after the residents. Repairs, permits, notices, keys, tea. We ask for repairs. We issue the permits. The notices are up till about breakfast. The tea we can actually do.",
			"choices_from": "menu",
		},
		"kings": {
			"text": "Lovely boys, some of them. I taught two to read. We write to them every month, very firmly. They write back. Look, it's on the form there, that crown. That's their whole letter. They've started stamping ours before we send them.",
			"set": "heard_hanada_kings",
			"choices_from": "menu",
		},
		"son": {
			"text": "Masao. He went up to Floor 6 to look at a fuse. That was a very long time ago, love. I change the slip when it goes yellow. People say, Kiku, you could take it down. And I say, there's a rule. You need his signature.",
			"set": "heard_hanada_son",
			"choices_from": "menu",
		},
		"keys": {
			"text": "All those hooks, and hardly a key left. The Kings came round to borrow one, and they borrowed the lot. That's when we shut window three. It's a nice window. I dust it.",
			"choices_from": "menu",
		},
		"upstairs": {
			"text": ["The hall. Through the arch, up the stairs, shoes off. The members meet at six every evening. It used to be standing room only. There's three of them now, and me. I stay on the counter and vote through the floor. I've a broom for it."],
			"set": "heard_residents_hall",
			"choices": [
				{"text": "Can anybody go up?", "next": "upstairs_open"},
				{"text": "What do they talk about?", "next": "upstairs_topics"},
				{"text": "I sat in on one.", "if": "residents_sat_in", "next": "upstairs_sat"},
				{"text": "Something else.", "next": "menu"},
			],
		},
		"upstairs_open": {
			"text": "Anybody who can manage the stairs. There's a back way in off the alley as well, for the bins. The Kings' boy stands out there and thinks he's guarding it. We've never liked to say.",
			"choices_from": "menu",
		},
		"upstairs_topics": {
			"text": "The same as always. It's written up on the board. Nothing's been settled since the rent strike, but it's been discussed very thoroughly, and that's more than you'll get from the Kings.",
			"choices_from": "menu",
		},
		"upstairs_sat": {
			"text": "I know, dear. I heard an extra pair of feet. You're in the minutes. That's the first new name in nine years, and Hisae had to go and find a pen.",
			"choices_from": "menu",
		},

		# The register.
		"register": {
			"text": "A resident! Oh, that's nice. Usually they come to be taken off. Let me find the book. No, that's the book of where the books are. Here. Floor 15, isn't it? Your family's still down. All of them.",
			"choices": [
				{"text": "Have you heard anything from Fifteen?", "next": "fifteen"},
				{"text": "Put me down next to them.", "next": "registered", "do": "residents_register"},
			],
		},
		"fifteen": {
			"text": "Nobody's come down to cross them out, dear. I don't cross anybody out until somebody comes. So as far as this office is concerned they're at home.",
			"choices": [{"text": "Put me down next to them.", "next": "registered", "do": "residents_register"}],
		},
		"registered": {
			"text": "There. Stamp, stamp, and one for luck. That's your permit book. Keep it dry. The odd jobs are on the board there, for residents only, so that's you now. New ones every morning.",
			"choices_from": "menu",
		},

		# Permits.
		"permits": {
			"text": "Permits! Yes. I've all the permits. What is it you'd like to be allowed to do?",
			"choices": [
				{"text": "Sell things on the ground floor.", "unless": "permit_trade", "next": "permit_trade", "cost": {"imperial_kin": 25}, "do": "residents_permit_trade"},
				{"text": "Be out after curfew.", "unless": "permit_curfew", "next": "permit_curfew", "cost": {"imperial_kin": 3}, "do": "residents_permit_curfew"},
				{"text": "Not pay the Kings' toll.", "unless": "permit_toll", "next": "permit_toll", "cost": {"imperial_kin": 2}, "do": "residents_permit_toll"},
				{"text": "What's a trader's permit good for?", "unless": "permit_trade", "next": "about_trade"},
				{"text": "Nothing, for now.", "next": "menu"},
			],
		},
		"about_trade": {
			"text": "The shops down here all signed for it, back when we were frightening. Show them the page and they'll pay you a fifth over. They grumble. But it's in the book, and Mr Grue is afraid of books.",
			"next": "permits",
		},
		"permit_trade": {
			"text": "Trader's permit. That one still works, you know. The shops will give you a better price for what you're selling. It's the only thing we ever got everybody to sign.",
			"next": "permits",
		},
		"permit_curfew": {
			"text": "One curfew pass. I should say that nobody recognises it. The wardens don't, the Kings don't, and I'm in bed. But you'll have it with you, and I think that helps.",
			"next": "permits",
		},
		"permit_toll": {
			"text": "Exemption from the stair toll, on the grounds that there shouldn't be one. You're the ninth. Do tell me what they say. I'm keeping a list, and I can't spell most of it.",
			"next": "permits",
		},

		# The odd jobs.
		"work": {
			"text": ["On the board, dear, just there on your right. Notices, meters, post, that sort of thing. It isn't much. But then we get another go tomorrow.", "Always. Have a look at the board. I pay when it's done, not when it's nearly done."],
			"choices_from": "menu",
		},
		"job_done": {
			"text": ["Is that done? All of it? Let me see. Well, I can't see, but I believe you.", "Back already! I'd only just written down that you'd gone."],
			"choices": [{"text": "All done.", "next": "paid", "do": "residents_pay"}],
		},
		"paid": {
			"text": ["There you are. Count it, I always do, and it's never the same twice.", "That's from the biscuit tin. Officially it's from the maintenance fund. The maintenance fund is the biscuit tin.", "Thank you, dear. That's one thing in this building that's been done."],
			"choices_from": "menu",
		},
		"helper": {
			"text": "That's five, you know. Nobody does five. Here's your pay, and from now on you're to sit down when you come in. There's tea on the mats, one pot a day. That isn't a permit. That's just tea.",
			"choices_from": "menu",
		},
		"not_brought": {
			"text": "That's not quite it, dear. Have another look at the slip. I did my best handwriting.",
			"choices_from": "menu",
		},
		"not_done": {
			"text": "Not quite all of it, I think. It'll keep.",
			"choices_from": "menu",
		},
		"drop": {
			"text": "Not to worry. Everybody's job here is a job somebody else couldn't finish. Shall I put it back?",
			"choices": [
				{"text": "Yes. Sorry.", "next": "dropped", "do": "residents_drop"},
				{"text": "No, I'll do it.", "next": "bye"},
			],
		},
		"dropped": {
			"text": "Don't be sorry, dear. Be back tomorrow.",
			"choices_from": "menu",
		},
		"torn": {
			"text": "They've had the notices down again. Every one of them, before six. I will say it's the only thing in this building that's done on time. Still! That's work for somebody.",
			"choices": [{"text": "I'll put some more up.", "next": "menu", "do": "residents_saw_torn"}, {"text": "I'm sorry.", "next": "menu", "do": "residents_saw_torn"}],
		},

		# The complaints book.
		"complain": {
			"text": "Window two, that's the one behind the paper. But I'll take it here. What is it that's wrong? Just the one thing, if you can choose.",
			"choices": [
				{"text": "The Kings are charging to use the stairs.", "next": "noted", "do": "residents_complain_toll"},
				{"text": "The water's brown.", "next": "noted", "do": "residents_complain_water"},
				{"text": "None of the lifts work.", "next": "noted", "do": "residents_complain_lift"},
				{"text": "There's something living in the walls.", "next": "noted", "do": "residents_complain_walls"},
				{"text": "Somebody's drumming on Floor 3.", "next": "noted", "do": "residents_complain_noise"},
				{"text": "Can I see what's happened to the others?", "next": "ledger", "do": "residents_ledger"},
				{"text": "It's nothing.", "next": "menu"},
			],
		},
		"noted": {
			"text": ["Noted. I've stamped it NOTED. You'd be surprised how far that goes. It goes to that shelf.", "Oh, I agree. I'll put it in the book. We'll have an answer by tomorrow. It won't be a good one.", "Yes. I've one of those from every year since I started. I could do you a graph."],
			"choices_from": "menu",
		},
		"ledger": {"text": "It's a big book. Lick your finger for the corners."},
		"bye": {"text": ["Go carefully, dear. That's not a rule, it's just advice.", "Shut the door. Oh, it doesn't. Never mind.", "Bye bye, dear. Next! No? Next!"]},
	},

	# The only other person in the queue.
	"residents_regular": {
		"start": {
			"text": "I'm next. Just so we're clear. I've got a number.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still next.", "She called somebody. It wasn't me. It's never me.", "Don't sit on the bench, I'm saving it. For after."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "I can't chat. I might miss it.",
			"choices": [
				{"text": "What number have you got?", "next": "number"},
				{"text": "What are you here for?", "next": "barrel"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Is she any good?", "next": "her"},
				{"text": "Good luck with it.", "next": "bye"},
			],
		},
		"number": {
			"text": "It says six. She's on four thousand and something! So it's got to go all the way round to the start, and THEN it's me. I've brought sandwiches.",
			"choices_from": "menu",
		},
		"barrel": {
			"text": "A fine. For having a burn barrel indoors. I said, it's not indoors, it's in my flat. She said the flat's indoors. I want to see where it says that.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. One-oh-seven. It's been a wall since the fire. Small fire. You've probably seen the notice about me.",
			"intro": true,
			"choices_from": "menu",
		},
		"her": {
			"text": "Mrs Hanada? She came up to see the fire. At her age! All those stairs, with a kettle. Put it out with the kettle. Then she fined me. That's what I call an office.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Six. Remember that. If anybody asks.", "Mind the ticket machine. It gets people's hopes up."]},
	},

	# The members, up in the hall of an evening (ResidentsMeeting).
	"residents_minutes": {
		"start": {
			"text": "One moment. \"...at which point a stranger came in.\" There. You're in. Sit anywhere that hasn't got a name on it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. I'll put \"ditto\".", "Go on, but slowly. I write everything down.", "Is this business, or any other business?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Was there something else? Say it clearly.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What's this meeting for?", "next": "what"},
				{"text": "Whose cushion is that?", "next": "cushion"},
				{"text": "Do you ever decide anything?", "next": "decide"},
				{"text": "I'll let you carry on.", "next": "bye"},
			],
		},
		"who": {
			"text": "{name}. I take the minutes. I've got every word anybody's ever said in this room, in boxes, under the gym. The gym's on top of it now. That's how I know it's safe.",
			"intro": true,
			"choices_from": "menu",
		},
		"what": {
			"text": "It's so that there is one. If we didn't meet, then nobody would have. It'd just be the Kings and some flats.",
			"choices_from": "menu",
		},
		"cushion": {
			"text": "The chair's. Kiku can't do the stairs and the counter. She knocks. Once for yes, twice for no, three times for tea.",
			"choices_from": "menu",
		},
		"decide": {
			"text": "In the year of the rent strike we decided everything in one evening. I still have the pen.",
			"choices_from": "menu",
		},
		"bye": {"text": ["\"...the stranger then withdrew.\"", "Noted."]},
	},
	"residents_biscuits": {
		"start": {
			"text": "Evening. If you're here for the biscuits, there's a queue, and it's me.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back for the biscuits. I respect that.", "You've not missed anything. You never do.", "Shuffle up. No, you're all right."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Go on. Quietly, she's writing.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Do you live here?", "next": "live"},
				{"text": "What was the rent strike?", "next": "strike"},
				{"text": "What do you make of the young one?", "next": "tamsin"},
				{"text": "Enjoy the biscuits.", "next": "bye"},
			],
		},
		"who": {
			"text": "{name}. I'm the membership. Hisae writes it down, Tamsin shouts, Kiku knocks. Somebody's got to be who it's all for.",
			"intro": true,
			"choices_from": "menu",
		},
		"live": {
			"text": "Two-Fourteen, right under the running machines. I used to have a ceiling light. Now I've got a sort of pendulum.",
			"choices_from": "menu",
		},
		"strike": {
			"text": "Hundreds of us sat on the stairs and didn't pay. Three days. I did the sandwiches. And they gave in! Nobody tells you what to do after they give in.",
			"set": "heard_rent_strike",
			"choices_from": "menu",
		},
		"tamsin": {
			"text": "She says the things we said. Same words, near enough. It's lovely to hear. It frightens the life out of me.",
			"choices_from": "menu",
		},
		"bye": {"text": ["I always do. It's the only thing on the agenda that turns up.", "Mind the fourth step."]},
	},
	"residents_tamsin": {
		"start": {
			"text": "Somebody under sixty. Is this real? Sit down before you change your mind.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You came back! Nobody ever comes back!", "Any other business? Please have some other business.", "Go on. I've been waiting for item nine since Tuesday."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What do you want to know? I'll tell you, and then she'll minute it.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Why do you come?", "next": "why"},
				{"text": "You want to take on the Kings?", "next": "kings"},
				{"text": "What would it take?", "if": "heard_tamsin_kings", "next": "take"},
				{"text": "I'll see you around.", "next": "bye"},
			],
		},
		"who": {
			"text": "{name}. I'm any other business. It's an actual post. They made it so I'd stop interrupting the other items.",
			"intro": true,
			"choices_from": "menu",
		},
		"why": {
			"text": "Because it's the only room in this block with a door that the Kings haven't got a key to. They took all the keys. This one never had a lock.",
			"choices_from": "menu",
		},
		"kings": {
			"text": "I want to count them. That's all I've said. How many, which stairs, when they sleep. It's gone down as \"Miss Ferrel asked after the Kings' health\".",
			"set": "heard_tamsin_kings",
			"choices_from": "menu",
		},
		"take": {
			"text": "More than four people and a tin. But this room holds sixty, and it's been sixty before. Keep your evenings free. I mean that. I just don't know when yet.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Six o'clock. Every night. Bring anybody.", "Tell people. Tell anybody who's angry."]},
	},
}

const BARKS := {
	"residents_chair": ["Next! Is there a next?", "Has anybody seen the stamp with the smile on it?", "Take a number, dear.", "Forms are free! It's the pens we're short of."],
	"residents_minutes": ["Speak up. For the minutes."],
	"residents_biscuits": ["Is that the last one?"],
	"residents_tamsin": ["Any other business!"],
	"residents_regular": ["Six. Any minute now.", "I was here first.", "Is that clock right?"],
}

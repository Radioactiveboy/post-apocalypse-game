class_name LiftQuestLines
extends RefCounted
## What everybody says about the lift, who paid for it, and who was behind the
## night Floor 4 stopped: the "Hold the doors" quests (LiftQuest). Most of it's
## said by people who've plenty else to say, so it's laid over what they have
## already (added_to(), from DialogueLibrary.get_conversation):
##
##   "openings": come before theirs
##   "menu":     choices put at the top of their "menu" ("into": another node's)
##   "nodes":    new ones
##
## CONVERSATIONS are whole ones. Flags are LiftQuest's.

const PROOF_TEXT := "I know who did for Floor 4. I've got it in writing."

const EXTRA := {
	# Ines Vold, on the dials.
	"four_dials": {
		"openings": [
			{"if": "proof_given", "unless": "ines_told_who", "next": "lq_who_it_was"},
			{"if": "lift_running", "unless": "ines_told_running", "next": "lq_running"},
			{"if": "lift_running", "next": "lq_after"},
			{"if": ["four_done", "motor_key_tried"], "next": "lq_lock"},
			{"if": ["four_done", "motor_asked"], "next": "lq_waiting"},
			{"if": "four_done", "next": "lq_list"},
		],
		"nodes": {
			"lq_list": {
				"text": "I said a day. It took me till the kettle boiled. There's one thing on the list. Lift one. The car's good, the ropes are good, the brake's good, I've had my ear against all of it. It's the motor room I can't get in. Behind the shafts, off the run. It's locked, and the key's not on its hook.",
				"choices": [
					{"text": "Who'd have the key?", "next": "lq_key"},
					{"text": "Kick it in?", "next": "lq_kick"},
				],
			},
			"lq_kick": {"text": "It's a lift motor room. It's built to keep a nine-ton rope IN.", "choices": [{"text": "Then who'd have the key?", "next": "lq_key"}]},
			"lq_key": {
				"text": "Jakob. He'd never say so. He had those shafts plated before he'd had his boots off. He doesn't think about what could go up them. He thinks about what could come down. Talk to him. Or don't talk to him, and have quick hands. I'll not ask.",
				"set": "motor_asked", "quest": ["motor_room", "key"],
				"choices": [{"text": "I'll get it.", "next": "lq_key_bye"}],
			},
			"lq_key_bye": {"text": "It's got a green tag. It says MOTOR RM. I wrote that. I was nineteen."},
			"lq_waiting": {"text": ["Green tag. MOTOR RM. Jakob'll have it on him, or near him.", "I keep looking at the lift. It keeps not being my fault.", "Any luck? No, don't tell me. I'll hear it. I'll hear her start."], "choices": [{"text": "Who turned the fan off?", "next": "signed_again"}, {"text": "I'm on it.", "next": "bye"}]},
			"lq_lock": {
				"text": ["Changed the LOCK? Nobody up here's got the money for a Digi-Lock. Nobody up here's got the money for a screw. ...Ma Spanner could get you through it. She built the night-bell out of a mincer. She's down on three, next door to himself.", "White, you said? With the badge ground off. Somebody didn't want thanking."],
				"choices": [{"text": "Who turned the fan off?", "next": "signed_again"}, {"text": "I'll see to it.", "next": "bye"}],
			},
			"lq_running": {
				"text": "Did you hear that? Third pulley. That's her. That's HER. I've been sat here with my hand over my mouth like a... She's running. You did that. What did you put her on?",
				"set": "ines_told_running", "relation": {"jakobs_boyz": 4},
				"choices": [
					{"text": "The heating.", "if": "lift_power_heating", "next": "lq_ran_heating"},
					{"text": "The Kings' lab.", "if": "lift_power_kings_lab", "next": "lq_ran_lab"},
					{"text": "Floor 6.", "if": "lift_power_floor_six", "next": "lq_ran_six"},
					{"text": "You don't want to know.", "next": "lq_ran_no"},
				],
			},
			"lq_ran_heating": {"text": "Oh. ...No. No, I'd seen it on the board. I'd seen it was that or... There's people on fifteen in their eighties. I know their radiators. All right. It's done. There's a way to put it back, but I'd need a feed from higher up than I can get. When you can, you'll come and tell me. You will."},
			"lq_ran_lab": {"text": "The Kings'? They'll be up those stairs like... no. No, they won't, will they. Not without it. I don't know what happens to a man that size when it stops. I don't know who comes to stand where he was stood."},
			"lq_ran_six": {"text": "Six. There's families on six. They'll think it's a fuse. They'll send somebody to look at a fuse. ...Nobody'd ever know it was us. I'd just like it written down somewhere that I said that, and didn't like how it sounded."},
			"lq_ran_no": {"text": "I've a dial for everything that's gone dark in this block. I'll know by teatime. I'd sooner you'd said."},
			"lq_after": {
				"text": ["Lift one, nominal. I've written it in the book. I've gone over it twice in pen.", "She's due a greasing. She's due a WALTZ.", "You can feel her go by, through the chair. Lovely."],
				"choices": [
					{"text": "Could the heating be put back?", "if": "lift_power_heating", "unless": "heating_mended", "next": "lq_mend"},
					{"text": "Who turned the fan off?", "next": "signed_again"},
					{"text": "I'll look in again.", "next": "bye"},
				],
			},
			"lq_mend": {"text": "Not from here. There's a main comes down from the upper plant, past fifteen. If somebody opened that, I could give the whole block its feet back and keep her running. But somebody'd have to get up there. Till then it's blankets."},
			"lq_who_it_was": {
				"text": "Ashgrove. Jay, full stop, Ashgrove. So that's whose full stop it was. I've been hating a piece of punctuation. ...He had my manual. They BOUGHT my manual. Forty-one of us, and he'd read the bit about isolating the fan FIRST, so as not to strain the belt.",
				"set": "ines_told_who",
				"choices": [{"text": "I'm sorry, Ines.", "next": "lq_sorry"}],
			},
			"lq_sorry": {"text": "Don't be. I've turned the counter off. Forty-one of forty-one. I clocked them off myself, one at a time. It took all morning."},
		},
	},
	# Jakob, who has the key.
	"three_jakob": {
		"openings": [{"if": "three_war_over", "next": "lq_peace"}],
		"menu": [
			{"text": PROOF_TEXT, "if": "pell_told", "unless": ["three_war_over", "proof_drax"], "next": "lq_proof"},
			{"text": "I need the lift motor room key.", "if": "motor_asked", "unless": "motor_key", "next": "lq_key"},
		],
		"nodes": {
			"lq_key": {
				"text": "What key? ...No. I'll not insult you. I've got it. It's staying where it is. I know what comes down a lift shaft. I've scraped it off the buffers. You start that motor, and you've opened a door with no lock on it, all the way up.",
				"choices": [
					{"text": "It's clear up there. I was with them at the end.", "if": "four_told_nan", "next": "lq_clear"},
					{"text": "Your people are stuck on a dead deck. So's everybody.", "next": "lq_stuck"},
					{"text": "Forget it.", "next": "menu"},
				],
			},
			"lq_stuck": {
				"text": "Everybody's been stuck for years. They only noticed when it was the lift. ...Next item.",
				"choices": [
					{"text": "It's clear up there. I was with them at the end.", "if": "four_told_nan", "next": "lq_clear"},
					{"text": "Next item, then.", "next": "menu"},
				],
			},
			"lq_clear": {
				"text": "With them. ...Did they know you were there? No. Don't. I gave the order, you understand? Minute it. \"J. said shut it.\" I've heard that knock every night through an inch of plate. ...Here. Green tag. If I'd opened that door when it was still knocking, I'd not have needed to hide it.",
				"set": "motor_key", "give": {"motor_key": 1}, "relation": {"jakobs_boyz": 3},
				"choices": [{"text": "I'll bring it back.", "next": "lq_key_bye"}],
			},
			"lq_key_bye": {"text": "Don't bring it back. Bring the lift back."},
			"lq_proof": {
				"text": "Read it to me. I don't want it handed to me, I want it read. ...\"Lot one. Plant deck. Forty-one head.\" Head. ...\"Result, excellent.\" Who's that? That's not a Kings' word. They can't SPELL excellent.",
				"choices": [
					{"text": "Drax Industries. They were selling it. To whoever paid most.", "next": "lq_proof_2", "option": ["who_signed", "jakob"]},
					{"text": "Not yet. I need to think.", "next": "menu"},
				],
			},
			"lq_proof_2": {
				"text": "So it was never a fault. And it was never them, downstairs. I've had forty men shooting at a floor full of weightlifters for a month, because I'd got to shoot at SOMETHING. ...Turn the boiler down. No, all the way down. I want to hear this. LADS. Stand down. It wasn't them. Stand DOWN.",
				"set": ["three_war_over", "proof_given", "proof_jakob"], "relation": {"jakobs_boyz": 14, "kronos_kings": 6, "drax": -30},
				"choices": [{"text": "What'll you do now?", "next": "lq_now"}],
			},
			"lq_now": {"text": "Mend this floor. I made most of the holes. And then I'm going to sit down with that piece of paper, and a pencil, and work out what it weighs. And then I'll want to know where they live."},
			"lq_peace": {
				"text": ["You can hear the kettle. A month, I've not been able to hear the kettle.", "The crown from across the way came over. Tannis. Brought a chair. Theirs, it was their chair, they brought it BACK.", "Drax. I've had it written on the boiler. So I don't lose my temper at the wrong thing."],
				"choices": [
					{"text": "I need the lift motor room key.", "if": "motor_asked", "unless": "motor_key", "next": "lq_clear"},
					{"text": "What'll you do now?", "next": "lq_now"},
					{"text": "I'll see myself out.", "next": "lq_out"},
				],
			},
			"lq_out": {"text": "Mind the hole. We've a man coming about it. It's me."},
		},
	},
	# Nan Tallow, who has the other key, and hears it if Jakob can't.
	"four_tallow": {
		"openings": [{"if": ["pell_told", "jakob_dead"], "unless": ["three_war_over", "proof_drax"], "next": "lq_proof"}, {"if": ["motor_asked", "jakob_dead"], "unless": "motor_key", "next": "lq_key"}],
		"nodes": {
			"lq_key": {
				"text": "You'll be after this. Green tag. He gave it me to mind, before he went down. He said, if it's me that comes for it, Nan, don't give it me. Well. He'll not be coming for it now. Will he, love.",
				"set": "motor_key", "give": {"motor_key": 1},
				"choices": [{"text": "Thank you, Nan.", "next": "lq_key_bye"}],
			},
			"lq_key_bye": {"text": "Mind your fingers in it. Em lost a nail in that door."},
			"lq_proof": {
				"text": "You've a face on you like a telegram. Sit. Not that... no. Sit there. Sit in Em's. Go on. Read it me.",
				"choices": [{"text": "It was a company. Drax. They were showing it to buyers.", "next": "lq_proof_2", "option": ["who_signed", "nan"]}, {"text": "Not yet. I need to think.", "next": "lq_proof_wait"}],
			},
			"lq_proof_wait": {"text": "Then think, love. It's waited this long. I'll be sat here."},
			"lq_proof_2": {
				"text": "Showing it. Like a man with a horse. ...And our lads have been down there a month, shooting at the Kings for it. I'll go down myself. They'll stop for me. I've wiped most of their noses. You give me your arm to the top of the stair, and I'll do the rest by shouting.",
				"set": ["three_war_over", "proof_given", "proof_jakob"], "relation": {"jakobs_boyz": 14, "kronos_kings": 6, "drax": -30},
			},
		},
	},
	# Ma Spanner, who makes the deck.
	"three_spanner": {
		"menu": [
			{"text": "I need something to open a Digi-Lock.", "if": "motor_key_tried", "unless": ["digi_deck_made", "digi_deck_asked"], "next": "lq_deck"},
			{"text": "One board, two coils.", "if": "digi_deck_asked", "unless": "digi_deck_made", "cost": {"circuit_board": 1, "copper_coil": 2}, "next": "lq_made"},
			{"text": "Where do I find a board and coils?", "if": "digi_deck_asked", "unless": "digi_deck_made", "next": "lq_where"},
			{"text": "About that deck you made me.", "if": "digi_deck_made", "next": "lq_about"},
		],
		"nodes": {
			"lq_deck": {
				"text": "A Digi-Lock! On OUR motor room? The cheek. Show me with your hands how big. White? Badge ground off? ...Somebody with a clean van. Right. They're ever so proud, them locks. They've only the one idea. You get me a circuit board and two copper coils, and I'll make you something that asks it the same question nine thousand times, till it cries.",
				"set": "digi_deck_asked", "quest": ["motor_room", "deck"],
				"choices": [
					{"text": "One board, two coils. I've got them here.", "cost": {"circuit_board": 1, "copper_coil": 2}, "next": "lq_made"},
					{"text": "Where would I find those?", "next": "lq_where"},
					{"text": "I'll be back.", "next": "bye"},
				],
			},
			"lq_where": {"text": "Jiro Arata on the ground floor sells both, and overcharges, bless him. Or go through the flats on this floor and look in anything with a plug. People leave their whole lives in a toaster.", "choices_from": "menu"},
			"lq_made": {
				"text": "Give it here. Hold that. Not with THAT hand. ...Coil, coil, board, and that's the lid off my bread bin, so you owe me a loaf. Clip this on the lock, and do as it tells you. It'll do any of them. It's yours. Keep it. I've scratched my name in the back so you'll come and see me.",
				"set": "digi_deck_made", "give": {"digi_deck": 1}, "relation": {"jakobs_boyz": 2},
				"choices_from": "menu",
			},
			"lq_about": {"text": "Is it getting warm? It should get warm. If it gets LOUD, throw it. It'll do any Digi-Lock you hold it against, love, not just ours. I didn't say that. I'm a gunsmith. I've standards.", "choices_from": "menu"},
		},
	},
	# Tannis, for the Kings.
	"three_tannis": {
		"openings": [{"if": "three_war_over", "next": "lq_peace"}],
		"menu": [{"text": PROOF_TEXT, "if": "pell_told", "unless": ["three_war_over", "proof_drax"], "next": "lq_proof"}],
		"nodes": {
			"lq_proof": {
				"text": "Writing. Go on. Slow. ...So they came down here because they were RUNNING. They weren't taking three. They were getting out of four. And he shot the deputy, and I came up with nine, and... who's Drax?",
				"choices": [{"text": "They make gas. It was a sales pitch.", "next": "lq_proof_2", "option": ["who_signed", "tannis"]}, {"text": "Not yet. I need to think.", "next": "menu"}],
			},
			"lq_proof_2": {
				"text": "I've buried eleven lads over a sales pitch. ...Give me that flag. No, it's a pillowcase. Give me the pillowcase. I'm going to walk out there, and if he shoots me he shoots me. HOLD IT. Hold your fire! Anybody lets one off, I'll fold him up and post him home!",
				"set": ["three_war_over", "proof_given", "proof_kings"], "relation": {"kronos_kings": 14, "jakobs_boyz": 6, "drax": -30},
				"choices": [{"text": "And the King?", "next": "lq_king"}],
			},
			"lq_king": {"text": "I'll tell him. I'll tell him every morning till it stays in. He'll want to know who to hit. First time in a month I'll have an answer."},
			"lq_peace": {
				"text": ["Listen. ...Nothing. I've had to sit down.", "I took him his chair back. He said, \"Noted.\" I think that was him crying.", "I'm writing to their mothers. All of them. I've asked Vale how you spell things."],
				"choices": [{"text": "And the King?", "next": "lq_king"}, {"text": "Mind how you go.", "next": "lq_out"}],
			},
			"lq_out": {"text": "Walk down the middle. Go on. Right down the middle. I want to see somebody do it."},
		},
	},
	# The King himself, if you'd rather tell the top of the tree.
	"kings_king": {
		"menu": [{"text": PROOF_TEXT, "if": "pell_told", "unless": ["three_war_over", "proof_drax"], "next": "lq_proof"}],
		"nodes": {
			"lq_proof": {
				"text": "I like writing. Is there a picture? ...That's four. That's the big door on four. I remember four, it was WARM. Somebody did that on purpose? To warm people? And my Tannis has been fighting the warm people?",
				"choices": [{"text": "For a month. They're as lost as you are.", "next": "lq_proof_2", "option": ["who_signed", "king"]}, {"text": "Not yet. I need to think.", "next": "menu"}],
			},
			"lq_proof_2": {
				"text": "Then stop. I'm the King. I say stop. Somebody run up and say I said stop. ...And then say who did it, and then say it again when I've had my pin, because I want to keep that one. I want to keep hold of that one.",
				"set": ["three_war_over", "proof_given", "proof_kings"], "relation": {"kronos_kings": 14, "jakobs_boyz": 6, "drax": -30},
			},
		},
	},
	# Doc Pell, who knows what was in the bottles.
	"kings_two_pell": {
		"openings": [{"if": "lift_power_kings_lab", "unless": "pell_dark_said", "next": "lq_dark"}],
		"menu": [
			{"text": "What was in these?", "if": "tech_found", "unless": "pell_told", "next": "lq_gas"},
			{"text": "How's the lab?", "if": "lift_power_kings_lab", "next": "lq_dark_2"},
		],
		"nodes": {
			"lq_gas": {
				"text": "Where did you get that bottle? Put it on the... no. Put it outside. Put it outside and come back and wash. ...Bring me the papers. Mm. Mm. This isn't a formula. It's a brochure. Somebody's measured how long it takes a person to stop being one, and then they've gone and put it in a nice typeface.",
				"choices": [
					{"text": "You know the badge?", "next": "lq_badge"},
				],
			},
			"lq_badge": {
				"text": "Drax Industries. They're new. New money, new building, and not one old customer, because nobody who's bought from them has... They sell guns to House Takahashi, that's the polite end. They wrote to me, the year I was retired. Very good terms. \"Ample live material.\" I thought it was a misprint. They meant people like the ones who live here. Livestock. I kept the letter in case I ever needed cheering up about the Kings.",
				"set": ["pell_told", "drax_known"], "quest": ["who_signed", "rep"],
				"choices": [
					{"text": "There's a list of buyers.", "next": "lq_list"},
					{"text": "Would it have hurt them?", "next": "lq_hurt"},
				],
			},
			"lq_list": {
				"text": "House Takahashi at the top. Of course. And under that, look, \"Second demonstration, hab floor\", and the number torn off. So it wasn't a test, was it. It was a first night. ...Somebody'll come for this. They'll be charming. Do decide who you want to have it before they do.",
				"choices_from": "menu",
			},
			"lq_hurt": {"text": "Yes. ...You asked. It's printed here. They timed it.", "choices": [{"text": "There's a list of buyers.", "next": "lq_list"}]},
			"lq_dark": {
				"text": "Mind the bench. I can't see you, either. Eleven hours, the whole lab circuit, out like a match. I had a boil on at eighty-one degrees. Do you know what it's at now? Nor do I. I can't read the THERMOMETER.",
				"set": "pell_dark_said",
				"choices": [{"text": "What happens to the Kings?", "next": "lq_dark_2"}, {"text": "I'm sure it'll come back.", "next": "lq_dark_bye"}],
			},
			"lq_dark_2": {
				"text": "There's a week in the cupboard. Less, the way he goes through it. After that they'll shake, and then they'll sleep, and then they'll be four dozen tired men in vests, with a great many enemies. I've wanted it stopped for years. I'd have liked to do it slowly. And I'd have liked to know who's next in the queue for the stairs, because there's always somebody next.",
				"choices_from": "menu",
			},
			"lq_dark_bye": {"text": "Are you? I've lived in this block for nineteen years. Nothing comes back. It gets replaced."},
		},
	},
	"kings_two_pins": {"openings": [{"if": "lift_power_kings_lab", "next": "lq_dry"}], "nodes": {"lq_dry": {"text": ["No pins. No PINS. Doc's in the dark and the King's counting what's left on his fingers, and he keeps getting to eleven.", "Last one went this morning. Two of them fought over the WRAPPER.", "Come back never. I don't know. What do people do all day?"]}}},
	# Renji Seto, a false trail with excellent manners. He'll read it too, if Pell won't or can't.
	"pharmacist": {
		"menu": [
			{"text": "Did Morami gas Floor 4?", "if": "lift_rumour", "unless": "pell_told", "next": "lq_us"},
			{"text": "What was in these?", "if": "tech_found", "unless": "pell_told", "next": "lq_read"},
			{"text": "Here. It's who did Floor 4.", "if": "pell_told", "unless": "proof_given", "next": "lq_proof"},
		],
		"nodes": {
			"lq_us": {"text": "What a good question, and how loudly asked. No. I can be quite certain. If it had been us, there would have been an invoice.", "set": "seto_denied", "choices_from": "menu"},
			"lq_read": {
				"text": "May I? Thank you. Gloves. ...Ah. Ah, no. This is not medicine. There is no dose. There is only a duration. One is familiar with the firm. Drax Industries. New, very keen. They exhibit next to us at the fairs, and our people do not take the biscuits. They regard your sort as... I believe the word in the catalogue is stock.",
				"set": ["pell_told", "drax_known"], "quest": ["who_signed", "rep"],
				"choices_from": "menu",
			},
			"lq_proof": {
				"text": "I see. House Takahashi. And a unit price. Oh, they've UNDERCUT... forgive me. This is appalling. The company would be very glad to take this off your hands, and see that it reaches the proper people. Competitors, chiefly. You would be doing a good thing, for which we should like to pay you.",
				"choices": [
					{"text": "Two hundred. And you ruin them.", "next": "lq_sold", "option": ["who_signed", "seto"]},
					{"text": "I'll think about it.", "next": "menu"},
				],
			},
			"lq_sold": {
				"text": "We do so enjoy ruining people. It's very nearly the same as justice, and it's on time. There. Two hundred. By the end of the quarter, they will not be able to buy a test tube.",
				"set": ["proof_given", "proof_morami"], "give": {"imperial_kin": 200}, "relation": {"morami_corporation": 12, "drax": -30},
			},
		},
	},
	# Fude, of the Daily Tile.
	"news_seller": {
		"menu": [{"text": "I've got a front page for you.", "if": "pell_told", "unless": ["proof_fude", "proof_drax", "proof_morami"], "next": "lq_proof"}],
		"nodes": {
			"lq_proof": {
				"text": "They all say that. It's always a cat. ...Oh. Oh, this isn't a cat. \"Forty-one head.\" That's Floor 4. Everybody said it was a boiler. I PRINTED that it was a boiler. Who knows you've got this?",
				"choices": [
					{"text": "Put it on every screen in the place.", "next": "lq_print", "option": ["who_signed", "fude"]},
					{"text": "Nobody. Give it back.", "next": "menu"},
				],
			},
			"lq_print": {
				"text": "They'll sue. No. They won't sue, will they, they'll send somebody round. ...Forty-one names. I'll need all the names. I'll run them down the side, so it can't be folded off. First edition tomorrow. I won't say who brought it. I'll say, a person of ordinary height.",
				"set": ["proof_given", "proof_fude"], "relation": {"heights_dwellers": 12, "drax": -30},
			},
		},
	},
	# Kiku Hanada, who can make anybody queue.
	"residents_chair": {
		"menu": [{"text": "There's a lift. They'll tear each other apart for it.", "if": "lift_ridden", "unless": "lift_queue", "next": "lq_queue"}],
		"nodes": {
			"lq_queue": {
				"text": "A lift? A working... oh, my dear. Oh, we can't have them SHOVING. Have they got numbers? Nobody's given them numbers? Where's my roll? It's a good roll, it goes up to nine hundred and ninety-nine. Nobody ever hit anybody while they were holding a number.",
				"set": "lift_queue", "relation": {"heights_dwellers": 5},
				"choices": [
					{"text": "Thank you, Kiku.", "next": "lq_queue_bye"},
					{"text": "You could go up to Floor 6, one day.", "if": "heard_hanada_son", "next": "lq_six"},
				],
			},
			"lq_queue_bye": {"text": "Prams first. Then sticks. Then people who say please. You'd be surprised how quickly they learn to say please."},
			"lq_six": {"text": "...Is it stopping there? No. No, well. I'd have to do my hair. You'll tell me, won't you? If it ever stops there. I'll have the slip with me. He only has to sign it."},
		},
	},
	# Percy Lund, in the lift office.
	"lift_clerk": {
		"openings": [
			{"if": "lift_running", "unless": "who_signed_told", "next": "lq_running"},
			{"if": "lift_running", "next": "lq_again"},
		],
		"nodes": {
			"lq_running": {
				"text": "One's green. ONE IS GREEN. I said \"going up\" to somebody and then it WENT. Was it you? It was, it's gone all over your face. Can I... can I show you something? I can't show Mr Fell. He'd have to have a meeting.",
				"choices": [
					{"text": "Show me.", "next": "lq_sheet"},
					{"text": "Another time.", "next": "lq_later"},
				],
			},
			"lq_later": {"text": "It'll keep. It's kept three nights. I don't like it keeping."},
			"lq_sheet": {
				"text": "When your one came back on, so did the plant run, the cargo lift's top half, up to four. It'd been stuck. And its bookings printed. Look. The night it all stopped. \"Livestock inspection. Forty-one head.\" Dagbore's stamp. Only I know Dagbore's stamp, I've had it on my wages, and that's been cut out of a potato.",
				"set": "who_signed_told", "quest": ["who_signed", "meet"],
				"choices": [
					{"text": "Who came down again?", "next": "lq_down"},
				],
			},
			"lq_down": {
				"text": "That's it. Two went up, and one came down. And there's a car still booked out, and it's weighing something. It's seventy-one kilos, and it hasn't moved in three days. It'll come down by itself after curfew, now there's power to it. I go home at curfew. I'm GOING home at curfew. Somebody ought to be there.",
				"choices": [{"text": "I'll be there.", "next": "lq_bye"}],
			},
			"lq_again": {
				"text": ["Going up! I still can't say it without my voice going.", "Lift one, in service. That's the whole announcement. It's the best one I've got.", "Mr Fell's told everybody he fixed it. He's had a certificate done."],
				"choices": [
					{"text": "That booking sheet again.", "unless": "tech_found", "next": "lq_remind"},
					{"text": "Anybody been asking questions?", "if": "drax_visit", "next": "lq_asking"},
					{"text": "Carry on.", "next": "lq_bye_2"},
				],
			},
			"lq_remind": {"text": "After curfew. Ten o'clock. The cargo lift, by the wall. It'll come down on its own, and nobody'll have sent it. I'll be at home with the door locked."},
			"lq_asking": {"text": "The gentleman in white? He asked me how many people use this hall. I said about nine hundred. He wrote it down and said, \"Lovely.\" I don't think I like having told him."},
			"lq_bye": {"text": "Wear something you don't mind."},
			"lq_bye_2": {"text": "Mind the doors. I get to SAY that."},
		},
	},
	# Magnus Thole at RuneTech: trade gossip.
	"rune_clerk": {
		"menu": [{"text": "Who else makes guns round here?", "if": "lift_rumour", "next": "lq_trade"}],
		"nodes": {
			"lq_trade": {"text": "There's a new firm. I won't say the name, Head Office fines us. White guns, no serial numbers, sold a shipload to House Takahashi, and nobody had heard of them a year ago. Their man came in here and asked me what our customers weigh. I said, adequate.", "set": "heard_drax_trade", "choices_from": "menu"},
		},
	},
}

## Julian Ashgrove's (DraxRep).
const CONVERSATIONS := {
	"drax_rep": {
		"openings": [
			{"if": "proof_drax", "next": "sold_again"},
			{"if": "proof_given", "next": "too_late"},
		],
		"start": {
			"text": "Good morning! Aren't you marvellous. No, really, look at you, up and about, all your own teeth. {name}. Drax Industries. I look after our friends in the lower hives.",
			"intro": true, "set": "met_ashgrove",
			"choices_from": "menu",
		},
		"again": {"text": ["Hello again! I never forget a donor.", "Still walking! I do love this block.", "Take your time. Everybody's time's so cheap here."], "choices_from": "menu"},
		"menu": {
			"text": "Now. How can we help each other?",
			"choices": [
				{"text": "Ashgrove. J. Ashgrove. You signed a book on Floor 4.", "if": "motor_log", "next": "signed"},
				{"text": "What do you want?", "next": "want"},
				{"text": "What does Drax make?", "next": "make"},
				{"text": "Is it true about the experiments?", "next": "true"},
				{"text": "Who are your friends?", "next": "friends"},
				{"text": "I've got your case.", "next": "case"},
				{"text": "I'm leaving.", "next": "bye"},
			],
		},
		"want": {
			"text": "One of our field staff has mislaid a sample case. White, about so big, sentimental value. He's mislaid himself as well, but it's the case I'm asking about. I've a very generous finder's fee, and no curiosity at all about where you were standing.",
			"choices_from": "menu",
		},
		"make": {
			"text": "Solutions! We began in pest control. And then it turns out that a pest is such a BROAD word. We do a lovely rifle now, for House Takahashi. They wanted something that looked nice on a lawn. But atmospheres are our first love.",
			"choices_from": "menu",
		},
		"true": {
			"text": "People do say such things about a young company. We run trials. They're paid, they're voluntary, there's a poster. Nobody who's finished one has ever complained. ...You've a very good chest on you. Has anybody ever told you that? I can usually tell to the kilo.",
			"choices_from": "menu",
		},
		"friends": {
			"text": "Field Assurance! They come everywhere with me. They used to be shy. Don't stand between them, there's a love. They get sentimental about crossfire.",
			"choices_from": "menu",
		},
		"signed": {
			"text": "Did I? How dreadfully well brought up of me. ...You can't imagine the work that goes into an evening like that. Everybody in bed by four. A lovely sealed deck. And forty-one on the books, and not one of them anybody would ring. You'd weep. And now somebody's gone and opened a window.",
			"set": "ashgrove_owned_up",
			"choices": [
				{"text": "They were people.", "next": "people"},
				{"text": "How much for the case?", "next": "case"},
			],
		},
		"people": {"text": "Well, yes. There'd have been no point in it otherwise.", "choices_from": "menu"},
		"case": {
			"text": "You ARE good stock. Five hundred Kin. And one of these: you won't find it in a shop, and it won't find its way back to us. All I need's the case, and everything that was in it, and for you to have had a very dull week.",
			"choices": [
				{"text": "Give him the case.", "cost": {"drax_case": 1}, "next": "sold", "option": ["who_signed", "ashgrove"]},
				{"text": "No.", "next": "refused"},
				{"text": "Let me think.", "next": "menu"},
			],
		},
		"sold": {
			"text": "There. That didn't hurt a bit. I shall remember you. I'll put you down in the book, under friends. It's a very short page. Do look after that chest.",
			"set": ["proof_given", "proof_drax"], "give": {"imperial_kin": 500, "drax_carbine": 1, "pistol_rounds": 30}, "relation": {"heights_dwellers": -4, "drax": 24},
		},
		"refused": {
			"text": "Ah. A person of principle. I did have one of those on the form. Well, I'm about till curfew. After that it stops being my department, and it starts being theirs.",
			"set": "ashgrove_refused",
			"choices_from": "menu",
		},
		"sold_again": {"text": ["Friend! I'm just off. Somewhere up the block. A bigger room.", "Not a word. I know, I know. You never said one."]},
		"too_late": {"text": ["Oh, you've shown it to somebody. I can see it in the way you're standing. What a pity. It was such a nice block. I did say so, in the report.", "We'll change the name. We've changed it before. It's only a badge."]},
		"bye": {"text": "Do breathe deeply. It's so good for you."},
	},
	"event_cold": {
		"start": {
			"text": "Is it... is it the lift you're after? It's working, they say. Isn't that nice. I only sat down for a minute. I can't feel where my feet are.",
			"choices": [
				{"text": "Here. Eat something hot.", "cost": {"canned_food": 1}, "do": "event_warm_food", "next": "warm"},
				{"text": "Wrap these round you.", "cost": {"bandage_roll": 2}, "do": "event_warm_wrap", "next": "warm"},
				{"text": "Ten Kin for a pod. Get indoors.", "cost": {"imperial_kin": 10}, "do": "event_warm_kin", "next": "warm"},
				{"text": "You'll be all right.", "do": "event_cold_leave", "next": "left"},
			],
		},
		"warm": {"text": "Oh. Oh, that's... you're very kind. There's not many would. I'll get up now. I will. Just let me hold this."},
		"left": {"text": "Yes. I expect so. You go on, dear. You'll miss your lift."},
	},
}

## What's going round, by what's gone off (and, for later, who did it).
const RUMOURS := {
	"lift_power_heating": ["It's the heating. It's gone right through the block.", "I slept in my coat. I slept in HIS coat.", "Mrs Aldous on nine. In her chair. In this day and age.", "Lift works. Radiators don't. I can add up.", "They say somebody did it on purpose. Who'd do that?"],
	"lift_power_kings_lab": ["Kings haven't been round for their money.", "I saw a King sat on the stairs. Just sat there. Crying.", "No Kronos. So who's next, then? There's always a next.", "Lab's gone dark on two. About time. ...Isn't it?"],
	"lift_power_floor_six": ["Six has gone dark. You can see it from the atrium.", "My cousin's on six. The phone just rings.", "They say it's a fuse. It's always a fuse.", "Something's up with six. Nobody's come down."],
	"lift_running": ["Lift one's going! I rode it twice. I don't live anywhere.", "Somebody mended the lift. In THIS block."],
	"proof_fude": ["Drax. It was on every screen. Forty-one names.", "I'd a leaflet off that lot. Paid trials. I was going to GO."],
	"three_war_over": ["Three's stopped. Listen. You can hear the fountain.", "They've packed it in on three. Shook hands, my brother says."],
	"four_done": ["There's posters for paid trials. Drax somebody. Nobody I know's come back from one.", "My neighbour went for a Drax trial. They sent his shoes."],
}


static func added_to(id: String, lines: Dictionary) -> Dictionary:
	if not EXTRA.has(id):
		return lines
	var extra: Dictionary = EXTRA[id]
	var result := lines.duplicate()
	result.merge(extra.get("nodes", {}), true)
	if extra.has("openings"):
		result["openings"] = (extra["openings"] as Array) + (lines.get("openings", []) as Array)
	if extra.has("menu"):
		var into: String = extra.get("into", "menu")
		var menu: Dictionary = (lines[into] as Dictionary).duplicate()
		menu["choices"] = (extra["menu"] as Array) + (menu["choices"] as Array)
		result[into] = menu
	return result


## Something somebody might say about it all in passing, or "".
static func rumour() -> String:
	var heard := RUMOURS.keys().filter(DialogueState.has_flag)
	return (RUMOURS[heard.pick_random()] as Array).pick_random() if not heard.is_empty() else ""

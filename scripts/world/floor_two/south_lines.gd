class_name SouthLines
extends RefCounted
## What people on the south side of Floor 2 say (SouthFolk), and the King on
## the lift toll, in DialogueLibrary's format, which looks here for ids it
## doesn't have.
##
## Flags: kings_lift_paid opens the toll gate (LiftBay.PAID_FLAG);
## south_service_key is Hask's key to the gate behind the Court
## (SouthRows.KEY_FLAG); south_cobb_met is set once you've found Cobb, and
## south_cobb_told once you've given him up (SouthFolk.TOLD_FLAG).

const CONVERSATIONS := {
	# Penny, on the lift toll behind the bunks.
	"kings_two_lifts": {
		"openings": [{"if": "kings_lift_paid", "next": "paid_up"}],
		"start": {
			"text": "Lift toll. Twenty. Up's twenty, down's twenty, looking's... twenty.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still twenty.", "Changed your mind? Twenty.", "One at a time. Is there one of you? Good."],
			"choices_from": "menu",
		},
		"paid_up": {
			"text": ["You've paid. In you go. Don't lean over.", "Paid's paid. I wrote it down. I drew it.", "Lift's not here yet. You're first in the queue, though."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Twenty. Here.", "next": "sold", "cost": {"imperial_kin": 20}, "set": "kings_lift_paid", "do": "lift_toll", "unless": "kings_lift_paid"},
				{"text": "The Kings know me. Open it.", "next": "liked", "if": "kings_two_liked", "set": "kings_lift_paid", "do": "lift_toll", "unless": "kings_lift_paid"},
				{"text": "There aren't any lifts.", "next": "none"},
				{"text": "Why all the sandbags?", "next": "bags"},
				{"text": "Where do the shafts go?", "next": "down"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Later.", "next": "bye"},
			],
		},
		"sold": {"text": "Ta. Mind the barrier. You go round it. Everyone tries to go over it."},
		"liked": {"text": "Oh, it's YOU. Yeah. Go on. Don't tell anyone it was free, or they'll all want to be liked."},
		"none": {
			"text": "They used to go PAST. Then they stopped going. King says when there's one that stops here, everyone on the block's going to want a go on it, and they've all got to walk past me. That's called getting in early.",
			"choices_from": "menu",
		},
		"bags": {
			"text": "Lift comes up. Doors open. Who's in it? Could be anyone. Could be three. So they come out THERE, and we're all stood HERE. And their only way out's past eight bunks of Kings.",
			"choices_from": "menu",
		},
		"down": {
			"text": "Straight down. Ground floor, where everybody's shouting. And straight up. I shouted up it once. Somebody shouted back, and it wasn't what I'd shouted.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Used to be on the stair. You'd be surprised how many people don't have twenty. I'm not. I counted them.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "It'll be twenty-five later. Probably. I'll have to repaint the board."},
	},

	# Marta Voss, 2-31.
	"south_marta": {
		"start": {
			"text": "If it's the rags, they're not done. If it's rent, that IS the rent. If you're neither, mind the pins.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Don't make me stop. If I stop I'll look at the pile.", "Come in, come in. Don't sit on the red.", "You again. Has that sleeve always been like that?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What is it, love?",
			"choices": [
				{"text": "You sew for the Kings?", "next": "kings"},
				{"text": "Who else lives on this side?", "next": "who_else"},
				{"text": "What happened next door?", "next": "next_door"},
				{"text": "Is there anywhere to buy food up here?", "next": "food"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"kings": {
			"text": "Every rag, every singlet. They burst them. They come in here holding a sleeve like it's a dead bird. I don't pay rent and I don't get my door taken, so I sew.",
			"choices_from": "menu",
		},
		"who_else": {
			"text": "Hask across the hall, who'll tell you about pipes. Three families in thirty-five. Etta Dray round the other side of the stair. And there was thirty-seven, till last Friday.",
			"choices_from": "menu",
		},
		"next_door": {
			"text": "Somebody on three put a gun to the floor and leaned on it. I was sat here. I just sat here. You could see the light come through the holes, one at a time.",
			"choices_from": "menu",
		},
		"food": {
			"text": "Sabo's, on the gallery, just along from the way in. Ilka's got the only fresh thing on this floor. She'd be cheap, too, if she only had to feed herself.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Voss Alterations, it said on the door, when it had one.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Bring that coat back when it finally goes. It's going to go at the elbow."},
	},

	# Hask Orlin, 2-33. Has the key to the service gate.
	"south_hask": {
		"start": {
			"text": "You're not from Works. Nobody's from Works. I've had a request in for a washer since I had hair.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Pump two's off its beat. Hear it?", "Back again. Wipe your feet, that's my floor. All of it.", "Quick, then. I'm listening to something."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What's broken?",
			"choices": [
				{"text": "Where do the service corridors go?", "next": "ways"},
				{"text": "There's a locked gate at the end of them.", "next": "gate", "unless": "south_service_key"},
				{"text": "Two fuses, for the key.", "next": "key", "cost": {"fuse_pack": 2}, "set": "south_service_key", "do": "hask_fuses", "if": "south_key_offer", "unless": "south_service_key"},
				{"text": "Would fifteen Kin do instead?", "next": "key_kin", "cost": {"imperial_kin": 15}, "set": "south_service_key", "if": "south_key_offer", "unless": "south_service_key"},
				{"text": "Do the Kings know about the corridors?", "next": "kings"},
				{"text": "Could the lifts run again?", "next": "lifts"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Nothing. Carry on.", "next": "bye"},
			],
		},
		"ways": {
			"text": "Right round. In at either end of this hall. West takes you behind the stair, past the boiler, out by Etta's. East goes by my pumps, up the back of the King's place, and stops at a gate. There's a switch room off it. Don't switch anything.",
			"choices_from": "menu",
		},
		"gate": {
			"text": "That's my gate. Alley behind the Court's the other side of it. I've a key. What I haven't got is fuses. Bring me two and we'll see. The pumps blow one a week, and it's that or nobody up here washes.",
			"set": "south_key_offer",
			"choices_from": "menu",
		},
		"key": {"text": "Look at those. Still in the wrapper. Here, key's yours. Lock it after you. Nobody ever does, but I like to say it."},
		"key_kin": {"text": "It won't, but I know a man who's got fuses. Here. If a King asks, you found it."},
		"kings": {
			"text": "They know there's a door. They came in once. The big one got wedged by the lagging, and they had to butter him. They don't come in now.",
			"choices_from": "menu",
		},
		"lifts": {
			"text": "They ran till this week. They just never stopped for us. Cars went past that wall day and night, and then three nights ago they didn't. Shafts are sound, I've been down on a rope to look. It's Four that drives them. Go and ask Four, if you can find anybody who'll answer.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Maintenance, floors one to four. There used to be a whole gang of us. Now it's me. It's a big floor for one.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "If you hear a bang, count to three. If there's a second one, that's not mine, that's upstairs."},
	},

	# Pia, 2-35.
	"south_pia": {
		"start": {
			"text": "Oh! I thought you were one of them. You knock like one of them. Did you knock?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Whisper. Beds are full.", "Hello again. No, there's still no room.", "Mind the suitcases."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Can I help?",
			"choices": [
				{"text": "How many of you live here?", "next": "many"},
				{"text": "Why are the cases packed?", "next": "cases"},
				{"text": "Here, for the pot.", "next": "fed", "cost": {"canned_food": 1}, "unless": "south_pia_fed", "set": "south_pia_fed", "give": {"rice_ball": 1}},
				{"text": "What do the Kings want from you?", "next": "kings"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Sorry to bother you.", "next": "bye"},
			],
		},
		"many": {
			"text": "Too many. Some of us sleep, some of us work, and then we swap. The beds never get cold. That's the good part. That's what we say is the good part.",
			"choices_from": "menu",
		},
		"cases": {
			"text": "In case. You saw thirty-seven? They had an hour. We could do it in four minutes. We've practised.",
			"choices_from": "menu",
		},
		"fed": {
			"text": "For us? ...Then you're having something. No, you are. That's how it works in this room.",
			"choices_from": "menu",
		},
		"kings": {
			"text": "So much a head, Fridays. If you're short they take a thing. It goes across the hall with a tag on it, and you can visit it.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I do the bowls. Everybody does something.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "You weren't. Close it quietly?"},
	},

	# Etta Dray, 2-36. Her brother Anselm's things are in Unclaimed Effects.
	"south_etta": {
		"start": {
			"text": "Going up? ...I'm sorry. It's what he always said, when somebody stood in a doorway. Come in, there's a draught.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Mind the doors.", "You came back. People mostly don't come back to this side.", "Sit, if you like. That chair's a visitor's."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What can I do for you, dear?",
			"choices": [
				{"text": "What's that on the wall?", "next": "dial"},
				{"text": "What happened to the lifts?", "next": "lifts"},
				{"text": "The Kings are charging a toll for them.", "next": "toll"},
				{"text": "Who lived next door?", "next": "next_door"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I should go.", "next": "bye"},
			],
		},
		"dial": {
			"text": "The indicator off the middle car. It stopped there the night he did, just past two. I had it off the wall before the Kings could. It's brass, you see. They'd have melted it.",
			"choices_from": "menu",
		},
		"lifts": {
			"text": "My brother kept all three running, all his life. Then this floor's doors wanted parts, and the parts wanted signing for, and nobody would sign. He went down with a torch to see what he could do. They shut this landing afterwards, so as not to have to look. The cars still went by. You could set a clock by them, until the other night.",
			"choices_from": "menu",
		},
		"toll": {
			"text": "A toll? On Anselm's lifts? ...He never charged anybody. He used to hold the doors.",
			"choices_from": "menu",
		},
		"next_door": {
			"text": "The Pells' cousins. A young couple and a very quiet dog. They were four Kin short. It wasn't the four Kin, it was that everybody could see the door.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. Miss. I've had this window since before there was anything the matter with the view.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Going down. Mind the step."},
	},

	# Cobb, behind the boiler. One of the nine Tannis took up to three.
	"south_cobb": {
		"start": {
			"text": "Don't. Don't shout. I'm not here. You didn't see a King, 'cause I'm not one. Look. Jumper.",
			"set": "south_cobb_met",
			"choices_from": "menu",
		},
		"again": {
			"text": ["It's you. Good. It's only you.", "Anybody follow you? Did you look?", "Still not here. Still a jumper."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What d'you want?",
			"choices": [
				{"text": "You came down from Floor 3.", "next": "three"},
				{"text": "What's up there?", "next": "them"},
				{"text": "Why not go back to the bunks?", "next": "back"},
				{"text": "You look hungry. Here.", "next": "fed", "cost": {"canned_food": 1}, "unless": "south_cobb_fed", "set": "south_cobb_fed", "do": "cobb_fed"},
				{"text": "I won't say anything.", "next": "bye"},
				{"text": "The Kings will want to know about this.", "next": "sure"},
			],
		},
		"three": {
			"text": "Nine of us went up with Tannis. Big day. We had a banner. I came down the pipe riser on my own, in the dark, and I didn't bring the banner.",
			"choices_from": "menu",
		},
		"them": {
			"text": "They've got guns. Bad ones, made of taps and bed legs. Goes off when it wants. But you can be as big as you like. It doesn't care how much you lift. Nobody told us it didn't care.",
			"choices_from": "menu",
		},
		"back": {
			"text": "Kings don't run. That's the whole thing about Kings. If I ran, then I'm not one, and if I'm not one, then what's a big lad with a hole in his shoulder doing on their floor?",
			"choices_from": "menu",
		},
		"fed": {
			"text": "...That's beans. That's actual beans. Listen. When you go up there, stay off the middle of the hall. Everybody who was in the middle of the hall is still in it.",
			"choices_from": "menu",
		},
		"sure": {
			"text": "No. No no no. They'll put me in the pit. They'll put me in it and they won't get me out.",
			"choices": [
				{"text": "I'm telling them.", "next": "told", "set": "south_cobb_told", "do": "cobb_told"},
				{"text": "Forget I said it.", "next": "phew"},
			],
		},
		"told": {"text": "...Right. Well. I'll finish my tin, then. You could've had some."},
		"phew": {
			"text": "Don't DO that. I've got a heart. It's a big one. There's a lot to go wrong.",
			"choices_from": "menu",
		},
		"bye": {"text": "Good. 'Cause there's nobody here to say it about."},
	},
}

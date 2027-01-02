class_name FloorTwoLines
extends RefCounted
## What the people on Floor 2 say (KingsCrew), in DialogueLibrary's format,
## which looks here for ids it doesn't have.
##
## Flags: kings_still_pass lets you into the distillery (KingsCrew.PASS_FLAG)
## and is lost by fighting; kings_two_liked follows your standing with the
## Kings; kings_rep is Brask's (KingsTrialQuest); met_the_king is set by your first audience.

const CONVERSATIONS := {
	# Anyone off a post that's had something go missing (KingsTheft).
	"kings_two_theft": {
		"start": {
			"text": ["Stop there. Somebody's been in the {theft_box}. That's {theft_owed} Kin of ours gone. And here's you.", "You. Don't move. The {theft_box}'s light by {theft_owed} Kin, and I didn't take it, and HE didn't take it."],
			"choices": [
				{"text": "It was me. Here's what it was worth.", "next": "short", "do": "theft_pay"},
				{"text": "Wasn't me. Turn my pockets out if you like.", "next": "let_off", "do": "theft_deny"},
				{"text": "And if it was?", "next": "fight"},
			],
		},
		"paid": {"text": "...Huh. Nobody's ever done that. I don't know what happens now. Go on. Go. Before I think of something."},
		"short": {
			"text": "That's not {theft_owed}. I can count as far as that not being {theft_owed}.",
			"choices": [
				{"text": "It's all I've got.", "next": "fight"},
				{"text": "Fine. Then it wasn't me. Look for yourself.", "next": "let_off", "do": "theft_deny"},
			],
		},
		"let_off": {"text": ["Kin's Kin. Can't tell whose. But I've got your face now. I've got it up here, with the other things.", "Nothing with a crown on it. Hm. Go on, then. I'm watching that box. And you. One eye each."]},
		"caught": {"text": "Kin, fluff, and... what's this? That's a pin. That's got a CROWN on it. That was in the {theft_box}! He's GOT it ON him!"},
		"fight": {"text": ["Wrong answer. LADS!", "Heh. I hoped you'd say that."]},
	},
	# Slate, on the distillery's gate.
	"kings_two_gate": {
		"openings": [
			{"if": "kings_still_pass", "next": "passed"},
			{"if": ["kings_gate_held", "kings_gate_told"], "next": "held_again"},
			{"if": "kings_gate_held", "next": "held"},
		],
		# He's stopped you walking in (KingsCrew._hold_at_the_gate).
		"held": {
			"text": "OI. Stop. Feet. Stop your feet. That's the King in there, and nobody goes in to the King without permission. You haven't got permission. Walk in without it and every King in that room hits you until you're flat. That's not me being funny. I don't do funny.",
			"set": "kings_gate_told",
			"choices_from": "held_menu",
		},
		"held_again": {
			"text": ["Feet! No permission, no King. They WILL flatten you.", "What did I say? Permission. Or they flatten you. It's not a hard one.", "Stop. Still not on the list. Still going to get flattened."],
			"choices_from": "held_menu",
		},
		"held_menu": {
			"text": "So?",
			"choices": [
				{"text": "The Kings know my face by now.", "next": "liked", "if": "kings_two_liked", "unless": ["kings_still_pass", "kings_rep"]},
				{"text": "I'm a Rep. Brask gave me the rag.", "next": "rep", "if": "kings_rep", "unless": "kings_still_pass"},
				{"text": "How do I get permission?", "next": "permission", "unless": "kings_still_pass"},
				{"text": "Would sixty Kin be permission?", "next": "bribed", "cost": {"imperial_kin": 60}, "unless": ["kings_still_pass", "kings_two_liked", "kings_rep"]},
				{"text": "All right. I'll stay out.", "next": "stay_out", "unless": "kings_still_pass"},
				{"text": "I'm going in anyway.", "next": "dared", "do": "gate_dare", "unless": "kings_still_pass"},
				{"text": "I'm going.", "next": "bye", "if": "kings_still_pass"},
			],
		},
		"permission": {
			"text": "Three ways. One: do jobs for Brask, down the gym, till the Kings like you. Two: be a Rep. Three: sixty Kin, to me, and I find you on the list. Then you come and tell me, and THEN you go in. That order.",
			"choices_from": "held_menu",
		},
		"stay_out": {"text": "Good. See? Everybody's still got teeth."},
		"dared": {"text": "...Right. I said it. I did say it. They'll shout once. When they shout, you've got about five seconds to be back out here. After that I'm not looking."},
		"start": {
			"text": "Stop. This is the Court. Says so, up there. I did the crown. You on the list? Hold still. ...No. You're not milk, and you're not eggs.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. Still not on it.", "King's busy. King's always busy. What?", "List hasn't changed. I'd know. I've got it here."],
			"choices_from": "menu",
		},
		"passed": {
			"text": ["In you go. Don't touch the copper. Don't touch the glass. Don't touch.", "You're all right. Walk slow, he likes slow.", "King's in. Eyes down, speak up."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "The Kings know my face by now.", "next": "liked", "if": "kings_two_liked", "unless": ["kings_still_pass", "kings_rep"]},
				{"text": "I'm a Rep. Brask gave me the rag.", "next": "rep", "if": "kings_rep", "unless": "kings_still_pass"},
				{"text": "Maybe this is on your list.", "next": "bribed", "cost": {"imperial_kin": 60}, "unless": ["kings_still_pass", "kings_two_liked", "kings_rep"]},
				{"text": "What do I have to do to get in?", "next": "how", "unless": "kings_still_pass"},
				{"text": "What's in there?", "next": "inside"},
				{"text": "What's he like?", "next": "king"},
				{"text": "Is that a shopping list?", "next": "list"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I'm going.", "next": "bye"},
			],
		},
		"liked": {
			"text": "Yeah. Yeah, Brask said. You go and get things and then you come BACK with them. Go on, then. King likes that. Hardly anybody does the second bit.",
			"set": "kings_still_pass",
			"choices_from": "menu",
		},
		"rep": {
			"text": "Red rag! You're the one who put Eleventy down! He told me himself, he was dead proud. In you go, Rep. That's on the list. That's always on the list.",
			"set": "kings_still_pass",
			"choices_from": "menu",
		},
		"bribed": {
			"text": "...Sixty. Oh, there you are. Under butter. In you go. If you start anything in there, I never saw you and I'll be the one who hits you first.",
			"set": "kings_still_pass",
			"choices_from": "menu",
		},
		"how": {
			"text": "Be somebody. Do a job for Brask down the gym, that makes you somebody. Or be somebody with sixty Kin. That's a sort of somebody.",
			"choices_from": "menu",
		},
		"inside": {
			"text": "The Court. King's place. Used to be a distillery: corp made whisky in it for the top floors. Copper's still good. Now it does Kronos: labs, vats, trays and trays of pins every shift. Every pin on ground, one and two comes out of this gate.",
			"choices_from": "menu",
		},
		"king": {
			"text": "Big. He used to know everybody's name. All of them, the kids as well. Now he says 'you'. But he says it like he means you.",
			"choices_from": "menu",
		},
		"list": {
			"text": "It's a LIST.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I'm the gate. There was a real gate, but the King took it off its hinges to see if he could.",
			"intro": true,
			"choices_from": "menu",
		},
		"bye": {"text": "Yeah. Walk small."},
	},

	# The King himself.
	"kings_king": {
		"openings": [{"unless": "met_the_king", "next": "start"}],
		"start": {
			"text": "Closer. I don't shout. ...I do shout. I don't shout first. You came up my stair, through my beds, past my copper. So you're either mine or you're lost. Which?",
			"set": "met_the_king",
			"relation": {"kronos_kings": 2},
			"choices_from": "menu",
		},
		"again": {
			"text": ["You. Yes. You.", "Back. Good. I'd have been... what is it. Not angry. The other one.", "Talk. The vats have twenty minutes and so do you."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "Neither. I'm trying to get up the block.", "next": "up"},
				{"text": "Who are you?", "next": "who"},
				{"text": "I thought the King sat up on three.", "next": "three"},
				{"text": "What is all this?", "next": "still"},
				{"text": "I want to work for the Kings.", "next": "work", "unless": "kings_rep"},
				{"text": "Brask made me a Rep.", "next": "rep", "if": "kings_rep"},
				{"text": "What does Kronos do to you?", "next": "kronos"},
				{"text": "You've got half these people hooked and lying on the floor.", "next": "floor"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"up": {
			"text": "Up! Everybody's going up. There's a stair on the south side. I put a wardrobe in it. When I've finished with three I'll take the wardrobe out, and you can go up and see what's left.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Maximus Vell. Shaft foreman, when there was a shaft. I had every man's name, and his kids' names, and whose back was bad. Now I'm the King, and there's three floors of them, and I had the names this morning. I had them.",
			"intro": true,
			"choices_from": "menu",
		},
		"three": {
			"text": "I did. Nice up there. Windows. Then somebody came down from four, in masks, shouting. Tannis says it was \"please\". Nobody says please to me. So I sit here, by the copper, and Tannis holds the stair. Ground's mine. One's mine. Two's mine. Three's mine. It just doesn't KNOW yet.",
			"choices_from": "menu",
		},
		"still": {
			"text": "This is the heart. Doc cooks it, my lads carry it, three floors run on it. Corp made whisky here, to help people forget. I make gold. Gold makes you strong. Then you forget. It's more honest.",
			"choices_from": "menu",
		},
		"work": {
			"text": "Brask says who's in. I say who stays. Go down the gym, do what he tells you, bleed where he points. If I hear your name twice I'll try to keep hold of it.",
			"choices_from": "menu",
		},
		"rep": {
			"text": "I know. I heard your name twice, so I had it written on my hand. ...It's washed off. But it was there! Lift. Eat. Hit who Brask says. One day you'll have a floor, and you'll find out what it weighs.",
			"choices_from": "menu",
		},
		"kronos": {
			"text": "Two of you, for an hour. Then half of you, for a day. So you take another. It's sums. I was good at sums. Doc says it eats the... it eats the... Doc says a lot.",
			"choices_from": "menu",
		},
		"floor": {
			"text": "Yes. ...You said that to my face. Do you know how long since anybody did that? They came to me strong or they came to me hungry, and I had one thing to give them. Go away now. I'm going to be angry in a minute and I'd rather it wasn't you.",
			"choices_from": "menu",
		},
		"bye": {"text": "Go on. Tell them you met the King. Tell them he was tall."},
	},

	# Doc Pell, who makes it.
	"kings_two_pell": {
		"start": {
			"text": "Don't lean on that. Or that. If you've come to be sick, there's a bucket; if you've come for a pin, there's a table in the barrack; if you've come to talk, talk quietly, this is at a very delicate temperature.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still here? So am I, regrettably.", "Quickly. Lab two's boiling again.", "Steady. Steady. What?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What goes into it?", "next": "recipe"},
				{"text": "Why cook for them?", "next": "why"},
				{"text": "What happened to your hands?", "next": "hands"},
				{"text": "What's it doing to the King?", "next": "king"},
				{"text": "Can they be got off it?", "next": "off"},
				{"text": "I'll leave you to your glass.", "next": "bye"},
			],
		},
		"who": {
			"text": "Pell. Doctor of chemistry, which these gentlemen shorten. I ran a bench for the corporation until I couldn't stand myself. I helped to write the first batch sheet for Kronos. You'll forgive me if I don't sign it.",
			"intro": true,
			"choices_from": "menu",
		},
		"recipe": {
			"text": "Bone-grower meant for calves, a miners' stimulant nobody ever licensed, and copper that had whisky in it for longer than I've been alive. That last part isn't on the sheet. It's why ours works better. Don't tell the corporation.",
			"choices_from": "menu",
		},
		"why": {
			"text": "Because the corporation retired me with a lanyard. Because somebody was going to do it in a bathtub and blind the lot of them. Because the King asked nicely, once, while holding a door he'd just removed. Choose whichever lets you sleep. I rotate them.",
			"choices_from": "menu",
		},
		"hands": {
			"text": "Lab one. We had five labs. That's the scorch on the floor you've been standing in.",
			"choices_from": "menu",
		},
		"king": {
			"text": "He takes for four men. It builds the body out of whatever's nearest, and the nearest thing to the port is... well. He asked me to explain it to him last winter, and he understood all of it. He asked me again in spring. I've stopped being asked.",
			"choices_from": "menu",
		},
		"off": {
			"text": "Slowly, with water, food, somebody sitting with them and a door that shuts. The King took the doors off. There's a room at the end of the hall, 2-20. Nobody comes out of it cured, but they do come out. I count that.",
			"choices_from": "menu",
		},
		"bye": {"text": "Mind the hose. No, the other hose."},
	},

	# Tally, over the books in 2-23.
	"kings_two_tally": {
		"start": {
			"text": "If it's a debt, sit. If it's a payment, sit nearer. If it's neither, you're letting the numbers out.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You're not in arrears. I checked when I heard the step.", "Yes? I'm carrying a four.", "Back. Good. Nobody else up here can finish a sentence with a number in it."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Was there more?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What do the Kings bring in?", "next": "takings"},
				{"text": "What's on the board?", "next": "board"},
				{"text": "Do they know you're short?", "next": "short"},
				{"text": "What's in the safe?", "next": "safe"},
				{"text": "What about Floor 3?", "next": "three"},
				{"text": "I'll let you count.", "next": "bye"},
			],
		},
		"who": {
			"text": "Tally. It's what I do and it's what they call me, which saved everybody learning a second word. I keep the Kings' books. Before that they kept them on a wall, in chalk, up to about nine.",
			"intro": true,
			"choices_from": "menu",
		},
		"takings": {
			"text": "Toll on the stair, rent on three floors, a cut of anything with a counter, and pins. Pins are two thirds of it. The other third is what people pay us not to have to buy pins.",
			"choices_from": "menu",
		},
		"board": {
			"text": "Who owes. The laundrette's been up there so long I've started to think of Fenn as a fixture. Osk down the hall is late, but Osk's always late by one day, and he brings me a biscuit. I put the biscuit down as interest.",
			"choices_from": "menu",
		},
		"short": {
			"text": "...What an interesting thing to say, in a room with a man that size by the door. The figures are correct. They're my figures. Nobody else has any.",
			"choices_from": "menu",
		},
		"safe": {
			"text": "Paper. Buttons. A very patient sort of lock. And that gentleman, if you look at it for longer than I like.",
			"choices_from": "menu",
		},
		"three": {
			"text": "Costs more than it brings in, and has since the new year. Lads go up, and not all of them come down. I don't have a column for that. I've had to rule one.",
			"choices_from": "menu",
		},
		"bye": {"text": "And close the door behind... oh. There isn't one."},
	},

	# Osk Tamm, who hasn't moved out.
	"kings_two_osk": {
		"openings": [{"if": "osk_paid", "next": "thanks"}],
		"start": {
			"text": "Hello! Mind the rug. You're not one of them, are you? You knocked on the frame. They never knock. Come in, there's no door.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Ah, the polite one.", "Come in, come in. It's only draughty.", "Back again? I'd offer you a biscuit, but I know who gets those."],
			"choices_from": "menu",
		},
		"thanks": {
			"text": ["There you are! Paid up, for once in my life, and one day early. She didn't know what to do with her face.", "Come in, sit. I've biscuits this week, thanks to you."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else, then?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Why haven't you left?", "next": "stay"},
				{"text": "What's it like, living with the Kings?", "next": "kings"},
				{"text": "What was this floor like before?", "next": "before"},
				{"text": "Here. That should cover the rent.", "next": "paid", "cost": {"imperial_kin": 20}, "unless": "osk_paid", "do": "osk_rent"},
				{"text": "What's going on upstairs?", "next": "upstairs"},
				{"text": "Look after yourself.", "next": "bye"},
			],
		},
		"who": {
			"text": "Osk Tamm. Cooper. I made the casks for the distillery, back when it was one. If you ever get in there, look on the ends: there's an O.T. on every one. They keep their weights on them now.",
			"intro": true,
			"choices_from": "menu",
		},
		"stay": {
			"text": "I came here as a young man. That's my window, that's my wife's shelf, and that's the mark on the wall where our lad was four foot two. I'm not leaving that to somebody called Ounce.",
			"choices_from": "menu",
		},
		"kings": {
			"text": "Twenty a week, and they take the door so they can see you're in. But I'll say this. The young ones carry my water up. The big one came round himself once, sat just there, and cried. I made him a tea. I don't think he remembers.",
			"choices_from": "menu",
		},
		"before": {
			"text": "Loud! Kids up and down that hall on trays. Six families where the barrack is, with walls in between, and you still heard every word. They knocked through in one night. The Aldous girl's wallpaper's still up, the green.",
			"choices_from": "menu",
		},
		"paid": {
			"text": "That's... no. No, I couldn't. ...Well. I could. You're a good soul. I'll say it was a horse.",
			"set": "osk_paid",
			"choices_from": "menu",
		},
		"upstairs": {
			"text": "Bangs. Shouting. Last night, singing, which I liked less. The Kings go up angry and come down quiet. Whoever's up there, it isn't anyone who used to live there.",
			"choices_from": "menu",
		},
		"bye": {"text": "And you. Don't take anything they're giving away."},
	},

	# Wren, waiting for a pin that isn't coming.
	"kings_two_wren": {
		"openings": [
			{"if": "wren_dosed", "next": "dosed"},
			{"if": "wren_fed", "next": "fed"},
		],
		"start": {
			"text": "You got one? You've got one. You walk like you've got one. Just the one, I'll pay you back, I'm good for it. Ask anyone. Don't ask Ounce.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Hey. Hey. You find one?", "It's you. You got one now?", "I'm next. I'm next in the queue. I'm the queue."],
			"choices_from": "menu",
		},
		"dosed": {
			"text": ["I could lift this whole FLOOR. Look! Look at my hands, they've stopped! ...When do they start again? Don't tell me.", "It's going. I can feel the edge of it. You wouldn't have another?"],
			"choices_from": "menu",
		},
		"fed": {
			"text": ["Hey. I kept it down. The food. That's two days.", "I went and sat in 2-20 for a bit. On purpose. It's awful. I might go back."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "You got one, though?",
			"choices": [
				{"text": "Here. Take it.", "next": "give_pin", "cost": {"kronos": 1}, "unless": ["wren_dosed", "wren_fed"], "do": "wren_pin"},
				{"text": "No pins. Eat this instead.", "next": "give_food", "cost": {"canned_food": 1}, "unless": ["wren_dosed", "wren_fed"], "do": "wren_food"},
				{"text": "Who are you?", "next": "who"},
				{"text": "How did you end up here?", "next": "how"},
				{"text": "What's the work?", "next": "work"},
				{"text": "I've nothing for you.", "next": "bye"},
			],
		},
		"give_pin": {
			"text": "Oh, you're... oh, there it is. There it IS. You're my favourite. You're my favourite person who ever came up a stair.",
			"set": "wren_dosed",
			"choices_from": "menu",
		},
		"give_food": {
			"text": "That's not... I don't want... is it peaches? ...Sit there a minute. Don't watch. Just sit there.",
			"set": "wren_fed",
			"choices_from": "menu",
		},
		"who": {
			"text": "Wren. I was a Rep! I was nearly a Rep. I spotted for a Rep. There's a line, on the gym wall, with my name by it. It's quite high up.",
			"intro": true,
			"choices_from": "menu",
		},
		"how": {
			"text": "First one's free. Second one's free as well, that's how you know they like you. Then you're carrying crates for them, and then you can't lift the crates.",
			"choices_from": "menu",
		},
		"work": {
			"text": "Crates, out the back of the still, down the alley. There's a door there nobody watches. I told them. I said, nobody's watching your door. They said nobody'd be that stupid.",
			"choices_from": "menu",
		},
		"bye": {"text": "You'd say, though. If you had one. You'd say."},
	},

	# Ounce, on the pin table in the barrack.
	"kings_two_pins": {
		"start": {
			"text": "Back of the queue. That's the queue. One each, two for Kings, none for skinnies. You're a skinny.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still a skinny.", "You put any weight on? No? Then no.", "Don't touch the rack. I've just counted it."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "One, for thirty.", "next": "sold", "cost": {"imperial_kin": 30}},
				{"text": "How many have you got there?", "next": "count"},
				{"text": "What are they all waiting for?", "next": "queue"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Where does it come from?", "next": "still"},
				{"text": "Never mind.", "next": "bye"},
			],
		},
		"sold": {
			"text": "Thirty? ...Skinny with thirty Kin's a medium. Here. Before a scrap, not after. And drink something.",
			"give": {"kronos": 1},
			"choices_from": "menu",
		},
		"count": {
			"text": "It WAS twenty-eight. Eight, nine, ten, eleventy... now it's more. That's good. That's a good day.",
			"choices_from": "menu",
		},
		"queue": {
			"text": "Six o'clock. They get one at six if they've carried. King's orders. They start queueing about five past.",
			"choices_from": "menu",
		},
		"who": {
			"text": "Ounce. 'Cause I weigh things out. Not 'cause of anything else. Who said it was something else?",
			"intro": true,
			"choices_from": "menu",
		},
		"still": {
			"text": "King's place. The Court. Round the east side, big gate, red paint. You don't go in. I don't go in, and I've got a table.",
			"choices_from": "menu",
		},
		"bye": {"text": "Next. ...There's no next. Go away anyway."},
	},

	# Brick, holding the stair to Floor 3.
	"kings_two_stair": {
		"openings": [
			# You've gone to climb over the plate (FloorThreeStair.StairUp).
			{"if": "kings_three_asked", "next": "asked"},
			{"if": "kings_three_up", "next": "open"},
		],
		"asked": {
			"text": "Whoa! Off the plate. That's holding the wardrobe, and the wardrobe's holding the stair. You want to go UP? There's a war on up there. That's not me saying it. That's what it's called.",
			"choices": [
				{"text": "I'm going up. Shift the plate.", "next": "let_up"},
				{"text": "Who's fighting?", "next": "war"},
				{"text": "Maybe later.", "next": "bye"},
			],
		},
		"war": {
			"text": "Us and Jakob's Boyz. Came down from four one night, masks on, shouting the odds. Our lads were up there on the pins, and you don't shout at a lad on a pin. Now they've got the north side and we've got the south, and there's a gallery in the middle nobody's got. Tannis has a list of who's gone up. There's a second list.",
			"choices": [
				{"text": "I'm still going up. Shift the plate.", "next": "let_up"},
				{"text": "Maybe later.", "next": "bye"},
			],
		},
		"let_up": {
			"text": "...All right. It's your head. Keep it down. I'll swing the plate, you go through quick, and don't touch ANYTHING with a wire on it. There's lads all the way up. Say \"Brick sent me\" before you go round a corner. BEFORE.",
			"set": "kings_three_up",
		},
		"open": {
			"text": ["Plate swings now. I oiled it. Say when.", "You came back DOWN? In one bit? Stay there, I'm getting the lads to look at you.", "Mind the wires. Third step, and the one after the third step."],
			"choices_from": "menu",
		},
		"start": {
			"text": "That's far enough. Stair's shut. That's a wardrobe, that is, and there's a reason for it. Three's not safe.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still shut. Wardrobe's still there.", "You hear that? No? Good. Neither did I.", "Not today. Ask me when I've slept."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else? Keep your voice down.",
			"choices": [
				{"text": "Who's up there?", "next": "them"},
				{"text": "I need to get to Floor 3.", "next": "asked", "unless": "kings_three_up"},
				{"text": "I thought three was Kings' ground.", "next": "ours"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What happened to your shoulder?", "next": "dent"},
				{"text": "Good luck.", "next": "bye"},
			],
		},
		"them": {
			"text": "Jakob's Boyz. They come down on the landing at night, and they don't shout, that's what gets you. We shout, they don't. You just hear them being quiet, and then there's a hole in the wall.",
			"choices_from": "menu",
		},
		"ours": {
			"text": "Half. The stair's ours, up to the turn. The hall's ours in the daytime. Tannis is up there with four lads and a door. Used to be nine lads.",
			"choices_from": "menu",
		},
		"who": {
			"text": "{name}. I built this. Wardrobe was my idea. The one up on the landing was somebody else's idea, and you can see how that's gone.",
			"intro": true,
			"choices_from": "menu",
		},
		"dent": {
			"text": "That? Thrown at me. I don't know what it was. It was a long way away when they threw it.",
			"choices_from": "menu",
		},
		"bye": {"text": "Yeah. Shh."},
	},
}

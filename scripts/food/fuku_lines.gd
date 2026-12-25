class_name FukuLines
extends RefCounted
## What Haru Fukuda and his nephew Tetsu say at Fuku-Man (FukuBuns), in
## DialogueLibrary's format, which looks here for ids it doesn't have. The
## "do" actions are FukuBuns.dialogue_action()'s, and the flags are listed
## there.

const CONVERSATIONS := {
	"bun_seller": {
		"openings": [
			{"if": ["food_barred", "food_tetsu_dead"], "next": "barred_for_good"},
			{"if": "food_that_mask", "next": "that_mask"},
			{"if": "food_barred", "next": "barred"},
			{"if": "food_masked", "unless": "food_masked_told", "next": "masked"},
			{"if": "food_tetsu_dead", "unless": "food_mourned", "next": "mourning"},
			{"if": "food_robbed", "unless": "food_told", "next": "burgled"},
			{"if": "food_forced", "unless": "food_told", "next": "forced"},
		],
		"start": {
			"text": "Hot buns! Lucky buns! Rice, skewers, tea! You look like a person who last ate yesterday. Sit, sit. Or stand. But eat.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You're thinner! How are you thinner? Eat something.", "Ah, good timing. This tray's just come up.", "Welcome, welcome! Shut the door, you're letting the steam out."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "What's hot?", "shop": "buns"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What makes them lucky?", "next": "lucky"},
				{"text": "What's in them?", "next": "filling"},
				{"text": "Who's the big lad?", "next": "nephew", "unless": "food_tetsu_dead"},
				{"text": "Didn't this place sell stims?", "next": "stims"},
				{"text": "What happens at curfew?", "next": "curfew", "unless": "food_tetsu_dead"},
				{"text": "What do you make of Ozzo's noodles?", "next": "ozzo"},
				{"text": "Forget the buns. Open the till.", "next": "threat", "unless": "food_stuckup"},
				{"text": "I'll let you get on.", "next": "bye"},
			],
		},
		"who": {
			"text": "Haru Fukuda! The sign says Fuku-Man. Fuku is luck, man is bun. Also Fukuda, man. It works three ways. I was up all night with that.",
			"intro": true,
			"choices_from": "menu",
		},
		"lucky": {
			"text": "One in every hundred has a Kin baked in the middle. That's good luck. If you bite down hard on it, that's a different sort of luck.",
			"choices_from": "menu",
		},
		"filling": {
			"text": ["Vat pork, spring onion, ginger. The onion is real. I grow it in the drain. Above the drain. Near it.", "Bean paste on even days. On odd days, a surprise. Yesterday I was surprised too."],
			"choices_from": "menu",
		},
		"nephew": {
			"text": "Tetsu, my sister's boy. He used to wrestle, up on nine. He sat on a man and the man retired. Now he washes pots, and he's happy. Be nice to him. He cries at the serials.",
			"set": "heard_food_tetsu",
			"choices_from": "menu",
		},
		"stims": {
			"text": "It did, until the Kings bought him out and shut him down. I scrubbed for nine days. You still get a customer who takes one bite and asks when it kicks in.",
			"choices_from": "menu",
		},
		"curfew": {
			"text": "Shutter down, stoves off, I go up. Tetsu sleeps in the kitchen, because his feet don't fit in my flat. You could drive a hauler past him while he's snoring. It's when he STOPS snoring you want to stand still.",
			"set": "heard_food_snore",
			"choices_from": "menu",
		},
		"ozzo": {
			"text": "Ozzo is a dear friend and an artist. He has never told me what's in that broth, and I have never told him what I think is in that broth. That's friendship.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Eat it while it's hot!", "Come back hungry!", "Mind the step. And your health."]},

		# Sticking him up.
		"threat": {
			"text": "...The till. I see. You see this ladle? This is the big pot. This has been boiling since four this morning. Would you like to say that again?",
			"choices": [
				{"text": "Open. The. Till.", "next": "scalded", "do": "food_scald"},
				{"text": "I said what's hot, not what's in the till.", "next": "backed_down"},
			],
		},
		"backed_down": {
			"text": "Ha! My hearing. It's the steam. Buns are hot. Everything's hot. Sit down.",
			"choices_from": "menu",
		},
		"scalded": {
			"text": "There! There's more in the pot! There's a LOT more in the pot!",
			"choices": [
				{"text": "I'm still here. The till.", "next": "emptied", "do": "food_stick_up"},
				{"text": "Aargh! Fine! I'm going!", "next": "out", "do": "food_bar"},
			],
		},
		"emptied": {
			"text": "Take it. Take it! Eight hundred buns, that is. I hope you choke on every one. ...TETSU! Put the cloth down!",
		},
		"out": {
			"text": "Yes! Go! And you've dripped broth all over my floor!",
		},

		# Afterwards.
		# Whoever it was had a mask on (Disguise).
		"that_mask": {
			"text": "That's the face! The {food_mask}! In here, in daylight, wanting BUNS? Sixty Kin's worth of sorry, this minute, or I take it off you with a ladle!",
			"choices_from": "barred",
		},
		"masked": {
			"text": "We had trouble. A person with the face of a {food_mask}. Tetsu says it wasn't a real face. I said, Tetsu, I know it wasn't a real face. If you see one, you shout. And eat something.",
			"set": "food_masked_told",
			"choices_from": "menu",
		},
		"barred": {
			"text": "Oh, no. No, no. You don't get a bun. You get sixty Kin's worth of sorry on this counter, and then we'll see about a bun.",
			"choices": [
				{"text": "Sixty Kin. Sorry.", "next": "square", "do": "food_square", "cost": {"imperial_kin": 60}},
				{"text": "Keep your buns.", "next": "barred_bye"},
			],
		},
		"square": {
			"text": "Hmph. You said it like you meant it. Nearly. Sit down, you look terrible. Being a criminal is no way to stay fed.",
			"choices_from": "menu",
		},
		"barred_bye": {"text": "I will! They're too good for you!"},
		"barred_for_good": {
			"text": "He was twenty-two. You can put down all the Kin in the hive. Get out of my shop.",
		},
		"mourning": {
			"text": "We're... yes. We're open. My nephew's dead. Somebody came in the night, through the kitchen, and he... he'd have given them the buns, you know. He'd have warmed them up. What did you want?",
			"set": ["food_mourned", "food_told"],
			"choices": [
				{"text": "I'm sorry, Haru.", "next": "condolence"},
				{"text": "Just the menu.", "next": "menu"},
			],
		},
		"condolence": {
			"text": "Thank you. People have been kind. If you hear anything about who it was, anything at all... No. Eat something. He'd want people to eat.",
			"choices_from": "menu",
		},
		"burgled": {
			"text": "Robbed! In the night! They walked right round Tetsu and took the takings. He slept through it all. He's so ashamed he's washed everything twice. I've put a better lock on.",
			"set": "food_told",
			"choices": [
				{"text": "Who'd rob a bun shop?", "next": "who_would"},
				{"text": "At least nobody was hurt.", "next": "menu"},
			],
		},
		"who_would": {
			"text": "Somebody hungry. That's what gets me. If they'd knocked, I'd have fed them.",
			"choices_from": "menu",
		},
		"forced": {
			"text": "The kitchen door was wide open this morning, and not one bun gone. Tetsu says it was the wind. We live indoors, Tetsu.",
			"set": "food_told",
			"choices_from": "menu",
		},
	},
	"kitchen_hand": {
		"openings": [
			{"if": "food_barred", "next": "barred"},
			{"if": "food_robbed", "unless": "food_tetsu_told", "next": "ashamed"},
		],
		"start": {
			"text": "Oh. Hello. Uncle does the food. I do the bowls. If you've got an empty bowl, I'm your man.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Hello again. Did you like the bun?", "Mind, that bit's wet.", "I'm on my break. It's a standing-up break."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "You used to wrestle?", "next": "wrestle"},
				{"text": "What's good here?", "next": "good"},
				{"text": "You sleep in the kitchen?", "next": "sleep"},
				{"text": "See you, big man.", "next": "bye"},
			],
		},
		"who": {
			"text": "Tetsu. It means iron. Mum had a feeling. I was five kilos.",
			"intro": true,
			"choices_from": "menu",
		},
		"wrestle": {
			"text": "Up on nine, four years. The Dumpling, they called me. I had a robe. I stopped because of a man called Gorsk. He's all right now. He sends a card.",
			"choices_from": "menu",
		},
		"good": {
			"text": "The buns. The burnt ones are free if you're me.",
			"choices_from": "menu",
		},
		"sleep": {
			"text": "On the flour sacks. It's warm. Uncle says I snore, but I've listened out for it and I've never heard it.",
			"set": "heard_food_snore",
			"choices_from": "menu",
		},
		"bye": {"text": ["Bye! Eat well.", "Bring the bowl back."]},
		"barred": {"text": "I'm not supposed to talk to you. Uncle's really upset. I'm quite upset."},
		"ashamed": {
			"text": "They walked right past me. I had a dream about somebody walking past me, and I thought, that's a nice dream.",
			"set": "food_tetsu_told",
			"choices_from": "menu",
		},
	},
}

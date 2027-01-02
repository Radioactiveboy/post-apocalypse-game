class_name WaterLines
extends RefCounted
## What Genzo Shimizu says over the counter at Nigori Mizu (NigoriMizu), and
## the people who come in (WaterEvents), in DialogueLibrary's format, which
## looks here for ids it doesn't have. The "do" actions starting "water_" go
## to NigoriMizu.dialogue_action(), and the flags are listed there.
## "event_water_..." flags last only as long as an event (AtriumEvents).

# --- People (AtriumEvent.spawn()) ----------------------------------------------------

const PARCHED := {
	"id": "water_parched", "name": "Hobb", "role": "Off-shift docker", "dialogue": "water_parched", "idle": "Idle",
	"face": {"seed": 4402, "race": "caucasian", "age": 0.72},
	"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "wdg_scruffy_beard"], "top": Color(0.62, 0.56, 0.5), "hair": Color(0.9, 0.86, 0.8), "height": 1.02, "build": 0.94},
	"voice": {"pitch": 98.0, "vowels": "aou", "rasp": 0.65, "rate": 0.8},
}
const INSPECTOR := {
	"id": "water_inspector", "name": "Teodor Lisle", "role": "Morami water auditor", "dialogue": "water_inspector", "idle": "Idle_Hands_Behind",
	"face": {"seed": 4519, "race": "caucasian", "age": 0.46},
	"look": {"outfit": ["toigo_male_suit_3", "shoes03"], "top": Color(0.9, 1.15, 1.1), "hair": Color(0.45, 0.4, 0.36), "height": 1.05, "build": 0.88, "gear": [["satchel", Color(0.1, 0.32, 0.26)]]},
	"voice": {"pitch": 128.0, "vowels": "eia", "rasp": 0.02, "rate": 1.0},
}
const DRINKER := {
	"id": "water_drinker", "name": "Pavo", "role": "Thirsty customer", "idle": "Idle_Hands_On_Hips",
	"face": {"seed": 4633, "race": "asian", "age": 0.35},
	"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02", "jujube_newsboy_cap"], "top": Color(0.75, 0.5, 0.38), "legs": Color(0.5, 0.48, 0.44), "hat": Color(0.45, 0.4, 0.36), "hair": Color(0.3, 0.27, 0.25), "height": 0.98, "build": 1.05},
	"voice": {"pitch": 124.0, "vowels": "aeo", "rasp": 0.2, "rate": 1.2},
}

# --- What gets said out loud -------------------------------------------------------------

const LINES := {
	"burst": ["Not the joint! NOT THE JOINT!", "The valve! Red wheel, on the wall! RED WHEEL!"],
	"burst_fixed": "Good hands! Good, wet hands! Here, the boiled stuff. You've earned it.",
	"burst_alone": ["Don't get up. I'll do it. It's only my back.", "There. That's a week's stock, that floor. ...Somebody find me a sponge and a bottle."],
	"red": ["Hm. That's not a good colour.", "It's rust! It's only rust! Probably rust! Iron's good for you!", "I can't sell that. Two on the counter, no charge. Tell nobody they were red."],
	"red_after": "There, see? Back to brown. Brown's how you know it's working.",
	"drinker_asks": "One of the cheap ones, Shimizu. The cloudy.",
	"drinker_warned": "It's all cloudy. You want it lucky or unlucky?",
	"drinker_down": "That's... that's actually not...",
	"drinker_sick": "Oh no.",
	"drinker_after": ["That'll be the minerals.", "You had a lucky one last week. It evens out."],
	"drinker_leaves": "Same time tomorrow, then.",
	"parched_asks": ["Shimizu. Just a cup. I'm good for it.", "You were good for it on Tuesday, Hobb.", "They docked me the whole shift. I've had nothing since the horn."],
	"parched_paid": "Ohh. Ohh, that's horrible. Thank you.",
	"parched_clean": "That's CLEAN. Where'd you... no. Don't tell me. Bless you.",
	"parched_nobody": ["...Oh, sit down, you old fool. Here. Don't tell anyone I did that.", "Nobody'd believe me."],
	"inspector_opens": ["Good day. Morami Corporation, water audit.", "Never heard of you.", "Four hundred litres a shift are leaving Dispensary Main 2, and not arriving anywhere.", "Evaporation. Terrible, this time of year.", "We are indoors, Mister Shimizu. We are all of us always indoors."],
	"inspector_asks": "You there. You look observant. A word?",
	"inspector_covered": ["Drips. I shall write down 'drips'.", "...You didn't have to do that. Take the big bottle. Take it before I change my mind."],
	"inspector_snitched": ["Behind the back room. Of course it is. We'll have that capped within the hour.", "You've finished me. You know that? For a handful of brass, you've finished me."],
	"inspector_leaves": "Nobody ever sees anything. It's a marvel this hive has a single working eye in it.",
}

const CONVERSATIONS := {
	"water_seller": {
		"openings": [
			{"if": "water_that_mask", "next": "that_mask"},
			{"if": "water_barred", "next": "barred"},
			{"if": "water_masked", "unless": "water_masked_told", "next": "masked"},
			{"if": "water_robbed", "unless": "water_told", "next": "burgled"},
			{"if": "water_forced", "unless": "water_told", "next": "forced"},
		],
		"start": {
			"text": "Thirsty? Of course you are, you're alive. One Kin for cloudy, two for less cloudy. Don't hold it up to the light, it only upsets people.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You came back! That's the best review I've ever had.", "Ah, still got your insides. Good. What'll it be?", "Welcome, welcome. Mind the floor, it's stock."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else?",
			"choices": [
				{"text": "Let's see the water.", "shop": "water"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What does the sign say?", "next": "sign"},
				{"text": "Where does it come from?", "next": "source", "unless": "water_cut"},
				{"text": "What's in the tanks?", "next": "tanks"},
				{"text": "Is it safe?", "next": "safe"},
				{"text": "What happened to Water Credits?", "next": "credits"},
				{"text": "I've read the stamp on your pipe.", "next": "stamp", "if": "water_saw_pipe", "unless": ["water_deal", "water_cut", "water_covered"]},
				{"text": "This is a robbery. Open the tin.", "next": "threat", "unless": "water_stuckup"},
				{"text": "I'll stay thirsty.", "next": "bye"},
			],
		},
		"who": {
			"text": "Genzo Shimizu. It means 'pure water', Shimizu. Clear spring water. I know. I know. I've heard every single one.",
			"intro": true,
			"choices_from": "menu",
		},
		"sign": {
			"text": "Nigori mizu. Cloudy water. My wife said nobody would buy from an honest sign. She's been wrong about that since we were married, and she's never let it bother her.",
			"choices_from": "menu",
		},
		"source": {
			"text": [
				"The cloudy? Gutters, baths, the drip off the Tree, whatever Fenn lets out of his machines. It's all been water before. It just needs reminding.",
				"The siphoned? It comes from a pipe. A pipe is a very common thing. Next question.",
			],
			"choices_from": "menu",
		},
		"tanks": {
			"text": "Number one, it settles. Number two, Unagi eats what didn't settle. He's an eel. He's staff. Number three, we look at it and we hope.",
			"choices_from": "menu",
		},
		"safe": {
			"text": "The tea's safe, I boil the tea. The siphoned's near enough. The cloudy... three bottles in four, you'd never know. The fourth, you'll know.",
			"choices_from": "menu",
		},
		"credits": {
			"text": "The old exchange? They sold you a paper that said you owned some water. I sell you some water. They went bust, I got the shutter. There's a lesson in that, but it's mostly about shutters.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Suit yourself. It's all going down the same drain.", "Come back when your tongue sticks.", "Mind the step. It isn't a step, it's a puddle."]},

		# Whose main it is.
		"stamp": {
			"text": "...Keep your voice DOWN. How would you have seen... never mind how. What is it you want?",
			"choices": [
				{"text": "A big bottle, and I never saw it.", "next": "stamp_paid", "set": "water_deal"},
				{"text": "Nothing. It's a very nice pipe.", "next": "stamp_kind", "set": "water_deal", "relation": {"heights_dwellers": 4}},
			],
		},
		"stamp_paid": {
			"text": "One. Once. And if a man in a green suit asks, it's drips. The whole hive is drips.",
			"give": {"water_jug": 1},
			"choices_from": "menu",
		},
		"stamp_kind": {
			"text": "It is, isn't it? Proper seamless. ...Here. Tea. The boiled stuff, from my own pot. You're all right, you are.",
			"give": {"barley_tea": 2},
			"choices_from": "menu",
		},

		# Sticking him up.
		"threat": {
			"text": "Is it? See this hose? The other end of it's the hot side of a main that does nine floors. I've never opened it all the way. I've always wondered.",
			"choices": [
				{"text": "Open the tin, old man.", "next": "hosed", "do": "water_hose"},
				{"text": "...Just the water, then.", "next": "backed_down"},
			],
		},
		"backed_down": {
			"text": "A wise head, and a dry one. One Kin or two?",
			"choices_from": "menu",
		},
		"hosed": {
			"text": "HA! Oh, that's better than I thought! That was a quarter turn! Look at you!",
			"choices": [
				{"text": "I'm wet. I'm not leaving. The tin.", "next": "emptied", "do": "water_stick_up"},
				{"text": "All right! I'm going!", "next": "out", "do": "water_bar"},
			],
		},
		"emptied": {
			"text": "...The pressure's gone. It does that. Take it. It's all there, a whole day of wet feet. I hope you're thirsty for the rest of your life.",
		},
		"out": {"text": "And don't drip on the curtain!"},

		# Afterwards.
		# Whoever it was had a mask on (Disguise).
		"that_mask": {
			"text": "Oh, it's the {water_mask}! Come back for the bucket, have you? I'd know that thing at the bottom of a tank. Forty-five Kin, or I find out if it floats.",
			"choices_from": "barred",
		},
		"masked": {
			"text": "Been done over, I have. By a {water_mask}. Stood just there, dripping on my drips. I said to it, I'll know you again. And I will, too. It's the face I'll know. Haven't a clue who was in it.",
			"set": "water_masked_told",
			"choices_from": "menu",
		},
		"barred": {
			"text": "Not you. I know that face, I've had a hose on it. Forty-five Kin for what you did, or you can go and lick a wall.",
			"choices": [
				{"text": "Forty-five Kin. We're square.", "next": "square", "do": "water_square", "cost": {"imperial_kin": 45}},
				{"text": "I'll try the wall.", "next": "barred_bye"},
			],
		},
		"square": {"text": "Hm. Wet, but it counts. All right. That's all down the drain, then. And I know what I do with things that go down the drain: I sell them back to you."},
		"barred_bye": {"text": "The one by the lifts is best. It's got minerals."},
		"burgled": {
			"text": "Robbed! In my own bed! I was in it! They came in the back, over my clappers like a cat, and I lay there and dreamt about herons. I've boarded it up. Used my forks.",
			"set": "water_told",
			"choices": [
				{"text": "Who steals water?", "next": "burgled_who"},
				{"text": "Sorry to hear it.", "next": "menu"},
			],
		},
		"burgled_who": {
			"text": "I do! That's what hurts!",
			"choices_from": "menu",
		},
		"forced": {
			"text": "Back door wide open this morning and not a bottle gone. Somebody broke in, looked at my water, and decided against it. I've never been so insulted. I've boarded it up.",
			"set": "water_told",
			"choices_from": "menu",
		},
	},

	# Hobb, who can't pay (WaterParched).
	"water_parched": {
		"start": {
			"text": "Don't mind me. Only, you wouldn't have one Kin, would you? One. I'd not ask. My tongue's stuck to my teeth.",
			"choices": [
				{"text": "Here. Get yourself a cup.", "next": "paid", "do": "water_event_paid", "cost": {"imperial_kin": 1}},
				{"text": "Have this instead. It's clean.", "next": "clean", "do": "water_event_clean", "cost": {"water": 1}},
				{"text": "You could work it off for him.", "next": "work", "do": "water_event_work"},
				{"text": "Can't help you.", "next": "no", "do": "water_event_no"},
			],
		},
		"paid": {"text": "You're a decent sort. Shimizu! One cloudy! From my friend here!"},
		"clean": {"text": "That's... you can see THROUGH it. You sure? You're sure. Oh, you beauty."},
		"work": {"text": "I could mop, I suppose. He's got a lot of floor to mop. ...I could mop! Shimizu! I could MOP!"},
		"no": {"text": "No. No, course not. Nobody's got one. That's how it works, isn't it?"},
	},

	# Morami's auditor, looking for a leak (WaterInspector).
	"water_inspector": {
		"start": {
			"text": "Teodor Lisle, Morami Corporation. Somebody on this concourse is drinking from our main, and I don't believe they've paid. There's forty Kin for whoever has seen a pipe that shouldn't be there.",
			"intro": true,
			"choices": [
				{"text": "It's behind his back room. It says MORAMI on it.", "next": "snitched", "do": "water_event_snitch", "if": "water_saw_pipe"},
				{"text": "Pipe? No. It's all drips in here.", "next": "covered", "do": "water_event_cover"},
				{"text": "I only came in for a drink.", "next": "shrugged", "do": "water_event_shrug"},
			],
		},
		"snitched": {"text": "Does it. How very obliging of it. Your money, as promised. The Corporation thanks you, and so do its shareholders, who will live to see it matter."},
		"covered": {"text": "Drips. Four hundred litres of drips. ...I see. You'll forgive me if I don't try the water."},
		"shrugged": {"text": "You came in HERE for a drink. Then I'm afraid you have my sympathy, and nothing else."},
	},
}

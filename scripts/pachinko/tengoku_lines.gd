class_name TengokuLines
extends RefCounted
## Who's sat in Tengoku, and what they and Banri say, in DialogueLibrary's
## format (which looks here for ids it doesn't have). The "do" actions are
## TengokuParlour.dialogue_action()'s. {loose} is the number of the machine
## that's been set kindest today (Tengoku.loosest()).

## The people at the machines (Punter).
const REGULARS: Array[Dictionary] = [
	{
		# He was here before the paint dried.
		"id": "hachi", "name": "Old Hachi", "role": "Regular at No. 8", "dialogue": "pachinko_hachi", "machine": 8,
		"face": {"seed": 83, "race": "asian", "age": 0.9},
		"look": {
			"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03", "jujube_newsboy_cap"],
			"hair": Color(2.2, 2.4, 2.7), "top": Color(1.0, 0.84, 0.6), "legs": Color(0.8, 0.76, 0.7), "hat": Color(0.42, 0.36, 0.28),
			"height": 0.91, "build": 0.86,
		},
		"voice": {"pitch": 112.0, "vowels": "aoe", "rasp": 0.45, "rate": 0.8, "wobble": 0.5},
		"lines": ["There she goes... no.", "Steady. Steady. Let it breathe.", "Forty-one. It wants forty-one today.", "Eight. Eight's a good number.", "I felt that one.", "Down the left. Down the LEFT."],
	},
	{
		# Straight off nights, and straight in here.
		"id": "teague", "name": "Teague", "role": "Foundry hand", "dialogue": "pachinko_teague", "machine": 15,
		"face": {"seed": 27, "race": "caucasian", "age": 0.42},
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male"],
			"hair": Color(0.45, 0.3, 0.2), "top": Color(0.62, 0.45, 0.3), "legs": Color(0.6, 0.45, 0.32),
			"height": 1.02, "build": 1.14,
			"gear": [["headband", Color(0.62, 0.5, 0.35)]],
		},
		"voice": {"pitch": 104.0, "vowels": "aou", "rasp": 0.3, "rate": 1.05},
		"lines": ["Last tray. This is the last tray.", "Come ON, you purple swine.", "One in a hundred and twenty. I've had two hundred.", "It's due. It's owed.", "I heard it thunder. Did you hear it?", "Rent's not till Thirdday."],
	},
	{
		# Only once the shutters are down: he's missed the last lift on purpose.
		"id": "night_clerk", "name": "Mr Isobe", "role": "A man in a good suit", "dialogue": "pachinko_clerk", "machine": 17, "night_only": true,
		"face": {"seed": 66, "race": "asian", "age": 0.45},
		"look": {
			"outfit": ["toigo_male_suit_3", "shoes03"],
			"hair": Color(0.2, 0.19, 0.2), "top": Color(0.3, 0.32, 0.4), "legs": Color(0.28, 0.3, 0.36),
			"height": 0.97, "build": 0.92,
		},
		"voice": {"pitch": 126.0, "vowels": "eia", "rasp": 0.05, "rate": 0.95},
		"lines": ["Statistically, soon.", "I'm in a meeting. If anyone asks.", "Remarkable machine. Quite broken.", "They think I'm on forty."],
	},
]

## What the minder says to nobody much (TengokuMinder), and to anyone going by
## with a heavy tray.
const MINDER_IDLE: Array[String] = ["In or out. In's better.", "Forty-one lamps. Or forty.", "No thumping the glass.", "Eyes on your own tray.", "Nobody's robbed it yet. That's me, that is."]
const MINDER_FLUSH: Array[String] = ["Doing well. I'm standing here. Relax.", "That's a lot of balls, that.", "Nobody'll touch you on this step."]
## The same from Shim, who has the small hours.
const RELIEF_IDLE: Array[String] = ["Left foot first. Over the step. Left.", "Number four's looking at me.", "Don't whistle.", "It's always quiet just before. Before what, though."]
const RELIEF_FLUSH: Array[String] = ["Don't count them out here. They hear you.", "That's a good tray. Say nothing.", "Go straight home. Not under any ladders."]

const BARKS := {
	"pachinko_manager": ["Heaven's open! Heaven never shuts!", "Trays of a hundred! Ten Kin!", "Gently with the glass, please.", "Congratulations, number twelve! Everyone look at number twelve!"],
}

const CONVERSATIONS := {
	"pachinko_manager": {
		"start": {
			"text": "Welcome, welcome to Tengoku! It means heaven. Ten Kin a tray, a hundred balls a tray, and nobody has ever left here poorer than they felt. Sit anywhere. Not there. Anywhere else.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back in heaven! Sit, sit. The machines have been asking after you.", "Ah, a friend of the house. Every friend of the house is a friend of the house.", "You look lucky. I say that to everyone, but I look at them differently."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "And what else can heaven do for you?",
			"choices": [
				{"text": "Balls, or prizes.", "do": "tengoku_counter"},
				{"text": "Who are you?", "next": "who"},
				{"text": "How do I play?", "next": "play"},
				{"text": "What's a Heaven plaque for?", "next": "plaque"},
				{"text": "Where did you get the machines?", "next": "machines"},
				{"text": "Who burnt the last place down?", "next": "fire", "unless": "tengoku_fire"},
				{"text": "You said it was the wiring.", "next": "fire_again", "if": "tengoku_fire", "unless": "tengoku_fire_twice"},
				{"text": "Which was it, wiring or a cat?", "next": "fire_last", "if": "tengoku_fire_twice"},
				{"text": "Who sent the flowers?", "next": "flowers"},
				{"text": "Who's the big one on your step?", "next": "minder", "unless": "tengoku_minder_dead"},
				{"text": "What happened to your doorman?", "next": "minder_dead", "if": "tengoku_minder_dead"},
				{"text": "What about curfew?", "next": "curfew"},
				{"text": "What's wrong with No. 4?", "next": "four"},
				{"text": "Good luck to you.", "next": "bye"},
			],
		},
		"who": {
			"text": "Banri. Only Banri. I manage. The owner's away, and will continue to be. Forgive me if I don't shake hands. The gloves are a thing with the brass polish.",
			"intro": true,
			"choices_from": "menu",
		},
		"play": {
			"text": "You turn the dial, the balls go up, the balls come down, and God has nothing to do with it. Find where they fall for the little pocket in the middle. That turns the reels. Three alike, and you turn the dial right up and don't stop until the music does. The red ones are kind, the purple ones are not.",
			"choices_from": "menu",
		},
		"machines": {
			"text": "Dagbore built them. For the welfare halls, back when hands had welfare. A man who's lost his week's wages by Secondday signs on again by Thirdday, that was the sum of it, and it was a very good sum. They shut the halls and left these in the wet. The balls are out of ore haulers. Bearings. So be proud: you're playing with industry.",
			"choices_from": "menu",
		},
		"plaque": {
			"text": "It's a keepsake. No cash value. We're a prize house, gambling for Kin would be against a very long list of ordinances. Now, some of our guests do like to take their plaque for a walk. Down the alley, along the service corridor, get a little air. They come back without it, in a lovely mood. I couldn't tell you why. I really couldn't, you understand.",
			"set": "tengoku_hatch_told",
			"choices_from": "menu",
		},
		"fire": {
			"text": "Oh, before my time. Augmetic repairs, wasn't it? All those little motors. Wiring, I'm told. It's always wiring. We kept the ceiling at that end as it was. Out of respect. And the price of ceilings.",
			"set": "tengoku_fire",
			"choices_from": "menu",
		},
		"fire_again": {
			"text": "Did I? A cat, I should have said. It had a cat, and the cat had a heater. Very sad. The cat's fine. The cat does very well for itself.",
			"set": "tengoku_fire_twice",
			"choices_from": "menu",
		},
		"fire_last": {
			"text": ["What fire?", "The cat was an electrician. May we talk about something cheerful? Number nine paid out this morning. People wept.", "It was a warm night, and then it was warmer. That's all anybody saw, and I'd know, I asked every one of them."],
			"choices_from": "menu",
		},
		"flowers": {
			"text": "The Kronos Kings, on our opening day. So thoughtful. They send somebody to water them, every seventh day, and he's never once brought any water. He goes away with something, though. It's a sort of tax on the scent.",
			"choices_from": "menu",
		},
		"minder": {
			"text": "Bench. He comes with the flowers. There's a second in the small hours, Shim, who touches the doorframe on his way past. I didn't order them, one doesn't, they were simply there one morning, like damp. I will say we've had no trouble since. We'd had none before, but Bench is very proud of it.",
			"choices_from": "menu",
		},
		"minder_dead": {
			"text": "He's between engagements. I've written to the Kings for another. They'll be upset, and then they'll be more expensive. If you should meet whoever did it, tell them I'm not cross. Tell them I'm itemising.",
			"choices_from": "menu",
		},
		"curfew": {
			"text": "Curfew says go indoors. You're indoors! Goro shuts his bar, Ozzo shuts his pot, and heaven stays exactly as it is. Come and be loud with us. Only don't stand on the step looking out. It upsets the ones looking in.",
			"choices_from": "menu",
		},
		"four": {
			"text": "Four's an unlucky number. It sounds like the word for something else. We did open it, the first morning. One man, one tray. We don't open it now.",
			"choices_from": "menu",
		},
		"bye": {
			"text": ["May it fall your way.", "Heaven's always open. Do wipe your feet on the way out.", "Go gently. Come back quickly."],
		},
	},
	# Shim: the small hours and the morning on Tengoku's step.
	"pachinko_minder_relief": {
		"start": {
			"text": "Left foot. You came in on your left foot, didn't you? Good. You can stay.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Left foot?", "You again. Was that lucky last time, or not?", "Shh. I'm on four hundred and six."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Go on, then. Not too many. Not four.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What's the ball for?", "next": "ball"},
				{"text": "Do you believe in luck?", "next": "luck"},
				{"text": "What's Bench like?", "next": "bench", "unless": "tengoku_minder_dead"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "Good luck.", "next": "bye"},
			],
		},
		"who": {
			"text": "Shim. Thin bit of metal, you put it in where there's a gap. There was a gap between two in the morning and Bench.",
			"intro": true,
			"choices_from": "menu",
		},
		"ball": {
			"text": "Came out of number nine the day it paid. I picked it up and I've not lost a fight since. I've not had one either. That's how good it is.",
			"choices_from": "menu",
		},
		"luck": {
			"text": "No. Believing in it's unlucky.",
			"choices_from": "menu",
		},
		"bench": {
			"text": "He counts the lamps. Every shift. If I told him one goes out at three and comes back at five, he'd never sleep again. So I carry that by myself.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief} takes the step at {relief_at}. I don't say goodbye. You never say goodbye on a doorstep.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Don't say it OUT LOUD.", "Left foot on the way out and all.", "Mind the cracks."]},
	},
	# Whichever of them is upstairs, sat down (KingsCrew).
	"pachinko_minder_resting": {
		"start": {"text": ["Off shift. Heaven's downstairs. You go past the noodles.", "I'm sat down. It's all still going round, though. Little lights."]},
		"again": {"text": ["Did number nine pay? Don't tell me.", "Still sat. Still open, down there. It's always open."]},
	},

	"pachinko_minder": {
		"start": {
			"text": "Welcome to heaven. No thumping the glass, no magnets, no robbing the old feller. That's the lot. I had it written on my hand.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. Winning?", "Still open. It's always open. I've checked.", "Mind the step. I'm on it."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What are the Kings doing here?", "next": "job"},
				{"text": "What's the wrench for?", "next": "wrench"},
				{"text": "Do you ever play?", "next": "play"},
				{"text": "Do you get much trouble?", "next": "trouble"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "Where can I sell a plaque?", "next": "hatch"},
				{"text": "I'm one of yours, you know.", "next": "rep", "if": "kings_rep"},
				{"text": "Carry on.", "next": "bye"},
			],
		},
		"who": {
			"text": "Bench. It's what I press. There was a bench at the gym and I pressed that and all, with a man on it.",
			"intro": true,
			"choices_from": "menu",
		},
		"job": {
			"text": "Protection. Banri gives us a bit, and nothing happens to the place. It burnt down before, see. That was before the protection. So it works.",
			"choices_from": "menu",
		},
		"wrench": {
			"text": "This is Refund. People come out and say they want one. So I show them, and it turns out they don't.",
			"choices_from": "menu",
		},
		"play": {
			"text": "Not allowed. I had a go on number four, opening day. It took my tray, so I gave it a tap. He says it's an unlucky number. It was unlucky for the machine.",
			"choices_from": "menu",
		},
		"trouble": {
			"text": "Lads come sniffing when somebody's been singing on the way out. They don't get past me. You come off a big win with somebody behind you, you stand here. I don't charge. Banri does, probably.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief} comes down at {relief_at}. I go up and lie on something. Then I hear the music all night anyway, so I don't know why I bother going.",
			"choices_from": "menu",
		},
		"hatch": {
			"text": "I don't know anything about a hatch. It's round the back, down the service corridor, and I don't know anything about it. I've been told to say that.",
			"set": "tengoku_hatch_told",
			"choices_from": "menu",
		},
		"rep": {
			"text": "Yeah, they said. You're skinny for it. Hand round the back knows you, it only keeps a twentieth. Eat something.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Good luck. Somebody has to.", "Go on, then.", "Don't sing on the way home."]},
	},
	"pachinko_hachi": {
		"start": {
			"text": "Don't stand on my left. That's the side it drops. There. What do you want? I'm listening. My ears aren't doing anything.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["You again. Left side. Off it.", "Talk, talk. I can hear you and it both.", "Hm. You've still got both your sleeves. You're not trying."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Well?",
			"choices": [
				{"text": "Which machine's good today?", "next": "tip"},
				{"text": "Who are you?", "next": "who"},
				{"text": "What's the trick to it?", "next": "trick"},
				{"text": "Have you ever won?", "next": "won"},
				{"text": "What do you know about the fire?", "next": "fire"},
				{"text": "I'll get off your left.", "next": "bye"},
			],
		},
		"who": {
			"text": "Hachi. It means eight. Eleven years I sat at number eight in the Dragon Palace, up on nineteen, till they shut it. Then this place opens and there's a number eight, empty, waiting. I brought my own cushion.",
			"intro": true,
			"choices_from": "menu",
		},
		"tip": {
			"text": ["He goes round first thing with that little hammer. Tink, tink. You count the tinks and you watch his elbow. Number {loose}. The two pins over the middle pocket are as wide as a barn. Till tomorrow.", "{loose}. Don't shout it. Number {loose}. He opened it up this morning and he looked sorry about it."],
			"choices_from": "menu",
		},
		"trick": {
			"text": "The dial. Everyone turns it up like they're angry with it. Forty or so. Every machine's own spring is its own spring, so you nudge it a hair, and watch, and nudge it. Balls want to come down the left and roll in along the pins. When it goes mad, then you turn it up. Then you can be angry.",
			"choices_from": "menu",
		},
		"won": {
			"text": "I win every day. I lose every day too, but later. You want to go home when you've only done the one. I've read about people who do.",
			"choices_from": "menu",
		},
		"fire": {
			"text": "I know that he smelled of smoke at the interview. I came to ask about a seat, he came to ask about a lease. Before the fire, that was. The day before. Now hush, it's thinking.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Hm.", "Shut the door. There isn't one? Then don't."]},
	},
	"pachinko_teague": {
		"start": {
			"text": "Not now, it's hot. It's about to go. It's been about to go since shift end. What?",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still here. It's a different tray, though.", "Don't tell me what time it is."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Quick. I'm working.",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Shouldn't you be asleep?", "next": "sleep"},
				{"text": "Why the purple one?", "next": "purple"},
				{"text": "Where do I turn a plaque into Kin?", "next": "hatch"},
				{"text": "Go home.", "next": "bye"},
			],
		},
		"who": {
			"text": "Teague. I pour slab for Dagbore, nights. Twelve hours watching metal go in a hole, and then I come in here to relax.",
			"intro": true,
			"choices_from": "menu",
		},
		"sleep": {
			"text": "I'll sleep when it thunders. You've not heard it, have you? Six rounds. The whole place stops. Some feller had it on opening week, walked out of here with three gold ones up his jumper, and he sang. All the way down the corridor. You could hear him stop.",
			"choices_from": "menu",
		},
		"purple": {
			"text": "Red ones pay you your bus fare. The fish'll buy you dinner. Raijin buys you out. That's the sum. Nobody ever got out of Dagbore on a paper crane.",
			"choices_from": "menu",
		},
		"hatch": {
			"text": "Round the back. Out the front, down the alley by the shut units, and along the service corridor till there's a red lantern and a hole in the wall. Don't say hello. Put it in the hand. A fifth goes in the tin for the Kings, unless you're one of theirs, and don't count it in front of the hand. It takes that personally.",
			"set": "tengoku_hatch_told",
			"choices_from": "menu",
		},
		"bye": {"text": ["After this tray.", "Yeah. Yeah. Next one."]},
	},
	"pachinko_clerk": {
		"start": {
			"text": "Good evening. I'm not here, and I'd be obliged if you weren't either. Is it still curfew? Good. Then I can't possibly leave.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Ah. My fellow absentee.", "You didn't see me yesterday, and you're doing it again very well today."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Was there something?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "Why here?", "next": "why"},
				{"text": "Can these things be beaten?", "next": "odds"},
				{"text": "I never saw you.", "next": "bye"},
			],
		},
		"who": {
			"text": "Isobe. Accounts, Morami Corporation, forty-first floor. I work out how long people have left, and what it would cost them to have a little more. One does need a hobby.",
			"intro": true,
			"choices_from": "menu",
		},
		"why": {
			"text": "Upstairs everything's clean and nothing makes a noise. I sat at my desk one night and could hear myself being careful. So now and then I miss the last lift, and I come down here and nobody's careful at all.",
			"choices_from": "menu",
		},
		"odds": {
			"text": "I've done the sums, naturally. On an average machine, played well, ninety-six balls back for every hundred. On the day's best, a shade over a hundred and three. The old gentleman at eight knows which that is. I asked how. He said, \"tink.\"",
			"choices_from": "menu",
		},
		"bye": {"text": ["Much obliged.", "Likewise, I'm sure."]},
	},
}

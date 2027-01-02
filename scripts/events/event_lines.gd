class_name EventLines
extends RefCounted
## Everybody who turns up in the atrium's random events (scripts/events), and
## what they say. People are specs for AtriumEvent.spawn() (as NpcCast's), the
## fighters for StreetFighter (as Occupant.KINDS, plus "id" and "faction").
##
## CONVERSATIONS are DialogueLibrary's kind. A choice's "do" of "event_x"
## reaches the event going on as on_action("x").

# --- People ----------------------------------------------------------------------

const PICKPOCKET := {
	"id": "pickpocket", "name": "Nib", "role": "Passer-by", "idle": "Idle_Check_Watch",
	"face": {"seed": 9107, "race": "caucasian", "age": 0.2},
	"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02", "jujube_newsboy_cap"], "top": Color(0.42, 0.42, 0.46), "legs": Color(0.5, 0.46, 0.4), "hat": Color(0.4, 0.38, 0.36), "hair": Color(0.5, 0.4, 0.3), "height": 0.95, "build": 0.88},
	"voice": {"pitch": 158.0, "vowels": "eia", "rasp": 0.15, "rate": 1.45},
}
const ROBBER := {
	"id": "robber", "name": "Slate", "role": "Customer", "idle": "Idle_Check_Watch",
	"face": {"seed": 9211, "race": "african", "age": 0.35},
	"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02"], "top": Color(0.3, 0.34, 0.3), "legs": Color(0.42, 0.4, 0.38), "hair": Color(0.3, 0.27, 0.25), "height": 1.0, "build": 0.95, "gear": [["hood_wrap", Color(0.24, 0.23, 0.22)]]},
	"voice": {"pitch": 118.0, "vowels": "aei", "rasp": 0.35, "rate": 1.25},
}
const SHOPPER := {
	"id": "shopper", "name": "Pell", "role": "Late shopper", "idle": "Idle",
	"face": {"seed": 9318, "race": "asian", "age": 0.6},
	"look": {"outfit": ["male_casualsuit01", "shoes03"], "top": Color(0.62, 0.55, 0.42), "hair": Color(0.5, 0.47, 0.44), "height": 0.95, "build": 0.95},
	"voice": {"pitch": 126.0, "vowels": "eoa", "rasp": 0.1, "rate": 1.1},
}
const BOOKIE := {
	"id": "bookie", "name": "Ambrose", "role": "Bookmaker", "dialogue": "event_bookie", "idle": "Idle_Hands_On_Hips",
	"face": {"seed": 9425, "race": "caucasian", "age": 0.66},
	"look": {"outfit": ["male_casualsuit05", "shoes03", "fedora01", "rehmanpolanski_moustache_viking"], "hat": Color(0.5, 0.34, 0.28), "hair": Color(0.7, 0.66, 0.62), "height": 0.96, "build": 1.1},
	"voice": {"pitch": 112.0, "vowels": "aoi", "rasp": 0.4, "rate": 1.5},
}
const PREACHER := {
	"id": "preacher", "name": "Malk", "role": "Street preacher", "dialogue": "event_preacher", "idle": "Idle_Talk",
	"face": {"seed": 9533, "race": "caucasian", "age": 0.8, "skin": "old_bearded"},
	"look": {"outfit": ["donitz_monk_robe", "donitz_monk_robe_hood_down", "shoes03", "rehmanpolanski_beard_viking"], "top": Color(0.62, 0.2, 0.16), "hair": Color(1.4, 1.35, 1.3), "height": 1.04, "build": 0.9},
	"voice": {"pitch": 96.0, "vowels": "aou", "rasp": 0.4, "rate": 1.05, "wobble": 0.4},
}
const BUSKER := {
	"id": "busker", "name": "Lode", "role": "Busker", "dialogue": "event_busker", "idle": "Idle",
	"face": {"seed": 9646, "race": "african", "age": 0.7},
	"look": {"outfit": ["male_casualsuit03", "toigo_ankle_boots_male", "jujube_newsboy_cap"], "top": Color(0.45, 0.4, 0.5), "hat": Color(0.35, 0.3, 0.36), "hair": Color(0.8, 0.78, 0.75), "height": 1.0, "build": 0.95, "gear": [["scarf", Color(0.5, 0.3, 0.12)]]},
	"voice": {"pitch": 104.0, "vowels": "oua", "rasp": 0.3, "rate": 0.9},
}
const CHILD := {
	"id": "child", "name": "Wick", "role": "Lost child", "dialogue": "event_child", "idle": "Idle",
	"face": {"seed": 9750, "race": "caucasian", "age": 0.0},
	"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02", "aethelraed_unraed_cloche_hat"], "top": Color(1.0, 0.8, 0.3), "legs": Color(0.5, 0.5, 0.6), "hat": Color(0.9, 0.35, 0.25), "height": 0.64, "build": 0.7},
	"voice": {"pitch": 285.0, "vowels": "eia", "rasp": 0.0, "rate": 1.25, "wobble": 0.6},
}
const PARENT := {
	"id": "parent", "name": "Sorrel", "role": "Worried parent", "idle": "Idle_Check_Watch",
	"face": {"seed": 9861, "race": "caucasian", "age": 0.42},
	"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male"], "top": Color(1.0, 0.8, 0.3), "hair": Color(0.75, 0.5, 0.35), "height": 0.98, "build": 0.95, "gear": [["scarf", Color(0.75, 0.2, 0.15)]]},
	"voice": {"pitch": 165.0, "vowels": "eao", "rasp": 0.1, "rate": 1.2},
}
const COURIER := {
	"id": "courier", "name": "Dash", "role": "Courier", "dialogue": "event_courier", "idle": "Idle_Check_Watch",
	"face": {"seed": 9972, "race": "asian", "age": 0.22},
	"look": {"outfit": ["male_worksuit01", "shoes02", "jujube_newsboy_cap"], "top": Color(0.55, 0.75, 1.0), "hat": Color(0.4, 0.55, 0.8), "hair": Color(0.3, 0.27, 0.25), "height": 0.98, "build": 0.9, "gear": [["satchel", Color(0.4, 0.26, 0.14)]]},
	"voice": {"pitch": 150.0, "vowels": "aei", "rasp": 0.05, "rate": 1.6},
}

# --- Fighters --------------------------------------------------------------------

const THUG := {
	"id": "skiv", "faction": "local_thugs", "name": "Skiv", "role": "Shakedown artist",
	"look": {"outfit": ["toigo_fisherman_sweater", "joggers", "trainers", "ball_cap"], "top": Color(0.42, 0.24, 0.2), "legs": Color(0.32, 0.32, 0.36), "hat": Color(0.3, 0.3, 0.34), "boots": Color(0.7, 0.68, 0.64), "bald": true, "height": 1.02, "build": 1.12},
	"face": {"seed": 8810, "race": "caucasian", "age": 0.35, "skin": "tattooed"},
	"voice": {"pitch": 110.0, "vowels": "aei", "rasp": 0.5, "rate": 1.1},
	"temper": "fight", "level": 2, "health": 0.8, "damage": 0.7, "speed": 3.6, "cooldown": Vector2(0.9, 1.8), "combo": 0.35,
	"examine": "A knitted jumper stiff with something that isn't soup. He keeps cracking the same knuckle.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["Wrong business to stick your nose in.", "Should've kept walking!", "Hold him still!"],
		"hurt": ["Agh!", "You're dead!", "My nose!"],
		"win": ["Anyone else feeling brave?", "And that's the price of an opinion."],
		"yield": ["All right! ALL RIGHT! We're going!", "He's mental! Leg it!"],
	},
}
const THUG_MATE := {
	"id": "mott", "faction": "local_thugs", "name": "Mott", "role": "Shakedown artist",
	"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "toigo_ankle_boots_male", "wdg_scruffy_beard"], "top": Color(0.3, 0.3, 0.34), "legs": Color(0.4, 0.36, 0.32), "hair": Color(0.4, 0.3, 0.24), "height": 1.0, "build": 1.0},
	"face": {"seed": 8821, "race": "asian", "age": 0.4},
	"voice": {"pitch": 128.0, "vowels": "eiu", "rasp": 0.35, "rate": 1.2},
	"temper": "fight", "level": 1, "health": 0.75, "damage": 0.65, "speed": 3.4, "cooldown": Vector2(1.1, 2.2), "combo": 0.2,
	"examine": "The other one's mate. Laughs half a second after he does.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["Yeah! What he said!", "Get him, Skiv!"],
		"hurt": ["Ow! Ow!", "Skiv! He hit me!"],
		"win": ["Ha! Did you see that?", "Not so clever now."],
		"yield": ["I don't even like him! I'm off!", "Enough! I bruise easy!"],
	},
}
const KING := {
	"id": "tusk", "faction": "kronos_kings", "name": "Tusk", "role": "Kronos King",
	"look": {"outfit": ["gym_stringer", "gym_trunks", "trainers", "learning_mma_fighting_gloves"], "prints": {"gym_stringer": "crown", "gym_trunks": "stripes"}, "top": Color(0.15, 0.15, 0.16), "legs": Color(0.6, 0.09, 0.075), "bald": true, "wraps": Color(0.8, 0.25, 0.2), "height": 1.08, "build": 1.25, "gear": [["pauldron", Color(0.8, 0.12, 0.1)]]},
	"face": {"seed": 8932, "race": "caucasian", "age": 0.38, "skin": "face_tattoos"},
	"voice": {"pitch": 86.0, "vowels": "aou", "rasp": 0.5, "rate": 0.95},
	"temper": "fight", "level": 4, "health": 0.85, "damage": 0.85, "speed": 3.0, "cooldown": Vector2(0.9, 1.8), "combo": 0.4,
	"examine": "Neck like a coolant pipe. He's rolling his shoulders and smiling at nobody.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["KINGS!", "Come and get your medicine!", "Is that it?"],
		"hurt": ["Hah!", "Tickles.", "Gnh!"],
		"win": ["KINGS! Say it! KINGS!", "Put that on your timesheet."],
		"yield": ["Off! Get off! Fine!", "I slipped. You all saw me slip."],
	},
}
const LOADER := {
	"id": "corrigan", "faction": "heights_dwellers", "name": "Corrigan", "role": "Dock loader",
	"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short", "wdg_scruffy_beard"], "top": Color(0.9, 0.7, 0.45), "hair": Color(0.6, 0.35, 0.22), "height": 1.05, "build": 1.2},
	"face": {"seed": 8943, "race": "caucasian", "age": 0.45},
	"voice": {"pitch": 92.0, "vowels": "aoe", "rasp": 0.35, "rate": 0.95},
	"temper": "fight", "level": 4, "health": 0.85, "damage": 0.85, "speed": 3.0, "cooldown": Vector2(0.9, 1.8), "combo": 0.4,
	"examine": "A Dock 7 loader with his sleeves up. He's handed his lunch tin to somebody in the crowd.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["For the Dock!", "Come on then, muscle!", "I lift worse than you before breakfast!"],
		"hurt": ["Oof!", "That's my working side!", "Hah!"],
		"win": ["Dock Seven! DOCK SEVEN!", "Who's got my lunch?"],
		"yield": ["Enough! I'm on shift in an hour!", "Yours! It's yours! Mind the ribs!"],
	},
}
const COLLECTOR := {
	"id": "rusk", "faction": "kronos_kings", "name": "Rusk", "role": "Kings' collector", "dialogue": "event_collector",
	"look": {"outfit": ["sweatshirt", "joggers", "trainers"], "prints": {"sweatshirt": "stripes", "joggers": "stripes"}, "top": Color(0.6, 0.09, 0.075), "legs": Color(0.6, 0.09, 0.075), "hair": Color(0.3, 0.28, 0.26), "bald": true, "height": 1.1, "build": 1.3, "gear": [["headband", Color(1.0, 0.96, 0.88)]]},
	"face": {"seed": 7820, "race": "caucasian", "age": 0.42, "skin": "face_tattoos"},
	"voice": {"pitch": 84.0, "vowels": "aou", "rasp": 0.5, "rate": 0.85},
	"temper": "fight", "level": 5, "health": 0.9, "damage": 0.85, "speed": 3.0, "cooldown": Vector2(0.9, 1.7), "combo": 0.45,
	"examine": "A Kronos King with a ledger. The ledger looks tiny in his hand. He's licking a pencil.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["I'm writing this DOWN.", "That's a fine. That's a big fine.", "Dreg! Earn your keep!"],
		"hurt": ["My ledger!", "Hnh!", "That's going in the book!"],
		"win": ["Paid in full.", "Put him down as late."],
		"yield": ["Right! Right. This week's free. THIS week.", "Dreg, we're leaving. Pick up my pencil."],
	},
}
const MUSCLE := {
	"id": "dreg", "faction": "kronos_kings", "name": "Dreg", "role": "Kings' muscle",
	"look": {"outfit": ["cutoff_sweatshirt", "joggers", "trainers", "scrap_helm", "learning_mma_fighting_gloves"], "prints": {"cutoff_sweatshirt": "crown", "scrap_helm": "stripe"}, "top": Color(0.3, 0.3, 0.32), "legs": Color(0.15, 0.15, 0.16), "hair": Color(0.4, 0.3, 0.2), "wraps": Color(0.8, 0.25, 0.2), "height": 1.06, "build": 1.28},
	"face": {"seed": 7831, "race": "african", "age": 0.3, "skin": "tattooed"},
	"voice": {"pitch": 78.0, "vowels": "ou", "rasp": 0.45, "rate": 0.75},
	"temper": "fight", "level": 4, "health": 0.85, "damage": 0.8, "speed": 3.0, "cooldown": Vector2(1.1, 2.0), "combo": 0.3,
	"examine": "He's here in case the ledger isn't enough. He's looking at the breakables.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["Finally.", "Raaah!"], "hurt": ["Hm.", "Ow."],
		"win": ["Done, boss.", "Easy."], "yield": ["Boss? I'm hurt, boss.", "No more. No more."],
	},
}
const MUGGER := {
	"id": "mugger", "faction": "local_thugs", "name": "Creel", "role": "Shape in the dark",
	"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02"], "top": Color(0.16, 0.16, 0.18), "legs": Color(0.2, 0.2, 0.22), "hair": Color(0.25, 0.2, 0.15), "height": 1.0, "build": 0.98, "gear": [["hood_wrap", Color(0.12, 0.12, 0.13)], ["goggles", Color(0.15, 0.3, 0.15)]]},
	"face": {"seed": 8654, "race": "caucasian", "age": 0.3},
	"voice": {"pitch": 124.0, "vowels": "eia", "rasp": 0.5, "rate": 1.2},
	"temper": "fight", "level": 2, "health": 0.8, "damage": 0.75, "speed": 3.8, "cooldown": Vector2(0.8, 1.6), "combo": 0.4,
	"examine": "Dark hood, dark clothes, and goggles that aren't for show. He's done this in the dark before.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["Lights are out. Nobody sees nothing.", "Pockets. Now.", "Shh, shh, shh."],
		"hurt": ["Agh! He's got a light!", "Gnh!"],
		"win": ["Night night."],
		"yield": ["All right! Not worth it!", "You can SEE me?"],
	},
}

const HIGHWAYMAN := {
	"id": "vex", "faction": "local_thugs", "name": "Vex", "role": "Curfew mugger",
	"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "toigo_ankle_boots_male"], "top": Color(0.2, 0.22, 0.2), "legs": Color(0.24, 0.22, 0.22), "bald": true, "height": 1.04, "build": 1.08, "gear": [["scarf", Color(0.16, 0.2, 0.15)]]},
	"face": {"seed": 8702, "race": "caucasian", "age": 0.4, "skin": "tattooed"},
	"voice": {"pitch": 100.0, "vowels": "aei", "rasp": 0.55, "rate": 1.0},
	"temper": "fight", "level": 3, "health": 0.8, "damage": 0.75, "speed": 3.6, "cooldown": Vector2(0.9, 1.7), "combo": 0.4,
	"examine": "He's smiling, and he's stood where the lamp doesn't reach.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["Hold still, this is the easy part!", "Hobb! Round the back of him!", "Should've paid!"],
		"hurt": ["Agh!", "He's a biter!", "That's my good eye!"],
		"win": ["Go through his pockets. Mind the blood.", "Curfew's a dangerous time to be out."],
		"yield": ["Enough! Keep your money!", "Hobb! HOBB! We're off!"],
	},
}
const HIGHWAYMAN_MATE := {
	"id": "hobb", "faction": "local_thugs", "name": "Hobb", "role": "Curfew mugger",
	"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02"], "top": Color(0.3, 0.2, 0.17), "legs": Color(0.26, 0.27, 0.24), "hair": Color(0.3, 0.24, 0.18), "height": 0.98, "build": 0.95, "gear": [["hood_wrap", Color(0.2, 0.17, 0.14)]]},
	"face": {"seed": 8713, "race": "african", "age": 0.25},
	"voice": {"pitch": 136.0, "vowels": "eiu", "rasp": 0.3, "rate": 1.3},
	"temper": "fight", "level": 2, "health": 0.75, "damage": 0.65, "speed": 3.8, "cooldown": Vector2(1.1, 2.1), "combo": 0.25,
	"examine": "He's the one behind you. There's always one behind you.",
	"body": "", "loot": {}, "wear": {}, "bribe": 0,
	"lines": {
		"fight": ["I've got him! I've got him!", "Mind my hood!"],
		"hurt": ["Ow! Vex!", "Not the face!"],
		"win": ["Did we do it? We did it!"],
		"yield": ["I've not got him! I've not got him!", "I only do the standing behind!"],
	},
}

# --- Said out loud -----------------------------------------------------------------

const LINES := {
	"pickpocket_seen": ["Oi! That one's had your pocket!", "Thief! Him, there! The cap!", "Check your Kin, friend. Then run."],
	"pickpocket_run": ["Sorry! Not sorry!", "Cheers for that!", "Too slow!"],
	"thief_caught": ["Ow! All right! All right!", "Get off! You've got me!", "Mind the arm! That's my good arm!"],
	"thief_away": ["Ha! Better luck next cycle!"],
	"stop_thief": ["THIEF! Stop him! That's my TAKINGS!", "He's got the bag! Somebody STOP him!"],
	"robbery_crowd": ["He went that way!", "Trip him up!", "Not my problem. Not my problem."],
	"victim": ["I've only got what I've got, lads...", "Please. It's for my rent.", "Not again. You had me last week."],
	"victim_thanks": ["I thought nobody was going to... Thank you. Here. It isn't much.", "Emperor bless you. Take this. Better you than them."],
	"shakedown_crowd": ["Don't look. Just don't look.", "Somebody ought to do something.", "Every day. Every single day."],
	"brawl_crowd": ["Hit him!", "In the KIDNEYS!", "Get up! I've got two Kin on you!", "Ooh, that's a tooth.", "Kings! Kings! Kings!", "Come ON, Dock Seven!"],
	"stickup": ["Evening. Don't turn round.", "Bit late to be out, isn't it?", "There's a fellow. Just the fellow."],
	"turf_kings": ["This is Kings' floor. Has been since your mum was on it.", "You lot haven't even got a NAME."],
	"turf_thugs": ["Shutters are down. It's nobody's floor now.", "We don't need a name. We've got Mott."],
	"turf_thugs_won": ["What are YOU looking at?", "Oi. There's one left over."],
	"turf_kings_won": ["KINGS! Go home, rat. Show's over.", "And tell people. Tell them who sweeps up round here."],
	"turf_kings_thanks": ["You hit like a rat. Right side of it, though. Here."],
	"turf_thugs_thanks": ["You're all right, you. Here. We never saw each other."],
	"brawl_draw": ["Knees! Use your knees!", "My gran hits harder!"],
	"sermon": [
		"Citizens! Lift up your eyes! What do you see? PIPES! And above the pipes? HIM!",
		"He sits upon the Throne, and He does not sleep! Do YOU sleep? Then you are already behind!",
		"They tell you the water is filtered! Filtered by WHOM? By men! Of FAITH? I have asked! They hung up!",
		"The lifts are broken because we are broken! Mend your hearts, and the lifts will come!",
		"My brother doubted! He fell from Floor Nineteen! Doubt is HEAVY!",
		"The Prince sees you! The Emperor sees you! The man on Floor Four with the telescope sees you!",
		"Suffer gladly! Suffer on time! Suffer in an orderly queue!",
		"One day the shaft will fill with light from top to bottom! Bring a hat!",
	],
	"sermon_crowd": ["Praise Him!", "Tell it!", "What about the water?", "Is there soup after this?", "He's right about the lifts.", "Emperor protects!", "Speak up!"],
	"busker_crowd": ["My mother used to hum that.", "Play the sad one. No, the other sad one.", "Lovely, that.", "That's a tune from up top."],
	"busker_start": ["This one's older than the building.", "A song about the rain, for people who've never seen it."],
	"busker_end": ["That's me. Lips have gone. Be kind to each other."],
	"child_lost": ["Have you seen my mum?", "MUM?", "I was only looking at the rat..."],
	"child_follow": ["Is it this way?", "You walk really fast.", "My mum says don't talk to strangers. You're all right though.", "Are the Kings real? My mum says they eat people.", "Can you see her? I can't see over anybody."],
	"parent_call": ["Wick? WICK!", "WICK! Where are you?", "Has anybody seen a little one? Red hat?"],
	"parent_found": ["WICK! Oh, thank the Throne. Don't you EVER...", "There you are! There you are. Come here."],
	"blackout_first": ["Oh, here we go.", "Where's my light? Who's got a light?", "Hold my hand. No, MY hand."],
	"blackout_mid": ["Stay by the fire.", "Did something move over there?", "Nobody breathe on me.", "All the time I've lived here. Never the same fuse twice."],
	"blackout_end": ["There she is.", "And who's stood on my foot this whole time?", "Emperor be praised. And whoever's got the ladder."],
	"look_out": ["LOOK OUT!", "ABOVE! ABOVE YOU!", "HEADS!"],
	"splat_first": ["Throne's teeth. He came all the way down.", "That's... that was a person."],
	"splat_others": ["Which floor, do you reckon?", "Did he fall, or was he helped?", "All that way down to think about it. Poor devil.", "I'm never standing here again.", "He's still got his shoes on."],
	"splat_recyclers": ["Somebody get the Recyclers. And a mop.", "I'll ping the Recycler Crew. Don't anybody step in him."],
	"splat_stale": ["He's still here? He fell AGES ago.", "Somebody could at least put a sheet over him."],
	"crate_first": ["Is it food? Is it FOOD?", "Finders keepers! I saw it land!"],
	"crate_others": ["It's from the thirties. Look at the stamp. They get EVERYTHING up there.", "Leave some for the rest of us!", "That nearly had my head off!"],
	"washer_first": ["A washing machine. They're throwing washing machines now.", "That was somebody's good washer!"],
	"washer_others": ["Must've been the spin cycle.", "Complaint about the noise, I expect.", "Still under warranty, that."],
	"courier_run": ["Coming through! Coming THROUGH! Priority!"],
	"courier_lost": ["Where is it... where IS it?", "It was in the bag. It was IN the bag.", "They'll dock me. They'll dock me the parcel AND the string."],
	"courier_gone": ["That's it. I'm finished. I'm going to have to move blocks."],
	"courier_seen": ["Is that... did you OPEN that? That was SEALED!"],
}

## The rounds: what Rusk and each keeper say, line about.
const ROUNDS := {
	"ozzo": [["rusk", "Smells good, Ozzo. Smells like twelve Kin."], ["keeper", "It was ten last week."], ["rusk", "It smells better this week."], ["keeper", "...There. Twelve. Choke on it. Politely."]],
	"grue": [["rusk", "Grue. Lovely thick glass you've got."], ["keeper", "It's for keeping people like you at a reasonable distance."], ["rusk", "And how's that going?"], ["keeper", "It has a slot in it. That was my mistake. Here."]],
	"crake": [["rusk", "Crake. Anyone die in the drawers this week?"], ["keeper", "Not this week. Business is, ah. Quiet."], ["rusk", "Quiet's what you're paying for."], ["keeper", "Then I'm getting my money's worth. There you are."]],
}
const SHORT := {
	"ozzo": [["rusk", "This is eight short, Ozzo."], ["keeper", "It's been a slow week! Half of them pay me in SCRAP!"]],
	"grue": [["rusk", "I count eight short, Grue. And I count slow."], ["keeper", "A temporary matter of liquidity."]],
	"crake": [["rusk", "Eight short, Crake."], ["keeper", "It's the wiring! I had to pay for the wiring!"]],
}
const KEEPER_THANKS := {
	"ozzo": "You daft, brave idiot. Here. On the house, for as long as I've got a house.",
	"grue": "I'd offer you a discount, but let's not ruin a nice moment. Take this.",
	"crake": "Nobody's ever... I'll keep a drawer warm for you. And take this, please.",
}

# --- Conversations -------------------------------------------------------------------

const CONVERSATIONS := {
	"event_stickup": {
		"start": {
			"text": ["Curfew rates. Fifteen Kin and you walk home on both legs. That's Hobb behind you, by the way. Say hello, Hobb.", "Nobody about, is there? Just you, me, and Hobb. Fifteen Kin, and we'll all say it was a lovely evening."],
			"choices": [
				{"text": "Fine. Take it.", "do": "event_pay", "next": "paid", "cost": {"imperial_kin": 15}},
				{"text": "I haven't got anything.", "do": "event_empty", "next": "empty"},
				{"text": "There's two of you? That's not enough.", "do": "event_fight", "next": "fight"},
			],
		},
		"paid": {"text": "See, Hobb? Manners. Off you go, citizen. Mind the dark, it's full of criminals."},
		"empty": {"text": "Is that right? Let's have a listen. Jump up and down for me."},
		"poor": {"text": "...Throne. He's telling the truth. Hobb, he's worse off than you. Go home, you're bringing the area down."},
		"fight": {"text": "Ooh. Hobb, he's done SUMS."},
	},
	"event_pickpocket": {
		"start": {
			"text": ["All right, all right! You've got quick feet for somebody with such loose pockets. Here. Your Kin. Every bit. Can I go?", "You've got me. Take it, take it! I've got three brothers and none of them can run either."],
			"choices": [
				{"text": "Hand it over, and get lost.", "do": "event_take_back", "next": "back"},
				{"text": "Keep it. You need it more than me.", "do": "event_let_keep", "next": "keep"},
				{"text": "My Kin. And whatever else you've got.", "do": "event_shake_down", "next": "shaken"},
			],
		},
		"back": {"text": "Fair's fair. Nothing personal. You've just got a very pickable walk."},
		"keep": {"text": "You... what? Nobody does that. Is this a trick? I'm going before it's a trick. Thank you. Thank you!"},
		"shaken": {"text": "That's ROBBERY! That's... all right, yes, I hear it. Here. And you call me a thief."},
	},
	"event_robber": {
		"start": {
			"text": "Off! Get OFF! Listen. Listen. It's half his, half mine, and you never saw me. How's that? That's business.",
			"choices": [
				{"text": "Give me the bag. It's going back.", "do": "event_return", "next": "back"},
				{"text": "Give me the bag. It's mine now.", "do": "event_keep", "next": "kept"},
				{"text": "Run. I didn't see you.", "do": "event_let_go", "next": "go"},
			],
		},
		"back": {"text": "A do-gooder. On the ground floor. My luck, honestly. Take it, then. Tell him his locks are rubbish."},
		"kept": {"text": "Ha! And there I was feeling guilty. Go on. We should work together some time. We won't, though."},
		"go": {"text": "You're a good sort. Terrible citizen. Good sort."},
	},
	"event_shakedown": {
		"start": {
			"text": "Help you? No? Then you're standing in the middle of a private business conversation.",
			"choices": [
				{"text": "Leave him alone.", "do": "event_fight", "next": "fight"},
				{"text": "How much does he owe? I'll cover it.", "do": "event_pay", "next": "paid", "cost": {"imperial_kin": 10}},
				{"text": "Want a hand? For a cut.", "do": "event_join", "next": "join"},
				{"text": "Carry on. I saw nothing.", "next": "bye"},
			],
		},
		"fight": {"text": "Or what? No, go on. I want to hear the end of this."},
		"paid": {"text": "Ten Kin! See, Mott? There's still generosity in the world. Pleasure doing business. With both of you."},
		"join": {"text": "Ha! Look at that face, he's terrified of you. You're a natural. Stand there. Loom a bit."},
		"bye": {"text": "Lovely manners. More like you, please."},
	},
	"event_bookie": {
		"start": {
			"text": "Roll up! A King and a docker, no knives, no crying! Two to one either way! Where's your money going, friend?",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Quick now, they're warming up!",
			"choices": [
				{"text": "Five on the King.", "do": "event_bet_king_5", "next": "on", "cost": {"imperial_kin": 5}, "unless": ["event_bet", "event_bets_closed"]},
				{"text": "Ten on the King.", "do": "event_bet_king_10", "next": "on", "cost": {"imperial_kin": 10}, "unless": ["event_bet", "event_bets_closed"]},
				{"text": "Five on the docker.", "do": "event_bet_dock_5", "next": "on", "cost": {"imperial_kin": 5}, "unless": ["event_bet", "event_bets_closed"]},
				{"text": "Ten on the docker.", "do": "event_bet_dock_10", "next": "on", "cost": {"imperial_kin": 10}, "unless": ["event_bet", "event_bets_closed"]},
				{"text": "What are they fighting about?", "next": "why"},
				{"text": "I'll just watch.", "next": "bye"},
			],
		},
		"on": {"text": "You're down! No touching the fighters, or all bets are off and so are your fingers!", "set": "event_bet"},
		"why": {"text": "The docker says he was in the queue first. The King says there's no queue. It's philosophy, really.", "choices_from": "menu"},
		"bye": {"text": "Free to look! Cheapskate."},
	},
	"event_collector": {
		"openings": [{"if": "event_short", "next": "short"}],
		"start": {"text": "Collecting. Not chatting. You don't have a stall, so you don't have a problem. Keep it that way."},
		"short": {
			"text": "This one's eight Kin short. You got something to say about it, or are you just decoration?",
			"choices": [
				{"text": "Here's the eight. Leave it.", "do": "event_cover", "next": "covered", "cost": {"imperial_kin": 8}},
				{"text": "He's holding out on you. Shake him.", "do": "event_lean", "next": "leaned"},
				{"text": "He's paid enough. Walk away.", "do": "event_fight", "next": "fight"},
				{"text": "Just decoration.", "next": "bye"},
			],
		},
		"covered": {"text": "Eight. Huh. I'm writing you down as 'soft'. That's not an insult, it's a column."},
		"leaned": {"text": "Is he now? You've got a good nose. The Kings like a good nose. Dreg! Look under the counter."},
		"fight": {"text": "...Dreg, did you hear that? Put the ledger somewhere safe."},
		"bye": {"text": "Good. Decorate somewhere else."},
	},
	"event_preacher": {
		"start": {
			"text": "A listener! With EARS! Most of them only have the holes. Ask, child! Or give! Giving is a kind of asking!",
			"choices_from": "menu",
		},
		"menu": {
			"text": "The Throne is patient. I am less so.",
			"choices": [
				{"text": "Something for the faithful.", "do": "event_donate", "next": "gave", "cost": {"imperial_kin": 3}, "unless": "event_gave"},
				{"text": "Does the Emperor know we're down here?", "next": "know"},
				{"text": "Pray with him.", "do": "event_kneel", "next": "kneel", "unless": "event_knelt"},
				{"text": "It's all nonsense, old man.", "do": "event_heckle", "next": "heckle", "unless": "event_heckled"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"gave": {"text": "Three Kin! His face is on every one of them, and now He's looking at YOU! With approval! Moderate approval!", "set": "event_gave", "choices_from": "menu"},
		"know": {"text": "KNOW? He counted us! Twice! We came out different both times, and He was not angry, only DISAPPOINTED!", "choices_from": "menu"},
		"kneel": {"text": "There. Close your eyes. Hear that? That hum? That's the ventilation. But BEHIND it...", "set": "event_knelt", "choices_from": "menu"},
		"heckle": {"text": "NONSENSE! He says NONSENSE! Look at him, brothers and sisters! Look at a man with nobody above him but the PLUMBING!", "set": "event_heckled", "choices_from": "menu"},
		"bye": {"text": "Go with Him! He's going your way! He's going EVERY way!"},
	},
	"event_busker": {
		"start": {
			"text": "Evening, friend. Hat's there if you liked it. Hat's there if you didn't, too.",
			"choices_from": "menu",
		},
		"menu": {
			"text": "Another verse? There's always another verse.",
			"choices": [
				{"text": "Drop a chit in the hat.", "do": "event_tip_1", "next": "tip", "cost": {"imperial_kin": 1}},
				{"text": "Drop a handful in the hat.", "do": "event_tip_5", "next": "big_tip", "cost": {"imperial_kin": 5}},
				{"text": "Where did you learn to play?", "next": "learn"},
				{"text": "Keep playing.", "next": "bye"},
			],
		},
		"tip": {"text": "Kind of you. That's a chit more than the last three floors put together.", "choices_from": "menu"},
		"big_tip": {"text": "Five? Friend, for five I'll play it in tune.", "choices_from": "menu"},
		"learn": {"text": "I spent my life down the pump shafts. Nobody to talk to but the echo. The echo had opinions, so I learned to play it something it liked.", "choices_from": "menu"},
		"bye": {"text": "Wasn't planning to stop."},
	},
	"event_child": {
		"openings": [{"if": "event_helping", "next": "walking"}],
		"start": {
			"text": "I can't find my mum. She said stay by the counter and I did, I DID, but then there was a rat with only one ear and now I don't know where the counter went.",
			"choices": [
				{"text": "Come on. We'll find her.", "do": "event_help", "next": "help"},
				{"text": "What does she look like?", "next": "looks"},
				{"text": "I can't help you. Sorry.", "do": "event_refuse", "next": "no"},
			],
		},
		"looks": {
			"text": "She's got yellow overalls and a red scarf and she's really tall. Taller than you. Everybody's taller than me.",
			"choices": [
				{"text": "Come on. We'll find her.", "do": "event_help", "next": "help"},
				{"text": "I can't help you. Sorry.", "do": "event_refuse", "next": "no"},
			],
		},
		"help": {"text": "Really? OK. OK. {event_hint} I'll stay right behind you. Don't go fast.", "set": "event_helping"},
		"walking": {"text": "{event_hint} She'll be shouting. She's really good at shouting."},
		"no": {"text": "...OK. I'll wait here then. By myself."},
	},
	"event_courier": {
		"start": {
			"text": "Parcel! Brown paper, string, about so big! Have you seen it? Floor 31 signs for everything. EVERYTHING. I'm dead.",
			"choices": [
				{"text": "You dropped this.", "do": "event_return", "next": "returned", "cost": {"courier_parcel": 1}},
				{"text": "What's in it?", "next": "what"},
				{"text": "Haven't seen it.", "next": "no"},
			],
		},
		"what": {
			"text": "I don't KNOW what's in it! That's the whole job! You carry it and you don't know!",
			"choices": [
				{"text": "You dropped this.", "do": "event_return", "next": "returned", "cost": {"courier_parcel": 1}},
				{"text": "Haven't seen it.", "next": "no"},
			],
		},
		"returned": {"text": "You FOUND it! And the string's still on! You beautiful, honest... here. That's my whole tip. That's everyone's whole tip. I've got to go. I've GOT to go!"},
		"no": {"text": "If you see it. IF you see it. Brown. String. Don't shake it."},
	},
}

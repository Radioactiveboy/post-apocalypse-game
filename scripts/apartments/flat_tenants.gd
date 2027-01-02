class_name FlatTenants
extends RefCounted
## The flats round the south, north and west of the first-floor gallery, and
## who lives in them, in the shape of Apartments.UNITS and Occupant.KINDS,
## which these are added to. All of it, names included, is a placeholder.
##
## Some of these people will let you in. A unit with "welcome" opens if you
## knock, and whoever's home talks to you (their KINDS "dialogue", in
## FlatLines) for as long as you keep your hands off their things. They mind
## being robbed, hit or burgled as much as anybody.
##
## Extra keys for a unit, besides the ones in Apartments.UNITS:
##   welcome   true if they'll open the door to a knock
##   paint     the front door's colour
##   room.side what's through the doorway in the west wall (FlatSideRooms)
##   room.wall the colour of the walls
## And for a tenant, besides the ones in Occupant.KINDS:
##   dialogue  what they say once they've let you in
##   faction   who they answer to, if it isn't the Heights
##   lines     "welcome" as you come in, "again" on later visits, and
##             "robbed" when they see you take something

const UNITS: Array[Dictionary] = [
	# --- South ---
	{
		"id": "1-10", "side": 0, "x": -16.9, "name": "J. PELLOW", "lock": 1, "welcome": true, "paint": Color(0.3, 0.38, 0.36),
		"examine": "The bottom half of this door is covered in chalk: a house with a garden, a dog with six legs, a tall thin block with one window coloured in. The top half's been scrubbed clean, as far as somebody could be bothered.\n\nThe latch is cheap. You can hear a pan being scraped.",
		"knock": ["\"It's open! Mind the boots!\"", "\"It's OPEN, I said!\""],
		"after": ["\"You've a nerve. You've an actual nerve.\"", "A chair goes under the handle on the other side."],
		"occupant": "mother",
		"room": {"side": "kids", "wall": Color(0.46, 0.42, 0.34), "blanket": Color(0.4, 0.3, 0.16), "rug": Color(0.2, 0.28, 0.3), "tv": true},
		"stashes": {
			"locker": {"label": "wall locker", "description": "Small coats, in four sizes. The biggest has been let out twice and the smallest's been everybody's.", "contents": {"canned_food": 2, "ration_bar": 1}, "locked": false, "lock": 1},
			"tin": {"label": "shoe tin", "description": "A tin with SHOES written on it. It's Kin, in small change. Somebody's feet are growing.", "contents": {"imperial_kin": 21}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-11", "side": 0, "x": -8.9, "name": "K. DROVE", "lock": 2, "paint": Color(0.4, 0.34, 0.26),
		"examine": "K. DROVE. There's a laundrette ticket stuck to the sole of somebody's shoe print on the mat, and another under the door, and when you look there are five or six more, all different numbers.\n\nThe wall's warm on this side: Fenn's dryers back on to it. The padlock's better than the door.",
		"knock": ["Nothing. The dryers hum through the wall.", "Nothing. Something on a hanger taps against something else on a hanger."],
		"after": ["Nothing. He's still out, and everybody's coats are still in."],
		"occupant": "",
		"room": {"side": "wardrobe", "wall": Color(0.42, 0.38, 0.34), "blanket": Color(0.5, 0.46, 0.4), "mirror": true, "rug": Color(0.34, 0.18, 0.2)},
		"stashes": {
			"locker": {"label": "wall locker", "description": "Nothing but socks. Hundreds of socks, and not one of them has a friend.", "contents": {"knuckle_wraps": 1}, "locked": false, "lock": 1},
			"case": {"label": "suitcase", "description": "What was in the pockets. He's kept it all separate, in envelopes, with the ticket numbers on, as if he means to give it back.", "contents": {"imperial_kin": 27, "brass_lighter": 1, "lockpick": 1}, "locked": true, "lock": 2},
		},
	},
	{
		"id": "1-14", "side": 0, "x": 11.1, "name": "", "lock": 3, "paint": Color(0.2, 0.2, 0.22),
		"examine": "No name. Somebody's scratched one into the paint and somebody else has scratched it out again, a lot harder. Four slips of paper have been pushed under the door, and they all start PLEASE.\n\nThe lock is security grade. There are drag marks on the floor, going in.",
		"knock": ["\"Is it Thursday?\"", "\"If it isn't Thursday and you haven't got it, what are you knocking for?\"", "Somebody heavy gets up out of a chair that isn't his."],
		"after": ["\"I've put you in the book.\"", "\"It's gone up. Every time you knock, it goes up.\""],
		"occupant": "collector",
		"room": {"side": "store", "wall": Color(0.3, 0.3, 0.32), "blanket": Color(0.16, 0.16, 0.2), "sofa": true, "tv": true, "rug": Color(0.36, 0.1, 0.1), "tidy": true},
		"stashes": {
			"locker": {"label": "ledger locker", "description": "Nine ledgers, one a year. The early ones are in very neat handwriting. It gets bigger and angrier as it goes along.", "contents": {"imperial_kin": 48, "wrist_chrono": 1}, "locked": true, "lock": 3},
			"case": {"label": "tagged suitcase", "description": "Packed for a family of three, going somewhere. The tag says 38 KIN, then 51, then 70, then SOLD.", "contents": {"bandage_roll": 2, "canned_food": 2, "imperial_kin": 9}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-15", "side": 0, "x": 15.1, "name": "COLE", "lock": 1, "welcome": true, "paint": Color(0.24, 0.3, 0.36),
		"examine": "COLE, on a piece of slate, cut with something very sharp by somebody very patient. Under it there used to be three more names. They've been sanded off, one at a time by the look of it.\n\nThe latch is hardly a latch. There's a lamp lit inside.",
		"knock": ["\"Dav? It's never locked, lad. You know it's never locked.\"", "\"Come in, come in. You'll let the warm out.\""],
		"after": ["\"My lad'll be home directly. You'll see. He's a big lad.\"", "Nobody answers. You can hear him talking to somebody in there, and nobody talking back."],
		"occupant": "miner",
		"room": {"side": "sons", "wall": Color(0.36, 0.4, 0.44), "blanket": Color(0.24, 0.28, 0.34), "tidy": true, "rug": Color(0.26, 0.2, 0.16)},
		"stashes": {
			"footlocker": {"label": "pit box", "description": "A miner's box, D.S.7 burned into the lid. Lamp, gloves, a tally with his number on. He's kept it ready, in case they ring.", "contents": {"work_gloves": 1, "batteries": 1, "iron_ore": 2}, "locked": false, "lock": 1},
			"tin": {"label": "tobacco tin", "description": "It doesn't have tobacco in it. It has three Dagbore pay slips in it, each marked FINAL, and what came with them, not spent.", "contents": {"imperial_kin": 45}, "locked": false, "lock": 1},
		},
	},
	# --- North ---
	{
		"id": "1-16", "side": 2, "x": -16.9, "name": "M. VAUNT", "lock": 2, "paint": Color(0.36, 0.34, 0.42),
		"examine": "Every gap round this door has been stuffed with rag and taped over, from the inside. What light gets past the tape is purple. It smells of earth, which is odd, because you aren't sure how you know what earth smells like.\n\nThere's a sturdy padlock, and a mat that's wet.",
		"knock": ["\"No! No, thank you! Nothing in here!\"", "\"It's a skin condition! The light's for my skin!\"", "A switch clicks, and the purple goes out from round the door."],
		"after": ["\"I've moved it all! There's nothing left! Go away!\"", "Very quiet, frightened breathing, close to the door."],
		"occupant": "grower",
		"room": {"side": "grow", "wall": Color(0.36, 0.34, 0.4), "blanket": Color(0.3, 0.34, 0.24), "squalor": true},
		"stashes": {
			"crate": {"label": "harvest crate", "description": "Mushrooms, packed in damp newsprint, the good ones on top. Each bundle has a flat number on it and a price that's less than it should be.", "contents": {"canned_food": 2, "mystery_rice": 1, "imperial_kin": 11}, "locked": false, "lock": 1},
			"footlocker": {"label": "footlocker", "description": "A seed merchant's catalogue, sixty years old, read until it's soft. Someone's ticked things. None of them grow any more.", "contents": {"imperial_kin": 24, "copper_coil": 1, "recycled_water": 2}, "locked": true, "lock": 2},
		},
	},
	{
		"id": "1-17", "side": 2, "x": -8.9, "name": "", "lock": 1, "paint": Color(0.42, 0.3, 0.24),
		"examine": "BEDS, somebody's painted on the door. 2 KIN. 8 HOURS. NO BOOTS. NO WEEPING. Under that, in another hand: NO REFUNDS IF YOU ARE WOKEN.\n\nThe handle's worn bright. The latch has been slipped so often that it's given up.",
		"knock": ["Nothing. Day shift's out and night shift isn't in.", "Nothing. Six beds, and for once nobody in any of them."],
		"after": ["Nothing. Nobody's in."],
		"occupant": "",
		"room": {"side": "beds", "wall": Color(0.4, 0.38, 0.3), "blanket": Color(0.34, 0.33, 0.3), "bottles": 4, "squalor": true},
		"stashes": {
			"locker": {"label": "lodgers' locker", "description": "Six shelves, six names, and a chain that isn't fastened to anything. Someone's drawn a line round each of their things, so they'd know.", "contents": {"ration_bar": 2, "imperial_kin": 8, "bandage_roll": 1}, "locked": false, "lock": 1},
			"tin": {"label": "honesty tin", "description": "HONESTY, says the tin. There's Kin in it, and two washers, and a button.", "contents": {"imperial_kin": 14, "scrap": 1}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-20", "side": 2, "x": 3.1, "name": "E. FINCH", "lock": 2, "welcome": true, "paint": Color(0.34, 0.26, 0.2),
		"examine": "E. FINCH, CLOCKS, on brass, and the brass has been polished this morning. A card in the corner of the plate says OPEN, and has had the word MORE OR LESS added to it.\n\nIt's very quiet in there, for a clock shop.",
		"knock": ["\"Yes, yes. It isn't locked. What time do you call this? No, really, what time is it?\"", "\"Come in. Don't touch the one by the door, it bites.\""],
		"after": ["\"I know exactly when you came in. That's what I DO.\"", "A bolt. Then, for a while, nothing at all."],
		"occupant": "clockmender",
		"room": {"side": "workshop", "wall": Color(0.4, 0.33, 0.24), "blanket": Color(0.3, 0.16, 0.12), "tidy": true, "rug": Color(0.38, 0.14, 0.1)},
		"stashes": {
			"locker": {"label": "parts locker", "description": "Springs, by size. Hands, by length. A drawer of glass, in tissue. One drawer's labelled SORRY, and it's full of bits left over.", "contents": {"circuit_board": 1, "copper_coil": 1, "scrap": 2}, "locked": false, "lock": 1},
			"case": {"label": "travelling case", "description": "A case of finished work nobody came back for. Each has a ticket, and some of the tickets are older than you.", "contents": {"wrist_chrono": 2, "imperial_kin": 16}, "locked": true, "lock": 2},
		},
	},
	{
		"id": "1-21", "side": 2, "x": 7.1, "name": "L. SPECK", "lock": 1, "welcome": true, "paint": Color(0.42, 0.42, 0.34),
		"examine": "OPEN SLOWLY, says a sign on the door. SHUT QUICKLY, says another under it. There's a drift of tiny feathers along the sill.\n\nThe latch is cheap. Something inside is whistling the Dag-Mart jingle, over and over, and getting the end wrong.",
		"knock": ["\"Slowly! In slowly! Is it shut? Shut it!\"", "\"In, in, before they see you!\""],
		"after": ["\"They remember faces, you know! They've got yours!\"", "A lot of wings, all at once, and then her, crying."],
		"occupant": "birdkeeper",
		"room": {"side": "aviary", "wall": Color(0.42, 0.44, 0.36), "blanket": Color(0.44, 0.42, 0.3), "rug": Color(0.3, 0.32, 0.2)},
		"stashes": {
			"locker": {"label": "feed locker", "description": "Seed, in jars. She eats less well than they do.", "contents": {"rice_ball": 2, "water": 2}, "locked": false, "lock": 1},
			"tin": {"label": "egg tin", "description": "A tin lined with wool, warm from the pipe under the shelf. Three eggs the size of your thumbnail, and her savings, in that order of importance.", "contents": {"imperial_kin": 17}, "locked": false, "lock": 1},
		},
	},
	# --- West ---
	{
		"id": "1-24", "side": 3, "x": -16.9, "name": "SISTER ODA", "lock": 2, "welcome": true, "paint": Color(0.46, 0.46, 0.44),
		"examine": "A white door, or it was. There's a red cross on it in insulating tape, and the tape's been pulled off by somebody and put back by somebody else more than once. A bucket stands beside it with a lid on. You don't lift the lid.\n\nYou can smell bleach, and under the bleach, what it's for.",
		"knock": ["\"Are you bleeding? If you're bleeding, come in. If you're not, wipe your feet and come in.\"", "\"It's open. Sit where it's clean.\""],
		"after": ["\"I've stitched up worse than you, and I've unstitched them too.\"", "\"I know what you took. I hope you needed it.\""],
		"occupant": "nurse",
		"room": {"side": "clinic", "wall": Color(0.5, 0.52, 0.48), "blanket": Color(0.5, 0.5, 0.46), "tidy": true},
		"stashes": {
			"locker": {"label": "medicine locker", "description": "Everything in here's been used once, or is a year out of date, or fell off a Morami trolley. It's all been labelled, and it's all been counted.", "contents": {"medkit": 2, "bandage_roll": 3, "numbrel": 1}, "locked": true, "lock": 2},
			"tin": {"label": "collection tin", "description": "FOR THREAD, says the tin.", "contents": {"imperial_kin": 13}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-25", "side": 3, "x": -12.9, "name": "L. PRIDE", "lock": 2, "digital": true, "paint": Color(0.3, 0.33, 0.3),
		"examine": "L. PRIDE. A very ordinary door, with a very ordinary mat. It's the only one on the gallery with a Digi-Lock on it, though, and a hole's been drilled beside the peephole, pointing the other way: along the landing, at everybody else's.\n\nNobody's home.",
		"knock": ["Nothing. Behind the door, a tape machine clicks on.", "Nothing. Click."],
		"after": ["Nothing. Click. It's heard you before."],
		"occupant": "",
		"room": {"side": "files", "wall": Color(0.38, 0.4, 0.36), "blanket": Color(0.28, 0.3, 0.28), "tidy": true, "terminal": true, "screen": "RESIDENT LIAISON 1-25\nFOR: DAGBORE, ACCTS\n> 1-10 FOUR CHILDREN\n>  DECLARED: TWO\n> 1-16 POWER USE X9\n> 1-24 STOLEN LINEN\n> 1-25 NOTHING TO SEE"},
		"stashes": {
			"locker": {"label": "grey locker", "description": "Forty reels of tape, each with a flat number. Hollan's is mostly snoring. Somebody's listened to Sann's until the label wore off.", "contents": {"data_slate": 1, "recording_core": 1, "batteries": 2}, "locked": false, "lock": 1},
			"case": {"label": "document case", "description": "Payment slips from Dagbore Accounts, FOR SERVICES TO THE COMMUNITY. It's three Kin a name.", "contents": {"imperial_kin": 52}, "locked": true, "lock": 2, "digital": true},
		},
	},
	{
		"id": "1-28", "side": 3, "x": 11.1, "name": "", "lock": 1, "paint": Color(0.44, 0.24, 0.14),
		"examine": "NIB'S, it says, in spray paint, with a crown over it. The crown has four points. The Kings' has three. Somebody's tried to black one out with boot polish.\n\nIt's been kicked in and rehung at least twice, and the latch only reaches the frame if the door's lifted.",
		"knock": ["\"Who's that? I'm a King, you know! I'm basically a King!\"", "\"I've got lads in here! Loads of lads! Say something, lads!\"", "\"...Yeah,\" says the same voice, lower."],
		"after": ["\"I told Brask about you! I TOLD him!\"", "\"Lads! It's that one again! Lads?\""],
		"occupant": "spotter",
		"room": {"side": "gym", "wall": Color(0.42, 0.3, 0.2), "mattress": true, "blanket": Color(0.45, 0.14, 0.1), "bottles": 6, "squalor": true, "rack": true},
		"stashes": {
			"crate": {"label": "pin crate", "description": "Empty pins, rinsed out and filled with cold kaff. From across a room they'd do. There's one real one, in a sock.", "contents": {"kronos": 1, "overtime_can": 2, "imperial_kin": 9}, "locked": false, "lock": 1},
			"footlocker": {"label": "footlocker", "description": "A letter to Brask, asking to be made a Rep. Six drafts. The spelling gets better, and then it gets worse.", "contents": {"kings_rag": 1, "imperial_kin": 12}, "locked": true, "lock": 1},
		},
	},
	{
		"id": "1-30", "side": 3, "x": 15.1, "name": "", "lock": 3, "paint": Color(0.18, 0.26, 0.2),
		"examine": "Nothing on the door at all: no name, no marks, no dirt. Somebody's fitted felt round the frame to keep the noise in. Six different brands of lho-stick have been put out on the floor outside, by people waiting to be let in.\n\nThe lock is security grade.",
		"knock": ["Nothing. Not till after the bell, anyway.", "Nothing. It's very well padded, for a flat."],
		"after": ["Nothing. They've not noticed yet, or they're each blaming another."],
		"occupant": "",
		"room": {"side": "cards", "wall": Color(0.2, 0.28, 0.22), "blanket": Color(0.2, 0.2, 0.2), "bottles": 9, "sofa": true, "tidy": true, "rug": Color(0.14, 0.28, 0.18)},
		"stashes": {
			"locker": {"label": "bank locker", "description": "The bank. Chips made of bottle tops, stamped, and a shelf of what people put up once the Kin ran out: a ring, a good knife, a set of teeth.", "contents": {"imperial_kin": 58, "shiv": 1, "wrist_chrono": 1}, "locked": true, "lock": 3},
			"case": {"label": "case of promises", "description": "IOUs, in bundles. Finch owes for a clock. Drove owes for everything. Prakk owes the most, and has signed his grade after his name.", "contents": {"imperial_kin": 10, "shochu": 1}, "locked": false, "lock": 1},
		},
	},
]

const KINDS := {
	"mother": {
		"name": "Joss Pellow", "role": "Mother of four", "dialogue": "flat_pellow",
		"look": {
			"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03", "ponytail01"],
			"top": Color(0.42, 0.34, 0.2), "legs": Color(0.24, 0.26, 0.3), "hair": Color(0.34, 0.2, 0.12),
			"height": 0.94, "build": 0.98, "gear": [["apron", Color(0.44, 0.4, 0.32)]],
		},
		"face": {"seed": 3110, "age": 0.35}, "voice": {"pitch": 190.0, "vowels": "eao", "rasp": 0.15, "rate": 1.25},
		"temper": "cower", "level": 2, "health": 0.8, "damage": 0.8, "speed": 3.0, "cooldown": Vector2(0.7, 1.4), "combo": 0.5,
		"examine": "Sleeves rolled, hair coming down, a spoon stuck in her apron like a sidearm. She's counting something under her breath while she looks at you. Children, probably.",
		"body": "Joss Pellow, on her own kitchen floor. There are four small coats on the hooks, and it'll be time for them to be home soon.",
		"loot": {"imperial_kin": 5, "ration_bar": 1}, "wear": {}, "bribe": 6,
		"lines": {
			"welcome": ["Mind the boots. Mind the OTHER boots.", "If you're selling, no. If you're hungry, sit."],
			"again": ["Oh, it's you. Kettle's on.", "Shut the door, you're letting the landing in."],
			"robbed": ["That's the KIDS' that! Put it back!"],
			"break_in": ["Out! There's children live here!", "GET OUT of my house!"],
			"back": ["You don't come in here. Not ever again.", "Not you. Out."],
			"cower": ["There's nothing here but shoes.", "They'll be home in a minute. Please. Be gone when they're home.", "Take it and go. Just go."],
			"near": ["You stay THERE.", "One more step. Go on. One more."],
			"bribe": ["Here! It's the dinner money! Have it!"],
			"fight": ["I've had four of them, you think YOU frighten me?", "Get OUT!"],
			"hurt": ["Ah!", "You coward!"], "win": ["And don't you EVER come back here."],
		},
	},
	"collector": {
		"name": "Rolf Dunmore", "role": "Debt collector",
		"look": {
			"outfit": ["toigo_male_suit_3", "toigo_ankle_boots_male", "toigo_gloves_short"],
			"top": Color(0.16, 0.15, 0.17), "boots": Color(0.1, 0.09, 0.08), "wraps": Color(0.12, 0.1, 0.09),
			"height": 1.06, "build": 1.2, "bald": true,
		},
		"face": {"seed": 9021, "age": 0.55}, "voice": {"pitch": 86.0, "vowels": "aou", "rasp": 0.3, "rate": 0.85},
		"temper": "fight", "level": 4, "health": 1.05, "damage": 1.1, "speed": 3.3, "cooldown": Vector2(0.8, 1.5), "combo": 0.6,
		"examine": "A big man in a small suit, with a pencil behind his ear. He looks at your coat, your boots and your hands, and you can see him writing a number next to each.",
		"body": "Rolf Dunmore, paid in full.",
		"loot": {"imperial_kin": 34, "knuckle_wraps": 1}, "wear": {"hands": "work_gloves"}, "bribe": 0,
		"lines": {
			"break_in": ["You've come to ME? That's new.", "Breaking in's forty. Talking about it's another ten."],
			"back": ["There's interest on this, you know.", "I had you down for Thursday."],
			"cower": [], "near": [], "bribe": [],
			"fight": ["That's going on the bill.", "Everybody pays.", "I'll take it out of your teeth.", "Hold still, I'm adding up."],
			"hurt": ["That's extra.", "Hnh.", "Noted."], "win": ["Settled.", "I'll take the boots."],
		},
	},
	"miner": {
		"name": "Harker Cole", "role": "Retired miner", "dialogue": "flat_cole",
		"look": {
			"outfit": ["toigo_wool_pants", "toigo_fisherman_sweater", "toigo_ankle_boots_male", "jujube_newsboy_cap", "rehmanpolanski_beard_viking"],
			"top": Color(0.26, 0.28, 0.32), "legs": Color(0.22, 0.2, 0.18), "hair": Color(0.82, 0.8, 0.76), "hat": Color(0.24, 0.22, 0.2),
			"height": 0.95, "build": 1.0,
		},
		"face": {"seed": 1877, "age": 1.0}, "voice": {"pitch": 112.0, "vowels": "aeo", "rasp": 0.55, "rate": 0.8},
		"temper": "cower", "level": 1, "health": 0.5, "damage": 0.6, "speed": 1.9, "cooldown": Vector2(1.4, 2.4), "combo": 0.1,
		"examine": "Eighty if he's a day, with blue scars on the backs of his hands where the rock got in and stayed. He's looking a little to one side of you. You don't think he can see much. You don't think he'd say.",
		"body": "Old Cole, in his chair's shadow, with his cap still on. He'd left the lamp lit for somebody.",
		"loot": {"imperial_kin": 3}, "wear": {}, "bribe": 5,
		"lines": {
			"welcome": ["There he is. There's my lad.", "You're late. I've kept it warm."],
			"again": ["Dav? Is that you back?", "In you come. Did they pay you?"],
			"robbed": ["That's your brothers' that. Put it back, Dav. ...Dav?"],
			"break_in": ["Who's that? That's not his step. Who is that?", "You're not Dav."],
			"back": ["That's that step again. That's not Dav.", "My lads'll be home. All three of them."],
			"cower": ["Dav! DAV!", "There's nothing. There's a lamp. Have the lamp.", "I was forty years underground. I'm not afraid of the dark."],
			"near": ["I can hear you, you know.", "Where are you? Where've you gone?"],
			"bribe": ["Here. Here, it's what they gave me for them. I never wanted it."],
			"fight": ["I've still got my fists!", "Get out of my lads' house!"],
			"hurt": ["Oh.", "Dav!"], "win": ["Dav? It's all right, Dav. He's gone."],
		},
	},
	"grower": {
		"name": "Pim Vaunt", "role": "Nervous man",
		"look": {
			"outfit": ["male_worksuit01", "shoes02", "toigo_gloves_short"],
			"top": Color(0.3, 0.34, 0.22), "hair": Color(0.3, 0.24, 0.16), "wraps": Color(0.3, 0.26, 0.18),
			"height": 0.98, "build": 0.84, "gear": [["apron", Color(0.24, 0.26, 0.18)], ["goggles", Color(0.3, 0.16, 0.4)]],
		},
		"face": {"seed": 6633, "age": 0.45}, "voice": {"pitch": 172.0, "vowels": "iea", "rasp": 0.2, "rate": 1.55},
		"temper": "cower", "level": 1, "health": 0.6, "damage": 0.6, "speed": 3.2, "cooldown": Vector2(1.0, 2.0), "combo": 0.25,
		"examine": "Thin, pale and damp, with soil under his nails. Real soil. He's put himself between you and the next room with his arms out, like a man trying to hide a horse.",
		"body": "Pim Vaunt, face down in something that was going to be somebody's dinner.",
		"loot": {"imperial_kin": 8, "mystery_rice": 1}, "wear": {"hands": "work_gloves"}, "bribe": 10,
		"lines": {
			"break_in": ["Don't put the light on! Don't put the LIGHT on!", "Who sent you? Was it Pride? It was Pride."],
			"back": ["Oh no. Oh no, oh no.", "I said I'd share! I SAID!"],
			"cower": ["They're only mushrooms.", "Forty families eat off those shelves. Forty.", "Take a bag. Take two bags. Just shut the door.", "You won't tell Pride? You won't, will you?"],
			"near": ["Mind the trays! Please!", "Not in there. You've got boots on."],
			"bribe": ["Here! And there's soup! Do you want soup?"],
			"fight": ["Not the TRAYS!", "You'll let the cold in!"],
			"hurt": ["Ow! Ow!", "My glasses!"], "win": ["Oh, what have I done. Oh, where do I put him?"],
		},
	},
	"clockmender": {
		"name": "Edda Finch", "role": "Clock mender", "dialogue": "flat_finch",
		"look": {
			"outfit": ["rehmanpolanski_viking_tunic", "toigo_wool_pants", "toigo_ankle_boots_male", "short04"],
			"top": Color(0.3, 0.16, 0.14), "legs": Color(0.2, 0.18, 0.16), "hair": Color(0.7, 0.68, 0.66),
			"height": 0.93, "build": 0.9, "gear": [["goggles", Color(0.6, 0.46, 0.2)]],
		},
		"face": {"seed": 4518, "age": 0.8}, "voice": {"pitch": 176.0, "vowels": "iea", "rasp": 0.2, "rate": 1.1},
		"temper": "cower", "level": 1, "health": 0.6, "damage": 0.7, "speed": 2.6, "cooldown": Vector2(1.0, 1.9), "combo": 0.3,
		"examine": "Small, upright and exact. One eye's bigger than the other, from fifty years behind a glass. There are three watches on her left arm, and she's looked at all of them since you started looking at her.",
		"body": "Edda Finch. All three watches are still going.",
		"loot": {"imperial_kin": 7, "wrist_chrono": 1}, "wear": {}, "bribe": 8,
		"lines": {
			"welcome": ["You're either early or I've lost a day.", "Sit. Don't lean. That one's listening."],
			"again": ["Ah. Punctual, in your way.", "Eleven minutes past. Or it was."],
			"robbed": ["I counted those this morning. I'll count them again tonight."],
			"break_in": ["We're CLOSED.", "That lock was a hundred and six years old!"],
			"back": ["No. No, I don't serve you.", "You're not a customer. You're an interruption."],
			"cower": ["They're worth nothing. None of them go.", "Mind the pendulums! MIND the pendulums!", "Take the brass. Leave the workings."],
			"near": ["Hands where I can see them. Both hands.", "Don't TOUCH anything!"],
			"bribe": ["There. That's the takings. That's the month's takings."],
			"fight": ["Time's up!", "I've a screwdriver for every occasion!"],
			"hurt": ["Oh!", "My glass!"], "win": ["Four minutes and nine seconds. Disgraceful."],
		},
	},
	"birdkeeper": {
		"name": "Lowry Speck", "role": "Bird keeper", "dialogue": "flat_speck",
		"look": {
			"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes03", "afro01"],
			"top": Color(0.42, 0.44, 0.28), "legs": Color(0.3, 0.28, 0.22), "hair": Color(0.12, 0.09, 0.07),
			"height": 0.96, "build": 0.88, "gear": [["scarf", Color(0.62, 0.5, 0.18)]],
		},
		"face": {"seed": 2406, "race": "african", "age": 0.25}, "voice": {"pitch": 215.0, "vowels": "iuo", "rasp": 0.05, "rate": 1.35},
		"temper": "cower", "level": 1, "health": 0.6, "damage": 0.6, "speed": 3.2, "cooldown": Vector2(1.1, 2.0), "combo": 0.2,
		"examine": "Young, and covered in seed. There's a feather in her hair she doesn't know about, and a small brown bird in her top pocket that she does.",
		"body": "Lowry Speck. Something in her top pocket is still moving.",
		"loot": {"imperial_kin": 4, "rice_ball": 1}, "wear": {}, "bribe": 6,
		"lines": {
			"welcome": ["Is it shut? Is it SHUT? Good. Hello.", "Don't look straight at them. They think it's rude."],
			"again": ["Oh good, they like you. That one does.", "Slowly! ...Sorry. Habit. Come in."],
			"robbed": ["Hey! That's... hey! Why would you DO that?"],
			"break_in": ["The door! Shut the DOOR!", "Who are you? You'll let them OUT!"],
			"back": ["They've gone quiet. They know it's you.", "Please don't. Please don't, not again."],
			"cower": ["Don't hurt them. They haven't done anything.", "They can't go anywhere. There isn't any outside.", "Shh. Shh, it's all right. Not you. Them."],
			"near": ["Not the cages!", "Leave them ALONE!"],
			"bribe": ["It's for seed! It's all I've got, it's for seed!"],
			"fight": ["Get away from them!", "I'll peck you MYSELF!"],
			"hurt": ["Ow!", "Stop it!"], "win": ["Shh. It's finished. It's finished now."],
		},
	},
	"nurse": {
		"name": "Sister Oda", "role": "Back-room nurse", "dialogue": "flat_oda",
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes02", "toigo_gloves_short", "ponytail01"],
			"top": Color(0.62, 0.64, 0.6), "legs": Color(0.34, 0.38, 0.4), "hair": Color(0.2, 0.17, 0.16), "wraps": Color(0.5, 0.56, 0.54),
			"height": 1.0, "build": 1.06, "gear": [["apron", Color(0.66, 0.62, 0.54)]],
		},
		"face": {"seed": 5309, "race": "asian", "age": 0.6}, "voice": {"pitch": 158.0, "vowels": "aeo", "rasp": 0.25, "rate": 1.0},
		"temper": "fight", "level": 3, "health": 0.95, "damage": 0.95, "speed": 3.2, "cooldown": Vector2(0.8, 1.5), "combo": 0.5,
		"examine": "Forearms like a docker's, from holding people down. Her apron's been boiled so many times it's forgotten what colour it was. She looks at you the way you'd look at a shelf, to see what's missing.",
		"body": "Sister Oda. There's nobody left on this floor who'd know what to do about it.",
		"loot": {"imperial_kin": 4, "bandage_roll": 2}, "wear": {}, "bribe": 0,
		"lines": {
			"welcome": ["You're walking. That's a good start.", "Sit. Not there, that's wet."],
			"again": ["What have you done to it now?", "Back again. Show me your hands."],
			"robbed": ["Somebody'll die for want of that. Might be you."],
			"break_in": ["You break into a SICKROOM?", "There's people ill in here!"],
			"back": ["No. I don't treat thieves twice.", "I remember. I remember all of it."],
			"cower": [], "near": [], "bribe": [],
			"fight": ["This'll hurt.", "I know where everything IS in there.", "Hold still, it's easier."],
			"hurt": ["I've had worse off patients.", "Hah.", "Nh."], "win": ["Now lie there and think about it."],
		},
	},
	"spotter": {
		"name": "Nib", "role": "Would-be King", "faction": "kronos_kings",
		"look": {
			"outfit": ["gym_singlet", "joggers", "trainers"],
			"top": Color(0.5, 0.14, 0.1), "legs": Color(0.18, 0.18, 0.2), "hair": Color(0.5, 0.36, 0.18),
			"height": 0.94, "build": 0.84, "gear": [["weight_belt", Color(0.3, 0.2, 0.12)], ["headband", Color(0.6, 0.12, 0.08)]],
		},
		"face": {"seed": 8812, "age": 0.12}, "voice": {"pitch": 168.0, "vowels": "aoi", "rasp": 0.1, "rate": 1.4},
		"temper": "fight", "level": 1, "health": 0.7, "damage": 0.75, "speed": 3.8, "cooldown": Vector2(0.6, 1.3), "combo": 0.5,
		"examine": "He's put the whole kit on: singlet, belt, red rag. It all hangs off him. He's got his chest out as far as it'll go, and he's holding his breath to keep it there.",
		"body": "Nib, who was basically a King.",
		"loot": {"imperial_kin": 6, "overtime_can": 1}, "wear": {}, "bribe": 0,
		"lines": {
			"break_in": ["You know who I AM? You know who I know?", "Lads! LADS! ...They're just coming."],
			"back": ["Oh, you want some MORE? I mean, do you?", "I was going easy on you. Before."],
			"cower": [], "near": [], "bribe": [],
			"fight": ["I lift! I LIFT!", "Brask taught me this one!", "You're dead! You're so dead!", "For the King!"],
			"hurt": ["That didn't count!", "Ow! I mean: nothing!", "Not the face!"], "win": ["Did everyone see that? Did ANYONE see that?"],
		},
	},
}

## Where each of them is when you walk in, what they're looking at, and where
## a frightened one backs off to, as ApartmentInterior.HOME_SPOTS.
const HOME_SPOTS := {
	"mother": [Vector3(1.28, 0.0, -2.75), Vector3(3.0, 1.1, -3.1), Vector3(0.2, 0.0, -5.9)],
	"collector": [Vector3(-0.65, 0.0, -2.5), Vector3(0.0, 1.5, 0.0), Vector3.INF],
	"miner": [Vector3(-0.8, 0.0, -3.1), Vector3(0.0, 1.5, 0.0), Vector3(0.2, 0.0, -5.9)],
	"grower": [Vector3(-1.5, 0.0, -3.6), Vector3(0.0, 1.5, -1.0), Vector3(-0.2, 0.0, -5.9)],
	"clockmender": [Vector3(0.2, 0.0, -4.5), Vector3(0.6, 0.9, -3.6), Vector3(0.4, 0.0, -6.2)],
	"birdkeeper": [Vector3(-1.6, 0.0, -3.4), Vector3(-4.5, 1.5, -3.8), Vector3(-0.4, 0.0, -5.9)],
	"nurse": [Vector3(-1.0, 0.0, -2.9), Vector3(0.0, 1.5, 0.0), Vector3.INF],
	"spotter": [Vector3(-0.65, 0.0, -2.5), Vector3(0.0, 1.5, 0.0), Vector3.INF],
}

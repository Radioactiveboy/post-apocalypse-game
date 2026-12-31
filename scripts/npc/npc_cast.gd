class_name NpcCast
extends RefCounted
## Who lives on the megablock's ground floor. Each entry becomes an Npc with
## an NpcRoutine; Townsfolk spawns them. To add someone, add an entry: a
## look (NpcLook), a voice (DialogueVoice), a conversation id
## (DialogueLibrary) and the spot tasks they like (NpcRoutine.TASKS).
## "faction" is who they answer to (Nameplate.FACTIONS), a Heights dweller if left out.
## "post" pins them to the first spot with that task for good.
## "night_owl" keeps them out after curfew instead of going home (Townsfolk).
## "day" is their round of errands and bed, by the hive's clock (NpcDay,
## NpcErrands). Leave an hour or two between them for the things they like.
## "idle" is how they stand about (Npc.IDLES); drifters get one of the plainer ones.
## "walk" is how they walk (NpcGait.WALKS); left out, one that suits their age and build.
## "face" picks their face (NpcFace.random): "seed", and optionally "race",
## "age" and "skin" (a texture in assets/characters/skins/) to pin it down.

## Rag colours, multiplied into the clothes' textures.
const RAGS: Array[Color] = [
	Color(0.85, 0.75, 0.6), Color(0.62, 0.68, 0.5), Color(0.75, 0.5, 0.38), Color(0.5, 0.56, 0.7),
	Color(0.9, 0.82, 0.55), Color(0.55, 0.5, 0.48), Color(0.7, 0.42, 0.42), Color(1.05, 0.95, 0.85),
]
## Hair colours, multiplied into the brown hair texture.
const HAIRS: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.5, 0.45, 0.42), Color(1.25, 1.1, 0.9), Color(0.75, 0.5, 0.35), Color(0.3, 0.27, 0.25)]
const DRIFTER_NAMES: Array[String] = ["Hollis", "Brant", "Kesh", "Marlo", "Doyle", "Tobin", "Grell", "Ansel"]

const ATRIUM := [
	{
		"id": "ozzo", "idle": "Idle_Hands_On_Hips", "name": "Ozzo", "role": "Noodle cook", "dialogue": "cook", "post": "cook",
		"face": {"seed": 11, "race": "asian", "age": 0.62},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "toigo_ankle_boots_male", "rehmanpolanski_moustache_viking"],
			"hair": Color(0.45, 0.4, 0.38), "top": Color(1.1, 1.05, 0.95),
			"legs": Color(0.75, 0.75, 0.8), "build": 1.08, "height": 0.96,
		},
		"voice": {"pitch": 122.0, "vowels": "aeo", "rasp": 0.2, "rate": 1.15},
	},
	{
		# Behind the glass in the Pawn Brokers, south side by the gate hall.
		"id": "grue", "idle": "Idle_Arms_Crossed", "name": "Silas Grue", "role": "Pawnbroker", "dialogue": "pawnbroker", "post": "pawn",
		"face": {"seed": 31, "race": "caucasian", "age": 0.72},
		"look": {
			"outfit": ["male_casualsuit03", "shoes03", "fedora01", "wdg_scruffy_beard"],
			"hair": Color(0.85, 0.82, 0.78), "top": Color(0.75, 0.7, 0.62), "hat": Color(0.55, 0.5, 0.45),
			"height": 0.95, "build": 0.9,
		},
		"voice": {"pitch": 98.0, "vowels": "oei", "rasp": 0.35, "rate": 0.95},
	},
	{
		# Behind the counter at the sleep pods, north side.
		"id": "crake", "idle": "Idle_Hands_On_Hips", "name": "Wendel Crake", "role": "Pod clerk", "dialogue": "pod_clerk", "post": "pods",
		"face": {"seed": 58, "race": "caucasian", "age": 0.6},
		"look": {
			"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"],
			"hair": Color(0.5, 0.47, 0.44), "top": Color(0.42, 0.45, 0.72), "legs": Color(0.5, 0.5, 0.56),
			"height": 0.98, "build": 0.88,
		},
		"voice": {"pitch": 112.0, "vowels": "eoa", "rasp": 0.25, "rate": 0.85},
	},
	{
		# Behind the mesh at Arata Denki, east side by the sleep pods. He goes
		# home at curfew (ArataDenki).
		"id": "arata", "idle": "Idle_Arms_Crossed", "name": "Jiro Arata", "role": "Electrician", "dialogue": "electrician", "post": "electrics",
		"face": {"seed": 47, "race": "asian", "age": 0.7},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"],
			"hair": Color(0.95, 1.1, 1.35), "top": Color(0.78, 0.74, 0.62), "legs": Color(0.42, 0.44, 0.5),
			"height": 0.93, "build": 0.88,
			"gear": [["goggles", Color(0.75, 0.55, 0.22)], ["apron", Color(0.16, 0.24, 0.36)]],
		},
		"voice": {"pitch": 116.0, "vowels": "aoi", "rasp": 0.3, "rate": 0.9},
	},
	{
		# Behind the prize counter at Tengoku, east side by the Boozer. He never
		# goes home that anyone's seen (TengokuParlour).
		"id": "banri", "idle": "Idle_Hands_Behind", "name": "Banri", "role": "Parlour manager", "dialogue": "pachinko_manager", "post": "pachinko",
		"face": {"seed": 74, "race": "asian", "age": 0.52},
		"look": {
			"outfit": ["male_casualsuit05", "shoes03", "toigo_gloves_short", "rehmanpolanski_moustache_viking"],
			"hair": Color(0.16, 0.15, 0.17), "top": Color(0.62, 0.16, 0.2), "legs": Color(0.24, 0.2, 0.24),
			"height": 0.98, "build": 0.94,
		},
		"voice": {"pitch": 132.0, "vowels": "eio", "rasp": 0.08, "rate": 1.12},
	},
	{
		# Behind the glass at RuneTech, west side. He goes home at curfew (RuneTech).
		"id": "magnus", "idle": "Idle_Hands_Behind", "name": "Magnus Thole", "role": "RuneTech branch associate", "dialogue": "rune_clerk", "post": "runetech",
		"face": {"seed": 68, "race": "caucasian", "age": 0.5},
		"look": {
			"outfit": ["toigo_male_suit_3", "shoes03", "rehmanpolanski_moustache_viking", "goatee"],
			"hair": Color(0.5, 0.46, 0.4), "top": Color(0.42, 0.46, 0.47), "legs": Color(0.3, 0.32, 0.33),
			"height": 1.02, "build": 0.9,
		},
		"voice": {"pitch": 124.0, "vowels": "eia", "rasp": 0.1, "rate": 1.0},
	},
	{
		# On the mats at the Sumi-ba, west side next to RuneTech. She goes home
		# at curfew (SumiBa, which puts her tattoos on and her hair up).
		"id": "sumire", "idle": "Idle_Arms_Crossed", "name": "Sumire Onda", "role": "Tattooist", "dialogue": "tattooist", "post": "tattoo",
		"face": {"seed": 5521, "race": "asian", "age": 0.45},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "joepal_medical_mouth_protection", "toigo_wool_pants", "shoes03"],
			"hair": Color(0.3, 0.3, 0.36), "top": Color(0.2, 0.22, 0.3), "legs": Color(0.24, 0.25, 0.34), "mask": Color(0.14, 0.15, 0.2),
			"height": 0.91, "build": 0.84,
			"gear": [["headband", Color(0.62, 0.1, 0.06)], ["apron", Color(0.07, 0.09, 0.2)]],
		},
		"voice": {"pitch": 172.0, "vowels": "uia", "rasp": 0.2, "rate": 0.88},
	},
	{
		# Behind Dagbore's grille at Kasuga the tailor's, west side. At curfew the
		# shutter comes down on her too (KasugaTailor).
		"id": "orie", "idle": "Idle_Arms_Crossed", "name": "Orie Kasuga", "role": "Tailor", "dialogue": "tailor", "post": "tailor",
		"face": {"seed": 27, "race": "asian", "age": 0.66},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"],
			"hair": Color(1.5, 1.5, 1.6), "top": Color(0.3, 0.4, 0.75), "legs": Color(0.25, 0.27, 0.36),
			"height": 0.88, "build": 0.82, "body": {"slight": 0.75, "old": 0.25},
			"gear": [["hood_wrap", Color(0.13, 0.2, 0.42)]],
		},
		"voice": {"pitch": 178.0, "vowels": "eoa", "rasp": 0.12, "rate": 0.95},
	},
	{
		# Behind the taps at Nigori Mizu, south side by the Boozer. At curfew he
		# goes up to his bunk in the back (NigoriMizu).
		"id": "shimizu", "idle": "Idle_Hands_On_Hips", "name": "Genzo Shimizu", "role": "Water seller", "dialogue": "water_seller", "post": "water",
		"face": {"seed": 93, "race": "asian", "age": 0.88},
		"look": {
			"outfit": ["male_casualsuit01", "toigo_ankle_boots_male", "rehmanpolanski_beard_viking"],
			"hair": Color(2.6, 2.7, 2.9), "top": Color(0.42, 0.5, 0.72),
			"height": 0.9, "build": 0.92,
			"gear": [["headband", Color(0.75, 0.8, 0.82)], ["apron", Color(0.1, 0.12, 0.16)]],
		},
		"voice": {"pitch": 132.0, "vowels": "aio", "rasp": 0.4, "rate": 1.15},
	},
	{
		# At the steamers in Fuku-Man, east side next to Arata's. He goes home
		# at curfew (FukuBuns).
		"id": "fukuda", "idle": "Idle_Hands_On_Hips", "name": "Haru Fukuda", "role": "Bun seller", "dialogue": "bun_seller", "post": "buns",
		"face": {"seed": 88, "race": "asian", "age": 0.58},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"],
			"hair": Color(0.6, 0.6, 0.62), "top": Color(0.6, 0.55, 0.42), "legs": Color(0.32, 0.29, 0.27),
			"height": 0.92, "build": 1.14,
			"gear": [["headband", Color(0.45, 0.41, 0.32)], ["apron", Color(0.24, 0.07, 0.05)]],
		},
		"voice": {"pitch": 134.0, "vowels": "aeu", "rasp": 0.15, "rate": 1.25},
	},
	{
		# At window 1 in the Residents' Association, south side by the alley.
		# She goes home at curfew (Residents), and so does Tull.
		"id": "hanada", "idle": "Idle", "name": "Kiku Hanada", "role": "Association chairwoman", "dialogue": "residents_chair", "post": "residents",
		"face": {"seed": 81, "race": "asian", "age": 0.97},
		"look": {
			"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"],
			"hair": Color(1.5, 1.52, 1.58), "skin": Color(0.72, 0.7, 0.68), "top": Color(0.5, 0.3, 0.42), "legs": Color(0.3, 0.3, 0.34),
			"height": 0.86, "build": 0.8,
			"gear": [["hair_bun", Color(0.5, 0.5, 0.53)], ["spectacles", Color(0.6, 0.45, 0.2)]],
		},
		"voice": {"pitch": 208.0, "vowels": "aei", "rasp": 0.3, "rate": 0.95},
	},
	{
		"id": "tull", "idle": "Idle_Check_Watch", "name": "Osbert Tull", "role": "Next in the queue", "dialogue": "residents_regular", "post": "residents_wait",
		"face": {"seed": 6, "race": "caucasian", "age": 0.66},
		"look": {
			"outfit": ["male_casualsuit05", "shoes03", "rehmanpolanski_moustache_viking"],
			"hair": Color(0.9, 0.85, 0.8), "top": Color(0.62, 0.5, 0.36),
			"height": 0.96, "build": 1.05,
			"gear": [["cap", Color(0.27, 0.22, 0.16)]],
		},
		"voice": {"pitch": 118.0, "vowels": "oua", "rasp": 0.25, "rate": 1.0},
	},
	{
		# At his bench in Men-ya, east side. He goes home at curfew (MenYa).
		"id": "kure", "idle": "Idle_Hands_Behind", "name": "Isamu Kure", "role": "Mask maker", "dialogue": "mask_maker", "post": "masks",
		"face": {"seed": 73, "race": "asian", "age": 0.78},
		"look": {
			"outfit": ["donitz_monk_robe", "shoes03", "rehmanpolanski_moustache_viking"],
			"hair": Color(2.3, 2.5, 2.9), "top": Color(0.42, 0.46, 0.62),
			"height": 0.95, "build": 0.84,
			"gear": [["apron", Color(0.3, 0.05, 0.035)]],
		},
		"voice": {"pitch": 104.0, "vowels": "oau", "rasp": 0.25, "rate": 0.78},
	},
	{
		# On the till at the Dag-Mart, south side by the corner. He doesn't go
		# home at all (DagMart).
		"id": "minato", "idle": "Idle", "name": "Minato", "role": "Dag-Mart trainee", "faction": "dagbore", "dialogue": "dagmart_clerk", "post": "dagmart",
		"face": {"seed": 24, "race": "asian", "age": 0.14},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes02"],
			"hair": Color(0.3, 0.27, 0.25), "top": Color(1.1, 1.05, 0.95), "legs": Color(0.26, 0.26, 0.29),
			"height": 0.96, "build": 0.86,
			"gear": [["cap", Color(0.85, 0.42, 0.05)], ["apron", Color(0.5, 0.05, 0.03)]],
		},
		"voice": {"pitch": 148.0, "vowels": "iea", "rasp": 0.12, "rate": 0.8, "wobble": 0.4},
	},
	{
		# Upstairs from him, frying something: his relief (DagMartFlat).
		"id": "minato_relief", "idle": "Idle", "name": "Minato", "role": "Dag-Mart trainee (relief)", "faction": "dagbore", "dialogue": "dagmart_relief", "post": "dagmart_flat",
		"face": {"seed": 58, "race": "asian", "age": 0.42},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02"],
			"hair": Color(0.22, 0.2, 0.19), "top": Color(0.62, 0.58, 0.48), "legs": Color(0.3, 0.28, 0.25),
			"height": 1.03, "build": 1.1,
			"gear": [["cap", Color(0.7, 0.34, 0.05)]],
		},
		"voice": {"pitch": 118.0, "vowels": "aou", "rasp": 0.25, "rate": 0.85},
	},
	{
		# At the desk in the Hall of Names, west side by the Employment Centre.
		"id": "sogabe", "idle": "Idle_Hands_Behind", "name": "Ren Sogabe", "role": "Keeper of names", "dialogue": "name_keeper", "post": "names_desk",
		"face": {"seed": 104, "race": "asian", "age": 0.46},
		"look": {
			"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"],
			"hair": Color(0.32, 0.3, 0.33), "top": Color(0.3, 0.32, 0.42), "legs": Color(0.3, 0.29, 0.31),
			"height": 0.94, "build": 0.86,
			"gear": [["headband", Color(0.74, 0.7, 0.6)], ["apron", Color(0.36, 0.05, 0.035)]],
		},
		"voice": {"pitch": 140.0, "vowels": "eoa", "rasp": 0.12, "rate": 0.85},
	},
	{
		# Up in the loft of the Hall of Names, at the terminal, day and night.
		"id": "itsuki", "idle": "Idle", "name": "Itsuki Sogabe", "role": "Ghost splicer", "dialogue": "name_splicer", "post": "names_loft",
		"face": {"seed": 61, "race": "asian", "age": 0.16},
		"look": {
			"outfit": ["sweatshirt", "cortu_cargo_pants", "trainers"],
			"hair": Color(0.5, 0.75, 0.8), "top": Color(0.2, 0.22, 0.26), "legs": Color(0.3, 0.29, 0.28),
			"height": 0.91, "build": 0.82,
			"gear": [["goggles", Color(0.2, 0.18, 0.16)]],
		},
		"voice": {"pitch": 176.0, "vowels": "iea", "rasp": 0.08, "rate": 1.2},
	},
	{
		# In front of Crew 41's board, most of the day and most of the night.
		"id": "quill", "idle": "Idle", "name": "Harl Quill", "role": "Lift hand, retired", "dialogue": "name_mourner", "post": "names_board",
		"face": {"seed": 77, "race": "caucasian", "age": 0.9},
		"look": {
			"outfit": ["male_casualsuit03", "toigo_ankle_boots_male", "jujube_newsboy_cap", "rehmanpolanski_moustache_viking"],
			"hair": Color(2.2, 2.2, 2.25), "top": Color(0.5, 0.46, 0.4), "hat": Color(0.42, 0.38, 0.34),
			"height": 0.93, "build": 0.94,
		},
		"voice": {"pitch": 110.0, "vowels": "oae", "rasp": 0.3, "rate": 0.8, "wobble": 0.4},
	},
	{
		# At the counter of the Kawaraban, west side by the Employment Centre,
		# solder on the apron. Gone at curfew; Granny isn't (NewsShop).
		"id": "fude", "idle": "Idle_Hands_On_Hips", "name": "Fude", "role": "News seller", "dialogue": "news_seller", "post": "news",
		"face": {"seed": 26, "race": "asian", "age": 0.22},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes02", "jujube_newsboy_cap"],
			"hair": Color(0.3, 0.27, 0.25), "top": Color(0.5, 0.45, 0.36), "legs": Color(0.3, 0.3, 0.36), "hat": Color(0.3, 0.2, 0.17),
			"height": 0.93, "build": 0.88,
			"gear": [["apron", Color(0.07, 0.07, 0.08)], ["scarf", Color(0.27, 0.07, 0.05)], ["goggles", Color(0.1, 0.42, 0.4)]],
		},
		"voice": {"pitch": 162.0, "vowels": "aie", "rasp": 0.12, "rate": 1.3},
	},
	{
		"id": "pip", "idle": "Idle_Check_Watch", "name": "Pip", "role": "Young scavenger", "dialogue": "scavenger",
		"walk": "Walk_Rushed", "likes": ["scavenge", "scavenge", "scavenge", "browse", "warm", "sit"], "wander": 0.35,
		# Lives off what falls down the shaft.
		"day": [{"at": 7.4, "do": "snack"}, {"at": 9.0, "do": "buy_news"}, {"at": 10.5, "do": "sell_scrap"}, {"at": 11.8, "do": "feed_pot"}, {"at": 13.0, "do": "buy_buns"}, {"at": 14.8, "do": "buy_water"}, {"at": 15.9, "do": "look_for_name"}, {"at": 17.0, "do": "sell_finds"}, {"at": 18.2, "do": "pachinko"}, {"at": 19.6, "do": "noodles"}],
		"face": {"seed": 4, "race": "caucasian", "age": 0.08},
		"look": {
			"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02", "aethelraed_unraed_cloche_hat"],
			"top": Color(0.62, 0.68, 0.5), "hat": Color(1.6, 0.7, 0.55),
			"height": 0.9, "build": 0.88,
		},
		"voice": {"pitch": 180.0, "vowels": "eia", "rasp": 0.05, "rate": 1.3, "wobble": 0.5},
	},
	{
		"id": "dunmore", "idle": "Idle_Smoke", "name": "Dunmore", "role": "Hab mechanic", "dialogue": "mechanic",
		"walk": "Walk_Heavy", "likes": ["fix", "fix", "fix", "haul", "warm", "eat", "lean"], "wander": 0.1,
		"day": [{"at": 7.0, "do": "buy_buns"}, {"at": 9.6, "do": "buy_news"}, {"at": 10.6, "do": "ask_lifts"}, {"at": 11.5, "do": "permit"}, {"at": 12.4, "do": "noodles"}, {"at": 14.2, "do": "buy_parts"}, {"at": 15.4, "do": "buy_supplies"}, {"at": 16.6, "do": "pachinko"}, {"at": 17.4, "do": "pay_respects"}, {"at": 18.3, "do": "buy_parts"}],
		"face": {"seed": 21, "race": "african", "age": 0.55},
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short", "jujube_newsboy_cap", "wdg_scruffy_beard"],
			"hair": Color(0.3, 0.27, 0.25), "height": 1.03, "build": 1.12,
		},
		"voice": {"pitch": 92.0, "vowels": "aou", "rasp": 0.3, "rate": 0.85},
	},
	{
		"id": "aske", "idle": "Idle_Hands_Behind", "name": "Brother Aske", "role": "Devotee", "dialogue": "devotee",
		"walk": "Walk_Stick", "likes": ["pray", "pray", "pray", "sit", "watch"], "wander": 0.15,
		"day": [{"at": 8.6, "do": "snack"}, {"at": 9.9, "do": "ask_lifts"}, {"at": 11.2, "do": "buy_water"}, {"at": 13.8, "do": "noodles"}, {"at": 15.0, "do": "buy_mask"}, {"at": 16.4, "do": "mending"}, {"at": 17.6, "do": "pay_respects"}, {"at": 19.0, "do": "noodles"}],
		"face": {"seed": 9, "race": "caucasian", "age": 0.85, "skin": "old_bearded"},
		"look": {
			"outfit": ["donitz_monk_robe", "donitz_monk_robe_hood", "shoes03", "rehmanpolanski_beard_viking"],
			"top": Color(1.3, 1.15, 0.9), "hat": Color(1.3, 1.15, 0.9), "hair": Color(1.5, 1.45, 1.4),
			"height": 0.97, "build": 0.92,
		},
		"voice": {"pitch": 108.0, "vowels": "oua", "rasp": 0.1, "rate": 0.75, "wobble": 0.7},
	},
	{
		"id": "rook", "idle": "Idle_Tough", "name": "Rook", "role": "Kronos King", "faction": "kronos_kings", "dialogue": "ganger",
		# A King: the night's theirs, so he doesn't go home at curfew.
		"walk": "Walk_Swagger", "likes": ["lean", "lean", "watch", "warm", "chat"], "wander": 0.3, "night_owl": true,
		# Sleeps the morning off instead. Grue doesn't serve Kings.
		"day": [{"at": 7.0, "do": "pod", "until": 12.5}, {"at": 14.4, "do": "noodles"}, {"at": 18.6, "do": "noodles"}],
		"face": {"seed": 5, "race": "caucasian", "age": 0.4, "skin": "face_tattoos"},
		"look": {
			# Kronos Kings run big: stim-pumped and broad.
			"outfit": ["cutoff_sweatshirt", "joggers", "trainers", "learning_mma_fighting_gloves"], "prints": {"cutoff_sweatshirt": "crown", "joggers": "stripes"},
			"top": Color(0.6, 0.09, 0.075), "legs": Color(0.15, 0.15, 0.16), "hair": Color(0.3, 0.28, 0.26), "wraps": Color(0.8, 0.25, 0.2),
			"height": 1.07, "build": 1.18,
			"gear": [["pauldron", Color(0.8, 0.12, 0.1)]],
		},
		"voice": {"pitch": 100.0, "vowels": "aoe", "rasp": 0.45, "rate": 1.05},
	},
	{
		# Behind window two in the Dagbore Employment Centre, west side.
		"id": "thrale", "idle": "Idle_Hands_Behind", "name": "Corvin Thrale", "role": "Intake officer", "faction": "dagbore", "dialogue": "job_clerk", "post": "jobs",
		"face": {"seed": 47, "race": "caucasian", "age": 0.58},
		"look": {
			"outfit": ["toigo_male_suit_3", "shoes03"],
			"hair": Color(0.38, 0.35, 0.33), "top": Color(0.72, 0.62, 0.52),
			"height": 1.04, "build": 0.9,
		},
		"voice": {"pitch": 104.0, "vowels": "eia", "rasp": 0.08, "rate": 0.9},
	},
	# Queueing at the other two windows, which don't open. They give it up at
	# curfew and are back in the morning.
	{
		"id": "tull", "idle": "Idle_Arms_Crossed", "name": "Tull", "role": "Foundry hand", "dialogue": "job_docked", "post": "jobs_line", "commutes": true,
		"face": {"seed": 63, "race": "african", "age": 0.5},
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "jujube_newsboy_cap"],
			"hair": Color(0.3, 0.27, 0.25), "top": Color(0.85, 0.72, 0.58), "hat": Color(0.6, 0.5, 0.42),
			"height": 1.02, "build": 1.1,
		},
		"voice": {"pitch": 90.0, "vowels": "aou", "rasp": 0.4, "rate": 0.9},
	},
	{
		"id": "oster", "idle": "Idle", "name": "Bram Oster", "role": "Injured hauler", "dialogue": "job_hurt", "post": "jobs_line", "commutes": true,
		"face": {"seed": 82, "race": "caucasian", "age": 0.78},
		"look": {
			"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "toigo_ankle_boots_male", "wdg_scruffy_beard"],
			"hair": Color(1.2, 1.15, 1.1), "top": Color(0.6, 0.5, 0.42), "legs": Color(0.6, 0.58, 0.52),
			"height": 0.97, "build": 1.0,
		},
		"voice": {"pitch": 106.0, "vowels": "oea", "rasp": 0.35, "rate": 0.8},
	},
	{
		"id": "wick", "idle": "Idle_Check_Watch", "name": "Wick", "role": "Day labourer", "dialogue": "job_hopeful", "post": "jobs_line", "commutes": true,
		"face": {"seed": 14, "race": "asian", "age": 0.12},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes02"],
			"hair": Color(0.3, 0.27, 0.25), "top": Color(0.7, 0.42, 0.42), "legs": Color(0.55, 0.52, 0.48),
			"height": 0.95, "build": 0.9,
		},
		"voice": {"pitch": 150.0, "vowels": "eia", "rasp": 0.05, "rate": 1.2},
	},
	{
		# At the company outlet out the back (CompanyOutlet).
		"id": "pell", "idle": "Idle_Hands_On_Hips", "name": "Orrin Pell", "role": "Outlet storeman", "faction": "dagbore", "dialogue": "outlet_clerk", "post": "outlet",
		"face": {"seed": 36, "race": "african", "age": 0.74},
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "wdg_scruffy_beard"],
			"hair": Color(0.5, 0.53, 0.57), "top": Color(0.62, 0.36, 0.2),
			"height": 0.97, "build": 1.02,
		},
		"voice": {"pitch": 96.0, "vowels": "oae", "rasp": 0.45, "rate": 0.85},
	},
]
## Drifters fill out the crowd: random looks and names, shared lines.
const DRIFTERS := 4
## A day each, in turn. The drifters have no hab to go home to at curfew, so
## they sleep at the pods; the hab dwellers go home.
const DRIFTER_DAYS: Array[Array] = [
	[{"at": 7.6, "do": "noodles"}, {"at": 9.3, "do": "buy_news"}, {"at": 10.2, "do": "buy_mask"}, {"at": 11.0, "do": "sell_scrap"}, {"at": 12.6, "do": "pachinko"}, {"at": 13.8, "do": "mending"}, {"at": 14.8, "do": "snack"}, {"at": 16.2, "do": "pay_respects"}, {"at": 17.5, "do": "sell_finds"}, {"at": 18.8, "do": "buy_basics"}, {"at": 20.2, "do": "pod", "until": 6.4}],
	[{"at": 8.0, "do": "snack"}, {"at": 9.0, "do": "buy_water"}, {"at": 10.0, "do": "look_for_name"}, {"at": 11.0, "do": "permit"}, {"at": 12.0, "do": "buy_buns"}, {"at": 13.3, "do": "mending"}, {"at": 14.6, "do": "pachinko"}, {"at": 15.7, "do": "pay_respects"}, {"at": 16.8, "do": "noodles"}, {"at": 17.8, "do": "see_flash"}, {"at": 18.8, "do": "buy_supplies"}],
	[{"at": 9.3, "do": "sell_finds"}, {"at": 11.2, "do": "buy_mask"}, {"at": 13.2, "do": "buy_buns"}, {"at": 14.5, "do": "feed_pot"}, {"at": 15.6, "do": "ask_lifts"}, {"at": 17.4, "do": "buy_water"}, {"at": 19.2, "do": "noodles"}, {"at": 20.6, "do": "pod", "until": 7.1}],
	[{"at": 10.0, "do": "buy_supplies"}, {"at": 11.0, "do": "permit"}, {"at": 12.0, "do": "buy_news"}, {"at": 13.0, "do": "buy_basics"}, {"at": 14.0, "do": "noodles"}, {"at": 15.1, "do": "see_flash"}, {"at": 16.2, "do": "buy_parts"}, {"at": 17.1, "do": "buy_rounds"}, {"at": 18.0, "do": "sell_finds"}, {"at": 20.0, "do": "noodles"}],
]
const DRIFTER_LIKES: Array[String] = ["warm", "warm", "eat", "browse", "chat", "chat", "squat", "watch", "pray", "sit", "sit", "sit", "lean", "haul"]
## How each of the drifters walks, in turn.
const DRIFTER_WALKS: Array[String] = ["Walk_Limp", "Walk_Pockets", "Walk_Drunk", "Walk_Easy"]


## Every NPC for the atrium: the named cast plus drifters, made from `seed`
## so the crowd looks the same every run.
static func atrium(rng_seed := 77) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var people := ATRIUM.duplicate(true)
	for person: Dictionary in people:
		person["look"]["face"] = face_for(person.get("face", {}))
	var names := DRIFTER_NAMES.duplicate()
	for i in DRIFTERS:
		var drifter_name: String = names.pop_at(rng.randi() % names.size())
		people.append({
			"id": "drifter_%s" % drifter_name.to_lower(), "name": drifter_name, "role": ["Drifter", "Hab dweller"][i % 2],
			"dialogue": "drifter", "walk": DRIFTER_WALKS[i % DRIFTER_WALKS.size()], "likes": DRIFTER_LIKES, "wander": 0.3,
			"day": DRIFTER_DAYS[i % DRIFTER_DAYS.size()],
			"look": random_look(rng),
			"voice": {"pitch": rng.randf_range(95.0, 150.0), "vowels": ["aeo", "eiu", "aou", "aeiou"][rng.randi() % 4], "rasp": rng.randf_range(0.05, 0.4), "rate": rng.randf_range(0.85, 1.15)},
		})
	return people


## A scruffy look: a random face (NpcFace), a random outfit from the
## wardrobe (NpcOutfit) and rag colours to tint it.
static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var face := NpcFace.random(rng)
	var hair: Color = HAIRS[rng.randi() % HAIRS.size()]
	if face["race"] != "caucasian":
		hair = HAIRS[4]
	if face["age"] > 0.75:
		hair = Color(1.35, 1.3, 1.25)
	var outfit := random_outfit(rng)
	outfit.append_array(_hairstyle(rng, face["race"], outfit))
	return {
		"face": face,
		"outfit": outfit,
		"skin": Color(1.0, 1.0, 1.0) * rng.randf_range(0.92, 1.05),
		"hair": hair,
		"bald": rng.randf() < 0.2,
		"top": RAGS[rng.randi() % RAGS.size()],
		"legs": RAGS[rng.randi() % RAGS.size()] * 0.85,
		"boots": Color(1.0, 1.0, 1.0) * rng.randf_range(0.6, 1.0),
		"wraps": RAGS[rng.randi() % RAGS.size()],
		"hat": RAGS[rng.randi() % RAGS.size()],
		"height": rng.randf_range(0.94, 1.04),
		"build": rng.randf_range(0.92, 1.1),
	}


## Something other than the plain short cut, for about half of those with
## nothing on their heads. Drawn apart from `rng`, which stays where it was.
static func _hairstyle(rng: RandomNumberGenerator, race: String, outfit: Array) -> Array:
	var own := RandomNumberGenerator.new()
	own.seed = rng.state
	if own.randf() < 0.45 or NpcOutfit.covers_head(outfit) or outfit.any(func(item: String) -> bool: return NpcOutfit.slot_of(item) == "head"):
		return []
	var styles: Array = ["afro01", "afro01", "short04", "ponytail01"] if race == "african" else ["ponytail01", "short04", "o4saken_long01", "sonntag78_junglebook_hair"]
	return [styles[own.randi() % styles.size()]]


## A random set of wardrobe items (NpcOutfit): either a one-piece outfit or a
## top and trousers, footwear, and maybe a hat, gloves, a beard or a mask.
## Robes and good suits are left to named characters.
static func random_outfit(rng: RandomNumberGenerator) -> Array:
	var pick := func(slot: String) -> String:
		var items: Array = NpcOutfit.ITEMS[slot]
		return items[rng.randi() % items.size()]
	var outfit: Array = []
	if rng.randf() < 0.35:
		outfit.append(["male_casualsuit01", "male_casualsuit03", "male_casualsuit05", "male_worksuit01"][rng.randi() % 4])
	else:
		# The mail tunic is Kronos Kings kit.
		outfit.append(["toigo_fisherman_sweater", "toigo_fisherman_sweater", "toigo_basic_tucked_t-shirt"][rng.randi() % 3])
		outfit.append(["cortu_cargo_pants", "toigo_wool_pants", "rehmanpolanski_viking_pants"][rng.randi() % 3])
	# Tall boots only go under the wraps they were made for; elsewhere they poke through.
	var feet := ["toigo_ankle_boots_male", "shoes02", "shoes03"]
	if "rehmanpolanski_viking_pants" in outfit:
		feet.append("rehmanpolanski_viking_boots")
	outfit.append(feet[rng.randi() % feet.size()])
	var hat := rng.randf()
	if hat < 0.5:
		outfit.append(["jujube_newsboy_cap", "aethelraed_unraed_cloche_hat", "aethelraed_unraed_cloche_hat", "fedora01", "culturalibre_motorcycle_helmet"][rng.randi() % 5])
	if rng.randf() < 0.3:
		outfit.append(pick.call("hands"))
	if rng.randf() < 0.3:
		outfit.append(pick.call("beard"))
	elif rng.randf() < 0.1:
		outfit.append("joepal_medical_mouth_protection")
	return outfit


## A named character's face from their "face" entry.
static func face_for(spec: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = spec.get("seed", 1)
	var options := {}
	for key: String in ["race", "age"]:
		if spec.has(key):
			options[key] = spec[key]
	var face := NpcFace.random(rng, options)
	if spec.has("skin"):
		face["skin_texture"] = spec["skin"]
	return face

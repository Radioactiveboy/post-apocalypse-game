class_name TunnelFolk
extends RefCounted
## Everybody who lives or works in the service ways behind Floor 1's flats, and
## where they are through the day (TunnelRoutine). TunnelLife brings them in.
##
## PLACES are on FirstFloorBackways' plan (x, z):
##   at, look   where they stand, and what they face
##   sit        an action to sit or lean in: `at` is the middle of the seat
##   hold       things to do there now and then (Npc.ACTIONS, "" for nothing)
##   gone       out of sight: home, or somewhere you can't follow
## PEOPLE: id -> who they are, and
##   plan       [from this hour, [places]], in order. Before the first, the last
##   fixed      never walks: there when it's time to be, and then not
##   child      small
##   kit        "dagbore" for the armour
##   if/unless  flags (DialogueState.allows()); without, they're gone

const PLACES := {
	# Out of the way: each of these is a way off the floor.
	"out_east": {"at": Vector2(7.9, 22.0), "look": Vector2(7.9, 20.0), "gone": true},
	"out_north": {"at": Vector2(22.0, 11.9), "look": Vector2(20.0, 11.9), "gone": true},
	"out_lift": {"at": Vector2(39.6, -4.1), "look": Vector2(42.0, -4.1), "gone": true},
	"out_shelf": {"at": Vector2(26.6, 44.4), "look": Vector2(20.0, 45.4), "gone": true},
	"out_sump": {"at": Vector2(56.4, 33.4), "look": Vector2(50.0, 33.4), "gone": true},
	# The wash house.
	"tub_1": {"at": Vector2(12.1, 37.45), "look": Vector2(12.1, 39.0), "hold": ["stir", "counter", ""]},
	"tub_2": {"at": Vector2(14.7, 37.45), "look": Vector2(14.7, 39.0), "hold": ["stir", "counter", "stir"]},
	"tub_3": {"at": Vector2(17.3, 37.45), "look": Vector2(17.3, 39.0), "hold": ["counter", "stir"]},
	"mangle": {"at": Vector2(17.55, 35.8), "look": Vector2(18.6, 35.8), "hold": ["counter"]},
	"folding": {"at": Vector2(17.1, 33.75), "look": Vector2(18.3, 33.75), "hold": ["counter", "", "counter"]},
	"wash_door": {"at": Vector2(13.0, 33.3), "look": Vector2(13.2, 31.0), "hold": [""]},
	"wash_bench": {"at": Vector2(11.05, 34.6), "look": Vector2(14.0, 34.6), "sit": "sit_forward"},
	# The Lines.
	"lines_1": {"at": Vector2(7.95, 35.6), "look": Vector2(7.95, 37.0), "hold": ["counter", ""]},
	"lines_2": {"at": Vector2(7.95, 38.5), "look": Vector2(8.9, 38.2), "hold": ["rummage", "", "counter"]},
	"lines_3": {"at": Vector2(7.95, 41.4), "look": Vector2(7.95, 40.0), "hold": ["counter", ""]},
	# Boiler 1-NE.
	"firebox": {"at": Vector2(34.75, 4.7), "look": Vector2(36.5, 4.7), "hold": ["warm", "warm_rub", ""]},
	"gauges": {"at": Vector2(37.5, 9.25), "look": Vector2(37.5, 10.4), "hold": ["screw", "", ""]},
	"boiler_log": {"at": Vector2(39.1, 9.1), "look": Vector2(39.1, 10.4), "hold": ["type"]},
	"boiler_tap": {"at": Vector2(40.4, 8.5), "look": Vector2(41.2, 9.9), "hold": ["screw", "hammer", ""]},
	# The shrine.
	"altar": {"at": Vector2(24.35, 20.4), "look": Vector2(22.0, 20.4), "hold": ["kneel"]},
	"altar_side": {"at": Vector2(23.9, 20.0), "look": Vector2(28.0, 20.6), "hold": ["explain", "", "talk"]},
	"shrine_wall": {"at": Vector2(26.3, 24.55), "look": Vector2(26.6, 25.4), "hold": ["", "kneel"]},
	"pew_1": {"at": Vector2(24.4, 18.0), "look": Vector2(22.0, 18.0), "sit": "sit_forward"},
	"pew_2": {"at": Vector2(25.9, 18.6), "look": Vector2(22.0, 18.6), "sit": "sit"},
	"pew_3": {"at": Vector2(25.9, 22.3), "look": Vector2(22.0, 22.3), "sit": "sit_forward"},
	"pew_4": {"at": Vector2(24.4, 22.8), "look": Vector2(22.0, 22.8), "sit": "sit"},
	"pew_5": {"at": Vector2(27.4, 18.2), "look": Vector2(22.0, 18.2), "sit": "sit_forward"},
	"pew_6": {"at": Vector2(27.4, 22.7), "look": Vector2(22.0, 22.7), "sit": "sit"},
	# The den, and its sweat room.
	"den_sofa_1": {"at": Vector2(33.5, 48.0), "look": Vector2(33.5, 45.0), "sit": "sit"},
	"den_sofa_2": {"at": Vector2(34.6, 48.0), "look": Vector2(34.6, 45.0), "sit": "sit_forward"},
	"den_fire": {"at": Vector2(34.0, 44.9), "look": Vector2(34.0, 45.9), "hold": ["warm", "warm_rub", ""]},
	"den_table": {"at": Vector2(31.9, 43.9), "look": Vector2(30.0, 42.7), "hold": ["talk", "argue", ""]},
	"den_sulk": {"at": Vector2(32.0, 47.9), "look": Vector2(30.0, 45.0), "hold": [""]},
	"den_door": {"at": Vector2(28.6, 46.6), "look": Vector2(26.0, 45.4), "hold": [""]},
	"sweat_1": {"at": Vector2(41.0, 48.3), "look": Vector2(41.6, 45.0), "sit": "sit_forward"},
	"sweat_2": {"at": Vector2(43.6, 48.3), "look": Vector2(43.0, 45.0), "sit": "sit"},
	# The still.
	"still_column": {"at": Vector2(48.5, 22.95), "look": Vector2(48.6, 24.4), "hold": ["screw", "", "counter"]},
	"still_table": {"at": Vector2(47.75, 20.3), "look": Vector2(46.6, 19.4), "hold": ["counter", ""]},
	"still_door": {"at": Vector2(46.9, 21.4), "look": Vector2(44.0, 21.4), "hold": [""]},
	# The porters' stops.
	"load_lift": {"at": Vector2(37.0, -3.9), "look": Vector2(40.0, -3.9), "hold": ["rummage"]},
	"drop_boiler": {"at": Vector2(31.6, 8.4), "look": Vector2(33.4, 7.4), "hold": ["rummage", ""]},
	"drop_drip": {"at": Vector2(31.4, 30.0), "look": Vector2(29.0, 32.0), "hold": ["", "rummage"]},
	"drop_hatch": {"at": Vector2(12.9, 28.9), "look": Vector2(12.4, 27.4), "hold": ["talk", "rummage"]},
	"drop_chute": {"at": Vector2(3.6, 29.2), "look": Vector2(1.6, 29.9), "hold": ["rummage"]},
	"drop_alley": {"at": Vector2(25.0, 40.4), "look": Vector2(25.0, 44.0), "hold": ["", "argue"]},
	# Where children get to.
	"play_tile": {"at": Vector2(3.6, 31.0), "look": Vector2(5.0, 30.6), "hold": ["crouch", "talk"]},
	"play_tile_2": {"at": Vector2(5.0, 31.2), "look": Vector2(3.8, 30.8), "hold": ["crouch", "explain"]},
	"play_drip": {"at": Vector2(25.9, 35.2), "look": Vector2(27.4, 33.4), "hold": ["", "crouch"]},
	"play_drip_2": {"at": Vector2(29.2, 35.1), "look": Vector2(27.4, 33.4), "hold": ["explain", ""]},
	"play_flues": {"at": Vector2(30.6, 21.9), "look": Vector2(33.0, 22.9), "hold": ["", "crouch"]},
	"play_lines": {"at": Vector2(7.5, 42.3), "look": Vector2(7.9, 39.0), "hold": ["", "explain"]},
	"play_chute": {"at": Vector2(3.0, 28.6), "look": Vector2(1.6, 29.9), "hold": ["", "crouch"]},
	"play_alley": {"at": Vector2(24.2, 41.9), "look": Vector2(25.4, 40.0), "hold": ["crouch", ""]},
	# The hatches: the backs of the kitchens on Tile Street.
	"hatch_1": {"at": Vector2(12.4, 26.55), "look": Vector2(12.4, 29.0), "hold": ["stir", "chop", "stir"]},
	"hatch_3": {"at": Vector2(18.4, 26.55), "look": Vector2(18.4, 29.0), "hold": ["chop", "counter"]},
	"eat_1": {"at": Vector2(11.9, 28.35), "look": Vector2(12.4, 27.0), "hold": ["eat", "", "eat"]},
	"eat_2": {"at": Vector2(13.9, 28.9), "look": Vector2(12.8, 28.2), "hold": ["eat", "talk"]},
	"eat_3": {"at": Vector2(18.1, 28.35), "look": Vector2(18.4, 27.0), "hold": ["eat", ""]},
	"wait_1": {"at": Vector2(6.9, 31.85), "look": Vector2(6.9, 29.0), "sit": "sit"},
	"wait_2": {"at": Vector2(17.4, 31.85), "look": Vector2(17.4, 29.0), "sit": "sit_forward"},
	"barrel_w": {"at": Vector2(18.0, 44.95), "look": Vector2(18.9, 45.2), "hold": ["warm", "warm_blow", "warm_rub"]},
	"barrel_e": {"at": Vector2(19.9, 45.5), "look": Vector2(18.9, 45.2), "hold": ["warm", "warm_rub", ""]},
	# The night market, at the bottom of the Drip: five with their backs to the wall.
	"stall_0": {"at": Vector2(27.4, 28.35), "look": Vector2(27.4, 32.0), "hold": ["stir", "stir", ""]},
	"stall_1": {"at": Vector2(22.3, 34.2), "look": Vector2(26.0, 34.0), "hold": ["sit_ground"]},
	"stall_2": {"at": Vector2(22.3, 37.4), "look": Vector2(26.0, 36.8), "hold": ["sit_ground"]},
	"stall_3": {"at": Vector2(28.9, 38.5), "look": Vector2(28.6, 35.0), "hold": ["", "counter"]},
	"stall_4": {"at": Vector2(32.45, 37.2), "look": Vector2(29.0, 36.6), "hold": ["sit_ground"]},
	"browse_0": {"at": Vector2(26.6, 30.5), "look": Vector2(27.2, 28.6), "hold": ["eat", "talk", ""]},
	"browse_1": {"at": Vector2(24.5, 34.1), "look": Vector2(22.6, 34.2), "hold": ["talk", "crouch", ""]},
	"browse_2": {"at": Vector2(24.4, 36.6), "look": Vector2(22.6, 37.4), "hold": ["", "argue"]},
	"browse_3": {"at": Vector2(28.2, 36.5), "look": Vector2(28.8, 38.4), "hold": ["talk", ""]},
	"browse_4": {"at": Vector2(30.4, 36.2), "look": Vector2(32.3, 37.1), "hold": ["", "talk"]},
	# And in the Sump, if that's where it's had to go.
	"sump_0": {"at": Vector2(53.9, 32.3), "look": Vector2(52.6, 34.0), "hold": ["stir", "stir", ""]},
	"sump_1": {"at": Vector2(47.0, 35.0), "look": Vector2(47.6, 33.0), "hold": ["sit_ground"]},
	"sump_2": {"at": Vector2(50.1, 29.5), "look": Vector2(50.0, 33.0), "hold": ["sit_ground"]},
	"sump_3": {"at": Vector2(53.0, 38.3), "look": Vector2(53.0, 35.0), "hold": ["", "counter"]},
	"sump_4": {"at": Vector2(50.0, 35.3), "look": Vector2(50.0, 33.2), "hold": ["sit_ground"]},
	"wade_0": {"at": Vector2(52.0, 33.5), "look": Vector2(53.8, 32.4), "hold": ["eat", ""]},
	"wade_1": {"at": Vector2(47.9, 33.2), "look": Vector2(47.1, 34.9), "hold": ["talk", ""]},
	"wade_2": {"at": Vector2(50.2, 31.9), "look": Vector2(50.1, 29.7), "hold": ["", "talk"]},
	"wade_3": {"at": Vector2(52.9, 36.2), "look": Vector2(53.0, 38.2), "hold": ["", "argue"]},
	"wade_4": {"at": Vector2(51.3, 33.6), "look": Vector2(50.2, 35.2), "hold": ["talk", ""]},
	# Where they scatter to.
	"hide_0": {"at": Vector2(31.4, 21.0), "look": Vector2(31.4, 27.0), "gone": true},
	"hide_1": {"at": Vector2(25.9, 44.3), "look": Vector2(25.0, 40.0), "gone": true},
	"hide_2": {"at": Vector2(23.9, 44.9), "look": Vector2(25.0, 40.0), "gone": true},
	"hide_3": {"at": Vector2(40.5, 33.4), "look": Vector2(33.0, 33.4), "gone": true},
	"hide_4": {"at": Vector2(43.4, 29.0), "look": Vector2(33.0, 33.4), "gone": true},
	# Those with somebody to watch for.
	"listen": {"at": Vector2(24.0, 40.35), "look": Vector2(26.0, 36.0), "hold": ["", ""]},
	"watch_east": {"at": Vector2(8.3, 24.6), "look": Vector2(7.9, 30.0), "hold": [""]},
	"watch_north": {"at": Vector2(23.0, 12.3), "look": Vector2(31.0, 11.9), "hold": [""]},
	"kings_cut": {"at": Vector2(25.1, 29.6), "look": Vector2(27.4, 33.4), "hold": [""]},
	"behind": {"at": Vector2(24.9, 26.45), "look": Vector2(28.0, 26.4), "hold": ["sit_ground", ""]},
}

const WHEREVER: Array = ["eat_1", "eat_2", "eat_3", "wait_1", "wait_2", "barrel_w", "barrel_e", "pew_5", "pew_6"]
const PLAY: Array = ["play_tile", "play_tile_2", "play_drip", "play_drip_2", "play_flues", "play_lines", "play_chute", "play_alley"]
const BROWSE: Array = ["browse_0", "browse_1", "browse_2", "browse_3", "browse_4"]

const BONE := Color(0.62, 0.56, 0.45)
const SOAP := Color(0.34, 0.46, 0.52)

const PEOPLE := {
	# --- The wash house ---
	"tun_bett": {
		"name": "Bett Marrow", "role": "Runs the wash house", "dialogue": "tun_bett", "idle": "Idle_Hands_On_Hips",
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "toigo_ankle_boots_male"], "top": Color(0.5, 0.42, 0.36), "legs": Color(0.24, 0.24, 0.28), "hair": Color(0.74, 0.7, 0.66), "height": 0.95, "build": 1.16, "gear": [["hair_bun", Color(0.42, 0.4, 0.38)], ["apron", Color(0.46, 0.44, 0.38)]]},
		"face": {"seed": 9011, "race": "caucasian", "age": 0.72}, "voice": {"pitch": 150.0, "vowels": "oae", "rasp": 0.4, "rate": 1.0},
		"examine": "Forearms like a docker's, pink to the elbow. She looks at your collar first, and then your cuffs, and then, if there's time, at you.",
		"lines": ["Nell! Cold for blood! COLD for blood!", "Who's put a red sock in with the nurse's whites?", "If you're stood there, you're drying something.", "Steam does your chest good. Ask anybody who's still alive."],
		"plan": [[5.5, ["tub_1", "folding", "wash_door", "mangle"]], [21.5, ["out_east"]]],
	},
	"tun_ivy": {
		"name": "Ivy", "role": "Washerwoman", "dialogue": "tun_ivy", "idle": "Idle_Old",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes02"], "top": SOAP, "legs": Color(0.3, 0.26, 0.24), "hair": Color(1.4, 1.4, 1.38), "height": 0.88, "build": 0.9, "gear": [["hood_wrap", Color(0.5, 0.3, 0.26)], ["apron", BONE]]},
		"face": {"seed": 9021, "race": "african", "age": 0.95}, "voice": {"pitch": 172.0, "vowels": "eai", "rasp": 0.35, "rate": 1.1},
		"examine": "Tiny, and older than the boiler. She's wringing out a pair of trousers bigger than she is, and they're losing.",
		"lines": ["You can tell a marriage by the sheets.", "I said to her, I said, that's not gravy.", "Ooh, my hands. They've gone like raisins. They went years ago.", "He's been wearing the same shirt since the funeral. I don't like to say."],
		"plan": [[6.0, ["tub_2", "wash_bench", "tub_2"]], [18.5, ["pew_4"]], [20.5, ["out_east"]]],
	},
	"tun_nell": {
		"name": "Nell Arkin", "role": "Washerwoman", "dialogue": "tun_nell", "idle": "Idle_Wait", "unless": "tun_nell_told",
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03", "ponytail01"], "top": Color(0.36, 0.4, 0.46), "legs": Color(0.26, 0.26, 0.3), "hair": Color(0.28, 0.16, 0.1), "height": 0.96, "build": 0.84, "gear": [["apron", BONE], ["scarf", Color(0.3, 0.34, 0.3)]]},
		"face": {"seed": 9031, "race": "caucasian", "age": 0.3}, "voice": {"pitch": 184.0, "vowels": "eia", "rasp": 0.1, "rate": 0.95},
		"examine": "She's got a scarf on, in all this steam, and she's wearing it high. There's one shirt she keeps putting back in the water. It looks clean to you. She doesn't look as if she's slept.",
		"lines": ["(Quietly.) Come out. Come OUT, will you.", "Did somebody knock? I thought somebody knocked.", "It's only steam. It's in my eyes."],
		"plan": [[6.0, ["tub_3", "mangle", "tub_3"]], [19.5, ["folding"]], [22.5, ["wash_bench"]]],
	},
	"tun_mags": {
		"name": "Mags", "role": "Minds the Lines", "dialogue": "tun_mags", "idle": "Idle_Arms_Crossed",
		"look": {"outfit": ["sweatshirt", "toigo_wool_pants", "toigo_ankle_boots_male"], "top": Color(0.44, 0.2, 0.2), "legs": Color(0.2, 0.22, 0.24), "hair": Color(0.5, 0.2, 0.1), "height": 1.0, "build": 1.0, "gear": [["beanie", Color(0.2, 0.3, 0.3)], ["satchel", Color(0.3, 0.22, 0.14)]]},
		"face": {"seed": 9041, "race": "caucasian", "age": 0.55}, "voice": {"pitch": 140.0, "vowels": "aoe", "rasp": 0.3, "rate": 1.15},
		"examine": "A mouth full of pegs and a coat made entirely of other people's pockets. She's memorised what you're wearing, in case it turns up here later.",
		"lines": ["Hands OFF the nice sheets.", "That's been up since spring. I don't think he's coming back for it.", "There's a pair of long johns here that could tell you a story.", "I know every sock. I'm not proud of it."],
		"plan": [[7.0, ["lines_1", "lines_2", "lines_3"]], [20.0, ["eat_2"]], [21.5, ["out_shelf"]]],
	},
	# --- Boiler 1-NE ---
	"tun_coke": {
		"name": "Coke", "role": "Nobody on shift", "dialogue": "tun_coke", "idle": "Idle_Weary",
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short", "wdg_scruffy_beard"], "top": Color(0.26, 0.24, 0.22), "hair": Color(0.2, 0.16, 0.12), "height": 1.02, "build": 1.0, "gear": [["goggles", Color(1.0, 0.6, 0.2)], ["scarf", Color(0.5, 0.16, 0.1)]]},
		"face": {"seed": 9051, "race": "asian", "age": 0.5}, "voice": {"pitch": 98.0, "vowels": "oae", "rasp": 0.45, "rate": 0.9},
		"examine": "Black from the collar up and pale from the goggles out, like a photograph of an owl. There's a camp bed behind the boiler, and a mug, and a uniform on a hook that's never been issued to anybody.",
		"lines": ["Come on, girl. Come ON. Don't do this to me.", "She was up at ten o'clock. She was fine at ten o'clock.", "They'll say it's me. They always say it's me.", "You're all right. You're all right. That's only a noise."],
		"plan": [[0.0, ["gauges", "firebox", "boiler_tap"]], [3.0, ["firebox"]], [7.0, ["boiler_log", "gauges", "firebox"]], [18.0, ["eat_3"]], [19.5, ["gauges", "boiler_tap", "firebox"]]],
	},
	# --- The shrine ---
	"tun_ansel": {
		"name": "Brother Ansel", "role": "Keeps the shrine", "dialogue": "tun_ansel", "idle": "Idle_Hands_Behind",
		"look": {"outfit": ["donitz_monk_robe", "donitz_monk_robe_hood_down", "toigo_ankle_boots_male"], "top": Color(0.3, 0.12, 0.1), "hair": Color(0.6, 0.56, 0.5), "height": 1.03, "build": 0.88},
		"face": {"seed": 9061, "race": "african", "age": 0.66}, "voice": {"pitch": 108.0, "vowels": "aoe", "rasp": 0.2, "rate": 0.85},
		"examine": "His robe's been a curtain. He's got candle wax up both sleeves and a smile like somebody who's been told a secret and can't keep it in.",
		"lines": ["Shh. Listen. ...No. I thought.", "He sees through glass. He'll see through us.", "Mind the candles. They're other people's.", "I've waited my whole life to be answered. I keep wanting to tidy up."],
		"plan": [[0.0, ["shrine_wall", "altar"]], [7.0, ["altar", "shrine_wall", "altar_side"]], [18.5, ["altar_side"]], [21.0, ["altar", "shrine_wall"]]],
	},
	"tun_faith_0": {
		"role": "Shard-watcher", "idle": "Idle_Old", "dialogue": "tun_faithful",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes02"], "top": Color(0.3, 0.3, 0.26), "legs": Color(0.2, 0.2, 0.2), "hair": Color(1.3, 1.3, 1.28), "height": 0.9, "build": 0.88, "gear": [["scarf", Color(0.4, 0.1, 0.08)]]},
		"face": {"seed": 9071, "race": "caucasian", "age": 0.9}, "voice": {"pitch": 160.0, "vowels": "eai", "rasp": 0.4, "rate": 0.9},
		"examine": "She's holding a photograph face down on her knee, and patting it, the way you'd settle a child.",
		"lines": ["It knocked for my sister. I was sat right here.", "He hears everybody in here. He just can't hear them all at once."],
		"plan": [[0.0, ["pew_1"]], [9.0, ["out_east"]], [17.5, ["pew_1"]]],
	},
	"tun_faith_1": {
		"role": "Shard-watcher", "idle": "Idle", "dialogue": "tun_faithful",
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "jujube_newsboy_cap"], "top": Color(0.34, 0.3, 0.22), "hat": Color(0.2, 0.2, 0.2), "hair": Color(0.3, 0.22, 0.16), "height": 1.0, "build": 1.02},
		"face": {"seed": 9081, "race": "caucasian", "age": 0.6}, "voice": {"pitch": 100.0, "vowels": "oae", "rasp": 0.4, "rate": 0.9},
		"examine": "Still in his works clothes, asleep with his eyes open. There's a second cap on the pew next to him, a smaller one.",
		"lines": ["I don't ask for anything. I just come in and sit.", "It's the only place that's warm and nobody's shouting."],
		"plan": [[18.0, ["pew_3"]], [22.0, ["out_north"]]],
	},
	"tun_faith_2": {
		"role": "Shard-watcher", "idle": "Idle", "dialogue": "tun_faithful",
		"look": {"outfit": ["sweatshirt", "cortu_cargo_pants", "trainers"], "top": Color(0.2, 0.26, 0.3), "legs": Color(0.24, 0.22, 0.2), "hair": Color(0.12, 0.1, 0.1), "height": 0.97, "build": 0.86},
		"face": {"seed": 9091, "race": "asian", "age": 0.2}, "voice": {"pitch": 148.0, "vowels": "aei", "rasp": 0.1, "rate": 1.1},
		"examine": "Young, and embarrassed to be here. They've written something on a slip of paper and folded it until it won't fold any more.",
		"lines": ["I'm only waiting for somebody.", "Do you have to say it out loud? Or can you just think it?"],
		"plan": [[18.5, ["pew_2"]], [21.5, ["out_east"]]],
	},
	"tun_faith_3": {
		"role": "New to the shrine", "idle": "Idle_Wait", "dialogue": "tun_faithful", "if": "tun_wen_kept",
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"], "top": Color(0.4, 0.34, 0.28), "legs": Color(0.2, 0.2, 0.24), "hair": Color(0.4, 0.3, 0.2), "height": 0.98, "build": 0.95, "gear": [["scarf", Color(0.42, 0.08, 0.07)]]},
		"face": {"seed": 9101, "race": "caucasian", "age": 0.44}, "voice": {"pitch": 158.0, "vowels": "eao", "rasp": 0.2, "rate": 1.0},
		"examine": "She's come up from the ground floor, with a cushion and a flask. She's planning to be here for the next one.",
		"lines": ["Is this seat taken? I've come about the knocking.", "They say it says goodnight. In actual words!"],
		"plan": [[0.0, ["pew_5"]], [6.0, ["out_lift"]], [14.0, ["pew_5"]]],
	},
	"tun_faith_4": {
		"role": "New to the shrine", "idle": "Idle_Look_Around", "dialogue": "tun_faithful", "if": "tun_wen_kept",
		"look": {"outfit": ["male_casualsuit03", "shoes02"], "top": Color(0.3, 0.3, 0.34), "hair": Color(0.7, 0.66, 0.6), "height": 1.0, "build": 1.1},
		"face": {"seed": 9111, "race": "african", "age": 0.7}, "voice": {"pitch": 92.0, "vowels": "oau", "rasp": 0.3, "rate": 0.9},
		"examine": "Good shoes. He's left them by the door, and he keeps looking round to check on them.",
		"lines": ["My wife sent me. She wants to know if it does Thursdays.", "I knocked, and it knocked back. I've had to sit down."],
		"plan": [[12.0, ["pew_6"]], [23.0, ["out_lift"]]],
	},
	# --- The Kings' den ---
	"tun_dregg": {
		"name": "Dregg", "role": "Spotter", "dialogue": "tun_dregg", "idle": "Idle_Tough", "faction": "kronos_kings", "kings": 1,
		"face": {"seed": 9121, "race": "caucasian", "age": 0.3}, "voice": {"pitch": 84.0, "vowels": "oau", "rasp": 0.4, "rate": 1.0},
		"examine": "Neck like a bollard. He's got the dice in his fist and he's whispering to them.",
		"lines": ["Come on. Come ON. Daddy needs creatine.", "That was cocked. That dice was COCKED.", "You smell that? That's gains."],
		"plan": [[1.0, ["den_sofa_1"]], [5.0, ["out_shelf"]], [13.0, ["den_table", "den_sofa_1", "den_fire"]], [19.0, ["sweat_1"]], [21.0, ["den_table"]]],
	},
	"tun_mott": {
		"name": "Mott", "role": "Spotter", "dialogue": "tun_mott", "idle": "Idle_Arms_Crossed", "faction": "kronos_kings", "kings": 2,
		"face": {"seed": 9131, "race": "african", "age": 0.25}, "voice": {"pitch": 92.0, "vowels": "aou", "rasp": 0.3, "rate": 1.1},
		"examine": "He's doing something to his own arm with a needle and looking at the wall while he does it, like somebody at the dentist's.",
		"lines": ["My heart's doing the thing again. It's fine. It's GOOD.", "You owe me a round. You owe me several rounds.", "I could lift that. I could lift you. I could lift this whole floor."],
		"plan": [[2.0, ["den_sofa_2"]], [6.0, ["out_shelf"]], [14.0, ["den_fire", "den_sofa_2", "den_table"]], [19.0, ["sweat_2"]], [21.0, ["den_fire", "den_sofa_2"]]],
	},
	"tun_tibbs": {
		"name": "Rep Tibbs", "role": "Kronos Rep", "dialogue": "tun_tibbs", "idle": "Idle_Pockets", "faction": "kronos_kings", "kings": 3,
		"face": {"seed": 9141, "race": "caucasian", "age": 0.36}, "voice": {"pitch": 116.0, "vowels": "eai", "rasp": 0.15, "rate": 1.05},
		"examine": "Ironed joggers. He's the only man down here with a clipboard, and he's filling in the boxes very slowly so he won't have to start the next page.",
		"lines": ["I'd a desk, on Two. I'd a WINDOW.", "Nobody's asked me how I am. That's fine. I'm fine.", "It's a growth area, they said. It's a corridor."],
		"plan": [[0.0, ["den_sulk"]], [2.0, ["out_shelf"]], [10.0, ["den_sulk", "den_door", "den_fire"]]],
	},
	# --- The still ---
	"tun_ito": {
		"name": "Madam Ito", "role": "Runs the still", "dialogue": "tun_ito", "idle": "Idle_Hands_Behind",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "toigo_ankle_boots_male"], "top": Color(0.16, 0.24, 0.22), "legs": Color(0.16, 0.16, 0.18), "hair": Color(0.5, 0.5, 0.52), "height": 0.9, "build": 0.9, "gear": [["hair_bun", Color(0.3, 0.3, 0.32)], ["spectacles", Color(0.6, 0.9, 0.7)], ["apron", Color(0.2, 0.26, 0.22)]]},
		"face": {"seed": 9151, "race": "asian", "age": 0.8}, "voice": {"pitch": 158.0, "vowels": "iea", "rasp": 0.25, "rate": 0.85},
		"examine": "She holds a glass of water up to the lamp, turns it, sniffs it, and pours it back. Then she looks at you in the same way.",
		"lines": ["Drip. Drip. That's a good one. Drip.", "People will pay for anything except water, until they can't get any.", "Close the door. You're letting the damp out."],
		"plan": [[0.0, ["still_column", "still_table"]], [7.0, ["still_door", "still_table", "still_column"]]],
	},
	# --- The porters ---
	"tun_garrow": {
		"name": "Garrow", "role": "Porter", "dialogue": "tun_garrow", "idle": "Idle_Wait", "cart": 1,
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short", "rehmanpolanski_moustache_viking"], "top": Color(0.24, 0.3, 0.24), "hair": Color(0.5, 0.3, 0.16), "height": 1.0, "build": 1.14, "gear": [["beanie", Color(0.5, 0.3, 0.12)]]},
		"face": {"seed": 9161, "race": "caucasian", "age": 0.5}, "voice": {"pitch": 90.0, "vowels": "oae", "rasp": 0.45, "rate": 1.1},
		"examine": "He walks as if the cart's behind him even when it isn't. The cart has GARROW & SON on it. There's a line through SON, and then, smaller, NO, HE'S BACK.",
		"lines": ["MIND YOUR BACKS!", "Coming THROUGH! Mind the paint!", "Legs! Legs! LEGS!", "I've a bad wheel and a worse knee, so shift."],
		"plan": [[6.0, ["load_lift", "drop_hatch", "drop_drip", "drop_chute", "drop_boiler"]], [21.0, ["eat_1"]], [22.0, ["out_lift"]]],
	},
	"tun_bolt": {
		"name": "Bolt", "role": "Porter", "dialogue": "tun_bolt", "idle": "Idle_Look_Around", "cart": 2,
		"look": {"outfit": ["sweatshirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": Color(0.5, 0.36, 0.1), "legs": Color(0.22, 0.22, 0.2), "hair": Color(0.1, 0.08, 0.08), "height": 1.05, "build": 0.94, "gear": [["scarf", Color(0.2, 0.3, 0.34)]]},
		"face": {"seed": 9171, "race": "african", "age": 0.28}, "voice": {"pitch": 124.0, "vowels": "aeo", "rasp": 0.15, "rate": 1.3},
		"examine": "All elbows, and always just about to be somewhere else. He's painted flames down the side of his cart. They go the wrong way.",
		"lines": ["BEEP BEEP!", "Wheels! Wheels coming!", "If it's heavy, I didn't see what it was. That's the service.", "Ask me how long that took. Go on. Ask me."],
		"plan": [[0.0, ["drop_alley", "drop_drip", "drop_boiler"]], [3.0, ["out_lift"]], [9.0, ["drop_drip", "load_lift", "drop_alley", "drop_boiler", "drop_hatch"]]],
	},
	# --- Children ---
	"tun_tuck": {
		"name": "Tuck", "role": "Lives in the walls", "dialogue": "tun_tuck", "idle": "Idle", "child": true,
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(0.9, 0.5, 0.25), "legs": Color(0.4, 0.4, 0.5), "hair": Color(0.34, 0.2, 0.12), "height": 0.66, "build": 0.72},
		"face": {"seed": 9181, "race": "caucasian", "age": 0.0}, "voice": {"pitch": 280.0, "vowels": "eia", "rasp": 0.0, "rate": 1.3},
		"examine": "Chalk to the elbows, knees like a map of somewhere. He's got his mam's eyebrows, and he's using them on you.",
		"lines": ["You're IT! No you're not! You ARE!", "The floor's acid. You're stood in it. You're dead.", "I've been to the bottom of that. I have. Nearly."],
	},
	"tun_wren": {
		"name": "Wren", "role": "Lookout", "dialogue": "tun_wren", "idle": "Idle_Look_Around", "child": true,
		"look": {"outfit": ["sweatshirt", "joggers", "trainers", "ponytail01"], "top": Color(0.5, 0.2, 0.24), "legs": Color(0.3, 0.3, 0.34), "hair": Color(0.14, 0.1, 0.1), "height": 0.72, "build": 0.74},
		"face": {"seed": 9191, "race": "african", "age": 0.02}, "voice": {"pitch": 262.0, "vowels": "aei", "rasp": 0.0, "rate": 1.2},
		"examine": "Two fingers never far from her mouth. She's stood where she can see three ways at once, and she saw you a long time ago.",
		"lines": ["Shh. ...No. It's only Bolt.", "I can do it so loud your teeth ring.", "I'm not playing. I'm WORKING."],
	},
	"tun_moth": {
		"name": "Moth", "role": "Smallest", "dialogue": "tun_moth", "idle": "Idle", "child": true,
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02", "aethelraed_unraed_cloche_hat"], "top": Color(0.5, 0.56, 0.4), "legs": Color(0.3, 0.28, 0.26), "hat": Color(0.5, 0.44, 0.3), "height": 0.58, "build": 0.68},
		"face": {"seed": 9201, "race": "asian", "age": 0.0}, "voice": {"pitch": 305.0, "vowels": "iea", "rasp": 0.0, "rate": 1.15},
		"examine": "A very large hat with a very small person under it. They're carrying something in both hands, and they'd rather you didn't ask.",
		"lines": ["I found a tooth.", "Wait for ME!", "He's called Gerald. He's a rat. He's asleep."],
	},
	"tun_pip": {
		"name": "Pip", "role": "Knows a way", "dialogue": "tun_pip", "idle": "Idle_Pockets", "child": true,
		"look": {"outfit": ["cutoff_sweatshirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "ball_cap"], "top": Color(0.24, 0.34, 0.5), "legs": Color(0.3, 0.24, 0.18), "hat": Color(0.5, 0.12, 0.1), "height": 0.75, "build": 0.76},
		"face": {"seed": 9211, "race": "caucasian", "age": 0.03}, "voice": {"pitch": 246.0, "vowels": "oae", "rasp": 0.05, "rate": 1.2},
		"examine": "The eldest, and the one who does the talking. There's a roll of wallpaper under his arm with the whole of this floor drawn on the back of it.",
		"lines": ["Three ways out of here, and I'm only telling you two.", "You don't want to go that way. I don't mind. But you don't.", "We had a den behind the shrine. Somebody's moved into it."],
	},
	# --- The hatches ---
	"tun_dilys": {
		"name": "Dilys", "role": "Sells bowls out of her kitchen", "dialogue": "tun_dilys", "idle": "Cook_Stir", "fixed": true,
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes02"], "top": Color(0.6, 0.36, 0.2), "legs": Color(0.2, 0.2, 0.2), "hair": Color(0.3, 0.2, 0.16), "height": 0.97, "build": 1.1, "gear": [["hood_wrap", Color(0.62, 0.5, 0.3)], ["apron", BONE]]},
		"face": {"seed": 9221, "race": "african", "age": 0.58}, "voice": {"pitch": 152.0, "vowels": "aoe", "rasp": 0.25, "rate": 1.1},
		"examine": "She's knocked a hole in her own kitchen wall, put a shelf across it, and been open ever since. Her family have to eat with the whole street looking in.",
		"lines": ["Hot bowls! Mind the drip!", "It's the same as yesterday, with more in it.", "Elbows off my wall, love, that's load-bearing."],
		"plan": [[6.0, ["hatch_1"]], [22.0, ["out_east"]]],
	},
	"tun_sal": {
		"name": "Sal", "role": "Cooks next door but one", "dialogue": "tun_sal", "idle": "Counter_Work", "fixed": true,
		"look": {"outfit": ["male_casualsuit05", "shoes02", "wdg_scruffy_beard"], "top": Color(0.3, 0.32, 0.28), "hair": Color(0.2, 0.18, 0.16), "height": 1.0, "build": 1.2, "gear": [["apron", Color(0.5, 0.2, 0.14)]]},
		"face": {"seed": 9231, "race": "caucasian", "age": 0.55}, "voice": {"pitch": 94.0, "vowels": "oau", "rasp": 0.35, "rate": 0.95},
		"examine": "He's frying something in a helmet. He's got a sign up that says BETTER THAN DILYS, and under it, in chalk, a hand that isn't his has put a question mark.",
		"lines": ["Skewers! They were alive this morning!", "Don't listen to her. She puts water in it. In SOUP.", "It's crispy. That's a technique."],
		"plan": [[10.0, ["hatch_3"]], [23.5, ["out_east"]]],
	},
	# --- The night market ---
	"tun_dolly": {
		"name": "Dolly Marsh", "role": "Runs the night market", "dialogue": "tun_dolly", "idle": "Cook_Stir", "stall": 0,
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "toigo_ankle_boots_male"], "top": Color(0.4, 0.14, 0.2), "legs": Color(0.2, 0.18, 0.18), "hair": Color(0.56, 0.24, 0.12), "height": 0.98, "build": 1.2, "gear": [["hood_wrap", Color(0.3, 0.1, 0.14)], ["apron", Color(0.3, 0.28, 0.24)]]},
		"face": {"seed": 9241, "race": "caucasian", "age": 0.6}, "voice": {"pitch": 138.0, "vowels": "aoe", "rasp": 0.45, "rate": 1.05},
		"examine": "She's ladling with one hand and has the other on the corner of the blanket, ready to have the whole lot over her shoulder before you've finished saying the word \"curfew\".",
		"lines": ["Get it while it's hot. Get it while I'm HERE.", "Keep your voices down and your hands where I can see them.", "No names, no lamps, no change."],
	},
	"tun_harry": {
		"name": "Left Harry", "role": "Sells boots", "dialogue": "tun_harry", "idle": "Idle_Pockets", "stall": 1,
		"look": {"outfit": ["male_casualsuit03", "toigo_ankle_boots_male", "rehmanpolanski_moustache_viking"], "top": Color(0.3, 0.24, 0.18), "hair": Color(0.3, 0.26, 0.22), "height": 1.0, "build": 0.9, "gear": [["scarf", Color(0.5, 0.4, 0.14)]]},
		"face": {"seed": 9251, "race": "caucasian", "age": 0.52}, "voice": {"pitch": 112.0, "vowels": "aei", "rasp": 0.3, "rate": 1.2},
		"examine": "Every boot on the blanket is a left one. He's wearing two lefts himself, to show it can be done.",
		"lines": ["Nobody ever looks at the other foot!", "I know a fella with the rights. We don't speak.", "Walks a bit round to one side. You get used to it."],
	},
	"tun_ruck": {
		"name": "Ruck", "role": "Tools, no questions", "dialogue": "tun_ruck", "idle": "Idle_Smoke", "stall": 2,
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short", "balaclava"], "top": Color(0.2, 0.22, 0.24), "hat": Color(0.14, 0.14, 0.15), "height": 1.03, "build": 1.1},
		"face": {"seed": 9261, "race": "asian", "age": 0.46}, "voice": {"pitch": 80.0, "vowels": "oau", "rasp": 0.5, "rate": 0.85},
		"examine": "Half of these still have PROPERTY OF on the handle. He's very carefully filed off whose.",
		"lines": ["It fell off a depot.", "You want it wrapped? ...I've not got anything to wrap it in.", "Pick it up. Feel that. That's somebody's whole career."],
	},
	"tun_quill": {
		"name": "Quill", "role": "Pills, loose", "dialogue": "tun_quill", "idle": "Idle_Look_Around", "stall": 3,
		"look": {"outfit": ["male_casualsuit05", "shoes03", "joepal_medical_mouth_protection"], "top": Color(0.32, 0.36, 0.38), "hair": Color(0.8, 0.76, 0.7), "height": 0.97, "build": 0.78, "gear": [["spectacles", Color(0.7, 0.9, 1.0)]]},
		"face": {"seed": 9271, "race": "caucasian", "age": 0.42}, "voice": {"pitch": 144.0, "vowels": "iea", "rasp": 0.1, "rate": 1.3},
		"examine": "A tray round his neck, with an ashtray full of reds, an ashtray full of whites, and an ashtray with ash in. He tastes one, considers, and moves it to a different ashtray.",
		"lines": ["The blue ones are good. I think it's the blue ones.", "I did a year of pharmacy. Well. I did a year NEAR a pharmacy.", "Don't take it standing up."],
	},
	"tun_abel": {
		"name": "Abel", "role": "Only sells keys", "dialogue": "tun_abel", "idle": "Idle_Stick", "stall": 4,
		"look": {"outfit": ["toigo_male_suit_3", "shoes02", "fedora01"], "top": Color(0.24, 0.22, 0.24), "hat": Color(0.18, 0.16, 0.16), "hair": Color(1.2, 1.2, 1.18), "height": 0.95, "build": 0.84},
		"face": {"seed": 9281, "race": "african", "age": 0.92}, "voice": {"pitch": 104.0, "vowels": "aoe", "rasp": 0.4, "rate": 0.75},
		"examine": "An old man in a good suit with hundreds and hundreds of keys laid out in front of him, in rows, each on its own square of velvet. He hasn't got a single lock.",
		"lines": ["Somewhere, there's a door.", "No, I don't know what it opens. That's what makes it cheap.", "People throw them away when somebody dies. I couldn't have that."],
	},
	# --- People with Kin, people without ---
	"tun_shop_0": {"role": "Gallery resident", "random": 9311, "browse": true},
	"tun_shop_1": {"role": "Gallery resident", "random": 9322, "browse": true},
	"tun_shop_2": {"role": "Night-shift hand", "random": 9333, "browse": true},
	"tun_shop_3": {"role": "Somebody in a hurry", "random": 9344, "browse": true},
	"tun_folk_0": {"role": "Shelf lodger", "random": 9355},
	"tun_folk_1": {"role": "Shelf lodger", "random": 9366},
	"tun_folk_2": {"role": "Hab dweller", "random": 9377},
	# --- Trouble ---
	"tun_pride": {
		"name": "L. Pride", "role": "Ordinary man", "dialogue": "tun_pride", "idle": "Idle_Hands_Behind", "if": "tun_raided", "unless": ["tun_pride_out", "tun_pride_gone"],
		"look": {"outfit": ["male_casualsuit05", "shoes02"], "top": Color(0.42, 0.4, 0.34), "hair": Color(0.4, 0.34, 0.26), "height": 0.98, "build": 0.94},
		"face": {"seed": 9291, "race": "caucasian", "age": 0.48}, "voice": {"pitch": 120.0, "vowels": "eai", "rasp": 0.05, "rate": 0.95},
		"examine": "You've looked at him twice now and you still couldn't describe him. He's humming, and there's a small, steady click coming from inside his coat.",
		"lines": ["Don't mind me. I'm only passing.", "Lovely and lively tonight, isn't it?", "(Humming.)"],
		"plan": [[2.0, ["out_shelf"]], [21.0, ["listen"]]],
	},
	"tun_watcher": {
		"role": "Dagbore retrievals", "dialogue": "tun_watcher", "idle": "Idle_Arms_Crossed", "faction": "dagbore", "kit": "dagbore", "unless": ["tun_wen_home", "tun_wen_sold"],
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": Color(0.3, 0.26, 0.22), "height": 1.05, "build": 1.12},
		"face": {"seed": 9301, "race": "caucasian", "age": 0.4}, "voice": {"pitch": 84.0, "vowels": "oau", "rasp": 0.35, "rate": 0.9},
		"examine": "Dagbore plate, pit-dust still in the joints of it. There's a photograph tucked in the strap of one glove. You can't see who it is, only that they weren't ready for it.",
		"lines": ["Keep moving.", "Seen anybody you don't know?", "Somebody's feeding him. I'd like to know who."],
		"plan": [[6.0, ["watch_east"]], [18.0, ["watch_north"]]],
	},
	"tun_king": {
		"name": "Big Otis", "role": "Takes the Kings' fifth", "idle": "Idle_Tough", "dialogue": "tun_king", "faction": "kronos_kings", "kings": 4, "if": "tun_market_kings",
		"face": {"seed": 9401, "race": "african", "age": 0.34}, "voice": {"pitch": 74.0, "vowels": "oau", "rasp": 0.45, "rate": 0.85},
		"examine": "He's brought his own stool and his own tin. He isn't doing anything. That's the service.",
		"lines": ["One for me. Four for you. Look how fair that is.", "Don't mind me. Shop."],
		"plan": [[6.0, ["out_shelf"]], [22.3, ["kings_cut"]]],
	},
	"tun_wen": {
		"name": "Wen Harrow", "role": "Man in the wall", "dialogue": "tun_wen", "idle": "Idle_Weary", "unless": ["tun_wen_home", "tun_wen_sold"],
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "wdg_scruffy_beard"], "top": Color(0.3, 0.2, 0.12), "hair": Color(0.32, 0.24, 0.18), "height": 1.0, "build": 0.78, "gear": [["scarf", Color(0.3, 0.28, 0.24)]]},
		"face": {"seed": 9411, "race": "caucasian", "age": 0.34}, "voice": {"pitch": 128.0, "vowels": "eai", "rasp": 0.5, "rate": 0.9},
		"examine": "Pit overalls with the shaft's name unpicked from the chest, and the stitch-holes still saying it. He keeps one hand flat on the wall, the way you would on a boat.",
		"lines": ["(Whispering.) Is it still night?", "(Whispering.) I can hear them singing, through there. It's nice."],
		"plan": [[0.0, ["behind"]]],
	},
}


## What the rest of them do with a day.
static func plan_of(id: String) -> Array:
	var spec: Dictionary = PEOPLE[id]
	if spec.has("plan"):
		return spec["plan"]
	if spec.has("stall"):
		return [[5.8, ["out_shelf"]], [22.1, ["stall_%d" % spec["stall"]]]]
	if spec.has("browse"):
		return [[1.0 + absi(hash(id)) % 4, ["out_east"]], [7.0, WHEREVER], [12.0 + absi(hash(id)) % 3, ["out_north"]], [17.0, WHEREVER], [22.2, BROWSE]]
	if spec.get("child", false):
		return [[1.5, ["out_east"]], [8.0, PLAY], [20.0, ["eat_2", "play_drip", "play_drip_2", "play_alley"]], [22.0, ["play_drip", "play_drip_2", "play_flues", "play_alley"]]]
	return [[6.0, WHEREVER], [23.0, ["barrel_w", "barrel_e", "out_shelf"]]]


static func look_of(id: String) -> Dictionary:
	var spec: Dictionary = PEOPLE[id]
	if spec.has("random"):
		var rng := RandomNumberGenerator.new()
		rng.seed = spec["random"]
		return NpcCast.random_look(rng)
	var look: Dictionary = KingsLook.gym(spec["kings"]) if spec.has("kings") else (spec["look"] as Dictionary).duplicate(true)
	look["face"] = NpcCast.face_for(spec.get("face", {}))
	return look


## Things passers-by say, to nobody.
const MUTTERS: Array = [
	"Is that drip worse, or am I?", "I only came out for a bowl.", "If anybody asks, I'm at work.", "It's warmer out here than in my own bed.",
	"Somebody's singing. Is somebody singing?", "I used to get lost down here. Now I come here to get lost.", "Mind that plank. That one. I didn't, once.",
]


## Out of the tunnels and into somebody's flat: whoever's moved in with them
## since (ApartmentInterior asks as it's built).
static func lodger(interior: Node3D, unit_id: String) -> void:
	if unit_id != "1-15" or not DialogueState.has_flag("tun_wen_home"):
		return
	var who := _make("tun_wen")
	who.dialogue_id = "tun_wen_home"
	who.role = "Cole's lodger"
	who.examine = "He's had a bath. It took a while. There's a clean jumper on him with DAV stitched in the neck, and he's wearing it as if it might break."
	who.lines = ["He's told me that one. He can tell me it again.", "I still sleep with a hand on the wall."]
	who.anchored = true
	who.position = Vector3(1.0, 0.05, -2.6)
	interior.add_child(who)


static func _make(id: String) -> BoozerPatron:
	var spec: Dictionary = PEOPLE[id]
	var who := BoozerPatron.new()
	who.name = id.trim_prefix("tun_").to_pascal_case()
	who.npc_id = id
	who.display_name = spec.get("name", spec["role"])
	who.role = spec["role"]
	who.faction = spec.get("faction", "heights_dwellers")
	who.dialogue_id = spec.get("dialogue", "")
	who.idle = spec.get("idle", "")
	who.voice = spec.get("voice", {"pitch": 95.0 + absi(hash(id)) % 70, "vowels": ["aeo", "eia", "oau"][absi(hash(id)) % 3], "rasp": 0.2, "rate": 1.0})
	who.examine = spec.get("examine", "Somebody from the landing, with their collar up and their good shoes on the wrong side of a puddle.")
	who.lines = spec.get("lines", MUTTERS)
	who.look = look_of(id)
	return who

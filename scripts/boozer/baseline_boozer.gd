class_name BaselineBoozer
extends Node3D
## The Baseline Boozer, a ground-floor pub, loaded as its own area behind the
## door of BoozerFront (AreaLoader.enter()). Dark planks, a nicotine ceiling,
## a lit back bar, two booths, a dartboard, a jukebox (Jukebox) and a brass
## survey line on the wall marking the height everything in the hive is
## measured from, which is where the name comes from.
##
## Barlow keeps the bar. His conversation ("boozer_landlord", BoozerLines)
## takes the Kin and calls dialogue_action() here, which pours a ServedDrink
## onto the bar to be picked up and drunk. Drink goes to
## SurvivalStats.drunk (Tipsy); past CUT_OFF he won't serve you any more.
## The regulars are BoozerPatrons. BoozerEvents makes things happen.
##
## Local layout, in metres, +Z toward the front (the way out):
##   room    x -HALF_WIDTH .. HALF_WIDTH, z -DEPTH .. 0, ceiling HEIGHT
##   door    x DOOR_X in the front wall
##   bar     x BAR_X, its middle on z BAR_Z, stools in front, Barlow behind
##   booths  against the right wall, centred on each of BOOTHS
##   darts   on the left wall at z DARTS_Z; the jukebox nearer the door

const AREA := "baseline_boozer"
const TITLE := "The Baseline Boozer"
const SUBTITLE := "Happy Heights // Ground floor // 0.00 m"
const HALF_WIDTH := 6.0
const DEPTH := 10.0
const HEIGHT := 3.1
const WALL := 0.25
const DOOR_X := -3.6
const BAR_X := Vector2(-1.5, 4.7)
const BAR_Z := -7.4
const BAR_TOP := 1.1
const STOOL_Z := -6.5
const BOOTHS: Array[float] = [-2.0, -4.65]
const BOOTH_X := 4.85
const SEAT := 0.47
const TABLE_TOP := 0.76
const DARTS_Z := -6.5
const DART_BOARD := Vector3(-HALF_WIDTH + 0.07, 1.73, DARTS_Z)
const ROUND_TABLE := Vector3(-0.7, 0.0, -3.3)
## The hanging lamp scan's length, and how much of that size these are.
const LAMP_DROP := 1.34
const LAMP_SCALE := 0.72
const LANDLORD := Vector3(1.4, 0.0, -8.25)
## Just inside the door, and where people come in from.
const DOORMAT := Vector3(DOOR_X, 0.0, -0.9)
## Where poured drinks go on the bar.
const SERVE := Vector3(0.4, BAR_TOP + 0.01, -7.2)
const MAX_SERVED := 3
const POUR_TIME := 2.2
## Barlow stops serving you at this much (SurvivalStats.drunk, counting
## what's standing on the bar).
const CUT_OFF := 5.0
const FLAG_CUT_OFF := "boozer_cut_off"
const FLAG_LENK := "lenk_suspect"
const PRICES := {"bitter": 2, "stout": 3, "rotgut": 4, "water": 1}
## Losing this often to Lenk makes you wonder about his dice.
const SUSPICIOUS_AFTER := 2

## The regulars. "seat" is [kind, position]; "look_at" is where they face.
const REGULARS := [
	{
		"id": "boozer_tam", "name": "Tam", "role": "Old regular", "dialogue": "boozer_tam",
		"at": Vector3(3.5, 0.0, STOOL_Z), "sit": "bar", "look_at": Vector3(3.5, 1.0, -9.0), "drink": "stout",
		"examine": "Eighty if he's a day, folded over the bar like a coat somebody left. Lift grease in the creases of his hands that no soap will ever get out. He's smiling at something about a foot to your left.",
		"lines": ["Further up than you'd think, the sky.", "That's Horace's stool, that one.", "I greased that. I greased all of that.", "Eleven floors down. With a lamp."],
		"face": {"seed": 2207, "race": "caucasian", "age": 0.95, "skin": "old_bearded"},
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03", "jujube_newsboy_cap", "rehmanpolanski_beard_viking"], "top": Color(0.55, 0.52, 0.42), "legs": Color(0.45, 0.42, 0.38), "hat": Color(0.5, 0.45, 0.4), "hair": Color(1.4, 1.35, 1.3), "height": 0.94, "build": 0.9},
		"voice": {"pitch": 128.0, "vowels": "oae", "rasp": 0.5, "rate": 0.75, "wobble": 0.8},
	},
	{
		"id": "boozer_lenk", "name": "Lenk", "role": "Dice man", "dialogue": "boozer_lenk",
		"at": ROUND_TABLE + Vector3(0.0, 0.0, -0.78), "sit": "stool", "look_at": ROUND_TABLE + Vector3(0.0, 0.8, 2.0), "drink": "rotgut",
		"examine": "Thin, tidy and pleased to see you. His cuffs are cleaner than anything else in the room. The dice in front of him roll about a bit, then always seem to settle.",
		"lines": ["Two dice each, high throw takes it.", "Friendly game! Friendly!", "Somebody's luck is about to turn."],
		"face": {"seed": 3318, "race": "asian", "age": 0.4},
		"look": {"outfit": ["male_casualsuit03", "shoes03", "fedora01"], "top": Color(0.5, 0.35, 0.42), "hat": Color(0.4, 0.28, 0.32), "hair": Color(0.3, 0.27, 0.25), "height": 0.98, "build": 0.88},
		"voice": {"pitch": 132.0, "vowels": "aei", "rasp": 0.1, "rate": 1.3},
	},
	{
		"id": "boozer_dorn", "name": "Dorn", "role": "Foundry hand", "dialogue": "boozer_dorn",
		"at": Vector3(4.5, 0.0, BOOTHS[0] - 0.84), "sit": "booth", "look_at": Vector3(4.5, 1.0, 2.0), "drink": "bitter",
		"examine": "Broad shoulders in a scorched work suit with a brass bull stitched on the pocket. One hand is mostly shiny scar. He drinks like somebody putting out a fire.",
		"lines": ["ODD! YOUR ROUND!", "Six in the morning, back on the ladles.", "One more and home."],
		"face": {"seed": 4129, "race": "african", "age": 0.45},
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male"], "top": Color(0.52, 0.36, 0.26), "legs": Color(0.4, 0.32, 0.28), "hair": Color(0.3, 0.27, 0.25), "height": 1.0, "build": 1.08, "gear": [["headband", Color(0.6, 0.2, 0.1)]]},
		"voice": {"pitch": 165.0, "vowels": "aeo", "rasp": 0.3, "rate": 0.95},
	},
	{
		"id": "boozer_odd", "name": "Odd", "role": "Hammer man", "dialogue": "boozer_odd",
		"at": Vector3(5.1, 0.0, BOOTHS[0] + 0.84), "sit": "booth", "look_at": Vector3(5.1, 1.0, -6.0), "drink": "bitter",
		"examine": "Enormous and gentle-looking, with cotton stuffed in both ears out of habit. The pint glass looks like a thimble in his hand. He's watching everyone's lips.",
		"lines": ["WHOSE ROUND IS IT?", "WHAT DID HE SAY?", "IT'S QUIET IN HERE. NICE."],
		"face": {"seed": 4730, "race": "caucasian", "age": 0.55},
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "wdg_scruffy_beard"], "top": Color(0.42, 0.38, 0.34), "legs": Color(0.34, 0.32, 0.3), "hair": Color(0.75, 0.5, 0.35), "bald": true, "height": 1.08, "build": 1.24},
		"voice": {"pitch": 80.0, "vowels": "aou", "rasp": 0.35, "rate": 0.85},
	},
	{
		"id": "boozer_clerk", "name": "Pell", "role": "Nervous clerk", "dialogue": "boozer_clerk",
		"at": Vector3(5.0, 0.0, BOOTHS[1] - 0.84), "sit": "booth", "look_at": Vector3(5.0, 1.0, 0.0), "drink": "water",
		"examine": "A Wesland pay clerk with the badge turned round so you can't read it. Ink on the fingers, collar buttoned to the top. Every time the door goes, one eye goes with it.",
		"lines": ["Was that the door?", "I'm in bed with a stomach.", "Is that a camera? That's a lamp. Good."],
		"face": {"seed": 5512, "race": "caucasian", "age": 0.35},
		"look": {"outfit": ["male_casualsuit05", "shoes03"], "top": Color(0.62, 0.6, 0.58), "hair": Color(0.6, 0.5, 0.42), "height": 0.96, "build": 0.86},
		"voice": {"pitch": 150.0, "vowels": "eia", "rasp": 0.05, "rate": 1.4, "wobble": 0.6},
	},
	{
		"id": "boozer_vosk", "name": "Vosk", "role": "Night hauler", "dialogue": "boozer_vosk", "idle": "Idle_Arms_Crossed",
		"at": Vector3(-3.35, 0.0, DARTS_Z + 0.15), "look_at": DART_BOARD, "darts": true,
		"examine": "A hauler driver at the start of the night shift, three darts in a top pocket and the thousand-metre stare of somebody who's just worked out a double finish.",
		"lines": ["On the wire! On the WIRE!", "Four hundred and six.", "You're over the line, Teller."],
		"face": {"seed": 6624, "race": "caucasian", "age": 0.42},
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "rehmanpolanski_moustache_viking"], "top": Color(0.35, 0.42, 0.4), "legs": Color(0.4, 0.38, 0.32), "hair": Color(0.45, 0.4, 0.36), "height": 1.02, "build": 1.04},
		"voice": {"pitch": 105.0, "vowels": "aoe", "rasp": 0.25, "rate": 1.05},
	},
	{
		"id": "boozer_teller", "name": "Teller", "role": "Day hauler", "dialogue": "boozer_teller", "idle": "Idle_Hands_On_Hips",
		"at": Vector3(-3.0, 0.0, DARTS_Z + 1.35), "look_at": DART_BOARD, "darts": true,
		"examine": "The other half of the same hauler. Same boots, same tan line where the visor sits, opposite opinion on everything. He's counting on his fingers and doesn't like the answer.",
		"lines": ["That was IN.", "Three-ninety-nine, was it?", "Best of nine. Best of nineteen."],
		"face": {"seed": 6731, "race": "african", "age": 0.38},
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "toigo_ankle_boots_male", "aethelraed_unraed_cloche_hat"], "top": Color(0.62, 0.42, 0.28), "legs": Color(0.36, 0.36, 0.32), "hat": Color(0.5, 0.3, 0.2), "hair": Color(0.3, 0.27, 0.25), "height": 0.98, "build": 1.0},
		"voice": {"pitch": 124.0, "vowels": "eao", "rasp": 0.15, "rate": 1.25},
	},
]

var landlord: BoozerPatron
var patrons: Array[BoozerPatron] = []
var jukebox: Jukebox
var events: BoozerEvents
var murmur: AudioStreamPlayer3D
## Lights, glowing signs and screens: hidden in a power cut.
var powered: Array[Node3D] = []

var _rng := RandomNumberGenerator.new()
var _player: Node3D
var _served: Array[ServedDrink] = []
## Drinks paid for and still being poured.
var _pouring: Array[String] = []
var _lenk_wins := 0


func _ready() -> void:
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.randomize()
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	_build_shell()
	_build_front_wall()
	_build_bar()
	_build_back_bar()
	for i in BOOTHS.size():
		_build_booth(i)
	_build_floor_tables()
	_build_walls()
	_build_lights()
	_add_people()
	NpcNavigation.bake(self, self, AABB(Vector3(-HALF_WIDTH, -0.5, -DEPTH), Vector3(HALF_WIDTH * 2.0, 3.0, DEPTH)))
	murmur = BoozerKit.sound(self, "pub_murmur", Vector3(1.5, 1.5, -4.5), -8.0, true, 30.0)
	murmur.unit_size = 8.0
	events = BoozerEvents.new()
	events.name = "Events"
	events.pub = self
	add_child(events)
	_check_cut_off()


## Where the player appears: just inside the front door, facing in.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0.1, -1.5))


func player() -> Node3D:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	return _player


func patron(id: String) -> BoozerPatron:
	for someone in patrons:
		if someone.npc_id == id:
			return someone
	return null


# --- Drinks and dice ----------------------------------------------------------------

## Called by DialogueBox for a choice with "do". Returns the node to go to
## next, or "" to follow the choice's own.
func dialogue_action(action: String, customer: Node) -> String:
	if action.begins_with("pour_"):
		return _order(action.trim_prefix("pour_"), customer)
	if action.begins_with("dice_"):
		return _throw_dice(int(action.trim_prefix("dice_")), customer)
	if action.begins_with("trouble_"):
		return events.answer_trouble(action.trim_prefix("trouble_"))
	if action == "tam_pint":
		patron("boozer_tam").raise_glass()
		BoozerKit.sound(self, "glass_clink_2", Vector3(3.3, 1.2, -7.0))
	return ""


func _order(drink: String, customer: Node) -> String:
	if waiting() + _pouring.size() >= MAX_SERVED:
		_pay(customer, PRICES[drink])
		return "bar_full"
	pour(drink)
	return ""


## Barlow pours a drink and puts it on the bar.
func pour(drink: String) -> void:
	_pouring.append(drink)
	_check_cut_off()
	landlord.play_action("interact")
	BoozerKit.sound(self, "pour", LANDLORD + Vector3(0.0, 1.2, 0.5), -4.0)
	await wait(POUR_TIME)
	_pouring.erase(drink)
	serve(drink)


## Puts a drink on the bar, in the first gap.
func serve(drink: String) -> ServedDrink:
	_forget_finished()
	var served := ServedDrink.new()
	served.name = "ServedDrink"
	served.drink = drink
	var gap := 0
	while _served.any(func(other: ServedDrink) -> bool: return absf(other.position.x - (SERVE.x + gap * 0.28)) < 0.1):
		gap += 1
	served.position = SERVE + Vector3(gap * 0.28, 0.0, _rng.randf_range(-0.03, 0.03))
	served.drunk_up.connect(_check_cut_off)
	add_child(served)
	_served.append(served)
	BoozerKit.sound(self, "glass_clink_1", served.position, -4.0)
	_check_cut_off()
	return served


## Drinks waiting on the bar, not counting empties.
func waiting() -> int:
	_forget_finished()
	return _served.filter(func(glass: ServedDrink) -> bool: return glass.drink != "").size()


func _forget_finished() -> void:
	_served = _served.filter(func(glass: Variant) -> bool: return is_instance_valid(glass) and not (glass as Node).is_queued_for_deletion())


func _check_cut_off() -> void:
	if player() == null:
		return
	_forget_finished()
	var stats: SurvivalStats = _player.get("stats")
	var total := stats.drunk if stats else 0.0
	for glass in _served:
		if glass.drink != "":
			total += maxf(ServedDrink.EFFECTS[glass.drink]["booze"], 0.0)
	for drink in _pouring:
		total += maxf(ServedDrink.EFFECTS[drink]["booze"], 0.0)
	if total >= CUT_OFF:
		DialogueState.set_flag(FLAG_CUT_OFF)
	else:
		DialogueState.clear_flag(FLAG_CUT_OFF)


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 30 == 0:
		_check_cut_off()  # Sobering up.


func _exit_tree() -> void:
	# Whatever was still being drunk off isn't Barlow's problem out there.
	DialogueState.clear_flag(FLAG_CUT_OFF)


## Two dice each, the stake already taken. Lenk picks his low one up again
## when he thinks he can.
func _throw_dice(stake: int, customer: Node) -> String:
	BoozerKit.sound(self, "dice_roll", ROUND_TABLE + Vector3.UP * TABLE_TOP)
	var yours := _rng.randi_range(1, 6) + _rng.randi_range(1, 6)
	var low := _rng.randi_range(1, 6)
	if low <= 2 and _rng.randf() < 0.6:
		low = _rng.randi_range(1, 6)
	var his := low + _rng.randi_range(1, 6)
	DialogueState.words["you"] = str(yours)
	DialogueState.words["me"] = str(his)
	if yours > his:
		_pay(customer, stake * 2)
		return "win"
	if yours == his:
		_pay(customer, stake)
		return "draw"
	_lenk_wins += 1
	if _lenk_wins >= SUSPICIOUS_AFTER:
		DialogueState.set_flag(FLAG_LENK)
	return "lose"


func _pay(customer: Node, kin: int) -> void:
	var inventory: Inventory = customer.get("inventory")
	if inventory:
		inventory.add("imperial_kin", kin)
	if customer.has_signal("message"):
		customer.emit_signal("message", "Received %d Imperial Kin" % kin)


## Waits without outliving the pub: the timer goes when it does, and
## whatever was waiting simply never carries on.
func wait(seconds: float) -> Signal:
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = maxf(seconds, 0.01)
	timer.autostart = true
	add_child(timer)
	timer.timeout.connect(timer.queue_free)
	return timer.timeout


# --- People -----------------------------------------------------------------------------

func _add_people() -> void:
	landlord = person({
		"id": "boozer_barlow", "name": "Barlow", "role": "Landlord", "dialogue": "boozer_landlord", "idle": "Idle_Hands_On_Hips",
		"at": LANDLORD, "look_at": Vector3(1.0, 1.4, -2.0),
		"examine": "A big man gone comfortable, one shoulder lower than the other from an old dock injury. The apron has seen worse nights than this one. There's a mallet by his knee that isn't for the barrels.",
		"lines": ["Glasses!", "I saw that.", "If you're going to be sick, be sick in the hive.", "Who had the stout?"],
		"face": {"seed": 1919, "race": "caucasian", "age": 0.62},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "toigo_ankle_boots_male", "rehmanpolanski_moustache_viking"],
			"top": Color(0.7, 0.62, 0.5), "legs": Color(0.35, 0.32, 0.3), "hair": Color(0.7, 0.62, 0.55), "bald": true,
			"height": 1.05, "build": 1.24, "gear": [["apron", Color(0.24, 0.1, 0.08)]],
		},
		"voice": {"pitch": 90.0, "vowels": "aoe", "rasp": 0.35, "rate": 0.95},
	})
	for spec: Dictionary in REGULARS:
		var someone := person(spec)
		if spec.get("darts", false):
			someone.model.add_clip_library(Occupant.COMBAT_CLIPS, "combat")
			someone.model.add_action("punch_jab", ["punch_jab", "jab"])
			someone.model.add_action("punch_cross", ["punch_cross", "cross", "punch"])
		patrons.append(someone)


## Adds somebody from a spec like REGULARS'; `loose` ones can walk about.
func person(spec: Dictionary, loose := false) -> BoozerPatron:
	var npc := BoozerPatron.new()
	npc.name = String(spec["id"]).to_pascal_case()
	npc.npc_id = spec["id"]
	npc.display_name = spec["name"]
	npc.role = spec["role"]
	npc.faction = spec.get("faction", "heights_dwellers")
	npc.dialogue_id = spec.get("dialogue", "")
	npc.idle = spec.get("idle", "Idle")
	npc.voice = spec.get("voice", {})
	npc.examine = spec.get("examine", "")
	npc.lines = spec.get("lines", [])
	var look := (spec["look"] as Dictionary).duplicate(true)
	look["face"] = NpcCast.face_for(spec.get("face", {}))
	npc.look = look
	npc.anchored = not loose
	var at: Vector3 = spec["at"]
	npc.position = at
	npc.home_look = spec["look_at"]
	npc.drink = spec.get("drink", "")
	var ahead := (npc.home_look - at) * Vector3(1.0, 0.0, 1.0)
	ahead = ahead.normalized()
	var right := ahead.cross(Vector3.UP)
	match spec.get("sit", ""):
		"bar":
			npc.seat = _add_stool("metal_stool_01", at)
			npc.swivels = true
			npc.glass_spot = Vector3(at.x, BAR_TOP + 0.005, at.z) + ahead * 0.52 + right * 0.16
			npc.hand_spot = Vector3(at.x, BAR_TOP + 0.05, at.z) + ahead * 0.42 - right * 0.24
		"stool":
			npc.seat = _add_stool("metal_stool_02", at)
			npc.glass_spot = Vector3(at.x, TABLE_TOP + 0.02, at.z) + ahead * 0.5 + right * 0.18
			npc.hand_spot = Vector3(at.x, TABLE_TOP + 0.06, at.z) + ahead * 0.44 - right * 0.2
		"booth":
			npc.seat = SEAT
			npc.glass_spot = Vector3(at.x, TABLE_TOP + 0.005, at.z) + ahead * 0.62 + right * 0.16
			npc.hand_spot = Vector3(at.x, TABLE_TOP + 0.05, at.z) + ahead * 0.52 - right * 0.22
	add_child(npc)
	npc.settle()
	return npc


## A stool scan at `at`; returns the height of its seat.
func _add_stool(asset: String, at: Vector3, turn := 0.0) -> float:
	var stool := GrimeKit.model(self, asset, at, turn, 1.0, false)
	return GrimeKit.bounds_of(stool).end.y if stool else 0.5


# --- The room ---------------------------------------------------------------------------

func _build_shell() -> void:
	var batch := MeshBatch.new()
	var mid := -DEPTH / 2.0
	var floor_wood := BoozerKit.wood(Color(0.8, 0.72, 0.66), 0.6)
	var panel := BoozerKit.wood(Color(0.85, 0.7, 0.62), 0.45)
	var rail := BoozerKit.wood(Color(0.5, 0.42, 0.4), 0.4)
	var plaster := MegablockKit.flat(Color(0.47, 0.36, 0.2), 0.95)
	# The floor and ceiling in quarters, so every part gets the lights near it.
	for ix in 2:
		for iz in 2:
			var tile := MeshBatch.new()
			var at := Vector3((ix - 0.5) * HALF_WIDTH, 0.0, -DEPTH * (iz + 0.5) / 2.0)
			var size := Vector2(HALF_WIDTH, DEPTH / 2.0)
			tile.box_at(floor_wood, Vector3(size.x, 0.3, size.y), at + Vector3(0.0, -0.15, 0.0))
			tile.box_at(MegablockKit.flat(Color(0.33, 0.25, 0.15), 0.95), Vector3(size.x, 0.2, size.y), at + Vector3(0.0, HEIGHT + 0.1, 0.0))
			tile.build(self, "Boards%d%d" % [ix, iz])
	for side: float in [-1.0, 1.0]:
		var x := side * HALF_WIDTH
		batch.box_at(plaster, Vector3(WALL, HEIGHT, DEPTH), Vector3(x + side * WALL / 2.0, HEIGHT / 2.0, mid))
		batch.box_at(panel, Vector3(0.05, 1.15, DEPTH), Vector3(x - side * 0.025, 0.575, mid), false)
		batch.bevel_box(rail, Vector3(0.1, 0.07, DEPTH), Transform3D(Basis.IDENTITY, Vector3(x - side * 0.05, 1.17, mid)), 0.015, false)
		batch.bevel_box(rail, Vector3(0.07, 0.14, DEPTH), Transform3D(Basis.IDENTITY, Vector3(x - side * 0.06, 0.07, mid)), 0.015, false)
	batch.box_at(plaster, Vector3(HALF_WIDTH * 2.0 + WALL * 2.0, HEIGHT, WALL), Vector3(0.0, HEIGHT / 2.0, -DEPTH - WALL / 2.0))
	batch.box_at(panel, Vector3(HALF_WIDTH * 2.0, 1.15, 0.05), Vector3(0.0, 0.575, -DEPTH + 0.025), false)
	batch.bevel_box(rail, Vector3(HALF_WIDTH * 2.0, 0.07, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.17, -DEPTH + 0.05)), 0.015, false)
	batch.build(self, "Walls")
	var beams := MeshBatch.new()
	for z: float in [-1.3, -3.4, -5.6, -7.9]:
		beams.bevel_box(rail, Vector3(HALF_WIDTH * 2.0, 0.22, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT - 0.11, z)), 0.03, false)
	# Old pipes, painted over so often they've gone soft.
	beams.rod(MegablockKit.flat(Color(0.36, 0.26, 0.15), 0.8), 0.05, Vector3(-HALF_WIDTH + 0.12, HEIGHT - 0.3, 0.0), Vector3(-HALF_WIDTH + 0.12, HEIGHT - 0.3, -DEPTH))
	beams.rod(MegablockKit.rusted_metal(), 0.035, Vector3(-HALF_WIDTH + 0.1, HEIGHT - 0.42, 0.0), Vector3(-HALF_WIDTH + 0.1, HEIGHT - 0.42, -DEPTH))
	beams.build(self, "Beams")
	MegablockKit.decal(self, "dirt", Vector3(DOOR_X, 0.0, -1.4), Vector3(1.8, 0.0, 1.8), 10.0)
	MegablockKit.decal(self, "puddle", Vector3(1.9, 0.0, -5.7), Vector3(0.9, 0.0, 0.7), 40.0)
	MegablockKit.wall_decal(self, "leak", Vector3(-2.6, 2.3, -DEPTH + 0.02), Vector2(0.8, 1.4), 0.0)


func _build_front_wall() -> void:
	var batch := MeshBatch.new()
	var panel := BoozerKit.wood(Color(0.85, 0.7, 0.62), 0.45)
	var dark := BoozerKit.wood(Color(0.5, 0.42, 0.4), 0.4)
	var plaster := MegablockKit.flat(Color(0.47, 0.36, 0.2), 0.95)
	var face := Basis(Vector3.UP, PI)
	batch.box_at(plaster, Vector3(HALF_WIDTH * 2.0 + WALL * 2.0, HEIGHT, WALL), Vector3(0.0, HEIGHT / 2.0, WALL / 2.0))
	for span: Vector2 in [Vector2(-HALF_WIDTH, DOOR_X - 0.8), Vector2(DOOR_X + 0.8, HALF_WIDTH)]:
		batch.box_at(panel, Vector3(span.y - span.x, 1.15, 0.05), Vector3((span.x + span.y) / 2.0, 0.575, -0.025), false)
		batch.bevel_box(dark, Vector3(span.y - span.x, 0.07, 0.1), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 1.17, -0.05)), 0.015, false)
	# The concourse's cold light through the frosted panes.
	for i in 2:
		BoozerKit.pub_window(batch, Transform3D(face, Vector3(-0.6 + i * 3.4, 1.95, -0.03)), Vector2(2.0, 1.2), Color(0.34, 0.5, 0.5) * 0.8, dark, 60 + i)
	# The doors.
	for side: float in [-1.0, 1.0]:
		var x := DOOR_X + side * 0.37
		batch.bevel_box(panel, Vector3(0.73, 2.3, 0.07), Transform3D(Basis.IDENTITY, Vector3(x, 1.15, -0.04)), 0.012, false)
		BoozerKit.pub_window(batch, Transform3D(face, Vector3(x, 1.6, -0.09)), Vector2(0.46, 0.95), Color(0.34, 0.5, 0.5) * 0.7, dark, 70 + int(side))
		batch.box_at(BoozerKit.brass(), Vector3(0.05, 0.4, 0.03), Vector3(DOOR_X + side * 0.09, 1.2, -0.1), false)
		batch.box_at(BoozerKit.brass(), Vector3(0.6, 0.18, 0.012), Vector3(x, 0.12, -0.082), false)
		batch.bevel_box(dark, Vector3(0.12, 2.42, 0.12), Transform3D(Basis.IDENTITY, Vector3(DOOR_X + side * 0.8, 1.21, -0.05)), 0.02, false)
	batch.bevel_box(dark, Vector3(1.72, 0.14, 0.12), Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 2.4, -0.05)), 0.02, false)
	batch.box_at(MegablockKit.flat(Color(0.07, 0.055, 0.045), 1.0), Vector3(1.4, 0.015, 0.8), Vector3(DOOR_X, 0.008, -0.6), false)
	batch.build(self, "Front")
	BoozerKit.text(self, "MIND THE STEP\nTHERE ISN'T ONE", Vector3(DOOR_X, 2.68, -0.03), 180.0, 46, Color(0.75, 0.62, 0.38), false)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Leave the pub"
	exit.target = "megablock"
	exit.position = Vector3(DOOR_X, 0.0, -0.45)
	exit.size = Vector3(1.4, 2.2, 0.9)
	add_child(exit)


func _build_bar() -> void:
	var batch := MeshBatch.new()
	var panel := BoozerKit.wood(Color(0.95, 0.55, 0.45), 0.38)
	var dark := BoozerKit.wood(Color(0.5, 0.42, 0.4), 0.3)
	var brass := BoozerKit.brass()
	var width := BAR_X.y - BAR_X.x
	var mid := (BAR_X.x + BAR_X.y) / 2.0
	var front := BAR_Z + 0.27
	batch.bevel_box(panel, Vector3(width, BAR_TOP - 0.06, 0.5), Transform3D(Basis.IDENTITY, Vector3(mid, (BAR_TOP - 0.06) / 2.0, BAR_Z)), 0.015)
	# The end that turns back to the wall, and the flap at the other.
	batch.bevel_box(panel, Vector3(0.4, BAR_TOP - 0.06, DEPTH + BAR_Z), Transform3D(Basis.IDENTITY, Vector3(BAR_X.x + 0.2, (BAR_TOP - 0.06) / 2.0, (BAR_Z - DEPTH) / 2.0)), 0.015)
	batch.bevel_box(dark, Vector3(0.5, 0.06, DEPTH + BAR_Z), Transform3D(Basis.IDENTITY, Vector3(BAR_X.x + 0.2, BAR_TOP - 0.03, (BAR_Z - DEPTH) / 2.0)), 0.015, false)
	batch.bevel_box(panel, Vector3(HALF_WIDTH - BAR_X.y, BAR_TOP - 0.1, 0.08), Transform3D(Basis.IDENTITY, Vector3((HALF_WIDTH + BAR_X.y) / 2.0, (BAR_TOP - 0.1) / 2.0, BAR_Z)), 0.015)
	batch.bevel_box(dark, Vector3(HALF_WIDTH - BAR_X.y, 0.05, 0.5), Transform3D(Basis.IDENTITY, Vector3((HALF_WIDTH + BAR_X.y) / 2.0, BAR_TOP - 0.03, BAR_Z)), 0.01, false)
	# Raised panels along the front between little columns.
	var bays := 7
	for i in bays:
		var x := BAR_X.x + width * (i + 0.5) / bays
		batch.bevel_box(dark, Vector3(width / bays - 0.2, 0.58, 0.04), Transform3D(Basis.IDENTITY, Vector3(x, 0.56, front - 0.01)), 0.018, false)
	for i in bays + 1:
		batch.bevel_box(dark, Vector3(0.1, BAR_TOP - 0.08, 0.07), Transform3D(Basis.IDENTITY, Vector3(clampf(BAR_X.x + width * i / bays, BAR_X.x + 0.06, BAR_X.y - 0.06), (BAR_TOP - 0.08) / 2.0, front)), 0.02, false)
	# The top, its brass edge and the footrail.
	batch.bevel_box(dark, Vector3(width + 0.1, 0.06, 0.72), Transform3D(Basis.IDENTITY, Vector3(mid, BAR_TOP - 0.03, BAR_Z + 0.06)), 0.02, false)
	batch.rod(brass, 0.02, Vector3(BAR_X.x, BAR_TOP - 0.03, BAR_Z + 0.42), Vector3(BAR_X.y, BAR_TOP - 0.03, BAR_Z + 0.42), true)
	batch.rod(brass, 0.025, Vector3(BAR_X.x, 0.24, front + 0.16), Vector3(BAR_X.y, 0.24, front + 0.16), true)
	for i in 5:
		var x := BAR_X.x + 0.3 + (width - 0.6) * i / 4.0
		batch.rod(brass, 0.014, Vector3(x, 0.24, front + 0.16), Vector3(x, 0.24, front))
	batch.build(self, "Bar")
	# Beer pumps: china handles on a brass-bound block, each with its clip.
	var pumps := MeshBatch.new()
	var names: Array[String] = ["BASELINE\nBITTER", "SUMP\nSTOUT", "PIPE\nMILD"]
	for i in 3:
		var at := Vector3(1.95 + i * 0.24, BAR_TOP, BAR_Z - 0.02)
		pumps.bevel_box(dark, Vector3(0.12, 0.16, 0.14), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.08, 0.0)), 0.02, false)
		pumps.rod(brass, 0.011, at + Vector3(0.0, 0.16, 0.0), at + Vector3(0.0, 0.24, 0.0))
		pumps.rod(MegablockKit.flat([Color(0.45, 0.1, 0.07), Color(0.04, 0.04, 0.045), Color(0.75, 0.7, 0.6)][i], 0.25), 0.021, at + Vector3(0.0, 0.24, 0.0), at + Vector3(0.0, 0.42, -0.015), true)
		pumps.rod(brass, 0.024, at + Vector3(0.0, 0.42, -0.015), at + Vector3(0.0, 0.435, -0.016), true)
		pumps.bevel_box(MegablockKit.flat(Color(0.12, 0.06, 0.05), 0.4), Vector3(0.13, 0.1, 0.012), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.2, 0.08)), 0.004, false)
		pumps.rod(brass, 0.01, at + Vector3(0.0, 0.1, -0.07), at + Vector3(0.0, 0.07, -0.17))
		BoozerKit.text(self, names[i], at + Vector3(0.0, 0.2, 0.0875), 0.0, 24, BoozerKit.GOLD, true, 0.0011)
	# Bar towels and a tray of empties.
	pumps.bevel_box(FurnitureKit.cloth(Color(0.32, 0.1, 0.08)), Vector3(0.5, 0.012, 0.24), Transform3D(Basis.IDENTITY, Vector3(SERVE.x + 0.2, BAR_TOP + 0.002, SERVE.z)), 0.004, false)
	pumps.cylinder(brass, 0.17, 0.012, Transform3D(Basis.IDENTITY, Vector3(-0.75, BAR_TOP + 0.006, BAR_Z)), true, false, 24)
	pumps.build(self, "Pumps", false)
	for spot: Vector2 in [Vector2(-0.8, 0.04), Vector2(-0.68, -0.05), Vector2(-0.79, -0.08)]:
		var empty := BoozerKit.glass("")
		empty.position = Vector3(spot.x, BAR_TOP + 0.014, BAR_Z + spot.y)
		add_child(empty)
	GrimeKit.model(self, "CashRegister_01", Vector3(4.2, 0.96, -DEPTH + 0.35), 0.0, 1.0, false)
	# The stools nobody's on.
	for x: float in [-0.3, 0.75, 1.75, 2.6]:
		_add_stool("metal_stool_01", Vector3(x, 0.0, STOOL_Z + 0.05 * sin(x * 9.0)), x * 77.0)


## The lit shelves behind Barlow.
func _build_back_bar() -> void:
	var batch := MeshBatch.new()
	var dark := BoozerKit.wood(Color(0.6, 0.45, 0.4), 0.4)
	var x0 := BAR_X.x + 0.5
	var x1 := HALF_WIDTH - 0.3
	var mid := (x0 + x1) / 2.0
	var width := x1 - x0
	var back := -DEPTH + 0.02
	batch.bevel_box(dark, Vector3(width, 0.94, 0.5), Transform3D(Basis.IDENTITY, Vector3(mid, 0.47, back + 0.25)), 0.02)
	batch.box_at(MegablockKit.flat(Color(0.12, 0.09, 0.06), 0.15, 0.6), Vector3(width, 1.45, 0.02), Vector3(mid, 1.7, back + 0.05), false)
	for i in 4:
		batch.bevel_box(dark, Vector3(0.12, 1.75, 0.26), Transform3D(Basis.IDENTITY, Vector3(x0 + width * i / 3.0, 1.8, back + 0.13)), 0.02, false)
	batch.bevel_box(dark, Vector3(width + 0.2, 0.2, 0.34), Transform3D(Basis.IDENTITY, Vector3(mid, 2.7, back + 0.16)), 0.04, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var glow := MeshBatch.new()
	for row in 3:
		var y := 1.0 + row * 0.5
		if row > 0:
			batch.bevel_box(dark, Vector3(width, 0.03, 0.22), Transform3D(Basis.IDENTITY, Vector3(mid, y - 0.015, back + 0.14)), 0.008, false)
		glow.box_at(MegablockKit.glow(BoozerKit.AMBER, 2.2), Vector3(width - 0.2, 0.015, 0.02), Vector3(mid, y + 0.44, back + 0.07), false)
		for bay in 3:
			if row == 0 and bay == 2:
				continue  # The till.
			BoozerKit.bottles(batch, Vector3(x0 + width * bay / 3.0 + 0.1, y, back + 0.17), width / 3.0 - 0.2, 15, rng)
	batch.build(self, "BackBar", false)
	var lit := Node3D.new()
	lit.name = "ShelfLights"
	add_child(lit)
	glow.build(lit, "Strips", false)
	powered.append(lit)
	BoozerKit.text(self, "THE BASELINE BOOZER", Vector3(mid, 2.7, back + 0.335), 0.0, 60, BoozerKit.GOLD, false)
	# The bell he rings for a round.
	var bell := MeshBatch.new()
	var at := Vector3(BAR_X.x + 0.2, 2.05, -DEPTH + 0.3)
	bell.rod(FurnitureKit.black_iron(), 0.012, Vector3(at.x, at.y + 0.16, -DEPTH), at + Vector3(0.0, 0.16, 0.0))
	bell.cylinder(BoozerKit.brass(), 0.05, 0.1, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.08, 0.0)), true, false, 16)
	bell.cylinder(BoozerKit.brass(), 0.08, 0.03, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.02, 0.0)), true, false, 16)
	bell.build(self, "Bell", false)


## High-backed benches either side of a fixed table, end-on to the wall.
func _build_booth(index: int) -> void:
	var z := BOOTHS[index]
	var batch := MeshBatch.new()
	var dark := BoozerKit.wood(Color(0.6, 0.45, 0.4), 0.4)
	var seat := FurnitureKit.vinyl(BoozerKit.OXBLOOD)
	var length := (HALF_WIDTH - BOOTH_X) * 2.0 - 0.1
	for side: float in [-1.0, 1.0]:
		var at := Vector3(BOOTH_X, 0.0, z + side * 0.92)
		batch.bevel_box(dark, Vector3(length, SEAT - 0.1, 0.42), Transform3D(Basis.IDENTITY, at + Vector3(0.0, (SEAT - 0.1) / 2.0, 0.0)), 0.015, false)
		batch.bevel_box(seat, Vector3(length - 0.04, 0.12, 0.48), Transform3D(Basis.IDENTITY, at + Vector3(0.0, SEAT - 0.06, -side * 0.02)), 0.035, false)
		batch.bevel_box(dark, Vector3(length, 1.35, 0.07), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.675, side * 0.27)), 0.02, false)
		# Buttoned vinyl up the back.
		for k in 4:
			batch.bevel_box(seat, Vector3(length / 4.0 - 0.01, 0.62, 0.08), Transform3D(Basis.IDENTITY, at + Vector3(length * (k + 0.5) / 4.0 - length / 2.0, 0.86, side * 0.2)), 0.03, false)
		batch.bevel_box(dark, Vector3(length + 0.06, 0.06, 0.12), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.37, side * 0.27)), 0.02, false)
		batch.add_solid(Vector3(length, 1.35, 0.2), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.675, side * 0.2)))
		batch.add_solid(Vector3(length, SEAT, 0.46), Transform3D(Basis.IDENTITY, at + Vector3(0.0, SEAT / 2.0, 0.0)))
	batch.bevel_box(dark, Vector3(length - 0.15, 0.05, 0.62), Transform3D(Basis.IDENTITY, Vector3(BOOTH_X + 0.05, TABLE_TOP - 0.025, z)), 0.015, false)
	batch.box_at(BoozerKit.brass(), Vector3(0.012, 0.03, 0.56), Vector3(BOOTH_X + 0.05 - (length - 0.15) / 2.0, TABLE_TOP - 0.025, z), false)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.1, TABLE_TOP - 0.05, 0.1), Transform3D(Basis.IDENTITY, Vector3(BOOTH_X + 0.1, (TABLE_TOP - 0.05) / 2.0, z)), 0.01, false)
	batch.add_solid(Vector3(length - 0.15, TABLE_TOP, 0.6), Transform3D(Basis.IDENTITY, Vector3(BOOTH_X + 0.05, TABLE_TOP / 2.0, z)))
	batch.build(self, "Booth%d" % index)
	var empties: Array[Vector3] = [Vector3(5.45, TABLE_TOP, z + 0.12), Vector3(5.55, TABLE_TOP, z - 0.04)]
	for i in index + 1:
		var empty := BoozerKit.glass("")
		empty.position = empties[i]
		add_child(empty)


## Lenk's table with his dice, and a barrel for standing at.
func _build_floor_tables() -> void:
	FurnitureKit.round_table(self, ROUND_TABLE, Color(0.26, 0.12, 0.08), 0.46)
	_add_stool("metal_stool_02", ROUND_TABLE + Vector3(0.72, 0.0, 0.35), 40.0)
	_add_stool("metal_stool_02", ROUND_TABLE + Vector3(-0.68, 0.0, 0.42), 110.0)
	var dice := MeshBatch.new()
	var bone := MegablockKit.flat(Color(0.86, 0.8, 0.66), 0.4)
	var ink := MegablockKit.flat(Color(0.05, 0.04, 0.04), 0.6)
	var top := ROUND_TABLE + Vector3.UP * 0.773
	for spot: Vector3 in [Vector3(0.05, 0.0, 0.12), Vector3(0.12, 0.0, 0.06), Vector3(-0.08, 0.0, 0.2), Vector3(-0.14, 0.0, 0.13)]:
		var at := Transform3D(Basis(Vector3.UP, spot.x * 40.0), top + spot + Vector3.UP * 0.011)
		dice.bevel_box(bone, Vector3.ONE * 0.022, at, 0.003, false)
		for pip: Vector2 in [Vector2(-0.005, -0.005), Vector2(0.005, 0.005)]:
			dice.cylinder(ink, 0.0018, 0.0006, at * Transform3D(Basis.IDENTITY, Vector3(pip.x, 0.0112, pip.y)), true, false, 6)
	dice.cylinder(MegablockKit.flat(Color(0.2, 0.1, 0.06), 0.7), 0.035, 0.09, Transform3D(Basis.IDENTITY, top + Vector3(-0.2, 0.045, -0.12)), true, false, 16)
	dice.build(self, "Dice", false)
	GrimeKit.barrel(self, Vector3(-5.35, 0.0, -1.0), 15.0)
	BoozerKit.chalkboard(self, Vector3(-1.75, 0.0, -0.75), 170.0, "PIE\n(NO)\nSOUP\n(ASK)\nSINGING\n(DON'T)")


## Darts, the jukebox, the brass line, the telly, notices and the toilets.
func _build_walls() -> void:
	var left := -HALF_WIDTH
	var batch := MeshBatch.new()
	var dark := BoozerKit.wood(Color(0.45, 0.38, 0.35), 0.45)
	var flat_on := Basis(Vector3.BACK, -PI / 2.0)
	# The board: a cork surround pocked with misses, rings and wedges.
	batch.box_at(MegablockKit.flat(Color(0.34, 0.22, 0.12), 1.0), Vector3(0.04, 1.0, 1.0), Vector3(left + 0.03, DART_BOARD.y, DARTS_Z), false)
	batch.cylinder(MegablockKit.flat(Color(0.03, 0.03, 0.03), 0.9), 0.23, 0.03, Transform3D(flat_on, Vector3(left + 0.06, DART_BOARD.y, DARTS_Z)), true, false, 40)
	var wedges: Array[Material] = [MegablockKit.flat(Color(0.7, 0.62, 0.46), 0.9), MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.9)]
	var rings: Array[Material] = [MegablockKit.flat(Color(0.5, 0.06, 0.05), 0.9), MegablockKit.flat(Color(0.06, 0.3, 0.12), 0.9)]
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		for ring: Array in [[0.0, 0.105, wedges], [0.105, 0.115, rings], [0.115, 0.17, wedges], [0.17, 0.18, rings]]:
			var points: Array[Vector3] = []
			for corner: Vector2 in [Vector2(ring[0], a), Vector2(ring[1], a), Vector2(ring[1], b), Vector2(ring[0], b)]:
				points.append(DART_BOARD + Vector3(0.006, sin(corner.y) * corner.x, -cos(corner.y) * corner.x))
			var paint: Material = (ring[2] as Array[Material])[i % 2]
			batch.triangle(paint, points[0], points[1], points[2], Transform3D.IDENTITY)
			batch.triangle(paint, points[0], points[2], points[3], Transform3D.IDENTITY)
	batch.cylinder(rings[1], 0.018, 0.006, Transform3D(flat_on, DART_BOARD + Vector3(0.007, 0.0, 0.0)), true, false, 12)
	batch.cylinder(rings[0], 0.008, 0.009, Transform3D(flat_on, DART_BOARD + Vector3(0.007, 0.0, 0.0)), true, false, 10)
	batch.box_at(MegablockKit.flat(Color(0.7, 0.62, 0.46), 0.8), Vector3(0.05, 0.004, 0.9), Vector3(-3.7, 0.004, DARTS_Z), false)
	# The survey line, ruled along the wall in brass.
	batch.box_at(BoozerKit.brass(), Vector3(0.012, 0.014, 2.6), Vector3(left + 0.055, 1.0, -8.5), false)
	batch.bevel_box(BoozerKit.brass(), Vector3(0.015, 0.2, 0.42), Transform3D(Basis.IDENTITY, Vector3(left + 0.055, 1.42, -8.5)), 0.004, false)
	# The toilets' door, nailed up.
	batch.bevel_box(dark, Vector3(1.05, 2.15, 0.08), Transform3D(Basis.IDENTITY, Vector3(-4.3, 1.075, -DEPTH + 0.07)), 0.015, false)
	for k in 2:
		batch.box_at(MegablockKit.flat(Color(0.42, 0.32, 0.2), 0.9), Vector3(1.35, 0.14, 0.03), Vector3(-4.3, 0.9 + k * 0.75, -DEPTH + 0.13), false)
	# Frames: things from when somebody still took pictures.
	for i in 4:
		var at := Vector3(HALF_WIDTH - 0.02, 1.95 + 0.1 * (i % 2), -0.9 - i * 1.55)
		batch.bevel_box(dark, Vector3(0.03, 0.46, 0.6), Transform3D(Basis.IDENTITY, at), 0.01, false)
		batch.box_at(MegablockKit.flat([Color(0.4, 0.34, 0.24), Color(0.22, 0.26, 0.26), Color(0.42, 0.28, 0.18), Color(0.3, 0.3, 0.24)][i], 0.6), Vector3(0.005, 0.36, 0.5), at + Vector3(-0.017, 0.0, 0.0), false)
		batch.box_at(MegablockKit.flat(Color(0.12, 0.1, 0.08), 0.6), Vector3(0.006, 0.14 + 0.04 * i, 0.5), at + Vector3(-0.018, -0.11 + 0.02 * i, 0.0), false)
	batch.build(self, "WallFittings", false)
	BoozerKit.text(self, "SURVEY DATUM\n0.00 M", Vector3(left + 0.064, 1.42, -8.5), 90.0, 40, Color(0.14, 0.08, 0.03), false, 0.0018)
	BoozerKit.text(self, "OUT OF ORDER\nSINCE FLOOR 9", Vector3(-4.3, 1.38, -DEPTH + 0.125), 0.0, 50, Color(0.8, 0.74, 0.6), false)
	var board := "BARRED\n\nHORACE (DEAD)\nBOTH KESLERS\nWHOEVER BIT TAM\nTHE MIDDLE KESLER\nLENK  LENK  LENK"
	FurnitureKit.wall_shelf(self, Vector3(left, 1.5, -2.35), 90.0, 0.9, true, 2207)
	var slate := MeshBatch.new()
	slate.bevel_box(dark, Vector3(0.9, 0.86, 0.04), Transform3D(Basis.IDENTITY, Vector3(-2.6, 1.85, -DEPTH + 0.03)), 0.015, false)
	slate.box_at(MegablockKit.flat(Color(0.045, 0.05, 0.05), 0.95), Vector3(0.8, 0.76, 0.01), Vector3(-2.6, 1.85, -DEPTH + 0.05), false)
	slate.build(self, "Slate", false)
	BoozerKit.text(self, board, Vector3(-2.6, 1.85, -DEPTH + 0.06), 0.0, 40, Color(0.84, 0.83, 0.78), false, 0.0018)
	_notice("Read the brass plate", "A survey plate, polished by eighty years of elbows: DATUM 0.00 M. ALL LEVELS TAKEN FROM THIS LINE. Under it somebody has scratched: AND IT'S STILL DOWNHILL FROM HERE.", Vector3(left + 0.5, 0.0, -8.5), Vector3(1.0, 2.0, 1.6))
	_notice("Try the toilets", "Nailed shut. There's a bucket somewhere. You decide you can wait.", Vector3(-4.3, 0.0, -DEPTH + 0.5), Vector3(1.0, 2.0, 0.9))
	_notice("Read the barred list", "BARRED: Horace (dead). Both Keslers. Whoever bit Tam. The middle Kesler. Lenk, crossed out and written back in three times.", Vector3(-2.6, 0.0, -DEPTH + 0.5), Vector3(1.0, 2.0, 0.9))
	jukebox = Jukebox.new()
	jukebox.name = "Jukebox"
	jukebox.position = Vector3(left + 0.06, 0.0, -3.9)
	jukebox.rotation.y = PI / 2.0
	add_child(jukebox)
	powered.append(jukebox.glow)
	var telly := FurnitureKit.wall_screen(self, Vector3(HALF_WIDTH, 2.35, -6.9), -90.0, Vector2(1.1, 0.62), Color(0.35, 0.75, 0.9), "HAULER LEAGUE\nDEPOT 7   0\nDEPOT 4   0\nABANDONED: SMOG", 0.0016)
	powered.append(telly)


## Something on the wall to press E on and read.
func _notice(label: String, words: String, pos: Vector3, size: Vector3) -> void:
	var spot := AreaDoor.new()
	spot.name = label.to_pascal_case()
	spot.label = label
	spot.locked_message = words
	spot.position = pos
	spot.size = size
	add_child(spot)


func _build_lights() -> void:
	var lamps: Array[Array] = [
		[Vector3(0.0, HEIGHT, -7.1), 1.3, 4.8], [Vector3(3.1, HEIGHT, -7.1), 1.3, 4.8],
		[ROUND_TABLE + Vector3.UP * HEIGHT, 1.6, 5.0],
		[Vector3(BOOTH_X, HEIGHT, BOOTHS[0]), 1.3, 4.0], [Vector3(BOOTH_X, HEIGHT, BOOTHS[1]), 1.3, 4.0],
	]
	for lamp: Array in lamps:
		_hang_lamp(lamp[0], lamp[1], lamp[2])
	# A hooded strip over the dartboard, the haze in the middle of the room
	# and the lamps on the shelves.
	for spot: Array in [[Vector3(-4.3, 2.6, DARTS_Z + 0.5), Color(1.0, 0.8, 0.55), 2.6, 5.5], [Vector3(1.6, 2.5, -4.6), Color(1.0, 0.72, 0.42), 1.5, 7.0], [Vector3(2.3, 1.75, -9.2), BoozerKit.AMBER, 1.1, 4.0]]:
		var light := OmniLight3D.new()
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		light.position = spot[0]
		add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
		powered.append(light)
	var neon := MegablockKit.neon_sign(self, Vector3(-2.2, 2.55, -DEPTH + 0.03), "BITTER", Color(1.0, 0.3, 0.12), 0.0, 0.75)
	powered.append(neon)
	# What light there is when the power's off: the concourse through the glass.
	var fill := OmniLight3D.new()
	fill.name = "Fill"
	fill.light_color = Color(0.55, 0.72, 0.75)
	fill.light_energy = 0.45
	fill.omni_range = 8.0
	fill.position = Vector3(-1.0, 1.9, -1.2)
	add_child(fill)


## An enamel shade on a chain from the ceiling point `at`, its light under it.
func _hang_lamp(at: Vector3, energy: float, reach: float) -> void:
	GrimeKit.model(self, "hanging_industrial_lamp", at, 0.0, LAMP_SCALE, false)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.38)
	light.light_energy = energy
	light.omni_range = reach
	light.position = at + Vector3.DOWN * (LAMP_DROP * LAMP_SCALE + 0.08)
	add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
	powered.append(light)

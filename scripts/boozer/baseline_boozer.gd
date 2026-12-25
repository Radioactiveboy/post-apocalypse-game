class_name BaselineBoozer
extends Node3D
## The Baseline Boozer, a ground-floor pub, loaded as its own area behind the
## door of BoozerFront (AreaLoader.enter()): a cramped izakaya in a concrete
## box. Charred planks and bare conduit, red paper lanterns, menu slips over a
## lit wall of sake, two booths between lattice screens, a dart machine, a
## jukebox (Jukebox), House Takahashi's portrait where the law wants it, and
## the datum line on the wall that every level in the hive is measured from,
## which is where the name comes from.
##
## Goro keeps the bar. His conversation ("boozer_landlord", BoozerLines)
## takes the Kin and calls dialogue_action() here, which pours a ServedDrink
## onto the bar to be picked up and drunk. Drink goes to
## SurvivalStats.drunk (Tipsy); past CUT_OFF he won't serve you any more.
## The regulars are BoozerPatrons. BoozerEvents makes things happen.
##
## Local layout, in metres, +Z toward the front (the way out):
##   room    x -HALF_WIDTH .. HALF_WIDTH, z -DEPTH .. 0, ceiling HEIGHT
##   door    x DOOR_X in the front wall
##   bar     x BAR_X, its middle on z BAR_Z, stools in front, Goro behind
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
const TOILETS_X := -4.3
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
## How tall the lanterns over the tables are.
const TABLE_LANTERN := 0.5
const LANDLORD := Vector3(1.4, 0.0, -8.25)
## Just inside the door, and where people come in from.
const DOORMAT := Vector3(DOOR_X, 0.0, -0.9)
## Where poured drinks go on the bar.
const SERVE := Vector3(0.4, BAR_TOP + 0.01, -7.2)
const MAX_SERVED := 3
const POUR_TIME := 2.2
## Goro stops serving you at this much (SurvivalStats.drunk, counting
## what's standing on the bar).
const CUT_OFF := 5.0
const FLAG_CUT_OFF := "boozer_cut_off"
## You've had the drink Goro owes you this visit (OutOfOrderQuest).
const FLAG_HOUSE_DRINK := "boozer_house_drink"
const FLAG_KENTA := "kenta_suspect"
const PRICES := {"draft": 2, "sake": 3, "shochu": 4, "water": 1}
## Losing this often to Kenta makes you wonder about his dice.
const SUSPICIOUS_AFTER := 2

## The regulars. "seat" is [kind, position]; "look_at" is where they face.
const REGULARS := [
	{
		"id": "boozer_tamaki", "name": "Tamaki", "role": "Old regular", "dialogue": "boozer_tamaki",
		"at": Vector3(3.5, 0.0, STOOL_Z), "sit": "bar", "look_at": Vector3(3.5, 1.0, -9.0), "drink": "sake",
		"examine": "Eighty if he's a day, folded over the counter like a coat somebody left. Lift grease in the creases of his hands that no soap will ever get out. He's smiling at something about a foot to your left.",
		"lines": ["Further up than you'd think, the sky.", "That's Haruo's stool, that one.", "I greased that. I greased all of that.", "Eleven floors down. With a lamp."],
		"face": {"seed": 2207, "race": "asian", "age": 0.95},
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03", "rehmanpolanski_beard_viking"], "gear": [["beanie", Color(0.26, 0.3, 0.36)]], "top": Color(0.42, 0.42, 0.46), "legs": Color(0.45, 0.42, 0.38), "hat": Color(0.5, 0.45, 0.4), "hair": Color(1.4, 1.35, 1.3), "height": 0.94, "build": 0.9},
		"voice": {"pitch": 128.0, "vowels": "oae", "rasp": 0.5, "rate": 0.75, "wobble": 0.8},
	},
	{
		"id": "boozer_kenta", "name": "Kenta", "role": "Dice man", "dialogue": "boozer_kenta",
		"at": ROUND_TABLE + Vector3(0.0, 0.0, -0.78), "sit": "stool", "look_at": ROUND_TABLE + Vector3(0.0, 0.8, 2.0), "drink": "shochu",
		"examine": "Thin, tidy and pleased to see you. His cuffs are cleaner than anything else in the room. The dice in front of him roll about a bit, then always seem to settle.",
		"lines": ["Two dice each, high throw takes it.", "Friendly game! Friendly!", "Somebody's luck is about to turn."],
		"face": {"seed": 3318, "race": "asian", "age": 0.4},
		"look": {"outfit": ["male_casualsuit03", "shoes03"], "gear": [["goggles", Color(0.7, 0.1, 0.2)]], "top": Color(0.5, 0.25, 0.34), "hair": Color(0.3, 0.27, 0.25), "height": 0.98, "build": 0.88},
		"voice": {"pitch": 132.0, "vowels": "aei", "rasp": 0.1, "rate": 1.3},
	},
	{
		"id": "boozer_dorn", "name": "Dorn", "role": "Foundry hand", "dialogue": "boozer_dorn",
		"at": Vector3(4.5, 0.0, BOOTHS[0] - 0.84), "sit": "booth", "look_at": Vector3(4.5, 1.0, 2.0), "drink": "draft",
		"examine": "Broad shoulders in a scorched work suit with a brass bull stitched on the pocket. One hand is mostly shiny scar. He drinks like somebody putting out a fire.",
		"lines": ["ODD! YOUR ROUND!", "Six in the morning, back on the ladles.", "One more, then home."],
		"face": {"seed": 4129, "race": "african", "age": 0.45},
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male"], "top": Color(0.52, 0.36, 0.26), "legs": Color(0.4, 0.32, 0.28), "hair": Color(0.3, 0.27, 0.25), "height": 1.0, "build": 1.08, "gear": [["headband", Color(0.6, 0.2, 0.1)]]},
		"voice": {"pitch": 165.0, "vowels": "aeo", "rasp": 0.3, "rate": 0.95},
	},
	{
		"id": "boozer_odd", "name": "Odd", "role": "Hammer man", "dialogue": "boozer_odd",
		"at": Vector3(5.1, 0.0, BOOTHS[0] + 0.84), "sit": "booth", "look_at": Vector3(5.1, 1.0, -6.0), "drink": "draft",
		"examine": "Enormous and gentle-looking, with cotton stuffed in both ears out of habit. The glass looks like a thimble in his hand. He's watching everyone's lips.",
		"lines": ["WHOSE ROUND IS IT?", "WHAT DID HE SAY?", "IT'S QUIET IN HERE. NICE."],
		"face": {"seed": 4730, "race": "caucasian", "age": 0.55},
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "wdg_scruffy_beard"], "top": Color(0.42, 0.38, 0.34), "legs": Color(0.34, 0.32, 0.3), "hair": Color(0.75, 0.5, 0.35), "bald": true, "height": 1.08, "build": 1.24},
		"voice": {"pitch": 80.0, "vowels": "aou", "rasp": 0.35, "rate": 0.85},
	},
	{
		"id": "boozer_clerk", "name": "Sato", "role": "Nervous clerk", "dialogue": "boozer_clerk",
		"at": Vector3(5.0, 0.0, BOOTHS[1] - 0.84), "sit": "booth", "look_at": Vector3(5.0, 1.0, 0.0), "drink": "water",
		"examine": "A Wesland pay clerk with the badge turned round so you can't read it. Ink on the fingers, collar buttoned to the top. Every time the door goes, one eye goes with it.",
		"lines": ["Was that the door?", "I am at home with a fever.", "Is that a camera? That's a lamp. Good."],
		"face": {"seed": 5512, "race": "asian", "age": 0.35},
		"look": {"outfit": ["male_casualsuit05", "shoes03"], "top": Color(0.62, 0.6, 0.58), "hair": Color(0.6, 0.5, 0.42), "height": 0.96, "build": 0.86},
		"voice": {"pitch": 150.0, "vowels": "eia", "rasp": 0.05, "rate": 1.4, "wobble": 0.6},
	},
	{
		"id": "boozer_vosk", "name": "Vosk", "role": "Night hauler", "dialogue": "boozer_vosk", "idle": "Idle_Arms_Crossed",
		"at": Vector3(-3.35, 0.0, DARTS_Z + 0.15), "look_at": DART_BOARD, "darts": true,
		"examine": "A hauler driver at the start of the night shift, three darts in a top pocket and the thousand-metre stare of somebody who's just worked out a double finish.",
		"lines": ["On the wire! On the WIRE!", "Four hundred and six.", "You're over the line, Jun."],
		"face": {"seed": 6624, "race": "caucasian", "age": 0.42},
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "rehmanpolanski_moustache_viking"], "top": Color(0.35, 0.42, 0.4), "legs": Color(0.4, 0.38, 0.32), "hair": Color(0.45, 0.4, 0.36), "height": 1.02, "build": 1.04},
		"voice": {"pitch": 105.0, "vowels": "aoe", "rasp": 0.25, "rate": 1.05},
	},
	{
		"id": "boozer_jun", "name": "Jun", "role": "Day hauler", "dialogue": "boozer_jun", "idle": "Idle_Hands_On_Hips",
		"at": Vector3(-3.0, 0.0, DARTS_Z + 1.35), "look_at": DART_BOARD, "darts": true,
		"examine": "The other half of the same hauler. Same boots, same tan line where the visor sits, opposite opinion on everything. He's counting on his fingers and doesn't like the answer.",
		"lines": ["That was IN.", "Three-ninety-nine, was it?", "Best of nine. Best of nineteen."],
		"face": {"seed": 6731, "race": "asian", "age": 0.3},
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "toigo_ankle_boots_male", "aethelraed_unraed_cloche_hat"], "top": Color(0.62, 0.42, 0.28), "legs": Color(0.36, 0.36, 0.32), "hat": Color(0.5, 0.3, 0.2), "hair": Color(0.3, 0.27, 0.25), "height": 0.98, "build": 1.0},
		"voice": {"pitch": 124.0, "vowels": "eao", "rasp": 0.15, "rate": 1.25},
	},
]

## Set before it's added when you're coming back in from the toilets.
var from_toilets := false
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
var _kenta_wins := 0


func _ready() -> void:
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.randomize()
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if not from_toilets:
		DialogueState.clear_flag(FLAG_HOUSE_DRINK)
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


## Where the player appears: just inside the front door, facing in, or back
## out of the toilets.
func arrival() -> Transform3D:
	if from_toilets:
		return global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3(TOILETS_X, 0.1, -DEPTH + 1.4))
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
	if action == "house_draft":
		if waiting() + _pouring.size() >= MAX_SERVED:
			DialogueState.clear_flag(FLAG_HOUSE_DRINK)
			return "house_full"
		DialogueState.set_flag(FLAG_HOUSE_DRINK)
		pour("draft")
	if action == "treat_tamaki":
		patron("boozer_tamaki").raise_glass()
		BoozerKit.sound(self, "glass_clink_2", Vector3(3.3, 1.2, -7.0))
	return ""


func _order(drink: String, customer: Node) -> String:
	if waiting() + _pouring.size() >= MAX_SERVED:
		_pay(customer, PRICES[drink])
		return "bar_full"
	pour(drink)
	return ""


## Goro pours a drink and puts it on the bar.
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
	# Whatever was still being drunk off isn't Goro's problem out there.
	DialogueState.clear_flag(FLAG_CUT_OFF)


## Two dice each, the stake already taken. Kenta picks his low one up again
## when he thinks he can.
func _throw_dice(stake: int, customer: Node) -> String:
	BoozerKit.sound(self, "dice_roll", ROUND_TABLE + Vector3.UP * TABLE_TOP)
	var yours := _rng.randi_range(1, 6) + _rng.randi_range(1, 6)
	var low := _rng.randi_range(1, 6)
	if low <= 2 and _rng.randf() < Luck.bad(0.6):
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
	_kenta_wins += 1
	if _kenta_wins >= SUSPICIOUS_AFTER:
		DialogueState.set_flag(FLAG_KENTA)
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
		"id": "boozer_goro", "name": "Goro", "role": "Bar master", "dialogue": "boozer_landlord", "idle": "Idle_Arms_Crossed",
		"at": LANDLORD, "look_at": Vector3(1.0, 1.4, -2.0),
		"examine": "A big man gone comfortable, one shoulder riding lower than the other from an old dock injury. A red cloth round his head, forearms like dock cable, and a stare that has closed more fights than it's started. There's an iron bar under the counter. You can tell by how he stands.",
		"lines": ["Glasses back on the counter!", "I saw that.", "If you're going to be sick, do it on somebody else's level.", "Who had the sake?"],
		"face": {"seed": 1919, "race": "asian", "age": 0.62},
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "toigo_ankle_boots_male"],
			"top": Color(0.3, 0.32, 0.42), "legs": Color(0.25, 0.24, 0.26), "hair": Color(0.35, 0.33, 0.33), "bald": true,
			"height": 1.03, "build": 1.24, "gear": [["headband", Color(0.62, 0.06, 0.05)]],
		},
		"voice": {"pitch": 88.0, "vowels": "aoe", "rasp": 0.4, "rate": 0.95},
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
	var planks := BoozerKit.wood(Color(0.42, 0.37, 0.38), 0.55)
	var iron := FurnitureKit.black_iron()
	var concrete := MegablockKit.concrete()
	# The floor and ceiling in quarters, so every part gets the lights near it.
	for ix in 2:
		for iz in 2:
			var tile := MeshBatch.new()
			var at := Vector3((ix - 0.5) * HALF_WIDTH, 0.0, -DEPTH * (iz + 0.5) / 2.0)
			var size := Vector2(HALF_WIDTH, DEPTH / 2.0)
			tile.box_at(BoozerKit.wet_floor(), Vector3(size.x, 0.3, size.y), at + Vector3(0.0, -0.15, 0.0))
			tile.box_at(MegablockKit.flat(Color(0.1, 0.1, 0.115), 0.95), Vector3(size.x, 0.2, size.y), at + Vector3(0.0, HEIGHT + 0.1, 0.0))
			tile.build(self, "Slab%d%d" % [ix, iz])
	for side: float in [-1.0, 1.0]:
		var x := side * HALF_WIDTH
		batch.box_at(concrete, Vector3(WALL, HEIGHT, DEPTH), Vector3(x + side * WALL / 2.0, HEIGHT / 2.0, mid))
		batch.box_at(planks, Vector3(0.05, 1.3, DEPTH), Vector3(x - side * 0.025, 0.65, mid), false)
		batch.box_at(iron, Vector3(0.09, 0.05, DEPTH), Vector3(x - side * 0.045, 1.32, mid), false)
		# Steel ribs up the walls, with a warning band at head height.
		for z: float in [-0.12, -3.3, -5.95, -9.88]:
			batch.box_at(FurnitureKit.gunmetal(), Vector3(0.14, HEIGHT, 0.18), Vector3(x - side * 0.07, HEIGHT / 2.0, z), false)
	batch.box_at(concrete, Vector3(HALF_WIDTH * 2.0 + WALL * 2.0, HEIGHT, WALL), Vector3(0.0, HEIGHT / 2.0, -DEPTH - WALL / 2.0))
	batch.box_at(planks, Vector3(HALF_WIDTH * 2.0, 1.3, 0.05), Vector3(0.0, 0.65, -DEPTH + 0.025), false)
	batch.box_at(iron, Vector3(HALF_WIDTH * 2.0, 0.05, 0.09), Vector3(0.0, 1.32, -DEPTH + 0.045), false)
	batch.build(self, "Walls")
	# The hive's own plumbing, straight through the room.
	var pipes := MeshBatch.new()
	for z: float in [-1.6, -5.7]:
		pipes.bevel_box(FurnitureKit.gunmetal(), Vector3(HALF_WIDTH * 2.0, 0.2, 0.16), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT - 0.1, z)), 0.02, false)
	pipes.bevel_box(FurnitureKit.steel(), Vector3(0.55, 0.36, DEPTH), Transform3D(Basis.IDENTITY, Vector3(-2.2, HEIGHT - 0.2, mid)), 0.02, false)
	for k in 9:
		pipes.box_at(iron, Vector3(0.6, 0.4, 0.04), Vector3(-2.2, HEIGHT - 0.2, -0.6 - k * 1.1), false)
	pipes.rod(MegablockKit.rusted_metal(), 0.07, Vector3(-HALF_WIDTH + 0.2, HEIGHT - 0.2, 0.0), Vector3(-HALF_WIDTH + 0.2, HEIGHT - 0.2, -DEPTH))
	var wires: Array[Color] = [Color(0.45, 0.05, 0.05), Color(0.05, 0.05, 0.06), Color(0.05, 0.05, 0.06), Color(0.08, 0.2, 0.3), Color(0.05, 0.05, 0.06)]
	for k in wires.size():
		var x := 2.3 + k * 0.05
		pipes.rod(MegablockKit.flat(wires[k], 0.6), 0.017, Vector3(x, HEIGHT - 0.04, 0.0), Vector3(x + 0.3, HEIGHT - 0.06 - 0.02 * (k % 2), -DEPTH))
	pipes.build(self, "Services")
	MegablockKit.decal(self, "dirt", Vector3(DOOR_X, 0.0, -1.4), Vector3(1.8, 0.0, 1.8), 10.0)
	MegablockKit.decal(self, "puddle", Vector3(1.9, 0.0, -5.7), Vector3(1.3, 0.0, 0.9), 40.0)
	MegablockKit.decal(self, "puddle", Vector3(-2.3, 0.0, -4.6), Vector3(1.0, 0.0, 1.2), 70.0)
	MegablockKit.wall_decal(self, "leak", Vector3(-3.4, 2.3, -DEPTH + 0.02), Vector2(0.8, 1.4), 0.0)
	MegablockKit.wall_decal(self, "graffiti_2", Vector3(-HALF_WIDTH + 0.02, 2.0, -1.2), Vector2(1.5, 1.0), 90.0)


func _build_front_wall() -> void:
	var batch := MeshBatch.new()
	var planks := BoozerKit.wood(Color(0.42, 0.37, 0.38), 0.55)
	var iron := FurnitureKit.black_iron()
	var face := Basis(Vector3.UP, PI)
	batch.box_at(MegablockKit.concrete(), Vector3(HALF_WIDTH * 2.0 + WALL * 2.0, HEIGHT, WALL), Vector3(0.0, HEIGHT / 2.0, WALL / 2.0))
	for span: Vector2 in [Vector2(-HALF_WIDTH, DOOR_X - 0.9), Vector2(DOOR_X + 0.9, HALF_WIDTH)]:
		batch.box_at(planks, Vector3(span.y - span.x, 1.3, 0.05), Vector3((span.x + span.y) / 2.0, 0.65, -0.025), false)
		batch.box_at(iron, Vector3(span.y - span.x, 0.05, 0.09), Vector3((span.x + span.y) / 2.0, 1.32, -0.045), false)
	# The concourse's cold light through the screens.
	for i in 2:
		BoozerKit.lattice(batch, Transform3D(face, Vector3(-0.6 + i * 3.4, 2.05, -0.03)), Vector2(2.1, 1.2), Color(0.12, 0.34, 0.36), iron, 60 + i)
	# The sliding door, and the back of the curtain over it.
	for side: float in [-1.0, 1.0]:
		var z := -0.03 - (0.05 if side > 0.0 else 0.0)
		BoozerKit.lattice(batch, Transform3D(face, Vector3(DOOR_X + side * 0.4, 1.2, z)), Vector2(0.78, 2.2), Color(0.12, 0.34, 0.36), iron, 70 + int(side))
		batch.box_at(iron, Vector3(0.12, 2.45, 0.14), Vector3(DOOR_X + side * 0.87, 1.22, -0.06), false)
	batch.box_at(iron, Vector3(1.86, 0.12, 0.14), Vector3(DOOR_X, 2.42, -0.06), false)
	batch.box_at(FurnitureKit.steel(), Vector3(1.6, 0.012, 0.9), Vector3(DOOR_X, 0.006, -0.5), false)
	batch.build(self, "Front")
	BoozerKit.lettering(self, "足元注意", Vector3(DOOR_X, 2.86, -0.03), 180.0, 0.2, Color(0.9, 0.62, 0.12))
	BoozerKit.text(self, "MIND THE STEP. THERE ISN'T ONE.", Vector3(DOOR_X, 2.66, -0.03), 180.0, 40, Color(0.7, 0.66, 0.6))
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Leave the bar"
	exit.target = "megablock"
	exit.position = Vector3(DOOR_X, 0.0, -0.45)
	exit.size = Vector3(1.4, 2.2, 0.9)
	add_child(exit)


func _build_bar() -> void:
	var batch := MeshBatch.new()
	var slats := BoozerKit.wood(Color(0.5, 0.36, 0.34), 0.5)
	var top := BoozerKit.wood(Color(0.75, 0.5, 0.42), 0.22)
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.steel()
	var width := BAR_X.y - BAR_X.x
	var mid := (BAR_X.x + BAR_X.y) / 2.0
	var front := BAR_Z + 0.25
	batch.box_at(iron, Vector3(width, BAR_TOP - 0.06, 0.5), Vector3(mid, (BAR_TOP - 0.06) / 2.0, BAR_Z))
	# The end that turns back to the wall, and the flap at the other.
	batch.box_at(iron, Vector3(0.4, BAR_TOP - 0.06, DEPTH + BAR_Z), Vector3(BAR_X.x + 0.2, (BAR_TOP - 0.06) / 2.0, (BAR_Z - DEPTH) / 2.0))
	batch.bevel_box(top, Vector3(0.5, 0.06, DEPTH + BAR_Z), Transform3D(Basis.IDENTITY, Vector3(BAR_X.x + 0.2, BAR_TOP - 0.03, (BAR_Z - DEPTH) / 2.0)), 0.01, false)
	batch.box_at(steel, Vector3(HALF_WIDTH - BAR_X.y, BAR_TOP - 0.1, 0.06), Vector3((HALF_WIDTH + BAR_X.y) / 2.0, (BAR_TOP - 0.1) / 2.0, BAR_Z))
	batch.box_at(steel, Vector3(HALF_WIDTH - BAR_X.y, 0.04, 0.5), Vector3((HALF_WIDTH + BAR_X.y) / 2.0, BAR_TOP - 0.02, BAR_Z), false)
	# Upright slats down the front, a steel kick plate, and the foot rail.
	var count := int(width / 0.09)
	for i in count:
		batch.box_at(slats, Vector3(0.05, 0.72, 0.04), Vector3(BAR_X.x + (i + 0.5) * width / count, 0.6, front + 0.02), false)
	batch.box_at(steel, Vector3(width, 0.2, 0.03), Vector3(mid, 0.1, front + 0.01), false)
	batch.rod(steel, 0.025, Vector3(BAR_X.x, 0.24, front + 0.18), Vector3(BAR_X.y, 0.24, front + 0.18), true)
	for i in 5:
		var x := BAR_X.x + 0.3 + (width - 0.6) * i / 4.0
		batch.rod(steel, 0.014, Vector3(x, 0.24, front + 0.18), Vector3(x, 0.24, front))
	# A thick plank top, square-edged, bolted down with steel straps.
	batch.bevel_box(top, Vector3(width + 0.1, 0.08, 0.74), Transform3D(Basis.IDENTITY, Vector3(mid, BAR_TOP - 0.04, BAR_Z + 0.07)), 0.008, false)
	for i in 4:
		batch.box_at(steel, Vector3(0.05, 0.085, 0.75), Vector3(BAR_X.x + 0.08 + i * (width - 0.16) / 3.0, BAR_TOP - 0.041, BAR_Z + 0.07), false)
	batch.build(self, "Bar")
	var glow := MeshBatch.new()
	glow.box_at(MegablockKit.glow(BoozerKit.RED, 0.9), Vector3(width - 0.1, 0.02, 0.02), Vector3(mid, BAR_TOP - 0.1, front + 0.05), false)
	_light_up(glow, "BarStrip")
	# The draft tower, and what's lying about on the counter.
	var taps := MeshBatch.new()
	var tower := Vector3(2.2, BAR_TOP, BAR_Z - 0.04)
	taps.cylinder(steel, 0.05, 0.36, Transform3D(Basis.IDENTITY, tower + Vector3(0.0, 0.18, 0.0)), true, false, 20)
	taps.bevel_box(steel, Vector3(0.62, 0.12, 0.13), Transform3D(Basis.IDENTITY, tower + Vector3(0.0, 0.4, 0.0)), 0.03, false)
	taps.box_at(MegablockKit.flat(Color(0.03, 0.03, 0.03), 0.4), Vector3(0.6, 0.02, 0.22), tower + Vector3(0.0, 0.01, -0.1), false)
	for i in 3:
		var tap := tower + Vector3(-0.2 + i * 0.2, 0.38, -0.08)
		taps.rod(steel, 0.013, tap, tap + Vector3(0.0, -0.09, -0.04), true)
		taps.rod(MegablockKit.flat([Color(0.6, 0.05, 0.04), Color(0.85, 0.8, 0.7), Color(0.05, 0.05, 0.06)][i], 0.3), 0.018, tap + Vector3(0.0, 0.06, 0.0), tap + Vector3(0.0, 0.21, 0.02), true)
	taps.box_at(FurnitureKit.cloth(Color(0.07, 0.09, 0.2)), Vector3(0.62, 0.01, 0.26), Vector3(SERVE.x + 0.24, BAR_TOP + 0.004, SERVE.z), false)
	# Chopsticks in a can, and a stack of bowls.
	taps.cylinder(MegablockKit.flat(Color(0.55, 0.06, 0.05), 0.4), 0.036, 0.11, Transform3D(Basis.IDENTITY, Vector3(-0.35, BAR_TOP + 0.055, BAR_Z)), true, false, 14)
	for i in 9:
		var lean := Vector3(sin(i * 2.4), 0.0, cos(i * 2.4)) * 0.024
		taps.rod(slats, 0.0035, Vector3(-0.35, BAR_TOP + 0.02, BAR_Z) + lean * 0.4, Vector3(-0.35, BAR_TOP + 0.24, BAR_Z) + lean * 1.8)
	for i in 5:
		taps.cylinder(MegablockKit.flat(Color(0.07, 0.09, 0.2) if i % 2 == 0 else Color(0.78, 0.74, 0.66), 0.35), 0.075, 0.018, Transform3D(Basis.IDENTITY, Vector3(-0.75, BAR_TOP + 0.012 + i * 0.022, BAR_Z)), true, false, 20)
	taps.build(self, "Counter", false)
	BoozerKit.lettering(self, "生", tower + Vector3(0.0, 0.4, 0.068), 0.0, 0.1, Color(0.65, 0.05, 0.04))
	for spot: Vector2 in [Vector2(3.05, 0.04), Vector2(3.14, -0.06)]:
		var empty := BoozerKit.glass("")
		empty.position = Vector3(spot.x, BAR_TOP, BAR_Z + spot.y)
		add_child(empty)
	GrimeKit.model(self, "CashRegister_01", Vector3(4.2, 0.96, -DEPTH + 0.35), 0.0, 1.0, false)
	# The stools nobody's on.
	for x: float in [-0.3, 0.75, 1.75, 2.6]:
		_add_stool("metal_stool_01", Vector3(x, 0.0, STOOL_Z + 0.05 * sin(x * 9.0)), x * 77.0)


## Something that glows and goes out in a power cut.
func _light_up(batch: MeshBatch, title: String) -> void:
	var lit := Node3D.new()
	lit.name = title
	add_child(lit)
	batch.build(lit, "Glow", false)
	powered.append(lit)


## The lit shelves behind Goro, menu slips over them and lanterns over the bar.
func _build_back_bar() -> void:
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.steel()
	var x0 := BAR_X.x + 0.5
	var x1 := HALF_WIDTH - 0.3
	var mid := (x0 + x1) / 2.0
	var width := x1 - x0
	var back := -DEPTH + 0.02
	batch.box_at(steel, Vector3(width, 0.94, 0.5), Vector3(mid, 0.47, back + 0.25))
	for i in 9:
		batch.box_at(iron, Vector3(0.015, 0.8, 0.01), Vector3(x0 + width * (i + 0.5) / 9.0, 0.47, back + 0.505), false)
	for i in 7:
		batch.box_at(iron, Vector3(0.05, 1.45, 0.24), Vector3(x0 + width * i / 6.0, 1.67, back + 0.13), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var glow := MeshBatch.new()
	for row in 3:
		var y := 0.96 + row * 0.47
		if row > 0:
			batch.box_at(iron, Vector3(width, 0.025, 0.24), Vector3(mid, y - 0.012, back + 0.14), false)
		# A sheet of light behind the bottles, and a tube along each shelf.
		glow.quad(MegablockKit.window_glow(), Vector2(width, 0.44), Transform3D(Basis.IDENTITY, Vector3(mid, y + 0.23, back + 0.03)), [Color(0.02, 0.13, 0.14), Color(0.1, 0.025, 0.08), Color(0.02, 0.13, 0.14)][row])
		glow.box_at(MegablockKit.glow([BoozerKit.TEAL, BoozerKit.MAGENTA, BoozerKit.TEAL][row], 0.7), Vector3(width - 0.1, 0.014, 0.014), Vector3(mid, y + 0.01, back + 0.255), false)
		for bay in 3:
			if row == 0 and bay == 2:
				continue  # The till.
			BoozerKit.bottles(batch, Vector3(x0 + width * bay / 3.0 + 0.08, y, back + 0.15), width / 3.0 - 0.16, 15, rng)
	batch.box_at(iron, Vector3(width + 0.1, 0.05, 0.28), Vector3(mid, 2.4, back + 0.14), false)
	# What there is, or was: a slip for each, along the top.
	var dishes: Array[String] = ["生ビール", "熱燗", "冷酒", "焼酎", "枝豆", "焼き鳥", "合成肉", "らーめん", "漬物", "水"]
	for i in dishes.size():
		var tone := Color(0.72, 0.66, 0.5) if i % 4 != 2 else Color(0.62, 0.16, 0.1)
		BoozerKit.slip(self, batch, Vector3(x0 + 0.35 + i * (width - 0.7) / (dishes.size() - 1), 2.72, back + 0.02), 0.0, dishes[i], tone)
	batch.build(self, "BackBar", false)
	_light_up(glow, "ShelfLights")
	for i in 6:
		powered.append(BoozerKit.lantern(self, Vector3(BAR_X.x + 0.55 + i * 1.02, HEIGHT - 0.12, BAR_Z + 0.1), 0.46, BoozerKit.LANTERN, ["酒", "零", "生", "酒", "零", "肴"][i]))
	# The bell he rings for a round.
	var bell := MeshBatch.new()
	var at := Vector3(BAR_X.x + 0.2, 2.05, -DEPTH + 0.3)
	bell.rod(iron, 0.012, Vector3(at.x, at.y + 0.16, -DEPTH), at + Vector3(0.0, 0.16, 0.0))
	bell.cylinder(BoozerKit.brass(), 0.05, 0.1, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.08, 0.0)), true, false, 16)
	bell.cylinder(BoozerKit.brass(), 0.08, 0.03, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.02, 0.0)), true, false, 16)
	bell.build(self, "Bell", false)


## Benches either side of a fixed table, end-on to the wall, with a lit
## lattice screen above each back.
func _build_booth(index: int) -> void:
	var z := BOOTHS[index]
	var batch := MeshBatch.new()
	var planks := BoozerKit.wood(Color(0.42, 0.37, 0.38), 0.5)
	var iron := FurnitureKit.black_iron()
	var seat := FurnitureKit.vinyl(BoozerKit.OXBLOOD)
	var length := (HALF_WIDTH - BOOTH_X) * 2.0 - 0.1
	var glow := MeshBatch.new()
	for side: float in [-1.0, 1.0]:
		var at := Vector3(BOOTH_X, 0.0, z + side * 0.92)
		batch.box_at(iron, Vector3(length, SEAT - 0.1, 0.42), at + Vector3(0.0, (SEAT - 0.1) / 2.0, 0.0), false)
		batch.bevel_box(seat, Vector3(length - 0.04, 0.12, 0.48), Transform3D(Basis.IDENTITY, at + Vector3(0.0, SEAT - 0.06, -side * 0.02)), 0.02, false)
		batch.box_at(planks, Vector3(length, 1.15, 0.07), at + Vector3(0.0, 0.575, side * 0.27), false)
		batch.bevel_box(seat, Vector3(length - 0.04, 0.5, 0.08), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.82, side * 0.2)), 0.02, false)
		batch.box_at(iron, Vector3(0.08, 1.95, 0.1), at + Vector3(-length / 2.0, 0.975, side * 0.27), false)
		batch.box_at(iron, Vector3(length, 0.05, 0.1), at + Vector3(0.0, 1.94, side * 0.27), false)
		BoozerKit.lattice(glow, Transform3D(Basis(Vector3.UP, PI if side > 0.0 else 0.0), at + Vector3(0.0, 1.53, side * 0.25)), Vector2(length - 0.06, 0.74), Color(0.42, 0.17, 0.06), iron, 80 + index * 2 + int(side))
		glow.box_at(MegablockKit.glow(BoozerKit.MAGENTA, 0.8), Vector3(0.015, 0.015, 0.4), at + Vector3(-length / 2.0 - 0.005, 0.06, 0.0), false)
		batch.add_solid(Vector3(length, 1.95, 0.2), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.975, side * 0.2)))
		batch.add_solid(Vector3(length, SEAT, 0.46), Transform3D(Basis.IDENTITY, at + Vector3(0.0, SEAT / 2.0, 0.0)))
	batch.bevel_box(BoozerKit.wood(Color(0.62, 0.45, 0.4), 0.3), Vector3(length - 0.15, 0.05, 0.62), Transform3D(Basis.IDENTITY, Vector3(BOOTH_X + 0.05, TABLE_TOP - 0.025, z)), 0.008, false)
	batch.box_at(FurnitureKit.steel(), Vector3(0.012, 0.055, 0.63), Vector3(BOOTH_X + 0.05 - (length - 0.15) / 2.0, TABLE_TOP - 0.025, z), false)
	batch.box_at(iron, Vector3(0.1, TABLE_TOP - 0.05, 0.1), Vector3(BOOTH_X + 0.1, (TABLE_TOP - 0.05) / 2.0, z), false)
	batch.add_solid(Vector3(length - 0.15, TABLE_TOP, 0.6), Transform3D(Basis.IDENTITY, Vector3(BOOTH_X + 0.05, TABLE_TOP / 2.0, z)))
	batch.build(self, "Booth%d" % index)
	_light_up(glow, "BoothScreens%d" % index)
	var empties: Array[Vector3] = [Vector3(5.45, TABLE_TOP, z + 0.12), Vector3(5.55, TABLE_TOP, z - 0.04)]
	for i in index + 1:
		var empty := BoozerKit.glass("")
		empty.position = empties[i]
		add_child(empty)


## Kenta's table with his dice, and a barrel for standing at.
func _build_floor_tables() -> void:
	FurnitureKit.round_table(self, ROUND_TABLE, Color(0.1, 0.1, 0.12), 0.46)
	_add_stool("metal_stool_02", ROUND_TABLE + Vector3(0.72, 0.0, 0.35), 40.0)
	_add_stool("metal_stool_02", ROUND_TABLE + Vector3(-0.68, 0.0, 0.42), 110.0)
	var dice := MeshBatch.new()
	var bone := MegablockKit.flat(Color(0.86, 0.8, 0.66), 0.4)
	var ink := MegablockKit.flat(Color(0.5, 0.03, 0.03), 0.6)
	var top := ROUND_TABLE + Vector3.UP * 0.773
	for spot: Vector3 in [Vector3(0.05, 0.0, 0.12), Vector3(0.12, 0.0, 0.06), Vector3(-0.08, 0.0, 0.2), Vector3(-0.14, 0.0, 0.13)]:
		var at := Transform3D(Basis(Vector3.UP, spot.x * 40.0), top + spot + Vector3.UP * 0.011)
		dice.bevel_box(bone, Vector3.ONE * 0.022, at, 0.003, false)
		for pip: Vector2 in [Vector2(-0.005, -0.005), Vector2(0.005, 0.005)]:
			dice.cylinder(ink, 0.0018, 0.0006, at * Transform3D(Basis.IDENTITY, Vector3(pip.x, 0.0112, pip.y)), true, false, 6)
	dice.cylinder(BoozerKit.wood(Color(0.9, 0.7, 0.5), 0.6), 0.035, 0.09, Transform3D(Basis.IDENTITY, top + Vector3(-0.2, 0.045, -0.12)), true, false, 16)
	dice.build(self, "Dice", false)
	GrimeKit.barrel(self, Vector3(-5.35, 0.0, -1.0), 15.0)
	GrimeKit.crate(self, Vector3(1.0, 0.0, -0.45), 4.0, "plastic")


## The dart machine, the jukebox, the datum line, the telly, posters, the
## portrait and the way to the toilets.
func _build_walls() -> void:
	var left := -HALF_WIDTH
	var iron := FurnitureKit.black_iron()
	_build_dart_machine()
	var batch := MeshBatch.new()
	var glow := MeshBatch.new()
	# The datum, ruled along the wall in brass with a light behind it.
	batch.box_at(BoozerKit.brass(), Vector3(0.012, 0.014, 2.6), Vector3(left + 0.055, 1.0, -8.5), false)
	glow.box_at(MegablockKit.glow(BoozerKit.TEAL, 0.8), Vector3(0.008, 0.012, 2.6), Vector3(left + 0.054, 1.02, -8.5), false)
	batch.bevel_box(BoozerKit.brass(), Vector3(0.015, 0.24, 0.42), Transform3D(Basis.IDENTITY, Vector3(left + 0.055, 1.62, -8.5)), 0.004, false)
	var toilets := ToiletDoor.new()
	toilets.name = "ToiletDoor"
	toilets.position = Vector3(TOILETS_X, 0.0, -DEPTH)
	add_child(toilets)
	powered.append_array(toilets.glow)
	# The barred list, on a sheet of steel.
	batch.bevel_box(iron, Vector3(0.95, 0.95, 0.03), Transform3D(Basis.IDENTITY, Vector3(-2.6, 1.93, -DEPTH + 0.03)), 0.01, false)
	# Posters down the right-hand wall, lit from behind, past the booths.
	var bills: Array[Array] = [["零", Color(0.5, 0.03, 0.03), Color(0.95, 0.85, 0.7)], ["酒", Color(0.05, 0.22, 0.24), Color(0.95, 0.9, 0.8)], ["夜", Color(0.24, 0.03, 0.2), Color(1.0, 0.6, 0.75)]]
	for i in bills.size():
		var at := Vector3(HALF_WIDTH - 0.03, 2.35, [-0.95, -3.32, -5.7][i])
		batch.box_at(iron, Vector3(0.04, 0.96, 0.68), at, false)
		glow.quad(MegablockKit.window_glow(), Vector2(0.6, 0.88), Transform3D(Basis(Vector3.UP, -PI / 2.0), at + Vector3(-0.022, 0.0, 0.0)), bills[i][1])
		powered.append(BoozerKit.lettering(self, bills[i][0], at + Vector3(-0.028, 0.06, 0.0), -90.0, 0.52, bills[i][2], true))
	# House Takahashi, on a shelf over the door side, where the law wants it:
	# a dusty portrait, two cups and a lamp.
	var altar := Vector3(left + 0.16, 2.0, -2.35)
	batch.box_at(iron, Vector3(0.3, 0.03, 0.8), altar, false)
	batch.box_at(BoozerKit.brass(), Vector3(0.03, 0.42, 0.34), altar + Vector3(-0.09, 0.23, 0.0), false)
	batch.box_at(MegablockKit.flat(Color(0.16, 0.13, 0.11), 0.7), Vector3(0.005, 0.36, 0.28), altar + Vector3(-0.073, 0.23, 0.0), false)
	batch.box_at(MegablockKit.flat(Color(0.36, 0.3, 0.24), 0.7), Vector3(0.006, 0.1, 0.09), altar + Vector3(-0.071, 0.29, 0.0), false)
	batch.box_at(MegablockKit.flat(Color(0.32, 0.05, 0.05), 0.7), Vector3(0.006, 0.17, 0.2), altar + Vector3(-0.071, 0.14, 0.0), false)
	for side: float in [-1.0, 1.0]:
		batch.cylinder(MegablockKit.flat(Color(0.8, 0.78, 0.72), 0.3), 0.022, 0.035, Transform3D(Basis.IDENTITY, altar + Vector3(0.06, 0.033, side * 0.1)), true, false, 12)
		glow.box_at(MegablockKit.glow(BoozerKit.LANTERN, 2.0), Vector3(0.03, 0.09, 0.03), altar + Vector3(0.03, 0.06, side * 0.3), false)
	batch.build(self, "WallFittings", false)
	_light_up(glow, "WallGlow")
	BoozerKit.lettering(self, "基準線", Vector3(left + 0.064, 1.67, -8.5), 90.0, 0.1, Color(0.14, 0.08, 0.03))
	BoozerKit.text(self, "DATUM  0.00 M", Vector3(left + 0.064, 1.55, -8.5), 90.0, 34, Color(0.14, 0.08, 0.03), false, 0.0016)
	BoozerKit.lettering(self, "出入禁止", Vector3(-2.6, 2.27, -DEPTH + 0.05), 0.0, 0.18, Color(1.0, 0.2, 0.12)).shaded = true
	BoozerKit.text(self, "HARUO (DEAD)\nBOTH KURODAS\nWHOEVER BIT TAMAKI\nTHE MIDDLE KURODA\nKENTA  KENTA  KENTA", Vector3(-2.6, 1.8, -DEPTH + 0.05), 0.0, 40, Color(0.95, 0.94, 0.88), false, 0.0018)
	_notice("Read the brass plate", "A survey plate, polished by eighty years of elbows: DATUM 0.00 M. ALL LEVELS TAKEN FROM THIS LINE. Under it somebody has scratched: AND IT'S STILL DOWNHILL FROM HERE.", Vector3(left + 0.5, 0.0, -8.5), Vector3(1.0, 2.0, 1.6))
	_notice("Read the barred list", "BARRED: Haruo (dead). Both Kurodas. Whoever bit Tamaki. The middle Kuroda. Kenta, crossed out and written back in three times.", Vector3(-2.6, 0.0, -DEPTH + 0.5), Vector3(1.0, 2.0, 0.9))
	_notice("Look at the portrait", "Crown Prince Ichiro of House Takahashi, issued to every licensed premises. The dust on the glass is thicker than the glass. Somebody still fills the two little cups.", Vector3(left + 0.5, 0.0, -2.35), Vector3(1.0, 2.0, 0.8))
	jukebox = Jukebox.new()
	jukebox.name = "Jukebox"
	jukebox.position = Vector3(left + 0.06, 0.0, -3.9)
	jukebox.rotation.y = PI / 2.0
	add_child(jukebox)
	powered.append(jukebox.glow)
	var telly := FurnitureKit.wall_screen(self, Vector3(HALF_WIDTH, 2.35, -7.7), -90.0, Vector2(1.1, 0.62), Color(0.35, 0.75, 0.9), "HAULER LEAGUE\nDEPOT 7   0\nDEPOT 4   0\nABANDONED: SMOG", 0.0016)
	powered.append(telly)


## A coin-op dart board: a black cabinet, a lit ring and a score display. The
## board itself is centred on DART_BOARD.
func _build_dart_machine() -> void:
	var batch := MeshBatch.new()
	var glow := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	var back := -HALF_WIDTH
	var y := DART_BOARD.y
	var flat_on := Basis(Vector3.BACK, -PI / 2.0)
	batch.bevel_box(iron, Vector3(0.05, 2.3, 0.86), Transform3D(Basis.IDENTITY, Vector3(back + 0.03, 1.35, DARTS_Z)), 0.02, false)
	batch.cylinder(MegablockKit.flat(Color(0.015, 0.015, 0.02), 0.5), 0.23, 0.02, Transform3D(flat_on, Vector3(back + 0.06, y, DARTS_Z)), true, false, 40)
	var plain: Array[Material] = [MegablockKit.flat(Color(0.07, 0.07, 0.09), 0.5), MegablockKit.flat(Color(0.3, 0.3, 0.34), 0.5)]
	var lit: Array[Material] = [MegablockKit.glow(BoozerKit.MAGENTA, 1.1), MegablockKit.glow(BoozerKit.TEAL, 0.9)]
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		for ring: Array in [[0.0, 0.102, plain, batch], [0.102, 0.117, lit, glow], [0.117, 0.168, plain, batch], [0.168, 0.183, lit, glow]]:
			var points: Array[Vector3] = []
			for corner: Vector2 in [Vector2(ring[0], a), Vector2(ring[1], a), Vector2(ring[1], b), Vector2(ring[0], b)]:
				points.append(DART_BOARD + Vector3(0.006, sin(corner.y) * corner.x, -cos(corner.y) * corner.x))
			var paint: Material = (ring[2] as Array[Material])[i % 2]
			var into: MeshBatch = ring[3]
			into.triangle(paint, points[0], points[1], points[2], Transform3D.IDENTITY)
			into.triangle(paint, points[0], points[2], points[3], Transform3D.IDENTITY)
		# The ring round the outside.
		var tube := 0.29
		glow.rod(MegablockKit.glow(BoozerKit.MAGENTA, 0.9), 0.01, DART_BOARD + Vector3(0.0, sin(a) * tube, cos(a) * tube), DART_BOARD + Vector3(0.0, sin(b) * tube, cos(b) * tube))
	glow.cylinder(MegablockKit.glow(BoozerKit.RED, 1.6), 0.014, 0.006, Transform3D(flat_on, DART_BOARD + Vector3(0.008, 0.0, 0.0)), true, false, 12)
	glow.quad(MegablockKit.window_glow(), Vector2(0.66, 0.24), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(back + 0.058, 2.26, DARTS_Z)), Color(0.02, 0.1, 0.11))
	batch.box_at(MegablockKit.flat(Color(0.8, 0.65, 0.1), 0.8), Vector3(0.05, 0.004, 0.9), Vector3(-3.7, 0.004, DARTS_Z), false)
	batch.build(self, "DartMachine", false)
	_light_up(glow, "DartLights")
	powered.append(BoozerKit.text(self, "406 : 390", Vector3(back + 0.064, 2.26, DARTS_Z), 90.0, 70, BoozerKit.TEAL.lightened(0.3), true))
	powered.append(BoozerKit.neon(self, "ダーツ", Vector3(back + 0.064, 0.95, DARTS_Z), 90.0, 0.2, BoozerKit.MAGENTA))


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
	# Pale lanterns over the tables.
	for at: Vector3 in [ROUND_TABLE, Vector3(BOOTH_X, 0.0, BOOTHS[0]), Vector3(BOOTH_X, 0.0, BOOTHS[1])]:
		_hang_lantern(Vector3(at.x, HEIGHT, at.z))
	# The red of the lanterns along the bar, the shelves' cold light, the dart
	# machine, and the glow that hangs in the middle of the room.
	var lights: Array[Array] = [
		[Vector3(-0.2, 2.35, -6.9), BoozerKit.LANTERN.lerp(BoozerKit.PAPER, 0.45), 1.7, 5.0],
		[Vector3(3.1, 2.35, -6.9), BoozerKit.LANTERN.lerp(BoozerKit.PAPER, 0.45), 1.7, 5.0],
		[Vector3(2.3, 1.9, -9.0), Color(0.35, 0.85, 0.85), 1.2, 4.0],
		[Vector3(-4.6, 2.2, DARTS_Z + 0.4), Color(1.0, 0.36, 0.62), 1.8, 5.0],
		[Vector3(1.6, 2.5, -4.4), Color(1.0, 0.58, 0.42), 1.5, 8.0],
	]
	for spec in lights:
		var light := OmniLight3D.new()
		light.position = spec[0]
		light.light_color = spec[1]
		light.light_energy = spec[2]
		light.omni_range = spec[3]
		add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
		powered.append(light)
	powered.append(BoozerKit.neon(self, "基準線", Vector3(-3.3, 2.72, -DEPTH + 0.03), 0.0, 0.42, BoozerKit.RED))
	powered.append(BoozerKit.neon(self, "酒", Vector3(-HALF_WIDTH + 0.03, 2.4, -5.0), 90.0, 0.7, BoozerKit.TEAL))
	# What light there is when the power's off: the concourse through the screens.
	var fill := OmniLight3D.new()
	fill.name = "Fill"
	fill.light_color = Color(0.35, 0.72, 0.8)
	fill.light_energy = 1.5
	fill.omni_range = 8.0
	fill.position = Vector3(-1.0, 1.9, -1.2)
	add_child(fill)


## A pale paper lantern on a flex from the ceiling point `at`, with its light.
func _hang_lantern(at: Vector3) -> void:
	var top := at + Vector3.DOWN * 0.45
	var flex := MeshBatch.new()
	flex.rod(FurnitureKit.black_iron(), 0.006, at, top)
	flex.build(self, "Flex", false)
	powered.append(BoozerKit.lantern(self, top, TABLE_LANTERN, BoozerKit.PAPER, "零"))
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.66, 0.4)
	light.light_energy = 1.4
	light.omni_range = 4.4
	light.position = top + Vector3.DOWN * (TABLE_LANTERN + 0.08)
	add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
	powered.append(light)

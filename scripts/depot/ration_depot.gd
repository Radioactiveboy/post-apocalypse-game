class_name RationDepot
extends Node3D
## Ration Depot 7 (第七配給所): the east side's ration depot, shut until further
## notice and lived in ever since. The hatches are smashed, the racking's hung
## with patched blankets and slept in, and there's a pot on a fire where the
## queue used to be. Four people are up: Fumi, who keeps the pot, Toku, who's
## next, Dorrin, who used to fill the racks, and Mame, who draws on things.
##
## What you can do here: talk to them, put food in the pot and have a bowl of
## what's in it (each once a day), and find what got left behind the counter.
## It's the setting for a later questline, so nobody knows why it shut, and
## the goods shutter at the back is only chained up: that's all open.
##
## Built like the other single units: the node on the front line, centred, the
## concourse toward -Z, the unit running back to +Z. The right-hand wall is
## the stair hall's (EastStair). Its pictures are DepotKit's.
##
## The shutter keeps the hive's hours (ShopHours). They're in there all night,
## behind it.
##
## DialogueState flags: "depot_seen" (you've been in), "depot_giver" (you've
## put something in the pot, ever), "depot_thanked" (and Fumi's said so),
## "depot_fed" and "depot_ate" (done that today: gone when curfew lifts).

const GROUP := "ration_depot"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 1
const SLOT := 2
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
## Higher than the shops: it was a store.
const INSIDE_HEIGHT := 6.4
const LEFT := -WIDTH / 2.0 + SIDE_WALL
const RIGHT := WIDTH / 2.0
const OPENING := Vector2(-3.2, 1.6)
const OPENING_HEIGHT := 3.1
## The little hatch on the concourse, x then y.
const STREET_HATCH := Rect2(2.2, 1.05, 1.4, 1.1)
const SIGN_Y := 4.42
## The line of hatches across the back of the hall.
const COUNTER_Z := 5.6
const COUNTER_LEFT := -1.3
const COUNTER_HEIGHT := 1.05
const HATCH_TOP := 2.25
const HEADER := 0.72
const FIRE := Vector3(1.9, 0.0, 2.7)
const SEAT := 0.44
const TOKU := Vector3(0.75, 0.0, 4.6)
const DORRIN := Vector3(0.6, 0.0, 2.15)
## Shelf heights in the racking.
const TIERS: Array[float] = [0.24, 1.75, 3.3, 4.8]
const RACK_HEIGHT := 6.0
const RACK_DEPTH := 0.92

## What can go in the pot, the plainest first.
const FOODS: Array[String] = ["ration_bar", "canned_food", "rice_ball", "noodle_bowl", "steamed_bun", "grilled_skewer"]
const BOWL_FOOD := 30.0
const BOWL_WATER := 12.0
const GIVING_KARMA := 1
const GIVING_STANDING := 2
const FORGOTTEN := {"canned_food": 2, "ration_bar": 2}
## People are only there (and only cost anything) this close to the player.
const AWAKE := 24.0
const REMARK_GAP := Vector2(10.0, 22.0)

const TEAL := Color(0.1, 0.22, 0.21)
const EMBER := Color(1.0, 0.5, 0.18)
const WARM := Color(1.0, 0.68, 0.38)

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var fumi: BoozerPatron
var toku: BoozerPatron
var dorrin: BoozerPatron
var mame: BoozerPatron
var pot: DenSpot
var forgotten: Stash

var _player: Node3D
var _was_inside := false
var _remark_in := 5.0
var _concrete: Material
var _iron: Material
var _planks: Material
var _upright: Material
var _beam: Material
var _indigo: Material
var _rust: Material
var _burlap: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if the wall at `px` along a side is this unit's, give or take `margin`.
static func covers(side: int, px: float, margin := 0.0) -> bool:
	return side == SIDE and absf(px - center_x()) < WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> RationDepot:
	return tree.get_first_node_in_group(GROUP) as RationDepot if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	_rng.seed = 418
	_concrete = MegablockKit.old_concrete()
	_iron = FurnitureKit.black_iron()
	_planks = BoozerKit.wood(Color(0.62, 0.56, 0.48), 0.9)
	_upright = FurnitureKit.paint(Color(0.1, 0.2, 0.32))
	_beam = FurnitureKit.paint(Color(0.6, 0.24, 0.06))
	_indigo = DepotKit.cloth("boro_indigo.jpg")
	_rust = DepotKit.cloth("boro_rust.jpg")
	_burlap = DepotKit.cloth("sack.jpg", Color(0.62, 0.58, 0.52))
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [
		["Front", _build_front], ["Sign", _build_sign], ["Awning", _build_awning], ["Queue", _build_queue],
		["Shell", _build_shell], ["Ceiling", _build_ceiling], ["Counter", _build_counter], ["SideRack", _build_side_rack],
		["BackRack", _build_back_rack], ["Hearth", _build_hearth], ["Living", _build_living], ["Shrine", _build_shrine],
	]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	# Out on the concourse, at the height the camera follows at.
	for part: String in ["AwningCollision", "QueueCollision"]:
		if has_node(part):
			get_node(part).add_to_group(MeshBatch.CAMERA_IGNORES)
	_put_pictures()
	_put_props()
	_build_lights()
	_add_spots()
	_add_people()
	_build_hours()
	_find_clock.call_deferred()


func _find_clock() -> void:
	var clock := HiveClock.find(get_tree())
	if clock:
		clock.curfew_changed.connect(_on_curfew)


## True if `point` (world space) is inside.
func has_point(point: Vector3) -> bool:
	var local := to_local(point)
	return local.x > LEFT and local.x < RIGHT and local.z > FRONT_WALL and local.z < DEPTH and local.y > -1.0 and local.y < INSIDE_HEIGHT


# --- What goes on ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	_show_people(global_position.distance_to(_player.global_position) < AWAKE)
	var inside := has_point(_player.global_position)
	if inside and not _was_inside:
		_come_in()
	_was_inside = inside
	if not inside:
		return
	_remark_in -= delta
	if _remark_in <= 0.0:
		_remark_in = _rng.randf_range(REMARK_GAP.x, REMARK_GAP.y)
		if not _player.get("input_locked"):
			(_people().pick_random() as BoozerPatron).remark()


func _come_in() -> void:
	var journal: Journal = _player.get("journal")
	journal.add("ration_depot", "Notes", "Ration Depot 7", "The ration depot on the east side has been shut long enough for people to move in. They sleep in the racking and keep a pot going where the queue used to be. Fumi runs the pot. An old man called Toku is still waiting for his number.\n\nAnybody can have a bowl. If you've got food, you put some in.", "East side of the concourse, beside the stairs")
	if not DialogueState.has_flag("depot_seen"):
		DialogueState.set_flag("depot_seen")
		fumi.say(DepotLines.CALLS["welcome"].pick_random())


func _on_curfew(on: bool) -> void:
	if on:
		return
	DialogueState.clear_flag("depot_fed")
	DialogueState.clear_flag("depot_ate")


## ShopHours shuts up without looking when a game's loaded, which would lock
## you in: let you out first.
func _on_hours_changed(open: bool) -> void:
	if open or find_player() == null or not hours.keep_clear.has_point(to_local(_player.global_position)):
		return
	hours._set_open.call_deferred(true, false)
	hours.set_process.call_deferred(true)


func find_player() -> Node3D:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	return _player


# --- The pot -----------------------------------------------------------------------------

func _pot_menu(player: Node) -> void:
	var inventory: Inventory = player.get("inventory")
	var food := _food_in(inventory)
	var fed := DialogueState.has_flag("depot_fed")
	var ate := DialogueState.has_flag("depot_ate")
	var giving := "Put something in  (no food on you)"
	if fed:
		giving = "Put something in  (done today)"
	elif food != "":
		giving = "Put in: %s" % Items.display_name(food)
	ChoiceMenu.open_for(player, {
		"kicker": "Everybody's", "title": "Cooking pot", "status": "HOT", "status_color": EMBER,
		"options": [
			["give", giving, food != "" and not fed],
			["eat", "Have a bowl" if not ate else "Have a bowl  (had one today)", not ate],
			["look", "Look in the pot", true],
			["leave", "Leave it", true],
		],
		"on_choose": func(id: String) -> Variant:
			match id:
				"give":
					_give(player, food)
				"eat":
					_eat(player)
				"look":
					return "Barley, beans, half a sweet potato and something that was a ration bar this morning. It's been going so long that nobody can say when it started. They only ever add to it."
			return null,
	})


func _food_in(inventory: Inventory) -> String:
	for id in FOODS:
		if inventory.count(id) > 0:
			return id
	return ""


func _give(player: Node, food: String) -> void:
	if not (player.get("inventory") as Inventory).remove(food, 1):
		return
	DialogueState.set_flag("depot_fed")
	DialogueState.set_flag("depot_giver")
	(player.get("karma") as Karma).record("Put food in the pot at Ration Depot 7", GIVING_KARMA)
	(player.get("relations") as Relations).change("heights_dwellers", GIVING_STANDING)
	player.emit_signal("message", "%s goes in the pot" % Items.display_name(food))
	fumi.say(DepotLines.CALLS["fed"].pick_random())


func _eat(player: Node) -> void:
	DialogueState.set_flag("depot_ate")
	var stats: SurvivalStats = player.get("stats")
	stats.eat(BOWL_FOOD)
	stats.drink(BOWL_WATER)
	player.emit_signal("message", "Hot barley and beans. You'd forgotten soup could be hot.")
	fumi.say(DepotLines.CALLS["bowl"].pick_random())


# --- People --------------------------------------------------------------------------------

func _add_people() -> void:
	fumi = _patron("Fumi", "Keeps the pot", {"pitch": 186.0, "vowels": "aoe", "rasp": 0.35, "rate": 1.0}, {
		"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"],
		"top": Color(0.62, 0.34, 0.24), "legs": Color(0.32, 0.34, 0.42), "hair": Color(1.1, 1.05, 1.0),
		"height": 0.92, "build": 1.0, "body": {"heavy": 0.45, "slight": 0.45}, "gear": [["apron", Color(0.24, 0.3, 0.42)], ["headband", Color(0.62, 0.56, 0.44)]],
		"face": NpcCast.face_for({"seed": 4181, "race": "asian", "age": 0.62}),
	})
	fumi.examine = "Fifty-odd, sleeves rolled, a ladle through her apron string like a sidearm. The apron's made of three other aprons. She's counting the people in the room without moving her lips."
	fumi.lines = ["Who's had two? Somebody's had two.", "Not yet. It's not ready. It's hot, that's different.", "Mame, feet off the counter.", "Salt. My kingdom, and all its salt.", "Sit down, you're making the fire nervous."]
	fumi.home_look = FIRE + Vector3(-0.5, 0.0, -1.2)
	_place(fumi, FIRE + Vector3(0.55, 0.0, 1.05))

	toku = _patron("Toku", "Next in the queue", {"pitch": 112.0, "vowels": "oue", "rasp": 0.6, "rate": 0.8}, {
		"outfit": ["male_casualsuit03", "shoes03", "jujube_newsboy_cap"],
		"top": Color(0.42, 0.4, 0.36), "hat": Color(0.32, 0.3, 0.27), "hair": Color(1.6, 1.6, 1.6),
		"height": 0.93, "build": 0.86, "gear": [["scarf", Color(0.3, 0.2, 0.18)]],
		"face": NpcCast.face_for({"seed": 418, "race": "asian", "age": 0.97}),
	})
	toku.examine = "Eighty if he's a day. His coat's brushed and buttoned to the neck, for the hatch. He's holding a paper ticket by its edges, so as not to wear the number off: 0418."
	toku.lines = ["Oh-four-one-eight. That's me.", "Any minute now.", "I thought I heard a shutter.", "Straight line, please. Somebody has to.", "Peaches. She got peaches."]
	toku.seat = SEAT
	toku.anchored = true
	toku.home_look = TOKU + Vector3(0.5, 0.0, 3.0)
	_place(toku, TOKU)

	dorrin = _patron("Dorrin", "Out of work", {"pitch": 92.0, "vowels": "oau", "rasp": 0.4, "rate": 0.9}, {
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"],
		"top": Color(0.62, 0.5, 0.26), "hair": Color(0.5, 0.4, 0.32),
		"height": 1.05, "build": 1.16,
		"face": NpcCast.face_for({"seed": 3307, "race": "african", "age": 0.46}),
	})
	dorrin.examine = "Built for lifting, with nothing to lift. There's a DEPOT 7 patch on his overalls, unpicked down one side, as if he'd started taking it off and thought better of it."
	dorrin.lines = ["That's the last of the desk.", "Nine years. Never dropped a crate.", "Hear that? Lift's stuck again.", "I could fix that shutter. Nobody's asked."]
	dorrin.seat = SEAT
	dorrin.anchored = true
	dorrin.home_look = FIRE
	_place(dorrin, DORRIN)

	mame = _patron("Mame", "Draws on things", {"pitch": 292.0, "vowels": "eia", "rasp": 0.0, "rate": 1.25, "wobble": 0.6}, {
		"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"],
		"top": Color(1.0, 0.8, 0.3), "legs": Color(0.36, 0.42, 0.56), "hair": Color(0.3, 0.28, 0.28),
		"height": 0.62, "build": 0.7,
		# (Her build over her height would make her a bruiser.)
		"body": {"slight": 1.0},
		"face": NpcCast.face_for({"seed": 1207, "race": "asian", "age": 0.0}),
	})
	mame.examine = "Seven, or a small eight. The jumper's an adult's, cut down, and it's got chalk all the way up both arms. She's looking at your feet to see which number they're on."
	mame.lines = ["One, two-three, four, five-six, SEVEN.", "You can't be out, you're not even playing.", "Toku. Toku. Toku. Is it your turn?", "I need more yellow.", "That's not a rat, that's Gravy."]
	mame.home_look = Vector3(-1.55, 0.0, 0.8)
	_place(mame, Vector3(-1.25, 0.0, 3.95))
	# Her own talk zone sits lower.
	(mame.get_node("TalkZone") as NpcTalkZone).marker_height = 0.85
	mame.model.get_skeleton().add_child(ChildProportions.new())
	for person in _people():
		person.settle()


func _patron(called: String, role: String, voice: Dictionary, look: Dictionary) -> BoozerPatron:
	var person := BoozerPatron.new()
	person.name = called
	person.npc_id = "depot_" + called.to_lower()
	person.display_name = called
	person.role = role
	person.dialogue_id = person.npc_id
	person.voice = voice
	person.look = look
	return person


## People turn to face world directions, so they can't have the room's own turn
## under them.
func _place(person: Npc, at: Vector3) -> void:
	person.position = at
	person.rotation.y = -global_rotation.y
	add_child(person)


func _people() -> Array[BoozerPatron]:
	return [fumi, toku, dorrin, mame]


func _show_people(on: bool) -> void:
	for person in _people():
		if person.visible != on:
			person.visible = on
			person.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


# --- Things to use ----------------------------------------------------------------------------

func _add_spots() -> void:
	pot = DenSpot.new()
	pot.name = "PotSpot"
	pot.verb = "Use"
	pot.label = "Cooking pot"
	pot.size = Vector3(1.5, 1.4, 1.5)
	pot.position = FIRE + Vector3(-0.1, 0.0, -0.35)
	pot.marker = Vector3(0.1, 1.05, 0.35)
	pot.tint = EMBER
	pot.use = _pot_menu
	add_child(pot)

	forgotten = Stash.new()
	forgotten.name = "ForgottenRations"
	forgotten.label = "split ration case"
	forgotten.description = "It's slid down behind the bottom rack and split. 配給品, says the lid: rations. Everything else in here was carried out by somebody, and signed for. Not this."
	forgotten.contents = FORGOTTEN.duplicate()
	forgotten.position = Vector3(3.45, 0.0, 6.75)
	add_child(forgotten)

	NpcInterior.add(self, AABB(Vector3(LEFT, -0.5, FRONT_WALL), Vector3(RIGHT - LEFT, 3.0, COUNTER_Z - FRONT_WALL)), Vector3(-0.9, 0.0, -1.5), Vector3(-0.9, 0.0, FRONT_WALL + 0.9))
	Townsfolk.add_spot(self, "depot_pot", FIRE + Vector3(-0.35, 0.0, -1.15), FIRE + Vector3(0.0, 0.9, 0.0))


func _build_hours() -> void:
	var shutter := RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = OPENING.y - OPENING.x + 0.1
	shutter.height = OPENING_HEIGHT + 0.05
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Pulled down for curfew. There's firelight under it, and somebody small being told it's bedtime."
	shutter.position = Vector3((OPENING.x + OPENING.y) / 2.0, 0.0, -0.1)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = "depot"
	hours.hurry_message = "\"Curfew, love. In your own bed, if you've got one. Dorrin wants to get the shutter down.\""
	hours.shutters = [shutter]
	hours.keep_clear = AABB(Vector3(-WIDTH / 2.0, -1.0, -0.9), Vector3(WIDTH, 5.0, DEPTH + 0.9))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


# --- The front ----------------------------------------------------------------------------------

func _build_front(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var hatch := STREET_HATCH
	for piece: Array in [
		[-half, OPENING.x, 0.0, frontage_height], [OPENING.x, OPENING.y, OPENING_HEIGHT, frontage_height],
		[OPENING.y, hatch.position.x, 0.0, frontage_height], [hatch.end.x, half, 0.0, frontage_height],
		[hatch.position.x, hatch.end.x, 0.0, hatch.position.y], [hatch.position.x, hatch.end.x, hatch.end.y, frontage_height],
	]:
		_wall(batch, piece[0], piece[1], piece[2], piece[3])
	# Depot colours to shoulder height, what's left of them.
	var teal := FurnitureKit.paint(TEAL)
	var stripe := FurnitureKit.paint(Color(0.62, 0.3, 0.08))
	for span: Vector2 in [Vector2(-half + 0.02, OPENING.x - 0.12), Vector2(OPENING.y + 0.12, half - 0.02)]:
		var mid := (span.x + span.y) / 2.0
		batch.box(teal, Vector3(span.y - span.x, 0.98, 0.03), _at(mid, 0.49, -0.015), false)
		batch.box(stripe, Vector3(span.y - span.x, 0.07, 0.035), _at(mid, 1.0, -0.016), false)
	# Angle iron round the way in, one side of it bent by a hand truck.
	for x: float in [OPENING.x - 0.05, OPENING.y + 0.05]:
		batch.box(_iron, Vector3(0.12, OPENING_HEIGHT, 0.07), _at(x, OPENING_HEIGHT / 2.0, -0.03), false)
	# The street hatch: a frame, a steel shelf worn bright, and bars somebody
	# strong has had words with.
	var steel := FurnitureKit.bright_metal()
	var cx := hatch.get_center().x
	batch.box(steel, Vector3(hatch.size.x + 0.3, 0.05, 0.62), _at(cx, hatch.position.y, 0.05))
	for x: float in [cx - 0.55, cx + 0.55]:
		batch.rod(_iron, 0.02, Vector3(x, hatch.position.y - 0.02, -0.22), Vector3(x, hatch.position.y - 0.3, 0.0))
	for y: float in [hatch.position.y + 0.02, hatch.end.y]:
		batch.box(_iron, Vector3(hatch.size.x + 0.16, 0.08, 0.1), _at(cx, y, -0.02), false)
	for x: float in [hatch.position.x, hatch.end.x]:
		batch.box(_iron, Vector3(0.08, hatch.size.y + 0.08, 0.1), _at(x, hatch.get_center().y, -0.02), false)
	for k in 8:
		var x := hatch.position.x + 0.16 + k * 0.155
		var out: float = [0.0, 0.0, -0.13, -0.2, 0.18, 0.05, 0.0, 0.0][k]
		if k == 3:
			# Snapped off short.
			batch.rod(_iron, 0.013, Vector3(x, hatch.end.y, 0.02), Vector3(x + 0.05, hatch.end.y - 0.35, -0.05), true)
			continue
		var middle := Vector3(x + out, hatch.get_center().y, 0.02 - absf(out) * 0.5)
		batch.rod(_iron, 0.013, Vector3(x, hatch.position.y, 0.02), middle, true)
		batch.rod(_iron, 0.013, middle, Vector3(x, hatch.end.y, 0.02), true)
	DepotKit.hang(batch, _indigo, Vector3(hatch.position.x - 0.1, hatch.end.y + 0.02, FRONT_WALL + 0.06), Vector3(hatch.position.x + 0.62, hatch.end.y, FRONT_WALL + 0.06), 1.15, 1.2, 0.3)
	# Ration sacks, opened out and split down the middle, for a door curtain.
	batch.rod(_iron, 0.018, Vector3(OPENING.x, OPENING_HEIGHT - 0.08, 0.3), Vector3(OPENING.y, OPENING_HEIGHT - 0.08, 0.3))
	DepotKit.hang(batch, _burlap, Vector3(OPENING.y, OPENING_HEIGHT - 0.1, 0.3), Vector3(OPENING.y - 0.95, OPENING_HEIGHT - 0.1, 0.3), 2.5, 0.95, 0.0, 0.07)
	DepotKit.hang(batch, _burlap, Vector3(OPENING.x + 2.85, OPENING_HEIGHT - 0.1, 0.3), Vector3(OPENING.x, OPENING_HEIGHT - 0.1, 0.3), 0.62, 0.95, 0.0, 0.04)


## The enamel sign, in the four sheets it came in. The last one's hanging by
## a corner.
func _build_sign(batch: MeshBatch) -> void:
	var paint := DepotKit.paint("sign.jpg", 0.4)
	var size := Vector2(7.5, 7.5 * 352.0 / 2048.0)
	for y: float in [-0.42, 0.42]:
		batch.box(_iron, Vector3(size.x + 0.2, 0.07, 0.12), _at(0.0, SIGN_Y + y, -0.06), false)
	# Where along the picture each sheet starts and stops, and how it hangs.
	for piece: Array in [[0.0, 339.0, 0.012, 0.0], [339.0, 863.0, 0.0, 0.0], [863.0, 1387.0, -0.006, 0.015], [1387.0, 1649.0, 0.008, 0.0], [1649.0, 2048.0, -0.2, 0.03]]:
		var from: float = piece[0] / 2048.0
		var to: float = piece[1] / 2048.0
		var wide := (to - from) * size.x - 0.015
		# Read from the concourse, so the left of the picture is toward +X.
		var corner := Vector3(size.x / 2.0 - from * size.x, SIGN_Y + size.y / 2.0, -0.17 - float(piece[3]))
		var hung := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, piece[2]), corner)
		batch.box(_iron, Vector3(wide, size.y, 0.03), hung * Transform3D(Basis.IDENTITY, Vector3(wide / 2.0, -size.y / 2.0, -0.02)), false)
		batch.quad_from_sheet(paint, Vector2(wide, size.y), hung * Transform3D(Basis.IDENTITY, Vector3(wide / 2.0, -size.y / 2.0, 0.0)), Rect2(from, 0.0, to - from, 1.0))
		for bolt: Vector2 in [Vector2(0.07, -0.07), Vector2(wide - 0.07, -0.07), Vector2(0.07, 0.07 - size.y), Vector2(wide - 0.07, 0.07 - size.y)]:
			batch.box(_iron, Vector3(0.035, 0.035, 0.015), hung * Transform3D(Basis.IDENTITY, Vector3(bolt.x, bolt.y, 0.0)), false)
	# The lit box that sticks out over the queue, on two arms.
	var x := 3.62
	for y: float in [6.05, 7.6]:
		batch.rod(_iron, 0.03, Vector3(x, y, 0.0), Vector3(x, y, -0.95))
	batch.box(_iron, Vector3(0.24, 1.9, 0.68), _at(x, 6.82, -0.62), false)
	# Washing, over the lot of it.
	for px: float in [-3.7, 2.9]:
		batch.rod(_iron, 0.025, Vector3(px, 6.75, 0.0), Vector3(px, 6.75, -0.75), true)
	WashingLine.hang(batch, Vector3(-3.7, 6.74, -0.7), Vector3(2.9, 6.74, -0.7), _rng, 0.16, 0.85)
	# What used to be on the wall: where the pipework went.
	for px: float in [-3.45, -3.2]:
		batch.rod(MegablockKit.rusted_metal(), 0.05, Vector3(px, 5.3, -0.07), Vector3(px, frontage_height, -0.07))


## A tarpaulin lashed over the way in, with whatever it's been mended with.
func _build_awning(batch: MeshBatch) -> void:
	var tarp := DepotKit.cloth("boro_indigo.jpg", Color(0.75, 0.85, 0.8))
	var high := 3.62
	var low := 2.72
	var out := -1.75
	var corners: Array[Vector3] = [Vector3(1.75, high, -0.12), Vector3(-3.5, high, -0.12), Vector3(-3.6, low, out), Vector3(1.85, low + 0.1, out)]
	DepotKit.sheet(batch, tarp, corners, 0.13, 2.1)
	var bamboo := MegablockKit.flat(Color(0.42, 0.33, 0.16), 0.6)
	batch.rod(bamboo, 0.03, corners[3] + Vector3(0.15, 0.0, 0.0), corners[2] - Vector3(0.15, 0.0, 0.0), true)
	for foot: Vector3 in [Vector3(-3.72, 0.0, out - 0.05), Vector3(1.95, 0.0, out - 0.05)]:
		var top := corners[2] if foot.x < 0.0 else corners[3]
		batch.rod(bamboo, 0.035, foot, top + Vector3(0.0, 0.12, 0.0), true)
		batch.add_solid(Vector3(0.1, 2.6, 0.1), _at(foot.x, 1.3, foot.z))
		for y: float in [0.5, 1.25, 2.0]:
			batch.cylinder(bamboo, 0.041, 0.025, _at(lerpf(foot.x, top.x, y / low), y, foot.z), false)
		# Stood in a paint tin of cement.
		batch.cylinder(MegablockKit.rusted_metal(), 0.15, 0.24, _at(foot.x, 0.12, foot.z), true)
	# A rag fringe along the edge, against the drips.
	DepotKit.hang(batch, _rust, corners[3] + Vector3(-0.2, 0.0, -0.01), corners[3].lerp(corners[2], 0.34), 0.34, 1.5, 0.1, 0.03)
	DepotKit.hang(batch, _burlap, corners[3].lerp(corners[2], 0.37), corners[3].lerp(corners[2], 0.62), 0.42, 1.5, 0.4, 0.03)
	DepotKit.hang(batch, _rust, corners[3].lerp(corners[2], 0.64), corners[2] + Vector3(0.1, 0.0, 0.0), 0.3, 1.5, 0.7, 0.03)


## Posts and rope, still telling people where to stand.
func _build_queue(batch: MeshBatch) -> void:
	var chrome := FurnitureKit.steel()
	var rope := MegablockKit.flat(Color(0.32, 0.05, 0.04), 0.9)
	var tops: Array[Vector3] = []
	for post: Array in [[Vector3(2.35, 0.0, -1.35), 0.04], [Vector3(3.75, 0.0, -1.4), -0.12]]:
		var foot: Vector3 = post[0]
		var lean := Basis(Vector3.BACK, post[1])
		batch.cylinder(_iron, 0.17, 0.05, _at(foot.x, 0.025, foot.z), true, false, 16)
		batch.cylinder(chrome, 0.028, 0.95, Transform3D(lean, foot + lean * Vector3(0.0, 0.48, 0.0)), true)
		batch.cylinder(chrome, 0.05, 0.05, Transform3D(lean, foot + lean * Vector3(0.0, 0.97, 0.0)), true)
		batch.add_solid(Vector3(0.2, 1.0, 0.2), _at(foot.x, 0.5, foot.z))
		tops.append(foot + lean * Vector3(0.0, 0.9, 0.0))
	for k in 10:
		batch.rod(rope, 0.018, _sagged(tops[0], tops[1], 0.3, k / 10.0), _sagged(tops[0], tops[1], 0.3, (k + 1) / 10.0))
	# This one lost.
	batch.cylinder(_iron, 0.17, 0.05, Transform3D(Basis(Vector3.BACK, 1.45), Vector3(2.95, 0.17, -0.62)), true, false, 16)
	batch.rod(chrome, 0.028, Vector3(2.95, 0.17, -0.62), Vector3(3.85, 0.04, -0.5), true)


# --- The hall ------------------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), _at(LEFT - SIDE_WALL / 2.0, frontage_height / 2.0, mid_z))
	batch.box(_concrete, Vector3(WIDTH, frontage_height, BACK_WALL), _at(0.0, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0))
	batch.box(MegablockKit.old_concrete(), Vector3(RIGHT - LEFT, 0.02, DEPTH), _at((LEFT + RIGHT) / 2.0, 0.004, DEPTH / 2.0), false)
	# Teal to shoulder height and an orange line, all the way round.
	var teal := FurnitureKit.paint(TEAL)
	var stripe := FurnitureKit.paint(Color(0.55, 0.26, 0.07))
	for side: float in [LEFT + 0.008, RIGHT - 0.008]:
		batch.box(teal, Vector3(0.016, 1.5, DEPTH - FRONT_WALL), _at(side, 0.75, mid_z), false)
		batch.box(stripe, Vector3(0.02, 0.08, DEPTH - FRONT_WALL), _at(side, 1.54, mid_z), false)
	batch.box(teal, Vector3(RIGHT - LEFT, 1.5, 0.016), _at((LEFT + RIGHT) / 2.0, 0.75, DEPTH - 0.008), false)
	# The goods shutter, out to the service corridor. It isn't going anywhere.
	var at := Vector3(-2.6, 0.0, DEPTH - 0.06)
	for x: float in [-0.98, 0.98]:
		batch.box(_iron, Vector3(0.1, 2.5, 0.12), _at(at.x + x, 1.25, at.z - 0.02), false)
	batch.box(_iron, Vector3(2.06, 0.32, 0.34), _at(at.x, 2.62, at.z - 0.13), false)
	for y: float in [0.9, 1.15]:
		for k in 16:
			var a := _sagged(at + Vector3(-0.93, y, -0.09), at + Vector3(0.93, y + 0.1, -0.09), 0.12, k / 16.0)
			var b := _sagged(at + Vector3(-0.93, y, -0.09), at + Vector3(0.93, y + 0.1, -0.09), 0.12, (k + 1) / 16.0)
			batch.rod(_iron, 0.016 if k % 2 == 0 else 0.026, a, b, true)
	batch.box(BoozerKit.brass(), Vector3(0.12, 0.14, 0.05), _at(at.x + 0.06, 0.82, at.z - 0.12), false)


func _build_ceiling(batch: MeshBatch) -> void:
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), _at(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0), false)
	for z: float in [1.6, 3.9, 6.4]:
		batch.box(_iron, Vector3(RIGHT - LEFT, 0.26, 0.16), _at((LEFT + RIGHT) / 2.0, INSIDE_HEIGHT - 0.13, z), false)
	batch.rod(MegablockKit.rusted_metal(), 0.09, Vector3(3.6, INSIDE_HEIGHT - 0.45, FRONT_WALL), Vector3(3.6, INSIDE_HEIGHT - 0.45, DEPTH))
	batch.rod(FurnitureKit.paint(Color(0.4, 0.06, 0.04)), 0.05, Vector3(-1.2, INSIDE_HEIGHT - 0.36, FRONT_WALL), Vector3(-1.2, INSIDE_HEIGHT - 0.36, DEPTH))
	# Fairy lights, of a kind: whatever still had a filament in it.
	var cable := MegablockKit.flat(Color(0.02, 0.02, 0.02), 0.7)
	var lit := MegablockKit.glow(WARM, 2.4)
	var dead := MegablockKit.flat(Color(0.3, 0.29, 0.26), 0.3)
	for run: Array in [[Vector3(-2.7, 3.75, 0.7), Vector3(3.95, 3.5, 2.0), 13], [Vector3(3.95, 3.5, 2.0), Vector3(-2.7, 3.85, 5.1), 14]]:
		for k: int in run[2]:
			var a := _sagged(run[0], run[1], 0.42, float(k) / run[2])
			var b := _sagged(run[0], run[1], 0.42, float(k + 1) / run[2])
			batch.rod(cable, 0.009, a, b)
			if k > 0:
				batch.cylinder(cable, 0.02, 0.06, Transform3D(Basis.IDENTITY, a - Vector3(0.0, 0.03, 0.0)), true, false, 8)
				batch.cylinder(dead if k % 4 == 2 else lit, 0.032, 0.075, Transform3D(Basis.IDENTITY, a - Vector3(0.0, 0.09, 0.0)), true, false, 8)
	# A line of quilts airing, up where the smoke is.
	batch.rod(cable, 0.01, Vector3(LEFT + 0.9, 4.95, 1.3), Vector3(RIGHT, 4.95, 1.3))
	DepotKit.hang(batch, _rust, Vector3(3.5, 4.93, 1.3), Vector3(1.9, 4.93, 1.3), 1.15, 1.6, 0.2)
	DepotKit.hang(batch, _indigo, Vector3(1.55, 4.93, 1.3), Vector3(0.1, 4.93, 1.3), 1.0, 1.5, 0.5)


## Three hatches in a concrete counter: books, rations, queries. No glass left
## to speak of in any of them.
func _build_counter(batch: MeshBatch) -> void:
	var width := RIGHT - COUNTER_LEFT
	var cx := (RIGHT + COUNTER_LEFT) / 2.0
	var teal := FurnitureKit.paint(TEAL)
	batch.box(_concrete, Vector3(width, COUNTER_HEIGHT, 0.34), _at(cx, COUNTER_HEIGHT / 2.0, COUNTER_Z))
	batch.box(teal, Vector3(width - 0.02, 0.7, 0.03), _at(cx, 0.53, COUNTER_Z - 0.175), false)
	batch.box(FurnitureKit.steel(), Vector3(width, 0.05, 0.6), _at(cx, COUNTER_HEIGHT + 0.02, COUNTER_Z - 0.02), false)
	batch.box(_concrete, Vector3(width, HEADER, 0.3), _at(cx, HATCH_TOP + HEADER / 2.0, COUNTER_Z), false)
	# Nobody gets through, broken or not.
	batch.add_solid(Vector3(width, HATCH_TOP + HEADER - COUNTER_HEIGHT, 0.14), _at(cx, (HATCH_TOP + HEADER + COUNTER_HEIGHT) / 2.0, COUNTER_Z))
	var bay := width / 3.0
	var glass := BoozerKit.clear_glass()
	for i in 4:
		batch.box(_concrete, Vector3(0.2, HATCH_TOP - COUNTER_HEIGHT, 0.3), _at(clampf(COUNTER_LEFT + bay * i, COUNTER_LEFT + 0.1, RIGHT - 0.1), (HATCH_TOP + COUNTER_HEIGHT) / 2.0, COUNTER_Z), false)
	for i in 3:
		var left := COUNTER_LEFT + bay * i + (0.2 if i == 0 else 0.1)
		var right := COUNTER_LEFT + bay * (i + 1) - (0.2 if i == 2 else 0.1)
		var low := COUNTER_HEIGHT + 0.05
		for x: float in [left, right]:
			batch.box(_iron, Vector3(0.05, HATCH_TOP - low, 0.08), _at(x, (HATCH_TOP + low) / 2.0, COUNTER_Z), false)
		batch.box(_iron, Vector3(right - left, 0.05, 0.08), _at((left + right) / 2.0, HATCH_TOP - 0.025, COUNTER_Z), false)
		# Teeth of glass, still in the putty.
		for k in 13:
			var x := lerpf(left, right, (k + _rng.randf() * 0.4) / 13.0)
			var wide := _rng.randf_range(0.07, 0.17)
			var long := _rng.randf_range(0.05, 0.34)
			for from: Array in [[HATCH_TOP - 0.05, -long], [low, long * 0.45]]:
				batch.triangle(glass, Vector3(x, from[0], 0.0), Vector3(minf(x + wide, right), from[0], 0.0), Vector3(x + wide * _rng.randf(), float(from[0]) + float(from[1]), 0.0), _at(0.0, 0.0, COUNTER_Z))
		if i == 0:
			# (Numbered from the left as you come in: this one's the last.) Queries: boarded over, after one query too many.
			for k in 4:
				var lean := Basis(Vector3.BACK, _rng.randf_range(-0.09, 0.09))
				batch.box(_planks, Vector3(right - left + 0.22, 0.2, 0.03), Transform3D(lean, Vector3((left + right) / 2.0, low + 0.2 + k * 0.27, COUNTER_Z - 0.07)), false)
	# Books: curtained off, half of it.
	DepotKit.hang(batch, _rust, Vector3(COUNTER_LEFT + bay * 2.94, HATCH_TOP - 0.06, COUNTER_Z + 0.14), Vector3(COUNTER_LEFT + bay * 2.38, HATCH_TOP - 0.06, COUNTER_Z + 0.14), 1.05, 1.3, 0.6)
	# The counter's become the larder.
	var tones: Array[Color] = [Color(0.36, 0.2, 0.08), Color(0.12, 0.22, 0.14), Color(0.42, 0.36, 0.24), Color(0.2, 0.26, 0.3)]
	for k in 11:
		var x := COUNTER_LEFT + bay + 0.3 + k * 0.13
		var tall := _rng.randf_range(0.1, 0.24)
		batch.cylinder(MegablockKit.flat(tones[_rng.randi() % 4], 0.25), _rng.randf_range(0.035, 0.055), tall, _at(x, COUNTER_HEIGHT + 0.045 + tall / 2.0, COUNTER_Z + 0.1 + (k % 3) * 0.05), true, false, 10)


# --- Racking ------------------------------------------------------------------------------------

## Pallet racking in a frame of its own: `xform`'s X runs along it, -Z is the
## front of it.
func _rack(batch: MeshBatch, xform: Transform3D, length: float, bays: int) -> void:
	var bay := length / bays
	for i in bays + 1:
		var x := bay * i
		for z: float in [0.04, RACK_DEPTH - 0.04]:
			batch.box(_upright, Vector3(0.08, RACK_HEIGHT, 0.08), xform * _at(x, RACK_HEIGHT / 2.0, z), false)
		for k in 5:
			var y := 0.4 + k * 1.1
			var way := 1.0 if k % 2 == 0 else -1.0
			batch.rod(_upright, 0.016, xform * Vector3(x, y, RACK_DEPTH / 2.0 - way * 0.42), xform * Vector3(x, y + 1.05, RACK_DEPTH / 2.0 + way * 0.42))
	for y in TIERS:
		for z: float in [0.03, RACK_DEPTH - 0.03]:
			batch.box(_beam, Vector3(length, 0.12, 0.05), xform * _at(length / 2.0, y - 0.06, z), false)
		# Pallet boards, not all of them there.
		for k in roundi(length / 0.17):
			if _rng.randf() < 0.93:
				batch.box(_planks, Vector3(0.145, 0.022, RACK_DEPTH - 0.02), xform * _at(0.1 + k * 0.17, y + 0.011, RACK_DEPTH / 2.0), false, Color.WHITE)
	batch.add_solid(Vector3(length, RACK_HEIGHT, RACK_DEPTH), xform * _at(length / 2.0, RACK_HEIGHT / 2.0, RACK_DEPTH / 2.0))


## A bed made up on a shelf, `from` to `to` along it, with somebody in it or not.
func _bed(batch: MeshBatch, xform: Transform3D, from: float, to: float, tier: int, quilt: Material, asleep := false) -> void:
	var y := TIERS[tier] + 0.022
	var long := to - from - 0.2
	var mid := (from + to) / 2.0
	batch.bevel_box(FurnitureKit.cloth(Color(0.42, 0.38, 0.28)), Vector3(long, 0.13, 0.72), xform * _at(mid, y + 0.065, RACK_DEPTH / 2.0), 0.04, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.55, 0.5, 0.4)), Vector3(0.3, 0.11, 0.5), xform * _at(to - 0.3, y + 0.18, RACK_DEPTH / 2.0), 0.045, false)
	# The quilt, over whatever's under it and down the front of the shelf.
	const CUTS := 9
	var top := func(t: float, v: float) -> Vector3:
		var bulk := 0.0
		if asleep:
			bulk = 0.23 * (0.55 + 0.45 * sin(clampf(t * 1.25, 0.0, 1.0) * PI * 0.8 + 0.5)) * sqrt(maxf(1.0 - pow(v * 2.0 - 1.0, 2.0), 0.0))
		var crease := 0.012 * sin(t * 23.0 + v * 9.0 + from)
		return xform * Vector3(lerpf(from + 0.08, to - 0.5 if asleep else to - 0.62, t), y + 0.145 + bulk + crease, lerpf(RACK_DEPTH - 0.1, 0.06, v))
	for i in CUTS:
		for j in CUTS:
			var t := float(i) / CUTS
			var v := float(j) / CUTS
			var step := 1.0 / CUTS
			DepotKit._strip(batch, quilt, top.call(t + step, v), top.call(t, v), top.call(t, v + step), top.call(t + step, v + step), Rect2((1.0 - t) * long / 1.3, v * 0.62, -step * long / 1.3, step * 0.62))
	DepotKit.hang(batch, quilt, top.call(1.0, 1.0) + Vector3(0.0, 0.01, 0.0), top.call(0.0, 1.0) + Vector3(0.0, 0.01, 0.0), 0.34 if tier > 0 else 0.22, 1.3, 0.2 * tier, 0.025)
	if asleep:
		# Hair, and nothing else that wants to be seen.
		batch.lathe(MegablockKit.flat(Color(0.03, 0.025, 0.02), 0.8), PackedVector2Array([Vector2(0.0, -0.11), Vector2(0.075, -0.08), Vector2(0.1, 0.0), Vector2(0.075, 0.08), Vector2(0.0, 0.11)]), xform * _at(to - 0.36, y + 0.29, RACK_DEPTH / 2.0), 14)


## A shelf curtained off, with a light on behind the blanket.
func _den(batch: MeshBatch, xform: Transform3D, from: float, to: float, tier: int, quilt: String, drop := 1.32) -> void:
	var y := TIERS[tier + 1] - 0.13 if tier + 1 < TIERS.size() else RACK_HEIGHT - 0.1
	batch.rod(_iron, 0.01, xform * Vector3(from, y, -0.015), xform * Vector3(to, y, -0.015))
	var cloth := DepotKit.cloth(quilt, Color.WHITE, 1.7)
	DepotKit.hang(batch, cloth, xform * Vector3(to - 0.05, y, -0.02), xform * Vector3(from + 0.05, y, -0.02), drop, 1.35, from * 0.37 + tier * 0.21)


## Boxes, tins and sacks on a shelf.
func _goods(batch: MeshBatch, xform: Transform3D, from: float, to: float, tier: int) -> void:
	var y := TIERS[tier] + 0.022
	var x := from + 0.15
	var card: Array[Color] = [Color(0.34, 0.24, 0.13), Color(0.42, 0.31, 0.18), Color(0.28, 0.2, 0.12)]
	while x < to - 0.4:
		var size := Vector3(_rng.randf_range(0.3, 0.5), _rng.randf_range(0.2, 0.42), _rng.randf_range(0.35, 0.55))
		if _rng.randf() < 0.75:
			var spot := xform * Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.15, 0.15)), Vector3(x + size.x / 2.0, y + size.y / 2.0, 0.38))
			batch.box(MegablockKit.flat(card[_rng.randi() % 3], 0.95), size, spot, false)
			batch.box(MegablockKit.flat(Color(0.5, 0.42, 0.26), 0.6), Vector3(size.x + 0.004, size.y + 0.004, 0.05), spot, false)
			if _rng.randf() < 0.4:
				batch.bevel_box(FurnitureKit.cloth(Color(0.3, 0.33, 0.27)), Vector3(size.x * 0.9, 0.1, size.z * 0.8), spot * _at(0.0, size.y / 2.0 + 0.05, 0.0), 0.04, false)
		x += size.x + _rng.randf_range(0.04, 0.12)


## Along the left wall: two bays, four beds and a cupboard.
func _build_side_rack(batch: MeshBatch) -> void:
	var xform := Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(LEFT + RACK_DEPTH + 0.02, 0.0, 1.0))
	_rack(batch, xform, 4.2, 2)
	_bed(batch, xform, 0.0, 2.1, 0, _rust)
	_den(batch, xform, 2.1, 4.2, 0, "boro_indigo.jpg", 1.1)
	_den(batch, xform, 0.05, 1.3, 1, "boro_indigo.jpg")
	_bed(batch, xform, 0.0, 2.1, 1, _rust)
	_bed(batch, xform, 2.1, 4.2, 1, _indigo, true)
	_goods(batch, xform, 0.0, 2.1, 2)
	_den(batch, xform, 2.1, 4.2, 2, "boro_rust.jpg")
	_goods(batch, xform, 2.1, 4.2, 3)
	_bed(batch, xform, 0.0, 2.1, 3, _indigo)
	DepotKit.hang(batch, _burlap, xform * Vector3(2.05, TIERS[3] - 0.13, -0.02), xform * Vector3(1.1, TIERS[3] - 0.13, -0.02), 0.95, 0.95, 0.0)


## Behind the hatches: three bays, seen over the counter from the door.
func _build_back_rack(batch: MeshBatch) -> void:
	var xform := _at(-1.45, 0.0, DEPTH - RACK_DEPTH - 0.03)
	_rack(batch, xform, 5.4, 3)
	_den(batch, xform, 0.0, 1.8, 2, "boro_rust.jpg")
	_bed(batch, xform, 1.8, 3.6, 2, _indigo, true)
	_den(batch, xform, 3.6, 5.4, 2, "boro_indigo.jpg", 1.2)
	_bed(batch, xform, 0.0, 1.8, 3, _indigo)
	_goods(batch, xform, 1.8, 3.6, 3)
	_bed(batch, xform, 3.6, 5.4, 3, _rust)
	_den(batch, xform, 1.8, 3.6, 1, "boro_indigo.jpg", 1.25)
	_goods(batch, xform, 0.0, 1.8, 1)
	_bed(batch, xform, 3.6, 5.4, 1, _rust)
	_goods(batch, xform, 0.0, 1.8, 0)
	_bed(batch, xform, 1.8, 3.6, 0, _indigo)


# --- What they've made of it -------------------------------------------------------------------------

## A drum cut down for a hearth, the pot on its chain, and a hood beaten out
## of a door.
func _build_hearth(batch: MeshBatch) -> void:
	var rust := MegablockKit.rusted_metal()
	batch.lathe(FurnitureKit.paint(Color(0.13, 0.08, 0.055)), PackedVector2Array([Vector2(0.0, 0.06), Vector2(0.36, 0.06), Vector2(0.38, 0.3), Vector2(0.38, 0.4), Vector2(0.34, 0.4), Vector2(0.33, 0.28), Vector2(0.0, 0.28)]), Transform3D(Basis.IDENTITY, FIRE), 24)
	batch.add_solid(Vector3(0.62, 0.5, 0.62), _at(FIRE.x, 0.25, FIRE.z))
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.28, 0.04), 2.2), 0.32, 0.03, _at(FIRE.x, 0.3, FIRE.z), true, false, 16)
	for k in 10:
		var a := TAU * k / 10.0
		var out := Vector3(cos(a), 0.0, sin(a))
		# Holes punched for the draught.
		batch.box(MegablockKit.glow(Color(1.0, 0.3, 0.05), 1.8), Vector3(0.05, 0.05, 0.012), Transform3D(Basis(Vector3.UP, PI / 2.0 - a), FIRE + out * 0.376 + Vector3(0.0, 0.17, 0.0)), false)
		if k % 2 == 0:
			var log_in := FIRE + out * 0.05 + Vector3(0.0, 0.33, 0.0)
			batch.rod(MegablockKit.flat(Color(0.03, 0.022, 0.018), 1.0), 0.035, log_in, FIRE + out * 0.31 + Vector3(0.0, 0.36 + 0.05 * (k % 3), 0.0), true)
		# Bricks round it.
		batch.box(MegablockKit.flat([Color(0.26, 0.11, 0.07), Color(0.2, 0.1, 0.07), Color(0.24, 0.2, 0.17)][k % 3], 0.95), Vector3(0.22, 0.08, 0.11), Transform3D(Basis(Vector3.UP, -a + PI / 2.0 + _rng.randf_range(-0.15, 0.15)), FIRE + out * 0.52 + Vector3(0.0, 0.04, 0.0)), false)
	var apex := FIRE + Vector3(0.0, 1.62, 0.0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var foot := FIRE + Vector3(cos(a), 0.0, sin(a)) * 0.6
		batch.rod(_iron, 0.017, foot, apex + (apex - foot) * 0.06, true)
	for k in 9:
		batch.rod(_iron, 0.007 if k % 2 == 0 else 0.013, apex - Vector3(0.0, k * 0.062, 0.0), apex - Vector3(0.0, (k + 1) * 0.062, 0.0), true)
	# The pot: big, black, and older than anybody in the room.
	var black := MegablockKit.flat(Color(0.03, 0.028, 0.027), 0.55, 0.5)
	var pot_at := Transform3D(Basis.IDENTITY, FIRE + Vector3(0.0, 0.66, 0.0))
	batch.lathe(black, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.01), Vector2(0.21, 0.07), Vector2(0.235, 0.16), Vector2(0.215, 0.24), Vector2(0.24, 0.26), Vector2(0.24, 0.275), Vector2(0.2, 0.27), Vector2(0.2, 0.2)]), pot_at, 24)
	batch.cylinder(MegablockKit.flat(Color(0.32, 0.17, 0.06), 0.25), 0.205, 0.01, pot_at * _at(0.0, 0.225, 0.0), true, false, 20)
	for k in 9:
		var a := k * 2.4
		batch.bevel_box(MegablockKit.flat([Color(0.6, 0.3, 0.08), Color(0.62, 0.54, 0.36), Color(0.16, 0.26, 0.08)][k % 3], 0.6), Vector3(0.045, 0.02, 0.035), pot_at * Transform3D(Basis(Vector3.UP, a), Vector3(cos(a), 0.0, sin(a)) * (0.04 + 0.016 * k) + Vector3(0.0, 0.232, 0.0)), 0.008, false)
	for side: float in [-1.0, 1.0]:
		batch.rod(_iron, 0.009, pot_at * Vector3(side * 0.23, 0.25, 0.0), apex - Vector3(0.0, 0.55, 0.0), true)
	batch.rod(_planks, 0.013, pot_at * Vector3(0.08, 0.2, 0.05), pot_at * Vector3(0.24, 0.5, 0.18), true)
	# The hood, and a flue made of tins.
	var tin := MegablockKit.metal_panel(Color(0.34, 0.31, 0.27))
	var over := Transform3D(Basis(Vector3.UP, PI / 4.0), FIRE + Vector3(0.0, 2.55, 0.0))
	batch.lathe(tin, PackedVector2Array([Vector2(0.86, 0.0), Vector2(0.86, 0.09), Vector2(0.17, 0.62)]), over, 4)
	batch.lathe(MegablockKit.flat(Color(0.015, 0.013, 0.012), 1.0), PackedVector2Array([Vector2(0.17, 0.6), Vector2(0.85, 0.08), Vector2(0.85, 0.0)]), over, 4)
	for k in 9:
		batch.cylinder(tin if k % 3 != 1 else rust, 0.13 + 0.008 * (k % 2), 0.36, _at(FIRE.x + 0.015 * sin(k * 2.0), 3.3 + k * 0.35, FIRE.z), false, false, 14)
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		batch.rod(_iron, 0.007, FIRE + Vector3(corner.x * 0.58, 2.62, corner.y * 0.58), FIRE + Vector3(corner.x * 0.75, INSIDE_HEIGHT, corner.y * 0.75))


## Mats, seats, a table that was a cable drum, sacks, firewood.
func _build_living(batch: MeshBatch) -> void:
	# Straw mats, laid like they matter.
	var straw := FurnitureKit.cloth(Color(0.46, 0.4, 0.22))
	var binding := FurnitureKit.cloth(Color(0.1, 0.13, 0.2))
	for mat: Array in [[Vector3(0.7, 0.0, 2.3), 0.05], [Vector3(2.9, 0.0, 1.55), 1.52], [Vector3(3.1, 0.0, 3.55), -0.06]]:
		var turn := Transform3D(Basis(Vector3.UP, mat[1]), mat[0] as Vector3 + Vector3(0.0, 0.022, 0.0))
		batch.box(straw, Vector3(0.95, 0.022, 1.75), turn, false)
		for x: float in [-0.46, 0.46]:
			batch.box(binding, Vector3(0.05, 0.025, 1.75), turn * _at(x, 0.0, 0.0), false)
	# The table: a cable drum on its side.
	var at := Vector3(3.2, 0.0, 1.55)
	for y: float in [0.05, 0.46]:
		batch.cylinder(_planks, 0.46, 0.05, _at(at.x, y, at.z), true, false, 24)
	batch.cylinder(_planks, 0.2, 0.38, _at(at.x, 0.25, at.z), false, false, 12)
	batch.add_solid(Vector3(0.75, 0.5, 0.75), _at(at.x, 0.25, at.z))
	# Dorrin's crate has a folded quilt on it, Toku's stool a cushion.
	batch.bevel_box(_rust, Vector3(0.7, 0.05, 0.36), _at(DORRIN.x - 0.05, 0.375, DORRIN.z - 0.02), 0.015, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.3, 0.09, 0.08)), Vector3(0.4, 0.05, 0.38), _at(TOKU.x, 0.455, TOKU.z), 0.02, false)
	# Rice sacks against the wall, still with something in them.
	for sack: Array in [[Vector3(3.55, 0.13, 4.8), 0.05], [Vector3(3.5, 0.33, 4.85), -0.14], [Vector3(2.8, 0.13, 4.95), 0.2]]:
		_sack(batch, Transform3D(Basis(Vector3.UP, sack[1]), sack[0]))
	batch.add_solid(Vector3(1.4, 0.6, 0.55), _at(3.25, 0.3, 4.9))
	# Broken-up furniture, for the fire.
	for k in 12:
		var spot := Vector3(3.55 + _rng.randf_range(-0.12, 0.12), 0.05 + 0.055 * floorf(k / 3.0), 2.75 + (k % 3) * 0.13)
		batch.box(_planks, Vector3(_rng.randf_range(0.5, 0.75), 0.045, 0.1), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2)), spot), false)
	# Candles along the counter and the floor by the beds.
	var wax := MegablockKit.flat(Color(0.72, 0.66, 0.52), 0.6)
	var flame := MegablockKit.glow(Color(1.0, 0.62, 0.22), 5.0)
	for spot: Vector3 in [Vector3(-0.95, 1.1, 5.4), Vector3(-0.82, 1.1, 5.46), Vector3(1.9, 1.1, 5.42), Vector3(3.2, 0.485, 1.85), Vector3(-2.55, 0.0, 5.35), Vector3(-2.45, 0.0, 5.5)]:
		var tall := _rng.randf_range(0.05, 0.16)
		batch.cylinder(wax, 0.05, 0.012, _at(spot.x, spot.y + 0.006, spot.z), true)
		batch.cylinder(wax, 0.024, tall, _at(spot.x, spot.y + tall / 2.0, spot.z), true)
		batch.box(flame, Vector3(0.011, 0.03, 0.011), Transform3D(Basis(Vector3.UP, 0.78), spot + Vector3(0.0, tall + 0.016, 0.0)), false)
	# Boots under the beds, in pairs.
	var leather := MegablockKit.flat(Color(0.07, 0.05, 0.035), 0.7)
	for k in 4:
		for foot: float in [-0.06, 0.06]:
			var by := Vector3(-2.6, 0.02, 1.35 + k * 0.52 + foot)
			batch.bevel_box(leather, Vector3(0.24, 0.08, 0.09), _at(by.x, by.y + 0.04, by.z), 0.02, false)
			batch.bevel_box(leather, Vector3(0.1, 0.17, 0.09), _at(by.x - 0.07, by.y + 0.12, by.z), 0.02, false)


## A full sack lying on its back, print side up, about 0.75 by 0.5 metres.
func _sack(batch: MeshBatch, xform: Transform3D) -> void:
	const CUTS := 8
	var skin := func(u: float, v: float, side: float) -> Vector3:
		var x := u * 2.0 - 1.0
		var z := v * 2.0 - 1.0
		var full := pow(maxf((1.0 - pow(x, 4.0)) * (1.0 - pow(z, 4.0)), 0.0), 0.4)
		# Plumper toward the bottom, drawn in at the corners.
		return xform * Vector3(x * 0.38 * (1.0 - 0.08 * z * z), side * full * (0.12 + 0.02 * sin(x * 5.0 + z * 3.0)), z * 0.26 * (1.0 - 0.1 * x * x))
	for i in CUTS:
		for j in CUTS:
			var u := float(i) / CUTS
			var v := float(j) / CUTS
			var step := 1.0 / CUTS
			# Read from the door side, so it runs from +X, and the top's at the back.
			DepotKit._strip(batch, _burlap, skin.call(u + step, v + step, 1.0), skin.call(u, v + step, 1.0), skin.call(u, v, 1.0), skin.call(u + step, v, 1.0), Rect2(1.0 - u - step, 1.0 - v - step, step, step))
			DepotKit._strip(batch, _burlap, skin.call(u + step, v, -1.0), skin.call(u, v, -1.0), skin.call(u, v + step, -1.0), skin.call(u + step, v + step, -1.0), Rect2(0.02, 0.02, 0.02, 0.02))


## A god shelf on the right-hand wall, with a roof, a rope and a tin of beans
## for whoever's listening.
func _build_shrine(batch: MeshBatch) -> void:
	var wood := BoozerKit.wood(Color(0.85, 0.72, 0.55), 0.8)
	var at := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(RIGHT, 1.95, 4.35))
	batch.box(wood, Vector3(1.05, 0.04, 0.34), at * _at(0.0, 0.0, 0.17), false)
	for x: float in [-0.4, 0.4]:
		batch.box(wood, Vector3(0.04, 0.2, 0.25), at * _at(x, -0.11, 0.13), false)
	batch.box(wood, Vector3(0.4, 0.3, 0.2), at * _at(0.0, 0.17, 0.12), false)
	batch.box(MegablockKit.flat(Color(0.02, 0.015, 0.012), 1.0), Vector3(0.2, 0.2, 0.01), at * _at(0.0, 0.15, 0.223), false)
	batch.prism(FurnitureKit.paint(Color(0.45, 0.07, 0.05)), PackedVector2Array([Vector2(-0.34, 0.0), Vector2(0.34, 0.0), Vector2(0.0, 0.2)]), 0.34, at * _at(0.0, 0.32, 0.17), false)
	var rope := FurnitureKit.cloth(Color(0.62, 0.54, 0.32))
	var paper := MegablockKit.flat(Color(0.78, 0.76, 0.68), 0.95)
	for k in 12:
		var a := _sagged(Vector3(-0.5, 0.62, 0.3), Vector3(0.5, 0.62, 0.3), 0.1, k / 12.0)
		var b := _sagged(Vector3(-0.5, 0.62, 0.3), Vector3(0.5, 0.62, 0.3), 0.1, (k + 1) / 12.0)
		batch.rod(rope, 0.014 + 0.012 * sin(PI * (k + 0.5) / 12.0), at * a, at * b, true)
		if k in [3, 6, 9]:
			for j in 3:
				batch.box(paper, Vector3(0.05, 0.055, 0.003), at * _at(a.x + (0.018 if j % 2 == 0 else -0.018), a.y - 0.05 - j * 0.05, 0.31), false)
	batch.cylinder(FurnitureKit.bright_metal(), 0.038, 0.1, at * _at(0.3, 0.07, 0.2), true)
	batch.cylinder(MegablockKit.flat(Color(0.45, 0.08, 0.05), 0.6), 0.039, 0.07, at * _at(0.3, 0.07, 0.2), false)
	for x: float in [-0.17, 0.16]:
		batch.cylinder(MegablockKit.flat(Color(0.72, 0.66, 0.52), 0.6), 0.016, 0.09, at * _at(x, 0.065, 0.27), true)
		batch.box(MegablockKit.glow(Color(1.0, 0.62, 0.22), 5.0), Vector3(0.01, 0.026, 0.01), at * _at(x, 0.125, 0.27), false)


## Everything painted, printed or drawn, facing whichever way its wall does.
func _put_pictures() -> void:
	var right := RIGHT - 0.022
	for side: float in [-90.0, 90.0]:
		DepotKit.put(self, "blade.jpg", Vector3(3.62 + (0.125 if side > 0.0 else -0.125), 6.82, -0.62), Vector2(0.6, 1.8), side, 0.9)
	DepotKit.put(self, "people.png", Vector3(2.85, 2.78, -0.05), Vector2(2.1, 0.79), 180.0).rotation_degrees.z = 1.5
	DepotKit.put(self, "notice.png", Vector3(1.9, 1.75, -0.012), Vector2(0.52, 0.41), 180.0).rotation_degrees.z = -3.0
	DepotKit.put(self, "poster_queue.jpg", Vector3(-3.6, 1.85, -0.012), Vector2(0.62, 0.93), 180.0).rotation_degrees.z = 2.0
	DepotKit.put(self, "stencil.png", Vector3(0.0, 8.3, -0.015), Vector2(4.0, 2.0), 180.0)
	# Underfoot, out on the concourse, and in as far as the hatches.
	DepotKit.put(self, "queue.png", Vector3(0.3, 0.032, -2.55), Vector2(6.4, 1.2), 180.0, 0.0, true)
	DepotKit.put(self, "queue_here.png", Vector3(-1.0, 0.031, -1.05), Vector2(1.9, 0.95), 180.0, 0.0, true)
	DepotKit.put(self, "hopscotch.png", Vector3(-1.5, 0.03, 2.1), Vector2(0.8, 3.2), 180.0, 0.0, true)
	# The hall: the hatches' names, the board, and what you ought to be doing.
	var bay := (RIGHT - COUNTER_LEFT) / 3.0
	var names := MeshBatch.new()
	for i in 3:
		# Read from the door, so one is on the left as you look: toward +X.
		names.quad_from_sheet(DepotKit.paint("hatches.jpg", 0.12), Vector2(1.3, 0.65), Transform3D(Basis(Vector3.UP, PI), Vector3(RIGHT - bay * (i + 0.5), HATCH_TOP + HEADER / 2.0, COUNTER_Z - 0.156)), Rect2(i / 3.0, 0.0, 1.0 / 3.0, 1.0))
	names.build(self, "HatchNames", false)
	DepotKit.put(self, "serving.jpg", Vector3(1.35, HATCH_TOP + HEADER + 0.29, COUNTER_Z - 0.06), Vector2(1.34, 0.56), 180.0, 0.5)
	for poster: Array in [["poster_bowl.jpg", 0.95, 2.35, 2.0], ["poster_thanks.jpg", 1.85, 2.4, -1.5], ["poster_queue.jpg", 2.75, 2.33, 3.0]]:
		DepotKit.put(self, poster[0], Vector3(right, poster[2], poster[1]), Vector2(0.74, 1.11), -90.0).rotation_degrees.z = poster[3]
	DepotKit.put(self, "chalk.png", Vector3(right, 0.92, 3.0), Vector2(2.3, 1.15), -90.0)
	DepotKit.put(self, "stencil.png", Vector3(-2.6, 3.4, DEPTH - 0.012), Vector2(1.5, 0.75), 180.0)


func _put_props() -> void:
	# Kind, where, turn, size, and whether you bump into it.
	for thing: Array in [
		["wooden_crate_01", DORRIN, 90.0 - 90.0, 1.0, true],
		["wooden_stool_01", TOKU, 10.0, 1.0, true],
		["wooden_stool_01", Vector3(2.55, 0.0, 1.35), 50.0, 1.0, false],
		["wooden_bucket_01", Vector3(3.0, 0.0, 3.85), 30.0, 1.0, false],
		["wooden_ladder_02", Vector3(-2.34, 0.0, 1.5), 84.0, 1.1, false],
		["vintage_suitcase", Vector3(-3.05, 0.0, 6.0), 90.0, 1.0, true],
		["hand_truck", Vector3(-3.2, 0.0, 7.3), 120.0, 1.0, true],
		["korean_fire_extinguisher_01", Vector3(-1.08, 0.0, 5.2), 200.0, 1.0, false],
		["long_life_food", Vector3(3.0, 0.485, 1.35), 200.0, 1.0, false],
		["long_life_food", Vector3(2.75, 1.1, 5.5), 178.0, 1.0, false],
		["wooden_bowl_02", Vector3(3.35, 0.485, 1.4), 0.0, 1.0, false],
		["wooden_bowl_02", Vector3(3.42, 0.485, 1.62), 60.0, 1.0, false],
		["wooden_bowl_02", Vector3(3.05, 0.485, 1.7), 100.0, 1.0, false],
		["sweet_potato", Vector3(3.2, 0.485, 1.5), 20.0, 1.0, false],
		["sweet_potato", Vector3(3.26, 0.485, 1.56), 110.0, 1.0, false],
		["concrete_cat_statue", Vector3(3.76, 1.97, 4.02), -90.0, 0.8, false],
		["concrete_cat_statue", Vector3(3.92, 0.0, -0.3), 170.0, 1.3, false],
		["pot_enamel_01", Vector3(2.75, 0.0, 3.3), 40.0, 1.0, false],
		["russian_food_cans_01", Vector3(1.5, 1.1, 5.5), 160.0, 1.0, false],
		["plastic_jerrycan", Vector3(3.75, 0.0, 3.95), 80.0, 1.0, false],
		["wicker_basket_01", Vector3(-3.45, 0.0, 0.7), 20.0, 1.0, false],
		["wooden_crate_01", Vector3(3.45, 0.0, 7.05), 8.0, 1.0, false],
		["wooden_crate_01", Vector3(0.2, 0.0, 6.02), 0.0, 1.0, false],
		["old_military_crate", Vector3(1.4, 0.0, 6.1), 180.0, 1.0, false],
		["cardboard_box_01", Vector3(-3.35, 0.0, -0.55), 25.0, 1.0, false],
		["trashbag", Vector3(3.62, 0.0, -0.75), 40.0, 0.9, false],
		["wooden_crate_01", Vector3(2.35, 0.0, -0.5), 6.0, 1.0, true],
		["hanging_industrial_lamp", Vector3(-0.2, INSIDE_HEIGHT - 0.26, 3.0), 0.0, 1.0, false],
	]:
		GrimeKit.model(self, thing[0], thing[1], thing[2], thing[3], thing[4])
	var shutter := GrimeKit.shutter(1.9, 2.5)
	shutter.name = "GoodsShutter"
	shutter.position = Vector3(-2.6, 0.0, DEPTH - 0.05)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	GrimeKit.litter(self, Vector3(0.4, 0.03, 4.1), 1.8, 14, 71)
	GrimeKit.litter(self, Vector3(0.6, 0.03, 6.8), 1.5, 16, 72)
	GrimeKit.litter(self, Vector3(0.0, 0.02, -1.4), 2.6, 18, 73)
	# Down the walls and underfoot.
	for stain: Array in [
		["leak", Vector3(LEFT + 0.02, 4.6, 6.8), Vector2(2.4, 3.0), 90.0],
		["leak", Vector3(RIGHT - 0.02, 4.7, 2.6), Vector2(2.6, 3.0), -90.0],
		["rust_streak", Vector3(RIGHT - 0.02, 4.4, 5.2), Vector2(1.6, 3.0), -90.0],
		["rust_streak", Vector3(-1.5, 5.6, -0.004), Vector2(1.6, 2.2), 180.0],
		["leak", Vector3(2.3, 5.7, -0.004), Vector2(2.2, 2.4), 180.0],
		["leak", Vector3(-3.0, 7.9, -0.004), Vector2(1.6, 3.4), 180.0],
	]:
		GrimeKit.decal(self, stain[0], stain[1], stain[2], stain[3], true)
	for stain: Array in [
		["scorch", FIRE, Vector2(2.2, 2.2), 30.0], ["dirt", Vector3(-1.6, 0.0, 2.2), Vector2(2.6, 4.2), 0.0], ["dirt", Vector3(0.8, 0.0, 6.7), Vector2(4.4, 1.7), 0.0],
		["oil", Vector3(-2.2, 0.0, 6.9), Vector2(1.5, 1.8), 50.0], ["dirt", Vector3(0.0, 0.0, -0.9), Vector2(5.0, 1.6), 0.0],
	]:
		var spot: Vector3 = stain[1]
		GrimeKit.decal(self, stain[0], Vector3(spot.x, 0.02, spot.z), stain[2], stain[3])
	GrimeKit.cable_run(self, Vector3(3.9, 5.5, 0.6), Vector3(LEFT + 0.1, 5.7, 5.4), 0.5, 3)
	BoozerKit.lantern(self, Vector3(-2.75, 2.55, -1.55), 0.5, Color(0.75, 0.1, 0.05))
	BoozerKit.lantern(self, Vector3(1.0, 2.62, -1.55), 0.5, Color(0.75, 0.1, 0.05))


func _build_lights() -> void:
	var fire := BarrelFire.new()
	fire.name = "Fire"
	fire.radius = 0.24
	fire.scale = Vector3.ONE * 0.8
	fire.position = FIRE + Vector3(0.0, 0.42, 0.0)
	add_child(fire)
	var light := FlickerLight.new()
	light.name = "FireLight"
	light.light_color = EMBER
	light.light_energy = 2.7
	light.omni_range = 7.0
	light.light_specular = 0.2
	# (Shadowed, so the web's lamps-per-surface limit doesn't drop it: see
	# Atmosphere._budget_lights().)
	light.shadow_enabled = true
	light.set_meta("optional_shadow", true)
	light.position = FIRE + Vector3(-0.35, 1.25, -0.45)
	add_child(light)
	_lamp("BulbLight", Vector3(-0.9, 3.3, 1.9), WARM, 2.2, 6.5)
	_lamp("HatchLight", Vector3(0.5, 2.7, 6.6), WARM, 2.6, 6.5)
	_lamp("RackGlow", Vector3(-2.2, 2.6, 3.9), Color(1.0, 0.62, 0.36), 1.6, 5.0)
	_lamp("AwningLight", Vector3(-0.9, 2.35, -1.3), Color(1.0, 0.5, 0.3), 1.3, 5.0)
	# The sign's own lamp, on its last legs.
	var over := _lamp("SignLight", Vector3(0.4, 5.4, -1.9), Color(1.0, 0.82, 0.56), 1.7, 6.0)
	PracticalLight.make(over, PracticalLight.Kind.FLUORESCENT)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15
	add_child(light)
	return light


# --- Odds and ends ------------------------------------------------------------------------------------

func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), _at((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0))


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


## A point along a rope between two others, `sag` metres down in the middle.
static func _sagged(from: Vector3, to: Vector3, sag: float, t: float) -> Vector3:
	return from.lerp(to, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)

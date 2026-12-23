class_name DrugDen
extends Node3D
## The Midnight: the old free clinic behind Arata Denki, across the service
## corridor, where squatters have moved in and Mama Suda cooks Glim out of
## Arata's dead light tubes. What you can do there:
##   - talk to her, sell her medicine, buy Glim (Items, Glimmer) or have one there
##   - bring round Oren, who's dying on the cot, or go through his pockets
##   - pick the medicae cabinet, skim the still, or break it for good
##   - sleep on the spare mattress for nothing, at your pockets' risk (DenSleep)
##   - take some Glim and ask Halo about the wall (DenHollow)
## Steal, and Tetch (DenMinder) comes for you. What they think of you is
## forgotten when curfew lifts. Break the still and they're gone by the time
## you come back.
##
## One of the walk-in back rooms (BackOfHouse.BACK_ROOMS, "clinic"): the node
## is the middle of its floor, with the door in from the corridor at (0.5, -4)
## and the door out to the back lane at (3.5, 4), so the way between them is
## kept clear.
##
## Everything that lasts is a DialogueState flag, so it's saved, and put back
## for a new run, with the rest of them:
##   den_saved      Oren was brought round      den_robbed   his pockets are empty
##   den_trusted    Suda's given you her key    den_smashed  the still's broken
##   den_beaten     Tetch has given up          den_gone     they've all left
##   den_hollow     Halo's told you             den_picked   the cabinet's been picked
##   den_hostile, den_skimmed                   until curfew lifts
##   den_high       while Glim's working (Glimmer)

const GROUP := "drug_den"
const HALF := Vector2(5.55, 4.05)
## Glim's colour.
const GLIM := Color(0.62, 0.36, 1.0)
## The same, for things lit up with it: any paler and it burns out to white.
const DEEP := Color(0.42, 0.14, 1.0)
const DYING := Color(0.95, 0.32, 0.22)
## The item they cook (Items). Glimmer is what it does to you.
const DOSE := "glim"
const SIGN := "真夜中"

const COT := Vector3(-4.75, 0.0, -2.6)
const MATTRESS := Vector3(-4.65, 0.0, 1.1)
const STILL := Vector3(-3.0, 0.0, 3.62)
const CABINET := Vector3(-2.0, 0.0, -3.8)
const SOFA := Vector3(0.75, 0.0, 3.45)
const FIRE := Vector3(-1.5, 0.0, 0.3)
const TETCH := Vector3(-0.75, 0.0, -0.35)
const HOLLOW := Vector3(5.5, 1.0, 0.9)

## Medicines that would bring Oren round, the cheapest first.
const CURES: Array[String] = ["moramend", "medkit", "renewal_serum"]
const POCKETS := {"imperial_kin": 11, "glim": 1}
const SAVED_XP := 30
## Chance of being seen dipping into the still.
const CAUGHT := 0.45
## People are only there (and only cost anything) this close to the player.
const AWAKE := 24.0
## Once the still's broken, they've packed up when you're this far off.
const LEFT := 25.0
const REMARK_GAP := Vector2(11.0, 26.0)

var keeper: BoozerPatron
var minder: DenMinder
var dreamer: BoozerPatron
var patient: DenPatient
var cabinet: Stash
var hollow: DenHollow
var still: DenSpot
var mattress: DenSpot
var cot: DenSpot

var _player: Node3D
var _whole := Node3D.new()
var _broken := Node3D.new()
var _bubbling: AudioStreamPlayer3D
var _brick: MeshInstance3D
var _soap: MeshInstance3D
var _remark_in := 4.0
var _was_inside := false
var _rng := RandomNumberGenerator.new()


static func find(tree: SceneTree) -> DrugDen:
	return tree.get_first_node_in_group(GROUP) as DrugDen if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.randomize()
	_build_clinic()
	_build_squat()
	_build_still()
	_build_hollow()
	_write_on_walls()
	_add_stashes()
	_add_spots()
	if not DialogueState.has_flag("den_gone"):
		_add_people()
	_show_still()
	_find_clock.call_deferred()


func _find_clock() -> void:
	var clock := HiveClock.find(get_tree())
	if clock:
		clock.curfew_changed.connect(_on_curfew)


## True if `point` (world space) is inside.
func has_point(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < HALF.x and absf(local.z) < HALF.y and local.y > -1.0 and local.y < 4.0


## Nobody here would lift a finger against you now.
func is_safe() -> bool:
	return ["den_beaten", "den_smashed", "den_gone"].any(DialogueState.has_flag)


# --- What goes on ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	var away := global_position.distance_to(_player.global_position)
	var inside := has_point(_player.global_position)
	_show_people(away < AWAKE)
	if cabinet.locked and (DialogueState.has_flag("den_trusted") or DialogueState.has_flag("den_gone")):
		cabinet.locked = false
	if cabinet.picked and not DialogueState.has_flag("den_picked"):
		DialogueState.set_flag("den_picked")
		if not DialogueState.has_flag("den_trusted"):
			provoke("cabinet")
	_brick.visible = not hollow.searched
	_soap.visible = DialogueState.has_flag("den_hollow") and _brick.visible
	if DialogueState.has_flag("den_smashed") and not DialogueState.has_flag("den_gone") and away > LEFT:
		_leave()
	if inside and not _was_inside:
		_come_in()
	_was_inside = inside
	if not inside or DialogueState.has_flag("den_gone"):
		return
	_hunt()
	_remark_in -= delta
	if _remark_in <= 0.0:
		_remark_in = _rng.randf_range(REMARK_GAP.x, REMARK_GAP.y)
		if not _player.get("input_locked") and not DialogueState.has_flag("den_hostile") and not DialogueState.has_flag("den_smashed"):
			([keeper, dreamer].pick_random() as BoozerPatron).remark()


func _come_in() -> void:
	if DialogueState.has_flag("den_gone"):
		return
	var journal: Journal = _player.get("journal")
	journal.add("the_midnight", "Notes", "The Midnight", "The free clinic behind Arata Denki isn't one any more. Mama Suda runs it now: she cooks a violet dust called Glim out of dead light tubes, and looks after the people who take it, more or less.\n\nThere's a lad on the cot who's hardly breathing. A first aid kit might bring him round. She also buys medicine, and there's a mattress if I'm desperate.", "Service corridor, behind Arata Denki")
	if not DialogueState.has_flag("den_seen"):
		DialogueState.set_flag("den_seen")
		keeper.say(DenLines.CALLS["welcome"].pick_random())


## While they hold something against you Tetch goes for you on sight.
func _hunt() -> void:
	if not DialogueState.has_flag("den_hostile") or is_safe() or _player.get("input_locked"):
		return
	if (_player.get("stats") as SurvivalStats).dead:
		return
	if minder.mood == Occupant.Mood.CALM and not minder.in_conversation:
		minder.start_fight(_player)


## You've been seen at it: `why` is a key of DenLines.CALLS.
func provoke(why: String) -> void:
	if is_safe():
		return
	DialogueState.set_flag("den_hostile")
	keeper.say(DenLines.CALLS[why].pick_random(), 3.0)


func _on_curfew(on: bool) -> void:
	if on:
		return
	DialogueState.clear_flag("den_hostile")
	DialogueState.clear_flag("den_skimmed")


## Carried off, cot and all, to some other hole.
func _leave() -> void:
	DialogueState.set_flag("den_gone")
	for person: Npc in _people():
		person.queue_free()
	keeper = null
	minder = null
	dreamer = null
	patient = null


func _people() -> Array[Npc]:
	var result: Array[Npc] = []
	for person: Npc in [keeper, minder, dreamer, patient]:
		if is_instance_valid(person):
			result.append(person)
	return result


func _show_people(on: bool) -> void:
	for person in _people():
		if person.visible != on:
			person.visible = on
			person.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Choices in DenLines with a "do".
func dialogue_action(action: String, player: Node) -> String:
	if action == "den_dose":
		(player.get("stats") as SurvivalStats).add_boost(DOSE, Items.DEFS[DOSE]["boost"])
	return ""


# --- Oren ------------------------------------------------------------------------------

func _oren_menu(player: Node) -> void:
	var inventory: Inventory = player.get("inventory")
	var cure := _cure_in(inventory)
	ChoiceMenu.open_for(player, {
		"kicker": "Person", "title": "Lad on the cot", "status": "HARDLY BREATHING", "status_color": DYING,
		"options": [
			["look", "Look him over", true],
			["treat", "Use %s on him" % Items.display_name(cure) if cure != "" else "Treat him  (needs medicine)", cure != ""],
			["rob", "Go through his pockets", not DialogueState.has_flag("den_robbed")],
			["leave", "Leave him", true],
		],
		"on_choose": func(id: String) -> Variant:
			match id:
				"look":
					return "Blue round the lips, violet round the nose. He takes a breath, and then for a long time he doesn't. Somebody's folded his hands for him already.\n\nA first aid kit or a strong healing tablet might still do it."
				"treat":
					_treat(player, cure)
				"rob":
					_rob(player)
			return null,
	})


func _cure_in(inventory: Inventory) -> String:
	for id in CURES:
		if inventory.count(id) > 0:
			return id
	return ""


func _treat(player: Node, cure: String) -> void:
	if not (player.get("inventory") as Inventory).remove(cure, 1):
		return
	DialogueState.set_flag("den_saved")
	DialogueState.clear_flag("den_hostile")
	(player.get("karma") as Karma).record("Brought a dying lad round in the Midnight", 6)
	(player.get("relations") as Relations).change("heights_dwellers", 5)
	(player.get("progression") as Progression).add_xp(SAVED_XP)
	player.emit_signal("message", "He coughs, and goes on coughing. He's alive.")
	patient.bring_round()


func _rob(player: Node) -> void:
	DialogueState.set_flag("den_robbed")
	var inventory: Inventory = player.get("inventory")
	var got: PackedStringArray = []
	for id: String in POCKETS:
		var added := inventory.add(id, POCKETS[id])
		if added > 0:
			got.append("%d %s" % [added, Items.display_name(id)])
	player.emit_signal("message", "Took %s" % " and ".join(got) if not got.is_empty() else "No room for any of it")
	(player.get("karma") as Karma).record("Robbed a dying lad in the Midnight", -5)
	(player.get("relations") as Relations).change("heights_dwellers", -3)
	provoke("rob")


# --- The still ---------------------------------------------------------------------------

func _still_menu(player: Node) -> void:
	var skimmed := DialogueState.has_flag("den_skimmed")
	ChoiceMenu.open_for(player, {
		"kicker": "Home chemistry", "title": "Glim still", "status": "COOKING", "status_color": GLIM.lightened(0.2),
		"options": [
			["look", "Look it over", true],
			["skim", "Skim off a dose" if not skimmed else "Skim off a dose  (pan's empty)", not skimmed],
			["smash", "Smash it", true],
			["leave", "Leave it", true],
		],
		"on_choose": func(id: String) -> Variant:
			match id:
				"look":
					return "Light tubes with their ends sawn off, a pressure pot, a gas burner and about forty metres of Medicae drip line. Violet dust collects in the pan at the end, a grain at a time.\n\nOne good kick would finish it. You'd breathe in most of what's in it."
				"skim":
					_skim(player)
				"smash":
					smash(player)
			return null,
	})


func _skim(player: Node) -> void:
	if (player.get("inventory") as Inventory).add(DOSE, 1) == 0:
		player.emit_signal("message", "No room to carry it")
		return
	DialogueState.set_flag("den_skimmed")
	player.emit_signal("message", "Scraped up a dose of Glim")
	if not DialogueState.has_flag("den_trusted") and _rng.randf() < CAUGHT:
		provoke("skim")


## Breaks it. The dust goes everywhere, you included.
func smash(player: Node) -> void:
	if DialogueState.has_flag("den_smashed"):
		return
	# Tetch first: once it's broken there's nothing left worth guarding.
	if not is_safe():
		minder.start_fight(player as Node3D)
	DialogueState.set_flag("den_smashed")
	DialogueState.clear_flag("den_hostile")
	_show_still()
	BoozerKit.sound(self, "glass_smash", STILL + Vector3(0.0, 1.0, 0.0), 4.0, false, 30.0)
	_puff()
	(player.get("stats") as SurvivalStats).add_boost(DOSE, Items.DEFS[DOSE]["boost"])
	(player.get("karma") as Karma).record("Broke the Glim still in the Midnight", 5)
	(player.get("relations") as Relations).change("heights_dwellers", 4)
	keeper.say(DenLines.CALLS["smash"].pick_random(), 4.0)


func _show_still() -> void:
	var broken := DialogueState.has_flag("den_smashed")
	_whole.visible = not broken
	_broken.visible = broken
	if broken:
		_bubbling.stop()


## A cloud of violet dust.
func _puff() -> void:
	var cloud := CPUParticles3D.new()
	cloud.one_shot = true
	cloud.amount = 40
	cloud.lifetime = 2.6
	cloud.explosiveness = 0.95
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(0.9, 0.2, 0.2)
	cloud.direction = Vector3(0.0, 0.5, -1.0)
	cloud.spread = 50.0
	cloud.initial_velocity_min = 0.5
	cloud.initial_velocity_max = 1.8
	cloud.damping_min = 0.8
	cloud.damping_max = 1.4
	cloud.gravity = Vector3(0.0, -0.15, 0.0)
	cloud.scale_amount_min = 0.4
	cloud.scale_amount_max = 1.1
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	haze.vertex_color_use_as_albedo = true
	haze.albedo_texture = soft
	var puff := QuadMesh.new()
	puff.material = haze
	cloud.mesh = puff
	var fade := Gradient.new()
	fade.set_color(0, Color(GLIM.lightened(0.2), 0.4))
	fade.set_color(1, Color(GLIM, 0.0))
	cloud.color_ramp = fade
	cloud.position = STILL + Vector3(0.0, 1.1, -0.2)
	cloud.finished.connect(cloud.queue_free)
	add_child(cloud)
	cloud.emitting = true


# --- The mattress ---------------------------------------------------------------------------

func _mattress_menu(player: Node) -> void:
	var trusted := DialogueState.has_flag("den_trusted")
	var gone := DialogueState.has_flag("den_gone")
	var hostile := DialogueState.has_flag("den_hostile")
	ChoiceMenu.open_for(player, {
		"kicker": "Free bed", "title": "Spare mattress",
		"status": "NOBODY WILL ROB YOU" if trusted or is_safe() else "MIND YOUR POCKETS",
		"options": [
			["sleep", "Sleep %d hours" % int(DenSleep.HOURS), not hostile],
			["look", "Look it over", true],
			["leave", "Leave it", true],
		],
		"on_choose": func(id: String) -> Variant:
			match id:
				"look":
					if gone:
						return "They've left it behind, which tells you something about it."
					return "Four centimetres of foam and a great many stories. You'd get some rest on it, half what a sleep pod would do for you.%s" % ("" if trusted or is_safe() else "\n\nNobody in here is looking at your pockets. They're all very carefully not looking at your pockets.")
				"sleep":
					DenSleep.begin.call_deferred(player, trusted or is_safe())
			return null,
	})


# --- People ----------------------------------------------------------------------------------

func _add_people() -> void:
	keeper = BoozerPatron.new()
	keeper.name = "Suda"
	keeper.npc_id = "den_suda"
	keeper.display_name = "Mama Suda"
	keeper.role = "Den keeper"
	keeper.dialogue_id = "den_keeper"
	keeper.voice = {"pitch": 176.0, "vowels": "aoe", "rasp": 0.45, "rate": 0.9}
	keeper.idle = "Idle_Hands_On_Hips"
	keeper.look = {
		"outfit": ["male_worksuit01", "joepal_medical_mouth_protection", "toigo_gloves_short", "shoes03"],
		"top": Color(0.42, 0.62, 0.58), "hair": Color(1.4, 1.35, 1.3), "mask": Color(0.5, 0.56, 0.55),
		"height": 0.93, "build": 1.04,
		"gear": [["apron", Color(0.5, 0.48, 0.44)]],
		"face": NpcCast.face_for({"seed": 5521, "race": "asian", "age": 0.8}),
	}
	keeper.examine = "Sixty or so, in Medicae overalls that have been washed until the badge came off. Her mask has a violet bloom where she breathes. She moves round the still as if it were a patient, and round the patients as if they were furniture she's fond of."
	keeper.lines = ["Breathe, Oren. In. There's a good lad.", "Who's moved my tongs?", "Slowly. It isn't going anywhere, and neither are you.", "Nineteen years on this floor. The floor's worse, I'm about the same."]
	keeper.home_look = STILL
	_place(keeper, Vector3(-3.0, 0.0, 2.45))
	keeper.settle()

	dreamer = BoozerPatron.new()
	dreamer.name = "Halo"
	dreamer.npc_id = "den_halo"
	dreamer.display_name = "Halo"
	dreamer.role = "Dreamer"
	dreamer.dialogue_id = "den_dreamer"
	dreamer.voice = {"pitch": 212.0, "vowels": "uoa", "rasp": 0.05, "rate": 0.65}
	dreamer.look = {
		"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"],
		"top": Color(0.5, 0.36, 0.5), "legs": Color(0.3, 0.3, 0.38), "hair": Color(1.5, 1.4, 1.2),
		"height": 0.95, "build": 0.84,
		"gear": [["scarf", Color(0.45, 0.33, 0.14)]],
		"face": NpcCast.face_for({"seed": 2718, "race": "african", "age": 0.25}),
	}
	dreamer.examine = "She's smiling at a spot a hand's breadth in front of your face. Her pupils have gone the colour of the dust. Whatever she's watching, it's going well."
	dreamer.lines = ["Ooh. That one had corners.", "It's snowing up.", "Shh. The wall's thinking.", "Eleven. No. Eleven."]
	dreamer.seat = 0.4
	dreamer.home_look = SOFA + Vector3(-0.4, 0.0, -3.0)
	dreamer.anchored = true
	_place(dreamer, SOFA + Vector3(0.45, 0.0, -0.12))
	dreamer.settle()

	patient = DenPatient.new()
	patient.name = "Oren"
	patient.recovered = DialogueState.has_flag("den_saved")
	patient.cot = COT + Vector3(0.0, 0.57, 0.42)
	patient.head_way = Vector3(0.0, 0.0, -1.0)
	patient.stand_at = COT + Vector3(1.25, 0.0, 0.7)
	_place(patient, patient.position)

	minder = DenMinder.new()
	minder.name = "Tetch"
	minder.dialogue_id = "den_minder"
	minder.is_beaten = DialogueState.has_flag("den_beaten")
	minder.post = to_global(TETCH)
	minder.watching = to_global(FIRE)
	minder.cower_spot = to_global(Vector3(-0.9, 0.0, 2.6))
	minder.in_bounds = func(point: Vector3) -> bool: return has_point(point)
	_place(minder, Vector3(-0.9, 0.0, 2.6) if minder.is_beaten else TETCH)
	minder.provoked.connect(_on_fight)
	minder.yielded.connect(_on_yield)


## People turn to face world directions, so they can't have the room's own turn
## under them.
func _place(person: Npc, at: Vector3) -> void:
	person.position = at
	person.rotation.y = -global_rotation.y
	add_child(person)


func _on_fight() -> void:
	if DialogueState.has_flag("den_smashed") or DialogueState.has_flag("den_hostile"):
		return
	provoke("fight")


func _on_yield() -> void:
	DialogueState.set_flag("den_beaten")
	DialogueState.clear_flag("den_hostile")


# --- Things to use ------------------------------------------------------------------------------

func _add_stashes() -> void:
	cabinet = Stash.new()
	cabinet.name = "MedicaeCabinetStash"
	cabinet.label = "medicae cabinet"
	cabinet.description = "A steel Medicae cabinet, the green cross scratched into a face with its tongue out. The lock's been oiled lately. It's the only thing in here anybody's looked after."
	cabinet.contents = {"medkit": 1, "bandage_roll": 2, "numbrel": 1, "hydrasol": 1}
	cabinet.locked = true
	cabinet.lock_level = 2
	cabinet.position = CABINET + Vector3(0.0, 0.0, 0.55)
	add_child(cabinet)

	var bedding := Stash.new()
	bedding.name = "BeddingStash"
	bedding.label = "heap of bedding"
	bedding.description = "Blankets, coats, and a sleeping bag with somebody else's name in it. It's warm. You decide not to think about why."
	bedding.contents = {"canned_food": 1, "imperial_kin": 3, "batteries": 1}
	bedding.position = Vector3(4.6, 0.0, -2.4)
	add_child(bedding)

	hollow = DenHollow.new()
	hollow.name = "HollowStash"
	hollow.label = "hollow in the wall"
	hollow.description = "A block's worth of dark behind the third course, just where Halo said. Something's been pushed right to the back of it, and forgotten."
	hollow.contents = {"imperial_kin": 35, "vigoril": 1, "moramend": 1}
	hollow.position = Vector3(HOLLOW.x - 0.5, 0.0, HOLLOW.z)
	add_child(hollow)


func _add_spots() -> void:
	still = _spot("Still", "Use", "Glim still", Vector3(1.9, 1.6, 0.9), STILL + Vector3(0.0, 0.0, -0.35), Vector3(-0.35, 1.25, 0.1), _still_menu)
	still.offered = func() -> bool: return not DialogueState.has_flag("den_smashed")
	mattress = _spot("Mattress", "Use", "Spare mattress", Vector3(1.3, 0.8, 1.9), MATTRESS + Vector3(0.2, 0.0, 0.0), Vector3(0.0, 0.55, 0.0), _mattress_menu)
	cot = _spot("Cot", "Check", "Lad on the cot", Vector3(1.5, 1.2, 2.0), COT + Vector3(0.3, 0.0, 0.0), Vector3(-0.2, 1.05, 0.0), _oren_menu)
	cot.tag = "HARDLY BREATHING"
	cot.tint = DYING
	cot.offered = func() -> bool: return not DialogueState.has_flag("den_saved") and not DialogueState.has_flag("den_gone")


func _spot(node_name: String, verb: String, label: String, size: Vector3, at: Vector3, marker: Vector3, use: Callable) -> DenSpot:
	var spot := DenSpot.new()
	spot.name = node_name + "Spot"
	spot.verb = verb
	spot.label = label
	spot.size = size
	spot.position = at
	spot.marker = marker
	spot.use = use
	add_child(spot)
	return spot


# --- The room -----------------------------------------------------------------------------------

## What's left of the clinic: one cot and its drip, and the cabinet.
func _build_clinic() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.5, 0.5, 0.48))
	var sheet := FurnitureKit.cloth(Color(0.5, 0.5, 0.42))
	batch.box(steel, Vector3(0.85, 0.06, 1.95), Transform3D(Basis.IDENTITY, COT + Vector3(0.0, 0.42, 0.0)))
	batch.bevel_box(sheet, Vector3(0.8, 0.12, 1.88), Transform3D(Basis.IDENTITY, COT + Vector3(0.0, 0.5, 0.0)), 0.03, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.58, 0.56, 0.47)), Vector3(0.5, 0.09, 0.3), Transform3D(Basis(Vector3.UP, 0.12), COT + Vector3(0.0, 0.59, -0.76)), 0.04, false)
	for x: float in [-0.38, 0.38]:
		for z: float in [-0.9, 0.9]:
			batch.rod(steel, 0.02, COT + Vector3(x, 0.0, z), COT + Vector3(x, 0.42, z))
	# The drip, still up, its bag gone violet at the bottom.
	var stand := COT + Vector3(0.72, 0.0, -0.85)
	batch.rod(steel, 0.014, stand, stand + Vector3(0.0, 1.9, 0.0))
	batch.rod(steel, 0.01, stand + Vector3(-0.14, 1.88, 0.0), stand + Vector3(0.14, 1.88, 0.0))
	batch.cylinder(steel, 0.18, 0.02, Transform3D(Basis.IDENTITY, stand + Vector3(0.0, 0.01, 0.0)), true)
	batch.box(MegablockKit.flat(Color(0.66, 0.74, 0.7), 0.3), Vector3(0.13, 0.12, 0.045), Transform3D(Basis.IDENTITY, stand + Vector3(-0.12, 1.77, 0.0)), false)
	batch.box(MegablockKit.glow(DEEP, 0.9), Vector3(0.125, 0.07, 0.042), Transform3D(Basis.IDENTITY, stand + Vector3(-0.12, 1.675, 0.0)), false)
	batch.rod(MegablockKit.flat(Color(0.62, 0.6, 0.66), 0.4), 0.005, stand + Vector3(-0.12, 1.64, 0.0), COT + Vector3(0.32, 0.6, -0.25))
	# The cabinet, its cross still lit.
	batch.box(MegablockKit.metal_panel(Color(0.56, 0.58, 0.55)), Vector3(1.4, 1.8, 0.5), Transform3D(Basis.IDENTITY, CABINET + Vector3(0.0, 0.9, 0.0)))
	batch.box(steel, Vector3(0.012, 1.7, 0.01), Transform3D(Basis.IDENTITY, CABINET + Vector3(0.0, 0.9, 0.253)), false)
	batch.box(FurnitureKit.black_iron(), Vector3(0.09, 0.14, 0.05), Transform3D(Basis.IDENTITY, CABINET + Vector3(0.05, 0.95, 0.27)), false)
	var cross := MegablockKit.glow(Color(0.3, 1.0, 0.45), 1.2)
	batch.box(cross, Vector3(0.3, 0.09, 0.02), Transform3D(Basis.IDENTITY, CABINET + Vector3(-0.36, 1.4, 0.255)), false)
	batch.box(cross, Vector3(0.09, 0.3, 0.02), Transform3D(Basis.IDENTITY, CABINET + Vector3(-0.36, 1.4, 0.255)), false)
	batch.build(self, "Clinic")
	GrimeKit.model(self, "plastic_jerrycan", CABINET + Vector3(0.45, 1.8, 0.0), 20.0, 1.0, false)


## Everything they've dragged in: bedding, blankets on strings, a sofa and a
## fire (BackOfHouse lights that one).
func _build_squat() -> void:
	var batch := MeshBatch.new()
	var foam := FurnitureKit.cloth(Color(0.4, 0.37, 0.28))
	var stain := FurnitureKit.cloth(Color(0.27, 0.23, 0.17))
	batch.bevel_box(foam, Vector3(1.0, 0.2, 1.95), Transform3D(Basis(Vector3.UP, 0.06), MATTRESS + Vector3(0.0, 0.1, 0.0)), 0.05)
	batch.bevel_box(FurnitureKit.cloth(Color(0.3, 0.2, 0.24)), Vector3(1.04, 0.05, 1.05), Transform3D(Basis(Vector3.UP, 0.15), MATTRESS + Vector3(0.03, 0.215, 0.4)), 0.02, false)
	batch.bevel_box(stain, Vector3(0.5, 0.1, 0.3), Transform3D(Basis(Vector3.UP, -0.2), MATTRESS + Vector3(0.0, 0.24, -0.72)), 0.045, false)
	# Bedding heaped along the east wall, out of the way through.
	var cloths: Array[Color] = [Color(0.3, 0.33, 0.27), Color(0.36, 0.24, 0.2), Color(0.27, 0.28, 0.36), Color(0.42, 0.37, 0.27)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 2359
	for i in 9:
		var at := Vector3(4.95 + rng.randf_range(-0.25, 0.25), 0.07 + 0.055 * (i % 4), -2.75 + rng.randf_range(-0.6, 0.6))
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.14, 0.14), rng.randf() * TAU, rng.randf_range(-0.14, 0.14)))
		batch.bevel_box(FurnitureKit.cloth(cloths[i % cloths.size()]), Vector3(rng.randf_range(0.5, 0.85), 0.11, rng.randf_range(0.4, 0.7)), Transform3D(turn, at), 0.05, false)
	batch.add_solid(Vector3(0.9, 0.35, 1.5), Transform3D(Basis.IDENTITY, Vector3(4.98, 0.17, -2.75)))
	# Candles in their own wax, along the skirting and on the cabinet.
	var wax := MegablockKit.flat(Color(0.72, 0.66, 0.52), 0.6)
	var flame := MegablockKit.glow(Color(1.0, 0.62, 0.22), 5.0)
	for spot: Vector3 in [Vector3(-5.35, 0.0, -0.15), Vector3(-5.2, 0.0, -0.32), Vector3(-5.38, 0.0, -0.45), Vector3(-0.95, 0.0, 3.8), Vector3(-1.1, 0.0, 3.62), Vector3(5.35, 0.0, -1.2), Vector3(5.2, 0.0, -1.05), Vector3(-2.1, 1.8, -3.72), Vector3(-2.3, 1.8, -3.8), Vector3(2.3, 0.0, 3.75)]:
		var tall := rng.randf_range(0.05, 0.17)
		batch.cylinder(wax, 0.055, 0.012, Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 0.006, 0.0)), true)
		batch.cylinder(wax, 0.024, tall, Transform3D(Basis.IDENTITY, spot + Vector3(0.0, tall / 2.0, 0.0)), true)
		batch.box(flame, Vector3(0.011, 0.03, 0.011), Transform3D(Basis(Vector3.UP, 0.78), spot + Vector3(0.0, tall + 0.016, 0.0)), false)
	# Dead light tubes hung on strings, turning a little in the warm air.
	var string := MegablockKit.flat(Color(0.3, 0.27, 0.22), 0.9)
	var dead := MegablockKit.flat(Color(0.62, 0.63, 0.62), 0.25)
	for i in 9:
		var hang := Vector3(-3.7 + i * 0.52, 0.0, 1.55 + 0.28 * sin(i * 2.4))
		var low := 2.35 + 0.2 * sin(i * 1.7)
		batch.rod(string, 0.004, Vector3(hang.x, BackOfHouse.ROOM_CEILING, hang.z), Vector3(hang.x, low + 0.6, hang.z))
		var lean := Basis(Vector3.BACK, 0.08 * sin(i * 3.3))
		batch.cylinder(MegablockKit.glow(DEEP, 1.0) if i % 4 == 1 else dead, 0.016, 0.6, Transform3D(lean, Vector3(hang.x, low + 0.3, hang.z)), true, false, 8)
	batch.build(self, "Squat", false)
	# Candlelight over the cot. (Shadowed, so the web's lamps-per-surface limit
	# doesn't drop it: see Atmosphere._budget_lights().)
	var light := FlickerLight.new()
	light.name = "CandleLight"
	light.light_color = Color(1.0, 0.62, 0.3)
	light.light_energy = 0.8
	light.omni_range = 4.0
	light.shadow_enabled = true
	light.set_meta("optional_shadow", true)
	light.position = Vector3(-3.75, 1.5, -1.9)
	add_child(light)
	# Blankets strung across, for what privacy there is.
	FurnitureKit.curtain(self, Vector3(-HALF.x, 2.1, -1.25), Vector3(-3.75, 2.05, -1.2), 1.75, Color(0.36, 0.27, 0.24))
	FurnitureKit.curtain(self, Vector3(-HALF.x + 0.02, 2.0, 2.35), Vector3(-4.35, 2.0, 2.4), 1.6, Color(0.26, 0.3, 0.28))
	FurnitureKit.rug(self, Vector3(0.1, 0.0, 1.95), Vector2(2.3, 1.5), 7.0, Color(0.27, 0.13, 0.17), Color(0.5, 0.4, 0.24))
	GrimeKit.model(self, "sofa_02", SOFA, 180.0)
	GrimeKit.model(self, "trashbag", Vector3(5.0, 0.0, -0.35), 40.0)
	GrimeKit.model(self, "trashbag", Vector3(4.95, 0.0, 2.35), 170.0, 0.85)
	GrimeKit.model(self, "old_tyre", Vector3(4.95, 0.0, 3.4), 0.0)
	for at: Vector3 in [Vector3(-0.55, 0.0, 1.3), Vector3(-0.8, 0.0, 1.45), Vector3(-4.0, 0.0, 0.35), Vector3(4.4, 0.0, -1.5)]:
		GrimeKit.model(self, "can_rusted", at, at.x * 90.0, 1.0, false)
	MegablockKit.decal(self, "dirt", Vector3(-3.0, 0.0, 0.0), Vector3(3.4, 0.0, 5.4))
	MegablockKit.decal(self, "scorch", Vector3(FIRE.x, 0.0, FIRE.z), Vector3(1.8, 0.0, 1.8), 30.0)


## Suda's still: sawn-off tubes in a rack, a pressure pot on a gas burner,
## drip line everywhere and a pan at the end. And what's left of it after.
func _build_still() -> void:
	_whole.name = "StillWhole"
	_broken.name = "StillBroken"
	add_child(_whole)
	add_child(_broken)
	var bench := MeshBatch.new()
	var rust := MegablockKit.rusted_metal()
	var steel := FurnitureKit.bright_metal()
	var iron := FurnitureKit.black_iron()
	bench.box(rust, Vector3(2.2, 0.05, 0.7), Transform3D(Basis.IDENTITY, STILL + Vector3(0.0, 0.86, 0.0)))
	bench.box(rust, Vector3(2.1, 0.03, 0.6), Transform3D(Basis.IDENTITY, STILL + Vector3(0.0, 0.28, 0.0)), false)
	for x: float in [-1.05, 1.05]:
		for z: float in [-0.3, 0.3]:
			bench.box(iron, Vector3(0.05, 0.86, 0.05), Transform3D(Basis.IDENTITY, STILL + Vector3(x, 0.43, z)), false)
	bench.add_solid(Vector3(2.2, 0.9, 0.7), Transform3D(Basis.IDENTITY, STILL + Vector3(0.0, 0.45, 0.0)))
	# The day's dead tubes, waiting their turn underneath.
	var dead := MegablockKit.flat(Color(0.62, 0.63, 0.6), 0.25)
	for i in 14:
		var row := i % 5
		bench.cylinder(dead, 0.018, 1.2, Transform3D(Basis(Vector3.UP, 0.05 * sin(i * 2.0)) * Basis(Vector3.BACK, PI / 2.0), STILL + Vector3(0.2 + 0.05 * sin(i * 5.0), 0.315 + 0.037 * floorf(i / 5.0), -0.16 + row * 0.055)), true, false, 8)
	# The uprights the rack hangs from outlive it.
	for x: float in [-0.2, 0.95]:
		bench.rod(steel, 0.014, STILL + Vector3(x, 0.88, 0.2), STILL + Vector3(x, 1.75, 0.2))
	bench.build(self, "StillBench")
	GrimeKit.model(self, "propane_tank", STILL + Vector3(-0.72, 0.0, 0.0), 15.0, 1.0, false)

	var works := MeshBatch.new()
	var line := MegablockKit.flat(Color(0.56, 0.5, 0.66), 0.35)
	for y: float in [1.05, 1.7]:
		works.rod(steel, 0.01, STILL + Vector3(-0.2, y, 0.2), STILL + Vector3(0.95, y, 0.2))
	for i in 6:  # The tubes, filling from the bottom.
		var x := -0.08 + i * 0.18
		var full := 0.14 + 0.07 * ((i * 3) % 5)
		works.cylinder(MegablockKit.glow(DEEP, 1.7), 0.021, full, Transform3D(Basis.IDENTITY, STILL + Vector3(x, 1.03 + full / 2.0, 0.2)), true, false, 10)
		works.cylinder(FurnitureKit.glass(), 0.026, 0.72, Transform3D(Basis.IDENTITY, STILL + Vector3(x, 1.38, 0.2)), true, false, 10)
		var from := STILL + Vector3(x, 1.75, 0.2)
		if i < 5:
			works.rod(line, 0.007, from, from + Vector3(0.09, 0.07, 0.0))
			works.rod(line, 0.007, from + Vector3(0.09, 0.07, 0.0), from + Vector3(0.18, 0.0, 0.0))
	# The burner and the pot.
	var pot := STILL + Vector3(-0.72, 0.0, -0.02)
	works.cylinder(iron, 0.13, 0.05, Transform3D(Basis.IDENTITY, pot + Vector3(0.0, 0.91, 0.0)), true)
	works.cylinder(MegablockKit.glow(Color(0.25, 0.5, 1.0), 3.0), 0.09, 0.03, Transform3D(Basis.IDENTITY, pot + Vector3(0.0, 0.95, 0.0)), true)
	works.cylinder(steel, 0.17, 0.26, Transform3D(Basis.IDENTITY, pot + Vector3(0.0, 1.11, 0.0)), true, false, 18)
	works.cylinder(iron, 0.175, 0.03, Transform3D(Basis.IDENTITY, pot + Vector3(0.0, 1.25, 0.0)), true, false, 18)
	works.cylinder(BoozerKit.brass(), 0.03, 0.08, Transform3D(Basis.IDENTITY, pot + Vector3(0.0, 1.3, 0.0)), true)
	works.rod(line, 0.011, pot + Vector3(0.0, 1.34, 0.0), pot + Vector3(0.2, 1.68, 0.12))
	works.rod(line, 0.011, pot + Vector3(0.2, 1.68, 0.12), STILL + Vector3(-0.08, 1.76, 0.2))
	# Down into the pan.
	works.rod(line, 0.009, STILL + Vector3(0.82, 1.03, 0.2), STILL + Vector3(0.78, 0.94, -0.08))
	works.cylinder(steel, 0.17, 0.035, Transform3D(Basis.IDENTITY, STILL + Vector3(0.74, 0.905, -0.14)), true, false, 18)
	works.cylinder(MegablockKit.glow(DEEP, 1.2), 0.13, 0.012, Transform3D(Basis.IDENTITY, STILL + Vector3(0.74, 0.922, -0.14)), true, false, 18)
	# A few done, stoppered and lined up to go.
	for i in 5:
		var at := STILL + Vector3(0.02 + i * 0.07, 0.94, -0.2 + 0.015 * sin(i * 4.0))
		works.cylinder(MegablockKit.glow(DEEP, 1.5), 0.014, 0.1, Transform3D(Basis.IDENTITY, at), true, false, 8)
		works.cylinder(BoozerKit.brass(), 0.016, 0.02, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.06, 0.0)), true, false, 8)
	works.build(_whole, "Works", false)
	var glow := OmniLight3D.new()
	glow.name = "StillGlow"
	glow.light_color = GLIM
	glow.light_energy = 1.3
	glow.omni_range = 4.2
	glow.position = STILL + Vector3(0.3, 1.5, -0.35)
	glow.shadow_enabled = true  # As the candles over the cot.
	_whole.add_child(glow)
	_bubbling = WorldSounds.emitter(_whole, -7.0, 1.0, 11.0)
	_bubbling.position = STILL + Vector3(0.0, 1.0, 0.0)
	var loop := (WorldSounds.one("glim_still") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	loop.loop = true
	_bubbling.stream = loop
	_bubbling.play()

	var mess := MeshBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var shard := MegablockKit.flat(Color(0.7, 0.72, 0.76), 0.15)
	for i in 70:
		var on_bench := i % 3 == 0
		var at := STILL + (Vector3(rng.randf_range(-0.9, 1.0), 0.892, rng.randf_range(-0.3, 0.3)) if on_bench else Vector3(rng.randf_range(-1.3, 1.5), 0.008, rng.randf_range(-1.3, -0.3)))
		mess.box(shard, Vector3(rng.randf_range(0.02, 0.09), 0.006, rng.randf_range(0.012, 0.03)), Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.2, 0.2))), at), false)
	for i in 26:  # Dust, still lit where it fell.
		var at := STILL + Vector3(rng.randfn(0.2, 0.55), 0.006, -0.75 + rng.randfn(0.0, 0.26))
		mess.cylinder(MegablockKit.glow(DEEP, 0.9), rng.randf_range(0.015, 0.07), 0.004, Transform3D(Basis.IDENTITY, at), true, false, 7)
	mess.cylinder(steel, 0.17, 0.26, Transform3D(Basis(Vector3.BACK, 1.57) * Basis(Vector3.RIGHT, 0.4), STILL + Vector3(-1.05, 0.17, -0.85)), true, false, 18)
	for i in 3:
		mess.rod(line, 0.007, STILL + Vector3(0.1 + i * 0.3, 1.75, 0.2), STILL + Vector3(0.18 + i * 0.27, 1.05 + 0.1 * i, 0.12))
	mess.build(_broken, "Mess", false)


## The loose block Halo's on about, in the wall by the lane door: there's
## nothing to see until you know, then the joints are a different white.
func _build_hollow() -> void:
	var turn := Basis(Vector3.UP, -PI / 2.0)  # +Z out of the wall, into the room.
	var hole := MeshBatch.new()
	hole.quad(MegablockKit.flat(Color(0.012, 0.012, 0.014), 1.0), Vector2(0.44, 0.24), Transform3D(turn, Vector3(HALF.x - 0.012, HOLLOW.y, HOLLOW.z)))
	hole.build(self, "Hole", false)
	var block := MeshBatch.new()
	block.box(MegablockKit.concrete(), Vector3(0.46, 0.26, 0.03), Transform3D(turn, Vector3(HALF.x - 0.012, HOLLOW.y, HOLLOW.z)), false)
	_brick = block.build(self, "LooseBlock", false)
	var joints := MeshBatch.new()
	var soap := MegablockKit.flat(Color(0.46, 0.45, 0.4), 0.6)
	for y: float in [-0.135, 0.135]:
		joints.box(soap, Vector3(0.5, 0.016, 0.034), Transform3D(turn, Vector3(HALF.x - 0.012, HOLLOW.y + y, HOLLOW.z)), false)
	for z: float in [-0.24, 0.24]:
		joints.box(soap, Vector3(0.016, 0.27, 0.034), Transform3D(turn, Vector3(HALF.x - 0.012, HOLLOW.y, HOLLOW.z + z)), false)
	_soap = joints.build(self, "SoapJoints", false)


func _write_on_walls() -> void:
	var violet := GLIM.lightened(0.15)
	# Its name: big on the west wall, and by the door for those who can read it.
	BoozerKit.lettering(self, SIGN, Vector3(-HALF.x + 0.02, 2.95, 0.35), 90.0, 0.85, violet, true)
	BoozerKit.lettering(self, SIGN, Vector3(BackOfHouse.ROOM_DOOR_IN - 1.7, 1.75, -HALF.y - 0.615), 180.0, 0.34, violet, true, true)
	var chalk := Color(0.72, 0.7, 0.62)
	BoozerKit.text(self, "it's always midnight\nsomewhere\n(here)", Vector3(1.9, 1.75, -HALF.y + 0.012), 0.0, 60, chalk, false, 0.0026)
	BoozerKit.text(self, "ONE AT A TIME\n- Mama", Vector3(-1.45, 1.75, HALF.y - 0.012), 180.0, 64, Color(0.75, 0.2, 0.16), false, 0.0026)
	BoozerKit.text(self, "IIII  IIII  IIII  IIII  IIII  III", Vector3(HALF.x - 0.02, 1.35, -2.7), -90.0, 60, chalk, false, 0.0026)
	BoozerKit.text(self, ":P", CABINET + Vector3(0.36, 1.38, 0.258), 0.0, 90, Color(0.15, 0.12, 0.16), false, 0.0026)
	MegablockKit.wall_decal(self, "graffiti_3", Vector3(HALF.x - 0.02, 2.4, -0.6), Vector2(2.2, 1.2), -90.0)
	MegablockKit.wall_decal(self, "rust_streak", Vector3(-HALF.x + 0.02, 2.2, -2.6), Vector2(1.4, 2.6), 90.0)

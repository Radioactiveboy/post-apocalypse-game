class_name SouthFolk
extends Node3D
## Who's on the south side of Floor 2 (SouthRows) and on the lift toll
## (LiftBay): the tenants, Cobb behind the boiler, and the Kings on both
## posts. They're all made by KingsCrew, so they share its navigation, its
## remarks and what it costs to fight them.
##
## Take what's somebody's while they're looking and they'll say so, and it
## goes on your conscience; what the Kings are holding in 2-34 or in the toll
## tin gets you a fight instead.

const TOLD_FLAG := "south_cobb_told"
const LOOK_EVERY := 0.25
## How near a tenant has to be to see you at their things.
const SEES := 8.0
## As KingsCrew.GUARDS: in KingsQuarter's space, then in SouthRows'.
const LIFT_GUARDS: Array = [
	[KingsCrew.LIFTS, "TollMan", Vector3(39.5, 0.0, -2.42), Vector3(37.4, 0.0, 0.4), true, 6421],
	[KingsCrew.LIFTS, "LiftMan", Vector3(37.6, 0.0, 2.7), Vector3(34.0, 0.0, 3.0), true, 6432],
]
const SOUTH_GUARDS: Array = [
	[KingsCrew.SOUTH, "SouthMan", Vector3(4.98, 0.0, 22.5), Vector3(7.4, 0.0, 20.4), true, 6443],
	[KingsCrew.SOUTH, "HeldMan", Vector3(15.6, 0.0, 29.7), Vector3(17.6, 0.0, 27.6), false, 6454],
]

var crew: KingsCrew
var rows: SouthRows

## [box, how much was in it, whose (an Npc's name) or the post it's on].
var _watched: Array = []
var _look_in := 0.0


func _ready() -> void:
	add_to_group(DialogueBox.ACTION_GROUP)
	for entry: Array in LIFT_GUARDS:
		crew._guard(entry, crew.quarter.transform)
	for entry: Array in SOUTH_GUARDS:
		crew._guard(entry, rows.transform)
	crew._give_talk("F2TollMan", "kings_two_penny", "Penny", "Toll man", "kings_two_lifts", "A King with a tin, a crate and a barrier. He's painted a price on a board for a thing that isn't there, and he's had four customers.")
	crew.quarter.lift_gate.allowed = _may_pick
	crew.quarter.lift_gate.ground = crew.nav_map
	rows.gate.ground = crew.nav_map
	_tenants()


## Once every box is as it was left (FloorTwo).
func settle_boxes() -> void:
	for owned: Array in [
		["ButtonJar", "SouthMarta"], ["ToolChest", "SouthHask"], ["Suitcase", "SouthPia"], ["Bookshelf", "SouthEtta"], ["Bundle", "SouthCobb"],
		["TakenGoods", KingsCrew.SOUTH], ["LiftTollTin", KingsCrew.LIFTS],
	]:
		var home: Node = crew.quarter if owned[1] == KingsCrew.LIFTS else rows
		for node in home.find_children(owned[0] + "Stash*", "Area3D", true, false):
			# (2-32 has a bookshelf too, and nobody.)
			if node.get_parent().name != "Flat2_32":
				_watched.append([node, KingsCrew._count(node as Stash), owned[1]])


func _physics_process(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = LOOK_EVERY
	for entry: Array in _watched:
		var left := KingsCrew._count(entry[0])
		var before: int = entry[1]
		entry[1] = left
		if left < before:
			_taken(entry[2])


func _taken(whose: String) -> void:
	if whose in [KingsCrew.SOUTH, KingsCrew.LIFTS]:
		var witness := crew._seen_by(whose)
		if witness and not witness.is_engaged():
			witness.warn(["That's HELD! That means it's OURS!", "Hand out of the tin. Hand OUT.", "Oi! That's been counted!"].pick_random())
			witness.provoke()
		return
	var person := crew.get_node_or_null(whose) as BoozerPatron
	if person == null or person.global_position.distance_to(crew._player.global_position) > SEES * Crouch.visibility(crew._player):
		return
	person.say(["That's mine. You can see it's mine.", "Go on, then. They take everything else.", "I'm stood right here."].pick_random())
	(crew._player.get("karma") as Karma).record("Stole from %s in front of them" % person.display_name, -4)


## Nobody works on the toll gate's lock with the toll men watching.
func _may_pick() -> bool:
	var witness := crew._seen_by(KingsCrew.LIFTS)
	if witness == null:
		return true
	if not witness.is_engaged():
		witness.warn("That's a LOCK. You PAY, and then I do the lock.")
	return false


func dialogue_action(action: String, player: Node) -> String:
	var karma: Karma = player.get("karma")
	var relations: Relations = player.get("relations")
	match action:
		"lift_toll":
			crew.quarter.lift_gate.open()
		"cobb_fed":
			karma.record("Fed Cobb, who'd run from Floor 3", 4)
		"cobb_told":
			karma.record("Told the Kings where Cobb was hiding", -8)
			relations.change(KingsCrew.FACTION, 6)
		"hask_fuses":
			karma.record("Brought Hask Orlin fuses for the pumps", 3)
	return ""


# --- The tenants -----------------------------------------------------------------------

func _tenants() -> void:
	_tenant({
		"id": "south_marta", "name": "Marta Voss", "role": "Seamstress", "dialogue": "south_marta", "idle": "Idle_Hands_On_Hips",
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"], "top": Color(0.46, 0.5, 0.56), "hair": Color(0.55, 0.5, 0.48), "height": 0.92, "build": 0.9, "gear": [["hair_bun", Color(0.3, 0.27, 0.25)], ["apron", Color(0.34, 0.3, 0.26)]]},
		"face": {"seed": 7101, "race": "caucasian", "age": 0.6}, "voice": {"pitch": 176.0, "vowels": "aei", "rasp": 0.15, "rate": 1.05},
		"examine": "Pins in her collar and red thread on everything. Her eyes go to your seams before they go to your face.",
		"lines": ["Forty rags by Friday. Forty.", "They only ever rip the left shoulder.", "Hold still. Oh. You're not a hem."],
	}, Vector3(18.9, 0.0, 23.75), Vector3(18.6, 0.0, 27.4))
	_tenant({
		"id": "south_hask", "name": "Hask Orlin", "role": "Maintenance", "dialogue": "south_hask", "idle": "Idle_Arms_Crossed",
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "rehmanpolanski_moustache_viking"], "top": Color(0.4, 0.44, 0.5), "hair": Color(1.2, 1.15, 1.1), "height": 0.98, "build": 1.02, "gear": [["satchel", Color(0.3, 0.2, 0.12)]]},
		"face": {"seed": 7112, "race": "african", "age": 0.75}, "voice": {"pitch": 102.0, "vowels": "oae", "rasp": 0.3, "rate": 0.9},
		"examine": "Sixty-odd, with forearms like pipework and half a pencil behind each ear. He tilts his head now and then, listening to something in the wall.",
		"lines": ["Hear that? That's pump two.", "Righty tighty, unless it's ours.", "Forty-one valves on this floor. I've met them all."],
	}, Vector3(10.9, 0.0, 33.0), Vector3(10.4, 0.0, 30.4))
	_tenant({
		"id": "south_pia", "name": "Pia", "role": "Tenant", "dialogue": "south_pia", "idle": "Idle_Hands_Behind",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes02"], "top": Color(0.52, 0.4, 0.28), "hair": Color(0.3, 0.26, 0.24), "height": 0.94, "build": 0.88, "gear": [["headband", Color(0.5, 0.2, 0.14)]]},
		"face": {"seed": 7123, "race": "asian", "age": 0.35}, "voice": {"pitch": 188.0, "vowels": "iea", "rasp": 0.05, "rate": 1.1},
		"examine": "Counting bowls. There are nine people to this room and seven bowls, and she's worked out how to do it.",
		"lines": ["Shoes off! ...Never mind.", "Whose turn on the bed?", "Mind the curtain, there's somebody asleep behind it."],
	}, Vector3(25.9, 0.0, 32.0), Vector3(24.4, 0.0, 30.4))
	_tenant({
		"id": "south_lodger", "role": "Tenant", "seat": 0.46,
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male"], "top": Color(0.5, 0.36, 0.22), "hair": Color(0.4, 0.36, 0.34), "height": 1.0, "build": 0.98},
		"face": {"seed": 7134, "race": "caucasian", "age": 0.4}, "voice": {"pitch": 110.0, "vowels": "aou", "rasp": 0.2, "rate": 0.9},
		"examine": "Off a foundry shift and not all the way back from it. He's holding a spoon as though he's been told he'll need one.",
		"lines": ["Twelve hours. Twelve.", "Is that soup or is that the bowl?", "They had the ceiling down again next door."],
	}, Vector3(23.62, 0.0, 33.0), Vector3(24.8, 0.0, 32.8))
	_tenant({
		"id": "south_etta", "name": "Etta Dray", "role": "Old tenant", "dialogue": "south_etta", "idle": "Idle_Hands_Behind",
		"look": {"outfit": ["male_casualsuit03", "shoes03"], "top": Color(0.44, 0.36, 0.42), "hair": Color(1.5, 1.48, 1.45), "height": 0.9, "build": 0.84, "gear": [["hair_bun", Color(0.56, 0.56, 0.58)], ["spectacles", Color(0.6, 0.45, 0.2)], ["scarf", Color(0.3, 0.36, 0.46)]]},
		"face": {"seed": 7145, "race": "caucasian", "age": 0.95}, "voice": {"pitch": 158.0, "vowels": "eia", "rasp": 0.3, "rate": 0.85},
		"examine": "Very old, very straight, dressed to go out. There's a brass lift dial on the wall behind her with the needle stuck between two and three.",
		"lines": ["He'd have had them running by now.", "Second floor. Haberdashery, he used to say.", "Close the door, there's a draught comes up."],
	}, Vector3(-15.7, 0.0, 24.6), Vector3(-13.6, 0.0, 24.4))
	if not DialogueState.has_flag(TOLD_FLAG):
		_tenant({
			"id": "south_cobb", "name": "Cobb", "role": "Somebody hiding", "dialogue": "south_cobb", "idle": "Idle_Arms_Crossed",
			"look": {"height": 1.05, "build": 1.2, "outfit": ["toigo_fisherman_sweater", "joggers", "trainers"], "top": Color(0.36, 0.34, 0.3), "legs": KingsLook.CHARCOAL, "gear": [["face_rag", Color(0.3, 0.09, 0.07)]]},
			"face": {"seed": 7156, "race": "african", "age": 0.3}, "voice": {"pitch": 88.0, "vowels": "aoe", "rasp": 0.4, "rate": 1.0},
			"examine": "The size of a King, in a jumper that was knitted for somebody who wasn't. There's a rag tied over his shoulder, just where a port would be.",
			"lines": ["That's just the boiler. It's just the boiler.", "Nobody comes down here.", "Eight, nine, ten... no. Eleven. It's eleven."],
		}, Vector3(-2.4, 0.0, 40.3), Vector3(-2.6, 0.0, 36.4))
	for k in 2:
		_tenant({
			"id": "south_waiting_%d" % k, "role": "Tenant", "idle": ["Idle_Check_Watch", "Idle_Arms_Crossed"][k],
			"look": {"outfit": [["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"]][k], "top": [Color(0.3, 0.38, 0.34), Color(0.56, 0.44, 0.4)][k], "hair": Color(0.4, 0.3, 0.24), "height": 0.96 + 0.05 * k, "build": 0.9},
			"face": {"seed": 7167 + k * 11, "age": 0.3 + 0.3 * k}, "voice": {"pitch": 126.0 + 40.0 * k, "vowels": "aei", "rasp": 0.1, "rate": 1.0},
			"examine": "Standing in the hall because it's quieter than their room.",
			"lines": [["Is it Friday?", "Don't look at him. Just walk.", "Sabo's got potatoes."], ["They had my door for firewood.", "It was quiet last night. I didn't like it.", "He says it's not rent, it's respect."]][k],
		}, [Vector3(21.6, 0.0, 28.6), Vector3(20.7, 0.0, 28.9)][k], [Vector3(20.7, 0.0, 28.9), Vector3(21.6, 0.0, 28.6)][k])


## `at` and `toward` in SouthRows' space.
func _tenant(spec: Dictionary, at: Vector3, toward: Vector3) -> BoozerPatron:
	spec["faction"] = "heights_dwellers"
	var into := crew.quarter.transform.affine_inverse() * rows.transform
	return crew._person(spec, into * at, into * toward)

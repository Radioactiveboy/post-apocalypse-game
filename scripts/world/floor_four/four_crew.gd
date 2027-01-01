class_name FourCrew
extends Node3D
## Whoever's still living on Floor 4 (FloorFour). Most are Jakob's Boyz who
## aren't on the line downstairs: stoking, cooking, sleeping, and sat by the
## weld with an ear to it. Nan Tallow's the oldest of them, and hasn't forgotten
## who's on the other side. And there's Wick, who is on the other side.

const GROUP := "four_crew"
const BOYZ := WarFighter.BOYZ
const REMARK_GAP := Vector2(6.0, 13.0)
const REMARK_RANGE := 11.0
const FAR := 48.0
const IDLE_LINES: Array = ["Keep your voice down by the plate.", "Warm, though, isn't it?", "He's on three. We're resting. It's a rota.", "Did you hear... no. Nor did I.", "Number one's never been out. Not once. Ask anybody.", "You get used to the knocking. You don't, but you say it."]

var floor_four: FloorFour
var people: Array[BoozerPatron] = []

var _player: Node3D
var _remark_in := 6.0
var _look_in := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	var north := floor_four.north
	_person(north, {
		"id": "four_tallow", "name": "Nan Tallow", "role": "Mechanicator", "dialogue": "four_tallow", "idle": "Idle_Old",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes02"], "top": Color(0.42, 0.34, 0.4), "legs": Color(0.3, 0.3, 0.3), "hair": Color(1.5, 1.5, 1.48), "height": 0.88, "build": 0.86, "gear": [["hair_bun", Color(0.58, 0.58, 0.6)], ["scarf", BoyzLook.VERDIGRIS], ["apron", Color(0.3, 0.26, 0.2)]]},
		"face": {"seed": 7501, "race": "caucasian", "age": 0.98}, "voice": {"pitch": 166.0, "vowels": "eao", "rasp": 0.3, "rate": 0.85},
		"examine": "Eighty if she's a day, in a good jumper and a works apron. There's a clean cup in front of the other chair. One ear's redder than the other, and there's a ring of rust on it, from the plate.",
		"lines": ["Mind his chair, love.", "Ten past. It's always about ten past.", "That's not him. He knocks softer."],
	}, Vector3(20.1, 0.0, 27.2), Vector3(19.4, 0.0, 29.0))
	_person(north, {
		"id": "four_peg", "name": "Peg", "role": "Minds the plate", "dialogue": "four_peg", "idle": "Idle_Arms_Crossed",
		"look": BoyzLook.boy(5, {"height": 0.93, "hair": Color(0.6, 0.3, 0.14)}), "face": {"seed": 7511, "race": "african", "age": 0.18}, "voice": {"pitch": 176.0, "vowels": "eia", "rasp": 0.15, "rate": 1.15},
		"examine": "Seventeen, maybe. She's got a bar across her knees as long as she is, and she's cut a cushion to go between her back and the door. She jumps when you cough.",
		"lines": ["Shh. No. Nothing.", "I can tell which one it is by the feet.", "I said I'd wait. So I'm waiting."],
	}, Vector3(17.5, 0.0, 44.3), Vector3(16.2, 0.0, 42.0))
	_person(north, {
		"id": "four_hobb", "name": "Hobb", "role": "Stoker", "dialogue": "four_hobb", "idle": "Warm_Hands",
		"look": BoyzLook.boy(1), "face": {"seed": 7521, "race": "caucasian", "age": 0.6}, "voice": {"pitch": 78.0, "vowels": "oau", "rasp": 0.5, "rate": 0.85},
		"examine": "Shoulders like a pair of sacks, and no eyebrows. He's talking to the boiler. He stops when he sees you, and then he says \"excuse me\" to it.",
		"lines": ["She's pulling well tonight.", "Never been out. Not one night.", "More coal goes out of here than comes in. I've stopped counting. It's only a shovel."],
	}, Vector3(22.4, 0.0, 35.1), Vector3(21.4, 0.0, 37.0))
	_person(north, {
		"id": "four_cook", "name": "Ladle", "role": "Cook", "dialogue": "four_cook", "idle": "Cook_Stir",
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short", "wdg_scruffy_beard"], "top": BoyzLook.CANVAS, "hair": Color(0.3, 0.2, 0.14), "height": 0.98, "build": 1.14, "gear": [["apron", Color(0.5, 0.46, 0.38)], ["beanie", BoyzLook.DARK_GREEN], ["goggles", Color(0.35, 0.8, 0.6)]]},
		"face": {"seed": 7531, "race": "asian", "age": 0.5}, "voice": {"pitch": 104.0, "vowels": "aoe", "rasp": 0.3, "rate": 1.0},
		"examine": "Stirring something grey with a length of copper pipe. Every so often he tastes it, thinks, and adds a bolt.",
		"lines": ["It's stew. Don't ask it questions.", "There's always two bowls come back empty I never filled.", "Eat it while it's moving."],
	}, Vector3(-2.0, 0.0, 30.2), Vector3(-3.0, 0.0, 30.2))
	_person(north, {
		"id": "four_dials", "name": "Ines Vold", "role": "On the dials", "dialogue": "four_dials", "idle": "Idle_Wait",
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": BoyzLook.ISSUE, "hair": Color(0.14, 0.1, 0.1), "height": 0.96, "build": 0.9, "gear": [["weld_mask_up", Color(0.75, 0.95, 0.88)], ["tool_belt", Color.WHITE]]},
		"face": {"seed": 7541, "race": "asian", "age": 0.45}, "voice": {"pitch": 150.0, "vowels": "eai", "rasp": 0.1, "rate": 1.05},
		"examine": "She's got a pencil behind each ear and hasn't blinked since you came in. She's watching a needle that's lying on its back.",
		"lines": ["Heat, nominal. Light... don't ask.", "Forty-one out of forty-one. It still counts them.", "That needle moved. It did."],
	}, Vector3(11.6, 0.0, 35.0), Vector3(12.8, 0.0, 34.6))
	# The rest of them, off shift.
	_resting("four_boy_0", 0, "Lean_Wall", Vector3(3.9, 0.0, 24.6), Vector3(0.0, 0.0, 24.6))
	_resting("four_boy_1", 3, "Idle_Arms_Crossed", Vector3(-7.0, 0.0, 26.6), Vector3(-8.0, 0.0, 25.2))
	_resting("four_boy_2", 6, "", Vector3(3.5, 0.0, 29.4), Vector3(2.5, 0.0, 29.1), 0.46)
	_resting("four_boy_3", 2, "", Vector3(3.5, 0.0, 26.0), Vector3(2.5, 0.0, 26.1), 0.46)
	_resting("four_boy_4", 7, "", Vector3(16.3, 0.0, 31.25), Vector3(16.3, 0.0, 34.0), 0.46)
	_resting("four_boy_5", 4, "Idle_Hands_On_Hips", Vector3(-15.2, 0.0, 19.9), Vector3(-10.0, 0.0, 19.2), -1.0, floor_four.west)
	# In bed: under the blankets, so they're only lumps, and one of them snores.
	for k in 3:
		var bunk: Array = BoyzQuarter.BUNKS[[2, 7, 4][k]]
		var batch := MeshBatch.new()
		PlantKit.sleeper(batch, Transform3D(Basis(Vector3.UP, deg_to_rad(float(bunk[2]))), Vector3(bunk[0], 0.5, bunk[1])), BoyzFront.BLANKETS[k])
		batch.build(north.room_root(north.index_of("Bunks")), "Asleep%d" % k, false)
	PlantKit.loop(north, "sleepers_loop", Vector3(-9.0, 0.9, 31.0), -9.0, 3.0, 16.0).play()
	_person(floor_four.south, {
		"id": "four_wick", "name": "Wick", "role": "Stayed behind", "dialogue": "four_wick", "idle": "Idle_Look_Around", "faction": "heights_dwellers",
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(0.3, 0.26, 0.34), "legs": Color(0.2, 0.2, 0.22), "hair": Color(0.9, 0.86, 0.8), "height": 0.95, "build": 0.84, "gear": [["scarf", Color(0.5, 0.2, 0.14)], ["beanie", Color(0.24, 0.24, 0.28)]]},
		"face": {"seed": 7551, "race": "caucasian", "age": 0.7}, "voice": {"pitch": 128.0, "vowels": "iea", "rasp": 0.55, "rate": 0.8},
		"examine": "Thin as a coat hanger, in three pairs of socks and no shoes. They haven't said anything above a whisper in so long that their mouth makes the shape of the word first.",
		"lines": ["(Whispering.) Sit. Carpet.", "(Whispering.) Thirty-eight, thirty-nine, forty. Where's forty-one?", "(Whispering.) Socks. You want socks."],
	}, SouthDeck.WICK, Vector3(-13.6, 0.0, 31.0))


func _resting(id: String, k: int, idle: String, spot: Vector3, toward: Vector3, seat := -1.0, on: RoomGrid = null) -> void:
	_person(on if on else floor_four.north, {
		"id": id, "role": "Jakob's Boy", "idle": idle, "seat": seat, "look": BoyzLook.boy(k), "face": {"seed": 7300 + k * 13, "race": BoyzLook.RACES[k % 3], "age": 0.3 + 0.07 * k},
		"voice": {"pitch": 100.0 + k * 9 % 40, "vowels": ["eia", "aou"][k % 2], "rasp": 0.35, "rate": 1.1},
		"examine": "One of Jakob's Boyz, off shift. Mask pushed up, boots off, and sat where they can see the plate." if seat > 0.0 else "One of Jakob's Boyz, at home. It suits them. They look like people who know how a kettle works.",
		"lines": IDLE_LINES,
	}, spot, toward)


## As WarCrew's.
func _person(front: RoomGrid, spec: Dictionary, spot: Vector3, toward: Vector3) -> BoozerPatron:
	var person := BoozerPatron.new()
	person.name = String(spec["id"]).to_pascal_case()
	person.npc_id = spec["id"]
	person.display_name = spec.get("name", spec["role"])
	person.role = spec["role"]
	person.faction = spec.get("faction", BOYZ)
	person.dialogue_id = spec.get("dialogue", "")
	person.idle = spec.get("idle", "Idle") if spec.get("idle", "") != "" else "Idle"
	person.voice = spec.get("voice", {})
	person.examine = spec.get("examine", "")
	person.lines = spec.get("lines", [])
	person.seat = spec.get("seat", -1.0)
	var look: Dictionary = spec["look"]
	look["face"] = NpcCast.face_for(spec.get("face", {}))
	person.look = look
	person.anchored = true
	person.position = front.transform * spot
	person.home_look = front.transform * toward
	add_child(person)
	person.settle()
	people.append(person)
	return person


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.3
		for person in people:
			var near := person.global_position.distance_to(_player.global_position) < FAR
			if person.visible != near:
				person.visible = near
				person.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
	_remark_in -= delta
	if _remark_in <= 0.0 and not _player.get("input_locked"):
		_remark_in = randf_range(REMARK_GAP.x, REMARK_GAP.y)
		var close := people.filter(func(person: BoozerPatron) -> bool: return person.global_position.distance_to(_player.global_position) < REMARK_RANGE)
		close.shuffle()
		for person: BoozerPatron in close:
			if person.remark():
				return

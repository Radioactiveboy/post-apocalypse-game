class_name FourCrew
extends Node3D
## Whoever's still living on Floor 4 (FloorFour). Most are Jakob's Boyz who
## aren't on the line downstairs: stoking, cooking, sleeping, and sat by the
## weld with an ear to it. Nan Tallow's the oldest of them, and hasn't forgotten
## who's on the other side. And there's Wick, who is on the other side.
##
## They've a day to get through (FourRoutine): work, meals, cards, a wash, and
## bed in shifts. Once you've cleared the air, and again once there's a lift,
## they've something to say to you about it: each of them as you pass, and all
## of them round the table in the mess the first time you come in (welcome()).

const GROUP := "four_crew"
const BOYZ := WarFighter.BOYZ
const REMARK_GAP := Vector2(6.0, 13.0)
const REMARK_RANGE := 11.0
const FAR := 48.0
const IDLE_LINES: Array = ["Keep your voice down by the plate.", "Warm, though, isn't it?", "He only went down to find a doctor. Listen to it now.", "Did you hear... no. Nor did I.", "Number one's never been out. Not once. Ask anybody.", "Whoever stopped that fan knew how."]
## The same people, with nothing behind the plate any more, and then with a lift.
const QUIET_LINES: Array = ["You can talk, you know. Out loud. I keep forgetting.", "I slept. All the way through. I woke up because I'd slept.", "We start cutting the weld tomorrow. Properly. With everybody's names.", "It smells of nothing in here. Have you noticed? Nothing at all.", "I put my boots on the floor last night. Just dropped them. Nobody said a word."]
const LIFT_LINES: Array = ["Ground to four in a minute. My knees have written you a letter.", "I rode it down, and I rode it up. I didn't want anything.", "Listen. That's her going past. That's OURS, that noise.", "There's people coming up to say hello. Nobody's come up to say hello in years.", "Jakob sent word up. He says well done. He's not said that before, we had to check."]
## What they say as you go by: [once the air's clear, once you've told Nan, once the lift's going].
const GREETINGS := {
	"": [
		["That was you, wasn't it? You did the fan.", "We heard it stop. All of it. ...Thank you.", "You went in there. On your own. You're not even one of ours."],
		["That's the one who went in. Shift up, let them sit down.", "Whatever you want, if we've got it, it's yours.", "First night I've slept. That's you, that is.", "You're one of ours now. You don't get a say in it."],
		["There they are! You fixed the LIFT!", "You ever need anything fixing, you don't pay. You hear? Ever.", "My mum's on the ground floor. I had my tea with her. Because of you.", "Three days ago I was waiting to die up here. Now I'm waiting for a lift."],
	],
	"four_hobb": [
		["I stopped shovelling, to listen. I've never stopped before. She didn't mind."],
		["Number one says thank you. She does. She's drawing better than she has in years.", "There's nobody keeping time with me now. I miss it, and I'm glad."],
		["You gave the girl her lift back, and my old lady her air. Stand there. Get warm. As long as you like."],
	],
	"four_cook": [
		["You. Sit. Eat. I don't know what else to do for anybody."],
		["I only cooked for the ones who are here tonight. First time. ...And there's a bowl for you. There'll always be a bowl for you.", "Nobody licked the bowls. I sat up to see."],
		["I've had a delivery. By LIFT. There's an onion. A whole one. You're having some."],
	],
	"four_dials": [
		["AIR says OK. Go and see Nan first."],
		["Every needle's stood up. I walked along and looked at them all. That's you."],
		["Look at that. Look at it! Car one, in service. I've drawn a box round it."],
	],
	"four_tallow": [
		["Come and sit down, love. You'd better tell me."],
		["There you are. Have you eaten? You've done enough for one lifetime, you can eat.", "I told Em about you. I tell him most things."],
		["I went down to the ground in it. I'd my good coat on. I held the rail the whole way, and I thought, he'd have loved this."],
	],
	"four_peg": [
		["I didn't open it. But you came back. You knocked, and it was you."],
		["I found Corrie. I sat with her a bit. ...Thank you for making it so I could.", "I'm not the door any more. I don't know what I am. I'm having a think."],
		["I've been up and down it nine times. Ines says I can have a job on it. On the LIFT."],
	],
}
## And round the table: [who, what], in turn. Whoever's there.
const TOASTS := {
	"done": [["four_cook", "Quiet! Everybody. They're here."], ["four_hobb", "To the night crew."], ["four_boy_1", "To the night crew."], ["four_peg", "...And whoever goes in when nobody else will."], ["four_boy_2", "You've a seat at this table. That's yours. Nobody sits in it."]],
	"lift": [["four_cook", "Here they come! Cups! CUPS!"], ["four_boy_1", "Somebody mended the lift!"], ["four_hobb", "And the air, before that. Don't forget the air."], ["four_peg", "To going DOWN!"], ["four_boy_2", "And coming back up again!"]],
}
const TOAST_GAP := 2.6
const TOASTING: Array = ["four_cook", "four_hobb", "four_peg", "four_boy_1", "four_boy_2", "four_boy_3", "four_boy_4", "four_boy_5", "four_boy_0"]
const GREET_RANGE := 4.2
const GREET_GAP := 7.0
## Before the same one says anything about it again.
const GREET_AGAIN := 150.0

var floor_four: FloorFour
var people: Array[BoozerPatron] = []

var _player: Node3D
var _remark_in := 6.0
var _look_in := 0.0
var _clock: HiveClock
var _routines: Array[FourRoutine] = []
var _greet_in := 2.0
var _greeted: Dictionary[BoozerPatron, float] = {}
## "done" or "lift" while they're gathered for you, and how long it's been going
## (below 0 till you walk in).
var _toast := ""
var _toast_time := -1.0
var _toast_next := 0


func _ready() -> void:
	add_to_group(GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	var north := floor_four.north
	_person(north, {
		"id": "four_tallow", "name": "Nan Tallow", "role": "Mechanicator", "dialogue": "four_tallow", "idle": "Idle_Old",
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes02"], "top": Color(0.42, 0.34, 0.4), "legs": Color(0.3, 0.3, 0.3), "hair": Color(1.5, 1.5, 1.48), "height": 0.88, "build": 0.86, "gear": [["hair_bun", Color(0.58, 0.58, 0.6)], ["scarf", BoyzLook.VERDIGRIS], ["apron", Color(0.3, 0.26, 0.2)]]},
		"face": {"seed": 7501, "race": "caucasian", "age": 0.98}, "voice": {"pitch": 166.0, "vowels": "eao", "rasp": 0.3, "rate": 0.85},
		"examine": "Eighty if she's a day, in a good jumper and a works apron. There's a clean cup in front of the other chair. One ear's redder than the other, and there's a ring of rust on it, from the plate.",
		"lines": ["Mind his chair, love.", "He'd only gone for a lie down.", "I've not forgotten one of them. Not one."],
	}, Vector3(20.1, 0.0, 27.2), Vector3(19.4, 0.0, 29.0))
	_person(north, {
		"id": "four_peg", "name": "Peg", "role": "Minds the plate", "dialogue": "four_peg", "idle": "Idle_Arms_Crossed",
		"look": BoyzLook.boy(5, {"height": 0.93, "hair": Color(0.6, 0.3, 0.14)}), "face": {"seed": 7511, "race": "african", "age": 0.18}, "voice": {"pitch": 176.0, "vowels": "eia", "rasp": 0.15, "rate": 1.15},
		"examine": "Seventeen, maybe. She's got a bar across her knees as long as she is, and she's cut a cushion to go between her back and the door. She jumps when you cough.",
		"lines": ["Shh. No. Nothing.", "I can tell how many it is by the hands.", "I said I'd wait. So I'm waiting."],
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
		"lines": ["It's stew. Don't ask it questions.", "I've made too much again. I keep cooking for all of them, as if they'll walk in.", "Eat it while it's moving."],
	}, Vector3(-2.0, 0.0, 30.2), Vector3(-3.0, 0.0, 30.2))
	_person(north, {
		"id": "four_dials", "name": "Ines Vold", "role": "On the dials", "dialogue": "four_dials", "idle": "Idle_Wait",
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": BoyzLook.ISSUE, "hair": Color(0.14, 0.1, 0.1), "height": 0.96, "build": 0.9, "gear": [["weld_mask_up", Color(0.75, 0.95, 0.88)], ["tool_belt", Color.WHITE]]},
		"face": {"seed": 7541, "race": "asian", "age": 0.45}, "voice": {"pitch": 150.0, "vowels": "eai", "rasp": 0.1, "rate": 1.05},
		"examine": "She's got a pencil behind each ear and hasn't blinked since you came in. She's watching a needle that's lying on its back.",
		"lines": ["Heat, nominal. Light... don't ask.", "All three cars. Same minute. Faults don't keep time.", "That needle moved. It did."],
	}, Vector3(11.6, 0.0, 35.0), Vector3(12.8, 0.0, 34.6))
	# The rest of them, off shift.
	for k in 6:
		_resting("four_boy_%d" % k, [0, 3, 6, 2, 7, 4][k], ["Lean_Wall", "Idle_Arms_Crossed", "", "Idle_Pockets", "", "Idle_Hands_On_Hips"][k])
	# There's always somebody under the blankets, and this one snores.
	var bunk: Array = BoyzQuarter.BUNKS[3]
	var batch := MeshBatch.new()
	PlantKit.sleeper(batch, Transform3D(Basis(Vector3.UP, deg_to_rad(float(bunk[2]))), Vector3(bunk[0], 0.5, bunk[1])), BoyzFront.BLANKETS[2])
	batch.build(north.room_root(north.index_of("Bunks")), "Asleep", false)
	PlantKit.loop(north, "sleepers_loop", Vector3(-9.0, 0.9, 31.0), -9.0, 3.0, 16.0).play()
	_person(floor_four.south, {
		"id": "four_wick", "name": "Wick", "role": "Stayed behind", "dialogue": "four_wick", "idle": "Idle_Look_Around", "faction": "heights_dwellers",
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(0.3, 0.26, 0.34), "legs": Color(0.2, 0.2, 0.22), "hair": Color(0.9, 0.86, 0.8), "height": 0.95, "build": 0.84, "gear": [["scarf", Color(0.5, 0.2, 0.14)], ["beanie", Color(0.24, 0.24, 0.28)]]},
		"face": {"seed": 7551, "race": "caucasian", "age": 0.7}, "voice": {"pitch": 128.0, "vowels": "iea", "rasp": 0.55, "rate": 0.8},
		"examine": "Thin as a coat hanger, in three pairs of socks and no shoes. They haven't said anything above a whisper in so long that their mouth makes the shape of the word first.",
		"lines": ["(Whispering.) Sit. Carpet.", "(Whispering.) One on the ceiling. One on the ceiling. One on the ceiling.", "(Whispering.) Socks. You want socks."],
	}, SouthDeck.WICK, Vector3(-13.6, 0.0, 31.0))


func _resting(id: String, k: int, idle: String) -> void:
	_person(floor_four.north, {
		"id": id, "role": "Jakob's Boy", "idle": idle, "look": BoyzLook.boy(k), "face": {"seed": 7300 + k * 13, "race": BoyzLook.RACES[k % 3], "age": 0.3 + 0.07 * k},
		"voice": {"pitch": 100.0 + k * 9 % 40, "vowels": ["eia", "aou"][k % 2], "rasp": 0.35, "rate": 1.1},
		"examine": "One of Jakob's Boyz, at home. It suits them. They look like people who know how a kettle works.",
		"lines": IDLE_LINES,
	}, Vector3(0.4, 0.0, 30.0), Vector3(0.4, 0.0, 24.0))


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
	person.anchored = not FourRoutine.has_plan(spec["id"])
	person.position = front.transform * spot
	person.home_look = front.transform * toward
	add_child(person)
	person.settle()
	people.append(person)
	if not person.anchored:
		var routine := FourRoutine.new()
		routine.name = "%sDay" % person.name
		routine.person = person
		routine.crew = self
		add_child(routine)
		_routines.append(routine)
	return person


## Everybody where they'd be at this hour. Once the floor's been baked.
func begin() -> void:
	_clock = HiveClock.find(get_tree())
	for routine in _routines:
		routine.person.agent.set_navigation_map(floor_four.watch.nav_map())
	_call_together()
	for routine in _routines:
		routine.begin(hour())


func hour() -> float:
	return _clock.hour if _clock else 17.0


func routine_of(id: String) -> FourRoutine:
	for routine in _routines:
		if routine.person.npc_id == id:
			return routine
	return null


## Nobody else is there, or on their way.
func is_free(place: String, who: FourRoutine) -> bool:
	return _routines.all(func(other: FourRoutine) -> bool: return other == who or other.place != place)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.3
		for person in people:
			var near := _is_near(person)
			var routine := routine_of(person.npc_id)
			var shown := near and not (routine and routine.is_tucked_in())
			if person.visible != shown:
				person.visible = shown
			var mode := Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
			if person.process_mode != mode:
				person.process_mode = mode
		if _toast == "":
			_call_together()
	for routine in _routines:
		routine.tick(delta, hour(), _is_near(routine.person))
	if _toast != "":
		_raise_a_cup(delta)
		return
	_greet_in -= delta
	if _greet_in <= 0.0 and not _player.get("input_locked"):
		_greet_in = GREET_GAP if _greet() else 0.5
	_remark_in -= delta
	if _remark_in <= 0.0 and not _player.get("input_locked"):
		_remark_in = randf_range(REMARK_GAP.x, REMARK_GAP.y)
		var close := people.filter(func(person: BoozerPatron) -> bool: return person.is_visible_in_tree() and person.global_position.distance_to(_player.global_position) < REMARK_RANGE)
		close.shuffle()
		for person: BoozerPatron in close:
			if person.lines == IDLE_LINES and how_it_stands() > 0:
				person.lines = LIFT_LINES if how_it_stands() == 3 else QUIET_LINES
			if person.remark():
				return


func _is_near(person: Node3D) -> bool:
	return person.global_position.distance_to(_player.global_position) < FAR


# --- What they think of you ----------------------------------------------------------------

## 0 before you've done anything, 1 once the air's clear, 2 once you've told
## Nan Tallow and Ines, 3 once there's a lift.
static func how_it_stands() -> int:
	if DialogueState.has_flag(LiftStops.RUNNING):
		return 3
	if DialogueState.has_flag("four_done"):
		return 2
	return 1 if DialogueState.has_flag("four_air") else 0


## Whoever you're walking past stops and says so.
func _greet() -> bool:
	var stands := how_it_stands()
	if stands == 0:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	for routine in _routines:
		var person := routine.person
		if not person.is_visible_in_tree() or not routine.can_greet() or person.global_position.distance_to(_player.global_position) > GREET_RANGE or now - _greeted.get(person, -INF) < GREET_AGAIN:
			continue
		var ray := PhysicsRayQueryParameters3D.create(_player.global_position + Vector3.UP * 1.5, person.global_position + Vector3.UP * 1.3, 1, [(_player as CollisionObject3D).get_rid(), person.get_rid()])
		if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			continue
		_greeted[person] = now
		routine.greet(_player, ((GREETINGS.get(person.npc_id, GREETINGS[""]) as Array)[stands - 1] as Array).pick_random())
		return true
	return false


## Something to drink to, and they've not done it yet: everybody to the mess.
func _call_together() -> void:
	var stands := how_it_stands()
	if stands == 3 and not DialogueState.has_flag("four_cheered_lift"):
		_toast = "lift"
	elif stands == 2 and not DialogueState.has_flag("four_cheered"):
		_toast = "done"
	else:
		return
	_toast_time = -1.0
	_toast_next = 0
	for k in 6:
		routine_of(TOASTING[k]).called = "toast_%d" % (k + 1)


## Once you're in the mess and so are they.
func _raise_a_cup(delta: float) -> void:
	var guests := _routines.filter(func(routine: FourRoutine) -> bool: return routine.called != "")
	if _toast_time < 0.0:
		var at := floor_four.north.to_local(_player.global_position)
		if not Rect2(-3.6, 21.0, 8.0, 15.0).has_point(Vector2(at.x, at.z)) or absf(at.y) > 2.0 or _player.get("input_locked"):
			return
		if guests.filter(func(routine: FourRoutine) -> bool: return routine.state == FourRoutine.State.THERE and routine.place == routine.called).size() < 4:
			return
		_toast_time = 0.0
		DialogueState.set_flag("four_cheered")
		if _toast == "lift":
			DialogueState.set_flag("four_cheered_lift")
	_toast_time += delta
	for routine: FourRoutine in guests:
		if routine.state == FourRoutine.State.THERE:
			routine.person.face(_player.global_position)
	var lines: Array = TOASTS[_toast]
	if _toast_next < lines.size() and _toast_time >= _toast_next * TOAST_GAP:
		var line: Array = lines[_toast_next]
		routine_of(line[0]).person.say(line[1])
		if _toast_next == 1:
			for k in guests.size():
				var person := (guests[k] as FourRoutine).person
				if (guests[k] as FourRoutine).state == FourRoutine.State.THERE:
					get_tree().create_timer(0.12 * k, false).timeout.connect(person.drink_to.bind("draft", TOAST_GAP * 2.5))
		_toast_next += 1
	if _toast_time > TOAST_GAP * lines.size() + 4.5:
		_toast = ""
		for routine: FourRoutine in guests:
			routine.called = ""
			_greeted[routine.person] = Time.get_ticks_msec() / 1000.0

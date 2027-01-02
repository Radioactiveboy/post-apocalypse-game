extends SceneTree
## Takes the pictures behind the choices that weigh on you (ChoiceBackdrop):
## goes to the place in the real game, puts people where they'd be if you'd
## done it, lights them and saves assets/ui/choices/<quest>_<option>.jpg.
## Needs a real renderer:
##
##     godot --path . --script res://tools/ui/choice_shots.gd --fixed-fps 60 --rendering-method gl_compatibility -- [only=motor_room_heating,...] [out=/tmp/choices]
##
## Each is a function below, by area. Import the project again afterwards.

const PEACE := ["four_done", "motor_asked", "pell_told", "three_war_over", "proof_given"]
const SIZE := Vector2i(1600, 900)

var _only: PackedStringArray = []
var _out := "res://assets/ui/choices"
var _camera: Camera3D
var _player: CharacterBody3D
## What's been put in for the picture being taken.
var _set: Node3D
var _dark: Array = []
var _empty: Array = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	root.size = SIZE
	_run.call_deferred()


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	for shot: Array in [
		["motor_room_heating", "megablock", _heating],
		["motor_room_kings_lab", FloorTwo.AREA, _kings_lab, [LiftStops.RUNNING, LiftPower.PREFIX + LiftPower.LAB]],
		["motor_room_floor_six", FloorTwo.AREA, _floor_six],
		["shaft_seven_cover", FloorTwo.AREA, _crew_home],
		["shaft_seven_report", DagboreDepot.AREA, _crew_taken],
		["number_two_ladle_keep", FoundryFloor.AREA, _tally_burnt],
		["number_two_ladle_hand", FloorTwo.AREA, _the_bill],
		["who_signed_jakob", FloorThree.AREA, _one_kettle.bind(0), PEACE],
		["who_signed_tannis", FloorThree.AREA, _one_kettle.bind(1), PEACE],
		["who_signed_nan", FloorFour.AREA, _portrait.bind("four_tallow", 0.9, Color(1.0, 0.72, 0.42)), ["four_done", "jakob_dead"]],
		["who_signed_king", FloorTwo.AREA, _portrait.bind("kings_king", 1.5, Color(1.0, 0.7, 0.4))],
		["who_signed_fude", "megablock", _front_page],
		["who_signed_seto", "megablock", _portrait.bind("seto", -0.9, Color(0.9, 0.95, 1.0))],
		["who_signed_ashgrove", "megablock", _ashgrove],
	]:
		if not _only.is_empty() and not shot[0] in _only:
			continue
		await _begin(shot[1], shot[3] if shot.size() > 3 else [])
		await (shot[2] as Callable).call()
		await _take(shot[0])
	quit()


# --- The pictures ----------------------------------------------------------------------

## No heating: everybody who could walk has come down to where it used to be warm.
func _heating() -> void:
	_hour(23.4)
	var around := func(degrees: float, far: float) -> Vector3: return Vector3(cos(deg_to_rad(degrees)) * far, 0.05, sin(deg_to_rad(degrees)) * far)
	_person(1, around.call(66.0, 7.1), around.call(66.0, 20.0), "sit_ground")
	_person(2, around.call(75.0, 7.0), around.call(70.0, 20.0), "sit_ground")
	_person(3, around.call(98.0, 7.2), around.call(98.0, 20.0), "sit_ground")
	_person(4, around.call(108.0, 7.7), around.call(86.0, 8.9), "warm_rub")
	_person(5, around.call(54.0, 8.2), around.call(86.0, 8.9), "warm_blow")
	# One who didn't get up, and somebody with them.
	var body := FallenThing.new()
	body.restore({"kind": "cold_ada", "position": around.call(87.0, 8.5) * Vector3(1.0, 0.0, 1.0), "facing": 1.2, "contents": {}, "worn": Equipment.new().save_state(), "searched": false})
	_set.add_child(body)
	_person(6, around.call(83.0, 7.75), around.call(85.0, 8.9), "kneel")
	_light(around.call(84.0, 9.6) + Vector3(0.4, 2.9, 0.6), Color(0.6, 0.78, 1.0), 6.0, 8.0)
	_light(around.call(108.0, 9.4) + Vector3(0.0, 2.4, 1.0), Color(0.5, 0.68, 1.0), 4.0, 7.0)
	_light(around.call(60.0, 9.4) + Vector3(0.0, 2.4, 1.0), Color(0.5, 0.68, 1.0), 4.0, 7.0)
	_look(around.call(83.0, 13.0) + Vector3(0.0, 1.75, 0.0), Vector3(0.0, -0.9, 0.0), 54.0)


## The Kings' stills with nothing under them, and the Kings finding out.
func _kings_lab() -> void:
	var q := (current_scene.find_child("Lab1", true, false) as Node3D).get_parent().get_parent() as Node3D
	_lights_out(q.to_global(Vector3(-0.6, 1.0, 30.0)), 30.0, 0.12)
	var spots: Array = [[Vector3(-3.2, 0.05, 31.2), Vector3(-5.6, 0.0, 31.6), "argue"], [Vector3(-2.0, 0.05, 32.4), Vector3(-5.6, 0.0, 32.2), "crouch"], [Vector3(-4.3, 0.05, 33.6), Vector3(-2.6, 0.0, 31.6), "explain"], [Vector3(-0.9, 0.05, 30.4), Vector3(-4.0, 0.0, 32.0), ""]]
	for k in spots.size():
		_dressed(KingsLook.gym(k, {"height": 1.03 + 0.02 * k, "build": 1.18 + 0.04 * k}, false), q.to_global(spots[k][0]), q.to_global(spots[k][1]), spots[k][2])
	_light(q.to_global(Vector3(-2.9, 0.45, 32.2)), Color(1.0, 0.8, 0.55), 1.7, 5.0)
	_light(q.to_global(Vector3(-5.0, 2.6, 29.6)), Color(0.5, 0.66, 0.9), 2.2, 9.0)
	_look(q.to_global(Vector3(0.9, 1.45, 35.6)), q.to_global(Vector3(-4.6, 1.5, 30.6)), 56.0)


## A landing on Floor 6, or near enough: bolted doors, and candles.
func _floor_six() -> void:
	var q := current_scene.find_child("South", true, false) as Node3D
	_lights_out(q.to_global(Vector3(14.0, 1.0, 28.9)), 40.0, 0.06)
	_clear_out(q.to_global(Vector3(14.0, 1.0, 28.9)), 26.0)
	_signs_off(q)
	for spot: Array in [[3, Vector3(11.4, 0.05, 29.75), Vector3(11.5, 0.0, 31.5), "argue"], [0, Vector3(9.9, 0.05, 29.5), Vector3(7.0, 0.0, 28.4), ""], [2, Vector3(13.0, 0.05, 27.9), Vector3(12.6, 0.0, 30.0), "sit_ground"], [5, Vector3(14.6, 0.05, 27.9), Vector3(14.0, 0.0, 30.0), "sit_ground"], [4, Vector3(16.2, 0.05, 29.6), Vector3(12.0, 0.0, 28.6), ""], [6, Vector3(18.6, 0.05, 28.4), Vector3(12.0, 0.0, 28.6), ""]]:
		_person(spot[0], q.to_global(spot[1]), q.to_global(spot[2]), spot[3])
	for at: Vector3 in [Vector3(10.6, 0.0, 28.2), Vector3(13.8, 0.0, 28.5), Vector3(17.4, 0.0, 29.0)]:
		_candle(q.to_global(at))
	_light(q.to_global(Vector3(9.0, 2.5, 28.4)), Color(0.45, 0.6, 1.0), 0.9, 6.0)
	_light(q.to_global(Vector3(16.0, 2.5, 28.9)), Color(0.45, 0.6, 1.0), 0.8, 8.0)
	_look(q.to_global(Vector3(6.6, 1.35, 28.7)), q.to_global(Vector3(14.0, 1.0, 28.9)), 54.0)


## Brannick's crew, back at their own doors.
func _crew_home() -> void:
	var q := current_scene.find_child("South", true, false) as Node3D
	var middle := q.to_global(Vector3(14.0, 1.0, 28.9))
	_lights_out(middle, 26.0, 0.6)
	_clear_out(middle, 26.0)
	_signs_off(q)
	for spot: Array in [[0, Vector3(10.6, 0.05, 28.6), Vector3(9.2, 0.0, 29.0), "talk"], [1, Vector3(12.3, 0.05, 29.6), Vector3(10.6, 0.0, 31.0), ""], [2, Vector3(13.6, 0.05, 28.2), Vector3(9.0, 0.0, 28.8), ""]]:
		_dressed(_crewman(spot[0]), q.to_global(spot[1]), q.to_global(spot[2]), spot[3])
	_person(0, q.to_global(Vector3(9.4, 0.05, 29.1)), q.to_global(Vector3(10.6, 0.0, 28.6)), "warm_rub")
	_person(5, q.to_global(Vector3(11.6, 0.05, 27.9)), q.to_global(Vector3(10.6, 0.0, 28.6)), "talk")
	_light(q.to_global(Vector3(10.4, 2.2, 30.0)), Color(1.0, 0.72, 0.4), 4.0, 6.5)
	_light(q.to_global(Vector3(15.0, 2.3, 28.9)), Color(1.0, 0.62, 0.3), 2.4, 7.0)
	_look(q.to_global(Vector3(7.0, 1.45, 28.5)), q.to_global(Vector3(12.0, 1.25, 29.0)), 50.0)


## And the other way: back through the depot, on their knees.
func _crew_taken() -> void:
	var depot := current_scene.find_child("DagboreDepot", true, false) as Node3D
	var at := func(x: float, z: float) -> Vector3: return depot.to_global(Vector3(x, 0.05, z))
	_clear_out(at.call(0.0, -20.0), 14.0)
	_lights_out(at.call(0.0, -20.0), 16.0, 0.4)
	for k in 5:
		_dressed(_crewman(k), at.call(-2.4 + k * 1.15, -20.0 + 0.12 * (k % 2)), at.call(-2.4 + k * 1.15, -10.0), "kneel")
	for s: float in [-1.0, 1.0]:
		var look: Dictionary = {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": Color(0.16, 0.16, 0.18), "boots": Color(0.1, 0.1, 0.1), "height": 1.08, "build": 1.22, "face": NpcCast.face_for({"seed": 90 + int(s), "race": "caucasian", "age": 0.45})}
		_dressed(look, at.call(s * 3.7, -20.7), at.call(0.0, -18.0), "")
	_light(at.call(0.0, -18.6) + Vector3(0.0, 4.2, 0.0), Color(0.75, 0.85, 1.0), 7.0, 9.0)
	_light(at.call(3.0, -23.6) + Vector3(0.0, 2.6, 0.0), Color(1.0, 0.35, 0.2), 3.0, 8.0)
	_look(at.call(1.5, -14.6) + Vector3(0.0, 1.25, 0.0), at.call(-0.3, -21.0) + Vector3(0.0, 1.05, 0.0), 54.0)


## One brass tally, in the furnace, and nobody's mother gets a bill.
func _tally_burnt() -> void:
	var floor_ := current_scene.find_child("FoundryFloor", true, false) as Node3D
	var mouth := FoundryFloor.FURNACE
	_person(3, floor_.to_global(mouth + Vector3(4.6, 0.05, 1.0)), floor_.to_global(mouth), "")
	_light(floor_.to_global(mouth + Vector3(3.4, 1.8, 0.4)), Color(1.0, 0.5, 0.16), 5.0, 8.0)
	_look(floor_.to_global(mouth + Vector3(8.0, 1.6, 2.6)), floor_.to_global(mouth + Vector3(0.0, 1.9, 0.0)), 52.0)


## Dagbore at Emric Sallow's mother's door.
func _the_bill() -> void:
	var q := current_scene.find_child("South", true, false) as Node3D
	var middle := q.to_global(Vector3(14.0, 1.0, 28.9))
	_lights_out(middle, 26.0, 0.3)
	_clear_out(middle, 26.0)
	_signs_off(q)
	_person(0, q.to_global(Vector3(11.3, 0.05, 29.9)), q.to_global(Vector3(10.2, 0.0, 28.4)), "warm_rub")
	_dressed({"outfit": ["toigo_male_suit_3", "shoes03"], "hair": Color(0.3, 0.26, 0.22), "height": 1.05, "build": 1.0, "face": NpcCast.face_for({"seed": 77, "race": "caucasian", "age": 0.5})}, q.to_global(Vector3(10.5, 0.05, 28.3)), q.to_global(Vector3(11.3, 0.0, 29.8)), "explain")
	_light(q.to_global(Vector3(10.6, 2.4, 28.2)), Color(0.66, 0.8, 1.0), 3.6, 6.0)
	_light(q.to_global(Vector3(15.4, 2.3, 28.9)), Color(0.5, 0.64, 0.9), 1.6, 7.0)
	_look(q.to_global(Vector3(7.7, 1.45, 29.3)), q.to_global(Vector3(11.2, 1.3, 29.1)), 46.0)


## The war on Floor 3, over: both sides round one kettle.
func _one_kettle(side: int) -> void:
	await _wait(2.0)
	var middle := (current_scene.find_child("Kettle", true, false) as Node3D).global_position
	_light(middle + Vector3(0.4, 1.9, 0.0), Color(1.0, 0.7, 0.4), 6.0, 7.0)
	_light(middle + Vector3(0.6, 2.2, -2.4 if side == 0 else 2.4), Color(1.0, 0.72, 0.46), 3.0, 5.0)
	if side == 0:
		_look(middle + Vector3(0.9, 1.75, -3.6), middle + Vector3(-0.1, 1.05, 0.0), 54.0)
	else:
		_look(middle + Vector3(0.9, 1.75, 3.6), middle + Vector3(-0.1, 1.05, 0.0), 54.0)


## Whoever it is, where they always are.
func _portrait(id: String, side: float, color: Color) -> void:
	var who: Node3D
	for node in current_scene.find_children("*", "CharacterBody3D", true, false):
		if node.get("npc_id") == id:
			who = node as Node3D
	_player.global_position = who.global_position + Vector3(0.0, 0.0, 3.0)
	await _wait(2.0)
	var model := who.find_children("*", "CharacterModel", true, false)[0] as CharacterModel
	var ahead := -model.global_basis.z.normalized()
	var across := ahead.cross(Vector3.UP)
	_light(who.global_position + ahead * 1.4 - across * side + Vector3.UP * 2.1, color, 2.6, 5.0)
	_look(who.global_position + ahead * 2.1 + across * side * 0.7 + Vector3.UP * 1.55, who.global_position - across * side * 0.45 + Vector3.UP * 1.35, 48.0)


## It's on every screen in the place, and everybody's reading it.
func _front_page() -> void:
	var who: Node3D
	for node in current_scene.find_children("*", "CharacterBody3D", true, false):
		if node.get("npc_id") == "fude":
			who = node as Node3D
	var ahead := ((who.get("model") as CharacterModel).global_basis.z * Vector3(-1.0, 0.0, -1.0)).normalized()
	var across := ahead.cross(Vector3.UP)
	for k in 5:
		_person([1, 3, 4, 5, 6][k], who.global_position + ahead * (2.2 + 0.5 * (k % 2)) + across * (-1.7 + k * 0.85), who.global_position, ["", "talk", "", "explain", ""][k])
	_light(who.global_position + ahead * 1.6 + Vector3.UP * 2.6, Color(1.0, 0.8, 0.56), 3.6, 7.0)
	_look(who.global_position + ahead * 5.2 + across * 1.4 + Vector3.UP * 1.75, who.global_position + Vector3.UP * 1.5, 52.0)


## He's got his case back, and he's very grateful.
func _ashgrove() -> void:
	_hour(20.0)
	var frame := Megablock.side_frame(LiftCore.SIDE)
	_clear_out(frame * Vector3(1.0, 0.0, 36.0), 9.0)
	_lights_out(frame * Vector3(1.0, 1.0, 37.0), 9.0, 0.5)
	var rep := DraxRep.new()
	_put(rep, frame * Vector3(1.0, 0.05, 36.2), frame.basis * Vector3.FORWARD)
	rep.anchored = true
	for k in 2:
		var man := DraxContractor.new()
		man.be(k)
		man.home = frame * Vector3(-0.3 + 2.6 * k, 0.05, 37.5)
		man.lurk_facing = frame.basis * Vector3.FORWARD
		_put(man, man.home, man.lurk_facing)
	_light(frame * Vector3(-0.8, 2.3, 34.6), Color(0.75, 0.9, 1.0), 3.6, 6.0)
	_light(frame * Vector3(2.6, 2.6, 39.2), Color(0.5, 1.0, 0.3), 3.0, 6.0)
	_look(frame * Vector3(0.3, 1.25, 33.9), frame * Vector3(1.25, 1.4, 37.0), 50.0)


func _put(who: Node3D, at: Vector3, facing: Vector3) -> void:
	who.top_level = true
	who.position = at
	_set.add_child(who)
	for model: CharacterModel in who.find_children("*", "CharacterModel", true, false):
		model.snap_facing(facing.normalized())


func _crewman(k: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 58 + k * 7
	var look := NpcCast.random_look(rng)
	look["face"] = NpcCast.face_for({"seed": 58 + k * 7, "age": [0.6, 0.35, 0.25, 0.5, 0.4][k]})
	look["outfit"] = ["male_worksuit01", "toigo_ankle_boots_male"] + (["wdg_scruffy_beard"] if k % 2 == 0 else [])
	look["top"] = Color(0.5, 0.42, 0.34)
	return look


func _signs_off(q: Node3D) -> void:
	for label: Label3D in q.find_children("*", "Label3D", true, false):
		label.hide()


# --- Putting one together ----------------------------------------------------------------

const PEOPLE: Array[Dictionary] = [
	{"face": {"seed": 9811, "race": "caucasian", "age": 1.0}, "look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(0.52, 0.5, 0.6), "legs": Color(0.3, 0.3, 0.34), "hair": Color(1.5, 1.5, 1.55), "height": 0.9, "build": 0.86, "gear": [["scarf", Color(0.44, 0.2, 0.2)], ["hair_bun", Color(0.7, 0.7, 0.7)]]}},
	{"face": {"seed": 9822, "race": "african", "age": 0.95}, "look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"], "top": Color(0.5, 0.5, 0.42), "hair": Color(1.4, 1.4, 1.4), "height": 0.95, "build": 0.9, "gear": [["scarf", Color(0.3, 0.34, 0.42)], ["beanie", Color(0.32, 0.26, 0.2)]]}},
	{"face": {"seed": 611, "race": "asian", "age": 0.7}, "look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes02"], "top": Color(0.42, 0.34, 0.26), "hair": Color(0.9, 0.9, 0.9), "height": 0.93, "build": 0.95, "gear": [["scarf", Color(0.5, 0.42, 0.24)]]}},
	{"face": {"seed": 612, "race": "caucasian", "age": 0.45}, "look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes03"], "top": Color(0.3, 0.36, 0.34), "hair": Color(0.4, 0.3, 0.22), "height": 1.0, "build": 1.0, "gear": [["beanie", Color(0.22, 0.24, 0.3)]]}},
	{"face": {"seed": 613, "race": "african", "age": 0.4}, "look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"], "top": Color(0.5, 0.26, 0.2), "hair": Color(0.16, 0.13, 0.12), "height": 1.02, "build": 1.02, "gear": [["scarf", Color(0.3, 0.3, 0.34)]]}},
	{"face": {"seed": 614, "race": "asian", "age": 0.3}, "look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(0.34, 0.34, 0.42), "hair": Color(0.2, 0.17, 0.16), "height": 0.97, "build": 0.92, "gear": [["beanie", Color(0.4, 0.2, 0.16)]]}},
	{"face": {"seed": 615, "race": "caucasian", "age": 0.62}, "look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"], "top": Color(0.28, 0.3, 0.26), "hair": Color(0.7, 0.68, 0.64), "height": 1.0, "build": 1.08}},
]


## Somebody out of PEOPLE, doing something.
func _person(who: int, at: Vector3, toward: Vector3, action: String) -> Npc:
	var look: Dictionary = (PEOPLE[who]["look"] as Dictionary).duplicate(true)
	look["face"] = NpcCast.face_for(PEOPLE[who]["face"])
	return _dressed(look, at, toward, action)


func _dressed(look: Dictionary, at: Vector3, toward: Vector3, action: String) -> Npc:
	var npc := Npc.new()
	npc.name = "Person"
	npc.npc_id = "shot_%d" % _set.get_child_count()
	npc.anchored = true
	npc.look = look
	npc.top_level = true
	npc.position = at
	_set.add_child(npc)
	var way := toward - at
	way.y = 0.0
	npc.model.snap_facing(way.normalized())
	if action != "":
		npc.play_action(action)
	return npc


## Every lamp of the level's own within `reach` of `middle` goes out as the
## picture's taken (they see to themselves till then), and the air with them.
func _lights_out(middle: Vector3, reach: float, air := 0.25) -> void:
	_dark = [middle, reach, air]


func _put_out() -> void:
	if _dark.is_empty():
		return
	for light: Light3D in current_scene.find_children("*", "Light3D", true, false):
		if not _set.is_ancestor_of(light) and not light is DirectionalLight3D and light.global_position.distance_to(_dark[0]) < float(_dark[1]):
			light.light_energy = 0.0
	var air := _camera.get_world_3d().environment
	air.ambient_light_energy *= float(_dark[2])
	air.fog_light_energy *= float(_dark[2])


## Nobody here but who's been put here, when it's taken.
func _clear_out(middle: Vector3, reach: float) -> void:
	_empty = [middle, reach]


func _send_off() -> void:
	if _empty.is_empty():
		return
	for body: CharacterBody3D in current_scene.find_children("*", "CharacterBody3D", true, false):
		if not _set.is_ancestor_of(body) and body.global_position.distance_to(_empty[0]) < float(_empty[1]):
			body.hide()


func _candle(at: Vector3) -> void:
	var batch := MeshBatch.new()
	batch.cylinder(MegablockKit.flat(Color(0.8, 0.76, 0.62), 0.6), 0.03, 0.14, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.07, 0.0)), true, false, 12)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.7, 0.3), 5.0), 0.01, 0.045, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.17, 0.0)), true, false, 8)
	batch.build(_set, "Candle", false)
	_light(at + Vector3(0.0, 0.5, 0.0), Color(1.0, 0.6, 0.26), 0.9, 3.4)


func _light(at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.top_level = true
	light.position = at
	_set.add_child(light)
	return light


func _look(from: Vector3, to: Vector3, wide: float) -> void:
	_camera.fov = wide
	_camera.look_at_from_position(from, to)


func _hour(hour: float) -> void:
	var clock := HiveClock.find(self)
	clock.advance(fposmod(hour - clock.hour, 24.0))


func _wait(seconds: float) -> void:
	for k in int(seconds * 60.0):
		await physics_frame


## A new game each time, in `area`, with nobody to be seen who's playing it.
func _begin(area: String, flags: Array) -> void:
	SaveGame.prepare_new()
	for flag: String in flags:
		DialogueState.set_flag(flag)
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.visible = false
	_camera = Camera3D.new()
	current_scene.add_child(_camera)
	_dark = []
	_empty = []
	_set = Node3D.new()
	_set.name = "ShotSet"
	current_scene.add_child(_set)
	await _wait(0.2)
	# Starting the game puts a new run's story back.
	for flag: String in flags:
		DialogueState.set_flag(flag)
	if area != "megablock":
		var loader := get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
		loader.travel(area)
		while loader.is_busy():
			await process_frame
	await _wait(0.5)


func _take(called: String) -> void:
	_camera.current = true
	_player.global_position = _camera.global_position
	await _wait(3.0)
	current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	_send_off()
	_put_out()
	for layer: CanvasLayer in current_scene.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	RenderingServer.render_loop_enabled = true
	for k in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_out.path_join(called + ".jpg"), 0.88)
	RenderingServer.render_loop_enabled = false
	print("took ", called)

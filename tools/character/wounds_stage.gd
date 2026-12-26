extends SceneTree
## Hurts people and photographs them, to look at Wounds. Needs a real renderer:
##
##     godot --path . --script res://tools/character/wounds_stage.gd -- shots=/tmp/wounds
##     (and again with --rendering-method gl_compatibility; "only=faces,cost" picks some)
##
## faces: black eyes, noses and lips on light and dark skin, fresh and old.
## bodies: a brawl, blades, shot, bites and burns, front and back. stripped:
## what's under the clothes. moving: the same wounds through a punch and a run.
## cost: what twelve wounds on each of six people add to a frame.

const SKINS: Array[Dictionary] = [{}, {"face": {"seed": 6101, "race": "african", "age": 0.35}, "outfit": ["gym_singlet", "joggers", "trainers"], "body": "bruiser", "build": 1.15}]

var _shots := "/tmp/wounds"
var _only := ""
var _camera: Camera3D


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	DirAccess.make_dir_recursive_absolute(_shots)
	_run.call_deferred()


func _run() -> void:
	seed(5)
	_build_studio()
	for part: String in ["faces", "bodies", "stripped", "moving", "cost"]:
		if _only == "" or part in _only.split(","):
			await call("_" + part)
	quit()


## Someone at `x`, facing the camera.
func _stand(x: float, look := {}) -> CharacterModel:
	var model := CharacterModel.new()
	model.model_path = "res://assets/characters/player.glb"
	model.extra_clips_path = "res://assets/characters/player_combat.glb"
	root.add_child(model)
	model.position.x = x
	model.snap_facing(Vector3.BACK)
	if not look.is_empty():
		var whole := look.duplicate(true)
		if whole.has("face") and whole["face"].has("seed"):
			whole["face"] = NpcCast.face_for(whole["face"])
		NpcLook.apply(model, whole)
	return model


## One wound of `kind` at `at` (standing at the origin, facing the camera, X to
## the right of the picture), `age` seconds old.
func _hurt(model: CharacterModel, kind: String, at: Vector3, bad := 0.8, age := 6.0, from := Vector3.FORWARD) -> void:
	var wounds := Wounds.on(model)
	var spot := wounds._nearest(model.position + at, from)
	var points := Wounds._load_points()
	wounds._add(kind, points.at[spot], points.out[spot], spot, bad, "", wounds._down_at(spot, at.y > 1.6))["age"] = age
	wounds._refresh()


func _face(model: CharacterModel, place: String, bad := 0.8, age := 6.0) -> void:
	var wounds := Wounds.on(model)
	var where: Vector3 = Wounds.FACE[place]
	var spot := wounds._nearest(wounds._skeleton.global_transform * wounds._skeleton.get_bone_global_pose(wounds._skeleton.find_bone("head")) * wounds._skeleton.get_bone_global_rest(wounds._skeleton.find_bone("head")).affine_inverse() * where, Vector3.FORWARD)
	wounds._add(Wounds.FACE_KINDS[place], where, Vector3(signf(where.x) * 0.25, 0.0, 1.0).normalized(), spot, bad, place, Vector3.DOWN)["age"] = age
	wounds._refresh()


func _faces() -> void:
	var people: Array[CharacterModel] = []
	for i in 4:
		var model := _stand((i - 1.5) * 0.42, SKINS[i / 2])
		people.append(model)
	await _settle(20)
	for i in 4:
		var age := 8.0 if i % 2 == 0 else 420.0
		_face(people[i], "eye_l", 0.9, age)
		_face(people[i], "nose", 0.8, age)
		_face(people[i], "lip_r", 0.7, age)
		_hurt(people[i], "split", Vector3(-0.04, 1.84, 0.15), 0.8, age)
	await _shoot("faces", Vector3(0.0, 1.72, 2.4), Vector3(0.0, 1.7, 0.0), 0.95)
	_clear(people)


func _bodies() -> void:
	var people: Array[CharacterModel] = []
	for i in 5:
		people.append(_stand((i - 2) * 0.95, [{}, ThugLook.kitted(1), ThugLook.kitted(4), {}, SKINS[1]][i]))
	await _settle(20)
	for blow: Array in [["split", Vector3(0.05, 1.82, 0.2)], ["knuckles", Vector3(0.1, 1.4, 0.2)], ["graze", Vector3(-0.35, 1.2, 0.2)]]:
		_hurt(people[0], blow[0], blow[1])
	_face(people[0], "nose")
	_face(people[0], "eye_r")
	for blow: Array in [["slash", Vector3(0.05, 1.42, 0.2)], ["stab", Vector3(-0.08, 1.15, 0.2)], ["slash", Vector3(0.12, 0.8, 0.2)]]:
		_hurt(people[1], blow[0], blow[1])
	for blow: Array in [["bullet", Vector3(0.09, 1.45, 0.2)], ["bullet", Vector3(-0.1, 1.2, 0.2)], ["shot", Vector3(0.0, 0.85, 0.2)]]:
		_hurt(people[2], blow[0], blow[1])
	for blow: Array in [["bite", Vector3(0.13, 0.45, 0.2)], ["bite", Vector3(-0.13, 0.6, 0.2)], ["burn", Vector3(0.0, 1.35, 0.2)], ["spatter", Vector3(0.35, 1.1, 0.2)]]:
		_hurt(people[3], blow[0], blow[1])
	for blow: Array in [["slash", Vector3(0.25, 1.4, 0.2)], ["bruise", Vector3(-0.3, 1.35, 0.2)], ["bullet", Vector3(0.02, 1.45, 0.2)], ["burn", Vector3(0.1, 1.2, 0.2)]]:
		_hurt(people[4], blow[0], blow[1])
	await _shoot("bodies", Vector3(0.0, 1.1, 6.0), Vector3(0.0, 1.0, 0.0), 2.75)
	for i in 5:
		var x := people[i].position.x
		await _shoot("body-%d" % i, Vector3(x, 1.3, 6.0), Vector3(x, 1.3, 0.0), 1.15)
	_clear(people)


func _stripped() -> void:
	var people: Array[CharacterModel] = []
	var bare := {"body": "cut", "outfit": ["gym_trunks"], "bare_hands": true}
	for i in 3:
		people.append(_stand((i - 1) * 0.95, bare))
	await _settle(20)
	for i in 3:
		var age: float = [6.0, 90.0, 800.0][i]
		var where := [Vector3(0.1, 1.42, 0.2), Vector3(-0.1, 1.45, 0.2), Vector3(0.02, 1.22, 0.2), Vector3(-0.3, 1.3, 0.2), Vector3(0.32, 1.25, 0.2), Vector3(0.12, 0.75, 0.2)]
		for k in where.size():
			_hurt(people[i], ["slash", "bruise", "knuckles", "bruise_2", "stab", "graze"][k], where[k], 0.85, age)
	await _shoot("stripped", Vector3(0.0, 1.2, 6.0), Vector3(0.0, 1.2, 0.0), 1.6)
	_clear(people)


func _moving() -> void:
	var model := _stand(0.0)
	model.snap_facing(Vector3(0.5, 0.0, 1.0))
	await _settle(20)
	for blow: Array in [["slash", Vector3(0.05, 1.42, 0.2)], ["graze", Vector3(0.3, 1.2, 0.2)], ["bullet", Vector3(-0.05, 1.2, 0.2)], ["bite", Vector3(0.1, 0.55, 0.2)]]:
		_hurt(model, blow[0], blow[1])
	_face(model, "nose")
	model.play_action("punch_cross")
	for i in 4:
		await _settle(5)
		await _shoot("moving-%d" % i, Vector3(0.0, 1.1, 6.0), Vector3(0.0, 1.0, 0.0), 2.1)
	model.play_action("death")
	await create_timer(3.0).timeout
	await _shoot("moving-down", Vector3(0.6, 2.8, 4.0), Vector3(0.0, 0.2, 0.0), 2.4)
	model.queue_free()


func _cost() -> void:
	var people: Array[CharacterModel] = []
	for i in 6:
		people.append(_stand((i - 2.5) * 0.8, ThugLook.kitted(i)))
	_camera.position = Vector3(0.0, 1.1, 6.0)
	_camera.look_at(Vector3(0.0, 1.0, 0.0))
	_camera.size = 2.8
	await _settle(30)
	for model in people:
		model.play_action("punch_cross")
	var before := await _time(60)
	for model in people:
		for i in Wounds.MOST:
			_hurt(model, ["bruise", "slash", "bullet", "graze"][i % 4], Vector3(randf_range(-0.3, 0.3), randf_range(0.3, 1.8), 0.2))
	print(people.map(func(model: CharacterModel) -> int: return Wounds.on(model).list.size()), " wounds; overlays ", people.map(func(model: CharacterModel) -> int: return Wounds.on(model)._covered.size()))
	await _settle(10)
	var after := await _time(60)
	var wounds := Wounds.on(people[0])
	var from := Time.get_ticks_usec()
	for i in 100:
		wounds._follow()
	var follow := (Time.get_ticks_usec() - from) / 100.0
	from = Time.get_ticks_usec()
	for i in 20:
		wounds._nearest(people[0].position + Vector3(0.0, 1.4, 0.3), Vector3.FORWARD)
	print("frame %.1f ms unhurt, %.1f ms with wounds (software drawn); following one body %.0f us, finding a spot %.0f us" % [before, after, follow, (Time.get_ticks_usec() - from) / 20.0])
	_clear(people)


func _time(frames: int) -> float:
	var from := Time.get_ticks_usec()
	for i in frames:
		await process_frame
	return (Time.get_ticks_usec() - from) / 1000.0 / frames


func _settle(frames: int) -> void:
	for i in frames:
		await process_frame


func _clear(people: Array[CharacterModel]) -> void:
	for model in people:
		model.queue_free()


func _shoot(as_name: String, from: Vector3, to: Vector3, size: float) -> void:
	_camera.size = size
	_camera.position = from
	_camera.look_at(to)
	await _settle(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_shots.path_join(as_name + ".jpg"), 0.93)


func _build_studio() -> void:
	root.size = Vector2i(1600, 900)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.21, 0.23)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.4
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(world)
	for spec: Array in [[Vector3(-35.0, 35.0, 0.0), 0.9], [Vector3(-30.0, 215.0, 0.0), 0.5]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.shadow_enabled = true
		root.add_child(light)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	ground.mesh = plane
	root.add_child(ground)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(_camera)
	_camera.make_current()

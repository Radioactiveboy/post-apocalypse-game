extends SceneTree
## Films people from fixed cameras, so a change to their bodies, skin or
## clothes can be seen next to how they were before it. Needs a real renderer.
##
##     godot --path . --script res://tools/character/film.gd -- out=/tmp/film take=line
##     (also with --rendering-method gl_compatibility)
##     ffmpeg -framerate 24 -i /tmp/film/line-%03d.jpg line.mp4
##
## take=line   everybody in LINE side by side, turning on the spot
## take=skin   three of them close up, stripped to the waist, turning
## take=walk   the line walking on the spot, from the front
## "still=N" takes N stills round the turn, instead of the film.

const FPS := 24
const SECONDS := 6.0
const SPACING := 0.98

var _out := "/tmp/film"
var _take := "line"
var _stills := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		elif arg.begins_with("take="):
			_take = arg.trim_prefix("take=")
		elif arg.begins_with("still="):
			_stills = int(arg.trim_prefix("still="))
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


static func _face(rng_seed: int, race: String, age: float) -> Dictionary:
	return NpcCast.face_for({"seed": rng_seed, "race": race, "age": age})


## The same people every time: nothing here is left to chance.
static func _line() -> Array[Dictionary]:
	var wiry := ThugLook.KITS[7].duplicate(true)
	wiry.merge({"body": "slight", "scars": 2, "top": Color(0.75, 0.7, 0.6), "legs": ThugLook.NAVY, "face": _face(14, "caucasian", 0.2)})
	wiry["outfit"] = ["gym_singlet", "joggers", "trainers"]
	var docker := ThugLook.KITS[8].duplicate(true)
	docker.merge({"body": "wiry", "scars": 3, "top": Color(0.62, 0.56, 0.46), "legs": ThugLook.SOOT, "face": _face(23, "african", 0.5)})
	var king := KingsLook.gym(1, {"height": 1.07, "build": 1.24, "face": _face(6112, "african", 0.35)})
	var boss: Dictionary = TheKing.new().look
	var people: Array[Dictionary] = [wiry, docker, king, KingsLook.guard(7, {"height": 1.06, "build": 1.22, "face": _face(73, "caucasian", 0.4)}), boss]
	for id: String in ["fukuda", "shimizu", "grue"]:
		for person: Dictionary in NpcCast.ATRIUM:
			if person["id"] == id:
				var look: Dictionary = person["look"].duplicate(true)
				look["face"] = NpcCast.face_for(person["face"])
				people.append(look)
	return people


## Bare-chested, so there's skin to look at.
static func _skin() -> Array[Dictionary]:
	var legs := {"outfit": ["joggers", "trainers"], "legs": KingsLook.BLACK, "bald": true}
	var people: Array[Dictionary] = []
	for who: Dictionary in [
		{"height": 1.07, "build": 1.26, "body": "bruiser", "sweat": true, "face": _face(6112, "african", 0.35)},
		{"height": 0.98, "build": 0.86, "scars": 1, "face": _face(14, "caucasian", 0.45)},
		{"height": 0.95, "build": 1.0, "face": _face(93, "asian", 0.95)},
	]:
		people.append(legs.merged(who))
	return people


func _run() -> void:
	var looks := _skin() if _take == "skin" else _line()
	var spacing := 0.62 if _take == "skin" else SPACING
	_build_studio(looks.size() * spacing)
	var models: Array[CharacterModel] = []
	for i in looks.size():
		var model := CharacterModel.new()
		model.model_path = "res://assets/characters/player.glb"
		root.add_child(model)
		model.add_clip_library(KingsEnforcer.NPC_CLIPS, "npc")
		model.use_clip("idle", "Idle_Tough" if i < 5 else "Idle")
		model.position.x = (i - (looks.size() - 1) / 2.0) * spacing
		NpcLook.apply(model, looks[i])
		models.append(model)
	for i in 4:
		await process_frame
	var frames := _stills if _stills > 0 else int(FPS * SECONDS)
	for f in frames:
		var turn := TAU * f / frames
		for model in models:
			model.snap_facing(Vector3.BACK.rotated(Vector3.UP, 0.0 if _take == "walk" else turn))
			if _take == "walk":
				model.update_locomotion(1.26, true, 5.4)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(_out.path_join("%s-%03d.jpg" % [_take, f]), 0.93)
	quit()


func _build_studio(wide: float) -> void:
	root.size = Vector2i(1600, 900)
	root.msaa_3d = Viewport.MSAA_4X
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.12, 0.125, 0.14)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.7, 0.78, 0.9)
	world.environment.ambient_light_energy = 0.3
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(world)
	# A key light from high on one side, so muscle and pores throw shadows,
	# and a cooler one from behind.
	for spec: Array in [[Vector3(-38.0, 52.0, 0.0), 1.1, Color(1.0, 0.95, 0.88)], [Vector3(-25.0, 205.0, 0.0), 0.8, Color(0.75, 0.85, 1.0)]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.light_color = spec[2]
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 15.0
		root.add_child(light)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.2, 0.2, 0.21)
	plane.material = paint
	ground.mesh = plane
	root.add_child(ground)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 22.0
	if _take == "skin":
		camera.position = Vector3(0.0, 1.5, 2.95)
		camera.look_at(Vector3(0.0, 1.42, 0.0))
	else:
		camera.position = Vector3(0.0, 1.25, (wide / 2.0) / (tan(deg_to_rad(11.0)) * 16.0 / 9.0) + 0.6)
		camera.look_at(Vector3(0.0, 1.02, 0.0))
	camera.make_current()

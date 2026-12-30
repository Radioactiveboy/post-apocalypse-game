extends SceneTree
## Films loose clothes and hair on the move: a row of people set off, walk,
## stop dead, turn round and run, with the camera going along with them.
## Needs a real renderer.
##
##     godot --path . --fixed-fps 60 --script res://tools/character/cloth_stage.gd -- out=/tmp/cloth
##     (also with --rendering-method gl_compatibility)
##     ffmpeg -framerate 30 -i /tmp/cloth/%04d.jpg cloth.mp4
##
## "row=1" to "row=4" are the other lots of people, "every=30" keeps one frame in 30 for a
## quick look, and "side" films them from the side.

const SPACING := 1.05
## [seconds, metres a second, degrees turned over that time]
const MOVES: Array[Vector3] = [Vector3(0.7, 0.0, 0.0), Vector3(3.2, 1.3, 0.0), Vector3(1.0, 0.0, 0.0), Vector3(0.7, 0.0, 180.0), Vector3(2.4, 4.0, 0.0), Vector3(1.2, 0.0, 0.0)]

var _out := "/tmp/cloth"
var _row := 0
var _every := 2
var _side := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		elif arg.begins_with("row="):
			_row = int(arg.trim_prefix("row="))
		elif arg.begins_with("every="):
			_every = int(arg.trim_prefix("every="))
		elif arg == "side":
			_side = true
	DirAccess.make_dir_recursive_absolute(_out)
	_run.call_deferred()


static func _rows() -> Array[Array]:
	var face := func(rng_seed: int, race: String, age: float) -> Dictionary: return NpcCast.face_for({"seed": rng_seed, "race": race, "age": age})
	var robe := {"outfit": ["donitz_monk_robe", "shoes03", "rehmanpolanski_beard_viking"], "top": Color(0.9, 0.75, 0.55),
		"hair": Color(1.2, 1.1, 1.0), "gear": [["scarf", Color(0.5, 0.12, 0.1)]], "face": face.call(9, "caucasian", 0.7)}
	var cook := {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"], "top": Color(0.7, 0.65, 0.5), "legs": Color(0.32, 0.29, 0.27),
		"height": 0.95, "build": 1.1, "gear": [["headband", Color(0.45, 0.41, 0.32)], ["apron", Color(0.34, 0.12, 0.08)]], "face": face.call(88, "asian", 0.5)}
	var king := {"outfit": ["gym_tee", "gym_trunks", "trainers"], "top": KingsLook.BLACK, "legs": KingsLook.DARK_RED, "height": 1.06, "build": 1.22,
		"gear": [["towel", Color(0.7, 0.68, 0.62)]], "face": face.call(73, "caucasian", 0.4)}
	var scav := {"outfit": ["cutoff_sweatshirt", "cortu_cargo_pants", "shoes02"], "top": Color(0.62, 0.68, 0.5), "legs": Color(0.5, 0.45, 0.4),
		"gear": [["satchel", Color(0.35, 0.27, 0.17)], ["scarf", Color(0.55, 0.4, 0.15)]], "face": face.call(14, "african", 0.3)}
	var clerk := {"outfit": ["male_casualsuit03", "shoes03"], "top": Color(0.75, 0.7, 0.62), "hair": Color(0.5, 0.45, 0.4), "face": face.call(31, "caucasian", 0.5)}
	var viking := {"outfit": ["rehmanpolanski_viking_tunic", "rehmanpolanski_viking_pants", "rehmanpolanski_viking_boots", "rehmanpolanski_beard_viking"], "face": face.call(5, "caucasian", 0.5)}
	var suit := {"outfit": ["toigo_male_suit_3", "shoes03"], "top": Color(0.72, 0.62, 0.52), "face": face.call(47, "asian", 0.5)}
	var worker := {"outfit": ["male_casualsuit05", "toigo_ankle_boots_male"], "top": Color(0.8, 0.8, 0.8), "face": face.call(21, "african", 0.4)}
	var ponytail := {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02", "ponytail01"], "top": Color(0.6, 0.45, 0.4), "face": face.call(4, "caucasian", 0.2)}
	var long := {"outfit": ["male_casualsuit05", "toigo_ankle_boots_male", "o4saken_long01"], "hair": Color(1.4, 1.2, 1.0), "face": face.call(82, "caucasian", 0.6)}
	var shaggy := {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03", "sonntag78_junglebook_hair", "wdg_scruffy_beard"], "face": face.call(12, "asian", 0.5)}
	var cropped := {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "short04"], "face": face.call(33, "asian", 0.3)}
	var afro := {"outfit": ["gym_tee", "joggers", "trainers", "afro01"], "top": KingsLook.GREY, "face": face.call(6112, "african", 0.3)}
	return [[robe, cook, king], [scav, {}, viking], [suit, worker, clerk], [ponytail, long, shaggy], [cropped, afro]]


func _run() -> void:
	seed(3)
	var looks: Array = _rows()[_row]
	var group := Node3D.new()
	root.add_child(group)
	var models: Array[CharacterModel] = []
	for i in looks.size():
		var model := CharacterModel.new()
		model.model_path = "res://assets/characters/player.glb"
		model.position.x = (i - (looks.size() - 1) / 2.0) * SPACING
		group.add_child(model)
		if not (looks[i] as Dictionary).is_empty():
			NpcLook.apply(model, looks[i])
		models.append(model)
	var camera := _build_studio(looks.size() * SPACING)
	RenderingServer.render_loop_enabled = false
	for i in 20:
		await physics_frame
	var frame := 0
	var kept := 0
	for move in MOVES:
		var ticks := int(move.x * 60.0)
		for t in ticks:
			for model in models:
				model.rotation.y += deg_to_rad(move.z) / ticks
				model.position -= model.basis.z.normalized() * move.y / 60.0
				model.update_locomotion(move.y, true, 5.4)
			var goal := models[0].position.z
			camera.position.z = goal + (0.0 if _side else -camera.get_meta("back"))
			await physics_frame
			frame += 1
			if frame % _every == 0:
				# Only the frames that are kept are drawn (needs --fixed-fps).
				RenderingServer.render_loop_enabled = true
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(_out.path_join("%04d.jpg" % kept), 0.92)
				kept += 1
				RenderingServer.render_loop_enabled = false
	quit()


func _build_studio(wide: float) -> Camera3D:
	root.size = Vector2i(1280, 720)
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
	for spec: Array in [[Vector3(-38.0, 145.0, 0.0), 0.75, Color(1.0, 0.95, 0.88)], [Vector3(-25.0, -20.0, 0.0), 0.5, Color(0.75, 0.85, 1.0)]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.light_color = spec[2]
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 15.0
		root.add_child(light)
	# Boards, so it shows how fast they're going.
	for i in 60:
		var board := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(20.0, 0.02, 0.48)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.2, 0.2, 0.21) if i % 2 else Color(0.25, 0.245, 0.24)
		box.material = paint
		board.mesh = box
		board.position = Vector3(0.0, -0.01, (i - 30) * 0.5)
		root.add_child(board)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.fov = 24.0
	var back := maxf((wide / 2.0) / (tan(deg_to_rad(12.0)) * 16.0 / 9.0) + 0.5, 5.4)
	camera.set_meta("back", back)
	if _side:
		camera.position = Vector3(-back * 0.95, 1.3, 0.0)
		camera.look_at(Vector3(0.0, 0.95, -0.001))
	else:
		camera.position = Vector3(0.0, 1.3, -back)
		camera.look_at(Vector3(0.0, 0.98, 0.0))
	camera.make_current()
	return camera

extends SceneTree
## Films the Administration's presenter for the newsreel (NewsReel) and saves
## the frames for tools/news/screen_art.py to put on a backdrop: mouth shut,
## half open, open, eyes shut, and looking down at the page.
##
##     godot --path . --script res://tools/news/presenter.gd -- out=/tmp/presenter

## Nakamura Daiki: getting on, and going grey.
const LOOK := {
	"outfit": ["toigo_male_suit_3", "shoes03"],
	"skin": Color(1.08, 1.0, 0.98), "hair": Color(1.25, 1.27, 1.35), "top": Color(0.1, 0.11, 0.16), "legs": Color(0.1, 0.1, 0.12),
	"face": {"seed": 47, "race": "asian", "age": 0.8},
}
const FRAMES := {"shut": {}, "half": {"say_E": 0.8, "jaw": 0.15}, "open": {"say_aa": 0.9, "jaw": 0.3}, "blink": {"blink": 1.0}, "round": {"say_O": 1.1, "jaw": 0.12}}


func _initialize() -> void:
	_film.call_deferred()


func _film() -> void:
	var out := "/tmp/presenter"
	var number: int = LOOK["face"]["seed"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			out = arg.trim_prefix("out=")
		elif arg.begins_with("seed="):
			number = int(arg)
	DirAccess.make_dir_recursive_absolute(out)
	var view := SubViewport.new()
	view.size = Vector2i(1024, 576)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.6, 0.75)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	for lamp: Array in [[Vector3(-25.0, 25.0, 0.0), Color(1.0, 0.95, 0.88), 0.85], [Vector3(-10.0, 150.0, 0.0), Color(0.3, 0.85, 0.9), 0.8], [Vector3(-10.0, -140.0, 0.0), Color(1.0, 0.3, 0.2), 0.45]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		view.add_child(light)
	var model := CharacterModel.new()
	model.model_path = Npc.MODEL_PATH
	model.extra_clips_path = Npc.CLIPS_PATH
	view.add_child(model)
	var look := LOOK.duplicate(true)
	look["face"]["seed"] = number
	look["face"] = NpcCast.face_for(look["face"])
	NpcLook.apply(model, look)
	var camera := Camera3D.new()
	camera.fov = 24.0
	view.add_child(camera)
	camera.make_current()
	# Nothing needs drawing till the face is ready (needs --fixed-fps 60).
	RenderingServer.render_loop_enabled = false
	for i in 20:
		await process_frame
	var skeleton := model.get_skeleton()
	var head := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head"))
	camera.position = head.origin + Vector3(0.0, 0.05, 1.5)
	for i in 150:
		await process_frame
	RenderingServer.render_loop_enabled = true
	var face := model.face
	face.set_process(false)
	model.process_mode = Node.PROCESS_MODE_DISABLED
	# From wherever the head's facing, a little off to one side.
	head = skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("head"))
	var turned := head * skeleton.get_bone_global_rest(skeleton.find_bone("head")).affine_inverse()
	var ahead := (turned.basis * Vector3.BACK).normalized().rotated(Vector3.UP, 0.16)
	ahead = Vector3(ahead.x, 0.02, ahead.z).normalized()
	camera.look_at_from_position(head.origin + ahead * 1.25 + Vector3(0.0, 0.04, 0.0), head.origin + Vector3(0.0, 0.0, 0.0))
	for name: String in FRAMES:
		for part: Array in face._parts:
			var places: PackedInt32Array = part[1]
			for k in places.size():
				(part[0] as MeshInstance3D).set_blend_shape_value(k, float((FRAMES[name] as Dictionary).get(CharacterFace.SHAPES[places[k]], 0.0)))
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("saved ", name, " ", face._parts.size())
	quit()

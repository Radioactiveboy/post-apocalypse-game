extends SceneTree
## Photographs the dead in the Hall of Names' drawers, one for every name on
## its sheet (HallFaces.PEOPLE), in the game's own people. They go to
## tools/names/photos, and names_art.py puts them on the sheet. Needs a real
## renderer:
##
##     godot --path . --script res://tools/names/portraits.gd
##     godot --path . --script res://tools/names/portraits.gd -- only=4,35

const OUT := "res://tools/names/photos"
const SIZE := Vector2i(256, 320)

var _only := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	_run.call_deferred()


func _run() -> void:
	for i in HallFaces.COUNT:
		if _only == "" or str(i) in _only.split(","):
			await _sit(i)
	print("portraits done")
	quit()


func _sit(i: int) -> void:
	var studio := SubViewport.new()
	studio.size = SIZE
	studio.own_world_3d = true
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	studio.msaa_3d = Viewport.MSAA_4X
	root.add_child(studio)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.1
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var holder := WorldEnvironment.new()
	holder.environment = env
	studio.add_child(holder)
	# A hard lamp to one side, and one behind to cut the head out of the dark.
	var side := 1.0 if i % 2 == 0 else -1.0
	for lamp: Array in [[Vector3(0.8 * side, 2.0, 0.75), 0.9], [Vector3(-0.9 * side, 1.7, 1.2), 0.16], [Vector3(-0.6 * side, 2.0, -0.8), 1.5]]:
		var light := SpotLight3D.new()
		light.spot_range = 6.0
		light.spot_angle = 50.0
		light.light_energy = lamp[1]
		light.light_specular = 0.05
		light.shadow_enabled = true
		light.shadow_bias = 0.02
		studio.add_child(light)
		light.look_at_from_position(lamp[0], Vector3(0.0, 1.6, 0.0))
	var model := HallFaces.person(studio, i)
	for k in 14:
		await process_frame
	model.set_process(false)
	for tree: AnimationTree in model.find_children("*", "AnimationTree", true, false):
		tree.active = false
	var skeleton := model.get_skeleton()
	var head := skeleton.find_bone("head")
	var pose := skeleton.get_bone_global_pose(head)
	pose.basis = Basis(Vector3.UP, deg_to_rad(((i * 7) % 25) - 12.0)) * skeleton.get_bone_global_rest(head).basis
	skeleton.set_bone_global_pose(head, pose)
	var camera := Camera3D.new()
	camera.fov = 14.5
	studio.add_child(camera)
	var face := skeleton.global_transform * skeleton.get_bone_global_pose(head).origin + Vector3(0.0, 0.045, 0.0)
	camera.look_at_from_position(face + Vector3(0.0, 0.02, 1.55), face)
	for k in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	studio.get_texture().get_image().save_jpg(OUT.path_join("%02d.jpg" % i), 0.92)
	print(i)
	studio.free()

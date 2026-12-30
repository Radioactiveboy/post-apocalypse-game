extends SceneTree
## Photographs a recording core for the backpack, on nothing, to
## assets/ui/items/recording_core.png. Needs a real renderer:
##
##     godot --path . --rendering-method gl_compatibility --script res://tools/names/icon.gd

const SIZE := 256


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(SIZE, SIZE) * 2
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.8, 0.85)
	env.ambient_light_energy = 0.5
	var holder := WorldEnvironment.new()
	holder.environment = env
	stage.add_child(holder)
	for lamp: Array in [[Vector3(-50.0, 40.0, 0.0), 1.6], [Vector3(-20.0, -120.0, 0.0), 0.9]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = lamp[0]
		sun.light_energy = lamp[1]
		stage.add_child(sun)
	var batch := MeshBatch.new()
	HallRoom.core(batch, Transform3D(Basis(Vector3.UP, 0.9) * Basis(Vector3.RIGHT, -0.15), Vector3.ZERO), true)
	var stand := Node3D.new()
	stage.add_child(stand)
	batch.build(stand, "Core")
	var camera := Camera3D.new()
	camera.fov = 14.0
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 0.45, 0.62), Vector3(0.0, 0.0, 0.0))
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := stage.get_texture().get_image()
	image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	image.save_png("res://assets/ui/items/recording_core.png")
	print("done")
	quit()

extends SceneTree
## Renders the backpack icons of the masks you can wear into
## assets/ui/items/. Run it with a window after changing a carving:
##
##     godot --path . --script res://tools/masks/icons.gd

const SIZE := 256


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE) * 2
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.0, 0.0, 0.0, 0.0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.7, 0.72, 0.8)
	world.environment.ambient_light_energy = 0.55
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	view.add_child(world)
	for lamp: Array in [[Vector3(-35.0, 35.0, 0.0), Color(1.0, 0.93, 0.82), 1.5], [Vector3(-10.0, -120.0, 0.0), Color(0.6, 0.75, 1.0), 0.8]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		view.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(camera)
	for id: String in MaskKit.WORN:
		var mask := MaskKit.make(MaskKit.WORN[id][0], MaskKit.WORN[id][1])
		mask.rotation = Vector3(0.05, -0.42, 0.0)
		view.add_child(mask)
		var box := mask.transform * mask.get_aabb()
		camera.size = maxf(box.size.x, box.size.y) * 1.08
		camera.position = box.get_center() + Vector3(0.0, 0.0, 2.0)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		image.save_png("res://assets/ui/items/%s.png" % id)
		mask.free()
	quit()

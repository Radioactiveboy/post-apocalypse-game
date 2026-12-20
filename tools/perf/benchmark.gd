extends SceneTree
## Frame-cost benchmark for the megablock. Loads the main scene, then holds
## a camera at a few fixed viewpoints and prints draw calls, objects,
## primitives and the average frame time at each. Run it with a window (it
## needs a real renderer, not --headless):
##
##     godot --path . --script res://tools/perf/benchmark.gd
##     godot --path . --rendering-method gl_compatibility --script res://tools/perf/benchmark.gd
##
## Add `-- quality=low` (or medium, high) to try a graphics preset, and
## `shots=/some/dir` to save a screenshot of each view there.

const WARMUP_FRAMES := 20
const SAMPLE_FRAMES := 30
## [name, eye, look-at]
const VIEWS: Array = [
	["spawn", Vector3(0.0, 1.8, 40.0), Vector3(0.0, 1.6, 0.0)],
	["concourse", Vector3(-24.0, 1.8, 26.0), Vector3(24.0, 2.0, 26.0)],
	["atrium", Vector3(10.0, 1.8, 12.0), Vector3(-6.0, 3.0, -8.0)],
	["look_up", Vector3(4.0, 1.8, 4.0), Vector3(0.0, 120.0, -10.0)],
	["shop", Vector3(-20.0, 1.8, 30.0), Vector3(-20.0, 1.6, 40.0)],
	["centre_far", Vector3(0.0, 1.8, 18.0), Vector3(0.0, 2.5, 0.0)],
	["centre_near", Vector3(2.0, 1.8, 10.0), Vector3(0.0, 3.0, 0.0)],
	["centre_away", Vector3(2.0, 1.8, 10.0), Vector3(4.0, 3.0, 20.0)],
]

var _camera: Camera3D
var _shots := ""
var _quality := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("quality="):
			_quality = arg.trim_prefix("quality=")
		elif arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main := scene.instantiate()
	root.add_child(main)
	current_scene = main
	_camera = Camera3D.new()
	_camera.far = 600.0
	main.add_child(_camera)
	_run.call_deferred(main)


func _run(main: Node) -> void:
	for i in 10:
		await process_frame
	_camera.make_current()
	if _quality != "":
		root.get_node("GameSettings").call("set_graphics_quality", _quality)
	main.get_node("Player").set_physics_process(false)
	main.get_node("Player").set_process(false)
	_print_scene_stats(main)
	var vp := root.get_viewport()
	print("view         draws  objects  prims(k)  shadow_draws  frame_ms")
	for view: Array in VIEWS:
		_camera.look_at_from_position(view[1], view[2])
		for i in WARMUP_FRAMES:
			await process_frame
		var start := Time.get_ticks_usec()
		for i in SAMPLE_FRAMES:
			await process_frame
		var ms := (Time.get_ticks_usec() - start) / 1000.0 / SAMPLE_FRAMES
		var draws := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var objects := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_OBJECTS_IN_FRAME)
		var prims := vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		var shadow := vp.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		print("%-12s %6d %8d %9.0f %13d %9.1f" % [view[0], draws, objects, prims / 1000.0, shadow, ms])
		if _shots != "":
			vp.get_texture().get_image().save_jpg(_shots.path_join("%s.jpg" % view[0]), 0.9)
	quit()


func _print_scene_stats(main: Node) -> void:
	var meshes := 0
	var multimeshes := 0
	var surfaces := 0
	var lights := 0
	var shadowed := 0
	var labels := 0
	var particles := 0
	var materials := {}
	for node in main.find_children("*", "", true, false):
		if node is MeshInstance3D and node.mesh:
			meshes += 1
			surfaces += node.mesh.get_surface_count()
			for s in node.mesh.get_surface_count():
				materials[node.mesh.surface_get_material(s)] = true
		elif node is MultiMeshInstance3D:
			multimeshes += 1
		elif node is Light3D and not node is DirectionalLight3D:
			lights += 1
			if node.shadow_enabled:
				shadowed += 1
		elif node is Label3D:
			labels += 1
		elif node is CPUParticles3D or node is GPUParticles3D:
			particles += 1
	print("scene: %d mesh instances (%d surfaces, %d materials), %d multimeshes, %d lights (%d shadowed), %d labels, %d particle systems" % [meshes, surfaces, materials.size(), multimeshes, lights, shadowed, labels, particles])

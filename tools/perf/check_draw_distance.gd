extends SceneTree
## Checks that DrawDistance never leaves out something you can see. Draws the
## block from places all over the ground floor and galleries, once as the game
## does and once with everything behind the walls put back, and compares the
## pictures. Needs a real renderer, and a small window is plenty:
##
##     godot --path . --resolution 320x180 --rendering-method gl_compatibility --script res://tools/perf/check_draw_distance.gd
##
## Add `-- shots=/some/dir` to save the pairs that differ, `seed=2` for other
## places, and `views=40` for more of them. Exits with 1 if any view differs.
## What moves by itself in a shader (screens, say) is mostly told apart by
## drawing the first picture twice, but look at a small difference before
## believing it.

const MAX_DIFFERENT := 0.004

var _shots := ""
var _seed := 1
var _views := 24


func _initialize() -> void:
	# Nothing needs drawing while it loads.
	RenderingServer.render_loop_enabled = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
		elif arg.begins_with("seed="):
			_seed = int(arg.trim_prefix("seed="))
		elif arg.begins_with("views="):
			_views = int(arg.trim_prefix("views="))
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	_run.call_deferred(main)


func _run(main: Node) -> void:
	for i in 12:
		await process_frame
	var camera := Camera3D.new()
	camera.far = 600.0
	main.add_child(camera)
	camera.make_current()
	for kind: String in ["GPUParticles3D", "CPUParticles3D", "CanvasLayer"]:
		for node in main.find_children("*", kind, true, false):
			node.set("visible", false)
	# The holo-tree never holds still.
	for node in main.find_children("Holo*", "Node3D", true, false):
		(node as Node3D).visible = false
	var distance := get_first_node_in_group(DrawDistance.GROUP) as DrawDistance
	paused = true
	RenderingServer.render_loop_enabled = true
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	var bad := 0
	for i in _views:
		var where := _somewhere(rng, i)
		camera.look_at_from_position(where[0], where[1])
		distance.sweep()
		var as_played := await _picture()
		distance.show_all()
		var all := await _picture()
		distance.sweep()
		var again := await _picture()
		var share := _different(as_played, all, again)
		var verdict := "ok" if share <= MAX_DIFFERENT else "DIFFERENT"
		print("%-9s %5.2f%%  from %s to %s" % [verdict, share * 100.0, where[0], where[1]])
		if share > MAX_DIFFERENT:
			bad += 1
			if _shots != "":
				as_played.save_png(_shots.path_join("%02d-played.png" % i))
				all.save_png(_shots.path_join("%02d-all.png" % i))
	print("Draw distance: %s" % ("OK" if bad == 0 else "%d of %d views differ" % [bad, _views]))
	quit(0 if bad == 0 else 1)


## [eye, look-at]: the concourse, the shop row and the corridor behind it, both
## galleries and the atrium floor in turn, on each side.
func _somewhere(rng: RandomNumberGenerator, i: int) -> Array[Vector3]:
	var frame := Megablock.side_frame(i % 4)
	var eye := Vector3(rng.randf_range(-28.0, 28.0), 1.8, 0.0)
	var aim := Vector3(rng.randf_range(-30.0, 30.0), rng.randf_range(0.0, 5.0), -20.0)
	match (i / 4) % 5:
		0:
			eye.z = rng.randf_range(21.0, 31.0)
			aim.z = 36.0
		1:
			eye.z = 42.5 if i % 3 == 0 else rng.randf_range(33.5, 39.0)
		2:
			eye = Vector3(eye.x * 0.6, FirstFloor.FLOOR_Y + 1.7, rng.randf_range(18.6, 20.6))
		3:
			eye = Vector3(eye.x * 0.6, SecondFloor.FLOOR_Y + 1.7, rng.randf_range(18.6, 20.6))
		4:
			eye = Vector3(eye.x * 0.6, 1.8, rng.randf_range(2.0, 17.0))
			aim = Vector3(aim.x, aim.y * 3.2, 36.0)
	return [frame * eye, frame * aim]


func _picture() -> Image:
	for i in 2:
		await process_frame
	return root.get_texture().get_image()


static func _different(played: Image, all: Image, again: Image) -> float:
	var count := 0
	var total := 0
	for y in range(0, played.get_height(), 2):
		for x in range(0, played.get_width(), 2):
			var pixel := played.get_pixel(x, y)
			total += 1
			if _apart(pixel, all.get_pixel(x, y)) > 0.15 and _apart(pixel, again.get_pixel(x, y)) < 0.05:
				count += 1
	return float(count) / total


static func _apart(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)

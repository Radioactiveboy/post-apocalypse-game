extends SceneTree
## Looks at the televisions that aren't at the Kawaraban, in the real game
## scene: that each is there, playing, heard near it and not from far off, on
## the same moment as the rest, and off in a power cut. With a real renderer
## it can save a picture of each:
##
##     godot --headless --path . --script res://tools/news/screens.gd
##     godot --path . --script res://tools/news/screens.gd -- shots=/tmp/screens only=bar

## [name, area, the set's parent, eye from it, what's looked at]
const PLACES: Array = [
	["concourse", "", "PublicScreen1", Vector3(-4.5, 1.8, 7.5), Vector3(0.0, 3.9, 0.6)],
	["atrium", "", "PublicScreen1", Vector3(-4.0, 1.8, -8.5), Vector3(0.0, 3.9, -0.6)],
	["north", "", "PublicScreen2", Vector3(4.0, 1.8, -8.5), Vector3(0.0, 3.9, -0.6)],
	["buns", "", "FukuBuns", Vector3(0.6, 1.75, 1.4), Vector3(-3.0, 1.9, 3.7)],
	["pods", "", "SleepPods", Vector3(-1.4, 1.75, 0.9), Vector3(-1.8, 2.0, 4.4)],
	["residents", "", "Residents", Vector3(-1.4, 1.75, 0.9), Vector3(2.7, 2.1, 3.9)],
	["bar", BaselineBoozer.AREA, "", Vector3(-0.6, 1.75, -4.2), Vector3(4.6, 1.9, -7.6)],
	["laundrette", Laundrette.AREA, "", Vector3(-1.6, 1.75, -1.0), Vector3(4.0, 1.9, -3.8)],
]

var _shots := ""
var _only := ""
var _failed := 0
var _camera: Camera3D
var _player: Node3D


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await create_timer(1.0).timeout
	_player = get_first_node_in_group("player") as Node3D
	AtriumEvents.find(self).set_process(false)
	_camera = Camera3D.new()
	_camera.fov = 66.0
	main.add_child(_camera)
	_camera.make_current()
	if _shots != "":
		for layer in main.get_children():
			if layer is CanvasLayer:
				(layer as CanvasLayer).visible = false
	for place: Array in PLACES:
		if _only.is_empty() or place[0] in _only.split(","):
			await _look(main, place)
	print("Screens: ", "OK" if _failed == 0 else "%d FAILED" % _failed)
	quit(mini(_failed, 1))


func _look(main: Node, place: Array) -> void:
	var where: Node3D
	if place[1] == "":
		where = main.find_child(place[2], true, false) as Node3D
	else:
		if current_scene.has_method("close_menus"):
			current_scene.call("close_menus")
		var loader := get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
		loader.travel(place[1])
		while loader.is_busy():
			await process_frame
		await create_timer(0.4).timeout
		where = loader.interior() as Node3D
	_check(where != null, "%s is there" % place[0])
	if where == null:
		return
	var tv := _set_in(where)
	_check(tv != null, "with a television")
	if tv == null:
		return
	_camera.make_current()
	_camera.look_at_from_position(where.to_global(place[3]), where.to_global(place[4]))
	await create_timer(0.8).timeout
	# With pictures the clock's a pretend one and the sound's isn't.
	if _shots == "":
		_check(tv.voice.playing or tv.reel.is_card() or tv.reel.time > tv.station.clip.get_length(), "you can hear it")
		_check(absf(tv.voice.get_playback_position() - tv.reel.time) < 0.35 or not tv.voice.playing, "in time with the picture")
	if _shots != "":
		while tv.reel.at != 0 or tv.reel.time < 4.0:
			tv.reel.advance(0.2)
		await create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_shots.path_join(place[0] + ".png"))
		print("saved ", place[0])
		return
	tv._glass.set_shader_parameter("energy", 0.0)
	await create_timer(0.2).timeout
	_check(not tv.voice.playing, "and not in a power cut")
	tv._glass.set_shader_parameter("energy", 1.2)
	_camera.global_position += Vector3(0.0, 60.0, 0.0)
	await create_timer(0.2).timeout
	_check(not tv.voice.playing, "nor from a long way off")


func _set_in(where: Node) -> NewsTv:
	for node in where.find_children("*", "Node3D", true, false):
		if node is NewsTv:
			return node
	return null


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])

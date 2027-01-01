extends SceneTree
## Shows the opening film (OpeningFilm) without going through the menu: as
## stills at the times asked for, or start to finish to be written out as a
## video. Needs a display (xvfb-run will do).
##
##     godot --path . --script res://tools/opening/film.gd -- shots=/tmp/film at=3,8.5,13
##     godot --path . --script res://tools/opening/film.gd -- set=orbit shots=/tmp/film at=30,40
##     godot --path . --script res://tools/opening/film.gd --write-movie /tmp/film.avi --fixed-fps 30 -- from=0 to=92
##
## `set` (foundry, orbit or ride) films that one without the game round it,
## which is a lot quicker. Also after `--`: "skip=<seconds>" skips it then, as E does; "size=1920x1080";
## "sound" with --write-movie for a video that's only good for its sound.

var _args := {}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		_args[argument.get_slice("=", 0)] = argument.get_slice("=", 1)
	ProjectSettings.set_setting("editor/movie_writer/video_quality", 0.95)
	var size := String(_args.get("size", "1280x720")).split("x")
	root.size = Vector2i(int(size[0]), int(size[1]))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	(_one_set if _args.has("set") else _run).call_deferred()


## One place by itself, with no words or fades.
func _one_set() -> void:
	DirAccess.make_dir_recursive_absolute(_args["shots"])
	var which: int = ["foundry", "orbit", "ride"].find(_args["set"])
	root.positional_shadow_atlas_size = 0
	var stage: RideStage = [OpeningFoundry, OpeningOrbit, OpeningRide][which].new()
	root.add_child(stage)
	for at: String in String(_args["at"]).split(","):
		for k in 12:
			# Only the last few want drawing.
			RenderingServer.render_loop_enabled = k > 9
			var time := float(at) - 1.0 + (k + 1) / 12.0
			var shot := OpeningScript.shot_at(float(at))
			var row: Array = OpeningScript.SHOTS[shot]
			stage.time = time - 1.0 / 12.0
			if which == OpeningScript.Set.FOUNDRY:
				var foundry := stage as OpeningFoundry
				foundry.handset.screen = OpeningHandset.Screen.TALKING if time > OpeningScript.ANSWERED else OpeningHandset.Screen.RINGING
				foundry.speaking = not OpeningScript.said(time).is_empty()
			stage.move(int(row[2]) + clampf((time - float(row[0])) / (OpeningScript.shot_end(shot) - float(row[0])), 0.0, 0.9999), 1.0 / 12.0)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%05.1f.png" % [_args["shots"], float(at)])
	quit()


func _run() -> void:
	var began := Time.get_ticks_msec()
	SaveGame.prepare_new()
	OpeningFilm.wanted = true
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	print("world up ", Time.get_ticks_msec() - began)
	current_scene.get_node("AutoSave").set_process(false)
	var film := OpeningFilm.find(self)
	while not film.running:
		await process_frame
	if _args.has("sound"):
		# Only the sound's wanted: nothing's drawn, so it's done in a minute or two.
		RenderingServer.render_loop_enabled = false
	print("film ready ", Time.get_ticks_msec() - began, " frame ", Engine.get_process_frames())
	if _args.has("shots"):
		await _stills(film)
	else:
		await _through(film)
	quit()


func _stills(film: OpeningFilm) -> void:
	DirAccess.make_dir_recursive_absolute(_args["shots"])
	film._score.stop()
	film.set_process(false)
	Engine.max_fps = 0
	for at: String in String(_args["at"]).split(","):
		# A second's run up to it, for whatever moves.
		var time := maxf(float(at) - 0.8, 0.0)
		film.time = time
		for k in 8:
			film.time = lerpf(time, float(at), (k + 1) / 8.0)
			for stage: RideStage in film._stages.values():
				stage.time = film.time
			film._speak()
			film._play(0.1)
			film._canvas.queue_redraw()
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%05.1f.png" % [_args["shots"], float(at)])
		print("shot ", at)


func _through(film: OpeningFilm) -> void:
	var from := float(_args.get("from", "0"))
	var to := float(_args.get("to", "92"))
	if from > 0.0:
		film.time = from
		film._score.seek(from)
	while film.time < to and is_instance_valid(film) and not film.over:
		if _args.has("skip") and film.time >= float(_args["skip"]):
			film.skip()
		await process_frame
	if to > OpeningScript.LENGTH or _args.has("skip"):
		await create_timer(to - film.time if not _args.has("skip") else 5.0).timeout
	print("locked: ", current_scene.get_node("Player").get("input_locked"), "  paused: ", paused, "  quest: ", current_scene.get_node("Player").quests.is_active("get_home"))

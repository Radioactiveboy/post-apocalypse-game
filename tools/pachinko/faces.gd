extends SceneTree
## Photographs PachinkoFace for the machines standing in the parlour
## (TengokuKit.face()): assets/pachinko/face_<model>.webp. Run it again after
## changing the machines' art or their pins.
##
##   xvfb-run godot --rendering-method gl_compatibility --path . --script res://tools/pachinko/faces.gd
##
## With `-- play=<seconds> out=<folder>` it plays each machine for a while and
## saves a picture of that instead, to look at.

const OUT := "res://assets/pachinko/face_%s.webp"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var seconds := 0.0
	var folder := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("play="):
			seconds = float(argument.trim_prefix("play="))
		elif argument.begins_with("out="):
			folder = argument.trim_prefix("out=")
	for model in Tengoku.MODELS:
		var view := SubViewport.new()
		view.size = Vector2i(PachinkoFace.SIZE)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var board := PachinkoBoard.new(model, 0.5, 7)
		board.reels = [7, 7, 7] if seconds <= 0.0 else board.reels
		var face := PachinkoFace.new()
		face.setup(board)
		face.tray = 0 if seconds <= 0.0 else 120
		view.add_child(face)
		if folder != "":
			if model["id"] == "raijin":
				board._win()
			elif model["id"] == "koi":
				board.heaven = 5
				board.holds = 3
			face.firing = true
			face.power = 0.85 if model["id"] == "raijin" else 0.42
			for i in int(seconds * 60.0):
				if board.can_shoot():
					board.shoot(face.power)
				board.advance(1.0 / 60.0)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		if folder != "":
			image.save_png(folder.path_join("face_%s.png" % model["id"]))
		else:
			image.save_webp(ProjectSettings.globalize_path(OUT % model["id"]), true, 0.92)
		view.queue_free()
	quit()

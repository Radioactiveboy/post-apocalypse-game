extends SceneTree
## Pictures of the pay phone's screen (PhoneScreen) without the game behind
## it, so they take seconds. Needs a real renderer.
##
##     godot --path . --script res://tools/phones/screens.gd --fixed-fps 60 -- out=/tmp/phone
##     (and again with --rendering-method gl_compatibility)
##
## "only=" picks them by comma, by the names below.

const SHOTS: Array[String] = ["directory", "ringing", "recording", "hello", "choices", "lost", "found", "over", "later", "menu"]


class Somebody extends Node:
	var input_locked := false
	var inventory := Inventory.new()
	var stats := SurvivalStats.new()
	func refresh_prompt() -> void:
		pass


var _out := "/tmp/phone"
var _only: PackedStringArray = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	var stage := Node.new()
	root.add_child(stage)
	current_scene = stage
	var who := Somebody.new()
	stage.add_child(who)
	who.inventory.add("imperial_kin", 12)
	# Nothing's drawn while it waits: this needs --fixed-fps.
	RenderingServer.render_loop_enabled = false
	for shot in SHOTS:
		if not _only.is_empty() and not shot in _only:
			continue
		DialogueState.flags = {}
		if shot in ["later", "menu"]:
			for flag: String in [HomeCall.CUT_OFF, HomeCall.CALLED, "home_promised", "drax_known"]:
				DialogueState.set_flag(flag)
		var screen := PhoneScreen.open_for(who)
		screen._voice.volume_db = -80.0
		await _frames(50)
		match shot:
			"ringing":
				screen._dial(PhoneBook.HOME)
				await _frames(215)
			"recording":
				screen._dial("2200")
				await _until(func() -> bool: return screen.state == PhoneScreen.State.RECORDING)
				await _frames(150)
			"hello", "choices", "lost", "found", "menu":
				screen._dial(PhoneBook.HOME)
				await _until(func() -> bool: return screen.state == PhoneScreen.State.TALK)
				if shot != "hello" and shot != "menu":
					screen._go({"choices": "neighbour", "lost": "lost", "found": "lost"}[shot])
				if shot == "found":
					screen.tune = screen.station + 0.01
				if shot in ["hello", "choices", "menu"]:
					await _until(func() -> bool: return screen._is_said())
				await _frames(40 if shot != "found" else 190)
			"over":
				screen._dial(PhoneBook.HOME)
				await _until(func() -> bool: return screen.state == PhoneScreen.State.TALK)
				screen._end("CALL ENDED")
				await _frames(110)
		await _save(shot)
		screen.free()
	who.stats.free()
	quit()


func _save(called: String) -> void:
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(called + ".png"))
	RenderingServer.render_loop_enabled = false


func _until(done: Callable) -> void:
	for k in 1200:
		if done.call():
			return
		await process_frame


func _frames(count: int) -> void:
	for k in count:
		await process_frame

extends SceneTree
## Photographs the things from Unclaimed Effects (UnclaimedThings) for the
## slip and the book, on nothing, to assets/unclaimed/things. Needs a real
## renderer:
##
##     godot --path . --rendering-method gl_compatibility --script res://tools/unclaimed/thumbs.gd
##
## Then import them (godot --headless --import).

const OUT := "res://assets/unclaimed/things"
const SIZE := 192


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var stage := UnclaimedStage.new(Vector2i(SIZE, SIZE) * 2)
	stage.stretch = false
	root.add_child(stage)
	var all: Array = UnclaimedFiles.ISSUE.keys()
	for hand: String in UnclaimedFiles.ids():
		all += UnclaimedFiles.items(hand)
	for id: String in all:
		var thing := UnclaimedThings.make(id)
		thing.rotation.y = 0.22
		stage.world.add_child(thing)
		var box := thing.get_aabb()
		var middle := box.get_center()
		stage.look(middle + Vector3(0.0, 0.95, 3.0), middle, rad_to_deg(2.0 * atan(maxf(box.size.x, box.size.y) * 0.58 / 3.0)))
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := stage.viewport.get_texture().get_image()
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		image.save_png(OUT.path_join(id + ".png"))
		thing.free()
	print("done")
	quit()

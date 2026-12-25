extends SceneTree
## Takes the pictures of the gacha toys (GachaToys) that the machine and the
## album show, on nothing, to assets/gacha/toys. Needs a real renderer:
##
##     godot --path . --rendering-method gl_compatibility --script res://tools/gacha/thumbs.gd
##
## Then import them (godot --headless --import).

const OUT := "res://assets/gacha/toys"
const SIZE := 192


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var stage := GachaStage.new(Vector2i(SIZE, SIZE) * 2)
	stage.stretch = false
	root.add_child(stage)
	stage.look(Vector3(0.0, 0.62, 3.4), Vector3(0.0, 0.47, 0.0), 19.0)
	for id: String in GachaToys.FOLK.keys() + GachaSets.SETS.values().reduce(func(all: Array, entry: Dictionary) -> Array: return all + (entry["items"] as Dictionary).keys(), []):
		var toy := GachaToys.make(id)
		toy.rotation.y = 0.28
		stage.world.add_child(toy)
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := stage.viewport.get_texture().get_image()
		image.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
		image.save_png(OUT.path_join(id + ".png"))
		toy.free()
	print("done")
	quit()

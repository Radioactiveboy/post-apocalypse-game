extends SceneTree
## Shows NPC clips side by side, to check how they look on the model:
##
##     godot --path . --script res://tools/character/clip_gallery.gd -- shots=/tmp/clips
##
## saves two pictures of every row of clips, from the front and the side.
## "only=Sit,Eat" picks clips. Benches, walls and counters stand in where a clip expects one.

const PER_ROW := 6
const MOMENTS: Array[float] = [0.6, 2.2]

var _only: PackedStringArray = []
var _shots := "/tmp/clips"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
		elif arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_shots)
	root.size = Vector2i(1500, 620)
	var stage := Node3D.new()
	root.add_child(stage)
	_light(stage)
	var clips := _only
	if clips.is_empty():
		var source := (load(Npc.CLIPS_PATH) as PackedScene).instantiate()
		clips = (source.find_children("*", "AnimationPlayer")[0] as AnimationPlayer).get_animation_list()
		source.free()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.9
	stage.add_child(camera)
	for first in range(0, clips.size(), PER_ROW):
		var row := Node3D.new()
		stage.add_child(row)
		for i in mini(PER_ROW, clips.size() - first):
			_person(row, clips[first + i], (i - (PER_ROW - 1) * 0.5) * 1.18)
		for view in 2:
			for body: Node3D in row.get_children():
				body.rotation.y = PI + deg_to_rad(-35.0 if view == 0 else -90.0)
			camera.position = Vector3(0.0, 1.6, 8.0)
			camera.look_at(Vector3(0.0, 0.95, 0.0))
			for frame in int(MOMENTS[view] * 30.0):
				await physics_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [_shots, first / PER_ROW, ["front", "side"][view]], 0.9)
		row.queue_free()
	quit()


func _person(row: Node3D, clip: String, x: float) -> void:
	var holder := Node3D.new()
	holder.position.x = x
	row.add_child(holder)
	var model := CharacterModel.new()
	model.model_path = Npc.MODEL_PATH
	model.extra_clips_path = Npc.CLIPS_PATH
	holder.add_child(model)
	if not model.use_clip("idle", clip):
		push_error("No clip called " + clip)
	if clip.begins_with("Sit") and clip != "Sit_Ground" or clip == "Stand_Up":
		_block(holder, Vector3(0.9, 0.49, 0.44), Vector3(0.0, 0.245, 0.48))
	elif clip.begins_with("Lean_Wall"):
		_block(holder, Vector3(0.9, 2.2, 0.06), Vector3(0.0, 1.1, 0.36))
	var label := Label3D.new()
	label.text = clip.replace("_", " ")
	label.pixel_size = 0.0022
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 2.15
	label.no_depth_test = true
	holder.add_child(label)


func _block(holder: Node3D, size: Vector3, at: Vector3) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.position = at
	holder.add_child(box)


func _light(stage: Node3D) -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.21, 0.23)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.6
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45.0, 35.0, 0.0)
	stage.add_child(sun)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	floor_mesh.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.33, 0.33, 0.34)
	plane.material = paint
	ground.add_child(floor_mesh)
	stage.add_child(ground)

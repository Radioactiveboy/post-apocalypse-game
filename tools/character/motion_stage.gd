extends SceneTree
## Walks a character through a set course (setting off, stopping, turning,
## circling somebody, backing off, jogging, sprinting) to see how they move
## and to measure how far their planted feet slide.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/character/motion_stage.gd
##
## prints how far planted feet slide in each part. To film it instead, leave out --headless
## and add --write-movie course.avi. "only=walk,back" picks parts. "guard" does
## a course of their own with the fists up (GuardStance).

## Name, seconds, speed (m/s), way of travel and way of facing: "ahead" the
## same, "circle" round the middle facing it, or degrees off the facing.
const PARTS: Array[Array] = [
	["stand", 1.5, 0.0, 0.0],
	["walk", 3.0, 1.6, 0.0],
	["stop", 1.2, 0.0, 0.0],
	["turn", 2.4, 0.0, "spin"],
	["circle_left", 3.0, 1.9, 90.0],
	["circle_right", 3.0, 1.9, -90.0],
	["back", 2.5, 1.6, 180.0],
	["diagonal", 2.0, 1.6, 45.0],
	["jog", 2.5, 4.0, 0.0],
	["sprint", 2.0, 6.5, 0.0],
	["pull_up", 1.5, 0.0, 0.0],
]
const GUARD_PARTS: Array[Array] = [
	["stand", 2.0, 0.0, 0.0],
	["edge_in", 2.0, 0.65, 0.0],
	["advance", 2.0, 2.1, 0.0],
	["rush", 1.5, 2.9, 0.0],
	["edge_back", 2.0, 0.65, 180.0],
	["retreat", 2.0, 2.2, 180.0],
	["circle_left", 3.0, 1.3, 90.0],
	["circle_right", 3.0, 1.3, -90.0],
	["turn", 2.4, 0.0, "spin"],
]
## A foot may be carrying them with its ball this low (m).
const LOW := 0.03

var _only: PackedStringArray = []
var _on_guard := false
var _body: CharacterBody3D
var _model: CharacterModel
var _camera: Camera3D
var _label: Label
var _balls: Array[BoneAttachment3D] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
		elif arg == "guard":
			_on_guard = true
	_run.call_deferred()


func _run() -> void:
	_build()
	for i in 10:
		await physics_frame
	var facing := Vector3.FORWARD
	for part in GUARD_PARTS if _on_guard else PARTS:
		if not _only.is_empty() and not String(part[0]) in _only:
			continue
		_label.text = String(part[0]).replace("_", " ")
		var tracks: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
		var ticks := int(part[1] * 60.0)
		var spin_goal := facing
		for tick in ticks:
			var delta := 1.0 / 60.0
			var wanted := Vector3.ZERO
			if part[3] is String:
				# A quarter turn, a pause, and half a turn back.
				if tick == 10:
					spin_goal = facing.rotated(Vector3.UP, PI * 0.5)
				elif tick == 80:
					spin_goal = facing.rotated(Vector3.UP, -PI * 0.5)
				_model.face_direction(spin_goal, delta)
			else:
				if String(part[0]).begins_with("circle"):
					var inward := _body.global_position.direction_to(_middle)
					facing = Vector3(inward.x, 0.0, inward.z).normalized()
				_model.face_direction(facing, delta)
				wanted = facing.rotated(Vector3.UP, deg_to_rad(part[3])) * float(part[2])
			_body.velocity = _body.velocity.move_toward(wanted, 12.0 * maxf(wanted.length(), 1.6) * delta)
			_body.move_and_slide()
			_model.update_locomotion(_body.velocity.length(), true, 6.5)
			var eye := _body.global_position + Vector3(2.6, 1.3, 3.4)
			_camera.global_position = eye
			_camera.look_at(_body.global_position + Vector3(0.0, 0.9, 0.0))
			await physics_frame
			for i in 2:
				tracks[i].append(_balls[i].global_position)
		if part[3] is String:
			facing = -_model.global_basis.z
		_middle = _body.global_position + facing * 2.2
		_report(part[0], tracks)
	quit()


var _middle := Vector3.FORWARD * 2.2


## The lower foot is the one carrying them. Walking, it should be still nearly
## all the time; running, only between flights.
func _report(name: String, tracks: Array[PackedVector3Array]) -> void:
	var slide := 0.0
	var still := 0
	var count := tracks[0].size() - 1
	for i in range(1, count + 1):
		var best := INF
		for track in tracks:
			if track[i].y < LOW + 0.02:
				var step := track[i] - track[i - 1]
				best = minf(best, Vector2(step.x, step.z).length() * 60.0)
		if best < INF:
			slide += best
			still += 1 if best < 0.15 else 0
	print("%-13s the foot they stand on slides %.2f m/s on average, and is still %d%% of the time" % [name, slide / count, roundi(100.0 * still / count)])


func _build() -> void:
	root.size = Vector2i(960, 720)
	var stage := Node3D.new()
	root.add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.21, 0.23)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.5
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120.0, 120.0)
	var paint := StandardMaterial3D.new()
	var tile := Image.create(64, 64, false, Image.FORMAT_RGB8)
	tile.fill(Color(0.32, 0.32, 0.33))
	tile.fill_rect(Rect2i(0, 0, 64, 2), Color(0.16, 0.16, 0.17))
	tile.fill_rect(Rect2i(0, 0, 2, 64), Color(0.16, 0.16, 0.17))
	tile.generate_mipmaps()
	paint.albedo_texture = ImageTexture.create_from_image(tile)
	paint.uv1_scale = Vector3(240.0, 240.0, 1.0)
	plane.material = paint
	floor_mesh.mesh = plane
	ground.add_child(floor_mesh)
	stage.add_child(ground)
	_body = CharacterBody3D.new()
	var capsule := CollisionShape3D.new()
	var round_shape := CapsuleShape3D.new()
	round_shape.radius = 0.35
	round_shape.height = 1.8
	capsule.shape = round_shape
	capsule.position.y = 0.92
	_body.add_child(capsule)
	_model = CharacterModel.new()
	_model.model_path = "res://assets/characters/player.glb"
	_model.extra_clips_path = "res://assets/characters/player_combat.glb"
	_body.add_child(_model)
	if _on_guard:
		_model.enable_guard()
		_model.fighting = true
	stage.add_child(_body)
	for side: String in ["l", "r"]:
		var ball := BoneAttachment3D.new()
		_model.get_skeleton().add_child(ball)
		ball.bone_name = "ball_" + side
		_balls.append(ball)
	_camera = Camera3D.new()
	_camera.fov = 38.0
	stage.add_child(_camera)
	_camera.make_current()
	_label = Label.new()
	_label.position = Vector2(24.0, 18.0)
	_label.add_theme_font_size_override("font_size", 34)
	root.add_child(_label)

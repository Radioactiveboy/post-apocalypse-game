extends SceneTree
## Puts the real player (scripts/player.gd) through their moves by pressing
## the game's own keys: every weapon and gun held, carried about, swung and
## fired; crouching, jumping, landing and rolling. For filming a before and an
## after from the same camera, and for measuring how far planted feet slide.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/character/player_stage.gd
##
## prints how far feet slide in each part. "only=bat,crouch" picks parts. To
## film, leave out --headless and add frames=DIR for a numbered .jpg of every
## other tick (30 a second), "view=front" or "view=side" for the camera, and
## "size=640x480".

## Name -> what's in the hand, and what's pressed when: [seconds, action,
## held for (s)]. "yaw" turns the view by that many degrees instead.
const PARTS := {
	"bat": ["nail_bat", 7.6, [[1.0, "move_forward", 1.6], [3.4, "attack", 0.05], [3.8, "attack", 0.05], [5.8, "move_left", 1.2]]],
	"pole": ["scaffold_pole", 7.6, [[1.0, "move_forward", 1.6], [3.4, "attack", 0.05], [3.8, "attack", 0.05], [5.8, "move_left", 1.2]]],
	"carry_bat": ["nail_bat", 1.4, [[0.4, "move_forward", 1.0]]],
	"carry_pole": ["scaffold_pole", 1.4, [[0.4, "move_forward", 1.0]]],
	"pipe": ["lead_pipe", 5.6, [[0.6, "move_forward", 1.2], [2.6, "attack", 0.05], [2.95, "attack", 0.05]]],
	"wrench": ["pipe_wrench", 6.0, [[0.6, "move_forward", 1.2], [2.6, "attack", 0.05], [3.2, "attack", 0.05]]],
	"cleaver": ["meat_cleaver", 5.6, [[0.6, "move_forward", 1.2], [2.6, "attack", 0.05], [2.95, "attack", 0.05]]],
	"shiv": ["shiv", 5.2, [[0.6, "move_forward", 1.2], [2.6, "attack", 0.05], [2.85, "attack", 0.05]]],
	"baton": ["rune_baton", 5.2, [[0.6, "move_forward", 1.2], [2.6, "attack", 0.05], [2.85, "attack", 0.05]]],
	"swing_walking": ["nail_bat", 4.0, [[0.4, "move_forward", 3.2], [1.4, "attack", 0.05], [2.4, "attack", 0.05]]],
	"sprint_bat": ["nail_bat", 3.4, [[0.3, "move_forward", 2.3], [0.3, "sprint", 2.3]]],
	"block_bat": ["nail_bat", 3.0, [[0.4, "block", 2.0], [1.0, "move_left", 1.0]]],
	"shotgun": ["rune_shotgun", 9.4, [[0.8, "move_forward", 1.2], [2.6, "aim", 3.6], [3.4, "attack", 0.05], [4.4, "move_left", 0.9], [5.4, "attack", 0.05], [6.6, "reload", 0.05]]],
	"smg": ["rune_smg", 7.4, [[0.6, "move_forward", 1.0], [2.0, "aim", 2.6], [2.6, "attack", 0.6], [3.6, "move_right", 0.9], [5.0, "reload", 0.05]]],
	"pistol": ["rune_pistol", 7.4, [[0.6, "move_forward", 1.0], [2.0, "aim", 2.8], [2.6, "attack", 0.05], [3.1, "attack", 0.05], [3.6, "move_back", 0.9], [5.2, "reload", 0.05]]],
	"sprint_gun": ["rune_smg", 3.4, [[0.3, "move_forward", 2.3], [0.3, "sprint", 2.3]]],
	"crouch": ["", 9.6, [[0.6, "crouch", 0.05], [2.2, "move_forward", 1.8], [4.4, "move_left", 1.5], [6.2, "move_back", 1.5], [8.4, "crouch", 0.05]]],
	"crouch_bat": ["nail_bat", 5.0, [[0.4, "crouch", 0.05], [1.6, "move_forward", 1.8], [4.0, "attack", 0.05]]],
	"jump": ["", 2.4, [[0.6, "jump", 0.05]]],
	"jump_run": ["", 4.0, [[0.3, "move_forward", 3.0], [0.3, "sprint", 3.0], [1.4, "jump", 0.05]]],
	"jump_walk": ["", 3.6, [[0.3, "move_forward", 2.8], [1.3, "jump", 0.05]]],
	"roll": ["", 2.4, [[0.5, "move_forward", 1.7], [0.9, "dodge", 0.05]]],
	"roll_back": ["", 2.4, [[0.8, "dodge", 0.05]]],
}
const VIEWS := {
	"front": Vector3(-2.3, 1.45, -3.3), "side": Vector3(-4.2, 1.3, 0.0), "back": Vector3(1.8, 1.7, 3.6),
	"close": Vector3(-1.7, 1.6, -2.5), "over": Vector3(-1.5, 2.2, 2.3), "hands": Vector3(-0.35, 1.25, -1.5), "right": Vector3(2.4, 1.4, -1.2),
}
## A foot may be carrying them with its ball this low (m).
const LOW := 0.05

var _only: PackedStringArray = []
var _frames := ""
var _view := "front"
var _player: CharacterBody3D
var _camera: Camera3D
var _label: Label
var _balls: Array[BoneAttachment3D] = []
var _shot := 0


func _initialize() -> void:
	root.size = Vector2i(640, 480)
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"only":
				_only = value.split(",")
			"frames":
				_frames = value
				DirAccess.make_dir_recursive_absolute(value)
			"view":
				_view = value
			"size":
				root.size = Vector2i(int(value.get_slice("x", 0)), int(value.get_slice("x", 1)))
	InputSetup.register()
	_run.call_deferred()


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	_build(stage)
	await _ticks(20)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for part: String in PARTS:
		if _only.is_empty() or part in _only:
			await _play(part)
	quit()


func _play(part: String) -> void:
	var plan: Array = PARTS[part]
	_player.equipment.clear_slot("weapon")
	if plan[0] != "":
		_player.equipment.wear("weapon", plan[0])
		if Guns.is_gun(plan[0]):
			_player.gun.loaded[plan[0]] = 3
			_player.inventory.add(Guns.DEFS[plan[0]]["ammo"], 30)
	_player.global_position = Vector3.ZERO
	_player.velocity = Vector3.ZERO
	_player.stats.reset()
	_player._model.rotation.y = 0.0
	_label.text = part.replace("_", " ")
	await _ticks(40)
	var tracks: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var speeds := PackedFloat32Array()
	for tick in int(float(plan[1]) * 60.0):
		for press: Array in plan[2]:
			if tick == int(float(press[0]) * 60.0):
				_press(press[1], true)
			elif tick == int((float(press[0]) + float(press[2])) * 60.0):
				_press(press[1], false)
		_player.stats.stamina = 100.0
		await physics_frame
		_camera.global_position = _player.global_position + VIEWS[_view]
		_camera.look_at(_player.global_position + Vector3(0.0, 0.95, 0.0))
		_camera.current = true
		if _frames != "" and tick % 2 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [_frames, _shot], 0.9)
			_shot += 1
		for i in 2:
			tracks[i].append(_balls[i].global_position)
		speeds.append(Vector2(_player.velocity.x, _player.velocity.z).length())
	_report(part, tracks)
	if _player.is_crouching():
		_press("crouch", true)
		_press("crouch", false)
	_press("move_forward", false)
	await _ticks(20)


func _press(action: String, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = down
	Input.parse_input_event(event)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


## The lower foot is the one carrying them: it should be still.
func _report(part: String, tracks: Array[PackedVector3Array]) -> void:
	var slide := 0.0
	var counted := 0
	var still := 0
	for i in range(1, tracks[0].size()):
		var best := INF
		for track in tracks:
			if track[i].y < LOW:
				var step := track[i] - track[i - 1]
				best = minf(best, Vector2(step.x, step.z).length() * 60.0)
		if best < INF:
			slide += best
			counted += 1
			still += 1 if best < 0.15 else 0
	print("%-14s the foot they stand on slides %.2f m/s on average, and is still %d%% of the time" % [part, slide / maxi(counted, 1), roundi(100.0 * still / maxi(counted, 1))])


func _build(stage: Node3D) -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.21, 0.23)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.55
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 215.0, 0.0)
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
	_player = (load("res://scripts/player.gd") as GDScript).new()
	stage.add_child(_player)
	for side: String in ["l", "r"]:
		var ball := BoneAttachment3D.new()
		_player._model.get_skeleton().add_child(ball)
		ball.bone_name = "ball_" + side
		_balls.append(ball)
	_camera = Camera3D.new()
	_camera.fov = 34.0
	stage.add_child(_camera)
	_label = Label.new()
	_label.position = Vector2(16.0, 10.0)
	_label.add_theme_font_size_override("font_size", 26)
	root.add_child(_label)

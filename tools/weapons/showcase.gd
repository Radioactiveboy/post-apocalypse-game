extends SceneTree
## Puts the survivor in a bare lit room with a training dummy and has him
## swing every melee weapon through its combo, checking each blow lands and
## saving a screenshot of each move at the moment of impact. Needs a real
## renderer (not --headless):
##
##     godot --path . --script res://tools/weapons/showcase.gd -- shots=/tmp/weapon-shots
##     godot --path . --rendering-method gl_compatibility --script res://tools/weapons/showcase.gd -- shots=/tmp/weapon-shots
##
## Prints one line per move ("HIT" or "MISS" with the damage dealt).

const MODEL := "res://assets/characters/player.glb"
const COMBAT_CLIPS := "res://assets/characters/player_combat.glb"

var _shots := ""
var _body: CharacterBody3D
var _fists: Fists
var _equipment := Equipment.new()
var _dummy: TrainingDummy
var _camera: Camera3D
var _landed := 0.0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
	if _shots != "":
		DirAccess.make_dir_recursive_absolute(_shots)
	# Nodes only get _ready() once the tree is running.
	_setup.call_deferred()


func _setup() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	_build_room(stage)
	_body = CharacterBody3D.new()
	stage.add_child(_body)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.9
	_body.add_child(shape)
	var model := CharacterModel.new()
	model.model_path = MODEL
	model.extra_clips_path = COMBAT_CLIPS
	_body.add_child(model)
	var stats := SurvivalStats.new()
	_body.add_child(stats)
	_fists = Fists.new()
	_body.add_child(_fists)
	_fists.bind(_body, stats, model)
	_fists.landed.connect(func(_target: Node3D, damage: float) -> void: _landed += damage)
	var gear := GearVisuals.new()
	_body.add_child(gear)
	gear.bind(model, _equipment)
	_equipment.changed.connect(func() -> void: _fists.arm(_equipment.get_item("weapon")))
	_dummy = TrainingDummy.new()
	_dummy.position = Vector3(0.0, 0.0, -1.0)
	stage.add_child(_dummy)
	_camera = Camera3D.new()
	_camera.fov = 50.0
	stage.add_child(_camera)
	_camera.look_at_from_position(Vector3(-3.0, 1.55, -1.2), Vector3(0.0, 1.05, -0.4))
	physics_frame.connect(func() -> void:
		_body.velocity = Vector3.DOWN
		_body.move_and_slide()
		model.update_locomotion(0.0, _body.is_on_floor(), 6.0))
	_run.call_deferred(stats)


func _build_room(stage: Node3D) -> void:
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(20.0, 0.2, 20.0)
	floor_shape.shape = box
	floor_shape.position.y = -0.1
	floor_body.add_child(floor_shape)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20.0, 20.0)
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = Color(0.22, 0.21, 0.2)
	concrete.roughness = 0.9
	plane.material = concrete
	floor_mesh.mesh = plane
	floor_body.add_child(floor_mesh)
	stage.add_child(floor_body)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.48, 0.45)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)
	var key := DirectionalLight3D.new()
	key.light_color = Color(1.0, 0.82, 0.6)
	key.light_energy = 1.6
	key.shadow_enabled = true
	key.rotation_degrees = Vector3(-50.0, -40.0, 0.0)
	stage.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.light_color = Color(0.6, 0.75, 1.0)
	rim.light_energy = 0.8
	rim.rotation_degrees = Vector3(-20.0, 150.0, 0.0)
	stage.add_child(rim)


func _run(stats: SurvivalStats) -> void:
	for i in 20:
		await process_frame
	var failures := 0
	# Slow time right down, so a slow software renderer still catches the
	# moment of impact.
	Engine.time_scale = 0.1
	for weapon: String in Weapons.DEFS:
		_equipment.wear("weapon", weapon)
		await _frames(30)
		var def: Dictionary = Weapons.DEFS[weapon]
		for move: String in Weapons.combo(weapon):
			stats.reset()
			_landed = 0.0
			_fists.punch(Vector3.FORWARD, move)
			var impact: float = def["moves"][move]["impact"] / def["playback"]
			await create_timer(impact).timeout
			await _frames(2)
			if _shots != "":
				var image := root.get_texture().get_image()
				image.save_png("%s/%s.png" % [_shots, move])
			await create_timer(def["moves"][move]["length"] / def["playback"]).timeout
			print("%s %s %s %.0f" % [weapon, move, "HIT" if _landed > 0.0 else "MISS", _landed])
			if _landed <= 0.0:
				failures += 1
			await _frames(20)
	# An idle shot of each weapon held, for the grip.
	if _shots != "":
		_camera.look_at_from_position(Vector3(-1.3, 1.4, -0.9), Vector3(0.0, 1.0, 0.0))
		for weapon: String in Weapons.DEFS:
			_equipment.wear("weapon", weapon)
			await _frames(20)
			root.get_texture().get_image().save_png("%s/idle_%s.png" % [_shots, weapon])
	print("SHOWCASE DONE, %d misses" % failures)
	quit(1 if failures > 0 else 0)


func _frames(count: int) -> void:
	for i in count:
		await process_frame

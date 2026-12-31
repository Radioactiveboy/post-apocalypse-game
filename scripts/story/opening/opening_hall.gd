class_name OpeningHall
extends Node3D
## The last of the opening film, in the game itself: the survivor walks in
## through the transit gate, off the carrier and up to where the game starts,
## with its driver telling them to get a move on. Two shots, and the second
## ends where the game's own camera is.

## Round the carrier's nose, and in.
const FROM := Vector3(-2.3, 0.1, 45.2)
const BY := Vector3(-0.7, 0.1, 43.4)
const DRIVER := Vector3(2.15, 0.0, 44.95)
## How long they take to walk it, from the start of the scene (s).
const WALK := 6.4
const GLIDE := 2.6

var camera: Camera3D

var _player: Node3D
var _model: CharacterModel
var _gate: TransitGate
var _driver: CharacterModel
var _light: OmniLight3D
var _time := 0.0
var _shot := -1
var _before: Camera3D
var _to := Vector3.ZERO
var _paces: AudioStreamPlayer
var _pace := 0


func bind(player: Node3D) -> void:
	_player = player
	_model = player.get_node("Model")
	_to = player.global_position
	_gate = TransitGate.find(get_tree())
	_before = get_viewport().get_camera_3d()
	camera = Camera3D.new()
	camera.name = "OpeningCamera"
	camera.near = 0.08
	camera.far = _before.far if _before else 500.0
	add_child(camera)
	_paces = AudioStreamPlayer.new()
	_paces.bus = &"SFX"
	_paces.volume_db = -14.0
	add_child(_paces)


## Sets the place up, while there's nothing to see.
func dress() -> void:
	if _gate:
		_gate.set_open(true)
	_add_driver()
	_light = RideStage.lamp(self, Vector3(1.1, 2.5, 42.4), Color(1.0, 0.86, 0.68), 1.5, 5.0)
	_light.light_specular = 0.2
	_player.global_position = FROM
	camera.make_current()
	move(0, 0.0)


func _add_driver() -> void:
	_driver = CharacterModel.new()
	_driver.model_path = Npc.MODEL_PATH
	_driver.extra_clips_path = Npc.CLIPS_PATH
	_driver.always_smooth = true
	_driver.position = DRIVER
	add_child(_driver)
	NpcLook.apply(_driver, {
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "jujube_newsboy_cap", "rehmanpolanski_moustache_viking"],
		"face": NpcCast.face_for({"seed": 412, "race": "caucasian", "age": 0.6}),
		"top": Color(0.45, 0.3, 0.18), "hat": Color(0.24, 0.2, 0.17), "hair": Color(0.6, 0.55, 0.5), "build": 1.12,
	})
	_driver.use_clip("idle", "Idle_Hands_On_Hips")
	_driver.rotation_degrees.y = 12.0


func say(text: String) -> void:
	if _driver and _driver.face:
		_driver.face.talk(text, {"pitch": 110.0, "vowels": "aeo", "rasp": 0.5, "rate": 1.1})


func move(shot: int, delta: float) -> void:
	_time += delta
	var gone := clampf(_time / WALK, 0.0, 1.0)
	# Stops gently.
	gone = 1.0 - pow(1.0 - gone, 1.35)
	var at := FROM.lerp(BY, gone).lerp(BY.lerp(_to, gone), gone)
	var way := at - _player.global_position
	var speed := at.distance_to(_player.global_position) / delta if delta > 0.0 else 0.0
	_player.global_position = at
	_model.face_direction(way if way.length() > 0.004 else Vector3.FORWARD, delta)
	_model.update_locomotion(minf(speed, 1.8), true, 6.5)
	var pace := int(at.distance_to(FROM) / 0.72)
	if pace != _pace:
		_pace = pace
		_paces.stream = CombatSounds.hit(false)
		_paces.pitch_scale = randf_range(0.42, 0.5)
		_paces.play()
	_driver.update_locomotion(0.0, true, 6.0)
	_driver.look_at_point(at + Vector3.UP * 1.6)
	if shot == 0:
		var on := clampf(_time / 4.8, 0.0, 1.0)
		camera.fov = 46.0
		camera.global_position = Vector3(lerpf(-1.9, -1.5, on), lerpf(1.3, 1.5, on), lerpf(39.9, 38.9, on))
		camera.look_at(Vector3(lerpf(0.5, 0.2, on), 1.75, 44.9))
		return
	if _shot != shot:
		_shot = shot
		_time = maxf(_time, 4.8)
	_player.call("_update_camera", delta)
	var over := smoothstep(0.0, 1.0, clampf((_time - 5.6) / GLIDE, 0.0, 1.0))
	# From over his shoulder, past him, and in behind you.
	var from := Transform3D(Basis.IDENTITY, Vector3(2.95, 1.8, 45.95)).looking_at(Vector3(-0.1, 1.4, 36.0))
	var to := _before.global_transform
	var past := Vector3(2.9, 1.75, 43.6)
	camera.global_transform = Transform3D(from.basis.slerp(to.basis.orthonormalized(), over), from.origin.lerp(past, over).lerp(past.lerp(to.origin, over), over))
	camera.fov = lerpf(50.0, _before.fov, over)


## Back to the game. The gate shuts behind you, unless it's all been skipped.
func finish(skipped: bool) -> void:
	_player.global_position = _to
	_model.snap_facing(Vector3.FORWARD)
	_model.look_ahead()
	_player.reset_physics_interpolation()
	if is_instance_valid(_before):
		_before.make_current()
	if _light:
		_light.create_tween().tween_property(_light, "light_energy", 0.0, 0.01 if skipped else 1.5)
	if _driver and skipped:
		_driver.queue_free()
		_driver = null
	if _gate == null:
		return
	if skipped:
		_gate.set_open(false)
	elif _driver:
		await _gate.close()
		if is_instance_valid(_driver):
			_driver.queue_free()

class_name OpeningHall
extends Node3D
## The last of the opening film, in the game itself: set down off the carrier
## inside the transit gate, the survivor's knocking four days of foundry off
## their clothes when its driver tells them to get a move on. Two shots: that,
## and walking up to where the game starts, which ends where the game's own
## camera is.

## In front of the carrier's nose.
const STAND := Vector3(-0.75, 0.1, 44.3)
const FACING := Vector3(-0.28, 0.0, -1.0)
const DRIVER := Vector3(1.75, 0.0, 44.75)
## When the second shot starts, when they set off, and when they're there (s).
const CUT := 4.8
const SETS_OFF := 5.1
const THERE := 8.1
const GLIDE := 2.6
## Dusting off: each [when, how long a stroke takes, how many, which bit].
enum Bit { SLEEVE, LEGS, HANDS }
const STROKES: Array = [[0.0, 0.46, 3, Bit.SLEEVE], [1.55, 0.48, 4, Bit.LEGS], [3.62, 0.34, 2, Bit.HANDS]]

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
var _pose: OpeningPose
var _dust: Array[CPUParticles3D] = []
var _pats: AudioStreamPlayer
var _struck := -1
var _steps: AudioStreamPlayer
var _feet: Array[int] = []
var _down := -1
var _since := 0.0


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
	_steps = _player_of(WorldSounds.takes("footstep_walk", WorldSounds.WALK_TAKES), -9.0)
	var pats := AudioStreamRandomizer.new()
	pats.random_pitch = 1.12
	for k in 3:
		pats.add_stream(-1, load("res://assets/audio/opening/pat_%d.ogg" % (k + 1)))
	_pats = _player_of(pats, -7.0)


func _player_of(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	var out := AudioStreamPlayer.new()
	out.stream = stream
	out.bus = &"SFX"
	out.volume_db = volume
	out.max_polyphony = 3
	add_child(out)
	return out


## Sets the place up, while there's nothing to see.
func dress() -> void:
	if _gate:
		_gate.set_open(true)
	_add_driver()
	_light = RideStage.lamp(self, Vector3(-0.2, 2.5, 42.3), Color(1.0, 0.86, 0.68), 2.3, 6.0)
	_light.light_specular = 0.2
	_player.global_position = STAND
	_model.snap_facing(FACING.normalized())
	_pose = OpeningPose.new()
	_pose.character = _model
	_pose.lean = 0.0
	_pose.open_hands()
	_model.get_skeleton().add_child(_pose)
	for k in 2:
		var puff := ShiftFx.dust_burst(12, 0.07)
		puff.lifetime = 1.5
		puff.initial_velocity_max = 0.8
		puff.scale_amount_min = 0.12
		puff.scale_amount_max = 0.5
		puff.color = Color(0.62, 0.5, 0.38, 0.34)
		add_child(puff)
		_dust.append(puff)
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
	if shot != _shot:
		_shot = shot
		if shot == 1:
			_time = maxf(_time, CUT)
			_let_hands_go()
			_driver.use_clip("idle", "Talk_Argue")
	# Off gently, and stops gently.
	var gone := clampf((_time - SETS_OFF) / (THERE - SETS_OFF), 0.0, 1.0)
	gone = lerpf(gone, smoothstep(0.0, 1.0, gone), 0.55)
	var at := STAND.lerp(_to, gone)
	var speed := at.distance_to(_player.global_position) / delta if delta > 0.0 else 0.0
	_player.global_position = at
	if speed > 0.1:
		_model.face_direction(_to - STAND, delta)
	elif _time > THERE:
		_model.face_direction(Vector3.FORWARD, delta)
	_model.update_locomotion(minf(speed, 1.8), true, 6.5)
	_listen(speed, delta)
	_driver.update_locomotion(0.0, true, 6.0)
	_driver.look_at_point(at + Vector3.UP * 1.6)
	if shot == 0:
		_dust_off(_time - 0.25)
		var on := clampf(_time / CUT, 0.0, 1.0)
		camera.fov = 35.0
		camera.global_position = Vector3(lerpf(-1.75, -1.5, on), lerpf(1.25, 1.42, on), lerpf(40.3, 40.75, on))
		camera.look_at(Vector3(lerpf(0.05, 0.25, on), lerpf(1.18, 1.3, on), 44.6))
		return
	# It was only ever for his face.
	_light.light_energy = 2.3 * (1.0 - smoothstep(CUT, CUT + 1.0, _time))
	_player.call("_update_camera", delta)
	var over := smoothstep(0.0, 1.0, clampf((_time - 5.7) / GLIDE, 0.0, 1.0))
	# From over his shoulder, past him, and in behind you.
	var from := Transform3D(Basis.IDENTITY, Vector3(2.95, 1.8, 45.95)).looking_at(Vector3(-0.1, 1.4, 36.0))
	var to := _before.global_transform
	var past := Vector3(2.9, 1.75, 43.6)
	camera.global_transform = Transform3D(from.basis.slerp(to.basis.orthonormalized(), over), from.origin.lerp(past, over).lerp(past.lerp(to.origin, over), over))
	camera.fov = lerpf(50.0, _before.fov, over)


## Slaps the foundry off: a sleeve, both legs, and then the hands.
func _dust_off(t: float) -> void:
	if _pose == null:
		return
	# As they'd say it: -Z in front, +X to the right.
	var frame := Transform3D(Basis.looking_at(FACING.normalized()), _player.global_position)
	var bit := Bit.SLEEVE
	var stroke := 0.0
	var count := -1
	for row: Array in STROKES:
		if t >= float(row[0]):
			bit = row[3]
			var into := (t - float(row[0])) / float(row[1])
			stroke = fmod(into, 1.0) if into < float(row[2]) else 1.0
			count = int(row[3]) * 10 + mini(int(into), int(row[2]) - 1)
	# Down quick, and back up off it.
	var sweep := smoothstep(0.0, 0.5, stroke)
	var off := 0.07 * (1.0 - smoothstep(0.02, 0.18, stroke)) + 0.07 * smoothstep(0.55, 0.9, stroke)
	var right := Vector3(0.24, 0.86, -0.08)
	var left := Vector3(-0.24, 0.86, -0.08)
	var right_way := Vector3(-0.2, 0.0, -1.0)
	var left_way := Vector3(0.2, 0.0, -1.0)
	var right_fingers := Vector3.DOWN
	var left_fingers := Vector3.DOWN
	var lean := 0.0
	var bow := 0.2
	match bit:
		Bit.SLEEVE:
			left = Vector3(0.02, 1.10, -0.31)
			left_way = Vector3.UP
			left_fingers = Vector3(1.0, -0.1, 0.1)
			right = Vector3(-0.25, 1.17, -0.17).lerp(Vector3(0.0, 1.17, -0.31), sweep) + Vector3(0.0, off, -off * 0.5)
			right_way = Vector3(0.0, 0.7, 0.7)
			right_fingers = Vector3(-1.0, 0.0, 0.0)
			lean = 0.06
			bow = 0.34
		Bit.LEGS:
			var down := Vector3(0.0, lerpf(0.98, 0.70, sweep), lerpf(-0.19, -0.25, sweep) - off)
			right = down + Vector3(0.13, 0.0, 0.0)
			left = down + Vector3(-0.13, 0.03, 0.0)
			right_way = Vector3.LEFT
			left_way = Vector3.RIGHT
			right_fingers = Vector3(0.0, -1.0, -0.12)
			left_fingers = Vector3(0.0, -1.0, -0.12)
			lean = 0.46
			bow = 0.25
		Bit.HANDS:
			var apart := 0.030 + 1.3 * off
			right = Vector3(apart, 1.12, -0.32 + 0.05 * sweep)
			left = Vector3(-apart, 1.12, -0.32 - 0.05 * sweep)
			right_way = Vector3(0.0, 1.0, 0.1)
			left_way = right_way
			right_fingers = Vector3(-0.15, 0.1, -1.0)
			left_fingers = Vector3(0.15, 0.1, -1.0)
			lean = 0.03
			bow = 0.12
	if t > 4.3:
		# That'll have to do.
		right = Vector3(0.25, 0.86, -0.06)
		left = Vector3(-0.25, 0.86, -0.06)
		right_way = Vector3(-0.2, 0.0, -1.0)
		left_way = Vector3(0.2, 0.0, -1.0)
		right_fingers = Vector3.DOWN
		left_fingers = Vector3.DOWN
		bow = 0.0
	var settle := 1.0 if _pose.right_at == Vector3.INF else 1.0 - exp(-get_process_delta_time() * 19.0)
	_pose.right_at = frame * right if settle == 1.0 else _pose.right_at.lerp(frame * right, settle)
	_pose.left_at = frame * left if settle == 1.0 else _pose.left_at.lerp(frame * left, settle)
	_pose.right_way = _pose.right_way.slerp((frame.basis * right_way).normalized(), settle).normalized()
	_pose.left_way = _pose.left_way.slerp((frame.basis * left_way).normalized(), settle).normalized()
	_pose.right_fingers = _pose.right_fingers.slerp((frame.basis * right_fingers).normalized(), settle).normalized()
	_pose.left_fingers = _pose.left_fingers.slerp((frame.basis * left_fingers).normalized(), settle).normalized()
	_pose.lean = lerpf(_pose.lean, lean, settle * 0.4)
	_pose.bow = lerpf(_pose.bow, bow, settle * 0.4)
	_model.look_at_point(DRIVER + Vector3.UP * 1.65 if t > 4.2 else frame * Vector3(0.0, 0.9, -0.7))
	if count != _struck and stroke > 0.14 and count >= 0:
		_struck = count
		_pats.play()
		for k in 2:
			if bit == Bit.LEGS or k == 0:
				_dust[k].global_position = (_pose.right_at if k == 0 else _pose.left_at) - frame.basis.z * 0.05
				_dust[k].restart()


func _let_hands_go() -> void:
	if _pose:
		_pose.queue_free()
		_pose = null
	_model.look_ahead()


## A step each time a foot comes down, the way Footsteps hears the player's.
func _listen(speed: float, delta: float) -> void:
	_since += delta
	var skeleton := _model.get_skeleton()
	if skeleton == null:
		return
	if _feet.is_empty():
		for bone in Footsteps.FOOT_BONES:
			_feet.append(skeleton.find_bone(bone))
	var left := (skeleton.global_transform * skeleton.get_bone_global_pose(_feet[0]).origin).y
	var right := (skeleton.global_transform * skeleton.get_bone_global_pose(_feet[1]).origin).y
	var lower := _down
	if left < right - Footsteps.SWAP:
		lower = 0
	elif right < left - Footsteps.SWAP:
		lower = 1
	if lower != _down:
		_down = lower
		if speed > Footsteps.MIN_SPEED and _since > 0.25:
			_since = 0.0
			_steps.volume_db = -9.0 - 4.0 * (1.0 - clampf(speed / 1.3, 0.0, 1.0))
			_steps.play()


## Back to the game. The gate shuts behind you, unless it's all been skipped.
func finish(skipped: bool) -> void:
	_let_hands_go()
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

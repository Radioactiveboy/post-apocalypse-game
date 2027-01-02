class_name PowerStart
extends Node3D
## What you see when a switch in the motor room is thrown (PowerLevers): it
## drags, arcs, and slams home; the power goes down the cable to number one;
## her brakes let go, and she turns for the first time since the night of the
## gas. Then what it cost, somewhere else in the block (ChoiceBackdrop).
##
## It's only for show. LiftPower.take() has been called by the time this
## starts, so leaving it early (E or Esc), or not living to the end of it,
## changes nothing.
##
## Child of MotorRoom, in its frame.

signal finished

const SLAM := 1.5
const CABLE := 2.3
const MACHINE := 3.7
const TURNING := 4.5
const COST := 8.3
const DONE := 13.3
const GRACE := 0.5

var time := 0.0

var _room: MotorRoom
var _player: Node
var _which := 0
var _camera: Camera3D
var _before: Camera3D
var _hidden: Array[CanvasLayer] = []
var _cues := {}
var _shake := 0.0
var _over := false
var _cost: CanvasLayer


static func play(room: MotorRoom, player: Node, which: int) -> PowerStart:
	var show_ := PowerStart.new()
	show_.name = "PowerStart"
	show_._room = room
	show_._player = player
	show_._which = which
	room.add_child(show_)
	return show_


func _ready() -> void:
	_before = get_viewport().get_camera_3d()
	_camera = Camera3D.new()
	_camera.name = "PowerCamera"
	_camera.near = 0.05
	_camera.far = 60.0
	add_child(_camera)
	_camera.make_current()
	_player.set("input_locked", true)
	(_player as Node3D).visible = false
	for node in get_tree().current_scene.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if layer.visible and not layer is MachineScreen and not layer is LoadingScreen:
			layer.hide()
			_hidden.append(layer)
	_film()


func _process(delta: float) -> void:
	time += delta
	# Somebody may have started talking since.
	var lines := get_tree().get_first_node_in_group(OverheardLines.GROUP) as CanvasLayer
	if lines and lines.visible:
		lines.hide()
		_hidden.append(lines)
	_shake = move_toward(_shake, 0.0, delta * 1.6)
	_work()
	if time < COST:
		_film()
	if time > DONE or _player.stats.dead:
		finish()


func _input(event: InputEvent) -> void:
	if time < GRACE or not event.is_pressed() or event.is_echo():
		return
	if event.is_action("ui_cancel") or event.is_action("interact") or event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()
		# Past the machine, to what it cost; then past that.
		if time < COST:
			_settle()
			time = COST
		else:
			finish()


func _exit_tree() -> void:
	_give_back()


func finish() -> void:
	if _over:
		return
	_settle()
	_give_back()
	finished.emit()
	queue_free()


## Everything as it'll be from now on.
func _settle() -> void:
	_room.levers.set_thrown(_which, true)
	_room.levers.light_bar(1.0)
	_room.light_cable(1.0)
	_room.start_up(1.0)


func _give_back() -> void:
	if _over:
		return
	_over = true
	for layer: Variant in _hidden:
		if is_instance_valid(layer):
			(layer as CanvasLayer).show()
	if is_instance_valid(_player):
		_player.set("input_locked", false)
		(_player as Node3D).visible = true
		if _player.is_inside_tree():
			_player.call("refresh_prompt")
	if is_instance_valid(_before) and _before.is_inside_tree():
		_before.make_current()


# --- What happens ----------------------------------------------------------------------

## True once, when it's time.
func _cue(called: String, at: float) -> bool:
	if time < at or _cues.has(called):
		return false
	_cues[called] = true
	return true


func _work() -> void:
	if time >= COST:
		if _cue("cost", COST):
			_settle()
			_show_cost()
		return
	var levers := _room.levers
	# It's stuck, and then it isn't.
	var drag := 0.07 * smoothstep(0.35, 0.95, time) + 0.01 * sin(time * 60.0) * smoothstep(0.35, 0.9, time) * float(time < 1.0)
	var swing := pow(clampf((time - 1.1) / (SLAM - 1.1), 0.0, 1.0), 2.2)
	var bounce := 0.035 * absf(sin((time - SLAM) * 24.0)) * exp(-(time - SLAM) * 9.0) if time > SLAM else 0.0
	levers.pose(_which, lerpf(drag, 1.0, swing) - bounce)
	var home := levers.switch_at(_which)
	if _cue("creak", 0.35):
		_sound("relay_2", home, -6.0)
	if _cue("arc", 0.8):
		levers.arc(_which, true, 0.5)
		levers.sparks(_which, true)
		_zap(home)
	if _cue("slam", SLAM):
		levers.arc(_which, false, 0.3)
		levers.sparks(_which, false)
		_zap(home)
		_sound("contactor", home, 4.0)
		_shake = 1.0
	levers.light_bar(smoothstep(SLAM, SLAM + 0.35, time) * (1.0 + 0.25 * exp(-(time - SLAM) * 5.0) * sin(time * 30.0)))
	_room.light_cable(clampf((time - SLAM - 0.3) / (MACHINE - SLAM - 0.5), 0.0, 1.0))
	if _cue("brakes", MACHINE + 0.25):
		_sound("gear_home", _room.to_global(Vector3(MotorRoom.MACHINES[0], 1.3, MotorRoom.BACK)), 5.0)
		_room.puff()
		_shake = 0.6
	if _cue("turn", TURNING):
		_sound("relay_1", _room.to_global(Vector3(MotorRoom.MACHINES[0], 1.3, MotorRoom.BACK)), 0.0)
	_room.start_up(clampf((time - MACHINE) / (COST - 0.9 - MACHINE), 0.0, 1.0))


func _sound(file: String, at: Vector3, volume_db: float) -> void:
	LiftKit.sound(_room, file, _room.to_local(at), volume_db, 24.0)


func _zap(at: Vector3) -> void:
	var player := WorldSounds.emitter(_room, 4.0, 3.0, 24.0)
	player.position = _room.to_local(at)
	player.stream = load("res://assets/audio/sfx/wire_spark_%d.ogg" % randi_range(1, 3))
	player.finished.connect(player.queue_free)
	player.play()


func _show_cost() -> void:
	_cost = CanvasLayer.new()
	_cost.name = "Cost"
	_cost.layer = 7
	add_child(_cost)
	var def: Dictionary = LiftPower.DEFS[LiftPower.ALL[_which]]
	var back := ChoiceBackdrop.new()
	back.shade = Vector3(0.35, 0.0, 0.45)
	_cost.add_child(back)
	back.show_choice("motor_room_" + LiftPower.ALL[_which], -1.0)
	back.say(def["title"], def["after"])


# --- The camera ------------------------------------------------------------------------

func _film() -> void:
	var from: Vector3
	var to: Vector3
	var wide := 50.0
	if time < CABLE:
		# Over the grip, going in.
		var t := smoothstep(0.0, CABLE, time)
		var x := PowerLevers.ACROSS[_which]
		from = _room.levers.transform * Vector3(x + lerpf(0.62, 0.46, t), lerpf(1.62, 1.5, t), lerpf(-1.5, -1.22, t))
		to = _room.levers.transform * Vector3(x, lerpf(1.34, 1.1, smoothstep(1.0, SLAM, time)), -0.1)
	elif time < MACHINE:
		# Along the floor with it.
		var t := smoothstep(CABLE, MACHINE, time)
		from = Vector3(13.3, 0.95, 51.9).lerp(Vector3(11.5, 1.05, 52.3), t)
		to = Vector3(14.9, 0.45, 53.7).lerp(Vector3(12.9, 0.75, 54.6), t)
		wide = 58.0
	else:
		# And up at her.
		var t := smoothstep(MACHINE, COST, time)
		from = Vector3(10.95, 1.0, 52.9).lerp(Vector3(11.4, 1.75, 52.45), t)
		to = Vector3(13.05, 1.25, 55.2).lerp(Vector3(13.2, 1.45, 55.3), t)
		wide = 56.0
	var jolt := Vector3(sin(time * 71.0), sin(time * 83.0 + 1.0), 0.0) * 0.016 * _shake * _shake
	_camera.fov = wide
	_camera.look_at_from_position(_room.to_global(from + jolt), _room.to_global(to + jolt * 0.5))


# --- Sparks ------------------------------------------------------------------------------

static func make_sparks(count: int) -> CPUParticles3D:
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.emitting = false
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.amount = count
	sparks.lifetime = 0.7
	sparks.direction = Vector3(0.0, 0.5, -1.0)
	sparks.spread = 62.0
	sparks.initial_velocity_min = 1.2
	sparks.initial_velocity_max = 4.2
	sparks.gravity = Vector3(0.0, -9.0, 0.0)
	sparks.particle_flag_align_y = true
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.2
	var streak := BoxMesh.new()
	streak.size = Vector3(0.003, 0.03, 0.003)
	streak.material = Scenery.glow(Color(1.0, 0.72, 0.32), 5.0)
	sparks.mesh = streak
	return sparks

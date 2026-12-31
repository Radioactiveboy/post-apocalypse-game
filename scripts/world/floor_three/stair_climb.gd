class_name StairClimb
extends RideStage
## The way up to Floor 3, as RideScreen films it: through your own eyes, in
## one go. One of Brick's lads shoves the gate open, and it's through it, up
## past everything the Kings have put on the stair, round the landing, and out
## at the top behind the last sandbags with the war going on ahead.
##
## It's shot where it happens. The stair (ThreeWell) and all that's up it are
## Floor 3's own, loaded by then, and the camera stops where you're left stood
## (FloorThree.arrival). Only the hall at the bottom isn't there any more, so
## that's stood back up: Floor 2's own (FloorThreeStair), gate and all.
##
## Everything here is in the world as it stands, not a set of its own, so it's
## the game's own view that's filmed (RideScreen).

## How far along the gate starts to open and is open, and you go and stop.
const GATE_TIME := Vector2(0.17, 0.4)
const WALK_TIME := Vector2(0.36, 0.95)
## How far it swings, and where on it he's shoving: along it from the hinge,
## and clear of the back of it (m).
const OPEN := deg_to_rad(97.0)
const SHOVES_AT := 1.3
const CLEAR := 0.52
const EYE := 1.62
## Metres to a pace, for the bob.
const PACE := 0.72
const LOOK_AHEAD := 2.1
## The way you walk, in FloorThreeStair's frame (x, z), between the bags.
const WAY: Array[Vector2] = [
	Vector2(-0.75, 21.9), Vector2(-1.2, 23.4), Vector2(-1.45, 25.1), Vector2(-1.9, 26.9), Vector2(-1.35, 28.5), Vector2(-1.2, 29.6),
	Vector2(-0.5, 30.05), Vector2(0.35, 29.8), Vector2(0.95, 28.9), Vector2(1.0, 27.6), Vector2(0.6, 26.2), Vector2(0.35, 25.2), Vector2(0.2, 24.6),
]

## Found once AreaLoader's put it up. Black till then.
var floor_three: FloorThree
var hall: FloorThreeStair
var hauler: CharacterModel

var _way := Curve3D.new()
var _before: Camera3D
var _player: Node3D
var _hidden: Array[CanvasLayer] = []
var _steps: AudioStreamPlayer
var _creak: AudioStreamPlayer
var _pace := 0.0
var _last := Vector3.INF


func _init() -> void:
	super()
	on_location = true


func _build() -> void:
	for k in WAY.size():
		var before := WAY[maxi(k - 1, 0)]
		var after := WAY[mini(k + 1, WAY.size() - 1)]
		var lean := (after - before) / 6.0
		_way.add_point(Vector3(WAY[k].x, 0.0, WAY[k].y), Vector3(-lean.x, 0.0, -lean.y), Vector3(lean.x, 0.0, lean.y))
	_steps = AudioStreamPlayer.new()
	_steps.bus = &"SFX"
	_steps.volume_db = -9.0
	add_child(_steps)
	_creak = AudioStreamPlayer.new()
	_creak.bus = &"SFX"
	_creak.stream = load("res://assets/audio/ambience/distant_clang_2.ogg")
	_creak.volume_db = -5.0
	add_child(_creak)


func _film(along: float, delta: float) -> void:
	if floor_three == null:
		blink = 1.0
		_look_for_it()
		return
	# What's shouted up there would come out over the card's own words.
	for captions: CanvasLayer in get_tree().get_nodes_in_group(OverheardLines.GROUP):
		if captions.visible:
			captions.hide()
			_hidden.append(captions)
	var frame := hall.global_transform
	_open_gate(smoothstep(GATE_TIME.x, GATE_TIME.y, along), along, delta)
	var gone := clampf((along - WALK_TIME.x) / (WALK_TIME.y - WALK_TIME.x), 0.0, 1.0)
	# Off gently, and stopping gently.
	gone = lerpf(gone, smoothstep(0.0, 1.0, gone), 0.55) * _way.get_baked_length()
	_walk(gone / PACE)
	# A breath and a heartbeat.
	var sway := Vector3(sin(time * 0.9) * 0.014, sin(time * 1.7) * 0.012, 0.0)
	var here := _way.sample_baked(gone, true)
	here.y = ground(here) + EYE - absf(sin(_pace * PI)) * 0.045 + 0.02
	var there := _way.sample_baked(minf(gone + LOOK_AHEAD, _way.get_baked_length()), true)
	there.y = ground(there) + 1.3
	# At the gate till it's open, and out at the war at the end.
	there = Vector3(-1.45, 1.3, 25.1).lerp(there, smoothstep(WALK_TIME.x, WALK_TIME.x + 0.12, along))
	there = there.lerp(Vector3(-0.3, ThreeWell.TOP_Y + 1.5, 19.0), smoothstep(WALK_TIME.y - 0.2, WALK_TIME.y - 0.03, along))
	camera.fov = lerpf(64.0, 70.0, smoothstep(0.3, 0.5, along))
	camera.global_position = frame * (here + sway)
	camera.look_at(frame * (there + sway * 2.0))


## How high the stair is there (the slope of it, not the steps).
static func ground(at: Vector3) -> float:
	var up := clampf((at.z - ThreeWell.FOOT_Z) / (ThreeWell.LANDING_Z - ThreeWell.FOOT_Z), 0.0, 1.0)
	return ThreeWell.LANDING_Y * (up if at.x < -0.5 else 2.0 - up)


## Where he's stood with the gate that far open (radians), in the hall's
## frame: behind it, going round with it, and never where it's going.
static func shover_at(angle: float) -> Vector3:
	var hinge := Vector3(FloorThreeStair.GATE_X.x, 0.0, FloorThreeStair.BARRICADE_Z)
	return hinge + Basis(Vector3.UP, angle) * Vector3(SHOVES_AT, 0.0, CLEAR)


func _open_gate(open: float, along: float, delta: float) -> void:
	var angle := OPEN * open
	hall.gate.rotation.y = angle
	if open > 0.0 and open < 0.5 and not _creak.playing and along < GATE_TIME.y:
		_creak.pitch_scale = 0.55
		_creak.play()
	hauler.position = shover_at(angle)
	var speed := hauler.position.distance_to(_last) / delta if _last != Vector3.INF and delta > 0.0 else 0.0
	_last = hauler.position
	hauler.update_locomotion(minf(speed, 1.6), true, 6.0)
	# Facing the back of it, and then you.
	var way := Basis(Vector3.UP, angle) * Vector3.FORWARD
	if open >= 1.0:
		way = (hall.to_local(camera.global_position) - hauler.position) * Vector3(1.0, 0.0, 1.0)
	hauler.rotation.y = lerp_angle(hauler.rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-delta * 7.0))


## A footfall for each pace gone.
func _walk(paces: float) -> void:
	if floori(paces) != floori(_pace) and paces > 0.1:
		_steps.stream = CombatSounds.hit(false)
		_steps.pitch_scale = randf_range(0.42, 0.5)
		_steps.play()
	_pace = paces


# --- The place ------------------------------------------------------------------------------

func _look_for_it() -> void:
	var loader := get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	var there := loader.interior() as FloorThree if loader else null
	if there and there.is_node_ready() and not there.is_queued_for_deletion():
		set_up(there, loader.player)


func set_up(there: FloorThree, player: Node3D) -> void:
	floor_three = there
	hall = FloorThreeStair.new()
	hall.name = "Hall"
	hall.filmed = true
	add_child(hall)
	hauler = ThreeWell.king(hall, shover_at(0.0), 0.0, 0, "", false)
	hauler.always_smooth = true
	floor_three.kings.well.foot.visible = false
	floor_three.crew.open_fire()
	_player = player
	if _player:
		_player.visible = false
	for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var hud := node as CanvasLayer
		if hud.visible and (hud is Hud or hud is QuestTracker or hud is KinCounter or hud is Nameplates or hud is HiveClockDisplay or hud is OverheardLines or hud is GunSight or hud is StanceGauge):
			hud.hide()
			_hidden.append(hud)
	_before = get_viewport().get_camera_3d()
	camera.make_current()


## Hands the view back, and puts everything as it was.
func finish() -> void:
	if hall == null:
		return
	hall.queue_free()
	hall = null
	for layer in _hidden:
		if is_instance_valid(layer):
			layer.show()
	_hidden.clear()
	if is_instance_valid(_player):
		_player.visible = true
	if is_instance_valid(floor_three):
		floor_three.kings.well.foot.visible = true
	if is_instance_valid(_before):
		_before.make_current()


func move(along: float, delta: float) -> void:
	if floor_three == null or hall:
		super(along, delta)


func _exit_tree() -> void:
	finish()

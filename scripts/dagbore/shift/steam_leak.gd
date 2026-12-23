class_name SteamLeak
extends Node3D
## A burst main blowing steam right across the drive, and the valve that
## shuts it off: TURNS goes at the wheel. The node sits on the floor in the
## middle of the drive at the break, with -Z on into the workings.

signal shut

const TURNS := 3
const TURN_TIME := 0.95
const SOUNDS := "res://assets/audio/dagbore/"

@export var half_width := 2.6
@export var height := 3.4
## How far over the main comes down.
var main_x := -2.3
## Where the wheel is, and which way it faces (from this node).
var wheel_at := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(2.4, 1.3, 3.4))

var is_shut := false
var valve: DagboreSpot

var _turned := 0
var _busy := false
var _jets: Array[SteamVent] = []
var _blocker: StaticBody3D
var _wheel: Node3D
var _sound: AudioStreamPlayer3D
var _warned := false


func _ready() -> void:
	var pipe := MegablockKit.rusted_metal()
	var batch := MeshBatch.new()
	# The main comes down the wall, and it's split at shoulder height.
	batch.rod(pipe, 0.17, Vector3(main_x, height, 0.0), Vector3(main_x, 1.75, 0.0))
	batch.rod(pipe, 0.17, Vector3(main_x, 1.0, 0.0), Vector3(main_x, 0.0, 0.0))
	for y: float in [1.72, 1.02, 2.6]:
		batch.cylinder(pipe, 0.25, 0.1, Transform3D(Basis.IDENTITY, Vector3(main_x, y, 0.0)), true, false, 14)
	batch.box(MegablockKit.metal_panel(Color(0.3, 0.28, 0.26)), Vector3(0.5, 0.7, 0.12), wheel_at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.1)), false)
	batch.rod(pipe, 0.09, wheel_at * Vector3(0.0, 0.0, -0.1), wheel_at * Vector3(0.0, 0.0, 0.12), true)
	batch.rod(pipe, 0.09, wheel_at * Vector3(0.0, 0.3, -0.05), wheel_at * Vector3(0.0, height - wheel_at.origin.y, -0.05))
	batch.build(self, "Main", false)
	_wheel = Node3D.new()
	_wheel.transform = wheel_at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.16))
	add_child(_wheel)
	var rim := MeshBatch.new()
	var red := MegablockKit.metal_panel(Color(0.68, 0.13, 0.07))
	for i in 18:
		var a := TAU * i / 18.0
		var b := TAU * (i + 1) / 18.0
		rim.rod(red, 0.026, Vector3(cos(a), sin(a), 0.0) * 0.26, Vector3(cos(b), sin(b), 0.0) * 0.26)
		if i % 6 == 0:
			rim.rod(red, 0.02, Vector3.ZERO, Vector3(cos(a), sin(a), 0.0) * 0.26)
	rim.build(_wheel, "Wheel", false)
	valve = DagboreSpot.new()
	valve.name = "Valve"
	valve.verb = "Turn"
	valve.label = "Steam valve"
	valve.size = Vector3(1.8, 2.2, 1.8)
	valve.position = wheel_at.origin * Vector3(0.75, 0.0, 1.0)
	valve.marker = Vector3(wheel_at.origin.x * 0.25, wheel_at.origin.y, 0.0)
	valve.use = _turn
	add_child(valve)
	_sound = WorldSounds.emitter(self, 3.0, 1.5, 40.0)
	_sound.position = wheel_at.origin
	for spec: Array in [[1.4, Vector3(1.0, 0.0, 0.0), 2.6], [1.25, Vector3(1.0, 0.25, 0.12), 2.0], [1.55, Vector3(1.0, -0.2, -0.1), 2.0]]:
		var jet := SteamVent.new()
		jet.pulse = false
		jet.direction = spec[1]
		jet.strength = spec[2]
		jet.color = Color(0.8, 0.78, 0.74, 0.34)
		jet.position = Vector3(main_x + 0.15, spec[0], 0.0)
		add_child(jet)
		_jets.append(jet)
	_blocker = StaticBody3D.new()
	var wall := BoxShape3D.new()
	wall.size = Vector3(half_width * 2.0 + 2.0, height + 1.0, 1.3)
	var shape := CollisionShape3D.new()
	shape.shape = wall
	shape.position.y = height / 2.0
	_blocker.add_child(shape)
	add_child(_blocker)


func _physics_process(_delta: float) -> void:
	if is_shut or _warned:
		return
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player and absf(to_local(player.global_position).z) < 1.5 and absf(to_local(player.global_position).x) < half_width + 1.0:
		_warned = true
		player.emit_signal("message", "That would take your face off. There'll be a valve somewhere behind you")


func _turn(player: Node) -> void:
	if is_shut or _busy:
		return
	_busy = true
	player.input_locked = true
	var towards := to_global(wheel_at.origin) - (player as Node3D).global_position
	towards.y = 0.0
	var model := player.get_node("Model") as CharacterModel
	model.snap_facing(towards.normalized())
	_sound.stream = load(SOUNDS + "valve_turn.ogg")
	_sound.play()
	_turned += 1
	var tween := create_tween().set_parallel()
	tween.tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU * 0.55, TURN_TIME).set_trans(Tween.TRANS_SINE)
	await tween.finished
	if not (player.stats as SurvivalStats).dead:
		player.input_locked = false
	if _jets.size() > TURNS - _turned:
		_jets.pop_back().queue_free()
	_busy = false
	if _turned >= TURNS:
		set_shut()
		player.message.emit("The main coughs, spits, and gives up")
		shut.emit()
	else:
		player.message.emit("It gives a bit. Again")


## Off already.
func set_shut() -> void:
	if is_shut:
		return
	is_shut = true
	for jet in _jets:
		jet.queue_free()
	_jets.clear()
	_blocker.queue_free()
	valve.queue_free()

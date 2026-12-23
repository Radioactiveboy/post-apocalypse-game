class_name MineGenerator
extends DagboreSpot
## A drive's own generator: PULLS on the cord, and on the last of them it
## runs. The node sits on the floor in front of it; the machine's behind.

signal started

const PULLS := 3
const SOUNDS := "res://assets/audio/dagbore/"
const SAYS: Array[String] = ["It coughs. Again.", "It catches, thinks about it, and dies. Again."]

var is_running := false
var _pulled := 0
var _busy := false
var _sound: AudioStreamPlayer3D
var _flywheel: KitSpinner
var _tell: StandardMaterial3D
var _body: Node3D


func _init() -> void:
	verb = "Start"
	label = "Generator"
	size = Vector3(2.4, 2.2, 1.8)
	marker = Vector3(0.0, 1.5, -0.7)


func _ready() -> void:
	super()
	use = _pull
	var paint := MegablockKit.metal_panel(Color(0.6, 0.36, 0.1))
	var dark := MegablockKit.metal_panel(Color(0.18, 0.175, 0.17))
	var rust := MegablockKit.rusted_metal()
	_body = Node3D.new()
	_body.position = Vector3(0.0, 0.0, -1.5)
	add_child(_body)
	var batch := MeshBatch.new()
	batch.box(dark, Vector3(3.0, 0.24, 1.5), _put(0.0, 0.2, 0.0))
	batch.bevel_box(paint, Vector3(1.7, 1.15, 1.1), _put(-0.45, 0.92, 0.0), 0.07)
	for k in 7:
		batch.box(dark, Vector3(0.09, 0.8, 1.14), _put(-1.12 + k * 0.17, 0.95, 0.0), false)
	batch.cylinder(rust, 0.42, 0.95, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.95, 0.85, 0.0)), true, false, 18)
	batch.box(MegablockKit.hazard_stripes(), Vector3(1.72, 0.12, 1.12), _put(-0.45, 0.42, 0.0), false)
	batch.rod(rust, 0.09, Vector3(-0.9, 1.45, -0.2), Vector3(-0.9, 2.35, -0.2))
	batch.rod(rust, 0.09, Vector3(-0.9, 2.35, -0.2), Vector3(-0.9, 2.6, -0.6))
	batch.box(dark, Vector3(0.5, 0.36, 0.1), _put(-0.1, 1.2, 0.58), false)
	_tell = MegablockKit.glow(Color(1.0, 0.14, 0.05), 4.0).duplicate() as StandardMaterial3D
	batch.cylinder(_tell, 0.05, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.02, 1.25, 0.65)), true, false, 12)
	batch.build(_body, "Set")
	Scenery.blocker(_body, Vector3(3.0, 1.8, 1.3), Vector3(0.0, 0.9, 0.0))
	_flywheel = KitSpinner.new()
	_flywheel.position = Vector3(1.52, 0.85, 0.0)
	_flywheel.axis = Vector3.RIGHT
	_flywheel.turns_per_second = 0.0
	_body.add_child(_flywheel)
	var wheel := MeshBatch.new()
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		wheel.rod(dark, 0.055, Vector3(0.0, cos(a), sin(a)) * 0.6, Vector3(0.0, cos(b), sin(b)) * 0.6)
		if i % 5 == 0:
			wheel.rod(rust, 0.04, Vector3.ZERO, Vector3(0.0, cos(a), sin(a)) * 0.6)
	wheel.build(_flywheel, "Flywheel", false)
	_sound = WorldSounds.emitter(self, 3.0, 3.0, 45.0)


func prompt() -> String:
	return "" if is_running or _busy else super()


func _pull(player: Node) -> void:
	if is_running or _busy:
		return
	_busy = true
	player.input_locked = true
	var towards := _body.global_position - (player as Node3D).global_position
	towards.y = 0.0
	(player.get_node("Model") as CharacterModel).snap_facing(towards.normalized())
	_pulled += 1
	_sound.stream = load(SOUNDS + "pull_cord.ogg")
	_sound.play()
	var spin := create_tween()
	spin.tween_property(_flywheel, "turns_per_second", 1.4, 0.15)
	spin.tween_property(_flywheel, "turns_per_second", 0.0, 0.9)
	create_tween().tween_property(_body, "position:y", 0.0, 0.5).from(0.03).set_trans(Tween.TRANS_ELASTIC)
	await get_tree().create_timer(1.1).timeout
	if not (player.stats as SurvivalStats).dead:
		player.input_locked = false
	_busy = false
	if _pulled < PULLS:
		player.message.emit(SAYS[_pulled - 1])
		return
	set_running()
	_sound.stream = load(SOUNDS + "generator_start.ogg")
	_sound.play()
	_sound.finished.connect(_hum, CONNECT_ONE_SHOT)
	started.emit()


## Going already, from an earlier visit.
func set_running() -> void:
	is_running = true
	_tell.albedo_color = Color(0.2, 1.0, 0.4)
	_tell.emission = Color(0.2, 1.0, 0.4)
	create_tween().tween_property(_flywheel, "turns_per_second", 2.6, 2.0)
	var smoke := SteamVent.new()
	smoke.pulse = false
	smoke.strength = 0.5
	smoke.color = Color(0.3, 0.28, 0.26, 0.1)
	smoke.position = Vector3(-0.9, 2.65, -0.65)
	_body.add_child(smoke)
	if not _sound.playing:
		_hum()


func _hum() -> void:
	var stream := (load(SOUNDS + "generator_loop.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	_sound.stream = stream
	_sound.volume_db = -5.0
	_sound.play()


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

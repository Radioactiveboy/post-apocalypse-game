class_name SluiceWheel
extends Node3D
## A hand wheel on an iron pillar that works a sluice gate somewhere under the
## floor: TURNS goes at it, then the gate comes up and it's done with. The node
## sits on the floor, and you stand on its +Z side.

signal opened

const TURNS := 3
const TURN_TIME := 1.1
const HEIGHT := 1.12

var label := "Sluice wheel"
var is_open := false
var spot: DagboreSpot

var _turned := 0
var _busy := false
var _wheel: Node3D
var _lamp: StandardMaterial3D
var _glow: OmniLight3D


func _ready() -> void:
	var iron := SewerKit.iron()
	var dark := FurnitureKit.black_iron()
	var red := MegablockKit.metal_panel(Color(0.68, 0.13, 0.07))
	var batch := MeshBatch.new()
	batch.bevel_box(SewerKit.stone(), Vector3(0.9, 0.16, 0.8), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 0.0)), 0.03)
	batch.cylinder(iron, 0.2, 0.9, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, -0.08)), true, true, 14)
	batch.cylinder(iron, 0.27, 0.08, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, -0.08)), true, false, 14)
	batch.bevel_box(dark, Vector3(0.42, 0.42, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT, -0.08)), 0.04)
	batch.rod(FurnitureKit.steel(), 0.045, Vector3(0.0, HEIGHT, 0.0), Vector3(0.0, HEIGHT, 0.24), true)
	# The threaded rod that lifts the gate.
	batch.rod(FurnitureKit.steel(), 0.04, Vector3(0.0, HEIGHT, -0.08), Vector3(0.0, 2.1, -0.08), true)
	_lamp = MegablockKit.glow(SewerKit.RED, 3.0).duplicate() as StandardMaterial3D
	batch.bevel_box(_lamp, Vector3(0.09, 0.09, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT + 0.29, 0.02)), 0.015, false)
	batch.build(self, "Pillar")
	_wheel = Node3D.new()
	_wheel.position = Vector3(0.0, HEIGHT, 0.22)
	add_child(_wheel)
	var rim := MeshBatch.new()
	for i in 24:
		var a := TAU * i / 24.0
		var b := TAU * (i + 1) / 24.0
		rim.rod(red, 0.028, Vector3(cos(a), sin(a), 0.0) * 0.38, Vector3(cos(b), sin(b), 0.0) * 0.38)
		if i % 6 == 0:
			rim.rod(red, 0.022, Vector3.ZERO, Vector3(cos(a), sin(a), 0.0) * 0.38)
			rim.rod(red, 0.02, Vector3(cos(a), sin(a), 0.0) * 0.38, Vector3(cos(a), sin(a), 0.3) * 0.38, true)
	rim.build(_wheel, "Wheel", false)
	_glow = OmniLight3D.new()
	_glow.light_color = SewerKit.RED
	_glow.light_energy = 0.9
	_glow.omni_range = 3.2
	_glow.position = Vector3(0.0, HEIGHT + 0.35, 0.4)
	add_child(_glow)
	spot = DagboreSpot.new()
	spot.name = "Spot"
	spot.verb = "Turn"
	spot.label = label
	spot.size = Vector3(1.6, 2.0, 1.5)
	spot.position = Vector3(0.0, 0.0, 0.8)
	spot.marker = Vector3(0.0, HEIGHT, -0.55)
	spot.use = _turn
	add_child(spot)


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, HEIGHT, 0.25))


## Open already. Quiet.
func set_open() -> void:
	if is_open:
		return
	is_open = true
	_lamp.albedo_color = Color(0.3, 1.0, 0.45)
	_lamp.emission = Color(0.3, 1.0, 0.45)
	_glow.light_color = Color(0.3, 1.0, 0.45)
	spot.queue_free()


func _turn(player: Node) -> void:
	if is_open or _busy:
		return
	_busy = true
	player.input_locked = true
	var towards := global_position - (player as Node3D).global_position
	towards.y = 0.0
	(player.get_node("Model") as CharacterModel).snap_facing(towards.normalized())
	SewerKit.sound(self, "wheel_turn", Vector3(0.0, HEIGHT, 0.2), 2.0)
	_turned += 1
	var tween := create_tween()
	tween.tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU * 0.4, TURN_TIME).set_trans(Tween.TRANS_SINE)
	await tween.finished
	if not (player.stats as SurvivalStats).dead:
		player.input_locked = false
	_busy = false
	if _turned < TURNS:
		player.message.emit("It gives a bit. Again" if _turned == 1 else "Rust comes off it in plates. Once more")
		return
	set_open()
	opened.emit()

class_name PlantDoor
extends Node3D
## A steel plate on a runner, across a doorway on Floor 4. It slides along its
## own +X. Locked, it says why (`locked_message`); a `self_closing` one goes
## across again behind you, with a bar. Its origin's the bottom middle of the
## doorway.

signal opened
signal shut

const SPEED := 1.7

var wide := 2.0
var tall := 2.4
var label := "Slide it back"
var locked_message := ""
var self_closing := false
## (player) -> String: why it won't open for them, or "".
var refuses: Callable
var is_open := false

var _plate: AnimatableBody3D
var _switch: PlantSwitch
var _slid := 0.0
var _hold := 0.0


func _ready() -> void:
	_plate = AnimatableBody3D.new()
	_plate.name = "Plate"
	_plate.sync_to_physics = false
	add_child(_plate)
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide, tall, 0.14)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = tall / 2.0
	_plate.add_child(collision)
	var batch := MeshBatch.new()
	batch.bevel_box(FloorGrime.iron(Color(0.44, 0.42, 0.38)), Vector3(wide + 0.1, tall + 0.05, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, tall / 2.0, 0.0)), 0.02, false)
	for face: float in [-1.0, 1.0]:
		for y: float in [0.35, tall / 2.0, tall - 0.3]:
			batch.box_at(FurnitureKit.black_iron(), Vector3(wide, 0.1, 0.05), Vector3(0.0, y, face * 0.07), false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(wide, 0.12, 0.02), Vector3(0.0, 0.12, face * 0.065), false)
		batch.box_at(FurnitureKit.bright_metal(), Vector3(0.05, 0.4, 0.07), Vector3(-wide / 2.0 + 0.2, 1.15, face * 0.12), false)
	batch.build(_plate, "Mesh", false)
	var rail := MeshBatch.new()
	rail.box_at(FurnitureKit.black_iron(), Vector3(wide * 2.0, 0.08, 0.3), Vector3(wide / 2.0, tall + 0.06, 0.0), false)
	rail.build(self, "Rail", false)
	_switch = PlantSwitch.make(self, "Handle", Vector3.ZERO, label, "", Vector3(wide, 2.0, 1.9))
	_switch.used.connect(func(player: Node) -> void:
		var why: String = locked_message
		if why == "" and refuses.is_valid():
			why = refuses.call(player)
		if why != "":
			if player.has_signal("message"):
				player.emit_signal("message", why)
			return
		open())
	set_physics_process(is_open)
	if is_open:
		_slid = 1.0
		_place()


func handle() -> PlantSwitch:
	return _switch


func open() -> void:
	if is_open:
		return
	is_open = true
	_hold = 3.0
	_switch.label = ""
	PlantKit.once(self, "drag", global_position + Vector3.UP, -6.0, 6.0, 1.3)
	set_physics_process(true)
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_switch.label = label
	PlantKit.once(self, "bar_drop", global_position + Vector3.UP, 0.0, 9.0)
	set_physics_process(true)
	shut.emit()


func _physics_process(delta: float) -> void:
	_slid = move_toward(_slid, 1.0 if is_open else 0.0, delta * SPEED / wide)
	_place()
	if is_open and self_closing and _slid >= 1.0:
		_hold -= delta
		var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
		if _hold <= 0.0 and player and player.global_position.distance_to(global_position) > 2.3:
			close()
	elif _slid == (1.0 if is_open else 0.0) and not (is_open and self_closing):
		set_physics_process(false)


func _place() -> void:
	# (Not quite all the way, so there's something to see of it.)
	_plate.position.x = _slid * (wide - 0.08)

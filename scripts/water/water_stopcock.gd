class_name WaterStopcock
extends Area3D
## The stopcock on the main Shimizu's tapped, just inside the back door of
## Nigori Mizu. Shut it and his hose is a length of rubber (WaterWatch). The
## collar over it says whose water this is, which he'd rather nobody read.
## Built facing +Z.

const TITLE := "Stopcock"
const STAMP := "Stamped round the collar: MORAMI CORPORATION. DISPENSARY MAIN 2. DO NOT TAP."

var watch: WaterWatch
var _wheel: Node3D


func _ready() -> void:
	monitoring = false
	monitorable = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 1.6, 1.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, -0.4, 0.45)
	add_child(collision)
	_wheel = Node3D.new()
	_wheel.position.z = 0.1
	add_child(_wheel)
	var batch := MeshBatch.new()
	NigoriMizu.hand_wheel(batch, FurnitureKit.paint(Color(0.85, 0.62, 0.1)), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 0.17)
	batch.build(_wheel, "Wheel", false)
	batch = MeshBatch.new()
	batch.box(FurnitureKit.paint(Color(0.72, 0.75, 0.73)), Vector3(0.34, 0.15, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)), false)
	batch.build(self, "Plate", false)
	BoozerKit.text(self, "MORAMI\nMAIN 2", Vector3(0.0, 0.42, 0.008), 0.0, 48, Color(0.02, 0.22, 0.15), false, 0.0011)


func prompt() -> String:
	return "" if watch.is_shut else "[E] %s" % TITLE


func prompt_info() -> Dictionary:
	return {"verb": "Shut", "name": TITLE, "tag": "", "tag_color": Color.WHITE}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 0.0, 0.15))


func interact(player: Node) -> void:
	if watch.is_shut:
		return
	watch.shut_main()
	_wheel.create_tween().tween_property(_wheel, "rotation:z", -TAU, 0.9)
	WaterSounds.play(self, "valve_squeak", -10.0, 12.0)
	if not DialogueState.has_flag("water_saw_pipe"):
		DialogueState.set_flag("water_saw_pipe")
	player.emit_signal("message", STAMP)

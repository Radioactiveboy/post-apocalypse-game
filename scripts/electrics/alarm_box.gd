class_name AlarmBox
extends Area3D
## The control box for Arata's alarm (ArataAlarm), on the wall just inside
## his back door: pick its cover open and the bell and the floor are both
## dead. Built facing +Z, its lamp telling you how things stand.

const LOCK := 2
const TITLE := "Alarm box"

var alarm: ArataAlarm
var _lamp: StandardMaterial3D
## So the box can be found in the dark.
var _glow: OmniLight3D


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 1.6, 1.1)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, -0.4, 0.5)
	add_child(collision)
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = Color(0.1, 0.1, 0.1)
	_lamp.emission_enabled = true
	var batch := MeshBatch.new()
	batch.bevel_box(FurnitureKit.paint(Color(0.55, 0.53, 0.46)), Vector3(0.42, 0.56, 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.07)), 0.015, false)
	batch.box(FurnitureKit.gunmetal(), Vector3(0.34, 0.3, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.08, 0.145)), false)
	batch.cylinder(BoozerKit.brass(), 0.025, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.12, -0.08, 0.16)))
	batch.cylinder(_lamp, 0.03, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.12, 0.17, 0.15)))
	for k in 3:
		batch.rod(MegablockKit.flat([Color(0.5, 0.1, 0.08), Color(0.6, 0.5, 0.12), Color(0.1, 0.1, 0.11)][k], 0.6), 0.012, Vector3(-0.1 + k * 0.05, 0.28, 0.05), Vector3(-0.1 + k * 0.05, 2.9, 0.03))
	batch.build(self, "Box", false)
	_glow = OmniLight3D.new()
	_glow.omni_range = 2.2
	_glow.position = Vector3(0.1, 0.1, 0.45)
	add_child(_glow)
	BoozerKit.lettering(self, "警報", Vector3(-0.07, 0.17, 0.143), 0.0, 0.1, Color(0.55, 0.08, 0.05))


func set_lamp(color: Color, energy: float) -> void:
	_lamp.emission = color
	_lamp.emission_energy_multiplier = energy
	_glow.light_color = color
	_glow.light_energy = energy * 0.2
	_glow.visible = energy > 0.0


func prompt() -> String:
	return "[E] %s" % TITLE if alarm.is_live() else ""


func prompt_info() -> Dictionary:
	return {"verb": "Pick lock", "name": TITLE, "tag": "ARMED", "tag_color": Color(0.95, 0.32, 0.22)}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, -0.05, 0.2))


func interact(player: Node) -> void:
	if not alarm.is_live():
		return
	if player.inventory.count("lockpick") == 0:
		player.message.emit("The cover's locked, and you've no lockpicks")
		return
	LockPick.open_for(player, TITLE, LOCK, alarm.cut)

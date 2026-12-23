class_name BurstValve
extends Area3D
## The red wheel on the wall of Nigori Mizu, while there's a pipe burst
## (the "burst" event): one good turn shuts it.

var is_shut := false


func _ready() -> void:
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = 0.8
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.3, -0.5, 0.0)
	add_child(collision)


func prompt() -> String:
	return "" if is_shut else "[E] Shut the valve"


func prompt_info() -> Dictionary:
	return {"verb": "Shut", "name": "Red valve", "tag": "", "tag_color": Color.WHITE}


func marker_position() -> Vector3:
	return to_global(Vector3(0.2, 0.0, 0.0))


func interact(_player: Node) -> void:
	if is_shut:
		return
	is_shut = true
	WaterSounds.play(self, "valve_squeak", -4.0)

class_name PrizeCase
extends Area3D
## The glass case at the end of Tengoku's counter. The interact key opens
## PrizeCounter without having to talk to Banri. The node is on the floor in
## front of it, facing whoever's looking (-Z).

var parlour: TengokuParlour


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(ParlourBack.CASE.y - ParlourBack.CASE.x, 1.1, 0.7)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 0.55, 0.2)
	add_child(collision)


func prompt() -> String:
	return "[E] Swap balls for prizes"


func prompt_info() -> Dictionary:
	return {"verb": "Look at", "name": "the prizes", "tag": "%d BALLS" % Tengoku.balls() if Tengoku.balls() > 0 else "", "tag_color": TengokuKit.GOLD}


func marker_position() -> Vector3:
	return global_position + global_basis * Vector3(0.0, 0.9, 0.0)


func marker_radius() -> float:
	return 0.5


func interact(player: Node) -> void:
	if parlour and not parlour.has_power():
		player.emit_signal("message", "The counter's dark. \"Nobody touches anything,\" says Banri, quite close by.")
		return
	PrizeCounter.open_for(player)

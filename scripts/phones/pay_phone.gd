class_name PayPhone
extends Area3D
## The pay phone that works (PayPhones), for the interact key.

const REACH := Vector3(0.8, 2.0, 1.0)

var bank: PayPhones


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = REACH
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = REACH.y / 2.0
	add_child(collision)


func prompt() -> String:
	return "[E] Answer the phone" if bank.ringing else "[E] Use the pay phone"


func interact(player: Node) -> void:
	var answering := bank.ringing
	bank.hush()
	PhoneScreen.open_for(player, answering)

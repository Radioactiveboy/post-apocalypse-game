class_name MoraDocSeat
extends Area3D
## Where the interact key puts you in the Mora-Doc's chair (MoraDocSession).

var doc: MoraDoc


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 1.8, 2.6)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)


func prompt() -> String:
	return "[E] Lie back"


func prompt_info() -> Dictionary:
	var paid := DialogueState.has_flag(MoraDoc.PREPAID_FLAG)
	return {"verb": "Lie back", "name": "Mora-Doc", "tag": "PAID" if paid else "%d KIN" % MoraDocSession.PRICE, "tag_color": MoramiKit.JADE}


func marker_position() -> Vector3:
	return doc.to_global(Vector3(0.0, 1.0, 0.0))


func interact(player: Node) -> void:
	MoraDocSession.begin(doc, player)

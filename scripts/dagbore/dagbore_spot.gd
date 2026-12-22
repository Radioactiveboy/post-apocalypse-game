class_name DagboreSpot
extends Area3D
## Something in the Employment Centre the interact key works on: a sign-up
## terminal or a noticeboard. The node sits on the floor where you'd stand to
## use it; `use` is called with the player.

@export var verb := "Use"
@export var label := ""
## A small tag under the name ("OUT OF ORDER"), or "".
@export var tag := ""
@export var size := Vector3(1.2, 2.0, 1.2)
## Where the marker floats, from this node.
@export var marker := Vector3(0.0, 1.4, 0.0)
var use := Callable()


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)


func prompt() -> String:
	return "[E] %s the %s" % [verb, label.to_lower()]


func prompt_info() -> Dictionary:
	return {"verb": verb, "name": label, "tag": tag, "tag_color": DagboreEmblem.EMBER}


func marker_position() -> Vector3:
	return to_global(marker)


func interact(player: Node) -> void:
	if use.is_valid():
		use.call(player)

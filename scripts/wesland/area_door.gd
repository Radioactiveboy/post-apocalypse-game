class_name AreaDoor
extends Area3D
## A doorway the player uses with the interact key to go to another area
## (see AreaLoader.travel), or, with a `locked_message` and no `target`,
## a door that won't open. The node sits at the bottom centre of the
## doorway; `size` is the box round it where the prompt shows.

## Prompt verb phrase, after "[E] ".
@export var label := "Go through"
## Area name for AreaLoader.travel(): "wesland", "megablock"...
@export var target := ""
## Shown instead of travelling, for doors that stay shut.
@export var locked_message := ""
@export var size := Vector3(1.4, 2.4, 1.6)


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)


func prompt() -> String:
	return "[E] %s" % label


func interact(player: Node) -> void:
	if target == "" or locked_message != "":
		if player.has_signal("message"):
			player.emit_signal("message", locked_message if locked_message != "" else "It won't open.")
		return
	var loader := get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if loader:
		loader.travel(target)

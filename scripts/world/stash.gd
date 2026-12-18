class_name Stash
extends Area3D
## A container the player searches once with the interact key, taking what
## fits in the backpack. Whatever doesn't fit stays inside for later.

@export var label := "footlocker"
## Item id to amount.
@export var contents: Dictionary = {}


func _ready() -> void:
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.3
	add_child(collision)


func prompt() -> String:
	if contents.is_empty():
		return ""  # Nothing left, so nothing to offer.
	return "[E] Search %s" % label


func interact(player: Node) -> void:
	var found: Array[String] = []
	for id: String in contents.keys():
		var added: int = player.inventory.add(id, contents[id])
		if added <= 0:
			continue
		var item_name := Items.display_name(id).to_lower()
		found.append(item_name if added == 1 else "%d %s" % [added, item_name])
		contents[id] -= added
		if contents[id] <= 0:
			contents.erase(id)
	if found.is_empty():
		player.message.emit("No room in your backpack")
	elif contents.is_empty():
		player.message.emit("Found %s" % ", ".join(found))
	else:
		player.message.emit("Found %s, backpack full" % ", ".join(found))

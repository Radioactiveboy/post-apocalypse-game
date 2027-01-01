class_name PlantSwitch
extends Area3D
## Something on Floor 4 that's worked by hand: a breaker, a crank, a pump, a
## telephone, a call point. Emits `used` and leaves it to NightWatch what
## comes of it. With no `label` it isn't there to be used.

signal used(player: Node)

var label := ""
## Under the verb on the marker: what it is.
var title := ""
var size := Vector3(1.4, 2.0, 1.4)
var marker_height := 1.3


static func make(parent: Node3D, node_name: String, pos: Vector3, verb: String, what := "", area := Vector3(1.4, 2.0, 1.4)) -> PlantSwitch:
	var made := PlantSwitch.new()
	made.name = node_name
	made.label = verb
	made.title = what
	made.size = area
	made.position = pos
	parent.add_child(made)
	return made


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)


func prompt() -> String:
	return "[E] %s" % label if label != "" else ""


func prompt_info() -> Dictionary:
	return {"verb": label, "name": title, "tag": "", "tag_color": Color.WHITE}


func marker_position() -> Vector3:
	return global_position + Vector3.UP * marker_height


func interact(player: Node) -> void:
	if label != "":
		used.emit(player)

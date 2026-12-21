class_name Door
extends Area3D
## A hinged door the player opens and closes with the interact key. The node
## sits at the bottom centre of the doorway; the area around it is where the
## prompt shows. The panel is an AnimatableBody3D, so it pushes the player
## aside instead of passing through them.

const SWING_TIME := 0.6

@export var width := 1.1
@export var height := 2.1
## Positive swings toward -Z (inward, when the doorway faces +Z).
@export var open_angle := 95.0

var is_open := false
## The swinging part, pivoting on its hinge edge.
var panel: AnimatableBody3D
## Holds the door's visuals, centred on the panel; decorate it from outside.
var leaf: Node3D
var _tween: Tween


func _ready() -> void:
	monitoring = false
	var zone := BoxShape3D.new()
	zone.size = Vector3(width + 0.8, height, 3.0)
	var zone_collision := CollisionShape3D.new()
	zone_collision.shape = zone
	zone_collision.position.y = height / 2.0
	add_child(zone_collision)

	# The body itself is the hinge, so turning it moves its collision too.
	panel = AnimatableBody3D.new()
	panel.name = "Panel"
	panel.position.x = -width / 2.0
	add_child(panel)
	var center := Vector3(width / 2.0, height / 2.0, 0.0)
	leaf = Node3D.new()
	leaf.name = "Leaf"
	leaf.position = center
	panel.add_child(leaf)
	var size := Vector3(width - 0.04, height - 0.04, 0.06)
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = Scenery.wood(Color(0.5, 0.4, 0.3))
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	leaf.add_child(mesh_instance)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = center
	panel.add_child(collision)

	# Cross braces and a handle on both faces.
	var brace := Scenery.wood(Color(0.42, 0.33, 0.25))
	for side: float in [1.0, -1.0]:
		Scenery.box(leaf, Vector3(width - 0.1, 0.12, 0.03), Vector3(0.0, 0.6, 0.045 * side), brace, Vector3.ZERO, false)
		Scenery.box(leaf, Vector3(width - 0.1, 0.12, 0.03), Vector3(0.0, -0.6, 0.045 * side), brace, Vector3.ZERO, false)
		Scenery.cylinder(leaf, 0.025, 0.12, Vector3(width / 2.0 - 0.15, 0.0, 0.07 * side), Scenery.flat(Color(0.3, 0.3, 0.3), 0.4, 0.8), Vector3(90.0, 0.0, 0.0), false)


## The interact marker sits on the swinging leaf, near the handle.
func marker_position() -> Vector3:
	return leaf.to_global(Vector3(width * 0.3, 0.0, 0.0))


func prompt() -> String:
	return "[E] Close door" if is_open else "[E] Open door"


func interact(_player: Node) -> void:
	is_open = not is_open
	if _tween:
		_tween.kill()
	_tween = create_tween()
	# Physics-step the swing so the panel pushes the player cleanly.
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.tween_property(panel, "rotation_degrees:y", open_angle if is_open else 0.0, SWING_TIME)

class_name KitSpinner
extends Node3D
## Turns steadily around its local Z axis, for fan blades in vents.

@export var turns_per_second := 1.5


func _process(delta: float) -> void:
	rotate_object_local(Vector3.FORWARD, TAU * turns_per_second * delta)

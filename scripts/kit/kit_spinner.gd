class_name KitSpinner
extends Node3D
## Turns steadily around a local axis: Z for fan blades in vents (the
## default), Y for ceiling fans.

@export var turns_per_second := 1.5
@export var axis := Vector3.FORWARD


func _process(delta: float) -> void:
	rotate_object_local(axis, TAU * turns_per_second * delta)

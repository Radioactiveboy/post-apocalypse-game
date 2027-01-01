class_name OutsideLamps
extends Node
## Fades the block's lamps sooner while the camera's in a room of the interior
## this is a child of. Web only: a set number are drawn at once there, walls or
## no walls (max_renderable_lights), and the street's put out the ones in the
## rooms. Out on the gallery they're as they were.

## How far from the middle of the block the rooms start.
var wall_at := ThirdFloor.FACADE_Z

## Each, and how far off it usually shows: where it starts to fade, and over
## how long.
var _outside: Dictionary[Light3D, Vector2] = {}
var _indoors := false


func _ready() -> void:
	set_process(false)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		find_them.call_deferred()


func find_them() -> void:
	var interior := get_parent()
	for light: Light3D in interior.get_parent().find_children("*", "Light3D", true, false):
		if not light is DirectionalLight3D and not interior.is_ancestor_of(light) and not light.find_parent("Player") and light.distance_fade_enabled:
			_outside[light] = Vector2(light.distance_fade_begin, light.distance_fade_length)
	set_process(true)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := (get_parent() as Node3D).to_local(camera.global_position)
	var inside := maxf(absf(at.x), absf(at.z)) > wall_at
	if inside != _indoors:
		_indoors = inside
		_set_fades()


func _set_fades() -> void:
	for light in _outside:
		if is_instance_valid(light):
			light.distance_fade_begin = minf(_outside[light].x, 10.0) if _indoors else _outside[light].x
			light.distance_fade_length = 2.0 if _indoors else _outside[light].y


func _exit_tree() -> void:
	_indoors = false
	_set_fades()

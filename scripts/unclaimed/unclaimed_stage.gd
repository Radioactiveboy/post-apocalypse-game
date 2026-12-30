class_name UnclaimedStage
extends SubViewportContainer
## A small dark stage with a world of its own and one working lamp, for
## looking at a dispenser or somebody's things up close in UnclaimedScreen and
## UnclaimedBook. Put things in `world`.

var viewport: SubViewport
var world: Node3D
var camera: Camera3D


func _init(view_size: Vector2i) -> void:
	stretch = true
	custom_minimum_size = view_size
	mouse_filter = Control.MOUSE_FILTER_PASS
	viewport = SubViewport.new()
	viewport.size = view_size
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	world = Node3D.new()
	viewport.add_child(world)
	camera = Camera3D.new()
	viewport.add_child(camera)
	# A sodium lamp up on the left, and whatever gets in from the concourse.
	_light(Vector3(-46.0, -38.0, 0.0), Color(1.0, 0.76, 0.48), 1.9)
	_light(Vector3(-12.0, 150.0, 0.0), Color(0.5, 0.62, 0.66), 0.7)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.36)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var holder := WorldEnvironment.new()
	holder.environment = env
	viewport.add_child(holder)


func look(from: Vector3, at: Vector3, fov: float) -> void:
	camera.fov = fov
	camera.transform = Transform3D(Basis.looking_at(at - from), from)


func _light(turn: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = turn
	light.light_color = color
	light.light_energy = energy
	viewport.add_child(light)


## For looking at, not for clicking through to the 3D.
func _propagate_input_event(_event: InputEvent) -> bool:
	return false

class_name CharacterPreview
extends SubViewportContainer
## A live 3D view of the player's character wearing their equipment, for the
## equipment tab. Drag sideways to turn the character around.

const TURN_SPEED := 0.012

var _turntable: Node3D
var _viewport: SubViewport
var _model: CharacterModel
var _equipment: Equipment


func _init(model_path: String, equipment: Equipment, view_size: Vector2i) -> void:
	stretch = true
	custom_minimum_size = view_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	tooltip_text = "Drag to turn"

	_viewport = SubViewport.new()
	_viewport.size = view_size
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)

	_turntable = Node3D.new()
	_turntable.rotation.y = PI - deg_to_rad(20.0)  # Models face away from +Z.
	_viewport.add_child(_turntable)
	_model = CharacterModel.new()
	_model.model_path = model_path
	_turntable.add_child(_model)
	_equipment = equipment

	var camera := Camera3D.new()
	camera.fov = 28.0
	_viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.45, 4.4), Vector3(0.0, 0.96, 0.0))

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30.0, 35.0, 0.0)
	key.light_color = Color(1.0, 0.9, 0.75)
	key.light_energy = 1.2
	_viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20.0, 200.0, 0.0)
	rim.light_color = Color(0.6, 0.7, 0.9)
	rim.light_energy = 0.8
	_viewport.add_child(rim)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.45)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)


func _ready() -> void:
	# The model loads its skeleton when it enters the tree, so gear goes on now.
	var gear := GearVisuals.new()
	_turntable.add_child(gear)
	gear.bind(_model, _equipment)


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turntable.rotation.y += motion.relative.x * TURN_SPEED
		accept_event()


## The preview is for looking at, not clicking through to the 3D scene.
func _propagate_input_event(_event: InputEvent) -> bool:
	return false

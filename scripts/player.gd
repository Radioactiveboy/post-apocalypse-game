extends CharacterBody3D
## Third-person player: WASD to move, Shift to sprint, Space to jump,
## mouse to look, E to pick things up, 1/2/3 to eat, drink or heal.
## Click the window to capture the mouse, Esc to release it.

signal prompt_changed(text: String)
signal message(text: String)

## Matches the walk clip at about 1.6x, so steps keep up with the ground.
const WALK_SPEED := 1.8
const SPRINT_SPEED := 6.5
const JUMP_VELOCITY := 5.0
const ACCELERATION := 12.0
const MOUSE_SENSITIVITY := 0.0025
const MIN_PITCH := deg_to_rad(-70.0)
const MAX_PITCH := deg_to_rad(30.0)
const SPRINT_STAMINA_PER_SECOND := 15.0
const JUMP_STAMINA := 10.0
const INTERACT_RADIUS := 1.8
## Drop a rigged humanoid here to replace the capsule (see docs/characters.md).
const MODEL_PATH := "res://assets/characters/player.glb"

var stats: SurvivalStats
var inventory := Inventory.new()

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _spawn: Vector3
var _pivot: Node3D
var _spring_arm: SpringArm3D
var _model: CharacterModel
var _interact_area: Area3D
var _focused: Pickup


func _ready() -> void:
	_spawn = global_position
	stats = SurvivalStats.new()
	stats.name = "SurvivalStats"
	add_child(stats)
	_build_body()
	_build_camera()
	_build_interact_area()


func _build_body() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)

	_model = CharacterModel.new()
	_model.name = "Model"
	_model.model_path = MODEL_PATH
	add_child(_model)


func _build_camera() -> void:
	_pivot = Node3D.new()
	_pivot.position.y = 1.6
	add_child(_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = 4.0
	_spring_arm.margin = 0.2
	_spring_arm.add_excluded_object(get_rid())
	_spring_arm.position.x = 0.6  # Over-the-shoulder offset.
	_pivot.add_child(_spring_arm)

	var camera := Camera3D.new()
	camera.current = true
	camera.far = 600.0
	_spring_arm.add_child(camera)


func _build_interact_area() -> void:
	_interact_area = Area3D.new()
	_interact_area.monitorable = false
	var shape := SphereShape3D.new()
	shape.radius = INTERACT_RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	_interact_area.add_child(collision)
	add_child(_interact_area)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_pivot.rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		_spring_arm.rotation.x = clampf(_spring_arm.rotation.x - event.relative.y * MOUSE_SENSITIVITY, MIN_PITCH, MAX_PITCH)
	elif event.is_action_pressed("interact"):
		if stats.dead:
			_respawn()
		elif _focused:
			_pick_up(_focused)
	else:
		for action: String in Items.USABLE:
			if event.is_action_pressed(action):
				_use_item(Items.USABLE[action])


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump") and not stats.dead and stats.use_stamina(JUMP_STAMINA):
		velocity.y = JUMP_VELOCITY

	var input := Vector2.ZERO
	if not stats.dead:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (_pivot.global_basis * Vector3(input.x, 0.0, input.y))
	direction.y = 0.0
	direction = direction.normalized()

	var moving := direction.length_squared() > 0.0
	var sprinting := moving and Input.is_action_pressed("sprint") and stats.can_sprint()
	if sprinting:
		stats.use_stamina(SPRINT_STAMINA_PER_SECOND * delta)
	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, ACCELERATION * speed * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCELERATION * speed * delta)

	if moving:
		_model.face_direction(direction, delta)

	move_and_slide()
	_model.update_locomotion(Vector2(velocity.x, velocity.z).length(), is_on_floor(), SPRINT_SPEED, velocity.y)
	_update_focus()


func _update_focus() -> void:
	var nearest: Pickup = null
	var nearest_distance := INF
	if not stats.dead:
		for area in _interact_area.get_overlapping_areas():
			var pickup := area as Pickup
			if pickup == null:
				continue
			var distance := global_position.distance_squared_to(pickup.global_position)
			if distance < nearest_distance:
				nearest = pickup
				nearest_distance = distance
	if nearest != _focused:
		_focused = nearest
		prompt_changed.emit(nearest.prompt() if nearest else "")


func _pick_up(pickup: Pickup) -> void:
	inventory.add(pickup.item_id, pickup.amount)
	message.emit("Picked up %s" % Items.display_name(pickup.item_id))
	_focused = null
	prompt_changed.emit("")
	pickup.queue_free()


func _use_item(id: String) -> void:
	if stats.dead:
		return
	if not inventory.remove(id):
		message.emit("No %s left" % Items.display_name(id).to_lower())
		return
	Items.apply(id, stats)
	message.emit("Used %s" % Items.display_name(id).to_lower())


func _respawn() -> void:
	inventory.clear()
	stats.reset()
	global_position = _spawn
	velocity = Vector3.ZERO

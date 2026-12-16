extends CharacterBody3D
## Third-person player: WASD to move, Shift to sprint, Space to jump,
## mouse to look. Click the window to capture the mouse, Esc to release it.

const WALK_SPEED := 5.0
const SPRINT_SPEED := 9.0
const JUMP_VELOCITY := 5.0
const ACCELERATION := 12.0
const MOUSE_SENSITIVITY := 0.0025
const MIN_PITCH := deg_to_rad(-70.0)
const MAX_PITCH := deg_to_rad(30.0)

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _pivot: Node3D
var _spring_arm: SpringArm3D
var _body_mesh: MeshInstance3D


func _ready() -> void:
	_build_body()
	_build_camera()


func _build_body() -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)

	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.8
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.25, 0.35, 0.3)
	mesh.material = material
	_body_mesh = MeshInstance3D.new()
	_body_mesh.mesh = mesh
	_body_mesh.position.y = 0.9
	add_child(_body_mesh)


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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_pivot.rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		_spring_arm.rotation.x = clampf(_spring_arm.rotation.x - event.relative.y * MOUSE_SENSITIVITY, MIN_PITCH, MAX_PITCH)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (_pivot.global_basis * Vector3(input.x, 0.0, input.y))
	direction.y = 0.0
	direction = direction.normalized()

	var speed := SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	var target := direction * speed
	velocity.x = move_toward(velocity.x, target.x, ACCELERATION * speed * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCELERATION * speed * delta)

	if direction.length_squared() > 0.0:
		_body_mesh.rotation.y = lerp_angle(_body_mesh.rotation.y, atan2(-direction.x, -direction.z), 10.0 * delta)

	move_and_slide()

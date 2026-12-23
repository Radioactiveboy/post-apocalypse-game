class_name Crouch
extends Node
## Getting down low, for the player: a shorter collision shape, a lower
## camera, softer steps and the crouched walk. A toggle: standing up again
## needs headroom, so you stay down under a pipe.
##
## Crouched you're harder to notice. Anything that watches for the player
## multiplies its ranges by Crouch.visibility(player), and looks for them at
## Crouch.sight_height(player) so low cover hides them.

signal changed(is_down: bool)

const STAND_HEIGHT := 1.8
const DOWN_HEIGHT := 1.2
const STAND_CAMERA := 1.6
const DOWN_CAMERA := 1.15
## How fast the camera goes down and up (m/s).
const CAMERA_SPEED := 2.6
const WALK_SPEED := 1.3
## Added to the footsteps' volume.
const QUIET_DB := -11.0
## How far off you're noticed, against standing: keeping still, creeping
## along, and with the flashlight on.
const SEEN_STILL := 0.42
const SEEN_MOVING := 0.55
const SEEN_LIT := 0.85
## Slower than this counts as keeping still (m/s).
const STILL_SPEED := 0.3
## Where to look for someone's chest, standing and crouched (m).
const SIGHT_DOWN := 0.75
## A little narrower than the body, so a wall alongside isn't a ceiling.
const PROBE_RADIUS := 0.34

var is_down := false

var _body: CharacterBody3D
var _collision: CollisionShape3D
var _capsule: CapsuleShape3D
var _model: CharacterModel
var _camera_pivot: Node3D
var _footsteps: Footsteps


func bind(body: CharacterBody3D, collision: CollisionShape3D, model: CharacterModel, footsteps: Footsteps, camera_pivot: Node3D) -> void:
	_body = body
	_collision = collision
	_capsule = collision.shape as CapsuleShape3D
	_model = model
	_footsteps = footsteps
	_camera_pivot = camera_pivot


## Down, or up again. False if there's no room to stand.
func toggle() -> bool:
	if is_down:
		return stand()
	_set_down(true)
	return true


func stand() -> bool:
	if is_down:
		if not has_headroom():
			return false
		_set_down(false)
	return true


## Up at once, whatever's overhead (a new life).
func reset() -> void:
	_set_down(false)
	_camera_pivot.position.y = STAND_CAMERA


func has_headroom() -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = PROBE_RADIUS
	# From knee height, so the floor and low steps don't count.
	shape.height = STAND_HEIGHT - 0.4
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, _body.global_position + Vector3.UP * (STAND_HEIGHT - shape.height / 2.0))
	query.collision_mask = 1
	query.exclude = [_body.get_rid()]
	return _body.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _set_down(down: bool) -> void:
	if down == is_down:
		return
	is_down = down
	_capsule.height = DOWN_HEIGHT if down else STAND_HEIGHT
	_collision.position.y = _capsule.height / 2.0
	_model.crouched = down
	_footsteps.loudness_db = QUIET_DB if down else 0.0
	changed.emit(down)


func _physics_process(delta: float) -> void:
	if _camera_pivot:
		_camera_pivot.position.y = move_toward(_camera_pivot.position.y, DOWN_CAMERA if is_down else STAND_CAMERA, CAMERA_SPEED * delta)


# --- For whoever's watching ---------------------------------------------------------

## Scales how far off `who` is noticed: 1 for anyone on their feet.
static func visibility(who: Node3D) -> float:
	return who.call("visibility") if who and who.has_method("visibility") else 1.0


static func is_crouching(who: Node3D) -> bool:
	return who != null and who.has_method("is_crouching") and who.call("is_crouching")


## How high up `who` to look for a clear line to them, `standing` if they're
## on their feet (m).
static func sight_height(who: Node3D, standing: float) -> float:
	return SIGHT_DOWN if is_crouching(who) else standing

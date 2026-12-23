class_name Runner
extends Npc
## A thief on the run in one of the atrium's random events (AtriumEvents).
## Faster than your walk, slower than your sprint, and he stumbles now and
## then. Catch up and grab him with the interact key, or hit him: either way
## he's had it.

signal caught

const FLEE_SPEED := 4.8
const STUMBLE_SPEED := 2.4
const STUMBLE_EVERY := Vector2(3.5, 6.0)
const STUMBLE_TIME := 0.9

var fleeing := false
var is_caught := false

var _grab: GrabZone
var _stumble_in := 3.0
var _stumbling := 0.0


## The area round him where the interact key grabs him.
class GrabZone extends Area3D:
	var runner: Runner

	func _ready() -> void:
		monitoring = false
		var shape := SphereShape3D.new()
		shape.radius = 1.3
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position.y = 0.9
		add_child(collision)

	func prompt() -> String:
		return "[E] Grab him" if runner.fleeing else ""

	func prompt_info() -> Dictionary:
		return {"verb": "Grab him", "name": "", "tag": "THIEF", "tag_color": Color(0.95, 0.34, 0.27)}

	func marker_position() -> Vector3:
		return runner.global_position + Vector3.UP * 1.2

	func interact(_player: Node) -> void:
		runner.catch_him()


func _ready() -> void:
	super._ready()
	agent.max_speed = FLEE_SPEED
	_grab = GrabZone.new()
	_grab.name = "Grab"
	_grab.runner = self
	add_child(_grab)


## Runs for it, to `target`.
func flee_to(target: Vector3) -> void:
	fleeing = true
	walk_to(target, true)
	_speed = FLEE_SPEED


func catch_him() -> void:
	if not fleeing or is_caught:
		return
	is_caught = true
	fleeing = false
	velocity = Vector3.ZERO
	stop()
	play_action("hit")
	caught.emit()


## From a fist (Fists).
func take_hit(damage: float, _attacker: Node3D, direction: Vector3) -> void:
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	direction.y = 0.0
	if fleeing:
		catch_him()
	else:
		play_action("hit")
	velocity += direction.normalized() * 2.0


func _physics_process(delta: float) -> void:
	if fleeing:
		_stumble_in -= delta
		if _stumble_in <= 0.0:
			_stumble_in = randf_range(STUMBLE_EVERY.x, STUMBLE_EVERY.y)
			_stumbling = STUMBLE_TIME
		_stumbling -= delta
		_speed = STUMBLE_SPEED if _stumbling > 0.0 else FLEE_SPEED
	super._physics_process(delta)

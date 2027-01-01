class_name LiftRider
extends BoozerPatron
## Somebody getting in or out of the lift (LiftRiders). Walks where it's told
## in straight lines, in whatever it's a child of: the car, which carries it,
## or a landing. Waits for anyone stood in the way.

signal there

const PACE := 1.25
const ROOM := 0.75

var _path: Array[Vector3] = []
var _turn_to := Vector3.ZERO
var _going := Vector3.ZERO


func _init() -> void:
	anchored = true


## Off through these points, in the parent's space, then round to `facing`.
func go(points: Array[Vector3], facing: Vector3) -> void:
	_path = points
	_turn_to = facing
	stop_action()


func is_going() -> bool:
	return not _path.is_empty()


func _physics_process(delta: float) -> void:
	if _path.is_empty() or in_conversation:
		_going = Vector3.ZERO
		super._physics_process(delta)
		return
	var parent := get_parent() as Node3D
	var way := _path[0] - position
	way.y = 0.0
	if way.length() < 0.08:
		_path.pop_front()
		if _path.is_empty():
			face(global_position + parent.global_basis * _turn_to)
			there.emit()
		return
	var wanted := way.normalized() * minf(PACE, way.length() * 3.0 + 0.25)
	if _blocked(parent.global_basis * way.normalized()):
		wanted = Vector3.ZERO
	_going = _going.move_toward(wanted, ACCELERATION * delta)
	position += _going * delta
	position.y = move_toward(position.y, _path[0].y, delta * 0.5)
	_turn_and_animate(parent.global_basis * _going, delta)


## Somebody right in front of them.
func _blocked(way: Vector3) -> bool:
	if _player == null:
		_player = get_tree().get_first_node_in_group(PLAYER_GROUP) as Node3D
	if _player == null:
		return false
	var gap := _player.global_position - global_position
	gap.y = 0.0
	return gap.length() < ROOM and gap.normalized().dot(way) > 0.35

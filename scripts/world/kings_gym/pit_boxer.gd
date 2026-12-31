class_name PitBoxer
extends Npc
## One of the Reps sparring in the gym's pits (SparringPair). An Npc who's
## walked about by hand rather than by a path, on their guard: they go to
## `goal`, facing `opponent`, under gravity and on whatever's under them.

## Quick enough to keep up with the footwork (m/s).
const PACE := 1.5
const QUICKNESS := 7.0
## Nearer than this (m) is there.
const THERE := 0.06

var goal := Vector3.INF
var opponent: Node3D
## Feet planted for this much longer: throwing one, or taking one (s).
var hold := 0.0


func _ready() -> void:
	super._ready()
	agent.avoidance_enabled = false
	Spar.ready(model)


## Off to watch a bout (KingsBout), stood still, or back to it.
func stand_down(watching: bool) -> void:
	anchored = watching
	collision_mask = 0 if watching else 1
	velocity = Vector3.ZERO
	goal = Vector3.INF
	model.fighting = not watching


func _physics_process(delta: float) -> void:
	if anchored:
		super._physics_process(delta)
		return
	hold = maxf(hold - delta, 0.0)
	var wanted := Vector3.ZERO
	if goal != Vector3.INF and hold <= 0.0:
		var way := goal - global_position
		way.y = 0.0
		if way.length() > THERE:
			wanted = way.normalized() * minf(way.length() * 3.0, PACE)
	var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2(wanted.x, wanted.z), QUICKNESS * delta)
	velocity = Vector3(flat.x, 0.0 if is_on_floor() else velocity.y - _gravity * delta, flat.y)
	move_and_slide()
	if opponent:
		model.face_direction(opponent.global_position - global_position, delta * 0.7)
		model.look_at_point(opponent.global_position + Vector3.UP * 1.6)
	if _action != "":
		if not model.is_action_done():
			return
		stop_action()
	model.update_locomotion(flat.length() / model.scale.y, is_on_floor(), RUN_SPEED)

class_name NpcBed
extends RefCounted
## Puts one of the townsfolk to bed in a drawer at the sleep pods (SleepPod)
## and gets them up again: the drawer runs out, they lie back on it, and it
## slides home with them in it. NpcRoutine decides when. While it's going on
## the NPC isn't walking, solid or free to talk.

## Where someone stands to work the drawer, in the pod's space (clear of it
## coming out), and where their feet go lying down.
const BESIDE := Vector3(0.95, 0.0, -1.25)
const LIE_TIME := 0.8
## The mattress's top, over the pod's floor.
const MATTRESS := 0.2
## In the last pose of the "death" clip (flat on their back) the body lies
## behind the model's origin: how far along the drawer the origin goes.
const FEET := 0.74
## The player is in the way of the drawer this close to where they'd stand.
const CLEARANCE := 1.3


static func beside(pod: SleepPod) -> Vector3:
	var spot := pod.to_global(BESIDE)
	spot.y = (pod.get_parent() as Node3D).global_position.y
	return spot


static func is_blocked(pod: SleepPod, player: Node3D) -> bool:
	return player != null and player.global_position.distance_to(beside(pod)) < CLEARANCE


static func get_in(npc: Npc, pod: SleepPod) -> void:
	_hold(npc, true)
	npc.global_position = beside(pod)
	_turn(npc, pod.to_global(Vector3(0.0, 0.0, -0.6)) - npc.global_position)
	npc.model.play_action_smooth("interact")
	await pod.slide(true).finished
	npc.model.play_action_smooth("death", LIE_TIME, true)
	# Feet to the room, head in first.
	var out := Vector3(0.0, 0.0, -SleepPod.TRAVEL)
	_turn(npc, -pod.global_basis.z, LIE_TIME)
	await _move(npc, _lying(pod) + pod.global_basis * out, LIE_TIME).finished
	var slide := pod.slide(false)
	_move(npc, _lying(pod), SleepPod.SLIDE_TIME, Tween.TRANS_CUBIC)
	await slide.finished
	pod.strip()


static func get_up(npc: Npc, pod: SleepPod) -> void:
	_hold(npc, true)
	npc.global_position = _lying(pod)
	npc.model.rotation.y = _yaw(-pod.global_basis.z)
	npc.model.play_action_smooth("death", 0.0, true)
	var slide := pod.slide(true)
	_move(npc, _lying(pod) - pod.global_basis.z * SleepPod.TRAVEL, SleepPod.SLIDE_TIME, Tween.TRANS_CUBIC)
	await slide.finished
	npc.model.play_action_smooth("interact", LIE_TIME)
	await _move(npc, beside(pod), LIE_TIME).finished
	_hold(npc, false)
	pod.slide(false).finished.connect(pod.strip)


static func _lying(pod: SleepPod) -> Vector3:
	return pod.to_global(Vector3(0.0, MATTRESS, FEET))


## Takes them out of their own hands (and the player's way), or gives them
## back.
static func _hold(npc: Npc, held: bool) -> void:
	npc.stop()
	npc.stop_action()
	npc.velocity = Vector3.ZERO
	npc.set_physics_process(not held)
	npc.collision_layer = 0 if held else 1
	npc.agent.avoidance_enabled = not held
	var zone := npc.get_node_or_null("TalkZone") as Area3D
	if zone:
		zone.monitorable = not held


static func _move(npc: Npc, to: Vector3, time: float, curve := Tween.TRANS_SINE) -> Tween:
	var tween := npc.create_tween().set_trans(curve).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(npc, "global_position", to, time)
	return tween


static func _turn(npc: Npc, direction: Vector3, time := 0.4) -> void:
	var from := npc.model.rotation.y
	var to := from + angle_difference(from, _yaw(direction))
	npc.create_tween().tween_property(npc.model, "rotation:y", to, time)


static func _yaw(direction: Vector3) -> float:
	return atan2(-direction.x, -direction.z)

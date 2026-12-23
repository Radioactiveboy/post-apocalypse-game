class_name WaterEvent
extends AtriumEvent
## One of Nigori Mizu's own events (WaterEvents), with what they share: the
## shop, its keeper, and the way in off the concourse.

## In the shop's space: where people come in from and stand to be served.
const DOORSTEP := Vector3(0.0, 0.0, -1.4)
## How far along the shopfronts they start from.
const PASSING := 9.5
const AT_TAPS := Vector3(0.6, 0.0, NigoriMizu.COUNTER_Z - 0.95)

var shop: NigoriMizu


func keeper() -> Npc:
	return shop.keeper


func at(point: Vector3) -> Vector3:
	return shop.to_global(point)


## Somebody comes in off the concourse and up to the counter. Null if they
## never made it.
func customer(spec: Dictionary) -> Npc:
	var npc := spawn(spec, _round_the_corner())
	await walk(npc, at(DOORSTEP), false, 60.0, 1.4)
	await walk(npc, at(AT_TAPS), false, 20.0, 0.7)
	if not alive(npc):
		return null
	npc.face(keeper().global_position)
	return npc


## Along the shopfronts, where you can't see them turn up, so that they're here
## before you've lost interest. Otherwise it's a door across the atrium.
func _round_the_corner() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	for side: float in [-1.0, 1.0] if randf() < 0.5 else [1.0, -1.0]:
		var spot := on_mesh(at(Vector3(side * PASSING, 0.0, -2.5)))
		if not spot.is_finite() or to_player(spot) < 5.0:
			continue
		var head := spot + Vector3.UP * 1.5
		if camera == null or not camera.is_position_in_frustum(head):
			return spot
		var sight := PhysicsRayQueryParameters3D.create(camera.global_position, head)
		if not get_world_3d().direct_space_state.intersect_ray(sight).is_empty():
			return spot
	return entrance(at(DOORSTEP))


## Waits up to `seconds` for you to say something that matters, not counting
## time spent talking.
func hear_out(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and answer == "":
		await wait(0.25)
		if not busy():
			left -= 0.25
	while busy():
		await wait(0.2)


## Hands you something, or leaves it on the counter if your bag's full.
func give(id: String, count := 1) -> void:
	var added: int = player.inventory.add(id, count)
	if added > 0:
		tell("Received %s" % Items.display_name(id).to_lower() + (" x%d" % added if added > 1 else ""))
	if added < count:
		put_on_counter(id, count - added)


func put_on_counter(id: String, count: int) -> void:
	var pickup := Pickup.new()
	pickup.item_id = id
	pickup.amount = count
	shop.get_tree().current_scene.add_child(pickup)
	pickup.global_position = at(Vector3(1.0, NigoriMizu.COUNTER_HEIGHT, NigoriMizu.COUNTER_Z - 0.22))


func water_sound(file: String, point: Vector3, volume_db := 0.0) -> void:
	sound(WaterSounds.DIR % file, at(point), volume_db, 24.0)

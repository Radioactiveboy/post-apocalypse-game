extends "res://tools/world/check_lift.gd"
## Looks for holes round Lift 1's doorway, on each floor it stops at: with the
## doors open, it looks from eye height in the car and out in the lobby at
## everything round the sill and the frame, and whatever it sees has to be the
## car, the landing, or something in the lobby. Nothing's drawn, so it doesn't
## need a real renderer. Exits with 1 if it can see out of the world.
##
##     godot --headless --path . --script res://tools/world/check_lift_gaps.gd --fixed-fps 60 -- to=2,g

const EYES: Array[Vector3] = [
	Vector3(0.0, 1.7, 1.5), Vector3(-0.8, 1.7, 1.3), Vector3(0.8, 1.7, 1.3), Vector3(0.0, 1.7, 2.8), Vector3(0.0, 1.0, 0.9),
	Vector3(0.0, 1.7, -1.2), Vector3(-0.7, 1.7, -0.6), Vector3(0.7, 1.7, -0.6), Vector3(0.0, 1.7, 0.3),
]
const STEP := 0.04


func _check_shut() -> void:
	DialogueState.set_flag(LiftStops.RUNNING)
	DialogueState.set_flag("kings_lift_paid")
	DialogueState.set_flag(LiftStops.CUT)
	DialogueState.set_flag(LiftStops.QUEUE)
	for to: String in _to.split(","):
		var loader := current_scene.get_node("AreaLoader") as AreaLoader
		if loader.current != LiftStops.at(to)["area"]:
			loader.travel(LiftStops.at(to)["area"])
			await _until(func() -> bool: return loader.current == LiftStops.at(to)["area"] and not loader.is_busy(), 30.0)
		_lift._stand_at(to)
		_lift._show()
		var landing := LiftLanding.find(self, to)
		landing.put_doors(true)
		_lift.car.put_doors(true)
		await _physics(4)
		_look(landing, to)


func _check_ride() -> void:
	pass


func _check_memory() -> void:
	pass


func _look(landing: LiftLanding, id: String) -> void:
	var near := AABB(Vector3(-20.0, -5.0, -20.0), Vector3(40.0, 12.0, 24.5))
	var meshes: Array = []
	var hall := landing.get_parent() as LiftHall  # Its portal's the surround, on the ground floor.
	for node in current_scene.find_children("*", "MeshInstance3D", true, false):
		var it := node as MeshInstance3D
		if it.mesh == null or not it.is_visible_in_tree() or it.skeleton != NodePath("") and it.skin != null:
			continue
		var to_landing := landing.global_transform.affine_inverse() * it.global_transform
		if (to_landing * it.get_aabb()).intersects(near):
			var tris := it.mesh.generate_triangle_mesh()
			if tris:
				meshes.append([it, tris, to_landing.affine_inverse(), to_landing, landing.is_ancestor_of(it) or (hall and hall.is_ancestor_of(it)) or _lift.car.is_ancestor_of(it), to_landing * it.get_aabb()])
	var targets: Array[Vector3] = []
	var x := -1.3
	while x <= 1.3:
		for k in 24:  # Across the sill.
			targets.append(Vector3(x, 0.0, -0.3 + STEP * k))
		targets.append(Vector3(x, 2.36, 0.1))
		targets.append(Vector3(x, 2.36, 0.4))
		x += STEP * 2.0
	for s: float in [-1.0, 1.0]:
		for k in 24:  # And up the sides.
			for n in 9:
				targets.append(Vector3(s * 1.14, 0.05 + 0.27 * n, -0.3 + STEP * k))
	var holes := {}
	for eye in EYES:
		for target in targets:
			var seen := _see(meshes, eye, (target - eye).normalized())
			if seen != "":
				var key := "%s  eye %s" % [seen, eye]
				if not holes.has(key):
					holes[key] = [0, target]
				holes[key][0] += 1
	_check(holes.is_empty(), "no holes round the doorway on %s (%d meshes)" % [id, meshes.size()])
	for key: String in holes:
		print("    %d  %s  e.g. %s" % [holes[key][0], key, holes[key][1]])


## What's wrong with what's first seen that way, or "".
func _see(meshes: Array, eye: Vector3, way: Vector3) -> String:
	var best := INF
	var who: Array = []
	for each: Array in meshes:
		if not (each[5] as AABB).grow(0.01).intersects_ray(eye, way) is Vector3 and not (each[5] as AABB).has_point(eye):
			continue
		var from: Vector3 = each[2] * eye
		var along: Vector3 = (each[2] as Transform3D).basis * way
		for k in 8:
			var hit := (each[1] as TriangleMesh).intersect_ray(from, along.normalized())
			if hit.is_empty():
				break
			if (hit["normal"] as Vector3).dot(along) < 0.0:
				var at := ((each[3] as Transform3D) * (hit["position"] as Vector3)).distance_to(eye)
				if at < best:
					best = at
					who = each
				break
			from = (hit["position"] as Vector3) + along.normalized() * 0.001  # The back of something: not drawn.
	if who.is_empty():
		return "nothing at all"
	var spot := eye + way * best
	if not who[4] and (spot.y < -0.06 or spot.z > 0.5):
		return "%s at %s" % [current_scene.get_path_to(who[0]), spot.snapped(Vector3.ONE * 0.5)]
	return ""

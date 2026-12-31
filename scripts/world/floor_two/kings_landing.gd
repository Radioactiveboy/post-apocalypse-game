class_name KingsLanding
extends RefCounted
## The first of the Kings' floor you see, coming off their stair: a post
## across the gallery outside the doors, with a fire, sandbags and a sign to
## the barrack and the Court. It all stands along the rail, so there's a way
## past by the wall (check_floor_two.gd keeps it clear). And over the atrium,
## right opposite, the Court's crown and colours lit up on the gallery's edge, so you can tell
## from here whose floor it is and where he sits.
##
## Built in each side's frame with y 0 the gallery floor, like CourtGate. The
## people at it are KingsCrew's.

## Where the post stands along the west gallery; the doors are at x 3.6.
const POST_X := -4.4
const FIRE := Vector3(-2.95, 0.0, 18.5)
const NEON := Color(1.0, 0.12, 0.06)


## The post, on the stair's side.
static func build(root: Node3D) -> void:
	var tall := SecondFloor.UPPER_Y - SecondFloor.FLOOR_Y
	var edge := SecondFloor.EDGE_Z
	var face := SecondFloor.FACADE_Z
	var iron := FurnitureKit.black_iron()
	var batch := MeshBatch.new()
	_fire(root, FIRE)
	BrutalistKit.sandbags(batch, Vector3(POST_X, 0.0, edge + 0.3), Vector3(POST_X, 0.0, edge + 1.0), 4)
	BrutalistKit.barbell(batch, Transform3D(Basis.from_euler(Vector3(0.0, PI / 2.0, 0.0)), Vector3(POST_X + 0.05, 0.93, edge + 0.72)), 1.1, 2)
	# The sign, scrap plate slung under the slab on chains, facing the doors.
	var turn := Basis(Vector3.UP, PI / 2.0)
	var at := Vector3(POST_X, tall - 0.72, (edge + face) / 2.0)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.2, 0.18, 0.15)), Vector3(2.7, 0.88, 0.05), Transform3D(turn * Basis(Vector3.BACK, 0.02), at), 0.01, false)
	for z: float in [-1.2, 1.2]:
		batch.rod(iron, 0.014, at + Vector3(0.0, 0.4, z), Vector3(at.x, tall, at.z + z))
	BrutalistKit.spikes(batch, at + Vector3(0.0, -0.43, -1.3), at + Vector3(0.0, -0.43, 1.3), Vector3(0.0, -0.18, 0.0), 0.2)
	batch.build(root, "Post", false)
	MegablockKit.wall_decal(root, "kings_way", at + Vector3(0.045, 0.0, 0.0), Vector2(2.55, 0.8), 90.0)
	MegablockKit.crate(root, Vector3(-0.15, 0.0, 18.5), 91.0, "military")
	GrimeKit.model(root, "metal_stool_01", Vector3(-3.95, 0.0, 18.35), 30.0)
	_lamp(root, at + Vector3(1.3, 0.1, 0.0), Color(1.0, 0.42, 0.24), 1.6, 6.5)


## The crown and colours over the atrium, on the Court's side.
static func court_front(root: Node3D, gap: Vector2) -> void:
	var mid := (gap.x + gap.y) / 2.0
	var front := SecondFloor.EDGE_Z - 0.12
	var top := SecondFloor.UPPER_Y - SecondFloor.FLOOR_Y
	var batch := MeshBatch.new()
	var tube := MegablockKit.glow(NEON, 5.0)
	# A crown in strip light, off the edge of the slab overhead.
	var points: Array[Vector2] = [Vector2(-1.5, 0.1), Vector2(-1.9, 1.7), Vector2(-0.8, 0.85), Vector2(0.0, 2.2), Vector2(0.8, 0.85), Vector2(1.9, 1.7), Vector2(1.5, 0.1), Vector2(-1.5, 0.1)]
	for k in points.size() - 1:
		var from := points[k] * 1.5
		var to := points[k + 1] * 1.5
		batch.rod(tube, 0.08, Vector3(mid + from.x, top + from.y, front), Vector3(mid + to.x, top + to.y, front))
	batch.rod(tube, 0.08, Vector3(mid - 3.2, top - 0.35, front), Vector3(mid + 3.2, top - 0.35, front))
	for s: float in [-1.0, 1.0]:
		for k in 2:
			var x := mid + s * (2.55 + 0.35 * k)
			batch.rod(tube, 0.08, Vector3(x, top - 0.9 + 0.16 * k, front), Vector3(x, top + 0.2 - 0.16 * k, front))
	batch.build(root, "Crown", false)
	for s: float in [-1.0, 1.0]:
		FurnitureKit.banner(root, Vector3(mid + s * 3.6, 1.1, front), 180.0, Color(0.42, 0.05, 0.05), Color(0.9, 0.65, 0.2), 1.5, 3.4, "KK")
	_lamp(root, Vector3(mid, top - 0.2, front - 1.4), NEON, 2.2, 8.0)


## A fire outside the hole into the barrack, on the north side.
static func breach_fire(root: Node3D, gap: Vector2) -> void:
	_fire(root, Vector3(gap.y + 1.2, 0.0, SecondFloor.EDGE_Z + 0.7))


## A burn barrel without its shadows, which cost too much with the whole
## block in view.
static func _fire(root: Node3D, at: Vector3) -> void:
	var barrel := GrimeKit.burn_barrel(root, at)
	for light: Node in barrel.find_children("*", "OmniLight3D", true, false):
		light.remove_meta("optional_shadow")
		(light as OmniLight3D).shadow_enabled = false


static func _lamp(root: Node3D, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.name = "LandingLamp"
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = at
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))

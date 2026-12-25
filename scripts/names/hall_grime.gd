class_name HallGrime
extends RefCounted
## What the block has done to the Hall of Names (HallOfNames): leaks, soot,
## rust, a pipe that was there first, and whatever's been nailed over the
## holes. Ren looks after the tags. The building gets what's left.

const LEFT := HallRoom.LEFT
const RIGHT := HallRoom.RIGHT


static func dress_front(front: Node3D) -> void:
	for stain: Array in [
		["leak", Vector3(-3.1, 8.0, -0.012), Vector2(1.6, 3.0)], ["rust_streak", Vector3(3.2, 7.9, -0.012), Vector2(1.2, 2.6)],
		["leak", Vector3(0.6, 7.9, -0.012), Vector2(2.2, 2.4)], ["leak", Vector3(-2.3, 5.4, -0.062), Vector2(0.9, 2.0)],
		["rust_streak", Vector3(2.35, 5.4, -0.062), Vector2(0.7, 1.9)], ["scorch", Vector3(-3.2, 2.3, -0.062), Vector2(1.5, 1.7)],
		["dirt", Vector3(-3.25, 0.7, -0.062), Vector2(1.5, 1.4)], ["dirt", Vector3(3.25, 0.7, -0.062), Vector2(1.5, 1.4)],
		["leak", Vector3(3.6, 1.6, -0.062), Vector2(0.8, 2.6)],
	]:
		MegablockKit.wall_decal(front, stain[0], stain[1], stain[2], 180.0)
	# Down the signboard, which leans.
	for stain: Array in [["leak", Vector3(-1.5, 0.1, -0.05), Vector2(1.1, 1.0)], ["rust_streak", Vector3(1.75, 0.05, -0.05), Vector2(0.6, 1.1)], ["dirt", Vector3(0.3, -0.35, -0.05), Vector2(3.4, 0.5)]]:
		var mark := GrimeKit.decal(front, stain[0], Vector3.ZERO, stain[2], 0.0, true)
		mark.transform = Transform3D(Basis(Vector3.RIGHT, -0.12), HallFront.SIGN_AT) * Transform3D(HallFront.OUT, stain[1])
	for stain: Array in [
		["dirt", Vector3(0.0, 0.0, -1.0), Vector3(4.6, 0.0, 2.0)], ["puddle", Vector3(2.5, 0.0, -1.9), Vector3(2.2, 0.0, 1.2)],
		["dirt", Vector3(-3.0, 0.0, -1.3), Vector3(2.6, 0.0, 1.8)], ["oil", Vector3(-1.3, 0.0, -2.1), Vector3(1.8, 0.0, 1.1)],
	]:
		MegablockKit.decal(front, stain[0], stain[1], stain[2], (stain[1] as Vector3).x * 40.0)
	MegablockKit.pipe_run(front, Vector3(3.9, 0.0, -0.13), Vector3(3.9, 8.6, -0.13), 0.065)
	MegablockKit.pipe_run(front, Vector3(3.9, 6.72, -0.13), Vector3(-1.4, 7.3, -0.1), 0.045)
	MegablockKit.cable_run(front, Vector3(3.8, 7.4, -0.2), Vector3(-3.8, 7.2, -0.2), 0.5, 4)
	MegablockKit.cable_run(front, Vector3(3.7, 3.35, -0.3), Vector3(-2.75, 3.3, -0.9), 0.14, 2)
	GrimeKit.model(front, "exterior_aircon_unit", Vector3(1.9, 7.25, -0.32), 180.0, 1.0, false, "rusted")
	MegablockKit.litter(front, Vector3(-2.6, 0.0, -1.2), 1.5, 18, 4105)
	MegablockKit.litter(front, Vector3(2.8, 0.0, -1.2), 1.3, 14, 4106)
	# Sheet iron over the worst of the eave, and a tarpaulin over the rest.
	var batch := MeshBatch.new()
	var rust := FukuGrime.dirty(Color(0.13, 0.06, 0.035), 0.8)
	var pitch := Basis(Vector3.RIGHT, -atan2(0.74, 1.77))
	batch.box(rust, Vector3(1.35, 0.02, 1.2), Transform3D(pitch * Basis(Vector3.UP, 0.05), Vector3(-1.9, 3.85, -0.98)), false)
	batch.box(rust, Vector3(0.7, 0.02, 0.9), Transform3D(pitch * Basis(Vector3.UP, -0.12), Vector3(-1.1, 3.79, -1.22)), false)
	var tarp := FukuGrime.dirty(Color(0.06, 0.1, 0.13), 0.5)
	batch.box(tarp, Vector3(1.5, 0.018, 1.5), Transform3D(pitch * Basis(Vector3.UP, -0.06), Vector3(2.2, 3.87, -0.95)), false)
	batch.box(tarp, Vector3(1.4, 0.3, 0.018), Transform3D(Basis(Vector3.BACK, 0.03), Vector3(2.2, 3.4, -1.84)), false)
	for x: float in [1.7, 2.6]:
		batch.box(MegablockKit.flat(Color(0.16, 0.14, 0.12), 0.95), Vector3(0.2, 0.1, 0.14), Transform3D(pitch * Basis(Vector3.UP, x), Vector3(x, 3.99, -0.8)), false)
	batch.build(front, "Patches")


static func dress_room(room: Node3D) -> void:
	var back := HallOfNames.DEPTH - 0.032
	for stain: Array in [
		["leak", Vector3(-3.0, 2.3, back), Vector2(1.5, 3.0), 180.0], ["leak", Vector3(3.2, 2.4, back), Vector2(1.2, 2.8), 180.0],
		["scorch", Vector3(-1.4, 3.1, back), Vector2(2.6, 1.6), 180.0], ["scorch", Vector3(1.5, 3.1, back), Vector2(2.8, 1.6), 180.0],
		["leak", Vector3(LEFT + 0.042, 2.2, 7.4), Vector2(1.7, 3.2), 90.0], ["dirt", Vector3(LEFT + 0.042, 0.4, 2.0), Vector2(3.0, 0.7), 90.0],
		["leak", Vector3(RIGHT - 0.042, 2.2, 7.4), Vector2(1.7, 3.2), -90.0], ["dirt", Vector3(RIGHT - 0.042, 0.4, 1.8), Vector2(3.0, 0.7), -90.0],
		["rust_streak", Vector3(-3.0, 2.0, HallOfNames.FRONT_WALL + 0.005), Vector2(1.0, 2.8), 0.0], ["leak", Vector3(3.1, 2.4, HallOfNames.FRONT_WALL + 0.005), Vector2(1.4, 3.0), 0.0],
		["graffiti_3", Vector3(3.2, 1.2, HallOfNames.FRONT_WALL + 0.006), Vector2(1.0, 0.7), 0.0],
	]:
		MegablockKit.wall_decal(room, stain[0], stain[1], stain[2], stain[3])
	for stain: Array in [
		["dirt", Vector3(0.0, 0.034, 1.4), Vector3(1.9, 0.0, 1.8), 10.0], ["dirt", Vector3(0.2, 0.034, 3.6), Vector3(1.8, 0.0, 2.0), 95.0],
		["dirt", Vector3(-1.6, 0.02, 2.6), Vector3(2.6, 0.0, 3.4), 0.0], ["oil", Vector3(1.4, 0.02, 4.4), Vector3(2.0, 0.0, 1.6), 40.0],
		["puddle", Vector3(-1.75, 0.02, 5.75), Vector3(1.7, 0.0, 1.2), 20.0], ["scorch", Vector3(0.0, 0.02, 6.1), Vector3(1.5, 0.0, 1.0), 0.0],
		["dirt", Vector3(2.6, 0.02, 5.8), Vector3(2.4, 0.0, 1.8), 60.0],
	]:
		MegablockKit.decal(room, stain[0], stain[1], stain[2], stain[3])
	# The roof lets in; a pan's under the worst of it.
	GrimeKit.model(room, "pot_enamel_01", Vector3(-1.75, 0.02, 5.75), 30.0, 1.0, false)
	GrimeKit.model(room, "plastic_jerrycan", Vector3(LEFT + 0.35, 0.0, 6.25), 70.0, 1.0, false)
	GrimeKit.model(room, "cardboard_box_01", Vector3(RIGHT - 0.42, 0.0, 7.35), 12.0, 1.0, false)
	MegablockKit.litter(room, Vector3(-2.0, 0.02, 1.4), 1.2, 12, 4107)
	MegablockKit.litter(room, Vector3(1.6, 0.02, 5.6), 1.4, 12, 4108)
	# The grill's old extractor and gas pipe, never taken out.
	MegablockKit.pipe_run(room, Vector3(LEFT, 4.2, 5.2), Vector3(RIGHT, 4.2, 5.2), 0.16)
	MegablockKit.pipe_run(room, Vector3(LEFT + 0.12, 0.0, 8.3), Vector3(LEFT + 0.12, 4.5, 8.3), 0.05)
	MegablockKit.cable_run(room, Vector3(LEFT + 0.1, 3.95, 7.0), Vector3(HallRoom.DESK.x - 0.1, 3.9, HallRoom.DESK.z), 0.3, 2)
	var batch := MeshBatch.new()
	# Panes that went, and what's behind them now.
	var middle := Vector3(0.0, 2.55, HallOfNames.DEPTH - 0.066)
	for pane: Array in [[Vector2(0.45, 0.3), Color(0.05, 0.035, 0.03)], [Vector2(-0.75, 0.3), Color(0.2, 0.13, 0.08)], [Vector2(-0.45, -0.3), Color(0.24, 0.16, 0.09)]]:
		batch.box(FukuGrime.dirty(pane[1], 0.95), Vector3(0.29, 0.58, 0.006), Transform3D(Basis.IDENTITY, middle + Vector3(pane[0].x, pane[0].y, 0.0)), false)
	# Boards over a hole in the floor.
	for i in 3:
		batch.box(FukuGrime.dirty(Color(0.24, 0.17, 0.11), 0.95), Vector3(1.1, 0.02, 0.17), Transform3D(Basis(Vector3.UP, 0.06 * (i - 1)), Vector3(-1.35, 0.026, 3.7 + i * 0.2)), false)
	batch.build(room, "Patches", false)

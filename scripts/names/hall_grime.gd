class_name HallGrime
extends RefCounted
## What the block has done to the Hall of Names (HallOfNames): leaks, rust,
## soot, rubbish, and a pipe or two that were there first. The Sogabes look
## after the drawers. The building gets what's left.

const LEFT := HallRoom.LEFT
const RIGHT := HallRoom.RIGHT


static func dress_front(front: Node3D) -> void:
	for stain: Array in [
		["rust_streak", Vector3(-3.2, 1.0, -0.068), Vector2(1.2, 1.6)], ["leak", Vector3(3.3, 1.2, -0.068), Vector2(1.1, 2.0)],
		["dirt", Vector3(-3.25, 0.4, -0.07), Vector2(1.5, 0.9)], ["dirt", Vector3(3.25, 0.4, -0.07), Vector2(1.5, 0.9)],
		["graffiti_3", Vector3(-3.25, 0.75, -0.072), Vector2(1.0, 0.65)],
	]:
		MegablockKit.wall_decal(front, stain[0], stain[1], stain[2], 180.0)
	for stain: Array in [
		["dirt", Vector3(0.0, 0.0, -1.2), Vector3(5.2, 0.0, 2.2)], ["puddle", Vector3(1.6, 0.0, -2.0), Vector3(2.6, 0.0, 1.4)],
		["dirt", Vector3(-3.0, 0.0, -1.3), Vector3(2.6, 0.0, 1.8)], ["oil", Vector3(-1.3, 0.0, -2.1), Vector3(1.8, 0.0, 1.1)],
		["puddle", Vector3(-2.2, 0.0, -1.7), Vector3(1.5, 0.0, 1.0)],
	]:
		MegablockKit.decal(front, stain[0], stain[1], stain[2], (stain[1] as Vector3).x * 40.0)
	MegablockKit.pipe_run(front, Vector3(3.86, 0.0, -0.2), Vector3(3.86, 9.6, -0.2), 0.065)
	GrimeKit.model(front, "exterior_aircon_unit", Vector3(2.6, 8.1, -0.42), 180.0, 1.0, false, "rusted")
	GrimeKit.model(front, "exterior_aircon_unit", Vector3(-1.9, 7.7, -0.42), 180.0, 1.0, false, "rusted")
	MegablockKit.litter(front, Vector3(-2.6, 0.0, -1.3), 1.5, 18, 4105)
	MegablockKit.litter(front, Vector3(2.6, 0.0, -1.3), 1.4, 16, 4106)


static func dress_room(room: Node3D) -> void:
	for stain: Array in [
		["leak", Vector3(LEFT + 0.01, 2.6, 8.1), Vector2(0.8, 3.0), 90.0], ["rust_streak", Vector3(-2.6, 2.0, HallOfNames.DEPTH - 0.01), Vector2(1.4, 2.6), 180.0],
		["leak", Vector3(2.8, 1.9, HallOfNames.DEPTH - 0.01), Vector2(1.8, 2.6), 180.0], ["scorch", Vector3(0.2, 2.2, HallOfNames.DEPTH - 0.012), Vector2(3.4, 1.8), 180.0],
		["leak", Vector3(-3.0, 6.6, HallOfNames.FRONT_WALL + 0.005), Vector2(1.6, 4.0), 0.0], ["rust_streak", Vector3(2.9, 6.2, HallOfNames.FRONT_WALL + 0.005), Vector2(1.4, 3.6), 0.0],
		["leak", Vector3(0.4, 5.6, HallOfNames.FRONT_WALL + 0.005), Vector2(2.4, 4.0), 0.0], ["graffiti_1", Vector3(-3.05, 1.5, HallOfNames.FRONT_WALL + 0.006), Vector2(1.1, 0.8), 0.0],
	]:
		MegablockKit.wall_decal(room, stain[0], stain[1], stain[2], stain[3])
	for stain: Array in [
		["dirt", Vector3(0.2, 0.036, 1.4), Vector3(2.4, 0.0, 2.2), 10.0], ["dirt", Vector3(-1.5, 0.036, 3.4), Vector3(2.4, 0.0, 3.8), 0.0],
		["oil", Vector3(1.5, 0.036, 3.9), Vector3(2.0, 0.0, 1.8), 40.0], ["puddle", Vector3(-1.6, 0.036, 5.3), Vector3(2.0, 0.0, 1.5), 20.0],
		["dirt", Vector3(2.0, 0.036, 6.2), Vector3(2.8, 0.0, 2.0), 60.0], ["oil", Vector3(-2.2, 0.036, 6.8), Vector3(2.0, 0.0, 1.8), 110.0],
	]:
		MegablockKit.decal(room, stain[0], stain[1], stain[2], stain[3])
	# Under the stair, and in the corners.
	GrimeKit.model(room, "pot_enamel_01", Vector3(-1.55, 0.03, 5.2), 30.0, 1.0, false)
	GrimeKit.model(room, "cardboard_box_01", Vector3(LEFT + 0.45, 0.0, 4.9), 12.0, 1.0, false)
	GrimeKit.model(room, "old_military_crate", Vector3(LEFT + 0.5, 0.0, 4.1), 86.0)
	GrimeKit.model(room, "metal_tool_chest", Vector3(3.55, 0.0, 1.72), -90.0, 0.8, false)
	MegablockKit.litter(room, Vector3(-1.8, 0.03, 1.4), 1.2, 12, 4107)
	MegablockKit.litter(room, Vector3(1.6, 0.03, 5.8), 1.2, 12, 4108)
	MegablockKit.pipe_run(room, Vector3(LEFT + 0.12, 0.0, 8.36), Vector3(LEFT + 0.12, 9.0, 8.36), 0.06)
	MegablockKit.pipe_run(room, Vector3(LEFT, 8.9, 1.9), Vector3(RIGHT, 8.9, 1.9), 0.16)

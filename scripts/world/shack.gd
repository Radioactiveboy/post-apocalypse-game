class_name Shack
extends Node3D
## A one-room scrap-metal shack the player can walk into: a hinged door on
## the front (+Z) wall, a boarded window, a sloped tin roof, and a lived-in
## interior with a cot, table, lantern and a footlocker to search.

const WIDTH := 5.0
const DEPTH := 4.0
const WALL := 0.1
const WALL_HEIGHT := 2.6
const FRONT_HEIGHT := 2.95
const ROOF_TILT := -5.0
const DOOR_X := 1.2
const DOOR_WIDTH := 1.1
const DOOR_HEIGHT := 2.1
## What the footlocker holds.
const STASH_CONTENTS := {"canned_food": 2, "water": 2, "medkit": 1}

var door: Door


func _ready() -> void:
	_build_walls()
	_build_roof()
	_build_door()
	_build_interior()


func _build_walls() -> void:
	var tints: Array[StandardMaterial3D] = [
		Scenery.sheet_metal(Color(0.62, 0.6, 0.55)),
		Scenery.sheet_metal(Color(0.5, 0.55, 0.52)),
		Scenery.sheet_metal(Color(0.7, 0.6, 0.48)),
	]
	var half_w := WIDTH / 2.0
	var half_d := DEPTH / 2.0
	var front_z := half_d - WALL / 2.0

	# Front wall, split around the doorway.
	var door_left := DOOR_X - DOOR_WIDTH / 2.0
	var door_right := DOOR_X + DOOR_WIDTH / 2.0
	var left_width := door_left + half_w
	Scenery.box(self, Vector3(left_width, FRONT_HEIGHT, WALL), Vector3(-half_w + left_width / 2.0, FRONT_HEIGHT / 2.0, front_z), tints[0])
	var right_width := half_w - door_right
	Scenery.box(self, Vector3(right_width, FRONT_HEIGHT, WALL), Vector3(half_w - right_width / 2.0, FRONT_HEIGHT / 2.0, front_z), tints[1])
	var header := FRONT_HEIGHT - DOOR_HEIGHT
	Scenery.box(self, Vector3(DOOR_WIDTH, header, WALL), Vector3(DOOR_X, DOOR_HEIGHT + header / 2.0, front_z), tints[2])
	# Door frame posts.
	var frame := Scenery.wood(Color(0.4, 0.32, 0.24))
	for x: float in [door_left - 0.04, door_right + 0.04]:
		Scenery.box(self, Vector3(0.08, DOOR_HEIGHT + 0.08, WALL + 0.06), Vector3(x, (DOOR_HEIGHT + 0.08) / 2.0, front_z), frame, Vector3.ZERO, false)
	Scenery.box(self, Vector3(DOOR_WIDTH + 0.16, 0.08, WALL + 0.06), Vector3(DOOR_X, DOOR_HEIGHT + 0.04, front_z), frame, Vector3.ZERO, false)

	# Back and west walls are solid.
	Scenery.box(self, Vector3(WIDTH, WALL_HEIGHT, WALL), Vector3(0.0, WALL_HEIGHT / 2.0, -front_z), tints[1])
	var side_x := half_w - WALL / 2.0
	var side_depth := DEPTH - WALL * 2.0
	Scenery.box(self, Vector3(WALL, WALL_HEIGHT, side_depth), Vector3(-side_x, WALL_HEIGHT / 2.0, 0.0), tints[2])

	# East wall, split around a boarded-up window.
	var win_back := -0.6
	var win_front := 0.4
	var win_bottom := 1.1
	var win_top := 1.8
	var inner_back := -half_d + WALL
	var inner_front := half_d - WALL
	Scenery.box(self, Vector3(WALL, win_bottom, side_depth), Vector3(side_x, win_bottom / 2.0, 0.0), tints[0])
	var above := WALL_HEIGHT - win_top
	Scenery.box(self, Vector3(WALL, above, side_depth), Vector3(side_x, win_top + above / 2.0, 0.0), tints[0])
	var window_height := win_top - win_bottom
	var window_y := win_bottom + window_height / 2.0
	Scenery.box(self, Vector3(WALL, window_height, win_back - inner_back), Vector3(side_x, window_y, (inner_back + win_back) / 2.0), tints[2])
	Scenery.box(self, Vector3(WALL, window_height, inner_front - win_front), Vector3(side_x, window_y, (inner_front + win_front) / 2.0), tints[1])
	var board := Scenery.wood(Color(0.55, 0.45, 0.34))
	var window_z := (win_back + win_front) / 2.0
	Scenery.box(self, Vector3(0.04, 0.14, 1.25), Vector3(side_x + 0.08, window_y + 0.05, window_z), board, Vector3(28.0, 0.0, 0.0))
	Scenery.box(self, Vector3(0.04, 0.14, 1.2), Vector3(side_x + 0.1, window_y - 0.1, window_z), board, Vector3(-12.0, 0.0, 0.0), false)

	# Strips under the sloping roof close the gaps above the side walls.
	var strip := 0.55
	for x: float in [-side_x, side_x]:
		Scenery.box(self, Vector3(WALL, strip, DEPTH), Vector3(x, WALL_HEIGHT + 0.22 - strip / 2.0 + 0.05, 0.0), tints[0], Vector3(ROOF_TILT, 0.0, 0.0), false)


func _build_roof() -> void:
	var roof := Scenery.sheet_metal(Color(0.55, 0.5, 0.45))
	var rise := tan(deg_to_rad(-ROOF_TILT)) * DEPTH / 2.0
	var y := WALL_HEIGHT + rise + 0.05
	Scenery.box(self, Vector3(WIDTH + 0.5, 0.05, DEPTH + 0.7), Vector3(0.0, y, 0.15), roof, Vector3(ROOF_TILT, 0.0, 0.0))
	# A few tyres and a plank weigh the roof down against the wind.
	var rubber := Scenery.flat(Color(0.1, 0.1, 0.1), 0.9)
	for spot: Vector2 in [Vector2(-1.4, -0.6), Vector2(1.6, 0.8)]:
		var tyre := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.2
		torus.outer_radius = 0.36
		torus.material = rubber
		tyre.mesh = torus
		tyre.position = Vector3(spot.x, y + 0.08 + spot.y * tan(deg_to_rad(-ROOF_TILT)), spot.y)
		tyre.rotation_degrees.x = ROOF_TILT
		add_child(tyre)
	Scenery.box(self, Vector3(0.2, 0.05, DEPTH), Vector3(0.2, y + 0.05, 0.15), Scenery.wood(Color(0.45, 0.38, 0.3)), Vector3(ROOF_TILT, 8.0, 0.0), false)


func _build_door() -> void:
	door = Door.new()
	door.name = "Door"
	door.width = DOOR_WIDTH
	door.height = DOOR_HEIGHT
	door.position = Vector3(DOOR_X, 0.0, DEPTH / 2.0 - WALL / 2.0)
	add_child(door)
	var door_sign := Label3D.new()
	door_sign.text = "KEEP\nOUT"
	door_sign.font_size = 72
	door_sign.outline_size = 0
	door_sign.modulate = Color(0.65, 0.12, 0.08)
	door_sign.pixel_size = 0.004
	door_sign.position = Vector3(0.0, 0.25, 0.065)
	door_sign.rotation_degrees.z = -6.0
	door.leaf.add_child(door_sign)


func _build_interior() -> void:
	var half_w := WIDTH / 2.0
	var half_d := DEPTH / 2.0
	var floor_wood := Scenery.wood(Color(0.45, 0.38, 0.3))
	Scenery.box(self, Vector3(WIDTH - WALL * 2.0, 0.04, DEPTH - WALL * 2.0), Vector3(0.0, 0.02, 0.0), floor_wood, Vector3.ZERO, false)
	# Rag rug.
	Scenery.box(self, Vector3(1.6, 0.01, 1.1), Vector3(-0.1, 0.045, 0.1), Scenery.flat(Color(0.45, 0.22, 0.16)), Vector3(0.0, 8.0, 0.0), false)

	# Cot along the west wall.
	var cot_x := -half_w + 0.55
	var cot_z := -0.75
	var metal := Scenery.flat(Color(0.3, 0.32, 0.3), 0.6, 0.7)
	for dx: float in [-0.35, 0.35]:
		for dz: float in [-0.9, 0.9]:
			Scenery.box(self, Vector3(0.04, 0.4, 0.04), Vector3(cot_x + dx, 0.2, cot_z + dz), metal, Vector3.ZERO, false)
	Scenery.box(self, Vector3(0.8, 0.08, 1.9), Vector3(cot_x, 0.42, cot_z), Scenery.flat(Color(0.35, 0.38, 0.28)))
	Scenery.box(self, Vector3(0.72, 0.12, 1.8), Vector3(cot_x, 0.52, cot_z), Scenery.flat(Color(0.52, 0.5, 0.42)), Vector3.ZERO, false)
	Scenery.box(self, Vector3(0.5, 0.1, 0.3), Vector3(cot_x, 0.62, cot_z - 0.7), Scenery.flat(Color(0.7, 0.68, 0.6)), Vector3(0.0, 5.0, 0.0), false)
	# Blanket thrown over the foot of the cot.
	Scenery.box(self, Vector3(0.78, 0.04, 0.8), Vector3(cot_x, 0.6, cot_z + 0.45), Scenery.flat(Color(0.3, 0.35, 0.45)), Vector3(0.0, -4.0, 0.0), false)

	# Footlocker at the foot of the cot, with supplies inside.
	var locker_pos := Vector3(cot_x, 0.0, cot_z + 1.4)
	Scenery.box(self, Vector3(0.75, 0.42, 0.42), locker_pos + Vector3(0.0, 0.21, 0.0), Scenery.flat(Color(0.28, 0.33, 0.24), 0.7, 0.3))
	Scenery.box(self, Vector3(0.77, 0.04, 0.44), locker_pos + Vector3(0.0, 0.43, 0.0), Scenery.flat(Color(0.22, 0.26, 0.2), 0.7, 0.3), Vector3.ZERO, false)
	var stash := Stash.new()
	stash.name = "Footlocker"
	stash.contents = STASH_CONTENTS.duplicate()
	stash.position = locker_pos
	add_child(stash)

	# Table and crate seat in the back east corner.
	var table_pos := Vector3(half_w - 0.65, 0.0, -half_d + 0.5)
	var table_wood := Scenery.wood(Color(0.55, 0.45, 0.33))
	Scenery.box(self, Vector3(1.0, 0.05, 0.65), table_pos + Vector3(0.0, 0.76, 0.0), table_wood)
	for dx: float in [-0.44, 0.44]:
		for dz: float in [-0.27, 0.27]:
			Scenery.box(self, Vector3(0.05, 0.74, 0.05), table_pos + Vector3(dx, 0.37, dz), table_wood, Vector3.ZERO, false)
	Scenery.box(self, Vector3(0.45, 0.45, 0.45), table_pos + Vector3(-0.2, 0.225, 0.65), Scenery.wood(Color(0.5, 0.36, 0.24)), Vector3(0.0, 14.0, 0.0))
	# Tin cup and a can on the table.
	Scenery.cylinder(self, 0.04, 0.09, table_pos + Vector3(0.25, 0.83, 0.1), Scenery.flat(Color(0.6, 0.6, 0.58), 0.4, 0.8), Vector3.ZERO, false)
	Scenery.cylinder(self, 0.05, 0.12, table_pos + Vector3(-0.3, 0.845, -0.1), Scenery.flat(Color(0.7, 0.3, 0.2), 0.5, 0.5), Vector3.ZERO, false)
	_add_lantern(table_pos + Vector3(0.05, 0.785, -0.1))

	# Note pinned to the wall above the table.
	var note := Label3D.new()
	note.text = "DAY 212\nWater's running low.\nHeading north to the dam.\nTake what you need.\n- R"
	note.font_size = 28
	note.outline_size = 0
	note.modulate = Color(0.12, 0.1, 0.08)
	note.pixel_size = 0.0025
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.position = table_pos + Vector3(0.0, 1.55, -0.33)
	note.rotation_degrees.z = 3.0
	add_child(note)
	Scenery.box(self, Vector3(0.55, 0.42, 0.005), note.position + Vector3(0.0, 0.0, -0.006), Scenery.flat(Color(0.85, 0.8, 0.68)), Vector3(0.0, 0.0, 3.0), false)

	# Shelf on the back wall with jars and cans.
	var shelf_pos := Vector3(-0.4, 1.45, -half_d + WALL + 0.15)
	Scenery.box(self, Vector3(1.3, 0.04, 0.3), shelf_pos, table_wood, Vector3.ZERO, false)
	Scenery.box(self, Vector3(1.3, 0.04, 0.3), shelf_pos + Vector3(0.0, -0.5, 0.0), table_wood, Vector3.ZERO, false)
	var colors: Array[Color] = [Color(0.6, 0.6, 0.58), Color(0.75, 0.6, 0.25), Color(0.3, 0.5, 0.35), Color(0.6, 0.6, 0.58)]
	for i in colors.size():
		var x := -0.5 + i * 0.3
		Scenery.cylinder(self, 0.06, 0.16, shelf_pos + Vector3(x, 0.1, 0.0), Scenery.flat(colors[i], 0.5, 0.6), Vector3.ZERO, false)
	Scenery.box(self, Vector3(0.35, 0.25, 0.22), shelf_pos + Vector3(-0.25, -0.355, 0.0), Scenery.flat(Color(0.6, 0.5, 0.35)), Vector3(0.0, -6.0, 0.0), false)
	Scenery.cylinder(self, 0.07, 0.3, shelf_pos + Vector3(0.35, -0.33, 0.0), Scenery.flat(Color(0.35, 0.4, 0.3), 0.4, 0.2), Vector3.ZERO, false)


func _add_lantern(pos: Vector3) -> void:
	var metal := Scenery.flat(Color(0.25, 0.25, 0.22), 0.5, 0.8)
	Scenery.cylinder(self, 0.08, 0.04, pos + Vector3(0.0, 0.02, 0.0), metal, Vector3.ZERO, false)
	Scenery.cylinder(self, 0.06, 0.16, pos + Vector3(0.0, 0.12, 0.0), Scenery.glow(Color(1.0, 0.7, 0.35), 3.0), Vector3.ZERO, false)
	Scenery.cylinder(self, 0.07, 0.05, pos + Vector3(0.0, 0.225, 0.0), metal, Vector3.ZERO, false, 0.03)
	var light := FlickerLight.new()
	light.name = "Lantern"
	light.light_color = Color(1.0, 0.72, 0.4)
	light.light_energy = 1.6
	light.omni_range = 5.0
	light.flicker = 0.08
	light.position = pos + Vector3(0.0, 0.2, 0.0)
	add_child(light)

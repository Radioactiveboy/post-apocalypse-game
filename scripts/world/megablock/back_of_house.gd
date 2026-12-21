class_name BackOfHouse
extends RefCounted
## The service side of the megablock's ground floor: a corridor running
## behind each row of shops, narrow alleys turning off the concourse into
## it, and a maintenance room in each corner where two corridors meet.
## Everything is built in a side's frame (see Megablock), and kept cheap:
## batched meshes, one light per corridor stretch and per room, no shadows.
##
## Corridor: from the shops' back walls (z = 40.8) to its back wall (44).
## Corner room: x 32..44, z 32..44 of the side's frame, open to this side's
## corridor along z > 40.8 and to the next side's corridor along x > 40.8.
##
## Behind the corridor's back wall (44..44.6) is a row of back rooms
## (44.6..53), x -44.6..44.6, cut into three blocks by two cross alleys.
## Most rooms are sealed; two per side can be walked into. Behind them the
## back lane (53..58) runs right round the block to the outer wall
## (58..58.6), turning through a corner yard (x and z 44.6..58) that this
## side owns, like the corner room.

const CORRIDOR_START := Megablock.SHOP_FRONT + Shop.DEPTH + Shop.BACK_WALL
const ALLEY_HALF := 1.6
const ROOM_KINDS: Array[String] = ["generator", "pumps", "squat", "storage"]

const ROW_START := Megablock.OUTER + 0.6
const ROW_END := 53.0
const LANE_END := Megablock.BACK_OUTER
## Centres of the cross alleys from the corridor to the back lane.
const CROSS_X: Array[float] = [-20.0, 20.0]
const CROSS_HALF := 1.5
## Walls between back rooms, besides the ends of the blocks.
const DIVIDERS: Array[float] = [-33.0, -6.0, 6.0, 33.0]
const DOOR_WIDTH := 1.6
const DOOR_HEIGHT := 2.6
const ROOM_CEILING := 4.6
## The back rooms that can be walked into, by side: [west, east]. The west
## one is x -33..-21.5, the east one 33..44.6 (behind the corner room).
const BACK_ROOMS: Array = [["den", "workshop"], ["water", "clinic"], ["collapsed", "dorm"], ["chapel", "cold_store"]]
## Doors of those rooms, along X from the room's middle: in from the
## corridor (or corner room), and out to the back lane.
const ROOM_DOOR_IN := 0.5
const ROOM_DOOR_OUT := 3.5
const ROOM_HALF_DEPTH := (ROW_END - 0.3 - ROW_START) / 2.0
const CARGO_NAMES: Array[String] = ["CARGO 14-S", "CARGO 3-E", "CARGO 9-N", "CARGO 11-W"]
## The transit gate's blast doors (south side) open onto the Hive outside,
## so the gate's outer lock housing fills the back lane behind them: the
## lane stops at a bulkhead either side, x = ±GATE_HALF.
const GATE_SIDE := 0
const GATE_HALF := 9.0
const BULKHEAD := 0.8

var level: Megablock
var _rng := RandomNumberGenerator.new()


func _init(owner_level: Megablock) -> void:
	level = owner_level
	_rng.seed = 5150


## Pipes, conduit, cables and grime along one side's corridor. `gaps` are
## [from, to] x ranges the corridor doesn't run through (the halls).
func build_corridor(root: Node3D, side: int, gaps: Array[Vector2], doors: Array[float]) -> void:
	var frame := Megablock.side_frame(side)
	var runs := _runs(gaps)
	var batch := MeshBatch.new()
	var pipe := MegablockKit.metal_panel(Color(0.5, 0.47, 0.42))
	var rust := MegablockKit.rusted_metal()
	var wall_z := Megablock.OUTER - 0.3
	for run in runs:
		# Pipe bundle along the outer wall, a cable tray higher up.
		batch.rod(rust, 0.2, Vector3(run.x, 2.6, wall_z), Vector3(run.y, 2.6, wall_z))
		batch.rod(pipe, 0.1, Vector3(run.x, 3.1, wall_z - 0.05), Vector3(run.y, 3.1, wall_z - 0.05))
		batch.rod(pipe, 0.06, Vector3(run.x, 3.4, wall_z - 0.05), Vector3(run.y, 3.4, wall_z - 0.05))
		batch.box(MegablockKit.metal_panel(Color(0.3, 0.3, 0.3)), Vector3(run.y - run.x, 0.08, 0.6), Transform3D(Basis.IDENTITY, Vector3((run.x + run.y) / 2.0, 6.0, wall_z - 0.3)), false)
		var x := run.x + 1.5
		while x < run.y - 1.0:
			# Brackets, and conduit boxes with a dim indicator now and then
			# (none across the doorways into the back rooms).
			if _near_any(x, doors, 2.6):
				x += 4.0
				continue
			batch.box(pipe, Vector3(0.1, 1.2, 0.35), Transform3D(Basis.IDENTITY, Vector3(x, 2.9, wall_z - 0.1)), false)
			if _rng.randf() < 0.35:
				batch.box(MegablockKit.metal_panel(Color(0.4, 0.42, 0.4)), Vector3(0.6, 0.8, 0.25), Transform3D(Basis.IDENTITY, Vector3(x + 0.8, 1.4, wall_z - 0.15)), false)
				batch.box(MegablockKit.glow(Color(1.0, 0.2, 0.1) if _rng.randf() < 0.5 else Color(0.3, 1.0, 0.4), 3.0), Vector3(0.05, 0.05, 0.02), Transform3D(Basis.IDENTITY, Vector3(x + 0.95, 1.65, wall_z - 0.28)), false)
			x += 4.0
		# Emissive strip lights on the back wall of the shops, mostly dead.
		var lx := run.x + 3.0
		while lx < run.y - 2.0:
			var live := _rng.randf() < 0.4
			batch.box(MegablockKit.glow(Color(0.7, 0.9, 0.8), 2.5 if live else 0.05), Vector3(1.2, 0.08, 0.1), Transform3D(Basis.IDENTITY, Vector3(lx, 3.6, CORRIDOR_START + 0.06)), false)
			lx += 6.0
		MegablockKit.litter(root, Vector3((run.x + run.y) / 2.0, 0.0, 42.4), (run.y - run.x) / 2.0, int((run.y - run.x) * 1.5), side * 31 + int(run.x))
		for i in 2:
			var px := _rng.randf_range(run.x + 1.0, run.y - 1.0)
			MegablockKit.decal(root, ["puddle", "oil", "dirt"][i % 3], Vector3(px, 0.0, 42.4), Vector3(_rng.randf_range(1.5, 2.8), 0.0, 2.2), _rng.randf() * 360.0)
		var mid := Vector3((run.x + run.y) / 2.0, 0.0, 42.4)
		level.add_hook("atmo_drip", frame * Vector3(mid.x + 2.0, Megablock.CEILING - 0.2, 42.0))
		level.add_hook("atmo_hum", frame * Vector3(mid.x, 2.6, wall_z - 0.2), {"strength": 0.5})
		level.add_hook("atmo_dust", frame * Vector3(mid.x, 3.0, 42.4), {"extents": (frame.basis * Vector3((run.y - run.x) / 2.0, 3.0, 1.6)).abs(), "strength": 0.6})
	batch.build(root, "ServiceCorridor", false)
	MegablockKit.wall_decal(root, "stencil_warning", Vector3(runs[0].x + 3.0, 1.6, Megablock.OUTER - 0.01), Vector2(1.4, 1.0), 180.0)


## Lights for the corridor: one near each given x (the alley mouths and the
## middle of stretches with no alley).
func light_corridor(root: Node3D, xs: Array[float]) -> void:
	for x in xs:
		var light := OmniLight3D.new()
		light.name = "CorridorLight"
		light.light_color = Color(0.75, 0.9, 0.85)
		light.light_energy = 1.3
		light.omni_range = 13.0
		light.position = Vector3(x, 3.4, 42.0)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT))


## An alley through a shop slot from the concourse to the corridor, with a
## turn into the corridor at its end. `cx` is the slot's centre.
func build_alley(root: Node3D, side: int, cx: float) -> void:
	var frame := Megablock.side_frame(side)
	var batch := MeshBatch.new()
	var wall := MegablockKit.concrete()
	var front := Megablock.SHOP_FRONT
	var h := Megablock.CEILING
	var half := Shop.WIDTH / 2.0
	var a := ALLEY_HALF
	var fz := Shop.FRONT_WALL
	var depth := CORRIDOR_START - front - fz
	# Frontage either side of the opening, and a header over it.
	for span: Vector2 in [Vector2(cx - half, cx - a), Vector2(cx + a, cx + half)]:
		batch.box(wall, Vector3(span.y - span.x, h, fz), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, h / 2.0, front + fz / 2.0)))
	batch.box(wall, Vector3(a * 2.0, h - 3.8, fz), Transform3D(Basis.IDENTITY, Vector3(cx, 3.8 + (h - 3.8) / 2.0, front + fz / 2.0)))
	batch.box(MegablockKit.hazard_stripes(), Vector3(a * 2.0 + 0.3, 0.25, fz + 0.06), Transform3D(Basis.IDENTITY, Vector3(cx, 3.9, front + fz / 2.0)), false)
	# This slot's own left dividing wall (the neighbour's right), the alley's
	# side walls, and back walls closing the dead space either side.
	batch.box(wall, Vector3(Shop.SIDE_WALL, h, depth), Transform3D(Basis.IDENTITY, Vector3(cx - half + Shop.SIDE_WALL / 2.0, h / 2.0, front + fz + depth / 2.0)))
	for x: float in [cx - a - 0.15, cx + a + 0.15]:
		batch.box(wall, Vector3(0.3, h, depth), Transform3D(Basis.IDENTITY, Vector3(x, h / 2.0, front + fz + depth / 2.0)))
	for span: Vector2 in [Vector2(cx - half, cx - a - 0.3), Vector2(cx + a + 0.3, cx + half)]:
		batch.box(wall, Vector3(span.y - span.x, h, Shop.BACK_WALL), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, h / 2.0, CORRIDOR_START - Shop.BACK_WALL / 2.0)))
	# Pipes up the walls and a grate down the middle.
	var pipe := MegablockKit.metal_panel(Color(0.45, 0.43, 0.4))
	batch.rod(pipe, 0.08, Vector3(cx - a + 0.12, 0.0, front + 2.0), Vector3(cx - a + 0.12, h, front + 2.0))
	batch.rod(MegablockKit.rusted_metal(), 0.14, Vector3(cx + a - 0.18, 2.8, front + fz), Vector3(cx + a - 0.18, 2.8, CORRIDOR_START))
	batch.box(MegablockKit.floor_grate(), Vector3(0.6, 0.02, depth - 1.0), Transform3D(Basis.IDENTITY, Vector3(cx, 0.011, front + fz + depth / 2.0)), false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.6, 0.01, depth - 1.0), Transform3D(Basis.IDENTITY, Vector3(cx, 0.004, front + fz + depth / 2.0)), false)
	batch.build(root, "Alley")
	MegablockKit.wall_decal(root, ["graffiti_1", "graffiti_3", "graffiti_2", "leak"][side], Vector3(cx - a + 0.01, 1.4, front + 4.5), Vector2(2.4, 1.2), 90.0)
	MegablockKit.decal(root, "puddle", Vector3(cx, 0.0, front + 5.0), Vector3(1.6, 0.0, 2.4))
	MegablockKit.litter(root, Vector3(cx, 0.0, front + 4.0), 1.4, 25, 900 + side)
	MegablockKit.cable_run(root, Vector3(cx - a, 5.0, front + 1.0), Vector3(cx + a, 4.6, front + 6.0), 0.6, 3)
	level.add_hook("atmo_steam_vent", frame * Vector3(cx + a - 0.18, 2.8, front + 5.5), {"direction": frame.basis * Vector3.LEFT, "strength": 0.4})
	level.add_hook("atmo_drip", frame * Vector3(cx, h - 0.2, front + 3.0))


## Fills the corner room for this side. Equipment stays in the middle block
## (x and z 33..39.5) and along the two walls that aren't corridor openings.
func build_corner_room(root: Node3D, side: int) -> void:
	var frame := Megablock.side_frame(side)
	var kind := ROOM_KINDS[side]
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.42, 0.42, 0.4))
	var dark := MegablockKit.metal_panel(Color(0.22, 0.22, 0.22))
	var hazard := MegablockKit.hazard_stripes()
	var c := Vector3(36.3, 0.0, 36.0)
	match kind:
		"generator":
			batch.box(dark, Vector3(5.0, 2.4, 3.0), Transform3D(Basis.IDENTITY, c + Vector3(0.0, 1.2, 0.0)))
			batch.box(hazard, Vector3(5.1, 0.3, 3.1), Transform3D(Basis.IDENTITY, c + Vector3(0.0, 0.15, 0.0)), false)
			for i in 4:
				batch.cylinder(steel, 0.35, 0.8, Transform3D(Basis(Vector3.BACK, PI / 2.0), c + Vector3(-1.8 + i * 1.2, 2.0, 1.55)), true)
			for x: float in [-1.5, 1.5]:
				batch.rod(MegablockKit.rusted_metal(), 0.3, c + Vector3(x, 2.4, 0.0), c + Vector3(x, Megablock.CEILING, 0.0))
			# Control desk with live readouts.
			batch.box(steel, Vector3(2.4, 1.1, 0.7), Transform3D(Basis.IDENTITY, c + Vector3(0.0, 0.55, -2.4)))
			for i in 6:
				batch.box(MegablockKit.glow([Color(0.3, 1.0, 0.4), Color(1.0, 0.6, 0.1), Color(1.0, 0.15, 0.1)][i % 3], 3.0), Vector3(0.12, 0.08, 0.02), Transform3D(Basis.IDENTITY, c + Vector3(-0.9 + i * 0.36, 0.9, -2.76)), false)
			# Mesh cage round it.
			for z: float in [-1.9, 1.9]:
				batch.quad(MegablockKit.railing_mesh(), Vector2(6.0, 2.6), Transform3D(Basis.IDENTITY, c + Vector3(0.0, 1.3, z)), Color.WHITE, true)
			level.add_hook("atmo_hum", frame * (c + Vector3(0.0, 1.5, 0.0)), {"strength": 1.0})
			level.add_hook("atmo_steam_vent", frame * (c + Vector3(1.5, 6.0, 0.0)), {"direction": Vector3.UP, "strength": 0.6})
		"pumps":
			for i in 2:
				var tank := c + Vector3(-1.4 + i * 2.9, 0.0, 0.0)
				batch.cylinder(MegablockKit.rusted_metal(), 1.2, 3.6, Transform3D(Basis.IDENTITY, tank + Vector3(0.0, 1.8, 0.0)), true, true)
				batch.cylinder(dark, 1.25, 0.15, Transform3D(Basis.IDENTITY, tank + Vector3(0.0, 3.0, 0.0)), true)
				batch.rod(steel, 0.18, tank + Vector3(0.0, 3.6, 0.0), tank + Vector3(0.0, Megablock.CEILING, 0.0))
				# A valve wheel on each.
				batch.cylinder(MegablockKit.flat(Color(0.55, 0.12, 0.1), 0.6, 0.4), 0.3, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), tank + Vector3(0.0, 1.4, -1.3)), true)
			batch.rod(steel, 0.15, c + Vector3(-1.4, 0.8, -1.2), c + Vector3(-1.4, 0.8, -3.8))
			batch.rod(steel, 0.15, c + Vector3(-1.4, 0.8, -3.8), c + Vector3(-4.0, 0.8, -3.8))
			batch.add_solid(Vector3(6.0, 3.6, 2.6), Transform3D(Basis.IDENTITY, c + Vector3(0.05, 1.8, 0.0)))
			MegablockKit.decal(root, "puddle", c + Vector3(0.0, 0.0, -2.0), Vector3(4.0, 0.0, 2.0), 15.0)
			for k in 2:
				level.add_hook("atmo_drip", frame * (c + Vector3(-1.0 + k * 2.4, Megablock.CEILING - 0.2, -1.6)))
			level.add_hook("atmo_hum", frame * (c + Vector3(0.0, 2.0, 0.0)), {"strength": 0.7})
		"squat":
			# Someone lives back here: a mattress, a curtain of tarps, a stove.
			batch.box(MegablockKit.flat(Color(0.35, 0.32, 0.26), 0.95), Vector3(1.0, 0.25, 2.0), Transform3D(Basis(Vector3.UP, 0.1), c + Vector3(-1.5, 0.125, 0.5)))
			batch.box(MegablockKit.flat(Color(0.25, 0.3, 0.38), 0.95), Vector3(0.9, 0.06, 1.2), Transform3D(Basis(Vector3.UP, 0.3), c + Vector3(-1.4, 0.28, 0.8)), false)
			batch.quad(MegablockKit.flat(Color(0.3, 0.33, 0.25), 0.95), Vector2(3.0, 2.2), Transform3D(Basis(Vector3.UP, PI / 2.0), c + Vector3(-3.0, 1.1, 0.5)), Color.WHITE, true)
			batch.rod(steel, 0.02, c + Vector3(-3.0, 2.2, -1.0), c + Vector3(-3.0, 2.2, 2.0))
			# Fuse cabinets along the wall, doors hanging open.
			for i in 4:
				var cab := Vector3(33.0, 0.0, 33.6 + i * 1.6)
				batch.box(steel, Vector3(0.6, 2.0, 1.2), Transform3D(Basis.IDENTITY, cab + Vector3(0.0, 1.0, 0.0)))
				batch.box(MegablockKit.glow(Color(1.0, 0.2, 0.1), 2.0 if i % 2 == 0 else 0.1), Vector3(0.02, 0.05, 0.05), Transform3D(Basis.IDENTITY, cab + Vector3(0.31, 1.8, 0.4)), false)
				if i % 2 == 1:
					batch.box(steel, Vector3(0.04, 1.8, 1.0), Transform3D(Basis(Vector3.UP, 1.1), cab + Vector3(0.6, 1.0, -0.4)), false)
			var stash := Stash.new()
			stash.name = "SquatStash"
			stash.label = "bedroll"
			stash.contents = {"canned_food": 2, "water": 1}
			stash.position = c + Vector3(-1.5, 0.0, -0.8)
			root.add_child(stash)
			level.burn_barrel(root, c + Vector3(0.8, 0.0, 1.0))
		"storage":
			for i in 3:
				_shelf_row(batch, steel, Transform3D(Basis.IDENTITY, c + Vector3(-2.0 + i * 2.2, 0.0, -2.0)))
			MegablockKit.crate(root, c + Vector3(-1.0, 0.0, 1.6), 10.0)
			MegablockKit.crate(root, c + Vector3(0.4, 0.0, 1.9), -8.0)
			MegablockKit.crate(root, c + Vector3(-0.4, 1.0, 1.7), 30.0)
			MegablockKit.barrel(root, c + Vector3(2.4, 0.0, 1.2), 20.0)
			MegablockKit.barrel(root, c + Vector3(2.9, 0.0, 0.5), 75.0)
	batch.build(root, "MaintenanceRoom")
	MegablockKit.litter(root, c, 4.5, 50, 950 + side)
	var light := OmniLight3D.new()
	light.name = "RoomLight"
	light.light_color = Color(0.8, 0.9, 0.75) if kind != "squat" else Color(1.0, 0.7, 0.4)
	light.light_energy = 1.4
	light.omni_range = 12.0
	light.position = c + Vector3(0.0, 4.5, 0.0)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT if kind != "squat" else PracticalLight.Kind.STEADY))
	level.add_hook("atmo_dust", frame * (c + Vector3(1.5, 3.0, 1.5)), {"extents": Vector3(5.5, 3.0, 5.5), "strength": 0.7})


func _shelf_row(batch: MeshBatch, material: Material, xform: Transform3D) -> void:
	for x: float in [-0.9, 0.9]:
		batch.box(material, Vector3(0.06, 2.4, 0.6), xform * Transform3D(Basis.IDENTITY, Vector3(x, 1.2, 0.0)), false)
	for y: float in [0.2, 0.9, 1.6, 2.3]:
		batch.box(material, Vector3(1.9, 0.04, 0.6), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false)
	batch.add_solid(Vector3(1.9, 2.4, 0.6), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0)))


## Splits the corridor's x span (-32..32) around the gaps.
func _runs(gaps: Array[Vector2]) -> Array[Vector2]:
	var runs: Array[Vector2] = []
	var start := -Megablock.SHOP_FRONT
	for gap in gaps:
		runs.append(Vector2(start, gap.x))
		start = gap.y
	runs.append(Vector2(start, Megablock.SHOP_FRONT + 0.3))
	return runs


func _near_any(x: float, xs: Array[float], distance: float) -> bool:
	for other in xs:
		if absf(x - other) < distance:
			return true
	return false


# --- Back rooms and the back lane ------------------------------------------

## Middle of the west or east walk-in room, along X.
static func room_center(east: bool) -> float:
	return (33.15 + ROW_START - 0.3) / 2.0 if east else (-33.0 + 0.15 + CROSS_X[0] - CROSS_HALF - 0.3) / 2.0


## Where the corridor wall has openings: the cross alleys and the doors into
## the walk-in rooms. For the corridor dressing to keep clear of.
static func corridor_doors() -> Array[float]:
	var doors: Array[float] = []
	doors.append_array(CROSS_X)
	doors.append(room_center(false) + ROOM_DOOR_IN)
	doors.append(room_center(true) + ROOM_DOOR_IN)
	return doors


## The corridor's back wall (z 44..44.6), from x -44 to 44.6 (owning the
## corner), with the cross alleys and room doors through it.
func build_corridor_wall(root: Node3D, side: int) -> void:
	var batch := MeshBatch.new()
	var openings: Array[Vector3] = []
	openings.append(Vector3(CROSS_X[0] - CROSS_HALF, CROSS_X[0] + CROSS_HALF, 3.4))
	openings.append(Vector3(room_center(false) + ROOM_DOOR_IN - DOOR_WIDTH / 2.0, room_center(false) + ROOM_DOOR_IN + DOOR_WIDTH / 2.0, DOOR_HEIGHT))
	openings.append(Vector3(CROSS_X[1] - CROSS_HALF, CROSS_X[1] + CROSS_HALF, 3.4))
	openings.append(Vector3(room_center(true) + ROOM_DOOR_IN - DOOR_WIDTH / 2.0, room_center(true) + ROOM_DOOR_IN + DOOR_WIDTH / 2.0, DOOR_HEIGHT))
	openings.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	_wall(batch, -Megablock.OUTER, Megablock.OUTER + 0.6, Megablock.OUTER + 0.3, 0.6, openings)
	batch.build(root, "CorridorWall")


## The row of back rooms: three blocks between the cross alleys, two
## walk-in rooms and the rest sealed, all with their faces on the lane.
func build_back_rooms(root: Node3D, side: int) -> void:
	var frame := Megablock.side_frame(side)
	var batch := MeshBatch.new()
	var face := ROW_END - 0.15
	var inner_end := ROW_END - 0.3
	var blocks: Array[Vector2] = [
		Vector2(-ROW_START, CROSS_X[0] - CROSS_HALF),
		Vector2(CROSS_X[0] + CROSS_HALF, CROSS_X[1] - CROSS_HALF),
		Vector2(CROSS_X[1] + CROSS_HALF, ROW_START),
	]
	var lane_doors: Array[Vector3] = []
	for east: bool in [false, true]:
		var d := room_center(east) + ROOM_DOOR_OUT
		lane_doors.append(Vector3(d - DOOR_WIDTH / 2.0, d + DOOR_WIDTH / 2.0, DOOR_HEIGHT))
	var none: Array[Vector3] = []
	for block in blocks:
		var doors: Array[Vector3] = []
		for d in lane_doors:
			if d.x > block.x and d.y < block.y:
				doors.append(d)
		_wall(batch, block.x, block.y, face, 0.3, doors)
		_wall(batch, ROW_START, inner_end, block.x + 0.15, 0.3, none, true)
		_wall(batch, ROW_START, inner_end, block.y - 0.15, 0.3, none, true)
	for x in DIVIDERS:
		_wall(batch, ROW_START, inner_end, x, 0.3, none, true)
	batch.build(root, "BackRooms")

	# Sealed rooms: just a locked door and some plant on the lane side.
	var bounds: Array[float] = [-ROW_START, DIVIDERS[0], CROSS_X[0] - CROSS_HALF, CROSS_X[0] + CROSS_HALF, DIVIDERS[1], DIVIDERS[2], CROSS_X[1] - CROSS_HALF, CROSS_X[1] + CROSS_HALF, DIVIDERS[3], ROW_START]
	var sealed := MeshBatch.new()
	var index := 0
	for i in bounds.size() - 1:
		var x0 := bounds[i]
		var x1 := bounds[i + 1]
		var mid := (x0 + x1) / 2.0
		if x1 - x0 < 4.0 or absf(mid - room_center(false)) < 1.0 or absf(mid - room_center(true)) < 1.0:
			continue
		_sealed_face(sealed, root, side, mid, index)
		index += 1
	for cx in CROSS_X:
		_cross_alley(sealed, root, side, cx)
	sealed.build(root, "BackRoomFaces")

	for east: bool in [false, true]:
		var kind: String = BACK_ROOMS[side][1 if east else 0]
		_back_room(root, side, kind, Vector3(room_center(east), 0.0, ROW_START + ROOM_HALF_DEPTH), east)
	level.add_hook("atmo_hum", frame * Vector3(0.0, 3.0, ROW_END + 0.5), {"strength": 0.4})


## A wall `thick` deep along X from `from` to `to` at z = `at` (along Z at
## x = `at` if `along_z`), full height, with door openings: each is
## (from, to, height) along the wall, in order.
func _wall(batch: MeshBatch, from: float, to: float, at: float, thick: float, openings: Array[Vector3], along_z := false) -> void:
	var wall := MegablockKit.concrete()
	var h := Megablock.CEILING
	var pieces: Array[Vector4] = []
	var cursor := from
	for o in openings:
		pieces.append(Vector4(cursor, o.x, 0.0, h))
		pieces.append(Vector4(o.x, o.y, o.z, h))
		cursor = o.y
	pieces.append(Vector4(cursor, to, 0.0, h))
	for p in pieces:
		var length := p.y - p.x
		if length < 0.01:
			continue
		var mid := (p.x + p.y) / 2.0
		var height := p.w - p.z
		var size := Vector3(thick, height, length) if along_z else Vector3(length, height, thick)
		var pos := Vector3(at, p.z + height / 2.0, mid) if along_z else Vector3(mid, p.z + height / 2.0, at)
		batch.box(wall, size, Transform3D(Basis.IDENTITY, pos))
	# Steel frames round the doors, both faces.
	var steel := MegablockKit.metal_panel(Color(0.32, 0.32, 0.3))
	for o in openings:
		if o.z > DOOR_HEIGHT + 0.01:
			continue
		for s: float in [-1.0, 1.0]:
			for edge: float in [o.x - 0.06, o.y + 0.06]:
				var post := Vector3(at + s * (thick / 2.0 + 0.02), o.z / 2.0, edge) if along_z else Vector3(edge, o.z / 2.0, at + s * (thick / 2.0 + 0.02))
				batch.box(steel, Vector3(0.05, o.z, 0.12) if along_z else Vector3(0.12, o.z, 0.05), Transform3D(Basis.IDENTITY, post), false)
			var head := Vector3(at + s * (thick / 2.0 + 0.02), o.z + 0.06, (o.x + o.y) / 2.0) if along_z else Vector3((o.x + o.y) / 2.0, o.z + 0.06, at + s * (thick / 2.0 + 0.02))
			batch.box(steel, Vector3(0.05, 0.12, o.y - o.x + 0.24) if along_z else Vector3(o.y - o.x + 0.24, 0.12, 0.05), Transform3D(Basis.IDENTITY, head), false)


## The lane side of a sealed back room: a locked door, a stencil, and plant.
func _sealed_face(batch: MeshBatch, root: Node3D, side: int, mid: float, index: int) -> void:
	var z := ROW_END
	var steel := MegablockKit.metal_panel(Color(0.3, 0.33, 0.32))
	var door_x := mid - 1.5 + _rng.randf_range(-0.8, 0.8)
	batch.box(steel, Vector3(1.3, 2.4, 0.08), Transform3D(Basis.IDENTITY, Vector3(door_x, 1.2, z + 0.04)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(1.5, 0.18, 0.1), Transform3D(Basis.IDENTITY, Vector3(door_x, 2.5, z + 0.05)), false)
	batch.box(MegablockKit.flat(Color(0.12, 0.12, 0.12), 0.5, 0.6), Vector3(0.08, 0.25, 0.06), Transform3D(Basis.IDENTITY, Vector3(door_x + 0.5, 1.1, z + 0.11)), false)
	match (index + side) % 4:
		0:
			# Boarded over as well, for good measure.
			for k in 3:
				batch.box(MegablockKit.flat(Color(0.3, 0.22, 0.14), 0.95), Vector3(1.7, 0.2, 0.05), Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.2, 0.2)), Vector3(door_x, 0.6 + k * 0.7, z + 0.11)), false)
		1:
			GrimeKit.aircon_unit(root, Vector3(mid + 1.6, 2.8, z + 0.35), 0.0)
		2:
			MegablockKit.vent(root, Vector3(mid + 1.8, 3.2, z + 0.02), 0.0, true, 1.0)
		3:
			GrimeKit.junction_box(root, Vector3(mid + 1.2, 1.5, z + 0.1), 0.0, 1 + index % 2)
	MegablockKit.wall_decal(root, ["rust_streak", "leak", "dirt", "graffiti_2"][(index + side) % 4], Vector3(mid + _rng.randf_range(-2.0, 2.0), 2.0, z + 0.01), Vector2(2.2, 2.4), 0.0)


## A cross alley between two blocks: grating, pipes, a dead bulb.
func _cross_alley(batch: MeshBatch, root: Node3D, side: int, cx: float) -> void:
	var length := ROW_END - ROW_START
	var mid_z := ROW_START + length / 2.0
	batch.box(MegablockKit.floor_grate(), Vector3(0.6, 0.02, length), Transform3D(Basis.IDENTITY, Vector3(cx, 0.011, mid_z)), false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.6, 0.01, length), Transform3D(Basis.IDENTITY, Vector3(cx, 0.004, mid_z)), false)
	var pipe := MegablockKit.metal_panel(Color(0.45, 0.43, 0.4))
	batch.rod(MegablockKit.rusted_metal(), 0.15, Vector3(cx - CROSS_HALF + 0.2, 3.2, ROW_START), Vector3(cx - CROSS_HALF + 0.2, 3.2, ROW_END))
	batch.rod(pipe, 0.07, Vector3(cx + CROSS_HALF - 0.12, 0.0, mid_z + 1.5), Vector3(cx + CROSS_HALF - 0.12, Megablock.CEILING, mid_z + 1.5))
	batch.box(MegablockKit.glow(Color(1.0, 0.8, 0.5), 2.0 if side % 2 == 0 else 0.05), Vector3(0.2, 0.2, 0.2), Transform3D(Basis.IDENTITY, Vector3(cx, 3.6, mid_z)), false)
	MegablockKit.decal(root, "puddle", Vector3(cx, 0.0, mid_z + _rng.randf_range(-2.0, 2.0)), Vector3(2.0, 0.0, 3.0), _rng.randf() * 360.0)
	MegablockKit.litter(root, Vector3(cx, 0.0, mid_z), 1.3, 18, 1200 + side * 7 + int(cx))
	MegablockKit.wall_decal(root, ["graffiti_1", "graffiti_3"][(side + int(cx > 0.0)) % 2], Vector3(cx - CROSS_HALF + 0.01, 1.5, mid_z - 1.0), Vector2(2.2, 1.2), 90.0)
	level.add_hook("atmo_drip", Megablock.side_frame(side) * Vector3(cx, Megablock.CEILING - 0.2, mid_z))


## Fits out one of the walk-in back rooms. `c` is its middle on the floor;
## inside it's about ±5.5 along X and ±4 along Z, with the door in at
## (ROOM_DOOR_IN, -4) and the door out at (ROOM_DOOR_OUT, +4). Furniture
## keeps to the west half and the east strip so the way through stays clear.
func _back_room(root: Node3D, side: int, kind: String, c: Vector3, east: bool) -> void:
	var frame := Megablock.side_frame(side)
	var batch := MeshBatch.new()
	var half := Vector2(5.55, ROOM_HALF_DEPTH)
	var steel := MegablockKit.metal_panel(Color(0.42, 0.42, 0.4))
	var dark := MegablockKit.metal_panel(Color(0.22, 0.22, 0.22))
	var rust := MegablockKit.rusted_metal()
	var concrete := MegablockKit.concrete()
	# A lower ceiling, as in the shops (the collapsed room's has come down).
	if kind == "collapsed":
		batch.box(concrete, Vector3(half.x, 0.3, half.y * 2.0), Transform3D(Basis.IDENTITY, c + Vector3(half.x / 2.0, ROOM_CEILING + 0.15, 0.0)), false)
	else:
		batch.box(concrete, Vector3(half.x * 2.0, 0.3, half.y * 2.0), Transform3D(Basis.IDENTITY, c + Vector3(0.0, ROOM_CEILING + 0.15, 0.0)), false)
	var light_color := Color(0.8, 0.9, 0.85)
	var light_kind := PracticalLight.Kind.FLUORESCENT
	var light_energy := 1.2
	var light_x := -1.5
	match kind:
		"den":
			# The Kronos Kings' hangout: mattresses, a sofa, a fire.
			for z: float in [-2.6, 0.0]:
				batch.box(MegablockKit.flat(Color(0.33, 0.3, 0.25), 0.95), Vector3(1.0, 0.25, 2.0), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.15, 0.15)), c + Vector3(-4.7, 0.125, z)))
			var sofa := MegablockKit.flat(Color(0.35, 0.12, 0.1), 0.85)
			batch.box(sofa, Vector3(2.4, 0.45, 0.9), Transform3D(Basis.IDENTITY, c + Vector3(-2.4, 0.225, 3.3)))
			batch.box(sofa, Vector3(2.4, 0.6, 0.25), Transform3D(Basis.IDENTITY, c + Vector3(-2.4, 0.75, 3.7)), false)
			for x: float in [-3.5, -1.3]:
				batch.box(sofa, Vector3(0.25, 0.35, 0.9), Transform3D(Basis.IDENTITY, c + Vector3(x, 0.6, 3.3)), false)
			MegablockKit.crate(root, c + Vector3(-2.5, 0.0, 1.8), 12.0, "plastic")
			level.burn_barrel(root, c + Vector3(-2.2, 0.0, -1.2))
			GrimeKit.model(root, "spray_paint_bottles_02", c + Vector3(-3.6, 0.0, 2.2), 30.0, 1.0, false, "dented")
			GrimeKit.model(root, "old_tyre", c + Vector3(4.9, 0.0, -3.2), 0.0)
			for k in 3:
				GrimeKit.model(root, "can_rusted", c + Vector3(-1.8 + k * 0.4, 0.0, 2.4 + k * 0.2), k * 50.0, 1.0, false)
			MegablockKit.wall_decal(root, "graffiti_1", c + Vector3(2.5, 1.6, -half.y + 0.01), Vector2(2.6, 1.4), 0.0)
			MegablockKit.wall_decal(root, "graffiti_3", c + Vector3(half.x - 0.01, 1.5, 0.0), Vector2(2.4, 1.3), -90.0)
			_stash(root, "gang stash", {"scrap": 2, "medkit": 1, "nail_bat": 1}, c + Vector3(-4.7, 0.0, 2.6))
			light_energy = 0.0
		"workshop":
			batch.box(steel, Vector3(0.9, 0.9, 3.2), Transform3D(Basis.IDENTITY, c + Vector3(-5.0, 0.45, -1.2)))
			batch.box(rust, Vector3(1.0, 0.08, 3.4), Transform3D(Basis.IDENTITY, c + Vector3(-5.0, 0.94, -1.2)), false)
			batch.box(dark, Vector3(0.05, 1.6, 2.6), Transform3D(Basis.IDENTITY, c + Vector3(-half.x + 0.03, 2.1, -1.2)), false)
			for i in 9:
				batch.rod(steel, 0.012, c + Vector3(-half.x + 0.05, 2.5, -2.3 + i * 0.28), c + Vector3(-half.x + 0.22, 2.52, -2.3 + i * 0.28))
			# A stripped engine block on a stand, and its guts on the floor.
			batch.box(dark, Vector3(1.3, 0.9, 0.9), Transform3D(Basis.IDENTITY, c + Vector3(-2.4, 0.85, -2.6)))
			batch.box(steel, Vector3(1.0, 0.4, 0.7), Transform3D(Basis.IDENTITY, c + Vector3(-2.4, 0.2, -2.6)))
			for i in 4:
				batch.cylinder(steel, 0.14, 0.3, Transform3D(Basis.IDENTITY, c + Vector3(-2.85 + i * 0.3, 1.45, -2.6)), true)
			GrimeKit.model(root, "steel_frame_shelves_01", c + Vector3(-3.0, 0.0, 3.6), 180.0)
			GrimeKit.model(root, "old_tyre", c + Vector3(4.9, 0.0, -3.0), 0.0)
			GrimeKit.model(root, "old_tyre", c + Vector3(4.8, 0.0, -1.8), 20.0)
			GrimeKit.model(root, "rusted_wheel_rim_01", c + Vector3(-1.8, 0.0, 0.9), 40.0, 1.0, false)
			MegablockKit.decal(root, "oil", c + Vector3(-2.4, 0.0, -1.6), Vector3(2.4, 0.0, 2.0), 30.0)
		"water":
			light_color = Color(0.7, 0.85, 1.0)
			for z: float in [-2.1, 1.9]:
				var tank := c + Vector3(-3.7, 0.0, z)
				batch.cylinder(rust, 1.3, 4.2, Transform3D(Basis.IDENTITY, tank + Vector3(0.0, 2.1, 0.0)), true, true)
				batch.cylinder(dark, 1.35, 0.15, Transform3D(Basis.IDENTITY, tank + Vector3(0.0, 3.4, 0.0)), true)
				batch.cylinder(dark, 1.35, 0.15, Transform3D(Basis.IDENTITY, tank + Vector3(0.0, 0.8, 0.0)), true)
				batch.rod(steel, 0.12, tank + Vector3(0.9, 3.9, 0.0), tank + Vector3(9.0, 3.9, 0.0))
				batch.cylinder(MegablockKit.flat(Color(0.2, 0.35, 0.6), 0.6, 0.4), 0.28, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), tank + Vector3(1.32, 1.3, 0.0)), true)
			# Filter racks on the east wall, a couple still showing green.
			for i in 3:
				var rack := c + Vector3(5.2, 0.0, -2.8 + i * 1.4)
				batch.box(steel, Vector3(0.5, 1.9, 1.0), Transform3D(Basis.IDENTITY, rack + Vector3(0.0, 0.95, 0.0)))
				batch.box(MegablockKit.glow(Color(0.3, 1.0, 0.4) if i != 1 else Color(1.0, 0.2, 0.1), 3.0), Vector3(0.02, 0.06, 0.12), Transform3D(Basis.IDENTITY, rack + Vector3(-0.26, 1.6, 0.3)), false)
			MegablockKit.decal(root, "puddle", c + Vector3(-1.5, 0.0, -0.2), Vector3(3.6, 0.0, 3.0), 10.0)
			MegablockKit.decal(root, "puddle", c + Vector3(1.5, 0.0, 2.6), Vector3(2.2, 0.0, 1.6), 70.0)
			for z: float in [-1.0, 1.4]:
				level.add_hook("atmo_drip", frame * (c + Vector3(-1.6, ROOM_CEILING - 0.1, z)))
			level.add_hook("atmo_hum", frame * (c + Vector3(-3.7, 1.5, 0.0)), {"strength": 0.8})
		"clinic":
			light_color = Color(0.85, 0.95, 0.9)
			var sheet := MegablockKit.flat(Color(0.62, 0.62, 0.56), 0.95)
			for z: float in [-2.8, -0.2, 2.4]:
				batch.box(steel, Vector3(0.85, 0.08, 1.95), Transform3D(Basis.IDENTITY, c + Vector3(-4.75, 0.5, z)))
				batch.box(sheet, Vector3(0.8, 0.12, 1.85), Transform3D(Basis.IDENTITY, c + Vector3(-4.75, 0.6, z)), false)
				for corner: Vector2 in [Vector2(-0.38, -0.9), Vector2(0.38, -0.9), Vector2(-0.38, 0.9), Vector2(0.38, 0.9)]:
					batch.rod(steel, 0.02, c + Vector3(-4.75 + corner.x, 0.0, z + corner.y), c + Vector3(-4.75 + corner.x, 0.5, z + corner.y))
				# A drip stand beside each.
				batch.rod(steel, 0.015, c + Vector3(-3.95, 0.0, z - 0.7), c + Vector3(-3.95, 1.9, z - 0.7))
				batch.box(MegablockKit.flat(Color(0.7, 0.8, 0.75), 0.3), Vector3(0.12, 0.2, 0.05), Transform3D(Basis.IDENTITY, c + Vector3(-3.95, 1.75, z - 0.7)), false)
			# Curtains between the beds, on a rail.
			var curtain := MegablockKit.flat(Color(0.42, 0.52, 0.45), 0.95)
			for z: float in [-1.5, 1.1]:
				batch.rod(steel, 0.015, c + Vector3(-half.x, 2.3, z), c + Vector3(-3.4, 2.3, z))
				batch.quad(curtain, Vector2(1.9, 1.9), Transform3D(Basis.IDENTITY, c + Vector3(-4.5, 1.3, z)), Color.WHITE, true)
			batch.box(MegablockKit.metal_panel(Color(0.6, 0.62, 0.6)), Vector3(1.4, 1.8, 0.5), Transform3D(Basis.IDENTITY, c + Vector3(-2.0, 0.9, -half.y + 0.25)))
			var cross := MegablockKit.glow(Color(0.3, 1.0, 0.45), 2.5)
			batch.box(cross, Vector3(0.4, 0.12, 0.02), Transform3D(Basis.IDENTITY, c + Vector3(-2.0, 1.4, -half.y + 0.51)), false)
			batch.box(cross, Vector3(0.12, 0.4, 0.02), Transform3D(Basis.IDENTITY, c + Vector3(-2.0, 1.4, -half.y + 0.51)), false)
			MegablockKit.decal(root, "dirt", c + Vector3(-3.0, 0.0, 0.0), Vector3(3.0, 0.0, 5.0))
			_stash(root, "medicae cabinet", {"medkit": 1}, c + Vector3(-2.0, 0.0, -half.y + 0.8))
		"collapsed":
			# The floor above came through: a slab across the west half and
			# rubble under it.
			light_energy = 0.8
			light_x = 2.5
			var slope := atan2(2.6, half.x)
			batch.box(concrete, Vector3(half.x / cos(slope) + 0.4, 0.35, half.y * 2.0 - 0.6), Transform3D(Basis(Vector3.BACK, slope), c + Vector3(-half.x / 2.0, 1.4, 0.0)))
			batch.box(concrete, Vector3(2.0, 0.3, 3.0), Transform3D(Basis(Vector3.BACK, 0.4).rotated(Vector3.UP, 0.3), c + Vector3(1.0, ROOM_CEILING - 0.6, -3.0)), false)
			for i in 7:
				var chunk := c + Vector3(_rng.randf_range(-5.0, -0.8), 0.0, _rng.randf_range(-3.5, 3.5))
				var size := Vector3.ONE * _rng.randf_range(0.3, 0.8)
				batch.box(concrete, size, Transform3D(Basis.from_euler(Vector3(_rng.randf() * 0.6, _rng.randf() * TAU, _rng.randf() * 0.6)), chunk + Vector3(0.0, size.y * 0.35, 0.0)))
			MegablockKit.rubbish_pile(root, c + Vector3(-1.4, 0.0, 3.0), 1.1, 77 + side)
			MegablockKit.rubbish_pile(root, c + Vector3(-4.5, 0.0, -3.0), 1.0, 78 + side)
			batch.rod(rust, 0.12, c + Vector3(-0.4, Megablock.CEILING, -1.0), c + Vector3(-2.2, 1.0, 0.4))
			MegablockKit.cable_run(root, c + Vector3(-1.0, ROOM_CEILING + 0.4, -2.0), c + Vector3(-0.6, 1.8, -1.4), 0.2, 2)
			level.add_hook("atmo_falling_debris", frame * (c + Vector3(-2.0, Megablock.CEILING - 0.5, 0.0)))
			level.add_hook("atmo_dust", frame * (c + Vector3(-2.0, 3.0, 0.0)), {"extents": Vector3(3.0, 3.0, 3.5), "strength": 1.0})
		"dorm":
			light_color = Color(1.0, 0.8, 0.6)
			light_kind = PracticalLight.Kind.STEADY
			var mattress := MegablockKit.flat(Color(0.3, 0.32, 0.36), 0.95)
			for z: float in [-2.9, -0.4, 2.3]:
				var bunk := c + Vector3(-4.85, 0.0, z)
				for corner: Vector2 in [Vector2(-0.45, -0.95), Vector2(0.45, -0.95), Vector2(-0.45, 0.95), Vector2(0.45, 0.95)]:
					batch.box(steel, Vector3(0.05, 1.9, 0.05), Transform3D(Basis.IDENTITY, bunk + Vector3(corner.x, 0.95, corner.y)), false)
				for y: float in [0.4, 1.5]:
					batch.box(steel, Vector3(0.95, 0.06, 1.95), Transform3D(Basis.IDENTITY, bunk + Vector3(0.0, y, 0.0)))
					batch.box(mattress, Vector3(0.85, 0.14, 1.8), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.05, 0.05)), bunk + Vector3(0.0, y + 0.1, 0.0)), false)
			# Lockers along the corridor wall, one jemmied open.
			for i in 4:
				var locker := c + Vector3(-3.4 + i * 0.6, 0.0, -half.y + 0.28)
				batch.box(MegablockKit.metal_panel(Color(0.3, 0.38, 0.45)), Vector3(0.55, 1.9, 0.5), Transform3D(Basis.IDENTITY, locker + Vector3(0.0, 0.95, 0.0)))
				if i == 2:
					batch.box(MegablockKit.metal_panel(Color(0.3, 0.38, 0.45)), Vector3(0.5, 1.8, 0.03), Transform3D(Basis(Vector3.UP, -1.2), locker + Vector3(0.1, 0.95, 0.45)), false)
			# Washing hung out to dry.
			batch.rod(steel, 0.01, c + Vector3(-3.6, 2.2, -2.0), c + Vector3(-3.6, 2.2, 3.4))
			for i in 4:
				var cloth := MegablockKit.flat([Color(0.5, 0.3, 0.25), Color(0.3, 0.35, 0.3), Color(0.55, 0.5, 0.4)][i % 3], 0.95)
				batch.quad(cloth, Vector2(0.7, 0.9), Transform3D(Basis(Vector3.UP, PI / 2.0), c + Vector3(-3.6, 1.75, -1.3 + i * 1.2)), Color.WHITE, true)
			_stash(root, "locker", {"canned_food": 1, "water": 1}, c + Vector3(-2.2, 0.0, -half.y + 0.9))
		"chapel":
			# A shrine to the crystal, with pews made of scrap.
			light_color = Color(0.5, 0.85, 1.0)
			light_kind = PracticalLight.Kind.NEON
			light_energy = 1.0
			batch.box(rust, Vector3(1.2, 1.0, 2.4), Transform3D(Basis.IDENTITY, c + Vector3(-4.8, 0.5, 0.0)))
			batch.box(MegablockKit.glow(Color(0.4, 0.9, 1.0), 3.5), Vector3(0.25, 0.9, 0.25), Transform3D(Basis(Vector3.BACK, 0.25), c + Vector3(-4.8, 1.45, 0.0)), false)
			batch.box(MegablockKit.glow(Color(0.4, 0.9, 1.0), 2.5), Vector3(0.15, 0.5, 0.15), Transform3D(Basis(Vector3.RIGHT, -0.4), c + Vector3(-4.8, 1.2, 0.35)), false)
			for i in 12:
				var spot := c + Vector3(-4.8 + _rng.randf_range(-0.5, 0.5), 1.0, _rng.randf_range(-1.1, 1.1))
				var tall := _rng.randf_range(0.05, 0.22)
				batch.cylinder(MegablockKit.flat(Color(0.8, 0.75, 0.6)), 0.03, tall, Transform3D(Basis.IDENTITY, spot + Vector3(0.0, tall / 2.0, 0.0)), true)
			for x: float in [-3.2, -2.0]:
				batch.box(MegablockKit.flat(Color(0.3, 0.24, 0.18), 0.9), Vector3(0.45, 0.45, 3.4), Transform3D(Basis.IDENTITY, c + Vector3(x, 0.225, 0.0)))
			# Prayer strips pinned up round the walls.
			var paper := MegablockKit.flat(Color(0.75, 0.7, 0.55), 0.95)
			for i in 10:
				var z := -half.y + 0.02 if i % 2 == 0 else half.y - 0.02
				batch.quad(paper, Vector2(0.15, 0.5), Transform3D(Basis(Vector3.UP, 0.0 if i % 2 == 0 else PI), c + Vector3(-5.0 + floorf(i / 2.0) * 0.5, 1.7 + _rng.randf_range(-0.3, 0.3), z)))
		"cold_store":
			light_color = Color(0.7, 0.85, 1.0)
			light_energy = 0.9
			var white := MegablockKit.metal_panel(Color(0.62, 0.64, 0.62))
			for i in 3:
				var unit := c + Vector3(-4.75, 0.0, -2.8 + i * 1.9)
				batch.box(white, Vector3(1.4, 2.3, 1.6), Transform3D(Basis.IDENTITY, unit + Vector3(0.0, 1.15, 0.0)))
				batch.box(MegablockKit.glow(Color(1.0, 0.2, 0.1), 0.1 if i != 0 else 2.5), Vector3(0.02, 0.06, 0.12), Transform3D(Basis.IDENTITY, unit + Vector3(0.71, 2.0, 0.5)), false)
				if i == 1:
					batch.box(white, Vector3(0.06, 2.1, 1.4), Transform3D(Basis(Vector3.UP, 0.9), unit + Vector3(1.2, 1.1, -0.4)), false)
			# An empty hanging rail.
			batch.rod(steel, 0.04, c + Vector3(-2.4, 3.0, -3.5), c + Vector3(-2.4, 3.0, 3.5))
			for i in 8:
				var hook := c + Vector3(-2.4, 3.0, -3.0 + i * 0.85)
				batch.rod(steel, 0.012, hook, hook + Vector3(0.0, -0.35, 0.0))
			GrimeKit.model(root, "plastic_crate_03", c + Vector3(4.9, 0.0, -3.0), 5.0)
			GrimeKit.model(root, "plastic_crate_03", c + Vector3(4.9, 0.0, -2.0), -12.0)
			MegablockKit.decal(root, "puddle", c + Vector3(-3.6, 0.0, 0.0), Vector3(2.0, 0.0, 5.0))
	batch.build(root, "BackRoom_" + kind.to_pascal_case())
	MegablockKit.litter(root, c + Vector3(-1.5, 0.0, 0.0), 3.5, 30, 1300 + side * 3 + int(east))
	MegablockKit.wall_decal(root, "rust_streak", c + Vector3(2.0, 2.4, half.y - 0.01), Vector2(1.6, 2.6), 180.0)
	if light_energy > 0.0:
		var tube_glow := MegablockKit.glow(light_color, 2.5)
		var tube := MeshBatch.new()
		tube.box(tube_glow, Vector3(1.6, 0.06, 0.12), Transform3D(Basis.IDENTITY, c + Vector3(light_x, ROOM_CEILING - 0.05, 0.0)), false)
		tube.box(MegablockKit.flat(Color(0.2, 0.2, 0.2), 0.5, 0.5), Vector3(1.8, 0.06, 0.3), Transform3D(Basis.IDENTITY, c + Vector3(light_x, ROOM_CEILING - 0.01, 0.0)), false)
		var fixture := tube.build(root, "RoomTube", false)
		var light := OmniLight3D.new()
		light.name = "BackRoomLight"
		light.light_color = light_color
		light.light_energy = light_energy
		light.omni_range = 9.5
		light.position = c + Vector3(light_x, ROOM_CEILING - 0.5, 0.0)
		root.add_child(PracticalLight.make(light, light_kind, tube_glow if light_kind != PracticalLight.Kind.STEADY else null))
		light.set_meta("emissive_mesh", light.get_path_to(fixture))
	level.add_hook("atmo_dust", frame * (c + Vector3(0.0, 2.0, 0.0)), {"extents": (frame.basis * Vector3(5.0, 2.0, 3.8)).abs(), "strength": 0.6})


## The lane behind the back rooms, its outer wall, and this side's corner
## yard, where it turns into the next side's lane.
func build_back_lane(root: Node3D, side: int) -> void:
	var frame := Megablock.side_frame(side)
	var h := Megablock.CEILING
	var mid_z := (ROW_END + LANE_END) / 2.0
	# Outer wall, owning the corner, in a few lengths (light limits).
	var from := -LANE_END
	var to := LANE_END + 0.6
	var pieces := 5
	for i in pieces:
		var a := lerpf(from, to, float(i) / pieces)
		var b := lerpf(from, to, float(i + 1) / pieces)
		var wall := MeshBatch.new()
		wall.box(MegablockKit.concrete(), Vector3(b - a, h, 0.6), Transform3D(Basis.IDENTITY, Vector3((a + b) / 2.0, h / 2.0, LANE_END + 0.3)))
		wall.build(root, "OuterWall%d" % i)

	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.45, 0.43, 0.4))
	var rust := MegablockKit.rusted_metal()
	var wall_z := LANE_END - 0.3
	var x0 := -ROW_START
	var x1 := LANE_END - 0.3
	# Pipes along the outer wall, with drops to the floor now and then.
	batch.rod(rust, 0.25, Vector3(x0, 3.6, wall_z), Vector3(x1, 3.6, wall_z))
	batch.rod(steel, 0.12, Vector3(x0, 4.3, wall_z - 0.05), Vector3(x1, 4.3, wall_z - 0.05))
	batch.rod(steel, 0.08, Vector3(x0, 6.5, wall_z - 0.05), Vector3(x1, 6.5, wall_z - 0.05))
	var x := x0 + 6.0
	while x < x1 - 2.0:
		batch.rod(steel, 0.1, Vector3(x, 0.0, wall_z - 0.05), Vector3(x, 3.6, wall_z - 0.05))
		batch.box(steel, Vector3(0.12, 1.2, 0.4), Transform3D(Basis.IDENTITY, Vector3(x + 2.0, 3.9, wall_z - 0.15)), false)
		x += 11.0 + _rng.randf_range(-2.0, 2.0)
	# The cargo door in the middle: big, sealed, striped. (Not on the gate
	# side, where the middle of the lane is the gate's lock housing.)
	if side == GATE_SIDE:
		_gate_bulkheads(batch, root)
	else:
		_cargo_door(batch, steel, frame)
	# Dumpsters against the outer wall, rubbish along the rooms.
	var spots: Array[float] = [-37.0, -9.0, 9.5, 30.0]
	for i in spots.size():
		if (i + side) % 4 == 3 or gate_blocks(side, spots[i], 3.5):
			continue
		_dumpster(batch, root, Vector3(spots[i] + _rng.randf_range(-2.0, 2.0), 0.0, LANE_END - 1.0), _rng.randf_range(-8.0, 8.0))
	var openings: Array[float] = [room_center(false) + ROOM_DOOR_OUT, room_center(true) + ROOM_DOOR_OUT, CROSS_X[0], CROSS_X[1]]
	for i in 5:
		var px := lerpf(-40.0, 40.0, (i + _rng.randf()) / 5.0)
		if _near_any(px, openings, 2.5) or gate_blocks(side, px, 2.5):
			continue
		MegablockKit.rubbish_pile(root, Vector3(px, 0.0, ROW_END + 0.9), _rng.randf_range(0.7, 1.2), 400 + side * 10 + i)
		GrimeKit.model(root, "trashbag", Vector3(px + 1.2, 0.0, ROW_END + 0.6), _rng.randf() * 360.0, 1.0, false)
	for i in 4:
		var cx := lerpf(-36.0, 36.0, i / 3.0) + _rng.randf_range(-3.0, 3.0)
		if gate_blocks(side, cx, 3.5):
			continue
		MegablockKit.cable_run(root, Vector3(cx, 7.5, ROW_END), Vector3(cx + _rng.randf_range(-3.0, 3.0), 7.0, LANE_END), 0.8, 2)
	for i in 6:
		var cx := lerpf(-40.0, 40.0, i / 5.0)
		if gate_blocks(side, cx, 0.0):
			continue
		MegablockKit.litter(root, Vector3(cx, 0.0, mid_z), 3.0, 30, 1500 + side * 11 + i)
	for i in 4:
		var dx := _rng.randf_range(-40.0, 40.0)
		if gate_blocks(side, dx, 2.0):
			dx = -dx * 2.0 if absf(dx) < 20.0 else -dx
		MegablockKit.decal(root, ["puddle", "oil", "dirt", "puddle"][i], Vector3(dx, 0.0, mid_z + _rng.randf_range(-1.0, 1.0)), Vector3(_rng.randf_range(2.0, 4.0), 0.0, 2.5), _rng.randf() * 360.0)
	MegablockKit.wall_decal(root, "stencil_sector", Vector3(-30.0, 2.2, LANE_END - 0.01), Vector2(1.6, 1.6), 180.0)
	MegablockKit.wall_decal(root, "graffiti_2", Vector3(18.0, 1.6, LANE_END - 0.01), Vector2(3.0, 1.6), 180.0)
	_corner_yard(batch, root, side)
	batch.build(root, "BackLane")

	# Two caged lamps on brackets down the lane.
	for lx: float in [-24.0, 16.0]:
		_lane_lamp(root, Vector3(lx, 4.8, LANE_END - 0.9), Color(1.0, 0.72, 0.4), PracticalLight.Kind.FLUORESCENT if lx < 0.0 else PracticalLight.Kind.STEADY)
	level.add_hook("atmo_dust", frame * Vector3(0.0, 3.0, mid_z), {"extents": (frame.basis * Vector3(44.0, 3.0, 2.5)).abs(), "strength": 0.5})
	level.add_hook("atmo_steam_vent", frame * Vector3(-14.0, 3.6, wall_z - 0.3), {"direction": frame.basis * Vector3.FORWARD, "strength": 0.5})
	level.add_hook("atmo_drip", frame * Vector3(-6.0 if side != GATE_SIDE else -12.0, h - 0.2, mid_z))
	level.add_hook("atmo_drip", frame * Vector3(26.0, h - 0.2, mid_z + 1.0))


## Whether `x` (give or take `margin`) on this side's back lane is inside the
## transit gate's lock housing, out of reach.
static func gate_blocks(side: int, x: float, margin: float) -> bool:
	return side == GATE_SIDE and absf(x) < GATE_HALF + margin


## The big sealed cargo door in the middle of a side's outer wall.
func _cargo_door(batch: MeshBatch, steel: Material, frame: Transform3D) -> void:
	batch.box(MegablockKit.metal_panel(Color(0.3, 0.3, 0.3)), Vector3(7.0, 5.6, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.8, LANE_END - 0.1)), false)
	batch.box(MegablockKit.metal_panel(Color(0.38, 0.35, 0.3)), Vector3(6.0, 5.0, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.5, LANE_END - 0.3)))
	for k in 5:
		batch.box(steel, Vector3(5.8, 0.1, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.8 + k * 0.9, LANE_END - 0.42)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(6.0, 0.5, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, LANE_END - 0.44)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(7.0, 0.4, 0.34), Transform3D(Basis.IDENTITY, Vector3(0.0, 5.6, LANE_END - 0.27)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.25, 0.1), 2.5), Vector3(0.3, 0.3, 0.1), Transform3D(Basis.IDENTITY, Vector3(4.0, 5.0, LANE_END - 0.35)), false)
	level.add_hook("atmo_beacon", frame * Vector3(4.0, 5.0, LANE_END - 0.5), {"color": Color(1.0, 0.25, 0.1)})


## The two bulkheads across the gate side's lane, either side of the transit
## gate's lock housing: full-height walls faced with blast plate, a welded
## hatch, a stencil and a red beacon, so the lane reads as a dead end rather
## than a way round behind the blast doors. (The gate side's frame is the
## world's, so positions here are world positions too.)
func _gate_bulkheads(batch: MeshBatch, root: Node3D) -> void:
	var h := Megablock.CEILING
	var z0 := ROW_END - 0.3
	var length := LANE_END - z0
	var zc := (z0 + LANE_END) / 2.0
	var steel := MegablockKit.metal_panel(Color(0.36, 0.36, 0.34))
	var plate := MegablockKit.metal_panel(Color(0.26, 0.27, 0.27))
	var hazard := MegablockKit.hazard_stripes()
	var rust := MegablockKit.rusted_metal()
	for s: float in [-1.0, 1.0]:
		var face := s * (GATE_HALF + BULKHEAD / 2.0)
		var rot := deg_to_rad(s * 90.0)
		# The wall itself, solid, then the plate on its lane face.
		batch.box(MegablockKit.concrete(), Vector3(BULKHEAD, h, length), Transform3D(Basis.IDENTITY, Vector3(s * GATE_HALF, h / 2.0, zc)))
		for z: float in [z0 + 0.25, LANE_END - 0.25]:
			batch.box(steel, Vector3(0.35, h, 0.45), Transform3D(Basis.IDENTITY, Vector3(face + s * 0.17, h / 2.0, z)))
		batch.box(plate, Vector3(0.14, 7.2, length - 0.9), Transform3D(Basis.IDENTITY, Vector3(face + s * 0.07, 3.6, zc)), false)
		for k in 6:
			batch.box(steel, Vector3(0.1, 0.14, length - 1.0), Transform3D(Basis.IDENTITY, Vector3(face + s * 0.18, 0.9 + k * 1.15, zc)), false)
		batch.box(hazard, Vector3(0.06, 0.7, length - 0.9), Transform3D(Basis.IDENTITY, Vector3(face + s * 0.24, 0.35, zc)), false)
		batch.box(hazard, Vector3(0.4, 0.45, length), Transform3D(Basis.IDENTITY, Vector3(face + s * 0.2, 7.45, zc)), false)
		# A maintenance hatch, welded shut and chained for good measure.
		var hatch_z := zc - s * 1.1
		batch.box(MegablockKit.metal_panel(Color(0.33, 0.3, 0.26)), Vector3(0.1, 2.2, 1.2), Transform3D(Basis.IDENTITY, Vector3(face + s * 0.28, 1.1, hatch_z)), false)
		batch.cylinder(MegablockKit.flat(Color(0.55, 0.12, 0.1), 0.6, 0.4), 0.28, 0.06, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(face + s * 0.36, 1.2, hatch_z)), true)
		for dz: float in [-0.62, 0.62]:
			batch.box(rust, Vector3(0.04, 2.2, 0.06), Transform3D(Basis.IDENTITY, Vector3(face + s * 0.34, 1.1, hatch_z + dz)), false)
		var chain := MegablockKit.flat(Color(0.3, 0.28, 0.25), 0.5, 0.8)
		batch.rod(chain, 0.03, Vector3(face + s * 0.38, 1.7, hatch_z - 0.7), Vector3(face + s * 0.38, 0.7, hatch_z + 0.7))
		batch.rod(chain, 0.03, Vector3(face + s * 0.38, 0.7, hatch_z - 0.7), Vector3(face + s * 0.38, 1.7, hatch_z + 0.7))
		# A fat conduit running into the housing up high.
		batch.rod(rust, 0.3, Vector3(face + s * 3.0, 8.4, zc + 0.6), Vector3(face, 8.4, zc + 0.6))
		batch.cylinder(steel, 0.42, 0.12, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(face + s * 0.1, 8.4, zc + 0.6)), true)
		# Red beacon over it all.
		var beacon := Vector3(face + s * 0.3, 8.0, zc - 1.4)
		batch.box(MegablockKit.glow(Color(1.0, 0.15, 0.05), 3.0), Vector3(0.2, 0.3, 0.3), Transform3D(Basis.IDENTITY, beacon), false)
		level.add_hook("atmo_beacon", beacon, {"color": Color(1.0, 0.15, 0.05)})
		var light := OmniLight3D.new()
		light.name = "BulkheadLight"
		light.light_color = Color(1.0, 0.2, 0.1)
		light.light_energy = 1.0
		light.omni_range = 7.0
		light.position = beacon + Vector3(s * 1.0, -1.0, 0.0)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
		var stencil := Label3D.new()
		stencil.name = "BulkheadStencil"
		stencil.text = "TRANSIT GATE 14-S\nOUTER LOCK HOUSING\n- NO ACCESS -"
		stencil.font_size = 56
		stencil.pixel_size = 0.006
		stencil.modulate = Color(0.9, 0.85, 0.7)
		stencil.outline_size = 0
		stencil.position = Vector3(face + s * 0.2, 4.6, zc)
		stencil.rotation.y = rot
		root.add_child(stencil)
		MegablockKit.wall_decal(root, "rust_streak", Vector3(face + s * 0.26, 5.0, zc + 1.2), Vector2(1.4, 3.0), s * 90.0)
		MegablockKit.rubbish_pile(root, Vector3(face + s * 1.2, 0.0, LANE_END - 1.0), 0.9, 640 + int(s))
		level.add_hook("atmo_hum", Vector3(face + s * 0.3, 2.5, zc), {"strength": 0.8})


## The yard where this side's lane turns the corner (x and z 44.6..58).
func _corner_yard(batch: MeshBatch, root: Node3D, side: int) -> void:
	var frame := Megablock.side_frame(side)
	var c := Vector3(51.3, 0.0, 51.3)
	_dumpster(batch, root, Vector3(55.8, 0.0, 47.5), 90.0)
	_dumpster(batch, root, Vector3(47.5, 0.0, 47.0), 0.0)
	MegablockKit.crate(root, Vector3(56.6, 0.0, 56.4), 15.0)
	MegablockKit.crate(root, Vector3(55.2, 0.0, 56.8), -20.0)
	MegablockKit.crate(root, Vector3(56.2, 1.0, 56.5), 40.0)
	GrimeKit.aircon_unit(root, Vector3(53.5, 3.2, LANE_END - 0.4), 180.0)
	MegablockKit.vent(root, Vector3(LANE_END - 0.02, 5.0, 50.0), -90.0, true, 1.4)
	MegablockKit.rubbish_pile(root, Vector3(45.8, 0.0, 51.0), 1.3, 600 + side)
	MegablockKit.litter(root, c, 5.0, 40, 1700 + side)
	MegablockKit.decal(root, "oil", c + Vector3(-1.0, 0.0, 0.5), Vector3(3.0, 0.0, 3.0), 45.0)
	if side % 2 == 0:
		level.burn_barrel(root, c + Vector3(0.5, 0.0, -0.5))
	_lane_lamp(root, c + Vector3(0.0, 5.2, 0.0), Color(1.0, 0.6, 0.3), PracticalLight.Kind.STEADY)
	level.add_hook("atmo_dust", frame * (c + Vector3(0.0, 3.0, 0.0)), {"extents": Vector3(6.0, 3.0, 6.0), "strength": 0.6})


## A wheelie dumpster, lid half open. Solid.
func _dumpster(batch: MeshBatch, root: Node3D, pos: Vector3, rot_y_deg: float) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	var body := MegablockKit.metal_panel([Color(0.2, 0.32, 0.22), Color(0.35, 0.3, 0.15), Color(0.22, 0.25, 0.32)][_rng.randi() % 3])
	batch.box(body, Vector3(1.9, 1.15, 1.1), Transform3D(basis, pos + basis * Vector3(0.0, 0.72, 0.0)))
	batch.box(MegablockKit.metal_panel(Color(0.15, 0.15, 0.15)), Vector3(1.95, 0.06, 1.15), Transform3D(basis, pos + basis * Vector3(0.0, 1.3, 0.0)), false)
	batch.box(MegablockKit.flat(Color(0.12, 0.12, 0.12), 0.8), Vector3(1.9, 0.05, 1.1), Transform3D(basis * Basis(Vector3.RIGHT, -0.5), pos + basis * Vector3(0.0, 1.45, 0.6)), false)
	for wx: float in [-0.75, 0.75]:
		for wz: float in [-0.4, 0.4]:
			batch.cylinder(MegablockKit.flat(Color(0.08, 0.08, 0.08), 0.8), 0.07, 0.08, Transform3D(basis * Basis(Vector3.BACK, PI / 2.0), pos + basis * Vector3(wx, 0.07, wz)), true)
	GrimeKit.model(root, "trashbag", pos + basis * Vector3(1.4, 0.0, 0.2), _rng.randf() * 360.0, 1.0, false)


## A caged work lamp on a bracket, with its light.
func _lane_lamp(root: Node3D, pos: Vector3, color: Color, kind: PracticalLight.Kind) -> void:
	var bulb := MegablockKit.glow(color, 3.0)
	var fixture := MeshBatch.new()
	fixture.box(bulb, Vector3(0.25, 0.25, 0.25), Transform3D(Basis.IDENTITY, pos), false)
	fixture.box(MegablockKit.flat(Color(0.15, 0.15, 0.15), 0.5, 0.6), Vector3(0.5, 0.08, 0.5), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.2, 0.0)), false)
	fixture.rod(MegablockKit.metal_panel(Color(0.3, 0.3, 0.3)), 0.03, pos + Vector3(0.0, 0.2, 0.0), pos + Vector3(0.0, Megablock.CEILING - pos.y, 0.0))
	var mesh := fixture.build(root, "LaneLamp", false)
	var light := OmniLight3D.new()
	light.name = "LaneLight"
	light.light_color = color
	light.light_energy = 1.5
	light.omni_range = 14.0
	light.position = pos + Vector3(0.0, -0.3, 0.0)
	root.add_child(PracticalLight.make(light, kind, bulb if kind != PracticalLight.Kind.STEADY else null))
	light.set_meta("emissive_mesh", light.get_path_to(mesh))


## The Kronos Kings' mark on their alley: a red lamp in the mouth and their
## name sprayed up the walls, so the alley (and whoever's in it) stands out
## from the concourse.
func mark_turf(root: Node3D, side: int, cx: float) -> void:
	var front := Megablock.SHOP_FRONT
	var lamp_glow := MegablockKit.glow(Color(1.0, 0.12, 0.08), 4.0)
	var fixture := MeshBatch.new()
	fixture.box(lamp_glow, Vector3(0.9, 0.08, 0.1), Transform3D(Basis.IDENTITY, Vector3(cx, 3.6, front + 0.5)), false)
	var mesh := fixture.build(root, "TurfLamp", false)
	var light := OmniLight3D.new()
	light.name = "TurfLight"
	light.light_color = Color(1.0, 0.18, 0.12)
	light.light_energy = 2.0
	light.omni_range = 8.0
	light.position = Vector3(cx, 3.3, front + 1.2)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.NEON, lamp_glow))
	light.set_meta("emissive_mesh", light.get_path_to(mesh))
	MegablockKit.wall_decal(root, "graffiti_3", Vector3(cx - Shop.WIDTH / 2.0 + 2.0, 1.4, front - 0.01), Vector2(2.4, 1.3), 180.0)
	level.add_hook("atmo_crowd", Megablock.side_frame(side) * Vector3(cx, 1.6, front + 1.0), {"strength": 0.3})


func _stash(root: Node3D, label_text: String, contents: Dictionary, pos: Vector3) -> void:
	var stash := Stash.new()
	stash.name = label_text.to_pascal_case() + "Stash"
	stash.label = label_text
	stash.contents = contents
	stash.position = pos
	root.add_child(stash)


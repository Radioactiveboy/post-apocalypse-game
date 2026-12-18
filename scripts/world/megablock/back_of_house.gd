class_name BackOfHouse
extends RefCounted
## The service side of the megablock's ground floor: a corridor running
## behind each row of shops, narrow alleys turning off the concourse into
## it, and a maintenance room in each corner where two corridors meet.
## Everything is built in a side's frame (see Megablock), and kept cheap:
## batched meshes, one light per corridor stretch and per room, no shadows.
##
## Corridor: from the shops' back walls (z = 40.8) to the outer wall (44).
## Corner room: x 32..44, z 32..44 of the side's frame, open to this side's
## corridor along z > 40.8 and to the next side's corridor along x > 40.8.

const CORRIDOR_START := Megablock.SHOP_FRONT + Shop.DEPTH + Shop.BACK_WALL
const ALLEY_HALF := 1.6
const ROOM_KINDS: Array[String] = ["generator", "pumps", "squat", "storage"]

var level: Megablock
var _rng := RandomNumberGenerator.new()


func _init(owner_level: Megablock) -> void:
	level = owner_level
	_rng.seed = 5150


## Pipes, conduit, cables and grime along one side's corridor. `gaps` are
## [from, to] x ranges the corridor doesn't run through (the halls).
func build_corridor(root: Node3D, side: int, gaps: Array[Vector2]) -> void:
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
			# Brackets, and conduit boxes with a dim indicator now and then.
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
	MegablockKit.wall_decal(root, "stencil_warning", Vector3(runs[0].x + 6.0, 1.6, Megablock.OUTER - 0.01), Vector2(1.4, 1.0), 180.0)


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
	var label := Label3D.new()
	label.text = "SERVICE ACCESS"
	label.font_size = 64
	label.pixel_size = 0.006
	label.outline_size = 0
	label.modulate = Color(0.8, 0.75, 0.6)
	label.position = Vector3(cx, 4.4, front - 0.02)
	label.rotation_degrees.y = 180.0
	root.add_child(label)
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
			_burn_barrel_light(root, c + Vector3(0.8, 0.0, 1.0))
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
	var sign_text := {"generator": "GENERATOR 2 - AUTHORISED ONLY", "pumps": "PUMP ROOM", "squat": "FUSE ROOM", "storage": "STORES"}
	var label := Label3D.new()
	label.text = sign_text[kind]
	label.font_size = 64
	label.pixel_size = 0.007
	label.outline_size = 0
	label.modulate = Color(0.85, 0.75, 0.3)
	label.position = Vector3(Megablock.SHOP_FRONT + 0.32, 4.0, 37.0)
	label.rotation_degrees.y = 90.0
	root.add_child(label)
	var light := OmniLight3D.new()
	light.name = "RoomLight"
	light.light_color = Color(0.8, 0.9, 0.75) if kind != "squat" else Color(1.0, 0.7, 0.4)
	light.light_energy = 1.4
	light.omni_range = 12.0
	light.position = c + Vector3(0.0, 4.5, 0.0)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT if kind != "squat" else PracticalLight.Kind.STEADY))
	level.add_hook("atmo_dust", frame * (c + Vector3(1.5, 3.0, 1.5)), {"extents": Vector3(5.5, 3.0, 5.5), "strength": 0.7})
	# Something worth finding in every room.
	var loot := ["scrap", "medkit", "water", "canned_food"]
	var pickup := Pickup.new()
	pickup.item_id = loot[side]
	pickup.position = c + Vector3(3.0, 0.0, -3.0)
	root.add_child(pickup)


func _shelf_row(batch: MeshBatch, material: Material, xform: Transform3D) -> void:
	for x: float in [-0.9, 0.9]:
		batch.box(material, Vector3(0.06, 2.4, 0.6), xform * Transform3D(Basis.IDENTITY, Vector3(x, 1.2, 0.0)), false)
	for y: float in [0.2, 0.9, 1.6, 2.3]:
		batch.box(material, Vector3(1.9, 0.04, 0.6), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false)
	batch.add_solid(Vector3(1.9, 2.4, 0.6), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, 0.0)))


func _burn_barrel_light(root: Node3D, pos: Vector3) -> void:
	GrimeKit.burn_barrel(root, pos)


## Splits the corridor's x span (-32..32) around the gaps.
func _runs(gaps: Array[Vector2]) -> Array[Vector2]:
	var runs: Array[Vector2] = []
	var start := -Megablock.SHOP_FRONT
	for gap in gaps:
		runs.append(Vector2(start, gap.x))
		start = gap.y
	runs.append(Vector2(start, Megablock.SHOP_FRONT + 0.3))
	return runs

class_name FirstFloorBackways
extends Node3D
## The service ways behind Floor 1's flats: a small town of its own, built by
## whoever needed it. Two ways in from the gallery: one through the east
## fronts where flat 1-07 would be, one through the north fronts near the
## corner (FirstFloor cuts both openings), and lift 1 at the far end.
##
## Each stretch has a look of its own (TunnelLooks), so you can tell where you
## are with your eyes half shut:
##
##   Tile Street    the old service concourse, glazed and nearly clean, with
##                  the backs of the east flats' kitchens down one side
##   the Drip       a light well twenty-odd metres deep with windows all the way
##                  up it (DripWell). The night market's at the bottom
##   the Flues      the spine: pipes, ducts and heat, up to the boiler
##   the Lines      a lane nobody's taken their washing in from
##   the Shelves    people asleep in the walls
##   the Bilge      flooded, and planked over, out to the Sump
##
## and rooms off them: the wash house, the shrine, Boiler 1-NE, the Kings' den
## with its sweat room, and the reclaim still. Who lives there is TunnelLife's.
##
## Built in the east side's frame (Megablock.side_frame(1)), on top of the
## concourse ceiling at FirstFloor.FLOOR_Y. The plan is laid out on a 1 m
## grid whose lines fall on x and z = n + 0.4, so the east fronts' back face
## (z 21.4) and the north fronts' back face (x 21.4 here) are grid lines.
## Each area in AREAS fills whole cells; walls are made wherever an area
## meets solid ground or a different area, except through the doors in
## _doors(). Corridors are one region, so where they meet they just open
## into each other.

const SIDE := 1
const Y := FirstFloor.FLOOR_Y
## Clear height inside, and the roof slab over it.
const HEIGHT := 3.2
const ROOF := 0.3
const WALL := 0.3
const DOOR_HEIGHT := 2.4
const GRID_OFFSET := 0.4
## The ways in, as x ranges of the fronts in their own side's frame (side
## 2's local x is minus this frame's z: z 10.4 .. 13.4 here).
const EAST_DOOR := FirstFloor.SERVICE_EAST
const NORTH_DOOR := FirstFloor.SERVICE_NORTH
## Where a panel in the shrine's wall comes off (TunnelPanel).
const BEHIND_PANEL := Rect2(26.4, 25.0, 1.0, 0.8)

## [name, region, rect (x, z, width along x, depth along z)].
const AREAS: Array = [
	["EastWayIn", "corridor", Rect2(6.4, 21.4, 3.0, 6.0)],
	["TileStreet", "corridor", Rect2(1.4, 27.4, 20.0, 5.0)],
	["Drip", "corridor", Rect2(21.4, 27.4, 12.0, 12.0)],
	["Flues", "corridor", Rect2(29.4, 4.4, 4.0, 23.0)],
	["NorthWayIn", "corridor", Rect2(21.4, 10.4, 8.0, 3.0)],
	["Lines", "corridor", Rect2(6.4, 32.4, 3.0, 11.0)],
	["Shelves", "corridor", Rect2(6.4, 43.4, 21.0, 4.0)],
	["Alley", "corridor", Rect2(23.4, 39.4, 3.0, 4.0)],
	["Bilge", "corridor", Rect2(33.4, 31.4, 12.0, 4.0)],
	["BilgeNorth", "corridor", Rect2(41.4, 7.4, 4.0, 24.0)],
	["Sump", "corridor", Rect2(45.4, 28.4, 12.0, 12.0)],
	["Laundry", "laundry", Rect2(10.4, 32.4, 9.0, 7.0)],
	["Shrine", "shrine", Rect2(21.4, 15.4, 8.0, 10.0)],
	["Behind", "behind", Rect2(21.4, 25.4, 7.0, 2.0)],
	["BoilerRoom", "boiler", Rect2(33.4, 0.4, 8.0, 10.0)],
	["Den", "den", Rect2(27.4, 41.4, 12.0, 8.0)],
	["SweatRoom", "sweat", Rect2(39.4, 43.4, 6.0, 6.0)],
	["Still", "still", Rect2(45.4, 18.4, 8.0, 7.0)],
	["LiftWay", "corridor", Rect2(30.4, -5.6, 3.0, 10.0)],
	["LiftTurn", "corridor", Rect2(33.4, -5.6, 8.0, 3.0)],
	["LiftLobby", "lobby", Rect2(41.4, -6.6, 3.0, 13.0)],
]
## Pieces cut back into the walls off an area: [area, rect].
const ALCOVES: Array = [
	["Shelves", Rect2(7.4, 47.4, 2.0, 1.0)], ["Shelves", Rect2(10.4, 47.4, 2.0, 1.0)], ["Shelves", Rect2(13.4, 47.4, 2.0, 1.0)],
	["Shelves", Rect2(16.4, 47.4, 2.0, 1.0)], ["Shelves", Rect2(19.4, 47.4, 2.0, 1.0)], ["Shelves", Rect2(22.4, 47.4, 2.0, 1.0)],
	["TileStreet", Rect2(11.4, 25.4, 2.0, 2.0)], ["TileStreet", Rect2(14.4, 25.4, 2.0, 2.0)], ["TileStreet", Rect2(17.4, 25.4, 2.0, 2.0)],
	["Shelves", Rect2(10.4, 42.4, 2.0, 1.0)], ["Shelves", Rect2(13.4, 42.4, 2.0, 1.0)], ["Shelves", Rect2(16.4, 42.4, 2.0, 1.0)], ["Shelves", Rect2(19.4, 42.4, 2.0, 1.0)],
]
## Lamps along the corridors: [area, x, z, colour, kind].
const CORRIDOR_LAMPS: Array = [
	["EastWayIn", 7.9, 24.0, Color(0.85, 0.95, 0.85), PracticalLight.Kind.FLUORESCENT],
	["TileStreet", 4.0, 31.2, Color(0.8, 1.0, 0.92), PracticalLight.Kind.FLUORESCENT],
	["TileStreet", 11.2, 31.2, Color(0.8, 1.0, 0.92), PracticalLight.Kind.STEADY],
	["TileStreet", 18.4, 31.2, Color(0.8, 1.0, 0.92), PracticalLight.Kind.FLUORESCENT],
	["Flues", 31.4, 24.0, Color(1.0, 0.5, 0.24), PracticalLight.Kind.STEADY],
	["Flues", 31.4, 18.5, Color(1.0, 0.58, 0.3), PracticalLight.Kind.STEADY],
	["Flues", 31.4, 13.0, Color(1.0, 0.5, 0.24), PracticalLight.Kind.STEADY],
	["Flues", 31.4, 7.0, Color(1.0, 0.58, 0.3), PracticalLight.Kind.STEADY],
	["NorthWayIn", 25.0, 11.9, Color(0.85, 0.95, 0.85), PracticalLight.Kind.FLUORESCENT],
	["Lines", 7.9, 34.4, Color(1.0, 0.74, 0.44), PracticalLight.Kind.STEADY],
	["Lines", 7.9, 40.6, Color(1.0, 0.74, 0.44), PracticalLight.Kind.FLUORESCENT],
	["Shelves", 12.9, 45.4, Color(1.0, 0.46, 0.2), PracticalLight.Kind.STEADY],
	["Shelves", 21.6, 45.4, Color(1.0, 0.46, 0.2), PracticalLight.Kind.STEADY],
	["Alley", 24.9, 41.2, Color(1.0, 0.24, 0.16), PracticalLight.Kind.FLUORESCENT],
	["Bilge", 38.0, 33.4, Color(0.4, 1.0, 0.62), PracticalLight.Kind.FLUORESCENT],
	["BilgeNorth", 43.4, 26.0, Color(0.4, 1.0, 0.62), PracticalLight.Kind.STEADY],
	["BilgeNorth", 43.4, 13.5, Color(0.4, 1.0, 0.62), PracticalLight.Kind.FLUORESCENT],
	["Sump", 47.6, 33.4, Color(0.34, 0.9, 0.72), PracticalLight.Kind.FLUORESCENT],
	["Sump", 53.6, 36.2, Color(0.34, 0.9, 0.72), PracticalLight.Kind.STEADY],
	["Sump", 53.0, 30.0, Color(0.34, 0.9, 0.72), PracticalLight.Kind.STEADY],
	["LiftWay", 31.9, -1.0, Color(1.0, 0.72, 0.42), PracticalLight.Kind.STEADY],
	["LiftTurn", 37.9, -4.1, Color(0.85, 0.95, 0.85), PracticalLight.Kind.FLUORESCENT],
]

## Which stretches share their lamps (_keep_light_in()). Those that share a row
## but not a wall never see each other.
const LIT_TOGETHER: Array = [
	["TileStreet", "EastWayIn", "Sump"], ["Drip"], ["Flues"], ["Bilge", "BilgeNorth"],
	["Lines", "Shelves", "Alley", "NorthWayIn", "LiftWay", "LiftTurn", "LiftLobby"],
	["Laundry", "Shrine", "Behind", "BoilerRoom", "Den", "SweatRoom", "Still"],
]
const ROOMS := 5
## The first of six (ResidentsHall has the one below).
const LIGHT_LAYER := 1 << 14
const ROUND_CORNER := 3.0

var level: Megablock
var _rng := RandomNumberGenerator.new()
## Cell -> area index.
var _cells: Dictionary[Vector2i, int] = {}
## Area index -> its batch.
var _batches: Array[MeshBatch] = []
var _roots: Array[Node3D] = []
## Area index -> its lamps, in order along it.
var _lamps: Dictionary[int, Array] = {}
var life: TunnelLife
var _steel: Material
var _dark: Material
var _rust: Material


## The doors between areas and out to the gallery: [rect round the edges
## it opens, framed]. Unframed ones are the ways in, framed by FirstFloor.
static func _doors() -> Array:
	return [
		[_door_across_z(EAST_DOOR.x, EAST_DOOR.y, 21.4), false],
		[_door_across_x(21.4, -NORTH_DOOR.y, -NORTH_DOOR.x), false],
		[_door_across_z(12.4, 14.4, 32.4), true],  # Tile Street -> wash house
		[_door_across_x(29.4, 19.4, 21.4), true],  # the Flues -> shrine
		[_door_across_x(33.4, 6.4, 8.4), true],  # the Flues -> boiler room
		[_door_across_x(41.4, 7.4, 9.4), true],  # boiler room -> the Bilge
		[_door_across_x(27.4, 44.4, 46.4), true],  # the Shelves -> den
		[_door_across_x(39.4, 45.4, 47.4), true],  # den -> sweat room
		[_door_across_x(45.4, 20.4, 22.4), true],  # the Bilge -> still
		[BEHIND_PANEL, true, true],  # the shrine -> what's behind it, once the panel's off
		[_door_across_x(41.4, -5.6, -2.6), true],  # LiftTurn -> the lift lobby
		[_door_across_x(LiftCore.FRONT_Z, -6.6, -2.6), false],  # Lift 1 (LiftLanding walls it)
	]


## A door in a wall along X at `z`, from `x0` to `x1`.
static func _door_across_z(x0: float, x1: float, z: float) -> Rect2:
	return Rect2(x0, z - 0.4, x1 - x0, 0.8)


## A door in a wall along Z at `x`, from `z0` to `z1`.
static func _door_across_x(x: float, z0: float, z1: float) -> Rect2:
	return Rect2(x - 0.4, z0, 0.8, z1 - z0)


func _ready() -> void:
	transform = Megablock.side_frame(SIDE)
	level = get_parent().get_parent() as Megablock
	_rng.seed = 1107
	_steel = MegablockKit.metal_panel(Color(0.42, 0.4, 0.37))
	_dark = MegablockKit.metal_panel(Color(0.22, 0.21, 0.2))
	_rust = MegablockKit.rusted_metal()
	for i in AREAS.size():
		var area: Array = AREAS[i]
		var root := Node3D.new()
		root.name = area[0]
		add_child(root)
		_roots.append(root)
		_batches.append(MeshBatch.new())
		var rect: Rect2 = area[2]
		for cell in _cells_of(rect):
			_cells[cell] = i
		_shell(i, rect)
	for cut: Array in ALCOVES:
		var i := _index_of(cut[0])
		for cell in _cells_of(cut[1]):
			_cells[cell] = i
		_shell(i, cut[1])
	_build_walls()
	for i in AREAS.size():
		var area: Array = AREAS[i]
		match area[1] as String:
			"corridor":
				_corridor(i)
			"laundry":
				_laundry(i)
			"shrine":
				_shrine(i)
			"boiler":
				_boiler_room(i)
			"den":
				_den(i)
			"still":
				_still(i)
			"sweat":
				TunnelLooks.sweat_room(self, i)
			"behind":
				TunnelLooks.behind_the_shrine(self, i)
			"lobby":
				FirstFloorLifts.dress(self, i)
		TunnelRooms.dress(self, i, area[1])
	_dead_end(_index_of("TileStreet"))
	for lamp: Array in CORRIDOR_LAMPS:
		_lamp(_index_of(lamp[0]), Vector3(lamp[1], Y + HEIGHT - 0.1, lamp[2]), lamp[3], 2.3, 8.0, lamp[4])
	for i in AREAS.size():
		# Whoever keeps the shrine sweeps it.
		if AREAS[i][1] != "shrine":
			var swept := _rect(i).grow(-0.35)
			var wet := AREAS[i][0] as String in ["Bilge", "BilgeNorth", "Sump"]
			if not wet:
				FloorGrime.strew_under(_roots[i], swept, int(swept.get_area() * (0.25 if AREAS[i][0] == "TileStreet" else 0.6)), 3180 + i, Y, 14.0)
		_batches[i].build(_roots[i], "Shell", false)
	life = TunnelLife.new()
	life.name = "TunnelLife"
	life.ways = self
	add_child(life)
	_keep_light_in.call_deferred()


## The web lights each mesh with eight lamps at most, walls or no walls, and the
## ones it drops leave a place dark at night. So each stretch is on a render
## layer of its own, and only its own lamps, and those just round an open corner,
## light it.
func _keep_light_in() -> void:
	var all := 0
	for names: Array in LIT_TOGETHER:
		all |= LIGHT_LAYER << LIT_TOGETHER.find(names)
	for light: Node in level.find_children("*", "Light3D", true, false):
		if not light is DirectionalLight3D and not is_ancestor_of(light):
			(light as Light3D).light_cull_mask &= ~all
	for light: Node in find_children("*", "Light3D", true, false):
		_lamp_reach(light as Light3D, all)
	for root in _roots:
		lit_from_here(root)
	lit_from_here(life.props)
	lit_from_here(life.market)


## Puts everything under `root` on its stretch's layer (again, if it's moved).
func lit_from_here(root: Node3D) -> void:
	var inverse := global_transform.affine_inverse()
	var all := 0
	for k in LIT_TOGETHER.size():
		all |= LIGHT_LAYER << k
	for node: Node in [root] + root.find_children("*", "VisualInstance3D", true, false):
		if node is Light3D:
			_lamp_reach(node as Light3D, all)
		elif node is GeometryInstance3D:
			var part := node as GeometryInstance3D
			var k := _lit_with(inverse * (part.global_transform * part.get_aabb().get_center()))
			if k >= 0:
				part.layers = LIGHT_LAYER << k


func _lamp_reach(light: Light3D, all: int) -> void:
	var at := global_transform.affine_inverse() * light.global_position
	var home := _lit_with(at)
	if home < 0:
		return
	var mask := LIGHT_LAYER << home
	if home != ROOMS:
		for i in AREAS.size():
			var k := _lit_group(AREAS[i][0])
			if k != ROOMS and k >= 0 and Vector2(at.x, at.z).distance_to(Vector2(at.x, at.z).clamp(_rect(i).position, _rect(i).end)) < ROUND_CORNER:
				mask |= LIGHT_LAYER << k
	light.light_cull_mask = light.light_cull_mask & ~all | mask


## Which of LIT_TOGETHER a point (in here) is lit with: the nearest, as walls
## have things on both sides of them.
func _lit_with(at: Vector3) -> int:
	var spot := Vector2(at.x, at.z)
	var best := -1
	var nearest := 2.5
	for i in AREAS.size():
		var away := spot.distance_to(spot.clamp(_rect(i).position, _rect(i).end))
		if away < nearest:
			nearest = away
			best = _lit_group(AREAS[i][0])
	return best


static func _lit_group(area_name: String) -> int:
	for k in LIT_TOGETHER.size():
		if area_name in LIT_TOGETHER[k]:
			return k
	return -1


## The lamps down one of the corridors, in order.
func lamps_of(area_name: String) -> Array[Light3D]:
	var found: Array[Light3D] = []
	found.assign(_lamps.get(_index_of(area_name), []))
	return found


func _index_of(area_name: String) -> int:
	for i in AREAS.size():
		if AREAS[i][0] == area_name:
			return i
	return -1


func _rect(i: int) -> Rect2:
	return AREAS[i][2]


func _cells_of(rect: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var x0 := roundi(rect.position.x - GRID_OFFSET)
	var z0 := roundi(rect.position.y - GRID_OFFSET)
	for x in roundi(rect.size.x):
		for z in roundi(rect.size.y):
			cells.append(Vector2i(x0 + x, z0 + z))
	return cells


## A level-space position for an atmosphere hook from a local one.
func _hook(group: String, local: Vector3, metas := {}) -> void:
	level.add_hook(group, Megablock.side_frame(SIDE) * local, metas)


# --- Shell --------------------------------------------------------------------

## The floor finish and the roof over an area.
func _shell(i: int, rect: Rect2) -> void:
	var batch := _batches[i]
	var center := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var floor_material: Material = MegablockKit.old_gallery()
	match AREAS[i][1] as String:
		"laundry":
			floor_material = BoozerKit.tiles(Color(0.2, 0.25, 0.26), 0.2)
		"still":
			floor_material = TunnelLooks.finish_of("Still")
		"boiler":
			floor_material = TunnelLooks.grating()
		_:
			floor_material = TunnelLooks.floor_of(AREAS[i][0])
	batch.box(floor_material, Vector3(rect.size.x, 0.02, rect.size.y), Transform3D(Basis.IDENTITY, center + Vector3(0.0, Y + 0.012, 0.0)), false)
	if AREAS[i][1] == "boiler":
		# The void under the grating.
		batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(rect.size.x, 0.01, rect.size.y), Transform3D(Basis.IDENTITY, center + Vector3(0.0, Y + 0.005, 0.0)), false)
	# Something to stand on that's its own: TunnelLife's people are given a map
	# made from what's in here, and nothing under it.
	batch.add_solid(Vector3(rect.size.x, 0.4, rect.size.y), Transform3D(Basis.IDENTITY, center + Vector3(0.0, Y - 0.2, 0.0)))
	if AREAS[i][0] != "Drip":
		batch.box(_finish(i), Vector3(rect.size.x, ROOF, rect.size.y), Transform3D(Basis.IDENTITY, center + Vector3(0.0, Y + HEIGHT + ROOF / 2.0, 0.0)))


## What an area's walls and roof are made of.
func _finish(i: int) -> Material:
	return TunnelLooks.finish_of(AREAS[i][0])


## Walls round every area. Each edge between a cell and a cell of another
## area (or no area) is a wall, a lintel over a door, or nothing for the ways
## in; edges are merged into straight runs, and square posts stand at the
## run ends that no other wall passes through, so corners close cleanly.
func _build_walls() -> void:
	var doors := _doors()
	# [vertical?, line, kind, area] -> cells along the line.
	var edges: Dictionary = {}
	var steps: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for cell: Vector2i in _cells:
		var here: int = _cells[cell]
		for step in steps:
			var there: int = _cells.get(cell + step, -1)
			if there == here or (there != -1 and _region(there) == _region(here)):
				continue
			if there != -1 and there < here:
				continue  # The other side builds it.
			var vertical := step.x != 0
			var line := cell.x + maxi(step.x, 0) if vertical else cell.y + maxi(step.y, 0)
			var along := cell.y if vertical else cell.x
			var mid := Vector2(line + GRID_OFFSET, along + 0.5 + GRID_OFFSET) if vertical else Vector2(along + 0.5 + GRID_OFFSET, line + GRID_OFFSET)
			var kind := "wall"
			for door: Array in doors:
				if (door[0] as Rect2).has_point(mid):
					kind = "bare" if door.size() > 2 else "lintel" if door[1] else "open"
			if kind == "open":
				continue
			var key := [vertical, line, kind, here]
			if not edges.has(key):
				edges[key] = [] as Array[int]
			(edges[key] as Array[int]).append(along)
	# Merge into runs: [vertical, line, kind, area, first, last].
	var runs: Array = []
	for key: Array in edges:
		var cells: Array[int] = edges[key]
		cells.sort()
		var first := cells[0]
		for k in range(1, cells.size() + 1):
			if k == cells.size() or cells[k] != cells[k - 1] + 1:
				runs.append([key[0], key[1], key[2], key[3], first, cells[k - 1]])
				if k < cells.size():
					first = cells[k]
	# Grid points that a full wall runs straight through.
	var through: Dictionary[Vector2i, bool] = {}
	for run: Array in runs:
		if run[2] != "wall":
			continue
		for a in range(run[4] + 1, run[5] + 1):
			through[_point(run, a)] = true
	var posts: Dictionary[Vector2i, int] = {}
	for run: Array in runs:
		for a: int in [run[4], run[5] + 1]:
			var point := _point(run, a)
			if not through.has(point):
				posts[point] = run[3]
		_wall_run(run)
	for point: Vector2i in posts:
		var pos := Vector3(point.x + GRID_OFFSET, Y + (HEIGHT + ROOF) / 2.0, point.y + GRID_OFFSET)
		_batches[posts[point]].box(_finish(posts[point]), Vector3(WALL, HEIGHT + ROOF, WALL), Transform3D(Basis.IDENTITY, pos))


func _region(i: int) -> String:
	return AREAS[i][1]


## The grid point `a` cells along a run's line.
func _point(run: Array, a: int) -> Vector2i:
	return Vector2i(run[1], a) if run[0] else Vector2i(a, run[1])


func _wall_run(run: Array) -> void:
	var vertical: bool = run[0]
	var line: float = run[1] + GRID_OFFSET
	var from: float = run[4] + GRID_OFFSET + WALL / 2.0
	var to: float = run[5] + 1 + GRID_OFFSET - WALL / 2.0
	var length := to - from
	var mid := (from + to) / 2.0
	var batch := _batches[run[3]]
	var bottom := Y if run[2] == "wall" else Y + DOOR_HEIGHT
	var top := Y + HEIGHT + ROOF
	var size := Vector3(WALL, top - bottom, length) if vertical else Vector3(length, top - bottom, WALL)
	var pos := Vector3(line, (bottom + top) / 2.0, mid) if vertical else Vector3(mid, (bottom + top) / 2.0, line)
	batch.box(_finish(run[3]), size, Transform3D(Basis.IDENTITY, pos))
	if run[2] == "wall":
		# A dirty skirting band along the foot of the wall, both faces.
		for s: float in [-1.0, 1.0]:
			var off := Vector3(s * (WALL / 2.0 + 0.01), 0.0, 0.0) if vertical else Vector3(0.0, 0.0, s * (WALL / 2.0 + 0.01))
			var band := Vector3(0.02, 0.5, length) if vertical else Vector3(length, 0.5, 0.02)
			batch.box(MegablockKit.metal_panel(Color(0.28, 0.27, 0.25)), band, Transform3D(Basis.IDENTITY, Vector3(pos.x, Y + 0.25, pos.z) + off), false)
		return
	if run[2] == "bare":
		return
	# A steel frame round the door, both faces, and a hazard strip on the head.
	for s: float in [-1.0, 1.0]:
		var off := Vector3(s * (WALL / 2.0 + 0.02), 0.0, 0.0) if vertical else Vector3(0.0, 0.0, s * (WALL / 2.0 + 0.02))
		for edge: float in [from + 0.04, to - 0.04]:
			var jamb := Vector3(line, Y + DOOR_HEIGHT / 2.0, edge) if vertical else Vector3(edge, Y + DOOR_HEIGHT / 2.0, line)
			batch.box(_dark, Vector3(0.05, DOOR_HEIGHT, 0.12) if vertical else Vector3(0.12, DOOR_HEIGHT, 0.05), Transform3D(Basis.IDENTITY, jamb + off), false)
		var head := Vector3(line, Y + DOOR_HEIGHT + 0.08, mid) if vertical else Vector3(mid, Y + DOOR_HEIGHT + 0.08, line)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.05, 0.16, length) if vertical else Vector3(length, 0.16, 0.05), Transform3D(Basis.IDENTITY, head + off), false)


# --- Corridors ---------------------------------------------------------------

## Pipes along the corridor's longer walls, a cable tray, grime and litter.
func _corridor(i: int) -> void:
	TunnelLooks.dress(self, i)
	if not TunnelLooks.is_plain(AREAS[i][0]):
		return
	var rect := _rect(i)
	var batch := _batches[i]
	var root := _roots[i]
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	# The pipe bundle hugs the -Z wall (or the +X wall), a metre short of
	# each end so it doesn't run through the walls of the corridors it meets.
	var a: Vector3
	var b: Vector3
	if along_x:
		a = Vector3(rect.position.x + 0.6, 0.0, rect.position.y + 0.32)
		b = Vector3(rect.end.x - 0.6, 0.0, rect.position.y + 0.32)
	else:
		a = Vector3(rect.end.x - 0.32, 0.0, rect.position.y + 0.6)
		b = Vector3(rect.end.x - 0.32, 0.0, rect.end.y - 0.6)
	batch.rod(_rust, 0.11, a + Vector3.UP * (Y + 2.75), b + Vector3.UP * (Y + 2.75))
	batch.rod(_steel, 0.06, a + Vector3.UP * (Y + 2.45), b + Vector3.UP * (Y + 2.45))
	var step := (b - a).normalized()
	var d := 1.0
	while d < length - 1.4:
		var p := a + step * d
		batch.box(_steel, Vector3(0.3, 0.6, 0.3) if along_x else Vector3(0.3, 0.6, 0.3), Transform3D(Basis.IDENTITY, p + Vector3.UP * (Y + 2.6)), false)
		# A junction box with a dim indicator now and then.
		var wall_cell := Vector2i(floori(p.x - GRID_OFFSET), floori(p.z - GRID_OFFSET))
		if _rng.randf() < 0.3 and _has_wall(wall_cell, Vector2i(0, -1) if along_x else Vector2i(1, 0)):
			var inward := Vector3(0.0, 0.0, 0.1) if along_x else Vector3(-0.1, 0.0, 0.0)
			batch.box(MegablockKit.metal_panel(Color(0.36, 0.38, 0.36)), Vector3(0.5, 0.7, 0.2) if along_x else Vector3(0.2, 0.7, 0.5), Transform3D(Basis.IDENTITY, p + inward + Vector3.UP * (Y + 1.3)), false)
			batch.box(MegablockKit.glow(Color(1.0, 0.2, 0.1) if _rng.randf() < 0.5 else Color(0.3, 1.0, 0.4), 3.0), Vector3(0.05, 0.05, 0.05), Transform3D(Basis.IDENTITY, p + inward * 2.1 + Vector3.UP * (Y + 1.55)), false)
		d += 3.5
	# A gutter grate down the middle of the floor.
	var center := Vector3(rect.get_center().x, Y, rect.get_center().y)
	var gutter := Vector3(length - 1.0, 0.02, 0.5) if along_x else Vector3(0.5, 0.02, length - 1.0)
	batch.box(TunnelLooks.grating(), gutter, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.034, 0.0)), false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), gutter + Vector3(0.0, -0.01, 0.0), Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.026, 0.0)), false)
	MegablockKit.litter(root, center, minf(length / 2.0, 4.0), int(length * 2.0), 1300 + i)
	MegablockKit.decal(root, ["puddle", "dirt", "oil"][i % 3], center + Vector3(_rng.randf_range(-1.0, 1.0), 0.03, 0.0), Vector3(1.8, 0.0, 1.4), _rng.randf() * 360.0)
	_hook("atmo_drip", center + Vector3(0.4, HEIGHT - 0.2, 0.3))
	_hook("atmo_dust", center + Vector3.UP * 1.6, {"extents": (Megablock.side_frame(SIDE).basis * Vector3(rect.size.x / 2.0, 1.5, rect.size.y / 2.0)).abs(), "strength": 0.5})
	# Graffiti or a stencil on the bare wall opposite the pipes, where
	# there's a solid stretch of it.
	var kinds: Array[String] = ["graffiti_1", "leak", "graffiti_3", "rust_streak", "stencil_sector", "graffiti_2"]
	var spot := _solid_stretch(rect, Vector2i(0, 1) if along_x else Vector2i(-1, 0))
	if spot != Vector3.INF:
		MegablockKit.wall_decal(root, kinds[i % kinds.size()], spot + Vector3.UP * (Y + 1.4), Vector2(2.0, 1.2), 180.0 if along_x else 90.0)


## Two metres of wall along the `outward` side of `rect` with no opening,
## nearest its middle, as the point on the wall's inner face (y = 0); INF
## if there's none.
func _solid_stretch(rect: Rect2, outward: Vector2i) -> Vector3:
	var along_x := outward.y != 0
	var count := roundi(rect.size.x if along_x else rect.size.y)
	var best := Vector3.INF
	var best_distance := INF
	for k in range(1, count - 2):
		var ok := true
		for j in 2:
			var a := k + j
			var cell: Vector2i
			if along_x:
				cell = Vector2i(roundi(rect.position.x - GRID_OFFSET) + a, roundi((rect.end.y if outward.y > 0 else rect.position.y) - GRID_OFFSET) - (1 if outward.y > 0 else 0))
			else:
				cell = Vector2i(roundi((rect.end.x if outward.x > 0 else rect.position.x) - GRID_OFFSET) - (1 if outward.x > 0 else 0), roundi(rect.position.y - GRID_OFFSET) + a)
			ok = ok and _has_wall(cell, outward)
		if not ok:
			continue
		var distance := absf(k + 1.0 - count / 2.0)
		if distance < best_distance:
			best_distance = distance
			var inset := WALL / 2.0 + 0.01
			if along_x:
				best = Vector3(rect.position.x + k + 1.0, 0.0, rect.end.y - inset if outward.y > 0 else rect.position.y + inset)
			else:
				best = Vector3(rect.end.x - inset if outward.x > 0 else rect.position.x + inset, 0.0, rect.position.y + k + 1.0)
	return best


## The bare walls round an area, longest stretches first: [middle of the
## stretch on the wall's face (y 0), its length, how far to turn something
## that faces +Z to face into the area (degrees)]. Alcoves don't count.
func faces(i: int) -> Array:
	var rect := _rect(i)
	var found: Array = []
	var x0 := roundi(rect.position.x - GRID_OFFSET)
	var z0 := roundi(rect.position.y - GRID_OFFSET)
	var wide := roundi(rect.size.x)
	var deep := roundi(rect.size.y)
	for side: Array in [[Vector2i(0, -1), 0.0], [Vector2i(0, 1), 180.0], [Vector2i(-1, 0), 90.0], [Vector2i(1, 0), -90.0]]:
		var out: Vector2i = side[0]
		var along_x := out.y != 0
		var start := -1
		var count := wide if along_x else deep
		for k in count + 1:
			var solid := false
			if k < count:
				solid = _has_wall(Vector2i(x0 + k, z0 + (deep - 1 if out.y > 0 else 0)) if along_x else Vector2i(x0 + (wide - 1 if out.x > 0 else 0), z0 + k), out)
			if solid and start == -1:
				start = k
			elif not solid and start != -1:
				var mid := (start + k) / 2.0
				var face := WALL / 2.0
				var at := Vector3(rect.position.x + mid, 0.0, rect.end.y - face if out.y > 0 else rect.position.y + face) if along_x \
					else Vector3(rect.end.x - face if out.x > 0 else rect.position.x + face, 0.0, rect.position.y + mid)
				found.append([at, float(k - start), side[1]])
				start = -1
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return found


## True if there's a full wall on the `step` side of `cell`.
func _has_wall(cell: Vector2i, step: Vector2i) -> bool:
	if not _cells.has(cell):
		return false
	var there: int = _cells.get(cell + step, -1)
	if there == -1:
		return true
	if _region(there) == _region(_cells[cell]):
		return false
	var line := cell.x + maxi(step.x, 0) if step.x != 0 else cell.y + maxi(step.y, 0)
	var mid := Vector2(line + GRID_OFFSET, cell.y + 0.5 + GRID_OFFSET) if step.x != 0 else Vector2(cell.x + 0.5 + GRID_OFFSET, line + GRID_OFFSET)
	for door: Array in _doors():
		if (door[0] as Rect2).has_point(mid):
			return false
	return true


## The west end of the run: a refuse chute hatch, and what didn't fit.
func _dead_end(i: int) -> void:
	var rect := _rect(i)
	var batch := _batches[i]
	var x := rect.position.x + WALL / 2.0 + 0.02
	var z := rect.get_center().y
	batch.box(_dark, Vector3(0.1, 1.2, 1.4), Transform3D(Basis.IDENTITY, Vector3(x + 0.05, Y + 1.3, z)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(0.05, 0.12, 1.4), Transform3D(Basis.IDENTITY, Vector3(x + 0.12, Y + 1.95, z)), false)
	var label := _plate("REFUSE CHUTE 1-E\nDO NOT FEED BODIES", Vector3(x + 0.03, Y + 2.44, z), 90.0)
	label.modulate = Color(0.9, 0.75, 0.5)
	MegablockKit.rubbish_pile(_roots[i], Vector3(x + 1.0, Y, z + 1.6), 0.8, 77)


## A lamp under the roof, with the practical-light flicker.
func _lamp(i: int, pos: Vector3, color: Color, energy: float, light_range: float, kind: PracticalLight.Kind) -> void:
	var batch := _batches[i]
	# Each its own, so that it goes dark when its light does.
	var bulb := MegablockKit.glow(color, 2.5).duplicate() as StandardMaterial3D
	batch.box(_dark, Vector3(0.9, 0.08, 0.25), Transform3D(Basis.IDENTITY, pos + Vector3.UP * 0.02), false)
	batch.box(bulb, Vector3(0.8, 0.05, 0.12), Transform3D(Basis.IDENTITY, pos - Vector3.UP * 0.04), false)
	var light := OmniLight3D.new()
	light.name = "Lamp"
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.position = pos - Vector3.UP * 0.3
	_roots[i].add_child(PracticalLight.make(light, kind, bulb))
	if not _lamps.has(i):
		_lamps[i] = []
	_lamps[i].append(light)


## A label on a wall; `rot_y_deg` turns it from facing +Z.
func _plate(text: String, pos: Vector3, rot_y_deg: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 28
	label.pixel_size = 0.004
	label.outline_size = 0
	label.modulate = Color(0.85, 0.8, 0.65)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)
	return label


func _stash(i: int, label_text: String, description: String, contents: Dictionary, pos: Vector3, locked := false) -> void:
	var stash := Stash.new()
	stash.name = label_text.to_pascal_case() + "Stash"
	stash.label = label_text
	stash.description = description
	stash.contents = contents
	stash.locked = locked
	stash.position = pos
	_roots[i].add_child(stash)


# --- Rooms -------------------------------------------------------------------

## A wash house: copper tubs along the back wall, a mangle and a folding
## table, a concrete bench, shelves of soap and tins, washing strung
## overhead, and the floor always wet. Door in on the -Z side, x 12.4..14.4.
func _laundry(i: int) -> void:
	var r := _rect(i)
	var batch := _batches[i]
	var root := _roots[i]
	var back := r.end.y - 0.9
	var copper := MegablockKit.metal_panel(Color(0.55, 0.36, 0.22))
	for k in 3:
		var x := r.position.x + 1.7 + k * 2.6
		batch.cylinder(copper, 0.7, 1.0, Transform3D(Basis.IDENTITY, Vector3(x, Y + 0.5, back)), true, true)
		batch.cylinder(FurnitureKit.black_iron(), 0.74, 0.08, Transform3D(Basis.IDENTITY, Vector3(x, Y + 0.96, back)), true)
		batch.cylinder(MegablockKit.flat(Color(0.15, 0.2, 0.22), 0.2, 0.3), 0.62, 0.02, Transform3D(Basis.IDENTITY, Vector3(x, Y + 0.92, back)), true)
		for h: float in [0.15, 0.6]:
			batch.cylinder(FurnitureKit.black_iron(), 0.72, 0.05, Transform3D(Basis.IDENTITY, Vector3(x, Y + h, back)), false)
		# A tap over each, and a pipe down from the roof to it.
		batch.rod(FurnitureKit.bright_metal(), 0.04, Vector3(x, Y + 1.5, back + 0.55), Vector3(x, Y + 1.5, back + 0.1))
		batch.rod(FurnitureKit.bright_metal(), 0.04, Vector3(x, Y + 1.5, back + 0.55), Vector3(x, Y + HEIGHT, back + 0.55))
		_hook("atmo_steam_vent", Vector3(x, Y + 1.0, back), {"direction": Vector3.UP, "strength": 0.25})
	# The mangle: a frame, two rollers and a crank wheel.
	var m := Vector3(r.end.x - 0.8, Y, r.position.y + 3.4)
	batch.box(FurnitureKit.gunmetal(), Vector3(0.9, 1.0, 0.7), Transform3D(Basis.IDENTITY, m + Vector3(0.0, 0.5, 0.0)))
	for h: float in [1.15, 1.35]:
		batch.cylinder(MegablockKit.flat(Color(0.75, 0.72, 0.62), 0.6), 0.1, 0.8, Transform3D(Basis(Vector3.BACK, PI / 2.0), m + Vector3(0.0, h, 0.0)), true)
	batch.cylinder(_rust, 0.35, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), m + Vector3(0.5, 1.25, 0.0)), true)
	# A folding table for the dry washing, and a stool by the tubs.
	FurnitureKit.steel_table(root, Vector3(r.end.x - 1.1, Y, r.position.y + 1.4), 0.0, Vector2(1.4, 0.75))
	for k in 3:
		batch.box(FurnitureKit.cloth([Color(0.7, 0.68, 0.6), Color(0.3, 0.34, 0.42), Color(0.5, 0.2, 0.16)][k]), Vector3(0.5, 0.06, 0.4), Transform3D(Basis(Vector3.UP, k * 0.3), Vector3(r.end.x - 1.5 + k * 0.4, Y + 0.84 + k * 0.03, r.position.y + 1.4)), false)
	GrimeKit.model(root, "metal_stool_01", Vector3(r.position.x + 2.7, Y, back - 1.1), 25.0)
	# A concrete bench along the west wall, a basket and a jerrycan on it.
	var bench := Vector3(r.position.x + 0.65, Y, r.get_center().y - 0.6)
	FurnitureKit.bench(root, bench, 90.0, 2.4)
	batch.cylinder(MegablockKit.flat(Color(0.5, 0.4, 0.25), 0.95), 0.26, 0.32, Transform3D(Basis.IDENTITY, bench + Vector3(0.0, 0.62, 0.6)), true)
	GrimeKit.model(root, "plastic_jerrycan", bench + Vector3(0.0, 0.46, -0.7), 80.0, 1.0, false)
	_stash(i, "laundry basket", "A wicker basket of other people's washing, still damp. Someone's tucked a few things under it.", {"water": 1, "imperial_kin": 6}, bench + Vector3(0.0, 0.45, 0.6))
	FurnitureKit.wall_shelf(root, Vector3(r.position.x + WALL / 2.0, Y + 1.7, r.end.y - 2.2), 90.0, 1.4, true, 21)
	# Washing lines across the room, on hooks in the walls, high enough to
	# walk under.
	for k in 3:
		var z := r.position.y + 1.5 + k * 1.5
		var hook_y := Y + HEIGHT - 0.25
		for x: float in [r.position.x + WALL / 2.0, r.end.x - WALL / 2.0]:
			batch.box(FurnitureKit.black_iron(), Vector3(0.12, 0.04, 0.04), Transform3D(Basis.IDENTITY, Vector3(x, hook_y, z)), false)
		WashingLine.hang(batch, Vector3(r.position.x + 0.25, hook_y, z), Vector3(r.end.x - 0.25, hook_y, z), _rng, 0.07, 0.7)
	MegablockKit.wall_decal(root, "leak", Vector3(r.get_center().x + 1.0, Y + 2.0, r.end.y - WALL / 2.0 - 0.01), Vector2(2.4, 2.0), 180.0)
	for k in 2:
		_hook("atmo_drip", Vector3(r.position.x + 2.0 + k * 3.5, Y + HEIGHT - 0.2, back - 1.0))
	FurnitureKit.wall_screen(root, Vector3(r.position.x + 5.6, Y + 1.8, r.position.y + WALL / 2.0), 0.0, Vector2(1.1, 0.6), Color(0.4, 0.85, 1.0), "WASH HOUSE 1\nONE TUB PER HAB\nNO DYES", 0.0018)
	FurnitureKit.ceiling_fan(root, Vector3(r.get_center().x + 1.2, Y + HEIGHT, r.get_center().y + 0.4), 0.3)
	FurnitureKit.pendant_lamp(root, Vector3(r.get_center().x - 1.2, Y + HEIGHT, r.get_center().y), 0.1, Color(0.95, 0.85, 0.65), 3.4, 9.0)


## A back-room shrine: an altar against the west wall under a red lamp,
## candles, banners, concrete pews either side of a carpeted aisle, ribbed
## walls and prayer slips stuck everywhere. Door in on the +X side, z
## 19.4..21.4.
func _shrine(i: int) -> void:
	var r := _rect(i)
	var batch := _batches[i]
	var root := _roots[i]
	var altar := Vector3(r.position.x + 0.8, Y, r.get_center().y)
	var red := Color(0.42, 0.07, 0.06)
	var gold := Color(0.85, 0.65, 0.2)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(0.9, 1.0, 2.4), Transform3D(Basis.IDENTITY, altar + Vector3(0.0, 0.5, 0.0)), 0.06)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(1.1, 0.12, 2.6), Transform3D(Basis.IDENTITY, altar + Vector3(0.0, 1.04, 0.0)), 0.04)
	batch.box(FurnitureKit.cloth(red), Vector3(0.02, 0.8, 1.0), Transform3D(Basis.IDENTITY, altar + Vector3(0.56, 0.62, 0.0)), false)
	batch.box(FurnitureKit.cloth(gold), Vector3(0.025, 0.06, 1.0), Transform3D(Basis.IDENTITY, altar + Vector3(0.565, 0.98, 0.0)), false)
	# A shard of black glass on a stand, the thing they pray to.
	batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.05), 0.1, 0.4), Vector3(0.12, 0.9, 0.35), Transform3D(Basis(Vector3.BACK, 0.12), altar + Vector3(-0.1, 1.55, 0.0)), false)
	batch.box(MegablockKit.glow(Color(0.5, 0.9, 1.0), 1.2), Vector3(0.02, 0.6, 0.04), Transform3D(Basis(Vector3.BACK, 0.12), altar + Vector3(-0.03, 1.55, 0.0)), false)
	# Candles along the altar, and a crowd of them on the floor in front.
	for k in 11:
		var spot := altar + Vector3(_rng.randf_range(-0.3, 0.35), 1.1, _rng.randf_range(-1.1, 1.1)) if k < 6 else altar + Vector3(_rng.randf_range(0.8, 1.3), 0.0, _rng.randf_range(-1.0, 1.0))
		var h := _rng.randf_range(0.08, 0.25)
		batch.cylinder(MegablockKit.flat(Color(0.85, 0.8, 0.65), 0.7), 0.03, h, Transform3D(Basis.IDENTITY, spot + Vector3.UP * h / 2.0), true)
		batch.box(MegablockKit.glow(Color(1.0, 0.65, 0.25), 5.0), Vector3(0.02, 0.04, 0.02), Transform3D(Basis.IDENTITY, spot + Vector3.UP * (h + 0.03)), false)
	# Banners either side of the altar, and ribs down the long walls.
	for s: float in [-1.0, 1.0]:
		FurnitureKit.banner(root, Vector3(r.position.x + WALL / 2.0 + 0.06, Y + 2.9, altar.z + s * 2.0), 90.0, red, gold, 0.9, 2.2, "")
	for x: float in [r.position.x + 2.2, r.position.x + 5.0]:
		FurnitureKit.wall_rib(root, Vector3(x, Y, r.position.y + WALL / 2.0), HEIGHT, 0.4, 0.0, 0.3)
		FurnitureKit.wall_rib(root, Vector3(x, Y, r.end.y - WALL / 2.0), HEIGHT, 0.4, 180.0, 0.3)
	FurnitureKit.rug(root, Vector3(r.get_center().x + 0.4, Y, altar.z), Vector2(6.0, 1.4), 0.0, red, gold)
	# Pews, in two rows either side of the aisle, facing the altar.
	for row in 3:
		var px := r.position.x + 3.0 + row * 1.5
		for s: float in [-1.0, 1.0]:
			FurnitureKit.bench(root, Vector3(px, Y, altar.z + s * 2.1), -90.0, 2.4)
	# Prayer slips pasted over the walls.
	var paper := MegablockKit.flat(Color(0.8, 0.76, 0.62), 0.95)
	for k in 40:
		var wall := k % 3
		var size := Vector2(_rng.randf_range(0.12, 0.22), _rng.randf_range(0.16, 0.3))
		var y := Y + _rng.randf_range(0.9, 2.4)
		var xform: Transform3D
		match wall:
			0:
				xform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(r.position.x + WALL / 2.0 + 0.015, y, altar.z + _rng.randf_range(-3.8, 3.8)))
			1:
				xform = Transform3D(Basis.IDENTITY, Vector3(r.position.x + _rng.randf_range(2.6, 4.6), y, r.position.y + WALL / 2.0 + 0.015))
			_:
				xform = Transform3D(Basis(Vector3.UP, PI), Vector3(r.position.x + _rng.randf_range(2.6, 4.6), y, r.end.y - WALL / 2.0 - 0.015))
		batch.quad(paper, size, xform * Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.2, 0.2)), Vector3.ZERO))
	_stash(i, "offering bowl", "A dented brass bowl at the foot of the altar, a few coins and chits left for the Shard.", {"imperial_kin": 12}, altar + Vector3(0.75, 0.0, 0.8))
	_hook("atmo_crowd", Vector3(altar.x + 1.0, Y + 1.5, altar.z), {"strength": 0.15})
	_hook("atmo_dust", Vector3(r.get_center().x, Y + 1.6, r.get_center().y), {"extents": Vector3(4.0, 1.5, 4.0), "strength": 0.8})
	FurnitureKit.pendant_lamp(root, Vector3(altar.x + 1.4, Y + HEIGHT, altar.z), 0.1, Color(1.0, 0.25, 0.15), 2.2, 8.0)
	_plate("SHRINE OF THE SHARD\nHE SEES THROUGH GLASS", Vector3(r.end.x - WALL / 2.0 - 0.02, Y + 2.86, 20.4), -90.0)


## The boiler room: a big riveted boiler on a plinth, pipes up into the
## roof, a gauge board and a cogitator, lockers, a rack and a tool cart.
## Door in on the -X side, z 6.4..8.4.
func _boiler_room(i: int) -> void:
	var r := _rect(i)
	var batch := _batches[i]
	var root := _roots[i]
	var c := Vector3(r.get_center().x + 0.7, Y, r.get_center().y - 0.6)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(5.6, 0.4, 3.0), Transform3D(Basis.IDENTITY, c + Vector3(0.0, 0.2, 0.0)), 0.06)
	batch.box(MegablockKit.hazard_stripes(), Vector3(5.7, 0.12, 3.1), Transform3D(Basis.IDENTITY, c + Vector3(0.0, 0.3, 0.0)), false)
	# The boiler lies along X, banded and riveted, on two cradles.
	var body := Transform3D(Basis(Vector3.BACK, PI / 2.0), c + Vector3(0.0, 1.5, 0.0))
	batch.cylinder(_rust, 1.1, 4.6, body, true, true)
	for k in 5:
		batch.cylinder(FurnitureKit.black_iron(), 1.14, 0.1, Transform3D(Basis(Vector3.BACK, PI / 2.0), c + Vector3(-2.0 + k * 1.0, 1.5, 0.0)), true)
	for x: float in [-1.4, 1.4]:
		batch.bevel_box(FurnitureKit.gunmetal(), Vector3(0.4, 0.6, 2.2), Transform3D(Basis.IDENTITY, c + Vector3(x, 0.7, 0.0)), 0.04)
	# Firebox door glowing at the -X end.
	batch.box(FurnitureKit.black_iron(), Vector3(0.1, 0.7, 0.8), Transform3D(Basis.IDENTITY, c + Vector3(-2.36, 1.2, 0.0)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.38, 0.08), 3.0), Vector3(0.03, 0.12, 0.6), Transform3D(Basis.IDENTITY, c + Vector3(-2.42, 1.0, 0.0)), false)
	# Flue and pipes up through the roof.
	batch.rod(FurnitureKit.black_iron(), 0.35, c + Vector3(1.6, 2.5, 0.0), c + Vector3(1.6, HEIGHT + ROOF, 0.0))
	for k in 3:
		var p := c + Vector3(-1.4 + k * 0.9, 2.5, 0.7)
		batch.rod(FurnitureKit.bright_metal(), 0.09, p, p + Vector3(0.0, HEIGHT - 2.5, 0.0))
	batch.rod(_rust, 0.12, c + Vector3(-1.4, HEIGHT - 0.3, 0.7), Vector3(r.position.x + 0.4, Y + HEIGHT - 0.3, c.z + 0.7))
	# The gauge board on the +Z wall, a cogitator in front of it.
	var board := Vector3(c.x - 0.5, Y + 1.7, r.end.y - WALL / 2.0 - 0.06)
	batch.bevel_box(FurnitureKit.steel(), Vector3(2.2, 1.0, 0.08), Transform3D(Basis.IDENTITY, board), 0.02)
	for k in 5:
		var gauge := board + Vector3(-0.8 + k * 0.4, 0.15, -0.05)
		batch.cylinder(MegablockKit.flat(Color(0.85, 0.82, 0.7), 0.5), 0.13, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), gauge), true)
		batch.box(MegablockKit.glow([Color(0.3, 1.0, 0.4), Color(1.0, 0.6, 0.1), Color(1.0, 0.15, 0.1)][k % 3], 3.0), Vector3(0.06, 0.04, 0.02), Transform3D(Basis.IDENTITY, gauge + Vector3(0.0, -0.28, 0.0)), false)
	FurnitureKit.terminal(root, Vector3(c.x + 1.0, Y, r.end.y - 0.55), 180.0, Color(1.0, 0.6, 0.2), "BOILER 1-NE // PRESSURE\n> MAIN: 7.2 BAR\n> FEED: LOW\n> CREW: NONE ON SHIFT", false)
	GrimeKit.model(root, "worn_metal_rack", Vector3(r.end.x - 0.6, Y, r.position.y + 1.6), -90.0)
	GrimeKit.model(root, "tool_cart", Vector3(r.position.x + 2.6, Y, r.end.y - 0.9), 15.0)
	GrimeKit.model(root, "propane_tank", Vector3(r.end.x - 0.5, Y, r.position.y + 3.4), 0.0)
	GrimeKit.model(root, "metal_tool_chest", Vector3(r.position.x + 2.4, Y, r.position.y + 0.7), 0.0)
	FurnitureKit.locker_bank(root, Vector3(r.position.x + 1.0, Y, r.position.y + WALL / 2.0 + 0.3), 0.0, 2, Color(0.3, 0.36, 0.32), 1)
	_stash(i, "tool locker", "A battered steel locker, BOILER CREW ONLY painted on it. The padlock's newer than the locker.", {"scrap": 2, "lockpick": 1, "imperial_kin": 8, "lead_pipe": 1}, Vector3(r.position.x + 1.0, Y, r.position.y + 1.1), true)
	MegablockKit.decal(root, "oil", c + Vector3(-2.8, 0.03, 0.4), Vector3(1.6, 0.0, 1.2))
	MegablockKit.decal(root, "scorch", c + Vector3(-2.6, 0.03, -0.2), Vector3(1.2, 0.0, 1.2))
	_hook("atmo_hum", c + Vector3(0.0, 1.5, 0.0), {"strength": 1.0})
	_hook("atmo_steam_vent", c + Vector3(1.0, 2.7, 0.9), {"direction": Vector3.UP, "strength": 0.5})
	_hook("atmo_steam_vent", Vector3(r.position.x + 1.0, Y + HEIGHT - 0.3, c.z + 0.7), {"direction": Megablock.side_frame(SIDE).basis * Vector3.DOWN, "strength": 0.3})
	FurnitureKit.pendant_lamp(root, Vector3(c.x - 3.0, Y + HEIGHT, r.get_center().y + 2.6), 0.1, Color(1.0, 0.55, 0.25), 3.0, 9.0)
	_lamp(i, Vector3(c.x + 2.0, Y + HEIGHT - 0.1, r.position.y + 1.2), Color(0.85, 0.95, 0.85), 2.0, 7.0, PracticalLight.Kind.FLUORESCENT)
	_plate("BOILER 1-NE\nAUTHORISED CREW ONLY", Vector3(r.position.x + WALL / 2.0 + 0.02, Y + 2.7, 4.4), 90.0)


## A squatters' den held by the Kronos Kings: bunks and a mattress, a
## sofa and chairs round a burn barrel, a TV on a table, a generator, a
## curtained corner, tags and a banner. Door in on the -X side, z
## 44.4..46.4, and out on the +X one to the sweat room, z 45.4..47.4.
func _den(i: int) -> void:
	var r := _rect(i)
	var batch := _batches[i]
	var root := _roots[i]
	var fire := Vector3(r.get_center().x + 0.6, Y, r.get_center().y + 0.5)
	GrimeKit.burn_barrel(root, fire)
	GrimeKit.model(root, "sofa_02", fire + Vector3(0.0, 0.0, 2.1), 180.0)
	GrimeKit.model(root, "plastic_monobloc_chair_01", fire + Vector3(-1.4, 0.0, -0.6), 60.0)
	GrimeKit.model(root, "metal_stool_02", fire + Vector3(1.3, 0.0, -0.8), 20.0)
	FurnitureKit.rug(root, fire + Vector3(0.0, 0.0, 0.6), Vector2(3.0, 2.0), 4.0, Color(0.3, 0.12, 0.1), Color(0.6, 0.45, 0.25))
	# Bunks along the east wall, a mattress on the floor in the west corner
	# behind a curtain.
	FurnitureKit.bunk(root, Vector3(r.end.x - 0.7, Y, r.position.y + 1.3), 0.0, Color(0.25, 0.3, 0.38), true)
	FurnitureKit.bunk(root, Vector3(r.end.x - 2.4, Y, r.position.y + 1.3), 0.0, Color(0.4, 0.15, 0.12))
	var bed := Vector3(r.position.x + 0.9, Y, r.end.y - 1.25)
	batch.bevel_box(FurnitureKit.vinyl(Color(0.38, 0.34, 0.27)), Vector3(1.0, 0.22, 2.0), Transform3D(Basis(Vector3.UP, 0.1), bed + Vector3.UP * 0.11), 0.05)
	batch.box(FurnitureKit.cloth(Color(0.3, 0.32, 0.25)), Vector3(0.95, 0.05, 1.2), Transform3D(Basis(Vector3.UP, 0.25), bed + Vector3(0.0, 0.25, 0.2)), false)
	batch.box(MegablockKit.flat(Color(0.6, 0.57, 0.5), 0.95), Vector3(0.6, 0.12, 0.35), Transform3D(Basis(Vector3.UP, 0.1), bed + Vector3(0.0, 0.28, -0.75)), false)
	FurnitureKit.curtain(root, Vector3(r.position.x + 0.2, Y + 2.3, r.end.y - 2.5), Vector3(r.position.x + 1.9, Y + 2.3, r.end.y - 2.5), 2.1, Color(0.25, 0.3, 0.22))
	_stash(i, "bedroll", "A rolled-up bedroll stuffed under the mattress, tied with wire. Heavier than a bedroll should be.", {"canned_food": 1, "water": 1, "imperial_kin": 9}, bed + Vector3(0.0, 0.2, 0.6))
	# A table with a TV and the takings, in the west half.
	var table := Vector3(r.position.x + 2.6, Y, r.position.y + 1.3)
	FurnitureKit.steel_table(root, table, 90.0, Vector2(1.4, 0.8), Color(0.4, 0.38, 0.35))
	GrimeKit.model(root, "Television_01", table + Vector3(0.0, 0.78, 0.3), 90.0, 0.7, false)
	GrimeKit.model(root, "russian_food_cans_01", table + Vector3(0.05, 0.78, -0.4), 30.0, 1.0, false)
	GrimeKit.model(root, "SchoolChair_01", table + Vector3(0.9, 0.0, 0.0), -90.0)
	GrimeKit.model(root, "portable_generator", Vector3(r.get_center().x - 1.6, Y, r.end.y - 0.7), 180.0)
	MegablockKit.cable_run(root, Vector3(r.get_center().x - 1.6, Y + 0.5, r.end.y - 0.7), table + Vector3(0.0, 0.9, 0.3), 0.3, 2)
	MegablockKit.crate(root, Vector3(r.end.x - 4.2, Y, r.position.y + 0.8), 15.0, "military")
	MegablockKit.crate(root, Vector3(r.position.x + 4.0, Y, r.end.y - 0.6), -20.0, "plastic")
	GrimeKit.model(root, "street_rat", Vector3(r.position.x + 3.4, Y, r.end.y - 1.4), 140.0, 1.0, false)
	# Their colours: a banner on the back wall, tags on the others.
	FurnitureKit.banner(root, Vector3(r.get_center().x - 2.2, Y + 2.9, r.end.y - WALL / 2.0 - 0.06), 180.0, Color(0.35, 0.05, 0.05), Color(0.9, 0.7, 0.2), 1.0, 2.2, "KK")
	MegablockKit.wall_decal(root, "graffiti_1", Vector3(r.position.x + WALL / 2.0 + 0.01, Y + 1.6, r.position.y + 1.4), Vector2(2.2, 1.2), 90.0)
	MegablockKit.wall_decal(root, "graffiti_3", Vector3(r.get_center().x - 1.2, Y + 1.7, r.position.y + WALL / 2.0 + 0.01), Vector2(2.4, 1.4), 0.0)
	MegablockKit.rubbish_pile(root, Vector3(r.position.x + 1.2, Y, r.position.y + 1.0), 0.8, 1408)
	MegablockKit.litter(root, fire, 3.5, 40, 1409)
	_hook("atmo_crowd", fire + Vector3.UP * 1.5, {"strength": 0.2})
	_hook("atmo_dust", Vector3(r.get_center().x, Y + 1.6, r.get_center().y), {"extents": Vector3(3.5, 1.5, 6.0), "strength": 0.7})
	FurnitureKit.pendant_lamp(root, table + Vector3(1.2, HEIGHT, 1.0), 0.1, Color(1.0, 0.7, 0.4), 2.2, 8.5, PracticalLight.Kind.FLUORESCENT)


## A water still: tanks, a copper column, coiled pipes, a worktable, and
## jerrycans lined up to fill. Door in on the -X side, z 20.4..22.4.
func _still(i: int) -> void:
	var r := _rect(i)
	var batch := _batches[i]
	var root := _roots[i]
	for k in 2:
		var tank := Vector3(r.end.x - 1.3, Y, r.position.y + 1.6 + k * 2.6)
		batch.cylinder(FurnitureKit.paint(Color(0.35, 0.42, 0.4)), 0.9, 2.4, Transform3D(Basis.IDENTITY, tank + Vector3.UP * 1.2), true, true)
		for h: float in [0.3, 2.1]:
			batch.cylinder(FurnitureKit.black_iron(), 0.94, 0.1, Transform3D(Basis.IDENTITY, tank + Vector3.UP * h), true)
		batch.rod(FurnitureKit.bright_metal(), 0.06, tank + Vector3(0.0, 2.4, 0.0), tank + Vector3(0.0, HEIGHT, 0.0))
	# The column, and a coil from it down to a drip tray.
	var column := Vector3(r.get_center().x, Y, r.end.y - 1.2)
	var copper := MegablockKit.metal_panel(Color(0.6, 0.38, 0.22))
	batch.cylinder(copper, 0.3, 2.6, Transform3D(Basis.IDENTITY, column + Vector3.UP * 1.3), true, true)
	for k in 6:
		var a := float(k) * TAU / 3.0
		var b := float(k + 1) * TAU / 3.0
		batch.rod(copper, 0.03, column + Vector3(-0.9 + cos(a) * 0.25, 2.2 - k * 0.25, sin(a) * 0.25), column + Vector3(-0.9 + cos(b) * 0.25, 2.2 - (k + 1) * 0.25, sin(b) * 0.25))
	batch.rod(copper, 0.04, column + Vector3(0.0, 2.4, 0.0), column + Vector3(-0.9, 2.3, 0.0))
	batch.bevel_box(FurnitureKit.steel(), Vector3(0.6, 0.1, 0.6), Transform3D(Basis.IDENTITY, column + Vector3(-0.9, 0.5, 0.0)), 0.02)
	batch.box(MegablockKit.glow(Color(0.35, 1.0, 0.6), 1.5), Vector3(0.5, 0.02, 0.5), Transform3D(Basis.IDENTITY, column + Vector3(-0.9, 0.56, 0.0)), false)
	# Jerrycans waiting to be filled, a worktable with a pot and tins.
	for k in 4:
		GrimeKit.model(root, "plastic_jerrycan", Vector3(r.position.x + 0.6 + k * 0.5, Y, r.end.y - 0.5), 180.0 + _rng.randf_range(-15.0, 15.0))
	var table := Vector3(r.position.x + 1.2, Y, r.position.y + 1.0)
	FurnitureKit.steel_table(root, table, 90.0, Vector2(1.4, 0.75))
	GrimeKit.model(root, "pot_enamel_01", table + Vector3(0.0, 0.78, -0.3), 40.0, 1.2, false)
	GrimeKit.model(root, "russian_food_cans_01", table + Vector3(0.05, 0.78, 0.35), 0.0, 1.0, false)
	GrimeKit.model(root, "metal_stool_02", table + Vector3(0.8, 0.0, 0.0), 0.0)
	FurnitureKit.wall_shelf(root, Vector3(r.position.x + 3.4, Y + 1.7, r.position.y + WALL / 2.0), 0.0, 1.4, true, 33)
	_stash(i, "jerrycan crate", "A crate of jerrycans, most of them empty. A few still slosh.", {"water": 3}, Vector3(r.position.x + 2.6, Y, r.end.y - 1.2))
	MegablockKit.crate(root, Vector3(r.position.x + 2.6, Y, r.end.y - 1.2), 10.0, "plastic")
	_hook("atmo_drip", column + Vector3(-0.9, HEIGHT - 0.2, 0.0))
	_hook("atmo_hum", Vector3(r.end.x - 1.3, Y + 1.0, r.get_center().y), {"strength": 0.4})
	FurnitureKit.pendant_lamp(root, Vector3(r.get_center().x - 0.5, Y + HEIGHT, r.get_center().y), 0.1, Color(0.55, 1.0, 0.7), 2.6, 8.5, PracticalLight.Kind.FLUORESCENT)
	FurnitureKit.wall_screen(root, Vector3(r.end.x - 2.6, Y + 2.3, r.position.y + WALL / 2.0), 0.0, Vector2(1.2, 0.6), Color(0.4, 1.0, 0.6), "RECLAIM STILL\nWATER IS LIFE IS KIN", 0.0018)

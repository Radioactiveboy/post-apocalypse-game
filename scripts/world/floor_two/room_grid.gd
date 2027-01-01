class_name RoomGrid
extends Node3D
## Rooms and corridors laid out on a 1 m grid and walled automatically, the
## way FirstFloorBackways does it, for Floor 2 (KingsQuarter). Give it `areas`
## and `doors`, call lay_out(), dress each area through its root and batches,
## then finish().
##
## Local y 0 is the floor. Grid lines fall on x and z = n + OFFSET. A wall is
## made wherever an area meets solid ground or an area of another region;
## areas sharing a region just open into each other. Areas can differ in
## height: a wall between two goes as high as the taller.
##
## Each area's shell is split into tiles about TILE metres across, a mesh
## each, so the web renderer's limit on lights per mesh leaves none dark.

const WALL := 0.3
const ROOF := 0.3
## The line the block's fronts run along (Tower draws them out to 0.2 past
## it). Walls there are this much thicker on the room's side, to stand clear
## of the fronts and their shadows.
const FRONT := SecondFloor.FACADE_Z + 0.2
const FRONT_SKIN := 0.09
## Concrete that's been walked on for sixty years and mopped for none.
const FLOOR_TINT := Color(0.46, 0.41, 0.34)
const OFFSET := 0.4
const TILE := 9.5
const DOOR_HEIGHT := 2.4
## Lintel height over a "gate": what SecondFloor leaves over its openings.
const GATE_HEIGHT := 2.5

## [name, region, rect (x, z, width along x, depth along z), clear height].
var areas: Array = []
## [rect round the wall it opens, kind]: "door" (steel frame and a lintel),
## "gate" (a plain lintel) or "open" (nothing in the way at all).
var doors: Array = []
## What the big pipe down a corridor() is made of, if it isn't the usual rust.
var main_pipe: Material

## Cell -> area index.
var _cells: Dictionary[Vector2i, int] = {}
var _roots: Array[Node3D] = []
## [area, tile x, tile z] -> its batch.
var _batches: Dictionary = {}
## [vertical?, grid point] of every end of a door, and of every wall.
var _ends: Dictionary[Array, Dictionary] = {}
var _concrete: Material
var _dark: Material


## A door in a wall along X at `z`, from `x0` to `x1`.
static func across_z(x0: float, x1: float, z: float) -> Rect2:
	return Rect2(x0, z - 0.4, x1 - x0, 0.8)


## A door in a wall along Z at `x`, from `z0` to `z1`.
static func across_x(x: float, z0: float, z1: float) -> Rect2:
	return Rect2(x - 0.4, z0, 0.8, z1 - z0)


## A node per area, and the walls between them.
func lay_out() -> void:
	_concrete = MegablockKit.concrete()
	_dark = FloorGrime.iron(Color(0.36, 0.33, 0.31))
	for i in areas.size():
		var room := Node3D.new()
		room.name = areas[i][0]
		add_child(room)
		_roots.append(room)
		var r := rect(i)
		for x in roundi(r.size.x):
			for z in roundi(r.size.y):
				_cells[Vector2i(roundi(r.position.x - OFFSET) + x, roundi(r.position.y - OFFSET) + z)] = i
	_build_walls()


## Builds everything batched so far.
func finish() -> void:
	for key: Array in _batches:
		(_batches[key] as MeshBatch).build(_roots[key[0]], "Shell%d%d" % [key[1], key[2]], false)
	_batches.clear()


func index_of(area_name: String) -> int:
	for i in areas.size():
		if areas[i][0] == area_name:
			return i
	return -1


func rect(i: int) -> Rect2:
	return areas[i][2]


func height(i: int) -> float:
	return areas[i][3]


func room_root(i: int) -> Node3D:
	return _roots[i]


## The batch for the part of area `i` that `pos` is in.
func batch_at(i: int, pos: Vector3) -> MeshBatch:
	var r := rect(i)
	var across := ceili(r.size.x / TILE)
	var deep := ceili(r.size.y / TILE)
	var tx := clampi(floori((pos.x - r.position.x) / r.size.x * across), 0, across - 1)
	var tz := clampi(floori((pos.z - r.position.y) / r.size.y * deep), 0, deep - 1)
	var key := [i, tx, tz]
	if not _batches.has(key):
		_batches[key] = MeshBatch.new()
	return _batches[key]


## The floor's finish and the roof over an area, leaving `gap` in the roof, or
## with `well` true in the floor instead.
func shell(i: int, floor_material: Material, gap := Rect2(), well := false) -> void:
	var r := rect(i)
	var xs := _cuts(r.position.x, r.end.x, [gap.position.x, gap.end.x] if gap.has_area() else [])
	var zs := _cuts(r.position.y, r.end.y, [gap.position.y, gap.end.y] if gap.has_area() else [])
	for a in xs.size() - 1:
		for b in zs.size() - 1:
			var size := Vector3(xs[a + 1] - xs[a], ROOF, zs[b + 1] - zs[b])
			var at := Vector3((xs[a] + xs[a + 1]) / 2.0, 0.0, (zs[b] + zs[b + 1]) / 2.0)
			var batch := batch_at(i, at)
			var in_gap := gap.has_area() and gap.has_point(Vector2(at.x, at.z))
			if not (well and in_gap):
				batch.box_at(floor_material, Vector3(size.x, 0.02, size.z), at + Vector3(0.0, 0.012, 0.0), false)
				# What you stand on. The gallery's own slab stops at the fronts.
				batch.add_solid(Vector3(size.x, 0.5, size.z), Transform3D(Basis.IDENTITY, at + Vector3(0.0, -0.25, 0.0)))
				FloorGrime.coat_floor(batch, Vector2(size.x, size.z), at + Vector3(0.0, 0.022, 0.0))
			if well or not in_gap:
				FloorGrime.coat_ceiling(batch, Vector2(size.x, size.z), at + Vector3(0.0, height(i), 0.0))
				batch.box_at(_concrete, size, at + Vector3(0.0, height(i) + ROOF / 2.0, 0.0))


## Boundaries from `from` to `to` no more than 5 m apart, and at `extra`.
static func _cuts(from: float, to: float, extra: Array) -> Array[float]:
	var marks: Array[float] = [from, to]
	for mark: float in extra:
		marks.append(mark)
	marks.sort()
	var result: Array[float] = [from]
	for k in marks.size() - 1:
		var pieces := maxi(ceili((marks[k + 1] - marks[k]) / 5.0), 1)
		for p in pieces:
			result.append(lerpf(marks[k], marks[k + 1], float(p + 1) / pieces))
	return result


# --- Walls --------------------------------------------------------------------------

## Each edge between a cell and a cell of another region (or none) is a wall, a
## lintel over a door, or nothing; edges are merged into straight runs, and
## square posts stand at the run ends no other wall passes through, so
## corners close cleanly.
func _build_walls() -> void:
	# [vertical?, line, kind, area, height] -> cells along the line.
	var edges: Dictionary = {}
	for cell: Vector2i in _cells:
		var here: int = _cells[cell]
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var there: int = _cells.get(cell + step, -1)
			if there == here or (there != -1 and areas[there][1] == areas[here][1]):
				continue
			if there != -1 and there < here:
				continue  # The other side builds it.
			var vertical := step.x != 0
			var line := cell.x + maxi(step.x, 0) if vertical else cell.y + maxi(step.y, 0)
			var along := cell.y if vertical else cell.x
			var kind := _edge_kind(cell, step)
			var top := maxf(height(here), height(there) if there != -1 else 0.0)
			if kind == "open" and top <= SecondFloor.UPPER_Y - SecondFloor.FLOOR_Y:
				continue
			var key := [vertical, line, kind, here, top]
			if not edges.has(key):
				edges[key] = [] as Array[int]
			(edges[key] as Array[int]).append(along)
	# Merged into runs: [vertical, line, kind, area, height, first, last].
	var runs: Array = []
	for key: Array in edges:
		var cells: Array[int] = edges[key]
		cells.sort()
		var first := cells[0]
		for k in range(1, cells.size() + 1):
			if k == cells.size() or cells[k] != cells[k - 1] + 1:
				runs.append(key + [first, cells[k - 1]])
				if k < cells.size():
					first = cells[k]
	var through: Dictionary[Vector2i, bool] = {}
	for run: Array in runs:
		if run[2] == "wall":
			for a in range(run[5] + 1, run[6] + 1):
				through[_point(run, a)] = true
	for run: Array in runs:
		for a: int in [run[5], run[6] + 1]:
			var key := [run[0], _point(run, a)]
			if not _ends.has(key):
				_ends[key] = {}
			_ends[key][run[2]] = true
	# Grid point -> [area, height].
	var posts: Dictionary = {}
	for run: Array in runs:
		for a: int in [run[5], run[6] + 1]:
			var point := _point(run, a)
			if not through.has(point) and (not posts.has(point) or posts[point][1] < run[4]):
				posts[point] = [run[3], run[4]]
		_wall_run(run)
	for point: Vector2i in posts:
		var tall: float = posts[point][1] + ROOF
		var pos := Vector3(point.x + OFFSET, tall / 2.0, point.y + OFFSET)
		batch_at(posts[point][0], pos).box_at(_concrete, Vector3(WALL, tall, WALL), pos)


## How much thicker a wall on `line` is, on its + side.
static func _skin(line: float) -> float:
	return FRONT_SKIN if is_equal_approx(line, FRONT) else 0.0


## How far a wall's face is from its line at `pos`, facing `out`.
static func face_off(pos: Vector3, out: Vector3) -> float:
	return WALL / 2.0 + (_skin(pos.x) if out.x > 0.5 else _skin(pos.z) if out.z > 0.5 else 0.0)


func _edge_kind(cell: Vector2i, step: Vector2i) -> String:
	var mid := Vector2(cell.x + (maxi(step.x, 0) if step.x != 0 else 0.5), cell.y + (maxi(step.y, 0) if step.y != 0 else 0.5)) + Vector2.ONE * OFFSET
	for door: Array in doors:
		if (door[0] as Rect2).has_point(mid):
			return door[1]
	return "wall"


## The grid point `a` cells along a run's line.
static func _point(run: Array, a: int) -> Vector2i:
	return Vector2i(run[1], a) if run[0] else Vector2i(a, run[1])


func _wall_run(run: Array) -> void:
	var from: float = run[5] + OFFSET + WALL / 2.0
	var to: float = run[6] + 1 + OFFSET - WALL / 2.0
	# A long wall in tile-sized lengths, for the lights.
	var marks: Array[float] = [from, to]
	if run[2] == "wall":
		marks = _cuts(from, to, [])
	for k in marks.size() - 1:
		_wall_piece(run, marks[k], marks[k + 1])


func _wall_piece(run: Array, from: float, to: float) -> void:
	var vertical: bool = run[0]
	var line: float = run[1] + OFFSET
	var kind: String = run[2]
	var length := to - from
	var mid := (from + to) / 2.0
	var bottom: float = {"wall": 0.0, "door": DOOR_HEIGHT, "gate": GATE_HEIGHT, "open": SecondFloor.UPPER_Y - SecondFloor.FLOOR_Y}[kind]
	var top: float = run[4] + ROOF
	var pos := Vector3(line, (bottom + top) / 2.0, mid) if vertical else Vector3(mid, (bottom + top) / 2.0, line)
	var batch := batch_at(run[3], pos)
	var skin := _skin(line)
	var thick := WALL + skin
	var shift := Vector3(skin / 2.0, 0.0, 0.0) if vertical else Vector3(0.0, 0.0, skin / 2.0)
	batch.box_at(_concrete, Vector3(thick, top - bottom, length) if vertical else Vector3(length, top - bottom, thick), pos + shift)
	if kind == "wall":
		# Over the post beside a door too, as far as its frame.
		var before := WALL if from < run[5] + OFFSET + WALL and _is_end(run, run[5], "door") else 0.0
		var after := WALL if to > run[6] + 1 + OFFSET - WALL and _is_end(run, run[6] + 1, "door") else 0.0
		length += before + after
		mid += (after - before) / 2.0
		pos += (Vector3.BACK if vertical else Vector3.RIGHT) * (after - before) / 2.0
		_coat_faces(run, mid, length, thick, pos + shift)
		# A dirty skirting band along the foot of it, both faces.
		for s: float in [-1.0, 1.0]:
			var off := Vector3(s * (thick / 2.0 + 0.01), 0.0, 0.0) if vertical else Vector3(0.0, 0.0, s * (thick / 2.0 + 0.01))
			batch.box_at(_dark, Vector3(0.02, 0.4, length) if vertical else Vector3(length, 0.4, 0.02), Vector3(pos.x, 0.2, pos.z) + shift + off, false)
	if kind != "door":
		return
	# The wall beside it finishes the post between; where there isn't one, this does.
	for a: int in [run[5], run[6] + 1]:
		if not _is_end(run, a, "wall"):
			_coat_post(run, thick, (Vector3(line, 0.0, a + OFFSET) if vertical else Vector3(a + OFFSET, 0.0, line)) + shift)
	# A steel frame round it, both faces, and a hazard strip on the head.
	for s: float in [-1.0, 1.0]:
		var off := Vector3(s * (WALL / 2.0 + 0.02), 0.0, 0.0) if vertical else Vector3(0.0, 0.0, s * (WALL / 2.0 + 0.02))
		for edge: float in [from + 0.04, to - 0.04]:
			var jamb := Vector3(line, DOOR_HEIGHT / 2.0, edge) if vertical else Vector3(edge, DOOR_HEIGHT / 2.0, line)
			batch.box_at(_dark, Vector3(0.05, DOOR_HEIGHT, 0.12) if vertical else Vector3(0.12, DOOR_HEIGHT, 0.05), jamb + off, false)
		var head := Vector3(line, DOOR_HEIGHT + 0.08, mid) if vertical else Vector3(mid, DOOR_HEIGHT + 0.08, line)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.05, 0.16, length) if vertical else Vector3(length, 0.16, 0.05), head + off, false)


## Filth on whichever faces of a wall have a room in front of them.
func _coat_faces(run: Array, mid: float, length: float, thick: float, pos: Vector3) -> void:
	for s: int in [0, -1]:
		var along := floori(mid - OFFSET)
		var room: int = _cells.get(Vector2i(run[1] + s, along) if run[0] else Vector2i(along, run[1] + s), -1)
		if room == -1:
			continue
		var out := (Vector3.RIGHT if run[0] else Vector3.BACK) * (1.0 if s == 0 else -1.0)
		var tall := height(room)
		var face := Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), Vector3(pos.x, tall / 2.0, pos.z) + out * thick / 2.0)
		FloorGrime.coat_wall(batch_at(room, face.origin + out * 0.3), Vector2(length, tall), face)


## True if a run of `kind` in the same line as `run` ends at its point `a`.
func _is_end(run: Array, a: int, kind: String) -> bool:
	return (_ends.get([run[0], _point(run, a)], {}) as Dictionary).has(kind)


## The same for a post beside a door, at `pos`, skirting and all.
func _coat_post(run: Array, thick: float, pos: Vector3) -> void:
	var vertical: bool = run[0]
	var inward := floori((run[5] + run[6] + 1) / 2.0)
	for s: int in [0, -1]:
		var room: int = _cells.get(Vector2i(run[1] + s, inward) if vertical else Vector2i(inward, run[1] + s), -1)
		if room == -1:
			continue
		var out := (Vector3.RIGHT if vertical else Vector3.BACK) * (1.0 if s == 0 else -1.0)
		var tall := height(room)
		var face := Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), pos + Vector3.UP * tall / 2.0 + out * thick / 2.0)
		var batch := batch_at(room, face.origin + out * 0.3)
		FloorGrime.coat_post(batch, Vector2(WALL, tall), face)
		var foot := pos + Vector3.UP * 0.2 + out * (thick / 2.0 + 0.01)
		batch.box_at(_dark, Vector3(0.02, 0.4, WALL) if vertical else Vector3(WALL, 0.4, 0.02), foot, false)


## True if there's a full wall on the `step` side of `cell`.
func is_walled(cell: Vector2i, step: Vector2i) -> bool:
	if not _cells.has(cell):
		return false
	var there: int = _cells.get(cell + step, -1)
	if there != -1 and areas[there][1] == areas[_cells[cell]][1]:
		return false
	return _edge_kind(cell, step) == "wall"


# --- Dressing ------------------------------------------------------------------------

## Pipes and junction boxes along a corridor's longer wall, a gutter, grime
## and litter.
func corridor(i: int) -> void:
	var r := rect(i)
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2200 + i
	var steel := MegablockKit.metal_panel(Color(0.42, 0.4, 0.37))
	var along_x := r.size.x >= r.size.y
	var length := maxf(r.size.x, r.size.y)
	# The pipes hug the -Z wall (or the +X wall), a metre short of each end so
	# they don't run through the walls of the corridors it meets.
	var a := Vector3(r.position.x + 0.6, 0.0, r.position.y + 0.32) if along_x else Vector3(r.end.x - 0.32, 0.0, r.position.y + 0.6)
	var step := Vector3.RIGHT if along_x else Vector3.BACK
	var b := a + step * (length - 1.2)
	var h := height(i)
	var middle := batch_at(i, (a + b) / 2.0)
	middle.rod(main_pipe if main_pipe != null else MegablockKit.rusted_metal(), 0.11, a + Vector3.UP * (h - 0.45), b + Vector3.UP * (h - 0.45))
	middle.rod(steel, 0.06, a + Vector3.UP * (h - 0.75), b + Vector3.UP * (h - 0.75))
	var out := Vector3.BACK if along_x else Vector3.LEFT
	var iron := FurnitureKit.black_iron()
	var turn := Basis.IDENTITY if along_x else Basis(Vector3.UP, -PI / 2.0)
	var main: Material = main_pipe if main_pipe != null else MegablockKit.rusted_metal()
	# From the pipes' line to the wall's face.
	var gap := 0.32 - WALL / 2.0
	for end: Vector3 in [a, b]:
		# Down to an elbow and back into the wall, rather than stopping in mid air.
		for pipe: Array in [[h - 0.45, 0.11, main], [h - 0.75, 0.06, steel]]:
			var at := end + Vector3.UP * (pipe[0] as float)
			batch_at(i, end).rod(pipe[2], pipe[1], at, at - out * (gap + 0.05), true)
			batch_at(i, end).box(iron, Vector3(pipe[1] * 3.0, pipe[1] * 3.0, 0.03), Transform3D(turn, at - out * (gap - 0.012)), false)
	var d := 1.0
	while d < length - 1.4:
		var p := a + step * d
		var batch := batch_at(i, p)
		var cell := Vector2i(floori(p.x - OFFSET), floori(p.z - OFFSET))
		var side := Vector2i(0, -1) if along_x else Vector2i(1, 0)
		# Only where it's all wall, and not half over a doorway.
		var walled := [-0.45, 0.0, 0.45].all(func(off: float) -> bool:
			var by := p + step * off
			return is_walled(Vector2i(floori(by.x - OFFSET), floori(by.z - OFFSET)), side))
		if walled:
			_pipe_bracket(batch, turn, p, h, gap)
		else:
			# Nothing to bolt to: hung off the ceiling on rods.
			for off: float in [-0.14, 0.14]:
				batch.rod(iron, 0.012, p + out * off + Vector3.UP * (h - 0.84), p + out * off + Vector3.UP * h)
			for y: float in [h - 0.57, h - 0.82]:
				batch.box(iron, Vector3(0.05, 0.03, 0.32), Transform3D(turn, p + Vector3.UP * y), false)
		if rng.randf() < 0.3 and is_walled(cell, side) and walled:
			_junction_box(batch, turn, p - out * gap, h, gap)
		d += 3.5
	var center := Vector3(r.get_center().x, 0.0, r.get_center().y)
	var gutter := Vector3(length - 1.0, 0.02, 0.5) if along_x else Vector3(0.5, 0.02, length - 1.0)
	middle.box_at(MegablockKit.flat(Color(0.02, 0.02, 0.02)), gutter - Vector3(0.0, 0.01, 0.0), center + Vector3(0.0, 0.026, 0.0), false)
	middle.box_at(MegablockKit.floor_grate(), gutter, center + Vector3(0.0, 0.034, 0.0), false)
	MegablockKit.litter(room, center, minf(length / 2.0, 4.0), int(length * 2.0), 2300 + i)
	MegablockKit.decal(room, ["puddle", "dirt", "oil"][i % 3], center + Vector3(rng.randf_range(-1.0, 1.0), 0.05, 0.0), Vector3(1.8, 0.0, 1.4), rng.randf() * 360.0)
	hook(i, "atmo_drip", center + Vector3(0.4, h - 0.2, 0.3))
	hook(i, "atmo_dust", center + Vector3.UP * 1.6, {"extents": world_extents(Vector3(r.size.x / 2.0, 1.5, r.size.y / 2.0)), "strength": 0.5})


## More pipes for a maintenance corridor() than it has: a fat lagged one and its valves
## at head height on the other wall, and cable along the roof.
func pipework(i: int) -> void:
	var r := rect(i)
	var along_x := r.size.x >= r.size.y
	var length := maxf(r.size.x, r.size.y)
	if length < 4.0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 2750 + i
	var lagging := FurnitureKit.cloth(Color(0.42, 0.4, 0.34))
	var step := Vector3.RIGHT if along_x else Vector3.BACK
	# (The corridor's own pipes are on the -Z or +X wall.)
	var a := Vector3(r.position.x + 0.2, height(i) - 0.32, r.end.y - 0.3) if along_x else Vector3(r.position.x + 0.3, height(i) - 0.32, r.position.y + 0.2)
	var d := 0.0
	while d < length - 0.5:
		var piece := minf(3.0, length - 0.4 - d)
		var from := a + step * d
		var batch := batch_at(i, from + step * piece / 2.0)
		batch.rod(lagging if rng.randf() < 0.7 else MegablockKit.rusted_metal(), 0.13, from, from + step * piece)
		batch.cylinder(MegablockKit.rusted_metal(), 0.17, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0) if along_x else Basis(Vector3.RIGHT, PI / 2.0), from + step * 0.05), true, false, 10)
		if rng.randf() < 0.5:
			var valve := from + step * piece * 0.5 + Vector3.DOWN * 0.16
			batch.rod(FurnitureKit.black_iron(), 0.015, valve + Vector3.UP * 0.1, valve + Vector3.DOWN * 0.08)
			batch.cylinder(MegablockKit.flat(Color(0.45, 0.08, 0.05), 0.6), 0.08, 0.02, Transform3D(Basis.IDENTITY, valve + Vector3.DOWN * 0.08), true, false, 10)
		d += 3.0
	var cable := batch_at(i, Vector3(r.get_center().x, 0.0, r.get_center().y))
	var middle := Vector3(r.get_center().x, height(i) - 0.05, r.get_center().y)
	for k in 3:
		var off := (Vector3.BACK if along_x else Vector3.RIGHT) * (0.25 + 0.06 * k)
		cable.rod(FurnitureKit.black_iron(), 0.014, middle + off - step * (length / 2.0 - 0.3), middle + off + step * (length / 2.0 - 0.3))
	var leak := a + step * length * 0.6 + Vector3.DOWN * 0.3
	if i % 2 == 0:
		hook(i, "atmo_steam_vent", leak, {"direction": Vector3.DOWN, "strength": 0.35})
	else:
		hook(i, "atmo_hum", leak)


## A plate bolted to the wall with an arm out under each pipe and a strap over it.
static func _pipe_bracket(batch: MeshBatch, turn: Basis, p: Vector3, h: float, gap: float) -> void:
	var iron := FurnitureKit.black_iron()
	var at := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(turn, p + turn * Vector3(x, y, z))
	batch.box(iron, Vector3(0.16, 0.62, 0.025), at.call(0.0, h - 0.6, 0.012 - gap), false)
	for pipe: Array in [[h - 0.45, 0.11], [h - 0.75, 0.06]]:
		var y: float = pipe[0]
		var r: float = pipe[1]
		batch.box(iron, Vector3(0.06, 0.03, gap + r), at.call(0.0, y - r - 0.012, (r - gap) / 2.0), false)
		batch.box(iron, Vector3(0.06, 0.02, gap + r), at.call(0.0, y + r + 0.008, (r - gap) / 2.0), false)
		batch.box(iron, Vector3(0.06, r * 2.0 + 0.04, 0.02), at.call(0.0, y, r + 0.008), false)
	for x: float in [-0.055, 0.055]:
		for y: float in [h - 0.87, h - 0.33]:
			batch.box(FurnitureKit.bright_metal(), Vector3(0.026, 0.026, 0.02), at.call(x, y, 0.03 - gap), false)


## A junction box screwed flat to the wall at `foot` (on its face), with a lid,
## a light and its cable in conduit up to the pipes.
static func _junction_box(batch: MeshBatch, turn: Basis, foot: Vector3, h: float, gap: float) -> void:
	var shell := MegablockKit.metal_panel(Color(0.36, 0.38, 0.36))
	var iron := FurnitureKit.black_iron()
	var at := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(turn, foot + turn * Vector3(x, y, z))
	# The flange it's fixed by, corner bolts and all.
	batch.box(iron, Vector3(0.6, 0.8, 0.02), at.call(0.0, 1.3, 0.01), false)
	for x: float in [-0.27, 0.27]:
		for y: float in [0.93, 1.67]:
			batch.box(FurnitureKit.bright_metal(), Vector3(0.03, 0.03, 0.02), at.call(x, y, 0.028), false)
	batch.box(shell, Vector3(0.5, 0.7, 0.15), at.call(0.0, 1.3, 0.09), false)
	batch.box(shell, Vector3(0.46, 0.66, 0.02), at.call(0.0, 1.3, 0.172), false)
	batch.box(iron, Vector3(0.03, 0.1, 0.03), at.call(0.19, 1.3, 0.19), false)
	for y: float in [1.1, 1.5]:
		batch.box(iron, Vector3(0.03, 0.09, 0.03), at.call(-0.23, y, 0.175), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.55, 0.1), 3.0), Vector3(0.04, 0.04, 0.02), at.call(0.14, 1.55, 0.186), false)
	for x: float in [-0.12, 0.02]:
		var from: Transform3D = at.call(x, 1.65, 0.045)
		var to: Transform3D = at.call(x, h, 0.045)
		batch.rod(iron, 0.02, from.origin, to.origin)
		batch.box(iron, Vector3(0.08, 0.03, 0.05), at.call(x, 1.95, 0.025), false)


## Writing or a stain on a wall, `out` metres off the wall line to clear its
## face. `rot_y_deg` turns it from facing +Z.
func mark(i: int, kind: String, pos: Vector3, size: Vector2, rot_y_deg: float) -> void:
	var out := Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Vector3.BACK
	MegablockKit.wall_decal(room_root(i), kind, pos + out * (face_off(pos, out) + 0.014), size, rot_y_deg)


## A lamp under the roof at `pos`, with the practical-light flicker.
func lamp(i: int, pos: Vector3, color: Color, energy: float, light_range: float, kind := PracticalLight.Kind.STEADY, along_z := false) -> OmniLight3D:
	var batch := batch_at(i, pos)
	var turn := Basis(Vector3.UP, PI / 2.0 if along_z else 0.0)
	batch.box(_dark, Vector3(0.9, 0.08, 0.25), Transform3D(turn, pos + Vector3.UP * 0.02), false)
	batch.box(MegablockKit.glow(color, 2.5), Vector3(0.8, 0.05, 0.12), Transform3D(turn, pos - Vector3.UP * 0.04), false)
	return glow_light(i, pos - Vector3.UP * 0.3, color, energy, light_range, kind)


## Just the light, for something that glows already.
func glow_light(i: int, pos: Vector3, color: Color, energy: float, light_range: float, kind := PracticalLight.Kind.STEADY) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "Lamp"
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.position = pos
	room_root(i).add_child(PracticalLight.make(light, kind))
	return light


## Something written on a wall by hand (tools/world/kings_graffiti.py), as
## tall as its words need at `width`; `rot_y_deg` turns it from facing +Z.
func painted(i: int, kind: String, pos: Vector3, width: float, rot_y_deg: float) -> void:
	mark(i, kind, pos, painted_size(kind, width), rot_y_deg)


static func painted_size(kind: String, width: float) -> Vector2:
	var picture := GrimeMaterials.decal(kind).albedo_texture.get_size()
	return Vector2(width, width * picture.y / picture.x)


func stash(i: int, label_text: String, description: String, contents: Dictionary, pos: Vector3, lock_level := 0) -> KingsStash:
	var box := KingsStash.new()
	box.name = label_text.to_pascal_case() + "Stash"
	box.label = label_text
	box.description = description
	box.contents = contents
	box.locked = lock_level > 0
	box.lock_level = maxi(lock_level, 1)
	box.position = pos
	room_root(i).add_child(box, true)
	return box


## Somewhere for the atmosphere to drip, steam or hum (Atmosphere.populate()).
func hook(i: int, group: String, pos: Vector3, metas := {}) -> void:
	var marker := Marker3D.new()
	marker.name = group.trim_prefix("atmo_").to_pascal_case()
	marker.position = pos
	for key: String in metas:
		marker.set_meta(key, metas[key])
	marker.add_to_group(group)
	room_root(i).add_child(marker, true)


## Half-sizes as the atmosphere wants them: along the world's axes.
func world_extents(local: Vector3) -> Vector3:
	return (transform.basis * local).abs()

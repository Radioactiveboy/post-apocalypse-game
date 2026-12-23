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

## Cell -> area index.
var _cells: Dictionary[Vector2i, int] = {}
var _roots: Array[Node3D] = []
## [area, tile x, tile z] -> its batch.
var _batches: Dictionary = {}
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
	_dark = MegablockKit.metal_panel(Color(0.22, 0.21, 0.2))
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


## The floor's finish and the roof over an area, leaving `gap` in the roof.
func shell(i: int, floor_material: Material, gap := Rect2()) -> void:
	var r := rect(i)
	var xs := _cuts(r.position.x, r.end.x, [gap.position.x, gap.end.x] if gap.has_area() else [])
	var zs := _cuts(r.position.y, r.end.y, [gap.position.y, gap.end.y] if gap.has_area() else [])
	for a in xs.size() - 1:
		for b in zs.size() - 1:
			var size := Vector3(xs[a + 1] - xs[a], ROOF, zs[b + 1] - zs[b])
			var at := Vector3((xs[a] + xs[a + 1]) / 2.0, 0.0, (zs[b] + zs[b + 1]) / 2.0)
			var batch := batch_at(i, at)
			batch.box_at(floor_material, Vector3(size.x, 0.02, size.z), at + Vector3(0.0, 0.012, 0.0), false)
			# What you stand on. The gallery's own slab stops at the fronts.
			batch.add_solid(Vector3(size.x, 0.5, size.z), Transform3D(Basis.IDENTITY, at + Vector3(0.0, -0.25, 0.0)))
			FloorGrime.coat_floor(batch, Vector2(size.x, size.z), at + Vector3(0.0, 0.022, 0.0))
			if not (gap.has_area() and gap.has_point(Vector2(at.x, at.z))):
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
static func _face(pos: Vector3, out: Vector3) -> float:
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
		_coat_faces(run, mid, length, thick, pos + shift)
		# A dirty skirting band along the foot of it, both faces.
		for s: float in [-1.0, 1.0]:
			var off := Vector3(s * (thick / 2.0 + 0.01), 0.0, 0.0) if vertical else Vector3(0.0, 0.0, s * (thick / 2.0 + 0.01))
			batch.box_at(MegablockKit.metal_panel(Color(0.28, 0.27, 0.25)), Vector3(0.02, 0.4, length) if vertical else Vector3(length, 0.4, 0.02), Vector3(pos.x, 0.2, pos.z) + shift + off, false)
	if kind != "door":
		return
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


## True if there's a full wall on the `step` side of `cell`.
func _has_wall(cell: Vector2i, step: Vector2i) -> bool:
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
	middle.rod(MegablockKit.rusted_metal(), 0.11, a + Vector3.UP * (h - 0.45), b + Vector3.UP * (h - 0.45))
	middle.rod(steel, 0.06, a + Vector3.UP * (h - 0.75), b + Vector3.UP * (h - 0.75))
	var d := 1.0
	while d < length - 1.4:
		var p := a + step * d
		var batch := batch_at(i, p)
		batch.box_at(steel, Vector3(0.3, 0.6, 0.3), p + Vector3.UP * (h - 0.6), false)
		var cell := Vector2i(floori(p.x - OFFSET), floori(p.z - OFFSET))
		if rng.randf() < 0.3 and _has_wall(cell, Vector2i(0, -1) if along_x else Vector2i(1, 0)):
			var inward := Vector3(0.0, 0.0, 0.1) if along_x else Vector3(-0.1, 0.0, 0.0)
			batch.box_at(MegablockKit.metal_panel(Color(0.36, 0.38, 0.36)), Vector3(0.5, 0.7, 0.2) if along_x else Vector3(0.2, 0.7, 0.5), p + inward + Vector3.UP * 1.3, false)
			batch.box_at(MegablockKit.glow(Color(1.0, 0.55, 0.1), 3.0), Vector3(0.05, 0.05, 0.05), p + inward * 2.1 + Vector3.UP * 1.55, false)
		d += 3.5
	var center := Vector3(r.get_center().x, 0.0, r.get_center().y)
	var gutter := Vector3(length - 1.0, 0.02, 0.5) if along_x else Vector3(0.5, 0.02, length - 1.0)
	middle.box_at(MegablockKit.flat(Color(0.02, 0.02, 0.02)), gutter - Vector3(0.0, 0.01, 0.0), center + Vector3(0.0, 0.026, 0.0), false)
	middle.box_at(MegablockKit.floor_grate(), gutter, center + Vector3(0.0, 0.034, 0.0), false)
	MegablockKit.litter(room, center, minf(length / 2.0, 4.0), int(length * 2.0), 2300 + i)
	MegablockKit.decal(room, ["puddle", "dirt", "oil"][i % 3], center + Vector3(rng.randf_range(-1.0, 1.0), 0.05, 0.0), Vector3(1.8, 0.0, 1.4), rng.randf() * 360.0)
	hook(i, "atmo_drip", center + Vector3(0.4, h - 0.2, 0.3))
	hook(i, "atmo_dust", center + Vector3.UP * 1.6, {"extents": world_extents(Vector3(r.size.x / 2.0, 1.5, r.size.y / 2.0)), "strength": 0.5})


## Writing or a stain on a wall, `out` metres off the wall line to clear its
## face. `rot_y_deg` turns it from facing +Z.
func mark(i: int, kind: String, pos: Vector3, size: Vector2, rot_y_deg: float) -> void:
	var out := Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Vector3.BACK
	MegablockKit.wall_decal(room_root(i), kind, pos + out * (_face(pos, out) + 0.014), size, rot_y_deg)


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


## A label on a wall; `rot_y_deg` turns it from facing +Z.
func plate(i: int, text: String, pos: Vector3, rot_y_deg: float, color := Color(0.85, 0.8, 0.65), pixel_size := 0.0022) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 56
	label.pixel_size = pixel_size
	label.outline_size = 0
	label.modulate = color
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var out := Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Vector3.BACK
	label.position = pos + out * (_face(pos, out) + 0.02)
	label.rotation_degrees.y = rot_y_deg
	room_root(i).add_child(label)
	return label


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

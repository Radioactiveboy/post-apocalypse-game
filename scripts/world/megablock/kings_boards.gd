class_name KingsBoards
extends Node3D
## What the Kronos Kings have put up over the Floor 1 and Floor 2 railings to
## stop Jakob's Boyz shooting down into them from Floor 3: plywood, planks,
## flat doors and roofing tin, on scaffold poles, from the deck to the slab
## overhead, right round the shaft. It stops bullets. It doesn't stop you
## seeing out: there are slots cut to look through, cracks, and holes where
## it's been hit too often, and the fight shows through all of them (FarFire).
##
## Part of the block, there whether or not Floor 2's loaded, as it shows from
## everywhere. It stands on the outside of the railing, so nothing along the
## gallery has to move for it, and behind what the Kings hang there
## (FloorTwoSigns).
##
## Built in each side's frame, y 0 the gallery's floor, a bay for each 3 m
## length of railing (Tower._build_railing).

## Where the boards stand: the middle of the sheets, and of what's nailed
## over the outside of them.
const SHEET_Z := Megablock.ATRIUM_HALF - 0.024
const OUTER_Z := Megablock.ATRIUM_HALF - 0.05
const POLE_Z := Megablock.ATRIUM_HALF + 0.014
const THICK := 0.018
const BAY := 3.0
const BAYS := 12
## Bays to a mesh, for the web renderer's limit on lights on each.
const TOGETHER := 4
## The slab overhead.
const TALL := Megablock.FLOOR_HEIGHT - 0.5
## What a looking slot's cut between: eye height, for somebody stood at it.
const SLOT := Vector2(1.58, 1.9)
## The bays along each side, by floor: every third one or so is made for
## seeing out of.
const SHEETS := "sheets"
const SLOTTED := "slot"
const PLANKS := "planks"
const DOORS := "doors"
const TIN := "tin"
const BLOWN := "blown"
const ROWS: Array = [
	[SHEETS, SLOTTED, PLANKS, BLOWN, DOORS, SLOTTED, TIN, PLANKS, BLOWN, SHEETS, SLOTTED, DOORS],
	[PLANKS, BLOWN, SHEETS, SLOTTED, TIN, SHEETS, BLOWN, DOORS, SLOTTED, PLANKS, SHEETS, SLOTTED],
	[DOORS, SLOTTED, SHEETS, PLANKS, BLOWN, TIN, SLOTTED, SHEETS, PLANKS, BLOWN, SLOTTED, SHEETS],
	[TIN, SLOTTED, PLANKS, SHEETS, BLOWN, DOORS, SHEETS, SLOTTED, BLOWN, PLANKS, SLOTTED, SHEETS],
]
## Painted on the gallery's side of them: [bay, decal, x in it, y, width], by
## floor and then side. On sheets, clear of any slot.
const WORDS: Array = [
	[[[0, "kings_heads_down", 0.76, 1.72, 1.3]], [[2, "kings_good_wood", 0.76, 1.75, 1.2]], [[7, "kings_heads_down", 2.24, 1.72, 1.3]], [[3, "kings_holes", 0.76, 1.7, 1.0]]],
	[[[7, "kings_good_wood", 0.76, 1.75, 1.2]], [[6, "kings_holes", 0.76, 1.7, 1.0]], [[9, "kings_heads_down", 0.76, 1.72, 1.3]], [[2, "kings_look_hole", 2.24, 1.72, 1.2]]],
]
const WOODS: Array[Color] = [
	Color(0.95, 1.0, 1.0), Color(0.8, 0.88, 0.92), Color(0.66, 0.78, 0.88), Color(0.56, 0.62, 0.66), Color(0.74, 0.88, 1.0),
]
## What doors were painted.
const PAINTS: Array[Color] = [Color(0.34, 0.46, 0.44), Color(0.56, 0.3, 0.22), Color(0.4, 0.44, 0.52), Color(0.62, 0.56, 0.36)]
const SPLINTERS := Color(1.0, 0.95, 0.85)

static var _hole: Mesh

var _rng := RandomNumberGenerator.new()
var _batch: MeshBatch
## What's up in this bay that a bullet could've gone through: [rect, z].
var _hit: Array = []


func _ready() -> void:
	for level in 2:
		for side in 4:
			_rng.seed = 5150 + level * 10 + side
			var root := Node3D.new()
			root.name = "Boards%d%s" % [level + 1, Megablock.SIDE_NAMES[side].capitalize()]
			root.transform = Megablock.side_frame(side) * _at(0.0, FirstFloor.FLOOR_Y + level * Megablock.FLOOR_HEIGHT, 0.0)
			add_child(root)
			_batch = MeshBatch.new()
			var row: Array = ROWS[(side + level * 2) % 4]
			for k in BAYS:
				_bay(-Megablock.ATRIUM_HALF + k * BAY, row[k])
				if k % TOGETHER == TOGETHER - 1:
					_batch.build(root, "Bays%d" % (k / TOGETHER), false)
			for entry: Array in WORDS[level][side]:
				var at := Vector3(-Megablock.ATRIUM_HALF + int(entry[0]) * BAY + float(entry[2]), entry[3], SHEET_Z + THICK / 2.0 + 0.007)
				MegablockKit.wall_decal(root, entry[1], at, RoomGrid.painted_size(entry[1], entry[4]))


func _bay(x: float, kind: String) -> void:
	_hit.clear()
	_scaffold(x)
	match kind:
		SHEETS:
			_sheets(x, 0.05, 2.46)
			_planks(x, 2.52, TALL - 0.06, 0.25)
		SLOTTED:
			_sheets(x, 0.05, SLOT.x)
			var sides := Vector2(_rng.randf_range(0.2, 0.5), _rng.randf_range(0.2, 0.5))
			_board(Rect2(x + 0.02, SLOT.x - 0.1, sides.x, SLOT.y - SLOT.x + 0.2), OUTER_Z, _wood())
			_board(Rect2(x + BAY - 0.02 - sides.y, SLOT.x - 0.1, sides.y, SLOT.y - SLOT.x + 0.2), OUTER_Z, _wood())
			_board(Rect2(x + 0.02, SLOT.y, BAY - 0.04, 0.96), SHEET_Z, _wood())
			_planks(x, 2.94, TALL - 0.06, 0.4)
			# The lid, propped open over it.
			var lid := Transform3D(Basis(Vector3.RIGHT, 1.05), Vector3(x + (sides.x + BAY - sides.y) / 2.0, SLOT.y + 0.08, OUTER_Z - 0.2))
			_batch.box(GrimeMaterials.timber(), Vector3(BAY - sides.x - sides.y - 0.1, SLOT.y - SLOT.x, THICK), lid, false, _wood())
		PLANKS:
			_planks(x, 0.06, TALL - 0.06, 0.1)
		DOORS:
			for k in 2:
				var paint := PAINTS[_rng.randi() % PAINTS.size()]
				var door := Rect2(x + 0.1 + k * 1.5, 0.06, 1.12, 2.16)
				_board(door, SHEET_Z + 0.004 * k, paint)
				# Its panels, and the hole the handle left.
				for panel: Rect2 in [Rect2(0.16, 0.2, 0.8, 0.7), Rect2(0.16, 1.1, 0.8, 0.85)]:
					for face: float in [-1.0, 1.0]:
						_batch.box(GrimeMaterials.timber(), Vector3(panel.size.x, panel.size.y, 0.008), _at(door.position.x + panel.get_center().x, door.position.y + panel.get_center().y, SHEET_Z + 0.004 * k + face * (THICK / 2.0 + 0.003)), false, paint.darkened(0.18))
				_board(Rect2(door.end.x + 0.03, 0.1, 0.32, _rng.randf_range(2.0, 2.5)), OUTER_Z, _wood())
			_tin(Rect2(x + 0.04, 2.28, BAY - 0.08, 0.62))
			_planks(x, 3.1, 3.32, 0.0)
		TIN:
			_tin(Rect2(x + 0.03, 0.05, BAY - 0.06, 1.5))
			_tin(Rect2(x + 0.06, 1.6, BAY - 0.12, 1.02))
			_planks(x, 2.7, TALL - 0.06, 0.3)
		BLOWN:
			_blown(x)
	_shoot_up(6 if kind == BLOWN else 4)


## A pole at each post and one across, clamped.
func _scaffold(x: float) -> void:
	var steel := FloorGrime.iron(Color(0.75, 0.72, 0.68))
	var dark := FloorGrime.iron(Color(0.36, 0.33, 0.31))
	for s: float in [0.14, BAY - 0.14]:
		_batch.cylinder(steel, 0.024, TALL, _at(x + s, TALL / 2.0, POLE_Z), false, false, 8)
	for y: float in [1.36, 2.49]:
		_batch.rod(steel, 0.024, Vector3(x, y, POLE_Z + 0.05), Vector3(x + BAY, y + _rng.randf_range(-0.03, 0.03), POLE_Z + 0.05))
		for s: float in [0.14, BAY - 0.14]:
			_batch.box(dark, Vector3(0.085, 0.075, 0.1), _at(x + s, y, POLE_Z + 0.028), false)


## Two sheets side by side with a crack between.
func _sheets(x: float, low: float, high: float) -> void:
	var crack := _rng.randf_range(0.03, 0.07)
	var middle := x + BAY / 2.0
	_board(Rect2(x + 0.02, low, BAY / 2.0 - 0.02 - crack / 2.0, high - low), SHEET_Z, _wood())
	_board(Rect2(middle + crack / 2.0, low + _rng.randf_range(0.0, 0.05), BAY / 2.0 - 0.02 - crack / 2.0, high - low - 0.05), SHEET_Z, _wood())
	# A batten over some of the cracks.
	if _rng.randf() < 0.75:
		_board(Rect2(middle - 0.06, low, 0.12, (high - low) * 0.55), OUTER_Z, _wood())


## Planks across, one over another, `missing` the share that aren't.
func _planks(x: float, low: float, high: float, missing: float) -> void:
	var y := low
	while y < high - 0.08:
		var tall := minf(_rng.randf_range(0.15, 0.24), high - y)
		# Never one missing low down, where somebody could fall out.
		if y < 1.3 or _rng.randf() >= missing:
			_board(Rect2(x - 0.03, y, BAY + 0.06 - _rng.randf() * 0.05, tall), OUTER_Z if _rng.randf() < 0.5 else SHEET_Z, _wood(), 0.008)
		y += tall + _rng.randf_range(0.01, 0.045)


## Planks with a hole shot through the middle of them, ends splintered. It's
## over people's heads, which is where you look up at the fight through, and
## what comes in by it goes over too.
func _blown(x: float) -> void:
	var middle := Vector2(x + _rng.randf_range(1.2, 1.8), _rng.randf_range(2.4, 2.55))
	var reach := Vector2(_rng.randf_range(0.65, 0.9), _rng.randf_range(0.44, 0.54))
	var y := 0.06
	while y < TALL - 0.14:
		var tall := minf(_rng.randf_range(0.15, 0.22), TALL - 0.06 - y)
		var off := absf(y + tall / 2.0 - middle.y) / reach.y
		var tint := _wood()
		var z := OUTER_Z if _rng.randf() < 0.5 else SHEET_Z
		if off >= 1.0:
			_board(Rect2(x - 0.02, y, BAY + 0.04, tall), z, tint, 0.008)
		else:
			var half := reach.x * sqrt(1.0 - off * off)
			for s: float in [-1.0, 1.0]:
				var end := middle.x + s * half * _rng.randf_range(0.75, 1.2)
				var outer := x - 0.02 if s < 0.0 else x + BAY + 0.02
				_board(Rect2(minf(outer, end), y, absf(end - outer), tall), z, tint)
				_splinter(end, y, tall, z, s, tint)
		y += tall + _rng.randf_range(0.012, 0.05)


## The broken end of a plank: teeth, and the clean wood showing.
func _splinter(x: float, y: float, tall: float, z: float, side: float, tint: Color) -> void:
	var teeth := _rng.randi_range(3, 6)
	var each := tall / teeth
	for k in teeth:
		var long := _rng.randf_range(0.01, 0.07) if _rng.randf() < 0.55 else _rng.randf_range(0.08, 0.2)
		var low := y + k * each
		var points := PackedVector2Array([Vector2(x + side * 0.01, low), Vector2(x - side * long, low + each * _rng.randf_range(0.2, 0.8)), Vector2(x + side * 0.01, low + each)])
		_batch.prism(GrimeMaterials.timber(), points, THICK * 0.8, _at(0.0, 0.0, z), false, tint.lerp(SPLINTERS, 0.35))


## Roofing tin. It's steel, and rounds say so.
func _tin(area: Rect2) -> void:
	_batch.box(GrimeMaterials.container_metal(Color(0.62, 0.52, 0.46)), Vector3(area.size.x, area.size.y, THICK), _at(area.get_center().x, area.get_center().y, SHEET_Z))
	_hit.append([area, SHEET_Z])


## One sheet, plank or door, nailed up not quite straight.
func _board(area: Rect2, z: float, tint: Color, lean := 0.004) -> void:
	# No two at quite the same depth, or they flicker where they lap.
	z += _rng.randf_range(-0.003, 0.003)
	var turn := Transform3D(Basis(Vector3.BACK, _rng.randf_range(-lean, lean)), Vector3(area.get_center().x, area.get_center().y, z))
	_batch.box(GrimeMaterials.timber(), Vector3(area.size.x, area.size.y, THICK), turn, true, tint)
	_hit.append([area, z])
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_batch.box(FurnitureKit.black_iron(), Vector3(0.016, 0.016, THICK + 0.006), turn * _at(s * (area.size.x / 2.0 - 0.05), t * (area.size.y / 2.0 - minf(0.05, area.size.y * 0.25)), 0.0), false)


## Bullet holes, each torn out on the gallery's side.
func _shoot_up(count: int) -> void:
	for k in count * 2:
		var entry: Array = _hit[_rng.randi() % _hit.size()]
		var area := (entry[0] as Rect2).grow(-0.05)
		if area.size.x < 0.1 or area.size.y < 0.05:
			continue
		var at := Vector3(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y), 0.0)
		for face: float in [-1.0, 1.0]:
			at.z = float(entry[1]) + face * (THICK / 2.0 + 0.005)
			_tear(_batch, Transform3D(Basis(Vector3.UP, 0.0 if face > 0.0 else PI), at), _rng.randf_range(0.016, 0.034), _rng)


## A hole in wood facing +Z: a ragged star of clean splinters, black inside.
static func _tear(batch: MeshBatch, xform: Transform3D, size: float, rng: RandomNumberGenerator) -> void:
	const POINTS := 11
	for ring: Array in [[GrimeMaterials.timber(), SPLINTERS, 1.0, 0.0], [MegablockKit.flat(Color(0.02, 0.018, 0.016)), Color.WHITE, 0.45, 0.002]]:
		var edge: Array[Vector3] = []
		for k in POINTS:
			var out := Vector2.from_angle(TAU * k / POINTS) * size * float(ring[2]) * (rng.randf_range(0.5, 1.6) if float(ring[2]) == 1.0 else 1.0)
			# Wood tears along the grain.
			edge.append(Vector3(out.x * 1.5, out.y * 0.8, ring[3]))
		for k in POINTS:
			batch.triangle(ring[0], Vector3(0.0, 0.0, ring[3]), edge[k], edge[(k + 1) % POINTS], xform, ring[1])


## One of those by itself, for a round that's just come through (FarFire).
static func hole() -> Mesh:
	if _hole == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var batch := MeshBatch.new()
		_tear(batch, Transform3D.IDENTITY, 0.036, rng)
		var holder := Node3D.new()
		_hole = batch.build(holder, "Hole", false).mesh
		holder.free()
	return _hole


func _wood() -> Color:
	return WOODS[_rng.randi() % WOODS.size()].darkened(_rng.randf_range(0.0, 0.2))


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

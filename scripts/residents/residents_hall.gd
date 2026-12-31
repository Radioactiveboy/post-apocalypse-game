class_name ResidentsHall
extends Node3D
## The members' meeting hall over the Residents' Association (集会所): tatami, a
## long low table with a cushion for everybody who still comes and several for
## those who don't, a platform with a lectern, the chairs of the Association
## along the wall and a corner that looks out over the alley. Up the stair in
## ResidentsCorner. In the shop's own space, like that one, with its floor at
## Residents.UPSTAIRS.
##
## Only drawn, and only lit, while the player's in the building: its windows
## are paper, so nobody outside can tell.
##
## For quests: seat(i) and SEATS are where members sit, lectern_point() is where
## somebody would stand to address them, and has_player() says whether the
## player's up here. What gets said is ResidentsMeeting's.

const UP := Residents.UPSTAIRS
const LEFT := -Shop.WIDTH / 2.0 + Shop.SIDE_WALL
const RIGHT := ResidentsCorner.INSIDE
const FRONT := Shop.FRONT_WALL
const BACK := Shop.DEPTH
const CEILING := UP + 3.55
const WELL := ResidentsCorner.WELL
## The matting, and the table on it.
const MATS := Rect2(-2.75, 1.9, 5.5, 3.72)
const TABLE := Rect2(-1.75, 3.3, 3.5, 0.86)
const TABLE_HIGH := 0.36
## The platform at the back.
const STAGE := Rect2(-2.3, 6.95, 4.2, BACK - 6.95)
const STAGE_HIGH := 0.17
## Cushions: where each is and which way whoever's on it faces (degrees). The
## first is the chair's, Hanada's, at the head of the table.
const SEATS: Array = [
	[Vector3(-2.2, 0.0, 3.73), 90.0],
	[Vector3(-0.95, 0.0, 4.84), 180.0], [Vector3(0.95, 0.0, 4.84), 180.0], [Vector3(0.15, 0.0, 2.62), 0.0],
	[Vector3(-1.05, 0.0, 2.62), 0.0], [Vector3(1.3, 0.0, 2.62), 0.0], [Vector3(0.0, 0.0, 4.84), 180.0], [Vector3(2.2, 0.0, 3.73), -90.0],
]
## What the hall, the stair and the back lobby are drawn on. The web gives a
## mesh eight lamps at most, and the street's would take them all from outside:
## none of those light this (see _keep_out).
const INDOORS := 1 << 13
## What's in the wall of past chairs, by its brass plate.
const CHAIRS: Array = [["E. ASHDOWN", "Resigned"], ["T. MORI", "Resigned"], ["C. PELLOW", "Fell"], ["R. IWATA", "\"Fell\""], ["K. HANADA", "Sorry"], ["", ""]]

var chalk: Label3D

var _lamps: Array[Light3D] = []
var _open := true
var _meeting := false
var _timber: Material
var _dark: Material
var _pale: Material
var _paint: Material
var _concrete: Material
var _bulb: StandardMaterial3D
var _rng := RandomNumberGenerator.new()
var _look := 0.0
## The lamps that aren't in here, on the web, and how far off they show now.
var _outside: Array[Light3D] = []
var _reach := 0.0


func _ready() -> void:
	_rng.seed = 1401
	_concrete = MegablockKit.old_concrete()
	_timber = BoozerKit.wood(Color(0.55, 0.4, 0.3), 0.75)
	_dark = BoozerKit.wood(Color(0.42, 0.31, 0.24), 0.85)
	_pale = BoozerKit.wood(Color(0.95, 0.76, 0.55), 0.7)
	_paint = ResidentsKit.aged(ResidentsKit.CELADON, 0.6)
	_bulb = MegablockKit.glow(Color(1.0, 0.68, 0.34), 2.4).duplicate()
	for part: Array in [["HallFloor", _build_floor], ["HallWalls", _build_walls], ["HallRoof", _build_roof], ["Rail", _build_rail], ["Table", _build_table], ["Stage", _build_stage], ["Nook", _build_nook], ["HallPapers", _build_papers]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0], not part[0] in ["HallPapers", "HallRoof"])
	_build_props()
	_build_lights()
	_build_spots()
	_keep_out.call_deferred()


## Puts everything indoors on a layer of its own, and stops every lamp in the
## block but the ones in here from lighting it.
func _keep_out() -> void:
	var office := get_parent() as Residents
	var inside: Array[Node] = [self]
	var lamps: Array[Light3D] = _lamps.duplicate()
	for part: String in ["Stair", "Lobby", "BackWay", "CornerPapers"]:
		inside.append(office.corner.get_node(part))
	for lamp: String in ["StairLight", "LobbyLight"]:
		lamps.append(office.corner.get_node(lamp) as Light3D)
	for part in inside:
		for mesh: Node in part.find_children("*", "GeometryInstance3D", true, false) + [part]:
			if mesh is GeometryInstance3D:
				(mesh as GeometryInstance3D).layers = INDOORS
	var level := office.get_parent().get_parent()
	var web := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	for light: Node in level.find_children("*", "Light3D", true, false):
		if light in lamps:
			continue
		(light as Light3D).light_cull_mask &= ~INDOORS
		if web and not light is DirectionalLight3D:
			_outside.append(light as Light3D)


## The web draws a set number of lamps at once (max_renderable_lights), walls or
## no walls, so the block outside can put out the ones in here. Nothing upstairs
## looks out through the paper windows, and the stair and back lobby only see the shop:
## the lamps too far off to show go out sooner while the player's in there.
func _dim_outside(at: Vector3) -> void:
	var reach := 0.0
	if has_player():
		reach = 11.0
	elif _inside(at) and at.y < UP and at.x > ResidentsCorner.INNER:
		reach = 14.0
	if is_equal_approx(reach, _reach):
		return
	_reach = reach
	for light in _outside:
		if not is_instance_valid(light) or not light.distance_fade_enabled:
			continue
		if not light.has_meta("residents_fade"):
			light.set_meta("residents_fade", Vector2(light.distance_fade_begin, light.distance_fade_length))
		var usual: Vector2 = light.get_meta("residents_fade")
		var near := reach > 0.0 and reach < usual.x
		light.distance_fade_begin = reach if near else usual.x
		light.distance_fade_length = 2.0 if near else usual.y


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.25
	visible = _near()
	if not _outside.is_empty():
		_dim_outside(_player_at())


## Where cushion `index` is, in the world.
func seat(index: int) -> Vector3:
	return to_global((SEATS[index][0] as Vector3) + Vector3.UP * (UP + 0.03))


## What somebody on cushion `index` looks at.
func seat_facing(index: int) -> Vector3:
	return seat(index) + global_basis * (Basis(Vector3.UP, deg_to_rad(SEATS[index][1])) * Vector3.BACK) * 1.2


## In front of the lectern, on the platform, facing the table.
func lectern_point() -> Vector3:
	return to_global(Vector3(-0.2, UP + STAGE_HIGH, 7.95))


## True while the player's up here, or most of the way up the stair.
func has_player() -> bool:
	var at := _player_at()
	return at.y > UP - 1.4 and at.y < CEILING and _inside(at)


func keep_hours(open: bool) -> void:
	_open = open
	_light()


## Brings up the lamps over the table, and the windows with them.
func set_meeting(on: bool) -> void:
	_meeting = on
	_light()


func _light() -> void:
	for lamp in _lamps:
		lamp.visible = _open and (_meeting or not lamp.has_meta("meeting"))
	_bulb.emission_energy_multiplier = 0.0 if not _open else 1.3 if _meeting else 0.3
	(get_parent() as Residents).corner.light_up(0.0 if not _open else 1.0 if _meeting else 0.35)


func _near() -> bool:
	return _inside(_player_at())


static func _inside(at: Vector3) -> bool:
	return at.x > LEFT - 0.5 and at.x < Residents.EDGE and at.z > -0.6 and at.z < BACK + 0.2


func _player_at() -> Vector3:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	return to_local(player.global_position) if player else Vector3.INF


# --- The room ------------------------------------------------------------------------

func _build_floor(batch: MeshBatch) -> void:
	# (Over the shop it's the shop that builds the slab.)
	var front := Vector2(FRONT, WELL.position.y)
	var back := Vector2(WELL.end.y, BACK)
	for span: Vector2 in [front, back]:
		batch.box_at(_concrete, Vector3(RIGHT - Shop.WIDTH / 2.0, 0.25, span.y - span.x), Vector3((RIGHT + Shop.WIDTH / 2.0) / 2.0, UP - 0.125, (span.x + span.y) / 2.0))
	# Boards, the long way, gone dark except where people walk.
	# (In two halves: a mesh only gets the nearest few lamps on the web.)
	const HALF := 2.75
	var corner := MeshBatch.new()
	var wide := 0.176
	var count := int((BACK - FRONT) / wide)
	wide = (BACK - FRONT) / count
	for j in count:
		var z := FRONT + (j + 0.5) * wide
		var x := LEFT
		while x < RIGHT - 0.01:
			var end := minf(x + _rng.randf_range(1.6, 3.2), RIGHT if x > HALF - 0.01 else HALF)
			if z > WELL.position.y and z < WELL.end.y:
				end = minf(end, WELL.position.x)
				if x >= WELL.position.x - 0.01:
					break
			var worn := z > 5.6 and z < 7.0 or x > 2.6
			(batch if x < HALF - 0.01 else corner).box(_timber if worn and _rng.randf() < 0.6 else _dark, Vector3(end - x - 0.006, 0.02, wide - 0.006), Transform3D(Basis(Vector3.RIGHT, _rng.randf_range(-0.012, 0.012)), Vector3((x + end) / 2.0, UP + 0.006, z)), false)
			x = end
	corner.build(self, "CornerFloor")
	# Mats, laid the lucky way round, with one that's been swapped for card.
	var step := Vector2(MATS.size.x / 6.0, MATS.size.y / 2.0)
	for i in 6:
		for j in 2:
			var at := Vector3(MATS.position.x + (i + 0.5) * step.x, UP + 0.012, MATS.position.y + (j + 0.5) * step.y)
			if i == 5 and j == 0:
				batch.box(ResidentsKit.aged(Color(0.33, 0.24, 0.14), 1.0), Vector3(step.x - 0.02, 0.03, step.y - 0.02), Transform3D(Basis(Vector3.UP, 0.02), at), false)
				continue
			ResidentsKit.tatami(batch, at, step - Vector2(0.012, 0.012), _rng.randf_range(0.72, 1.0))


func _build_walls(batch: MeshBatch) -> void:
	var cream := ResidentsKit.aged(Color(0.31, 0.27, 0.18), 0.9)
	var mid_x := (LEFT + RIGHT) / 2.0
	var mid_z := (FRONT + BACK) / 2.0
	for face: Array in [
		[Vector3(LEFT, UP, mid_z), PI / 2.0, BACK - FRONT], [Vector3(RIGHT, UP, mid_z), -PI / 2.0, BACK - FRONT],
		[Vector3(mid_x, UP, BACK), PI, RIGHT - LEFT], [Vector3(mid_x, UP, FRONT), 0.0, RIGHT - LEFT],
	]:
		var side := MeshBatch.new()
		var wall := Transform3D(Basis(Vector3.UP, face[1]), face[0])
		var wide: float = face[2]
		side.box(cream, Vector3(wide, CEILING - UP - 0.9, 0.02), wall * Transform3D(Basis.IDENTITY, Vector3(0.0, (CEILING - UP + 0.9) / 2.0, 0.01)), false)
		side.box(_dark, Vector3(wide, 0.9, 0.03), wall * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.015)), false)
		side.box(_timber, Vector3(wide, 0.08, 0.06), wall * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.92, 0.03)), false)
		side.box(_timber, Vector3(wide, 0.13, 0.07), wall * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.72, 0.035)), false)
		var posts := roundi(wide / 1.95)
		for i in posts + 1:
			side.box(_dark, Vector3(0.13, CEILING - UP, 0.085), wall * Transform3D(Basis.IDENTITY, Vector3(-wide / 2.0 + clampf(wide * i / posts, 0.065, wide - 0.065), (CEILING - UP) / 2.0, 0.043)), false)
		side.build(self, "Wall%d" % roundi(rad_to_deg(face[1])))
	# The same windows as outside, from in here.
	var paper := (get_parent() as Residents).corner.paper
	for window: Array in ResidentsCorner.WINDOWS:
		var street: bool = window[0] == ResidentsCorner.STREET
		var from: float = -float(window[2])
		var to: float = -float(window[1])
		var wall := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, FRONT + 0.04)) if street else Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(RIGHT - 0.04, 0.0, 0.0))
		# (Their X runs along +X on the front wall and along +Z on the alley's.)
		_shoji(batch, wall, Vector2(from, to), Vector2(window[3], window[4]), window[5], paper)
	# Down the well: plaster on the edge of the slab.
	batch.box_at(_dark, Vector3(0.03, 0.27, WELL.size.y), Vector3(WELL.position.x + 0.015, UP - 0.125, WELL.get_center().y), false)
	batch.box_at(_dark, Vector3(WELL.size.x, 0.27, 0.03), Vector3(WELL.get_center().x, UP - 0.125, WELL.position.y + 0.015), false)


func _shoji(batch: MeshBatch, wall: Transform3D, x: Vector2, y: Vector2, panes: int, sheet: Material) -> void:
	var wide := (x.y - x.x) / panes
	var tall := y.y - y.x
	var mid := Vector3((x.x + x.y) / 2.0, (y.x + y.y) / 2.0, 0.05)
	batch.box(sheet, Vector3(x.y - x.x, tall, 0.02), wall * Transform3D(Basis.IDENTITY, mid), false)
	for i in panes + 1:
		batch.box(_timber, Vector3(0.09 if i in [0, panes] else 0.05, tall + 0.05, 0.08), wall * Transform3D(Basis.IDENTITY, Vector3(x.x + i * wide, mid.y, 0.05)), false)
	for edge: float in [y.x, y.y]:
		batch.box(_timber, Vector3(x.y - x.x + 0.14, 0.09, 0.12), wall * Transform3D(Basis.IDENTITY, Vector3(mid.x, edge, 0.055)), false)
	var rows := maxi(roundi(tall / 0.32), 2)
	for j in range(1, rows):
		batch.box(_timber, Vector3(x.y - x.x, 0.018, 0.03), wall * Transform3D(Basis.IDENTITY, Vector3(mid.x, y.x + tall * j / rows, 0.058)), false)


## Boards between beams that were somebody's ship, and what's come through.
func _build_roof(batch: MeshBatch) -> void:
	var mid_x := (LEFT + RIGHT) / 2.0
	var mid_z := (FRONT + BACK) / 2.0
	batch.box_at(ResidentsKit.aged(Color(0.19, 0.15, 0.1), 0.95), Vector3(RIGHT - LEFT, 0.05, BACK - FRONT), Vector3(mid_x, CEILING + 0.025, mid_z))
	for i in 6:
		batch.box_at(_dark, Vector3(0.18, 0.24, BACK - FRONT), Vector3(lerpf(LEFT + 0.6, RIGHT - 0.6, i / 5.0), CEILING - 0.12, mid_z), false)
	for z: float in [2.45, 5.35]:
		batch.bevel_box(_timber, Vector3(RIGHT - LEFT, 0.28, 0.24), Transform3D(Basis.IDENTITY, Vector3(mid_x, CEILING - 0.38, z)), 0.03, false)
	# One board down.
	batch.box(_dark, Vector3(0.7, 0.02, 0.16), Transform3D(Basis(Vector3.BACK, -0.9), Vector3(-2.35, CEILING - 0.3, 6.3)), false)


func _build_rail(batch: MeshBatch) -> void:
	for run: Array in [[Vector3(WELL.position.x - 0.03, UP, WELL.position.y), Vector3(WELL.position.x - 0.03, UP, WELL.end.y)], [Vector3(WELL.position.x, UP, WELL.position.y - 0.03), Vector3(WELL.end.x, UP, WELL.position.y - 0.03)]]:
		var from: Vector3 = run[0]
		var to: Vector3 = run[1]
		var long := from.distance_to(to)
		var turn := Basis(Vector3.UP, 0.0 if absf(to.x - from.x) > 0.1 else PI / 2.0)
		var mid := (from + to) / 2.0
		batch.bevel_box(_timber, Vector3(long + 0.1, 0.07, 0.09), Transform3D(turn, mid + Vector3.UP * 0.98), 0.015, false)
		batch.box(_dark, Vector3(long, 0.05, 0.05), Transform3D(turn, mid + Vector3.UP * 0.12), false)
		var bars := roundi(long / 0.14)
		for i in bars + 1:
			batch.box(_dark, Vector3(0.028, 0.86, 0.028), Transform3D(Basis.IDENTITY, from.lerp(to, float(i) / bars) + Vector3.UP * 0.54), false)
		batch.add_solid(Vector3(long, 1.05, 0.07), Transform3D(turn, mid + Vector3.UP * 0.525))
		for end: Vector3 in [from, to]:
			batch.bevel_box(_timber, Vector3(0.12, 1.12, 0.12), Transform3D(Basis.IDENTITY, end + Vector3.UP * 0.56), 0.02, false)


# --- What's in it ----------------------------------------------------------------------

func _build_table(batch: MeshBatch) -> void:
	var c := TABLE.get_center()
	var top := UP + TABLE_HIGH
	batch.bevel_box(_timber, Vector3(TABLE.size.x, 0.055, TABLE.size.y), Transform3D(Basis.IDENTITY, Vector3(c.x, top, c.y)), 0.015, false)
	batch.box_at(_dark, Vector3(TABLE.size.x - 0.25, 0.07, TABLE.size.y - 0.2), Vector3(c.x, top - 0.06, c.y), false)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			batch.box_at(_dark, Vector3(0.09, TABLE_HIGH - 0.03, 0.09), Vector3(c.x + x * (TABLE.size.x / 2.0 - 0.16), UP + (TABLE_HIGH - 0.03) / 2.0, c.y + z * (TABLE.size.y / 2.0 - 0.13)), false)
	batch.add_solid(Vector3(TABLE.size.x, TABLE_HIGH + 0.05, TABLE.size.y), Transform3D(Basis.IDENTITY, Vector3(c.x, UP + TABLE_HIGH / 2.0, c.y)))
	# Cushions, and a good one for the chair.
	for i in SEATS.size():
		var at: Vector3 = SEATS[i][0]
		var tone: Color = Color(0.4, 0.27, 0.07) if i == 0 else [Color(0.32, 0.08, 0.055), Color(0.09, 0.15, 0.23), Color(0.12, 0.19, 0.14)][i % 3]
		batch.bevel_box(FurnitureKit.cloth(tone), Vector3(0.54, 0.07 if i else 0.11, 0.54), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12)), at + Vector3(0.0, UP + 0.07, 0.0)), 0.03, false)
	# Cups at the places people sit, a pot, the biscuits, and paper.
	top += 0.03
	var glaze := MegablockKit.flat(Color(0.16, 0.24, 0.17), 0.25)
	var iron := FurnitureKit.black_iron()
	for x: Vector3 in [Vector3(-1.5, 0.0, 3.6), Vector3(-0.75, 0.0, 3.98), Vector3(1.15, 0.0, 3.96), Vector3(0.35, 0.0, 3.46)]:
		batch.lathe(glaze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.034, 0.03), Vector2(0.036, 0.06), Vector2(0.031, 0.06), Vector2(0.03, 0.045), Vector2(0.0, 0.045)]), Transform3D(Basis.IDENTITY, Vector3(x.x, top, x.z)), 14)
	batch.lathe(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.105, 0.05), Vector2(0.092, 0.11), Vector2(0.035, 0.13), Vector2(0.014, 0.145), Vector2(0.0, 0.15)]), Transform3D(Basis.IDENTITY, Vector3(0.0, top, 3.72)))
	batch.rod(iron, 0.012, Vector3(-0.08, top + 0.06, 3.72), Vector3(-0.16, top + 0.11, 3.72))
	# The biscuit tin, which is also the maintenance fund.
	batch.bevel_box(FurnitureKit.paint(Color(0.36, 0.1, 0.07)), Vector3(0.24, 0.11, 0.17), Transform3D(Basis(Vector3.UP, 0.25), Vector3(0.78, top + 0.055, 3.76)), 0.012, false)
	batch.box(BoozerKit.brass(), Vector3(0.245, 0.012, 0.175), Transform3D(Basis(Vector3.UP, 0.25), Vector3(0.78, top + 0.095, 3.76)), false)
	for i in 7:
		var at := Vector3(_rng.randf_range(-1.5, 1.5), top + 0.004 + i * 0.001, _rng.randf_range(3.45, 4.0))
		batch.quad_from_sheet(ResidentsKit.sheet(), Vector2(0.19, 0.27), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6) + (PI if i % 2 else 0.0)) * Basis(Vector3.RIGHT, -PI / 2.0), at), ResidentsKit.uv("notice", i))
	# The minutes: this year's, on top of the others.
	ResidentsKit.pile(batch, Vector3(-1.05, top, 3.52), 0.16, _rng, Vector2(0.21, 0.28))
	# The bell, for order. It's never been needed; they talk one at a time.
	batch.lathe(BoozerKit.brass(), PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.058, 0.02), Vector2(0.035, 0.04), Vector2(0.01, 0.047), Vector2(0.01, 0.06), Vector2(0.0, 0.062)]), Transform3D(Basis.IDENTITY, Vector3(-1.55, top, 3.9)))


func _build_stage(batch: MeshBatch) -> void:
	var c := STAGE.get_center()
	batch.bevel_box(_timber, Vector3(STAGE.size.x, STAGE_HIGH, STAGE.size.y), Transform3D(Basis.IDENTITY, Vector3(c.x, UP + STAGE_HIGH / 2.0, c.y)), 0.015)
	batch.bevel_box(_pale, Vector3(STAGE.size.x + 0.02, 0.05, 0.08), Transform3D(Basis.IDENTITY, Vector3(c.x, UP + STAGE_HIGH - 0.015, STAGE.position.y)), 0.012, false)
	# A lectern somebody's cut down for Hanada.
	var at := Vector3(-0.2, UP + STAGE_HIGH, 7.4)
	batch.bevel_box(_dark, Vector3(0.5, 0.92, 0.36), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.46, 0.0)), 0.02)
	batch.bevel_box(_timber, Vector3(0.62, 0.05, 0.48), Transform3D(Basis(Vector3.RIGHT, -0.24), at + Vector3(0.0, 0.98, 0.0)), 0.015, false)
	batch.quad_from_sheet(ResidentsKit.sheet(0.15), Vector2(0.34, 0.34), Transform3D(Basis(Vector3.UP, PI), at + Vector3(0.0, 0.52, -0.184)), ResidentsKit.uv("kind", 0))
	# The microphone. It isn't plugged in; there's a plug, but no socket.
	batch.rod(FurnitureKit.black_iron(), 0.01, at + Vector3(0.16, 0.98, 0.08), at + Vector3(0.1, 1.24, -0.04))
	batch.cylinder(FurnitureKit.steel(), 0.026, 0.09, Transform3D(Basis(Vector3.RIGHT, -1.1), at + Vector3(0.1, 1.27, -0.06)))
	# The banner along the back, over the board.
	var cloth := FurnitureKit.cloth(Color(0.27, 0.065, 0.045))
	batch.box_at(cloth, Vector3(4.3, 0.62, 0.02), Vector3(c.x, UP + 2.38, BACK - 0.115), false)
	batch.box_at(FurnitureKit.cloth(Color(0.5, 0.38, 0.14)), Vector3(4.3, 0.03, 0.024), Vector3(c.x, UP + 2.1, BACK - 0.115), false)
	batch.rod(_pale, 0.022, Vector3(c.x - 2.25, UP + 2.7, BACK - 0.12), Vector3(c.x + 2.25, UP + 2.7, BACK - 0.12), true)
	# A blackboard with today's business on it.
	batch.bevel_box(_timber, Vector3(2.5, 1.12, 0.05), Transform3D(Basis.IDENTITY, Vector3(c.x + 0.1, UP + 1.5, BACK - 0.115)), 0.015, false)
	batch.box_at(ResidentsKit.aged(Color(0.05, 0.085, 0.07), 0.95), Vector3(2.38, 1.0, 0.056), Vector3(c.x + 0.1, UP + 1.5, BACK - 0.115), false)
	batch.box_at(_timber, Vector3(2.4, 0.03, 0.09), Vector3(c.x + 0.1, UP + 0.95, BACK - 0.16), false)


## The corner over the alley, and what's along the walls.
func _build_nook(batch: MeshBatch) -> void:
	FurnitureKit.rug(self, Vector3(5.0, UP + 0.02, 1.7), Vector2(1.7, 1.5), 90.0, Color(0.28, 0.1, 0.07), Color(0.42, 0.33, 0.17))
	# The ballot box: padlocked, and full since the last time.
	var box := Vector3(2.35, UP, 8.0)
	batch.bevel_box(_timber, Vector3(0.62, 0.72, 0.5), Transform3D(Basis.IDENTITY, box + Vector3(0.0, 0.36, 0.0)), 0.015)
	batch.bevel_box(ResidentsKit.aged(Color(0.36, 0.09, 0.055), 0.5), Vector3(0.44, 0.44, 0.38), Transform3D(Basis(Vector3.UP, 0.08), box + Vector3(0.0, 0.94, 0.0)), 0.015, false)
	batch.box(MegablockKit.flat(Color(0.01, 0.01, 0.01)), Vector3(0.24, 0.006, 0.022), Transform3D(Basis(Vector3.UP, 0.08), box + Vector3(0.0, 1.162, 0.0)), false)
	batch.box(BoozerKit.brass(), Vector3(0.07, 0.08, 0.03), Transform3D(Basis(Vector3.UP, 0.08), box + Vector3(-0.02, 1.02, -0.2)), false)
	for i in 5:
		batch.box(ResidentsKit.paper(), Vector3(0.1, 0.004, 0.14), Transform3D(Basis(Vector3.UP, _rng.randf() * 3.0) * Basis(Vector3.RIGHT, 0.5 if i == 0 else 0.0), box + Vector3(_rng.randf_range(-0.05, 0.05), 1.17 + i * 0.005, _rng.randf_range(-0.05, 0.05))), false, ResidentsKit.PAPER_EDGE * 1.2)
	# The past chairs, in frames. There's one ready for the next.
	for i in CHAIRS.size():
		var at := Vector3(LEFT + 0.05, UP + 1.95, 2.35 + i * 0.58)
		batch.bevel_box(_timber, Vector3(0.04, 0.62, 0.48), Transform3D(Basis(Vector3.RIGHT, _rng.randf_range(-0.03, 0.03)), at), 0.012, false)
		batch.box_at(ResidentsKit.aged(Color(0.3, 0.26, 0.18), 0.6), Vector3(0.045, 0.52, 0.38), at, false)
		if i < CHAIRS.size() - 1:
			# Painted by the same hand every time, from the shoulders up.
			var skin := MegablockKit.flat([Color(0.33, 0.22, 0.15), Color(0.36, 0.26, 0.18), Color(0.28, 0.18, 0.12), Color(0.35, 0.25, 0.17), Color(0.36, 0.27, 0.2)][i], 0.9)
			var hair := MegablockKit.flat([Color(0.06, 0.05, 0.04), Color(0.2, 0.18, 0.16), Color(0.14, 0.07, 0.03), Color(0.05, 0.04, 0.04), Color(0.4, 0.4, 0.42)][i], 0.95)
			var face := Basis(Vector3.BACK, -PI / 2.0)
			batch.cylinder(MegablockKit.flat([Color(0.08, 0.1, 0.14), Color(0.13, 0.08, 0.06), Color(0.09, 0.12, 0.1), Color(0.1, 0.09, 0.12), Color(0.2, 0.1, 0.15)][i], 0.95), 0.14, 0.004, Transform3D(face, at + Vector3(0.023, -0.18, 0.0)), true, false, 18)
			batch.cylinder(hair, 0.095, 0.004, Transform3D(face, at + Vector3(0.0235, 0.055, 0.0)), true, false, 18)
			batch.cylinder(skin, 0.078, 0.004, Transform3D(face, at + Vector3(0.0255, 0.025, 0.0)), true, false, 18)
		batch.box_at(BoozerKit.brass(), Vector3(0.01, 0.075, 0.3), at + Vector3(0.0, -0.4, 0.0), false)
	# A shelf for the gods, over the stair's end, and their cup.
	var shrine := Vector3(5.1, UP + 2.1, BACK - 0.24)
	batch.bevel_box(_pale, Vector3(1.1, 0.04, 0.36), Transform3D(Basis.IDENTITY, shrine), 0.01, false)
	batch.box(_pale, Vector3(0.36, 0.26, 0.18), Transform3D(Basis.IDENTITY, shrine + Vector3(0.0, 0.15, 0.03)), false)
	batch.prism(_timber, PackedVector2Array([Vector2(-0.27, 0.0), Vector2(0.27, 0.0), Vector2(0.0, 0.17)]), 0.3, Transform3D(Basis.IDENTITY, shrine + Vector3(0.0, 0.28, 0.02)), false)
	batch.rod(BoozerKit.wood(Color(0.9, 0.75, 0.4)), 0.02, shrine + Vector3(-0.5, 0.5, -0.12), shrine + Vector3(0.5, 0.5, -0.12), true)
	for i in 4:
		var x := -0.36 + i * 0.24
		batch.prism(ResidentsKit.paper(), PackedVector2Array([Vector2(-0.03, 0.0), Vector2(0.03, 0.0), Vector2(0.05, -0.1), Vector2(0.01, -0.1), Vector2(0.035, -0.2), Vector2(-0.025, -0.2), Vector2(-0.005, -0.1), Vector2(-0.045, -0.1)]), 0.003, Transform3D(Basis.IDENTITY, shrine + Vector3(x, 0.48, -0.12)), false, Color(0.5, 0.47, 0.38))
	# Placards from the last march, all the way to the lifts and back.
	for i in 3:
		var lean := Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, [-0.1, 0.06, 0.16][i])
		var at := Vector3(3.0 + i * 0.32, UP, BACK - 0.36)
		batch.box(_pale, Vector3(0.035, 1.5, 0.025), Transform3D(lean, at + lean * Vector3(0.0, 0.75, 0.0)), false)
		batch.box(ResidentsKit.aged([Color(0.4, 0.36, 0.26), Color(0.36, 0.1, 0.06), Color(0.42, 0.38, 0.26)][i], 0.95), Vector3(0.5, 0.4, 0.02), Transform3D(lean, at + lean * Vector3(0.0, 1.38, -0.025)), false)


func _build_papers(batch: MeshBatch) -> void:
	var left := LEFT + 0.034
	ResidentsKit.pin(batch, "poster", 3, Vector3(left, UP + 1.8, 6.35), 90.0, 0.62, 0.02)
	ResidentsKit.pin(batch, "scroll", 0, Vector3(left, UP + 1.75, 7.15), 90.0, 0.36)
	ResidentsKit.pin(batch, "poster", 1, Vector3(left, UP + 1.8, 1.25), 90.0, 0.58, -0.02)
	# The noticeboard at the top of the stair.
	var at := Vector3(RIGHT - 0.06, UP + 1.65, 7.75)
	batch.bevel_box(_timber, Vector3(0.05, 0.95, 1.2), Transform3D(Basis.IDENTITY, at), 0.012, false)
	batch.box_at(ResidentsKit.aged(Color(0.27, 0.17, 0.09), 1.0), Vector3(0.055, 0.85, 1.1), at, false)
	for i in 6:
		ResidentsKit.pin(batch, "notice", [6, 0, 3, 5, 1, 7][i], at + Vector3(-0.031 - (i % 2) * 0.003, 0.2 - (i / 3) * 0.4, -0.36 + (i % 3) * 0.36), -90.0, 0.25, _rng.randf_range(-0.09, 0.09))
	for i in 4:
		ResidentsKit.pin(batch, "missing", [1, 4, 6, 2][i], Vector3(2.05 + i * 0.34, UP + 1.75 + (i % 2) * 0.06, FRONT + 0.034), 0.0, 0.27, _rng.randf_range(-0.05, 0.05))


func _build_props() -> void:
	var heads := Color(0.76, 0.66, 0.42)
	for i in 7:
		ResidentsKit.lettering(self, "幸町住民集会所"[i], Vector3(STAGE.get_center().x + 1.8 - i * 0.6, UP + 2.42, BACK - 0.13), 180.0, 0.42, heads)
	chalk = ResidentsKit.lettering(self, "", Vector3(STAGE.get_center().x + 0.1, UP + 1.5, BACK - 0.147), 180.0, 0.105, Color(0.68, 0.67, 0.6), true, true)
	chalk.name = "Agenda"
	for i in CHAIRS.size():
		var at := Vector3(LEFT + 0.058, UP + 1.55, 2.35 + i * 0.58)
		ResidentsKit.lettering(self, CHAIRS[i][0], at + Vector3(0.0, 0.015, 0.0), 90.0, 0.034, ResidentsKit.INK)
		ResidentsKit.lettering(self, CHAIRS[i][1], at + Vector3(0.0, -0.02, 0.0), 90.0, 0.024, ResidentsKit.INK, true)
	var words: Array[String] = ["家賃\nNO", "LIFTS\nNOW", "PLEASE"]
	for i in 3:
		var lean := Basis(Vector3.RIGHT, -0.16) * Basis(Vector3.BACK, [-0.1, 0.06, 0.16][i])
		var placard := ResidentsKit.lettering(self, words[i], Vector3(3.0 + i * 0.32, UP, BACK - 0.36) + lean * Vector3(0.0, 1.38, -0.037), 0.0, 0.15, ResidentsKit.INK if i != 1 else Color(0.62, 0.55, 0.4), true)
		placard.basis = lean * Basis(Vector3.UP, PI)
	ResidentsKit.lettering(self, "投票箱", Vector3(2.35, UP + 0.9, 7.8), 184.0, 0.1, Color(0.7, 0.6, 0.36))
	# Along the wall and in the corners.
	GrimeKit.model(self, "drawer_cabinet", Vector3(LEFT + 0.36, UP, 7.75), 90.0, 0.9)
	GrimeKit.model(self, "barrel_stove", Vector3(LEFT + 0.75, UP, 1.05), 40.0)
	GrimeKit.model(self, "vintage_electric_kettle", Vector3(LEFT + 0.72, UP + 0.86, 1.05), 200.0, 1.0, false)
	GrimeKit.model(self, "sofa_02", Vector3(5.62, UP, 1.75), -90.0, 0.95)
	GrimeKit.model(self, "small_wooden_table_01", Vector3(4.6, UP, 1.75), 90.0, 0.85)
	GrimeKit.model(self, "Television_01", Vector3(4.6, UP + 0.45, 1.9), 100.0, 0.7, false)
	GrimeKit.model(self, "potted_plant_04", Vector3(5.75, UP, 0.75), 30.0, 2.2, false)
	GrimeKit.model(self, "Megaphone_01", Vector3(2.28, UP + 1.18, 8.2), 150.0, 1.0, false)
	GrimeKit.model(self, "wall_clock", Vector3(0.0, UP + 3.02, BACK - 0.05), 180.0, 1.0, false)
	# Chairs for the turnout they used to get.
	for i in 4:
		GrimeKit.model(self, "SchoolChair_01", Vector3(-0.1 + i * 0.72, UP, 0.85), 180.0 + _rng.randf_range(-7.0, 7.0), 0.95)
	GrimeKit.model(self, "SchoolChair_01", Vector3(3.3, UP, 5.9), 300.0, 0.95)
	for i in 3:
		GrimeKit.model(self, "folding_wooden_stool", Vector3(-1.05, UP + i * 0.17, 0.9), 12.0 + i * 25.0, 0.9, i == 0)
	GrimeKit.model(self, "cardboard_box_01", Vector3(3.55, UP, 0.8), 15.0)
	GrimeKit.model(self, "wooden_bucket_01", Vector3(-2.35, UP + 0.012, 6.35), 0.0, 1.0, false)
	GrimeKit.model(self, "modified_thermos", Vector3(-0.35, UP + TABLE_HIGH + 0.03, 3.95), 60.0, 0.9, false)
	FurnitureKit.ceiling_fan(self, Vector3(-1.2, CEILING - 0.52, 5.9), 0.12)
	for stain: Array in [
		["water_mould", Vector3(LEFT + 0.036, UP + 2.9, 6.6), Vector2(2.4, 1.1), 90.0], ["leak", Vector3(-2.6, UP + 1.9, BACK - 0.036), Vector2(1.2, 2.4), 180.0],
		["leak", Vector3(4.2, UP + 2.2, BACK - 0.036), Vector2(1.4, 2.2), 180.0], ["water_mould", Vector3(2.6, UP + 3.0, FRONT + 0.036), Vector2(2.2, 0.9), 0.0],
		["dirt", Vector3(LEFT + 0.036, UP + 0.45, 4.0), Vector2(4.0, 0.85), 90.0], ["rust_streak", Vector3(3.6, UP + 1.7, FRONT + 0.036), Vector2(0.9, 1.8), 0.0],
	]:
		MegablockKit.wall_decal(self, stain[0], stain[1], stain[2], stain[3])
	for stain: Array in [["dirt", Vector3(3.2, UP + 0.03, 6.6), Vector3(2.4, 0.0, 1.6)], ["dirt", Vector3(0.0, UP + 0.05, 5.2), Vector3(4.6, 0.0, 1.2)], ["puddle", Vector3(-2.35, UP + 0.03, 6.4), Vector3(1.1, 0.0, 0.8)], ["oil", Vector3(-1.9, UP + 0.05, 2.5), Vector3(1.2, 0.0, 0.9)], ["dirt", Vector3(-2.7, UP + 0.03, 1.1), Vector3(1.8, 0.0, 1.3)]]:
		MegablockKit.decal(self, stain[0], stain[1], stain[2])
	MegablockKit.litter(self, Vector3(3.0, UP + 0.025, 1.6), 0.9, 12, 1403)
	MegablockKit.litter(self, Vector3(-0.5, UP + 0.025, 6.4), 1.2, 10, 1404)


func _build_lights() -> void:
	# Two big paper lamps over the table. There were three.
	for i in 2:
		var at := Vector3(-0.95 + i * 1.9, UP + 1.95, 3.73)
		var shade := MeshBatch.new()
		shade.rod(FurnitureKit.black_iron(), 0.008, at + Vector3(0.0, 0.3, 0.0), Vector3(at.x, CEILING, at.z))
		var rings := PackedVector2Array()
		for k in 15:
			var t := k / 14.0
			rings.append(Vector2(maxf(0.36 * sin(PI * lerpf(0.09, 0.91, t)), 0.05) * (1.0 if k % 2 else 0.965), lerpf(-0.25, 0.25, t)))
		shade.lathe(_bulb, rings, Transform3D(Basis.IDENTITY, at), 24)
		var mesh := shade.build(self, "PaperLamp", false)
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp := _lamp("TableLight", at - Vector3(0.0, 0.35, 0.0), Color(1.0, 0.66, 0.34), 1.7, 5.0)
		lamp.set_meta("meeting", true)
	_lamp("NookLight", Vector3(4.9, UP + 2.1, 1.7), Color(1.0, 0.6, 0.3), 2.6, 5.5)
	_lamp("HallLight", Vector3(-1.6, UP + 2.4, 5.7), Color(1.0, 0.76, 0.46), 1.6, 8.0)
	_lamp("StageLight", Vector3(-0.2, UP + 2.55, 7.0), Color(1.0, 0.72, 0.4), 1.7, 5.0)
	var tube := GrimeKit.strip_light(self, Vector3(4.9, CEILING - 0.3, 7.6), 0.0, true, Color(0.85, 0.95, 0.68))
	for light: Node in tube.find_children("*", "Light3D", true, false):
		_lamps.append(light as Light3D)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15
	add_child(light)
	_lamps.append(light)
	return light


func _build_spots() -> void:
	var office := get_parent() as Residents
	office._spot("Minutes", Vector3(STAGE.get_center().x + 0.1, UP + STAGE_HIGH, 7.95), "Read", "Minutes and agenda", Vector3(2.4, 2.0, 1.6), Vector3(0.0, 1.4, 0.35), func(player: Node) -> void: ResidentsPapersScreen.open_for(player, "minutes"))
	office._spot("BallotBox", Vector3(2.4, UP, 7.5), "Try", "Ballot box", Vector3(0.9, 2.0, 1.2), Vector3(0.0, 1.25, 0.4), func(player: Node) -> void: player.emit_signal("message", "Padlocked, and so full that the last few papers are sat on top. All of them say Hanada. One says Sorry, Kiku."))
	office._spot("PastChairs", Vector3(LEFT + 0.6, UP, 4.1), "Look at", "Past chairs", Vector3(1.0, 2.0, 2.4), Vector3(-0.5, 1.95, 0.0), func(player: Node) -> void: player.emit_signal("message", "Five chairs of the Association, all painted by somebody who could only do one face. Two resigned. Two fell. The sixth frame's empty, and it's been dusted."))

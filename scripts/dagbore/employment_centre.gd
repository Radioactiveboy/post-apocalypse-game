class_name EmploymentCentre
extends Node3D
## The Dagbore Employment Centre: Dagbore Industries' labour office, a double
## unit in the middle of the west concourse, opposite the memorial. Built like
## a Shop (the node on the front line, centred, concourse toward -Z, the room
## running back to +Z) but two slots wide and taller inside.
##
## Outside: dark cladding with the bronze bull on its turning cog, the name in
## bronze letters, a ticker over the doors, and posters either side of them.
## Inside, from the doors: three job lines, railed off, up to three glass
## windows (Corvin Thrale is at the middle one, NpcCast post "jobs"; the queue
## stands at the others); sign-up terminals and the vacancies board down the
## left wall (+X); two noticeboards down the right (-X); and a worn-out cutter
## head on a plinth in the window.
##
## Past the noticeboards, through the end of the counter, a way out the back
## (WAY_THROUGH) crosses the service corridor to the company outlet, in the
## back room right behind (CompanyOutlet).
##
## Terminals open EnrolmentTerminal, noticeboards open NoticeboardScreen, and
## what they show is all in DagboreLabour. It stays open through curfew: the
## night shift signs on then.

## The side and the two slots it takes (Megablock skips the shops there).
const SIDE := 3
const SLOTS: Array[int] = [3, 4]
const WIDTH := Shop.WIDTH * 2.0
const HALF := WIDTH / 2.0
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const ROOM_HEIGHT := 6.2
const DOOR_HALF := 1.7
const DOOR_HEIGHT := 3.2
const WINDOWS: Array[Vector2] = [Vector2(-6.9, -2.9), Vector2(2.9, 6.9)]
const WINDOW_Y := Vector2(0.7, 3.2)
## The cladding over the shop row's wall. It starts below the lowest of the
## concourse's posters (Megablock._posters), so they end up behind it.
const CLADDING_Y := Vector2(3.45, 9.5)
const CLADDING_OUT := 0.24
const COUNTER_Z := 6.0
const COUNTER_TOP := 1.1
const GLASS_TOP := 2.65
## The deep steel head over the glass.
const HEAD_HEIGHT := 0.6
## The windows, in the order they're numbered: left to right as you walk in.
const DESKS: Array = [[4.8, "1", "PAY & DOCKAGE"], [0.0, "2", "NEW HANDS"], [-4.8, "3", "INJURY & LOSS"]]
const LANE_COLORS: Array[Color] = [Color(0.72, 0.52, 0.16), Color(0.78, 0.30, 0.10), Color(0.30, 0.46, 0.44)]
const STEEL := Color(0.31, 0.30, 0.285)
const LETTERS := Color(1.0, 0.78, 0.45)
const TICKER := "NOW HIRING  ·  ALL LINES  ·  ALL SHIFTS  ·  NO EXPERIENCE NECESSARY  ·  NO QUESTIONS ENCOURAGED  ·  DAY CHITS ARE WITHDRAWN: ENROL TODAY  ·  THE FIRE OF INDUSTRY WAITS FOR NO MAN  ·  "
## How much of the 5.2 m board the words may fill (m), and how tall they are.
const TICKER_WIDTH := 4.9
const TICKER_HEIGHT := 0.24
const TICKER_RATE := 7.0
## Beyond this from the camera the signs stop moving (m).
const LIVE_DISTANCE := 32.0
const LETTER_HEIGHT := 0.86
const TERMINAL_SCALE := 1.12
## The clerk stands on a step, to look down on people.
const CLERK_STEP := 0.18
## The way through to the back, along X, between the counter's end and the wall.
const WAY_THROUGH := Vector2(-7.7, -6.2)
const WAY_HEIGHT := 2.6
const WAY_COLOR := Color(1.0, 0.62, 0.26)
## Where the guard stands: out from the window, to the left of the doors.
const GUARD_AT := Vector3(3.6, 0.0, -1.7)
## Block capitals as pen strokes in a unit square, for the name outside.
const STROKES := {
	"A": [[Vector2(0, 0), Vector2(0, 0.75), Vector2(0.25, 1), Vector2(0.75, 1), Vector2(1, 0.75), Vector2(1, 0)], [Vector2(0, 0.42), Vector2(1, 0.42)]],
	"B": [[Vector2(0, 0), Vector2(0, 1), Vector2(0.82, 1), Vector2(0.96, 0.8), Vector2(0.86, 0.53), Vector2(0, 0.53)], [Vector2(0.86, 0.53), Vector2(1, 0.3), Vector2(0.85, 0), Vector2(0, 0)]],
	"C": [[Vector2(1, 1), Vector2(0.2, 1), Vector2(0, 0.8), Vector2(0, 0.2), Vector2(0.2, 0), Vector2(1, 0)]],
	"D": [[Vector2(0, 0), Vector2(0, 1), Vector2(0.7, 1), Vector2(1, 0.72), Vector2(1, 0.28), Vector2(0.7, 0), Vector2(0, 0)]],
	"E": [[Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)], [Vector2(0, 0.5), Vector2(0.8, 0.5)]],
	"G": [[Vector2(1, 1), Vector2(0.2, 1), Vector2(0, 0.8), Vector2(0, 0.2), Vector2(0.2, 0), Vector2(1, 0), Vector2(1, 0.46), Vector2(0.55, 0.46)]],
	"I": [[Vector2(0.5, 0), Vector2(0.5, 1)]],
	"L": [[Vector2(0, 1), Vector2(0, 0), Vector2(1, 0)]],
	"M": [[Vector2(0, 0), Vector2(0, 1), Vector2(0.5, 0.45), Vector2(1, 1), Vector2(1, 0)]],
	"N": [[Vector2(0, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1)]],
	"O": [[Vector2(0.2, 0), Vector2(0, 0.2), Vector2(0, 0.8), Vector2(0.2, 1), Vector2(0.8, 1), Vector2(1, 0.8), Vector2(1, 0.2), Vector2(0.8, 0), Vector2(0.2, 0)]],
	"P": [[Vector2(0, 0), Vector2(0, 1), Vector2(0.85, 1), Vector2(1, 0.85), Vector2(1, 0.58), Vector2(0.85, 0.43), Vector2(0, 0.43)]],
	"R": [[Vector2(0, 0), Vector2(0, 1), Vector2(0.85, 1), Vector2(1, 0.85), Vector2(1, 0.6), Vector2(0.85, 0.45), Vector2(0, 0.45)], [Vector2(0.5, 0.45), Vector2(1, 0)]],
	"S": [[Vector2(1, 1), Vector2(0.15, 1), Vector2(0, 0.85), Vector2(0, 0.65), Vector2(0.15, 0.5), Vector2(0.85, 0.5), Vector2(1, 0.35), Vector2(1, 0.15), Vector2(0.85, 0), Vector2(0, 0)]],
	"T": [[Vector2(0, 1), Vector2(1, 1)], [Vector2(0.5, 1), Vector2(0.5, 0)]],
	"U": [[Vector2(0, 1), Vector2(0, 0.2), Vector2(0.2, 0), Vector2(0.8, 0), Vector2(1, 0.2), Vector2(1, 1)]],
	"Y": [[Vector2(0, 1), Vector2(0.5, 0.5), Vector2(1, 1)], [Vector2(0.5, 0.5), Vector2(0.5, 0)]],
}
const POSTERS := "res://assets/dagbore/poster_%s.jpg"

@export var frontage_height := Megablock.CEILING

var _concrete: Material
var _clad: Material
var _dark: Material
var _ticker: Label3D
var _ticker_at := 0.0
var _ticker_from := -1
var _serving: Label3D
var _served := 4117
var _next_call := 9.0
var _counts: Label3D
var _vacancies: Array[int] = []
var _next_count := 4.0
var _chime: AudioStreamPlayer3D


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot in SLOTS


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOTS[0] + 1.0)


## True for a spot on the shop row's wall or doorstep that has to be left
## clear of rubbish and graffiti.
static func covers(side: int, x: float) -> bool:
	return side == SIDE and absf(x - center_x()) < HALF + 0.6


func _ready() -> void:
	_concrete = MegablockKit.old_concrete()
	_clad = MegablockKit.metal_panel(STEEL)
	_dark = MegablockKit.flat(Color(0.075, 0.07, 0.066), 0.45, 0.3)
	for entry in DagboreLabour.LINES:
		_vacancies.append(entry["vacancies"])
	_build_shell()
	_build_front_wall()
	_build_cladding()
	_build_name()
	_build_floor()
	_build_counter()
	_build_back_office()
	_build_lines()
	_build_vacancies()
	_build_terminals()
	_build_noticeboards()
	_build_cutter()
	_build_waiting()
	_build_way_through()
	_build_outlet()
	_build_lights()
	_place_people()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > LIVE_DISTANCE:
		return
	_ticker_at = fmod(_ticker_at + delta * TICKER_RATE, TICKER.length())
	_show_ticker(int(_ticker_at))
	_next_call -= delta
	if _next_call <= 0.0:
		_next_call = randf_range(18.0, 34.0)
		_served += 1
		_show_serving()
		_chime.play()
	_next_count -= delta
	if _next_count <= 0.0:
		# Somebody signs on. More often, somebody stops turning up.
		_next_count = randf_range(2.5, 7.0)
		var i := randi_range(0, _vacancies.size() - 1)
		if not DagboreLabour.is_open(DagboreLabour.LINES[i]["id"]):
			return
		_vacancies[i] = maxi(_vacancies[i] + (1 if randf() < 0.7 else -1), 1)
		_show_counts()


# --- Shell -------------------------------------------------------------------

func _build_shell() -> void:
	var batch := MeshBatch.new()
	var depth := DEPTH - FRONT_WALL
	var mid_z := FRONT_WALL + depth / 2.0
	# The left dividing wall (each unit builds its own, see Shop), the back
	# wall onto the service corridor, and the ceiling.
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, depth), _at(-HALF + SIDE_WALL / 2.0, frontage_height / 2.0, mid_z))
	var back := DEPTH + BACK_WALL / 2.0
	var way := (WAY_THROUGH.x + WAY_THROUGH.y) / 2.0
	batch.box(_concrete, Vector3(HALF - WAY_THROUGH.y, frontage_height, BACK_WALL), _at((HALF + WAY_THROUGH.y) / 2.0, frontage_height / 2.0, back))
	batch.box(_concrete, Vector3(WAY_THROUGH.y - WAY_THROUGH.x, frontage_height - WAY_HEIGHT, BACK_WALL), _at(way, (frontage_height + WAY_HEIGHT) / 2.0, back))
	batch.box(_concrete, Vector3(WAY_THROUGH.x + HALF, frontage_height, BACK_WALL), _at((WAY_THROUGH.x - HALF) / 2.0, frontage_height / 2.0, back))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), _at(0.0, ROOM_HEIGHT + 0.15, DEPTH / 2.0))
	batch.build(self, "Shell")
	# Ribs up the side walls and across under the ceiling, with a bronze strip
	# down each, and dark steel wainscot between them.
	var ribs := MeshBatch.new()
	var inner := HALF - SIDE_WALL
	for z: float in [0.75, 3.35, 5.75]:
		for side: float in [-1.0, 1.0]:
			var x := side * (inner if side < 0.0 else HALF)
			if side < 0.0 and z > 5.0:
				# Only up above, out of the way through.
				ribs.box(_concrete, Vector3(0.36, ROOM_HEIGHT - 3.25, 0.42), _at(x - side * 0.18, (ROOM_HEIGHT + 3.25) / 2.0, z), false)
				continue
			ribs.box(_concrete, Vector3(0.36, ROOM_HEIGHT, 0.42), _at(x - side * 0.18, ROOM_HEIGHT / 2.0, z), false)
			ribs.box(DagboreEmblem.bronze(), Vector3(0.03, ROOM_HEIGHT - 0.9, 0.07), _at(x - side * 0.37, ROOM_HEIGHT / 2.0, z), false)
			ribs.box(_clad, Vector3(0.44, 0.5, 0.5), _at(x - side * 0.18, 0.25, z), false)
		ribs.box(_concrete, Vector3(WIDTH - SIDE_WALL, 0.45, 0.42), _at(SIDE_WALL / 2.0, ROOM_HEIGHT - 0.22, z), false)
	for side: float in [-1.0, 1.0]:
		var x := side * (inner if side < 0.0 else HALF) - side * 0.02
		ribs.box(_clad, Vector3(0.04, 0.9, COUNTER_Z - FRONT_WALL), _at(x, 0.45, (COUNTER_Z + FRONT_WALL) / 2.0), false)
		ribs.box(DagboreEmblem.dark_bronze(), Vector3(0.06, 0.05, COUNTER_Z - FRONT_WALL), _at(x, 0.92, (COUNTER_Z + FRONT_WALL) / 2.0), false)
	ribs.build(self, "Ribs", false)


func _build_front_wall() -> void:
	var batch := MeshBatch.new()
	var h := frontage_height
	var z := FRONT_WALL / 2.0
	for span: Vector2 in [Vector2(-HALF, WINDOWS[0].x), Vector2(WINDOWS[0].y, -DOOR_HALF), Vector2(DOOR_HALF, WINDOWS[1].x), Vector2(WINDOWS[1].y, HALF)]:
		batch.box(_concrete, Vector3(span.y - span.x, WINDOW_Y.y, FRONT_WALL), _at((span.x + span.y) / 2.0, WINDOW_Y.y / 2.0, z))
	batch.box(_concrete, Vector3(WIDTH, h - DOOR_HEIGHT, FRONT_WALL), _at(0.0, (h + DOOR_HEIGHT) / 2.0, z))
	for window in WINDOWS:
		var mid := (window.x + window.y) / 2.0
		var width := window.y - window.x
		var height := WINDOW_Y.y - WINDOW_Y.x
		batch.box(_concrete, Vector3(width, WINDOW_Y.x, FRONT_WALL), _at(mid, WINDOW_Y.x / 2.0, z))
		batch.box(FurnitureKit.glass(), Vector3(width, height, 0.04), _at(mid, WINDOW_Y.x + height / 2.0, z))
		# Heavy mullions, and a bronze sill and head.
		for k in 5:
			batch.box(_clad, Vector3(0.09, height, 0.2), _at(window.x + width * k / 4.0, WINDOW_Y.x + height / 2.0, z - 0.04), false)
		batch.box(_clad, Vector3(width, 0.06, 0.14), _at(mid, 2.55, z - 0.04), false)
		for y: float in [WINDOW_Y.x, WINDOW_Y.y]:
			batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(width + 0.2, 0.12, FRONT_WALL + 0.2), _at(mid, y, z - 0.06), 0.02, false)
		batch.box(_clad, Vector3(width, WINDOW_Y.x - 0.08, 0.06), _at(mid, WINDOW_Y.x / 2.0, -0.03), false)
	# The doorway: a deep bronze-edged portal, its doors slid open.
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(_clad, Vector3(0.3, DOOR_HEIGHT, FRONT_WALL + 0.5), _at(side * (DOOR_HALF + 0.13), DOOR_HEIGHT / 2.0, z - 0.1), 0.04, false)
		batch.box(DagboreEmblem.bronze(), Vector3(0.05, DOOR_HEIGHT, 0.05), _at(side * (DOOR_HALF - 0.01), DOOR_HEIGHT / 2.0, -0.34), false)
		batch.box(MegablockKit.glow(DagboreEmblem.EMBER, 2.4), Vector3(0.02, DOOR_HEIGHT - 0.4, 0.04), _at(side * (DOOR_HALF - 0.03), DOOR_HEIGHT / 2.0, 0.1), false)
		batch.box(FurnitureKit.glass(), Vector3(0.5, DOOR_HEIGHT - 0.1, 0.04), _at(side * (DOOR_HALF - 0.25), DOOR_HEIGHT / 2.0, z + 0.12))
		batch.box(_clad, Vector3(0.07, DOOR_HEIGHT - 0.1, 0.07), _at(side * (DOOR_HALF - 0.5), DOOR_HEIGHT / 2.0, z + 0.12), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(DOOR_HALF * 2.0, 0.03, 0.3), _at(0.0, 0.015, z), false)
	batch.build(self, "FrontWall")
	# Posters either side of the doors, in lit frames.
	for ad: Array in [[2.3, "herd"], [-2.3, "dig"]]:
		_poster(self, Vector3(ad[0], 1.95, -0.02), 180.0, ad[1], 0.8, true)


## Dark panels over the upper wall, standing proud of it, between concrete
## fins and bronze courses.
func _build_cladding() -> void:
	var batch := MeshBatch.new()
	var height := CLADDING_Y.y - CLADDING_Y.x
	var mid_y := (CLADDING_Y.x + CLADDING_Y.y) / 2.0
	batch.box(_dark, Vector3(WIDTH, height, CLADDING_OUT - 0.06), _at(0.0, mid_y, -(CLADDING_OUT - 0.06) / 2.0), false)
	var columns := 8
	var rows := 4
	var cell := Vector2(WIDTH / columns, height / rows)
	for i in columns:
		for j in rows:
			batch.bevel_box(_clad, Vector3(cell.x - 0.05, cell.y - 0.05, 0.08), _at(-HALF + cell.x * (i + 0.5), CLADDING_Y.x + cell.y * (j + 0.5), -CLADDING_OUT + 0.02), 0.025, false)
	for y: float in [CLADDING_Y.x, CLADDING_Y.y]:
		batch.bevel_box(DagboreEmblem.bronze(), Vector3(WIDTH, 0.12, CLADDING_OUT + 0.14), _at(0.0, y, -(CLADDING_OUT + 0.14) / 2.0), 0.03, false)
	batch.build(self, "Cladding")
	var fins := MeshBatch.new()
	var profile := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 0.7), Vector2(0.42, 1.0), Vector2(0.42, 9.0), Vector2(0.62, 9.5), Vector2(0.62, 9.9), Vector2(0.0, 9.9)])
	for x: float in [-7.62, 7.62]:
		fins.prism(_concrete, profile, 0.7, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, 0.0, 0.0)))
		fins.box(DagboreEmblem.bronze(), Vector3(0.22, 5.6, 0.03), _at(x, 6.2, -0.43), false)
		fins.box(MegablockKit.glow(DagboreEmblem.EMBER, 1.6), Vector3(0.05, 5.3, 0.02), _at(x, 6.2, -0.45), false)
	fins.build(self, "Fins")
	# The canopy over the doors, hung on rods, with the ticker along its edge.
	var canopy := MeshBatch.new()
	canopy.bevel_box(_clad, Vector3(5.6, 0.5, 1.5), _at(0.0, 3.78, -0.95), 0.04)
	canopy.box(DagboreEmblem.bronze(), Vector3(5.66, 0.05, 1.54), _at(0.0, 4.05, -0.95), false)
	canopy.box(DagboreEmblem.bronze(), Vector3(5.66, 0.05, 1.54), _at(0.0, 3.51, -0.95), false)
	canopy.box(_dark, Vector3(5.2, 0.34, 0.02), _at(0.0, 3.78, -1.705), false)
	canopy.box(MegablockKit.glow(Color(1.0, 0.85, 0.62), 2.6), Vector3(4.6, 0.02, 0.16), _at(0.0, 3.48, -1.0), false)
	canopy.build(self, "Canopy")
	# From the board's left end, as you face it.
	_ticker = _words("", Vector3(TICKER_WIDTH / 2.0, 3.78, -1.72), 180.0, TICKER_HEIGHT, DagboreEmblem.EMBER, 700, HORIZONTAL_ALIGNMENT_LEFT)
	_show_ticker(0)


## The ticker's words from letter `from` on, as many as the board has room for.
func _show_ticker(from: int) -> void:
	if from == _ticker_from:
		return
	_ticker_from = from
	var words := TICKER + TICKER
	var count := 1
	while count < TICKER.length() and _ticker.font.get_string_size(words.substr(from, count + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, _ticker.font_size).x * _ticker.pixel_size <= TICKER_WIDTH:
		count += 1
	_ticker.text = words.substr(from, count)


## The badge and the name, in relief.
func _build_name() -> void:
	DagboreEmblem.relief(self, Vector3(0.0, 6.75, -CLADDING_OUT - 0.32), 2.05, 180.0, 0.012)
	_letters("DAGBORE", Vector3(4.85, 7.05, -CLADDING_OUT - 0.05), 4.5, DagboreEmblem.bronze())
	_letters("INDUSTRIES", Vector3(-4.85, 7.05, -CLADDING_OUT - 0.05), 4.5, DagboreEmblem.bronze())
	_letters("EMPLOYMENT", Vector3(4.85, 5.45, -CLADDING_OUT - 0.05), 4.5, MegablockKit.glow(Color(1.0, 0.62, 0.26), 1.15))
	_letters("CENTRE", Vector3(-4.85, 5.45, -CLADDING_OUT - 0.05), 4.5, MegablockKit.glow(Color(1.0, 0.62, 0.26), 1.15))
	var rules := MeshBatch.new()
	for x: float in [-4.85, 4.85]:
		rules.box(DagboreEmblem.dark_bronze(), Vector3(4.5, 0.06, 0.06), _at(x, 6.35, -CLADDING_OUT - 0.04), false)
	rules.build(self, "Rules", false)


## A word in solid metal strokes, `width` metres across, facing the concourse.
## (TextMesh can't cut Orbitron: its outlines overlap.)
func _letters(text: String, pos: Vector3, width: float, material: Material) -> void:
	var batch := MeshBatch.new()
	var pitch := width / (text.length() - 0.22)
	var cell := Vector2(pitch * 0.78, LETTER_HEIGHT)
	var stroke := minf(LETTER_HEIGHT * 0.17, cell.x * 0.27)
	var turned := Transform3D(Basis(Vector3.UP, PI), pos)
	for i in text.length():
		var left := -width / 2.0 + i * pitch
		for line: Array in STROKES[text[i]]:
			for k in line.size() - 1:
				var from := _on_letter(line[k], cell, stroke) + Vector2(left, 0.0)
				var to := _on_letter(line[k + 1], cell, stroke) + Vector2(left, 0.0)
				var along := to - from
				# Run past the joint far enough to square off the corner.
				batch.bevel_box(material, Vector3(along.length() + stroke * 0.8, stroke, 0.16), turned * Transform3D(Basis(Vector3.BACK, along.angle()), Vector3((from.x + to.x) / 2.0, (from.y + to.y) / 2.0, 0.0)), 0.022, false)
	batch.build(self, "Letters" + text.capitalize(), false)


## A point of STROKES in metres from the letter's left edge and middle.
func _on_letter(p: Vector2, cell: Vector2, stroke: float) -> Vector2:
	return Vector2(stroke / 2.0 + p.x * (cell.x - stroke), (p.y - 0.5) * (cell.y - stroke))


# --- Inside ------------------------------------------------------------------

func _build_floor() -> void:
	var batch := MeshBatch.new()
	var length := COUNTER_Z - FRONT_WALL
	batch.box(MegablockKit.flat(Color(0.20, 0.185, 0.17), 0.32, 0.15), Vector3(WIDTH - SIDE_WALL, 0.02, length), _at(SIDE_WALL / 2.0, 0.005, FRONT_WALL + length / 2.0), false)
	# Seams of bronze in the floor.
	for x: float in [-7.2, -2.4, 2.4, 7.2]:
		batch.box(DagboreEmblem.dark_bronze(), Vector3(0.04, 0.02, length), _at(x, 0.008, FRONT_WALL + length / 2.0), false)
	batch.build(self, "Floor", false)
	# The badge let into it, just inside the doors.
	var inlay := MeshBatch.new()
	var flat := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).rotated(Vector3.UP, PI) * Basis.from_scale(Vector3(0.62, 0.62, 0.03)), Vector3(0.0, 0.018, 1.75))
	DagboreEmblem.add_cog(inlay, flat, 0.05)
	for facet: Array in DagboreEmblem.facets():
		if facet[3] != "eye" and facet[3] != "nostril":
			inlay.triangle(DagboreEmblem.horn_bronze() if facet[3] == "horn" else DagboreEmblem.bronze(), facet[0], facet[1], facet[2], flat * _at(0.0, -0.04, 0.12))
	inlay.build(self, "Inlay", false)


## The counter right across the room, with three glazed windows in it.
func _build_counter() -> void:
	var batch := MeshBatch.new()
	# From the way through to the far wall; the head runs right across.
	var from := WAY_THROUGH.y
	var width := HALF - from
	var cx := (HALF + from) / 2.0
	var z := COUNTER_Z + 0.35
	batch.box(_clad, Vector3(width, COUNTER_TOP, 0.7), _at(cx, COUNTER_TOP / 2.0, z))
	batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(width, 0.08, 0.92), _at(cx, COUNTER_TOP + 0.03, z), 0.02, false)
	batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(width, 0.14, 0.72), _at(cx, 0.07, z - 0.01), false)
	var ribs := 30
	for i in ribs:
		batch.box(DagboreEmblem.bronze() if i % 4 == 0 else DagboreEmblem.dark_bronze(), Vector3(0.05, 0.8, 0.05), _at(from + width * (i + 0.5) / ribs, 0.58, COUNTER_Z - 0.02), false)
	# Glass between bronze posts, and a deep steel head over it.
	var glass_h := GLASS_TOP - COUNTER_TOP
	batch.box(FurnitureKit.glass(), Vector3(width, glass_h, 0.05), _at(cx, COUNTER_TOP + glass_h / 2.0, z))
	for x: float in [-6.14, -3.5, -1.3, 1.3, 3.5, 6.1, 7.85]:
		batch.box(DagboreEmblem.dark_bronze(), Vector3(0.12, glass_h, 0.16), _at(x, COUNTER_TOP + glass_h / 2.0, z), false)
	var across := WIDTH - SIDE_WALL
	batch.box(_clad, Vector3(across, HEAD_HEIGHT, 0.5), _at(SIDE_WALL / 2.0, GLASS_TOP + HEAD_HEIGHT / 2.0, z))
	for y: float in [GLASS_TOP, GLASS_TOP + HEAD_HEIGHT]:
		batch.box(DagboreEmblem.bronze(), Vector3(across, 0.05, 0.54), _at(SIDE_WALL / 2.0, y, z), false)
	for desk: Array in DESKS:
		var x: float = desk[0]
		var open: bool = desk[1] == "2"
		# Number box and lit sign over each, a deal tray and a speaking grille.
		batch.bevel_box(_dark, Vector3(2.7, 0.42, 0.06), _at(x, GLASS_TOP + HEAD_HEIGHT / 2.0, COUNTER_Z + 0.08), 0.015, false)
		batch.box(MegablockKit.glow(Color(0.35, 1.0, 0.45) if open else Color(1.0, 0.16, 0.08), 3.0), Vector3(0.09, 0.09, 0.02), _at(x - 1.18, GLASS_TOP + HEAD_HEIGHT / 2.0, COUNTER_Z + 0.045), false)
		batch.box(DagboreEmblem.bronze(), Vector3(0.6, 0.03, 0.42), _at(x, COUNTER_TOP + 0.085, z - 0.1), false)
		batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.5, 0.02, 0.34), _at(x, COUNTER_TOP + 0.095, z - 0.1), false)
		batch.cylinder(DagboreEmblem.bronze(), 0.12, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x - 0.75, 1.62, z - 0.04)), true)
		for k in 5:
			batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.15, 0.012, 0.01), _at(x - 0.75, 1.57 + k * 0.025, z - 0.055), false)
		if not open:
			# A steel blind down behind the glass.
			for k in 15:
				batch.box(_clad, Vector3(2.4, 0.095, 0.03), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(x, COUNTER_TOP + 0.12 + k * 0.107, z + 0.16)), false)
	batch.build(self, "Counter")
	for desk: Array in DESKS:
		_words("%s   %s" % [desk[1], desk[2]], Vector3(float(desk[0]) + 0.1, GLASS_TOP + HEAD_HEIGHT / 2.0, COUNTER_Z + 0.04), 180.0, 0.19, LETTERS, 800)
	_words("NEXT CLERK:\nWHEN APPOINTED", Vector3(4.8, 1.95, z - 0.06), 180.0, 0.11, Color(0.95, 0.72, 0.4), 700)
	_words("PLEASE BLEED\nELSEWHERE", Vector3(-4.8, 1.95, z - 0.06), 180.0, 0.11, Color(0.95, 0.72, 0.4), 700)
	FurnitureKit.terminal(self, Vector3(0.95, COUNTER_TOP + 0.04, z + 0.4), 0.0, DagboreEmblem.EMBER, "", false).scale = Vector3.ONE * 0.45


## Behind the glass: a wall of card drawers, and the badge over everything.
func _build_back_office() -> void:
	var batch := MeshBatch.new()
	var tint := MegablockKit.metal_panel(Color(0.3, 0.28, 0.24))
	var z := DEPTH - 0.22
	for i in 22:
		var x := -7.35 + i * 0.7
		if absf(x) < 0.9 or x - 0.4 < WAY_THROUGH.y:
			continue
		batch.box(tint, Vector3(0.68, 2.6, 0.42), _at(x, 1.3, z), false)
		for j in 7:
			batch.bevel_box(_clad, Vector3(0.6, 0.32, 0.03), _at(x, 0.24 + j * 0.36, z - 0.22), 0.01, false)
			batch.box(DagboreEmblem.bronze(), Vector3(0.16, 0.03, 0.03), _at(x, 0.19 + j * 0.36, z - 0.25), false)
			batch.box(MegablockKit.flat(Color(0.75, 0.68, 0.5)), Vector3(0.2, 0.07, 0.01), _at(x, 0.29 + j * 0.36, z - 0.24), false)
	batch.box(_clad, Vector3(1.8, CLERK_STEP, 0.75), _at(0.0, CLERK_STEP / 2.0, COUNTER_Z + 1.09))
	# Glowing slot behind the badge, so it stands out from the wall.
	batch.box(_dark, Vector3(9.0, 2.5, 0.06), _at(0.0, 4.75, DEPTH - 0.03), false)
	for y: float in [3.55, 5.95]:
		batch.box(DagboreEmblem.bronze(), Vector3(9.1, 0.07, 0.12), _at(0.0, y, DEPTH - 0.06), false)
	batch.build(self, "BackOffice", false)
	DagboreEmblem.relief(self, Vector3(0.0, 4.75, DEPTH - 0.22), 1.22, 180.0, 0.02)
	_words("THE FIRE\nOF INDUSTRY", Vector3(2.9, 4.75, DEPTH - 0.08), 180.0, 0.38, LETTERS, 900)
	_words("WAITS FOR\nNO MAN", Vector3(-2.9, 4.75, DEPTH - 0.08), 180.0, 0.38, LETTERS, 900)


## The three job lines: railed lanes up to the windows, painted on the floor.
func _build_lines() -> void:
	var rails := MeshBatch.new()
	for x: float in [-6.05, -3.3, 3.3, 6.3]:
		var from := 3.5
		var to := COUNTER_Z - 0.35
		var posts := 3
		for i in posts:
			var z := lerpf(from, to, i / float(posts - 1))
			rails.cylinder(DagboreEmblem.dark_bronze(), 0.16, 0.04, _at(x, 0.03, z), true)
			rails.cylinder(_dark, 0.035, 1.0, _at(x, 0.5, z), true)
			rails.cylinder(DagboreEmblem.bronze(), 0.055, 0.09, _at(x, 1.03, z), true)
		for y: float in [0.95, 0.5]:
			rails.rod(DagboreEmblem.bronze(), 0.02, Vector3(x, y, from), Vector3(x, y, to))
		rails.add_solid(Vector3(0.1, 1.1, to - from), _at(x, 0.55, (from + to) / 2.0))
	rails.build(self, "Rails")
	var paint := MeshBatch.new()
	for i in DESKS.size():
		var x: float = DESKS[i][0]
		var colour := MegablockKit.flat(LANE_COLORS[i], 0.8)
		# A stripe from the badge out to each lane, then up it to the glass.
		paint.box(colour, Vector3(0.16, 0.006, 2.4), _at(x, 0.019, 4.6), false)
		if x != 0.0:
			var start := Vector3(signf(x) * 1.15, 0.019, 1.9)
			var end := Vector3(x, 0.019, 3.42)
			var along := end - start
			paint.box(colour, Vector3(0.16, 0.006, along.length() + 0.1), Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)), (start + end) / 2.0), false)
		else:
			paint.box(colour, Vector3(0.16, 0.006, 0.7), _at(0.0, 0.019, 3.1), false)
		for k in 3:
			paint.box(colour, Vector3(1.1, 0.006, 0.06), _at(x, 0.021, 3.75 + k * 0.85), false)
	paint.build(self, "LanePaint", false)
	for i in DESKS.size():
		var label := _words("LINE %s" % DESKS[i][1], Vector3(float(DESKS[i][0]) - 0.72, 0.028, 3.42), 0.0, 0.26, LANE_COLORS[i].lightened(0.25), 900)
		label.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI / 2.0)
		label.shaded = true
	# The ticket display hanging over the middle lane.
	var box := MeshBatch.new()
	box.bevel_box(_dark, Vector3(1.9, 0.72, 0.2), _at(0.0, 5.2, 4.2), 0.04, false)
	box.box(DagboreEmblem.bronze(), Vector3(1.96, 0.05, 0.24), _at(0.0, 5.57, 4.2), false)
	for x: float in [-0.7, 0.7]:
		box.rod(_dark, 0.015, Vector3(x, 5.57, 4.2), Vector3(x, ROOM_HEIGHT, 4.2))
	box.build(self, "Serving", false)
	_words("NOW SERVING", Vector3(0.0, 5.43, 4.09), 180.0, 0.13, LETTERS, 700)
	_serving = _words("", Vector3(0.0, 5.13, 4.09), 180.0, 0.34, Color(1.0, 0.3, 0.12), 800)
	_show_serving()
	_chime = WorldSounds.emitter(self, -14.0, 4.3, 16.0)
	_chime.position.z = 4.2
	_chime.stream = TerminalBeeps.get_sound("good")


## The vacancies board on the left wall, over the terminals.
func _build_vacancies() -> void:
	var size := Vector2(4.6, 2.1)
	var x := HALF - 0.42
	var centre := Vector3(x, 4.35, 3.35)
	var batch := MeshBatch.new()
	batch.bevel_box(_clad, Vector3(0.18, size.y + 0.24, size.x + 0.24), Transform3D(Basis.IDENTITY, centre + Vector3(0.05, 0.0, 0.0)), 0.04, false)
	batch.box(_dark, Vector3(0.02, size.y, size.x), Transform3D(Basis.IDENTITY, centre - Vector3(0.05, 0.0, 0.0)), false)
	batch.box(DagboreEmblem.bronze(), Vector3(0.24, 0.06, size.x + 0.3), Transform3D(Basis.IDENTITY, centre + Vector3(0.05, size.y / 2.0 + 0.13, 0.0)), false)
	for i in DagboreLabour.LINES.size():
		batch.box(MegablockKit.flat(Color(0.12, 0.115, 0.11), 0.6), Vector3(0.01, 0.27, size.x - 0.16), Transform3D(Basis.IDENTITY, centre + Vector3(-0.065, 0.34 - i * 0.305, 0.0)), false)
	batch.build(self, "Vacancies", false)
	var face := x - 0.08
	var pitch := 0.305
	_words("VACANCIES", Vector3(face, centre.y + 0.8, centre.z - size.x / 2.0 + 0.12), -90.0, 0.24, LETTERS, 900, HORIZONTAL_ALIGNMENT_LEFT)
	_words("KIN / SHIFT", Vector3(face, centre.y + 0.77, centre.z + 1.22), -90.0, 0.11, LETTERS, 700, HORIZONTAL_ALIGNMENT_RIGHT)
	_words("OPEN", Vector3(face, centre.y + 0.77, centre.z + size.x / 2.0 - 0.14), -90.0, 0.11, LETTERS, 700, HORIZONTAL_ALIGNMENT_RIGHT)
	var names: PackedStringArray = []
	var pays: PackedStringArray = []
	for entry in DagboreLabour.LINES:
		names.append(entry["name"])
		pays.append(str(entry["pay"]))
	var middle: float = centre.y + 0.34 - pitch * (names.size() - 1) / 2.0
	var amber := Color(1.0, 0.66, 0.24)
	_column(names, Vector3(face, middle, centre.z - size.x / 2.0 + 0.14), pitch, amber, HORIZONTAL_ALIGNMENT_LEFT)
	_column(pays, Vector3(face, middle, centre.z + 1.22), pitch, amber, HORIZONTAL_ALIGNMENT_RIGHT)
	_counts = _column(names, Vector3(face, middle, centre.z + size.x / 2.0 - 0.14), pitch, Color(1.0, 0.34, 0.14), HORIZONTAL_ALIGNMENT_RIGHT)
	_show_counts()


## Several lines of lettering in one label, `pitch` metres apart.
func _column(lines: PackedStringArray, pos: Vector3, pitch: float, color: Color, align: HorizontalAlignment) -> Label3D:
	var label := _words("\n".join(lines), pos, -90.0, 0.19, color, 700, align)
	var natural := label.font.get_height(label.font_size) * label.pixel_size
	label.line_spacing = (pitch - natural) / label.pixel_size
	return label


func _show_serving() -> void:
	_serving.text = "A-%04d" % _served


func _show_counts() -> void:
	var lines: PackedStringArray = []
	for i in _vacancies.size():
		lines.append("%04d" % _vacancies[i] if DagboreLabour.is_open(DagboreLabour.LINES[i]["id"]) else "PENDING")
	_counts.text = "\n".join(lines)


## Three sign-up terminals along the left wall. The far one has had it.
func _build_terminals() -> void:
	for i in 3:
		var z := 1.75 + i * 1.6
		var broken := i == 2
		var pos := Vector3(HALF - 0.75, 0.0, z)
		_terminal(pos, broken)
		var spot := DagboreSpot.new()
		spot.name = "SignUp%d" % (i + 1)
		spot.verb = "Use"
		spot.label = "Sign-up terminal"
		spot.tag = "OUT OF ORDER" if broken else "ENROL TODAY"
		spot.position = pos + Vector3(-0.75, 0.0, 0.0)
		spot.marker = Vector3(0.45, 1.45, 0.0)
		spot.use = _use_broken if broken else EnrolmentTerminal.open_for
		add_child(spot)


func _use_broken(player: Node) -> void:
	player.message.emit("Dead. Somebody has scratched DON'T into the glass.")


## A pillar of dark steel with a raked screen, a palm reader and a bull on top.
func _terminal(pos: Vector3, broken: bool) -> void:
	var root := Node3D.new()
	root.name = "Terminal"
	root.position = pos
	root.rotation_degrees.y = -90.0
	root.scale = Vector3.ONE * TERMINAL_SCALE
	add_child(root, true)
	var batch := MeshBatch.new()
	var body := PackedVector2Array([Vector2(-0.32, 0.0), Vector2(0.34, 0.0), Vector2(0.34, 0.12), Vector2(0.24, 0.2), Vector2(0.24, 0.9), Vector2(0.42, 1.0), Vector2(0.42, 1.08), Vector2(0.18, 1.18), Vector2(0.04, 1.86), Vector2(0.1, 1.95), Vector2(0.1, 2.12), Vector2(-0.32, 2.12)])
	# The profile's X runs out of the wall (+Z here).
	batch.prism(_clad, body, 0.86, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO), false)
	batch.add_solid(Vector3(0.9, 2.1, 0.75), _at(0.0, 1.05, 0.0))
	for side: float in [-1.0, 1.0]:
		batch.box(DagboreEmblem.bronze(), Vector3(0.05, 2.0, 0.06), _at(side * 0.42, 1.1, 0.12), false)
	# The screen lies on the raked face between (0.18, 1.18) and (0.04, 1.86).
	var rake := Basis(Vector3.RIGHT, -atan2(0.14, 0.68))
	var screen := Transform3D(rake, Vector3(0.0, 1.52, 0.115))
	batch.bevel_box(_dark, Vector3(0.74, 0.62, 0.05), screen, 0.02, false)
	var lit: Material = FurnitureKit.screen(DagboreEmblem.EMBER, 1.1) if not broken else MegablockKit.flat(Color(0.03, 0.03, 0.035), 0.15, 0.3)
	batch.quad(lit, Vector2(0.64, 0.52), screen * _at(0.0, 0.0, 0.028))
	# Keys and the palm reader on the shelf.
	var shelf := Basis(Vector3.RIGHT, atan2(0.1, 0.24))
	for row in 3:
		for col in 7:
			batch.bevel_box(MegablockKit.flat(Color(0.5, 0.46, 0.38), 0.6), Vector3(0.045, 0.02, 0.045), Transform3D(shelf, Vector3(-0.32 + col * 0.055, 1.155 - row * 0.024, 0.245 + row * 0.056)), 0.006, false)
	batch.bevel_box(MegablockKit.glow(DagboreEmblem.EMBER, 1.6) if not broken else _dark, Vector3(0.2, 0.02, 0.17), Transform3D(shelf, Vector3(0.24, 1.135, 0.3)), 0.005, false)
	batch.build(root, "Mesh")
	if broken:
		_words("DON'T", screen.origin + Vector3(0.02, 0.02, 0.05), 0.0, 0.15, Color(0.6, 0.58, 0.55), 500, HORIZONTAL_ALIGNMENT_CENTER, root).rotation = Vector3(rake.get_euler().x, 0.0, 0.14)
	else:
		_words("DAGBORE\nWANTS YOU", screen * Vector3(0.0, 0.08, 0.034), 0.0, 0.085, Color(1.0, 0.86, 0.6), 900, HORIZONTAL_ALIGNMENT_CENTER, root).basis = rake
		_words("TOUCH TO ENROL", screen * Vector3(0.0, -0.17, 0.034), 0.0, 0.045, Color(1.0, 0.72, 0.4), 700, HORIZONTAL_ALIGNMENT_CENTER, root).basis = rake
	DagboreEmblem.relief(root, Vector3(0.0, 2.38, -0.05), 0.24)


## Two noticeboards down the right wall, thick with cards, posters over them.
func _build_noticeboards() -> void:
	var ids: Array[String] = ["notices", "work"]
	for i in ids.size():
		var z := 2.05 + i * 2.5
		var board: Dictionary = DagboreLabour.BOARDS[ids[i]]
		var x := -HALF + SIDE_WALL
		_noticeboard(board, Vector3(x + 0.06, 1.75, z), i)
		var spot := DagboreSpot.new()
		spot.name = "Noticeboard" + ids[i].capitalize()
		spot.verb = "Read"
		spot.label = "Noticeboard"
		spot.tag = board["title"]
		spot.size = Vector3(1.4, 2.0, 1.9)
		spot.position = Vector3(x + 0.8, 0.0, z)
		spot.marker = Vector3(-0.6, 1.7, 0.0)
		spot.use = NoticeboardScreen.open_for.bind(ids[i])
		add_child(spot)
	_poster(self, Vector3(-HALF + SIDE_WALL + 0.04, 4.2, 2.05), 90.0, "report", 1.25)
	_poster(self, Vector3(-HALF + SIDE_WALL + 0.04, 4.2, 4.55), 90.0, "cutter", 1.25)


func _noticeboard(board: Dictionary, pos: Vector3, index: int) -> void:
	var root := Node3D.new()
	root.name = "Noticeboard"
	root.position = pos
	root.rotation_degrees.y = 90.0
	add_child(root, true)
	var size := Vector2(2.1, 1.4)
	var batch := MeshBatch.new()
	batch.box(MegablockKit.flat(Color(0.2, 0.13, 0.08), 1.0), Vector3(size.x, size.y, 0.05), _at(0.0, 0.0, 0.0), false)
	for y: float in [-1.0, 1.0]:
		batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(size.x + 0.16, 0.08, 0.12), _at(0.0, y * size.y / 2.0, 0.02), 0.015, false)
	for x: float in [-1.0, 1.0]:
		batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(0.08, size.y, 0.12), _at(x * size.x / 2.0, 0.0, 0.02), 0.015, false)
	batch.bevel_box(_clad, Vector3(size.x + 0.16, 0.24, 0.1), _at(0.0, size.y / 2.0 + 0.17, 0.02), 0.02, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + index
	var notices: Array = board["notices"]
	for i in notices.size():
		var notice: Dictionary = notices[i]
		var at := Vector3(-0.68 + (i % 3) * 0.68, 0.33 - (i / 3) * 0.65, 0.034 + i * 0.001)
		var card := Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.07, 0.07)), at + Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.02, 0.02), 0.0))
		batch.quad(MegablockKit.flat(notice["paper"], 0.95), Vector2(0.56, 0.54), card)
		batch.box(DagboreEmblem.bronze(), Vector3(0.03, 0.03, 0.02), card * _at(0.0, 0.24, 0.005), false)
		# Lines of small print.
		for k in 5:
			batch.quad(MegablockKit.flat(Color(0.25, 0.2, 0.15)), Vector2(rng.randf_range(0.28, 0.46), 0.012), card * _at(0.0, 0.0 - k * 0.045, 0.002))
		var words: Label3D = _words(notice["title"], card * Vector3(0.0, 0.12, 0.003), 0.0, 0.052, Color(0.16, 0.09, 0.05), 900, HORIZONTAL_ALIGNMENT_CENTER, root)
		words.basis = card.basis
		words.width = 0.5 / words.pixel_size
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.shaded = true
	batch.build(root, "Mesh", false)
	_words(board["title"], Vector3(0.0, size.y / 2.0 + 0.17, 0.075), 0.0, 0.12, LETTERS, 800, HORIZONTAL_ALIGNMENT_CENTER, root)


## A poster `width` metres across on a wall, facing local +Z before the turn;
## `framed` hangs it in a lit bronze case.
func _poster(parent: Node3D, pos: Vector3, rot_y_deg: float, art: String, width: float, framed := false) -> void:
	var root := Node3D.new()
	root.name = "Poster" + art.capitalize()
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var size := Vector2(width, width * 1.5)
	var texture := load(POSTERS % art) as Texture2D
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = texture
	paper.roughness = 0.85
	if framed:
		paper.emission_enabled = true
		paper.emission_texture = texture
		paper.emission_energy_multiplier = 0.45
	var sheet := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paper
	sheet.mesh = quad
	sheet.position.z = 0.05 if framed else 0.0
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sheet)
	if framed:
		var batch := MeshBatch.new()
		batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(size.x + 0.12, size.y + 0.12, 0.08), _at(0.0, 0.0, 0.0), 0.02, false)
		batch.build(root, "Case", false)


## The cutter head from Shaft 7, retired to the front window.
func _build_cutter() -> void:
	var at := Vector3(-4.7, 0.0, 1.55)
	var plinth := MeshBatch.new()
	plinth.cylinder(_concrete, 0.85, 0.45, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.225, 0.0)), true, true, 24)
	plinth.cylinder(DagboreEmblem.dark_bronze(), 0.88, 0.05, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.46, 0.0)), true, false, 24)
	plinth.cylinder(MegablockKit.glow(DagboreEmblem.EMBER, 2.0), 0.62, 0.02, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.49, 0.0)), true, false, 24)
	plinth.cylinder(_dark, 0.12, 0.5, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.7, 0.0)), false)
	plinth.box(DagboreEmblem.bronze(), Vector3(0.9, 0.24, 0.03), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.22, 0.86)), false)
	plinth.add_solid(Vector3(1.0, 2.0, 1.0), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.4, 0.0)))
	plinth.build(self, "Plinth")
	_words("CUTTER HEAD, SHAFT 7\nRETIRED AFTER 212 HANDS", at + Vector3(0.0, 0.22, 0.88), 0.0, 0.05, Color(0.16, 0.09, 0.05), 900)
	# The head: stacked cones of tooth-ringed bronze and steel, point down.
	var spinner := KitSpinner.new()
	spinner.name = "Cutter"
	spinner.axis = Vector3.UP
	spinner.turns_per_second = 0.06
	spinner.position = at + Vector3(0.0, 0.75, 0.0)
	add_child(spinner)
	var head := MeshBatch.new()
	var tiers := 6
	for i in tiers:
		var low := 0.10 + 0.105 * i
		var high := low + 0.15
		var y := i * 0.25
		var metal: Material = DagboreEmblem.bronze() if i % 2 == 0 else MegablockKit.metal_panel(Color(0.42, 0.41, 0.4))
		var sides := 20
		for k in sides:
			var a := Vector3(cos(TAU * k / sides), 0.0, sin(TAU * k / sides))
			var b := Vector3(cos(TAU * (k + 1) / sides), 0.0, sin(TAU * (k + 1) / sides))
			head.triangle(metal, a * low + Vector3.UP * y, a * high + Vector3.UP * (y + 0.25), b * high + Vector3.UP * (y + 0.25), Transform3D.IDENTITY)
			head.triangle(metal, a * low + Vector3.UP * y, b * high + Vector3.UP * (y + 0.25), b * low + Vector3.UP * y, Transform3D.IDENTITY)
			head.triangle(_dark, a * high + Vector3.UP * (y + 0.25), b * (low + 0.105) + Vector3.UP * (y + 0.25), b * high + Vector3.UP * (y + 0.25), Transform3D.IDENTITY)
			head.triangle(_dark, a * high + Vector3.UP * (y + 0.25), a * (low + 0.105) + Vector3.UP * (y + 0.25), b * (low + 0.105) + Vector3.UP * (y + 0.25), Transform3D.IDENTITY)
		var teeth := 5 + i * 2
		for k in teeth:
			var turn := TAU * (k + 0.5 * (i % 2)) / teeth
			var tooth := Transform3D(Basis(Vector3.UP, turn), Vector3(0.0, y + 0.13, 0.0))
			var root_r := (low + high) / 2.0
			for side: float in [-1.0, 1.0]:
				head.triangle(DagboreEmblem.horn_bronze(), Vector3(side * 0.05, 0.05, root_r), Vector3(0.0, -0.1, root_r + 0.12), Vector3(0.0, 0.07, root_r + 0.07), tooth)
				head.triangle(DagboreEmblem.horn_bronze(), Vector3(side * 0.05, 0.05, root_r), Vector3(0.0, -0.07, root_r - 0.04), Vector3(0.0, -0.1, root_r + 0.12), tooth)
	head.cylinder(MegablockKit.metal_panel(Color(0.3, 0.3, 0.3)), 0.5, 0.35, _at(0.0, 1.67, 0.0), true, false, 20)
	for k in 8:
		head.cylinder(DagboreEmblem.bronze(), 0.045, 0.08, _at(cos(TAU * k / 8.0) * 0.38, 1.87, sin(TAU * k / 8.0) * 0.38), true, false, 6)
	head.build(spinner, "Head")


## Somewhere hard to sit, in the other window.
func _build_waiting() -> void:
	FurnitureKit.bench(self, Vector3(4.2, 0.0, 1.0), 0.0, 2.2)
	GrimeKit.trash_can(self, Vector3(2.6, 0.0, 0.85))
	GrimeKit.security_camera(self, Vector3(-HALF + SIDE_WALL + 0.1, 5.4, 5.6), 135.0)


## Out the back: a passage beside the office, signs either end of it, and a
## painted line across the corridor to the outlet's door.
func _build_way_through() -> void:
	var batch := MeshBatch.new()
	var mid := (WAY_THROUGH.x + WAY_THROUGH.y) / 2.0
	var width := WAY_THROUGH.y - WAY_THROUGH.x
	var from := COUNTER_Z + 0.1
	var back := DEPTH + BACK_WALL
	var length := DEPTH - from
	var height := GLASS_TOP + HEAD_HEIGHT
	batch.box(_clad, Vector3(0.1, height, length), _at(WAY_THROUGH.y + 0.05, height / 2.0, from + length / 2.0))
	batch.box(_concrete, Vector3(width + 0.1, 0.1, length - 0.5), _at(mid + 0.05, height - 0.05, from + 0.5 + (length - 0.5) / 2.0), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.80, 0.55), 2.6), Vector3(0.1, 0.03, 1.2), _at(mid, height - 0.12, 7.6), false)
	batch.box(MegablockKit.flat(Color(0.20, 0.185, 0.17), 0.32, 0.15), Vector3(width, 0.02, back - COUNTER_Z), _at(mid, 0.005, (back + COUNTER_Z) / 2.0), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(width, 0.03, 0.3), _at(mid, 0.015, DEPTH + BACK_WALL / 2.0), false)
	batch.box(DagboreEmblem.dark_bronze(), Vector3(0.05, 0.05, length), _at(WAY_THROUGH.y - 0.02, 0.95, from + length / 2.0), false)
	# Steel round the doorway, on the corridor side.
	for x: float in [WAY_THROUGH.x + 0.05, WAY_THROUGH.y + 0.05]:
		batch.box(_clad, Vector3(0.14, WAY_HEIGHT, 0.1), _at(x, WAY_HEIGHT / 2.0, back + 0.04), false)
	batch.bevel_box(_dark, Vector3(2.5, 0.42, 0.1), _at(mid + 0.25, WAY_HEIGHT + 0.27, back + 0.06), 0.015, false)
	# Over the way in, where the desks have their numbers.
	batch.bevel_box(_dark, Vector3(width - 0.1, 0.46, 0.06), _at(mid, GLASS_TOP + HEAD_HEIGHT / 2.0, COUNTER_Z + 0.08), 0.015, false)
	# A line to follow, from the noticeboards to the outlet's door.
	var paint := MegablockKit.flat(WAY_COLOR.darkened(0.2), 0.8)
	var turn := back + 1.5
	batch.box(paint, Vector3(0.14, 0.006, turn - 3.0), _at(mid, 0.026, (turn + 3.0) / 2.0), false)
	batch.box(paint, Vector3(absf(CompanyOutlet.DOOR_X - mid), 0.006, 0.14), _at((CompanyOutlet.DOOR_X + mid) / 2.0, 0.026, turn), false)
	batch.box(paint, Vector3(0.14, 0.006, CompanyOutlet.FRONT_Z - turn), _at(CompanyOutlet.DOOR_X, 0.026, (CompanyOutlet.FRONT_Z + turn) / 2.0), false)
	batch.build(self, "WayThrough")
	_words("COMPANY\nOUTLET", Vector3(mid, GLASS_TOP + HEAD_HEIGHT / 2.0, COUNTER_Z + 0.04), 180.0, 0.17, WAY_COLOR, 900)
	_words("EMPLOYMENT CENTRE", Vector3(mid + 0.25, WAY_HEIGHT + 0.27, back + 0.12), 0.0, 0.16, LETTERS, 800)
	_lamp(Vector3(mid, 2.7, 7.5), Color(1.0, 0.84, 0.64), 1.3, 3.2, PracticalLight.Kind.STEADY)


## In the sealed back room across the corridor, facing this way.
func _build_outlet() -> void:
	var outlet := CompanyOutlet.new()
	outlet.name = "Outlet"
	outlet.position = Vector3(0.0, 0.0, CompanyOutlet.BACK_Z)
	outlet.rotation_degrees.y = 180.0
	add_child(outlet)
	for poster: Array in [[-0.6, "dig"], [-3.0, "report"]]:
		_poster(outlet, Vector3(poster[0], 2.1, CompanyOutlet.ROOM.y - 0.04), 180.0, poster[1], 1.1)
	var at := outlet.transform
	_post("outlet", at * CompanyOutlet.KEEPER_AT, at * (CompanyOutlet.KEEPER_AT + Vector3(0.0, 1.6, 3.0)))


func _build_lights() -> void:
	# Long amber troughs under the ceiling.
	var troughs := MeshBatch.new()
	var glow := MegablockKit.glow(Color(1.0, 0.80, 0.55), 3.2)
	for x: float in [-4.8, 0.0, 4.8]:
		for z: float in [2.05, 4.55]:
			troughs.box(_dark, Vector3(2.8, 0.1, 0.36), _at(x, ROOM_HEIGHT - 0.32, z), false)
			troughs.box(glow, Vector3(2.7, 0.03, 0.24), _at(x, ROOM_HEIGHT - 0.38, z), false)
	troughs.build(self, "Troughs", false)
	for x: float in [-4.8, 0.0, 4.8]:
		_lamp(Vector3(x, 4.9, 3.0), Color(1.0, 0.86, 0.70), 3.0, 8.5, PracticalLight.Kind.STEADY)
	_lamp(Vector3(0.0, 3.3, 7.6), Color(1.0, 0.78, 0.55), 2.2, 6.5, PracticalLight.Kind.STEADY)
	_lamp(Vector3(0.35, 2.55, 6.6), Color(1.0, 0.88, 0.72), 1.3, 2.2, PracticalLight.Kind.STEADY)
	# On the guard.
	_lamp(GUARD_AT + Vector3(-0.4, 3.0, -1.3), Color(1.0, 0.84, 0.66), 1.7, 4.2, PracticalLight.Kind.STEADY)
	# Under the canopy, and washing up the badge and the name from its top.
	_lamp(Vector3(0.0, 3.2, -1.1), Color(1.0, 0.82, 0.62), 1.8, 6.0, PracticalLight.Kind.STEADY)
	_lamp(Vector3(-4.7, 0.75, 2.7), Color(1.0, 0.66, 0.36), 0.9, 2.6, PracticalLight.Kind.STEADY)
	for x: float in [-4.4, 0.0, 4.4]:
		var wash := SpotLight3D.new()
		wash.light_color = Color(1.0, 0.84, 0.64)
		wash.light_energy = 9.0
		wash.spot_range = 7.0
		wash.spot_angle = 48.0
		wash.position = Vector3(x, 4.3, -2.3)
		add_child(wash)
		wash.look_at_from_position(to_global(wash.position), to_global(Vector3(x, 6.9, -0.3)))


func _lamp(pos: Vector3, color: Color, energy: float, reach: float, kind: PracticalLight.Kind) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = pos
	add_child(PracticalLight.make(light, kind))


# --- People ------------------------------------------------------------------

## Thrale's post behind window two, and places in the queue for the hands
## waiting at the others (NpcCast posts "jobs" and "jobs_line").
func _place_people() -> void:
	_post("jobs", Vector3(0.0, CLERK_STEP, COUNTER_Z + 1.0), Vector3(0.0, 1.6, 3.0))
	_post("jobs_line", Vector3(4.8, 0.0, 5.2), Vector3(4.8, 1.5, 7.0))
	_post("jobs_line", Vector3(-4.75, 0.0, 5.2), Vector3(-4.8, 1.5, 7.0))
	_post("jobs_line", Vector3(-4.9, 0.0, 4.05), Vector3(-4.8, 1.5, 7.0))
	# So the queue can go home at night, and come back.
	var room := NpcInterior.add(self, AABB(Vector3(-HALF, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, COUNTER_Z - FRONT_WALL)), Vector3(0.0, 0.0, -1.5), Vector3(0.0, 0.0, FRONT_WALL + 1.0))
	room.clearance = 0.25  # Between the cutter head and the rails.

	# The heavy on the door (DagboreGuard), put there by Megablock._post_guards.
	var guard := Marker3D.new()
	guard.name = "Dagbore"
	guard.position = GUARD_AT
	add_child(guard)
	guard.set_meta("company", "dagbore")
	guard.set_meta("face", to_global(GUARD_AT + Vector3(0.0, 1.6, -10.0)))
	guard.add_to_group(SecurityOfficer.GUARD_POST_GROUP)


func _post(task: String, pos: Vector3, face: Vector3) -> void:
	var spot := Marker3D.new()
	spot.name = task.to_pascal_case()
	spot.position = pos
	spot.set_meta("task", task)
	add_child(spot, true)
	spot.set_meta("face", to_global(face))
	spot.set_meta("customers", to_global(face))
	spot.add_to_group(Townsfolk.SPOT_GROUP)


# --- Helpers -----------------------------------------------------------------

func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


## Lettering in the company face, `height` metres to the line.
func _words(text: String, pos: Vector3, rot_y_deg: float, height: float, color: Color, weight := 700, align := HORIZONTAL_ALIGNMENT_CENTER, parent: Node3D = self) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = MenuStyle.font(weight)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.horizontal_alignment = align
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	parent.add_child(label)
	return label

class_name TailorNeon
extends Node3D
## What makes Kasuga the tailor's front shout: her grandmother's painted sign
## with neon bolted over it, a strip of moving letters down one side, tubes
## under the eave, and a hologram of the kimono turning on an arm, which has
## been about to be mended for years. Under all of it, the wiring.
##
## Goes out with the shop's lamps at curfew.

const PINK := Color(1.0, 0.12, 0.4)
const CYAN := Color(0.08, 0.75, 0.95)
const AMBER := Color(1.0, 0.55, 0.16)
const TICKER := "KASUGA TAILOR *** HEMS TAKEN UP *** RATIONS CUT? WAISTS TAKEN IN *** WE NEVER CLOSE. WE CAN'T *** "
const TICKER_FREE := "KASUGA TAILOR *** HEMS TAKEN UP *** THE GATE IS OPEN *** MIND THE PINS *** UNDER OWN MANAGEMENT *** "
const TICKER_LETTERS := 50
const HOLO_AT := Vector3(3.3, 5.05, -1.05)

var shop: KasugaTailor

var _lit: Node3D
var _failing: Array[Label3D] = []
var _ticker: Label3D
var _ghost: Node3D
var _time := 0.0
var _slip := 0.0


func _ready() -> void:
	_lit = Node3D.new()
	_lit.name = "Lit"
	add_child(_lit)
	shop.add_day_glow(_lit)
	_build_sign()
	_build_tubes()
	_build_ticker()
	_build_ghost()
	_build_wiring()


func _build_sign() -> void:
	# A tube copy of the painted letters, standing off them on pins.
	var letters := "仕立屋"
	for i in 3:
		var at := Vector3(-0.35 + (1 - i) * 1.5, 5.12, -0.335)
		var paint := TailorKit.words(self, letters[i], at + Vector3(0.0, 0.0, 0.026), 180.0, 1.32, Color(0.09, 0.035, 0.05))
		var halo := TailorKit.words(_lit, letters[i], at + Vector3(0.0, 0.0, 0.013), 180.0, 1.3, Color(0.62, 0.03, 0.2), false)
		var tube := TailorKit.words(_lit, letters[i], at, 180.0, 1.2, PINK.lerp(Color.WHITE, 0.12) * 1.15, false)
		for label: Label3D in [paint, halo, tube]:
			# Leaning back with the board.
			label.rotation.x = -0.05
		# They're too close together to be sorted by distance.
		paint.render_priority = 0
		halo.render_priority = 1
		tube.render_priority = 2
		if i == 2:
			_failing = [halo, tube]
	var latin := BoozerKit.text(_lit, "KASUGA TAILOR", Vector3(-0.35, 4.36, -0.37), 180.0, 96, CYAN, true, 0.21 / 96.0)
	latin.font = MenuStyle.font(700, 6)


## A run of glass tube with its clips, in the lit part.
func _tube(batch: MeshBatch, clips: MeshBatch, color: Color, points: Array[Vector3]) -> void:
	for i in points.size() - 1:
		batch.rod(TailorKit.neon(color), 0.022, points[i], points[i + 1], true)
		var middle := (points[i] + points[i + 1]) / 2.0
		for at: Vector3 in [points[i], middle]:
			clips.box(FurnitureKit.black_iron(), Vector3(0.045, 0.045, 0.07), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, 0.03)), false)


func _build_tubes() -> void:
	var tubes := MeshBatch.new()
	var clips := MeshBatch.new()
	# Round the sign, not quite all the way.
	_tube(tubes, clips, PINK, [Vector3(2.62, 4.6, -0.36), Vector3(2.62, 5.9, -0.3), Vector3(-3.32, 5.9, -0.3), Vector3(-3.32, 4.06, -0.4), Vector3(0.7, 4.06, -0.4)])
	_tube(tubes, clips, CYAN, [Vector3(2.45, 6.0, -0.3), Vector3(-3.1, 6.0, -0.3)])
	# Under the eave, over the bars.
	_tube(tubes, clips, CYAN, [Vector3(-3.25, 3.08, -0.4), Vector3(1.2, 3.08, -0.4)])
	_tube(tubes, clips, PINK, [Vector3(1.4, 3.08, -0.4), Vector3(3.25, 3.08, -0.4)])
	# Up the posts.
	for side: float in [-1.0, 1.0]:
		_tube(tubes, clips, PINK if side < 0.0 else CYAN, [Vector3(side * 3.42, 0.3, -0.08), Vector3(side * 3.42, 2.75, -0.08)])
	# Round the windows upstairs.
	for x: float in [-2.55, 2.55]:
		_tube(tubes, clips, AMBER if x < 0.0 else PINK, [Vector3(x - 1.08, 7.55, -0.07), Vector3(x - 1.08, 5.78, -0.07), Vector3(x + 1.08, 5.78, -0.07)])
	tubes.build(_lit, "Tubes", false)
	clips.build(self, "Clips", false)
	shop.add_day_light(shop.add_lamp("NeonPink", Vector3(1.0, 4.7, -1.9), PINK, 5.0, 7.5, PracticalLight.Kind.NEON))
	shop.add_day_light(shop.add_lamp("NeonCyan", Vector3(-1.4, 2.6, -1.5), CYAN, 4.0, 5.5))
	shop.add_day_light(shop.add_lamp("UpstairsGlow", Vector3(-1.6, 6.9, -1.3), AMBER.lerp(PINK, 0.3), 1.6, 4.4))


func _build_ticker() -> void:
	var case_batch := MeshBatch.new()
	case_batch.bevel_box(FukuGrime.dirty(Color(0.07, 0.075, 0.085), 0.5), Vector3(6.3, 0.27, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.13, -1.12)), 0.02, false)
	case_batch.box(MegablockKit.flat(Color(0.012, 0.01, 0.012), 0.3), Vector3(6.16, 0.19, 0.01), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.13, -1.183)), false)
	case_batch.build(self, "TickerCase", false)
	_ticker = BoozerKit.text(_lit, "", Vector3(0.0, 3.13, -1.192), 180.0, 64, AMBER, true, 0.17 / 64.0)
	_ticker.font = MenuStyle.font(700, 2)
	_ticker.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ticker.position.x = 3.02


## The kimono, in light, on a projector arm that sticks out for people
## coming along the row.
func _build_ghost() -> void:
	var arm := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	for y: float in [HOLO_AT.y - 1.0, HOLO_AT.y + 1.05]:
		arm.rod(iron, 0.03, Vector3(HOLO_AT.x, y, 0.0), Vector3(HOLO_AT.x, y, HOLO_AT.z), true)
		arm.rod(iron, 0.016, Vector3(HOLO_AT.x, y - 0.3, 0.0), Vector3(HOLO_AT.x, y, HOLO_AT.z * 0.6))
		arm.cylinder(MegablockKit.rusted_metal(), 0.27, 0.08, Transform3D(Basis.IDENTITY, Vector3(HOLO_AT.x, y, HOLO_AT.z)), true, false, 20)
	NewsKit.hang(arm, Vector3(HOLO_AT.x, HOLO_AT.y + 1.05, HOLO_AT.z), Vector3(HOLO_AT.x - 0.4, HOLO_AT.y + 1.6, 0.0), 0.3, 0.014)
	arm.build(self, "ProjectorArm")
	var rings := MeshBatch.new()
	for y: float in [HOLO_AT.y - 0.955, HOLO_AT.y + 1.005]:
		rings.cylinder(TailorKit.neon(CYAN), 0.2, 0.012, Transform3D(Basis.IDENTITY, Vector3(HOLO_AT.x, y, HOLO_AT.z)), true, false, 20)
	rings.build(_lit, "Rings", false)
	_ghost = Node3D.new()
	_ghost.name = "Ghost"
	_ghost.position = HOLO_AT
	_lit.add_child(_ghost)
	var body := MeshBatch.new()
	var blue := TailorKit.ghost(Color(0.05, 0.55, 0.8), 0.5)
	var rose := TailorKit.ghost(Color(0.95, 0.1, 0.4), 0.8)
	# Panels hung round nobody: skirt, bodice, sleeves, sash.
	body.prism(blue, PackedVector2Array([Vector2(-0.3, -0.85), Vector2(0.3, -0.85), Vector2(0.2, 0.18), Vector2(0.27, 0.68), Vector2(0.09, 0.75), Vector2(0.0, 0.52), Vector2(-0.09, 0.75), Vector2(-0.27, 0.68), Vector2(-0.2, 0.18)]), 0.2, Transform3D.IDENTITY, false)
	for side: float in [-1.0, 1.0]:
		body.prism(blue, PackedVector2Array([Vector2(0.24, 0.66), Vector2(0.27, 0.36), Vector2(0.3, -0.28), Vector2(0.62, -0.2), Vector2(0.6, 0.55)]), 0.07, Transform3D(Basis.IDENTITY if side > 0.0 else Basis(Vector3.UP, PI), Vector3.ZERO), false)
	body.box(rose, Vector3(0.43, 0.24, 0.23), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.13, 0.0)), false)
	body.box(rose, Vector3(0.24, 0.2, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.15)), false)
	for side: float in [-1.0, 1.0]:
		body.rod(rose, 0.012, Vector3(side * 0.09, 0.75, -0.11), Vector3(-side * 0.02, 0.26, -0.115))
	body.build(_ghost, "Kimono", false)
	shop.add_day_light(shop.add_lamp("GhostGlow", HOLO_AT + Vector3(0.0, 0.0, -0.4), CYAN, 3.2, 4.5))


func _build_wiring() -> void:
	var batch := MeshBatch.new()
	# Everything runs back to one box, which hums.
	for i in 11:
		var from := Vector3(-3.7 + (i % 4) * 0.06, 6.2 - i * 0.05, -0.06)
		var to := Vector3(-2.8 + i * 0.58, 4.0 + (i % 3) * 0.05 if i % 2 else 5.98, -0.22)
		NewsKit.hang(batch, from, to, 0.35 + 0.09 * (i % 4), 0.011 + 0.005 * (i % 3))
	for i in 5:
		NewsKit.hang(batch, Vector3(-3.8 + i * 0.045, 9.8, -0.05), Vector3(-3.72 + i * 0.05, 6.25, -0.06), 0.02, 0.018)
	for i in 4:
		NewsKit.hang(batch, Vector3(-3.9, 8.7 - i * 0.2, -0.1), Vector3(3.95, 8.9 - i * 0.24, -0.12), 0.5 + i * 0.16, 0.017)
	batch.build(self, "Wiring", false)
	GrimeKit.junction_box(self, Vector3(-3.66, 6.2, -0.02), 180.0, 1)
	GrimeKit.aircon_unit(self, Vector3(0.0, 6.85, -0.3), 180.0)
	GrimeKit.aircon_unit(self, Vector3(0.05, 9.05, -0.3), 180.0)
	MegablockKit.vent(self, Vector3(-2.3, 9.2, -0.05), 180.0, true, 0.8)
	MegablockKit.pipe_run(self, Vector3(3.8, 6.1, -0.12), Vector3(3.8, 10.0, -0.12), 0.07)


func _process(delta: float) -> void:
	if not _lit.is_visible_in_tree():
		return
	_time += delta
	# The last letter can't decide.
	var beat := fposmod(_time, 7.0)
	var on := beat > 1.6 or fposmod(beat * 9.0, 2.3) > 1.5
	for label in _failing:
		label.visible = on
	var words := TICKER_FREE if KasugaTailor.is_free() else TICKER
	var at := int(_time * 6.0) % words.length()
	var seen := (words + words).substr(at, TICKER_LETTERS)
	if _ticker.text != seen:
		_ticker.text = seen
	_ghost.rotation.y = _time * 0.5
	_slip -= delta
	if _slip < -4.5:
		_slip = 0.35
	# Loses its place now and then.
	_ghost.position.x = HOLO_AT.x + (0.09 * signf(sin(_time * 61.0)) if _slip > 0.0 else 0.0)
	_ghost.scale.y = 0.93 if _slip > 0.12 else 1.0

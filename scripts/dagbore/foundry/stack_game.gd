class_name StackGame
extends StationGame
## Stacking the castings that came out sound: they swing past over a pallet
## on the crane, and you let each one go. One that lands too far off the one
## under it goes over the side and cracks. The crane gets quicker as the
## stack gets higher.
##
## The node is on the floor in front of the pallet, with local +Z out to
## where the player stands.

const SWING := 1.55
const HANG := 3.55
const RAIL := 5.0
const PALLET := 0.16
const FULL := 5
## A casting stays on if it's within this part of its length of the one under.
const HOLDS := 0.46
const TRUE_WITHIN := 0.07
const DROP := 14.0
const FINISHED_AT := Vector3(2.9, 0.0, -1.5)

var pace := 0.0
var size := Vector3(0.9, 0.34, 0.5)
## Castings to stack.
var count := FULL
## How many are up, and landed dead square.
var kept := 0
var trues := 0
## Where the crane is along its rail.
var crane_x := 0.0

var _next := 0
var _phase := 0.0
var _hung: MeshInstance3D
var _falling := false
var _speed := 0.0
var _wait := 0.0
var _under := 0.0
var _placed: Array[MeshInstance3D] = []
var _grab: Node3D
var _cable: Node3D
var _finished: Node3D
## How far off square each one that stayed on was, and how many ran true.
var _offs: Array[float] = []
var _run := 0
var _bubble := 0.0
var order: Dictionary = {}


func _init() -> void:
	name = "Stack"
	job = 3
	title = "CASTING CRANE"
	how = "Let go when the bubble's in the middle. It lands where it's hanging"
	controls = [["LMB", ""], ["SPACE", "LET IT GO"]]
	stand = Vector3(-2.3, 0.0, 1.9)
	view_from = Vector3(0.0, 2.6, 6.7)
	view_at = Vector3(0.0, 1.62, 0.0)


func _ready() -> void:
	var iron := MegablockKit.metal_panel(Color(0.4, 0.27, 0.15))
	var dark := MegablockKit.metal_panel(Color(0.18, 0.17, 0.165))
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.24, RAIL, 0.24), _put(s * 3.4, RAIL / 2.0, -0.6))
		batch.rod(iron, 0.06, Vector3(s * 3.4, RAIL - 1.2, -0.6), Vector3(s * 2.3, RAIL, -0.3))
	batch.box(iron, Vector3(7.2, 0.34, 0.3), _put(0.0, RAIL + 0.1, -0.3), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(7.0, 0.1, 0.32), _put(0.0, RAIL + 0.1, -0.3), false)
	_pallet(batch, Vector3.ZERO)
	_pallet(batch, FINISHED_AT)
	batch.build(self, "Gantry")
	Scenery.blocker(self, Vector3(1.7, 2.4, 1.3), Vector3(0.0, 1.2, 0.0))
	var box := MeshBatch.new()
	box.bevel_box(iron, Vector3(0.5, 1.0, 0.34), _put(-2.3, 0.5, 1.15), 0.03)
	box.cylinder(MegablockKit.glow(Color(1.0, 0.2, 0.08), 2.0), 0.07, 0.05, _put(-2.3, 1.03, 1.15), true, false, 14)
	box.build(self, "Button")
	_grab = Node3D.new()
	_grab.name = "Grab"
	add_child(_grab)
	var claw := MeshBatch.new()
	claw.bevel_box(dark, Vector3(0.6, 0.16, 0.4), _put(0.0, 0.0, 0.0), 0.03, false)
	claw.cylinder(MegablockKit.metal_panel(Color(0.62, 0.36, 0.12)), 0.2, 0.2, _put(0.0, 0.16, 0.0), true, false, 16)
	claw.build(_grab, "Magnet")
	_cable = Node3D.new()
	add_child(_cable)
	var rope := MeshBatch.new()
	rope.rod(dark, 0.025, Vector3.ZERO, Vector3(0.0, 0.0, -1.0))
	rope.build(_cable, "Rope", false)
	_finished = Node3D.new()
	_finished.name = "Finished"
	_finished.position = FINISHED_AT
	add_child(_finished)
	_show_crane()


static func _pallet(batch: MeshBatch, at: Vector3) -> void:
	var timber := MegablockKit.flat(Color(0.27, 0.2, 0.14), 0.9)
	for k in 5:
		batch.box(timber, Vector3(1.5, 0.04, 0.17), _put(at.x, PALLET - 0.02, at.z - 0.44 + k * 0.22), false)
	for x: float in [-0.65, 0.0, 0.65]:
		batch.box(timber, Vector3(0.1, PALLET - 0.04, 1.05), _put(at.x + x, (PALLET - 0.04) / 2.0, at.z), false)


## The heats already done with, cooling on the other pallet.
func set_finished(castings: int) -> void:
	for old in _finished.get_children():
		old.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in castings:
		var made := FoundryKit.casting(size, 0.12)
		made.position = Vector3(rng.randf_range(-0.05, 0.05), PALLET + size.y * (i + 0.5), rng.randf_range(-0.03, 0.03))
		_finished.add_child(made)


func _begin() -> void:
	_clear()
	kept = 0
	trues = 0
	_next = 0
	_phase = randf() * TAU
	_wait = 0.5
	_offs.clear()
	_run = 0


func _abandon() -> void:
	_clear()


func _clear() -> void:
	for made in _placed:
		made.queue_free()
	_placed.clear()
	_offs.clear()
	if is_instance_valid(_hung):
		_hung.queue_free()
	_hung = null
	_falling = false
	_under = 0.0


## The top of the stack.
func top() -> float:
	return PALLET + kept * size.y


## Where the middle of the next one wants to be.
func target_x() -> float:
	return _under


func _play(delta: float) -> void:
	_phase += delta * (1.45 + 0.17 * _next + 0.5 * pace)
	crane_x = sin(_phase) * SWING
	_show_crane()
	if _falling:
		_speed += DROP * delta
		_hung.position.y -= _speed * delta
		if _hung.position.y <= top() + size.y / 2.0:
			_land()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _next >= count:
		_finish(float(kept) / maxf(count, 1.0), "%d OF %d ON THE STACK" % [kept, count])
		return
	if _hung == null:
		_hung = FoundryKit.casting(size, 0.75)
		add_child(_hung)
	_hung.position = Vector3(crane_x, HANG - size.y / 2.0, 0.0)
	_hung.rotation.z = -cos(_phase) * 0.07
	if holding:
		holding = false
		_by_hand = false
		_falling = true
		_speed = 0.0
		_hung.rotation.z = 0.0
		FoundryKit.play(self, "release", Vector3(crane_x, HANG, 0.0))


func _land() -> void:
	var off := _hung.position.x - _under
	var made := _hung
	_hung = null
	_falling = false
	_next += 1
	_wait = 0.55
	# The first has the whole pallet to land on.
	var holds := 0.62 if kept == 0 else size.x * HOLDS
	if absf(off) > holds:
		_go_over(made, signf(off))
		return
	made.position.y = top() + size.y / 2.0
	kept += 1
	_under = made.position.x
	_placed.append(made)
	_offs.append(off)
	made.create_tween().tween_method(func(heat: float) -> void: FoundryKit.warm(made, heat), 0.75, 0.35, 5.0)
	_player.call("shake", 0.7)
	FoundryKit.play(self, "stack_%d" % randi_range(1, 2), made.position, 1.0, 0.94 + 0.05 * kept)
	var at := on_screen(Vector3(_under, made.position.y, size.z / 2.0))
	jolt(0.55)
	burst(at, 26)
	if kept == 1:
		call_out("DOWN", FoundryArt.PALE, at - Vector2(0.0, 60.0), 24)
	elif absf(off) <= TRUE_WITHIN:
		trues += 1
		_run += 1
		burst(at, 40, 460.0)
		call_out("DEAD SQUARE" + ("  x%d" % _run if _run > 1 else ""), GOOD, at - Vector2(0.0, 60.0), 28 + 2 * mini(_run, 5))
	else:
		_run = 0
		call_out("HOLDING" if absf(off) < holds * 0.6 else "ONLY JUST", FoundryArt.PALE if absf(off) < holds * 0.6 else DagboreEmblem.EMBER, at - Vector2(0.0, 60.0), 22)


func _go_over(made: MeshInstance3D, side: float) -> void:
	_run = 0
	jolt(1.0)
	call_out("CRACKED", BAD, on_screen(Vector3(made.position.x, made.position.y, 0.0)) - Vector2(0.0, 50.0), 32)
	FoundryKit.play(self, "topple", made.position, 1.0)
	var tween := made.create_tween()
	var lands := Vector3(_under + side * (size.x + 0.55), size.x / 2.0, 0.25)
	tween.tween_property(made, "position:x", lands.x, 0.45)
	tween.parallel().tween_property(made, "rotation:z", -side * PI / 2.0, 0.45)
	tween.parallel().tween_property(made, "position:y", lands.y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(made, "position:z", lands.z, 0.45)
	tween.tween_interval(1.0)
	tween.tween_property(made, "scale", Vector3.ONE * 0.01, 0.3)
	tween.tween_callback(made.queue_free)


func _show_crane() -> void:
	var lean := -cos(_phase) * 0.12
	_grab.position = Vector3(crane_x, HANG + 0.08, 0.0)
	_grab.rotation.z = lean * 0.6
	var up := Vector3(crane_x + lean * 1.6, RAIL, -0.3) - (_grab.position + Vector3.UP * 0.25)
	_cable.transform = Transform3D(Basis.looking_at(up.normalized(), Vector3.BACK).scaled_local(Vector3(1.0, 1.0, up.length())), _grab.position + Vector3.UP * 0.25)


## A plumb line off the crane, a spirit level that shows how far over the pile
## it is, and the works order with the pile drawn up on it as it goes.
func _draw_gauge(canvas: Control, view: Vector2) -> void:
	if state == State.PLAY and _hung and not _falling:
		_draw_plumb(canvas)
	_draw_level(canvas, Vector2(view.x / 2.0 - 20.0, view.y - 134.0))
	_draw_order(canvas, Vector2(view.x - 168.0, 330.0))


func _off() -> float:
	return crane_x - _under


func _draw_plumb(canvas: Control) -> void:
	var true_now := absf(_off()) <= TRUE_WITHIN
	var tone := GOOD if true_now else Color(1.0, 0.95, 0.85, 0.7)
	var front := size.z / 2.0
	var from := on_screen(Vector3(crane_x, HANG - size.y, front))
	var to := on_screen(Vector3(crane_x, top(), front))
	canvas.draw_dashed_line(from, to, Color(0.0, 0.0, 0.0, 0.5), 6.0, 12.0)
	canvas.draw_dashed_line(from, to, tone, 2.5, 12.0)
	# Where it would land, and the middle of what it's landing on.
	var ghost := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.5, 0.0), Vector2(-0.5, 1.0), Vector2(0.5, 1.0), Vector2(0.5, 0.0)]:
		ghost.append(on_screen(Vector3(crane_x + corner.x * size.x, top() + corner.y * size.y, front)))
	canvas.draw_colored_polygon(ghost, Color(tone, 0.12))
	ghost.append(ghost[0])
	canvas.draw_polyline(ghost, Color(tone, 0.75), 2.0, true)
	var middle := on_screen(Vector3(_under, top(), front))
	canvas.draw_colored_polygon(PackedVector2Array([middle, middle + Vector2(-9.0, 16.0), middle + Vector2(9.0, 16.0)]), GOOD)


func _draw_level(canvas: Control, at: Vector2) -> void:
	var body := Rect2(at.x - 235.0, at.y - 32.0, 470.0, 64.0)
	FoundryArt.tube(canvas, body)
	for s: float in [-1.0, 1.0]:
		FoundryArt.bolt(canvas, at + Vector2(s * 214.0, 0.0), 7.0, s)
	var vial := Rect2(at.x - 180.0, at.y - 17.0, 360.0, 34.0)
	canvas.draw_rect(vial.grow(4.0), FoundryArt.BRASS_DARK)
	FoundryArt.gradient(canvas, vial, Color(0.42, 0.62, 0.12), Color(0.68, 0.88, 0.22))
	var off := clampf(_off() / (SWING + 0.2), -1.0, 1.0)
	_bubble = lerpf(_bubble, off, 0.55)
	var ready := _hung != null and not _falling and state == State.PLAY
	var square := ready and absf(_off()) <= TRUE_WITHIN
	var reach := vial.size.x / 2.0 - 26.0
	# Between these it'll stay on; between the inner pair it's dead square.
	var holds := (0.62 if kept == 0 else size.x * HOLDS) / (SWING + 0.2) * reach
	canvas.draw_rect(Rect2(at.x - holds, vial.position.y, holds * 2.0, vial.size.y), Color(1.0, 1.0, 1.0, 0.16))
	var bubble := at + Vector2(_bubble * reach, -2.0)
	canvas.draw_set_transform(bubble, 0.0, Vector2(1.5, 0.75))
	canvas.draw_circle(Vector2(0.0, 2.0), 17.0, Color(0.2, 0.32, 0.03, 0.7), true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, 16.0, Color(0.93, 1.0, 0.72) if not square else Color.WHITE, true, -1.0, true)
	canvas.draw_circle(Vector2(-5.0, -5.0), 5.0, Color(1.0, 1.0, 1.0, 0.95), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	for s: float in [-1.0, 1.0]:
		canvas.draw_line(at + Vector2(s * 27.0, -17.0), at + Vector2(s * 27.0, 17.0), FoundryArt.INK, 3.0)
		canvas.draw_line(at + Vector2(s * holds, -17.0), at + Vector2(s * holds, 17.0), Color(FoundryArt.INK, 0.5), 1.5)
	canvas.draw_rect(Rect2(vial.position + Vector2(6.0, 4.0), Vector2(vial.size.x - 12.0, 5.0)), Color(1.0, 1.0, 1.0, 0.35))
	if square:
		canvas.draw_rect(vial.grow(5.0), GOOD, false, 4.0)


## The works order, pinned up crooked: what it's for, and the pile in pencil.
func _draw_order(canvas: Control, at: Vector2) -> void:
	canvas.draw_set_transform(at, 0.035)
	var sheet := Rect2(-126.0, -170.0, 252.0, 340.0)
	FoundryArt.paper(canvas, sheet)
	var ink := FoundryArt.INK
	DagboreEmblem.draw_badge(canvas, Vector2(-96.0, -136.0), 13.0, 0.0, Color(ink, 0.8))
	var font := MenuStyle.font(900, 1)
	FoundryArt.write(canvas, font, Vector2(-68.0, -138.0), "WORKS ORDER", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	FoundryArt.write(canvas, MenuStyle.font(600), Vector2(-68.0, -122.0), "NUMBER TWO LINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(ink, 0.7))
	canvas.draw_line(Vector2(-112.0, -108.0), Vector2(112.0, -108.0), ink, 2.0)
	FoundryArt.write(canvas, font, Vector2(-112.0, -90.0), order.get("name", ""), HORIZONTAL_ALIGNMENT_LEFT, 226.0, 13, FoundryArt.STAMP_RED)
	canvas.draw_multiline_string(MenuStyle.font(600), Vector2(-112.0, -74.0), order.get("note", ""), HORIZONTAL_ALIGNMENT_LEFT, 226.0, 9, 2, Color(ink, 0.75), TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, FoundryArt.sharpness)
	# The pile, to scale.
	var pencil := Color(0.2, 0.19, 0.24, 0.85)
	var foot := 112.0
	var scale := minf(118.0 / size.x, 150.0 / (size.y * FULL))
	canvas.draw_dashed_line(Vector2(0.0, -44.0), Vector2(0.0, foot + 8.0), Color(FoundryArt.STAMP_RED, 0.6), 1.5, 7.0)
	canvas.draw_line(Vector2(-88.0, foot), Vector2(88.0, foot), pencil, 3.0)
	var x := 0.0
	var first := _placed[0].position.x if not _placed.is_empty() else 0.0
	for i in count:
		var tall := size.y * scale
		if i < _offs.size():
			x = _placed[i].position.x - first
		var box := Rect2(x * scale - size.x * scale / 2.0, foot - tall * (i + 1), size.x * scale, tall)
		if i < _offs.size():
			canvas.draw_rect(box, Color(pencil, 0.22))
			for k in int(box.size.x / 9.0):
				canvas.draw_line(Vector2(box.position.x + k * 9.0, box.end.y), Vector2(box.position.x + k * 9.0 + 9.0, box.position.y), Color(pencil, 0.3), 1.0)
			canvas.draw_rect(box, pencil, false, 2.0)
			if i > 0 and absf(_offs[i]) <= TRUE_WITHIN:
				FoundryArt.mark(canvas, Vector2(100.0, box.get_center().y), true, 7.0, Color(0.1, 0.42, 0.14), 3.0)
		else:
			canvas.draw_rect(box, Color(pencil, 0.25), false, 1.0)
	# One mark for each that's come down.
	for i in count:
		var spot := Vector2(-96.0 + i * 24.0, 146.0)
		canvas.draw_rect(Rect2(spot - Vector2(8.0, 8.0), Vector2(16.0, 16.0)), Color(ink, 0.7), false, 1.5)
		if i < _next:
			FoundryArt.mark(canvas, spot, i < kept, 9.0, Color(0.1, 0.42, 0.14) if i < kept else FoundryArt.STAMP_RED, 3.5)
	FoundryArt.write(canvas, font, Vector2(30.0, 151.0), "%d / %d" % [kept, count], HORIZONTAL_ALIGNMENT_RIGHT, 82.0, 15, ink)
	FoundryArt.bolt(canvas, Vector2(0.0, -158.0), 6.0)
	canvas.draw_set_transform(Vector2.ZERO)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

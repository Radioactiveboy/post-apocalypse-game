class_name SkimGame
extends StationGame
## Raking the slag off a ladle before it's poured: crusts of it float on the
## metal, and everything you can push over the lip is one less flaw in the
## castings. The metal's cooling all the while. What share of the slag you
## cleared is how fussy PourGame is about the line.
##
## The node is on the floor under the ladle, which tips toward local +X;
## the slag pot is under its lip.

signal tally_found

## How far from the middle slag can float, and the way out at the lip
## (radians either side of +X).
const POOL := 0.8
const GATE := 0.44
const RAKE := 0.15
const COUNT := 8
const COOLING := 26.0
## The rake can't be whipped about faster than this (m/s).
const RAKE_SPEED := 3.2
## What a whole ladle's slag weighs, and how soon after one piece the next
## has to go for it to count as a run.
const KILOS := 96.0
const RUN_TIME := 3.0

var ladle: FoundryLadle
var pace := 0.0
## There's something in this lot that isn't slag.
var with_tally := false
## Each is {at: Vector2 (x, z), r, node, spin}.
var crusts: Array[Dictionary] = []
var rake := Vector2(0.0, 0.5)

var _wanted := Vector2(0.0, 0.5)
var _last := Vector2.ZERO
var _whole := 0.0
var _gone := 0.0
## Pieces over the lip one after another, and since the last.
var _run := 0
var _run_left := 0.0
## The scale: what it shows, and how it's bouncing.
var _weighed := 0.0
var _bounce := 0.0
var _shaft: Node3D
var _head: Node3D
var _sound_in := 0.0
var _sparks: CPUParticles3D
static var _slag: StandardMaterial3D


func _init() -> void:
	name = "Skim"
	job = 1
	title = "NUMBER TWO LADLE"
	how = "Get behind the slag and push it over the lip, before the metal sets"
	controls = [["MOUSE", ""], ["WASD", "MOVE THE RAKE"], ["LMB", ""], ["SPACE", "HOLD TO DIG IN"]]
	stand = Vector3(0.0, 0.0, 1.95)
	view_from = Vector3(0.2, 4.1, 1.75)
	view_at = Vector3(0.3, 1.0, 0.42)


func _ready() -> void:
	var iron := MegablockKit.metal_panel(Color(0.25, 0.22, 0.2))
	var batch := MeshBatch.new()
	# The cradle the ladle sits down in, and the pot for what comes off it.
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(iron, Vector3(1.5, 0.5, 0.16), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, s * 1.02)), 0.03, false)
		batch.bevel_box(iron, Vector3(0.16, 0.5, 1.9), Transform3D(Basis.IDENTITY, Vector3(s * 1.0, 0.25, 0.0)), 0.03, false)
	FoundryKit.lathe(batch, iron, PackedVector2Array([Vector2(0.4, 0.0), Vector2(0.62, 0.72), Vector2(0.54, 0.72), Vector2(0.46, 0.4), Vector2(0.0, 0.46)]), Transform3D(Basis.IDENTITY, Vector3(1.75, 0.0, 0.0)), 22)
	batch.cylinder(FoundryKit.molten(0.42), 0.5, 0.02, Transform3D(Basis.IDENTITY, Vector3(1.75, 0.52, 0.0)), true, false, 20)
	batch.build(self, "Cradle")
	Scenery.blocker(self, Vector3(3.6, 2.4, 2.2), Vector3(0.6, 1.2, 0.0))
	# Rakes stood in a rack beside it.
	var rack := MeshBatch.new()
	for k in 3:
		var foot := Vector3(-1.9 + k * 0.22, 0.0, 0.5)
		rack.rod(iron, 0.016, foot, foot + Vector3(0.1, 2.3, -0.7))
		rack.box(iron, Vector3(0.3, 0.12, 0.03), Transform3D(Basis.IDENTITY, foot + Vector3(0.1, 2.32, -0.7)), false)
	rack.box(iron, Vector3(0.9, 0.06, 0.1), Transform3D(Basis.IDENTITY, Vector3(-1.6, 1.7, 0.0)), false)
	rack.rod(iron, 0.03, Vector3(-2.0, 0.0, -0.05), Vector3(-2.0, 1.7, -0.05))
	rack.rod(iron, 0.03, Vector3(-1.2, 0.0, -0.05), Vector3(-1.2, 1.7, -0.05))
	rack.build(self, "Rakes", false)
	_build_rake()


func _build_rake() -> void:
	var iron := MegablockKit.metal_panel(Color(0.42, 0.38, 0.35))
	_head = Node3D.new()
	_head.name = "Rake"
	_head.visible = false
	add_child(_head)
	var batch := MeshBatch.new()
	batch.bevel_box(iron, Vector3(0.36, 0.14, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), 0.01, false)
	batch.build(_head, "Head")
	_shaft = Node3D.new()
	_head.add_child(_shaft)
	var pole := MeshBatch.new()
	pole.rod(iron, 0.018, Vector3.ZERO, Vector3(0.0, 0.0, -1.0))
	pole.build(_shaft, "Pole")
	_sparks = FoundryKit.sparks(18, Vector3.UP, 1.6)
	_head.add_child(_sparks)


func surface() -> float:
	return ladle.position.y + ladle.surface_y() if ladle else 1.0


## Puts a fresh crust on the metal, whether or not anyone's raking it yet.
func lay_slag() -> void:
	clear_slag()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_whole = 0.0
	_gone = 0.0
	for i in COUNT:
		var r := rng.randf_range(0.14, 0.23)
		var a := TAU * i / COUNT + rng.randf_range(-0.2, 0.2)
		var out := 0.12 if i == 0 else rng.randf_range(0.38, 0.56)
		crusts.append({"at": Vector2(cos(a), sin(a)) * out, "r": r, "node": _build_crust(r, rng, i == 0 and with_tally), "spin": rng.randf_range(-0.3, 0.3), "tally": i == 0 and with_tally})
		_whole += r * r
	for k in 12:
		_settle()
	_place_crusts(0.0)


func clear_slag() -> void:
	for crust in crusts:
		(crust["node"] as Node3D).queue_free()
	crusts.clear()


func _build_crust(r: float, rng: RandomNumberGenerator, tally: bool) -> Node3D:
	if _slag == null:
		_slag = Scenery.flat(Color(0.075, 0.055, 0.05), 0.85)
		_slag.emission_enabled = true
		_slag.emission = Color(0.5, 0.06, 0.0)
		_slag.emission_energy_multiplier = 0.35
	var outline := PackedVector2Array()
	var glow := PackedVector2Array()
	for k in 11:
		var out := Vector2.from_angle(TAU * k / 11.0) * r * rng.randf_range(0.82, 1.12)
		outline.append(out)
		glow.append(out * 1.14)
	var node := Node3D.new()
	add_child(node)
	var lying := Basis(Vector3.RIGHT, -PI / 2.0)
	var batch := MeshBatch.new()
	batch.prism(_slag, outline, 0.05, Transform3D(lying, Vector3(0.0, 0.025, 0.0)), false)
	batch.prism(MegablockKit.glow(Color(1.0, 0.28, 0.04), 1.6), glow, 0.02, Transform3D(lying, Vector3(0.0, 0.004, 0.0)), false)
	for k in 3:
		batch.box(_slag, Vector3(r, 0.06, r * 0.7) * rng.randf_range(0.4, 0.8), Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.4, rng.randf() * TAU, rng.randf() * 0.4)), Vector3(rng.randf_range(-0.4, 0.4) * r, 0.05, rng.randf_range(-0.4, 0.4) * r)), false)
	if tally:
		batch.cylinder(MegablockKit.metal_panel(Color(0.95, 0.68, 0.25)), 0.055, 0.014, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(0.02, 0.1, 0.03)), true, false, 18)
	batch.build(node, "Crust", false)
	return node


func _begin() -> void:
	if crusts.size() < COUNT:
		lay_slag()
	rake = Vector2(0.0, 0.62)
	_wanted = rake
	_last = rake
	_head.visible = true
	_player.get_node("Model").visible = false
	_run = 0
	_run_left = 0.0
	_weighed = 0.0
	_bounce = 0.0
	ladle.hooked = false


func _abandon() -> void:
	_put_down()
	lay_slag()


func _put_down() -> void:
	_head.visible = false
	_sparks.emitting = false
	ladle.hooked = true
	if is_instance_valid(_player):
		_player.get_node("Model").visible = true


func nudge(by: Vector2) -> void:
	_wanted = (_wanted + by).limit_length(POOL + 0.12)


func cleared() -> float:
	return _gone / _whole if _whole > 0.0 else 0.0


func _play(delta: float) -> void:
	_run_left -= delta
	_bounce += ((cleared() - _weighed) * 90.0 - _bounce * 5.0) * delta
	_weighed += _bounce * delta
	var left := RAKE_SPEED * delta
	# In short steps, so the rake can't jump over anything.
	while left > 0.0:
		var step := minf(left, 0.04)
		left -= step
		rake = rake.move_toward(_wanted, step)
		if holding:
			_push()
		_settle()
	for i in range(crusts.size() - 1, -1, -1):
		if (crusts[i]["at"] as Vector2).x > POOL * 0.93:
			_over_the_lip(i)
	_place_crusts(delta)
	_show_rake(delta)
	ladle.heat = lerpf(1.0, 0.72, time / COOLING)
	if crusts.is_empty() or time >= COOLING:
		_put_down()
		for crust in crusts:
			if crust["tally"]:
				tally_found.emit()
		var grade := cleared()
		_finish(grade, "CLEAN AS A PLATE" if grade > 0.97 else ("CLEAN ENOUGH" if grade >= 0.5 else "THAT'LL SHOW IN THE CASTING"))


## The rake shoves whatever it's up against.
func _push() -> void:
	for crust in crusts:
		var apart: Vector2 = crust["at"] - rake
		var reach: float = crust["r"] * 0.9 + RAKE
		if apart.length() < reach:
			crust["at"] = rake + (apart.normalized() if apart.length() > 0.001 else Vector2.RIGHT) * reach


## Slag keeps off slag, and stays in the ladle unless it's at the lip.
func _settle() -> void:
	for i in crusts.size():
		for j in range(i + 1, crusts.size()):
			var apart: Vector2 = crusts[j]["at"] - crusts[i]["at"]
			var gap: float = (crusts[i]["r"] + crusts[j]["r"]) * 0.92 - apart.length()
			if gap > 0.0:
				var shove := (apart.normalized() if apart.length() > 0.001 else Vector2.RIGHT) * gap * 0.5
				crusts[i]["at"] -= shove
				crusts[j]["at"] += shove
	for crust in crusts:
		var at: Vector2 = crust["at"]
		if at.x > 0.0 and absf(at.angle()) < GATE:
			continue
		crust["at"] = at.limit_length(POOL - crust["r"] * 0.75)


func _place_crusts(delta: float) -> void:
	for crust in crusts:
		var node := crust["node"] as Node3D
		var at: Vector2 = crust["at"]
		node.position = Vector3(at.x, surface() + 0.012 + 0.006 * sin(time * 2.0 + at.x * 9.0), at.y)
		node.rotate_y(crust["spin"] * delta)


func _over_the_lip(i: int) -> void:
	var crust := crusts[i]
	crusts.remove_at(i)
	_gone += float(crust["r"]) ** 2
	var node := crust["node"] as Node3D
	var tween := node.create_tween()
	tween.tween_property(node, "position", Vector3(1.32, surface() + 0.02, node.position.z * 0.6), 0.16)
	tween.tween_property(node, "position", Vector3(1.72, 0.56, node.position.z * 0.5), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(node, "rotation:z", -1.4, 0.34)
	tween.tween_callback(FoundryKit.play.bind(self, "slag_%d" % randi_range(1, 2), Vector3(1.75, 0.6, 0.0), 0.0))
	tween.tween_property(node, "scale", Vector3.ONE * 0.5, 0.4)
	tween.tween_callback(node.queue_free)
	_run = _run + 1 if _run_left > 0.0 else 1
	_run_left = RUN_TIME
	var lip := on_screen(Vector3(1.3, surface(), 0.0))
	burst(lip, 18 + 8 * _run)
	jolt(0.3 + 0.1 * _run)
	call_out("%d KG" % roundi(float(crust["r"]) ** 2 / _whole * KILOS) + ("   x%d" % _run if _run > 1 else ""), FoundryArt.PALE if _run < 3 else GOOD, lip - Vector2(-30.0, 40.0), 22 + mini(_run, 5) * 2)
	if crust["tally"]:
		tally_found.emit()
		call_out("THAT ISN'T SLAG", FoundryArt.BRASS, lip - Vector2(-30.0, 92.0), 24)


func _show_rake(delta: float) -> void:
	var lift := 0.0 if holding else 0.22
	_head.position = Vector3(rake.x, lerpf(_head.position.y, surface() + lift, 1.0 - exp(-delta * 14.0)), rake.y)
	_shaft.look_at_from_position(_head.global_position, to_global(Vector3(rake.x * 0.4 + 0.25, 2.5, 2.7)))
	_shaft.scale.z = 2.6
	var moved := rake.distance_to(_last) / maxf(delta, 0.001)
	_last = rake
	_sparks.emitting = holding and moved > 0.4
	_sound_in -= delta
	if holding and moved > 0.5 and _sound_in <= 0.0:
		_sound_in = 0.4
		FoundryKit.play(self, "scrape_%d" % randi_range(1, 3), _head.position, -7.0)


func _scorching() -> float:
	return 0.35 * (1.0 - time / COOLING)


## Marked out on the ladle itself: how long the metal's got round the rim,
## the way out at the lip and what the rake will catch. The slag goes on a
## spring balance.
func _draw_gauge(canvas: Control, view: Vector2) -> void:
	var left := clampf(1.0 - time / COOLING, 0.0, 1.0)
	if state == State.PLAY:
		_draw_rim(canvas, left)
		_draw_way_out(canvas)
		_draw_reach(canvas)
	_draw_scale(canvas, Vector2(view.x - 150.0, 150.0), minf(view.y - 300.0, 420.0))


func _around(angle: float, out: float) -> Vector2:
	return on_screen(Vector3(cos(angle) * out, surface() + 0.22, sin(angle) * out))


func _draw_rim(canvas: Control, left: float) -> void:
	const TICKS := 48
	var span := PI - GATE
	for k in TICKS:
		var part := (k + 0.5) / TICKS
		# From the back of the ladle round both ways to the lip.
		var angle := PI + (part - 0.5) * 2.0 * span
		var far := absf(part - 0.5) * 2.0
		var lit := far < left
		var tone := FoundryArt.heat_color(0.45 + left * 0.45) if lit else Color(0.25, 0.32, 0.4, 0.75)
		if lit and left < 0.3 and int(time * 6.0) % 2 == 0:
			tone = BAD
		canvas.draw_line(_around(angle, 1.05), _around(angle, 1.17 if k % 4 else 1.23), Color(0.0, 0.0, 0.0, 0.6), 9.0, true)
		canvas.draw_line(_around(angle, 1.05), _around(angle, 1.17 if k % 4 else 1.23), tone, 5.0, true)
	var at := _around(PI, 1.75)
	FoundryArt.plate(canvas, Rect2(at.x - 78.0, at.y - 20.0, 156.0, 32.0), 7.0, false)
	FoundryArt.centred(canvas, at + Vector2(0.0, 1.5), "SETS IN %d" % ceili(left * COOLING), 14, FoundryArt.PALE if left > 0.3 else BAD, 900)


func _draw_way_out(canvas: Control) -> void:
	for k in 4:
		var x := 0.86 + k * 0.2
		var glow := 0.25 + 0.75 * maxf(sin(time * 6.0 - k * 1.1), 0.0)
		var arrow := PackedVector2Array([on_screen(Vector3(x, surface() + 0.14, -0.15)), on_screen(Vector3(x + 0.13, surface() + 0.14, 0.0)), on_screen(Vector3(x, surface() + 0.14, 0.15))])
		canvas.draw_polyline(arrow, Color(0.0, 0.0, 0.0, 0.5 * glow), 10.0, true)
		canvas.draw_polyline(arrow, Color(GOOD, glow), 5.0, true)


func _draw_reach(canvas: Control) -> void:
	const PARTS := 24
	for k in PARTS:
		if not holding and k % 2 == 0:
			continue
		var a := Vector2.from_angle(TAU * k / PARTS + time * 1.5) * RAKE
		var b := Vector2.from_angle(TAU * (k + 1) / PARTS + time * 1.5) * RAKE
		var from := on_screen(Vector3(rake.x + a.x, surface() + 0.04, rake.y + a.y))
		var to := on_screen(Vector3(rake.x + b.x, surface() + 0.04, rake.y + b.y))
		canvas.draw_line(from, to, Color(0.0, 0.0, 0.0, 0.6), 7.0, true)
		canvas.draw_line(from, to, Color(1.0, 1.0, 1.0) if holding else Color(0.75, 0.9, 1.0, 0.8), 3.5 if holding else 2.0, true)


## A spring balance with the slag pot on its hook. The further down it's
## pulled, the cleaner the ladle.
func _draw_scale(canvas: Control, at: Vector2, tall: float) -> void:
	var drop := clampf(_weighed, -0.02, 1.05)
	var body := Rect2(at.x - 46.0, at.y, 92.0, tall)
	canvas.draw_line(Vector2(at.x, 0.0), at, Color(0.07, 0.06, 0.05), 6.0)
	FoundryArt.plate(canvas, body, 14.0)
	var slot := Rect2(at.x - 13.0, at.y + 78.0, 26.0, tall - 124.0)
	canvas.draw_rect(slot.grow(3.0), FoundryArt.BRASS_DARK)
	canvas.draw_rect(slot, Color(0.045, 0.035, 0.03))
	var point := slot.position.y + 14.0 + (slot.size.y - 28.0) * drop
	# The spring.
	var coil := PackedVector2Array()
	for k in 29:
		coil.append(Vector2(at.x + (8.0 if k % 2 else -8.0), lerpf(slot.position.y, point, k / 28.0)))
	canvas.draw_polyline(coil, Color(0.7, 0.7, 0.72), 2.0, true)
	var hook := body.end.y + 8.0 + 26.0 * drop
	canvas.draw_line(Vector2(at.x, point), Vector2(at.x, hook), Color(0.6, 0.58, 0.55), 4.0)
	# Its marks: half is good enough.
	for k in 11:
		var y := slot.position.y + 14.0 + (slot.size.y - 28.0) * k / 10.0
		var long := 14.0 if k % 5 == 0 else 8.0
		for s: float in [-1.0, 1.0]:
			canvas.draw_line(Vector2(at.x + s * 18.0, y), Vector2(at.x + s * (18.0 + long), y), GOOD if k >= 5 else FoundryArt.BRASS, 2.0)
	for s: float in [-1.0, 1.0]:
		var tip := Vector2(at.x + s * 15.0, point)
		canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(s * 15.0, -8.0), tip + Vector2(s * 15.0, 8.0)]), GOOD if drop >= 0.5 else DagboreEmblem.EMBER)
	canvas.draw_line(Vector2(at.x - 15.0, point), Vector2(at.x + 15.0, point), Color.WHITE, 3.0)
	FoundryArt.drums(canvas, Vector2(at.x, at.y + 38.0), maxf(roundf(cleared() * KILOS), 0.0), 3, 20)
	FoundryArt.centred(canvas, Vector2(at.x, at.y + 71.0), "KG OF SLAG", 9, FoundryArt.BRASS, 800, 1)
	FoundryArt.centred(canvas, Vector2(at.x, body.end.y - 21.0), "SPOTLESS", 8, GOOD if cleared() > 0.97 else FoundryArt.BRASS, 800, 1)
	# The pot, filling.
	var pot := Rect2(at.x - 34.0, hook + 22.0, 68.0, 44.0)
	canvas.draw_polyline(PackedVector2Array([Vector2(pot.position.x, pot.position.y), Vector2(at.x, hook), Vector2(pot.end.x, pot.position.y)]), Color(0.5, 0.48, 0.45), 3.0, true)
	canvas.draw_colored_polygon(PackedVector2Array([pot.position, Vector2(pot.end.x, pot.position.y), Vector2(pot.end.x - 9.0, pot.end.y), Vector2(pot.position.x + 9.0, pot.end.y)]), FoundryArt.IRON_LIT)
	FoundryArt.pool(canvas, Rect2(pot.position.x + 10.0, pot.position.y + 4.0, 48.0, 36.0), cleared(), 0.5, time, 1.5)
	canvas.draw_line(pot.position + Vector2(-4.0, 0.0), Vector2(pot.end.x + 4.0, pot.position.y), FoundryArt.BRASS, 4.0, true)

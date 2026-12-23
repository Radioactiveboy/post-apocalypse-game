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
var _shaft: Node3D
var _head: Node3D
var _sound_in := 0.0
var _sparks: CPUParticles3D
static var _slag: StandardMaterial3D


func _init() -> void:
	name = "Skim"
	title = "NUMBER TWO LADLE  //  SKIM"
	how = "MOUSE or WASD moves the rake. Hold LEFT MOUSE or SPACE to put it in, and push the slag off the right-hand lip."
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
	if crust["tally"]:
		tally_found.emit()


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


func _draw_gauge(_canvas: Control, area: Rect2, unit: float) -> void:
	var bar := Rect2(area.position + Vector2(96.0, 8.0) * unit, Vector2(area.size.x - 96.0 * unit, 24.0 * unit))
	_caption(area.position + Vector2(0.0, 26.0) * unit, "CLEARED", unit)
	_draw_bar(bar, cleared(), Vector2(0.5, 1.0), DagboreEmblem.EMBER, unit)
	bar.position.y += 38.0 * unit
	bar.size.y = 12.0 * unit
	var left := 1.0 - time / COOLING
	_caption(area.position + Vector2(0.0, 57.0) * unit, "COOLING", unit, PAPER if left > 0.25 else BAD)
	_draw_bar(bar, left, Vector2.ZERO, Color(0.4, 0.55, 0.75).lerp(Color(1.0, 0.5, 0.15), left), unit)

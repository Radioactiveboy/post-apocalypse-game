class_name PourGame
extends StationGame
## Filling moulds as they come down the belt: hold to tip the ladle, let go
## to right it, and leave the metal between the marks. The ladle takes a
## moment to come back up, so you let go before it's there. Moulds come in
## different widths, and don't wait for ever.
##
## Metal that was melted badly (BlastGame) runs thick, so the ladle's slower
## to stop. Slag left in it (SkimGame) means a mould has to be fuller to pass.
##
## The node is on the floor by the belt, under the pouring lip; the belt runs
## along X, toward +X, and local +Z is where the player stands.

const MOULDS := 5
const GAP := 1.75
const BELT := Vector2(-6.6, 9.0)
const BELT_Y := 0.5
const DEEP := 0.4
const WALL := 0.07
const MOVE_TIME := 1.15
const DWELL := 8.0
## Full to the mark and still for this long, a mould's done.
const STILL := 0.6
const FLASH := 1.04
const TIP := 1.6
## The ladle starts to run when it's tipped this far.
const RUNS_AT := 0.32
## Full to between here and the brim is as good as it gets.
const BRIM := 0.97
const RATE := 0.52
## Where the ladle hangs to pour.
const HANG := Vector3(-1.12, 2.4, 0.0)

var ladle: FoundryLadle
var pace := 0.0
## How the last two jobs went, 0 to 1.
var melt := 1.0
var skim := 1.0
var size := Vector3(0.9, 0.34, 0.5)
## Each is {node, metal, wide, fill, sound (null until it's done)}.
var moulds: Array[Dictionary] = []
var current := 0

var _moving := 0.0
var _dwell := 0.0
var _run := 0
## What the sight glass is draining away while the belt moves.
var _last_fill := 0.0
var _still := 0.0
var _belt: Node3D
var _stream: MeshInstance3D
var _stream_skin: ShaderMaterial
var _splash: CPUParticles3D
var _glow: OmniLight3D
var _sound: AudioStreamPlayer3D
var _rollers: Array[Node3D] = []


func _init() -> void:
	name = "Pour"
	job = 2
	title = "NUMBER TWO LADLE"
	how = "Fill it to the green, and let go early: it runs until the ladle's upright"
	controls = [["LMB", ""], ["SPACE", "HOLD TO TIP THE LADLE"]]
	stand = Vector3(1.9, 0.0, 1.35)
	view_from = Vector3(0.5, 2.35, 3.9)
	view_at = Vector3(-0.1, 1.2, 0.0)


func _ready() -> void:
	_build_belt()
	_belt = Node3D.new()
	_belt.name = "Moulds"
	add_child(_belt)
	_stream_skin = FoundryKit.molten(1.0, Vector2(0.0, 3.4))
	var stream := MeshBatch.new()
	stream.cylinder(_stream_skin, 1.0, 1.0, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.5, 0.0)), false, false, 12)
	_stream = stream.build(self, "Stream", false)
	_stream.visible = false
	_splash = FoundryKit.sparks(40, Vector3.UP, 3.2)
	add_child(_splash)
	_glow = OmniLight3D.new()
	_glow.light_color = FoundryKit.HOT
	_glow.light_energy = 0.0
	_glow.visible = false
	_glow.omni_range = 6.0
	add_child(_glow)
	_sound = FoundryKit.loop(self, "pour_loop", Vector3(0.0, 1.0, 0.0))
	lay_moulds()


## Empty moulds, waiting.
func lay_moulds() -> void:
	for mould in moulds:
		(mould["node"] as Node3D).queue_free()
	moulds.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in MOULDS:
		moulds.append(_build_mould(rng.randf_range(0.8, 1.3)))
	current = 0
	_moving = 0.0
	_place_belt()


## The mark to fill to: from, to.
func band() -> Vector2:
	return Vector2(lerpf(0.94, 0.84, skim), 1.0)


## Moulds that came out sound.
func sound_ones() -> int:
	return moulds.filter(func(mould: Dictionary) -> bool: return mould["sound"] == true).size()


func _begin() -> void:
	lay_moulds()
	_dwell = 0.0
	_still = 0.0
	_run = 0
	_last_fill = 0.0
	ladle.level = 0.92


func _abandon() -> void:
	ladle.tilt = 0.0
	_show_stream(0.0)
	lay_moulds()


## How hard it's running, 0 to 1.
func _flow() -> float:
	return smoothstep(RUNS_AT, 1.0, ladle.tilt)


func _play(delta: float) -> void:
	ladle.tilt += (TIP if holding else -1.0 / lerpf(0.8, 0.46, melt)) * delta
	var flow := _flow()
	ladle.level = maxf(ladle.level - flow * delta * 0.075, 0.12)
	_show_stream(flow)
	if _moving > 0.0:
		_moving = maxf(_moving - delta / MOVE_TIME, 0.0)
		_place_belt()
		if _moving <= 0.0 and current >= moulds.size():
			_done()
		return
	var mould := moulds[current]
	mould["fill"] += flow * delta * RATE / float(mould["wide"])
	_show_fill(mould)
	_dwell += delta * (1.0 + pace * 0.3)
	_still = 0.0 if flow > 0.0 or holding else _still + delta
	var fill: float = mould["fill"]
	if fill > FLASH + 0.1 or _dwell >= DWELL or (_still >= STILL and fill >= band().x):
		_judge(mould)


func _judge(mould: Dictionary) -> void:
	var good: bool = mould["fill"] >= band().x and mould["fill"] <= FLASH
	mould["sound"] = good
	(mould["lamp"] as StandardMaterial3D).emission = GOOD if good else BAD
	FoundryKit.play(self, "good" if good else "bad", Vector3(0.0, 1.0, 0.0), -3.0, 1.0 + 0.06 * current)
	FoundryKit.play(self, "belt", Vector3(0.0, 0.5, 0.0), 0.0)
	var fill: float = mould["fill"]
	_last_fill = fill
	var perfect := good and fill >= BRIM and fill <= 1.0
	_run = _run + 1 if good else 0
	var at := _glass(_panel.size)
	var above := on_screen(Vector3(0.0, BELT_Y + 0.75, 0.0))
	if good:
		burst(above, 44 if perfect else 22)
		call_out(("TO THE BRIM" if perfect else "SOUND") + ("  x%d" % _run if _run > 1 else ""), GOOD if not perfect else FoundryArt.PALE, above - Vector2(0.0, 30.0), 30 if perfect else 26)
	else:
		jolt(0.6)
		call_out("RUN OVER" if fill > FLASH else "SHORT", BAD, above - Vector2(0.0, 30.0))
		if fill > FLASH:
			burst(Vector2(at.get_center().x, at.position.y), 40)
	current += 1
	_moving = 1.0
	_dwell = 0.0
	_still = 0.0


func _done() -> void:
	ladle.tilt = 0.0
	_show_stream(0.0)
	var good := sound_ones()
	_finish(float(good) / MOULDS, "%d OF %d SOUND" % [good, MOULDS])


func _process(delta: float) -> void:
	super(delta)
	if state != State.PLAY and ladle and ladle.tilt > 0.0 and is_open():
		ladle.tilt -= delta * 2.0


# --- What it looks like ------------------------------------------------------------

func _place_belt() -> void:
	var gone := current - smoothstep(0.0, 1.0, _moving)
	for i in moulds.size():
		(moulds[i]["node"] as Node3D).position = Vector3((gone - i) * GAP, BELT_Y, 0.0)
	for roller in _rollers:
		roller.rotation.y = -gone * GAP / 0.13


func _show_fill(mould: Dictionary) -> void:
	var metal := mould["metal"] as Node3D
	var fill := clampf(mould["fill"], 0.0, 1.08)
	metal.visible = fill > 0.005
	metal.scale.y = maxf(fill, 0.01)


func _show_stream(flow: float) -> void:
	_stream.visible = flow > 0.0
	_splash.emitting = flow > 0.05
	_glow.light_energy = flow * 4.0
	_glow.visible = flow > 0.0
	_sound.volume_db = lerpf(-24.0, 1.0, sqrt(flow)) if flow > 0.0 else -60.0
	if flow <= 0.0:
		return
	var from := transform.affine_inverse() * ladle.lip()
	var foot := BELT_Y
	if _moving <= 0.0 and current < moulds.size():
		foot = BELT_Y + WALL + DEEP * minf(moulds[current]["fill"], 1.0)
	_stream.position = from
	_stream.scale = Vector3(lerpf(0.022, 0.075, flow), maxf(from.y - foot, 0.05), lerpf(0.03, 0.1, flow))
	_stream_skin.set_shader_parameter("heat", lerpf(0.7, 1.0, melt))
	_splash.position = Vector3(from.x, foot + 0.04, from.z)
	_glow.position = Vector3(from.x, foot + 0.6, 0.6)


## An iron box with a slot down its face, so you can see how full it is.
func _build_mould(wide: float) -> Dictionary:
	var node := Node3D.new()
	_belt.add_child(node)
	var iron := MegablockKit.metal_panel(Color(0.3, 0.26, 0.23))
	var inner := Vector3(size.x * wide, DEEP, size.z)
	var batch := MeshBatch.new()
	var tall := DEEP + WALL + 0.05
	batch.bevel_box(iron, Vector3(inner.x + WALL * 2.0, WALL, inner.z + WALL * 2.0), _put(0.0, WALL / 2.0, 0.0), 0.01, false)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(iron, Vector3(WALL, tall, inner.z + WALL * 2.0), _put(s * (inner.x + WALL) / 2.0, tall / 2.0, 0.0), 0.012, false)
		var part := (inner.x - 0.2) / 2.0
		batch.bevel_box(iron, Vector3(part, tall, WALL), _put(s * (0.1 + part / 2.0), tall / 2.0, (inner.z + WALL) / 2.0), 0.012, false)
		# The marks either side of the slot.
		var mark := band()
		batch.box(MegablockKit.glow(GOOD, 1.6), Vector3(0.05, DEEP * (mark.y - mark.x), 0.02), _put(s * 0.13, WALL + DEEP * (mark.x + mark.y) / 2.0, inner.z / 2.0 + WALL + 0.005), false)
	batch.bevel_box(iron, Vector3(inner.x, tall, WALL), _put(0.0, tall / 2.0, -(inner.z + WALL) / 2.0), 0.012, false)
	var lamp := MegablockKit.glow(Color(0.25, 0.2, 0.15), 3.0).duplicate() as StandardMaterial3D
	batch.box(lamp, Vector3(0.12, 0.05, 0.03), _put(inner.x / 2.0 - 0.05, 0.13, inner.z / 2.0 + WALL + 0.01), false)
	batch.build(node, "Mould")
	var metal := Node3D.new()
	metal.position.y = WALL
	metal.visible = false
	node.add_child(metal)
	var fill := MeshBatch.new()
	fill.box(FoundryKit.molten(0.95), Vector3(inner.x, DEEP, inner.z + 0.02), _put(0.0, DEEP / 2.0, 0.0), false)
	fill.build(metal, "Metal", false)
	return {"node": node, "metal": metal, "wide": wide, "fill": 0.0, "sound": null, "lamp": lamp}


func _build_belt() -> void:
	var iron := MegablockKit.metal_panel(Color(0.32, 0.25, 0.19))
	var dark := MegablockKit.metal_panel(Color(0.17, 0.16, 0.155))
	var long := BELT.y - BELT.x
	var middle := (BELT.x + BELT.y) / 2.0
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(long, 0.22, 0.09), _put(middle, BELT_Y - 0.12, s * 0.52), false)
		for k in int(long / 2.2) + 1:
			batch.box(iron, Vector3(0.12, BELT_Y - 0.1, 0.12), _put(BELT.x + 0.2 + k * 2.2, (BELT_Y - 0.1) / 2.0, s * 0.5), false)
	batch.box(dark, Vector3(long, 0.04, 0.94), _put(middle, BELT_Y - 0.03, 0.0), false)
	batch.build(self, "Belt")
	for x: float in [BELT.x, BELT.y]:
		var roller := Node3D.new()
		roller.position = Vector3(x, BELT_Y - 0.13, 0.0)
		roller.rotation.x = PI / 2.0
		add_child(roller)
		var turned := MeshBatch.new()
		turned.cylinder(dark, 0.13, 0.96, Transform3D.IDENTITY, true, false, 12)
		turned.build(roller, "Roller")
		_rollers.append(roller)
	Scenery.blocker(self, Vector3(long, 2.4, 1.3), Vector3(middle, 1.2, 0.0))
	# The tipping lever, where whoever's pouring stands.
	var lever := MeshBatch.new()
	lever.bevel_box(iron, Vector3(0.36, 0.95, 0.3), _put(1.9, 0.475, 0.72), 0.03, false)
	lever.rod(MegablockKit.metal_panel(Color(0.6, 0.57, 0.52)), 0.022, Vector3(1.9, 0.9, 0.72), Vector3(1.9, 1.42, 0.86), true)
	lever.box(MegablockKit.metal_panel(Color(0.68, 0.13, 0.07)), Vector3(0.07, 0.14, 0.07), _put(1.9, 1.44, 0.865), false)
	lever.build(self, "Lever")


func _scorching() -> float:
	return _flow() * 0.55


func _glass(view: Vector2) -> Rect2:
	return Rect2(74.0, 214.0, 78.0, view.y - 214.0 - 140.0)


## A sight glass with the mould's metal standing in it, a quadrant for how far
## over the ladle is, and the moulds going by on their chain.
func _draw_gauge(canvas: Control, view: Vector2) -> void:
	_draw_glass(canvas, _glass(view))
	_draw_tilt(canvas, Vector2(_glass(view).end.x + 142.0, _glass(view).end.y - 40.0))
	_draw_moulds(canvas, Vector2(view.x / 2.0 + 10.0, view.y - 132.0))


func _draw_glass(canvas: Control, glass: Rect2) -> void:
	var mark := band()
	var filling := _moving <= 0.0 and current < moulds.size()
	var fill: float = moulds[current]["fill"] if filling else _last_fill * smoothstep(0.35, 1.0, _moving)
	# The brim's a little under the top, so there's somewhere to go over.
	var brim := 0.88
	var good := fill >= mark.x and fill <= FLASH
	FoundryArt.plate(canvas, glass.grow_individual(26.0, 34.0, 46.0, 34.0), 16.0)
	canvas.draw_rect(glass, Color(0.04, 0.032, 0.028))
	FoundryArt.pool(canvas, glass.grow(-4.0), fill * brim, lerpf(0.72, 0.95, melt), time, 1.5 + 5.0 * _flow())
	# The stretch that passes.
	var top := glass.end.y - glass.size.y * brim * mark.y
	var bottom := glass.end.y - glass.size.y * brim * mark.x
	canvas.draw_rect(Rect2(glass.position.x, top, glass.size.x, bottom - top), Color(GOOD, 0.4 if good else 0.24))
	for y: float in [top, bottom]:
		canvas.draw_line(Vector2(glass.position.x - 8.0, y), Vector2(glass.end.x + 8.0, y), Color(0.0, 0.0, 0.0, 0.6), 6.0)
		canvas.draw_line(Vector2(glass.position.x - 8.0, y), Vector2(glass.end.x + 8.0, y), GOOD, 3.0)
	for k in 21:
		var y := glass.end.y - glass.size.y * brim * k / 20.0
		canvas.draw_line(Vector2(glass.end.x + 6.0, y), Vector2(glass.end.x + (22.0 if k % 5 == 0 else 14.0), y), FoundryArt.BRASS, 2.0)
	var level := glass.end.y - glass.size.y * brim * clampf(fill, 0.0, 1.12)
	var tip := Vector2(glass.end.x + 10.0, level)
	canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(20.0, -10.0), tip + Vector2(20.0, 10.0)]), GOOD if good else (BAD if fill > FLASH else DagboreEmblem.EMBER))
	# Light down the glass, and brass at each end.
	canvas.draw_rect(Rect2(glass.position + Vector2(9.0, 6.0), Vector2(7.0, glass.size.y - 12.0)), Color(1.0, 1.0, 1.0, 0.16))
	canvas.draw_rect(Rect2(Vector2(glass.end.x - 12.0, glass.position.y + 6.0), Vector2(3.0, glass.size.y - 12.0)), Color(1.0, 1.0, 1.0, 0.1))
	for y: float in [glass.position.y - 14.0, glass.end.y - 6.0]:
		FoundryArt.tube(canvas, Rect2(glass.position.x - 10.0, y, glass.size.x + 20.0, 20.0))
	FoundryArt.centred(canvas, Vector2(glass.get_center().x + 8.0, glass.end.y + 29.0), "MOULD %d" % mini(current + 1, moulds.size()), 11, FoundryArt.PALE, 800, 1)


## The ladle's silhouette tipping against a brass quadrant.
func _draw_tilt(canvas: Control, at: Vector2) -> void:
	const R := 84.0
	var tilt: float = clampf(ladle.tilt, 0.0, 1.0)
	var from := -PI / 2.0
	var turn := func(part: float) -> float: return from + part * PI / 2.0
	canvas.draw_circle(at, R + 16.0, Color(0.03, 0.025, 0.02, 0.72), true, -1.0, true)
	canvas.draw_arc(at, R, turn.call(0.0), turn.call(1.0), 28, FoundryArt.BRASS_DARK, 16.0, true)
	canvas.draw_arc(at, R, turn.call(RUNS_AT), turn.call(1.0), 24, FoundryArt.heat_color(0.45), 10.0, true)
	if tilt > RUNS_AT:
		canvas.draw_arc(at, R, turn.call(RUNS_AT), turn.call(tilt), 24, FoundryArt.heat_color(0.9), 10.0, true)
	for k in 7:
		var way := Vector2.from_angle(turn.call(k / 6.0))
		canvas.draw_line(at + way * (R - 12.0), at + way * (R + 9.0), FoundryArt.BRASS, 2.0, true)
	var runs := Vector2.from_angle(turn.call(RUNS_AT))
	canvas.draw_line(at + runs * (R - 16.0), at + runs * (R + 14.0), Color.WHITE, 3.0, true)
	canvas.draw_set_transform(at, tilt * PI / 2.0)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-34.0, -28.0), Vector2(34.0, -28.0), Vector2(46.0, -34.0), Vector2(28.0, 32.0), Vector2(-26.0, 32.0)]), FoundryArt.IRON_LIT.lightened(0.16))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-31.0, -28.0), Vector2(36.0, -28.0), Vector2(32.0, -16.0), Vector2(-29.0, -16.0)]), FoundryArt.heat_color(0.85))
	for y: float in [-6.0, 14.0]:
		canvas.draw_line(Vector2(-30.0, y), Vector2(34.0, y), FoundryArt.BRASS, 3.0)
	canvas.draw_line(Vector2(0.0, -34.0), Vector2(0.0, -R + 6.0), Color.WHITE, 3.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	FoundryArt.bolt(canvas, at, 7.0)
	var running := _flow() > 0.0
	FoundryArt.centred(canvas, at + Vector2(0.0, 62.0), "RUNNING" if running else "UPRIGHT", 11, FoundryArt.heat_color(0.85) if running else Color(FoundryArt.ENAMEL, 0.7), 900, 1)


## The five moulds on their chain, filled as they were left and stamped.
func _draw_moulds(canvas: Control, at: Vector2) -> void:
	const PITCH := 74.0
	var wide := PITCH * MOULDS
	var rail := Rect2(at.x - wide / 2.0 - 14.0, at.y + 18.0, wide + 28.0, 10.0)
	canvas.draw_rect(rail, Color(0.05, 0.04, 0.035))
	var gone := current - smoothstep(0.0, 1.0, _moving)
	for k in int(rail.size.x / 14.0):
		canvas.draw_circle(Vector2(rail.position.x + fposmod(k * 14.0 + gone * PITCH, rail.size.x), rail.get_center().y), 3.0, FoundryArt.BRASS.darkened(0.3), true, -1.0, true)
	for i in moulds.size():
		var mould := moulds[i]
		var now := i == current and _moving <= 0.0
		var box := Rect2(at.x - wide / 2.0 + i * PITCH + 8.0, at.y - 24.0 - (6.0 if now else 0.0), PITCH - 16.0, 40.0)
		if now:
			canvas.draw_rect(box.grow(6.0), Color(DagboreEmblem.EMBER, 0.3 + 0.2 * sin(time * 5.0)))
		canvas.draw_rect(box, FoundryArt.IRON_LIT)
		var hollow := box.grow(-6.0)
		canvas.draw_rect(hollow, Color(0.04, 0.03, 0.028))
		FoundryArt.pool(canvas, hollow, minf(mould["fill"], 1.0), 0.85 if mould["sound"] == null else 0.5, time, 1.0)
		canvas.draw_rect(box, FoundryArt.PALE if now else FoundryArt.BRASS_DARK, false, 2.0)
		if mould["sound"] != null:
			FoundryArt.mark(canvas, box.get_center() + Vector2(1.5, 2.0), mould["sound"], 15.0, Color(0.0, 0.0, 0.0, 0.7), 8.0)
			FoundryArt.mark(canvas, box.get_center(), mould["sound"], 15.0, GOOD if mould["sound"] else BAD, 5.0)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

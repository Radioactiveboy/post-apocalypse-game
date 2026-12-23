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
	title = "NUMBER TWO LADLE  //  POUR"
	how = "Hold LEFT MOUSE or SPACE to tip the ladle. Let go early: it keeps running until it's upright."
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
	ladle.level = 0.92


func _abandon() -> void:
	ladle.tilt = 0.0
	_show_stream(0.0)
	lay_moulds()


## How hard it's running, 0 to 1.
func _flow() -> float:
	return smoothstep(0.32, 1.0, ladle.tilt)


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


func _draw_gauge(_canvas: Control, area: Rect2, unit: float) -> void:
	var bar := Rect2(area.position + Vector2(96.0, 8.0) * unit, Vector2(area.size.x - 96.0 * unit, 24.0 * unit))
	var ready := _moving <= 0.0 and current < moulds.size()
	# The gauge runs on past full, to show it going over.
	const LONG := 1.18
	_caption(area.position + Vector2(0.0, 26.0) * unit, "MOULD", unit)
	_draw_bar(bar, float(moulds[current]["fill"]) / LONG if ready else 0.0, band() / LONG, Color(1.0, 0.55, 0.16), unit)
	_caption(area.position + Vector2(0.0, 60.0) * unit, "CASTINGS", unit)
	for i in moulds.size():
		var spot := Rect2(area.position + Vector2(96.0 + i * 34.0, 42.0) * unit, Vector2(26.0, 22.0) * unit)
		if moulds[i]["sound"] != null:
			_panel.draw_rect(spot, GOOD if moulds[i]["sound"] else BAD)
		_panel.draw_rect(spot, Color.WHITE if i == current else DagboreEmblem.BRONZE, false, 2.0 * unit)
	if ready and _dwell > DWELL - 3.0 and int(_dwell * 5.0) % 2 == 0:
		_caption(area.position + Vector2(96.0 + 34.0 * MOULDS + 12.0, 60.0) * unit, "BELT'S MOVING", unit, BAD, 14)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

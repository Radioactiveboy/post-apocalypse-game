class_name PowerLevers
extends Node3D
## The board in the lift motor room, on the wall: slate in an iron frame, with
## three double-throw knife switches as long as your arm. Up, a feed goes to
## whoever it's always gone to. Down, it goes to the copper bar along the
## bottom, and the lift.
##
## The five little ways over them are everything else there is to take it from,
## each with a tag on it saying why you can't (LiftPower.REFUSED).
##
## MotorRoom puts it up and PowerStart throws it. It faces -Z, so +X is the
## left of it as you stand there.

const WIDE := 3.3
## The switches: across, and where each one turns.
const ACROSS: Array[float] = [1.0, 0.0, -1.0]
const PIVOT := 1.19
const BLADE := 0.44
const JAW := 0.4
const FRONT := -0.03
const BAR_Y := 0.66
const DIAL := Vector3(-1.32, 2.2, FRONT - 0.04)
## How far round the needle goes, each side of straight up.
const DIAL_SWEEP := 2.1

var _levers: Array[Node3D] = []
var _lamps: Array[StandardMaterial3D] = []
var _bar: StandardMaterial3D
var _needle: Node3D
var _reading := 0.0
var _arc: MeshInstance3D
var _arc_mesh := ImmediateMesh.new()
var _arc_light: OmniLight3D
var _arcing := 0.0
var _arc_from := Vector3.ZERO
var _arc_to := Vector3.ZERO
var _sparks: CPUParticles3D


func _ready() -> void:
	var batch := MeshBatch.new()
	_slate(batch)
	for k in 3:
		_switch(batch, k)
	_small_ways(batch)
	_dial(batch)
	batch.build(self, "Board", false)
	_make_arc()
	# A lamp on a bracket over it, off its own battery: it's the one thing in
	# here that's always lit.
	var lamp := SpotLight3D.new()
	lamp.name = "BoardLamp"
	lamp.position = Vector3(0.0, 2.9, -1.7)
	lamp.rotation_degrees = Vector3(-40.0, 180.0, 0.0)
	lamp.light_color = Color(1.0, 0.82, 0.58)
	lamp.light_energy = 9.0
	lamp.spot_range = 5.0
	lamp.spot_angle = 52.0
	lamp.spot_attenuation = 0.7
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 16.0
	lamp.distance_fade_length = 4.0
	add_child(lamp)
	for k in 3:
		set_thrown(k, LiftPower.choice() == LiftPower.ALL[k])
	_reading = 1.0 if LiftPower.choice() != "" else 0.0
	light_bar(_reading)


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var chosen := LiftPower.choice()
	for k in _lamps.size():
		LiftKit.light_bulb(_lamps[k], chosen == LiftPower.ALL[k] or (chosen == "" and fmod(now + k * 0.4, 1.2) < 0.6))
	# 240 of 300, and never quite still.
	_needle.rotation.z = lerpf(-DIAL_SWEEP, DIAL_SWEEP, _reading * 0.8 + _reading * 0.012 * sin(now * 9.0) + (0.0 if _reading > 0.0 else 0.01 * absf(sin(now * 3.0))))
	_arcing = maxf(_arcing - delta, 0.0)
	_draw_arc()


# --- Throwing one ----------------------------------------------------------------------

## Where switch `k` is, in world space.
func switch_at(k: int) -> Vector3:
	return to_global(Vector3(ACROSS[k], PIVOT, FRONT - 0.1))


## 0 is up, to whoever had it. 1 is down, to the lift.
func pose(k: int, along: float) -> void:
	_levers[k].rotation.x = -PI * along


func set_thrown(k: int, thrown: bool) -> void:
	pose(k, 1.0 if thrown else 0.0)


## Lightning between the blades of `k` and the jaws they've left (`top`), or
## are about to meet.
func arc(k: int, top: bool, seconds: float) -> void:
	_arcing = seconds
	_arc_from = Vector3(ACROSS[k], PIVOT + (JAW if top else -JAW), FRONT - 0.08)
	_arc_to = _levers[k].transform * Vector3(0.0, BLADE, 0.0)


func sparks(k: int, top: bool) -> void:
	_sparks.position = Vector3(ACROSS[k], PIVOT + (JAW if top else -JAW), FRONT - 0.12)
	_sparks.restart()


## The copper along the bottom, and the needle: 0 dead, 1 carrying the lot.
func light_bar(share: float) -> void:
	_reading = share
	_bar.emission_energy_multiplier = 0.5 * share


func _draw_arc() -> void:
	_arc_mesh.clear_surfaces()
	_arc_light.light_energy = randf_range(2.0, 6.0) if _arcing > 0.0 else 0.0
	if _arcing <= 0.0:
		return
	_arc_light.position = (_arc_from + _arc_to) / 2.0 + Vector3(0.0, 0.0, -0.15)
	_arc_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-0.13, 0.13]:
		for strand in 2:
			var last := _arc_from + Vector3(s, 0.0, 0.0)
			for n in range(1, 9):
				var t := n / 8.0
				var wild := 0.05 * sin(t * PI)
				var next := _arc_from.lerp(_arc_to, t) + Vector3(s + randf_range(-wild, wild), randf_range(-wild, wild) + 0.06 * sin(t * PI), randf_range(-wild, wild))
				var side := (next - last).cross(Vector3.BACK).normalized() * (0.006 if strand == 0 else 0.0025)
				for point: Vector3 in [last - side, last + side, next + side, last - side, next + side, next - side]:
					_arc_mesh.surface_add_vertex(point)
				last = next
	_arc_mesh.surface_end()


func _make_arc() -> void:
	_arc = MeshInstance3D.new()
	_arc.name = "Arc"
	_arc.mesh = _arc_mesh
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.custom_aabb = AABB(Vector3(-2.0, 0.0, -1.0), Vector3(4.0, 3.0, 2.0))
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	white.albedo_color = Color(1.6, 2.1, 3.0)
	_arc.material_override = white
	add_child(_arc)
	_arc_light = OmniLight3D.new()
	_arc_light.name = "ArcLight"
	_arc_light.light_color = Color(0.6, 0.78, 1.0)
	_arc_light.omni_range = 5.0
	_arc_light.light_energy = 0.0
	add_child(_arc_light)
	_sparks = PowerStart.make_sparks(46)
	add_child(_sparks)


# --- What it's made of -----------------------------------------------------------------

func _slate(batch: MeshBatch) -> void:
	var iron := LiftKit.dark()
	var slate := MegablockKit.flat(Color(0.075, 0.085, 0.09), 0.34, 0.1)
	batch.bevel_box(slate, Vector3(WIDE - 0.14, 2.36, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, 0.0)), 0.01, false)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(iron, Vector3(0.1, 2.56, 0.14), Transform3D(Basis.IDENTITY, Vector3(s * (WIDE / 2.0 - 0.05), 1.5, 0.0)), 0.015, false)
		batch.bevel_box(iron, Vector3(WIDE, 0.1, 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5 + s * 1.23, 0.0)), 0.015, false)
		# Between one switch and the next.
		batch.box_at(LiftKit.brass(), Vector3(0.008, 1.24, 0.01), Vector3(s * 0.5, 1.26, FRONT - 0.005), false)
		for y: float in [0.34, 1.5, 2.66]:
			batch.cylinder(LiftKit.brass(), 0.022, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * (WIDE / 2.0 - 0.05), y, -0.08)), true, false, 6)
	batch.rod(iron, 0.018, Vector3(0.0, 2.78, 0.0), Vector3(0.0, 3.02, -0.86))
	batch.lathe(LiftKit.green(), PackedVector2Array([Vector2(0.03, 0.1), Vector2(0.06, 0.07), Vector2(0.17, 0.0), Vector2(0.155, 0.0), Vector2(0.05, 0.06)]), Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.0, 2.98, -0.9)), 20)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.82, 0.58), 3.0), 0.045, 0.05, Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.0, 2.99, -0.9)), true, false, 14)
	batch.box_at(LiftKit.brass(), Vector3(WIDE - 0.2, 0.008, 0.01), Vector3(0.0, 1.93, FRONT - 0.005), false)
	LiftKit.led(self, "動力盤  DRIVE 4-A", Vector3(0.0, 2.58, FRONT - 0.01), 180.0, 0.12, LiftKit.JADE)
	batch.bevel_box(MegablockKit.flat(LiftKit.VERMILION.darkened(0.3), 0.45), Vector3(2.2, 0.13, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.2, 0.44, FRONT - 0.006)), 0.004, false)
	FurnitureKit.fit_label(LiftKit.caption(self, "ONE FEED TO A DRIVE. 240 KW, OR SHE WON'T TURN.", Vector3(0.2, 0.44, FRONT - 0.016), 180.0, 0.07, LiftKit.CREAM), Vector2(2.05, 0.08))
	# The bar everything's thrown down to, and where it goes off to the machine.
	_bar = (MegablockKit.metal_panel(Color(0.72, 0.36, 0.17)) as StandardMaterial3D).duplicate()
	_bar.metallic = 0.85
	_bar.roughness = 0.35
	_bar.emission_enabled = true
	_bar.emission = Color(1.0, 0.42, 0.12)
	batch.bevel_box(_bar, Vector3(2.66, 0.07, 0.035), Transform3D(Basis.IDENTITY, Vector3(-0.14, BAR_Y, FRONT - 0.05)), 0.008, false)
	batch.bevel_box(_bar, Vector3(0.07, 0.46, 0.035), Transform3D(Basis.IDENTITY, Vector3(-1.44, BAR_Y - 0.2, FRONT - 0.05)), 0.008, false)
	for x: float in [-0.5, 0.5]:
		batch.cylinder(FurnitureKit.vinyl(Color(0.3, 0.12, 0.08)), 0.035, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, BAR_Y, FRONT - 0.02)), true, false, 14)


func _switch(batch: MeshBatch, k: int) -> void:
	var x := ACROSS[k]
	var def: Dictionary = LiftPower.DEFS[LiftPower.ALL[k]]
	var brass := LiftKit.brass()
	var copper := MegablockKit.metal_panel(Color(0.72, 0.36, 0.17))
	var round_ := Basis(Vector3.RIGHT, PI / 2.0)
	for s: float in [-0.13, 0.13]:
		# Jaws, top and bottom: a pair of leaves each, and the stud behind.
		for y: float in [PIVOT + JAW, PIVOT - JAW]:
			for leaf: float in [-0.018, 0.018]:
				batch.bevel_box(copper, Vector3(0.012, 0.13, 0.1), Transform3D(Basis.IDENTITY, Vector3(x + s + leaf, y, FRONT - 0.06)), 0.003, false)
			batch.bevel_box(brass, Vector3(0.07, 0.15, 0.025), Transform3D(Basis.IDENTITY, Vector3(x + s, y, FRONT - 0.014)), 0.006, false)
			batch.cylinder(brass, 0.014, 0.02, Transform3D(round_, Vector3(x + s, y + signf(y - PIVOT) * 0.055, FRONT - 0.034)), true, false, 6)
		# What it turns on.
		batch.bevel_box(brass, Vector3(0.07, 0.13, 0.03), Transform3D(Basis.IDENTITY, Vector3(x + s, PIVOT, FRONT - 0.014)), 0.006, false)
		for leaf: float in [-0.02, 0.02]:
			batch.bevel_box(brass, Vector3(0.012, 0.09, 0.11), Transform3D(Basis.IDENTITY, Vector3(x + s + leaf, PIVOT, FRONT - 0.07)), 0.004, false)
		# In at the top, and down to the bar.
		batch.box_at(copper, Vector3(0.035, 0.05, 0.012), Vector3(x + s, PIVOT + JAW + 0.09, FRONT - 0.012), false)
		batch.box_at(copper, Vector3(0.035, 0.12, 0.012), Vector3(x + s, PIVOT - JAW - 0.1, FRONT - 0.012), false)
	batch.cylinder(FurnitureKit.bright_metal(), 0.014, 0.4, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, PIVOT, FRONT - 0.09)), true, false, 12)
	var lamp := LiftKit.bulb(def["color"], false, 3.5)
	_lamps.append(lamp)
	batch.cylinder(brass, 0.055, 0.03, Transform3D(round_, Vector3(x + 0.36, 1.82, FRONT - 0.01)), true, false, 18)
	batch.cylinder(lamp, 0.04, 0.06, Transform3D(round_, Vector3(x + 0.36, 1.82, FRONT - 0.03)), true, false, 18)
	var word := LiftKit.led(self, String(def["short"]), Vector3(x - 0.05, 1.85, FRONT - 0.01), 180.0, 0.085, def["color"])
	word.name = "Word%d" % k
	LiftKit.led(self, "%d KW" % def["kw"], Vector3(x - 0.05, 1.77, FRONT - 0.01), 180.0, 0.055, LiftKit.LAMP)
	_lever(k)


## The part that moves: two blades, the bar across them and a grip.
func _lever(k: int) -> void:
	var lever := Node3D.new()
	lever.name = "Lever%d" % k
	lever.position = Vector3(ACROSS[k], PIVOT, FRONT - 0.09)
	add_child(lever)
	_levers.append(lever)
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.74, 0.42, 0.24))
	for s: float in [-0.13, 0.13]:
		batch.bevel_box(steel, Vector3(0.02, BLADE + 0.06, 0.055), Transform3D(Basis.IDENTITY, Vector3(s, BLADE / 2.0, 0.0)), 0.005, false)
		batch.cylinder(LiftKit.brass(), 0.03, 0.034, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s, 0.0, 0.0)), true, false, 14)
	# The bar across, in red fibre, and a turned grip standing out of it.
	batch.bevel_box(LiftKit.vermilion(), Vector3(0.36, 0.06, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, BLADE * 0.72, 0.0)), 0.012, false)
	for s: float in [-0.13, 0.13]:
		batch.cylinder(LiftKit.brass(), 0.011, 0.07, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s, BLADE * 0.72, 0.0)), true, false, 6)
	var grip := PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.018, 0.05), Vector2(0.03, 0.06), Vector2(0.024, 0.09), Vector2(0.032, 0.14), Vector2(0.034, 0.19), Vector2(0.026, 0.225), Vector2(0.0, 0.235)])
	var black := FurnitureKit.vinyl(Color(0.045, 0.03, 0.028))
	batch.lathe(black, grip, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, BLADE * 0.72, -0.02)), 18)
	batch.cylinder(LiftKit.brass(), 0.026, 0.012, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, BLADE * 0.72, -0.032)), true, false, 16)
	batch.build(lever, "Blades", false)


## Everything else there is, and why it's no good.
func _small_ways(batch: MeshBatch) -> void:
	for n in LiftPower.REFUSED.size():
		var way: Dictionary = LiftPower.REFUSED[n]
		var x := 1.34 - n * 0.53
		var gone: bool = way.get("gone", false)
		batch.bevel_box(LiftKit.dark(), Vector3(0.47, 0.44, 0.03), Transform3D(Basis.IDENTITY, Vector3(x, 2.2, FRONT - 0.01)), 0.01, false)
		batch.box_at(LiftKit.cream(), Vector3(0.42, 0.11, 0.006), Vector3(x, 2.345, FRONT - 0.027), false)
		BoozerKit.text(self, "%s\n%d KW" % [String(way["short"]).to_upper(), way["kw"]], Vector3(x, 2.345, FRONT - 0.032), 180.0, 48, LiftKit.INK, false, 0.0008)
		if gone:
			# Four clean holes, and the ends of the cable taped.
			for hole in 4:
				batch.cylinder(LiftKit.void_black(), 0.012, 0.004, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x - 0.06 + 0.12 * (hole % 2), 2.16 + 0.08 * (hole / 2), FRONT - 0.027)), true, false, 10)
			for s: float in [-0.05, 0.05]:
				batch.rod(FurnitureKit.vinyl(Color(0.06, 0.06, 0.06)), 0.016, Vector3(x + s, 2.06, FRONT - 0.03), Vector3(x + s * 1.7, 1.97, FRONT - 0.11))
				batch.rod(FurnitureKit.vinyl(Color(0.7, 0.7, 0.66)), 0.019, Vector3(x + s * 1.5, 1.99, FRONT - 0.09), Vector3(x + s * 1.75, 1.965, FRONT - 0.115), true)
		else:
			batch.bevel_box(FurnitureKit.vinyl(Color(0.05, 0.045, 0.04)), Vector3(0.1, 0.15, 0.04), Transform3D(Basis.IDENTITY, Vector3(x + 0.13, 2.19, FRONT - 0.04)), 0.008, false)
			batch.bevel_box(LiftKit.brass(), Vector3(0.02, 0.07, 0.035), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x + 0.13, 2.21, FRONT - 0.075)), 0.005, false)
		# The tag wired to it.
		var tag := Node3D.new()
		tag.position = Vector3(x - 0.07, 2.16 if not gone else 2.2, FRONT - 0.05)
		tag.rotation.z = [0.06, -0.09, 0.03, -0.05, 0.1][n % 5]
		add_child(tag)
		var paper := MeshBatch.new()
		paper.box_at(MegablockKit.flat(Color(0.62, 0.52, 0.34), 0.95), Vector3(0.24, 0.17, 0.004), Vector3.ZERO, false)
		paper.build(tag, "Tag", false)
		var words := BoozerKit.text(tag, String(way["tag"]).to_upper(), Vector3(0.0, 0.0, -0.004), 180.0, 48, LiftKit.RED.darkened(0.45), false, 0.0007)
		FurnitureKit.fit_label(words, Vector2(0.21, 0.14))


func _dial(batch: MeshBatch) -> void:
	var round_ := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(LiftKit.brass(), 0.2, 0.06, Transform3D(round_, DIAL + Vector3(0.0, 0.0, 0.02)), true, false, 32)
	batch.cylinder(MegablockKit.flat(Color(0.8, 0.76, 0.62), 0.6), 0.175, 0.01, Transform3D(round_, DIAL + Vector3(0.0, 0.0, -0.012)), true, false, 32)
	for n in 11:
		var turn := lerpf(-DIAL_SWEEP, DIAL_SWEEP, n / 10.0)
		batch.box(MegablockKit.flat(Color(0.5, 0.06, 0.03) if n >= 8 else Color(0.05, 0.05, 0.05), 0.8), Vector3(0.007, 0.03, 0.003), Transform3D(Basis(Vector3.BACK, turn), DIAL + Vector3(-sin(turn), cos(turn), 0.0) * 0.145 + Vector3(0.0, 0.0, -0.019)), false)
	BoozerKit.text(self, "KW", DIAL + Vector3(0.0, -0.08, -0.02), 180.0, 48, LiftKit.INK, false, 0.0008)
	_needle = Node3D.new()
	_needle.name = "Needle"
	_needle.position = DIAL + Vector3(0.0, 0.0, -0.026)
	add_child(_needle)
	var hand := MeshBatch.new()
	hand.box_at(MegablockKit.flat(Color(0.5, 0.05, 0.03), 0.6), Vector3(0.009, 0.15, 0.004), Vector3(0.0, 0.055, 0.0), false)
	hand.cylinder(LiftKit.brass(), 0.018, 0.012, Transform3D(round_, Vector3.ZERO), true, false, 14)
	hand.build(_needle, "Hand", false)

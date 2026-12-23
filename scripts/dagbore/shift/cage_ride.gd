class_name CageRide
extends RideStage
## The ride in the cage, as RideScreen films it. Three shots: behind the
## crew with the rock going by the bars, out in the great cavern the shaft
## drops through halfway, and the landing coming up with the brakes on. The
## cage stands still for the first and last and the shaft runs past it, with
## a gallery opening off every piece of it. The last of them is where it stops.

const SHOTS: Array[float] = [0.0, 0.34, 0.68]
## Metres of shaft built, which goes round and round.
const LOOP := 48.0
const RING := 8.0
const PIECES := 3
const SHAFT_HALF := 3.4
const TOP_SPEED := 27.0
const CAVERN := Vector3(0.0, 0.0, -600.0)
const DEEP_GLOW := Color(1.0, 0.36, 0.1)
## The gallery in each piece of shaft: how far up its floor is, and its size.
const MOUTH := 17.5
const MOUTH_SIZE := Vector2(4.4, 4.4)
## When the brakes go on in the last shot and when it's stopped, and the
## metres it does in between.
const BRAKES := Vector2(0.36, 0.9)
const STOPPING := 34.0
const SAFETY := Color(0.78, 0.5, 0.1)
## The cavern's rock: beds of it, lit from below by what's in the bottom.
const CRAG := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform float lift = 0.2;
varying vec3 at;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
		mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	float rough = noise(at * 0.14) * 0.5 + noise(at * 0.5) * 0.3 + noise(at * 1.9) * 0.2;
	float bed = noise(vec3(at.x * 0.02, at.y * 0.34 + rough * 1.6, at.z * 0.02));
	vec3 rock = mix(vec3(0.10, 0.075, 0.065), vec3(0.30, 0.19, 0.125), bed) * (0.45 + rough);
	float crack = smoothstep(0.05, 0.0, abs(noise(at * 0.21 + 9.0) - 0.5));
	rock *= 1.0 - 0.3 * crack;
	ALBEDO = rock;
	ROUGHNESS = 0.95;
	float rise = exp(-(at.y + 105.0) / 30.0);
	float flicker = 0.9 + 0.1 * sin(TIME * 3.0 + at.x * 0.1);
	vec3 molten = vec3(1.0, 0.3, 0.07) * rise * 3.4 * flicker;
	// Close under the falls it's as bright as day.
	molten += vec3(1.0, 0.34, 0.09) * 1.5 * exp(-length(at.xz - vec2(-32.0, -66.0)) / 20.0) * smoothstep(60.0, 0.0, at.y);
	// The odd vein of something nobody's named, up in the dark.
	float vein = smoothstep(0.8, 0.9, noise(at * 0.9 + 40.0)) * smoothstep(0.66, 0.8, noise(at * 0.07)) * smoothstep(-40.0, 20.0, at.y);
	EMISSION = rock * (molten + vec3(0.16, 0.13, 0.13) * lift) + vec3(0.04, 0.4, 0.34) * vein;
}
"""

var down := true

var _cage: Node3D
var _shaft: Node3D
var _pieces: Array[Node3D] = []
var _far: Node3D
var _far_cage: Node3D
var _ring_light: OmniLight3D
var _signs: Array[Label3D] = []
var _gate: Node3D
var _swing: Node3D
var _needle: Node3D
var _wheel: Node3D
var _rushing: CPUParticles3D
var _workings: RideSkyline
var _weight: Node3D
var _sparks: Array[CPUParticles3D] = []
var _run := 0.0
var _cavern_light := 0.5


func _build() -> void:
	environment.background_color = Color(0.012, 0.009, 0.008)
	environment.ambient_light_color = Color(0.7, 0.5, 0.38)
	environment.ambient_light_energy = 0.5
	environment.fog_light_color = Color(0.1, 0.05, 0.028)
	environment.fog_density = 0.012
	_shaft = Node3D.new()
	add_child(_shaft)
	_build_shaft()
	_build_crew()
	_dress_cage()
	pin(_shaft)
	_build_cavern()


func _film(along: float, delta: float) -> void:
	var shot := 0
	for i in SHOTS.size():
		if along >= SHOTS[i]:
			shot = i
	var ends := SHOTS[shot + 1] if shot + 1 < SHOTS.size() else 1.0
	var part := clampf((along - SHOTS[shot]) / (ends - SHOTS[shot]), 0.0, 1.0)
	if _cut_to(shot):
		_shaft.visible = shot != 1
		_far.visible = shot == 1
		environment.fog_density = 0.0042 if shot == 1 else 0.012
		environment.ambient_light_energy = _cavern_light if shot == 1 else 0.5
		environment.fog_light_color = Color(0.2, 0.085, 0.035) if shot == 1 else Color(0.1, 0.05, 0.028)
	var way := 1.0 if down else -1.0
	var stopping := clampf((part - BRAKES.x) / (BRAKES.y - BRAKES.x), 0.0, 1.0)
	var speed := TOP_SPEED * (smoothstep(0.0, 0.25, part) if shot == 0 else (1.0 - stopping if shot == 2 else 1.0))
	rough = 0.6 + speed / TOP_SPEED + (1.4 if stopping > 0.02 and stopping < 0.94 else 0.0)
	if shot == 2:
		# Worked out backwards from where it stops, level with a gallery.
		var left := STOPPING * pow(1.0 - stopping, 2.0) + STOPPING * 2.0 * maxf(BRAKES.x - part, 0.0) / (BRAKES.y - BRAKES.x)
		_run = -MOUTH - left * way
	else:
		_run += speed * delta * way
	_swing.rotation = Vector3(sin(time * 2.9) * 0.09, 0.0, sin(time * 2.3) * 0.12 + _rattle(1.0).x * 3.0)
	_needle.rotation.z = lerpf(2.2, -2.2, along if down else 1.0 - along) + _rattle(1.0).y * 2.0
	_rushing.emitting = speed > 6.0
	match shot:
		0:
			_scroll()
			# The other end of the rope, coming the other way.
			_weight.position.y = lerpf(-60.0, 60.0, clampf((part - 0.62) / 0.16, 0.0, 1.0)) * way
			camera.fov = 70.0
			camera.position = Vector3(0.42 - part * 0.42, 1.98, 1.28) + _rattle(1.6)
			camera.look_at(Vector3(0.0, 1.9 - way * lerpf(-0.1, 0.3, part), -2.0) + _rattle(2.0))
		1:
			camera.fov = 60.0
			var y := lerpf(62.0, -34.0, part) * way
			_far_cage.position.y = y
			_wheel.rotation.z = time * 0.35
			var turn := lerpf(0.42, 1.12, part)
			camera.position = CAVERN + Vector3(sin(turn) * lerpf(13.0, 50.0, part), y * lerpf(0.95, 0.5, part) + 5.0 * way, cos(turn) * lerpf(13.0, 50.0, part))
			camera.look_at(CAVERN + Vector3(-4.0, y - 7.0 * way, -4.0))
		2:
			if _signs[0].text.begins_with("LEVEL"):
				_signs[0].text = "DEEP SHAFT 7" if down else "DEPOT 9"
			_scroll()
			_weight.position.y = 200.0
			camera.fov = 70.0
			camera.position = Vector3(-0.5, 1.8, lerpf(1.3, 1.0, part)) + _rattle(2.0)
			camera.look_at(Vector3(0.25, 1.85, -2.6) + _rattle(3.0))
			# The gate goes across once it's still.
			_gate.position.x = 2.5 * smoothstep(BRAKES.y + 0.01, 1.0, part)
			for spark in _sparks:
				spark.emitting = stopping > 0.03 and stopping < 0.95


## Runs the shaft past: each piece goes back to the far end as it leaves.
func _scroll() -> void:
	for i in _pieces.size():
		_pieces[i].position.y = wrapf(i * LOOP + _run, -LOOP * 1.5, LOOP * (PIECES - 1.5))
	# Whichever ring lamp is nearest lights the cage.
	var near := wrapf(_run, -RING, RING)
	_ring_light.position.y = 1.7 + near
	_ring_light.light_energy = 9.0


func _build_shaft() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var steel := MegablockKit.rusted_metal()
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var lit := MegablockKit.glow(Color(1.0, 0.72, 0.38), 8.0)
	for piece in PIECES:
		var root := Node3D.new()
		_shaft.add_child(root)
		_pieces.append(root)
		_rock_tube(root, 100 + piece)
		var batch := MeshBatch.new()
		for i in int(LOOP / RING):
			var y := i * RING
			for s: float in [-1.0, 1.0]:
				batch.box(steel, Vector3(SHAFT_HALF * 2.0, 0.4, 0.3), _put(0.0, y, s * (SHAFT_HALF - 0.4)), false)
				batch.box(steel, Vector3(0.3, 0.4, SHAFT_HALF * 2.0), _put(s * (SHAFT_HALF - 0.4), y, 0.0), false)
				if i != int(MOUTH / RING):
					batch.rod(steel, 0.05, Vector3(s * (SHAFT_HALF - 0.6), y, -SHAFT_HALF + 0.5), Vector3(-s * (SHAFT_HALF - 0.6), y + RING, -SHAFT_HALF + 0.5))
				batch.box(dark, Vector3(0.5, 0.5, 0.5), _put(s * (SHAFT_HALF - 0.5), y, -SHAFT_HALF + 0.5), false)
			# A lamp on every other ring.
			if i % 2 == 0:
				batch.box(lit, Vector3(1.5, 0.16, 0.14), _put(0.0, y + 0.35, -SHAFT_HALF + 0.65), false)
				batch.box(dark, Vector3(1.8, 0.3, 0.1), _put(0.0, y + 0.36, -SHAFT_HALF + 0.56), false)
		for s: float in [-1.0, 1.0]:
			batch.rod(dark, 0.09, Vector3(s * 1.75, 0.0, -1.9), Vector3(s * 1.75, LOOP, -1.9))
			batch.rod(steel, 0.12, Vector3(s * 2.5, 0.0, -2.7), Vector3(s * 2.5, LOOP, -2.7))
		_fit_out(batch, piece, dark, steel)
		batch.build(root, "Rings", false)
		_build_mouth(root, piece, rng.randi_range(11, 88))
		for i in 4:
			var a := [2.5, 0.65, 3.6, 5.6][i] as float
			var vein := Node3D.new()
			vein.position = Vector3(cos(a) * SHAFT_HALF * 1.08, 4.0 + i * 11.0 + piece * 2.0, sin(a) * SHAFT_HALF * 1.08)
			root.add_child(vein)
			vein.rotation.y = atan2(-cos(a), -sin(a))
			Ores.growth(vein, ["veyrite", "copper_ore", "ossium", "silver_ore"][(i + piece) % 4], 9, 0.9, 0.3, rng)
	_ring_light = lamp(_shaft, Vector3(0.0, 0.0, -2.2), Color(1.0, 0.7, 0.4), 9.0, 11.0)
	_weight = Node3D.new()
	_shaft.add_child(_weight)
	var weight := MeshBatch.new()
	weight.box(MegablockKit.hazard_stripes(), Vector3(1.5, 5.0, 0.4), _put(0.4, 0.0, -2.35), false)
	weight.box(MegablockKit.rusted_metal(), Vector3(1.7, 0.5, 0.5), _put(0.4, 2.6, -2.35), false)
	weight.box(MegablockKit.rusted_metal(), Vector3(1.7, 0.5, 0.5), _put(0.4, -2.6, -2.35), false)
	weight.build(_weight, "Weight", false)


## What's bolted to the sides of one piece: a ladder, a duct, cables in their
## trays, a pipe with its flanges.
func _fit_out(batch: MeshBatch, piece: int, dark: Material, steel: Material) -> void:
	var cable := MegablockKit.flat(Color(0.04, 0.04, 0.045), 0.6)
	var duct := MegablockKit.metal_panel(Color(0.42, 0.4, 0.36))
	for k in 4:
		batch.rod(cable, 0.035 + 0.012 * (k % 2), Vector3(2.92, 0.0, -1.7 + k * 0.13), Vector3(2.92, LOOP, -1.7 + k * 0.13))
	for k in int(LOOP / 2.0):
		batch.box(dark, Vector3(0.1, 0.06, 0.7), _put(2.98, k * 2.0 + 0.5, -1.5), false)
	batch.cylinder(duct, 0.42, LOOP, _put(-2.75, LOOP / 2.0, -1.35), false, false, 14)
	for k in int(LOOP / 3.0):
		batch.cylinder(dark, 0.47, 0.12, _put(-2.75, k * 3.0 + 1.0, -1.35), true, false, 14)
	for s: float in [-1.0, 1.0]:
		for k in int(LOOP / 4.0):
			batch.cylinder(steel, 0.2, 0.1, _put(s * 2.5, k * 4.0 + 1.5, -2.7), true, false, 10)
	for x: float in [2.72, 3.1]:
		batch.rod(steel, 0.03, Vector3(x, 0.0, -0.35), Vector3(x, LOOP, -0.35))
	for k in int(LOOP / 0.5):
		batch.rod(steel, 0.018, Vector3(2.72, k * 0.5, -0.35), Vector3(3.1, k * 0.5, -0.35))
	# Working lamps in the corners, green one way and amber the other.
	for k in 6:
		var s := -1.0 if (k + piece) % 2 == 0 else 1.0
		var y := k * RING + 5.2
		if absf(y - MOUTH - 2.0) < 3.0:
			continue
		batch.box(dark, Vector3(0.26, 0.4, 0.2), _put(s * 2.2, y, -2.95), false)
		batch.box(MegablockKit.glow(Color(0.35, 1.0, 0.7) if s < 0.0 else Color(1.0, 0.5, 0.14), 5.0), Vector3(0.16, 0.26, 0.05), _put(s * 2.2, y, -2.84), false)


## A gallery going off the shaft: a lit hole with work going on in it.
func _build_mouth(root: Node3D, piece: int, level: int) -> void:
	var steel := MegablockKit.rusted_metal()
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var lit := MegablockKit.glow(Color(1.0, 0.82, 0.55), 6.0)
	var rock := RockKit.rock()
	var wide := MOUTH_SIZE.x
	var high := MOUTH_SIZE.y
	var batch := MeshBatch.new()
	# The way in, framed, with stripes on the sill.
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.6, high + 0.6, 2.0), _put(s * (wide / 2.0 + 0.2), MOUTH + high / 2.0, -3.6), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.12, high - 0.4, 0.06), _put(s * (wide / 2.0 - 0.2), MOUTH + high / 2.0, -2.58), false)
		batch.box(rock, Vector3(0.5, high, 11.0), _put(s * (wide / 2.0 + 0.1), MOUTH + high / 2.0, -9.8), false)
	batch.box(steel, Vector3(wide + 1.0, 0.7, 2.0), _put(0.0, MOUTH + high + 0.25, -3.6), false)
	batch.box(steel, Vector3(wide + 1.0, 0.4, 2.7), _put(0.0, MOUTH - 0.2, -3.3), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(wide, 0.36, 0.05), _put(0.0, MOUTH - 0.2, -1.93), false)
	batch.box(rock, Vector3(wide, 0.4, 11.0), _put(0.0, MOUTH - 0.2, -9.8), false)
	batch.box(rock, Vector3(wide, 0.5, 11.0), _put(0.0, MOUTH + high, -9.8), false)
	batch.box(rock, Vector3(wide, high, 0.4), _put(0.0, MOUTH + high / 2.0, -15.0), false)
	# Sets, lamps down the middle, rails.
	for k in 4:
		var z := -5.2 - k * 2.6
		for s: float in [-1.0, 1.0]:
			batch.box(steel, Vector3(0.2, high, 0.24), _put(s * (wide / 2.0 - 0.25), MOUTH + high / 2.0, z), false)
		batch.box(steel, Vector3(wide, 0.24, 0.24), _put(0.0, MOUTH + high - 0.4, z), false)
		batch.box(lit, Vector3(1.3, 0.09, 0.2), _put(0.0, MOUTH + high - 0.6, z + 0.6), false)
	for s: float in [-1.0, 1.0]:
		batch.box(dark, Vector3(0.08, 0.1, 12.0), _put(s * 0.45, MOUTH + 0.05, -8.6), false)
	# A tub of rock, stood waiting for the cage.
	var tub := _put(-0.95 if piece % 2 == 0 else 0.95, MOUTH, -7.2)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.42, 0.27, 0.14)), Vector3(1.15, 0.85, 1.7), tub * _put(0.0, 0.8, 0.0), 0.08, false)
	for k in 9:
		batch.bevel_box(rock, Vector3.ONE * (0.3 + 0.05 * (k % 3)), tub * Transform3D(Basis(Vector3(1.0, 0.6, 0.2).normalized(), k * 1.3), Vector3(-0.3 + (k % 3) * 0.3, 1.25, -0.55 + (k / 3) * 0.5)), 0.06, false)
	batch.bevel_box(dark, Vector3(3.3, 0.62, 0.14), _put(0.0, MOUTH + high + 0.95, -2.7), 0.03, false)
	batch.build(root, "Mouth", false)
	var words := Label3D.new()
	words.text = "LEVEL %d" % level
	words.font = MenuStyle.font(900)
	words.font_size = 96
	words.pixel_size = 0.0042
	words.modulate = Color(1.0, 0.62, 0.25) * 1.8
	words.outline_size = 0
	words.position = Vector3(0.0, MOUTH + high + 0.95, -2.61)
	root.add_child(words)
	_signs.append(words)
	lamp(root, Vector3(0.0, MOUTH + 3.0, -5.6), Color(1.0, 0.8, 0.52), 5.0, 8.5)
	for spot: Array in [[0.9 if piece % 2 == 0 else -0.9, -5.6, 150.0], [-1.3 if piece % 2 == 0 else 1.3, -9.6, 205.0]]:
		hand(root, Vector3(spot[0], MOUTH, spot[1]), spot[2], 200 + piece * 10 + int(absf(spot[1])), "Idle_Arms_Crossed" if piece == 1 else "Idle")


## Rough rock all round one piece of the shaft, its ends meeting the next's.
func _rock_tube(parent: Node3D, rng_seed: int) -> void:
	const AROUND := 28
	const ROWS := 36
	var noise := FastNoiseLite.new()
	noise.seed = rng_seed
	noise.frequency = 0.35
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows: Array[PackedVector3Array] = []
	for r in ROWS + 1:
		var row := PackedVector3Array()
		var y := LOOP * r / ROWS
		var inner := smoothstep(0.0, 3.0, y) * smoothstep(LOOP, LOOP - 3.0, y)
		for k in AROUND:
			var a := TAU * k / AROUND
			var out := Vector2(cos(a), sin(a))
			var wide := SHAFT_HALF * 1.12 + noise.get_noise_3d(out.x * 5.0, y, out.y * 5.0) * 1.5 * inner
			row.append(Vector3(out.x * wide, y, out.y * wide))
		rows.append(row)
	for r in ROWS:
		for k in AROUND:
			var n := (k + 1) % AROUND
			# A hole where the gallery is.
			var middle := (rows[r][k] + rows[r + 1][n]) / 2.0
			if middle.z < 0.0 and absf(middle.x) < MOUTH_SIZE.x / 2.0 + 0.1 and middle.y > MOUTH - 0.6 and middle.y < MOUTH + MOUTH_SIZE.y + 0.6:
				continue
			for p: Vector3 in [rows[r][k], rows[r + 1][k], rows[r][n], rows[r][n], rows[r + 1][k], rows[r + 1][n]]:
				st.add_vertex(p)
	st.generate_normals()
	var rock := MeshInstance3D.new()
	rock.mesh = st.commit()
	var material := RockKit.rock().duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	rock.material_override = material
	parent.add_child(rock)


## The cage you're in, and who's in it with you.
func _build_crew() -> void:
	_cage = Node3D.new()
	_shaft.add_child(_cage)
	DagboreDepot.build_cage(_cage, Vector3.ZERO, true, 3.0)
	# A lattice gate across the open side.
	var gate := MeshBatch.new()
	var bar := MegablockKit.metal_panel(Color(0.42, 0.3, 0.18))
	for k in 6:
		var x := -1.4 + k * 0.56
		gate.rod(bar, 0.016, Vector3(x, 0.1, -1.42), Vector3(minf(x + 0.95, 1.4), 1.5, -1.42))
		gate.rod(bar, 0.016, Vector3(x, 1.5, -1.42), Vector3(maxf(x - 0.95, -1.4), 2.8, -1.42))
	gate.box(MegablockKit.hazard_stripes(), Vector3(2.8, 0.14, 0.05), _put(0.0, 1.3, -1.44), false)
	_gate = Node3D.new()
	_cage.add_child(_gate)
	gate.build(_gate, "Gate", false)
	for spot: Array in [[-0.98, -0.7, 62.0, 14], [-0.3, -0.95, 12.0, 27], [0.72, -0.9, -14.0, 38], [1.08, 0.1, 100.0, 49]]:
		hand(_cage, Vector3(spot[0], 0.04, spot[1]), spot[2], spot[3], "Idle_Arms_Crossed" if int(spot[3]) % 2 == 1 else "Idle")
	for s: float in [-1.0, 1.0]:
		var spark := ShiftFx.chips(60, Color(1.0, 0.62, 0.22), true)
		spark.one_shot = false
		spark.explosiveness = 0.0
		spark.lifetime = 0.7
		spark.direction = Vector3(-s * 0.5, 1.0 if down else -1.0, 0.3)
		spark.initial_velocity_max = 7.0
		spark.position = Vector3(s * 1.7, 2.6 if down else 0.4, -1.8)
		_shaft.add_child(spark)
		_sparks.append(spark)


## Forty years of fitting things to the inside of a cage.
func _dress_cage() -> void:
	var dark := FurnitureKit.gunmetal()
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.paint(Color(0.34, 0.29, 0.22))
	var rail := FurnitureKit.paint(SAFETY)
	var brass := FurnitureKit.paint(Color(0.62, 0.42, 0.16))
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		# Kick plates, a rail to hold, braces, a rubbing strip.
		batch.bevel_box(steel, Vector3(0.05, 0.8, 2.6), _put(s * 1.35, 0.44, 0.0), 0.015, false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.012, 0.13, 2.56), _put(s * 1.318, 0.76, 0.0), false)
		batch.rod(rail, 0.022, Vector3(s * 1.27, 1.12, -1.25), Vector3(s * 1.27, 1.12, 1.25), true)
		for z: float in [-1.0, 0.0, 1.0]:
			batch.rod(rail, 0.014, Vector3(s * 1.27, 1.12, z), Vector3(s * 1.38, 1.12, z))
		batch.rod(dark, 0.026, Vector3(s * 1.36, 0.9, -1.3), Vector3(s * 1.36, 2.8, 0.0))
		batch.rod(dark, 0.026, Vector3(s * 1.36, 2.8, 0.0), Vector3(s * 1.36, 0.9, 1.3))
		# The shoes that run on the guides.
		for y: float in [0.3, 2.7]:
			batch.bevel_box(iron, Vector3(0.3, 0.34, 0.4), _put(s * 1.6, y, -1.75), 0.03, false)
		batch.bevel_box(dark, Vector3(0.14, 0.16, 2.8), _put(s * 1.3, 2.82, 0.0), 0.02, false)
	# Roof beams, a hatch, and conduit run round the edge of it.
	for z: float in [-0.95, 0.95]:
		batch.bevel_box(dark, Vector3(2.7, 0.14, 0.12), _put(0.0, 2.84, z), 0.02, false)
	batch.bevel_box(steel, Vector3(0.8, 0.05, 0.7), _put(-0.6, 2.87, 0.35), 0.02, false)
	batch.rod(GrimeMaterials.rubber(), 0.02, Vector3(1.2, 2.72, -1.3), Vector3(1.2, 2.72, 1.3))
	batch.rod(GrimeMaterials.rubber(), 0.02, Vector3(1.24, 2.72, -0.62), Vector3(1.24, 1.98, -0.62))
	# The winder's box: a lever, a bell, buttons, and how deep it is.
	batch.bevel_box(iron, Vector3(0.16, 0.62, 0.46), _put(1.24, 1.68, -0.62), 0.025, false)
	batch.bevel_box(brass, Vector3(0.03, 0.36, 0.36), _put(1.15, 1.76, -0.62), 0.012, false)
	batch.box(MegablockKit.glow(Color(0.9, 0.72, 0.48), 0.35), Vector3(0.012, 0.3, 0.3), _put(1.134, 1.76, -0.62), false)
	for k in 9:
		var a := lerpf(-2.2, 2.2, k / 8.0)
		batch.box(iron, Vector3(0.006, 0.035, 0.01), Transform3D(Basis(Vector3.RIGHT, a), Vector3(1.126, 1.76 + cos(a) * 0.12, -0.62 + sin(a) * 0.12)), false)
	for k in 4:
		batch.box(MegablockKit.glow([Color(0.3, 1.0, 0.5), Color(1.0, 0.5, 0.12), Color(1.0, 0.5, 0.12), Color(1.0, 0.12, 0.06)][k], 3.5), Vector3(0.03, 0.035, 0.05), _put(1.15, 1.46, -0.77 + k * 0.1), false)
	batch.rod(brass, 0.016, Vector3(1.18, 1.3, -0.3), Vector3(1.02, 1.6, -0.26), true)
	batch.cylinder(MegablockKit.flat(Color(0.5, 0.07, 0.04), 0.4), 0.032, 0.07, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(1.0, 1.63, -0.255)), true, false, 10)
	batch.cylinder(brass, 0.1, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(1.22, 2.16, -0.62)), true, false, 16)
	# Notices.
	for spot: Array in [[-0.72, 0.86, 0.3], [0.72, 0.74, 0.3]]:
		batch.bevel_box(dark, Vector3(spot[1], spot[2], 0.03), _put(spot[0], 2.6, -1.33), 0.01, false)
	batch.build(_cage, "Fittings", false)
	for spot: Array in [["40 HANDS OR\n3 TONNES. NOT BOTH.", -0.72, 0.78], ["KEEP HANDS IN\nIF YOU WANT THEM", 0.72, 0.66]]:
		var notice := Label3D.new()
		notice.text = spot[0]
		notice.font = MenuStyle.font(800)
		notice.font_size = 64
		notice.pixel_size = 0.01
		notice.modulate = Color(1.0, 0.7, 0.32)
		notice.outline_size = 0
		notice.position = Vector3(spot[1], 2.6, -1.31)
		FurnitureKit.fit_label(notice, Vector2(spot[2], 0.22))
		_cage.add_child(notice)
	# The dial's needle turns about the X it's mounted on.
	var dial := Node3D.new()
	dial.position = Vector3(1.12, 1.76, -0.62)
	dial.rotation.y = -PI / 2.0
	_cage.add_child(dial)
	_needle = Node3D.new()
	dial.add_child(_needle)
	var hand_on := MeshBatch.new()
	hand_on.box(MegablockKit.flat(Color(0.35, 0.02, 0.01), 0.5), Vector3(0.012, 0.12, 0.006), _put(0.0, 0.05, 0.0), false)
	hand_on.build(_needle, "Needle", false)
	# One lamp on a chain, which goes where the cage doesn't.
	_swing = Node3D.new()
	_swing.position = Vector3(0.0, 2.84, -0.2)
	_cage.add_child(_swing)
	var hung := MeshBatch.new()
	hung.rod(iron, 0.008, Vector3.ZERO, Vector3(0.0, -0.16, 0.0))
	hung.cylinder(dark, 0.075, 0.05, _put(0.0, -0.18, 0.0), true, false, 12)
	hung.cylinder(MegablockKit.glow(Color(1.0, 0.76, 0.44), 6.0), 0.04, 0.12, _put(0.0, -0.26, 0.0), true, false, 12)
	for k in 6:
		var a := TAU * k / 6.0
		hung.rod(iron, 0.005, Vector3(cos(a) * 0.065, -0.19, sin(a) * 0.065), Vector3(cos(a) * 0.05, -0.36, sin(a) * 0.05))
	hung.build(_swing, "Lamp", false)
	lamp(_swing, Vector3(0.0, -0.4, 0.0), Color(1.0, 0.7, 0.4), 1.5, 4.0)
	# Dust and drips, which stay put while the cage doesn't.
	_rushing = ShiftFx.chips(70, Color(1.0, 0.72, 0.42), true)
	_rushing.one_shot = false
	_rushing.explosiveness = 0.0
	_rushing.lifetime = 0.8
	_rushing.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rushing.emission_box_extents = Vector3(2.6, 3.0, 0.7)
	_rushing.position = Vector3(0.0, -8.0 if down else 10.0, -2.2)
	_rushing.direction = Vector3.UP if down else Vector3.DOWN
	_rushing.spread = 2.0
	_rushing.gravity = Vector3.ZERO
	_rushing.initial_velocity_min = 22.0
	_rushing.initial_velocity_max = 30.0
	_rushing.angular_velocity_max = 0.0
	_rushing.scale_amount_min = 0.25
	_rushing.scale_amount_max = 0.6
	_shaft.add_child(_rushing)


# --- The great cavern --------------------------------------------------------------

func _build_cavern() -> void:
	_far = Node3D.new()
	_far.position = CAVERN
	_far.visible = false
	add_child(_far)
	_cavern_wall()
	var steel := MegablockKit.rusted_metal()
	var lit := MegablockKit.glow(Color(1.0, 0.72, 0.38), 6.0)
	# The guide tower, floor to roof.
	for i in 13:
		var y := -104.0 + i * 16.0
		var tower := MeshBatch.new()
		for x: float in [-2.6, 2.6]:
			for z: float in [-2.6, 2.6]:
				tower.box(steel, Vector3(0.45, 16.0, 0.45), _put(x, y + 8.0, z), false)
			for n in 2:
				tower.rod(steel, 0.13, Vector3(x, y + n * 8.0, -2.6), Vector3(x, y + 8.0 + n * 8.0, 2.6))
				tower.rod(steel, 0.13, Vector3(-2.6, y + n * 8.0, x), Vector3(2.6, y + 8.0 + n * 8.0, x))
			tower.box(steel, Vector3(0.35, 0.35, 5.4), _put(x, y, 0.0), false)
			tower.box(steel, Vector3(5.4, 0.35, 0.35), _put(0.0, y, x), false)
			tower.box(lit, Vector3(0.4, 0.4, 0.4), _put(x, y + 0.5, 2.9), false)
		tower.build(_far, "Tower%d" % i, false)
	_far_cage = Node3D.new()
	_far.add_child(_far_cage)
	DagboreDepot.build_cage(_far_cage, Vector3.ZERO, true, 3.0)
	var rope := MeshBatch.new()
	rope.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05)), 0.09, Vector3(0.0, 3.0, 0.0), Vector3(0.0, 160.0, 0.0))
	rope.box(lit, Vector3(2.7, 0.25, 0.1), _put(0.0, 2.7, -1.5), false)
	rope.box(lit, Vector3(2.7, 0.25, 0.1), _put(0.0, 2.7, 1.5), false)
	rope.build(_far_cage, "Rope", false)
	lamp(_far_cage, Vector3(0.0, 1.6, 0.0), Color(1.0, 0.74, 0.42), 9.0, 20.0)
	_build_workings()
	_build_great_wheel()
	# Metal poured down the far side, and the pool it makes.
	var molten := MegablockKit.glow(DEEP_GLOW, 4.0)
	var falls := MeshBatch.new()
	for fall: Vector3 in [Vector3(-30.0, 16.0, -56.0), Vector3(-25.5, 16.0, -57.0), Vector3(-62.0, -14.0, 8.0), Vector3(17.0, 24.0, -58.0)]:
		var tall := fall.y + 102.0
		falls.box(molten, Vector3(1.6, tall, 1.0), _put(fall.x, fall.y - tall / 2.0, fall.z), false)
		falls.box(steel, Vector3(5.0, 2.0, 7.0), _put(fall.x, fall.y + 0.6, fall.z - 2.6), false)
		falls.box(molten, Vector3(2.4, 0.4, 6.0), _put(fall.x, fall.y + 1.5, fall.z - 2.6), false)
	falls.cylinder(molten, 60.0, 0.5, _put(0.0, -102.0, 0.0), true, false, 40)
	falls.build(_far, "Molten", false)
	lamp(_far, Vector3(0.0, -78.0, 0.0), DEEP_GLOW, 60.0, 130.0)
	lamp(_far, Vector3(-14.0, -20.0, -44.0), DEEP_GLOW, 34.0, 80.0)
	for spot: Vector3 in [Vector3(-28.0, -98.0, -52.0), Vector3(-60.0, -98.0, 8.0), Vector3(17.0, -98.0, -50.0), Vector3(30.0, -100.0, 20.0)]:
		flare(_far, spot, 9.0)
	var motes := CPUParticles3D.new()
	motes.amount = 160
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(45.0, 50.0, 45.0)
	motes.direction = Vector3.UP
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 1.0
	motes.initial_velocity_max = 4.0
	motes.color = Color(1.0, 0.5, 0.18)
	motes.scale_amount_min = 0.04
	motes.scale_amount_max = 0.14
	motes.mesh = ShiftFx.fire_mesh()
	_far.add_child(motes)


## What's been built down here: whole streets of the works hung off the rock,
## bridges out to the guide tower, cranes, and the company's face over it all.
func _build_workings() -> void:
	_workings = RideSkyline.new()
	_workings.furnace = 3.2
	_far.add_child(_workings)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 15:
		var a := TAU * i / 15.0 + rng.randf_range(-0.12, 0.12)
		var turn := Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
		var y := [-62.0, -8.0, 34.0][i % 3] + rng.randf_range(-12.0, 12.0) as float
		var wide := rng.randf_range(20.0, 38.0)
		_workings.add(RideSkyline.Part.BARE, Vector3(wide + 8.0, 2.4, 24.0), Vector3(0.0, y, -68.0), turn)
		_workings.add(RideSkyline.Part.LIT, Vector3(wide + 8.0, 0.5, 0.5), Vector3(0.0, y - 0.8, -55.8), turn, 0.0, 1.4)
		# Corbelled out from the rock, further back the lower they go.
		for n in 4:
			_workings.add(RideSkyline.Part.BARE, Vector3(wide + 2.0 - n * 5.0, 5.0, 60.0), Vector3(0.0, y - 3.6 - n * 5.0, -90.0 - n * 5.0), turn)
		for n in 5:
			var size := Vector3(rng.randf_range(5.0, 10.0), rng.randf_range(8.0, 30.0), rng.randf_range(8.0, 14.0))
			var x := lerpf(-0.45, 0.45, n / 4.0) * wide
			_workings.tenement(turn * Vector3(x, y + 1.2, -68.0 + rng.randf_range(0.0, 5.0)), size, rad_to_deg(a), 0.9)
		if i % 2 == 0:
			# A crane out over the drop.
			var reach := rng.randf_range(16.0, 28.0)
			_workings.add(RideSkyline.Part.BARE, Vector3(1.4, 16.0, 1.4), Vector3(wide * 0.4, y + 8.0, -57.0), turn)
			_workings.add(RideSkyline.Part.BARE, Vector3(1.0, 1.4, reach), Vector3(wide * 0.4, y + 16.0, -57.0 + reach / 2.0 - 4.0), turn)
			_workings.add(RideSkyline.Part.BARE, Vector3(0.2, 14.0, 0.2), Vector3(wide * 0.4, y + 9.0, -61.0 + reach), turn)
			_workings.add(RideSkyline.Part.BEACON, Vector3.ONE * 0.9, Vector3(wide * 0.4, y + 17.4, -61.0 + reach), turn)
		if i % 4 == 0:
			lamp(_far, turn * Vector3(0.0, y + 8.0, -50.0), Color(1.0, 0.68, 0.36), 26.0, 44.0)
	for spot: Array in [[3.7, -14.0], [5.4, 30.0], [0.6, 2.0], [2.2, -46.0]]:
		var way := Vector3(sin(float(spot[0])), 0.0, cos(float(spot[0])))
		var side := way.cross(Vector3.UP)
		var frame := Transform3D(Basis(way, Vector3.UP, side), Vector3.UP * float(spot[1]))
		_workings.add(RideSkyline.Part.BARE, Vector3(66.0, 1.0, 4.4), Vector3(37.0, 0.0, 0.0), frame)
		for s: float in [-1.0, 1.0]:
			_workings.add(RideSkyline.Part.BARE, Vector3(66.0, 0.3, 0.3), Vector3(37.0, 2.0, s * 2.1), frame)
			_workings.add(RideSkyline.Part.LIT, Vector3(66.0, 0.25, 0.2), Vector3(37.0, -0.6, s * 2.25), frame, 0.0, 1.5)
		for k in 6:
			# Ore tubs, full, and the lamp on each.
			_workings.add(RideSkyline.Part.BARE, Vector3(5.0, 1.5, 2.4), Vector3(12.0 + k * 9.0, 1.7, 0.0), frame)
			_workings.add(RideSkyline.Part.BARE, Vector3(5.5, 0.3, 2.8), Vector3(12.0 + k * 9.0, 2.5, 0.0), frame)
			_workings.add(RideSkyline.Part.BARE, Vector3(4.2, 1.1, 1.7), Vector3(12.0 + k * 9.0, 2.7, 0.0), frame)
			_workings.add(RideSkyline.Part.BARE, Vector3(4.0, 0.6, 1.4), Vector3(12.0 + k * 9.0, 0.7, 0.0), frame)
			_workings.add(RideSkyline.Part.LIT, Vector3(0.2, 0.3, 2.5), Vector3(14.6 + k * 9.0, 1.9, 0.0), frame, 0.0, 2.0)
			for s: float in [-1.0, 1.0]:
				_workings.clutter.add(RideClutter.Kind.RAIL, frame * _put(12.0 + k * 9.0, 0.5, s * 2.1) * Transform3D(Basis.from_scale(Vector3(1.5, 1.4, 1.0)), Vector3.ZERO))
			_workings.add(RideSkyline.Part.BARE, Vector3(0.6, 9.0, 0.6), Vector3(8.0 + k * 11.0, -4.5, 0.0), frame)
	# The company's face, thirty metres across, looking at everyone who goes down.
	var set_in := Transform3D(Basis(Vector3.UP, deg_to_rad(42.0)), Vector3(-34.0, 16.0, -38.0))
	_workings.add(RideSkyline.Part.BARE, Vector3(33.0, 33.0, 60.0), Vector3(0.0, 0.0, -31.5), set_in)
	for s: float in [-1.0, 1.0]:
		_workings.add(RideSkyline.Part.BARE, Vector3(4.0, 40.0, 62.0), Vector3(s * 18.0, 0.0, -31.0), set_in)
		_workings.add(RideSkyline.Part.LIT, Vector3(0.7, 36.0, 0.5), Vector3(s * 15.6, 0.0, -1.0), set_in, 0.0, 1.6)
	_workings.finish()
	var badge := DagboreEmblem.relief(_far, Vector3(-34.0, 16.0, -38.0), 13.0, 42.0, 0.03)
	lamp(badge, Vector3(0.0, -6.0, 14.0), Color(1.0, 0.6, 0.28), 24.0, 34.0)


## A bucket wheel as big as a block of flats, eating the far wall.
func _build_great_wheel() -> void:
	var steel := MegablockKit.rusted_metal()
	var paint := MegablockKit.metal_panel(Color(0.62, 0.36, 0.1))
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var stand := Node3D.new()
	stand.position = Vector3(-52.0, -26.0, -20.0)
	stand.rotation.y = 0.5
	_far.add_child(stand)
	_wheel = Node3D.new()
	stand.add_child(_wheel)
	var wheel := MeshBatch.new()
	for ring: Vector2 in [Vector2(15.0, 0.5), Vector2(11.5, 0.35), Vector2(4.0, 0.6)]:
		for z: float in [-1.6, 1.6]:
			for k in 28:
				var a := TAU * k / 28.0
				var b := TAU * (k + 1) / 28.0
				wheel.rod(paint, ring.y, Vector3(cos(a) * ring.x, sin(a) * ring.x, z), Vector3(cos(b) * ring.x, sin(b) * ring.x, z))
	for k in 14:
		var a := TAU * k / 14.0
		var out := Vector3(cos(a), sin(a), 0.0)
		wheel.rod(steel, 0.4, Vector3.ZERO, out * 15.0)
		wheel.bevel_box(dark, Vector3(3.4, 3.0, 5.0), Transform3D(Basis(Vector3.BACK, a), out * 16.6), 0.4, false)
		for z: float in [-1.6, 0.0, 1.6]:
			wheel.box(steel, Vector3(1.6, 0.4, 0.5), Transform3D(Basis(Vector3.BACK, a), out * 18.6 + Vector3(-out.y, out.x, 0.0) * 1.4 + Vector3(0.0, 0.0, z)), false)
	wheel.cylinder(dark, 2.4, 5.0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 18)
	wheel.build(_wheel, "Wheel", false)
	var arm := MeshBatch.new()
	for z: float in [-3.6, 3.6]:
		arm.rod(paint, 0.9, Vector3(0.0, 0.0, z), Vector3(-34.0, 12.0, z))
		arm.rod(paint, 0.5, Vector3(-6.0, 8.0, z), Vector3(-34.0, 22.0, z))
		for k in 6:
			arm.rod(steel, 0.3, Vector3(-3.0 - k * 5.0, 1.0 + k * 1.76, z), Vector3(-7.0 - k * 5.0, 8.4 + k * 2.4, z))
	arm.box(MegablockKit.glow(Color(1.0, 0.8, 0.5), 7.0), Vector3(1.6, 1.0, 5.0), _put(-4.0, 9.4, 0.0), false)
	arm.build(stand, "Arm", false)
	lamp(stand, Vector3(4.0, 4.0, 14.0), Color(1.0, 0.72, 0.4), 22.0, 40.0)


func _cavern_wall() -> void:
	const AROUND := 56
	const ROWS := 36
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.024
	noise.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows: Array[PackedVector3Array] = []
	for r in ROWS + 1:
		var row := PackedVector3Array()
		var y := lerpf(-105.0, 105.0, float(r) / ROWS)
		var belly := sqrt(maxf(1.0 - pow(y / 128.0, 2.0), 0.0))
		for k in AROUND:
			var a := TAU * k / AROUND
			var way := Vector3(cos(a), 0.0, sin(a))
			var wide := 82.0 * belly + noise.get_noise_3d(way.x * 80.0, y * 0.8, way.z * 80.0) * 34.0
			row.append(way * wide + Vector3.UP * y)
		rows.append(row)
	for r in ROWS:
		for k in AROUND:
			var n := (k + 1) % AROUND
			for p: Vector3 in [rows[r][k], rows[r + 1][k], rows[r][n], rows[r][n], rows[r + 1][k], rows[r + 1][n]]:
				st.add_vertex(p)
	for k in AROUND:
		for p: Vector3 in [rows[ROWS][k], rows[ROWS][(k + 1) % AROUND], Vector3.UP * 118.0]:
			st.add_vertex(p)
	st.generate_normals()
	var wall := MeshInstance3D.new()
	wall.mesh = st.commit()
	var shader := Shader.new()
	shader.code = CRAG
	var material := ShaderMaterial.new()
	material.shader = shader
	# The web's renderer comes out darker down here.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		material.set_shader_parameter("lift", 1.3)
		_cavern_light = 1.3
	wall.material_override = material
	_far.add_child(wall)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

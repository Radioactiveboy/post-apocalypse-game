class_name CageRide
extends RideStage
## The ride in the cage, as RideScreen films it. Three shots: behind the
## crew with the rock going by the bars, out in the great cavern the shaft
## drops through halfway, and the landing coming up with the brakes on. The
## cage stands still for the first and last and the shaft runs past it.

const SHOTS: Array[float] = [0.0, 0.34, 0.68]
## Metres of shaft built, which goes round and round.
const LOOP := 48.0
const RING := 8.0
const PIECES := 3
const SHAFT_HALF := 3.4
const TOP_SPEED := 27.0
const CAVERN := Vector3(0.0, 0.0, -600.0)
const DEEP_GLOW := Color(1.0, 0.36, 0.1)

var down := true

var _cage: Node3D
var _shaft: Node3D
var _pieces: Array[Node3D] = []
var _far: Node3D
var _far_cage: Node3D
var _ring_light: OmniLight3D
var _landing: OmniLight3D
var _weight: Node3D
var _sparks: Array[CPUParticles3D] = []
var _run := 0.0


func _build() -> void:
	environment.background_color = Color(0.012, 0.009, 0.008)
	environment.ambient_light_color = Color(0.7, 0.5, 0.38)
	environment.ambient_light_energy = 0.3
	environment.fog_light_color = Color(0.1, 0.05, 0.028)
	environment.fog_density = 0.012
	_shaft = Node3D.new()
	add_child(_shaft)
	_build_shaft()
	_build_crew()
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
		environment.ambient_light_energy = 1.1 if shot == 1 else 0.3
		environment.fog_light_color = Color(0.2, 0.085, 0.035) if shot == 1 else Color(0.1, 0.05, 0.028)
	var braking := smoothstep(0.45, 0.95, part) if shot == 2 else 0.0
	var speed := TOP_SPEED * (smoothstep(0.0, 0.25, part) if shot == 0 else 1.0 - braking * 0.97)
	rough = 0.6 + speed / TOP_SPEED + (1.4 if braking > 0.1 and braking < 0.95 else 0.0)
	var way := 1.0 if down else -1.0
	_run += speed * delta * way
	match shot:
		0:
			_scroll()
			# The other end of the rope, coming the other way.
			_weight.position.y = lerpf(-60.0, 60.0, clampf((part - 0.62) / 0.16, 0.0, 1.0)) * way
			camera.fov = 68.0
			camera.position = Vector3(0.35 - part * 0.3, 1.75, 1.15) + _rattle(1.6)
			camera.look_at(Vector3(0.0, 1.95 - way * lerpf(-0.1, 0.35, part), -2.0) + _rattle(2.0))
		1:
			camera.fov = 56.0
			var y := lerpf(58.0, -30.0, part) * way
			_far_cage.position.y = y
			var turn := lerpf(0.5, 1.25, part)
			camera.position = CAVERN + Vector3(sin(turn) * lerpf(20.0, 52.0, part), y * lerpf(0.9, 0.5, part) + 6.0 * way, cos(turn) * lerpf(20.0, 52.0, part))
			camera.look_at(CAVERN + Vector3(0.0, y - 5.0 * way, 0.0))
		2:
			_scroll()
			_weight.position.y = 200.0
			camera.fov = 72.0
			camera.position = Vector3(-0.75, 1.15, 1.2) + _rattle(2.0)
			camera.look_at(Vector3(0.55, 1.95, -2.2) + _rattle(3.0))
			_landing.light_energy = 9.0 * smoothstep(0.55, 1.0, part)
			_landing.position.y = 1.8 - way * lerpf(9.0, 0.0, smoothstep(0.55, 1.0, part))
			for spark in _sparks:
				spark.emitting = braking > 0.04 and braking < 0.97


## Runs the shaft past: each piece goes back to the far end as it leaves.
func _scroll() -> void:
	for i in _pieces.size():
		_pieces[i].position.y = wrapf(i * LOOP + _run, -LOOP * 1.5, LOOP * (PIECES - 1.5))
	# Whichever ring lamp is nearest lights the cage.
	var near := wrapf(_run, -RING, RING)
	_ring_light.position.y = 1.7 + near
	_ring_light.light_energy = 7.0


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
				batch.rod(steel, 0.05, Vector3(s * (SHAFT_HALF - 0.6), y, -SHAFT_HALF + 0.5), Vector3(-s * (SHAFT_HALF - 0.6), y + RING, -SHAFT_HALF + 0.5))
			# A lamp on every other ring.
			if i % 2 == 0:
				batch.box(lit, Vector3(1.5, 0.16, 0.14), _put(0.0, y + 0.35, -SHAFT_HALF + 0.65), false)
				batch.box(dark, Vector3(1.8, 0.3, 0.1), _put(0.0, y + 0.36, -SHAFT_HALF + 0.56), false)
		for s: float in [-1.0, 1.0]:
			batch.rod(dark, 0.09, Vector3(s * 1.75, 0.0, -1.9), Vector3(s * 1.75, LOOP, -1.9))
			batch.rod(steel, 0.12, Vector3(s * 2.5, 0.0, -2.7), Vector3(s * 2.5, LOOP, -2.7))
		batch.rod(MegablockKit.flat(Color(0.04, 0.04, 0.045), 0.6), 0.07, Vector3(2.15, 0.0, -2.75), Vector3(2.15, LOOP, -2.75))
		batch.build(root, "Rings", false)
		var depth_mark := Label3D.new()
		depth_mark.text = ["LEVEL %d" % rng.randi_range(11, 88), "MIND THE ROOF", "NO WAY OUT\nEXCEPT UP"][piece]
		depth_mark.font = MenuStyle.font(900)
		depth_mark.font_size = 96
		depth_mark.pixel_size = 0.008
		depth_mark.modulate = Color(1.0, 0.62, 0.25)
		depth_mark.outline_size = 0
		depth_mark.position = Vector3(0.0, 20.0, -SHAFT_HALF + 0.5)
		root.add_child(depth_mark)
	_ring_light = lamp(_shaft, Vector3(0.0, 0.0, -2.2), Color(1.0, 0.7, 0.4), 7.0, 8.5)
	_landing = lamp(_shaft, Vector3(0.0, -9.0, -2.6), Color(1.0, 0.82, 0.6) if down else Color(0.75, 0.88, 1.0), 0.0, 11.0)
	_weight = Node3D.new()
	_shaft.add_child(_weight)
	var weight := MeshBatch.new()
	weight.box(MegablockKit.hazard_stripes(), Vector3(1.5, 5.0, 0.4), _put(0.4, 0.0, -2.35), false)
	weight.box(MegablockKit.rusted_metal(), Vector3(1.7, 0.5, 0.5), _put(0.4, 2.6, -2.35), false)
	weight.box(MegablockKit.rusted_metal(), Vector3(1.7, 0.5, 0.5), _put(0.4, -2.6, -2.35), false)
	weight.build(_weight, "Weight", false)


## Rough rock all round one piece of the shaft, its ends meeting the next's.
func _rock_tube(parent: Node3D, rng_seed: int) -> void:
	const AROUND := 24
	const ROWS := 32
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
	gate.build(_cage, "Gate", false)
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
	# Workings let into the walls: terraces with lamps along them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 11:
		var a := TAU * i / 11.0 + rng.randf_range(-0.2, 0.2)
		var y := rng.randf_range(-52.0, 52.0)
		var turn := Basis(Vector3.UP, a)
		var spot := Transform3D(turn, turn * Vector3(0.0, 0.0, -68.0) + Vector3.UP * y)
		var ledge := MeshBatch.new()
		var wide := rng.randf_range(16.0, 34.0)
		ledge.box(MegablockKit.concrete(), Vector3(wide, 1.2, 12.0), spot, false)
		for n in 3:
			ledge.box(steel, Vector3(wide / 3.0 - 1.5, 5.0 + n * 1.6, 6.0), spot * _put((n - 1) * wide / 3.0, 3.4, -2.0), false)
		for n in int(wide / 4.0):
			ledge.box(lit, Vector3(1.3, 0.5, 0.5), spot * _put(-wide / 2.0 + 2.0 + n * 4.0, 2.2, 5.4), false)
			ledge.rod(steel, 0.12, spot * Vector3(-wide / 2.0 + 2.0 + n * 4.0, -9.0, -4.0), spot * Vector3(-wide / 2.0 + 2.0 + n * 4.0, 0.0, 5.0))
		ledge.build(_far, "Ledge%d" % i, false)
		if i % 3 == 0:
			lamp(_far, spot * Vector3(0.0, 5.0, 9.0), Color(1.0, 0.68, 0.36), 30.0, 46.0)
	# Metal poured down the far side, and the pool it makes.
	var molten := MegablockKit.glow(DEEP_GLOW, 4.0)
	var falls := MeshBatch.new()
	for x: float in [-26.0, -21.0, 17.0]:
		falls.box(molten, Vector3(1.8, 120.0, 0.6), _put(x, -44.0, -58.0), false)
	falls.cylinder(molten, 60.0, 0.5, _put(0.0, -102.0, 0.0), true, false, 40)
	falls.build(_far, "Molten", false)
	lamp(_far, Vector3(0.0, -78.0, 0.0), DEEP_GLOW, 60.0, 130.0)
	lamp(_far, Vector3(-14.0, -20.0, -44.0), DEEP_GLOW, 34.0, 80.0)
	for spot: Vector3 in [Vector3(-23.0, -98.0, -50.0), Vector3(17.0, -98.0, -50.0), Vector3(30.0, -100.0, 20.0)]:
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


func _cavern_wall() -> void:
	const AROUND := 40
	const ROWS := 30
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
	var material := RockKit.rock().duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	wall.material_override = material
	_far.add_child(wall)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

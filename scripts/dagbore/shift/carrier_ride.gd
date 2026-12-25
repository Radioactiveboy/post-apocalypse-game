class_name CarrierRide
extends RideStage
## The road out to Depot 9, as RideScreen films it: out of Happy Heights on
## the ground floor into the street (RideStreet), then along a causeway over
## a cut, between megablocks half a kilometre high (RideSkyline), with the
## traffic going over (RideTraffic). Four shots:
## pulling out under the place it's leaving, alongside the carrier, in the
## back of it with the rest of the crew (CarrierCabin), and the place it's
## going coming up ahead. Happy Heights is at one end and the depot at the other.

const SHOTS: Array[float] = [0.0, 0.34, 0.57, 0.79]
## Where the carrier is (z) at the start and end of each shot.
const RUNS: Array[Vector2] = [Vector2(74.0, -14.0), Vector2(-60.0, -165.0), Vector2(-150.0, -240.0), Vector2(-300.0, -392.0)]
const START_Z := 86.0
const ROAD_FROM := 80.0
const ROAD_TO := -424.0
const GATE_Z := -430.0
const ROAD_HALF := 6.0
const LAMP_GAP := 18.0
## How far off the road the first megablocks stand.
const CANYON := 74.0
const HAZE := Color(0.47, 0.31, 0.21)
const LAMP_COLOR := Color(1.0, 0.66, 0.34)

var from_home := true

var _carrier: Node3D
var _cabin: CarrierCabin
var _outside: Node3D
var _wash: OmniLight3D
var _wheels_dust: CPUParticles3D
var _doors: Array[Node3D] = []
var _city: RideSkyline
var _trains: Array[Node3D] = []
var _traffic: RideTraffic


func _build() -> void:
	environment.background_color = HAZE
	environment.ambient_light_color = Color(0.72, 0.52, 0.42)
	environment.ambient_light_energy = 0.5
	environment.fog_light_color = HAZE
	environment.fog_density = 0.0019
	environment.fog_height = -46.0
	environment.fog_height_density = 0.03
	environment.fog_sky_affect = 0.0
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.7, 0.86)
	moon.light_energy = 0.7
	moon.rotation_degrees = Vector3(-46.0, 52.0, 0.0)
	add_child(moon)
	# What comes back up off the street, onto both sides of it.
	for s: float in [-1.0, 1.0]:
		var bounce := DirectionalLight3D.new()
		bounce.light_color = Color(1.0, 0.62, 0.34)
		bounce.light_energy = 0.55
		bounce.light_specular = 0.2
		bounce.rotation_degrees = Vector3(16.0, s * 62.0, 0.0)
		add_child(bounce)
	_build_road()
	_build_city()
	_build_end(START_Z, not from_home, false)
	_build_end(GATE_Z, from_home, true)
	add_child(RideStreet.new(_city))
	_traffic = RideTraffic.new()
	add_child(_traffic)
	_city.finish()
	_carrier = Node3D.new()
	add_child(_carrier)
	_outside = CrewCarrier.build(_carrier, Vector3.ZERO, 0.0, true)
	_dress_carrier()
	pin(_outside)
	_wheels_dust = ShiftFx.dust_burst(30, 0.9)
	_wheels_dust.one_shot = false
	_wheels_dust.explosiveness = 0.0
	_wheels_dust.local_coords = false
	_wheels_dust.position = Vector3(0.0, 0.4, 3.4)
	_outside.add_child(_wheels_dust)
	_wheels_dust.emitting = true
	_cabin = CarrierCabin.new()
	_cabin.next_stop = "DEPOT 9" if from_home else "HAPPY HEIGHTS"
	_cabin.visible = false
	_carrier.add_child(_cabin)
	pin(_cabin)
	_wash = lamp(self, Vector3.ZERO, LAMP_COLOR, 6.0, 15.0)
	# Sign light off the stacks, so the near side isn't lost in the dark.
	lamp(_outside, Vector3(-5.5, 4.2, -2.5), Color(1.0, 0.62, 0.42), 2.6, 11.0)


## Running lights and a loaded roof, for when it's small in a big picture.
func _dress_carrier() -> void:
	var batch := MeshBatch.new()
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var top := CrewCarrier.HEIGHT
	for s: float in [-1.0, 1.0]:
		batch.rod(dark, 0.03, Vector3(s * 1.2, top + 0.3, -1.6), Vector3(s * 1.2, top + 0.3, 2.6))
		for k in 5:
			batch.rod(dark, 0.025, Vector3(s * 1.2, top, -1.6 + k * 1.05), Vector3(s * 1.2, top + 0.3, -1.6 + k * 1.05))
		batch.box(MegablockKit.glow(Color(1.0, 0.12, 0.05), 5.0), Vector3(0.34, 0.12, 0.05), _put(s * 1.15, 1.2, CrewCarrier.LENGTH / 2.0 + 0.03), false)
		for k in 6:
			batch.box(MegablockKit.glow(Color(1.0, 0.55, 0.15), 3.5), Vector3(0.05, 0.05, 0.14), _put(s * 1.54, 3.18, -1.9 + k * 1.0), false)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.26, 0.29, 0.22)), Vector3(1.5, 0.5, 1.1), _put(-0.2, top + 0.27, 0.0), 0.04, false)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.42, 0.27, 0.13)), Vector3(1.0, 0.36, 0.9), _put(0.3, top + 0.2, 1.4), 0.04, false)
	for k in 5:
		batch.box(MegablockKit.glow(Color(1.0, 0.82, 0.55), 5.0), Vector3(0.2, 0.12, 0.06), _put(-0.8 + k * 0.4, top + 0.12, -2.0), false)
	batch.build(_outside, "Dressing", false)


func _film(along: float, delta: float) -> void:
	var shot := 0
	for i in SHOTS.size():
		if along >= SHOTS[i]:
			shot = i
	var ends := SHOTS[shot + 1] if shot + 1 < SHOTS.size() else 1.0
	var part := clampf((along - SHOTS[shot]) / (ends - SHOTS[shot]), 0.0, 1.0)
	if _cut_to(shot):
		_outside.visible = shot != 2
		_cabin.visible = shot == 2
	# Draws up at the end.
	var went := part if shot < 3 else 1.0 - pow(1.0 - part, 1.7)
	var z := lerpf(RUNS[shot].x, RUNS[shot].y, went)
	var bump := _rattle(1.0)
	_carrier.position = Vector3(0.0, 0.05 + bump.y * 0.8, z)
	_carrier.rotation.z = bump.x * 0.12
	# The road lamp nearest the carrier is the one that lights it.
	_wash.position = Vector3(ROAD_HALF - 1.4, 5.6, roundf((z - 1.0) / LAMP_GAP) * LAMP_GAP)
	for i in _trains.size():
		_trains[i].position.z = wrapf(time * (46.0 if i % 2 == 0 else -38.0) + i * 330.0, -900.0, 400.0)
	match shot:
		0:
			# Down off the face of the place into the street, and the carrier
			# coming through it.
			var down := smoothstep(0.0, 0.68, part)
			camera.fov = 64.0
			camera.position = Vector3(lerpf(-7.0, -7.6, part), lerpf(17.0, 2.2, down), lerpf(-40.0, -22.0, down))
			camera.look_at(Vector3(lerpf(2.0, -4.9, down), lerpf(48.0, 4.6, down), lerpf(START_Z, 20.0, down)))
			_traffic.patrol.position = Vector3(lerpf(26.0, -30.0, part), lerpf(42.0, 30.0, part), lerpf(70.0, 10.0, part))
			_traffic.patrol.rotation = Vector3(-0.08, 0.75, 0.12)
		1:
			# Out over the drop beside it, falling back till it's all tail lamps.
			camera.fov = 60.0
			var ahead := lerpf(-15.0, 13.0, smoothstep(0.0, 1.0, part))
			camera.position = Vector3(lerpf(-11.5, -8.6, part), lerpf(1.2, 4.4, part), z + ahead) + _rattle(0.8)
			camera.look_at(Vector3(0.4, lerpf(3.6, 5.6, part), z + ahead * 0.12 - 6.0 * part))
			camera.rotate_object_local(Vector3.FORWARD, 0.03)
			_traffic.patrol.position = Vector3(17.0, lerpf(10.0, 15.0, part), z + lerpf(34.0, -46.0, part))
			_traffic.patrol.rotation = Vector3(-0.05, 0.0, sin(time * 0.8) * 0.06)
		2:
			camera.fov = 68.0
			camera.position = _carrier.position + Vector3(lerpf(0.28, 0.1, part), 2.02, lerpf(3.35, 2.5, part)) + _rattle(1.0)
			camera.look_at(_carrier.position + Vector3(-0.1 + sin(time * 0.5) * 0.12, 1.86, -4.0) + _rattle(1.8))
			_cabin.sway(delta, _rattle(1.0))
		3:
			camera.fov = 56.0
			camera.position = Vector3(lerpf(10.0, 7.0, part), lerpf(3.0, 15.0, smoothstep(0.0, 1.0, part)), lerpf(-268.0, -296.0, part))
			camera.look_at(Vector3(0.0, lerpf(16.0, 44.0, part), GATE_Z))
			for i in _doors.size():
				_doors[i].position.x = (-1.0 if i == 0 else 1.0) * lerpf(3.4, 9.6, smoothstep(0.15, 0.75, part))
	_wheels_dust.emitting = shot != 2 and delta > 0.0


# --- The road ----------------------------------------------------------------

func _build_road() -> void:
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.rusted_metal()
	var paint := MegablockKit.flat(Color(0.6, 0.42, 0.12), 0.8)
	var lit := MegablockKit.glow(LAMP_COLOR, 7.0)
	var bay := 36.0
	var z := ROAD_FROM
	while z > ROAD_TO:
		var batch := MeshBatch.new()
		var mid := z - bay / 2.0
		batch.box(concrete, Vector3(ROAD_HALF * 2.0, 0.9, bay), _put(0.0, -0.45, mid), false)
		batch.box(steel, Vector3(ROAD_HALF * 1.4, 1.6, bay), _put(0.0, -1.6, mid), false)
		for s: float in [-1.0, 1.0]:
			batch.box(paint, Vector3(0.14, 0.02, bay), _put(s * 3.2, 0.01, mid), false)
			# No walls where it's a street: people have to get across.
			if mid > RideStreet.EDGE:
				continue
			batch.box(concrete, Vector3(0.35, 0.75, bay), _put(s * (ROAD_HALF - 0.2), 0.37, mid), false)
			batch.rod(steel, 0.05, Vector3(s * (ROAD_HALF - 0.2), 1.15, z), Vector3(s * (ROAD_HALF - 0.2), 1.15, z - bay))
		for k in 6:
			batch.box(paint, Vector3(0.16, 0.02, 2.6), _put(0.0, 0.012, z - 3.0 - k * 6.0), false)
		# A pier down into the murk, and struts to it.
		batch.box(concrete, Vector3(5.0, 90.0, 4.0), _put(0.0, -47.0, mid), false)
		for s: float in [-1.0, 1.0]:
			batch.rod(steel, 0.45, Vector3(0.0, -16.0, mid + s * 2.0), Vector3(0.0, -2.2, mid + s * 14.0))
			batch.rod(steel, 0.35, Vector3(s * 2.2, -11.0, mid), Vector3(s * 5.6, -1.0, mid))
		# Gantries every other bay.
		if int(absf(z) / bay) % 2 == 0 and mid < RideStreet.EDGE:
			for s: float in [-1.0, 1.0]:
				batch.box(steel, Vector3(0.5, 9.0, 0.5), _put(s * (ROAD_HALF + 0.4), 4.0, mid), false)
				batch.rod(steel, 0.09, Vector3(s * (ROAD_HALF + 0.4), 6.2, mid), Vector3(s * (ROAD_HALF - 2.4), 8.2, mid))
			batch.box(steel, Vector3(ROAD_HALF * 2.0 + 1.4, 0.9, 0.5), _put(0.0, 8.4, mid), false)
			batch.box(MegablockKit.hazard_stripes(), Vector3(ROAD_HALF * 2.0, 0.3, 0.54), _put(0.0, 7.95, mid), false)
		batch.build(self, "Road%d" % int(absf(z)), false)
		z -= bay
	var lamps := MeshBatch.new()
	var k := int(ROAD_FROM / LAMP_GAP)
	while k * LAMP_GAP > ROAD_TO + 8.0:
		var at := k * LAMP_GAP
		if at > RideStreet.EDGE:
			k -= 1
			continue
		lamps.rod(steel, 0.09, Vector3(ROAD_HALF + 0.1, 0.0, at), Vector3(ROAD_HALF + 0.1, 6.0, at))
		lamps.rod(steel, 0.07, Vector3(ROAD_HALF + 0.1, 6.0, at), Vector3(ROAD_HALF - 1.8, 6.2, at))
		lamps.box(lit, Vector3(1.0, 0.1, 0.34), _put(ROAD_HALF - 1.5, 6.08, at), false)
		k -= 1
	lamps.build(self, "Lamps", false)


# --- The hive -----------------------------------------------------------------

func _build_city() -> void:
	_city = RideSkyline.new()
	_city.street = 0.9
	add_child(_city)
	_city.sky(HAZE, 2400.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	# The canyon's walls, then two more rows going off into the smog.
	for s: float in [-1.0, 1.0]:
		for row in 3:
			var z := 420.0 - (0.0 if s < 0.0 else 70.0)
			while z > (-1300.0 if row > 0 else -520.0):
				var size := Vector3(rng.randf_range(80.0, 120.0), rng.randf_range(330.0, 560.0) + row * 70.0, rng.randf_range(90.0, 150.0))
				var x := s * (CANYON + row * 190.0 + size.x / 2.0 + rng.randf_range(0.0, 26.0))
				_city.megablock(Vector3(x, RideSkyline.FOOT, z - size.z / 2.0), size, rng.randf_range(-7.0, 7.0), float(rng.randf() < 0.3), row == 2)
				if row == 1 and rng.randf() < 0.5:
					_city.searchlight(Vector3(x, RideSkyline.FOOT + size.y + 10.0, z - size.z / 2.0), Color(1.0, 0.82, 0.6))
				z -= size.z + rng.randf_range(26.0, 80.0)
	# Beyond both ends, the biggest of the lot.
	for spot: Array in [[-150.0, -820.0, 760.0], [120.0, -980.0, 900.0], [-20.0, -1300.0, 1050.0], [-90.0, 520.0, 700.0], [150.0, 640.0, 860.0]]:
		_city.megablock(Vector3(spot[0], RideSkyline.FOOT, spot[1]), Vector3(150.0, spot[2], 130.0), rng.randf_range(-12.0, 12.0), 0.0, true)
	# Down in the cut, well under the street.
	_city.low_city(9.0, RideStreet.CUT - 5.0, RideStreet.EDGE - 14.0, -400.0, Vector2(-58.0, -34.0))
	# Streets in the air, and what runs along the canyon.
	for spot: Array in [[34.0, 92.0, 0.0], [-128.0, 58.0, 1.0], [-196.0, 132.0, 0.0], [-262.0, 84.0, 0.0], [-352.0, 168.0, 1.0]]:
		_city.bridge(Vector3(-CANYON - 30.0, spot[1] + rng.randf_range(-10.0, 10.0), spot[0]), Vector3(CANYON + 30.0, spot[1], spot[0] + rng.randf_range(-22.0, 22.0)), spot[2])
	for side: Array in [[44.0, 19.0], [-52.0, 34.0]]:
		_build_mag_rail(side[0], side[1])
	_city.hoarding("LABOUR\nIS PRAYER", Vector3(-CANYON + 9.0, 44.0, -92.0), 90.0, Vector2(62.0, 30.0), Color(1.0, 0.36, 0.12))
	_city.hoarding("ZONE I-22", Vector3(CANYON - 9.0, 40.0, -112.0), -90.0, Vector2(70.0, 22.0), Color(1.0, 0.62, 0.22))
	_city.hoarding("SLEEP\nIS RENTED", Vector3(CANYON - 9.0, 66.0, -214.0), -90.0, Vector2(50.0, 34.0), Color(0.35, 0.95, 0.85))
	_city.hoarding("EAT. WORK.\nBE COUNTED.", Vector3(-CANYON + 9.0, 58.0, -322.0), 90.0, Vector2(56.0, 30.0), Color(0.35, 0.95, 0.85))
	# Stacks burning off, down in the cut.
	for i in 6:
		flare(self, Vector3((-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(13.0, 19.0), rng.randf_range(-34.0, -26.0), -84.0 - i * 54.0), rng.randf_range(3.0, 4.5))


## A line along the canyon on tall legs, with a lit train on it.
func _build_mag_rail(x: float, y: float) -> void:
	_city.add(RideSkyline.Part.BARE, Vector3(5.0, 2.4, 1300.0), Vector3(x, y, -250.0))
	_city.add(RideSkyline.Part.LIT, Vector3(5.4, 0.3, 1300.0), Vector3(x, y - 1.0, -250.0), Transform3D.IDENTITY, 1.0, 0.6)
	for k in 26:
		_city.add(RideSkyline.Part.BARE, Vector3(3.0, y - RideSkyline.FOOT, 3.4), Vector3(x, (y + RideSkyline.FOOT) / 2.0, 390.0 - k * 50.0))
	var train := Node3D.new()
	add_child(train)
	var batch := MeshBatch.new()
	for k in 7:
		var z := k * 17.0
		batch.bevel_box(MegablockKit.metal_panel(Color(0.3, 0.27, 0.23)), Vector3(4.4, 4.6, 16.0), _put(x, y + 3.6, z), 0.5, false)
		batch.box(MegablockKit.glow(Color(1.0, 0.76, 0.46), 4.0), Vector3(4.5, 1.1, 13.0), _put(x, y + 4.4, z), false)
	for n: float in [-8.6, 110.6]:
		batch.box(MegablockKit.glow(Color(1.0, 0.92, 0.75) if n < 0.0 else Color(1.0, 0.1, 0.04), 7.0), Vector3(3.0, 0.7, 0.4), _put(x, y + 2.6, n), false)
	batch.build(train, "Train", false)
	_trains.append(train)


# --- The two ends of the road ------------------------------------------------------

## The place at `z`: the depot's works, or Happy Heights. `arriving` if it's
## where the carrier's going, with doors to open for it.
func _build_end(z: float, depot: bool, arriving: bool) -> void:
	var root := Node3D.new()
	root.position.z = z
	root.rotation.y = 0.0 if arriving else PI
	add_child(root)
	var frame := root.transform
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.rusted_metal()
	var bronze := MegablockKit.metal_panel(Color(0.44, 0.29, 0.16))
	var lit := MegablockKit.glow(LAMP_COLOR, 5.0)
	var hot := MegablockKit.glow(Color(1.0, 0.45, 0.14), 4.0)
	var batch := MeshBatch.new()
	# A wall right across the canyon, with a mouth in it.
	for s: float in [-1.0, 1.0]:
		batch.box(concrete, Vector3(52.0, 130.0, 24.0), _put(s * 36.0, -20.0, -12.0), false)
		batch.box(steel, Vector3(3.0, 40.0, 4.0), _put(s * 11.5, 18.0, 1.0), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.9, 15.0, 0.5), _put(s * 9.6, 7.5, 0.4), false)
		for k in 5:
			batch.box(concrete, Vector3(3.6, 128.0, 4.0), _put(s * (18.0 + k * 9.5), -20.0, 1.6), false)
			for n in 6:
				batch.box(lit, Vector3(2.6, 0.7, 0.2), _put(s * (22.6 + k * 9.5), 3.0 + n * 6.6, 0.12), false)
	# Decades of plumbing, and the people who live in the wall.
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var bay := frame * _put(s * (22.75 + k * 9.5), 0.0, 0.05)
			for n in 11:
				_city.clutter.add(RideClutter.Kind.PIPES, bay * _put(-2.2 if k % 2 == 0 else 2.2, n * RideClutter.STOREY, 0.0))
				if n > 0 and (n + k) % 3 == 0:
					_city.clutter.add(RideClutter.Kind.BALCONY, bay * _put(0.0, n * RideClutter.STOREY, 0.0))
				elif n > 0 and (n * 5 + k) % 4 == 1:
					_city.clutter.add(RideClutter.Kind.AIRCON, bay * _put(0.6, n * RideClutter.STOREY, 0.0))
		for n in 5:
			_city.clutter.add(RideClutter.Kind.DUCT, frame * _put(s * 14.6, 17.0 + n * RideClutter.STOREY, 0.1))
		batch.rod(steel, 0.9, Vector3(s * 14.0, 36.0, 1.2), Vector3(s * 62.0, 36.0, 4.4))
		batch.rod(bronze, 0.6, Vector3(s * 14.0, 38.2, 1.0), Vector3(s * 62.0, 38.2, 4.2))
	batch.box(concrete, Vector3(22.0, 32.0, 24.0), _put(0.0, 31.5, -12.0), false)
	batch.box(steel, Vector3(26.0, 2.6, 5.0), _put(0.0, 16.6, 1.2), false)
	batch.box(hot, Vector3(18.0, 0.35, 0.3), _put(0.0, 15.1, 1.4), false)
	# Inside: a lit yard.
	batch.box(MegablockKit.concrete_floor(), Vector3(20.0, 0.5, 40.0), _put(0.0, -0.25, -20.0), false)
	batch.box(concrete, Vector3(20.0, 16.0, 0.5), _put(0.0, 8.0, -38.0), false)
	for k in 4:
		batch.box(lit, Vector3(14.0, 0.3, 0.8), _put(0.0, 14.6, -5.0 - k * 8.0), false)
	batch.build(root, "Gate", false)
	lamp(root, Vector3(0.0, 9.0, -10.0), Color(1.0, 0.72, 0.42), 16.0, 34.0)
	lamp(root, Vector3(0.0, 27.0, 13.0), Color(1.0, 0.55, 0.25), 14.0, 40.0)
	if arriving:
		for s: float in [-1.0, 1.0]:
			var door := Node3D.new()
			door.position = Vector3(s * 3.4, 0.0, 0.0)
			root.add_child(door)
			var leaf := MeshBatch.new()
			leaf.box(bronze, Vector3(6.8, 15.2, 1.0), _put(0.0, 7.6, 0.0), false)
			for k in 5:
				leaf.box(steel, Vector3(6.8, 0.5, 1.3), _put(0.0, 1.0 + k * 3.2, 0.0), false)
			leaf.build(door, "Leaf", false)
			_doors.append(door)
	if depot:
		_build_works(root, frame)
	else:
		_build_heights(root, frame)


## Dagbore's: chimneys, and two furnace halls the size of hills behind them.
func _build_works(root: Node3D, frame: Transform3D) -> void:
	var hot := MegablockKit.glow(Color(1.0, 0.45, 0.14), 4.0)
	DagboreEmblem.relief(root, Vector3(0.0, 30.0, 1.2), 9.0, 0.0, 0.02)
	_city.add(RideSkyline.Part.BARE, Vector3(50.0, 13.0, 3.0), Vector3(0.0, 54.0, -1.0), frame)
	for x: float in [-20.0, 20.0]:
		_city.add(RideSkyline.Part.BARE, Vector3(1.6, 12.0, 1.6), Vector3(x, 46.0, -2.0), frame)
	_sign(root, "DEPOT 9", Vector3(0.0, 54.0, 0.8), 8.5, Color(1.0, 0.7, 0.32))
	for i in 6:
		var x := (-1.0 if i % 2 == 0 else 1.0) * (20.0 + (i / 2) * 15.0)
		var top := 74.0 + (i * 37 % 41)
		var stack := MeshBatch.new()
		stack.cylinder(MegablockKit.rusted_metal(), 3.4, top, _put(x, top / 2.0, -16.0), true, false, 16)
		for k in 3:
			stack.cylinder(hot if k == 0 else MegablockKit.metal_panel(Color(0.2, 0.19, 0.18)), 3.6 + 0.3 * float(k > 0), 0.7, _put(x, top - 3.0 - k * 14.0, -16.0), true, false, 16)
		stack.build(root, "Stack%d" % i, false)
		flare(root, Vector3(x, top, -16.0), 8.0)
	for s: float in [-1.0, 1.0]:
		var hall := Vector3(s * 78.0, RideSkyline.FOOT, -110.0)
		_city.megablock(frame * hall, Vector3(96.0, 300.0 + s * 34.0, 110.0), 0.0 if frame.basis.z.z > 0.0 else 180.0)
		for k in 4:
			_city.add(RideSkyline.Part.LIT, Vector3(1.8, 60.0, 1.0), Vector3(s * (44.0 + k * 11.0), 96.0, -52.0), frame, 0.0, 1.8)
	# The headframe over the shafts, taller than anything it feeds.
	for s: float in [-1.0, 1.0]:
		for n: float in [-1.0, 1.0]:
			_city.add(RideSkyline.Part.BARE, Vector3(7.0, 330.0, 7.0), Vector3(s * 20.0, 60.0, -120.0 + n * 20.0), frame)
	for k in 9:
		_city.add(RideSkyline.Part.BARE, Vector3(47.0, 4.0, 47.0), Vector3(0.0, 48.0 + k * 21.0, -120.0), frame)
		_city.add(RideSkyline.Part.LIT, Vector3(47.6, 0.8, 47.6), Vector3(0.0, 45.4 + k * 21.0, -120.0), frame)
	_city.add(RideSkyline.Part.HAB, Vector3(64.0, 30.0, 60.0), Vector3(0.0, 238.0, -120.0), frame)
	_city.add(RideSkyline.Part.BEACON, Vector3.ONE * 5.0, Vector3(0.0, 256.0, -96.0), frame)
	_city.searchlight(frame * Vector3(-24.0, 254.0, -110.0), Color(1.0, 0.6, 0.3))


## Home: one megablock, all the way up out of sight.
func _build_heights(root: Node3D, frame: Transform3D) -> void:
	var facing := 0.0 if frame.basis.z.z > 0.0 else 180.0
	_city.megablock(frame * Vector3(0.0, 40.0, -98.0), Vector3(190.0, 520.0, 110.0), facing)
	for s: float in [-1.0, 1.0]:
		_city.add(RideSkyline.Part.BARE, Vector3(16.0, 420.0, 22.0), Vector3(s * 70.0, 100.0, -10.0), frame)
		_city.add(RideSkyline.Part.LIT, Vector3(2.0, 380.0, 1.0), Vector3(s * 70.0, 110.0, 1.6), frame, 0.0, 1.3)
		_city.add(RideSkyline.Part.BEACON, Vector3.ONE * 4.0, Vector3(s * 70.0, 312.0, -4.0), frame)
	_city.add(RideSkyline.Part.BARE, Vector3(128.0, 30.0, 6.0), Vector3(0.0, 72.0, -12.0), frame)
	for y: float in [55.8, 88.2]:
		_city.add(RideSkyline.Part.LIT, Vector3(128.0, 0.8, 7.0), Vector3(0.0, y, -12.0), frame, 0.0, 1.2)
	_sign(root, "HAPPY HEIGHTS", Vector3(0.0, 75.0, -8.6), 11.5, Color(1.0, 0.72, 0.4))
	_sign(root, "MEGABLOCK 1   ZONE I-22", Vector3(0.0, 62.5, -8.6), 5.4, Color(1.0, 0.5, 0.18))
	_sign(root, "A HOME FOR EVERY HAND", Vector3(0.0, 27.0, 0.4), 1.15, Color(0.4, 0.95, 0.85))
	_city.searchlight(frame * Vector3(-60.0, 330.0, -30.0), Color(1.0, 0.85, 0.62))


func _sign(root: Node3D, text: String, pos: Vector3, tall: float, color: Color) -> void:
	var label := _city.words(text, Vector3.ZERO, 0.0, tall, color * 1.9)
	label.reparent(root, false)
	label.position = pos


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

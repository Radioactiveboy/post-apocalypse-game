class_name CarrierRide
extends RideStage
## The road out to Depot 9, as RideScreen films it: a causeway hung in the
## canyon between hive stacks. Three shots: alongside the carrier, in the back
## of it with the rest of the crew, and the place it's going coming up ahead
## (the depot's gate, or Happy Heights on the way home).

const SHOTS: Array[float] = [0.0, 0.36, 0.66]
## Where the carrier is (z) at the start and end of each shot.
const RUNS: Array[Vector2] = [Vector2(20.0, -112.0), Vector2(-120.0, -222.0), Vector2(-300.0, -392.0)]
const ROAD_FROM := 80.0
const ROAD_TO := -424.0
const GATE_Z := -430.0
const ROAD_HALF := 6.0
const LAMP_GAP := 18.0
const DEEP := -90.0
const HAZE := Color(0.23, 0.115, 0.05)
const LAMP_COLOR := Color(1.0, 0.66, 0.34)

var from_home := true

var _carrier: Node3D
var _cabin: Node3D
var _outside: Node3D
var _wash: OmniLight3D
var _wheels_dust: CPUParticles3D
var _doors: Array[Node3D] = []


func _build() -> void:
	environment.background_color = HAZE * 0.8
	environment.ambient_light_color = Color(0.75, 0.5, 0.34)
	environment.ambient_light_energy = 0.42
	environment.fog_light_color = HAZE
	environment.fog_density = 0.0052
	environment.fog_height = -34.0
	environment.fog_height_density = 0.045
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(1.0, 0.62, 0.38)
	moon.light_energy = 0.45
	moon.rotation_degrees = Vector3(-52.0, 38.0, 0.0)
	add_child(moon)
	_build_road()
	_build_city()
	_build_destination()
	_carrier = Node3D.new()
	add_child(_carrier)
	_outside = CrewCarrier.build(_carrier, Vector3.ZERO, 0.0, true)
	_wheels_dust = ShiftFx.dust_burst(30, 0.9)
	_wheels_dust.one_shot = false
	_wheels_dust.explosiveness = 0.0
	_wheels_dust.local_coords = false
	_wheels_dust.position = Vector3(0.0, 0.4, 3.4)
	_outside.add_child(_wheels_dust)
	_wheels_dust.emitting = true
	_build_cabin()
	_wash = lamp(self, Vector3.ZERO, LAMP_COLOR, 6.0, 15.0)
	# Sign light off the stacks, so the near side isn't lost in the dark.
	lamp(_outside, Vector3(-5.5, 4.2, -2.5), Color(1.0, 0.62, 0.42), 2.6, 11.0)


func _film(along: float, delta: float) -> void:
	var shot := 0
	for i in SHOTS.size():
		if along >= SHOTS[i]:
			shot = i
	var ends := SHOTS[shot + 1] if shot + 1 < SHOTS.size() else 1.0
	var part := clampf((along - SHOTS[shot]) / (ends - SHOTS[shot]), 0.0, 1.0)
	if _cut_to(shot):
		_outside.visible = shot != 1
		_cabin.visible = shot == 1
	# Draws up at the end.
	var went := part if shot < 2 else 1.0 - pow(1.0 - part, 1.7)
	var z := lerpf(RUNS[shot].x, RUNS[shot].y, went)
	var bump := _rattle(1.0)
	_carrier.position = Vector3(0.0, 0.05 + bump.y * 0.8, z)
	_carrier.rotation.z = bump.x * 0.12
	# The road lamp nearest the carrier is the one that lights it.
	_wash.position = Vector3(ROAD_HALF - 1.4, 5.6, roundf((z - 1.0) / LAMP_GAP) * LAMP_GAP)
	match shot:
		0:
			# Out over the drop beside it, falling back till it's all tail lamps.
			camera.fov = 58.0
			var ahead := lerpf(-17.0, 9.0, smoothstep(0.0, 1.0, part))
			camera.position = Vector3(lerpf(-9.5, -7.4, part), lerpf(1.5, 4.6, part), z + ahead) + _rattle(0.8)
			camera.look_at(Vector3(0.4, lerpf(2.6, 2.4, part), z + ahead * 0.12 - 5.0 * part))
			camera.rotate_object_local(Vector3.FORWARD, 0.03)
		1:
			camera.fov = 66.0
			camera.position = _carrier.position + Vector3(0.34, 1.95, 3.0 - part * 0.55) + _rattle(1.5)
			camera.look_at(_carrier.position + Vector3(-0.22 + sin(time * 0.5) * 0.14, 1.92, -4.0) + _rattle(2.4))
		2:
			camera.fov = 52.0
			camera.position = Vector3(lerpf(-5.2, -4.3, part), lerpf(3.0, 13.0, smoothstep(0.0, 1.0, part)), lerpf(-276.0, -300.0, part))
			camera.look_at(Vector3(0.0, lerpf(9.0, 22.0, part), GATE_Z))
			for i in _doors.size():
				_doors[i].position.x = (-1.0 if i == 0 else 1.0) * lerpf(3.4, 9.6, smoothstep(0.15, 0.75, part))
	_wheels_dust.emitting = shot != 1 and delta > 0.0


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
			batch.box(concrete, Vector3(0.35, 0.75, bay), _put(s * (ROAD_HALF - 0.2), 0.37, mid), false)
			batch.box(paint, Vector3(0.14, 0.02, bay), _put(s * 3.2, 0.01, mid), false)
			batch.rod(steel, 0.05, Vector3(s * (ROAD_HALF - 0.2), 1.15, z), Vector3(s * (ROAD_HALF - 0.2), 1.15, z - bay))
		for k in 6:
			batch.box(paint, Vector3(0.16, 0.02, 2.6), _put(0.0, 0.012, z - 3.0 - k * 6.0), false)
		# A pier down into the murk, and struts to it.
		batch.box(concrete, Vector3(5.0, 90.0, 4.0), _put(0.0, -47.0, mid), false)
		for s: float in [-1.0, 1.0]:
			batch.rod(steel, 0.45, Vector3(0.0, -16.0, mid + s * 2.0), Vector3(0.0, -2.2, mid + s * 14.0))
			batch.rod(steel, 0.35, Vector3(s * 2.2, -11.0, mid), Vector3(s * 5.6, -1.0, mid))
		# Gantries every other bay.
		if int(absf(z) / bay) % 2 == 0:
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
		lamps.rod(steel, 0.09, Vector3(ROAD_HALF + 0.1, 0.0, at), Vector3(ROAD_HALF + 0.1, 6.0, at))
		lamps.rod(steel, 0.07, Vector3(ROAD_HALF + 0.1, 6.0, at), Vector3(ROAD_HALF - 1.8, 6.2, at))
		lamps.box(lit, Vector3(1.0, 0.1, 0.34), _put(ROAD_HALF - 1.5, 6.08, at), false)
		k -= 1
	lamps.build(self, "Lamps", false)
	# Overhead: what the stacks throw across at each other.
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	var spans := MeshBatch.new()
	for i in 10:
		var span_z := 30.0 - i * 34.0 + rng.randf_range(-8.0, 8.0)
		var y := rng.randf_range(20.0, 62.0)
		var tilt := Vector3(0.0, rng.randf_range(-9.0, 9.0), rng.randf_range(-12.0, 12.0))
		if i % 3 == 2:
			for n in 3:
				spans.rod(steel, 0.7, Vector3(-34.0, y + n * 1.9, span_z) - tilt, Vector3(34.0, y + n * 1.9, span_z) + tilt)
		else:
			spans.box(steel, Vector3(70.0, 4.6, 5.2), Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)), Vector3(0.0, y, span_z)), false)
			for n in 11:
				spans.box(lit, Vector3(2.2, 0.8, 5.3), _put(-27.0 + n * 5.4, y + 0.3, span_z), false)
	spans.build(self, "Spans", false)


# --- The hive -----------------------------------------------------------------

## Tower walls: a grid of windows, some of them lit, no two stacks alike.
static func tower_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
varying vec3 at;
varying vec3 facing;
varying flat float seed;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
	seed = INSTANCE_CUSTOM.x;
}

void fragment() {
	float across = abs(facing.x) > 0.5 ? at.z : at.x;
	vec2 cell = vec2(across / 2.6, at.y / 3.4);
	vec2 id = floor(cell);
	vec2 in_cell = fract(cell);
	float far = clamp(max(fwidth(cell.x), fwidth(cell.y)) * 1.6, 0.0, 1.0);
	float pane = step(0.24, in_cell.x) * step(in_cell.x, 0.76) * step(0.3, in_cell.y) * step(in_cell.y, 0.74);
	float roll = hash(id + seed * 91.0);
	// Whole floors lit, whole floors dark.
	float floor_lit = hash(vec2(id.y, seed * 37.0));
	float lit = step(0.80 - 0.34 * step(0.72, floor_lit), roll);
	float glow = mix(pane * lit, 0.07, far) * step(abs(facing.y), 0.5);
	vec3 warm = mix(vec3(1.0, 0.5, 0.18), vec3(1.0, 0.78, 0.5), hash(id.yx + 3.1));
	warm = mix(warm, vec3(0.35, 0.8, 0.75), step(0.94, hash(id + 7.7)));
	float rib = step(0.93, fract(across / 13.0)) + step(0.94, fract(at.y / 27.2));
	float stain = 0.75 + 0.25 * hash(vec2(id.x, seed));
	ALBEDO = vec3(0.105, 0.085, 0.072) * stain * (1.0 - 0.45 * pane * (1.0 - far)) * (1.0 + 0.7 * min(rib, 1.0));
	ROUGHNESS = 0.9;
	EMISSION = warm * glow * (1.0 - min(rib, 1.0)) * 1.9;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var blocks: Array[Transform3D] = []
	for s: float in [-1.0, 1.0]:
		for row in 4:
			var z := 130.0
			while z > -520.0:
				var wide := rng.randf_range(22.0, 44.0)
				var deep := rng.randf_range(20.0, 38.0)
				var tall := rng.randf_range(100.0, 180.0) + row * 34.0
				var x := s * (30.0 + row * 46.0 + deep / 2.0 + rng.randf_range(0.0, 10.0))
				# Room for the place it's going.
				if not (z < GATE_Z + 70.0 and row < 2):
					blocks.append(_block(x, DEEP, z - wide / 2.0, deep, tall, wide))
					# Set back near the top, and shoulders stuck on.
					blocks.append(_block(x, DEEP + tall, z - wide / 2.0, deep * 0.62, rng.randf_range(12.0, 46.0), wide * 0.6))
					if row == 0:
						blocks.append(_block(x - s * deep * 0.5, DEEP + tall * rng.randf_range(0.42, 0.66), z - wide * rng.randf_range(0.3, 0.7), 7.0, rng.randf_range(9.0, 22.0), wide * 0.36))
				z -= wide + rng.randf_range(3.0, 13.0)
	var cube := BoxMesh.new()
	cube.material = tower_material()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = cube
	many.instance_count = blocks.size()
	for i in blocks.size():
		many.set_instance_transform(i, blocks[i])
		many.set_instance_custom_data(i, Color(rng.randf(), 0.0, 0.0))
	var towers := MultiMeshInstance3D.new()
	towers.multimesh = many
	towers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(towers)
	# Words big enough to read from a moving bus.
	_sign("LABOUR IS PRAYER", Vector3(-29.0, 17.0, -58.0), 90.0, 5.2, Color(1.0, 0.36, 0.12))
	_sign("DAGBORE  9", Vector3(29.0, 24.0, -92.0), -90.0, 7.0, Color(1.0, 0.62, 0.22))
	_sign("ZONE I-22", Vector3(29.0, 12.0, -20.0), -90.0, 4.2, Color(0.35, 0.95, 0.85))
	_sign("SLEEP IS RENTED", Vector3(-29.0, 28.0, -330.0), 90.0, 5.6, Color(0.35, 0.95, 0.85))
	# Furnace light coming up from the bottom, and stacks burning off.
	for i in 7:
		flare(self, Vector3((-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(46.0, 88.0), rng.randf_range(26.0, 58.0), 10.0 - i * 62.0), rng.randf_range(4.0, 6.5))


static func _block(x: float, base: float, z: float, deep: float, tall: float, wide: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(deep, tall, wide)), Vector3(x, base + tall / 2.0, z))


func _sign(text: String, pos: Vector3, rot_y_deg: float, tall: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = MenuStyle.font(900)
	label.font_size = 128
	label.pixel_size = tall / 128.0
	label.modulate = color * 1.9
	label.outline_size = 0
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)


# --- Where it's going -----------------------------------------------------------

func _build_destination() -> void:
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.rusted_metal()
	var bronze := MegablockKit.metal_panel(Color(0.44, 0.29, 0.16))
	var lit := MegablockKit.glow(LAMP_COLOR, 5.0)
	var hot := MegablockKit.glow(Color(1.0, 0.45, 0.14), 4.0)
	var batch := MeshBatch.new()
	var z := GATE_Z
	# A wall right across the canyon, with a mouth in it.
	for s: float in [-1.0, 1.0]:
		batch.box(concrete, Vector3(52.0, 130.0, 24.0), _put(s * 36.0, -20.0, z - 12.0), false)
		batch.box(steel, Vector3(3.0, 40.0, 4.0), _put(s * 11.5, 18.0, z + 1.0), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.9, 15.0, 0.5), _put(s * 9.6, 7.5, z + 0.4), false)
		for k in 5:
			batch.box(concrete, Vector3(3.6, 128.0, 4.0), _put(s * (18.0 + k * 9.5), -20.0, z + 1.6), false)
			for n in 6:
				batch.box(lit, Vector3(2.6, 0.7, 0.2), _put(s * (22.6 + k * 9.5), 3.0 + n * 6.6, z + 0.12), false)
	batch.box(concrete, Vector3(22.0, 32.0, 24.0), _put(0.0, 31.5, z - 12.0), false)
	batch.box(steel, Vector3(26.0, 2.6, 5.0), _put(0.0, 16.6, z + 1.2), false)
	batch.box(hot, Vector3(18.0, 0.35, 0.3), _put(0.0, 15.1, z + 1.4), false)
	# Inside: a lit yard.
	batch.box(MegablockKit.concrete_floor(), Vector3(20.0, 0.5, 40.0), _put(0.0, -0.25, z - 20.0), false)
	batch.box(concrete, Vector3(20.0, 16.0, 0.5), _put(0.0, 8.0, z - 38.0), false)
	for k in 4:
		batch.box(lit, Vector3(14.0, 0.3, 0.8), _put(0.0, 14.6, z - 5.0 - k * 8.0), false)
	batch.build(self, "Gate", false)
	lamp(self, Vector3(0.0, 9.0, z - 10.0), Color(1.0, 0.72, 0.42), 16.0, 34.0)
	lamp(self, Vector3(0.0, 27.0, z + 13.0), Color(1.0, 0.55, 0.25), 14.0, 40.0)
	for s: float in [-1.0, 1.0]:
		var door := Node3D.new()
		door.position = Vector3(s * 3.4, 0.0, z)
		add_child(door)
		var leaf := MeshBatch.new()
		leaf.box(bronze, Vector3(6.8, 15.2, 1.0), _put(0.0, 7.6, 0.0), false)
		for k in 5:
			leaf.box(steel, Vector3(6.8, 0.5, 1.3), _put(0.0, 1.0 + k * 3.2, 0.0), false)
		leaf.build(door, "Leaf", false)
		_doors.append(door)
	if from_home:
		DagboreEmblem.relief(self, Vector3(0.0, 30.0, z + 1.2), 9.0, 0.0, 0.02)
		_sign("DEPOT 9", Vector3(0.0, 45.0, z + 1.4), 0.0, 6.0, Color(1.0, 0.7, 0.32))
		for i in 6:
			var x := (-1.0 if i % 2 == 0 else 1.0) * (20.0 + (i / 2) * 13.0)
			var top := 62.0 + (i * 37 % 19)
			var stack := MeshBatch.new()
			stack.cylinder(MegablockKit.rusted_metal(), 3.0, top, _put(x, top / 2.0, z - 14.0), true, false, 14)
			stack.cylinder(hot, 3.1, 0.6, _put(x, top - 3.0, z - 14.0), false, false, 14)
			stack.build(self, "Stack%d" % i, false)
			flare(self, Vector3(x, top, z - 14.0), 8.0)
	else:
		# Home: a slab of lit windows going up out of sight.
		var block := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(96.0, 220.0, 30.0)
		cube.material = tower_material()
		block.mesh = cube
		block.position = Vector3(0.0, 156.0, z - 16.0)
		add_child(block)
		_sign("HAPPY HEIGHTS", Vector3(0.0, 32.0, z + 4.6), 0.0, 7.5, Color(1.0, 0.72, 0.4))
		_sign("A HOME FOR EVERY HAND", Vector3(0.0, 24.5, z + 4.6), 0.0, 2.2, Color(0.4, 0.95, 0.85))


# --- In the back ------------------------------------------------------------------

func _build_cabin() -> void:
	_cabin = Node3D.new()
	_cabin.visible = false
	_carrier.add_child(_cabin)
	var plate := MegablockKit.metal_panel(Color(0.3, 0.24, 0.18))
	var dark := MegablockKit.metal_panel(Color(0.17, 0.16, 0.155))
	var rail := MegablockKit.metal_panel(Color(0.6, 0.46, 0.2))
	var batch := MeshBatch.new()
	var half := 1.42
	batch.box(MegablockKit.floor_grate(), Vector3(half * 2.0, 0.08, 7.0), _put(0.0, 0.78, 0.0), false)
	batch.box(plate, Vector3(half * 2.0, 0.08, 7.0), _put(0.0, 3.16, 0.0), false)
	for s: float in [-1.0, 1.0]:
		batch.box(plate, Vector3(0.08, 1.15, 7.0), _put(s * half, 1.35, 0.0), false)
		batch.box(plate, Vector3(0.08, 0.5, 7.0), _put(s * half, 2.93, 0.0), false)
		for k in 7:
			batch.box(dark, Vector3(0.12, 2.4, 0.16), _put(s * half, 2.0, -3.3 + k * 1.1), false)
			for b in 2:
				batch.box(dark, Vector3(0.05, 0.8, 0.04), _put(s * half, 2.3, -2.95 + k * 1.1 + b * 0.36), false)
		# Bench, grab rail, a run of pipe.
		batch.box(dark, Vector3(0.44, 0.07, 5.2), _put(s * 1.16, 1.22, 0.3), false)
		batch.rod(rail, 0.022, Vector3(s * 0.62, 2.92, -2.5), Vector3(s * 0.62, 2.92, 3.4))
		batch.rod(MegablockKit.rusted_metal(), 0.05, Vector3(s * 1.3, 3.04, -3.4), Vector3(s * 1.3, 3.04, 3.4))
	# The front: a bulkhead with the windscreen in it.
	batch.box(plate, Vector3(half * 2.0, 0.95, 0.1), _put(0.0, 1.25, -3.3), false)
	batch.box(plate, Vector3(half * 2.0, 0.42, 0.1), _put(0.0, 2.98, -3.3), false)
	for x: float in [-1.36, 0.0, 1.36]:
		batch.box(dark, Vector3(0.14, 1.3, 0.12), _put(x, 2.2, -3.3), false)
	batch.box(dark, Vector3(1.0, 0.4, 0.5), _put(-0.7, 1.7, -3.05), false)
	for k in 5:
		batch.box(MegablockKit.glow([Color(1.0, 0.5, 0.15), Color(0.3, 1.0, 0.6), Color(1.0, 0.2, 0.08)][k % 3], 3.0), Vector3(0.05, 0.03, 0.02), _put(-1.08 + k * 0.17, 1.8, -2.79), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.3, 0.12), 2.6), Vector3(0.5, 0.05, 0.12), _put(0.0, 3.1, 1.2), false)
	batch.build(_cabin, "Cabin", false)
	lamp(_cabin, Vector3(0.0, 2.85, 1.0), Color(1.0, 0.5, 0.28), 0.7, 5.0)
	# Hands stood along both sides, the driver, and nobody talking.
	var spots: Array = [[-0.98, 1.7, 80.0, 11], [0.98, 1.1, -95.0, 24], [-0.95, 0.55, 100.0, 37], [1.0, -0.2, -80.0, 45], [-0.98, -0.75, 75.0, 58], [0.96, -1.35, -100.0, 63]]
	for spot: Array in spots:
		hand(_cabin, Vector3(spot[0], 0.82, spot[1]), spot[2], spot[3], "Idle_Arms_Crossed" if int(spot[3]) % 2 == 1 else "Idle")
	hand(_cabin, Vector3(-0.72, 0.62, -2.35), 180.0, 91, "Idle")


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

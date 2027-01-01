class_name OpeningWall
extends RideStage
## The Wall round the Jade Palace, from outside it, for OpeningFilm: seven
## hundred metres of it, from one side of the world to the other, with the
## Palace's lamps over the top. Two shots: from across the causeway as the
## carrier goes by, up till you can see what it's keeping; and from in front of
## the gate, where the road stops.
##
## It's one cube many times over (wall.gdshader), and it faces +Z.

enum Part { STONE, GOLD, GALLERY, LAMP, JADE, BRONZE, BEACON }

const FOOT := -110.0
## How far off it is, and how big a circle it's part of.
const AWAY := 980.0
const ROUND := 2900.0
## Each length of it, and how many there are either side of the gate.
const BAY := 118.0
const BAYS := 24
## Its steps, from the foot up: how high each is, and how thick.
const STEPS: Array[Vector2] = [Vector2(210.0, 150.0), Vector2(185.0, 118.0), Vector2(175.0, 90.0), Vector2(160.0, 64.0)]
const HAZE := Color(0.42, 0.265, 0.17)
const JADE := Color(0.16, 0.95, 0.6)
## Where the causeway runs, across the picture.
const ROAD_Z := -30.0
const SPEED := 17.0

const GLOW := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform vec4 tint : source_color;
void fragment() {
	float d = length((UV - vec2(0.5, 0.62)) * vec2(2.0, 2.6));
	ALBEDO = tint.rgb * pow(max(1.0 - d, 0.0), 2.0) * (0.95 + 0.05 * sin(TIME * 0.7));
}
"""

var _parts: Array[Transform3D] = []
var _skins: Array[Color] = []
var _rng := RandomNumberGenerator.new()
var _city: RideSkyline
var _carrier: Node3D
var _craft: Array = []
var _queue: Array[Node3D] = []


func _make_air() -> void:
	super()
	environment.background_color = HAZE
	environment.ambient_light_color = Color(0.72, 0.52, 0.42)
	environment.ambient_light_energy = 0.42
	environment.fog_light_color = HAZE
	environment.fog_density = 0.0004
	environment.fog_sky_affect = 0.0


func _build() -> void:
	_rng.seed = 1185
	camera.far = 9000.0
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.66, 0.72, 0.86)
	moon.light_energy = 0.9
	moon.rotation_degrees = Vector3(-38.0, 48.0, 0.0)
	add_child(moon)
	var bounce := DirectionalLight3D.new()
	bounce.light_color = Color(1.0, 0.56, 0.28)
	bounce.light_energy = 0.5
	bounce.light_specular = 0.2
	bounce.rotation_degrees = Vector3(24.0, -20.0, 0.0)
	add_child(bounce)
	_city = RideSkyline.new()
	add_child(_city)
	_city.sky(HAZE, 7500.0)
	_build_wall()
	_build_gate()
	_build_palace()
	_finish_wall()
	_build_outside()
	_city.finish()
	_build_road()
	_build_traffic()


# --- The Wall ------------------------------------------------------------------

func _add(skin: Part, size: Vector3, pos: Vector3, frame := Transform3D.IDENTITY, lit := 1.0) -> void:
	_parts.append(frame * Transform3D(Basis.from_scale(size), pos))
	_skins.append(Color(_rng.randf(), float(skin), lit, 0.0))


## Where the Wall's `k`th length stands: its face at z 0, its foot at y 0.
func _length(k: float) -> Transform3D:
	var turn := k * BAY / ROUND
	return Transform3D(Basis(Vector3.UP, -turn), Vector3(sin(turn) * ROUND, FOOT, -AWAY - ROUND + cos(turn) * ROUND))


func _top() -> float:
	var high := 0.0
	for step in STEPS:
		high += step.x
	return high


func _build_wall() -> void:
	var keeps := MeshBatch.new()
	OpeningFleet._keep(keeps, Vector3.ZERO, 84.0, 4, MegablockKit.glow(Color(1.0, 0.66, 0.32), 3.0))
	var keep := Node3D.new()
	add_child(keep)
	keeps.build(keep, "Keep", false)
	var high := _top()
	for k in range(-BAYS, BAYS + 1):
		if absi(k) < 2:
			continue
		var frame := _length(k)
		var y := 0.0
		for i in STEPS.size():
			var tall := STEPS[i].x
			var face := -(STEPS[0].y - STEPS[i].y) / 2.0
			var deep := STEPS[i].y
			_add(Part.STONE, Vector3(BAY + 1.0, tall, deep), Vector3(0.0, y + tall / 2.0, face - deep / 2.0), frame, 1.0 if i > 0 else 1.5)
			# The garrison lives along the top of each, under a gilded lip.
			_add(Part.GALLERY, Vector3(BAY + 1.0, 17.0, deep), Vector3(0.0, y + tall - 15.0, face - deep / 2.0 + 5.0), frame)
			_add(Part.STONE, Vector3(BAY + 1.0, 6.5, deep), Vector3(0.0, y + tall - 2.0, face - deep / 2.0 + 9.0), frame, 0.0)
			_add(Part.GOLD, Vector3(BAY + 1.0, 1.8, deep), Vector3(0.0, y + tall + 1.6, face - deep / 2.0 + 9.6), frame)
			_add(Part.STONE, Vector3(BAY + 1.0, 4.0, deep), Vector3(0.0, y + tall - 25.5, face - deep / 2.0 + 7.0), frame, 0.0)
			# Ribs, and what holds the big ones up.
			for n in 3:
				var x := (n - 1) * BAY / 3.0
				var out := 15.0 if n == 1 else 8.0
				_add(Part.STONE, Vector3(11.0 if n == 1 else 6.0, tall - 27.0, out), Vector3(x, y + (tall - 27.0) / 2.0, face + out / 2.0 - 1.0), frame, 0.8)
				_add(Part.GOLD, Vector3(13.0 if n == 1 else 7.5, 3.0, out + 1.5), Vector3(x, y + tall - 29.0, face + out / 2.0 - 1.0), frame)
			_add(Part.LAMP, Vector3(BAY * 0.82, 1.3, 1.3), Vector3(0.0, y + 2.0, face + 15.0), frame, 0.5)
			y += tall
		# Teeth, each as big as a house.
		for n in 5:
			_add(Part.STONE, Vector3(14.0, 19.0, 15.0), Vector3((n - 2) * BAY / 5.0, high + 8.0, -STEPS[0].y / 2.0 + STEPS[3].y / 2.0), frame, 0.0)
		if k % 3 == 0:
			_build_tower(frame, high, keep)
	_build_tower(_length(-1.55), high + 60.0, keep, 1.25)
	_build_tower(_length(1.55), high + 60.0, keep, 1.25)
	keep.queue_free()


func _build_tower(frame: Transform3D, high: float, keep: Node3D, big := 1.0) -> void:
	var middle := -STEPS[0].y / 2.0
	var y := 0.0
	for i in 4:
		var tall := (high + 70.0) * ([0.34, 0.28, 0.22, 0.16] as Array[float])[i]
		var wide := (96.0 - i * 9.0) * big
		var deep := STEPS[0].y + 56.0 - i * 22.0
		_add(Part.STONE, Vector3(wide, tall, deep), Vector3(0.0, y + tall / 2.0, middle), frame, 1.3)
		_add(Part.GALLERY, Vector3(wide + 5.0, 16.0, deep + 5.0), Vector3(0.0, y + tall - 12.0, middle), frame)
		_add(Part.GOLD, Vector3(wide + 10.0, 3.0, deep + 10.0), Vector3(0.0, y + tall, middle), frame)
		for s: float in [-1.0, 1.0]:
			_add(Part.STONE, Vector3(9.0, tall - 22.0, 9.0), Vector3(s * (wide / 2.0 - 5.0), y + tall / 2.0 - 11.0, middle + deep / 2.0 + 3.0), frame, 1.0)
		_add(Part.LAMP, Vector3(2.2, tall * 0.7, 1.0), Vector3(0.0, y + tall * 0.44, middle + deep / 2.0 + 0.6), frame, 0.7)
		y += tall
	var roof := keep.get_child(0).duplicate() as MeshInstance3D
	add_child(roof)
	roof.transform = frame * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * big), Vector3(0.0, y, middle))
	_add(Part.BEACON, Vector3.ONE * 7.0, Vector3(0.0, y + 215.0 * big, middle), frame)
	_banner(frame * Vector3(0.0, high * 0.66, middle + STEPS[0].y / 2.0 + 34.0), Vector2(46.0, 215.0) * big, frame.basis)
	_city.searchlight(frame * Vector3(34.0 * big, y + 12.0, middle), Color(1.0, 0.84, 0.62), 1500.0)


## The way in, for anybody it's open to.
func _build_gate() -> void:
	var frame := _length(0.0)
	var high := _top() + 40.0
	var wide := 212.0
	var doors := 400.0
	# What's over it, then the jambs, then the doors, set back.
	_add(Part.STONE, Vector3(wide + 90.0, high - doors - 40.0, 150.0), Vector3(0.0, (high + doors + 40.0) / 2.0, -70.0), frame, 0.5)
	for s: float in [-1.0, 1.0]:
		for n in 4:
			_add(Part.STONE if n % 2 == 0 else Part.GOLD, Vector3(13.0, doors + 44.0 - n * 9.0, 30.0), Vector3(s * (wide / 2.0 + 6.0 - n * 12.0), (doors + 44.0 - n * 9.0) / 2.0, 18.0 - n * 15.0), frame, 1.8)
		_add(Part.BRONZE, Vector3(wide / 2.0 - 36.0, doors, 12.0), Vector3(s * (wide / 4.0 - 17.0), doors / 2.0, -52.0), frame)
		_add(Part.LAMP, Vector3(2.6, doors * 0.96, 2.0), Vector3(s * (wide / 2.0 - 38.0), doors * 0.49, -42.0), frame, 1.0)
	for n in 3:
		_add(Part.GOLD if n != 1 else Part.STONE, Vector3(wide + 60.0 - n * 22.0, 15.0, 36.0), Vector3(0.0, doors + 46.0 - n * 15.0, 22.0 - n * 16.0), frame, 1.0)
	_add(Part.GALLERY, Vector3(wide + 92.0, 18.0, 154.0), Vector3(0.0, high - 24.0, -70.0), frame)
	_add(Part.GALLERY, Vector3(wide + 92.0, 18.0, 154.0), Vector3(0.0, doors + 74.0, -70.0), frame)
	_add(Part.GOLD, Vector3(wide + 104.0, 5.0, 162.0), Vector3(0.0, high, -70.0), frame)
	# A hand's breadth of what's inside.
	_add(Part.JADE, Vector3(3.4, doors, 2.0), Vector3(0.0, doors / 2.0, -45.5), frame, 3.0)
	var root := Node3D.new()
	add_child(root)
	root.transform = frame
	var batch := MeshBatch.new()
	OpeningFleet._sun(batch, Transform3D(Basis.IDENTITY, Vector3(0.0, doors + 176.0, 12.0)), 74.0)
	batch.build(root, "Sun", false)
	# The road up to it, and lamps the height of a house either side.
	_add(Part.STONE, Vector3(58.0, 7.0, 620.0), Vector3(0.0, -FOOT - 5.0, 300.0), frame, 0.0)
	_add(Part.STONE, Vector3(46.0, 118.0, 600.0), Vector3(0.0, 46.0, 300.0), frame, 0.3)
	for s: float in [-1.0, 1.0]:
		_add(Part.GOLD, Vector3(1.6, 2.2, 600.0), Vector3(s * 28.0, -FOOT, 300.0), frame)
		for k in 9:
			_add(Part.STONE, Vector3(3.6, 30.0, 3.6), Vector3(s * 25.0, -FOOT + 13.0, 40.0 + k * 62.0), frame, 0.0)
			_add(Part.LAMP, Vector3(4.4, 7.0, 4.4), Vector3(s * 25.0, -FOOT + 31.0, 40.0 + k * 62.0), frame, 0.26)
			_add(Part.GOLD, Vector3(8.0, 1.6, 8.0), Vector3(s * 25.0, -FOOT + 35.5, 40.0 + k * 62.0), frame)


## What it's all round: over the top of it, every lamp on.
func _build_palace() -> void:
	var stand := func(at: Vector3, wide: float, tall: float, tiers: int) -> void:
		var y := 0.0
		# Brighter the further back it is, to come through the smog.
		var through := 1.0 + maxf(-at.z - 2400.0, 0.0) / 1500.0
		for i in tiers:
			var rise := tall * (0.42 if i == 0 else 0.58 / (tiers - 1))
			var across := wide * (1.0 - 0.62 * i / tiers)
			_add(Part.JADE, Vector3(across, rise, across), at + Vector3.UP * (y + rise / 2.0), Transform3D.IDENTITY, _rng.randf_range(0.5, 1.0) * through)
			_add(Part.GOLD, Vector3(across * 1.14, 9.0, across * 1.14), at + Vector3.UP * (y + rise), Transform3D.IDENTITY)
			y += rise
		_add(Part.GOLD, Vector3(wide * 0.05, tall * 0.16, wide * 0.05), at + Vector3.UP * (y + tall * 0.08), Transform3D.IDENTITY)
	stand.call(Vector3(0.0, FOOT, -4300.0), 620.0, 3300.0, 9)
	for s: float in [-1.0, 1.0]:
		stand.call(Vector3(s * 620.0, FOOT, -3700.0), 330.0, 2150.0, 7)
		stand.call(Vector3(s * 1250.0, FOOT, -3900.0), 300.0, 1850.0, 6)
	for k in 46:
		var x := lerpf(-3400.0, 3400.0, (k + _rng.randf()) / 46.0)
		# Inside it, all of it.
		var back := -AWAY - ROUND + sqrt(pow(ROUND - 420.0, 2.0) - pow(minf(absf(x), 2400.0), 2.0))
		if absf(x) > 2400.0:
			continue
		stand.call(Vector3(x, FOOT, minf(back, _rng.randf_range(-3300.0, -2100.0))), _rng.randf_range(90.0, 210.0), _rng.randf_range(900.0, 1500.0) * (1.15 - absf(x) / 6000.0), _rng.randi_range(4, 6))
	var quad := QuadMesh.new()
	quad.size = Vector2(13000.0, 9000.0)
	var glow := ShaderMaterial.new()
	glow.shader = Shader.new()
	glow.shader.code = GLOW
	glow.set_shader_parameter("tint", Color(0.10, 0.62, 0.40))
	quad.material = glow
	var air := MeshInstance3D.new()
	air.mesh = quad
	air.position = Vector3(0.0, 1900.0, -5200.0)
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(air)


func _finish_wall() -> void:
	var cube := BoxMesh.new()
	var material := ShaderMaterial.new()
	material.shader = load("res://scripts/story/opening/wall.gdshader")
	cube.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = cube
	many.instance_count = _parts.size()
	for i in _parts.size():
		many.set_instance_transform(i, _parts[i])
		many.set_instance_custom_data(i, _skins[i])
	var wall := MultiMeshInstance3D.new()
	wall.name = "Wall"
	wall.multimesh = many
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wall)


func _banner(at: Vector3, size: Vector2, turn: Basis) -> void:
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = size
	sheet.center_offset = Vector3(0.0, -size.y / 2.0, 0.0)
	sheet.subdivide_depth = 14
	sheet.subdivide_width = 3
	var cloth := ShaderMaterial.new()
	cloth.shader = Shader.new()
	cloth.shader.code = RideStreet.CLOTH
	cloth.set_shader_parameter("field", Color(0.62, 0.03, 0.035))
	cloth.set_shader_parameter("gold", RideStreet.GOLD)
	cloth.set_shader_parameter("size", size)
	cloth.set_shader_parameter("seed", _rng.randf())
	sheet.material = cloth
	var hung := MeshInstance3D.new()
	hung.mesh = sheet
	hung.transform = Transform3D(turn, at)
	hung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hung)


# --- This side of it --------------------------------------------------------------

## Roofs, packed in as far as anybody's let, and then nothing.
func _build_outside() -> void:
	for row in 11:
		var z := -74.0 - row * 46.0
		var x := -900.0 - _rng.randf() * 40.0
		while x < 900.0:
			var wide := _rng.randf_range(26.0, 52.0)
			if absf(x + wide / 2.0) > 62.0:
				var tall := -FOOT + _rng.randf_range(-62.0, -14.0) + row * 1.6
				var size := Vector3(wide, tall, _rng.randf_range(26.0, 40.0))
				if row < 2:
					_city.tenement(Vector3(x + wide / 2.0, FOOT, z), size, 0.0, 0.5)
				else:
					_city.add(RideSkyline.Part.HAB, size, Vector3(x + wide / 2.0, FOOT + tall / 2.0, z))
					_city.add(RideSkyline.Part.BARE, Vector3(wide * 0.5, 6.0, 12.0), Vector3(x + wide / 2.0 + _rng.randf_range(-6.0, 6.0), FOOT + tall + 2.5, z))
				if _rng.randf() < 0.45:
					_city.add(RideSkyline.Part.LIT, Vector3(wide * 0.7, 1.4, 1.0), Vector3(x + wide / 2.0, FOOT + tall - 3.0, z + size.z / 2.0 + 0.6), Transform3D.IDENTITY, float(_rng.randf() < 0.3), 1.6)
				if _rng.randf() < 0.3:
					_city.add(RideSkyline.Part.BARE, Vector3(0.9, 22.0, 0.9), Vector3(x + wide / 2.0, FOOT + tall + 11.0, z))
			x += wide + _rng.randf_range(3.0, 14.0)
	# The dead ground, with lamps across it so that nobody's missed.
	_city.add(RideSkyline.Part.BARE, Vector3(3600.0, 4.0, 1100.0), Vector3(0.0, FOOT - 2.0, -560.0))
	for k in 30:
		_city.add(RideSkyline.Part.LIT, Vector3(46.0, 1.6, 2.0), Vector3(-1500.0 + k * 103.0, FOOT + 3.0, -690.0), Transform3D.IDENTITY, 0.0, 2.0)


func _build_road() -> void:
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.rusted_metal()
	var batch := MeshBatch.new()
	var lit := MegablockKit.glow(CarrierRide.LAMP_COLOR, 7.0)
	for k in 30:
		var x := -270.0 + k * 18.0
		batch.box(concrete, Vector3(18.0, 1.0, 11.0), _put(x, -0.5, ROAD_Z), false)
		for s: float in [-1.0, 1.0]:
			batch.box(concrete, Vector3(18.0, 0.75, 0.35), _put(x, 0.37, ROAD_Z + s * 5.3), false)
			batch.rod(steel, 0.05, Vector3(x - 9.0, 1.15, ROAD_Z + s * 5.3), Vector3(x + 9.0, 1.15, ROAD_Z + s * 5.3))
		batch.box(steel, Vector3(18.0, 1.7, 7.0), _put(x, -1.8, ROAD_Z), false)
		if k % 2 == 0:
			batch.box(concrete, Vector3(3.4, 110.0, 5.0), _put(x, -56.0, ROAD_Z), false)
			for s: float in [-1.0, 1.0]:
				batch.rod(steel, 0.35, Vector3(x, -12.0, ROAD_Z), Vector3(x + s * 9.0, -2.4, ROAD_Z))
		batch.rod(steel, 0.09, Vector3(x, 0.0, ROAD_Z - 5.5), Vector3(x, 6.0, ROAD_Z - 5.5))
		batch.rod(steel, 0.07, Vector3(x, 6.0, ROAD_Z - 5.5), Vector3(x, 6.2, ROAD_Z - 3.6))
		batch.box(lit, Vector3(0.34, 0.1, 1.0), _put(x, 6.08, ROAD_Z - 3.9), false)
	batch.build(self, "Road", false)
	_carrier = Node3D.new()
	add_child(_carrier)
	_carrier.rotation.y = -PI / 2.0
	var body := CrewCarrier.build(_carrier, Vector3.ZERO, 0.0, true)
	RideStage.pin(body)
	RideStage.lamp(_carrier, Vector3(6.0, 3.2, -1.0), CarrierRide.LAMP_COLOR, 3.4, 13.0)
	# And in front of the gate, everybody who's been told to wait.
	for k in 7:
		var stood := Node3D.new()
		add_child(stood)
		stood.position = _length(0.0) * Vector3(-9.0 if k % 2 == 0 else 9.0, -FOOT - 1.4, 190.0 + k * 26.0)
		pin(CrewCarrier.build(stood, Vector3.ZERO, 0.0, false))
		_queue.append(stood)
	_queue.append(_build_crowd())


## Everybody else who's been told to, on foot.
func _build_crowd() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.transform = _length(0.0) * Transform3D(Basis.IDENTITY, Vector3(0.0, -FOOT - 1.45, 0.0))
	var shader := Shader.new()
	shader.code = RideStreet.CROWD
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = RideStreet._somebody()
	many.instance_count = 260
	for i in many.instance_count:
		var aside := (-1.0 if i % 2 == 0 else 1.0) * _rng.randf_range(2.0, 22.0)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI * float(i % 9 > 0) + _rng.randfn() * 0.3).scaled(Vector3.ONE * _rng.randf_range(0.92, 1.08)), Vector3(aside, 0.0, _rng.randf_range(30.0, 318.0))))
		many.set_instance_custom_data(i, Color(_rng.randf(), float(i % 6 == 0), _rng.randf()))
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = many
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd.extra_cull_margin = 40.0
	root.add_child(crowd)
	var batch := MeshBatch.new()
	for k in 12:
		batch.box(MegablockKit.concrete_floor(), Vector3(50.0, 0.3, 50.0), _put(0.0, -0.15, 25.0 + k * 50.0), false)
	batch.build(root, "Paving", false)
	for k in 6:
		lamp(root, Vector3(-14.0 if k % 2 == 0 else 14.0, 17.0, 50.0 + k * 56.0), CarrierRide.LAMP_COLOR, 26.0, 60.0)
	return root


func _build_traffic() -> void:
	var skins: Array[Mesh] = [RideTraffic.skimmer(Color(0.36, 0.3, 0.24)), RideTraffic.skimmer(Color(0.16, 0.27, 0.29)), RideTraffic.skimmer(Color(0.42, 0.15, 0.09)), RideTraffic._hauler()]
	for k in 46:
		var craft := MeshInstance3D.new()
		craft.mesh = skins[k % 4]
		craft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(craft)
		var lane := k % 5
		var way := 1.0 if lane % 2 == 0 else -1.0
		craft.rotation.y = -way * PI / 2.0
		_craft.append([craft, Vector3(_rng.randf_range(-700.0, 700.0), 16.0 + lane * 15.0 + _rng.randf_range(-3.0, 3.0), -96.0 - lane * 52.0), way * _rng.randf_range(30.0, 52.0)])


func _film(along: float, _delta: float) -> void:
	var shot := int(along)
	var part := along - shot
	if _cut_to(shot):
		_carrier.visible = shot == 0
		for stood in _queue:
			stood.visible = shot == 1
	for flight: Array in _craft:
		var lane: Vector3 = flight[1]
		(flight[0] as Node3D).position = Vector3(wrapf(lane.x + float(flight[2]) * time, -700.0, 700.0), lane.y + sin(time * 0.8 + lane.x) * 0.9, lane.z)
	match shot:
		0:
			# Alongside, and then up, till there's no more wall to come.
			var x := lerpf(-64.0, -64.0 + SPEED * 9.6, part)
			var up := smoothstep(0.12, 1.0, part)
			_carrier.position = Vector3(x, 0.05 + _rattle(1.0).y * 0.8, ROAD_Z)
			camera.fov = lerpf(54.0, 60.0, up)
			camera.position = Vector3(lerpf(-58.0, 60.0, part), lerpf(4.6, 520.0, pow(up, 2.0)), lerpf(-15.5, 60.0, up)) + _rattle(0.3)
			camera.look_at(Vector3(lerpf(-250.0, 0.0, smoothstep(0.0, 0.8, part)), lerpf(45.0, 560.0, smoothstep(0.0, 1.0, up)), -AWAY))
		1:
			# Down in front of it, and back to see the top.
			camera.fov = lerpf(50.0, 60.0, part)
			var gate := _length(0.0)
			camera.position = gate * Vector3(lerpf(12.0, 5.0, part), -FOOT + lerpf(6.5, 9.0, part), lerpf(330.0, 410.0, part))
			camera.look_at(gate * Vector3(0.0, -FOOT + lerpf(16.0, 330.0, smoothstep(0.12, 0.95, part)), 0.0))


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

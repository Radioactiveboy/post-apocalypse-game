class_name OpeningOrbit
extends RideStage
## Ichiro Prime from orbit, for OpeningFilm: a dead rust-coloured world with
## the city grown over it, out from the Jade Palace. Three times: drawing back
## off the Palace until it's all in the picture, with an ore hauler climbing
## out past it; the House's frigates going by; and round on the night side,
## lit from end to end, before it drops back in.
##
## The planet's painted by tools/opening/planet.py. It's RADIUS across the
## middle here, not to scale with anything.

const RADIUS := 100.0
const MAPS := "res://assets/opening/%s.jpg"
const SUNS: Array[Vector3] = [Vector3(0.85, 0.42, 0.24), Vector3(-0.66, 0.46, -0.5), Vector3(0.85, 0.42, 0.24)]
## How high the smog lies.
const SMOG := 1.016
## How far the second shot's gone when it starts to fall.
const DROPS := 0.70
const SHIPS := 900
## How far round from the Palace the Wall stands, and where the city starts
## again outside it (radians). Nobody builds up against it.
const WALL := 0.0625
const WALL_OUT := 0.071
## How big the House's ships are to it: nothing like, or you'd never see them.
const FLEET := 0.5

const SHIP := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform float clock = 0.0;
varying float glint;
void vertex() {
	// VERTEX is (height, where round it, how fast); NORMAL is what it goes round.
	vec3 axis = normalize(NORMAL);
	vec3 a = normalize(cross(axis, vec3(0.31, 0.9, 0.2)));
	vec3 b = cross(axis, a);
	float turn = VERTEX.y + clock * VERTEX.z;
	glint = 0.35 + 0.65 * fract(VERTEX.y * 7.3);
	VERTEX = (a * cos(turn) + b * sin(turn)) * VERTEX.x;
	POINT_SIZE = VIEWPORT_SIZE.y / 720.0 * (1.3 + 1.2 * glint);
}
void fragment() {
	ALBEDO = mix(vec3(1.0, 0.62, 0.3), vec3(0.75, 0.95, 1.0), step(0.7, glint)) * glint * (1.0 - smoothstep(0.2, 0.5, length(POINT_COORD - 0.5)));
}
"""

var _planet: ShaderMaterial
var _air: ShaderMaterial
var _ships: ShaderMaterial
var _sun: DirectionalLight3D
var _fill: DirectionalLight3D
var _smog: ShaderMaterial
var _towers: ShaderMaterial
var _hauler: Node3D
var _far_haulers: Array[Node3D] = []
var _fleet: Node3D


func _make_air() -> void:
	super()
	environment.background_color = Color.BLACK
	environment.ambient_light_color = Color(0.5, 0.34, 0.24)
	environment.ambient_light_energy = 0.3
	environment.fog_enabled = false
	environment.glow_intensity = 0.8
	environment.glow_bloom = 0.03


func _build() -> void:
	_planet = _shader("planet")
	for which: String in ["planet", "palace"]:
		for map: String in ["ground", "lights", "smog"]:
			_planet.set_shader_parameter("%s_%s" % [which, map], load(MAPS % ("%s_%s" % [which, map])))
	_ball(RADIUS, _planet, 192)
	_smog = _shader("smog")
	_smog.set_shader_parameter("planet_smog", load(MAPS % "planet_smog"))
	_ball(RADIUS * SMOG, _smog, 128)
	_build_towers()
	_air = _shader("air")
	_air.set_shader_parameter("radius", RADIUS)
	_ball(RADIUS * 1.16, _air, 96)
	_ball(1500.0, _shader("stars"), 32)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color(1.0, 0.8, 0.6)
	_sun.light_energy = 4.0
	_sun.directional_shadow_max_distance = 170.0
	_sun.shadow_bias = 0.03
	add_child(_sun)
	# Off the planet, onto the shady side of whatever's going by.
	_fill = DirectionalLight3D.new()
	_fill.light_color = Color(0.72, 0.62, 0.62)
	_fill.light_energy = 0.9
	add_child(_fill)
	_build_ships()
	_hauler = OpeningShips.hauler(self)
	for k in 2:
		_far_haulers.append(OpeningShips.hauler(self))
	_fleet = Node3D.new()
	add_child(_fleet)
	OpeningFleet.flagship(_fleet)
	var escort := OpeningFleet.frigate(_fleet)
	# One each side of her, a little behind and not quite level.
	escort.position = Vector3(-50.0, -9.0, 4.0)
	escort.scale = Vector3.ONE * 1.2
	var other := escort.duplicate() as Node3D
	_fleet.add_child(other)
	other.position = Vector3(50.0, -5.0, 8.0)


func _shader(which: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://scripts/story/opening/%s.gdshader" % which)
	return material


func _ball(radius: float, material: Material, sides: int) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = sides
	mesh.rings = sides / 2
	mesh.material = material
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)


## Everything coming and going: a point of light each.
func _build_ships() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var spots := PackedVector3Array()
	var axes := PackedVector3Array()
	# In lanes, since somebody's running it.
	var lanes: Array[Vector3] = []
	for k in 9:
		lanes.append(Vector3(rng.randfn(), rng.randfn() + 0.8, rng.randfn()).normalized())
	for k in SHIPS:
		var lane := rng.randi() % lanes.size()
		spots.append(Vector3(RADIUS * (1.02 + 0.012 * lane + rng.randf_range(0.0, 0.003)), rng.randf() * TAU, (0.012 + 0.002 * lane) * (1.0 if lane % 2 == 0 else -1.0)))
		axes.append((lanes[lane] + Vector3(rng.randfn(), rng.randfn(), rng.randfn()) * 0.004).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = axes
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, arrays)
	mesh.custom_aabb = AABB(Vector3.ONE * -130.0, Vector3.ONE * 260.0)
	_ships = ShaderMaterial.new()
	_ships.shader = Shader.new()
	_ships.shader.code = SHIP
	var points := MeshInstance3D.new()
	points.mesh = mesh
	points.material_override = _ships
	add_child(points)


## The city, stood up: thousands of towers, each only as tall as the city's
## thick where it is (towers.gdshader), thickest round the Palace; and the
## Palace itself, ring inside ring of them.
func _build_towers() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1313
	var spots: Array[Transform3D] = []
	var skins: Array[Color] = []
	var stand := func(angle: float, around: float, wide: float, deep: float, tall: float, jade: float, turn: float) -> void:
		var up := Vector3(sin(angle) * cos(around), sin(angle) * sin(around), cos(angle))
		var side := up.cross(Vector3(0.31, 0.9, 0.2)).normalized().rotated(up, turn)
		spots.append(Transform3D(Basis(side * wide, up * tall, side.cross(up) * deep), up * RADIUS * 0.9995))
		skins.append(Color(rng.randf(), jade, 0.0, 0.0))
	# Round about, streets and all; then the rest of the world, bigger and fewer.
	for k in 8500:
		var angle := WALL_OUT + 0.36 * pow(rng.randf(), 0.8)
		var tall := 0.16 + 1.15 * pow(rng.randf(), 3.0) * (1.25 - angle)
		stand.call(angle, rng.randf() * TAU, rng.randf_range(0.10, 0.34), rng.randf_range(0.10, 0.34), tall, 0.0, 0.4)
	# In clumps: a place has its own sort of height to it.
	for k in 620:
		var angle := rng.randf_range(0.36, 1.75)
		var around := rng.randf() * TAU
		var big := rng.randf_range(0.5, 1.25)
		for n in 22:
			var off := Vector2(rng.randfn(), rng.randfn()) * 0.026 * big
			stand.call(angle + off.x, around + off.y / sin(angle), rng.randf_range(0.12, 0.42), rng.randf_range(0.12, 0.42), big * (0.16 + 1.15 * pow(rng.randf(), 2.6) * exp(-off.length() * 14.0)), 0.0, 0.4)
	# The hives proper: you can see these ones from the moon.
	for k in 150:
		var angle := 0.105 + 1.48 * pow(rng.randf(), 1.5)
		var around := rng.randf() * TAU
		var wide := rng.randf_range(0.45, 1.0)
		var tall := rng.randf_range(1.6, 4.2)
		for n in 3:
			stand.call(angle, around, wide * (1.0 - 0.3 * n), wide * (1.0 - 0.3 * n), tall * [0.5, 0.78, 1.0][n], 0.0, 0.4)
	# The Jade Palace.
	for n in 6:
		stand.call(0.0, 0.0, 1.5 - n * 0.24, 1.5 - n * 0.24, [1.5, 2.5, 3.4, 4.3, 5.2, 6.6][n], 1.0, 0.4)
	for ring: Array in [[0.014, 10, 2.2, 0.34], [0.027, 18, 1.5, 0.36], [0.041, 30, 1.0, 0.36], [0.054, 44, 1.35, 0.3]]:
		for k: int in ring[1]:
			var around := TAU * k / float(ring[1])
			stand.call(ring[0], around, ring[3], ring[3], ring[2] * (1.0 if k % 2 == 0 else 0.62), 1.0, around)
			stand.call(ring[0], around, ring[3] * 0.5, ring[3] * 0.5, ring[2] * (1.4 if k % 2 == 0 else 0.8), 1.0, around)
	for k in 420:
		stand.call(rng.randf_range(0.009, 0.053), rng.randf() * TAU, rng.randf_range(0.08, 0.24), rng.randf_range(0.08, 0.24), rng.randf_range(0.12, 0.6), 1.0, 0.4)
	_build_wall(spots, skins, rng)
	_towers = _shader("towers")
	_towers.set_shader_parameter("planet_ground", load(MAPS % "planet_ground"))
	var box := BoxMesh.new()
	box.material = _towers
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = box
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
		many.set_instance_custom_data(i, skins[i])
	var city := MultiMeshInstance3D.new()
	city.name = "Towers"
	city.multimesh = many
	city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(city)


## The Wall round the Palace: a curtain as high as a hive, eight gates in it,
## towers between them and buttresses between those.
func _build_wall(spots: Array[Transform3D], skins: Array[Color], rng: RandomNumberGenerator) -> void:
	var stand := func(angle: float, around: float, wide: float, deep: float, tall: float) -> void:
		tall *= 1.25
		var up := Vector3(sin(angle) * cos(around), sin(angle) * sin(around), cos(angle))
		var along := Vector3(-sin(around), cos(around), 0.0)
		spots.append(Transform3D(Basis(along * wide, up * tall, along.cross(up) * deep), up * RADIUS * 0.9985))
		skins.append(Color(rng.randf(), 0.0, 1.0, tall / 8.0))
	var gates := 8
	var bays := gates * 24
	var bay := TAU * sin(WALL) * RADIUS / bays
	for k in bays:
		var around := TAU * k / bays
		# Stepped: a broad foot, the curtain, and a walk along the top.
		stand.call(WALL, around, bay * 1.03, 0.62, 0.95)
		stand.call(WALL, around, bay * 1.02, 0.42, 1.75)
		stand.call(WALL + 0.0016, around, bay * 0.42, 0.14, 1.93)
		stand.call(WALL - 0.0016, around, bay * 0.42, 0.14, 1.93)
		if k % 24 == 0:
			# A gate: two towers and what's over it.
			for s: float in [-1.0, 1.0]:
				for n in 3:
					stand.call(WALL, around + s * 0.044, 0.38 - n * 0.1, 0.74 - n * 0.18, 2.35 + n * 0.4)
			stand.call(WALL, around, 0.5, 0.60, 2.1)
		elif k % 8 == 0:
			for n in 2:
				stand.call(WALL, around, 0.32 - n * 0.11, 0.64 - n * 0.22, 2.1 + n * 0.32)
		else:
			stand.call(WALL + 0.0026, around + PI / bays, 0.07, 0.34, 1.5)


func _film(along: float, _delta: float) -> void:
	var shot := int(along)
	var part := along - shot
	if _cut_to(shot):
		for material: ShaderMaterial in [_planet, _air, _smog, _towers]:
			material.set_shader_parameter("sun", SUNS[shot])
		_sun.look_at_from_position(SUNS[shot], Vector3.ZERO)
		_hauler.visible = shot == 0
		for ship in _far_haulers:
			ship.visible = shot == 2
		_fleet.visible = shot > 0
		# Only what's close by throws a shadow you'd see.
		_sun.shadow_enabled = shot > 0
		_fill.light_energy = 0.9
	_ships.set_shader_parameter("clock", time)
	_smog.set_shader_parameter("clock", time)
	OpeningShips.run(time)
	match shot:
		0:
			_draw_back(part)
		1:
			_night(part)
		2:
			_parade(part)
	_fill.basis = camera.basis * Basis.looking_at(Vector3(0.35, -0.25, -1.0))


## Up off the Palace's roofs, and out.
func _draw_back(part: float) -> void:
	var gone := smoothstep(0.0, 1.0, part) * 0.7 + part * 0.3
	var high := RADIUS * (1.0 + 0.075 * pow(21.0, gone))
	var tip := lerpf(0.12, 0.42, gone)
	var turn := lerpf(-1.9, -0.7, gone)
	camera.fov = 50.0
	camera.position = Vector3(sin(tip) * cos(turn), sin(tip) * sin(turn), cos(tip)) * high
	var target := Vector3(0.0, 0.0, RADIUS * 1.01).lerp(Vector3(26.0, 10.0, 0.0), smoothstep(0.15, 0.85, gone))
	camera.look_at(target, Vector3(sin(lerpf(0.5, 0.0, gone)), 1.0, 0.0))
	# The hauler comes up from under, close by, and goes off ahead.
	var past := (part - 0.50) / 0.50
	_lay(_hauler, Vector3(-19.0, -9.5, -13.0).lerp(Vector3(9.0, 1.2, -36.0), past), Vector3(28.0, 10.7, -23.0), 0.25)


## Round the dark side, and down into it.
func _night(part: float) -> void:
	var fall := clampf((part - DROPS) / (1.0 - DROPS), 0.0, 1.0)
	var high := RADIUS * lerpf(lerpf(2.55, 2.15, part), 1.03, pow(fall, 1.7))
	var tip := lerpf(lerpf(0.75, 0.38, part), 0.17, smoothstep(0.0, 1.0, fall))
	var turn := lerpf(2.5, 3.1, part)
	camera.fov = lerpf(48.0, 72.0, fall * fall)
	camera.position = Vector3(sin(tip) * cos(turn), sin(tip) * sin(turn), cos(tip)) * high
	camera.look_at(Vector3(-24.0, 3.0, 0.0).lerp(Vector3(0.0, 0.0, RADIUS), smoothstep(0.0, 0.55, fall)), Vector3(0.12, 1.0, 0.0))

	# The House's, where they always are. It falls past them.
	var first := Vector3(sin(0.75) * cos(2.5), sin(0.75) * sin(2.5), cos(0.75)) * RADIUS * 2.55
	_station(Transform3D(Basis.IDENTITY, first).looking_at(Vector3(-24.0, 3.0, 0.0), Vector3(0.12, 1.0, 0.0)), Vector3(-44.0, -6.0, -106.0), Vector3(0.78, 0.03, 0.55), 0.6)


## The House, holding station: a reminder.
func _parade(part: float) -> void:
	camera.fov = lerpf(40.0, 37.0, part)
	_fill.light_energy = 2.6
	var here := _over(2.0, 0.62, -0.60)
	_station(here, Vector3(1.0, 3.0, -68.0), Vector3(-0.66, 0.0, 0.75))
	# In under the crest of her, and along.
	var on := smoothstep(0.0, 1.0, part) * 0.5 + part * 0.5
	camera.transform = here * Transform3D(Basis.IDENTITY, Vector3(-6.0, -3.0, 4.0).lerp(Vector3(-19.0, 0.5, -22.0), on))
	camera.look_at(here * Vector3(lerpf(-1.0, 1.5, on), lerpf(2.0, 5.0, on), -68.0), here.basis.y)
	for k in 2:
		_lay(_far_haulers[k], Vector3(52.0 + k * 22.0, -27.0 + k * 6.0, -104.0 - k * 9.0) + Vector3(-15.0, 7.0, 2.0) * part, Vector3(-15.0, 7.0, 2.0), 0.0)


## Somewhere `high` times as far out as the ground, looking over the edge of the world.
func _over(high: float, tip: float, turn: float) -> Transform3D:
	var out := Vector3(sin(tip) * cos(turn), sin(tip) * sin(turn), cos(tip))
	var flat := Transform3D(Basis.looking_at(-out, Vector3(0.25, 1.0, 0.0)), out * RADIUS * high)
	return flat * Transform3D(Basis(Vector3.UP, 0.16) * Basis(Vector3.RIGHT, 0.40), Vector3.ZERO)


## The fleet, with the flagship at `at` and her nose along `way`, both as seen from `from`.
func _station(from: Transform3D, at: Vector3, way: Vector3, big := FLEET) -> void:
	_fleet.transform = from * Transform3D(Basis.looking_at(way.normalized()), at)
	_fleet.scale = Vector3.ONE * big


## Puts a ship at `at` heading along `way`, both from where the camera is.
func _lay(ship: Node3D, at: Vector3, way: Vector3, roll: float) -> void:
	ship.position = camera.position + camera.basis * at
	ship.basis = camera.basis * Basis.looking_at(way.normalized()) * Basis(Vector3.BACK, roll)

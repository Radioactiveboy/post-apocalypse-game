class_name OpeningOrbit
extends RideStage
## Ichiro Prime from orbit, for OpeningFilm: a dead rust-coloured world with
## the city grown over it, out from the Jade Palace. Twice: drawing back off
## the Palace until it's all in the picture, and round on the night side,
## lit from end to end, before it drops back in.
##
## The planet's painted by tools/opening/planet.py. It's RADIUS across the
## middle here, not to scale with anything.

const RADIUS := 100.0
const MAPS := "res://assets/opening/%s.jpg"
const SUNS: Array[Vector3] = [Vector3(0.85, 0.42, 0.24), Vector3(-0.66, 0.46, -0.5)]
## How far the second shot's gone when it starts to fall.
const DROPS := 0.70
const SHIPS := 900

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
var _hauler: Node3D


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
	_air = _shader("air")
	_air.set_shader_parameter("radius", RADIUS)
	_ball(RADIUS * 1.16, _air, 96)
	_ball(1500.0, _shader("stars"), 32)
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color(1.0, 0.8, 0.6)
	_sun.light_energy = 4.0
	add_child(_sun)
	_build_ships()
	_build_hauler()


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


## An ore hauler on its way out, close enough to see its lights. Its nose is -Z.
func _build_hauler() -> void:
	_hauler = Node3D.new()
	add_child(_hauler)
	var hull := MegablockKit.metal_panel(Color(0.34, 0.27, 0.21))
	var dark := MegablockKit.metal_panel(Color(0.16, 0.15, 0.15))
	var warm := MegablockKit.glow(Color(1.0, 0.72, 0.4), 4.0)
	var batch := MeshBatch.new()
	batch.box(dark, Vector3(0.35, 0.35, 11.0), _put(0.0, 0.0, 0.0), false)
	for k in 7:
		for s: float in [-1.0, 1.0]:
			var tone := MegablockKit.metal_panel([Color(0.42, 0.24, 0.13), Color(0.27, 0.26, 0.24), Color(0.35, 0.3, 0.2)][(k * 2 + int(s > 0.0)) % 3])
			batch.bevel_box(tone, Vector3(0.95, 1.05, 1.12), _put(s * 0.62, 0.05 * sin(k * 2.0), -3.6 + k * 1.24), 0.04, false)
			batch.box(warm, Vector3(0.03, 0.05, 0.12), _put(s * 1.11, 0.36, -3.6 + k * 1.24), false)
	batch.bevel_box(hull, Vector3(1.5, 1.1, 1.9), _put(0.0, 0.15, -5.7), 0.2, false)
	batch.bevel_box(hull, Vector3(0.8, 0.6, 0.9), _put(0.0, 0.95, -5.5), 0.08, false)
	for k in 6:
		batch.box(warm, Vector3(0.07, 0.05, 0.02), _put(-0.27 + k * 0.11, 1.0, -5.96), false)
		for s: float in [-1.0, 1.0]:
			batch.box(warm, Vector3(0.02, 0.05, 0.09), _put(s * 0.76, 0.3 - 0.22 * (k % 2), -6.4 + k * 0.25), false)
	batch.bevel_box(hull, Vector3(2.0, 1.5, 1.6), _put(0.0, 0.0, 5.7), 0.12, false)
	for spot: Vector2 in [Vector2(-0.55, 0.3), Vector2(0.55, 0.3), Vector2(-0.55, -0.4), Vector2(0.55, -0.4)]:
		batch.cylinder(dark, 0.34, 0.5, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(spot.x, spot.y, 6.7)), true, false, 16)
		batch.cylinder(MegablockKit.glow(Color(0.55, 0.8, 1.0), 8.0), 0.26, 0.04, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(spot.x, spot.y, 6.96)), true, false, 16)
	batch.build(_hauler, "Hauler", false)
	pin(_hauler)


func _film(along: float, _delta: float) -> void:
	var shot := int(along)
	var part := along - shot
	if _cut_to(shot):
		_planet.set_shader_parameter("sun", SUNS[shot])
		_air.set_shader_parameter("sun", SUNS[shot])
		_sun.look_at_from_position(SUNS[shot], Vector3.ZERO)
		_hauler.visible = shot == 0
	_ships.set_shader_parameter("clock", time)
	if shot == 0:
		# Straight up off the Palace, and out.
		var gone := smoothstep(0.0, 1.0, part) * 0.75 + part * 0.25
		var high := RADIUS * (1.0 + 0.10 * pow(17.0, gone))
		var tip := lerpf(0.05, 0.42, gone)
		var turn := lerpf(-1.9, -0.7, gone)
		camera.fov = 50.0
		camera.position = Vector3(sin(tip) * cos(turn), sin(tip) * sin(turn), cos(tip)) * high
		var target := Vector3(0.0, 0.0, RADIUS).lerp(Vector3(26.0, 10.0, 0.0), smoothstep(0.1, 0.8, gone))
		camera.look_at(target, Vector3(sin(lerpf(0.5, 0.0, gone)), 1.0, 0.0))
		var past := (part - 0.62) / 0.38
		_hauler.position = camera.position + camera.basis * Vector3(lerpf(-17.0, 7.5, past), lerpf(-7.0, -1.2, past), lerpf(-12.0, -34.0, past))
		_hauler.basis = camera.basis * Basis(Vector3.UP, -2.33) * Basis(Vector3.FORWARD, 0.35)
	else:
		var fall := clampf((part - DROPS) / (1.0 - DROPS), 0.0, 1.0)
		var high := RADIUS * lerpf(lerpf(2.55, 2.15, part), 1.012, pow(fall, 1.7))
		var tip := lerpf(0.75, 0.38, part) * (1.0 - smoothstep(0.0, 1.0, fall) * 0.93)
		var turn := lerpf(2.5, 3.1, part)
		camera.fov = lerpf(48.0, 72.0, fall * fall)
		camera.position = Vector3(sin(tip) * cos(turn), sin(tip) * sin(turn), cos(tip)) * high
		camera.look_at(Vector3(-24.0, 3.0, 0.0).lerp(Vector3(0.0, 0.0, RADIUS), smoothstep(0.0, 0.55, fall)), Vector3(0.12, 1.0, 0.0))


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

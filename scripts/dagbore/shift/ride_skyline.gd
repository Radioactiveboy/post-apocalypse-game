class_name RideSkyline
extends Node3D
## The hive outside the carrier's window: megablocks half a kilometre high
## standing in the smog, the bridges between them, and the low city they
## stand on. Everything's one unit cube many times over (add(), then
## finish()), so a skyline of thousands of parts is a single draw.

## What a part is made of, for the shader.
enum Part { HAB, BARE, LIT, BEACON }

const FOOT := -110.0
const AMBER := Color(1.0, 0.6, 0.25)
const TEAL := Color(0.3, 0.9, 0.85)

const WALLS := """
shader_type spatial;
render_mode shadows_disabled;
uniform vec4 under : source_color = vec4(1.0, 0.5, 0.22, 1.0);
varying vec3 at;
varying vec3 facing;
varying float high;
varying flat vec4 part;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = VERTEX * size;
	facing = NORMAL;
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	part = INSTANCE_CUSTOM;
}

void fragment() {
	float across = abs(facing.x) > 0.5 ? at.z : at.x;
	vec2 wall = vec2(across, at.y) + part.x * 700.0;
	float upright = step(abs(facing.y), 0.5);
	float seed = floor(part.x * 97.0);
	vec3 warm = vec3(1.0, 0.5, 0.17);
	// Panels the size of houses, each its own shade of filthy.
	vec2 slab = floor(wall / vec2(13.5, 16.5));
	float stain = 0.62 + 0.5 * hash(slab + seed);
	stain *= 0.8 + 0.2 * hash(vec2(floor(wall.x / 1.7), seed));
	vec3 paint = mix(vec3(0.15, 0.115, 0.09), vec3(0.085, 0.09, 0.095), hash(vec2(seed, 4.0)));
	vec3 shine = vec3(0.0);
	if (part.y < 0.5) {
		vec2 cell = wall / vec2(2.7, 3.3);
		vec2 id = floor(cell);
		vec2 inside = fract(cell);
		float blur = clamp(max(fwidth(cell.x), fwidth(cell.y)) * 1.5, 0.0, 1.0);
		float pane = step(0.26, inside.x) * step(inside.x, 0.72) * step(0.3, inside.y) * step(inside.y, 0.7);
		// Lit by the neighbourhood: some of it's awake, most of it isn't.
		vec2 patch_id = floor(cell / vec2(5.0, 3.0));
		float awake = hash(patch_id + seed * 1.7);
		float odds = 0.06 + 0.5 * awake * awake * awake;
		float lit = step(1.0 - odds, hash(id + seed));
		vec3 tone = mix(warm, vec3(1.0, 0.78, 0.5), hash(id.yx + 3.1));
		tone = mix(tone, vec3(0.3, 0.8, 0.78), step(0.93, hash(patch_id + 7.7)));
		vec2 patches = cell / vec2(5.0, 3.0);
		float mush = clamp(max(fwidth(patches.x), fwidth(patches.y)) * 1.5, 0.0, 1.0);
		// Too far off to see a window: the patch glows instead.
		float glow = mix(pane * lit * 1.9, mix(odds * 0.42, 0.045, mush), blur);
		shine = tone * glow * upright;
		// Grooves between floors and between panels.
		float seam = step(0.94, fract(wall.x / 13.5)) + step(0.95, fract(wall.y / 16.5));
		paint *= 1.0 - 0.5 * pane * (1.0 - blur);
		paint *= 1.0 - 0.55 * min(seam, 1.0);
		shine *= 1.0 - min(seam, 1.0);
	} else if (part.y < 1.5) {
		paint *= 1.35 * (0.8 + 0.2 * step(0.12, fract(wall.y / 8.0)));
	} else if (part.y < 2.5) {
		// Strips of light, with the odd dead length.
		float dead = step(0.12, hash(floor(wall / 6.0) + seed));
		shine = mix(warm, vec3(0.32, 0.9, 0.84), part.z) * 1.5 * part.w * dead * upright;
	} else {
		shine = vec3(1.0, 0.07, 0.03) * (0.5 + 5.0 * smoothstep(0.75, 1.0, sin(TIME * 2.4 + part.x * 40.0)));
	}
	// The furnaces at the bottom light everything from below.
	float rise = exp(-max(high + 70.0, 0.0) / 60.0);
	ALBEDO = paint * stain;
	ROUGHNESS = 0.92;
	EMISSION = shine + under.rgb * paint * stain * rise * (1.1 - facing.y * 0.4);
}
"""

const SKY := """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
uniform vec4 haze : source_color;
uniform vec4 middle : source_color = vec4(0.33, 0.21, 0.17, 1.0);
uniform vec4 top : source_color = vec4(0.13, 0.125, 0.15, 1.0);
varying vec3 way;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	way = VERTEX;
}

void fragment() {
	vec3 d = normalize(way);
	float h = max(d.y, 0.0);
	vec3 sky = mix(haze.rgb, middle.rgb, smoothstep(0.02, 0.3, h));
	sky = mix(sky, top.rgb, smoothstep(0.22, 0.75, h));
	// Smog, lit from underneath by the city.
	vec2 p = d.xz / (h + 0.16);
	float smog = noise(p * 1.6 + TIME * 0.02) * 0.55 + noise(p * 3.7 - TIME * 0.03) * 0.3 + noise(p * 9.0) * 0.15;
	float bank = smoothstep(0.42, 0.78, smog) * smoothstep(0.03, 0.2, h);
	sky += haze.rgb * bank * 0.75 * (1.0 - h * 0.7);
	ALBEDO = sky;
}
"""

const BEAM := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.55, 1.0);
varying float along;
void vertex() {
	along = UV.y;
}
void fragment() {
	float edge = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	ALBEDO = tint.rgb * edge * edge * pow(clamp(along, 0.0, 1.0), 2.2) * 0.32;
}
"""

var _parts: Array[Transform3D] = []
var _skins: Array[Color] = []
var _rng := RandomNumberGenerator.new()
var _beams: Array[Node3D] = []
var _time := 0.0


func _init() -> void:
	name = "Skyline"
	_rng.seed = 2214


func _process(delta: float) -> void:
	_time += delta
	for i in _beams.size():
		_beams[i].rotation = Vector3(0.42 * sin(_time * 0.31 + i * 2.1), 0.0, 0.5 * sin(_time * 0.23 + i * 1.3))


## A box `size` across with its middle at `pos` in `frame`.
func add(skin: Part, size: Vector3, pos: Vector3, frame := Transform3D.IDENTITY, tone := 0.0, bright := 1.0) -> void:
	_parts.append(frame * Transform3D(Basis.from_scale(size), pos))
	_skins.append(Color(_rng.randf(), float(skin), tone, bright))


## A megablock standing at `foot` (its middle, at the bottom), `size` across
## and high: stepped tiers between great concrete fins, with decks round it
## every few floors, whole buildings hung off its sides, and masts.
func megablock(foot: Vector3, size: Vector3, turn_deg := 0.0, tone := 0.0, plain := false) -> void:
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(turn_deg)), foot)
	var tiers := 3 if plain else _rng.randi_range(4, 6)
	var y := 0.0
	var wide := Vector2(size.x, size.z)
	for i in tiers:
		var left := size.y - y
		var tall := left if i == tiers - 1 else left * _rng.randf_range(0.3, 0.52)
		var drift := Vector3.ZERO if i == 0 else Vector3(_rng.randf_range(-0.06, 0.06) * wide.x, 0.0, _rng.randf_range(-0.06, 0.06) * wide.y)
		var tier := frame * Transform3D(Basis.IDENTITY, drift)
		add(Part.HAB, Vector3(wide.x, tall, wide.y), Vector3(0.0, y + tall / 2.0, 0.0), tier)
		# The deck it ends in, lit along its underside.
		add(Part.BARE, Vector3(wide.x + 7.0, 5.0, wide.y + 7.0), Vector3(0.0, y + tall, 0.0), tier)
		add(Part.LIT, Vector3(wide.x + 5.0, 0.6, wide.y + 5.0), Vector3(0.0, y + tall - 3.4, 0.0), tier, tone, 0.8)
		if not plain:
			_dress_tier(tier, y, tall, wide, tone)
		y += tall
		wide *= _rng.randf_range(0.66, 0.86)
	if plain:
		return
	# What's on the roof.
	for i in 5:
		var tall := _rng.randf_range(8.0, 34.0)
		add(Part.BARE, Vector3(_rng.randf_range(4.0, 14.0), tall, _rng.randf_range(4.0, 14.0)), Vector3(_rng.randf_range(-0.3, 0.3) * wide.x, y + tall / 2.0, _rng.randf_range(-0.3, 0.3) * wide.y), frame)
	for i in 3:
		var tall := _rng.randf_range(40.0, 95.0)
		var at := Vector3(_rng.randf_range(-0.3, 0.3) * wide.x, y, _rng.randf_range(-0.3, 0.3) * wide.y)
		add(Part.BARE, Vector3(1.4, tall, 1.4), at + Vector3.UP * tall / 2.0, frame)
		add(Part.BEACON, Vector3.ONE * 3.0, at + Vector3.UP * tall, frame)


func _dress_tier(tier: Transform3D, y: float, tall: float, wide: Vector2, tone: float) -> void:
	for side in 4:
		var face := tier * Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)
		var span := wide.x if side % 2 == 0 else wide.y
		var out := (wide.y if side % 2 == 0 else wide.x) / 2.0
		# Fins, uneven, the tallest going most of the way up.
		var fins := maxi(2, int(span / 24.0))
		for k in fins + 1:
			var x := lerpf(-0.5, 0.5, float(k) / fins) * span
			var up := tall * _rng.randf_range(0.55, 1.0)
			var deep := _rng.randf_range(4.0, 9.0)
			add(Part.BARE, Vector3(_rng.randf_range(3.0, 5.5), up, deep), Vector3(x, y + up / 2.0, out + deep / 2.0 - 1.0), face)
		# A seam of light up the middle of one bay: a lift core.
		var bay := (_rng.randi_range(0, fins - 1) + 0.5) / fins - 0.5
		add(Part.BARE, Vector3(9.0, tall * 0.94, 4.0), Vector3(bay * span, y + tall * 0.47, out + 1.0), face)
		add(Part.LIT, Vector3(1.2, tall * 0.9, 1.0), Vector3(bay * span, y + tall * 0.47, out + 3.2), face, tone, 1.0)
		# Decks, and hab blocks that somebody hung off the side.
		var deck := y + _rng.randf_range(16.0, 34.0)
		while deck < y + tall - 14.0:
			add(Part.BARE, Vector3(span + 3.0, 1.6, 4.0), Vector3(0.0, deck, out + 1.4), face)
			deck += _rng.randf_range(20.0, 46.0)
		for k in int(span / 34.0) + 1:
			var pod := Vector3(_rng.randf_range(11.0, 26.0), _rng.randf_range(10.0, 34.0), _rng.randf_range(7.0, 15.0))
			var at := Vector3(_rng.randf_range(-0.42, 0.42) * span, y + _rng.randf_range(0.1, 0.85) * tall, out + pod.z / 2.0 - 0.5)
			add(Part.HAB, pod, at, face)
			add(Part.BARE, Vector3(pod.x + 2.0, 1.4, pod.z + 2.0), at - Vector3.UP * pod.y / 2.0, face)
			if k % 2 == 0:
				add(Part.LIT, Vector3(pod.x * 0.7, 0.7, 0.6), at + Vector3(0.0, -pod.y / 2.0 - 1.0, pod.z / 2.0), face, tone, 1.0)


## The low city, packed in round the megablocks' feet, from `x` to `x_far`.
func low_city(x: float, x_far: float, z_from: float, z_to: float, tops: Vector2) -> void:
	var z := z_from
	while z > z_to:
		var deep := _rng.randf_range(16.0, 34.0)
		var at := x
		while at < x_far:
			var wide := _rng.randf_range(12.0, 26.0)
			var top := _rng.randf_range(tops.x, tops.y)
			for side: float in [-1.0, 1.0]:
				var tall := top - FOOT + _rng.randf_range(-9.0, 9.0)
				var mid := Vector3(side * (at + wide / 2.0), FOOT + tall / 2.0, z - deep / 2.0)
				add(Part.HAB, Vector3(wide, tall, deep), mid)
				add(Part.BARE, Vector3(wide * 0.5, 4.0, deep * 0.4), mid + Vector3(_rng.randf_range(-3.0, 3.0), tall / 2.0 + 2.0, 0.0))
				if _rng.randf() < 0.4:
					add(Part.LIT, Vector3(wide + 0.8, 0.6, deep + 0.8), mid + Vector3.UP * (tall / 2.0 - 1.5), Transform3D.IDENTITY, float(_rng.randf() < 0.25), 0.8)
				if _rng.randf() < 0.2:
					add(Part.BARE, Vector3(1.0, 18.0, 1.0), mid + Vector3.UP * (tall / 2.0 + 9.0))
			at += wide + _rng.randf_range(2.0, 7.0)
		z -= deep + _rng.randf_range(3.0, 9.0)


## A street in the air from one side of the canyon to the other.
func bridge(from: Vector3, to: Vector3, tone := 0.0) -> void:
	var length := from.distance_to(to)
	var way := (to - from) / length
	var side := way.cross(Vector3.UP).normalized()
	var frame := Transform3D(Basis(way, side.cross(way), side), (from + to) / 2.0)
	add(Part.HAB, Vector3(length, 9.0, 11.0), Vector3.ZERO, frame)
	for y: float in [-5.4, 5.2]:
		add(Part.BARE, Vector3(length, 1.6, 14.0), Vector3(0.0, y, 0.0), frame)
	for s: float in [-1.0, 1.0]:
		add(Part.LIT, Vector3(length, 0.6, 0.5), Vector3(0.0, -4.2, s * 6.9), frame, tone, 1.0)
	for k in int(length / 18.0):
		add(Part.BARE, Vector3(1.6, 11.0, 13.0), Vector3(-length / 2.0 + 9.0 + k * 18.0, 0.0, 0.0), frame)


## Everything add()ed so far, as one mesh.
func finish() -> void:
	var cube := BoxMesh.new()
	var shader := Shader.new()
	shader.code = WALLS
	var material := ShaderMaterial.new()
	material.shader = shader
	cube.material = material
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = cube
	many.instance_count = _parts.size()
	for i in _parts.size():
		many.set_instance_transform(i, _parts[i])
		many.set_instance_custom_data(i, _skins[i])
	var city := MultiMeshInstance3D.new()
	city.name = "City"
	city.multimesh = many
	city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(city)


## The sky, in a ball round the whole set.
func sky(haze: Color, reach: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = reach
	ball.height = reach * 2.0
	var shader := Shader.new()
	shader.code = SKY
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("haze", haze)
	ball.material = material
	var dome := MeshInstance3D.new()
	dome.name = "Sky"
	dome.mesh = ball
	dome.position.z = -170.0
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)


## A searchlight on a roof, hunting about in the smog.
func searchlight(pos: Vector3, tint: Color, length := 420.0) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = length * 0.055
	cone.bottom_radius = 1.0
	cone.height = length
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 20
	var shader := Shader.new()
	shader.code = BEAM
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tint", tint)
	cone.material = material
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var beam := MeshInstance3D.new()
	beam.mesh = cone
	beam.position.y = length / 2.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(beam)
	_beams.append(pivot)


## A hoarding with a picture of words on it, `size` across, standing off a wall.
func hoarding(text: String, pos: Vector3, rot_y_deg: float, size: Vector2, color: Color) -> void:
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)), pos)
	add(Part.BARE, Vector3(size.x + 3.0, size.y + 3.0, 2.0), Vector3(0.0, 0.0, -1.6), frame)
	for s: float in [-1.0, 1.0]:
		add(Part.LIT, Vector3(size.x + 3.0, 0.7, 0.8), Vector3(0.0, s * (size.y / 2.0 + 1.0), -0.2), frame, 1.0 if color.b > color.r else 0.0, 1.2)
	var panel := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = FurnitureKit.screen(color.darkened(0.55), 0.8)
	panel.mesh = quad
	panel.transform = frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.4))
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(panel)
	var label := words(text, frame * Vector3(0.0, 0.0, 0.2), rot_y_deg, size.y * 0.5, color * 1.7)
	FurnitureKit.fit_label(label, size * Vector2(0.9, 0.86))


func words(text: String, pos: Vector3, rot_y_deg: float, tall: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = MenuStyle.font(900)
	label.font_size = 128
	label.pixel_size = tall / 128.0
	label.modulate = color
	label.outline_size = 0
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)
	return label

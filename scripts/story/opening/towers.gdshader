shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// What stands up off Ichiro Prime (OpeningOrbit): every box is stood on the
// planet by its transform and grows as tall as the city is thick there, which
// it reads off the planet's own maps. INSTANCE_CUSTOM is
// (seed, jade, wall, its height / 8), and what's the Wall is the same size from anywhere.

uniform sampler2D planet_ground : filter_linear_mipmap, repeat_disable;
uniform float planet_reach = 1.9548;
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float radius = 100.0;
varying flat vec3 up_way;
varying vec3 facing;
varying vec3 on_wall;
varying flat vec4 part;
varying flat vec2 wide;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 d = normalize(foot);
	float across = length(d.xy);
	vec2 uv = 0.5 + vec2(d.x, -d.y) / max(across, 0.00001) * atan(across, d.z) * 0.5 / planet_reach;
	vec3 ground = pow(textureLod(planet_ground, uv, 1.0).rgb, vec3(2.2));
	float city = 1.0 - smoothstep(0.035, 0.085, dot(ground, vec3(0.33)));
	part = INSTANCE_CUSTOM;
	city = max(city, max(part.y, part.z));
	// The box stands on y 0 and goes up to 1.
	VERTEX.y += 0.5;
	float tall = length(MODEL_MATRIX[1].xyz);
	wide = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	on_wall = VERTEX * vec3(wide.x, tall * city, wide.y);
	// Seen from far enough off they're only the grain of it.
	float off = distance(CAMERA_POSITION_WORLD, foot);
	float shrunk = smoothstep(45.0, 150.0, off) * (1.0 - part.z);
	city *= mix(1.0, 0.62, shrunk);
	on_wall.y *= mix(1.0, 0.62, shrunk);
	VERTEX.y *= city;
	VERTEX.xz *= step(0.12, city) * mix(1.0, 0.75, shrunk);
	up_way = d;
	facing = normalize(mat3(MODEL_MATRIX) * (NORMAL / vec3(wide.x, tall, wide.y) / vec3(wide.x, tall, wide.y)));
}

vec3 shown(vec3 light, bool web) {
	return web ? pow(max(light, vec3(0.0)), vec3(1.0 / 2.2)) : light;
}

void fragment() {
	vec3 to_sun = normalize(sun);
	float high = dot(up_way, to_sun);
	float day = smoothstep(-0.10, 0.30, high);
	vec3 sunlight = mix(vec3(1.0, 0.36, 0.12), vec3(1.0, 0.86, 0.68), smoothstep(0.0, 0.5, high)) * day;
	vec3 n = normalize(facing);
	bool roof = dot(n, up_way) > 0.7;
	float across = abs(dot(n, normalize(cross(up_way, vec3(0.31, 0.9, 0.2))))) > 0.7 ? on_wall.z : on_wall.x;
	vec2 wall = roof ? on_wall.xz : vec2(across, on_wall.y);
	vec3 skin = mix(vec3(0.085, 0.072, 0.064), vec3(0.20, 0.14, 0.095), hash(vec2(part.x * 91.0, 3.0)));
	// The Palace is black stone and jade, with gold along every edge.
	vec3 court = mix(vec3(0.02, 0.085, 0.062), vec3(0.03, 0.035, 0.04), step(0.5, hash(vec2(part.x * 17.0, 8.0))));
	skin = mix(skin, court, part.y);
	// The Wall is black, and all of a piece.
	skin = mix(skin, vec3(0.085, 0.07, 0.066), part.z);
	// Tiers, and the seams between them.
	float tier = fract(wall.y * 3.1 + part.x * 7.0);
	skin *= 0.72 + 0.4 * hash(vec2(floor(wall.y * 3.1 + part.x * 7.0), part.x * 31.0));
	skin *= roof ? 1.0 : 0.6 + 0.4 * smoothstep(0.0, 0.10, tier);
	vec2 in_by = vec2(wide.x * 0.5 - abs(on_wall.x), wide.y * 0.5 - abs(on_wall.z));
	float gilt = max(part.y, part.z) * (roof ? step(min(in_by.x, in_by.y), wide.x * 0.11) : step(0.94, tier) * part.y);
	skin = mix(skin, vec3(0.55, 0.34, 0.1), gilt);
	skin *= roof && part.y < 0.5 && part.z < 0.5 ? 0.62 : 1.0;
	// The street's in the dark.
	float off_ground = smoothstep(0.0, 0.7, on_wall.y);
	vec3 seen = skin * sunlight * max(dot(n, to_sun), 0.0) * 3.1 * (0.3 + 0.7 * off_ground);
	seen += skin * mix(vec3(0.16, 0.10, 0.07), vec3(0.34, 0.22, 0.15), day) * (0.35 + 0.65 * off_ground);
	// Windows, until they're too small to tell apart.
	vec2 grid = wall * vec2(21.0, 26.0);
	float fine = 1.0 - smoothstep(0.35, 1.0, max(fwidth(grid.x), fwidth(grid.y)));
	float lit = mix(0.17, step(0.66, hash(floor(grid) + part.x * 53.0)) * step(0.2, fract(grid.x)) * step(0.3, fract(grid.y)) * hash(floor(grid) + 5.0) * 1.7, fine);
	vec3 lamp = mix(vec3(1.0, 0.6, 0.26), vec3(0.35, 1.0, 0.72), part.y);
	float night = 1.0 - smoothstep(-0.05, 0.4, high);
	lit *= 1.0 - part.z;
	seen += roof ? lamp * night * 0.5 * hash(vec2(part.x * 61.0, 2.0)) * (1.0 - 0.6 * part.y) : lamp * lit * mix(0.28, 0.85, night) * (1.0 - 0.35 * part.y);
	seen += vec3(0.1, 0.9, 0.5) * part.y * (roof ? 0.0 : 0.05) * (0.4 + 0.6 * exp(-on_wall.y * 0.9));
	if (part.z > 0.5) {
		// Ribbed from end to end, a lit gallery under the top of it, and
		// braziers along the foot.
		float rib = fract(across * 9.0);
		seen *= roof ? 1.0 : 0.62 + 0.5 * smoothstep(0.1, 0.35, rib) * smoothstep(1.0, 0.7, rib);
		float from_top = part.w * 8.0 - on_wall.y;
		float gallery = roof ? 0.0 : smoothstep(0.05, 0.11, from_top) * smoothstep(0.30, 0.20, from_top);
		seen += vec3(1.0, 0.52, 0.2) * gallery * mix(0.55, 1.5, night) * mix(1.0, step(0.25, fract(across * 14.0)), fine);
		seen += vec3(1.0, 0.36, 0.12) * (roof ? 0.0 : 1.0) * exp(-on_wall.y * 2.2) * mix(0.10, 0.5, night);
	}
	// What comes up out of the streets.
	seen += lamp * exp(-on_wall.y * 4.5) * mix(0.05, 0.26, night) * (roof ? 0.0 : 1.0);
	// And the air between here and there.
	float edge = 1.0 - clamp(dot(up_way, normalize(CAMERA_POSITION_WORLD - up_way * radius)), 0.0, 1.0);
	vec3 air = mix(vec3(1.0, 0.33, 0.1), vec3(0.95, 0.62, 0.36), smoothstep(-0.05, 0.45, high));
	seen = mix(seen, air * (day * 1.1 + 0.035), pow(edge, 4.0) * 0.45 * exp(-on_wall.y * 0.25));
	ALBEDO = shown(seen, OUTPUT_IS_SRGB);
}

shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Ichiro Prime from orbit (OpeningOrbit). Its maps look straight down on the
// Palace, at +Z, with a pixel the same angle everywhere (tools/opening/planet.py):
// one of the whole of the near side, and a closer one of the middle of it.

uniform sampler2D planet_ground : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D planet_lights : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D planet_smog : filter_linear_mipmap, repeat_disable;
uniform sampler2D palace_ground : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D palace_lights : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D palace_smog : filter_linear_mipmap, repeat_disable;
// Radians from the Palace to the edge of each map.
uniform float planet_reach = 1.9548;
uniform float palace_reach = 0.2967;
// Toward the sun, in the planet's own space.
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float lit = 1.0;
varying vec3 out_way;

void vertex() {
	out_way = VERTEX;
}

vec3 shine(vec3 stored) {
	vec3 s = pow(stored, vec3(2.2));
	return s / (1.0 - 0.45 * s);
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Windows, `grid` of them to the radian, until they're too small to tell apart.
float windows(vec2 at, float grid) {
	vec2 p = at * grid;
	float seen = 1.0 - smoothstep(0.35, 1.1, max(fwidth(p.x), fwidth(p.y)));
	vec2 off = abs(fract(p) - 0.5);
	return mix(0.16, pow(hash(floor(p)), 5.0) * step(max(off.x, off.y), 0.36), seen);
}

// The web's renderer wants colours as they'll be shown, desktop's as light.
vec3 shown(vec3 light, bool web) {
	return web ? pow(max(light, vec3(0.0)), vec3(1.0 / 2.2)) : light;
}

// How the land lies at `d`: what's pale is high, near enough.
float lie(vec3 d, float near) {
	float across = length(d.xy);
	vec2 way = vec2(d.x, -d.y) / max(across, 0.00001) * atan(across, d.z) * 0.5;
	float far_one = dot(texture(planet_ground, 0.5 + way / planet_reach).rgb, vec3(0.33));
	return mix(far_one, dot(texture(palace_ground, 0.5 + way / palace_reach).rgb, vec3(0.33)), near);
}

float shade(vec3 d) {
	float across = length(d.xy);
	return texture(planet_smog, 0.5 + vec2(d.x, -d.y) / max(across, 0.00001) * atan(across, d.z) * 0.5 / planet_reach).r;
}

void fragment() {
	vec3 d = normalize(out_way);
	float across = length(d.xy);
	float angle = atan(across, d.z);
	vec2 way = vec2(d.x, -d.y) / max(across, 0.00001) * angle * 0.5;
	vec2 far_uv = 0.5 + way / planet_reach;
	vec2 near_uv = 0.5 + way / palace_reach;
	float near = 1.0 - smoothstep(palace_reach * 0.72, palace_reach * 0.97, angle);
	// Undone here rather than with source_color, so both renderers agree on it.
	vec3 ground = pow(mix(texture(planet_ground, far_uv).rgb, texture(palace_ground, near_uv).rgb, near), vec3(2.2));
	vec3 lights = shine(mix(texture(planet_lights, far_uv).rgb, texture(palace_lights, near_uv).rgb, near));
	// Squeezed, and paler: a city's lights, not a volcano's.
	float bright = max(lights.r, max(lights.g, lights.b));
	float jade = smoothstep(1.05, 1.5, lights.g / max(lights.r, 0.001)) * near;
	lights = mix(lights, bright * vec3(1.0, 0.74, 0.44), 0.32 * (1.0 - jade));
	lights *= 0.7 / (0.62 + bright);
	vec2 flat_at = way * 2.0;
	lights *= mix(1.0, 0.5 + 1.6 * hash(floor(flat_at * 520.0)) * hash(floor(flat_at * 190.0) + 3.0), jade);
	// Everybody who doesn't live on a main road.
	float city = 1.0 - smoothstep(0.05, 0.105, dot(ground, vec3(0.33)));
	lights += vec3(1.0, 0.68, 0.36) * city * (windows(flat_at, 900.0) * 0.16 + windows(flat_at + 7.0, 330.0) * 0.12) * (1.0 - 0.8 * jade);
	float smog = mix(texture(planet_smog, far_uv).r, texture(palace_smog, near_uv).r, near);

	float high = dot(d, normalize(sun));
	float day = smoothstep(-0.06, 0.42, high);
	// Low sun comes through a lot of muck.
	vec3 sunlight = mix(vec3(1.0, 0.36, 0.12), vec3(1.0, 0.86, 0.68), smoothstep(0.0, 0.5, high)) * day * 1.7;
	// Hills, canyons and the edges of blocks: lit on the side the sun's on.
	vec3 toward = normalize(normalize(sun) - d * high) * mix(0.0022, 0.0006, near);
	float slope = lie(d - toward, near) - lie(d + toward, near);
	float low_sun = 1.0 - smoothstep(0.25, 0.95, high);
	float relief = clamp(1.0 + slope * mix(3.0, 9.0, low_sun), 0.25, 2.3);
	// And what the smog keeps off it.
	relief *= 1.0 - 0.55 * smoothstep(0.1, 0.8, shade(normalize(d + toward * 6.0)));
	vec3 seen = ground * sunlight * relief;
	seen = mix(seen, vec3(0.52, 0.34, 0.2) * sunlight, smog * 0.12);
	float night = 1.0 - smoothstep(-0.12, 0.3, high);
	seen += lights * mix(0.1, 1.0, night) * lit * (1.0 - 0.45 * smog);
	// What the smog catches of it, from underneath.
	vec3 spread = shine(textureLod(planet_lights, far_uv, 5.0).rgb);
	seen += spread * vec3(1.0, 0.72, 0.5) * (0.12 + smog * 0.7) * night * 0.16 * lit;
	// The air, edge on.
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 air = mix(vec3(1.0, 0.33, 0.1), vec3(0.95, 0.62, 0.36), smoothstep(-0.05, 0.45, high));
	seen = mix(seen, air * (day * 1.1 + 0.035), pow(edge, 3.6) * 0.6);
	ALBEDO = shown(seen, OUTPUT_IS_SRGB);
}

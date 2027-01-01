shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
// Ichiro Prime's smog (OpeningOrbit), on a shell of its own over the city, so
// it slides over what's under it. planet.gdshader has the shadow it throws.

uniform sampler2D planet_smog : filter_linear_mipmap, repeat_disable;
uniform float planet_reach = 1.9548;
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float clock = 0.0;
varying vec3 out_way;

void vertex() {
	out_way = VERTEX;
}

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

float thick(vec3 d) {
	float across = length(d.xy);
	vec2 way = vec2(d.x, -d.y) / max(across, 0.00001) * atan(across, d.z);
	float bank = texture(planet_smog, 0.5 + way * 0.5 / planet_reach).r;
	vec2 p = way * 26.0 + clock * 0.012;
	float ragged = noise(p) * 0.5 + noise(p * 2.7 + 4.0) * 0.3 + noise(p * 7.1 - clock * 0.02) * 0.2;
	return smoothstep(0.12, 1.0, bank * (0.45 + 1.1 * ragged));
}

vec3 shown(vec3 light, bool web) {
	return web ? pow(max(light, vec3(0.0)), vec3(1.0 / 2.2)) : light;
}

void fragment() {
	vec3 d = normalize(out_way);
	vec3 to_sun = normalize(sun);
	float here = thick(d);
	// Thinner toward the sun than here: this side's lit.
	float lean = here - thick(normalize(d + to_sun * 0.006));
	float high = dot(d, to_sun);
	float day = smoothstep(-0.08, 0.4, high);
	vec3 sunlight = mix(vec3(1.0, 0.36, 0.12), vec3(1.0, 0.86, 0.68), smoothstep(0.0, 0.5, high)) * day;
	vec3 seen = vec3(0.62, 0.43, 0.28) * sunlight * clamp(0.9 + lean * 3.0, 0.45, 1.7);
	seen += vec3(0.30, 0.16, 0.08) * (1.0 - day) * 0.16;
	float edge = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = shown(seen, OUTPUT_IS_SRGB);
	ALPHA = here * 0.8 * smoothstep(0.0, 0.3, edge) * mix(0.35, 1.0, day);
}

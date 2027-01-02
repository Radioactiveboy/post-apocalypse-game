shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
// Space, over Ichiro Prime: few stars, and a dirty band of them.
varying vec3 way;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float stars(vec3 d, float grid, float few) {
	vec3 p = d * grid;
	vec3 cell = floor(p);
	float roll = hash(cell);
	vec3 spot = 0.25 + 0.5 * vec3(hash(cell + 7.0), hash(cell + 19.0), hash(cell + 31.0));
	float size = 0.10 + 0.10 * hash(cell + 47.0);
	return step(few, roll) * smoothstep(size, 0.0, length(fract(p) - spot)) * (0.25 + 0.75 * hash(cell + 3.0));
}

void vertex() {
	way = VERTEX;
}

// The web's renderer wants colours as they'll be shown, desktop's as light.
vec3 shown(vec3 light, bool web) {
	return web ? pow(max(light, vec3(0.0)), vec3(1.0 / 2.2)) : light;
}

void fragment() {
	vec3 d = normalize(way);
	float band = exp(-pow(dot(d, normalize(vec3(0.35, 0.8, 0.45))) * 3.2, 2.0));
	float cloud = noise(d * 5.0) * 0.6 + noise(d * 13.0) * 0.4;
	vec3 seen = vec3(0.0006, 0.0006, 0.001);
	seen += vec3(0.013, 0.008, 0.006) * band * cloud * cloud;
	seen += vec3(0.95, 0.92, 1.0) * stars(d, 150.0, 0.975 - band * 0.03) * 1.0;
	seen += vec3(1.0, 0.85, 0.7) * stars(d, 320.0, 0.965 - band * 0.05) * 0.5;
	ALBEDO = shown(seen, OUTPUT_IS_SRGB);
}

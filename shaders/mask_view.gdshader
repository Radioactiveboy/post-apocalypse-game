shader_type canvas_item;
// Looking out through a respirator's two eyepieces (PlantGas): rubber round
// the edges, and glass that mists as you breathe out.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
// How much of the mask you can see: 1 from behind your own eyes, less over your shoulder.
uniform float worn : hint_range(0.0, 1.0) = 0.0;
uniform float breath : hint_range(0.0, 1.0) = 0.0;
// How much of what's in the air gets to you, 0 to 1.
uniform float poison : hint_range(0.0, 1.0) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 wide = vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0);
	vec2 p = (SCREEN_UV - 0.5) * wide;
	// Two rounds that run together in the middle.
	float eye = wide.x * 0.24;
	float gap = min(length((p - vec2(-eye, 0.01)) * vec2(0.86, 1.0)), length((p - vec2(eye, 0.01)) * vec2(0.86, 1.0)));
	gap = min(gap, length(max(abs(p) - vec2(eye, 0.36), 0.0)) + 0.45);
	float rim = smoothstep(0.47, 0.57, gap);
	float mist = smoothstep(0.24, 0.56, gap + 0.07 * noise(p * 9.0)) * (0.25 + 0.75 * breath) * smoothstep(0.35, -0.5, -p.y - 0.05);
	float scratch = smoothstep(0.985, 1.0, noise(vec2(p.x * 160.0 + p.y * 40.0, p.y * 3.0))) * 0.05;
	// Poisoned, everything swims and goes the wrong colour.
	vec2 swim = vec2(sin(TIME * 1.7 + p.y * 7.0), cos(TIME * 1.3 + p.x * 6.0)) * 0.008 * poison;
	vec3 seen = textureLod(screen_texture, SCREEN_UV + swim, mist * 2.6 * worn + poison * 1.4).rgb;
	float grey = dot(seen, vec3(0.3, 0.59, 0.11));
	seen = mix(seen, vec3(grey * 0.95, grey * 1.05, grey * 0.5) + vec3(0.02, 0.03, 0.0), poison * 0.65);
	seen *= 1.0 - poison * 0.75 * smoothstep(0.25, 0.85, length(p) + 0.08 * sin(TIME * 5.0));
	seen += worn * (mist * vec3(0.05, 0.058, 0.05) + scratch * grey);
	vec3 rubber = vec3(0.012, 0.012, 0.011) + 0.016 * smoothstep(0.05, 0.0, abs(gap - 0.56)) * vec3(1.0, 0.95, 0.85);
	COLOR = vec4(mix(seen, rubber, rim * worn), 1.0);
}

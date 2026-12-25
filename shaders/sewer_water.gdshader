shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// The sewers' water (SewerKit.water): thick, brown-green and on the move. Two
// layers of ripples slide past each other along `flow`, and scum gathers in
// strings between them. No screen or depth reads, so it's the same on the web.

uniform sampler2D ripples : hint_normal, filter_linear_mipmap, repeat_enable;
uniform vec3 murk : source_color = vec3(0.10, 0.105, 0.045);
uniform vec3 scum : source_color = vec3(0.34, 0.33, 0.20);
// Metres a second along world X and Z.
uniform vec2 flow = vec2(0.35, 0.0);
uniform float foam : hint_range(0.0, 1.0) = 0.5;
uniform float clarity : hint_range(0.0, 1.0) = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	vec3 a = texture(ripples, at * vec2(0.17, 0.26) - flow * TIME * 0.2).xyz;
	vec3 b = texture(ripples, at.yx * vec2(0.41, 0.30) - flow.yx * TIME * 0.42 + vec2(0.37, 0.11)).xyz;
	vec2 tilt = (a.xy + b.xy - 1.0);
	float strings = texture(ripples, at * vec2(0.055, 0.21) + tilt * 0.05 - flow * TIME * 0.07).x;
	float patches = texture(ripples, at * vec2(0.031, 0.05) - flow * TIME * 0.035).y;
	float skin = smoothstep(0.60, 0.72, strings) * smoothstep(0.45, 0.62, patches) * foam;
	ALBEDO = mix(murk * (0.8 + 0.5 * a.x), scum, skin * 0.75);
	NORMAL_MAP = vec3(tilt * mix(0.5, 0.2, skin) + 0.5, 1.0);
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(0.09, 0.75, skin);
	SPECULAR = 0.6;
	ALPHA = mix(1.0, 0.72 + 0.28 * skin, clarity);
}

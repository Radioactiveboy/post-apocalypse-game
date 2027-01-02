shader_type canvas_item;
// The picture behind a choice (ChoiceBackdrop). The bright parts lean further
// than the dark ones as it moves, which is enough to give it some depth; then
// it's graded by what the choice weighs (-1 bad, 1 good), and darkened where
// the words go.

uniform vec2 lean = vec2(0.0);
uniform float clock = 0.0;
uniform float weighs = 0.0;
// From the left, the right and the bottom.
uniform vec3 shade = vec3(0.0, 0.0, 0.75);
uniform vec2 screen = vec2(1280.0, 720.0);

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void fragment() {
	// In a little, so there's something to lean into.
	vec2 at = (UV - 0.5) * (0.93 - 0.008 * sin(clock * 0.17)) + 0.5;
	// Nearer the bottom of a picture is nearer to you.
	float near = smoothstep(0.25, 1.0, UV.y);
	at += lean * mix(0.008, 0.03, near);
	vec3 color = texture(TEXTURE, at).rgb;
	float grey = dot(color, vec3(0.3, 0.55, 0.15));
	vec3 cold = mix(vec3(grey), color, 0.5) * vec3(0.8, 0.95, 1.12);
	vec3 warm = mix(vec3(grey), color, 1.12) * vec3(1.14, 1.0, 0.82);
	color = mix(color, weighs < 0.0 ? cold : warm, abs(weighs) * 0.85);
	float edge = length((UV - 0.5) * vec2(1.1, 1.2));
	color *= 1.0 - smoothstep(0.36, 0.84, edge) * mix(0.55, 0.8, max(-weighs, 0.0));
	color *= 1.0 - shade.x * (1.0 - smoothstep(0.1, 0.52, UV.x));
	color *= 1.0 - shade.y * smoothstep(0.48, 0.9, UV.x);
	color *= 1.0 - shade.z * smoothstep(0.42, 0.95, UV.y);
	color += (grain(floor(UV * screen / 2.0) + floor(clock * 18.0)) - 0.5) * 0.035;
	COLOR = vec4(color, COLOR.a);
}

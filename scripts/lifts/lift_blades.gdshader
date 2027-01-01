shader_type spatial;
render_mode unshaded, shadows_disabled;
// The blades of light up the walls of the lift car (LiftCar): at rest they
// breathe; on the move, pulses run down them as the floors do, or up.
// UV.y runs up the blade.

uniform vec3 tint : source_color = vec3(0.3, 1.0, 0.72);
uniform vec3 hot : source_color = vec3(1.0, 0.62, 0.22);
// Metres gone by, and how fast they're going (0 to 1).
uniform float gone = 0.0;
uniform float rush = 0.0;
uniform float power = 1.0;

void fragment() {
	float along = UV.y;
	float idle = 0.55 + 0.12 * sin(TIME * 1.4 + along * 5.0);
	float beat = fract(along * 1.5 + gone * 0.45);
	float pulse = exp(-beat * 7.0) + 0.5 * exp(-(1.0 - beat) * 26.0);
	float cells = smoothstep(0.04, 0.1, abs(fract(along * 26.0) - 0.5) * 2.0);
	float level = mix(idle, 0.18 + 2.1 * pulse, rush) * mix(0.5, 1.0, cells);
	float edge = smoothstep(0.5, 0.2, abs(UV.x - 0.5));
	ALBEDO = mix(tint, hot, rush * pulse * 0.55) * level * edge * power * 1.35;
}

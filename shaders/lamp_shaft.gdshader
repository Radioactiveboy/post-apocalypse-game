shader_type spatial;
// Dust and sweat lit up under a pit's lamp: brightest at the lamp, gone by the
// floor. Works in Forward+ and WebGL2.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.78, 0.5);
uniform float strength = 0.1;
// UV.y is the height up the shaft (m).
uniform float tall = 5.0;

void fragment() {
	// Clamped: NaN from a dot() a hair over 1 smears through glow and fog.
	float face = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float up = clamp(UV.y / tall, 0.0, 1.0);
	ALBEDO = tint * strength * face * face * up * up;
}

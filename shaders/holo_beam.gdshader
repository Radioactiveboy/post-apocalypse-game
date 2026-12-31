shader_type spatial;
// The light fanning up from the holo-tree's projector: brightest at the lens,
// gone a few metres up. Works in Forward+ and WebGL2.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.35, 1.0, 0.65, 1.0);

void fragment() {
	// Clamped: NaN from a dot() a hair over 1 smears through glow and fog.
	float face = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float rays = 0.7 + 0.3 * sin(UV.x * 100.53) * sin(UV.x * 43.98 + TIME * 0.4);
	// UV.y is 0 at the top of the cone and 0.5 at the bottom.
	float up = clamp(UV.y * 2.0, 0.0, 1.0);
	ALBEDO = tint.rgb * 0.3 * up * up * face * rays;
}

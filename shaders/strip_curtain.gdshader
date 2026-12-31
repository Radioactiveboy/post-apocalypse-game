shader_type spatial;
render_mode cull_disabled, depth_draw_always, diffuse_burley, specular_schlick_ggx;
// Hanging strips of thick, yellowed PVC (StripCurtain). They hang from the
// top edge, part round whoever walks through and swing after them.
// UV is 0..1 across and down a strip; UV2.x is where along the rail the strip
// hangs (m), UV2.y its own random number.

uniform vec3 plastic : source_color = vec3(0.60, 0.54, 0.36);
uniform vec3 dirt : source_color = vec3(0.16, 0.10, 0.05);
// Whoever's nearest, in the curtain's space (x along the rail, z through it);
// w is how much they count, 0 to 1.
uniform vec4 walker = vec4(0.0, 0.0, 9.0, 0.0);
// How far the hems hang out of true, along z (m).
uniform float swing = 0.0;
// Which way the walker's pushing, along z.
uniform float push = 0.0;

varying float grubby;

void vertex() {
	float down = UV.y;
	float off = UV2.x - walker.x;
	float near = exp(-off * off / 0.2) * exp(-walker.z * walker.z / 0.3) * walker.w;
	float side = off < 0.0 ? -1.0 : 1.0;
	VERTEX.x += side * near * 0.36 * pow(down, 0.8);
	VERTEX.z += (push * near * 0.45 + swing * (0.6 + 0.8 * UV2.y) + sin(TIME * (0.9 + UV2.y * 0.5) + UV2.y * 40.0) * 0.012) * down * down;
	VERTEX.y += (near * 0.12 + abs(swing) * 0.15) * down * down;
	grubby = UV2.y;
}

void fragment() {
	// Thick at the welted edges, smeared at hand height, black at the hem.
	float edge = smoothstep(0.38, 0.5, abs(UV.x - 0.5));
	float streak = 0.5 + 0.5 * sin(UV.x * 19.0 + grubby * 50.0 + sin(UV.y * 6.0 + grubby * 20.0) * 1.6);
	float hands = exp(-pow((UV.y - 0.5 - 0.1 * grubby) * 5.0, 2.0));
	float muck = clamp(smoothstep(0.62, 1.0, UV.y) * 0.75 + hands * 0.45 * streak + 0.2 * streak * grubby, 0.0, 1.0);
	ALBEDO = mix(plastic, dirt, muck);
	ROUGHNESS = mix(0.16, 0.7, muck);
	SPECULAR = 0.6;
	ALPHA = clamp(0.40 + edge * 0.3 + muck * 0.42, 0.0, 0.94);
}

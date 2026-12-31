shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Anything painted, padded or rubber in the Kings' gym (GymFinish.worn): the
// vertex colour, with the dirt ground in, the surface cracked and rubbed
// through to what's under it. All one material, whatever the colour. Sized by
// UV in metres, so it stays put on things that move.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
// What shows where it's rubbed through.
uniform vec3 under : source_color = vec3(0.34, 0.29, 0.22);
uniform float wear = 0.5;
uniform float gloss = 0.5;

void fragment() {
	vec2 at = UV;
	float a = texture(noise, at / 11.0).r;
	float b = texture(noise, at / 3.1 + 0.37).r;
	float c = texture(noise, at / vec2(2.6, 7.0) + 0.61).g;
	vec3 colour = pow(COLOR.rgb, vec3(2.2)) * tint * (1.15 + 1.0 * a);
	float rubbed = smoothstep(0.74 - 0.18 * wear, 0.78 - 0.18 * wear, b + (c - 0.5) * 0.3);
	colour = mix(colour, under * (0.4 + 0.8 * a), rubbed * 0.6);
	// Creases, dark with it.
	float crease = 1.0 - smoothstep(0.0, 0.035, abs(c - 0.5));
	colour *= 1.0 - 0.4 * crease * wear;
	float grime = smoothstep(0.48, 0.8, texture(noise, at / 6.3 + 0.13).r);
	colour = mix(colour, vec3(0.022, 0.018, 0.013), grime * 0.5);
	ALBEDO = colour;
	ROUGHNESS = clamp(mix(1.0 - gloss, 0.95, max(rubbed, grime * 0.7)) + (b - 0.5) * 0.25, 0.08, 1.0);
	SPECULAR = 0.4;
}

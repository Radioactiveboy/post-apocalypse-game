shader_type canvas_item;
// Drunk eyes (scripts/boozer/tipsy.gd): the picture sways, splits in two and
// goes soft and warm toward the edges. `amount` 0 is sober, 1 is as bad as
// it gets. Works in Forward+ and WebGL2.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 middle = uv - 0.5;
	// Pulled in a little first, so the sway never shows past the screen's edge.
	uv = 0.5 + middle * (1.0 - 0.05 * amount);
	uv.x += sin(clock * 0.9 + uv.y * 4.0) * 0.011 * amount;
	uv.y += sin(clock * 0.7 + uv.x * 3.0) * 0.009 * amount;
	// Two pictures that drift apart and come back together.
	vec2 apart = vec2(cos(clock * 0.53), sin(clock * 0.41) * 0.4) * amount;
	apart *= 0.002 + 0.007 * (0.5 + 0.5 * sin(clock * 0.31));
	vec3 one = texture(screen, uv + apart).rgb;
	vec3 two = texture(screen, uv - apart).rgb;
	float edge = smoothstep(0.15, 0.7, length(middle)) * amount;
	vec2 soft = normalize(middle + 0.0001) * 0.012 * edge;
	vec3 color = (one + two) * 0.5;
	color = mix(color, (texture(screen, uv + soft).rgb + texture(screen, uv - soft).rgb) * 0.5, edge * 0.6);
	color *= mix(vec3(1.0), vec3(1.06, 1.0, 0.88), amount);
	COLOR = vec4(color * (1.0 - edge * 0.35), 1.0);
}

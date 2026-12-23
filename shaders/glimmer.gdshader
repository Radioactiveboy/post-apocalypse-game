shader_type canvas_item;
// Glim (scripts/den/glimmer.gd): the picture breathes, everything bright grows
// a gold and violet edge, and the colours drift. `amount` is how far in you
// are; `low` is the comedown, when it all goes grey and tight instead.
// Works in Forward+ and WebGL2.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float low : hint_range(0.0, 1.0) = 0.0;
uniform float clock = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 middle = uv - 0.5;
	float away = length(middle);
	// Breathing in and out from the middle, pulled in so the edge never shows.
	float breath = sin(clock * 1.1 - away * 7.0) * 0.012;
	uv = 0.5 + middle * (1.0 - (0.03 + breath) * amount);
	uv += vec2(sin(clock * 0.6 + uv.y * 9.0), cos(clock * 0.5 + uv.x * 8.0)) * 0.003 * amount;

	// Red and blue slide apart further out.
	vec2 split = middle * 0.014 * amount * (0.6 + 0.4 * sin(clock * 0.8));
	vec3 color = vec3(texture(screen, uv + split).r, texture(screen, uv).g, texture(screen, uv - split).b);

	// A ring of taps: what's brighter round about bleeds in as an edge of light.
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7853982 + clock * 0.15;
		vec3 tap = texture(screen, uv + vec2(cos(a) * 0.5625, sin(a)) * 0.01).rgb;
		glow += max(tap - color, vec3(0.0));
	}
	float edge = clamp(dot(glow, vec3(0.3, 0.5, 0.2)) * 0.32, 0.0, 1.0);
	float turn = 0.5 + 0.5 * sin(clock * 0.7 + middle.x * 5.0 + middle.y * 3.0);
	vec3 tint = mix(vec3(1.0, 0.72, 0.28), vec3(0.62, 0.36, 1.0), turn);
	color += tint * edge * 0.9 * amount;
	// Shadows go violet, lights go gold.
	float light = clamp(dot(color, vec3(0.3, 0.59, 0.11)), 0.0, 1.0);
	color = mix(color, color * mix(vec3(0.95, 0.82, 1.35), vec3(1.15, 1.04, 0.82), light), 0.7 * amount);
	color += vec3(0.025, 0.008, 0.05) * amount * (1.0 - light);

	// Coming down.
	color = mix(color, vec3(light) * vec3(0.86, 0.95, 0.9), 0.65 * low);
	color *= 1.0 - smoothstep(0.25, 0.75, away) * (0.55 + 0.1 * sin(clock * 2.2)) * low;
	COLOR = vec4(color, 1.0);
}

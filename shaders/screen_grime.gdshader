// Full-screen grade and grime, drawn over the 3D view (below the HUD).
// Lens fringing, dirt on the lens that catches bright lights, a split-tone
// colour grade, vignette, a faint mains flicker, scanlines and film grain.
// Plain canvas shader, so it runs the same in Forward+ and Compatibility.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
// Seamless noise, red channel: where the lens is smeared.
uniform sampler2D grime_texture : repeat_enable, filter_linear;

// Master strength for everything below (0 turns the effect off).
uniform float intensity : hint_range(0.0, 1.0) = 1.0;
uniform vec3 shadow_tint : source_color = vec3(0.25, 0.42, 0.45);
uniform vec3 highlight_tint : source_color = vec3(1.0, 0.78, 0.5);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.35;
uniform float saturation : hint_range(0.0, 2.0) = 0.78;
uniform float contrast : hint_range(0.5, 2.0) = 1.12;
uniform float grain : hint_range(0.0, 0.3) = 0.06;
uniform float vignette : hint_range(0.0, 1.0) = 0.55;
uniform float aberration : hint_range(0.0, 0.02) = 0.004;
uniform float grime : hint_range(0.0, 1.0) = 0.35;
uniform float flicker : hint_range(0.0, 0.1) = 0.015;
uniform float scanlines : hint_range(0.0, 0.2) = 0.025;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

// Hash without sine, so it stays stable on WebGL's lower float precision.
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centre = uv - 0.5;
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float edge = dot(centre, centre);

	// Cheap lens fringing, growing towards the edges.
	vec2 fringe = centre * edge * aberration * 8.0 * intensity;
	vec3 col;
	col.r = texture(screen_texture, uv + fringe).r;
	col.g = texture(screen_texture, uv).g;
	col.b = texture(screen_texture, uv - fringe).b;

	// Dirty lens: smears light up where bright things are nearby.
	vec3 wide = texture(screen_texture, uv + vec2(0.025, 0.0)).rgb
		+ texture(screen_texture, uv - vec2(0.025, 0.0)).rgb
		+ texture(screen_texture, uv + vec2(0.0, 0.04)).rgb
		+ texture(screen_texture, uv - vec2(0.0, 0.04)).rgb;
	wide *= 0.25;
	float glare = smoothstep(0.55, 1.0, dot(wide, LUMA));
	float smear = smoothstep(0.42, 0.85, texture(grime_texture, uv * vec2(aspect, 1.0) * 0.8).r);
	col += wide * glare * smear * grime * intensity;

	// Grade: desaturate, add contrast, then split-tone shadows and highlights
	// while keeping brightness.
	float lum = dot(col, LUMA);
	col = mix(vec3(lum), col, mix(1.0, saturation, intensity));
	col = (col - 0.3) * mix(1.0, contrast, intensity) + 0.3;
	lum = clamp(dot(col, LUMA), 0.0, 1.0);
	vec3 tint = mix(shadow_tint, highlight_tint, smoothstep(0.05, 0.75, lum));
	tint /= max(dot(tint, LUMA), 0.01);
	col = mix(col, col * tint, tint_strength * intensity);

	// Vignette, a little oval to suit wide screens.
	float dist = length(centre * vec2(1.0 + (aspect - 1.0) * 0.5, 1.0));
	col *= 1.0 - vignette * intensity * smoothstep(0.3, 0.85, dist);

	// Mains flicker and faint scanlines.
	col *= 1.0 + (hash12(vec2(floor(TIME * 24.0), 7.3)) - 0.5) * flicker * intensity;
	col *= 1.0 - scanlines * intensity * (0.5 + 0.5 * sin(FRAGCOORD.y * 2.0944));

	// Film grain, strongest in the shadows and mid-tones.
	float n = hash12(FRAGCOORD.xy + vec2(fract(TIME * 7.13), fract(TIME * 3.71)) * 517.0) - 0.5;
	col += n * grain * intensity * (1.0 - lum * 0.6);

	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}

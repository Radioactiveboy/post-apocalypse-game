shader_type canvas_item;
// Main menu backdrop: a hive spire rising out of smog, two layers of
// scrolling tower blocks with lit windows and neon signs, sweeping
// searchlights, rain and CRT scanlines. Plain GLSL so it runs on both the
// Forward+ and Compatibility (WebGL2) renderers.

uniform vec3 smog_color : source_color = vec3(0.42, 0.13, 0.04);
uniform vec3 window_color : source_color = vec3(1.0, 0.62, 0.22);
uniform vec3 neon_a : source_color = vec3(0.1, 0.85, 0.95);
uniform vec3 neon_b : source_color = vec3(0.95, 0.12, 0.35);
uniform float scroll_speed = 1.0;

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash2(i);
	float b = hash2(i + vec2(1.0, 0.0));
	float c = hash2(i + vec2(0.0, 1.0));
	float d = hash2(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

// One layer of tower blocks. Returns coverage in x, window light in y and
// neon sign light in z.
vec3 towers(vec2 p, float column, float h_min, float h_max, float seed, float t) {
	float cell = floor(p.x / column);
	float local = fract(p.x / column);
	float r = hash(cell + seed);
	float height = mix(h_min, h_max, r * r);
	float gap = 0.06 + 0.2 * hash(cell + seed + 7.0);
	float inside = step(gap, local) * step(local, 1.0 - gap) * step(p.y, height);
	// Stepped crown on some blocks.
	if (hash(cell + seed + 3.0) > 0.55) {
		float crown = step(0.3, local) * step(local, 0.7) * step(p.y, height + column * 0.6);
		inside = max(inside, crown);
		height += column * 0.6;
	}
	// Antenna mast.
	float mast = 0.0;
	if (hash(cell + seed + 5.0) > 0.7) {
		mast = step(abs(local - 0.5), 0.02) * step(p.y, height + column * 2.0);
		inside = max(inside, mast);
	}
	// Windows on a grid inside the block.
	vec2 grid = vec2((local - gap) / (1.0 - 2.0 * gap) * 7.0, p.y / (column * 0.22));
	vec2 wcell = floor(grid) + vec2(cell * 13.0, seed);
	vec2 wf = fract(grid);
	float flicker = step(0.985, hash2(wcell + floor(t * 0.4 + hash2(wcell) * 10.0)));
	float lit = step(0.78, hash2(wcell)) * (1.0 - flicker);
	float shape = step(0.25, wf.x) * step(wf.x, 0.75) * step(0.3, wf.y) * step(wf.y, 0.7);
	float windows = lit * shape * step(p.y, height - column * 0.3) * (1.0 - mast);
	// Neon signs: a vertical strip on the side of a few blocks.
	float sign_on = step(0.82, hash(cell + seed + 11.0));
	float sign_y = height * (0.35 + 0.4 * hash(cell + seed + 13.0));
	float sign_shape = step(abs(local - (gap + 0.08)), 0.05) * step(abs(p.y - sign_y), column * 0.9);
	float buzz = 0.75 + 0.25 * step(0.08, fract(t * 0.37 + r * 4.0));
	float neon = sign_on * sign_shape * buzz;
	return vec3(inside, windows * inside, neon);
}

// The great hive: a stepped spire, its tip lost in the smog.
vec2 hive(vec2 p, float cx) {
	float h = clamp(p.y / 1.05, 0.0, 1.0);
	float tier = floor(h * 14.0) / 14.0;
	float half_width = 0.62 * pow(1.0 - tier, 1.6) + 0.012;
	float dx = abs(p.x - cx);
	float inside = step(dx, half_width) * step(p.y, 1.05);
	// Rows of lights around each tier, sparse and warm.
	vec2 g = vec2((p.x - cx) * 90.0, p.y * 70.0);
	float lit = step(0.86, hash2(floor(g))) * step(0.3, fract(g.y)) * step(fract(g.y), 0.6);
	return vec2(inside, lit * inside * (0.4 + 0.6 * (1.0 - h)));
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float aspect = res.x / res.y;
	vec2 p = vec2(UV.x * aspect, 1.0 - UV.y);
	float t = TIME;

	// Sky: near-black above, sick orange smog glow towards the horizon.
	float clouds = fbm(vec2(p.x * 2.0 + t * 0.01, p.y * 4.0 - t * 0.004));
	vec3 col = mix(vec3(0.015, 0.016, 0.026), smog_color, pow(clamp(1.0 - p.y, 0.0, 1.0), 2.6));
	col += smog_color * 0.35 * clouds * smoothstep(0.9, 0.2, p.y);

	// Searchlights from the hive's flanks.
	float cx = aspect * 0.7;
	for (int i = 0; i < 2; i++) {
		float side = float(i) * 2.0 - 1.0;
		vec2 origin = vec2(cx + side * 0.22, 0.2);
		float angle = 1.5708 + side * (0.35 + 0.25 * sin(t * (0.21 + 0.07 * float(i)) + float(i) * 2.0));
		vec2 dir = vec2(cos(angle), sin(angle));
		vec2 d = p - origin;
		float along = dot(d, dir);
		float across = abs(d.x * dir.y - d.y * dir.x);
		float beam = smoothstep(0.02 + along * 0.06, 0.0, across) * step(0.0, along) * exp(-along * 1.2);
		col += vec3(0.75, 0.7, 0.55) * beam * 0.22;
	}

	// The hive.
	vec2 hv = hive(p, cx);
	vec3 hive_body = mix(col, vec3(0.05, 0.035, 0.03), 0.85);
	col = mix(col, hive_body, hv.x);
	col += window_color * hv.y * 0.55;
	float beacon = step(0.5, fract(t * 0.6)) * smoothstep(0.012, 0.0, length(p - vec2(cx, 1.06)));
	col += vec3(1.0, 0.1, 0.05) * beacon * 2.0;

	// Haze between the hive and the city.
	float haze = fbm(vec2(p.x * 3.0 - t * 0.02, p.y * 6.0)) * smoothstep(0.55, 0.05, p.y);
	col = mix(col, smog_color * 0.6, haze * 0.5);

	// Far blocks.
	vec3 far = towers(p + vec2(t * 0.004 * scroll_speed, 0.0), 0.05, 0.12, 0.42, 1.0, t);
	vec3 far_body = mix(col, vec3(0.04, 0.03, 0.03), 0.7);
	col = mix(col, far_body, far.x);
	col += window_color * far.y * 0.35;
	col += mix(neon_a, neon_b, step(0.5, hash(floor(p.x / 0.05)))) * far.z * 0.35;

	float low_fog = fbm(vec2(p.x * 4.0 + t * 0.03, p.y * 8.0 + t * 0.01));
	col = mix(col, smog_color * 0.45, smoothstep(0.3, 0.0, p.y) * low_fog * 0.7);

	// Near blocks, darker and taller, with stronger signs.
	vec3 near = towers(p + vec2(t * 0.011 * scroll_speed, 0.0), 0.095, 0.05, 0.36, 9.0, t);
	col = mix(col, vec3(0.012, 0.012, 0.016), near.x);
	col += window_color * near.y * 0.75;
	vec3 neon = mix(neon_a, neon_b, step(0.5, hash(floor((p.x + t * 0.011 * scroll_speed) / 0.095) + 4.0)));
	col += neon * near.z * 1.2;

	// Rain: thin slanted streaks.
	vec2 rp = vec2(p.x * 1.0 + p.y * 0.18, p.y);
	vec2 rg = vec2(rp.x * 140.0, rp.y * 5.0 + t * 7.0);
	float drop = step(0.93, hash2(floor(rg))) * smoothstep(0.5, 0.0, abs(fract(rg.x) - 0.5) * 4.0) * fract(rg.y);
	col += vec3(0.55, 0.6, 0.7) * drop * 0.12;

	// Scanlines, rolling band and vignette.
	float scan = 0.92 + 0.08 * sin(FRAGCOORD.y * 3.14159);
	float band = 1.0 + 0.04 * smoothstep(0.05, 0.0, abs(fract(UV.y - t * 0.05) - 0.5));
	vec2 v = UV - 0.5;
	float vignette = smoothstep(0.95, 0.25, length(v * vec2(1.0, 1.25)));
	col *= scan * band * vignette;
	// Darken the left side so the menu text stays readable.
	col *= mix(0.45, 1.0, smoothstep(0.05, 0.55, UV.x));

	COLOR = vec4(col, 1.0);
}

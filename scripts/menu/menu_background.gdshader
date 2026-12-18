shader_type canvas_item;
// Main menu backdrop for Hive City. Back to front: smog sky, the Jade Palace
// (the palatial district) towering over everything in a green haze, a thick
// band of brown smog over the underhive, three layers of brutalist
// megablocks, and skimmers and cargo haulers flying between them. Rain and
// CRT scanlines on top. Plain GLSL so it runs on both the Forward+ and
// Compatibility (WebGL2) renderers.

uniform vec3 smog_color : source_color = vec3(0.36, 0.17, 0.07);
uniform vec3 jade_color : source_color = vec3(0.22, 0.95, 0.55);
uniform vec3 gold_color : source_color = vec3(1.0, 0.78, 0.38);
uniform vec3 window_color : source_color = vec3(1.0, 0.6, 0.24);
uniform vec3 concrete_color : source_color = vec3(0.13, 0.12, 0.115);
uniform float scroll_speed = 1.0;
// Horizontal position of the palace, as a fraction of the screen width.
uniform float palace_x = 0.68;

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

float box(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// ---------------------------------------------------------------------------
// The Jade Palace: a tall central spire ringed with flared tiers, two lesser
// spires and four minarets. x = coverage, y = jade light, z = gold light.

vec3 spire(vec2 p, float x0, float base, float top, float width, float tiers) {
	float q = (p.y - base) / (top - base);
	if (q < 0.0 || q > 1.0) {
		return vec3(0.0);
	}
	float half_w = width * pow(1.0 - q, 1.25) + 0.002;
	// Flared ledges at each tier, shrinking towards the top.
	float tier = fract(q * tiers);
	half_w += width * 0.45 * (1.0 - q) * smoothstep(0.1, 0.0, tier);
	float dx = abs(p.x - x0);
	float inside = step(dx, half_w);
	// Gold rims along each ledge, jade light in tall slit windows.
	float rim = inside * smoothstep(0.03, 0.0, abs(tier - 0.06)) * (1.0 - q * 0.5);
	float column = floor((p.x - x0) / (width * 0.12));
	float slits = step(0.6, fract((p.x - x0) / (width * 0.12))) * step(0.3, tier) * step(tier, 0.75);
	float lit = inside * slits * step(0.55, hash2(vec2(column, floor(q * tiers))));
	return vec3(inside, lit * (0.5 + 0.5 * q), rim);
}

vec3 palace(vec2 p, float cx) {
	vec3 result = spire(p, cx, 0.12, 1.12, 0.07, 13.0);
	result = max(result, spire(p, cx - 0.12, 0.12, 0.74, 0.04, 6.0));
	result = max(result, spire(p, cx + 0.12, 0.12, 0.78, 0.04, 6.0));
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float offset = (fi < 2.0 ? -1.0 : 1.0) * (0.2 + 0.05 * mod(fi, 2.0));
		result = max(result, spire(p, cx + offset, 0.12, 0.52 + 0.05 * mod(fi, 2.0), 0.014, 4.0));
	}
	// The wide podium the spires rise from.
	float podium = step(abs(p.x - cx), 0.3 - (p.y - 0.12) * 0.6) * step(p.y, 0.3);
	result.x = max(result.x, podium);
	return result;
}

// ---------------------------------------------------------------------------
// Brutalist megablocks: heavy slabs with cantilevered upper storeys, stepped
// terraces, service cores and strip windows. x = coverage, y = window light,
// z = rooftop warning light, w = face shading.

vec4 blocks(vec2 p, float column, float h_min, float h_max, float seed, float t) {
	float cell = floor(p.x / column);
	float local = fract(p.x / column);
	float r = hash(cell + seed);
	float height = mix(h_min, h_max, r);
	float kind = hash(cell + seed + 3.0);
	float gap = 0.04 + 0.08 * hash(cell + seed + 7.0);
	float left = gap;
	float right = 1.0 - gap;
	float inside = 0.0;
	if (kind < 0.35) {
		// Cantilever: narrow shaft, wide overhanging block on top.
		float cut = height * mix(0.55, 0.75, hash(cell + seed + 9.0));
		float shaft = step(left + 0.18, local) * step(local, right - 0.18) * step(p.y, cut);
		float crown = step(left - 0.03, local) * step(local, right + 0.03) * step(cut, p.y) * step(p.y, height);
		inside = max(shaft, crown);
	} else if (kind < 0.6) {
		// Stepped terraces, three tiers.
		float tier = clamp(floor((p.y / height) * 3.0), 0.0, 2.0);
		float inset = tier * 0.12;
		inside = step(left + inset, local) * step(local, right - inset) * step(p.y, height);
	} else if (kind < 0.8) {
		// Slab with a service core rising above it.
		float slab = step(left, local) * step(local, right) * step(p.y, height * 0.8);
		float core = step(0.38, local) * step(local, 0.62) * step(p.y, height);
		inside = max(slab, core);
	} else {
		// Plain monolith.
		inside = step(left, local) * step(local, right) * step(p.y, height);
	}
	// Strip windows: long horizontal bands, mostly dark.
	float band_h = column * 0.16;
	float band = fract(p.y / band_h);
	float strip = step(0.55, band) * step(band, 0.72);
	vec2 segment = vec2(floor(local * 5.0) + cell * 7.0, floor(p.y / band_h) + seed * 3.0);
	float flicker = step(0.99, hash2(segment + floor(t * 0.3 + hash2(segment) * 9.0)));
	float lit = step(0.8, hash2(segment)) * (1.0 - flicker);
	float windows = inside * strip * lit * step(p.y, height - band_h);
	// Red aircraft-warning light on the roof of some blocks.
	vec2 lamp_pos = vec2((cell + 0.5) * column, height + 0.004);
	float lamp = step(0.6, hash(cell + seed + 13.0)) * step(0.5, fract(t * 0.5 + r));
	float warning = lamp * smoothstep(0.006, 0.0, length(p - lamp_pos));
	// Left half of each block catches the palace glow, right half in shadow,
	// and the floor slabs stand proud of the walls as pale bands.
	float shade = mix(1.0, 0.65, step(0.5, local)) * (1.0 + 0.35 * step(band, 0.12));
	return vec4(inside, windows, warning, shade);
}

// ---------------------------------------------------------------------------
// Traffic: skimmers and cargo haulers on lanes at different depths. Only
// lanes with depth in [depth_lo, depth_hi) are drawn, so each layer of
// blocks can sit in front of the traffic behind it. Returns light in rgb and
// body coverage in a.

vec4 traffic(vec2 p, float t, float aspect, float depth_lo, float depth_hi) {
	vec3 light = vec3(0.0);
	float body = 0.0;
	for (int i = 0; i < 12; i++) {
		float fi = float(i);
		float depth = hash(fi * 3.1 + 0.7);
		if (depth < depth_lo || depth >= depth_hi) {
			continue;
		}
		bool hauler = hash(fi * 5.3 + 1.9) > 0.72;
		float dir = hash(fi * 7.7 + 2.3) > 0.5 ? 1.0 : -1.0;
		float scale = mix(0.35, 1.5, depth);
		float speed = mix(0.025, 0.11, depth) * (hauler ? 0.45 : 1.0) * scroll_speed;
		float span = aspect + 0.8;
		float x = mod(t * speed + hash(fi * 11.3) * span, span) - 0.4;
		if (dir < 0.0) {
			x = aspect - x;
		}
		float y = mix(0.36, 0.8, hash(fi * 13.9 + 4.1)) + 0.004 * sin(t * 1.3 + fi);
		vec2 q = (p - vec2(x, y)) / scale;
		q.x *= dir;
		float cover = 0.0;
		vec3 glow = vec3(0.0);
		if (hauler) {
			float hull = box(q, vec2(0.07, 0.011));
			float cab = box(q - vec2(0.055, 0.012), vec2(0.018, 0.007));
			float cables = min(box(q - vec2(-0.03, -0.024), vec2(0.0007, 0.013)), box(q - vec2(0.03, -0.024), vec2(0.0007, 0.013)));
			float cargo = box(q - vec2(0.0, -0.045), vec2(0.045, 0.01));
			cover = step(min(min(hull, cab), min(cables, cargo)), 0.0);
			// Row of amber running lights along the belly.
			float belly = step(abs(q.y + 0.011), 0.0015) * step(0.5, fract(q.x * 60.0)) * step(abs(q.x), 0.065);
			glow += window_color * belly * 1.2;
			// Searchlight cone sweeping the streets below.
			float below = -q.y - 0.055;
			float sweep = 0.25 * sin(t * 0.7 + fi);
			float cone = step(0.0, below) * smoothstep(below * 0.28 + 0.004, 0.0, abs(q.x - below * sweep)) * exp(-below * 6.0);
			glow += vec3(0.8, 0.8, 0.65) * cone * 0.18;
			float tail_lamp = smoothstep(0.005, 0.0, length(q - vec2(-0.07, 0.012)));
			glow += vec3(1.0, 0.15, 0.1) * tail_lamp * step(0.5, fract(t * 0.8 + fi * 0.3)) * 2.0;
		} else {
			float hull = box(q, vec2(0.022, 0.0035));
			float canopy = box(q - vec2(0.006, 0.004), vec2(0.008, 0.0025));
			float fin = box(q - vec2(-0.018, 0.0045), vec2(0.003, 0.004));
			cover = step(min(min(hull, canopy), fin), 0.0);
			// Engine glow and a fading trail behind.
			glow += vec3(1.0, 0.55, 0.2) * smoothstep(0.008, 0.0, length(q - vec2(-0.023, 0.0))) * 1.5;
			float trail = step(q.x, -0.023) * smoothstep(0.0025, 0.0, abs(q.y)) * exp((q.x + 0.023) * 18.0);
			glow += vec3(1.0, 0.5, 0.2) * trail * 0.35;
			// Headlight and blinking nav light.
			glow += vec3(0.9, 0.95, 1.0) * smoothstep(0.006, 0.0, length(q - vec2(0.023, -0.001))) * 1.2;
			float nav = smoothstep(0.004, 0.0, length(q - vec2(-0.018, 0.009)));
			glow += vec3(1.0, 0.1, 0.1) * nav * step(0.6, fract(t * 1.7 + fi * 0.37)) * 2.0;
		}
		// Far traffic fades into the smog.
		light += glow * (1.0 - (1.0 - depth) * 0.45);
		body = max(body, cover * mix(0.35, 1.0, depth));
	}
	return vec4(light, body);
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float aspect = res.x / res.y;
	vec2 p = vec2(UV.x * aspect, 1.0 - UV.y);
	float t = TIME;
	float cx = aspect * palace_x;

	// Sky: black above, brown smog glow at the horizon, green bloom around the palace.
	float clouds = fbm(vec2(p.x * 1.6 + t * 0.008, p.y * 3.5 - t * 0.003));
	vec3 col = mix(vec3(0.012, 0.014, 0.018), smog_color, pow(clamp(1.0 - p.y, 0.0, 1.0), 2.4));
	col += smog_color * 0.3 * clouds * smoothstep(0.95, 0.2, p.y);
	float aura = exp(-length((p - vec2(cx, 0.55)) * vec2(2.2, 0.85)) * 3.2);
	col += jade_color * aura * (0.28 + 0.12 * clouds);

	// Searchlights from the palace's flanks.
	for (int i = 0; i < 2; i++) {
		float side = float(i) * 2.0 - 1.0;
		vec2 origin = vec2(cx + side * 0.12, 0.72);
		float angle = 1.5708 + side * (0.3 + 0.25 * sin(t * (0.19 + 0.06 * float(i)) + float(i) * 2.0));
		vec2 dir = vec2(cos(angle), sin(angle));
		vec2 d = p - origin;
		float along = dot(d, dir);
		float across = abs(d.x * dir.y - d.y * dir.x);
		float beam = smoothstep(0.015 + along * 0.05, 0.0, across) * step(0.0, along) * exp(-along * 1.4);
		col += mix(jade_color, vec3(0.8), 0.6) * beam * 0.18;
	}

	// The Jade Palace, veiled by distance.
	vec3 pal = palace(p, cx);
	// Lower storeys sink into the smog; the heights stand clear of it.
	float clear = smoothstep(0.3, 0.75, p.y);
	vec3 palace_body = mix(vec3(0.03, 0.07, 0.055), col, mix(0.7, 0.45, clear));
	col = mix(col, palace_body, pal.x);
	col += jade_color * pal.y * mix(0.15, 0.55, clear);
	col += gold_color * pal.z * mix(0.15, 0.45, clear);
	float crown = smoothstep(0.02, 0.0, length(p - vec2(cx, 1.12))) + 0.4 * exp(-length(p - vec2(cx, 1.1)) * 25.0);
	col += jade_color * crown;
	// Green haze clinging to the palace itself.
	float cling = exp(-abs(p.x - cx) * 9.0) * smoothstep(0.15, 0.6, p.y);
	col += jade_color * 0.12 * cling * (0.6 + 0.4 * fbm(vec2(p.x * 8.0, p.y * 3.0 - t * 0.05)));

	// The scum: thick brown smog the palace rises out of.
	float scum = fbm(vec2(p.x * 2.5 - t * 0.015, p.y * 7.0 + t * 0.005));
	float scum_amount = smoothstep(0.55, 0.12, p.y + scum * 0.12);
	col = mix(col, smog_color * (0.55 + 0.25 * scum), scum_amount * 0.85);

	// Far megablocks, flattened by haze.
	vec4 far = blocks(p + vec2(t * 0.003 * scroll_speed, 0.0), 0.11, 0.14, 0.34, 1.0, t);
	col = mix(col, mix(col, concrete_color * 0.8, 0.45), far.x);
	col += window_color * far.y * 0.25 + vec3(1.0, 0.1, 0.05) * far.z * 0.6;

	vec4 far_traffic = traffic(p, t, aspect, 0.0, 0.45);
	col = mix(col, vec3(0.03), far_traffic.a * 0.7);
	col += far_traffic.rgb;

	float low_fog = fbm(vec2(p.x * 4.0 + t * 0.025, p.y * 8.0 + t * 0.01));
	col = mix(col, smog_color * 0.5, smoothstep(0.28, 0.0, p.y) * low_fog * 0.7);

	// Mid blocks.
	vec4 mid = blocks(p + vec2(t * 0.007 * scroll_speed, 0.0), 0.16, 0.12, 0.46, 5.0, t);
	vec3 mid_body = concrete_color * mid.w * (0.75 + 0.35 * noise(vec2(p.x * 60.0, p.y * 6.0)));
	mid_body = mix(mid_body, smog_color * 0.4, 0.35);
	col = mix(col, mid_body, mid.x);
	col += window_color * mid.y * 0.5 + vec3(1.0, 0.1, 0.05) * mid.z;

	vec4 mid_traffic = traffic(p, t, aspect, 0.45, 0.75);
	col = mix(col, vec3(0.025), mid_traffic.a);
	col += mid_traffic.rgb;

	// Near blocks: dark weathered concrete with rain-streak stains.
	vec2 near_p = p + vec2(t * 0.013 * scroll_speed, 0.0);
	vec4 near = blocks(near_p, 0.24, 0.05, 0.32, 9.0, t);
	float stains = 0.7 + 0.3 * noise(vec2(near_p.x * 90.0, near_p.y * 3.0));
	col = mix(col, concrete_color * 0.45 * near.w * stains, near.x);
	col += window_color * near.y * 0.8 + vec3(1.0, 0.1, 0.05) * near.z * 1.5;

	vec4 near_traffic = traffic(p, t, aspect, 0.75, 1.01);
	col = mix(col, vec3(0.015), near_traffic.a);
	col += near_traffic.rgb;

	// Rain: thin slanted streaks.
	vec2 rp = vec2(p.x + p.y * 0.18, p.y);
	vec2 rg = vec2(rp.x * 140.0, rp.y * 5.0 + t * 7.0);
	float drop = step(0.93, hash2(floor(rg))) * smoothstep(0.5, 0.0, abs(fract(rg.x) - 0.5) * 4.0) * fract(rg.y);
	col += vec3(0.55, 0.6, 0.6) * drop * 0.1;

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

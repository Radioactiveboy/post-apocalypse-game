// The hive's walls, for RideSkyline: one unit cube many times over, each a
// building, a slab, a strip of light or a shopfront. INSTANCE_CUSTOM is
// (seed, RideSkyline.Part, tone, brightness). Windows have depth: the panes
// sit back in the wall, with a room behind every lit one.
shader_type spatial;
render_mode shadows_disabled;

uniform sampler2D concrete : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D concrete_bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 under : source_color = vec4(1.0, 0.5, 0.22, 1.0);
// Light off the shops and lamps at y 0, if that's a street.
uniform float street = 0.0;
uniform float furnace = 1.0;
// How bright the rooms come out.
uniform float indoors = 1.0;

// A window bay and a storey (m), and bays to a panel. RideClutter keeps to them.
const vec2 CELL = vec2(2.7, 3.3);
const vec2 PANEL = vec2(5.0, 3.0);
const vec3 WARM = vec3(1.0, 0.5, 0.17);

varying vec3 at;
varying vec3 world;
varying flat vec3 facing;
varying flat vec3 size;
varying flat vec3 along;
varying flat vec3 upward;
varying flat vec3 outward;
varying flat vec4 part;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 1 inside the box from `low` to `top`.
float within(vec2 p, vec2 low, vec2 top) {
	vec2 a = step(low, p) * step(p, top);
	return a.x * a.y;
}

vec3 bumps(sampler2D map, vec2 uv, float strength) {
	vec2 n = texture(map, uv).xy * 2.0 - 1.0;
	return vec3(n * strength, 1.0);
}

// What you see of a room `dims` across and high and `deep` back, looking in
// at `p` (m, from the middle of its floor) along `look`, z going in.
vec3 room(vec2 p, vec2 dims, float deep, vec3 look, float seed, bool shop) {
	vec3 d = vec3(look.xy, max(look.z, 0.04));
	float to_back = deep / d.z;
	float to_side = (sign(d.x) * dims.x * 0.5 - p.x) / (abs(d.x) < 0.001 ? 0.001 : d.x);
	float to_flat = ((d.y > 0.0 ? dims.y : 0.0) - p.y) / (abs(d.y) < 0.001 ? 0.001 : d.y);
	float t = min(to_back, min(max(to_side, 0.0), max(to_flat, 0.0)));
	vec3 hit = vec3(p + d.xy * t, d.z * t);
	float pick = hash(vec2(seed, 2.7));
	vec3 wall = mix(vec3(0.62, 0.42, 0.24), vec3(0.42, 0.46, 0.36), step(0.4, pick));
	wall = mix(wall, vec3(0.6, 0.3, 0.2), step(0.75, pick));
	vec3 seen = wall;
	bool flat_on = t == max(to_flat, 0.0);
	if (shop && !flat_on) {
		// Shelves to the ceiling, and what's for sale.
		vec2 shelf = vec2((t == to_back ? hit.x : hit.z + 7.3) / 0.36, hit.y / 0.55);
		vec2 id = floor(shelf);
		vec2 f = fract(shelf);
		// Tins and boxes: rust, ochre and dirty white, with the odd bright one.
		float tin = hash(id + seed);
		vec3 goods = mix(vec3(0.42, 0.13, 0.05), vec3(0.5, 0.33, 0.12), hash(id + seed + 4.0));
		goods = mix(goods, vec3(0.5, 0.45, 0.36), step(0.72, tin));
		goods = mix(goods, vec3(0.1, 0.24, 0.22), step(0.88, tin)) * (0.45 + 0.75 * hash(id + seed + 9.0));
		float there = within(f, vec2(0.1, 0.1), vec2(0.88, 0.35 + 0.5 * hash(id + 2.0))) * step(0.2, hash(id * 1.3 + seed));
		seen = mix(wall * 0.3, goods, there);
		seen = mix(seen, vec3(0.3, 0.2, 0.12), step(0.93, f.y));
	} else if (t == to_back) {
		float tall = 0.8 + 1.3 * hash(vec2(seed, 5.0));
		float left = (hash(vec2(seed, 6.0)) - 0.6) * dims.x;
		seen = mix(seen, vec3(0.12, 0.08, 0.05), within(hit.xy, vec2(left, 0.0), vec2(left + 1.1, tall)));
		float frame = (hash(vec2(seed, 7.0)) - 0.5) * dims.x * 0.7;
		seen = mix(seen, vec3(0.2, 0.25, 0.22), within(hit.xy, vec2(frame, 1.4), vec2(frame + 0.6, 1.95)));
	} else if (flat_on) {
		seen = d.y > 0.0 ? wall * 1.1 : wall * 0.35;
	} else {
		seen = wall * (0.72 + 0.12 * step(0.5, fract(hit.z * 1.2)));
	}
	vec3 bulb = vec3(0.0, dims.y - 0.25, deep * 0.5);
	vec3 off = hit - bulb;
	seen *= 0.28 + 1.5 / (1.0 + dot(off, off) * 0.75);
	if (d.y > 0.0 && flat_on) {
		seen += vec3(3.0, 2.4, 1.6) * step(abs(hit.x), dims.x * 0.28) * step(abs(hit.z - deep * 0.5), 0.12);
	}
	// Somebody in, moving about.
	float who = hash(vec2(seed, 11.0));
	if (who < (shop ? 0.8 : 0.45)) {
		vec2 q = p + d.xy * (deep * 0.42 / d.z);
		q.x -= (who - 0.2) * dims.x * 0.7 + sin(TIME * (0.3 + who) + seed) * dims.x * 0.12;
		float body = step(length(vec2(q.x, max(abs(q.y - 0.75) - 0.5, 0.0))), 0.23);
		body = max(body, step(length(q - vec2(0.0, 1.62)), 0.125));
		seen = mix(seen, vec3(0.05, 0.035, 0.028), body);
	}
	return seen;
}

void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = VERTEX * size;
	facing = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	part = INSTANCE_CUSTOM;
	vec3 x = MODEL_MATRIX[0].xyz / size.x;
	vec3 y = MODEL_MATRIX[1].xyz / size.y;
	vec3 z = MODEL_MATRIX[2].xyz / size.z;
	along = abs(NORMAL.x) > 0.5 ? z : x;
	upward = abs(NORMAL.y) > 0.5 ? z : y;
	outward = x * NORMAL.x + y * NORMAL.y + z * NORMAL.z;
}

void fragment() {
	bool upright = abs(facing.y) < 0.5;
	float across = abs(facing.x) > 0.5 ? at.z : at.x;
	float span = abs(facing.x) > 0.5 ? size.z : size.x;
	float rise = upright ? size.y : size.z;
	// Metres from the middle and from the foot.
	vec2 wall = vec2(across, (upright ? at.y : at.z) + rise * 0.5);
	float seed = floor(part.x * 97.0);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - world);
	vec3 eye = vec3(dot(to_eye, along), dot(to_eye, upward), max(dot(to_eye, outward), 0.05));
	vec3 look = vec3(-eye.xy, eye.z);
	float metres = max(fwidth(wall.x), fwidth(wall.y));
	float close = 1.0 - smoothstep(0.12, 0.5, metres);

	// --- What it's made of: poured concrete or plate, painted once.
	float choice = hash(vec2(seed, 4.0));
	bool plated = choice > 0.62;
	vec2 grain = wall + part.x * 70.0;
	vec3 skin;
	vec3 n;
	if (plated) {
		skin = texture(metal, grain * 0.21).rgb * 1.5;
		n = bumps(metal_bumps, grain * 0.21, 0.9);
	} else {
		skin = texture(concrete, grain * 0.17).rgb * 1.7;
		n = bumps(concrete_bumps, grain * 0.17, 1.1);
	}
	// The same again, much bigger, so it doesn't repeat and holds up far off.
	skin *= 0.45 + 1.3 * texture(concrete, grain * 0.023 + 0.37).g;
	float shade = hash(vec2(seed, 8.0));
	vec3 paint = mix(vec3(0.24, 0.19, 0.145), vec3(0.15, 0.165, 0.165), shade);
	paint = mix(paint, vec3(0.27, 0.12, 0.075), step(0.78, shade));
	paint = mix(paint, vec3(0.12, 0.19, 0.175), step(0.91, shade));
	vec2 slab = floor(wall / (CELL * PANEL));
	paint *= 0.72 + 0.5 * hash(slab + seed);
	// Weather: runs down from every edge, soot in patches, rust at the seams.
	float runs = noise(vec2(grain.x * 1.9, grain.y * 0.09)) * noise(vec2(grain.x * 5.3, grain.y * 0.21) + 7.0);
	float soot = noise(grain * 0.11 + seed);
	paint *= 1.12 - 0.75 * smoothstep(0.14, 0.6, runs) - 0.35 * smoothstep(0.4, 0.9, soot);
	vec3 rust = vec3(0.3, 0.1, 0.03);
	paint = mix(paint, rust, (plated ? 0.6 : 0.25) * smoothstep(0.55, 0.85, noise(vec2(grain.x * 0.9, grain.y * 0.25) + 31.0)));
	float rough = plated ? 0.62 : 0.9;
	float shut_in = 1.0;
	vec3 shine = vec3(0.0);

	if (part.y < 0.5 && upright) {
		// --- Somewhere people live.
		vec2 cell = wall / CELL;
		vec2 id = floor(cell);
		vec2 f = fract(cell) * CELL;
		vec2 patch_id = floor(cell / PANEL);
		vec2 in_panel = fract(cell / PANEL) * PANEL * CELL;
		float style = hash(vec2(seed, 21.0));
		vec2 low = vec2(0.62, 1.0);
		vec2 top = vec2(2.08, 2.55);
		float set_back = 0.32;
		if (style > 0.75) {
			// Ribbons.
			low = vec2(0.1, 1.15);
			top = vec2(2.6, 2.4);
		} else if (style > 0.5) {
			// Deep loggias.
			low = vec2(0.22, 0.32);
			top = vec2(2.48, 2.75);
			set_back = 1.1;
		} else if (style > 0.28) {
			// Narrow pairs.
			low = vec2(f.x < 1.35 ? 0.3 : 1.55, 0.8);
			top = vec2(f.x < 1.35 ? 1.15 : 2.4, 2.65);
			set_back = 0.4;
		}
		bool whole = abs(wall.x) < span * 0.5 - 0.3 && wall.y < rise - 0.4;
		float service = step(hash(patch_id * 1.7 + seed), 0.07);
		float hole = whole ? within(f, low, top) * (1.0 - service) : 0.0;
		float awake = hash(patch_id + seed * 1.7);
		float odds = 0.1 + 0.55 * awake * awake;
		float roll = hash(id + seed);
		float lit = step(1.0 - odds, roll);
		// The odd one's on its way out.
		lit *= 1.0 - step(0.985, hash(id + 5.0)) * step(0.5, hash(vec2(floor(TIME * 9.0), seed)));
		vec3 tone = mix(WARM, vec3(1.0, 0.78, 0.5), hash(id.yx + 3.1));
		tone = mix(tone, vec3(0.4, 0.95, 0.85), step(0.94, hash(id + 7.7)));
		if (service > 0.5) {
			// Louvres and plant instead of windows.
			float slat = fract(wall.y / 0.42);
			float bay = within(in_panel, vec2(0.7, 0.8), PANEL * CELL - vec2(0.7, 0.9));
			n.y += bay * (slat - 0.4) * 2.2 * close;
			paint *= mix(1.0, mix(0.7, 0.45 + 0.8 * slat, close), bay);
			rough = mix(rough, 0.5, bay);
		}
		// Raised storeys and columns, with their shadows.
		float ledge = step(f.y, 0.22);
		float under_ledge = smoothstep(CELL.y - 0.55, CELL.y, f.y);
		float column = step(in_panel.x, 0.5);
		paint *= 1.0 + 0.45 * max(ledge, column) * close;
		n.y += (step(f.y, 0.22) * step(0.15, f.y) * 1.4 - step(f.y, 0.05) * 1.4) * close;
		n.x += (step(in_panel.x, 0.5) * step(0.42, in_panel.x) - step(in_panel.x, 0.08)) * 1.4 * close;
		shut_in *= 1.0 - 0.5 * under_ledge * (1.0 - column) * close;
		// Sills, and what's run down off them.
		float sill = within(f, low - vec2(0.12, 0.14), vec2(top.x + 0.12, low.y)) * (1.0 - service);
		paint *= 1.0 + 0.6 * sill * close;
		float drip = within(f, vec2(low.x, 0.0), vec2(top.x, low.y - 0.14)) * noise(vec2(grain.x * 7.0, seed)) * smoothstep(0.0, low.y, f.y);
		paint *= 1.0 - 0.75 * drip * close * (1.0 - service);

		float glow = mix(odds * 0.4, 0.09, clamp(metres * 0.6, 0.0, 1.0)) * (1.0 - service);
		// Each window for as long as there's a pixel for it, then the panel.
		glow = mix(lit * 0.75 * (1.0 - service), glow, smoothstep(0.7, 2.0, metres));
		vec3 far_shine = tone * glow * (0.75 + 0.5 * roll);
		vec3 near_shine = vec3(0.0);
		if (hole > 0.5) {
			vec2 q = f + look.xy / look.z * set_back;
			if (within(q, low, top) > 0.5) {
				vec2 pane = (q - low) / (top - low);
				vec2 panes = pane * vec2(style > 0.75 ? 3.0 : (style > 0.5 ? 3.0 : 2.0), style > 0.28 && style < 0.5 ? 2.0 : 1.0);
				vec2 bar = abs(fract(panes) - 0.5);
				float frame = step(0.46, max(bar.x, bar.y * 1.03));
				float drawn = hash(id + 13.0);
				if (frame > 0.5) {
					paint = vec3(0.05, 0.043, 0.038);
					near_shine = tone * 0.12 * lit;
				} else if (lit > 0.5 && drawn < 0.3) {
					// Curtains, with a light on behind.
					float folds = 0.72 + 0.28 * sin(q.x * 26.0 + sin(q.y * 1.5) * 1.6);
					vec3 cloth = mix(vec3(0.75, 0.3, 0.14), vec3(0.55, 0.5, 0.3), hash(id + 17.0));
					near_shine = cloth * folds * (0.45 + 0.6 * pane.y) * 1.1;
					paint = vec3(0.03);
				} else if (lit > 0.5) {
					float blind = step(1.0 - 0.55 * step(0.6, drawn) * hash(id + 19.0), pane.y);
					vec3 inside = room(vec2(q.x - CELL.x * 0.5, q.y - 0.3), vec2(CELL.x, 2.7), 3.2, look, hash(id + seed) * 91.0, false);
					near_shine = mix(inside * tone * 2.3 * indoors, tone * (0.32 + 0.3 * step(0.4, fract(q.y / 0.09))), blind);
					paint = vec3(0.02);
				} else {
					// Dark glass, with a bit of the sky in it.
					paint = vec3(0.02, 0.022, 0.025);
					float graze = pow(1.0 - eye.z, 3.0);
					near_shine = under.rgb * (0.02 + 0.22 * graze) * (0.6 + 0.6 * noise(q * 1.3 + id));
					near_shine += vec3(0.03, 0.026, 0.024) * step(0.62, hash(id + 23.0)) * step(0.35, fract(q.y / 0.13));
				}
				n = vec3(0.0, 0.0, 1.0);
				rough = 0.3;
			} else {
				// The sides of the hole.
				vec2 past = step(top, q) - step(q, low);
				n = vec3(-past, 0.25);
				shut_in *= 0.55;
				near_shine = paint * tone * lit * 2.2;
			}
		}
		shine = mix(far_shine, near_shine, close);
		paint *= mix(0.75, 1.0, close);
	} else if (part.y < 1.5) {
		// --- Slabs, decks, fins and roofs.
		vec2 plate = wall / vec2(3.6, 2.4);
		vec2 seam = min(fract(plate), 1.0 - fract(plate)) * vec2(3.6, 2.4);
		float groove = 1.0 - smoothstep(0.02, 0.07, min(seam.x, seam.y));
		paint *= (0.85 + 0.35 * hash(floor(plate) + seed)) * (1.0 - 0.6 * groove * close);
		vec2 stud = abs(seam - 0.28);
		paint *= 1.0 + 0.5 * step(length(stud), 0.07) * close * float(plated);
		if (upright) {
			// Ribs on the big ones.
			float rib = fract(wall.y / 8.0);
			paint *= 1.0 - 0.35 * step(rib, 0.05);
			n.y += (step(rib, 0.05) - step(0.95, rib)) * 0.8;
		} else if (facing.y > 0.0) {
			// Wet tar, and gravel.
			paint *= 0.55 + 0.4 * noise(grain * 1.7);
			rough = 0.35 + 0.5 * noise(grain * 0.4);
		}
	} else if (part.y > 3.5 && upright) {
		// --- A row of shops.
		float wide = 3.2;
		float unit = floor(wall.x / wide);
		vec2 f = vec2(fract(wall.x / wide) * wide, wall.y);
		bool open = f.x > 0.12 && f.x < wide - 0.12 && f.y > 0.06 && f.y < rise - 0.08;
		float mine = seed + floor(wall.x / (wide * 3.0)) * 3.0;
		if (open) {
			vec2 q = f + look.xy / look.z * 0.25;
			vec3 inside = room(vec2(q.x - wide * 0.5, q.y + 0.75), vec2(wide, 3.1), 4.2, look, mine + unit * 0.37, true);
			vec3 light = mix(mix(WARM, vec3(1.0, 0.8, 0.55), 0.6), vec3(0.6, 1.0, 0.9), part.z);
			// Posters stuck on the glass, and hand prints.
			vec2 bill = floor(f / vec2(0.8, 0.7));
			vec2 on = fract(f / vec2(0.8, 0.7));
			float stuck = within(on, vec2(0.18, 0.12), vec2(0.75, 0.88)) * step(0.93, hash(bill + mine));
			vec3 paper = mix(vec3(0.5, 0.12, 0.05), vec3(0.6, 0.5, 0.3), hash(bill + 3.0)) * (0.35 + 0.65 * step(0.35, fract(on.y * 5.0)));
			shine = mix(inside * light * 1.7 * indoors, paper * 0.5, stuck) * part.w * (0.82 + 0.18 * noise(f * 2.3));
			paint = vec3(0.02);
			rough = 0.2;
			n = vec3(0.0, 0.0, 1.0);
		} else {
			paint = vec3(0.07, 0.06, 0.05);
		}
	} else if (part.y > 2.5 && part.y < 3.5) {
		shine = vec3(1.0, 0.07, 0.03) * (0.5 + 5.0 * smoothstep(0.75, 1.0, sin(TIME * 2.4 + part.x * 40.0)));
	} else if (part.y > 1.5 && part.y < 2.5) {
		// --- Tubes in a housing, with the odd dead one.
		vec2 run = span > rise ? vec2(wall.x, wall.y / rise) : vec2(wall.y, wall.x / span + 0.5);
		float tube = floor(run.x / 6.0);
		float dead = step(0.12, hash(vec2(tube, seed)));
		dead *= 1.0 - step(0.95, hash(vec2(tube, seed + 2.0))) * step(0.6, hash(vec2(floor(TIME * 11.0), tube)));
		float gap = mix(1.0, step(0.05, fract(run.x / 6.0)), close);
		float core = mix(1.0, 0.5 + 0.8 * smoothstep(0.5, 0.1, abs(run.y - 0.5)), close);
		shine = mix(WARM, vec3(0.32, 0.9, 0.84), part.z) * 1.5 * part.w * dead * gap * core * float(upright);
	}

	// --- Edges: chipped pale on the corner, black just inside it.
	vec2 rim = min(vec2(span * 0.5 - abs(wall.x), min(wall.y, rise - wall.y)), 3.0);
	float corner = min(rim.x, rim.y);
	if (part.y < 1.5) {
		float chip = step(corner, 0.05 + 0.2 * noise(grain * 2.1)) * close;
		paint *= 1.0 + 0.7 * chip;
		shut_in *= 0.72 + 0.28 * smoothstep(0.0, 2.5, rim.y);
	}

	vec3 bump = normalize(along * n.x + upward * n.y + outward * n.z);
	vec3 body = skin * paint * 2.0;
	if (part.y < 0.5 || part.y > 3.5) {
		// Glass and its frames don't get the wall's grain.
		body = mix(body, paint, step(max(paint.r, max(paint.g, paint.b)), 0.055));
	}
	// The furnaces at the bottom light everything from below, the sky a
	// little from above, and the street what's near it.
	float heat = exp(-max(world.y + 70.0, 0.0) / 60.0);
	vec3 fill = under.rgb * heat * furnace * (1.0 - 0.75 * bump.y);
	fill += vec3(0.42, 0.3, 0.24) * 0.3 * (0.55 + 0.45 * dot(bump, normalize(vec3(0.55, 0.6, 0.35))));
	fill += vec3(1.0, 0.6, 0.3) * street * exp(-abs(world.y - 3.0) / 9.0) * (0.75 - 0.6 * bump.y);
	ALBEDO = body * shut_in;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
	EMISSION = shine + body * shut_in * fill;
}

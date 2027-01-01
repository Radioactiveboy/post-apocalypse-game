// The Wall round the Jade Palace, from the ground (OpeningWall): one unit cube
// many times over, each a course of it, a rib, a gallery or a tower of the
// Palace behind. INSTANCE_CUSTOM is (seed, OpeningWall.Part, how brightly it's
// lit from its foot, 0).
shader_type spatial;
render_mode shadows_disabled;

varying vec3 at;
varying flat vec3 size;
varying flat vec3 facing;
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

void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	at = VERTEX * size;
	facing = NORMAL;
	part = INSTANCE_CUSTOM;
}

// 1 on the line, for as long as there's a pixel for it.
float seam(float x, float every, float wide, float metres) {
	float d = abs(fract(x / every + 0.5) - 0.5) * every;
	return (1.0 - smoothstep(wide, wide + metres, d)) * min(1.0, wide * 2.5 / max(metres, 0.001));
}

void fragment() {
	bool upright = abs(facing.y) < 0.5;
	float across = abs(facing.x) > 0.5 ? at.z : at.x;
	vec2 wall = vec2(across, upright ? at.y + size.y * 0.5 : at.z);
	float span = abs(facing.x) > 0.5 ? size.z : size.x;
	float seed = part.x * 97.0;
	float metres = max(fwidth(wall.x), fwidth(wall.y));
	vec2 grain = wall + seed * 31.0;

	// Blocks the size of a house, laid like brick, and every one a bit off.
	float course = floor(wall.y / 11.0);
	float shift = mod(course, 2.0) * 9.0;
	float block = hash(vec2(floor((wall.x + shift) / 18.0), course) + seed);
	vec3 skin = vec3(0.115, 0.098, 0.088) * (0.72 + 0.5 * block);
	float gap = max(seam(wall.y, 11.0, 0.35, metres), seam(wall.x + shift, 18.0, 0.3, metres) * float(upright));
	skin *= 1.0 - 0.6 * gap;
	// Finer plates in some, for when it's close.
	float fine = 1.0 - smoothstep(0.25, 0.9, metres);
	skin *= 1.0 - 0.3 * fine * step(0.45, block) * max(seam(wall.y, 2.75, 0.06, metres), seam(wall.x, 4.5, 0.06, metres));
	// What a few hundred years of rain off the smog does.
	float runs = noise(vec2(grain.x * 0.35, grain.y * 0.018)) * 0.6 + noise(vec2(grain.x * 1.1, grain.y * 0.05)) * 0.4;
	skin *= 1.15 - 0.75 * smoothstep(0.35, 0.8, runs);
	skin = mix(skin, vec3(0.16, 0.06, 0.025), 0.45 * smoothstep(0.62, 0.85, noise(vec2(grain.x * 0.12, grain.y * 0.03) + 9.0)));
	float rough = 0.85;
	float metal = 0.0;
	vec3 shine = vec3(0.0);

	if (part.y < 0.5) {
		// Lit from the walk at its foot, in pools.
		float pool = 0.55 + 0.45 * cos(wall.x / 20.0 * 6.2832);
		shine = skin * vec3(1.0, 0.46, 0.16) * 9.0 * part.z * exp(-wall.y / 30.0) * (0.35 + pool) * float(upright);
		// Arrow slits, a few with somebody up.
		vec2 cell = vec2(wall.x / 9.0, wall.y / 16.5);
		vec2 f = fract(cell);
		float slit = step(abs(f.x - 0.5), 0.07) * step(abs(f.y - 0.5), 0.2) * float(upright);
		float awake = step(0.72, hash(floor(cell) + seed));
		shine += vec3(1.0, 0.6, 0.26) * mix(0.03 * 0.28, slit * awake, 1.0 - smoothstep(0.6, 2.4, metres)) * 1.6;
		skin *= 1.0 - 0.8 * slit * (1.0 - smoothstep(0.6, 2.4, metres));
	} else if (part.y < 1.5) {
		// Gold, gone dull.
		skin = vec3(0.50, 0.29, 0.085) * (0.6 + 0.5 * block) * (1.1 - 0.6 * runs);
		rough = 0.42;
		metal = 0.5;
		shine = skin * vec3(1.0, 0.6, 0.3) * 0.35;
	} else if (part.y < 2.5) {
		// The garrison: a gallery with a row of arches and the lamps on.
		vec2 f = vec2(fract(wall.x / 6.0) * 6.0 - 3.0, wall.y);
		float top = size.y - 2.5;
		float arch = step(abs(f.x), 2.0) * step(1.2, f.y) * step(f.y, top - 2.0 + sqrt(max(4.0 - f.x * f.x, 0.0)));
		float lamp = 0.35 + 0.9 * hash(vec2(floor(wall.x / 6.0), seed));
		float seen = mix(0.42, arch, 1.0 - smoothstep(0.8, 2.6, metres));
		shine = vec3(1.0, 0.52, 0.19) * seen * lamp * (0.5 + 1.3 * exp(-abs(f.y - top * 0.6) / 4.0)) * 1.5 * float(upright);
		skin *= 1.0 - 0.7 * arch;
	} else if (part.y < 3.5) {
		// Lamps.
		float dead = step(0.06, hash(vec2(floor(max(wall.x + 500.0, wall.y) / 7.0), seed)));
		shine = vec3(1.0, 0.6, 0.27) * 3.2 * dead * part.z;
	} else if (part.y < 4.5) {
		// Jade: every window there is, and every one of them lit.
		vec2 cell = vec2(wall.x / 7.0, wall.y / 9.0);
		float pane = step(0.2, fract(cell.x)) * step(0.28, fract(cell.y)) * (0.35 + 0.65 * hash(floor(cell) + seed));
		float seen = mix(0.34, pane, 1.0 - smoothstep(2.5, 7.0, metres));
		skin = vec3(0.02, 0.075, 0.055);
		shine = vec3(0.03, 0.85, 0.46) * seen * (0.9 + 1.7 * part.z) * float(upright);
		float deck = seam(wall.y, 90.0, 2.2, metres);
		shine = mix(shine, vec3(1.0, 0.52, 0.14) * 1.2, 0.6 * deck * float(upright));
		rough = 0.3;
	} else if (part.y < 5.5) {
		// Bronze, in panels.
		vec2 cell = vec2(wall.x / 24.0, wall.y / 24.0);
		vec2 f = abs(fract(cell) - 0.5) * 24.0;
		float rim = max(f.x, f.y);
		skin = mix(vec3(0.20, 0.10, 0.038), vec3(0.33, 0.17, 0.06), step(9.8, rim)) * (0.7 + 0.5 * runs);
		skin = mix(skin, vec3(0.5, 0.28, 0.08), step(length(f), 2.6));
		rough = 0.48;
		metal = 0.4;
		shine = skin * vec3(1.0, 0.5, 0.2) * (0.5 + 2.6 * exp(-wall.y / 55.0));
	} else {
		// Beacons.
		shine = vec3(1.0, 0.07, 0.03) * (0.6 + 5.0 * smoothstep(0.75, 1.0, sin(TIME * 2.2 + part.x * 40.0)));
	}
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// The desktop renderer brings everything dim up a long way.
	skin = pow(skin, vec3(1.45));
	shine = pow(max(shine, vec3(0.0)), vec3(1.5)) * 0.9;
#endif
	ALBEDO = skin;
	ROUGHNESS = rough;
	METALLIC = metal;
	SPECULAR = 0.3;
	EMISSION = shine;
}

shader_type spatial;
// The plating on the House's ships (OpeningFleet), near or far: armour in
// staggered strakes, smaller plates let into it, the clutter between, rows of
// lit windows, and a long time in the weather. All of it's worked out from
// where on the ship it is, so there's nothing to unwrap. On the small stuff,
// which is one box many times over, INSTANCE_CUSTOM is (its size, its seed).

uniform vec4 tint : source_color = vec4(0.1, 0.1, 0.14, 1.0);
uniform vec4 lamp : source_color = vec4(1.0, 0.72, 0.38, 1.0);
/// How long a plate is.
uniform float plate = 3.0;
/// How many windows there are, 0 to 1, and how far apart their decks are.
uniform float windows = 0.3;
uniform float deck = 0.62;
uniform float shine = 0.35;
uniform float glare = 2.6;

varying vec3 spot;
varying vec3 facing;
varying flat float seed;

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
	bool many = INSTANCE_CUSTOM.x > 0.0;
	seed = many ? INSTANCE_CUSTOM.w * 37.0 : 0.0;
	spot = many ? VERTEX * INSTANCE_CUSTOM.xyz + seed : VERTEX;
	facing = NORMAL;
}

// One size of plate: (how light it is, how deep in its seam), and which way it
// leans at its edges. Gone by the time it's too small to see.
vec2 plates(vec2 at, vec2 size, float bevel, float fine, out vec2 lean) {
	vec2 p = at / size;
	// No two strakes are cut to the same lengths.
	float cut = mix(0.45, 1.5, hash(vec2(floor(p.y), 3.0)));
	size.x /= cut;
	p.x = p.x * cut + 7.0 * hash(vec2(floor(p.y), 7.0));
	vec2 cell = floor(p);
	vec2 f = fract(p) - 0.5;
	vec2 edge = (0.5 - abs(f)) * size;
	float seen = 1.0 - smoothstep(0.12, 0.45, fine / min(size.x, size.y));
	lean = sign(f) * (1.0 - smoothstep(vec2(0.0), vec2(bevel), edge)) * seen;
	float seam = 1.0 - smoothstep(bevel * 0.25, bevel * 0.25 + max(fine, bevel * 0.2), min(edge.x, edge.y));
	return vec2(mix(0.5, hash(cell + seed), seen), seam * seen);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 a = abs(n);
	vec3 du = a.x > a.y && a.x > a.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 dv = a.y > a.x && a.y > a.z ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	// Along the ship, always: strakes run fore and aft.
	if (a.y > a.x && a.y > a.z) {
		du = vec3(0.0, 0.0, 1.0);
		dv = vec3(1.0, 0.0, 0.0);
	}
	vec2 at = vec2(dot(spot, du), dot(spot, dv));
	float fine = max(length(fwidth(at)), 0.0001);

	vec2 lean_a, lean_b, lean_c;
	vec2 big = plates(at, vec2(plate, plate * 0.42), 0.07, fine, lean_a);
	vec2 mid = plates(at + 3.7, vec2(plate * 0.31, plate * 0.14), 0.035, fine, lean_b);
	float busy = step(0.52, big.x);
	vec2 small = plates(at + 9.1, vec2(plate * 0.085, plate * 0.05), 0.02, fine, lean_c);
	float packed = step(0.72, hash(floor(at / vec2(plate * 0.62, plate * 0.28)) + 5.0)) * busy;

	float tone = mix(0.62, 1.30, big.x) * mix(1.0, mix(0.78, 1.18, mid.x), 0.35 + 0.65 * busy) * mix(1.0, mix(0.55, 1.2, small.x), packed);
	float seam = max(big.y, max(mid.y * 0.7 * (0.35 + 0.65 * busy), small.y * 0.8 * packed));
	// Streaks back along it, and soot.
	float wear = noise(vec2(at.x * 0.22, at.y * 2.3)) * 0.6 + noise(at * 0.9) * 0.4;
	tone *= mix(0.66, 1.22, wear);
	vec3 skin = tint.rgb * tone * (1.0 - 0.55 * seam);
	// Bright metal where the edges have gone.
	float rubbed = smoothstep(0.66, 0.86, noise(at * 3.1 + 11.0)) * clamp(length(lean_a), 0.0, 1.0);
	skin = mix(skin, vec3(0.42, 0.38, 0.34), rubbed * 0.55);

	// Somebody's in.
	vec2 pane = vec2(at.x / 0.27, at.y / deck);
	vec2 which = floor(pane);
	vec2 part = abs(fract(pane) - 0.5);
	float street = smoothstep(0.42, 0.62, noise(vec2(at.x * 0.13, which.y * 3.1) + seed)) * step(0.35, hash(vec2(which.y, 2.0 + seed)));
	float on = step(1.0 - windows * 1.5, hash(which + 13.0 + seed)) * street;
	float shape = step(part.x, 0.28) * step(part.y, 0.17);
	float near = 1.0 - smoothstep(0.16, 0.42, fine / 0.27);
	float lit = mix(0.19 * windows * 1.2 * street, on * shape, near) * step(a.y, 0.6);
	vec3 glow = mix(lamp.rgb, vec3(0.62, 0.86, 1.0), step(0.9, hash(which + 3.0))) * lit * mix(0.5, 1.3, hash(which + 29.0));

	vec2 lean = lean_a * 0.55 + lean_b * 0.35 * (0.35 + 0.65 * busy) + lean_c * 0.4 * packed;
	ALBEDO = skin;
	ROUGHNESS = clamp(0.62 - shine * 0.5 + 0.3 * wear, 0.4, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	METALLIC = 0.25;
	SPECULAR = 0.35;
#else
	// The desktop renderer's glow turns a low sun's glint off the flank into a white bar.
	ROUGHNESS = max(ROUGHNESS, 0.7);
	METALLIC = 0.0;
	SPECULAR = 0.12;
#endif
	NORMAL = normalize((VIEW_MATRIX * vec4(MODEL_NORMAL_MATRIX * normalize(n + du * lean.x + dv * lean.y), 0.0)).xyz) * (FRONT_FACING ? 1.0 : -1.0);
	EMISSION = glow * glare;
}

shader_type canvas_item;
render_mode blend_premul_alpha;
// The face of a Digi-Lock (DigilockGame): cipher rings hanging one behind
// another in the dark, each with glyphs spaced round it, a beam coming down
// from the top, a red sweep going round and the trace closing in outside.
// Everything is measured from the middle, y down; the trace runs at about 0.92.
// Angles run clockwise from the top.

const int MOST_RINGS = 5;
const int MOST_SLOTS = 8;

uniform vec2 screen = vec2(1280.0, 720.0);
// Where its middle is, and how big it is next to half the screen.
uniform vec2 centre = vec2(0.0);
uniform float zoom = 1.0;
uniform float clock = 0.0;
uniform vec2 lean = vec2(0.0);
uniform int rings = 5;
uniform int slots = 8;
// Per ring, outermost first.
uniform float angle[5];
uniform float locked[5];
uniform float chosen[5];
uniform float flash[5];
uniform float radius[5];
// 25 bits each: rows from the top, five to a row, left first.
uniform int glyphs[40];
uniform int wanted = 0;
uniform float half_band = 0.055;
uniform float tolerance = 0.15;
uniform float held = 0.0;
uniform float ready = 0.0;
uniform float sweep = 0.0;
uniform float danger = 0.0;
uniform float trace = 0.0;
uniform float boot = 1.0;
uniform float won = 0.0;
uniform float lost = 0.0;
uniform float jolt = 0.0;

const vec3 COLD = vec3(0.10, 0.62, 1.0);
const vec3 BRIGHT = vec3(0.55, 0.95, 1.0);
const vec3 HOT = vec3(1.0, 0.16, 0.62);
const vec3 VIOLET = vec3(0.50, 0.34, 1.0);
const vec3 AMBER = vec3(1.0, 0.62, 0.14);
const vec3 OPEN = vec3(0.25, 1.0, 0.62);
const vec3 ALARM = vec3(1.0, 0.12, 0.10);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

// A line of light: a crisp core and a wide soft skirt.
float glow(float d, float width, float reach) {
	d = abs(d);
	return smoothstep(width, width * 0.25, d) + 0.32 * exp(-d / reach);
}

float wrap(float a) {
	return mod(a + PI, TAU) - PI;
}

// How lit a point is by a 5 by 5 glyph, `at` in cells from its middle.
float glyph(int bits, vec2 at) {
	float lit = 0.0;
	if (abs(at.x) > 4.0 || abs(at.y) > 4.0) {
		return 0.0;
	}
	for (int y = 0; y < 5; y++) {
		for (int x = 0; x < 5; x++) {
			if (((bits >> (y * 5 + x)) & 1) == 0) {
				continue;
			}
			vec2 away = abs(at - vec2(float(x) - 2.0, float(y) - 2.0));
			float d = max(max(away.x, away.y) - 0.40, 0.0);
			lit += smoothstep(0.12, 0.0, d) + 0.11 * exp(-d * 2.4);
		}
	}
	return lit;
}

void fragment() {
	vec2 p = ((UV - 0.5) * screen / (screen.y * 0.5) - centre) / zoom;
	float px = 2.0 / screen.y / zoom;
	// Torn sideways in strips when something goes wrong.
	float strip = floor(p.y * 14.0 + clock * 9.0);
	p.x += (hash(vec2(strip, floor(clock * 16.0))) - 0.5) * 0.12 * jolt * step(0.55, hash(vec2(strip * 1.7, floor(clock * 11.0))));

	vec3 col = vec3(0.0);
	float dim = 0.0;
	float r0 = length(p);

	// The dark it hangs in: a floor of hexes falling away, and drifting code.
	dim = 0.62 * smoothstep(1.75, 0.55, r0) + 0.12;
	vec2 far = p - lean * 0.16;
	vec2 cell = vec2(0.085, 0.085 * 1.7320508);
	vec2 ha = mod(far, cell) - cell * 0.5;
	vec2 hb = mod(far - cell * 0.5, cell) - cell * 0.5;
	vec2 h = dot(ha, ha) < dot(hb, hb) ? ha : hb;
	vec2 id = far - h;
	h = abs(h);
	float edge = 0.0425 - max(h.x, dot(h, vec2(0.5, 0.8660254)));
	float ripple = 0.5 + 0.5 * sin(length(id) * 9.0 - clock * 1.6);
	float hexes = smoothstep(px * 1.6, 0.0, edge) * (0.05 + 0.13 * pow(ripple, 5.0));
	hexes += step(0.985, hash(id + floor(clock * 0.8))) * 0.05;
	col += mix(COLD, OPEN, won) * hexes * smoothstep(1.7, 0.7, r0) * smoothstep(0.1, 0.5, r0);
	vec2 rain = vec2(floor(p.x * 34.0), 0.0);
	float fall = fract(p.y * 0.35 - clock * (0.05 + 0.09 * hash(rain)) + hash(rain + 3.0));
	vec2 bit = vec2(rain.x, floor(p.y * 34.0));
	float on = step(0.52, hash(bit + floor(clock * 3.0 + hash(bit) * 5.0) * 0.17));
	vec2 dot_at = abs(fract(p * 34.0) - 0.5);
	col += COLD * on * pow(fall, 7.0) * 0.4 * step(max(dot_at.x, dot_at.y), 0.3) * smoothstep(0.98, 1.25, abs(p.x));

	float slot_wide = TAU / float(slots);
	float breached = 0.0;
	for (int i = 0; i < MOST_RINGS; i++) {
		if (i >= rings) {
			break;
		}
		float k = float(i);
		float deep = k / float(MOST_RINGS);
		// Further in is further away, so it slides less as you lean.
		vec2 q = p + lean * (0.055 - deep * 0.11);
		q *= 1.0 + dot(q, lean) * 0.10;
		float in_time = clamp(boot * 1.8 - k * 0.16, 0.0, 1.0);
		float arrive = 1.0 - pow(1.0 - in_time, 3.0);
		q *= mix(2.2, 1.0, arrive);
		q /= 1.0 + won * won * (1.5 + k * 0.5);
		float seen = in_time * (1.0 - smoothstep(0.35, 1.0, won));
		float r = length(q);
		float middle = radius[i];
		float d = r - middle;
		breached += locked[i];
		if (abs(d) > half_band + 0.12 || seen <= 0.0) {
			continue;
		}
		float a = atan(q.x, -q.y);
		float spin = angle[i] + (1.0 - arrive) * (3.0 + k);
		vec3 tone = mix(mix(COLD, BRIGHT, chosen[i] * 0.8), OPEN, locked[i]);
		float power = mix(0.42, 1.0, max(chosen[i], locked[i] * 0.75));

		float inside = smoothstep(px, -px, abs(d) - half_band);
		float along = wrap(a - spin);
		float slot = along / slot_wide;
		float nearest = floor(slot + 0.5);
		float off = (slot - nearest) * slot_wide;
		int which = int(mod(nearest, float(slots)));

		vec3 ring = tone * inside * (0.055 + 0.11 * chosen[i] + 0.09 * locked[i]);
		// Rims, with a break between one glyph and the next.
		float gap = smoothstep(0.0, 0.012, slot_wide * 0.5 - abs(off) - 0.018 / middle);
		ring += tone * power * glow(abs(d) - half_band, px * 1.7, 0.012) * mix(0.25, 1.0, gap);
		// Fine graduations on the inner rim.
		float marks = abs(fract(along * 60.0 / TAU) - 0.5);
		ring += tone * power * 0.5 * smoothstep(0.10, 0.04, marks) * inside * smoothstep(half_band * 0.72, half_band * 0.8, -d);
		// A brighter glint running round.
		ring += tone * inside * 0.22 * pow(0.5 + 0.5 * cos(a - clock * (0.7 + k * 0.13) + k * 2.0), 18.0);

		float size = half_band * 0.235;
		vec2 at = vec2(off * r, -d) / size;
		float lit = glyph(glyphs[i * MOST_SLOTS + which], at);
		// A locked ring lets its other glyphs go dark.
		float kept = smoothstep(slot_wide * 0.5, slot_wide * 0.4, abs(wrap(a)));
		float shown = mix(1.0, mix(0.13, 1.5, kept), locked[i]);
		ring += mix(tone, vec3(1.0), 0.35) * lit * shown * mix(0.55, 1.15, max(chosen[i], locked[i]));

		ring += mix(OPEN, vec3(1.0), 0.4) * flash[i] * flash[i] * (inside * 0.5 + exp(-abs(d) * 26.0) * 0.6);
		col += ring * seen;
		dim = max(dim, inside * 0.72 * seen);

		// The gate: brackets at the top of the ring you're on, as far apart as
		// a glyph can be out and still count.
		if (chosen[i] > 0.01 && won <= 0.0) {
			float side = abs(wrap(a)) * r - tolerance * middle - half_band * 0.62;
			vec3 gate = mix(mix(HOT, OPEN, ready), ALARM, danger);
			float reach = smoothstep(px, -px, abs(d) - half_band * 1.3);
			float post = glow(side, px * 2.4, 0.012) * reach;
			float foot = glow(abs(d) - half_band * 1.3, px * 2.0, 0.008) * smoothstep(0.004, -0.004, side) * smoothstep(-0.034, -0.026, side);
			float window = reach * smoothstep(0.0, -0.01, side) * (0.10 + 0.20 * held + 0.25 * ready);
			col += gate * (post + foot + window) * chosen[i] * seen;
		}
	}

	// The beam, bright as far as it's got and a thread the rest of the way.
	vec2 b = p + lean * 0.02;
	float outer = radius[0] + half_band;
	float core_edge = radius[rings - 1] - half_band;
	float solid = 1.0;
	for (int i = 0; i < MOST_RINGS; i++) {
		if (i >= rings) {
			break;
		}
		if (-b.y < radius[i] + half_band) {
			solid *= locked[i];
		}
	}
	float inbound = smoothstep(core_edge * 0.55, core_edge * 0.75, -b.y);
	float flow = 0.72 + 0.28 * sin(b.y * 46.0 + clock * 15.0);
	float strength = mix(0.10, 0.9 * flow, solid) * inbound * clamp(boot * 2.0 - 1.0, 0.0, 1.0);
	float through = breached / float(rings);
	vec3 beam = mix(mix(HOT, VIOLET, min(through * 1.4, 1.0)), OPEN, step(0.999, through));
	col += beam * strength * glow(b.x, 0.004, 0.016 + 0.01 * held) * (1.0 - won);

	// The sweep, with its tail behind it.
	float whole = clamp(boot * 2.0 - 1.0, 0.0, 1.0) * (1.0 - won);
	float around = atan(p.x, -p.y);
	float tail = mod(sweep - around, TAU);
	float field = smoothstep(core_edge * 0.8, core_edge * 0.9, r0) * smoothstep(outer + 0.03, outer + 0.01, r0);
	col += ALARM * field * whole * (exp(-tail * 5.0) * 0.30 + glow(wrap(around - sweep) * r0, px * 1.8, 0.012) * 0.95);

	// The trace, closing round the outside.
	float rim = outer + 0.062;
	float turn = mod(around, TAU) / TAU;
	float filled = smoothstep(0.0, 0.004, trace - turn);
	float teeth = smoothstep(0.44, 0.38, abs(fract(turn * 72.0) - 0.5));
	vec3 heat = mix(mix(BRIGHT, AMBER, smoothstep(0.2, 0.45, trace)), ALARM, smoothstep(0.55, 0.8, trace));
	float throb = 1.0 + 0.35 * sin(clock * 6.0) * smoothstep(0.6, 0.9, trace);
	col += heat * whole * smoothstep(px, -px, abs(r0 - rim) - 0.013) * teeth * mix(0.10, 1.0 * throb, filled);
	col += heat * whole * filled * exp(-abs(r0 - rim) * 34.0) * 0.28;
	col += COLD * whole * 0.35 * glow(r0 - rim - 0.028, px * 1.2, 0.006);

	// The core: the glyph you want next, over a slow pulse.
	vec2 c = p - lean * 0.07;
	float rc = length(c);
	float size = core_edge * 0.66;
	vec3 heart = mix(beam, OPEN, won);
	float beat = 0.8 + 0.2 * sin(clock * 2.6);
	float up = clamp(boot * 2.0 - 0.8, 0.0, 1.0);
	col += heart * up * exp(-rc / size * 2.2) * 0.42 * beat;
	col += heart * up * glow(rc - size, px * 1.8, 0.014) * (1.0 - won);
	float arcs = step(0.25, fract((atan(c.x, -c.y) + clock * 0.5) * 3.0 / TAU));
	col += heart * up * 0.7 * arcs * glow(rc - size * 0.88, px * 1.4, 0.006) * (1.0 - won);
	col += vec3(1.0, 0.92, 0.98) * up * glyph(wanted, c / (size * 0.17)) * 1.1 * (1.0 - won) * (1.0 - lost * 0.8);

	// It opens: light from the middle, and a ring of it going out.
	float burst = won * (1.0 - won) * 4.0;
	col += mix(OPEN, vec3(1.0), 0.45) * (exp(-r0 * mix(9.0, 2.4, won)) * burst * 1.0 + glow(r0 - won * 1.9, 0.006, 0.06) * (1.0 - won) * step(0.001, won));

	// Traced: it all goes red and dies.
	float grey = dot(col, vec3(0.35, 0.45, 0.2));
	col = mix(col, ALARM * grey * 1.5, clamp(lost * 2.0, 0.0, 1.0)) * (1.0 - smoothstep(0.5, 1.0, lost) * 0.75);

	col *= 0.94 + 0.06 * sin(UV.y * screen.y * PI * 0.5);
	col = 1.0 - exp(-col * 1.35);
	COLOR = vec4(col, clamp(dim, 0.0, 0.9));
}

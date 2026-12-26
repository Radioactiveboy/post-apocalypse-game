shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Wounds laid over a character's skin, clothes and armour (scripts/character/
// wounds.gd). Drawn as each mesh's overlay, so nobody's own materials change
// and nobody unhurt pays for it. Each wound is a flat picture shone onto the
// body from just outside it, and carried along by the bones under it.

const int MOST = 12;

// What's painted: see tools/character/wound_maps.py for the channels.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable, hint_default_black;
uniform int count = 0;
// From the skeleton's space to each wound's: across (0 to 1), down (0 to 1),
// and out of the body (metres).
uniform vec4 across[MOST];
uniform vec4 down[MOST];
uniform vec4 out_of[MOST];
// Which cell; how bad, 0 to 1; how far the blood's got, 0 to 1; how much of it
// there is, 0 to 1.
uniform vec4 kind[MOST];
// How old a bruise looks, 0 to 1; how dry the blood is, 0 to 1; how big it is
// (m); how deep it reaches (m).
uniform vec4 looks[MOST];

// 0 skin, 1 cloth, 2 metal and other hard things.
uniform int surface = 0;
uniform mat4 to_skeleton = mat4(1.0);
// Cloth grown away from the body, and cloth with holes in it.
uniform float grow = 0.0;
uniform bool holed = false;
// What it's laid over: bruises and stains darken that, so they suit any skin
// and any cloth.
uniform sampler2D under : source_color, filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec3 under_scale = vec3(1.0);
uniform vec3 under_tint : source_color = vec3(1.0);

varying vec3 at;
varying vec3 facing;

void vertex() {
	VERTEX += NORMAL * (grow + 0.0006);
	at = (to_skeleton * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(to_skeleton) * NORMAL;
}

vec3 bruise_color(float age) {
	// Red, then purple, then green going yellow: what's left of the skin's own.
	vec3 fresh = vec3(0.5, 0.1, 0.13);
	vec3 purple = vec3(0.2, 0.075, 0.17);
	vec3 old = vec3(0.5, 0.42, 0.13);
	return age < 0.4 ? mix(fresh, purple, age / 0.4) : mix(purple, old, (age - 0.4) / 0.6);
}

void lay(inout vec3 color, inout float alpha, vec3 over, float amount) {
	float whole = amount + alpha * (1.0 - amount);
	color = whole > 0.0001 ? (over * amount + color * alpha * (1.0 - amount)) / whole : color;
	alpha = whole;
}

void fragment() {
	vec3 color = vec3(0.1, 0.01, 0.01);
	float alpha = 0.0;
	float wet = 0.0;
	float raised = 0.0;
	float metal = 0.0;
	float gash = 0.0;
	vec4 base = texture(under, UV * under_scale.xy);
	vec3 below = base.rgb * under_tint;
	vec3 n = normalize(facing);
	float pixel = length(fwidth(at));

	for (int i = 0; i < count; i++) {
		vec3 p = vec3(dot(vec4(at, 1.0), across[i]), dot(vec4(at, 1.0), down[i]), dot(vec4(at, 1.0), out_of[i]));
		if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0 || abs(p.z) > looks[i].w) {
			continue;
		}
		float seen = smoothstep(0.0, 0.35, dot(n, normalize(out_of[i].xyz)));
		if (seen <= 0.0) {
			continue;
		}
		seen *= 1.0 - smoothstep(0.7, 1.0, abs(p.z) / looks[i].w);
		vec2 cell = vec2(mod(kind[i].x, 4.0), floor(kind[i].x / 4.0));
		vec2 uv = (cell + p.xy) / 4.0;
		float level = log2(max(pixel / looks[i].z * 256.0, 0.001));
		vec3 paint = textureLod(sheet, uv, clamp(level, 0.0, 4.0)).rgb;
		float bad = kind[i].y;
		float late = 1.0 - kind[i].z;
		float dry = looks[i].y;
		bool burnt = kind[i].x > 8.5 && kind[i].x < 9.5;
		float raw = smoothstep(0.12, 0.42, paint.b);
		float open = smoothstep(0.52, 0.72, paint.b);
		float blood = smoothstep(late, late + 0.09, paint.g) * kind[i].w * seen;

		if (surface == 0) {
			lay(color, alpha, below * bruise_color(looks[i].x), min(paint.r * mix(0.45, 1.25, bad), 0.92) * seen);
			vec3 flesh = burnt ? vec3(0.05, 0.02, 0.014) : mix(vec3(0.2, 0.022, 0.018), vec3(0.085, 0.02, 0.014), dry);
			lay(color, alpha, flesh, raw * seen * min(bad * 2.0, 1.0) * 0.85);
			lay(color, alpha, vec3(0.055, 0.004, 0.004), open * seen * min(bad * 3.0, 1.0));
			raised -= open * 0.6 * seen;
		} else if (surface == 1) {
			// Blood soaks out into cloth, and runs less.
			float soak = textureLod(sheet, uv, max(level, 3.4)).g;
			soak = smoothstep(late * 0.5 + 0.05, late * 0.5 + 0.5, soak * 2.1 + paint.g * 0.15) * kind[i].w * seen;
			lay(color, alpha, below * 0.45, paint.r * bad * 0.4 * seen);
			if (burnt) {
				lay(color, alpha, vec3(0.012, 0.01, 0.009), max(raw, paint.r * 0.5) * seen);
			}
			lay(color, alpha, mix(below * vec3(0.3, 0.05, 0.05) + vec3(0.018, 0.0005, 0.0005), below * vec3(0.28, 0.13, 0.1) + vec3(0.006, 0.001, 0.0005), dry), soak * 0.93);
			// Torn: frayed at the edge, and what's under it showing.
			float torn = smoothstep(0.4, 0.5, paint.b) * step(0.3, bad);
			lay(color, alpha, below * 1.25, smoothstep(0.24, 0.4, paint.b) * 0.3 * step(0.3, bad) * seen);
			lay(color, alpha, mix(vec3(0.075, 0.008, 0.006), vec3(0.014, 0.001, 0.001), open), torn * seen);
			wet = max(wet, soak * (1.0 - dry) * 0.12);
			raised -= torn * 0.7 * seen;
			blood *= 0.4;
		} else {
			// Scored, not hurt.
			float scored = smoothstep(0.36, 0.46, paint.b) * seen * min(bad * 1.5, 1.0);
			lay(color, alpha, burnt ? vec3(0.01) : vec3(0.34, 0.33, 0.31), scored * 0.7);
			lay(color, alpha, vec3(0.015), open * seen);
			metal = max(metal, scored * (1.0 - blood));
			raised -= scored * 0.5;
		}
		// Thin at the edge, near black where it's thick.
		vec3 fresh = mix(vec3(0.17, 0.003, 0.003), vec3(0.065, 0.001, 0.0015), smoothstep(late, 1.0, paint.g));
		lay(color, alpha, mix(fresh, vec3(0.045, 0.009, 0.005), dry), blood * 0.95);
		// Cloth drinks it; it only shines on skin and metal.
		wet = max(wet, blood * (1.0 - dry * 0.85) * (surface == 1 ? 0.3 : 1.0));
		raised += blood * (1.0 - open);
		gash = max(gash, max(open, surface == 1 ? smoothstep(0.35, 0.5, paint.b) : 0.0) * seen);
	}

	if (holed) {
		alpha *= step(0.5, base.a);
	}
	if (alpha < 0.012) {
		discard;
	}
	// Beads stand up and cuts go in: tilt the normal by how that changes.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec2 slope = vec2(dFdx(raised), dFdy(raised)) * 0.0003 * (1.0 - gash);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 bump = abs(det) > 1e-12 ? (r1 * slope.x + r2 * slope.y) / det : vec3(0.0);
	NORMAL = normalize(NORMAL - bump / max(1.0, length(bump) * 2.0));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Blended after it's been made ready for the screen there, which darkens it.
	color = pow(color, vec3(0.76));
#endif
	ALBEDO = color;
	wet *= 1.0 - gash;
	ROUGHNESS = mix(surface == 1 ? 0.92 : 0.66, 0.24, wet);
	SPECULAR = mix(surface == 1 ? 0.2 : 0.3, 0.5, wet) * (1.0 - gash * 0.8);
	METALLIC = metal * 0.6;
	ALPHA = alpha;
}

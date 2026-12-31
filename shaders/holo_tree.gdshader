shader_type spatial;
// The atrium's holographic tree (scripts/world/megablock/holo_tree.gd).
// Drawn twice from one mesh: first with `mask` on, which only fills in depth,
// then for real, so just the nearest leaf or limb shows at each pixel. That
// makes it one see-through picture of a tree instead of a stack of glowing
// layers, and no pixel is blended more than once.
// Works in Forward+ and WebGL2.
//
// COLOR.r is light baked in when the tree is grown, COLOR.g is 1 on leaves and
// 0 on bark, COLOR.b is a random number per leaf, COLOR.a how far it sways.
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled;

uniform bool mask = false;
uniform vec4 tint : source_color = vec4(0.35, 1.0, 0.65, 1.0);
uniform float height = 9.0;

varying vec3 at;
varying vec3 baked;

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	float n = cell.x + cell.y * 57.0;
	return mix(mix(hash(n), hash(n + 1.0), f.x), mix(hash(n + 57.0), hash(n + 58.0), f.x), f.y);
}

void vertex() {
	at = VERTEX;
	baked = COLOR.rgb;
	// A breeze that was recorded with it.
	float gust = TIME * 0.9 + at.x * 0.35 + at.z * 0.25;
	VERTEX.x += (sin(gust) + 0.4 * sin(gust * 2.7)) * 0.05 * COLOR.a;
	VERTEX.z += cos(gust * 0.8) * 0.04 * COLOR.a;
	VERTEX.y += sin(TIME * 3.1 + COLOR.b * 40.0) * 0.012 * COLOR.a * COLOR.g;
	// Now and then a slice of the picture slips sideways for a moment.
	float beat = floor(TIME * 12.0);
	float slip = step(0.982, hash(beat)) * step(abs(at.y - hash(beat + 3.0) * height), 0.45);
	VERTEX.x += slip * 0.16;
}

void fragment() {
	if (mask) {
		ALBEDO = vec3(0.0);
		ALPHA = 0.0;
	} else {
		float leaf = step(0.5, baked.g);
		float light = baked.r;
		// Furrowed bark: long ridges up the limb.
		float ridge = noise(vec2(UV.x * 16.0, UV.y * 2.2)) * 0.65 + noise(vec2(UV.x * 34.0, UV.y * 6.0)) * 0.35;
		light *= mix(1.0, 0.8 + 0.4 * baked.b, leaf);
		// Limbs catch the light round their edges, which keeps them round.
		// Clamped: NaN from a dot() a hair over 1 smears through glow and fog.
		float edge = 1.0 - clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
		light += (1.0 - leaf) * (0.1 + 0.5 * edge * edge);
		// A paler rib down the middle of each leaf.
		light *= 1.0 + leaf * 0.35 * (1.0 - smoothstep(0.0, 0.22, abs(UV.x - 0.5)));
		// One colour of light throughout: deep in the shade, near white at its
		// brightest.
		vec3 color = mix(tint.rgb * 0.04, tint.rgb * 0.9, smoothstep(0.0, 0.95, light));
		color = mix(color, vec3(0.86, 1.0, 0.93) * 1.25, smoothstep(0.75, 1.5, light) * 0.6);
		color *= mix(0.45 + 0.95 * smoothstep(0.25, 0.75, ridge), 1.0, leaf);
		// Scanlines, fading out where they'd be too fine to draw.
		float line = at.y * 22.0 - TIME * 0.6;
		float fine = 1.0 - smoothstep(0.25, 0.6, fwidth(line));
		color *= 1.0 - 0.32 * fine * smoothstep(0.35, 0.5, abs(fract(line) - 0.5));
		color *= 0.86 + 0.14 * sin(at.y * 19.0 - TIME * 1.5);
		// The projector's refresh climbing through it.
		float sweep = fract(at.y / height * 0.8 - TIME * 0.11);
		color *= 1.0 + 0.55 * smoothstep(0.93, 1.0, sweep);
		color *= 0.97 + 0.03 * sin(TIME * 21.0) * sin(TIME * 3.3);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
		// The desktop renderer blends before tonemapping and lifts everything
		// towards white; bring it back to the depth of green the web has.
		color = pow(max(color, vec3(0.0)), vec3(1.4)) * vec3(0.4, 0.62, 0.55);
#endif
		ALBEDO = color;
		// Solid enough to read, thin enough to see through, gone to light where
		// it meets the projector.
		ALPHA = mix(0.5, 0.84, clamp(light, 0.0, 1.0)) * smoothstep(0.0, 0.5, at.y + 0.08);
	}
}

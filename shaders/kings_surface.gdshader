shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Floor 2's walls, floors and ceilings (FloorGrime): concrete that's been
// painted, chipped, tiled and leaked on for sixty years. One material does all
// three, going by which way the surface faces, so a room's shell is one draw.
//
// UV picks the filth off kings_grime.png; everything else is laid out in world
// metres, so it runs on from one piece of wall to the next. The vertex colour
// is the paint a wall's covered in, or white for the usual green to waist
// height. No screen or depth reads, so it's the same on the web.
//
// FloorGrime swaps in two variants: FRONTS goes over the gallery's doors and
// windows, and SOLID is what the floors below are built in: the concrete itself
// and not a coat over it, so it adds no draws, with the filth laid out in world
// metres too, since it's boxes there and not one quad to a wall.

uniform sampler2D filth : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wall_bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brick_bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// World height of the floor.
uniform float ground = 15.2;
uniform vec3 paint : source_color = vec3(0.23, 0.30, 0.22);
uniform vec3 wash : source_color = vec3(0.56, 0.50, 0.38);
// How high the paint goes, and the wall. Only SOLID minds the wall's.
uniform float paint_to = 1.22;
uniform float wall_top = 3.2;
// How much more of the plaster's still up than on Floor 2.
uniform float sound = 0.0;
// SOLID gives way to whatever's put flat against it, linings and thresholds
// mostly, by being drawn this much further off (a share of the distance).
// Otherwise they'd flicker. Where two of these meet, the lesser one shows.
uniform float gives_way = 0.0004;
// The lino: how big a square is, and its two colours.
uniform float tile_size = 0.4;
uniform vec3 lino_dark = vec3(0.155, 0.05, 0.035);
uniform vec3 lino_pale = vec3(0.30, 0.265, 0.185);

varying vec3 world;
varying vec3 facing;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// Both baked, 32 lumps across (tools/world/kings_noise.py).
float lumps(vec2 p) {
	return texture(noise, p / 32.0).g;
}

float rough(vec2 p) {
	return texture(noise, p / 32.0).r;
}

// Distance to the nearest line of a grid of `size`, in metres.
float seam(float at, float size) {
	float f = fract(at / size);
	return min(f, 1.0 - f) * size;
}

// Cracks: where two cells of broken ground meet, 0 on the crack.
float crack(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float first = 8.0;
	float second = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + vec2(hash(i + g), hash(i + g + 41.7)) - f;
			float d = dot(r, r);
			if (d < first) {
				second = first;
				first = d;
			} else if (d < second) {
				second = d;
			}
		}
	}
	return sqrt(second) - sqrt(first);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
#ifdef SOLID
	// Straight away from the eye, so it's in the same place on screen.
	POSITION = PROJECTION_MATRIX * vec4((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz * (1.0 + gives_way), 1.0);
#endif
}

void fragment() {
#ifdef SOLID
	// Which part of the sheet, and where on it.
	vec2 part;
	vec2 spot;
#else
	vec4 dirt = texture(filth, UV);
#endif
	// Cracks are the dear part, and too thin to see from far off.
	float close = 1.0 - smoothstep(9.0, 14.0, length(VERTEX));
	vec3 colour;
	vec3 bumps;
	float shine = 0.92;
	float dirty = 0.72;
	vec3 along;
	vec3 up;
	if (abs(facing.y) < 0.5) {
		bool runs_x = abs(facing.z) > abs(facing.x);
		along = runs_x ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
		up = vec3(0.0, 1.0, 0.0);
		float high = world.y - ground;
		vec2 at = vec2(runs_x ? world.x : world.z, -high);
		// So walls either side of a room don't match.
#ifdef SOLID
		// (Off the half metre, where a wall's face could fall either side.)
		float line = floor((runs_x ? world.z : world.x) + 0.537);
		part = vec2(mod(line, 2.0) * 0.5, 0.0);
		// Damp and mould as deep as they are upstairs, and the runs all the way up.
		spot = vec2(at.x / 5.0 + 0.37 * line, high < 2.0 ? 1.0 - high * 0.25 : 0.5 - 0.5 * min((high - 2.0) / (wall_top - 2.0), 1.0));
#else
		float line = floor((runs_x ? world.z : world.x) + 0.5);
#endif
		at.x += 17.3 * line;
		vec3 bare = texture(wall_colour, at * 0.35).rgb;
		bumps = texture(wall_bumps, at * 0.35).xyz;
		float grain = dot(bare, vec3(0.34)) * 2.6;
		colour = bare * 1.05;
		bool papered = min(COLOR.r, min(COLOR.g, COLOR.b)) < 0.98;
		// Painted to waist height, limewashed over that, both coming off.
		float flakes = rough(at * 1.3) + (grain - 1.0) * 0.12;
		float low = 1.0 - step(paint_to, high);
		vec3 coat = papered ? pow(COLOR.rgb, vec3(2.2)) * 1.5 : mix(wash, paint, low);
		float stuck = 1.0 - smoothstep(0.545, 0.56, flakes + (papered ? 0.0 : (1.0 - low) * 0.05));
		float lifted = smoothstep(0.52, 0.545, flakes) * stuck;
		colour = mix(colour, coat * (0.55 + 0.5 * grain) * (1.0 + lifted * 0.5), stuck * 0.86);
		// Old gloss: dull, and thick enough to fill the concrete, or a lamp along
		// the wall makes it look wet.
		shine = mix(shine, 0.74, stuck * low);
		bumps = mix(bumps, vec3(0.5, 0.5, 1.0), stuck * low * 0.55);
		if (!papered) {
			// A darker line where the green stops.
			colour *= 1.0 - 0.6 * (1.0 - smoothstep(0.018, 0.026, abs(high - paint_to))) * stuck;
		}
		// The shuttering it was cast in.
		float joint = min(seam(at.x, 2.4), seam(high + 0.2, 1.6));
		colour *= 1.0 - 0.45 * (1.0 - smoothstep(0.004, 0.016, joint)) * (1.0 - stuck * 0.5);
		// Fallen off altogether, down to the brick.
		float gone = rough(at * 0.6 + 31.0) - sound;
		if (gone > 0.61) {
			gone += (lumps(at * 9.0) - 0.5) * 0.035;
		}
		float hole = smoothstep(0.662, 0.668, gone);
		float rim = smoothstep(0.632, 0.66, gone);
		colour = mix(colour, bare * 1.5, rim * (1.0 - hole) * 0.8);
		// Most of a wall has none, and needn't look it up.
		vec2 brick_dx = dFdx(at) * 0.5;
		vec2 brick_dy = dFdy(at) * 0.5;
		if (hole > 0.0) {
			vec3 brick = textureGrad(brick_colour, at * 0.5, brick_dx, brick_dy).rgb;
			brick = mix(vec3(dot(brick, vec3(0.34))), brick, 0.8) * 0.85;
			// In shadow just under the broken edge.
			brick *= mix(0.45, 1.0, smoothstep(0.668, 0.692, gone));
			colour = mix(colour, brick, hole);
			bumps = mix(bumps, textureGrad(brick_bumps, at * 0.5, brick_dx, brick_dy).xyz, hole);
		}
		shine = mix(shine, 0.95, hole);
		float split = close > 0.0 ? smoothstep(0.5, 0.6, lumps(at * 0.4 + 9.0)) * (1.0 - hole) * close : 0.0;
		if (split > 0.0) {
			colour *= 1.0 - 0.7 * split * (1.0 - smoothstep(0.004, 0.014, crack(at * 0.55 + rough(at * 1.7) * 0.5)));
		}
	} else if (facing.y > 0.0) {
		along = vec3(1.0, 0.0, 0.0);
		up = vec3(0.0, 0.0, -1.0);
		vec2 at = world.xz;
#ifdef SOLID
		part = vec2(0.0, 0.5);
		spot = at / 6.5;
#endif
		vec3 bare = texture(floor_colour, at * 0.5).rgb;
		bumps = texture(floor_bumps, at * 0.5).xyz;
		float grain = dot(bare, vec3(0.34)) * 2.2;
		colour = bare * vec3(0.66, 0.60, 0.51);
		dirty = 0.55;
#ifndef FRONTS
		// What's left of the lino: a chequerboard with more gone every year.
		vec2 tile = floor(at / tile_size);
		float laid = rough(at * 0.22 + 5.0);
		float here = step(0.5 + 0.13 * hash(tile), laid);
		float worn = hash(tile + 13.0);
		vec3 lino = mod(tile.x + tile.y, 2.0) < 0.5 ? lino_dark : lino_pale;
		lino *= (0.6 + 0.6 * worn) * (0.6 + 0.45 * grain);
		float gap = min(seam(at.x, tile_size), seam(at.y, tile_size));
		float broken = here * worn > 0.8 ? step(0.52, lumps(at * 6.0)) : 0.0;
		here *= 1.0 - broken;
		colour = mix(colour, lino * mix(0.3, 1.0, smoothstep(0.002, 0.008, gap)), here * 0.92);
		bumps = mix(bumps, vec3(0.5, 0.5, 1.0), here * 0.65);
		shine = mix(shine, 0.38 + 0.4 * worn, here);
#else
		float here = 0.0;
#endif
		// Poured in bays, and cracked across them.
		float bay = min(seam(at.x, 3.0), seam(at.y + 0.4, 3.0));
		colour *= 1.0 - 0.65 * (1.0 - smoothstep(0.006, 0.02, bay)) * (1.0 - here);
		float split = close > 0.0 ? smoothstep(0.42, 0.52, lumps(at * 0.45 + 3.0)) * close : 0.0;
		if (split > 0.0) {
			colour *= 1.0 - 0.75 * split * (1.0 - smoothstep(0.005, 0.02, crack(at * 0.75 + rough(at * 1.9) * 0.45)));
		}
		// Walked pale, and wet where it never dries.
		colour *= 0.8 + 0.5 * rough(at * 0.6 + 11.0);
		float wet = smoothstep(0.6, 0.66, rough(at * 0.5 + 23.0));
		colour *= 1.0 - 0.45 * wet;
		shine = mix(shine, 0.12, wet * 0.85);
		bumps = mix(bumps, vec3(0.5, 0.5, 1.0), wet * 0.7);
	} else {
		along = vec3(1.0, 0.0, 0.0);
		up = vec3(0.0, 0.0, 1.0);
		vec2 at = vec2(world.x, -world.z);
#ifdef SOLID
		part = vec2(0.5);
		spot = at / 6.0;
#endif
		vec3 bare = texture(wall_colour, at * 0.35).rgb;
		bumps = texture(wall_bumps, at * 0.35).xyz;
		// Cast on boards.
		float board = floor(at.y / 0.24);
		colour = bare * (0.62 + 0.4 * hash(vec2(board, floor(at.x / 3.1 + hash(vec2(board, 3.0))))));
		colour *= 1.0 - 0.5 * (1.0 - smoothstep(0.003, 0.012, seam(at.y, 0.24)));
		dirty = 0.7;
	}
#ifdef SOLID
	// By hand, or a line shows wherever the part starts again. The edges are
	// kept off, as FloorGrime.INSET does.
	vec4 dirt = textureGrad(filth, part + 0.004 + fract(spot) * 0.492, dFdx(spot) * 0.492, dFdy(spot) * 0.492);
#endif
	ALBEDO = mix(colour, dirt.rgb * (0.7 + 1.6 * dot(colour, vec3(0.34))) + colour * 0.12, dirt.a * dirty);
	ROUGHNESS = shine;
	SPECULAR = 0.4;
	vec2 tilt = (bumps.xy * 2.0 - 1.0) * 1.2;
	vec3 out_of = normalize(along * tilt.x + up * tilt.y + facing * sqrt(max(1.0 - dot(tilt, tilt), 0.2)));
	NORMAL = normalize((VIEW_MATRIX * vec4(out_of, 0.0)).xyz);
#ifdef FRONTS
	// Over the block's own fronts, with their doors and windows: see-through
	// there, and only thick enough elsewhere to bring the wall out.
	float cover = max(dirt.a * 0.75, 0.62);
	if (abs(facing.y) < 0.5) {
		// Along the front as the Tower measures it, which goes by the side.
		float x = facing.z < -0.5 ? world.x : facing.z > 0.5 ? -world.x : facing.x < -0.5 ? -world.z : world.z;
		vec2 unit = vec2(mod(x + 18.0, 4.0) - 2.0, world.y - ground);
		vec2 door = abs(unit - vec2(-0.9, 1.1)) - vec2(0.66, 1.23);
		vec2 window = abs(unit - vec2(0.9, 1.58)) - vec2(0.81, 0.65);
		float blank = smoothstep(0.0, 0.02, min(max(door.x, door.y), max(window.x, window.y)));
		// No flat there at all, by the ways in (KingsQuarter._foul_front).
		blank = COLOR.a > 0.5 ? 1.0 : blank;
		cover = mix(dirt.a * 0.6, 1.0, blank);
		ALBEDO = mix(dirt.rgb, ALBEDO, blank);
	}
	ALPHA = cover;
#endif
}

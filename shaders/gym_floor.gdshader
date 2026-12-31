shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// The old wellness centre's own surfaces in the Kings' gym (GymFinish), each
// a build of this shader:
//   BOARDS  the basketball court: maple strips with the varnish worn off, its
//           painted lines and keys, blood, boards broken out;
//   CANVAS  the floor of a pit: stained canvas, taped at the seams;
//   TILES   the locker room's white tiles, chipped, stained and coming off.
// UV is in metres, laid out on the court (x, z) for BOARDS and from the middle
// of the pit for CANVAS. No screen or depth reads, so it's the same on the web.

uniform sampler2D under_colour : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
// The court's lines: half its width, then where it ends (z).
uniform vec3 court = vec3(7.0, -22.0, 2.0);

const vec3 BLOOD = vec3(0.075, 0.009, 0.006);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float lumps(vec2 p) {
	return texture(noise, p / 32.0).g;
}

float rough(vec2 p) {
	return texture(noise, p / 32.0).r;
}

// How much of a line `wide` across is `off` away, without shimmering far off.
float line(float off, float wide, float soft) {
	float w = max(wide, soft);
	return (1.0 - smoothstep(w * 0.5, w * 0.5 + soft, abs(off))) * wide / w;
}

void fragment() {
	vec2 at = UV;
	vec2 step_size = fwidth(UV);
	float soft = max(max(step_size.x, step_size.y), 0.0008);
	vec3 bare = texture(under_colour, at * 0.5).rgb;
	vec3 colour;
	float shine;
	vec2 tilt = vec2(0.0);
	float dirt = rough(at * 0.55 + 3.0);
#ifdef BOARDS
	float strip = floor(at.x / 0.083);
	float along = at.y / 1.7 + hash(vec2(strip, 2.0)) * 7.0;
	vec2 board = vec2(strip, floor(along));
	float own = hash(board);
	float grain = texture(noise, vec2(at.x * 1.9 + own * 5.0, at.y * 0.07 + own * 3.0)).r;
	vec3 maple = mix(vec3(0.30, 0.155, 0.062), vec3(0.42, 0.255, 0.12), own) * (0.55 + 0.9 * grain);
	// Varnish left along the edges; grey and thirsty where people stand.
	float worn = smoothstep(0.44, 0.60, rough(at * 0.42 + 9.0) + (grain - 0.5) * 0.25);
	colour = mix(maple, vec3(dot(maple, vec3(0.4))) * vec3(1.05, 0.93, 0.78), worn * 0.75);
	shine = mix(0.24 + 0.25 * grain, 0.82, worn);
	tilt = (vec2(hash(board + 5.0), hash(board + 9.0)) - 0.5) * 0.035;
	// Keys filled in red, the lines in white, both scuffed off in patches.
	float middle = (court.y + court.z) * 0.5;
	float half_long = (court.z - court.y) * 0.5;
	vec2 p = vec2(at.x, half_long - abs(at.y - middle));
	float paint_left = 1.0 - smoothstep(0.50, 0.57, rough(at * 1.1 + 17.0) + (grain - 0.5) * 0.3);
	float inside = step(abs(at.x), court.x) * step(0.0, p.y);
	float key = step(abs(p.x), 2.4) * step(0.0, p.y) * step(p.y, 5.8);
	colour = mix(colour, vec3(0.23, 0.032, 0.024) * (0.6 + 0.8 * grain), key * paint_left * 0.85);
	float drawn = line(abs(at.x) - court.x, 0.06, soft) * step(-0.03, p.y);
	drawn = max(drawn, line(p.y, 0.06, soft) * step(abs(at.x), court.x + 0.03));
	drawn = max(drawn, line(at.y - middle, 0.06, soft) * inside);
	drawn = max(drawn, line(length(vec2(at.x, at.y - middle)) - 1.8, 0.06, soft));
	drawn = max(drawn, line(abs(p.x) - 2.4, 0.06, soft) * step(0.0, p.y) * step(p.y, 5.8));
	drawn = max(drawn, line(p.y - 5.8, 0.06, soft) * step(abs(p.x), 2.4));
	drawn = max(drawn, line(length(p - vec2(0.0, 5.8)) - 1.8, 0.06, soft) * step(5.8, p.y));
	drawn = max(drawn, line(length(p - vec2(0.0, 1.6)) - 6.4, 0.06, soft) * inside);
	colour = mix(colour, vec3(0.56, 0.53, 0.44), drawn * paint_left * 0.9);
	// The gaps between them.
	float gap_x = abs(fract(at.x / 0.083 + 0.5) - 0.5) * 0.083;
	float gap_y = abs(fract(along + 0.5) - 0.5) * 1.7;
	float gap = max(line(gap_x, 0.004, soft), line(gap_y, 0.004, soft));
	colour *= 1.0 - 0.75 * gap;
	// Whole boards ripped out, down to the slab.
	float gone = step(0.80, own) * step(0.60, rough(at * 0.35 + 41.0 + vec2(0.0, own)));
	float ledge = smoothstep(0.0, 0.03, min(gap_x, gap_y));
	colour = mix(colour, bare * 0.42 * mix(0.25, 1.0, ledge), gone);
	shine = mix(shine, 0.95, gone);
	// Black heel marks.
	float scuff = smoothstep(0.66, 0.72, texture(noise, vec2(at.x * 0.16 + at.y * 0.10, at.y * 0.018 - at.x * 0.02) * 2.0).g);
	colour *= 1.0 - 0.4 * scuff * (1.0 - gone);
#endif
#ifdef CANVAS
	float weave = 0.93 + 0.07 * sin(at.x * 900.0) * sin(at.y * 900.0) * (1.0 - smoothstep(0.0005, 0.003, soft));
	colour = vec3(0.30, 0.255, 0.185) * weave * (0.55 + 0.75 * rough(at * 2.3 + 6.0));
	shine = 0.93;
	// Trodden grey in the middle, pale at the sides.
	colour *= mix(0.62, 1.05, smoothstep(0.4, 2.7, length(at) + (dirt - 0.5) * 2.0));
	float seam = abs(fract(at.x / 1.87 + 0.5) - 0.5) * 1.87;
	float tape = 1.0 - smoothstep(0.034, 0.034 + soft, seam);
	tape *= step(lumps(at * vec2(2.0, 5.0) + 8.0), 0.63);
	colour = mix(colour, vec3(0.13, 0.135, 0.14) * (0.7 + 0.6 * dirt), tape);
	shine = mix(shine, 0.45, tape);
	// Torn, with the old sprung floor showing.
	float torn = smoothstep(0.70, 0.71, rough(at * 1.4 + 55.0));
	colour = mix(colour, bare * vec3(0.32, 0.26, 0.2), torn);
#endif
#ifdef TILES
	vec2 cell = floor(at / 0.152);
	vec2 in_tile = (fract(at / 0.152) - 0.5) * 0.152;
	float own = hash(cell);
	float edge = 0.076 - max(abs(in_tile.x), abs(in_tile.y));
	colour = mix(vec3(0.50, 0.53, 0.46), vec3(0.62, 0.61, 0.52), own) * (0.86 + 0.2 * rough(at * 3.0));
	shine = 0.16 + 0.2 * own;
	tilt = (vec2(own, hash(cell + 7.0)) - 0.5) * 0.09;
	float grout = 1.0 - smoothstep(0.0025, 0.0025 + max(soft, 0.001), edge);
	colour = mix(colour, vec3(0.085, 0.075, 0.055), grout * 0.9 / (1.0 + soft * 60.0));
	shine = mix(shine, 0.95, grout);
	// Cracked across, or off the wall altogether.
	float crack = step(0.86, own) * line(dot(in_tile, normalize(vec2(own - 0.93, 0.05))) + (own - 0.93) * 0.3, 0.003, soft);
	colour *= 1.0 - 0.8 * crack;
	float gone = max(step(0.965, own), step(0.62, lumps(cell * 0.152 * 0.9 + 21.0) + 0.05 * own));
	colour = mix(colour, bare * 0.55 * mix(0.35, 1.0, smoothstep(0.0, 0.02, edge)), gone);
	shine = mix(shine, 0.95, gone);
	tilt *= 1.0 - gone;
	// Rust and soap running down, black mould in the corners of everything.
	float runs = texture(noise, vec2(at.x * 0.55, at.y * 0.035)).r;
	colour = mix(colour, colour * vec3(0.50, 0.33, 0.17), smoothstep(0.50, 0.68, runs) * 0.8);
	float mould = smoothstep(0.52, 0.68, rough(at * 1.3 + 71.0) + 0.09 * grout);
	colour = mix(colour, vec3(0.028, 0.034, 0.022), mould * 0.82);
	shine = mix(shine, 0.85, mould);
#endif
#ifndef TILES
	// Blood: old and brown, in drops and drags.
	float bled = rough(at * 0.8 + 29.0) + (lumps(at * 5.0) - 0.5) * 0.12;
#ifdef CANVAS
	bled += 0.07 * (1.0 - smoothstep(0.5, 2.4, length(at)));
#endif
	float spill = smoothstep(0.645, 0.66, bled);
	float drops = smoothstep(0.70, 0.73, lumps(at * 7.0 + 13.0)) * smoothstep(0.52, 0.60, bled);
	float blood = clamp(max(spill, drops), 0.0, 1.0);
	colour = mix(colour, BLOOD * (0.7 + 0.8 * dirt), blood * 0.82);
	shine = mix(shine, 0.5, blood);
	// Wet under the leaks in the roof.
	float wet = smoothstep(0.63, 0.68, rough(at * 0.33 + 87.0));
	colour *= 1.0 - 0.5 * wet;
	shine = mix(shine, 0.1, wet * 0.9);
#endif
	colour *= 0.62 + 0.62 * dirt;
	ALBEDO = colour;
	ROUGHNESS = shine;
	SPECULAR = 0.45;
	NORMAL = normalize(NORMAL + TANGENT * tilt.x + BINORMAL * tilt.y);
}

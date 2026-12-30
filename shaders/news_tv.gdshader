// A television at the Kawaraban (NewsTv): the newsreel behind curved, dirty
// glass, with the colours out of line and the lines showing. Unshaded, so it
// runs the same in Forward+ and Compatibility.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform sampler2D reel : source_color, filter_linear, repeat_disable;
// The part of the picture this set shows: corner, size.
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0);
uniform float energy = 1.2;
// 0 in colour, 1 in one colour of phosphor.
uniform float mono = 0.0;
uniform vec4 phosphor : source_color = vec4(0.3, 1.0, 0.8, 1.0);
// How far the picture slips, and how much of it's snow.
uniform float slip = 0.0;
uniform float snow = 0.04;
uniform float curve = 0.06;
uniform float seed = 0.0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	c *= 1.0 + curve * dot(c, c) * 0.5 - curve * 0.5;
	vec2 uv = c * 0.5 + 0.5;
	float beat = floor(TIME * 8.0) + seed;
	// Now and then a band of it tears sideways.
	float tear = step(0.93, hash(vec2(beat, seed))) * step(abs(uv.y - hash(vec2(seed, beat))), 0.07) * 0.06;
	uv.x += tear + slip * 0.03 * sin(uv.y * 9.0 + TIME * 2.0);
	uv.y = mix(uv.y, fract(uv.y + TIME * 0.11 * slip), step(0.001, slip));
	vec2 at = part.xy + clamp(uv, 0.0, 1.0) * part.zw;
	float spread = 0.0022 * part.z;
	vec3 col = vec3(texture(reel, at + vec2(spread, 0.0)).r, texture(reel, at).g, texture(reel, at - vec2(spread, 0.0)).b);
	float grey = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, phosphor.rgb * grey * 1.25, mono);
	float n = hash(floor(uv * vec2(150.0, 110.0)) + vec2(floor(TIME * 20.0) * 7.0, seed));
	col = mix(col, vec3(n * 0.55), snow);
	col *= 0.8 + 0.2 * sin(uv.y * 520.0);
	col *= 1.0 - 0.45 * smoothstep(0.55, 1.5, length(c));
	ALBEDO = col * energy;
}

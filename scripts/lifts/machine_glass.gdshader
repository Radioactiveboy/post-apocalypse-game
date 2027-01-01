shader_type canvas_item;
// The glass of the Mechanicators' machines (MachineScreen): dark green
// phosphor behind everything, with a grid that leans away, a slow bar of light
// going down it, scan lines, and dust in the corners. `boot` runs 0 to 1 as
// it warms up, and back as it's shut off.

uniform vec2 screen = vec2(1280.0, 720.0);
uniform vec3 phosphor : source_color = vec3(0.32, 1.0, 0.62);
uniform vec3 lamp : source_color = vec3(1.0, 0.7, 0.36);
uniform float clock = 0.0;
uniform float boot = 1.0;
uniform float jolt = 0.0;
// Where the light's coming from, in screen pixels.
uniform vec2 heart = vec2(420.0, 380.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void fragment() {
	vec2 at = UV * screen;
	float line = (hash(vec2(floor(at.y / 3.0), floor(clock * 24.0))) - 0.5) * jolt * 26.0;
	at.x += line;
	vec2 from = (at - heart) / screen.y;
	float spread = exp(-dot(from, from) * 3.4);
	vec3 color = vec3(0.006, 0.014, 0.012) + phosphor * 0.085 * spread + lamp * 0.03 * exp(-dot(from, from) * 12.0);
	// A floor of squares running off to a horizon two thirds of the way up.
	float depth = UV.y - 0.62;
	if (depth > 0.0) {
		vec2 ground = vec2((UV.x - 0.33) / depth * 0.5, 0.32 / depth + clock * 0.12);
		vec2 lines = abs(fract(ground) - 0.5);
		float web = smoothstep(0.47, 0.5, max(lines.x, lines.y));
		color += phosphor * web * 0.10 * smoothstep(0.0, 0.2, depth) * (0.35 + spread);
	}
	// Fine graph paper over all of it.
	vec2 paper = abs(fract(at / 40.0) - 0.5);
	color += phosphor * 0.012 * step(0.488, max(paper.x, paper.y));
	// The bar going down.
	float bar = fract(UV.y - clock * 0.09);
	color += phosphor * 0.05 * exp(-bar * 16.0);
	color *= 0.86 + 0.14 * step(0.5, fract(at.y / 3.0));
	color *= 0.97 + 0.06 * (hash(at + floor(clock * 30.0)) - 0.5);
	float edge = length((UV - 0.5) * vec2(1.15, 1.25));
	color *= 1.0 - smoothstep(0.42, 0.86, edge) * 0.8;
	// Warming up: a line across the middle that opens.
	float open = smoothstep(0.0, 0.55, boot);
	float slit = step(abs(UV.y - 0.5), open * 0.5 + 0.002);
	color += phosphor * (1.0 - smoothstep(0.35, 0.9, boot)) * exp(-abs(abs(UV.y - 0.5) - open * 0.5) * 60.0) * step(0.001, boot);
	COLOR = vec4(color, slit * mix(0.0, 0.94, smoothstep(0.0, 0.12, boot)));
}

shader_type canvas_item;
// A picture sent down fifteen floors of telephone wire (HomePicture): one
// colour of light with a little of their lamp left in it, lines torn out of
// it, and snow. `lost` is how little of it's getting through, 0 to 1.

uniform vec3 phosphor : source_color = vec3(0.4, 1.0, 0.84);
uniform float clock = 0.0;
uniform float lost = 0.0;
uniform float jolt = 0.0;
uniform float shown = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float tick = floor(clock * 18.0);
	float row = floor(uv.y * 92.0);
	// A band of lines that slides down, pulled sideways, and worse when it's going.
	float band = exp(-abs(fract(uv.y - clock * 0.13) - 0.5) * 22.0);
	float tear = (hash(vec2(row, tick)) - 0.5) * (0.004 + band * 0.022 + lost * 0.24 * step(0.45, hash(vec2(floor(row / 7.0), tick))) + jolt * 0.2);
	uv.x += tear;
	uv.y = fract(uv.y + lost * lost * 0.5 * sin(clock * 1.7) + jolt * 0.12);
	float split = 0.002 + lost * 0.012;
	vec3 near = texture(TEXTURE, uv).rgb;
	float grey = dot(near, vec3(0.3, 0.6, 0.1));
	float ghost = dot(texture(TEXTURE, uv + vec2(split * 5.0, 0.0)).rgb, vec3(0.3, 0.6, 0.1));
	grey = clamp((mix(grey, ghost, 0.28) - 0.035) * 1.6, 0.0, 1.3);
	vec3 color = phosphor * grey * 0.8 + vec3(0.9, 1.0, 0.97) * grey * grey * 0.42;
	color = mix(color, near * vec3(1.35, 1.1, 0.8), 0.3);
	float snow = hash(vec2(floor(UV.x * 300.0), floor(UV.y * 190.0)) + tick);
	color = mix(color, phosphor * snow * 0.75, clamp(0.07 + lost * 0.86 + jolt * 0.5, 0.0, 0.97));
	color *= 0.8 + 0.2 * step(0.5, fract(UV.y * 150.0));
	color += phosphor * band * 0.04;
	float edge = length((UV - 0.5) * vec2(1.1, 1.2));
	color *= 1.0 - smoothstep(0.34, 0.78, edge) * 0.85;
	// Opens from a line across the middle.
	float open = smoothstep(0.0, 1.0, shown);
	color += phosphor * (1.0 - open) * exp(-abs(abs(UV.y - 0.5) - open * 0.5) * 50.0);
	COLOR = vec4(color, COLOR.a * step(abs(UV.y - 0.5), open * 0.5 + 0.004));
}

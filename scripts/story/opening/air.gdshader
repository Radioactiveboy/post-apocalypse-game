shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
// The air round the edge of Ichiro Prime: how near the line of sight comes to
// the ground is how much of it you're looking through.
uniform vec3 sun = vec3(1.0, 0.0, 0.0);
uniform float radius = 100.0;
varying vec3 at;
varying vec3 eye;

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

// The web's renderer wants colours as they'll be shown, desktop's as light.
vec3 shown(vec3 light, bool web) {
	return web ? pow(max(light, vec3(0.0)), vec3(1.0 / 2.2)) : light;
}

void fragment() {
	vec3 way = normalize(at - eye);
	vec3 nearest = eye - way * dot(eye, way);
	float height = length(nearest) / radius - 1.0;
	float high = dot(normalize(nearest), normalize(sun));
	float day = smoothstep(-0.35, 0.35, high);
	float thick = exp(-max(height, 0.0) * 62.0) * smoothstep(-0.02, 0.0, height);
	float haze = exp(-max(height, 0.0) * 17.0) * smoothstep(-0.02, 0.0, height);
	vec3 tint = mix(vec3(1.0, 0.3, 0.07), vec3(1.0, 0.68, 0.4), smoothstep(-0.1, 0.5, high));
	ALBEDO = shown(tint * (thick * 0.6 + haze * 0.09 * (1.0 - smoothstep(0.07, 0.15, height))) * (day + 0.03), OUTPUT_IS_SRGB);
}

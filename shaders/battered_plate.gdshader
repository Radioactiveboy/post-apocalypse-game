shader_type spatial;
// Jakob's plate (SecurityArmour's "jakob"). The tile's laid on from three
// sides by where each point was before he moved (CUSTOM0, CUSTOM1), so dents
// and scratches don't slide about on him when he does.
render_mode cull_disabled;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tiles = 2.0;
uniform float depth = 1.1;
uniform float shade = 1.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = CUSTOM0.xyz * tiles;
	facing = CUSTOM1.xyz;
}

// The map's normal, from the way its UVs run across the screen.
vec3 bent(vec3 n, vec2 uv, vec3 across, vec3 down) {
	vec2 ua = dFdx(uv);
	vec2 ud = dFdy(uv);
	float turn = sign(dot(cross(across, down), n));
	vec3 a = cross(down, n) * turn;
	vec3 b = cross(n, across) * turn;
	vec3 t = a * ua.x + b * ud.x;
	vec3 s = a * ua.y + b * ud.y;
	float size = inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-20));
	vec2 m = (texture(normal_map, uv).xy * 2.0 - 1.0) * depth;
	return t * size * m.x - s * size * m.y + n;
}

void fragment() {
	vec3 weight = pow(abs(normalize(facing)), vec3(5.0));
	weight /= weight.x + weight.y + weight.z;
	vec2 side = vec2(at.z, -at.y) + 0.37;
	vec2 top = at.xz + 0.71;
	vec2 front = vec2(at.x, -at.y);
	vec3 orm = texture(orm_map, side).rgb * weight.x + texture(orm_map, top).rgb * weight.y + texture(orm_map, front).rgb * weight.z;
	vec3 paint = texture(albedo_map, side).rgb * weight.x + texture(albedo_map, top).rgb * weight.y + texture(albedo_map, front).rgb * weight.z;
	// A coarser pass over it all, so it doesn't read as a tile.
	float worn = texture(orm_map, front * 0.31 + side * 0.17).g;
	// COLOR is chips at the rims (SecurityArmour._wear).
	ALBEDO = paint * shade * mix(0.75, 1.3, worn) * min(COLOR.rgb, vec3(3.0));
	AO = orm.r;
	ROUGHNESS = orm.g;
	METALLIC = orm.b;
	vec3 n = normalize(NORMAL);
	vec3 across = dFdx(VERTEX);
	vec3 down = dFdy(VERTEX);
	NORMAL = normalize(bent(n, side, across, down) * weight.x + bent(n, top, across, down) * weight.y + bent(n, front, across, down) * weight.z);
}

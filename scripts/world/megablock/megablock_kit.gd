class_name MegablockKit
extends RefCounted
## The megablock level's link to the shared grime kit (GrimeMaterials and
## GrimeKit, see docs/props-kit.md), plus the few level-specific pieces the
## kit doesn't have: see-through railing mesh, vertex-tinted window glow for
## whole facades, and plain colour materials. Level code goes through here,
## so retuning how the kit is used happens in one place.

static var _materials: Dictionary = {}


# --- Materials -------------------------------------------------------------

static func concrete() -> StandardMaterial3D:
	return GrimeMaterials.concrete()


static func concrete_floor() -> StandardMaterial3D:
	return GrimeMaterials.concrete_floor()


## What the ground floor's walls, floors and ceilings are built in: the same
## concrete after sixty years of paint, leaks and feet, as on Floor 2
## (FloorGrime). It knows how high it is, so build with old_gallery() on
## Floor 1 and old_room() in an interior behind a loading screen; for loose
## lumps and anything seen from far off there's concrete().
static func old_concrete() -> ShaderMaterial:
	return FloorGrime.solid("ground", 0.0, Megablock.CEILING, {
		"paint": Color(0.15, 0.25, 0.25), "paint_to": 1.9, "sound": 0.035,
		# Its ceiling is level with Floor 1's floor, which has to be the one you see.
		"gives_way": 0.0008,
		"tile_size": 0.6, "lino_dark": Vector3(0.05, 0.075, 0.07), "lino_pale": Vector3(0.25, 0.235, 0.18),
	})


static func old_gallery() -> ShaderMaterial:
	return FloorGrime.solid("gallery", FirstFloor.FLOOR_Y, 3.3, {"paint": Color(0.33, 0.27, 0.14)})


static func old_room() -> ShaderMaterial:
	return FloorGrime.solid("room", 0.0, 3.2, {"paint": Color(0.33, 0.27, 0.14)})


## Painted, rusting steel. Tints are given dark-ish here (as the level was
## first dressed); they're lifted to suit the kit's scan.
static func metal_panel(tint := Color(0.5, 0.5, 0.5)) -> StandardMaterial3D:
	return GrimeMaterials.metal_panel(panel_tint(tint))


## The colour metal_panel() actually uses for `tint`.
static func panel_tint(tint: Color) -> Color:
	return Color(minf(tint.r * 1.5, 1.0), minf(tint.g * 1.5, 1.0), minf(tint.b * 1.5, 1.0))


## metal_panel() tinted per vertex instead: pass panel_tint(tint) as the
## MeshBatch colour. Many differently painted panels then share one
## material (one draw call) instead of one material each.
static func tinted_metal_panel() -> StandardMaterial3D:
	if not _materials.has("tinted_metal_panel"):
		var material := GrimeMaterials.metal_panel(Color.WHITE).duplicate() as StandardMaterial3D
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		_materials["tinted_metal_panel"] = material
	return _materials["tinted_metal_panel"]


static func rusted_metal() -> StandardMaterial3D:
	return GrimeMaterials.rusted_metal()


static func floor_grate() -> StandardMaterial3D:
	return GrimeMaterials.floor_grate()


static func hazard_stripes() -> StandardMaterial3D:
	return GrimeMaterials.hazard_stripes()


## See-through wire mesh for gallery railings and bridge sides. UVs in
## metres (MeshBatch quads), tiled a few times per metre.
static func railing_mesh() -> StandardMaterial3D:
	if not _materials.has("railing"):
		var material := Scenery.chain_link(Vector2.ONE * 4.0)
		material.albedo_color = Color(0.32, 0.3, 0.28)
		_materials["railing"] = material
	return _materials["railing"]


## Emissive window/panel light; the vertex colour picks the tint, so a
## whole facade of lit windows is one material.
static func window_glow() -> ShaderMaterial:
	if not _materials.has("window_glow"):
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded;
uniform float energy = 1.4;
varying vec3 at;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	// A window (Tower marks them with an alpha of a half) has rag or sacking
	// hung in it, more in some than others, a lamp somewhere behind, and years
	// of grease. Its UVs are in metres from the top left. Anything else is a
	// plain strip of light.
	float along = at.x + at.z;
	float room = fract(sin(dot(COLOR.rgb, vec3(91.7, 37.3, 61.1))) * 437.5);
	float big = step(abs(COLOR.a - 0.5), 0.004);
	float folds = 0.62 + 0.2 * sin(along * 34.0 + 2.0 * sin(along * 5.0)) + 0.08 * sin(along * 83.0);
	float drawn = smoothstep(0.0, 0.05, abs(UV.x - mix(0.3, 1.1, room)) - mix(0.04, 0.22, fract(room * 7.0)));
	float cloth = mix(1.0, folds * 0.5, drawn);
	float lamp = mix(0.55, 1.0, smoothstep(1.1, 0.2, distance(UV, vec2(mix(0.4, 1.0, fract(room * 13.0)), 0.5))));
	float grease = mix(1.0, 0.5, smoothstep(0.75, 1.1, UV.y + 0.06 * sin(along * 11.0)));
	ALBEDO = COLOR.rgb * energy * mix(1.0, cloth * lamp * grease, big);
}
"""
		var material := ShaderMaterial.new()
		material.shader = shader
		_materials["window_glow"] = material
	return _materials["window_glow"]


## See-through, flickering hologram light with scanlines crawling up it.
## Additive and unlit; brightest at grazing angles so shapes read as shells.
static func holo_material(tint: Color, strength := 0.55) -> ShaderMaterial:
	var key := "holo_%s_%.2f" % [tint.to_html(), strength]
	if not _materials.has(key):
		if not _materials.has("holo_shader"):
			var shader := Shader.new()
			shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.35, 1.0, 0.65, 1.0);
uniform float strength = 0.55;
// 0 shades by viewing angle (for solid shapes), 1 lights flat panels evenly.
uniform float flat_fill = 0.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(float n) {
	return fract(sin(n) * 43758.5453);
}

void fragment() {
	// Clamped and squared by hand: dot() can come out a hair over 1 when a
	// face points straight at the camera, and pow() of a negative number is
	// NaN on most GPUs. Added into the HDR buffer, one NaN pixel gets smeared
	// by glow, SSIL and fog into a blown-out white patch.
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float rim = edge * edge;
	float shape = mix(0.18 + rim * 1.4, 0.6, flat_fill);
	float scan = 0.55 + 0.45 * sin(world_pos.y * 28.0 - TIME * 5.0);
	float band = smoothstep(0.0, 0.1, fract(world_pos.y * 0.15 - TIME * 0.35)) * 0.5 + 0.5;
	float flicker = 0.88 + 0.12 * sin(TIME * 21.0) * sin(TIME * 3.3);
	// Every so often the projection drops out for a moment.
	float glitch = step(0.96, hash(floor(TIME * 9.0) + world_pos.x * 0.01)) * 0.7;
	ALBEDO = tint.rgb * strength * shape * scan * band * (flicker - glitch);
}
"""
			_materials["holo_shader"] = shader
		var material := ShaderMaterial.new()
		material.shader = _materials["holo_shader"]
		material.set_shader_parameter("tint", tint)
		material.set_shader_parameter("strength", strength)
		_materials[key] = material
	return _materials[key]


static func glow(color: Color, strength := 2.0) -> StandardMaterial3D:
	var key := "glow_%s_%.2f" % [color.to_html(), strength]
	if not _materials.has(key):
		_materials[key] = Scenery.glow(color, strength)
	return _materials[key]


static func flat(color: Color, roughness := 0.9, metallic := 0.0) -> StandardMaterial3D:
	var key := "flat_%s_%.2f_%.2f" % [color.to_html(), roughness, metallic]
	if not _materials.has(key):
		_materials[key] = Scenery.flat(color, roughness, metallic)
	return _materials[key]


# --- Props -----------------------------------------------------------------

static func rubbish_pile(parent: Node3D, pos: Vector3, radius := 1.0, rng_seed := 0) -> Node3D:
	return GrimeKit.rubbish_pile(parent, pos, radius, rng_seed)


static func litter(parent: Node3D, center: Vector3, radius: float, count := 30, rng_seed := 0) -> Node3D:
	return GrimeKit.litter(parent, center, radius, count, rng_seed)


## A stain on the floor; `size` is X by Z (Y is ignored).
static func decal(parent: Node3D, kind: String, pos: Vector3, size: Vector3, rot_y_deg := 0.0) -> Node3D:
	return GrimeKit.decal(parent, kind, pos, Vector2(size.x, size.z), rot_y_deg)


## A stain or tag upright on a wall, facing +Z before `rot_y_deg`.
static func wall_decal(parent: Node3D, kind: String, pos: Vector3, size: Vector2, rot_y_deg := 0.0) -> Node3D:
	return GrimeKit.decal(parent, kind, pos, size, rot_y_deg, true)


static func shutter(width: float, height: float) -> Node3D:
	return GrimeKit.shutter(width, height)


## `pos` is the top centre of the opening.
static func shutter_housing(parent: Node3D, pos: Vector3, width: float, rot_y_deg := 0.0, height := 3.6) -> Node3D:
	return GrimeKit.shutter_housing(parent, pos, width, rot_y_deg, height)


## `kind` is "cargo", "military", "plastic" or "cardboard".
static func crate(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, kind := "cargo") -> Node3D:
	return GrimeKit.crate(parent, pos, rot_y_deg, kind)


static func barrel(parent: Node3D, pos: Vector3, rot_y_deg := 0.0) -> Node3D:
	return GrimeKit.barrel(parent, pos, rot_y_deg)


static func pipe_run(parent: Node3D, from: Vector3, to: Vector3, radius := 0.08) -> Node3D:
	return GrimeKit.pipe_run(parent, from, to, radius)


static func cable_run(parent: Node3D, from: Vector3, to: Vector3, sag := 0.5, count := 3) -> Node3D:
	return GrimeKit.cable_run(parent, from, to, sag, count)


static func vent(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, fan := true, size := 0.8) -> Node3D:
	return GrimeKit.vent(parent, pos, rot_y_deg, fan, size)


## A neon sign, `scale` times the kit's size. Its light joins the
## atmosphere's faulty-light group; a `lit` false sign is dead and dark.
static func neon_sign(parent: Node3D, pos: Vector3, text: String, color: Color, rot_y_deg := 0.0, scale := 1.0, lit := true) -> Node3D:
	var node := GrimeKit.neon_sign(parent, pos, text, color if lit else color.darkened(0.8))
	node.rotation_degrees.y = rot_y_deg
	node.scale = Vector3.ONE * scale
	for light: Node in node.find_children("*", "OmniLight3D", false, false):
		if lit:
			(light as OmniLight3D).omni_range *= scale
			PracticalLight.make(light as OmniLight3D, PracticalLight.Kind.NEON)
		else:
			light.queue_free()
	return node


# --- Internals -------------------------------------------------------------

## A soft round dot, for particles.
static func soft_blot() -> GradientTexture2D:
	if not _materials.has("blot"):
		var gradient := Gradient.new()
		gradient.set_color(0, Color.WHITE)
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
		texture.width = 64
		texture.height = 64
		_materials["blot"] = texture
	return _materials["blot"]

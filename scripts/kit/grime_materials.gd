class_name GrimeMaterials
extends RefCounted
## Grimy PBR surface materials for the hive city, built from the CC0 Poly
## Haven scans in assets/kit/textures. Every material is cached, so call
## these freely. Surfaces use world-space triplanar mapping, so a stretched
## BoxMesh keeps the same texel size and seams line up between pieces.
## Plain StandardMaterial3D only, so they work on Forward+ and on the web.

const TEXTURES := "res://assets/kit/textures/"
const DECALS := "res://assets/kit/decals/"
## What order decals are drawn in where they overlap: stains, then anything
## painted on, then what's happened to the wall since, from the bottom up.
const DECAL_UNDER: Array[String] = ["dirt", "leak", "rust_streak", "litter", "oil", "puddle", "sewer_tide", "water_mould", "water_slime"]
const DECAL_PAINT := 2
const DECAL_OVER: Array[String] = [
	"scorch", "war_burn", "war_holes_1", "war_holes_2", "war_holes_3",
	"war_blood_pool", "war_blood_drag", "war_blood_spray", "war_blood_hand",
]
## Blood spilt just now goes over the lot (BloodFx).
const DECAL_TOP := DECAL_PAINT + 10

static var _cache: Dictionary[String, StandardMaterial3D] = {}


## Stained, water-marked wall concrete.
static func concrete(tint := Color(0.78, 0.76, 0.72)) -> StandardMaterial3D:
	return _scan("concrete_wall_006", tint, 0.35)


## Worn floor slab, scuffed and patched.
static func concrete_floor(tint := Color(0.72, 0.7, 0.66)) -> StandardMaterial3D:
	return _scan("concrete_floor_worn_001", tint, 0.5)


## Muddy, filthy concrete for gutters and the worst corners.
static func dirty_concrete(tint := Color(0.7, 0.66, 0.6)) -> StandardMaterial3D:
	return _scan("dirty_concrete", tint, 0.5)


## Chequer-plate steel flooring, for walkways and loading bays.
static func floor_plate(tint := Color(0.7, 0.7, 0.7)) -> StandardMaterial3D:
	return _scan("metal_plate", tint, 0.5)


## Painted steel panels rusting through. Tint shifts the paint colour.
static func metal_panel(tint := Color(0.75, 0.78, 0.75)) -> StandardMaterial3D:
	return _scan("green_metal_rust", tint, 0.5)


## Heavily corroded steel, for old pipes, tanks and shutters.
static func rusted_metal(tint := Color.WHITE) -> StandardMaterial3D:
	return _scan("rusty_metal_02", tint, 0.5)


## Rusty floor and vent grating.
static func floor_grate(tint := Color.WHITE) -> StandardMaterial3D:
	return _scan("metal_grate_rusty", tint, 0.6)


## Corrugated cargo-container steel, for crates and shipping boxes.
static func container_metal(tint := Color(0.75, 0.72, 0.7)) -> StandardMaterial3D:
	return _scan("container_side", tint, 0.5)


## Plywood, planks and old doors. The tint's per vertex (MeshBatch's colour),
## so a wall of odd boards is one draw.
static func timber() -> StandardMaterial3D:
	var key := "timber"
	if not _cache.has(key):
		var material := _build("plywood", Color.WHITE, 0.7)
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.metallic = 0.0
		material.metallic_texture = null
		_cache[key] = material
	return _cache[key]


## Roller-shutter slats. Mapped in the object's own space (not the world),
## so the texture moves with the shutter when it rolls up. `rusty` picks the
## corroded scan; otherwise the painted one.
static func shutter_metal(rusty := true, tint := Color(0.8, 0.78, 0.75)) -> StandardMaterial3D:
	var asset := "rusty_metal_shutter" if rusty else "painted_metal_shutter"
	var key := "shutter:%s:%s" % [asset, tint.to_html()]
	if _cache.has(key):
		return _cache[key]
	var material := _build(asset, tint, 0.5)
	material.uv1_world_triplanar = false
	_cache[key] = material
	return material


## Worn yellow and black hazard stripes, for kerbs, door edges and barriers.
static func hazard_stripes() -> StandardMaterial3D:
	var key := "hazard"
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(DECALS + "hazard_stripes.png")
	material.roughness = 0.75
	material.metallic = 0.3
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.5
	_cache[key] = material
	return material


## Dark, dull rubber and plastic, for cable sheathing and fittings.
static func rubber(tint := Color(0.06, 0.06, 0.065)) -> StandardMaterial3D:
	var key := "rubber:" + tint.to_html()
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.75
	_cache[key] = material
	return material


## Self-lit colour for sign tubes, indicator lamps and screens. Strength
## above 1 blooms when the environment has glow on.
static func glow(color: Color, strength := 3.0) -> StandardMaterial3D:
	var key := "glow:%s:%.2f" % [color.to_html(), strength]
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = strength
	_cache[key] = material
	return material


## Alpha-blended material for one of the decal textures in assets/kit/decals.
## Used by GrimeKit.decal(); exposed for custom quads.
static func decal(kind: String) -> StandardMaterial3D:
	var key := "decal:" + kind
	if _cache.has(key):
		return _cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(DECALS + kind + ".png")
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_BACK
	material.roughness = 0.9
	# Keep blended layers from sorting behind the surface they sit on, and
	# each other: two with the same priority swap over as the camera turns.
	material.render_priority = DECAL_PAINT
	if DECAL_UNDER.has(kind):
		material.render_priority = 1
	elif DECAL_OVER.has(kind):
		material.render_priority = DECAL_PAINT + 1 + DECAL_OVER.find(kind)
	match kind:
		"kings_grime":
			# On the wall before anybody painted on it.
			material.render_priority = 0
		"puddle":
			material.roughness = 0.04
			material.metallic = 0.6
		"oil":
			material.roughness = 0.15
			material.metallic = 0.3
		"graffiti_1", "graffiti_2", "graffiti_3", "stencil_sector", "stencil_warning":
			material.roughness = 0.7
		"den_midnight", "den_midnight_door":
			# Glim in the paint: it glows a little by itself.
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission_energy_multiplier = 0.12
	_cache[key] = material
	return material


static func _scan(asset: String, tint: Color, scale: float) -> StandardMaterial3D:
	var key := "%s:%s" % [asset, tint.to_html()]
	if _cache.has(key):
		return _cache[key]
	var material := _build(asset, tint, scale)
	_cache[key] = material
	return material


## A scan's colour, normal and ARM (occlusion, roughness, metal) maps.
## `scale` is texture repeats per metre.
static func _build(asset: String, tint: Color, scale: float) -> StandardMaterial3D:
	var base := TEXTURES + asset + "/" + asset
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = load(base + "_diff.jpg")
	material.normal_enabled = true
	material.normal_texture = load(base + "_nor_gl.jpg")
	var arm: Texture2D = load(base + "_arm.jpg")
	material.ao_enabled = true
	material.ao_texture = arm
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.roughness = 1.0
	material.roughness_texture = arm
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.metallic = 1.0
	material.metallic_texture = arm
	material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale
	material.uv1_triplanar_sharpness = 4.0
	return material

class_name Atmosphere
extends Node3D
## The world's mood in one node: WorldEnvironment (sky, smog, depth and
## volumetric fog, bloom, ambient occlusion), the sun, the full-screen grime
## pass and the ambient sound bed. Add one to the world:
##
##     var atmosphere := Atmosphere.new()
##     atmosphere.preset_name = "amber"
##     add_child(atmosphere)
##
## Levels don't need to know about the effect classes. One frame after it's
## added, Atmosphere looks for nodes in these groups and dresses them:
##   atmo_dust            DustMotes volume (meta `extents`: Vector3 half-size)
##   atmo_falling_debris  FallingDebris volume (meta `extents`)
##   atmo_drip            Drips falling from this point
##   atmo_steam_vent      SteamVent (meta `direction`: Vector3, `strength`: float)
##   atmo_beacon          WarningBeacon (meta `color`: Color)
##   atmo_hum             machinery/ventilation hum, 3D loop
##   atmo_crowd           distant crowd murmur, 3D loop
##   atmo_faulty_light    a Light3D that gets a FaultyLight (meta `kind`:
##                        "fluorescent", "neon" or "sodium"; `faultiness`;
##                        `emissive_mesh`: NodePath to the lamp's glowing mesh)
##   atmo_zone            an Area3D that blends to another preset while the
##                        player is inside (meta `preset`: "toxic", "neon"...)
## Any marker can also have meta `strength` (float) to scale its effect.

## What's left of the ambient light and the exposure in a blackout.
const OUTAGE_AMBIENT := 0.8
const OUTAGE_EXPOSURE := 0.9
## What's left of the ambient light in an interior.
const OUTAGE_INDOORS := 0.3
## And of the ambient light and the fog's own colour in the thick of a gloom.
const GLOOM_AMBIENT := 0.07
const GLOOM_FOG := 0.08
## The gas on Floor 4 (PlantGas), at its thickest: its colour, where no light
## gets to it, and how much thicker the fog is for it.
const GAS_FOG := Color(0.17, 0.195, 0.055)
const GAS_THICKER := 0.075

## Preset used at start and when leaving a zone: "amber", "toxic", "neon"
## or "wasteland" (see AtmospherePreset).
@export var preset_name := "amber"
## Keeps a cloud of dust motes round the camera wherever it goes.
@export var dust_around_camera := true
@export var ambient_audio := true

var environment: Environment
var sun: DirectionalLight3D
var screen: ScreenEffects
var current: AtmospherePreset
## How far into the night it is outdoors, 0 by day to 1 at dead of night
## (HiveClock sets it through set_night). Blends the mood towards
## AtmospherePreset.nightfall(); lamps and neon keep their own light.
var night := 0.0
## 0 with the block's power on, up to 1 in a blackout (PowerCut): as dark as
## deep night whatever the hour, and the sky's glow doesn't reach the floor.
var outage := 0.0
## How much darker than it ought to be it is where the player's stood, 0 to 1:
## only what's lit shows (the dark side of Floor 4, NightWatch).
var gloom := 0.0
## How much gas there is where the player's stood, 0 to 1 (PlantGas).
var gas := 0.0
## Inside an interior (AreaLoader): no sun or sky light through the walls,
## thinner fog, and the night outside doesn't reach in.
var indoors := false

var _audio: AmbientAudio
var _camera_dust: DustMotes
var _tween: Tween
var _web := false
## Graphics preset in use, "low", "medium" or "high" (see apply_quality).
var _quality := "high"


func _ready() -> void:
	add_to_group("atmosphere")
	_web = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	_build_environment()
	_build_sun()
	screen = ScreenEffects.new()
	screen.name = "ScreenEffects"
	add_child(screen)
	if ambient_audio:
		_audio = AmbientAudio.new()
		_audio.name = "AmbientAudio"
		add_child(_audio)
	if dust_around_camera:
		_camera_dust = DustMotes.new()
		_camera_dust.name = "CameraDust"
		_camera_dust.extents = Vector3(9.0, 4.0, 9.0)
		_camera_dust.density = 0.18
		_camera_dust.local_coords = false
		add_child(_camera_dust)
	var settings := get_node_or_null("/root/GameSettings")
	if settings:
		_quality = settings.graphics_quality
	current = AtmospherePreset.named(preset_name)
	apply_quality(_quality)
	populate.call_deferred()


func _process(_delta: float) -> void:
	if _camera_dust:
		var camera := get_viewport().get_camera_3d()
		if camera:
			_camera_dust.global_position = camera.global_position


## Applies a preset straight away (darkened for the time of night).
func apply(preset: AtmospherePreset) -> void:
	current = preset
	var dark := maxf(night, outage)
	if dark > 0.0 and not indoors:
		preset = AtmospherePreset.mix(preset, AtmospherePreset.nightfall(preset), dark)
	var sky_material := environment.sky.sky_material as ProceduralSkyMaterial
	sky_material.sky_top_color = preset.sky_top
	sky_material.sky_horizon_color = preset.sky_horizon
	sky_material.ground_horizon_color = preset.sky_horizon.darkened(0.2)
	sky_material.ground_bottom_color = preset.sky_top.darkened(0.5)
	sky_material.sky_energy_multiplier = preset.sky_energy
	sky_material.ground_energy_multiplier = preset.sky_energy

	sun.light_color = preset.sun_color
	sun.light_energy = preset.sun_energy

	environment.ambient_light_color = preset.ambient_color
	environment.ambient_light_energy = preset.ambient_energy
	environment.ambient_light_sky_contribution = preset.ambient_sky_contribution

	# Without volumetric fog (web, low preset) the depth fog does more work.
	var fog_boost := 1.0 if environment.volumetric_fog_enabled else 1.35
	environment.fog_light_color = preset.fog_color
	environment.fog_density = preset.fog_density * fog_boost
	environment.fog_height = preset.fog_height
	environment.fog_height_density = preset.fog_height_density * fog_boost
	environment.fog_sun_scatter = preset.fog_sun_scatter

	environment.volumetric_fog_density = preset.volumetric_density
	environment.volumetric_fog_albedo = preset.volumetric_albedo
	environment.volumetric_fog_emission = preset.volumetric_emission
	environment.volumetric_fog_anisotropy = preset.volumetric_anisotropy

	environment.tonemap_exposure = preset.exposure
	environment.glow_intensity = preset.glow_intensity
	environment.glow_bloom = preset.glow_bloom
	screen.apply(preset)

	if outage > 0.0 and not indoors:
		environment.ambient_light_energy *= lerpf(1.0, OUTAGE_AMBIENT, outage)
		environment.tonemap_exposure *= lerpf(1.0, OUTAGE_EXPOSURE, outage)
	sun.visible = not indoors
	if indoors:
		environment.fog_density *= 0.35
		environment.fog_height_density = 0.0
		environment.ambient_light_sky_contribution = 0.0
		environment.ambient_light_energy = 0.5 * lerpf(1.0, OUTAGE_INDOORS, outage)
		environment.volumetric_fog_density *= 0.4
	if gloom > 0.0:
		var fog := lerpf(1.0, GLOOM_FOG, gloom)
		environment.ambient_light_energy *= lerpf(1.0, GLOOM_AMBIENT, gloom)
		environment.ambient_light_sky_contribution *= 1.0 - gloom
		environment.fog_light_color *= fog
		environment.fog_sun_scatter *= fog
		environment.volumetric_fog_albedo *= lerpf(1.0, 0.35, gloom)
		environment.volumetric_fog_emission *= fog
		sun.light_energy *= 1.0 - gloom
		sky_material.sky_energy_multiplier *= fog
		sky_material.ground_energy_multiplier *= fog
	if gas > 0.0:
		environment.fog_light_color = environment.fog_light_color.lerp(GAS_FOG, minf(gas * 1.6, 1.0))
		environment.fog_light_energy = 1.0
		environment.fog_density += GAS_THICKER * gas
		environment.volumetric_fog_density += 0.03 * gas
		environment.volumetric_fog_albedo = environment.volumetric_fog_albedo.lerp(Color(0.5, 0.6, 0.2), gas)


## Sets how dark it is outdoors (0 day .. 1 night), see `night`.
func set_night(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if is_equal_approx(amount, night):
		return
	night = amount
	if _tween and _tween.is_running():
		return  # The blend picks it up on its next step.
	apply(current)


## Sets how far the power's out (0 on .. 1 off), see `outage`.
func set_outage(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if is_equal_approx(amount, outage):
		return
	outage = amount
	if _tween and _tween.is_running():
		return  # The blend picks it up on its next step.
	apply(current)


## Sets how deep the gloom is (0 none .. 1), see `gloom`.
func set_gloom(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if is_equal_approx(amount, gloom):
		return
	gloom = amount
	if _tween and _tween.is_running():
		return  # The blend picks it up on its next step.
	apply(current)


## Sets how much gas there is (0 none .. 1), see `gas`.
func set_gas(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if is_equal_approx(amount, gas):
		return
	gas = amount
	if _tween and _tween.is_running():
		return
	apply(current)


## Going into an interior or back out (AreaLoader), see `indoors`.
func set_indoors(on: bool) -> void:
	if on == indoors:
		return
	indoors = on
	apply(current)


## Sets the graphics preset: "high" is the full look, "medium" drops the
## costliest extras (screen-space indirect light, two of the sun's four
## shadow cascades, finer AO and fog), "low" also drops ambient occlusion,
## volumetric fog and fire and lamp shadows, and renders at 75% resolution.
## On the web most of these effects don't exist, so there it mainly sets
## lamp shadows, the sun's cascades and resolution.
func apply_quality(level: String) -> void:
	_quality = level
	var high := level == "high"
	var low := level == "low"
	environment.ssil_enabled = high
	environment.ssao_enabled = not low
	RenderingServer.environment_set_ssao_quality(
		RenderingServer.ENV_SSAO_QUALITY_MEDIUM if high else RenderingServer.ENV_SSAO_QUALITY_LOW,
		true, 0.5, 2, 50.0, 300.0)
	environment.volumetric_fog_enabled = not _web and not low
	RenderingServer.environment_set_volumetric_fog_volume_size(64 if high else 48, 64 if high else 48)
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 80.0 if not low else 50.0
	var viewport := get_viewport()
	viewport.scaling_3d_scale = 0.75 if low else 1.0
	# Swap to simpler versions of detailed meshes (people above all) sooner.
	viewport.mesh_lod_threshold = 1.0 if high else (2.0 if not low else 4.0)
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if _web or not low else Viewport.SCALING_3D_MODE_FSR
	_budget_lights()
	apply(current)


## Every lamp in the level fades out with distance, so far-off ones cost
## nothing, and their shadows fade out sooner. Lamps marked
## `optional_shadow` lose their shadows on Low. (On the web, a shadowed
## lamp is also drawn in its own pass, so it isn't dropped when a surface
## is already lit by the most lamps the web renderer allows.)
func _budget_lights() -> void:
	var level := get_parent()
	if level == null:
		return
	var all_layers := 0xFFFFFFFF
	var no_characters := all_layers & ~(CharacterModel.RENDER_LAYER | CharacterModel.PLAYER_LAYER)
	# Where something tall shades the whole level (group "atmo_sun_blocker",
	# e.g. the megablock's tower), people and props stand in its shadow anyway,
	# so drawing them into the sun's shadow maps is wasted work: DrawDistance
	# marks what's big enough to matter.
	sun.shadow_caster_mask = DrawDistance.SUN_LAYER if not get_tree().get_nodes_in_group("atmo_sun_blocker").is_empty() else all_layers
	for node in level.find_children("*", "Light3D", true, false):
		var light := node as Light3D
		if light is DirectionalLight3D:
			continue
		if light.get_meta("optional_shadow", false):
			light.shadow_enabled = _quality != "low"
			# A crowd round a fire is drawn into its shadow six times over;
			# only High pays for people's firelight shadows.
			light.shadow_caster_mask = all_layers if _quality == "high" else no_characters
		if not light.get_meta("atmo_faded", false):
			light.set_meta("atmo_faded", true)
			var reach := (light as OmniLight3D).omni_range if light is OmniLight3D else (light as SpotLight3D).spot_range
			light.distance_fade_enabled = true
			light.distance_fade_begin = clampf(reach * 4.0, 30.0, 60.0)
			light.distance_fade_length = 10.0
		if light.distance_fade_enabled:
			# On the web everything a shadowed lamp reaches is drawn once more for it.
			light.distance_fade_shadow = light.distance_fade_begin * (0.5 if _quality == "high" else 0.3)


## Fades from the current mood to another preset (by name) over `seconds`.
func blend_to(target_name: String, seconds := 3.0) -> void:
	var from := current
	var to := AtmospherePreset.named(target_name)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(t: float) -> void: apply(AtmospherePreset.mix(from, to, t)), 0.0, 1.0, seconds) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Dresses every marker in the atmo_* groups that hasn't been dressed yet.
## Runs once automatically; call again after streaming in more level.
func populate() -> void:
	for marker in _fresh("atmo_dust"):
		var dust := DustMotes.new()
		dust.extents = _extents(marker, Vector3(8.0, 3.0, 8.0))
		dust.density *= _strength(marker)
		marker.add_child(dust)
	for marker in _fresh("atmo_falling_debris"):
		var debris := FallingDebris.new()
		debris.extents = _extents(marker, Vector3(15.0, 60.0, 15.0))
		debris.count = int(debris.count * _strength(marker))
		marker.add_child(debris)
	for marker in _fresh("atmo_drip"):
		marker.add_child(Drips.new())
	for marker in _fresh("atmo_steam_vent"):
		var vent := SteamVent.new()
		vent.direction = marker.get_meta("direction", Vector3.UP)
		vent.strength = _strength(marker)
		marker.add_child(vent)
	for marker in _fresh("atmo_beacon"):
		var beacon := WarningBeacon.new()
		beacon.color = marker.get_meta("color", beacon.color)
		marker.add_child(beacon)
	for marker in _fresh("atmo_hum"):
		marker.add_child(_loop_emitter("machinery_hum", -8.0, 4.0, 35.0, _strength(marker)))
	for marker in _fresh("atmo_crowd"):
		marker.add_child(_loop_emitter("distant_crowd", -10.0, 20.0, 150.0, _strength(marker)))
	for marker in _fresh("atmo_faulty_light"):
		if marker is Light3D:
			var faulty := FaultyLight.new()
			faulty.light = marker
			match String(marker.get_meta("kind", "fluorescent")):
				"neon":
					faulty.kind = FaultyLight.Kind.NEON
				"sodium":
					faulty.kind = FaultyLight.Kind.SODIUM
			faulty.faultiness = marker.get_meta("faultiness", randf_range(0.2, 0.7))
			var mesh_path: NodePath = marker.get_meta("emissive_mesh", NodePath())
			if not mesh_path.is_empty():
				faulty.emissive_mesh = marker.get_node_or_null(mesh_path) as GeometryInstance3D
			marker.add_child(faulty)
	for marker in _fresh("atmo_zone"):
		if marker is Area3D:
			var zone_preset := String(marker.get_meta("preset", "amber"))
			marker.body_entered.connect(_on_zone_body.bind(zone_preset, true))
			marker.body_exited.connect(_on_zone_body.bind(zone_preset, false))
	_budget_lights()


func _build_environment() -> void:
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_curve = 0.12
	sky_material.sun_angle_max = 8.0
	sky_material.sun_curve = 0.2
	sky.sky_material = sky_material

	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_BG
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 6.0

	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_aerial_perspective = 0.25
	environment.fog_sky_affect = 0.75

	# Desktop (Forward+) only; the web renderer ignores these (and warns about
	# volumetric fog, so that stays off there).
	environment.volumetric_fog_enabled = not _web
	environment.volumetric_fog_length = 96.0
	environment.volumetric_fog_detail_spread = 2.0
	environment.volumetric_fog_gi_inject = 1.0
	environment.volumetric_fog_ambient_inject = 0.25
	environment.volumetric_fog_sky_affect = 0.5
	environment.ssao_enabled = true
	environment.ssao_radius = 1.5
	environment.ssao_intensity = 2.5
	environment.ssil_enabled = true

	environment.glow_enabled = true
	environment.glow_hdr_threshold = 1.1
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.set_glow_level(0, 0.0)
	environment.set_glow_level(2, 1.0)
	environment.set_glow_level(4, 0.8)

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = environment
	add_child(world_env)


func _build_sun() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	# High, so a little daylight reaches down shafts and atriums.
	sun.rotation_degrees = Vector3(-68.0, 30.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.5
	sun.light_volumetric_fog_energy = 1.5
	add_child(sun)


func _loop_emitter(sound: String, volume_db: float, unit_size: float, max_distance: float, strength: float) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.stream = AmbientAudio.loop_stream(sound)
	player.bus = &"Ambience"
	player.volume_db = volume_db + linear_to_db(maxf(strength, 0.01))
	player.unit_size = unit_size
	player.max_distance = max_distance
	player.autoplay = true
	return player


func _on_zone_body(body: Node, zone_preset: String, entered: bool) -> void:
	if not (body.is_in_group("player") or body.name == "Player"):
		return
	blend_to(zone_preset if entered else preset_name)


## Nodes in a group that haven't been dressed yet; marks them as dressed.
func _fresh(group: String) -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(group):
		if node is Node3D and not node.get_meta("atmo_done", false):
			node.set_meta("atmo_done", true)
			nodes.append(node)
	return nodes


static func _extents(marker: Node3D, fallback: Vector3) -> Vector3:
	if marker.has_meta("extents"):
		return marker.get_meta("extents")
	if marker.has_meta("size"):
		return (marker.get_meta("size") as Vector3) * 0.5
	return fallback


static func _strength(marker: Node3D) -> float:
	return float(marker.get_meta("strength", 1.0))

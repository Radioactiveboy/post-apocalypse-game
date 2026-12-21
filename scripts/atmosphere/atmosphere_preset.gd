class_name AtmospherePreset
extends Resource
## One mood for a zone: sky, sun, fog and haze, ambient light, bloom and the
## screen grade. Atmosphere applies a preset to the WorldEnvironment, the sun
## and the screen effects, and can blend smoothly from one to another, so
## each sector of the hive can feel like its own country.
##
## Colours here are picked for the ACES tonemapper the environment uses.

@export var sky_top := Color(0.12, 0.11, 0.1)
@export var sky_horizon := Color(0.42, 0.3, 0.2)
@export var sky_energy := 1.0

@export var sun_color := Color(1.0, 0.75, 0.5)
@export var sun_energy := 1.2

@export var ambient_color := Color(0.62, 0.5, 0.38)
@export var ambient_energy := 1.15
## How much of the ambient light comes from the sky rather than ambient_color.
@export var ambient_sky_contribution := 0.35

## Depth fog: works in both renderers, so it carries the haze on the web.
@export var fog_color := Color(0.36, 0.27, 0.19)
@export var fog_density := 0.009
## Extra fog pooling near the floor (fog_height_density in Environment).
@export var fog_height := 4.0
@export var fog_height_density := 0.05
@export var fog_sun_scatter := 0.15

## Volumetric fog: desktop (Forward+) only. Gives light shafts and halos
## round every lamp; the web build falls back to the depth fog above.
@export var volumetric_density := 0.012
@export var volumetric_albedo := Color(0.75, 0.62, 0.5)
@export var volumetric_emission := Color(0.04, 0.025, 0.015)
@export var volumetric_anisotropy := 0.55

@export var exposure := 1.55
@export var glow_intensity := 0.55
@export var glow_bloom := 0.06

## Screen grade (see shaders/screen_grime.gdshader).
@export var shadow_tint := Color(0.25, 0.42, 0.45)
@export var highlight_tint := Color(1.0, 0.78, 0.5)
@export var tint_strength := 0.35
@export var saturation := 0.78
@export var contrast := 1.12
@export var grain := 0.06
@export var vignette := 0.45


## Sodium street lamps through brown smog, teal shadows. The default mood
## for the megablock's ground floor.
static func amber() -> AtmospherePreset:
	return AtmospherePreset.new()


## Sickly fluorescent green and chemical haze, for the industrial and
## refinery sectors.
static func toxic() -> AtmospherePreset:
	var p := AtmospherePreset.new()
	p.sky_top = Color(0.08, 0.1, 0.07)
	p.sky_horizon = Color(0.3, 0.36, 0.2)
	p.sun_color = Color(0.85, 1.0, 0.6)
	p.sun_energy = 1.0
	p.ambient_color = Color(0.3, 0.38, 0.22)
	p.ambient_energy = 1.05
	p.fog_color = Color(0.25, 0.32, 0.16)
	p.fog_density = 0.012
	p.fog_height_density = 0.07
	p.volumetric_density = 0.016
	p.volumetric_albedo = Color(0.62, 0.78, 0.45)
	p.volumetric_emission = Color(0.02, 0.035, 0.01)
	p.shadow_tint = Color(0.2, 0.3, 0.25)
	p.highlight_tint = Color(0.82, 1.0, 0.55)
	p.tint_strength = 0.45
	p.saturation = 0.68
	p.contrast = 1.15
	p.grain = 0.07
	p.vignette = 0.6
	return p


## Steel-blue haze lit by magenta and cyan neon, for the richer or more
## corporate zones.
static func neon() -> AtmospherePreset:
	var p := AtmospherePreset.new()
	p.sky_top = Color(0.05, 0.06, 0.1)
	p.sky_horizon = Color(0.18, 0.2, 0.32)
	p.sun_color = Color(0.6, 0.72, 1.0)
	p.sun_energy = 0.9
	p.ambient_color = Color(0.2, 0.24, 0.38)
	p.ambient_energy = 1.05
	p.fog_color = Color(0.12, 0.14, 0.24)
	p.fog_density = 0.008
	p.fog_height_density = 0.04
	p.volumetric_density = 0.01
	p.volumetric_albedo = Color(0.6, 0.65, 0.85)
	p.volumetric_emission = Color(0.012, 0.012, 0.03)
	p.glow_intensity = 1.0
	p.glow_bloom = 0.1
	p.shadow_tint = Color(0.22, 0.28, 0.55)
	p.highlight_tint = Color(1.0, 0.6, 0.9)
	p.tint_strength = 0.4
	p.saturation = 0.92
	p.contrast = 1.1
	p.grain = 0.05
	p.vignette = 0.5
	return p


## The old daylight wasteland look, kept for outdoor areas.
static func wasteland() -> AtmospherePreset:
	var p := AtmospherePreset.new()
	p.sky_top = Color(0.45, 0.42, 0.36)
	p.sky_horizon = Color(0.72, 0.62, 0.48)
	p.sun_color = Color(1.0, 0.88, 0.7)
	p.sun_energy = 1.0
	p.ambient_color = Color(0.6, 0.55, 0.45)
	p.ambient_energy = 1.0
	p.ambient_sky_contribution = 1.0
	p.exposure = 1.0
	p.fog_color = Color(0.66, 0.58, 0.46)
	p.fog_density = 0.008
	p.fog_height_density = 0.0
	p.volumetric_density = 0.004
	p.volumetric_albedo = Color(0.9, 0.82, 0.7)
	p.volumetric_emission = Color.BLACK
	p.glow_intensity = 0.5
	p.glow_bloom = 0.02
	p.tint_strength = 0.15
	p.saturation = 0.9
	p.contrast = 1.05
	p.grain = 0.04
	p.vignette = 0.35
	return p


## A preset by name ("amber", "toxic", "neon" or "wasteland"); unknown
## names give amber.
static func named(preset_name: String) -> AtmospherePreset:
	match preset_name:
		"toxic":
			return toxic()
		"neon":
			return neon()
		"wasteland":
			return wasteland()
	return amber()


## The same mood at dead of night (see HiveClock): next to no light down the
## shaft, a cold dim ambient, the haze gone dark and the edges of the frame
## closing in. Exposure barely drops, so lamps, neon and fires still read as
## bright pools in the gloom.
static func nightfall(day: AtmospherePreset) -> AtmospherePreset:
	var p := mix(day, day, 0.0)
	p.sky_top = day.sky_top.darkened(0.85)
	p.sky_horizon = day.sky_horizon.darkened(0.8).lerp(Color(0.04, 0.05, 0.08), 0.4)
	p.sky_energy = day.sky_energy * 0.08
	p.sun_color = Color(0.55, 0.65, 0.9)
	p.sun_energy = day.sun_energy * 0.04
	p.ambient_color = day.ambient_color.lerp(Color(0.32, 0.38, 0.52), 0.6)
	p.ambient_energy = day.ambient_energy * 0.24
	p.fog_color = day.fog_color.darkened(0.75)
	p.fog_sun_scatter = 0.0
	p.volumetric_albedo = day.volumetric_albedo.darkened(0.5)
	p.volumetric_emission = day.volumetric_emission.darkened(0.85)
	p.exposure = day.exposure * 0.94
	p.shadow_tint = day.shadow_tint.lerp(Color(0.16, 0.26, 0.42), 0.6)
	p.saturation = day.saturation * 0.85
	p.vignette = minf(day.vignette + 0.2, 1.0)
	return p


## A new preset part way from `from` to `to` (t = 0..1).
static func mix(from: AtmospherePreset, to: AtmospherePreset, t: float) -> AtmospherePreset:
	var p := AtmospherePreset.new()
	for prop in p.get_property_list():
		if not (prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var a: Variant = from.get(prop.name)
		var b: Variant = to.get(prop.name)
		if a is Color or a is float:
			p.set(prop.name, lerp(a, b, t))
	return p

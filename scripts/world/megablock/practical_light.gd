class_name PracticalLight
extends Node
## Gives the parent light a bit of life: a steady hum, a failing
## fluorescent that cuts out, a stuttering neon sign, or a fire. Add it as a
## child of an OmniLight3D or SpotLight3D. Optionally dims a glowing
## material in step, so the lamp's bulb goes dark with its light.
##
## The atmosphere system can take a light over; once it sets the light's
## `atmo_driven` meta to true, this node stops touching it.

enum Kind { STEADY, FLUORESCENT, NEON, FIRE }

@export var kind := Kind.STEADY
## Emissive material on the lamp's visible bulb or tube, dimmed in step.
var emissive: StandardMaterial3D

var _light: Light3D
var _base_energy := 1.0
var _base_emission := 1.0
var _noise := FastNoiseLite.new()
var _time := 0.0
## Seconds left in the current cut-out, for fluorescents and neon.
var _cut := 0.0


## Creates a light of the given kind with this behaviour attached, in the
## group the atmosphere system looks for.
static func make(light: Light3D, light_kind: Kind, glow_material: StandardMaterial3D = null) -> Light3D:
	var driver := PracticalLight.new()
	driver.name = "Flicker"
	driver.kind = light_kind
	driver.emissive = glow_material
	light.add_child(driver)
	light.add_to_group("atmo_faulty_light")
	var names := ["steady", "fluorescent", "neon", "fire"]
	light.set_meta("kind", names[light_kind])
	return light


func _ready() -> void:
	_light = get_parent() as Light3D
	if _light == null:
		set_process(false)
		return
	_base_energy = _light.light_energy
	if emissive:
		_base_emission = emissive.emission_energy_multiplier
	_noise.seed = randi()
	_noise.frequency = 1.0
	_time = randf() * 100.0


func _process(delta: float) -> void:
	if _light.get_meta("atmo_driven", false):
		set_process(false)
		return
	if not _light.visible:
		# The power's off (PowerCut).
		if emissive:
			emissive.emission_energy_multiplier = 0.0
		return
	_time += delta
	var level := 1.0
	match kind:
		Kind.STEADY:
			level = 1.0 + _noise.get_noise_1d(_time * 2.0) * 0.04
		Kind.FIRE:
			level = 1.0 + _noise.get_noise_1d(_time * 7.0) * 0.4
		Kind.FLUORESCENT, Kind.NEON:
			if _cut > 0.0:
				_cut -= delta
				level = 0.05 if fmod(_cut, 0.12) < 0.06 else 0.6
			elif randf() < delta * (0.25 if kind == Kind.FLUORESCENT else 0.1):
				_cut = randf_range(0.1, 0.7)
			else:
				level = 1.0 + _noise.get_noise_1d(_time * 30.0) * 0.05
	_light.light_energy = _base_energy * level
	if emissive:
		emissive.emission_energy_multiplier = _base_emission * level

class_name NeonFlicker
extends Node
## Makes a failing sign stutter: every so often its light and glowing parts
## cut out for a few frames. Put it under the sign's root; it drives the
## light and the materials listed in `targets`.

@export var light: Light3D
## Glow materials to dim alongside the light.
var targets: Array[StandardMaterial3D] = []

var _base_light := 1.0
var _base_emission: Array[float] = []
var _timer := 0.0
var _off_time := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	if light != null:
		_base_light = light.light_energy
	for material in targets:
		_base_emission.append(material.emission_energy_multiplier)
	_timer = _rng.randf_range(0.5, 4.0)


func _process(delta: float) -> void:
	if _off_time > 0.0:
		_off_time -= delta
		if _off_time <= 0.0:
			_set_level(1.0)
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = _rng.randf_range(0.3, 5.0)
		_off_time = _rng.randf_range(0.04, 0.25)
		_set_level(_rng.randf_range(0.0, 0.25))


func _set_level(level: float) -> void:
	if light != null:
		light.light_energy = _base_light * level
	for i in targets.size():
		targets[i].emission_energy_multiplier = _base_emission[i] * level

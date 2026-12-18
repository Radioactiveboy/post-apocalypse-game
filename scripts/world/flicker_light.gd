class_name FlickerLight
extends OmniLight3D
## A warm point light that wavers like a flame, for lanterns and campfires.

## How far the brightness swings, as a fraction of the base energy.
@export var flicker := 0.25
@export var speed := 6.0

var _base_energy := 1.0
var _noise := FastNoiseLite.new()
var _time := 0.0


func _ready() -> void:
	_base_energy = light_energy
	_noise.seed = randi()
	_noise.frequency = 1.0
	_time = randf() * 100.0


func _process(delta: float) -> void:
	_time += delta * speed
	light_energy = _base_energy * (1.0 + _noise.get_noise_1d(_time) * flicker * 2.0)

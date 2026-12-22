class_name FaultyLight
extends Node
## Makes a lamp misbehave like a worn-out tube or sign: it buzzes, flickers
## now and then, and sometimes stutters off for a moment. Add it as a child
## of an OmniLight3D or SpotLight3D (or set `light`). Any glowing mesh for
## the lamp (`emissive_mesh`) dims in step with it.

enum Kind { FLUORESCENT, NEON, SODIUM }

@export var light: Light3D
@export var kind := Kind.FLUORESCENT
## A MeshInstance3D whose emissive material should follow the light.
@export var emissive_mesh: GeometryInstance3D
## 0 = barely misbehaves, 1 = constantly on the blink.
@export_range(0.0, 1.0) var faultiness := 0.5
@export var buzz := true

var _base_energy := 1.0
var _emissive: StandardMaterial3D
var _base_emission := 1.0
var _hum: AudioStreamPlayer3D
## Seconds until the next fault, and the pattern of the current one (pairs of
## [level, seconds], played in order).
var _next_fault := 0.0
var _pattern: Array[Vector2] = []
var _step_time := 0.0
var _level := 1.0
var _time := 0.0


func _ready() -> void:
	if light == null:
		light = get_parent() as Light3D
	if light == null:
		push_warning("FaultyLight needs a Light3D parent or `light` set.")
		set_process(false)
		return
	light.set_meta("atmo_driven", true)
	_base_energy = light.light_energy
	_time = randf() * 100.0
	if emissive_mesh:
		var material := emissive_mesh.material_override as StandardMaterial3D
		if material == null and emissive_mesh is MeshInstance3D:
			var mesh := (emissive_mesh as MeshInstance3D).mesh
			if mesh and mesh.get_surface_count() > 0:
				material = mesh.surface_get_material(0) as StandardMaterial3D
		if material:
			# Own copy, so lamps sharing a material don't all blink together.
			_emissive = material.duplicate() as StandardMaterial3D
			emissive_mesh.material_override = _emissive
			_base_emission = _emissive.emission_energy_multiplier
	if buzz and kind != Kind.SODIUM:
		_hum = AudioStreamPlayer3D.new()
		_hum.name = "Buzz"
		_hum.stream = AmbientAudio.loop_stream("fluorescent_buzz")
		_hum.bus = &"Ambience"
		_hum.volume_db = -20.0 if kind == Kind.FLUORESCENT else -24.0
		_hum.unit_size = 1.5
		_hum.max_distance = 14.0
		_hum.pitch_scale = randf_range(0.97, 1.03) * (0.5 if kind == Kind.NEON else 1.0)
		light.add_child.call_deferred(_hum)
		_hum.ready.connect(func() -> void: _hum.play(randf() * 2.0))
	_schedule()


func _process(delta: float) -> void:
	if not light.visible:
		# The power's off (PowerCut).
		if _emissive:
			_emissive.emission_energy_multiplier = 0.0
		if _hum:
			_hum.volume_db = -80.0
		return
	_time += delta
	if _pattern.is_empty():
		_next_fault -= delta
		_level = 1.0
		if _next_fault <= 0.0:
			_start_fault()
	else:
		_step_time += delta
		_level = _pattern[0].x
		if _step_time >= _pattern[0].y:
			_step_time = 0.0
			_pattern.pop_front()
			if _pattern.is_empty():
				_schedule()
	# A constant faint shimmer on top: tubes at mains frequency, neon gas wavering.
	var shimmer := 1.0
	if kind == Kind.FLUORESCENT:
		shimmer = 0.96 + 0.04 * sin(_time * 37.0) * sin(_time * 3.1)
	elif kind == Kind.NEON:
		shimmer = 0.94 + 0.06 * sin(_time * 5.3 + sin(_time * 1.7) * 2.0)
	var level := _level * shimmer
	light.light_energy = _base_energy * level
	if _emissive:
		_emissive.emission_energy_multiplier = _base_emission * maxf(level, 0.04)
	if _hum:
		_hum.volume_db = (-20.0 if kind == Kind.FLUORESCENT else -24.0) + linear_to_db(maxf(_level, 0.05))


func _schedule() -> void:
	var calm := lerpf(14.0, 1.0, faultiness)
	_next_fault = randf_range(calm * 0.3, calm * 1.5)


func _start_fault() -> void:
	_step_time = 0.0
	_pattern.clear()
	var roll := randf()
	if kind == Kind.SODIUM:
		# Sodium lamps sag and recover rather than blink.
		_pattern.append(Vector2(0.55, randf_range(0.2, 0.8)))
		_pattern.append(Vector2(0.8, randf_range(0.2, 0.5)))
	elif roll < 0.15 * faultiness:
		# Goes out, then struggles back on.
		_pattern.append(Vector2(0.0, randf_range(0.8, 3.5)))
		for i in randi_range(2, 5):
			_pattern.append(Vector2(randf_range(0.6, 1.0), randf_range(0.03, 0.08)))
			_pattern.append(Vector2(0.0, randf_range(0.05, 0.25)))
	else:
		# A quick stutter.
		for i in randi_range(1, 4):
			_pattern.append(Vector2(randf_range(0.0, 0.3), randf_range(0.03, 0.1)))
			_pattern.append(Vector2(1.0, randf_range(0.02, 0.15)))

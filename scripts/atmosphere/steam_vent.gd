class_name SteamVent
extends Node3D
## Steam or exhaust puffing from a pipe, grate or vent, with a hiss. Pulses
## on and off by default, like a pressure release.

## Direction the steam leaves in (local space).
@export var direction := Vector3.UP
@export var strength := 1.0
## Seconds on, then off; set `pulse` to false for a steady leak.
@export var pulse := true
@export var on_time := Vector2(2.0, 5.0)
@export var off_time := Vector2(1.5, 6.0)
@export var color := Color(0.62, 0.61, 0.58, 0.2)

var _particles: CPUParticles3D
var _hiss: AudioStreamPlayer3D
var _timer: Timer
var _on := true


func _ready() -> void:
	_particles = CPUParticles3D.new()
	_particles.name = "Steam"
	_particles.amount = int(40 * strength)
	_particles.lifetime = 2.6
	if not pulse:
		_particles.preprocess = 2.6  # A steady leak has been going a while.
	_particles.randomness = 0.5
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = 0.08
	_particles.direction = direction.normalized()
	_particles.spread = 12.0
	_particles.initial_velocity_min = 1.6 * strength
	_particles.initial_velocity_max = 2.6 * strength
	_particles.damping_min = 1.2
	_particles.damping_max = 1.8
	_particles.gravity = Vector3(0.0, 0.35, 0.0)  # Warm steam rises.
	_particles.angular_velocity_min = -40.0
	_particles.angular_velocity_max = 40.0
	_particles.angle_max = 360.0
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(1.0, 1.0))
	_particles.scale_amount_curve = grow
	_particles.scale_amount_min = 1.0 * strength
	_particles.scale_amount_max = 1.6 * strength
	_particles.color_ramp = AtmosphereFx.fade_ramp(color, 0.08, 0.35)
	_particles.mesh = AtmosphereFx.quad(1.4, AtmosphereFx.particle_material(AtmosphereFx.soft_dot()))
	_particles.local_coords = false
	add_child(_particles)

	_hiss = AudioStreamPlayer3D.new()
	_hiss.name = "Hiss"
	_hiss.stream = AmbientAudio.loop_stream("steam_hiss")
	_hiss.bus = &"Ambience"
	_hiss.volume_db = -8.0 + linear_to_db(strength)
	_hiss.unit_size = 3.0
	_hiss.max_distance = 30.0
	_hiss.pitch_scale = randf_range(0.85, 1.15)
	add_child(_hiss)

	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_toggle)
	add_child(_timer)
	_set_on(true)


func _toggle() -> void:
	_set_on(not _on)


func _set_on(on: bool) -> void:
	_on = on
	_particles.emitting = on
	if on:
		_hiss.play(randf() * 2.0)
	else:
		_hiss.stop()
	if pulse:
		var range_s := on_time if on else off_time
		_timer.start(randf_range(range_s.x, range_s.y))

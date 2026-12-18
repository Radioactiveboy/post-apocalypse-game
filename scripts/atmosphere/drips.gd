class_name Drips
extends Node3D
## Water (or worse) dripping from a leaky ceiling or pipe at this point:
## drops fall to whatever is below, splash and plink. The floor is found
## with a ray cast, so place it where the leak is.

## Seconds between drops.
@export var interval := Vector2(0.7, 2.6)
## Used when nothing is found below within this distance.
@export var max_fall := 30.0
@export var color := Color(0.55, 0.6, 0.58, 0.7)

const GRAVITY := 9.8

var _drop: MeshInstance3D
var _splash: CPUParticles3D
var _sound: AudioStreamPlayer3D
var _fall := -1.0
var _time := 0.0
var _falling := false
var _wait := 0.0


func _ready() -> void:
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.018
	drop_mesh.height = 0.07
	drop_mesh.radial_segments = 6
	drop_mesh.rings = 3
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.05
	material.metallic_specular = 1.0
	drop_mesh.material = material
	_drop = MeshInstance3D.new()
	_drop.mesh = drop_mesh
	_drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drop.visible = false
	add_child(_drop)

	_splash = CPUParticles3D.new()
	_splash.emitting = false
	_splash.one_shot = true
	_splash.explosiveness = 1.0
	_splash.amount = 8
	_splash.lifetime = 0.35
	_splash.direction = Vector3.UP
	_splash.spread = 60.0
	_splash.initial_velocity_min = 0.6
	_splash.initial_velocity_max = 1.4
	_splash.gravity = Vector3(0.0, -GRAVITY, 0.0)
	_splash.scale_amount_min = 0.5
	_splash.scale_amount_max = 1.0
	_splash.color_ramp = AtmosphereFx.fade_ramp(color, 0.0, 0.5)
	_splash.mesh = AtmosphereFx.quad(0.025, AtmosphereFx.particle_material(AtmosphereFx.soft_dot()))
	add_child(_splash)

	_sound = AudioStreamPlayer3D.new()
	var random := AudioStreamRandomizer.new()
	for i in 4:
		random.add_stream(-1, load(AmbientAudio.DIR + "drip_%d.ogg" % (i + 1)))
	random.random_pitch = 1.2
	_sound.stream = random
	_sound.volume_db = -6.0
	_sound.bus = &"Ambience"
	_sound.unit_size = 2.0
	_sound.max_distance = 18.0
	add_child(_sound)
	_wait = randf_range(0.0, interval.y)


func _physics_process(delta: float) -> void:
	if _fall < 0.0:
		_fall = _find_floor()
		_splash.position.y = -_fall
	if not _falling:
		_wait -= delta
		if _wait <= 0.0:
			_falling = true
			_time = 0.0
			_drop.visible = true
		return
	_time += delta
	var y := -0.5 * GRAVITY * _time * _time
	if -y >= _fall:
		_falling = false
		_drop.visible = false
		_wait = randf_range(interval.x, interval.y)
		_splash.restart()
		_sound.position.y = -_fall
		_sound.play()
		return
	_drop.position.y = y


func _find_floor() -> float:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * max_fall)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return max_fall
	return global_position.y - (hit.position as Vector3).y

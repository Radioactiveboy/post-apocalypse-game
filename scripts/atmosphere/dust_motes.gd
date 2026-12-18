class_name DustMotes
extends CPUParticles3D
## Specks of dust and grime hanging in the air of a box-shaped volume,
## drifting slowly. Most visible against lamps and light shafts.

## Half-size of the volume, in metres, centred on this node.
@export var extents := Vector3(8.0, 3.0, 8.0)
## Motes per cubic metre (capped so huge volumes stay cheap).
@export var density := 0.25
@export var tint := Color(0.85, 0.78, 0.66, 0.45)


func _ready() -> void:
	var volume := extents.x * extents.y * extents.z * 8.0
	amount = clampi(int(volume * density), 16, 600)
	lifetime = 14.0
	preprocess = lifetime
	randomness = 1.0
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = extents
	direction = Vector3.UP
	spread = 180.0
	gravity = Vector3(0.0, -0.008, 0.0)
	initial_velocity_min = 0.02
	initial_velocity_max = 0.12
	angular_velocity_min = -30.0
	angular_velocity_max = 30.0
	scale_amount_min = 0.4
	scale_amount_max = 1.3
	color_ramp = AtmosphereFx.fade_ramp(tint, 0.2, 0.8)
	mesh = AtmosphereFx.quad(0.03, AtmosphereFx.particle_material(AtmosphereFx.soft_dot()))
	emitting = true

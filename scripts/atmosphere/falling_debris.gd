class_name FallingDebris
extends CPUParticles3D
## Scraps of paper, ash and grime drifting and tumbling down through a tall
## space, like litter dropped from the floors above the atrium. Covers the
## whole volume from the start; flakes fade in and out mid-air.

## Half-size of the volume, in metres, centred on this node.
@export var extents := Vector3(15.0, 60.0, 15.0)
@export var count := 220
@export var fall_speed := Vector2(0.8, 2.2)
@export var tint := Color(0.5, 0.46, 0.4, 0.9)


func _ready() -> void:
	amount = count
	lifetime = 24.0
	preprocess = lifetime
	randomness = 1.0
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = extents
	direction = Vector3.DOWN
	spread = 25.0
	gravity = Vector3(0.0, -0.05, 0.0)
	initial_velocity_min = fall_speed.x
	initial_velocity_max = fall_speed.y
	# Flutter: spin plus a little sideways orbit.
	angular_velocity_min = -220.0
	angular_velocity_max = 220.0
	angle_min = 0.0
	angle_max = 360.0
	orbit_velocity_min = -0.02
	orbit_velocity_max = 0.02
	tangential_accel_min = -0.4
	tangential_accel_max = 0.4
	scale_amount_min = 0.5
	scale_amount_max = 1.6
	color_ramp = AtmosphereFx.fade_ramp(tint, 0.1, 0.85)
	var material := AtmosphereFx.particle_material(_scrap_texture())
	mesh = AtmosphereFx.quad(0.12, material)
	emitting = true


## A ragged greyish scrap, like torn paper or a flake of ash.
static func _scrap_texture() -> Texture2D:
	var size := 32
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 77
	noise.frequency = 0.15
	for y in size:
		for x in size:
			var d := Vector2(x - size * 0.5, (y - size * 0.5) * 1.4).length() / (size * 0.5)
			var edge := d + noise.get_noise_2d(x, y) * 0.45
			var shade := 0.75 + noise.get_noise_2d(x * 3.0, y * 3.0) * 0.25
			image.set_pixel(x, y, Color(shade, shade, shade * 0.95, 1.0 if edge < 0.75 else 0.0))
	return ImageTexture.create_from_image(image)

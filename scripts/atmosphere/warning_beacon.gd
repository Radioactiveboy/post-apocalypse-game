class_name WarningBeacon
extends Node3D
## A rotating hazard beacon: a small housing with a glowing dome and two
## spot beams sweeping round, for doors, lifts and machinery.

@export var color := Color(1.0, 0.45, 0.05)
## Turns per second.
@export var speed := 0.8
@export var energy := 6.0
@export var beam_range := 14.0

var _rotor: Node3D


func _ready() -> void:
	var housing := MeshInstance3D.new()
	var base := CylinderMesh.new()
	base.top_radius = 0.1
	base.bottom_radius = 0.12
	base.height = 0.08
	base.radial_segments = 12
	base.rings = 1
	var base_material := StandardMaterial3D.new()
	base_material.albedo_color = Color(0.12, 0.12, 0.12)
	base_material.roughness = 0.6
	base.material = base_material
	housing.mesh = base
	housing.position.y = 0.04
	add_child(housing)

	var dome := MeshInstance3D.new()
	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 0.09
	dome_mesh.height = 0.2
	dome_mesh.radial_segments = 12
	dome_mesh.rings = 6
	var dome_material := StandardMaterial3D.new()
	dome_material.albedo_color = color.darkened(0.3)
	dome_material.emission_enabled = true
	dome_material.emission = color
	dome_material.emission_energy_multiplier = 3.0
	dome_mesh.material = dome_material
	dome.mesh = dome_mesh
	dome.position.y = 0.12
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dome)

	_rotor = Node3D.new()
	_rotor.position.y = 0.12
	_rotor.rotation.y = randf() * TAU
	add_child(_rotor)
	for side in [0.0, PI]:
		var beam := SpotLight3D.new()
		beam.light_color = color
		beam.light_energy = energy
		beam.spot_range = beam_range
		beam.spot_angle = 22.0
		beam.spot_attenuation = 1.2
		beam.light_volumetric_fog_energy = 2.5
		beam.rotation = Vector3(deg_to_rad(-12.0), side, 0.0)
		_rotor.add_child(beam)

	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.light_energy = 0.6
	glow.omni_range = 2.5
	glow.position.y = 0.12
	add_child(glow)


func _process(delta: float) -> void:
	_rotor.rotate_y(TAU * speed * delta)

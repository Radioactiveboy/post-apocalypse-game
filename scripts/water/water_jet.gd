class_name WaterJet
extends Node3D
## A jet of water from one point to another, with spray where it lands: a
## burst pipe (WaterBurst) or Shimizu's hose (WaterWatch). Points are in the
## parent's space.

const WATER := Color(0.62, 0.78, 0.74, 0.2)

var _stream: MeshInstance3D
var _spray: CPUParticles3D
var _splash: CPUParticles3D
var _time := 0.0


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = WATER
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.1
	material.emission_enabled = true
	material.emission = Color(0.08, 0.13, 0.13)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cone := CylinderMesh.new()
	cone.top_radius = 0.13
	cone.bottom_radius = 0.035
	cone.height = 1.0
	cone.cap_top = false
	cone.material = material
	_stream = MeshInstance3D.new()
	_stream.mesh = cone
	_stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stream)
	_spray = _drops(material, 40, 0.5)
	_splash = _drops(material, 50, 0.45)
	_splash.spread = 75.0
	_splash.initial_velocity_min = 1.2
	_splash.initial_velocity_max = 3.2
	_splash.direction = Vector3.UP


func _drops(material: Material, amount: int, life: float) -> CPUParticles3D:
	var drops := CPUParticles3D.new()
	var bead := SphereMesh.new()
	bead.radius = 0.022
	bead.height = 0.06
	bead.radial_segments = 6
	bead.rings = 3
	bead.material = material
	drops.mesh = bead
	drops.amount = amount
	drops.lifetime = life
	drops.gravity = Vector3(0.0, -9.0, 0.0)
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drops)
	return drops


func aim(from: Vector3, to: Vector3) -> void:
	var way := to - from
	var length := way.length()
	if length < 0.05:
		return
	var up := way / length
	var side := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.FORWARD).normalized()
	_stream.transform = Transform3D(Basis(side, up * length, side.cross(up)), (from + to) / 2.0)
	_spray.position = from
	_spray.direction = up
	_spray.spread = 9.0
	_spray.initial_velocity_min = length * 1.6
	_spray.initial_velocity_max = length * 2.4
	_splash.position = to


func _process(delta: float) -> void:
	_time += delta
	var swell := 1.0 + 0.12 * sin(_time * 47.0) + 0.08 * sin(_time * 31.0)
	(_stream.mesh as CylinderMesh).top_radius = 0.13 * swell

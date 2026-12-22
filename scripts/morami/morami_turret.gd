class_name MoramiTurret
extends Node3D
## A shock turret under the pharmacy's ceiling: a white dome with a black
## eye that follows whoever's in the shop. The shop decides when it fires
## (MoramiPharmacy). The node sits on the ceiling, hanging down.

const BOLT_TIME := 0.14

var _head: Node3D
var _muzzle: Node3D
var _eye: MeshInstance3D
var _light: OmniLight3D
var _bolt: MeshInstance3D
var _bolt_left := 0.0
var _sound: AudioStreamPlayer3D
var _alert := false


func _ready() -> void:
	var mount := MeshBatch.new()
	mount.cylinder(MoramiKit.porcelain(), 0.2, 0.06, _at(0.0, -0.03, 0.0), true, false, 24)
	mount.cylinder(MoramiKit.gold(), 0.205, 0.012, _at(0.0, -0.065, 0.0), true, false, 24)
	mount.cylinder(MoramiKit.lacquer(), 0.06, 0.12, _at(0.0, -0.12, 0.0), true, false, 16)
	mount.build(self, "Mount", false)
	_head = Node3D.new()
	_head.position.y = -0.24
	add_child(_head)
	var shell := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.24
	ball.radial_segments = 24
	ball.rings = 12
	ball.material = MoramiKit.porcelain()
	shell.mesh = ball
	_head.add_child(shell)
	# It looks along its -Z: twin prongs under a dark lens.
	var gun := MeshBatch.new()
	gun.cylinder(MoramiKit.lacquer(), 0.066, 0.06, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.0, -0.105)), true, false, 20)
	for side: float in [-1.0, 1.0]:
		gun.box(MoramiKit.chrome(), Vector3(0.016, 0.02, 0.2), _at(side * 0.04, -0.075, -0.17), false)
	gun.build(_head, "Gun", false)
	_eye = MeshInstance3D.new()
	var lens := SphereMesh.new()
	lens.radius = 0.026
	lens.height = 0.052
	lens.radial_segments = 12
	lens.rings = 6
	_eye.mesh = lens
	_eye.position.z = -0.13
	_eye.material_override = MoramiKit.jade(4.0)
	_head.add_child(_eye)
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0.0, -0.075, -0.28)
	_head.add_child(_muzzle)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.6, 0.85, 1.0)
	_light.omni_range = 5.0
	_light.visible = false
	_muzzle.add_child(_light)
	_bolt = MeshInstance3D.new()
	var beam := BoxMesh.new()
	beam.size = Vector3(0.02, 0.02, 1.0)
	beam.material = MegablockKit.glow(Color(0.6, 0.88, 1.0), 9.0)
	_bolt.mesh = beam
	_bolt.visible = false
	_bolt.top_level = true
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)
	_sound = WorldSounds.emitter(self, -3.0, -0.2, 20.0)
	_sound.stream = ShockSounds.zap()


## Red eye: it's thinking about it.
func set_alert(on: bool) -> void:
	if on == _alert:
		return
	_alert = on
	_eye.material_override = MegablockKit.glow(MoramiKit.WARN, 5.0) if on else MoramiKit.jade(4.0)


## Follows `point`, or with Vector3.INF sweeps the room.
func track(point: Vector3, delta: float) -> void:
	var wanted: Basis
	if point == Vector3.INF:
		var sweep := sin(Time.get_ticks_msec() / 1000.0 * 0.5 + position.x) * 1.1
		wanted = Basis.from_euler(Vector3(-0.45, sweep, 0.0))
	else:
		var to := global_basis.inverse() * (point - _head.global_position)
		if to.length_squared() < 0.01 or absf(to.normalized().y) > 0.995:
			return
		wanted = Basis.looking_at(to)
	_head.basis = _head.basis.orthonormalized().slerp(wanted, 1.0 - exp(-delta * (7.0 if _alert else 3.0)))


func fire(at: Vector3) -> void:
	var from := _muzzle.global_position
	_bolt.global_transform = Transform3D(Basis.looking_at(at - from).scaled_local(Vector3(1.0, 1.0, from.distance_to(at))), (from + at) / 2.0)
	_bolt.visible = true
	_light.visible = true
	_bolt_left = BOLT_TIME
	_sound.play()


func _process(delta: float) -> void:
	if _bolt_left <= 0.0:
		return
	_bolt_left -= delta
	_light.light_energy = randf_range(1.0, 5.0)
	_bolt.visible = _bolt_left > 0.0 and randf() < 0.8
	_light.visible = _bolt_left > 0.0


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

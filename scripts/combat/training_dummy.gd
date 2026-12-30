class_name TrainingDummy
extends StaticBody3D
## A stuffed sack on a sprung post, set in a tyre of concrete, to practise
## punches on. It rocks away from each hit and shows the damage; knocked out,
## it keels over, then springs back up with full health.
##
## Fists hits anything with take_hit(damage, attacker, direction).

const MAX_HEALTH := 100.0
const DOWN_TIME := 3.5
## Spring that pulls the sack back upright (per second squared) and its damping.
const STIFFNESS := 70.0
const DAMPING := 5.0
## How hard a 10-damage punch rocks it, in radians per second.
const KNOCK := 2.6
const MAX_LEAN := 0.5
const KNOCKED_OUT_LEAN := 1.35

var health := MAX_HEALTH

var _swing: Node3D
## The sack's lean as a horizontal vector: which way its top points, and how
## far over it is (radians).
var _lean := Vector2.ZERO
var _lean_velocity := Vector2.ZERO
var _rest_lean := Vector2.ZERO
var _down_left := 0.0


func _ready() -> void:
	_build()


## For HitZones: the sack has a head and a belly, and nothing else to hit.
func zone_at(at: Vector3) -> String:
	return HitZones.HEAD if at.y - global_position.y > 1.6 else HitZones.CHEST


func take_hit(damage: float, _attacker: Node3D, direction: Vector3) -> void:
	var push := Vector2(direction.x, direction.z).normalized()
	_lean_velocity += push * KNOCK * minf(damage / 10.0, Thug.MAX_SHOVE)
	if _down_left > 0.0:
		return
	health = maxf(health - damage, 0.0)
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	if health <= 0.0:
		_down_left = DOWN_TIME
		_rest_lean = push * KNOCKED_OUT_LEAN
		CombatText.popup(self, "KO", Color(1.0, 0.3, 0.2), 1.5)


func _physics_process(delta: float) -> void:
	if _down_left > 0.0:
		_down_left -= delta
		if _down_left <= 0.0:
			_rest_lean = Vector2.ZERO
			health = MAX_HEALTH
	_lean_velocity += (_rest_lean - _lean) * STIFFNESS * delta
	_lean_velocity *= exp(-DAMPING * delta)
	_lean += _lean_velocity * delta
	var limit := KNOCKED_OUT_LEAN if _down_left > 0.0 else MAX_LEAN
	if _lean.length() > limit:
		_lean = _lean.normalized() * limit
		_lean_velocity *= 0.3
	var angle := _lean.length()
	if angle < 0.0001:
		_swing.basis = Basis.IDENTITY
	else:
		var top := Vector3(_lean.x, 0.0, _lean.y) / angle
		# Turn into the dummy's own frame, then tip the top towards `top`.
		var local_top := global_basis.inverse() * top
		_swing.basis = Basis(Vector3.UP.cross(local_top).normalized(), angle)


func _build() -> void:
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.3
	shape.height = 1.75
	collision.shape = shape
	collision.position.y = shape.height / 2.0
	add_child(collision)

	var burlap := MegablockKit.flat(Color(0.42, 0.33, 0.22), 1.0)
	var rope := MegablockKit.flat(Color(0.16, 0.13, 0.1), 1.0)
	var rubber := MegablockKit.flat(Color(0.05, 0.05, 0.05), 0.8)
	var concrete := MegablockKit.concrete()
	var paint := MegablockKit.flat(Color(0.6, 0.08, 0.05), 0.9)

	# Base: an old tyre filled with concrete.
	var tyre := TorusMesh.new()
	tyre.inner_radius = 0.2
	tyre.outer_radius = 0.36
	_add_mesh(self, tyre, rubber, Vector3(0.0, 0.08, 0.0))
	var fill := CylinderMesh.new()
	fill.top_radius = 0.24
	fill.bottom_radius = 0.24
	fill.height = 0.14
	_add_mesh(self, fill, concrete, Vector3(0.0, 0.08, 0.0))

	# Everything above the tyre rocks on a stiff spring at its top.
	_swing = Node3D.new()
	_swing.name = "Swing"
	_swing.position.y = 0.15
	add_child(_swing)
	var spring := CylinderMesh.new()
	spring.top_radius = 0.06
	spring.bottom_radius = 0.06
	spring.height = 0.2
	_add_mesh(_swing, spring, MegablockKit.rusted_metal(), Vector3(0.0, 0.1, 0.0))
	var post := CylinderMesh.new()
	post.top_radius = 0.04
	post.bottom_radius = 0.045
	post.height = 0.6
	_add_mesh(_swing, post, MegablockKit.rusted_metal(), Vector3(0.0, 0.45, 0.0))

	# The sack: a stuffed torso tied with rope, a head, and a bar for arms.
	var torso := CapsuleMesh.new()
	torso.radius = 0.24
	torso.height = 0.85
	_add_mesh(_swing, torso, burlap, Vector3(0.0, 1.05, 0.0), Vector3(1.0, 1.0, 0.8))
	for y: float in [0.82, 1.3]:
		var band := TorusMesh.new()
		band.inner_radius = 0.235
		band.outer_radius = 0.26
		_add_mesh(_swing, band, rope, Vector3(0.0, y, 0.0), Vector3(1.0, 0.6, 0.8))
	var arms := CylinderMesh.new()
	arms.top_radius = 0.045
	arms.bottom_radius = 0.045
	arms.height = 0.9
	var arms_mesh := _add_mesh(_swing, arms, burlap, Vector3(0.0, 1.28, 0.0))
	arms_mesh.rotation.z = PI / 2.0
	var head := SphereMesh.new()
	head.radius = 0.14
	head.height = 0.3
	_add_mesh(_swing, head, burlap, Vector3(0.0, 1.62, 0.0))
	# A crude target daubed on the chest, facing +Z.
	var target := CylinderMesh.new()
	target.top_radius = 0.09
	target.bottom_radius = 0.09
	target.height = 0.01
	var mark := _add_mesh(_swing, target, paint, Vector3(0.0, 1.1, 0.19))
	mark.rotation.x = PI / 2.0


func _add_mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, scale_by := Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	instance.scale = scale_by
	parent.add_child(instance)
	return instance

class_name HeavyBag
extends Node3D
## A heavy bag on a chain, its origin where the chain's hung from. It swings
## when it's knocked.

const CHAIN := 0.75
const LONG := 1.15
const RADIUS := 0.185
const SPRING := 9.5
const DAMPING := 0.9
const FURTHEST := 0.34

var _lean := Vector2.ZERO
var _speed := Vector2.ZERO
var _swinging: Node3D
var _thud: AudioStreamPlayer3D


static func hang(parent: Node3D, at: Vector3, color: Color) -> HeavyBag:
	var bag := HeavyBag.new()
	bag.name = "HeavyBag"
	bag.position = at
	parent.add_child(bag, true)
	bag._build(color)
	return bag


func _build(color: Color) -> void:
	_swinging = Node3D.new()
	add_child(_swinging)
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	var top := -CHAIN
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		batch.rod(iron, 0.008, Vector3(0.0, top + 0.32, 0.0), Vector3(cos(a) * RADIUS * 0.9, top, sin(a) * RADIUS * 0.9))
	for k in 5:
		batch.box(iron, Vector3(0.035, 0.09, 0.012), Transform3D(Basis(Vector3.UP, PI / 2.0 * (k % 2)), Vector3(0.0, -0.05 - k * 0.085, 0.0)), false)
	# Staves of leather, so it takes the colour and isn't quite round.
	var sides := 12
	for k in sides:
		var a := TAU * k / sides
		var out := Basis(Vector3.UP, -a + PI / 2.0)
		batch.box(GymFinish.worn(), Vector3(TAU * RADIUS / sides + 0.012, LONG, 0.03), Transform3D(out, Vector3(cos(a), 0.0, sin(a)) * (RADIUS - 0.015) + Vector3.UP * (top - LONG / 2.0)), false, color)
	batch.cylinder(GymFinish.rubber(), RADIUS - 0.01, LONG + 0.01, Transform3D(Basis.IDENTITY, Vector3(0.0, top - LONG / 2.0, 0.0)), true)
	# Held together with tape.
	for y: float in [0.3, 0.36, 0.74]:
		batch.cylinder(MegablockKit.flat(Color(0.3, 0.3, 0.31), 0.45), RADIUS + 0.008, 0.055, Transform3D(Basis(Vector3.BACK, 0.05 * sin(y * 40.0)), Vector3(0.0, top - LONG * y, 0.0)), false)
	batch.build(_swinging, "Bag")
	_thud = AudioStreamPlayer3D.new()
	_thud.stream = CombatSounds.hit(true)
	_thud.pitch_scale = 0.72
	_thud.volume_db = -8.0
	_thud.unit_size = 3.0
	_thud.max_distance = 24.0
	_thud.bus = &"SFX"
	_thud.position.y = top - LONG / 2.0
	add_child(_thud)


## A blow going `way` (in the world), 1 for an ordinary one.
func knock(way: Vector3, force: float) -> void:
	var local := (global_basis.inverse() * way).normalized()
	_speed += Vector2(local.x, local.z) * force * 0.75
	_thud.play()


## The point on it facing `toward` (level, in the world) at height `y`.
func skin(toward: Vector3, y: float) -> Vector3:
	var down := global_position.y - y
	var lean := global_basis * Vector3(_lean.x, 0.0, _lean.y) * down
	return Vector3(global_position.x, y, global_position.z) + lean + toward * RADIUS


func _physics_process(delta: float) -> void:
	_speed += (-_lean * SPRING - _speed * DAMPING) * delta
	_lean = (_lean + _speed * delta).limit_length(FURTHEST)
	_swinging.basis = Basis(Vector3.BACK, _lean.x) * Basis(Vector3.RIGHT, -_lean.y)

class_name GunFx
extends Node3D
## What a shot looks like: a flash at the muzzle, a streak through the air
## and a puff off whatever it lands on, with a hole left behind in walls.
## One of these is made with each Gun and reused for every shot.

const TRACERS := 10
const TRACER_SPEED := 130.0
const TRACER_LENGTH := 1.6
const HOLES := 32
const FLASH_TIME := 0.05
const FIRE := Color(1.0, 0.72, 0.32)

var _tracers: Array[MeshInstance3D] = []
## Each tracer's [from, to, metres flown], or empty when it's spare.
var _flights: Array[Array] = []
var _next_tracer := 0
var _holes: Array[MeshInstance3D] = []
var _next_hole := 0
var _puffs: Array[CPUParticles3D] = []
var _next_puff := 0
var _flash: MeshInstance3D
var _light: OmniLight3D
var _flash_left := 0.0
var _muzzle: Callable


func _ready() -> void:
	top_level = true
	var streak := BoxMesh.new()
	streak.size = Vector3(0.012, 0.012, TRACER_LENGTH)
	streak.material = MegablockKit.glow(Color(1.0, 0.8, 0.45), 3.0)
	for i in TRACERS:
		_tracers.append(_piece(streak))
		_flights.append([])
	var hole := CylinderMesh.new()
	hole.top_radius = 0.018
	hole.bottom_radius = 0.026
	hole.height = 0.004
	hole.radial_segments = 7
	hole.rings = 1
	hole.material = MegablockKit.flat(Color(0.025, 0.024, 0.022), 0.95)
	for i in HOLES:
		_holes.append(_piece(hole))
	for i in 4:
		_puffs.append(_puff())
	_flash = _piece(_star())
	_light = OmniLight3D.new()
	_light.light_color = FIRE
	_light.omni_range = 7.0
	_light.light_energy = 2.6
	_light.light_specular = 0.2
	_light.visible = false
	add_child(_light)


## A flash at the muzzle, pointing down the barrel. It stays with the barrel
## as that kicks: `muzzle` says where it is.
func flash(muzzle: Callable, along: Vector3, size: float) -> void:
	_flash_left = FLASH_TIME
	_flash.visible = true
	_flash.global_basis = (_upright(along) * Basis(Vector3.UP, randf() * TAU)).scaled(Vector3.ONE * size * randf_range(0.8, 1.2))
	_muzzle = muzzle
	_flash.global_position = muzzle.call()
	_light.visible = true
	_light.global_position = _flash.global_position + along * 0.35


func tracer(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) < 1.0:
		return
	_flights[_next_tracer] = [from, to, 0.0]
	_next_tracer = (_next_tracer + 1) % TRACERS


## Dust, and with `hole` a mark left on whatever it is.
func impact(at: Vector3, normal: Vector3, hole: bool) -> void:
	var puff := _puffs[_next_puff]
	_next_puff = (_next_puff + 1) % _puffs.size()
	puff.global_transform = Transform3D(_upright(normal), at)
	puff.color = Color(0.5, 0.47, 0.42) if hole else Color(0.4, 0.05, 0.04)
	puff.restart()
	if not hole:
		return
	var mark := _holes[_next_hole]
	_next_hole = (_next_hole + 1) % HOLES
	mark.global_transform = Transform3D(_upright(normal), at)
	mark.visible = true


func _process(delta: float) -> void:
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			_flash.visible = false
			_light.visible = false
		else:
			_flash.global_position = _muzzle.call()
	for i in TRACERS:
		var flight := _flights[i]
		_tracers[i].visible = not flight.is_empty()
		if flight.is_empty():
			continue
		var from: Vector3 = flight[0]
		var way: Vector3 = (flight[1] as Vector3) - from
		var along := minf(float(flight[2]) + TRACER_LENGTH / 2.0, way.length() - 0.3)
		_tracers[i].global_transform = Transform3D(_ahead(way), from + way.normalized() * along)
		flight[2] = float(flight[2]) + TRACER_SPEED * delta
		if float(flight[2]) > way.length():
			_flights[i] = []


## A tongue of fire down +Y and a ring of shorter ones leaning out round it.
func _star() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tongue(tool, Vector3.UP * 0.26, 0.026)
	for i in 5:
		var round_it := Vector2.from_angle(TAU * i / 5.0)
		_tongue(tool, Vector3(round_it.x * 0.09, 0.075, round_it.y * 0.09), 0.013)
	var mesh := tool.commit()
	mesh.surface_set_material(0, MegablockKit.glow(FIRE, 4.0))
	return mesh


## A long thin diamond from the origin to `tip`.
static func _tongue(tool: SurfaceTool, tip: Vector3, width: float) -> void:
	var frame := _upright(tip)
	var belly := tip * 0.3
	for i in 4:
		var a := belly + frame * (Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 4.0) * width)
		var b := belly + frame * (Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + 1) / 4.0) * width)
		for point: Vector3 in [Vector3.ZERO, a, b, a, tip, b]:
			tool.set_normal(tip.normalized())
			tool.add_vertex(point)


func _piece(mesh: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.visible = false
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


func _puff() -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.amount = 14
	puff.lifetime = 0.4
	puff.explosiveness = 0.95
	puff.direction = Vector3.UP
	puff.spread = 38.0
	puff.initial_velocity_min = 0.8
	puff.initial_velocity_max = 3.4
	puff.gravity = Vector3(0.0, -7.0, 0.0)
	puff.local_coords = false
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.4
	var grit := BoxMesh.new()
	grit.size = Vector3.ONE * 0.016
	var dust := StandardMaterial3D.new()
	dust.vertex_color_use_as_albedo = true
	dust.roughness = 1.0
	grit.material = dust
	puff.mesh = grit
	add_child(puff)
	return puff


## +Y along `way`.
static func _upright(way: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().y > -0.999 else Basis(Vector3.RIGHT, PI)


## Z along `way`.
static func _ahead(way: Vector3) -> Basis:
	return Basis.looking_at(way, Vector3.RIGHT if absf(way.normalized().y) > 0.99 else Vector3.UP)

class_name StripCurtain
extends Node3D
## A doorway hung with strips of heavy plastic, like a cold store's. They
## part round whoever's walking through and swing for a bit afterwards
## (strip_curtain.gdshader does the bending). Nothing solid: it's a way in.
##
## Hangs along local X from its origin, the middle of the rail; Z leads
## through it.

const SHADER := preload("res://shaders/strip_curtain.gdshader")
const STRIP := 0.21
const SPACING := 0.155
const ROWS := 9
## Further off than this (m) nobody's near enough to move it.
const NEAR := 2.5
const FADE := 7.0
const SPRING := 26.0
const DAMPING := 2.6

var _material: ShaderMaterial
var _player: Node3D
var _walker: Node3D
var _last := Vector3.ZERO
var _count := 0.0
var _push := 0.0
var _swing := 0.0
var _speed := 0.0


static func hang(parent: Node3D, at: Vector3, rot_y: float, width: float, drop: float, rng_seed: int) -> StripCurtain:
	var curtain := StripCurtain.new()
	curtain.name = "Curtain"
	curtain.position = at
	curtain.rotation.y = rot_y
	parent.add_child(curtain, true)
	curtain._build(width, drop, rng_seed)
	return curtain


func _build(width: float, drop: float, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strips := roundi((width - STRIP) / SPACING) + 1
	for n in strips:
		var x := lerpf(-width / 2.0 + STRIP / 2.0, width / 2.0 - STRIP / 2.0, float(n) / (strips - 1))
		# One or two have been torn short.
		var long := drop * (rng.randf_range(0.45, 0.75) if rng.randf() < 0.12 else rng.randf_range(0.96, 1.0))
		_strip(st, Vector3(x, 0.0, 0.014 * (1.0 if n % 2 == 0 else -1.0)), long, rng.randf())
	st.generate_normals()
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	var mesh := st.commit()
	mesh.surface_set_material(0, _material)
	var strips_mesh := MeshInstance3D.new()
	strips_mesh.name = "Strips"
	strips_mesh.mesh = mesh
	strips_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They swing out of the mesh's own bounds.
	strips_mesh.extra_cull_margin = 0.6
	add_child(strips_mesh)


static func _strip(st: SurfaceTool, top: Vector3, long: float, own: float) -> void:
	for row in ROWS:
		var corners: Array[Vector2] = []
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			corners.append(Vector2(corner.x, (row + corner.y) / ROWS))
		for uv in corners:
			st.set_uv(uv)
			st.set_uv2(Vector2(top.x, own))
			st.add_vertex(top + Vector3((uv.x - 0.5) * STRIP, -uv.y * long, 0.0))


func _ready() -> void:
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D


func _process(delta: float) -> void:
	if _player == null or _material == null:
		return
	var walker := _nearest()
	var at := to_local(walker.global_position)
	if walker != _walker:
		_walker = walker
		_last = at
	var close := Vector2(at.x, at.z).length() < NEAR and absf(at.y) < 3.5
	if not close and _count < 0.01 and absf(_swing) < 0.002 and absf(_speed) < 0.01:
		_last = at
		return
	var step := minf(delta, 0.05)
	_count = move_toward(_count, 1.0 if close else 0.0, step * FADE)
	var pace := clampf((at.z - _last.z) / maxf(delta, 0.001), -4.0, 4.0) if close else 0.0
	_last = at
	# In the doorway: they're carried along, and let go to swing back.
	var inside := exp(-at.z * at.z / 0.3) if absf(at.x) < 1.2 else 0.0
	_push = lerpf(_push, clampf(pace * 0.5, -1.0, 1.0), 1.0 - exp(-10.0 * step))
	_speed += (pace * inside * 1.6 - _swing * SPRING - _speed * DAMPING) * step
	_swing = clampf(_swing + _speed * step, -0.4, 0.4)
	_material.set_shader_parameter("walker", Vector4(at.x, at.y, at.z, _count))
	_material.set_shader_parameter("push", _push)
	_material.set_shader_parameter("swing", _swing)


## Whoever's nearest the doorway: the player or one of the cooks.
func _nearest() -> Node3D:
	var best := _player
	var near := _player.global_position.distance_squared_to(global_position)
	for hand: Node3D in get_tree().get_nodes_in_group(KingsHand.GROUP):
		var distance := hand.global_position.distance_squared_to(global_position)
		if distance < near and hand.visible:
			best = hand
			near = distance
	return best


## How far the hems are out of true, for checks.
func swing() -> float:
	return _swing

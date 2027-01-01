class_name BloodFx
extends Node3D
## Blood that's left the body: the spray off a blow, splashes on the floor and
## on the wall behind, drips after somebody badly hurt, and a pool that spreads
## under a body. Wounds calls these. Each place (the parent of whoever's
## bleeding) has one, made the first time, and it goes when the place does.

const NODE_NAME := "BloodFx"
const SPLASHES := "res://assets/characters/wounds/floor_blood.png"
## Which corner of that picture.
const DRIP := 0
const SPOTS := 1
const THROWN := 2
const POOL := 3
## Stains kept at once in one place; after that the oldest goes.
const MOST := 40
## Seconds a stain stays wet, and stays at all.
const WET_TIME := 35.0
const STAY_TIME := 240.0
const SHRINK_TIME := 3.0
const POOL_TIME := 14.0
## How far behind somebody a wall catches it (m).
const WALL_REACH := 1.7
## The level's own layer, not people.
const GROUND := 1

static var _meshes: Array[ArrayMesh] = []
static var _wet: StandardMaterial3D
static var _dry: StandardMaterial3D

## {"node", "age", "size", "grows" (s)}, oldest first.
var _stains: Array[Dictionary] = []
var _sprays: Array[CPUParticles3D] = []
var _next_spray := 0
var _laid := 0


static func _at(who: Node3D) -> BloodFx:
	var place := who.get_parent()
	var fx := place.get_node_or_null(NODE_NAME) as BloodFx
	if fx == null:
		fx = BloodFx.new()
		fx.name = NODE_NAME
		place.add_child(fx)
		fx.global_transform = Transform3D.IDENTITY
	return fx


## A blow at `at`, going `way`: drops fly, and land. `amount` is 0 to 1.
static func spray(who: Node3D, at: Vector3, way: Vector3, amount: float) -> void:
	var fx := _at(who)
	fx._fly(at, way, amount)
	var flat := Vector3(way.x, 0.0, way.z).normalized()
	var turn := atan2(-flat.x, -flat.z)
	if randf() < 0.35 + amount * 0.6:
		fx._land(at + flat * randf_range(0.25, 0.7), SPOTS if randf() < 0.5 else THROWN, 0.3 + amount * 0.55, turn)
	if amount > 0.55:
		var wall := fx._ray(at, at + (flat + Vector3.DOWN * 0.1) * WALL_REACH)
		if not wall.is_empty() and absf((wall["normal"] as Vector3).y) < 0.5:
			fx._stain(wall["position"], wall["normal"], SPOTS, 0.35 + amount * 0.45, randf() * TAU)


static func drip(who: Node3D, at: Vector3) -> void:
	_at(who)._land(at, DRIP, randf_range(0.09, 0.17), randf() * TAU)


## A pool spreading to `size` metres across under `at`; `there` already if it's
## had time to.
static func pool(who: Node3D, at: Vector3, size: float, there := false) -> void:
	_at(who)._land(at, POOL, size, randf() * TAU, 0.0 if there else POOL_TIME)


func _process(delta: float) -> void:
	for i in range(_stains.size() - 1, -1, -1):
		var stain := _stains[i]
		var node: MeshInstance3D = stain["node"]
		var age: float = stain["age"] + delta
		if age >= WET_TIME and stain["age"] < WET_TIME:
			node.material_override = _dry
		stain["age"] = age
		var share := 1.0
		if stain["grows"] > 0.0 and age < stain["grows"]:
			share = lerpf(0.15, 1.0, sqrt(age / float(stain["grows"])))
		elif age > STAY_TIME:
			share = 1.0 - (age - STAY_TIME) / SHRINK_TIME
			if share <= 0.0:
				node.queue_free()
				_stains.remove_at(i)
				continue
		elif stain["still"]:
			continue
		stain["still"] = share == 1.0
		node.scale = Vector3.ONE * float(stain["size"]) * share


func _land(from: Vector3, kind: int, size: float, turn: float, grows := 0.0) -> void:
	var floor_hit := _ray(from + Vector3.UP * 0.1, from + Vector3.DOWN * 2.6)
	if not floor_hit.is_empty() and (floor_hit["normal"] as Vector3).y > 0.7:
		_stain(floor_hit["position"], floor_hit["normal"], kind, size, turn, grows)


func _stain(at: Vector3, normal: Vector3, kind: int, size: float, turn: float, grows := 0.0) -> void:
	_make_kit()
	if _stains.size() >= MOST:
		(_stains.pop_front()["node"] as Node).queue_free()
	var node := MeshInstance3D.new()
	node.mesh = _meshes[kind]
	node.material_override = _wet
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 35.0
	add_child(node)
	# Each a hair above the last, so two that cross don't flicker.
	_laid = (_laid + 1) % 24
	var up := Basis(Quaternion(Vector3.UP, normal)) if normal.y > -0.99 else Basis(Vector3.RIGHT, PI)
	node.global_transform = Transform3D(up * Basis(Vector3.UP, turn), at + normal * (0.009 + _laid * 0.0003))
	node.scale = Vector3.ONE * size * (0.15 if grows > 0.0 else 1.0)
	_stains.append({"node": node, "age": 0.0, "size": size, "grows": grows, "still": false})


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, GROUND)
	query.exclude = _people()
	return get_world_3d().direct_space_state.intersect_ray(query)


## The player's on the level's layer too, and so are some townsfolk.
func _people() -> Array[RID]:
	var rids: Array[RID] = []
	for group: String in ["player", "npcs"]:
		for node in get_tree().get_nodes_in_group(group):
			if node is CollisionObject3D:
				rids.append((node as CollisionObject3D).get_rid())
	return rids


# --- What it's made of ------------------------------------------------------------------

func _fly(at: Vector3, way: Vector3, amount: float) -> void:
	if _sprays.size() < 3:
		_sprays.append(_make_spray())
	var drops := _sprays[_next_spray % _sprays.size()]
	_next_spray += 1
	drops.global_position = at
	drops.direction = (way + Vector3.UP * 0.35).normalized()
	drops.amount = roundi(lerpf(8.0, 30.0, amount))
	drops.initial_velocity_max = lerpf(1.6, 4.2, amount)
	drops.restart()


func _make_spray() -> CPUParticles3D:
	var drops := CPUParticles3D.new()
	drops.emitting = false
	drops.one_shot = true
	drops.lifetime = 0.55
	drops.explosiveness = 0.96
	drops.spread = 34.0
	drops.initial_velocity_min = 0.5
	drops.gravity = Vector3(0.0, -9.0, 0.0)
	drops.local_coords = false
	drops.scale_amount_min = 0.3
	drops.scale_amount_max = 1.3
	drops.particle_flag_align_y = true
	drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bead := SphereMesh.new()
	bead.radius = 0.006
	bead.height = 0.026
	bead.radial_segments = 5
	bead.rings = 3
	var blood := StandardMaterial3D.new()
	blood.albedo_color = Color(0.25, 0.004, 0.006)
	blood.roughness = 0.2
	bead.material = blood
	drops.mesh = bead
	add_child(drops)
	return drops


## A square metre lying flat for each corner of the picture, and the two ways
## blood looks.
static func _make_kit() -> void:
	if not _meshes.is_empty():
		return
	for corner in 4:
		var from := Vector2(corner % 2, corner / 2) * 0.5
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0.0, -0.5), Vector3(0.5, 0.0, -0.5), Vector3(0.5, 0.0, 0.5), Vector3(-0.5, 0.0, 0.5)])
		arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
		arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([from, from + Vector2(0.5, 0.0), from + Vector2(0.5, 0.5), from + Vector2(0.0, 0.5)])
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_meshes.append(mesh)
	_wet = StandardMaterial3D.new()
	_wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wet.albedo_texture = load(SPLASHES)
	_wet.albedo_color = Color(0.24, 0.004, 0.006, 0.94)
	_wet.roughness = 0.2
	_wet.render_priority = GrimeMaterials.DECAL_TOP
	_dry = _wet.duplicate()
	_dry.albedo_color = Color(0.1, 0.016, 0.01, 0.88)
	_dry.roughness = 0.75

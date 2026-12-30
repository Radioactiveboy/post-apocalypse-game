class_name LooseCloth
extends SkeletonModifier3D
## Makes the loose parts of what somebody wears hang, lag and swing: the skirt
## of a robe, an apron, the hem of a shirt, the ends of a scarf, a satchel, long
## hair. PIECES says which parts of which things are loose.
##
## apply() gives a mesh a grid of extra bones over its loose part and shares its
## vertices out between them and the body bones it already followed. Each extra
## bone is a point on a spring: it wants to be where the body would carry it,
## and arrives late. It can't go into the body or through a leg, or stretch, and
## it hangs down when they bend over. Nothing's added to materials or shaders, so
## tints, prints, wounds and both renderers work as they do on everything else.
##
## Only people near the camera have moving clothes (WAKE and MOST); on everybody
## else the extra bones just follow the body. CharacterModel looks after that,
## and has one of these for each character that needs it.

## Each loose part:
##   "top", "low": the heights it's loose between (rest pose, metres). It's held
##       at the top and freer all the way down.
##   "rows": how many rows of points down it.
##   "round": that many points round "middle" (x, z), or "x": where across the
##       front they are ("out" for somewhere else than the front).
##   "box": only what's in here. "over": only cloth joined to something above
##       this height, so a jacket's hem and not the trousers in the same mesh.
##   "share": how much of the bottom edge follows the points, the rest the body.
##   "stiff": pull back into place (1/s2). "damp": how soon it settles (1/s).
##   "drag": how much the air holds it back. "swing": the furthest it goes (m).
##   "hang": how much it hangs straight down rather than along the body.
##   "legs": it's pushed out of the way by them, "clear" times their thickness
##       if it hangs free of them. "soft": how much smoother than
##       the legs it moves, so a skirt doesn't split into two trouser legs.
const HEM := {"round": 8, "rows": 1, "share": 0.75, "legs": true, "stiff": 170.0, "damp": 9.0, "drag": 1.6, "swing": 0.045, "hang": 0.25, "over": 1.3}
const BEARD := {"x": [0.0], "rows": 1, "share": 0.8, "stiff": 220.0, "damp": 9.0, "drag": 1.2, "swing": 0.03, "hang": 0.4}
const PIECES := {
	"donitz_monk_robe": [{"top": 1.04, "low": 0.08, "round": 10, "rows": 3, "share": 0.95, "stiff": 60.0, "damp": 5.0, "drag": 1.1, "swing": 0.3, "hang": 0.35, "legs": true, "soft": 0.6, "over": 1.3}],
	"rehmanpolanski_viking_tunic": [{"top": 1.0, "low": 0.79, "round": 10, "rows": 2, "share": 0.95, "stiff": 90.0, "damp": 6.0, "drag": 1.3, "swing": 0.12, "hang": 0.4, "legs": true, "soft": 0.5, "over": 1.3}],
	"toigo_male_suit_3": [{"top": 1.12, "low": 0.87}],
	"male_casualsuit05": [{"top": 1.16, "low": 0.96}],
	"male_casualsuit03": [{"top": 1.15, "low": 1.0}],
	"toigo_fisherman_sweater": [{"top": 1.17, "low": 1.02}],
	"sweatshirt": [{"top": 1.16, "low": 0.99}],
	"cutoff_sweatshirt": [{"top": 1.18, "low": 0.99}],
	"gym_tee": [{"top": 1.24, "low": 1.05}],
	"gym_singlet": [{"top": 1.24, "low": 1.05}],
	"gym_stringer": [{"top": 1.24, "low": 1.05}],
	"gym_trunks": [
		{"top": 0.86, "low": 0.61, "round": 5, "middle": Vector2(0.135, 0.01), "box": AABB(Vector3(0.0, 0.0, -1.0), Vector3(1.0, 2.0, 2.0)), "swing": 0.05, "stiff": 130.0, "damp": 7.0, "over": 0.0, "legs": false},
		{"top": 0.86, "low": 0.61, "round": 5, "middle": Vector2(-0.135, 0.01), "box": AABB(Vector3(-1.0, 0.0, -1.0), Vector3(1.0, 2.0, 2.0)), "swing": 0.05, "stiff": 130.0, "damp": 7.0, "over": 0.0, "legs": false},
	],
	"ponytail01": [{"top": 1.79, "low": 1.5, "x": [0.0], "rows": 3, "share": 1.0, "stiff": 50.0, "damp": 3.5, "drag": 1.6, "swing": 0.16, "hang": 0.8, "out": Vector3.FORWARD,
		"box": AABB(Vector3(-0.2, 1.0, -0.3), Vector3(0.4, 1.0, 0.245))}],
	"o4saken_long01": [{"top": 1.72, "low": 1.42, "middle": Vector2(0.0, 0.04), "rows": 2, "share": 0.9, "stiff": 75.0, "damp": 4.5, "drag": 1.5, "swing": 0.08, "hang": 0.6, "legs": false}],
	"sonntag78_junglebook_hair": [{"top": 1.72, "low": 1.52, "middle": Vector2(0.0, 0.04), "rows": 2, "share": 0.9, "stiff": 85.0, "damp": 4.5, "drag": 1.5, "swing": 0.06, "hang": 0.5, "legs": false}],
	"rehmanpolanski_beard_viking": [{"top": 1.65, "low": 1.565}],
	"gear_apron": [{"top": 1.05, "low": 0.63, "x": [-0.15, 0.0, 0.15], "rows": 2, "share": 1.0, "stiff": 55.0, "damp": 5.0, "drag": 1.4, "swing": 0.3, "hang": 0.7, "legs": true, "clear": 1.2, "soft": 0.5}],
	"gear_scarf": [{"top": 1.54, "low": 1.33, "x": [-0.03, 0.045], "rows": 2, "share": 1.0, "stiff": 45.0, "damp": 4.0, "drag": 1.6, "swing": 0.16, "hang": 0.9,
		"box": AABB(Vector3(-0.2, 1.0, 0.115), Vector3(0.4, 0.6, 0.3))}],
	"gear_towel": [{"top": 1.5, "low": 1.25, "x": [-0.1, 0.1], "rows": 2, "share": 1.0, "stiff": 60.0, "damp": 5.0, "drag": 1.4, "swing": 0.14, "hang": 0.8,
		"box": AABB(Vector3(-0.3, 1.0, 0.07), Vector3(0.6, 0.8, 0.3))}],
	"gear_satchel": [{"top": 1.42, "low": 1.02, "x": [0.24], "rows": 1, "share": 1.0, "stiff": 70.0, "damp": 3.5, "drag": 0.5, "swing": 0.09, "hang": 0.5}],
}

## How near the camera somebody's clothes move (m), and how many points move at
## once between all of them.
const WAKE := 12.0
const WAKE_WEB := 8.0
const MOST := 170
const MOST_WEB := 70
## A point this far from home hasn't been swung there: they've been moved (m).
const JUMP := 1.0
const LONGEST_STEP := 1.0 / 30.0
## Round each leg, for "legs": from the hip and at the knee (m), and at the ankle.
const THIGH := 0.125
const KNEE := 0.1
const ANKLE := 0.085
## How far the hem of a shirt swings under the strap of a satchel.
const UNDER_STRAP := 0.25
const NODE_NAME := "LooseCloth"
const BONE_PREFIX := "loose_"

## Mesh -> [the same with its loose parts on points of their own, their skin's
## extra binds, that skin]. Everybody wearing it shares them.
static var _made := {}
## How many points are moving at the moment.
static var _moving := 0


class Point:
	var bone: int
	## The body bones that carry it, and how much each does.
	var carriers := PackedInt32Array()
	var shares := PackedFloat32Array()
	var rest: Vector3
	## Which way is out from the body.
	var out: Vector3
	## The point above it (an index), or -1 if that's held.
	var above := -1
	## From the one above, or from where the cloth's held (`held`).
	var length := 0.0
	var held: Vector3
	var part: Dictionary
	## What it's a part of.
	var piece: MeshInstance3D
	## Freer the lower it is.
	var free := 1.0
	var at: Vector3
	## Where the body would have it, last time.
	var home: Vector3
	var velocity: Vector3
	## How much of each leg's thickness (left, right) keeps it off: less where
	## it lies close to one anyway, so standing still it isn't pushed at all.
	var room := Vector2.ONE


var _points: Array[Point] = []
var _skeleton: Skeleton3D
var _fresh := true
## With a satchel's strap across them, shirts are held down.
var _strapped := false
var _awake := false
var _inverse_rests := {}  # bone -> its rest pose, inverted
var _legs: Array[PackedInt32Array] = []


## Makes `instance`, on `skeleton`, move if there's anything loose about it.
## Call it as soon as it's on, before NpcFace shapes it.
static func apply(skeleton: Skeleton3D, instance: MeshInstance3D) -> void:
	var item := piece_name(instance)
	var source := instance.mesh as ArrayMesh
	if source == null or instance.skin == null or not PIECES.has(item):
		return
	if not _made.has(source):
		_made[source] = _soften(source, instance.skin, skeleton, item)
	var made: Array = _made[source]
	if (made[1] as Array).is_empty():
		return
	instance.mesh = made[0]
	instance.skin = made[2]
	var cloth := skeleton.get_node_or_null(NODE_NAME) as LooseCloth
	if cloth == null:
		cloth = LooseCloth.new()
		cloth.name = NODE_NAME
		cloth.active = false
		cloth._skeleton = skeleton
		skeleton.add_child(cloth)
		skeleton.child_entered_tree.connect(cloth._keep_last)
	cloth._take(made[1], instance)


## The wardrobe name of what a mesh instance is, as in PIECES.
static func piece_name(instance: MeshInstance3D) -> String:
	return str(instance.get_meta("shaped_as", instance.name)).trim_prefix(NpcOutfit.PREFIX)


## Whether a bone is one of these, and not part of the body.
static func is_loose_bone(bone_name: String) -> bool:
	return bone_name.begins_with(BONE_PREFIX)


## Called by CharacterModel each frame with how far the camera is, or INF for
## out of sight.
func update(distance: float) -> void:
	var web := OS.has_feature("web")
	var near := distance < (WAKE_WEB if web else WAKE) * (1.1 if _awake else 1.0) and not _points.is_empty()
	if near and not _awake:
		if _moving > 0 and _moving + _points.size() > (MOST_WEB if web else MOST):
			return
		_wake(true)
	elif not near and _awake:
		_wake(false)


func _wake(on: bool) -> void:
	if on:
		_tidy()
	_awake = on
	_moving += _points.size() if on else -_points.size()
	_fresh = true
	active = on


func _exit_tree() -> void:
	if _awake:
		_wake(false)


## After whatever else changes the pose.
func _keep_last(node: Node) -> void:
	if node is SkeletonModifier3D and node != self:
		(func() -> void:
			if is_inside_tree():
				get_parent().move_child(self, -1)).call_deferred()


## Adds the bones a piece needs (they stay when it comes off: a skeleton can't
## lose one) and its points.
func _take(points: Array, instance: MeshInstance3D) -> void:
	var awake := _awake
	if awake:
		_wake(false)
	_tidy()
	var first := _points.size()
	for made: Dictionary in points:
		var point := Point.new()
		point.bone = _skeleton.find_bone(made["name"])
		point.rest = made["rest"]
		for i in (made["carriers"] as Array).size():
			point.carriers.append(_skeleton.find_bone(made["carriers"][i]))
			point.shares.append(made["shares"][i])
		if point.bone == -1:
			point.bone = _skeleton.add_bone(made["name"])
			var parent := point.carriers[0]
			var rest := _skeleton.get_bone_global_rest(parent).affine_inverse() * Transform3D(Basis.IDENTITY, point.rest)
			_skeleton.set_bone_parent(point.bone, parent)
			_skeleton.set_bone_rest(point.bone, rest)
			_skeleton.reset_bone_pose(point.bone)
		for bone in point.carriers:
			_inverse_rests[bone] = _skeleton.get_bone_global_rest(bone).affine_inverse()
		point.out = made["out"]
		point.above = first + int(made["above"]) if made["above"] >= 0 else -1
		point.held = made["held"]
		point.length = made["length"]
		point.part = made["part"]
		point.piece = instance
		point.free = made["free"]
		_points.append(point)
		if point.part["legs"] and _legs.is_empty():
			for side: String in ["l", "r"]:
				_legs.append(PackedInt32Array([_skeleton.find_bone("thigh_" + side), _skeleton.find_bone("calf_" + side), _skeleton.find_bone("foot_" + side)]))
		for side in _legs.size():
			var joints := PackedVector3Array()
			for bone in _legs[side]:
				joints.append(_skeleton.get_bone_global_rest(bone).origin)
			point.room[side] = point.part["clear"] if point.part.has("clear") else minf(_clearance(point.rest, joints[0], joints[1], THIGH, KNEE), _clearance(point.rest, joints[1], joints[2], KNEE, ANKLE))
	_tidy()
	if awake:
		_wake(true)


## Forgets the points of anything that's been taken off.
func _tidy() -> void:
	var kept: Array[Point] = []
	var place := {}
	for i in _points.size():
		var piece := _points[i].piece
		if is_instance_valid(piece) and not piece.is_queued_for_deletion() and piece.get_parent() == _skeleton:
			place[i] = kept.size()
			kept.append(_points[i])
	_strapped = kept.any(func(point: Point) -> bool: return piece_name(point.piece) == "gear_satchel")
	if kept.size() < _points.size():
		for point in kept:
			point.above = place.get(point.above, -1)
		_points = kept


func _process_modification_with_delta(delta: float) -> void:
	if _points.is_empty() or _skeleton == null:
		return
	var step := minf(delta, LONGEST_STEP)
	var world := _skeleton.global_transform
	var to_skeleton := world.affine_inverse()
	var floor_y := world.origin.y + 0.02
	# How far each carrying bone has come from its rest pose, in the world.
	var moved := {}
	for bone: int in _inverse_rests:
		moved[bone] = world * _skeleton.get_bone_global_pose(bone) * (_inverse_rests[bone] as Transform3D)
	var legs: Array[PackedVector3Array] = []
	for leg in _legs:
		legs.append(PackedVector3Array([world * _skeleton.get_bone_global_pose(leg[0]).origin, world * _skeleton.get_bone_global_pose(leg[1]).origin, world * _skeleton.get_bone_global_pose(leg[2]).origin]))
	for point in _points:
		var part := point.part
		var carrier: Transform3D = moved[point.carriers[0]]
		var home := (carrier * point.rest) * point.shares[0]
		var held := (carrier * point.held) * point.shares[0]
		for i in range(1, point.carriers.size()):
			var other: Transform3D = moved[point.carriers[i]]
			home += (other * point.rest) * point.shares[i]
			held += (other * point.held) * point.shares[i]
		if _fresh or point.at.distance_squared_to(home) > JUMP * JUMP:
			point.at = home
			point.home = home
			point.velocity = Vector3.ZERO
		var down := (carrier.basis.y).normalized()
		var pull := (home - point.at) * float(part["stiff"]) - point.velocity * float(part["drag"])
		# Bent over, or on their back, it falls away from the body.
		pull += (down + Vector3.DOWN) * 9.8 * float(part["hang"])
		point.velocity += pull * step
		# It settles against the body, not the air, or it'd trail behind at any pace.
		var carried := (home - point.home) / maxf(delta, 0.001) if not _fresh else Vector3.ZERO
		point.home = home
		point.velocity = carried + (point.velocity - carried) * exp(-float(part["damp"]) * step)
		var next := point.at + point.velocity * step
		var top: Vector3 = _points[point.above].at if point.above >= 0 else held
		# As long as it ever was, and no further than it swings.
		var hung := next - top
		var length := point.length * world.basis.y.length()
		if hung.length_squared() > 0.000001:
			next = top + hung.normalized() * clampf(hung.length(), length * 0.9, length * 1.04)
		next = home + (next - home).limit_length(float(part["swing"]) * point.free * (UNDER_STRAP if _strapped and part["rows"] == 1 and part.has("round") else 1.0))
		var out := (carrier.basis * point.out).normalized()
		var depth := (next - home).dot(out)
		if depth < 0.0:
			next -= out * depth
		if part["legs"]:
			for side in 2:
				var leg := legs[side]
				var room := point.room[side]
				next = _outside(next, leg[0], leg[1], THIGH * room, KNEE * room, out)
				next = _outside(next, leg[1], leg[2], KNEE * room, ANKLE * room, out)
		next.y = maxf(next.y, floor_y)
		if step > 0.0:
			point.velocity = (next - point.at) / step
		point.at = next
		_skeleton.set_bone_global_pose(point.bone, to_skeleton * Transform3D(carrier.basis, next))
	_fresh = false


## How far `at` is from a limb, against its thickness there; 1.0 at most.
static func _clearance(at: Vector3, from: Vector3, to: Vector3, thick: float, thin: float) -> float:
	var along := to - from
	var t := clampf((at - from).dot(along) / along.length_squared(), 0.0, 1.0)
	return minf(at.distance_to(from + along * t) / lerpf(thick, thin, t), 1.0)


## `at`, moved clear of a limb from `from` to `to` that tapers from one
## thickness to the other, the way `out` goes.
static func _outside(at: Vector3, from: Vector3, to: Vector3, thick: float, thin: float, out: Vector3) -> Vector3:
	var along := to - from
	var t := clampf((at - from).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
	var away := at - (from + along * t)
	var radius := lerpf(thick, thin, t)
	if away.length_squared() >= radius * radius:
		return at
	# Out through the side the cloth's on, not whichever is nearest.
	var side := out.slide(along.normalized())
	if side.length_squared() < 0.01:
		return at
	side = side.normalized()
	var b := away.dot(side)
	return at + side * (-b + sqrt(maxf(b * b - away.length_squared() + radius * radius, 0.0)))


# --- Making them ---------------------------------------------------------------

## A copy of `source` with its loose parts shared out to points: [the mesh, the
## points (as _take() wants them), its skin].
static func _soften(source: ArrayMesh, skin: Skin, skeleton: Skeleton3D, item: String) -> Array:
	var points: Array[Dictionary] = []
	var names: Array[String] = []
	for bind in skin.get_bind_count():
		var bind_name := String(skin.get_bind_name(bind))
		names.append(bind_name if bind_name != "" else skeleton.get_bone_name(skin.get_bind_bone(bind)))
	var surfaces: Array[Array] = []
	for s in source.get_surface_count():
		surfaces.append(source.surface_get_arrays(s))
	var extra: Array[Dictionary] = []  # By surface: vertex -> [[point, share]...]
	for s in surfaces.size():
		extra.append({})
	var parts: Array = PIECES[item]
	for p in parts.size():
		var part := HEM.merged({"soft": 0.0, "middle": Vector2(0.0, 0.03)})
		if item.contains("beard"):
			part.merge(BEARD, true)
			part.erase("round")
			part["legs"] = false
		part.merge(parts[p], true)
		if (parts[p] as Dictionary).has("x"):
			part.erase("round")
			part["over"] = (parts[p] as Dictionary).get("over", 0.0)
			part["legs"] = (parts[p] as Dictionary).get("legs", false)
		_lay_out(part, "%s%s_%d" % [BONE_PREFIX, item, p], surfaces, names, points, extra)
	if points.is_empty():
		return [source, [], skin]
	var mesh := ArrayMesh.new()
	for s in surfaces.size():
		var arrays := surfaces[s]
		_share_out(arrays, extra[s], names.size())
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], NpcOutfit.lods_of(source, s), Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		mesh.surface_set_material(s, source.surface_get_material(s))
		mesh.surface_set_name(s, source.surface_get_name(s))
	var wider := Skin.new()
	for bind in names.size():
		wider.add_named_bind(names[bind], skin.get_bind_pose(bind))
	for point in points:
		wider.add_named_bind(point["name"], Transform3D(Basis.IDENTITY, -(point["rest"] as Vector3)))
	return [mesh, points, wider]


## Puts one part's points over it, and works out which vertices follow which.
static func _lay_out(part: Dictionary, prefix: String, surfaces: Array[Array], names: Array[String], points: Array[Dictionary], extra: Array[Dictionary]) -> void:
	var top: float = part["top"]
	var low: float = part["low"]
	var rows: int = part["rows"]
	var across: Array = part.get("x", [])
	var columns: int = part.get("round", across.size())
	var middle: Vector2 = part["middle"]
	# What each point is made from: the middle of the cloth round it, and its bones.
	var sums: Array[Vector3] = []
	var counts := PackedFloat32Array()
	var pulls: Array[Dictionary] = []
	for i in columns * (rows + 1):
		sums.append(Vector3.ZERO)
		counts.append(0.0)
		pulls.append({})
	var found: Array[Array] = []
	for s in surfaces.size():
		var vertices: PackedVector3Array = surfaces[s][Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = surfaces[s][Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = surfaces[s][Mesh.ARRAY_WEIGHTS]
		var each := bones.size() / vertices.size()
		var tops := _island_tops(surfaces[s]) if part["over"] > 0.0 else PackedFloat32Array()
		for v in vertices.size():
			var at := vertices[v]
			if at.y > top or (not tops.is_empty() and tops[v] < part["over"]) or (part.has("box") and not (part["box"] as AABB).has_point(at)):
				continue
			var u := 0.0
			if across.is_empty():
				u = fposmod(atan2(at.x - middle.x, at.z - middle.y) / TAU * columns, columns)
			else:
				while u < columns - 1 and at.x > across[int(u) + 1]:
					u += 1.0
				if u < columns - 1:
					u += clampf(inverse_lerp(across[int(u)], across[int(u) + 1], at.x), 0.0, 1.0)
			var h := clampf((top - at.y) / (top - low), 0.0, 1.0) * rows
			found.append([s, v, u, h])
			for c in 2:
				var column := (int(u) + c) % columns if across.is_empty() else mini(int(u) + c, columns - 1)
				for r in 2:
					var row := mini(int(h) + r, rows)
					var near := absf(1.0 - c - fposmod(u, 1.0)) * absf(1.0 - r - fposmod(h, 1.0))
					near *= near
					if near < 0.0001:
						continue
					var i := column * (rows + 1) + row
					sums[i] += at * near
					counts[i] += near
					for k in each:
						var weight := weights[v * each + k]
						if weight > 0.0:
							var bone := bones[v * each + k]
							pulls[i][bone] = float(pulls[i].get(bone, 0.0)) + weight * near
	var index := {}  # Grid place -> which point it is
	for c in columns:
		var above := -1
		var held := Vector3.INF
		for r in rows + 1:
			var i := c * (rows + 1) + r
			if counts[i] <= 0.0:
				continue
			var rest := sums[i] / counts[i]
			if r == 0:
				held = rest
				continue
			if held == Vector3.INF:
				held = Vector3(rest.x, top, rest.z)
			var pull := pulls[i]
			if across.is_empty() and part["soft"] > 0.0:
				# Smoothed round the skirt, front to back and side to side.
				pull = {}
				for step: int in [-2, -1, 0, 1, 2]:
					var j := posmod(c + step, columns) * (rows + 1) + r
					var amount: float = (1.0 if step == 0 else float(part["soft"])) / maxf(counts[j], 0.0001)
					for bone: int in pulls[j]:
						pull[bone] = float(pull.get(bone, 0.0)) + pulls[j][bone] * amount
			var heaviest := pull.keys()
			heaviest.sort_custom(func(a: int, b: int) -> bool: return pull[a] > pull[b])
			heaviest = heaviest.slice(0, 3)
			var total := 0.0
			for bone: int in heaviest:
				total += pull[bone]
			var out := Vector3(rest.x - middle.x, 0.0, rest.z - middle.y).normalized() if across.is_empty() else part.get("out", Vector3.BACK) as Vector3
			var last: Vector3 = points[above]["rest"] if above >= 0 else held
			index[i] = points.size()
			points.append({
				"name": "%s_%d_%d" % [prefix, c, r], "rest": rest, "out": out, "part": part, "free": float(r) / rows,
				"carriers": heaviest.map(func(bone: int) -> String: return names[bone]), "shares": heaviest.map(func(bone: int) -> float: return pull[bone] / total),
				"above": above, "held": last, "length": last.distance_to(rest),
			})
			above = points.size() - 1
	for one in found:
		var u: float = one[2]
		var h: float = one[3]
		var share := smoothstep(0.0, 1.0, h) * float(part["share"])
		var to: Array = []
		for c in 2:
			var column := (int(u) + c) % columns if across.is_empty() else mini(int(u) + c, columns - 1)
			for r in 2:
				var row := mini(int(h) + r, rows)
				var weight := absf(1.0 - c - fposmod(u, 1.0)) * absf(1.0 - r - fposmod(h, 1.0)) * share
				var i := column * (rows + 1) + row
				if weight > 0.001 and index.has(i):
					to.append([index[i], weight])
		if not to.is_empty():
			extra[one[0]][one[1]] = to


## Gives each vertex in `extra` its points as well as its bones, eight in all.
static func _share_out(arrays: Array, extra: Dictionary, first: int) -> void:
	var old_bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var old_weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var each := old_bones.size() / count
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	bones.resize(count * 8)
	weights.resize(count * 8)
	for v in count:
		var to: Array = extra.get(v, [])
		var left := 1.0
		var slot := v * 8 + 4
		for pair: Array in to:
			bones[slot] = first + int(pair[0])
			weights[slot] = pair[1]
			left -= float(pair[1])
			slot += 1
		for k in mini(each, 4 if not to.is_empty() else 8):
			bones[v * 8 + k] = old_bones[v * each + k]
			weights[v * 8 + k] = old_weights[v * each + k] * left
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights


## For each vertex, how high the cloth it's sewn to goes.
static func _island_tops(arrays: Array) -> PackedFloat32Array:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var parent := PackedInt32Array()
	parent.resize(vertices.size())
	var seen := {}
	for v in vertices.size():
		parent[v] = seen.get_or_add(Vector3i(vertices[v] * 20000.0), v)
	for t in range(0, indices.size(), 3):
		var a := indices[t]
		while parent[a] != a:
			parent[a] = parent[parent[a]]
			a = parent[a]
		for k: int in [1, 2]:
			var b := indices[t + k]
			while parent[b] != b:
				parent[b] = parent[parent[b]]
				b = parent[b]
			parent[b] = a
	var tops := PackedFloat32Array()
	tops.resize(vertices.size())
	for v in vertices.size():
		var a := v
		while parent[a] != a:
			a = parent[a]
		parent[v] = a
		tops[a] = maxf(tops[a], vertices[v].y)
	for v in vertices.size():
		tops[v] = tops[parent[v]]
	return tops

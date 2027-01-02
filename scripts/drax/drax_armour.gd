class_name DraxArmour
extends RefCounted
## What Drax Industries' contractors wear (DraxContractor): a sealed suit, not
## a guard's plate. Flat white facets over black rubber, a coat's tails down to
## the knee, two bottles on the back, and a six-sided hood with two round
## lights and a green drop in it, which is the company's badge, and he's inside.
##
## Every piece is hard, and hangs off one bone. The other companies' armour
## (SecurityArmour) is cut from the body and stretches with it, which is right
## for that and was wrong for this: the name across his chest stretched too,
## and slid under his shoulder when he raised his arms. Here the lettering's on
## the chest's own front face, and the two can't part.
##
## Everything's laid out where it is at rest, in the skeleton's space: y up
## from the floor, z ahead of him, x to his left.

## Joints at rest (the same for everybody in the wardrobe's body).
const SHOULDER := Vector3(0.206, 1.496, 0.02)
const ELBOW := Vector3(0.386, 1.29, 0.022)
const WRIST := Vector3(0.525, 1.157, 0.22)
const HIP := Vector3(0.115, 1.006, -0.004)
const KNEE := Vector3(0.157, 0.538, 0.031)
const ANKLE := Vector3(0.205, 0.077, 0.013)
## The middle of the hood, and how far to its points.
const HOOD := Vector3(0.0, 1.742, 0.0)
const HOOD_SIZE := 0.144
const BOTTLE := Vector3(0.088, 1.36, -0.205)

## Bone -> what hangs off it, made once.
static var _made := {}
static var _paint: StandardMaterial3D


static func apply(model: CharacterModel) -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	if _made.is_empty():
		_make()
	for bone: String in _made:
		SecurityArmour._fix(skeleton, bone, [(_made[bone] as Node3D).duplicate()])


## Lets go of the patterns (they're nodes, and nobody's children).
static func forget() -> void:
	for bone: String in _made:
		(_made[bone] as Node3D).free()
	_made.clear()


static func _make() -> void:
	_piece("spine_03", _chest)
	_piece("spine_02", _ribs.bind(1.155, 1.205))
	_piece("spine_01", _ribs.bind(1.05, 1.145))
	_piece("pelvis", _belt)
	_piece("head", _hood)
	for s: float in [1.0, -1.0]:
		var side := "_l" if s > 0.0 else "_r"
		_piece("upperarm" + side, _shoulder.bind(s))
		_piece("lowerarm" + side, _forearm.bind(s))
		_piece("thigh" + side, _tail.bind(s))
		_piece("calf" + side, _shin.bind(s))


static func _piece(bone: String, make: Callable) -> void:
	var root := Node3D.new()
	root.name = "Drax" + bone.to_pascal_case()
	var batch := MeshBatch.new()
	make.call(batch, root)
	batch.build(root, "Shell")
	_made[bone] = root


# --- What it's made of ------------------------------------------------------------------

## Moulded, white, and wiped down.
static func _white() -> Material:
	if not _paint:
		_paint = StandardMaterial3D.new()
		_paint.albedo_color = Color(0.62, 0.65, 0.61)
		_paint.roughness_texture = load(SecurityArmour.GRIME_ARM)
		_paint.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		_paint.roughness = 0.55
		_paint.metallic = 0.1
		_paint.uv1_triplanar = true
		_paint.uv1_scale = Vector3.ONE * 2.0
	return _paint


static func _grey() -> Material:
	return MegablockKit.flat(Color(0.4, 0.42, 0.4), 0.45, 0.1)


static func _rubber() -> Material:
	return MegablockKit.flat(Color(0.035, 0.038, 0.036), 0.55)


## The coat's: thick, and shiny where it's creased.
static func _coat() -> Material:
	return MegablockKit.flat(Color(0.05, 0.056, 0.053), 0.36)


static func _green() -> Material:
	return MegablockKit.flat(DraxKit.CHLORINE.darkened(0.12), 0.35)


# --- Shapes -----------------------------------------------------------------------------

## Joins rings of points into flat facets that face away from the line up the
## middle. Each ring's closed unless it's `open`; `lip` turns the ends in.
static func _shell(batch: MeshBatch, material: Material, rings: Array[PackedVector3Array], open := false, lip := 0.012) -> void:
	var many := rings[0].size()
	for i in rings.size() - 1:
		var middle := (_middle(rings[i]) + _middle(rings[i + 1])) / 2.0
		for j in many - 1 if open else many:
			var k := (j + 1) % many
			_face(batch, material, [rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]], middle)
			if open:
				_face(batch, _rubber(), [rings[i][j], rings[i][k], rings[i + 1][k], rings[i + 1][j]], middle, true)
	if open or lip <= 0.0:
		return
	# The ends, turned in to show how thick it is.
	for end: int in [0, rings.size() - 1]:
		var middle := _middle(rings[end])
		var out := (middle - _middle(rings[1 if end == 0 else end - 1])).normalized()
		for j in many:
			var k := (j + 1) % many
			var a := rings[end][j]
			var b := rings[end][k]
			_face(batch, _rubber(), [a, b, b.move_toward(middle, lip), a.move_toward(middle, lip)], middle - out)


## A flat piece with four corners in order, facing away from `from` (or at it).
static func _face(batch: MeshBatch, material: Material, c: Array, from: Vector3, inward := false) -> void:
	for t: Array in [[c[0], c[1], c[2]], [c[0], c[2], c[3]]]:
		var p: Vector3 = t[0]
		var q: Vector3 = t[1]
		var r: Vector3 = t[2]
		if ((q - p).cross(r - p).dot(p + q + r - from * 3.0) < 0.0) != inward:
			batch.triangle(material, p, r, q, Transform3D.IDENTITY)
		else:
			batch.triangle(material, p, q, r, Transform3D.IDENTITY)


static func _middle(ring: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for p in ring:
		sum += p
	return sum / ring.size()


## Eight points round the trunk: a flat front and back, `flat` wide either way.
static func _trunk(y: float, flat: float, wide: float, front: float, back: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(flat, y, front), Vector3(wide, y, front * 0.42), Vector3(wide, y, -back * 0.5), Vector3(flat, y, -back),
		Vector3(-flat, y, -back), Vector3(-wide, y, -back * 0.5), Vector3(-wide, y, front * 0.42), Vector3(-flat, y, front),
	])


## Six points round a limb at `t` of the way from `a` to `b`, a ridge down the
## front of it. `ahead` is which way its front is.
static func _round_limb(a: Vector3, b: Vector3, t: float, across: float, deep: float, ahead: Vector3, shift := Vector3.ZERO) -> PackedVector3Array:
	var along := (b - a).normalized()
	var side := along.cross(ahead).normalized()
	var front := side.cross(along).normalized()
	var ring := PackedVector3Array()
	for k in 6:
		var turn := TAU * k / 6.0
		ring.append(a.lerp(b, t) + shift + front * cos(turn) * deep + side * sin(turn) * across * 1.155)
	return ring


static func _mirrored(at: Vector3, s: float) -> Vector3:
	return Vector3(at.x * s, at.y, at.z)


## A drop as an outline, point up, its round end at the bottom.
static func _drop(wide: float, tall: float) -> PackedVector2Array:
	var r := wide / 2.0
	var c := tall - r
	var sweep := PI - acos(r / c)
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 17:
		var t := lerpf(-sweep, sweep, i / 16.0)
		points.append(Vector2(r * sin(t), -c - r * cos(t)))
	return points


# --- The suit -----------------------------------------------------------------------------

static func _chest(batch: MeshBatch, root: Node3D) -> void:
	var white := _white()
	_shell(batch, white, [
		_trunk(1.2, 0.085, 0.168, 0.2, 0.13), _trunk(1.385, 0.108, 0.186, 0.216, 0.15),
		_trunk(1.49, 0.092, 0.158, 0.178, 0.14), _trunk(1.555, 0.07, 0.112, 0.128, 0.1),
	])
	# The seam up each side, and what shuts it.
	for s: float in [-1.0, 1.0]:
		for y: float in [1.25, 1.33]:
			batch.bevel_box(_rubber(), Vector3(0.02, 0.03, 0.05), Transform3D(Basis.IDENTITY, Vector3(s * lerpf(0.172, 0.184, (y - 1.2) / 0.185), y, 0.015)), 0.005, false)
	# The name's on the flat of his chest.
	var lean := rad_to_deg(atan2(0.016, 0.185))
	var art := DraxKit.show(root, "chest.png", Vector3(0.0, 1.294, 0.2097), 0.0, Vector2(0.182, 0.182))
	art.rotation_degrees.x = lean
	# Seams, from the collar down either side of it, and a grille over each lung.
	for s: float in [-1.0, 1.0]:
		for k in 3:
			batch.bevel_box(_rubber(), Vector3(0.044, 0.008, 0.012), Transform3D(Basis(Vector3.UP, s * 0.93) * Basis(Vector3.BACK, -s * 0.1), Vector3(s * 0.147, 1.33 + k * 0.02, 0.155)), 0.002, false)
		batch.rod(_rubber(), 0.0035, Vector3(s * 0.108, 1.385, 0.216), Vector3(s * 0.092, 1.49, 0.178))
		batch.rod(_rubber(), 0.0035, Vector3(s * 0.108, 1.385, 0.216), Vector3(s * 0.186, 1.385, 0.0907))
		batch.rod(_rubber(), 0.0035, Vector3(s * 0.108, 1.385, 0.216), Vector3(s * 0.085, 1.2, 0.2))
	batch.rod(_rubber(), 0.0035, Vector3(-0.108, 1.385, 0.216), Vector3(0.108, 1.385, 0.216))
	# A collar the hood turns in.
	for ring: Array in [[1.54, 1.585, 0.142, 0.138, white], [1.585, 1.607, 0.128, 0.128, _rubber()], [1.598, 1.612, 0.133, 0.133, _green()]]:
		_shell(batch, ring[4], [_trunk(ring[0], ring[2] * 0.52, ring[2], ring[2] + 0.012, ring[2] - 0.012), _trunk(ring[1], ring[3] * 0.52, ring[3], ring[3] + 0.012, ring[3] - 0.012)])
	# The bottles, and the frame they're in.
	batch.bevel_box(_rubber(), Vector3(0.24, 0.3, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.36, -0.155)), 0.015, false)
	for y: float in [1.27, 1.45]:
		batch.bevel_box(_grey(), Vector3(0.3, 0.035, 0.07), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.2)), 0.01, false)
	for s: float in [-1.0, 1.0]:
		var at := Transform3D(Basis(Vector3.BACK, -s * 0.16), _mirrored(BOTTLE, s))
		batch.lathe(white, PackedVector2Array([Vector2(0.0, -0.22), Vector2(0.045, -0.215), Vector2(0.062, -0.19), Vector2(0.062, 0.19), Vector2(0.052, 0.225), Vector2(0.022, 0.25), Vector2(0.02, 0.27)]), at, 16)
		batch.cylinder(_green(), 0.0635, 0.045, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, 0.0)), false, false, 16)
		batch.cylinder(_rubber(), 0.026, 0.035, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.282, 0.0)), true, false, 10)
		batch.cylinder(FurnitureKit.bright_metal(), 0.034, 0.01, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.305, 0.0)), true, false, 8)
		# A hose from each, over his shoulder and into the collar.
		var hose: Array[Vector3] = [at * Vector3(0.0, 0.27, 0.02), Vector3(s * 0.15, 1.655, -0.15), Vector3(s * 0.162, 1.64, -0.06), Vector3(s * 0.15, 1.59, 0.03), Vector3(s * 0.115, 1.535, 0.1)]
		for k in hose.size() - 1:
			batch.rod(_rubber(), 0.013, hose[k], hose[k + 1], true)
	var label := DraxKit.show(root, "badge_two.png", Vector3(0.0, 1.36, -0.187), 180.0, Vector2(0.1, 0.1))
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Black rubber, pleated, where he bends.
static func _ribs(batch: MeshBatch, _root: Node3D, from: float, to: float) -> void:
	var count := maxi(roundi((to - from) / 0.03), 1)
	var step := (to - from) / count
	for k in count:
		var y := from + step * k
		_shell(batch, _rubber(), [_trunk(y, 0.08, 0.15, 0.168, 0.1), _trunk(y + step * 0.5, 0.085, 0.162, 0.182, 0.112), _trunk(y + step, 0.08, 0.15, 0.168, 0.1)], false, 0.0)


static func _belt(batch: MeshBatch, root: Node3D) -> void:
	_shell(batch, _white(), [_trunk(0.965, 0.095, 0.198, 0.176, 0.13), _trunk(1.035, 0.09, 0.184, 0.18, 0.125)])
	_shell(batch, _rubber(), [_trunk(0.94, 0.095, 0.2, 0.172, 0.13), _trunk(0.968, 0.095, 0.2, 0.172, 0.13)])
	# The front of the coat.
	batch.prism(_coat(), PackedVector2Array([Vector2(-0.07, 0.0), Vector2(0.07, 0.0), Vector2(0.05, -0.27), Vector2(0.0, -0.3), Vector2(-0.05, -0.27)]), 0.012, Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3(0.0, 0.955, 0.178)), false)
	batch.bevel_box(_rubber(), Vector3(0.1, 0.07, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.184)), 0.008, false)
	DraxKit.show(root, "badge_two.png", Vector3(0.0, 1.0, 0.1955), 0.0, Vector2(0.06, 0.06))
	# Samples, in a row on his hip, and somewhere to put more.
	for k in 4:
		var at := Vector3(0.2 - 0.006 * absf(k - 1.5), 0.985, 0.07 - 0.036 * k)
		batch.cylinder(_grey(), 0.0135, 0.02, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.042, 0.0)), true, false, 8)
		batch.cylinder(MegablockKit.glow(DraxKit.CHLORINE, 0.9) if k != 2 else _rubber(), 0.011, 0.07, Transform3D(Basis.IDENTITY, at), true, false, 8)
	batch.bevel_box(_rubber(), Vector3(0.012, 0.05, 0.17), Transform3D(Basis.IDENTITY, Vector3(0.197, 0.985, 0.016)), 0.004, false)
	batch.bevel_box(_white(), Vector3(0.06, 0.12, 0.13), Transform3D(Basis.IDENTITY, Vector3(-0.215, 0.955, -0.01)), 0.014, false)
	batch.box_at(_green(), Vector3(0.062, 0.012, 0.131), Vector3(-0.215, 0.99, -0.01), false)


static func _shoulder(batch: MeshBatch, root: Node3D, s: float) -> void:
	var a := _mirrored(SHOULDER, s)
	var b := _mirrored(ELBOW, s)
	var up := Vector3(s * 0.75, 0.66, 0.0)
	_shell(batch, _white(), [
		_round_limb(a, b, -0.3, 0.05, 0.06, up, up * 0.03), _round_limb(a, b, -0.2, 0.088, 0.088, up, up * 0.026),
		_round_limb(a, b, 0.2, 0.096, 0.092, up, up * 0.02), _round_limb(a, b, 0.42, 0.086, 0.084, up, up * 0.014),
	])
	_shell(batch, _rubber(), [_round_limb(a, b, 0.42, 0.072, 0.07, up), _round_limb(a, b, 0.5, 0.066, 0.064, up)])
	_shell(batch, _white(), [_round_limb(a, b, 0.58, 0.07, 0.068, up), _round_limb(a, b, 0.8, 0.066, 0.064, up)])


static func _forearm(batch: MeshBatch, root: Node3D, s: float) -> void:
	var a := _mirrored(ELBOW, s)
	var b := _mirrored(WRIST, s)
	var out := Vector3(s * 0.69, 0.72, 0.0)
	_shell(batch, _white(), [_round_limb(a, b, 0.08, 0.058, 0.064, out), _round_limb(a, b, 0.35, 0.062, 0.068, out), _round_limb(a, b, 0.84, 0.046, 0.05, out)])
	_shell(batch, _green(), [_round_limb(a, b, 0.84, 0.0475, 0.0515, out), _round_limb(a, b, 0.89, 0.0465, 0.0505, out)])


## Half of the coat's skirts, off the thigh, so they part as he walks.
static func _tail(batch: MeshBatch, root: Node3D, s: float) -> void:
	var a := _mirrored(HIP, s)
	var b := _mirrored(KNEE, s)
	var rings: Array[PackedVector3Array] = []
	var hem: Array[PackedVector3Array] = []
	for row: Array in [[0.12, 0.118, 0.15], [0.5, 0.128, 0.158], [1.02, 0.15, 0.18], [1.055, 0.152, 0.182]]:
		var ring := PackedVector3Array()
		# Round from the inside of the front to the inside of the back.
		for turn: float in [-0.42, 0.25, 1.05, 2.1, 2.9, 3.45]:
			ring.append(a.lerp(b, row[0]) + Vector3(s * sin(turn) * row[1], 0.0, cos(turn) * row[2] + 0.012))
		if row[0] < 1.04:
			rings.append(ring)
		if row[0] > 0.8:
			hem.append(ring)
	_shell(batch, _coat(), rings, true)
	_shell(batch, _green(), hem, true)


static func _shin(batch: MeshBatch, root: Node3D, s: float) -> void:
	var a := _mirrored(KNEE, s)
	var b := _mirrored(ANKLE, s)
	var shift := Vector3(s * 0.014, 0.0, -0.022)
	_shell(batch, _white(), [
		_round_limb(a, b, 0.14, 0.082, 0.102, Vector3.BACK, shift), _round_limb(a, b, 0.4, 0.092, 0.114, Vector3.BACK, shift),
		_round_limb(a, b, 0.84, 0.092, 0.12, Vector3.BACK, shift),
	])
	_shell(batch, _rubber(), [_round_limb(a, b, 0.84, 0.094, 0.122, Vector3.BACK, shift), _round_limb(a, b, 0.89, 0.094, 0.122, Vector3.BACK, shift)])
	# The knee's six-sided, like everything else of theirs.
	var cap := PackedVector2Array()
	for k in 6:
		cap.append(Vector2.from_angle(TAU * k / 6.0 + PI / 6.0) * 0.066)
	batch.prism(_white(), cap, 0.03, Transform3D(Basis(Vector3.RIGHT, -0.08), a + Vector3(0.0, -0.005, 0.088)), false)
	batch.prism(_rubber(), cap, 0.02, Transform3D(Basis(Vector3.RIGHT, -0.08).scaled(Vector3(1.14, 1.14, 1.0)), a + Vector3(0.0, -0.005, 0.078)), false)


## The badge, with him in it.
static func _hood(batch: MeshBatch, _root: Node3D) -> void:
	var white := _white()
	var rings: Array[PackedVector3Array] = []
	for row: Array in [[-0.1, 0.5], [-0.07, 0.84], [0.0, 1.0], [0.14, 1.0], [0.2, 0.9]]:
		rings.append(_hexagon(row[0], row[1]))
	_shell(batch, white, rings, false, 0.0)
	# Shut at the back, and a rim round the glass at the front.
	for j in 6:
		var k := (j + 1) % 6
		_face(batch, white, [rings[0][j], rings[0][k], HOOD + Vector3(0.0, 0.0, -0.1), HOOD + Vector3(0.0, 0.0, -0.1)], HOOD)
		var inner := _hexagon(0.203, 0.7)
		var deep := _hexagon(0.188, 0.68)
		_face(batch, white, [rings[4][j], rings[4][k], inner[k], inner[j]], HOOD)
		_face(batch, _rubber(), [inner[j], inner[k], deep[k], deep[j]], HOOD + Vector3(0.0, 0.0, 0.19), true)
		_face(batch, MegablockKit.flat(Color(0.012, 0.014, 0.013), 0.08, 0.6), [deep[j], deep[k], HOOD + Vector3(0.0, 0.0, 0.188), HOOD + Vector3(0.0, 0.0, 0.188)], HOOD)
	# Two lights, and the drop that got out: what he breathes through.
	for s: float in [-1.0, 1.0]:
		var away := Vector2(cos(PI / 6.0) * s, sin(PI / 6.0))
		var tip := away * 0.2 * HOOD_SIZE
		var turn := Basis(Vector3.BACK, Vector2.DOWN.angle_to(away))
		batch.prism(MegablockKit.glow(Color(0.62, 0.95, 0.12), 1.7), _drop(0.046, 0.066), 0.012, Transform3D(turn, HOOD + Vector3(tip.x, tip.y, 0.189)), false)
	batch.prism(_rubber(), _drop(0.104, 0.21), 0.05, Transform3D(Basis.IDENTITY, HOOD + Vector3(0.0, 0.03, 0.182)), false)
	batch.prism(_green(), _drop(0.074, 0.172), 0.05, Transform3D(Basis.IDENTITY, HOOD + Vector3(0.0, 0.004, 0.206)), false)
	batch.cylinder(_rubber(), 0.026, 0.012, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), HOOD + Vector3(0.0, -0.131, 0.232)), true, false, 14)
	for k in 3:
		batch.box_at(_green(), Vector3(0.044, 0.005, 0.006), HOOD + Vector3(0.0, -0.131 + (k - 1) * 0.013, 0.237), false)


static func _hexagon(z: float, size: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for k in 6:
		var turn := TAU * k / 6.0 + PI / 6.0
		ring.append(HOOD + Vector3(cos(turn) * HOOD_SIZE * size, sin(turn) * HOOD_SIZE * size, z))
	return ring

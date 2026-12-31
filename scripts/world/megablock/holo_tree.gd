class_name HoloTree
extends Node3D
## A holographic tree projected from an emitter on the ground: one still,
## see-through picture of a broad old tree, in one colour of light, of a kind
## that doesn't grow here any more. Fine scanlines and a slow refresh climb it,
## a breeze stirs it, now and then a slice of it slips, and light-leaves drift
## down from the canopy. It has no collision; you can walk through it. The node
## sits at the base of the trunk.
##
## It's grown in code from `tree_seed`, once: roots, trunk, limbs and every
## leaf go into a single mesh with the light and shade baked into its colours.
## That's drawn twice (see holo_tree.gdshader), once for depth and once to be
## seen, so it costs two draw calls and never blends a pixel more than once.

const SHADER := preload("res://shaders/holo_tree.gdshader")
const BEAM_SHADER := preload("res://shaders/holo_beam.gdshader")
## Sides round a limb and pieces along it, from the trunk out to the twigs.
const SIDES: Array[int] = [14, 8, 5, 3]
const PIECES: Array[int] = [10, 8, 5, 3]
## Limbs grown off each one, and the leaves on each twig.
const SPLITS: Array[int] = [8, 7, 5]
const TWIG_LEAVES := 24
## Where the light baked into it comes from.
const SUN := Vector3(0.45, 0.8, 0.4)

@export var height := 8.0
@export var tint := Color(0.35, 1.0, 0.65)
@export var tree_seed := 7

var _rng := RandomNumberGenerator.new()
var _light: OmniLight3D
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


func _ready() -> void:
	_rng.seed = tree_seed
	_limb(Vector3.ZERO, Vector3(0.05, 1.0, 0.03).normalized(), height * 0.5, height * 0.042, 0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_vertices.clear()
	_normals.clear()
	_colors.clear()
	_uvs.clear()
	_indices.clear()
	var depth := _material(true)
	depth.render_priority = -1
	depth.next_pass = _material(false)
	var tree := MeshInstance3D.new()
	tree.name = "Hologram"
	tree.mesh = mesh
	tree.material_override = depth
	tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tree)
	_beam()
	_leaves()
	_light = OmniLight3D.new()
	_light.name = "HoloGlow"
	_light.light_color = tint
	_light.light_energy = 2.2
	_light.omni_range = 11.0
	# Low enough to throw its green on the stone round it.
	_light.position.y = height * 0.35
	add_child(PracticalLight.make(_light, PracticalLight.Kind.NEON))


func _material(mask: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("mask", mask)
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("height", height)
	return material


## A tapering limb that wanders as it grows, and the limbs that fork off it.
## `level` is 0 for the trunk and 3 for a twig, which carries leaves instead.
func _limb(from: Vector3, dir: Vector3, length: float, radius: float, level: int) -> void:
	var pieces := PIECES[level]
	var step := length / pieces
	var points := PackedVector3Array([from])
	var heading := dir
	for i in pieces:
		var wander := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-1.0, 1.0))
		# Big limbs sweep back up towards the light; twigs hang a little.
		var pull := 0.07 if level < 3 else -0.08
		heading = (heading + wander * (0.07 if level == 0 else 0.17) + Vector3.UP * pull).normalized()
		points.append(points[i] + heading * step)
	_tube(points, radius, level, length)
	if level == 3:
		_twig_leaves(points)
		return
	var count := SPLITS[level]
	var spin := _rng.randf() * TAU
	for i in count:
		# From part way along to the very tip, each a golden angle on.
		var first := 0.52 if level == 0 else 0.3
		var along := lerpf(first, 1.0, float(i) / (count - 1))
		var place := along * pieces
		var piece := mini(int(place), pieces - 1)
		var start := points[piece].lerp(points[piece + 1], place - piece)
		var forward := (points[piece + 1] - points[piece]).normalized()
		spin += 2.4 + _rng.randf_range(-0.3, 0.3)
		var side := forward.cross(Vector3.RIGHT if absf(forward.x) < 0.8 else Vector3.UP).normalized().rotated(forward, spin)
		# Lower limbs reach out, the top ones carry on up.
		var open := lerpf(1.3 if level == 0 else 1.0, 0.45, (along - first) / (1.0 - first)) * _rng.randf_range(0.85, 1.15)
		var way := (forward * cos(open) + side * sin(open)).normalized()
		if level > 0 and way.y < -0.15:
			way.y *= 0.3
			way = way.normalized()
		var reach := length * (_rng.randf_range(0.82, 1.0) if level == 0 else _rng.randf_range(0.42, 0.58))
		var thick := _taper(radius, along, level) * (0.66 if level == 0 else 0.6)
		_limb(start, way, reach, thick, level + 1)


func _taper(radius: float, along: float, level: int) -> float:
	return radius * lerpf(1.0, 0.45 if level == 0 else 0.25, along)


func _tube(points: PackedVector3Array, radius: float, level: int, length: float) -> void:
	var sides := SIDES[level]
	var base := _vertices.size()
	var last := points.size() - 1
	var across := Vector3.RIGHT
	for i in last + 1:
		var forward := (points[mini(i + 1, last)] - points[maxi(i - 1, 0)]).normalized()
		# Carried on from ring to ring, so the tube never twists.
		across = across - forward * across.dot(forward)
		if across.length_squared() < 0.01:
			across = forward.cross(Vector3.BACK)
		across = across.normalized()
		var up := forward.cross(across)
		var along := float(i) / last
		var girth := _taper(radius, along, level)
		for s in sides + 1:
			var a := TAU * s / sides
			var out := across * cos(a) + up * sin(a)
			var r := girth
			if level > 0 and i == 0:
				# Tucked inside the limb it grows from.
				r *= 0.6
			elif level == 0:
				# Roots spreading where it meets the ground.
				r *= 1.0 + exp(-along * 9.0) * (0.55 + 0.6 * cos(a * 5.0))
			var point := points[i] + out * r
			_put(point, out, _lit(point, out), 0.0, 0.0, Vector2(float(s) / sides, along * length))
			if i < last and s < sides:
				var k := base + i * (sides + 1) + s
				_indices.append_array(PackedInt32Array([k, k + 1, k + sides + 1, k + 1, k + sides + 2, k + sides + 1]))


## Leaves all along a twig, each one folded down the middle.
func _twig_leaves(points: PackedVector3Array) -> void:
	var last := points.size() - 1
	for i in TWIG_LEAVES:
		var place := _rng.randf_range(0.1, 1.0) * last
		var piece := mini(int(place), last - 1)
		var at := points[piece].lerp(points[piece + 1], place - piece)
		var out := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.7, 0.7), _rng.randf_range(-1.0, 1.0)).normalized()
		at += out * _rng.randf_range(0.0, height * 0.022)
		var long := height * _rng.randf_range(0.016, 0.026)
		var face := (Vector3.UP + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0)) * 0.8).normalized()
		var wide := out.cross(face).normalized() * long * 0.36
		var fold := face * long * 0.12
		var light := _lit(at, face)
		var toss := _rng.randf()
		var k := _vertices.size()
		_put(at, face, light * 0.8, 1.0, toss, Vector2(0.5, 0.0))
		_put(at + out * long * 0.3 + wide + fold, face, light, 1.0, toss, Vector2(1.0, 0.3))
		_put(at + out * long * 0.68 + wide * 0.75 + fold, face, light, 1.0, toss, Vector2(0.9, 0.68))
		_put(at + out * long, face, light * 1.1, 1.0, toss, Vector2(0.5, 1.0))
		_put(at + out * long * 0.68 - wide * 0.75 + fold, face, light, 1.0, toss, Vector2(0.1, 0.68))
		_put(at + out * long * 0.3 - wide + fold, face, light, 1.0, toss, Vector2(0.0, 0.3))
		_indices.append_array(PackedInt32Array([k, k + 1, k + 2, k, k + 2, k + 3, k, k + 3, k + 4, k, k + 4, k + 5]))


## How bright the sun that isn't there makes it: lit from above and one side,
## darker the deeper it is inside the crown.
func _lit(at: Vector3, normal: Vector3) -> float:
	var from_middle := (at - Vector3(0.0, height * 0.66, 0.0)) / (height * 0.44)
	var outward := from_middle.normalized()
	var facing := (normal * 0.4 + outward * 0.6).dot(SUN.normalized()) * 0.5 + 0.5
	var depth := smoothstep(0.25, 1.0, from_middle.length())
	return facing * facing * lerpf(0.4, 1.25, depth) + 0.06


func _put(at: Vector3, normal: Vector3, light: float, leaf: float, toss: float, uv: Vector2) -> void:
	_vertices.append(at)
	_normals.append(normal)
	# Colours are stored as bytes, so nothing over 1 survives.
	_colors.append(Color(minf(light, 1.0), leaf, toss, clampf((at.y / height - 0.3) * 1.6, 0.0, 1.0)))
	_uvs.append(uv)


## The projector's light, fanning up from the lens.
func _beam() -> void:
	var cone := CylinderMesh.new()
	cone.bottom_radius = 0.85
	cone.top_radius = height * 0.2
	cone.height = height * 0.28
	cone.radial_segments = 32
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	var material := ShaderMaterial.new()
	material.shader = BEAM_SHADER
	material.set_shader_parameter("tint", tint)
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	beam.mesh = cone
	beam.material_override = material
	beam.position.y = cone.height / 2.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)


## Glowing leaves that fall from the canopy and fade before they land.
func _leaves() -> void:
	var drift := CPUParticles3D.new()
	drift.name = "FallingLeaves"
	drift.position.y = height * 0.8
	drift.amount = 40
	drift.lifetime = 7.0
	# Already falling when you first see it.
	drift.preprocess = 7.0
	drift.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drift.emission_sphere_radius = height * 0.35
	drift.direction = Vector3.DOWN
	drift.spread = 30.0
	drift.gravity = Vector3(0.0, -0.18, 0.0)
	drift.initial_velocity_min = 0.1
	drift.initial_velocity_max = 0.4
	drift.particle_flag_rotate_y = true
	drift.angle_min = -180.0
	drift.angle_max = 180.0
	var shade := tint.darkened(0.35)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(shade, 0.0), Color(shade, 0.9), Color(shade, 0.7), Color(shade, 0.0)])
	drift.color_ramp = ramp
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# The same leaf as on the tree, lying nearly flat.
	var long := height * 0.02
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0.0, 0.0, -long / 2.0), Vector3(long * 0.36, long * 0.2, 0.0), Vector3(0.0, long * 0.15, long / 2.0), Vector3(-long * 0.36, long * 0.2, 0.0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var leaf := ArrayMesh.new()
	leaf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	leaf.surface_set_material(0, material)
	drift.mesh = leaf
	add_child(drift)

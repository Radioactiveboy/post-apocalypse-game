class_name NpcFace
extends RefCounted
## Gives an NPC its own face. The player model's head is reshaped by mixing
## MakeHuman face shapes (assets/characters/face_shapes.res, made by
## tools/character/extract_faces.py and bake_face_shapes.gd) into a copy of
## each head mesh, so every face still rides the same skeleton and clips.
## A matching weathered skin texture comes from assets/characters/skins/.
##
## A face is a Dictionary:
##   "shapes": {shape name: weight}, see FaceShapes and FEATURES below.
##   "skin_texture": file name in SKIN_DIR without ".jpg".

const SHAPES_PATH := "res://assets/characters/face_shapes.res"
const SKIN_DIR := "res://assets/characters/skins/"
const RACES: Array[String] = ["african", "asian", "caucasian"]
const HEAD_SHAPES: Array[String] = [
	"head-oval", "head-round", "head-square", "head-rectangular", "head-triangular", "head-invertedtriangular", "head-diamond",
]
## Two-way features: [one way, the other way, most of either].
const FEATURES := [
	["cheek-bones-incr", "cheek-bones-decr", 0.8], ["cheek-volume-incr", "cheek-volume-decr", 0.7],
	["chin-width-incr", "chin-width-decr", 0.7], ["chin-prominent-incr", "chin-prominent-decr", 0.6],
	["chin-height-incr", "chin-height-decr", 0.5], ["nose-scale-horiz-incr", "nose-scale-horiz-decr", 0.6],
	["nose-scale-vert-incr", "nose-scale-vert-decr", 0.6], ["nose-curve-convex", "nose-curve-concave", 0.6],
	["nose-hump-incr", "nose-hump-decr", 0.6], ["nose-flaring-incr", "nose-flaring-decr", 0.5],
	["nose-point-width-incr", "nose-point-width-decr", 0.5], ["mouth-scale-horiz-incr", "mouth-scale-horiz-decr", 0.5],
	["mouth-upperlip-volume-incr", "mouth-upperlip-volume-decr", 0.5], ["mouth-lowerlip-volume-incr", "mouth-lowerlip-volume-decr", 0.5],
	["mouth-angles-up", "mouth-angles-down", 0.5], ["eye-scale-incr", "eye-scale-decr", 0.4],
	["eye-bag-incr", "eye-bag-decr", 0.8], ["eyebrows-trans-up", "eyebrows-trans-down", 0.6],
	["eyebrows-angle-up", "eyebrows-angle-down", 0.5], ["ear-scale-incr", "ear-scale-decr", 0.5],
	["ear-flap-incr", "ear-flap-decr", 0.6], ["forehead-nubian-incr", "forehead-nubian-decr", 0.5],
	["head-fat-incr", "head-fat-decr", 0.6], ["neck-scale-horiz-incr", "neck-scale-horiz-decr", 0.6],
]

## How much further than the skin under it cloth goes when a body fills out,
## so the skin doesn't come through between its coarser points.
const SLACK := 1.12
## The same for whatever's worn over something else that has filled out too.
const OVER_SLACK := 1.22
const OVER: Array[String] = ["top", "full", "neck"]

static var _shapes: FaceShapes


## A random face: a main heritage with a little of the others mixed in, an
## age, a head shape and a handful of features pushed one way or the other.
## `options` may fix "race" (one of RACES) or "age" (0 young .. 1 old).
static func random(rng: RandomNumberGenerator, options := {}) -> Dictionary:
	var race: String = options.get("race", RACES[rng.randi() % RACES.size()])
	var age: float = options.get("age", clampf(rng.randfn(0.45, 0.25), 0.0, 1.0))
	var shapes := {}
	var mix := {}
	var total := 0.0
	for r in RACES:
		mix[r] = rng.randf_range(0.0, 0.3) + (1.0 if r == race else 0.0)
		total += mix[r]
	for r in RACES:
		shapes["race-" + r] = mix[r] / total
	if age > 0.6:
		shapes["age-old"] = (age - 0.6) / 0.4
		shapes["head-age-incr"] = (age - 0.6) / 0.4 * 0.8
	elif age < 0.3:
		shapes["age-young"] = (0.3 - age) / 0.3
	shapes[HEAD_SHAPES[rng.randi() % HEAD_SHAPES.size()]] = rng.randf_range(0.3, 0.9)
	var features := FEATURES.duplicate()
	for i in rng.randi_range(7, 12):
		var feature: Array = features.pop_at(rng.randi() % features.size())
		shapes[feature[rng.randi() % 2]] = rng.randf_range(0.15, feature[2])
	var bracket := "young" if age < 0.3 else ("middleage" if age < 0.7 else "old")
	var skin := "%s_%s" % [bracket, race]
	if race == "caucasian" and bracket != "young" and rng.randf() < 0.35:
		skin = "old_bearded" if bracket == "old" else "bearded"
	elif rng.randf() < 0.08:
		skin = "tattooed"
	return {"shapes": shapes, "skin_texture": skin, "age": age, "race": race}


## Reshapes the head meshes of `model` (a CharacterModel whose model has
## loaded, dressed by NpcOutfit first if it's going to be). Each mesh gets its
## own copy; materials stay as they were. Wardrobe items follow the wardrobe
## body's new shape through their fitting weights. `body` is the rest of him
## (BodyShape.of).
static func apply(model: Node3D, face: Dictionary, body := {}) -> void:
	# The meshes have to be their own, not the ones that move, to be reshaped.
	var moving := CharacterFace.of(model)
	if moving:
		moving.reset()
	var weights: Dictionary = face.get("shapes", {}).merged(body)
	if weights.is_empty():
		return
	if _shapes == null:
		_shapes = load(SHAPES_PATH) as FaceShapes
		if _shapes == null:
			push_warning("NpcFace: no face shapes at " + SHAPES_PATH)
			return
	var instances := model.find_children("*", "MeshInstance3D", true, false)
	# The wardrobe body first: its per-vertex moves drive the clothes.
	instances.sort_custom(func(a: Node, b: Node) -> bool: return str(a.name).ends_with(NpcOutfit.BODY) and not str(b.name).ends_with(NpcOutfit.BODY))
	var body_moves := PackedVector3Array()
	var body_turns := PackedVector3Array()
	for node in instances:
		var mesh_instance := node as MeshInstance3D
		var surfaces: Array = _shapes.meshes.get(mesh_instance.get_meta("shaped_as", str(mesh_instance.name)), [])
		if surfaces.is_empty() or not mesh_instance.mesh is ArrayMesh:
			continue
		var moves := PackedVector3Array()
		var turns := PackedVector3Array()
		var slot := NpcOutfit.slot_of(str(mesh_instance.name).trim_prefix(NpcOutfit.PREFIX))
		var slack := OVER_SLACK if slot in OVER or mesh_instance.has_meta(NpcGear.META) else SLACK
		# Always from the shape it came in, however many times this is called.
		if not mesh_instance.has_meta("unshaped"):
			mesh_instance.set_meta("unshaped", mesh_instance.mesh)
		mesh_instance.mesh = _reshaped(mesh_instance.get_meta("unshaped") as ArrayMesh, surfaces, weights, body_moves, body_turns, moves, turns, slack)
		if str(mesh_instance.name).ends_with(NpcOutfit.BODY):
			body_moves = moves
			body_turns = turns


## `body_moves`: how far each wardrobe body vertex moved, for "__ref"
## surfaces, and `body_turns` how far each of its normals did (only a body
## moves enough for that to show; empty for a face alone). `moves` and `turns`
## are filled with this mesh's first surface's.
static func _reshaped(source: ArrayMesh, surfaces: Array, weights: Dictionary, body_moves: PackedVector3Array, body_turns: PackedVector3Array, moves: PackedVector3Array, turns: PackedVector3Array, slack: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for s in source.get_surface_count():
		var arrays := source.surface_get_arrays(s)
		if s < surfaces.size():
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var shapes: Dictionary = surfaces[s]
			if shapes.has("__ref"):
				if body_moves.is_empty():
					return source
				var ids: PackedInt32Array = shapes["__ref"][0]
				var ws: PackedFloat32Array = shapes["__ref"][1]
				for i in vertices.size():
					var k := i * 3
					var move := body_moves[ids[k]] * ws[k] + body_moves[ids[k + 1]] * ws[k + 1] + body_moves[ids[k + 2]] * ws[k + 2]
					# Stretched over more of him, cloth stands off a little further.
					vertices[i] += move * slack if move.dot(normals[i]) > 0.0 else move
				if not body_turns.is_empty():
					for i in normals.size():
						var k := i * 3
						normals[i] = (normals[i] + body_turns[ids[k]] * ws[k] + body_turns[ids[k + 1]] * ws[k + 1] + body_turns[ids[k + 2]] * ws[k + 2]).normalized()
			else:
				var track := s == 0
				if track:
					moves.resize(vertices.size())
					moves.fill(Vector3.ZERO)
				for shape: String in weights:
					if not shapes.has(shape):
						continue
					var weight: float = weights[shape]
					var ids: PackedInt32Array = shapes[shape][0]
					var deltas: PackedVector3Array = shapes[shape][1]
					for j in ids.size():
						vertices[ids[j]] += deltas[j] * weight
						if track:
							moves[ids[j]] += deltas[j] * weight
					if (shapes[shape] as Array).size() < 3:
						continue
					var turned: PackedVector3Array = shapes[shape][2]
					if turns.is_empty():
						turns.resize(vertices.size())
						turns.fill(Vector3.ZERO)
					for j in ids.size():
						turns[ids[j]] += turned[j] * weight
				for i in turns.size():
					normals[i] = (normals[i] + turns[i]).normalized()
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = normals
		var flags := source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		# Only vertices move, so the simpler versions' triangles still fit.
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(s), arrays, [], NpcOutfit.lods_of(source, s), flags)
		mesh.surface_set_material(s, source.surface_get_material(s))
		mesh.surface_set_name(s, source.surface_get_name(s))
	return mesh


## The skin texture for `face`, or null.
static func skin_texture(face: Dictionary) -> Texture2D:
	var skin: String = face.get("skin_texture", "")
	if skin == "":
		return null
	var path := SKIN_DIR + skin + ".jpg"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

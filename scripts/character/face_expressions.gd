class_name FaceExpressions
extends Resource
## How every part of a face moves for each of CharacterFace.SHAPES, baked by
## tools/character/bake_expressions.gd from MakeHuman's face shapes.

## Mesh name (as in FaceShapes.meshes) -> Array, one per surface, of
## {shape: [PackedInt32Array vertices, PackedVector3Array moves,
## PackedVector3Array how their normals change, or empty]}.
## The body's vertices are numbered by their place in `skin`.
@export var meshes: Dictionary = {}

## The body's vertices that a face needs: those that move, and the rest of
## the triangles they're in. CharacterFace cuts these out as a mesh of their
## own, so only they carry the shapes and not the whole body.
@export var skin := PackedInt32Array()

## Pairs of body vertices along the edges of the upper and lower lids, and how
## far a full "blink" brings each pair together.
@export var lids := PackedInt32Array()
@export var lid_travel := PackedFloat32Array()

## Between the eyes, in the rest pose.
@export var eyes := Vector3.ZERO

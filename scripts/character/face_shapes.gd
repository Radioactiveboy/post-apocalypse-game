class_name FaceShapes
extends Resource
## Face shape deltas for the survivor model, baked by
## tools/character/bake_face_shapes.gd. NpcFace mixes them per NPC.

## Mesh node name -> Array (one per surface) of
## Dictionary{shape name: [PackedInt32Array vertex ids, PackedVector3Array deltas]}.
@export var meshes: Dictionary = {}

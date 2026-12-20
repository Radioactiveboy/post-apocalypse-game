class_name FaceShapes
extends Resource
## Face shape deltas for the survivor model and the NPC wardrobe, baked by
## tools/character/bake_face_shapes.gd. NpcFace mixes them per NPC.

## Mesh node name -> Array (one per surface) of
## Dictionary{shape name: [PackedInt32Array vertex ids, PackedVector3Array deltas]}.
@export var meshes: Dictionary = {}

## Wardrobe item name -> PackedInt32Array of survivor_npcbody vertex ids the
## item covers. NpcOutfit cuts those out of the body so it can't poke through.
@export var hides: Dictionary = {}

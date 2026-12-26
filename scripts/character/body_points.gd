class_name BodyPoints
extends Resource
## Points all over the survivor's skin, a few centimetres apart, as it stands
## at rest, with the bones each goes with: enough to tell where on somebody a
## blow landed without reading their mesh back (Wounds). Everybody on this
## skeleton shares them. Made by tools/character/bake_body_points.gd.

@export var at := PackedVector3Array()
@export var out := PackedVector3Array()
## Four to a point, the strongest first.
@export var bones := PackedInt32Array()
@export var weights := PackedFloat32Array()

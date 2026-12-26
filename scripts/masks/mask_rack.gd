class_name MaskRack
extends RefCounted
## Masks hung in number: one MultiMesh for each carving and finish, so a wall
## of them costs no more to draw than a shelf. Add them, then build().

## Nobody sees a mask from further off than this.
const RANGE := 26.0

## "carving finish" -> the transforms of the masks of that kind.
var _hung := {}
var _built := {}


## Hangs one with its middle at `at`, facing its +Z. Returns what hide() takes.
func add(carving: String, finish: String, at: Transform3D, size := 1.0) -> Array:
	var kind := "%s %s" % [carving, finish]
	if not _hung.has(kind):
		_hung[kind] = []
	(_hung[kind] as Array).append(MaskKit.placed(at, size))
	return [kind, (_hung[kind] as Array).size() - 1]


func build(parent: Node3D, node_name: String) -> void:
	for kind: String in _hung:
		var places: Array = _hung[kind]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = MaskKit.painted_mesh(kind.get_slice(" ", 0), kind.get_slice(" ", 1))
		multimesh.instance_count = places.size()
		for i in places.size():
			multimesh.set_instance_transform(i, places[i])
		var instance := MultiMeshInstance3D.new()
		instance.name = "%s_%s" % [node_name, kind.replace(" ", "_")]
		instance.multimesh = multimesh
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.visibility_range_end = RANGE
		parent.add_child(instance)
		_built[kind] = multimesh


## Takes one down, or puts it back.
func hide(hung: Array, hidden: bool) -> void:
	var place: Transform3D = _hung[hung[0]][hung[1]]
	if hidden:
		place = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), place * MaskKit.MIDDLE)
	(_built[hung[0]] as MultiMesh).set_instance_transform(hung[1], place)

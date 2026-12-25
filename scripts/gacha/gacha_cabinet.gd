class_name GachaCabinet
extends Area3D
## The glass cabinet at the back of the gacha alley, where what you've had
## out of the machines goes on show: a shelf to a set, six places to a shelf,
## a paper tag where there's something missing and gold along the edge of a
## shelf that's full. Finish the lot and a gold cat turns up on the top. The
## node's on the floor at the middle of its front, which faces +Z. The
## interact key opens GachaAlbum.

const WIDTH := 2.7
const DEPTH := 0.5
const SHELF := 0.37
const FOOT := 0.42
const TOY := 0.29

var _show: Node3D
var _shown := {}


func _ready() -> void:
	add_to_group(GachaCollection.GROUP)
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDTH, 2.0, 1.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.0, 0.0)
	add_child(collision)
	_build_case()
	_show = Node3D.new()
	_show.name = "OnShow"
	add_child(_show)
	refresh()


static func height() -> float:
	return FOOT + SHELF * GachaSets.SETS.size()


func prompt() -> String:
	return "[E] Look at your collection"


func prompt_info() -> Dictionary:
	return {"verb": "Look at", "name": "Your collection", "tag": "%d OF %d" % [GachaCollection.found(), GachaCollection.size()], "tag_color": Color(1.0, 0.75, 0.3)}


func marker_position() -> Vector3:
	return global_position + global_basis * Vector3(0.0, 1.45, 0.0)


func marker_radius() -> float:
	return 0.9


func interact(player: Node) -> void:
	GachaAlbum.open_for(player)


## Puts out whatever's come in since last time, and takes in what's gone (a
## new run).
func refresh() -> void:
	var sets := GachaSets.ids()
	for row in sets.size():
		# The first set's at the top, in the light.
		var y := _shelf_y(row)
		var things := GachaSets.items(sets[row])
		for col in things.size():
			var id: String = things[col]
			var here := GachaCollection.count(id) > 0
			if _shown.get(id) == here:
				continue
			_shown[id] = here
			var old := _show.get_node_or_null(id)
			if old:
				old.free()
			var piece: Node3D = _toy(id) if here else _gap()
			piece.name = id
			piece.position = Vector3((col - (things.size() - 1) / 2.0) * (WIDTH - 0.24) / things.size(), y, -DEPTH / 2.0 + 0.02)
			_show.add_child(piece)
		_award("gold_%d" % row, GachaCollection.is_finished(sets[row]), _gold_edge.bind(y))
	_award("cat", GachaCollection.is_complete(), _gold_cat)


func _shelf_y(row: int) -> float:
	return FOOT + SHELF * (GachaSets.SETS.size() - 1 - row) + 0.012


func _award(key: String, won: bool, make: Callable) -> void:
	var node := _show.get_node_or_null(key)
	if won and node == null:
		node = make.call()
		node.name = key
		_show.add_child(node)
	elif not won and node:
		node.free()


func _toy(id: String) -> Node3D:
	var toy := GachaToys.make(id)
	toy.scale = Vector3.ONE * TOY
	toy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	toy.visibility_range_end = 14.0
	return toy


## An empty stand with a tag on it.
func _gap() -> Node3D:
	var root := Node3D.new()
	var batch := MeshBatch.new()
	batch.cylinder(MegablockKit.flat(Color(0.16, 0.12, 0.13), 0.6), 0.07, 0.014, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.007, 0.0)), true, false, 18)
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0.0, 0.065, 0.02))
	batch.box(MegablockKit.flat(Color(0.6, 0.53, 0.42), 0.95), Vector3(0.09, 0.1, 0.004), lean, false)
	var mesh := batch.build(root, "Tag", false)
	mesh.visibility_range_end = 14.0
	var mark := GachaKit.words(root, "?", lean * Vector3(0.0, 0.0, 0.004), 0.0, 0.06, Color(0.3, 0.16, 0.18), false, false)
	mark.rotation.x = -0.25
	mark.visibility_range_end = 7.0
	return root


func _gold_edge(y: float) -> Node3D:
	var root := Node3D.new()
	var batch := MeshBatch.new()
	batch.box(MegablockKit.glow(Color(1.0, 0.66, 0.18), 1.1), Vector3(WIDTH - 0.12, 0.022, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.0, y - 0.012, 0.006)), false)
	batch.build(root, "Edge", false)
	return root


func _gold_cat() -> Node3D:
	var cat := GachaToys.make("cat")
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.68, 0.24)
	gold.metallic = 0.75
	gold.roughness = 0.24
	gold.emission_enabled = true
	gold.emission = Color(0.55, 0.28, 0.04)
	gold.emission_energy_multiplier = 0.5
	cat.material_override = gold
	cat.scale = Vector3.ONE * 0.75
	cat.position = Vector3(0.0, height() + 0.06, -DEPTH / 2.0)
	return cat


func _build_case() -> void:
	var batch := MeshBatch.new()
	var wood := BoozerKit.wood(Color(0.62, 0.32, 0.24))
	var red := FurnitureKit.paint(Color(0.5, 0.05, 0.06))
	var tall := height()
	var mid := -DEPTH / 2.0
	var at := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.bevel_box(red, Vector3(WIDTH + 0.08, FOOT - 0.03, DEPTH + 0.04), at.call(0.0, (FOOT - 0.03) / 2.0, mid), 0.02)
	for k in 3:
		batch.box(wood, Vector3(WIDTH / 3.0 - 0.06, FOOT - 0.16, 0.02), at.call((k - 1) * WIDTH / 3.0, FOOT / 2.0, 0.025), false)
		batch.cylinder(BoozerKit.brass(), 0.022, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3((k - 1) * WIDTH / 3.0, FOOT / 2.0 + 0.04, 0.045)))
	batch.add_solid(Vector3(WIDTH, tall, DEPTH), at.call(0.0, tall / 2.0, mid))
	batch.box(MegablockKit.flat(Color(0.86, 0.72, 0.6), 0.85), Vector3(WIDTH - 0.04, tall - FOOT, 0.02), at.call(0.0, (tall + FOOT) / 2.0, -DEPTH + 0.02), false)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.025, -DEPTH + 0.025]:
			batch.box(red, Vector3(0.06, tall - FOOT + 0.06, 0.05), at.call(s * (WIDTH / 2.0 - 0.03), (tall + FOOT) / 2.0, z), false)
	batch.bevel_box(red, Vector3(WIDTH + 0.12, 0.09, DEPTH + 0.08), at.call(0.0, tall + 0.045, mid), 0.02, false)
	for row in GachaSets.SETS.size():
		var y := _shelf_y(row)
		batch.box(wood, Vector3(WIDTH - 0.1, 0.022, DEPTH - 0.05), at.call(0.0, y - 0.011, mid), false)
		# A lamp under the shelf above, along the front.
		batch.box(MegablockKit.glow(Color(1.0, 0.82, 0.6), 1.5), Vector3(WIDTH - 0.3, 0.012, 0.02), at.call(0.0, y + SHELF - 0.034, -0.045), false)
	batch.build(self, "Case")
	var glass := MeshBatch.new()
	glass.quad(GachaKit.clear(), Vector2(WIDTH - 0.1, tall - FOOT), at.call(0.0, (tall + FOOT) / 2.0, 0.0))
	glass.box(FurnitureKit.bright_metal(), Vector3(0.012, tall - FOOT, 0.01), at.call(0.0, (tall + FOOT) / 2.0, 0.002), false)
	glass.build(self, "Glass", false)
	# The sets' names, on the edges of their shelves.
	var plates := MeshBatch.new()
	var sets := GachaSets.ids()
	for row in sets.size():
		var edge := Vector3(-WIDTH / 2.0 + 0.32, _shelf_y(row) - 0.014, 0.016)
		plates.box(MegablockKit.flat((GachaSets.SETS[sets[row]]["tone"] as Color).darkened(0.35), 0.5), Vector3(0.46, 0.062, 0.008), Transform3D(Basis.IDENTITY, edge), false)
		var plate := GachaKit.words(self, GachaSets.SETS[sets[row]]["kanji"], edge + Vector3(0.0, 0.0, 0.006), 0.0, 0.044, GachaKit.CREAM)
		plate.visibility_range_end = 8.0
	plates.build(self, "Plates", false)

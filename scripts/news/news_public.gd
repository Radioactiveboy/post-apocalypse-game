class_name NewsPublic
extends RefCounted
## The Administration's own screens round the atrium: a big one on each face
## of a pillar, so there's always one to walk towards and one to walk away
## from, under a bit of tiled eave to keep the drips off.

## [side, X along it] of each pillar.
const PILLARS: Array[Vector2] = [Vector2(0, 16.0), Vector2(2, -16.0)]
const HALF := 0.6
const HEIGHT := 4.55
const SIZE := Vector2(1.9, 1.07)
const LEAN := 0.16


static func build(block: Megablock) -> void:
	for i in PILLARS.size():
		var root := Node3D.new()
		root.name = "PublicScreen%d" % (i + 1)
		root.transform = Megablock.side_frame(int(PILLARS[i].x)) * Transform3D(Basis.IDENTITY, Vector3(PILLARS[i].y, 0.0, Megablock.PILLAR_Z))
		block.add_child(root)
		var tv := NewsTv.new()
		tv.name = "Televisions"
		tv.loudness = -9.0
		tv.reach = 11.0
		tv.position = Vector3(0.0, HEIGHT, 0.0)
		root.add_child(tv)
		var batch := MeshBatch.new()
		for turn: float in [0.0, PI]:
			_screen(root, tv, batch, Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
		batch.build(root, "Frame", false)


static func _screen(root: Node3D, tv: NewsTv, batch: MeshBatch, face: Transform3D) -> void:
	var iron := FurnitureKit.black_iron()
	var rust := NewsKit.rusty()
	var out := HALF + 0.42
	var at := func(x: float, y: float, z: float, lean := 0.0) -> Transform3D: return face * Transform3D(Basis(Vector3.RIGHT, lean), Vector3(x, y, z))
	tv.set_at(batch, at.call(0.0, HEIGHT, out, LEAN), SIZE, "", NewsTv.WHOLE, 0.14, root)
	# Arms off a band round the pillar.
	for y: float in [HEIGHT - 0.32, HEIGHT + 0.36]:
		batch.box(rust, Vector3(1.26, 0.12, 0.05), at.call(0.0, y, HALF + 0.02), false)
		for x: float in [-0.42, 0.42]:
			batch.box(iron, Vector3(0.07, 0.07, 0.42), at.call(x, y, HALF + 0.17), false)
	# The eave, and the plate under the screen.
	var top := HEIGHT + SIZE.y / 2.0 + 0.3
	batch.box(rust, Vector3(SIZE.x + 0.5, 0.03, 0.86), at.call(0.0, top, HALF + 0.38, 0.3), false)
	for k in 11:
		batch.rod(iron, 0.028, at.call(-1.15 + k * 0.23, 0.0, 0.0) * Vector3(0.0, top + 0.15, HALF), at.call(-1.15 + k * 0.23, 0.0, 0.0) * Vector3(0.0, top - 0.1, HALF + 0.8))
	batch.box(iron, Vector3(1.5, 0.24, 0.04), at.call(0.0, HEIGHT - SIZE.y / 2.0 - 0.34, out + 0.02, LEAN), false)
	NewsKit.hang(batch, face * Vector3(0.7, HEIGHT - 0.4, HALF + 0.05), face * Vector3(0.52, 2.5, HALF + 0.04), 0.06, 0.014, NewsKit.cable())
	var plate := Label3D.new()
	plate.text = "官報  OFFICIAL"
	plate.font = load(NewsKit.FONTS % NewsKit.HEAVY)
	plate.font_size = 64
	plate.pixel_size = 0.0021
	plate.modulate = NewsReel.GOLD
	plate.outline_size = 0
	plate.transform = at.call(0.0, HEIGHT - SIZE.y / 2.0 - 0.34, out + 0.045, LEAN)
	root.add_child(plate)

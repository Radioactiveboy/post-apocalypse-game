class_name NewsBoard
extends Area3D
## The public screen outside the Kawaraban, on two posts under its own little
## tiled roof, where the Shogun's orders used to be nailed up. It has today's
## top story on it: the headline, large, and its picture. Read it and the page
## opens (NewsReader), but only the front. The rest is on a tile.
## Built facing +Z, its feet at the origin.

const TITLE := "Today's top story"
const PANEL := Vector2(1.2, 1.12)
const PANEL_Y := 1.42

var _pasted: Node3D
var _number := -1


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.4, 1.8, 1.2)
	var reach := CollisionShape3D.new()
	reach.shape = shape
	reach.position = Vector3(0.0, 1.1, 0.5)
	add_child(reach)
	var batch := MeshBatch.new()
	var wood := BoozerKit.wood(Color(0.42, 0.36, 0.32), 0.85)
	for side: float in [-1.0, 1.0]:
		batch.box(wood, Vector3(0.1, 2.4, 0.1), Transform3D(Basis.IDENTITY, Vector3(side * 0.66, 1.2, 0.0)))
		# Stones round the feet, so it stops falling on customers.
		for k in 3:
			batch.box(MegablockKit.concrete(), Vector3(0.17, 0.13, 0.15), Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(side * 0.66 + (k - 1) * 0.13, 0.065, 0.1 - (k % 2) * 0.2)), false)
	batch.box(wood, Vector3(PANEL.x + 0.1, PANEL.y + 0.1, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, PANEL_Y, 0.0)))
	batch.box(wood, Vector3(1.6, 0.08, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.32, 0.0)), false)
	NewsShop.tiled_roof(batch, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.68, 0.0)), 1.9, 0.36, 0.46)
	NewsShop.tiled_roof(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 2.68, 0.0)), 1.9, 0.36, 0.46)
	# The screen's let into the old board, wired down one post.
	batch.bevel_box(NewsKit.casing(), Vector3(PANEL.x + 0.02, PANEL.y + 0.02, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, PANEL_Y, 0.03)), 0.012, false)
	NewsKit.hang(batch, Vector3(0.55, PANEL_Y - 0.5, -0.03), Vector3(0.72, 0.02, -0.12), 0.02, 0.014)
	batch.bevel_box(FurnitureKit.paint(Color(0.2, 0.17, 0.1)), Vector3(0.24, 0.32, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.4, PANEL_Y - 0.1, -0.08)), 0.015, false)
	NewsKit.strip(batch, 4, Transform3D(Basis(Vector3.UP, PI), Vector3(-0.3, PANEL_Y, -0.155)), 1.0)
	batch.build(self, "Board")


## Puts an edition's top story up.
func paste(edition: Dictionary) -> void:
	if edition.is_empty() or int(edition["no"]) == _number:
		return
	_number = int(edition["no"])
	if _pasted:
		_pasted.queue_free()
	_pasted = Node3D.new()
	_pasted.name = "Pasted"
	add_child(_pasted)
	var lead := NewsDesk.lead(edition)
	var batch := MeshBatch.new()
	var z := 0.058
	var at := func(x: float, y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x, PANEL_Y + y, z))
	batch.quad(MegablockKit.flat(NewsKit.NIGHT, 0.2), PANEL * 0.96, at.call(0.0, 0.0))
	batch.quad(MegablockKit.glow(NewsKit.HOT, 0.75), Vector2(PANEL.x * 0.96, 0.15), at.call(0.0, 0.46) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.002)))
	batch.quad_from_sheet(NewsKit.print_of("cuts/%s.png" % lead["art"], 1.0), Vector2(0.84, 0.56), at.call(-0.13, -0.23) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.002)), Rect2(0.0, 0.06, 1.0, 0.88))
	batch.build(_pasted, "Page", false)
	var front := z + 0.006
	NewsKit.words(_pasted, "瓦版", Vector3(-0.42, PANEL_Y + 0.46, front), 0.0, 0.12, NewsKit.NIGHT)
	NewsKit.words(_pasted, "THE DAILY TILE", Vector3(0.12, PANEL_Y + 0.46, front), 0.0, 0.1, NewsKit.NIGHT, NewsKit.TECH)
	var kanji: String = lead["kanji"]
	NewsKit.words(_pasted, kanji, Vector3(0.44, PANEL_Y - 0.09, front), 0.0, minf(0.2, 0.86 / kanji.length()), NewsKit.HOT, NewsKit.HEAVY, true)
	var head := NewsKit.words(_pasted, lead["head"], Vector3(-0.13, PANEL_Y + 0.22, front), 0.0, 0.105, Color(0.86, 0.94, 0.92), NewsKit.TECH)
	head.name = "Headline"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.line_spacing = -26.0
	# As large as goes in two or three lines.
	while true:
		head.width = 0.82 / head.pixel_size
		var lines := ceilf(head.font.get_multiline_string_size(head.text, HORIZONTAL_ALIGNMENT_CENTER, head.width, 128).y / head.font.get_height(128))
		if lines * (head.font.get_height(128) + head.line_spacing) * head.pixel_size < 0.26 or head.pixel_size < 0.0003:
			break
		head.pixel_size *= 0.95


func prompt() -> String:
	return "[E] %s" % TITLE


func prompt_info() -> Dictionary:
	return {"verb": "Read", "name": TITLE, "tag": "", "tag_color": Color.WHITE}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, PANEL_Y, 0.1))


func interact(player: Node) -> void:
	NewsReader.open_board(player)

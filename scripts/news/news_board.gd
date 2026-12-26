class_name NewsBoard
extends Area3D
## The notice board outside the Kawaraban, on two posts under its own little
## tiled roof, as the Shogun's orders used to be. Fude pastes up today's
## front page every morning: the headline, large, and its woodcut. Read it
## and the page opens (NewsReader), but only the front. The rest is two Kin.
## Built facing +Z, its feet at the origin.

const TITLE := "Today's front page"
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
	# The back gets whatever's left over.
	var behind := Basis(Vector3.UP, PI)
	NewsKit.strip(batch, 4, Transform3D(behind * Basis(Vector3.BACK, 0.04), Vector3(0.42, PANEL_Y, -0.03)), 1.1)
	for i in 3:
		NewsKit.front(batch, i * 2 + 1, Transform3D(behind * Basis(Vector3.BACK, 0.05 * (i - 1)), Vector3(0.08 - i * 0.24, PANEL_Y + 0.16 - (i % 2) * 0.3, -0.029 - i * 0.002)), NewsKit.SHEET)
	batch.build(self, "Board")


## Pastes up an edition's front, over yesterday's.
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
	var z := 0.03
	# A corner of yesterday's.
	batch.quad(MegablockKit.flat(Color(0.26, 0.21, 0.14), 0.98), PANEL * 0.97, Transform3D(Basis(Vector3.BACK, 0.035), Vector3(0.01, PANEL_Y - 0.01, z)))
	batch.quad(MegablockKit.flat(Color(0.5, 0.44, 0.32), 0.98), PANEL * 0.96, Transform3D(Basis(Vector3.BACK, -0.008), Vector3(0.0, PANEL_Y, z + 0.004)))
	var picture := NewsKit.print_of("cuts/%s.jpg" % lead["art"], 0.0, false, Color(0.78, 0.7, 0.55))
	batch.quad_from_sheet(picture, Vector2(0.8, 0.6), Transform3D(Basis(Vector3.BACK, -0.008), Vector3(-0.13, PANEL_Y - 0.17, z + 0.008)), Rect2(0.0, 0.0, 1.0, 1.0))
	batch.box(MegablockKit.flat(Color(0.05, 0.045, 0.04), 0.95), Vector3(0.2, 0.36, 0.002), Transform3D(Basis.IDENTITY, Vector3(0.42, PANEL_Y + 0.33, z + 0.008)), false)
	batch.build(_pasted, "Page", false)
	var ink := Color(0.05, 0.04, 0.035)
	NewsKit.words(_pasted, "瓦版", Vector3(0.42, PANEL_Y + 0.33, z + 0.014), 0.0, 0.16, Color(0.8, 0.75, 0.62), NewsKit.BRUSH, true)
	var kanji: String = lead["kanji"]
	NewsKit.words(_pasted, kanji, Vector3(0.42, PANEL_Y - 0.19, z + 0.012), 0.0, minf(0.21, 0.62 / kanji.length()), ink, NewsKit.MINCHO, true)
	NewsKit.words(_pasted, "The Daily Tile", Vector3(-0.13, PANEL_Y + 0.44, z + 0.012), 0.0, 0.13, ink, NewsKit.FRAKTUR)
	var head := NewsKit.words(_pasted, lead["head"], Vector3(-0.13, PANEL_Y + 0.25, z + 0.012), 0.0, 0.092, ink, NewsKit.BOLD)
	head.name = "Headline"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.line_spacing = -26.0
	# As large as goes in two or three lines.
	while true:
		head.width = 0.8 / head.pixel_size
		var lines := ceilf(head.font.get_multiline_string_size(head.text, HORIZONTAL_ALIGNMENT_CENTER, head.width, 128).y / head.font.get_height(128))
		if lines * (head.font.get_height(128) + head.line_spacing) * head.pixel_size < 0.24 or head.pixel_size < 0.0003:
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

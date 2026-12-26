class_name DagMartKit
extends RefCounted
## What the Dag-Mart (DagMart) is stocked and signed with: packets, tins and
## bottles off one printed sheet, shelves full of them, and its signs and
## posters off another. tools/dagmart/art.py paints both sheets.
##
## A product is named by its cell on the sheet, Vector2i(column, row): row 0 is
## cans, 1 bottles, 2 bento, 3 sandwiches and rice balls, 4 bags, 5 boxes and
## noodle cups, 6 tins and jugs, 7 magazines.

const DIR := "res://assets/dagmart/"
const CELL := 192.0
const GRID := 8.0
const SIGN_SHEET := 2048.0
## Where each sign is on its sheet, in pixels (SIGNS in tools/dagmart/art.py).
const SIGNS: Dictionary[String, Rect2] = {
	"fascia": Rect2(0, 0, 2048, 320), "blade": Rect2(0, 320, 288, 1088), "billboard": Rect2(288, 320, 1024, 688),
	"overtime": Rect2(1312, 320, 368, 512), "hiring": Rect2(1680, 320, 368, 512), "rice": Rect2(1312, 832, 368, 512), "law": Rect2(1680, 832, 368, 512),
	"rota": Rect2(288, 1008, 368, 512), "bento": Rect2(656, 1008, 656, 112), "drinks": Rect2(656, 1120, 656, 112), "goods": Rect2(656, 1232, 656, 112), "snacks": Rect2(656, 1344, 656, 112),
	"counter": Rect2(0, 1536, 1400, 256), "hot": Rect2(1400, 1536, 560, 128), "closed": Rect2(1400, 1664, 256, 128), "screen": Rect2(1656, 1664, 256, 224),
	"staff": Rect2(0, 1792, 256, 256), "mat": Rect2(256, 1792, 512, 256), "receiving": Rect2(768, 1792, 632, 160), "talkers": Rect2(1312, 1376, 720, 96),
}
const TALKERS := 6

## The part of its cell each row's picture fills, and its real width and depth
## in metres (the height follows). Rice balls, noodle cups and jugs share a row
## with something else: SHAPES_RIGHT is for the cells from that column on.
const SHAPES: Array[Array] = [
	[Rect2(46, 14, 100, 172), 0.068, 0.05], [Rect2(56, 4, 80, 182), 0.08, 0.05], [Rect2(4, 40, 184, 124), 0.24, 0.045], [Rect2(10, 30, 172, 146), 0.17, 0.07],
	[Rect2(24, 10, 144, 174), 0.17, 0.05], [Rect2(14, 8, 164, 178), 0.15, 0.07], [Rect2(26, 40, 140, 146), 0.095, 0.06], [Rect2(26, 4, 140, 184), 0.21, 0.01],
]
const SHAPES_RIGHT: Dictionary[int, Array] = {
	3: [4, [Rect2(18, 16, 156, 160), 0.105, 0.05]],
	5: [6, [Rect2(24, 20, 144, 166), 0.115, 0.07]],
	6: [4, [Rect2(38, 8, 114, 178), 0.13, 0.07]],
}
## The colour of each product's sides, cell by cell.
const SIDES: Array[String] = [
	"8d1e15", "c9a518", "2e1b11", "8e6d4a", "3d6d2f", "5f9e53", "aab3b8", "b79b47",
	"85a3b1", "603b16", "587123", "bd6d16", "a9b3b9", "21100d", "487896", "a65822",
	"1c110f", "1c110f", "1c110f", "1c110f", "1c110f", "1c110f", "1c110f", "1c110f",
	"e8dcc0", "e8dcc0", "e8dcc0", "e8dcc0", "1a241c", "1a241c", "1a241c", "1a241c",
	"f3a02a", "1f6b4a", "b3261b", "e9a8b8", "7a5aa8", "2f7fb4", "5a3a1c", "e6e0d0",
	"f6f1e4", "e8b43a", "58a0d0", "1d1a18", "f6f1e4", "cfe6e0", "e6e1d5", "e6e1d5",
	"7b1a13", "446b85", "a07328", "154a33", "a7a49b", "9b6176", "5b843d", "98531d",
	"f3d24a", "e9b0bf", "23272b", "7fb8d8", "b3261b", "e6e0d0", "4a3a7a", "f6f1e4",
]
## Rows whose pictures don't fill a rectangle: what's behind them is a
## narrower block, so its corners don't show.
const ROUNDED: Array[int] = [0, 1, 3, 4, 6]

const WHITE := Color(0.62, 0.63, 0.59)
const AMBER := Color(0.85, 0.42, 0.05)
const OX := Color(0.42, 0.03, 0.02)
const IRON := Color(0.05, 0.048, 0.045)

static var _made: Dictionary[String, Material] = {}


# --- Materials ------------------------------------------------------------------

## The printed fronts of the goods, cut out.
static func goods() -> StandardMaterial3D:
	if not _made.has("goods"):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(DIR + "products.png")
		material.albedo_color = Color(0.86, 0.86, 0.86)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.5
		material.roughness = 0.45
		_made["goods"] = material
	return _made["goods"]


## Their sides: one material, coloured by the vertex.
static func card() -> StandardMaterial3D:
	if not _made.has("card"):
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.6
		_made["card"] = material
	return _made["card"]


## The sign sheet as print (`strength` 0), or lit from behind.
static func print_sheet(strength := 0.0) -> StandardMaterial3D:
	var key := "signs_%.2f" % strength
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(DIR + "signs.jpg")
		material.roughness = 0.6
		if strength > 0.0:
			material.albedo_color = Color(0.35, 0.35, 0.35)
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission = Color.BLACK
			material.emission_energy_multiplier = strength
		_made[key] = material
	return _made[key]


## Enamelled steel, wiped down never: yellow, greasy, run and chipped.
## `scale` is how many times the dirt repeats in a metre.
static func enamel(color: Color = WHITE, scale := 0.42) -> StandardMaterial3D:
	var key := "enamel_%s_%.2f" % [color.to_html(), scale]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(DIR + "grime.jpg")
		material.albedo_color = color
		material.roughness = 0.55
		# Mapped by where it is, so nothing repeats from one part to the next.
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * scale
		_made[key] = material
	return _made[key]


# --- Signs ----------------------------------------------------------------------

## One of SIGNS, `width` metres across, facing +Z of `xform`.
static func sign_quad(batch: MeshBatch, what: String, width: float, xform: Transform3D, strength := 0.0) -> void:
	var at := SIGNS[what]
	batch.quad_from_sheet(print_sheet(strength), Vector2(width, width * at.size.y / at.size.x), xform, Rect2(at.position / SIGN_SHEET, at.size / SIGN_SHEET))


## A sign on a box `depth` deep, its face `depth` out from `xform`.
static func sign_box(batch: MeshBatch, what: String, width: float, depth: float, xform: Transform3D, strength := 0.0, rim := 0.04) -> void:
	var at := SIGNS[what]
	var height := width * at.size.y / at.size.x
	batch.bevel_box(enamel(IRON), Vector3(width + rim * 2.0, height + rim * 2.0, depth), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, depth / 2.0 - 0.006)), 0.012, false)
	sign_quad(batch, what, width, xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, depth)), strength)


# --- Goods ----------------------------------------------------------------------

static func _shape(cell: Vector2i) -> Array:
	if SHAPES_RIGHT.has(cell.y) and cell.x >= int(SHAPES_RIGHT[cell.y][0]):
		return SHAPES_RIGHT[cell.y][1]
	return SHAPES[cell.y]


## Width, height and depth in metres.
static func size_of(cell: Vector2i) -> Vector3:
	var shape := _shape(cell)
	var crop: Rect2 = shape[0]
	var width: float = shape[1]
	return Vector3(width, width * crop.size.y / crop.size.x, shape[2])


## One product standing on `foot` (its front at the bottom, in the middle),
## facing +Z of it.
static func product(batch: MeshBatch, cell: Vector2i, foot: Transform3D, flat := false) -> void:
	var size := size_of(cell)
	var crop: Rect2 = _shape(cell)[0]
	var uv := Rect2((Vector2(cell) * CELL + crop.position) / (CELL * GRID), crop.size / (CELL * GRID))
	batch.quad_from_sheet(goods(), Vector2(size.x, size.y), foot * Transform3D(Basis.IDENTITY, Vector3(0.0, size.y / 2.0, 0.0)), uv)
	if flat:
		return
	var inset := Vector2(0.62, 0.8) if cell.y in ROUNDED else Vector2(0.98, 0.98)
	if cell.y == 3:
		inset = Vector2(0.45, 0.4)
	batch.box(card(), Vector3(size.x * inset.x, size.y * inset.y, size.z), foot * Transform3D(Basis.IDENTITY, Vector3(size.x * (0.2 if cell.y == 3 and cell.x < 4 else 0.0), size.y * inset.y / 2.0, -size.z / 2.0 - 0.003)), false, Color(SIDES[cell.y * 8 + cell.x]))


## Fills `length` metres of a shelf with `cells`, a few of each side by side.
## `xform` is the left-hand end of the shelf's front edge, on its top, facing
## +Z. `gaps` is the chance that one's sold; `deep` how many stand one behind
## another; `tags` puts tickets along the edge.
static func stock_shelf(batch: MeshBatch, rng: RandomNumberGenerator, xform: Transform3D, length: float, cells: Array[Vector2i], gaps := 0.1, deep := 2, flat := false, tags := true) -> void:
	var x := 0.02
	var turn := rng.randi() % cells.size()
	while true:
		var cell := cells[turn % cells.size()]
		turn += 1
		var size := size_of(cell)
		var step := size.x + 0.012
		if x + step > length:
			break
		var start := x
		for i in rng.randi_range(2, 4):
			if x + step > length:
				break
			for k in deep:
				# (From the back, so what's gone is gone from the front.)
				if k == 0 and rng.randf() < gaps:
					continue
				var at := Vector3(x + step / 2.0, 0.0, -0.025 - k * (size.z + 0.012) + rng.randf_range(-0.006, 0.006))
				product(batch, cell, xform * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.05, 0.05) * (1.0 + gaps * 9.0)), at), flat)
			x += step
		var end := x
		if rng.randf() < gaps:
			x += step * rng.randi_range(1, 4)  # Sold out, or never came.
		if tags:
			ticket(batch, rng.randi() % TALKERS, xform * Transform3D(Basis.IDENTITY, Vector3((start + end) / 2.0, -0.025, 0.012)))


## A price ticket on a shelf's edge.
static func ticket(batch: MeshBatch, which: int, xform: Transform3D, height := 0.055) -> void:
	var sheet := SIGNS["talkers"]
	var wide := sheet.size.x / TALKERS
	batch.quad_from_sheet(print_sheet(), Vector2(height * wide / sheet.size.y, height), xform, Rect2((sheet.position + Vector2(wide * which, 0.0)) / SIGN_SHEET, Vector2(wide, sheet.size.y) / SIGN_SHEET))

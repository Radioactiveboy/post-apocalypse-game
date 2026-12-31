class_name ResidentsKit
extends RefCounted
## Parts for the Residents' Association (Residents): the sheet of notices,
## slips and painted signs (assets/residents/papers.jpg, drawn by
## tools/residents/make_papers.py), files by the armful, lettering in its own
## two fonts, tatami and the tiled eave.
##
## The fonts hold only the characters scripts/residents/ uses. After writing
## new Japanese there, run make_papers.py to add them.

const PAPERS := "res://assets/residents/papers.jpg"
const SUN := "res://assets/residents/sun.png"
const SIGN_FONT := "res://assets/fonts/ZenAntique-Residents.ttf"
const HAND_FONT := "res://assets/fonts/KleeOne-Residents.ttf"
const SHEET_SIZE := 2048.0
## Where things are on the sheet, in pixels: the first of a row, and how many.
const SHEET := {
	"missing": [Rect2(0, 0, 256, 384), 8],
	"notice": [Rect2(0, 384, 256, 384), 8],
	"poster": [Rect2(0, 768, 384, 512), 5],
	"scroll": [Rect2(1920, 768, 128, 512), 1],
	"signboard": [Rect2(0, 1280, 2048, 400), 1],
	"plate": [Rect2(368, 1680, 360, 184), 3],
	"kind": [Rect2(368, 1864, 184, 184), 6],
}

const CELADON := Color(0.2, 0.33, 0.26)
const MARIGOLD := Color(0.95, 0.6, 0.16)
const CREAM := Color(0.5, 0.45, 0.32)
const INK := Color(0.08, 0.055, 0.045)
const RED := Color(0.5, 0.07, 0.04)
const LAMP := Color(1.0, 0.7, 0.38)
## File covers: buff, more buff, and the odd colour somebody once had a system for.
const FILES: Array[Color] = [
	Color(0.42, 0.33, 0.2), Color(0.36, 0.28, 0.17), Color(0.47, 0.4, 0.27), Color(0.4, 0.31, 0.21),
	Color(0.17, 0.25, 0.2), Color(0.34, 0.12, 0.08), Color(0.16, 0.2, 0.28), Color(0.44, 0.31, 0.1),
]
const PAPER_EDGE := Color(0.36, 0.32, 0.23)
const WEAR_PIXELS := 256

static var _made: Dictionary[String, Material] = {}
static var _wear_texture: ImageTexture


## The sheet as a material. `lit` gives it a little light of its own, for signs.
static func sheet(lit := 0.0) -> StandardMaterial3D:
	var key := "sheet_%.2f" % lit
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(PAPERS)
		material.albedo_color = Color(0.68, 0.66, 0.62)
		material.roughness = 0.9
		if lit > 0.0:
			material.emission_enabled = true
			material.emission_texture = load(PAPERS)
			material.emission_energy_multiplier = lit
		_made[key] = material
	return _made[key]


## Whereabouts on the sheet `kind` number `index` is, 0 to 1.
static func uv(kind: String, index := 0) -> Rect2:
	var pixels := region(kind, index)
	return Rect2(pixels.position / SHEET_SIZE, pixels.size / SHEET_SIZE)


static func region(kind: String, index := 0) -> Rect2:
	var entry: Array = SHEET[kind]
	var first: Rect2 = entry[0]
	first.position.x += first.size.x * (index % int(entry[1]))
	return first


## The same for the screens.
static func picture(kind: String, index := 0) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = load(PAPERS)
	atlas.region = region(kind, index)
	return atlas


## Pins something off the sheet up, `width` across, facing `rot_y_deg`, a
## little crooked if `tilt`.
static func pin(batch: MeshBatch, kind: String, index: int, pos: Vector3, rot_y_deg: float, width: float, tilt := 0.0) -> void:
	var size := region(kind, index).size
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Basis(Vector3.BACK, tilt)
	batch.quad_from_sheet(sheet(), Vector2(width, width * size.y / size.x), Transform3D(basis, pos), uv(kind, index))


## Plain matt colour per vertex, so that a room full of files is one mesh.
static func paper() -> StandardMaterial3D:
	if not _made.has("paper"):
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.95
		_made["paper"] = material
	return _made["paper"]


## Paint, plaster or lino of `color` nobody's had the money to do again in forty
## years: faded, streaked with damp, and off altogether in patches.
## Mapped by where it is, so nothing repeats from one part to the next.
static func aged(color: Color, roughness := 0.75) -> StandardMaterial3D:
	var key := "aged_%s_%.2f" % [color.to_html(), roughness]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = _wear()
		material.albedo_color = color
		material.roughness = roughness
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.4
		_made[key] = material
	return _made[key]


static func _wear() -> ImageTexture:
	if _wear_texture == null:
		var patch := _noise(44, 0.016, 4, 0.5)
		var streak := _noise(45, 0.12, 1, 0.5, 15)
		var fine := _noise(46, 0.45, 1, 0.5)
		var flakes := _noise(47, 0.015, 6, 0.62)
		var image := Image.create(WEAR_PIXELS, WEAR_PIXELS, false, Image.FORMAT_RGB8)
		for x in WEAR_PIXELS:
			for y in WEAR_PIXELS:
				var grain := _at(fine, x, y)
				var level := 0.86 + _at(patch, x, y) * 0.28 + grain * 0.05
				level -= maxf(_at(streak, x, y) - 0.15, 0.0) * 0.35
				level = clampf(level, 0.5, 1.0) * 0.9
				# Flaked off, down to whatever's black underneath.
				level *= lerpf(1.0, 0.42, smoothstep(0.26, 0.29, _at(flakes, x, y) + grain * 0.05))
				image.set_pixel(x, y, Color(level, level * lerpf(0.88, 1.0, level), level * lerpf(0.7, 0.99, level)))
		image.generate_mipmaps()
		_wear_texture = ImageTexture.create_from_image(image)
	return _wear_texture


## Noise that joins up with itself at the edges, stretched down the picture
## `stretch` times over.
static func _noise(noise_seed: int, frequency: float, octaves: int, gain: float, stretch := 1) -> Image:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	noise.fractal_gain = gain
	var image := noise.get_seamless_image(WEAR_PIXELS, WEAR_PIXELS / stretch, false, false, 0.25, false)
	if stretch > 1:
		image.resize(WEAR_PIXELS, WEAR_PIXELS, Image.INTERPOLATE_CUBIC)
	return image


static func _at(image: Image, x: int, y: int) -> float:
	return image.get_pixel(x, y).r * 2.0 - 1.0


## A pile of files lying flat on `foot`, `tall` metres of them, squared up by
## somebody in a hurry.
static func pile(batch: MeshBatch, foot: Vector3, tall: float, rng: RandomNumberGenerator, size := Vector2(0.24, 0.32)) -> void:
	var y := foot.y
	var lean := Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
	while y < foot.y + tall:
		var thick := rng.randf_range(0.012, 0.055)
		var up := (y - foot.y) / maxf(tall, 0.4)
		var turn := Basis(Vector3.UP, rng.randf_range(-0.16, 0.16) + (PI / 2.0 if rng.randf() < 0.12 else 0.0))
		var at := Vector3(foot.x + lean.x * up + rng.randf_range(-0.012, 0.012), y + thick / 2.0, foot.z + lean.y * up + rng.randf_range(-0.012, 0.012))
		var cover := FILES[rng.randi() % FILES.size()] * rng.randf_range(0.75, 1.1)
		# Paper, between two covers.
		batch.box(paper(), Vector3(size.x - 0.014, thick, size.y - 0.014), Transform3D(turn, at), false, PAPER_EDGE * rng.randf_range(0.7, 1.05))
		for edge: float in [-1.0, 1.0]:
			batch.box(paper(), Vector3(size.x, 0.004, size.y), Transform3D(turn, at + Vector3(0.0, edge * thick / 2.0, 0.0)), false, cover)
		y += thick + 0.004


## Files stood on end along a shelf from `from`, `width` metres of them along
## +X of `basis`, spines toward its +Z.
static func shelve(batch: MeshBatch, from: Vector3, basis: Basis, width: float, tall: float, rng: RandomNumberGenerator) -> void:
	var x := 0.0
	while x < width - 0.03:
		var thick := minf(rng.randf_range(0.02, 0.07), width - x)
		if rng.randf() < 0.08:
			x += thick * 2.0
			continue
		var high := tall * rng.randf_range(0.78, 1.0)
		var tilt := basis * Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05) if rng.randf() < 0.3 else 0.0)
		var at := from + basis * Vector3(x + thick / 2.0, high / 2.0, rng.randf_range(-0.015, 0.015))
		batch.box(paper(), Vector3(thick - 0.003, high, 0.24), Transform3D(tilt, at), false, FILES[rng.randi() % FILES.size()] * rng.randf_range(0.75, 1.1))
		if thick > 0.035:
			batch.box(paper(), Vector3(thick * 0.6, high * 0.3, 0.003), Transform3D(tilt, at + basis * Vector3(0.0, high * 0.18, 0.1215)), false, PAPER_EDGE)
		x += thick


## A row of roof tiles along X from `x0` to `x1`, sloping from `high` (y, z)
## to `low`, turned up a little at the ends.
static func eave(batch: MeshBatch, x0: float, x1: float, high: Vector2, low: Vector2) -> void:
	var tile := MegablockKit.flat(Color(0.07, 0.15, 0.13), 0.4, 0.1)
	var ridge := MegablockKit.flat(Color(0.05, 0.1, 0.09), 0.45, 0.1)
	var timber := BoozerKit.wood(Color(0.34, 0.24, 0.18), 0.8)
	var count := roundi((x1 - x0) / 0.19)
	var middle := (x0 + x1) / 2.0
	for i in count + 1:
		var x := lerpf(x0, x1, float(i) / count)
		var lift := 0.15 * pow(absf(x - middle) / (x1 - middle), 5.0)
		batch.rod(tile, 0.062, Vector3(x, high.x + lift * 0.4, high.y), Vector3(x, low.x + lift, low.y), true)
		batch.cylinder(ridge, 0.072, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, low.x + lift, low.y - 0.01)), true, false, 12)
	batch.rod(ridge, 0.1, Vector3(x0 - 0.05, high.x + 0.05, high.y - 0.02), Vector3(x1 + 0.05, high.x + 0.05, high.y - 0.02), true)
	var slope := atan2(high.x - low.x, high.y - low.y)
	var run := Vector2(high.x - low.x, high.y - low.y).length()
	batch.box(timber, Vector3(x1 - x0 + 0.1, 0.05, run), Transform3D(Basis(Vector3.RIGHT, -slope), Vector3(middle, (high.x + low.x) / 2.0 - 0.09, (high.y + low.y) / 2.0)), false)
	# Rafter ends.
	for i in 11:
		var x := lerpf(x0 + 0.2, x1 - 0.2, i / 10.0)
		batch.rod(timber, 0.035, Vector3(x, high.x - 0.16, high.y), Vector3(x, low.x - 0.13, low.y + 0.06), true)


## Two-metre-odd of rice straw mat with a cloth edge, `size` across (X by Z).
static func tatami(batch: MeshBatch, centre: Vector3, size: Vector2, shade := 1.0) -> void:
	var straw := MegablockKit.flat(Color(0.36, 0.35, 0.19) * shade, 0.95)
	batch.box(straw, Vector3(size.x, 0.045, size.y), Transform3D(Basis.IDENTITY, centre), false)
	var along := size.x > size.y
	var edge := BoozerKit.wood(Color(0.2, 0.3, 0.22), 0.95)
	for side: float in [-1.0, 1.0]:
		var at := centre + (Vector3(0.0, 0.002, side * (size.y / 2.0 - 0.02)) if along else Vector3(side * (size.x / 2.0 - 0.02), 0.002, 0.0))
		batch.box(edge, Vector3(size.x, 0.045, 0.035) if along else Vector3(0.035, 0.045, size.y), Transform3D(Basis.IDENTITY, at), false)


## Lettering in the Association's own hands: brushed signs, or `hand`written.
static func lettering(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, hand := false, glow := false) -> Label3D:
	var label := BoozerKit.text(parent, words, pos, rot_y_deg, 64, color, glow, size / 64.0)
	label.font = load(HAND_FONT if hand else SIGN_FONT)
	label.visibility_range_end = 32.0
	return label

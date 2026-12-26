class_name NewsKit
extends RefCounted
## Paper for the Kawaraban (NewsShop): the printed sheets drawn by
## tools/news/paper_art.py, and things made out of them.

const DIR := "res://assets/news/"
const FONTS := "res://assets/news/fonts/%s.ttf"
const MINCHO := "ShipporiMincho-News"
const BRUSH := "YujiBoku-News"
const BOLD := "OldStandard-Bold"
const FRAKTUR := "UnifrakturMaguntia"
## fronts.jpg has six front pages, three by two; strips.jpg eight headlines.
const FRONTS := 6
const STRIPS := 8
## A paper on the counter, folded in half, and one opened out to dry.
const FOLDED := Vector2(0.3, 0.41)
const SHEET := Vector2(0.44, 0.605)

## What damp, smoke and hands do to newsprint. Nothing in here's white.
const STAINS: Array[Color] = [Color(0.72, 0.63, 0.48), Color(0.58, 0.48, 0.34), Color(0.66, 0.6, 0.5), Color(0.4, 0.32, 0.23)]

static var _made := {}


## A printed picture. `glow` is how much of it shows in the dark.
static func print_of(file: String, glow := 0.0, both_sides := false, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s_%.2f_%s_%s" % [file, glow, both_sides, tint.to_html()]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(DIR + file)
		material.albedo_color = tint
		material.roughness = 0.95
		if glow > 0.0:
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission_energy_multiplier = glow
		if both_sides:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if file.ends_with(".png"):
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.render_priority = 1
		_made[key] = material
	return _made[key]


static func newsprint() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.36, 0.3, 0.21), 0.98)


static func string() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.5, 0.38, 0.2), 0.95)


static func front_uv(which: int) -> Rect2:
	which = posmod(which, FRONTS)
	return Rect2(which % 3 / 3.0, which / 3 / 2.0, 1.0 / 3.0, 0.5)


static func strip_uv(which: int) -> Rect2:
	return Rect2(posmod(which, STRIPS) / float(STRIPS), 0.0, 1.0 / STRIPS, 1.0)


## A front page facing +Z of `xform`.
static func front(batch: MeshBatch, which: int, xform: Transform3D, size := FOLDED, both_sides := false) -> void:
	batch.quad_from_sheet(print_of("fronts.jpg", 0.0, both_sides, _stain(xform.origin)), size, xform, front_uv(which))


## Which of STAINS a sheet has, by where it is.
static func _stain(at: Vector3) -> Color:
	return STAINS[posmod(int(at.x * 37.0) + int(at.y * 53.0) + int(at.z * 71.0), STAINS.size())]


## A headline bill facing +Z of `xform`, four times as tall as it's wide.
static func strip(batch: MeshBatch, which: int, xform: Transform3D, height: float) -> void:
	batch.quad_from_sheet(print_of("strips.jpg", 0.0, false, _stain(xform.origin)), Vector2(height / 4.0, height), xform, strip_uv(which))


## A stack of folded papers, `height` tall, its foot at `xform` and today's
## front up. Tied both ways with string if it's a bundle.
static func stack(batch: MeshBatch, which: int, xform: Transform3D, height: float, tied: bool, rng: RandomNumberGenerator) -> void:
	# In a few slabs, none of them quite square with the next.
	var slabs := maxi(int(height / 0.03), 1)
	for i in slabs:
		var skew := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.03, 0.03)), Vector3(rng.randf_range(-0.006, 0.006), (i + 0.5) * height / slabs, rng.randf_range(-0.006, 0.006)))
		batch.box(newsprint() if i % 3 != 1 else MegablockKit.flat(Color(0.27, 0.22, 0.15), 0.98), Vector3(FOLDED.x, height / slabs - 0.005, FOLDED.y), xform * skew, false)
	front(batch, which, xform * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, height + 0.003, 0.0)))
	if not tied:
		return
	var out := FOLDED / 2.0 + Vector2(0.006, 0.006)
	var top := height + 0.008
	for pair: Array in [[Vector3(0.0, 0.0, out.y), Vector3(0.0, 0.0, -out.y)], [Vector3(out.x, 0.0, 0.0), Vector3(-out.x, 0.0, 0.0)]]:
		var up := Vector3.UP * top
		batch.rod(string(), 0.005, xform * pair[0], xform * (pair[0] + up))
		batch.rod(string(), 0.005, xform * (pair[0] + up), xform * (pair[1] + up))
		batch.rod(string(), 0.005, xform * (pair[1] + up), xform * pair[1])
	for side: float in [-1.0, 1.0]:
		batch.rod(string(), 0.005, xform * Vector3(0.0, top, 0.0), xform * Vector3(side * 0.05, top + 0.018, 0.035))


## Lettering in one of the paper's own fonts, `size` metres to the character.
static func words(parent: Node3D, text: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, face := MINCHO, upright := false, glow := false) -> Label3D:
	var lines := "\n".join(text.split("")) if upright else text
	var label := BoozerKit.text(parent, lines, pos, rot_y_deg, 128, color, glow, size / 128.0)
	label.font = load(FONTS % face)
	if upright:
		label.line_spacing = 128.0 * 1.02 - label.font.get_height(128)
	return label


static func sound(parent: Node3D, file: String, volume_db: float, reach: float, loop := false) -> AudioStreamPlayer3D:
	var player := WorldSounds.emitter(parent, volume_db, 0.0, reach)
	var stream := load("res://assets/audio/news/%s.ogg" % file) as AudioStreamOggVorbis
	if loop:
		stream = stream.duplicate() as AudioStreamOggVorbis
		stream.loop = true
	player.stream = stream
	player.play()
	return player

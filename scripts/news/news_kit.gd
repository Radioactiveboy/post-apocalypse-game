class_name NewsKit
extends RefCounted
## What the Kawaraban's made of (NewsShop): the screens, boards and signs
## drawn by tools/news/news_art.py, and things made out of them.

const DIR := "res://assets/news/"
const FONTS := "res://assets/news/fonts/%s.ttf"
const HEAVY := "DelaGothicOne-News"
const BRUSH := "YujiBoku-News"
const DOTS := "DotGothic16-News"
const TECH := "ChakraPetch-Bold"
const TEXT := "ChakraPetch-Medium"
## fronts.jpg has six front pages, three by two; strips.jpg eight headlines.
const FRONTS := 6
const STRIPS := 8

const TEAL := Color(0.25, 0.88, 0.82)
const HOT := Color(1.0, 0.24, 0.13)
const AMBER := Color(1.0, 0.69, 0.28)
const NIGHT := Color(0.02, 0.047, 0.058)

## A tile, lying down: how wide, thick and deep.
const TILE := Vector3(0.36, 0.035, 0.21)

static var _made := {}


## A picture on something. `glow` is how brightly it's lit from behind; with
## none it's only ink or paint.
static func print_of(file: String, glow := 0.0, both_sides := false) -> StandardMaterial3D:
	var key := "%s_%.2f_%s" % [file, glow, both_sides]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(DIR + file)
		material.roughness = 0.95
		if glow > 0.0:
			# All its light's its own: glass, with nothing of the room in it.
			material.albedo_color = Color(0.12, 0.12, 0.12)
			material.roughness = 0.6
			material.metallic_specular = 0.15
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission_energy_multiplier = glow
		if both_sides:
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		if file.ends_with(".png") and glow == 0.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.render_priority = 1
		_made[key] = material
	return _made[key]


## A front page printed in light on film you can see through.
static func film() -> StandardMaterial3D:
	if not _made.has("film"):
		var material := print_of("fronts.jpg", 0.75, true).duplicate() as StandardMaterial3D
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.5, 0.5, 0.5)
		material.emission_enabled = false
		_made["film"] = material
	return _made["film"]


static func casing() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.06, 0.065, 0.072), 0.55, 0.3)


static func rusty() -> StandardMaterial3D:
	return FurnitureKit.paint(Color(0.2, 0.095, 0.045))


static func cable() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.03, 0.03, 0.034), 0.7)


static func front_uv(which: int) -> Rect2:
	which = posmod(which, FRONTS)
	return Rect2(which % 3 / 3.0, which / 3 / 2.0, 1.0 / 3.0, 0.5)


## A headline down an LED board in its box, facing +Z of `xform`, `height`
## tall and a quarter of that across.
static func strip(batch: MeshBatch, which: int, xform: Transform3D, height: float) -> void:
	var size := Vector2(height / 4.0, height)
	batch.bevel_box(casing(), Vector3(size.x + 0.08, size.y + 0.08, 0.12), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.065)), 0.015, false)
	batch.quad_from_sheet(print_of("strips.jpg", 1.25), size, xform, Rect2(posmod(which, STRIPS) / float(STRIPS), 0.0, 1.0 / STRIPS, 1.0))


## A tile stood on its end, facing +Z of `xform`, showing front page `which`,
## or with its screen off for -1.
static func tile(batch: MeshBatch, which: int, xform: Transform3D) -> void:
	var size := Vector2(TILE.z, TILE.x) * 1.15
	batch.bevel_box(casing(), Vector3(size.x, size.y, TILE.y), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -TILE.y / 2.0)), 0.008, false)
	# The half-round it's held by, along the bottom this way up.
	batch.rod(FurnitureKit.paint(Color(0.3, 0.35, 0.42)), 0.024, xform * Vector3(-size.x / 2.0, -size.y / 2.0, -0.014), xform * Vector3(size.x / 2.0, -size.y / 2.0, -0.014), true)
	var screen := Vector2(size.x - 0.03, size.y - 0.07)
	var at := xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, 0.002))
	if which < 0:
		batch.quad(MegablockKit.flat(Color(0.012, 0.016, 0.018), 0.12), screen, at)
	else:
		batch.quad_from_sheet(print_of("fronts.jpg", 1.0), screen, at, front_uv(which))


## A cable hung between two points, in a few straight bits.
static func hang(batch: MeshBatch, from: Vector3, to: Vector3, sag: float, radius := 0.012, material: Material = null) -> void:
	var last := from
	for i in range(1, 9):
		var t := i / 8.0
		var next := from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		batch.rod(material if material else cable(), radius, last, next)
		last = next


## Lettering in one of the shop's own fonts, `size` metres to the character.
static func words(parent: Node3D, text: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, face := HEAVY, upright := false, glow := true) -> Label3D:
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

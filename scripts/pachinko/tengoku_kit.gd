class_name TengokuKit
extends RefCounted
## Things only the Tengoku pachinko parlour needs: its lettering (it has a font
## file of its own, cut by tools/pachinko/font.py), its sounds, and the
## machines, stools and trays it's full of.

const FONT := "res://assets/fonts/DelaGothicOne-Tengoku.ttf"
const ART := "res://assets/pachinko/%s"
const SOUNDS := "res://assets/audio/pachinko/%s.ogg"
const GOLD := Color(0.95, 0.6, 0.24)
const RED := Color(0.9, 0.16, 0.07)

## A machine's front: this wide and tall (m), its foot this high off the floor.
const MACHINE := Vector2(0.62, 0.7)
const MACHINE_FOOT := 0.72
const MACHINE_DEPTH := 0.24
const SHELF_DEPTH := 0.24
const SEAT := 0.5

## How bright the machines' faces are, their displays most of all, which run
## through their colours each in its own time. "strength" is what a power cut
## turns down (PowerCut).
const FACE_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float strength = 1.0;
const vec4 SCREEN = vec4(0.347, 0.2305, 0.653, 0.414);
void fragment() {
	vec3 art = texture(face, UV).rgb;
	float own = COLOR.r * 40.0;
	float glow = 0.34;
	if (UV.x > SCREEN.x && UV.x < SCREEN.z && UV.y > SCREEN.y && UV.y < SCREEN.w) {
		vec2 at = (UV - SCREEN.xy) / (SCREEN.zw - SCREEN.xy);
		float beat = fract(TIME * 0.13 + own);
		float sweep = smoothstep(0.25, 0.0, abs(at.x + at.y * 0.4 - beat * 4.0));
		glow = 0.7 + 0.15 * sin(TIME * 2.3 + own * 5.0) + sweep * 0.7;
	} else {
		// The lamps round the rim chase each other, those that still work.
		vec2 out_from = (UV - vec2(0.5, 0.4055)) * vec2(1.0, 1.125);
		float ring = smoothstep(0.018, 0.0, abs(length(out_from) - 0.425));
		float along = atan(out_from.y, out_from.x) * 1.91;
		float works = step(0.62, fract(sin(floor(along * 2.0) * 12.9 + own * 7.0) * 437.5));
		glow += ring * works * (0.2 + 1.0 * step(0.55, fract(along - TIME * 0.5 + own)));
	}
	ALBEDO = art * 0.6;
	ROUGHNESS = 0.45;
	// Through thick glass with a lamp behind it.
	vec3 rich = max(vec3(0.0), mix(vec3(dot(art, vec3(0.3, 0.59, 0.11))), art, 1.7));
	EMISSION = rich * glow * 2.4 * strength;
}
"""

## Bulbs along a sign: round, cut out of the quads bulbs() lays. More than half
## have gone, and one or two are thinking about it.
const BULB_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec4 tone : source_color = vec4(1.0, 0.72, 0.3, 1.0);
uniform float strength = 1.0;
void fragment() {
	float out_from = length(UV / %.3f - 0.5) * 2.0;
	if (out_from > 1.0) discard;
	float own = fract(sin(COLOR.r * 91.7 + COLOR.g * 47.3) * 437.5);
	float on = step(0.6, own) * (0.75 + 0.25 * step(0.2, fract(TIME * 0.7 + own * 9.0)));
	on *= own > 0.94 ? step(0.3, fract(sin(floor(TIME * 9.0) + own * 50.0) * 437.5)) : 1.0;
	vec3 lit = mix(tone.rgb, vec3(1.0), 0.6 * smoothstep(0.7, 0.0, out_from));
	ALBEDO = lit * mix(0.05, 1.15, on) * strength + tone.rgb * 0.03;
}
"""
const BULB := 0.075
const WEAR_PIXELS := 192

static var _made := {}


static func font() -> Font:
	return load(FONT) as Font


static func art(file: String) -> Texture2D:
	return load(ART % file) as Texture2D


## BoozerKit.lettering() with the parlour's own characters.
static func lettering(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, upright := false, glow := true) -> Label3D:
	var lines := "\n".join(words.split("")) if upright else words
	var label := BoozerKit.text(parent, lines, pos, rot_y_deg, 128, color, glow, size / 128.0)
	label.font = font()
	if upright:
		label.line_spacing = 128.0 - label.font.get_height(128)
	return label


static func stream(file: String, loop := false) -> AudioStream:
	var path := SOUNDS % file
	if not ResourceLoader.exists(path):
		return null
	var sound := load(path) as AudioStreamOggVorbis
	if loop and sound:
		sound = sound.duplicate() as AudioStreamOggVorbis
		sound.loop = true
	return sound


## The front of a machine of the given model, shared by all of its kind.
static func face(model: String) -> ShaderMaterial:
	var key := "face_" + model
	if not _made.has(key):
		var shader: Shader = _made.get_or_add("face_shader", Shader.new())
		shader.code = FACE_SHADER
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("face", art("face_%s.webp" % model))
		material.set_shader_parameter("strength", 1.0)
		_made[key] = material
	return _made[key]


## One of the painted pictures. `glow` lights it from behind; `tile` is how
## many metres it covers before it starts again, for MeshBatch.quad().
static func picture(file: String, glow := 0.0, tile := 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f_%.2f" % [file, glow, tile]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = art(file)
		material.roughness = 0.9
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if tile > 0.0:
			material.uv1_scale = Vector3.ONE / tile
		else:
			material.texture_repeat = false
		if glow > 0.0:
			material.emission_enabled = true
			material.emission_texture = art(file)
			material.emission = Color.BLACK
			material.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			material.emission_energy_multiplier = glow
		_made[key] = material
	return _made[key]


## A row of bulbs from one point to the other, facing along `facing`'s +Z.
static func bulbs(batch: MeshBatch, tone: Color, from: Vector3, to: Vector3, facing: Basis, every := 0.24) -> void:
	var key := "bulbs_" + tone.to_html()
	if not _made.has(key):
		var shader: Shader = _made.get_or_add("bulb_shader", Shader.new())
		shader.code = BULB_SHADER % BULB
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("tone", tone)
		material.set_shader_parameter("strength", 1.0)
		_made[key] = material
	var count := maxi(1, roundi(from.distance_to(to) / every))
	for i in count + 1:
		batch.quad(_made[key], Vector2.ONE * BULB, Transform3D(facing, from.lerp(to, float(i) / count)), Color(fposmod(i / 15.0, 1.0), fposmod(from.x + from.y + i * 0.31, 1.0), 0.0))


## A little tiled roof leaning out from a wall: its top edge along local X at
## `xform`, running down and out toward +Z. The odd tile's gone.
static func eave(batch: MeshBatch, xform: Transform3D, wide: float, out: float, drop: float, rng: RandomNumberGenerator) -> void:
	var glaze: Array[Material] = [enamel(Color(0.09, 0.1, 0.1)), enamel(Color(0.13, 0.12, 0.11)), rust()]
	var under := BoozerKit.wood(Color(0.22, 0.17, 0.15), 0.9)
	batch.prism(under, PackedVector2Array([Vector2(0.0, -0.06), Vector2(0.0, 0.0), Vector2(out, -drop), Vector2(out, -drop - 0.06)]), wide, xform * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO), false)
	var count := roundi(wide / 0.17)
	for i in count + 1:
		var x := -wide / 2.0 + wide * i / count
		var length := 1.0 if rng.randf() > 0.2 else rng.randf_range(0.2, 0.85)
		var foot := Vector3(x, -drop * length + 0.02, out * length)
		batch.rod(glaze[rng.randi() % 3], 0.052, xform * Vector3(x, 0.02, 0.0), xform * foot, true)
		if length == 1.0:
			batch.rod(FurnitureKit.black_iron(), 0.038, xform * foot, xform * (foot + Vector3(0.0, -0.004, 0.012)), true)
	batch.rod(glaze[1], 0.08, xform * Vector3(-wide / 2.0 - 0.06, 0.05, 0.02), xform * Vector3(wide / 2.0 + 0.06, 0.05, 0.02), true)


## A split door curtain (BoozerKit.noren), one character to a panel.
static func noren(parent: Node3D, batch: MeshBatch, xform: Transform3D, size: Vector2, words: String, cloth: Color, ink: Color) -> void:
	BoozerKit.noren(parent, batch, xform, size, " ".repeat(words.length()), cloth, ink)
	var each := size.x / words.length()
	for i in words.length():
		var at := xform * Vector3((i + 0.5) * each - size.x / 2.0, -size.y * 0.5, 0.05)
		lettering(parent, words[i], at, rad_to_deg(xform.basis.get_euler().y), each * 0.6, ink, false, false)


## Old enamel in any colour, dull with hands and smoke and lifting off the
## rust. (FurnitureKit.paint() is painted over green steel, which turns reds
## black and whites green.)
static func enamel(color: Color, roughness := 0.72) -> StandardMaterial3D:
	var key := "enamel_%s_%.2f" % [color.to_html(), roughness]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.albedo_texture = _wear()[0]
		material.roughness = roughness
		material.metallic_specular = 0.3
		_made[key] = material
	return _made[key]


## The same, chipped to the rust: for anything big enough to see it on.
static func chipped(color: Color) -> StandardMaterial3D:
	var key := "chipped_" + color.to_html()
	if not _made.has(key):
		var material := enamel(color, 0.8).duplicate() as StandardMaterial3D
		material.detail_enabled = true
		material.detail_mask = _wear()[1]
		material.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		material.detail_albedo = _wear()[2]
		_made[key] = material
	return _made[key]


## The same rust as everywhere else in the block, under less light.
static func rust() -> StandardMaterial3D:
	return GrimeMaterials.rusted_metal(Color(0.46, 0.38, 0.33))


## [smudges, chips, what's under the chips], made once in code.
static func _wear() -> Array:
	if not _made.has("wear"):
		var fields: Array[Image] = []
		for spec: Array in [[7, 0.012, 4], [23, 0.05, 5], [31, 0.014, 2]]:
			var noise := FastNoiseLite.new()
			noise.seed = spec[0]
			noise.frequency = spec[1]
			noise.fractal_octaves = spec[2]
			fields.append(noise.get_seamless_image(WEAR_PIXELS, WEAR_PIXELS))
		var made: Array[Image] = []
		for i in 3:
			made.append(Image.create(WEAR_PIXELS, WEAR_PIXELS, false, Image.FORMAT_RGB8))
		for y in WEAR_PIXELS:
			for x in WEAR_PIXELS:
				var smudge := fields[0].get_pixel(x, y).r
				var fleck := fields[1].get_pixel(x, y).r
				# In patches, and in flecks round the patches.
				var chip := smoothstep(0.7, 0.76, fleck * 0.62 + fields[2].get_pixel(x, y).r * 0.5)
				var tone := smoothstep(0.1, 0.8, smudge) * 0.6 + 0.4
				made[0].set_pixel(x, y, Color(tone, tone, tone))
				made[1].set_pixel(x, y, Color(chip, chip, chip))
				made[2].set_pixel(x, y, Color(0.1, 0.055, 0.035).lerp(Color(0.3, 0.14, 0.06), fleck * smudge * 1.6))
		_made["wear"] = made.map(func(image: Image) -> ImageTexture:
			image.generate_mipmaps()
			return ImageTexture.create_from_image(image))
	return _made["wear"]


static func ball_steel() -> StandardMaterial3D:
	if not _made.has("steel"):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.78, 0.8, 0.84)
		material.metallic = 0.7
		material.roughness = 0.2
		_made["steel"] = material
	return _made["steel"]


## A machine on its shelf, its front facing +Z of `xform`, which is on the
## floor under the front's middle. `number` starts its lights somewhere of its own.
static func machine(batch: MeshBatch, xform: Transform3D, model: String, number: int) -> void:
	var mid := MACHINE_FOOT + MACHINE.y / 2.0
	var chrome := FurnitureKit.gunmetal()
	var black := MegablockKit.flat(Color(0.03, 0.03, 0.035), 0.4)
	var at := func(x: float, y: float, z: float) -> Transform3D: return xform * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.box(black, Vector3(MACHINE.x, MACHINE.y, MACHINE_DEPTH), at.call(0.0, mid, -MACHINE_DEPTH / 2.0 - 0.004), false)
	face_quad(batch, face(model), at.call(0.0, mid, 0.004), number)
	for side: float in [-1.0, 1.0]:
		batch.box(chrome, Vector3(0.012, MACHINE.y, 0.03), at.call(side * (MACHINE.x / 2.0 - 0.004), mid, 0.01), false)
	# The tray sticks out, with balls in it, and the dial beside it.
	var foot := MACHINE_FOOT + 0.045
	batch.box(black, Vector3(0.44, 0.02, 0.085), at.call(-0.055, foot, 0.045), false)
	batch.box(chrome, Vector3(0.44, 0.05, 0.012), at.call(-0.055, foot + 0.018, 0.09), false)
	for side: float in [-1.0, 1.0]:
		batch.box(chrome, Vector3(0.012, 0.05, 0.085), at.call(-0.055 + side * 0.22, foot + 0.018, 0.045), false)
	var heap := RandomNumberGenerator.new()
	heap.seed = number * 31
	for i in heap.randi_range(0, 11):
		var ball := Vector3(heap.randf_range(-0.25, 0.14), foot + 0.02 + 0.008 * (i % 2), heap.randf_range(0.015, 0.075))
		batch.cylinder(ball_steel(), 0.0085, 0.015, xform * Transform3D(Basis.IDENTITY, ball), true, false, 6)
	var turn := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(chrome, 0.05, 0.05, xform * Transform3D(turn, Vector3(0.228, MACHINE_FOOT + 0.082, 0.028)), true, false, 14)
	batch.cylinder(black, 0.036, 0.045, xform * Transform3D(turn, Vector3(0.228, MACHINE_FOOT + 0.082, 0.066)), true, false, 14)


## A machine's face showing the whole of its picture; the colour carries its number.
static func face_quad(batch: MeshBatch, material: Material, xform: Transform3D, number: int) -> void:
	var st := batch._tool(material)
	var half := MACHINE / 2.0
	var n := (xform.basis * Vector3.BACK).normalized()
	var own := Color(fposmod(number * 0.137, 1.0), 0.0, 0.0)
	for corner: Vector2 in [Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0), Vector2(0.0, 0.0), Vector2(1.0, 0.0)]:
		batch._vertex(st, xform * Vector3(lerpf(-half.x, half.x, corner.x), lerpf(half.y, -half.y, corner.y), 0.0), n, corner, own)


## A round vinyl stool on a post that was chrome.
static func stool(batch: MeshBatch, pos: Vector3, tint: Color, torn := false) -> void:
	var at := func(y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, pos + Vector3.UP * y)
	var chrome := rust()
	batch.cylinder(chrome, 0.16, 0.025, at.call(0.0125), true, false, 16)
	batch.cylinder(chrome, 0.035, SEAT - 0.08, at.call(SEAT / 2.0), false, false, 10)
	batch.cylinder(chrome, 0.172, 0.03, at.call(SEAT - 0.075), true, false, 18)
	batch.lathe(enamel(tint, 0.6), PackedVector2Array([Vector2(0.17, SEAT - 0.06), Vector2(0.182, SEAT - 0.035), Vector2(0.172, SEAT - 0.01), Vector2(0.12, SEAT), Vector2(0.0, SEAT + 0.004)]), Transform3D(Basis.IDENTITY, pos), 18)
	if torn:
		batch.box(MegablockKit.flat(Color(0.3, 0.24, 0.15), 1.0), Vector3(0.16, 0.004, 0.045), Transform3D(Basis(Vector3.UP, 0.7), pos + Vector3(0.03, SEAT + 0.003, 0.02)), false)
	batch.add_solid(Vector3(0.3, SEAT, 0.3), at.call(SEAT / 2.0))


## A plastic box of winnings, brim full, the way they stack them by your feet.
static func ball_box(batch: MeshBatch, xform: Transform3D, tint: Color) -> void:
	var size := Vector3(0.36, 0.1, 0.24)
	batch.box(enamel(tint), size, xform * Transform3D(Basis.IDENTITY, Vector3(0.0, size.y / 2.0, 0.0)), false)
	batch.box(enamel(tint.darkened(0.3)), Vector3(size.x + 0.03, 0.014, size.z + 0.03), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, size.y - 0.01, 0.0)), false)
	for x in 9:
		for z in 6:
			batch.cylinder(ball_steel(), 0.016, 0.016, xform * Transform3D(Basis.IDENTITY, Vector3(-0.155 + x * 0.0385 + (0.012 if z % 2 == 1 else 0.0), size.y + 0.004 + 0.006 * ((x * 5 + z * 3) % 3), -0.095 + z * 0.038)), true, false, 6)

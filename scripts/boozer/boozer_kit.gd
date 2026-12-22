class_name BoozerKit
extends RefCounted
## Parts for the Baseline Boozer that nothing else in the hive needs: dark
## planked wood, glasses with drink in them, bottles, frosted pub windows,
## and the painted and printed lettering.

const GOLD := Color(0.86, 0.66, 0.28)
const AMBER := Color(1.0, 0.68, 0.32)
const OXBLOOD := Color(0.3, 0.075, 0.06)
## What comes over the bar, by drink: the colour in the glass, its head, how
## tall the glass is (m).
const POURS := {
	"bitter": {"liquid": Color(0.42, 0.19, 0.05), "head": Color(0.86, 0.78, 0.6), "height": 0.15},
	"stout": {"liquid": Color(0.045, 0.03, 0.025), "head": Color(0.74, 0.62, 0.45), "height": 0.15},
	"rotgut": {"liquid": Color(0.72, 0.5, 0.14), "height": 0.085},
	"water": {"liquid": Color(0.45, 0.52, 0.46), "height": 0.15},
}
## How far lettering stands off a chalkboard's middle plane (m).
const CHALK_CLEAR := 0.05
const WOOD_PIXELS := 192

static var _made := {}


## Old varnished planks, six to the metre, running up the texture. `tint`
## multiplies the brown.
static func wood(tint := Color.WHITE, roughness := 0.5) -> StandardMaterial3D:
	var key := "wood_%s_%.2f" % [tint.to_html(), roughness]
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = _wood_texture()
		material.albedo_color = tint
		material.roughness = roughness
		_made[key] = material
	return _made[key]


## Grain, knots and the gaps between the boards, made once in code.
static func _wood_texture() -> ImageTexture:
	if not _made.has("wood_texture"):
		var grain := FastNoiseLite.new()
		grain.seed = 1911
		grain.frequency = 0.02
		grain.fractal_octaves = 4
		var image := Image.create(WOOD_PIXELS, WOOD_PIXELS, false, Image.FORMAT_RGB8)
		var board := WOOD_PIXELS / 6
		for x in WOOD_PIXELS:
			var plank := x / board
			var shade := 0.82 + 0.3 * absf(sin(plank * 12.9898))
			var edge := mini(x % board, board - 1 - x % board)
			for y in WOOD_PIXELS:
				# Stretched along the board, and wrapped so it tiles.
				var turn := TAU * y / WOOD_PIXELS
				var n := grain.get_noise_3d(x * 5.0 + plank * 400.0, cos(turn) * 22.0, sin(turn) * 22.0)
				var level := shade * (0.78 + n * 0.65)
				if edge < 1:
					level *= 0.25
				elif edge < 2:
					level *= 0.7
				image.set_pixel(x, y, Color(0.36 * level, 0.205 * level, 0.115 * level))
		image.generate_mipmaps()
		_made["wood_texture"] = ImageTexture.create_from_image(image)
	return _made["wood_texture"]


static func brass() -> StandardMaterial3D:
	if not _made.has("brass"):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.78, 0.56, 0.24)
		material.metallic = 0.75
		material.roughness = 0.34
		_made["brass"] = material
	return _made["brass"]


## Clear glass with a bit of shine: pints and tumblers.
static func clear_glass() -> StandardMaterial3D:
	if not _made.has("clear"):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.42, 0.48, 0.46, 0.14)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.08
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_made["clear"] = material
	return _made["clear"]


static func _drink(color: Color) -> StandardMaterial3D:
	var key := "drink_" + color.to_html()
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.2
		# Lit from within a little, as beer against a lamp is.
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.35
		_made[key] = material
	return _made[key]


## A glass of `drink` (a key of POURS), or an empty with "". It stands on
## its origin.
static func glass(drink: String) -> MeshInstance3D:
	var key := "glass_" + drink
	if not _made.has(key):
		var pour: Dictionary = POURS.get(drink, POURS["bitter"])
		var h: float = pour["height"]
		var mesh := ArrayMesh.new()
		if drink != "":
			var top := h * 0.84
			var liquid := PackedVector2Array([Vector2(0.0, 0.012), Vector2(0.028, 0.012), Vector2(lerpf(0.028, 0.038, 0.84), top)])
			if not pour.has("head"):
				liquid.append(Vector2(0.0, top))
			_lathe(mesh, _drink(pour["liquid"]), liquid)
			if pour.has("head"):
				_lathe(mesh, _drink(pour["head"]), PackedVector2Array([Vector2(0.0365, top), Vector2(0.038, h * 0.97), Vector2(0.03, h * 1.01), Vector2(0.0, h * 1.02)]))
		_lathe(mesh, clear_glass(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.031, 0.0), Vector2(0.0415, h)]))
		_made[key] = mesh
	var instance := MeshInstance3D.new()
	instance.name = "Glass"
	instance.mesh = _made[key]
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


## Spins `profile` (radius, height; bottom to top) round Y.
static func _lathe(mesh: ArrayMesh, material: Material, profile: PackedVector2Array, sides := 14) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var low := profile[i]
		var high := profile[i + 1]
		var slope := (high - low).normalized()
		for s in sides:
			var corners: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for a: float in [TAU * s / sides, TAU * (s + 1) / sides]:
				var out := Vector3(cos(a), 0.0, sin(a))
				corners.append_array([out * low.x + Vector3.UP * low.y, out * high.x + Vector3.UP * high.y])
				normals.append(out * slope.y - Vector3.UP * slope.x)
			for k: int in [0, 2, 3, 0, 3, 1]:
				st.set_normal(normals[k / 2])
				st.add_vertex(corners[k])
	st.set_material(material)
	st.commit(mesh)


## A row of mixed bottles standing along X from `from`, `count` of them over
## `width` metres.
static func bottles(batch: MeshBatch, from: Vector3, width: float, count: int, rng: RandomNumberGenerator) -> void:
	var colors: Array[Color] = [Color(0.2, 0.1, 0.04), Color(0.06, 0.16, 0.09), Color(0.45, 0.3, 0.1), Color(0.3, 0.36, 0.34), Color(0.28, 0.05, 0.05), Color(0.08, 0.14, 0.26)]
	var labels: Array[Color] = [Color(0.72, 0.66, 0.5), Color(0.5, 0.12, 0.08), Color(0.75, 0.58, 0.2)]
	for i in count:
		if rng.randf() < 0.12:
			continue  # Somebody's drunk it.
		var at := from + Vector3(width * (i + 0.5) / count + rng.randf_range(-0.012, 0.012), 0.0, rng.randf_range(-0.03, 0.03))
		var h := rng.randf_range(0.15, 0.21)
		var r := rng.randf_range(0.027, 0.038)
		var tint := _bottle_glass(colors[rng.randi() % colors.size()])
		batch.cylinder(tint, r, h, Transform3D(Basis.IDENTITY, at + Vector3.UP * h / 2.0), true, false, 10)
		batch.cylinder(tint, r * 0.4, 0.09, Transform3D(Basis.IDENTITY, at + Vector3.UP * (h + 0.045)), true, false, 8)
		batch.cylinder(MegablockKit.flat(labels[rng.randi() % labels.size()], 0.9), r + 0.001, h * 0.45, Transform3D(Basis.IDENTITY, at + Vector3.UP * h * 0.45), false, false, 10)


static func _bottle_glass(color: Color) -> StandardMaterial3D:
	var key := "bottle_" + color.to_html()
	if not _made.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.12
		material.metallic_specular = 0.8
		_made[key] = material
	return _made[key]


## A leaded pub window facing +Z of `xform`, lit from behind: small frosted
## panes in a wooden frame, a few of them coloured.
static func pub_window(batch: MeshBatch, xform: Transform3D, size: Vector2, light: Color, frame: Material, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var columns := maxi(int(roundf(size.x / 0.3)), 2)
	var rows := maxi(int(roundf(size.y / 0.34)), 2)
	var pane := Vector2(size.x / columns, size.y / rows)
	for column in columns:
		for row in rows:
			var color := light * rng.randf_range(0.65, 1.0)
			if row == rows - 1:
				color = (Color(0.8, 0.16, 0.08) if column % 2 == 0 else Color(0.16, 0.42, 0.18)) * light.v * 0.8
			elif rng.randf() < 0.05:
				color = Color(0.03, 0.025, 0.02)  # Boarded from inside.
			var at := Vector3((column + 0.5) * pane.x - size.x / 2.0, (row + 0.5) * pane.y - size.y / 2.0, 0.0)
			batch.quad(MegablockKit.window_glow(), pane, xform * Transform3D(Basis.IDENTITY, at), color)
	for column in columns + 1:
		var thick := 0.07 if column in [0, columns] else 0.022
		batch.box(frame, Vector3(thick, size.y + 0.07, 0.05), xform * Transform3D(Basis.IDENTITY, Vector3(column * pane.x - size.x / 2.0, 0.0, 0.02)), false)
	for row in rows + 1:
		var thick := 0.07 if row in [0, rows] else 0.022
		batch.box(frame, Vector3(size.x + 0.07, thick, 0.05), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, row * pane.y - size.y / 2.0, 0.02)), false)


## Lettering at `pos`, facing `rot_y_deg`. `glow` false lets the lights fall on it.
static func text(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, font_size: int, color: Color, glow := false, pixel := 0.002) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.font_size = font_size
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.shaded = not glow
	label.double_sided = false
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	parent.add_child(label)
	return label


## An A-board with `words` chalked on the side facing +Z of it.
static func chalkboard(parent: Node3D, pos: Vector3, rot_y_deg: float, words: String) -> void:
	var board := GrimeKit.model(parent, "standing_chalkboard_01", Vector3.ZERO)
	if board == null:
		return
	# Leans back from its feet to the hinge at the top.
	var feet := GrimeKit.bounds_of(board).end
	var slope := atan2(feet.z, feet.y)
	var chalk := text(board, words, Vector3(0.0, feet.y * 0.56, feet.z * 0.44 + CHALK_CLEAR), 0.0, 44, Color(0.86, 0.85, 0.8), true, 0.0024)
	chalk.name = "Chalk"
	chalk.rotation.x = -slope
	# Measured where it was made, then put in its place.
	board.position = pos
	board.rotation_degrees.y = rot_y_deg


## A looping sound at a point, or a one-shot that frees itself.
static func sound(parent: Node3D, file: String, pos: Vector3, volume_db := 0.0, loop := false, reach := 14.0) -> AudioStreamPlayer3D:
	var path := "res://assets/audio/boozer/%s.ogg" % file
	var player := AudioStreamPlayer3D.new()
	player.name = file.to_pascal_case()
	var stream := load(path) as AudioStreamOggVorbis
	if loop and stream:
		stream = stream.duplicate() as AudioStreamOggVorbis
		stream.loop = true
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.unit_size = 4.0
	player.max_distance = reach
	player.position = pos
	parent.add_child(player)
	if not loop:
		player.finished.connect(player.queue_free)
	player.play()
	return player

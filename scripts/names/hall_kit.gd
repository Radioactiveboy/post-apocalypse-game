class_name HallKit
extends RefCounted
## Parts for the Hall of Names (HallOfNames): wooden name tags and paper
## strips by the hundred, candles, and lettering in the hall's own font.
##
## The pictures are painted by tools/names/names_art.py, which also cuts the
## font down to the characters scripts/names uses: run it after writing new
## Japanese there.

const ART := "res://assets/names/%s.png"
const FONT := "res://assets/fonts/YujiBoku-Names.ttf"
const SOUNDS := "res://assets/audio/names/%s.ogg"
const TAG_SIZE := Vector2(0.08, 0.2)
const STRIP_SIZE := Vector2(0.1, 0.4)
## The sheets' layouts (columns, rows).
const TAG_GRID := Vector2i(10, 4)
const STRIP_GRID := Vector2i(8, 1)
## Tags on the sheet that belong to somebody in the story, and the first of
## the two with nothing on.
const BRANNICK := 35
const QUILL := 36
const SALLOW := 37
const BLANK := 38
const BONE := Color(0.6, 0.56, 0.47)
const EMBER := Color(1.0, 0.55, 0.2)

## Everything on a string stirs a little. A mesh hangs from its origin, and
## INSTANCE_CUSTOM is (cell of the sheet, phase, how much it stirs). UVs past 2
## are the back, which has `blank_cell` on it.
const HANGING_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 grid;
uniform float blank_cell;

void vertex() {
	float cell = INSTANCE_CUSTOM.x;
	vec2 uv = UV;
	if (uv.x > 1.5) {
		uv.x -= 2.0;
		cell = blank_cell;
	}
	cell = floor(cell + 0.5);
	float column = cell - grid.x * floor(cell / grid.x);
	UV = (vec2(column, floor(cell / grid.x)) + uv) / grid;
	float phase = INSTANCE_CUSTOM.y * 6.283;
	float swing = (sin(TIME * 0.9 + phase) + 0.5 * sin(TIME * 2.3 + phase * 3.0)) * 0.05 * INSTANCE_CUSTOM.z;
	float s = sin(swing);
	float c = cos(swing);
	VERTEX.yz = vec2(c * VERTEX.y - s * VERTEX.z, s * VERTEX.y + c * VERTEX.z);
	NORMAL.yz = vec2(c * NORMAL.y - s * NORMAL.z, s * NORMAL.y + c * NORMAL.z);
}

void fragment() {
	ALBEDO = texture(sheet, UV).rgb * COLOR.rgb;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
"""

static var _made: Dictionary[String, Variant] = {}


static func art(file: String) -> StandardMaterial3D:
	if not _made.has(file):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(ART % file)
		material.roughness = 0.8
		_made[file] = material
	return _made[file]


## A tag nobody's put aside for somebody, now and then with nothing on it yet.
static func any_tag(rng: RandomNumberGenerator) -> int:
	return BLANK + rng.randi() % 2 if rng.randf() < 0.03 else rng.randi() % BRANNICK


## Name tags hung by their holes at `places`, facing +Z of each, showing
## `cells` of the sheet.
static func tags(parent: Node3D, node_name: String, places: Array[Transform3D], cells: Array[int], rng: RandomNumberGenerator, stir := 1.0) -> MultiMeshInstance3D:
	return _hang(parent, node_name, _tag_mesh(), places, cells, rng, stir)


## Paper strips, hung by their top edge.
static func strips(parent: Node3D, node_name: String, places: Array[Transform3D], rng: RandomNumberGenerator, stir := 3.0) -> MultiMeshInstance3D:
	var cells: Array[int] = []
	for place in places:
		cells.append(rng.randi() % STRIP_GRID.x)
	return _hang(parent, node_name, _strip_mesh(), places, cells, rng, stir)


static func _hang(parent: Node3D, node_name: String, mesh: Mesh, places: Array[Transform3D], cells: Array[int], rng: RandomNumberGenerator, stir: float) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		var shade := rng.randf_range(0.42, 0.95)
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, Color(shade, shade * rng.randf_range(0.93, 1.0), shade * rng.randf_range(0.86, 1.0)))
		many.set_instance_custom_data(i, Color(cells[i], rng.randf(), stir * rng.randf_range(0.5, 1.0), 0.0))
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = many
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance


static func _hanging(file: String, grid: Vector2i, blank: int) -> ShaderMaterial:
	if not _made.has("hanging"):
		var shader := Shader.new()
		shader.code = HANGING_SHADER
		_made["hanging"] = shader
	var material := ShaderMaterial.new()
	material.shader = _made["hanging"]
	material.set_shader_parameter("sheet", load(ART % file))
	material.set_shader_parameter("grid", Vector2(grid))
	material.set_shader_parameter("blank_cell", float(blank))
	return material


## A slip of wood 8 mm thick, its hole 10 mm below the top.
static func _tag_mesh() -> Mesh:
	if not _made.has("tag"):
		var material := _hanging("tags", TAG_GRID, BLANK)
		var batch := MeshBatch.new()
		var middle := Vector3(0.0, 0.01 - TAG_SIZE.y / 2.0, 0.0)
		batch.box(material, Vector3(TAG_SIZE.x, TAG_SIZE.y, 0.008), Transform3D(Basis.IDENTITY, middle), false)
		batch.quad_from_sheet(material, TAG_SIZE, Transform3D(Basis.IDENTITY, middle + Vector3(0.0, 0.0, 0.0045)), Rect2(0.0, 0.0, 1.0, 1.0))
		batch.quad_from_sheet(material, TAG_SIZE, Transform3D(Basis(Vector3.UP, PI), middle - Vector3(0.0, 0.0, 0.0045)), Rect2(2.0, 0.0, 1.0, 1.0))
		_made["tag"] = _mesh_of(batch)
	return _made["tag"]


static func _strip_mesh() -> Mesh:
	if not _made.has("strip"):
		var batch := MeshBatch.new()
		batch.quad_from_sheet(_hanging("slips", STRIP_GRID, 0), STRIP_SIZE, Transform3D(Basis.IDENTITY, Vector3(0.0, -STRIP_SIZE.y / 2.0, 0.0)), Rect2(0.0, 0.0, 1.0, 1.0))
		_made["strip"] = _mesh_of(batch)
	return _made["strip"]


static func _mesh_of(batch: MeshBatch) -> Mesh:
	var holder := Node3D.new()
	var mesh := batch.build(holder, "Mesh").mesh
	holder.free()
	return mesh


## A stub of candle standing on `foot`, lit.
static func candle(batch: MeshBatch, foot: Vector3, tall: float, lit := true) -> void:
	var radius := 0.024 if tall < 0.16 else 0.03
	batch.cylinder(MegablockKit.flat(Color(0.62, 0.55, 0.42), 0.6), radius, tall, Transform3D(Basis.IDENTITY, foot + Vector3(0.0, tall / 2.0, 0.0)), true, false, 8)
	# A skirt of what's run down it.
	batch.cylinder(MegablockKit.flat(Color(0.54, 0.47, 0.35), 0.6), radius * 1.9, 0.012, Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.006, 0.0)), true, false, 8)
	if lit:
		var flame := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.009, 0.012), Vector2(0.007, 0.028), Vector2(0.0, 0.056)])
		batch.lathe(MegablockKit.glow(EMBER, 3.2), flame, Transform3D(Basis.IDENTITY, foot + Vector3(0.0, tall + 0.004, 0.0)), 6)


## A tin of somebody's flowers, chrysanthemums mostly, past their best.
static func flowers(parent: Node3D, batch: MeshBatch, foot: Vector3, rng: RandomNumberGenerator) -> void:
	GrimeKit.model(parent, "can_rusted", foot, rng.randf() * 360.0, 1.0, false)
	var petals: Array[Color] = [Color(0.46, 0.41, 0.3), Color(0.3, 0.21, 0.12), Color(0.42, 0.26, 0.07), Color(0.3, 0.05, 0.035)]
	var petal := MegablockKit.flat(petals[rng.randi() % petals.size()], 0.8)
	var stalk := MegablockKit.flat(Color(0.1, 0.15, 0.06), 0.9)
	for i in 5:
		var lean := Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.24, 0.38), rng.randf_range(-0.1, 0.1))
		var head := foot + lean
		batch.rod(stalk, 0.005, foot + Vector3(lean.x * 0.3, 0.05, lean.z * 0.3), head)
		var bloom := PackedVector2Array([Vector2(0.0, -0.014), Vector2(0.026, -0.006), Vector2(0.046, 0.016), Vector2(0.03, 0.022), Vector2(0.0, 0.026)])
		batch.lathe(petal, bloom, Transform3D(Basis(Quaternion(Vector3.UP, (lean + Vector3(0.0, 0.0, -0.12)).normalized())), head), 9)
		batch.box(stalk, Vector3(0.05, 0.004, 0.02), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, 0.5), foot + lean * 0.65), false)


static func lamp(parent: Node3D, node_name: String, pos: Vector3, color: Color, energy: float, reach: float, kind := PracticalLight.Kind.STEADY) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.2
	parent.add_child(light, true)
	PracticalLight.make(light, kind)
	return light


## Brushed lettering in the hall's own font: BoozerKit.lettering(), which has
## the arguments.
static func lettering(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, upright := false, lit_by_lamps := true) -> Label3D:
	var label := BoozerKit.lettering(parent, words, pos, rot_y_deg, size, color, true, upright)
	label.font = load(FONT)
	label.shaded = lit_by_lamps
	if upright:
		label.line_spacing = 128.0 - label.font.get_height(128)
	return label


static func play(parent: Node3D, file: String, at: Vector3, volume_db := 0.0) -> void:
	var player := WorldSounds.emitter(parent, volume_db, 0.0, 22.0)
	player.position = at
	player.stream = load(SOUNDS % file)
	player.finished.connect(player.queue_free)
	player.play()

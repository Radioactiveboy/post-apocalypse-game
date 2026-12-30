class_name HallKit
extends RefCounted
## Parts for the Hall of Names (HallOfNames): the drawers, each with its
## picture on a cheap screen, the wooden tags and paper strips from before
## there were drawers, joss sticks, and lettering in the hall's own fonts.
##
## The pictures are made by tools/names/names_art.py, which also cuts the
## fonts down to the characters scripts/names uses: run it after writing new
## Japanese there.

const ART := "res://assets/names/%s.png"
const FONT := "res://assets/fonts/YujiBoku-Names.ttf"
const DOTS := "res://assets/fonts/DotGothic16-Names.ttf"
const BLOCK := "res://assets/fonts/DelaGothicOne-Names.ttf"
const TECH := "res://assets/news/fonts/ChakraPetch-Bold.ttf"
const SOUNDS := "res://assets/audio/names/%s.ogg"
const TAG_SIZE := Vector2(0.08, 0.2)
const STRIP_SIZE := Vector2(0.1, 0.4)
## The sheets' layouts (columns, rows).
const TAG_GRID := Vector2i(10, 4)
const STRIP_GRID := Vector2i(8, 1)
const BLANK := 38
## A drawer's front, and the screen in it.
const DRAWER := Vector2(0.3, 0.4)
const SCREEN := Vector2(0.232, 0.319)

## What a drawer can be, which is the colour it's lit: paid up, owing, about to
## be wiped, wiped, or one that's lit with nothing on it for Dagbore to read.
const KEPT := Color(0.2, 0.86, 0.8)
const OWING := Color(1.0, 0.56, 0.14)
const LATE := Color(1.0, 0.1, 0.07)
const GONE := Color(0.3, 0.34, 0.36)
const GHOST := Color(0.3, 0.92, 0.88)
const NEON := Color(1.0, 0.09, 0.06)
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

## A drawer's screen. INSTANCE_CUSTOM is (cell of the sheet, phase, how
## brightly it's lit, how badly it's failing), the instance's colour the tint.
const SCREEN_SHADER := """
shader_type spatial;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 grid;
uniform float gain = 1.0;
varying vec4 drawer;

float hash(float n) {
	return fract(sin(mod(n, 971.0) * 12.9898) * 4375.5453);
}

void vertex() {
	drawer = INSTANCE_CUSTOM;
}

void fragment() {
	float cell = floor(drawer.x + 0.5);
	float t = TIME + drawer.y * 60.0;
	float trouble = drawer.w;
	vec2 uv = UV;
	// Lines tear sideways, more of them the worse it is.
	float row = floor(uv.y * 36.0);
	float torn = step(1.0 - trouble * 0.3, hash(row + floor(t * 8.0) * 7.0));
	uv.x = clamp(uv.x + torn * (hash(row * 3.0 + floor(t * 8.0)) - 0.5) * 0.35, 0.0, 1.0);
	float column = cell - grid.x * floor(cell / grid.x);
	float level = texture(sheet, (vec2(column, floor(cell / grid.x)) + uv) / grid).r;
	// Scanlines, till they're too fine to draw.
	float fine = clamp(1.0 - fwidth(UV.y) * 90.0, 0.0, 1.0);
	level *= 1.0 - 0.3 * fine * (0.5 + 0.5 * sin(UV.y * 330.0));
	level *= 0.92 + 0.3 * smoothstep(0.9, 1.0, fract(UV.y + t * 0.13));
	float out_now = step(1.0 - trouble * 0.4, hash(floor(t * 2.6) + 3.0)) * 0.85;
	float power = drawer.z * (1.0 - out_now) * (0.95 + 0.05 * sin(t * 31.0));
	ALBEDO = vec3(0.012);
	ROUGHNESS = 0.3;
	SPECULAR = 0.35;
	EMISSION = COLOR.rgb * (level * 1.05 + 0.035) * power * gain;
}
"""

## The recording over the projector: whoever it is, with their own clothes and
## face, in one colour of light with lines missing. Not blended, so there's
## nothing to sort.
const GHOST_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D skin : source_color, hint_default_white;
uniform sampler2D folds : hint_normal;
uniform vec4 base : source_color = vec4(1.0);
uniform vec4 tint : source_color = vec4(0.3, 0.92, 0.88, 1.0);
uniform float cut = 0.0;
uniform float shown = 1.0;
varying float high;

float hash(float n) {
	return fract(sin(mod(n, 971.0) * 12.9898) * 4375.5453);
}

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	high = at.y;
	float band = floor(at.y * 14.0);
	float now = floor(TIME * 9.0);
	float slip = step(0.93, hash(band + now * 5.0)) * (hash(band * 2.0 + now) - 0.5) * 0.16;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(slip, 0.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec4 cloth = texture(skin, UV) * base;
	if (cloth.a < cut) {
		discard;
	}
	if (fract(high * 62.0 - TIME * 0.6) < 0.36) {
		discard;
	}
	// It comes up from the feet, and goes the same way.
	if (hash(floor(FRAGCOORD.x / 2.0) + floor(FRAGCOORD.y / 2.0) * 37.0) > shown) {
		discard;
	}
	vec3 fold = texture(folds, UV).xyz * 2.0 - 1.0;
	vec3 facing = normalize(TANGENT * fold.x * 1.6 + BINORMAL * fold.y * 1.6 + NORMAL * max(fold.z, 0.3));
	float edge = 1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float light = 0.12 + 0.95 * clamp(dot(facing, normalize(vec3(0.75, 0.55, 0.45))), 0.0, 1.0);
	float level = dot(cloth.rgb, vec3(0.3, 0.59, 0.11));
	float flicker = 0.86 + 0.14 * sin(TIME * 23.0) * sin(TIME * 3.1);
	ALBEDO = tint.rgb * (pow(level, 0.95) * light * 2.6 + edge * edge * 0.5 + 0.05) * flicker;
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


## Somebody who isn't in the story.
static func anybody(rng: RandomNumberGenerator) -> int:
	return rng.randi() % HallFaces.BRANNICK


# --- Drawers ----------------------------------------------------------------------

## Drawers with their middles at `places`, facing +Z of each. They start out
## dark: light_drawer() them. `gain` is how bright the screens are.
static func drawers(parent: Node3D, node_name: String, places: Array[Transform3D], gain := 1.0) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _drawer_mesh(gain)
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.multimesh = many
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	for i in places.size():
		light_drawer(instance, i, HallFaces.VACANT, GONE, 0.0)
	return instance


## Puts `cell` of the sheet on a drawer. `trouble` (0 to 1) is how badly it's
## failing.
static func light_drawer(where: MultiMeshInstance3D, i: int, cell: int, color: Color, power := 1.0, trouble := 0.0) -> void:
	where.multimesh.set_instance_color(i, color)
	where.multimesh.set_instance_custom_data(i, Color(cell, fposmod(i * 0.377 + where.position.length(), 1.0), power, trouble))


## Lights a wall of them as they've been left: a good many dark, most of the
## rest paid up, some owing.
static func light_wall(where: MultiMeshInstance3D, rng: RandomNumberGenerator, dark := 0.42) -> void:
	for i in where.multimesh.instance_count:
		var roll := rng.randf()
		var faint := rng.randf_range(0.35, 0.9)
		if roll < dark:
			light_drawer(where, i, HallFaces.VACANT, GONE, 0.25 if rng.randf() < 0.25 else 0.0, 0.0)
		elif roll < dark + (1.0 - dark) * 0.66:
			light_drawer(where, i, anybody(rng), KEPT, faint, 0.5 if rng.randf() < 0.08 else 0.02)
		elif roll < dark + (1.0 - dark) * 0.88:
			light_drawer(where, i, anybody(rng), OWING, faint, 0.3 if rng.randf() < 0.3 else 0.04)
		else:
			light_drawer(where, i, anybody(rng), LATE, faint, rng.randf_range(0.3, 0.9))


static func _drawer_mesh(gain: float) -> Mesh:
	var key := "drawer_%.2f" % gain
	if not _made.has(key):
		if not _made.has("screen_shader"):
			var shader := Shader.new()
			shader.code = SCREEN_SHADER
			_made["screen_shader"] = shader
		var screen := ShaderMaterial.new()
		screen.shader = _made["screen_shader"]
		screen.set_shader_parameter("sheet", load(ART % "faces"))
		screen.set_shader_parameter("grid", Vector2(TAG_GRID))
		screen.set_shader_parameter("gain", gain)
		var batch := MeshBatch.new()
		var steel := FukuGrime.dirty(Color(0.13, 0.125, 0.12), 0.6)
		var rust := FukuGrime.dirty(Color(0.17, 0.085, 0.045), 0.8)
		# A tray with the screen sunk in it, and a pull along the bottom.
		batch.box(steel, Vector3(DRAWER.x - 0.012, DRAWER.y - 0.012, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), false)
		for side: float in [-1.0, 1.0]:
			batch.box(rust, Vector3(0.022, DRAWER.y - 0.012, 0.03), Transform3D(Basis.IDENTITY, Vector3(side * (DRAWER.x / 2.0 - 0.017), 0.0, 0.025)), false)
		batch.box(rust, Vector3(DRAWER.x - 0.05, 0.02, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, DRAWER.y / 2.0 - 0.016, 0.025)), false)
		batch.box(rust, Vector3(DRAWER.x - 0.05, 0.034, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, -DRAWER.y / 2.0 + 0.023, 0.025)), false)
		batch.box(BoozerKit.brass(), Vector3(0.09, 0.012, 0.016), Transform3D(Basis.IDENTITY, Vector3(0.0, -DRAWER.y / 2.0 + 0.023, 0.05)), false)
		batch.quad_from_sheet(screen, SCREEN, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.006, 0.018)), Rect2(0.0, 0.0, 1.0, 1.0))
		_made[key] = _mesh_of(batch)
	return _made[key]


## One of a person's materials, as light.
static func ghostly(source: Material) -> ShaderMaterial:
	if not _made.has("ghost_shader"):
		var shader := Shader.new()
		shader.code = GHOST_SHADER
		_made["ghost_shader"] = shader
	var material := ShaderMaterial.new()
	material.shader = _made["ghost_shader"]
	material.set_shader_parameter("tint", GHOST)
	var cloth := source as BaseMaterial3D
	if cloth:
		material.set_shader_parameter("base", cloth.albedo_color)
		if cloth.albedo_texture:
			material.set_shader_parameter("skin", cloth.albedo_texture)
		if cloth.normal_texture:
			material.set_shader_parameter("folds", cloth.normal_texture)
		if cloth.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			material.set_shader_parameter("cut", 0.35)
	return material


# --- Tags and paper ---------------------------------------------------------------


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


## A joss stick: a red wire with a light on the end that never burns down.
static func joss(batch: MeshBatch, foot: Vector3, tall: float, lit := true) -> void:
	batch.rod(MegablockKit.flat(Color(0.2, 0.03, 0.02), 0.6), 0.005, foot, foot + Vector3(0.0, tall, 0.0))
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.16, 0.05), 3.0) if lit else MegablockKit.flat(Color(0.08, 0.02, 0.015), 0.4), 0.009, 0.024, Transform3D(Basis.IDENTITY, foot + Vector3(0.0, tall, 0.0)), true, false, 6)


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


## Lettering lit from inside, in the dot font (DOTS), the heavy one (BLOCK) or
## the English one (TECH).
static func sign_text(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, face := DOTS, upright := false, glow := true) -> Label3D:
	var label := BoozerKit.text(parent, "\n".join(words.split("")) if upright else words, pos, rot_y_deg, 128, color, glow, size / 128.0)
	label.font = load(face)
	if upright:
		label.line_spacing = 134.0 - label.font.get_height(128)
	return label


static func play(parent: Node3D, file: String, at: Vector3, volume_db := 0.0) -> void:
	var player := WorldSounds.emitter(parent, volume_db, 0.0, 22.0)
	player.position = at
	player.stream = load(SOUNDS % file)
	player.finished.connect(player.queue_free)
	player.play()

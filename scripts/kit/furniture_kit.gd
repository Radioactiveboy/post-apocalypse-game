class_name FurnitureKit
extends RefCounted
## Heavy, well-made furniture and fittings for the hive: brutalist cast
## concrete, welded and bolted steel, worn vinyl and cloth, cogitator
## screens. The code-built pieces are chamfered on every edge (see
## MeshBatch.bevel_box) and batched one mesh per piece, so they look solid
## up close and stay cheap on the web build.
##
## Every builder adds its piece under `parent` at a local `pos` and returns
## the Node3D it added. Pieces stand on `pos` and face +Z before `rot_y_deg`
## (the side a person uses: the customer side of a counter, the screen of a
## terminal, the front of a barricade). Solid pieces carry their own
## StaticBody3D. Lights are optional where a piece has one, because the
## web renderer only lights each mesh with a few lights.
##
## Scanned furniture (stools, chairs, a sofa, a desk, a TV, a cooking pot...)
## comes from Poly Haven through GrimeKit.model(); see FURNITURE_MODELS and
## docs/furniture-kit.md.

## The HD scans in assets/kit/models that suit interiors, for
## GrimeKit.model(parent, id, pos, rot_y_deg).
const FURNITURE_MODELS: Array[String] = [
	"metal_stool_01", "metal_stool_02", "plastic_monobloc_chair_01", "SchoolChair_01",
	"sofa_02", "metal_office_desk", "Television_01", "CashRegister_01",
	"pot_enamel_01", "russian_food_cans_01", "plastic_jerrycan", "propane_tank",
	"hanging_industrial_lamp", "industrial_wall_lamp", "portable_searchlight",
	"worn_metal_rack", "metal_tool_chest", "drawer_cabinet", "standing_chalkboard_01",
	"street_rat", "portable_generator", "ceiling_fan", "tool_cart",
	"bleach_bottle", "multi_cleaner_5_litre", "wicker_basket_01", "WetFloorSign_01", "wall_clock",
	"chinese_screen_panels", "small_wooden_table_01", "wooden_bucket_02", "folding_wooden_stool",
	"ornate_mirror_01", "vintage_wooden_drawer_01",
]

static var _materials: Dictionary[String, Resource] = {}


# --- Materials ---------------------------------------------------------------

## Cast concrete, a shade darker and colder than the walls.
static func cast_concrete() -> StandardMaterial3D:
	return GrimeMaterials.concrete(Color(0.6, 0.59, 0.56))


## Dark painted gunmetal, chipped through to rust.
static func gunmetal() -> StandardMaterial3D:
	return GrimeMaterials.metal_panel(Color(0.34, 0.35, 0.36))


## Grey painted steel.
static func steel() -> StandardMaterial3D:
	return GrimeMaterials.metal_panel(Color(0.62, 0.62, 0.6))


## Paint in any colour over the same rusting steel.
static func paint(tint: Color) -> StandardMaterial3D:
	return GrimeMaterials.metal_panel(tint)


## Bare worn metal for rails, knobs, tube frames and bolts.
static func bright_metal() -> StandardMaterial3D:
	return _flat("bright", Color(0.56, 0.55, 0.53), 0.38, 0.95)


## Blackened iron for bolts, hinges and grilles.
static func black_iron() -> StandardMaterial3D:
	return _flat("iron", Color(0.09, 0.09, 0.09), 0.6, 0.85)


## Cracked vinyl upholstery.
static func vinyl(color: Color) -> StandardMaterial3D:
	return _flat("vinyl", color, 0.5, 0.0)


## Woven cloth: blankets, banners, curtains.
static func cloth(color: Color) -> StandardMaterial3D:
	var key := "cloth" + color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 1.0
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials[key] = material
	return _materials[key] as StandardMaterial3D


## Self-lit colour (GrimeMaterials.glow).
static func glow(color: Color, strength := 3.0) -> StandardMaterial3D:
	return GrimeMaterials.glow(color, strength)


## A cogitator screen: unlit phosphor colour with crawling scanlines and a
## faint roll bar. Plain unshaded shader, so it works on the web too.
static func screen(color: Color, strength := 1.6) -> ShaderMaterial:
	var key := "screen%s%.2f" % [color.to_html(), strength]
	if not _materials.has(key):
		if not _materials.has("screen_shader"):
			var shader := Shader.new()
			shader.code = """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec4 tint : source_color = vec4(0.3, 1.0, 0.5, 1.0);
uniform float strength = 1.6;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float h = world_pos.y;
	float lines = 0.72 + 0.28 * sin(h * 900.0);
	float roll = 0.85 + 0.15 * smoothstep(0.0, 0.08, fract(h * 1.3 - TIME * 0.4));
	float flick = 0.94 + 0.06 * sin(TIME * 37.0 + world_pos.x * 3.0);
	ALBEDO = tint.rgb * strength * 0.35 * lines * roll * flick;
}
"""
			_materials["screen_shader"] = shader
		var material := ShaderMaterial.new()
		material.shader = _materials["screen_shader"] as Shader
		material.set_shader_parameter("tint", color)
		material.set_shader_parameter("strength", strength)
		_materials[key] = material
	return _materials[key] as ShaderMaterial


# --- Structure: brutalist concrete and steel ----------------------------------

## A square cast-concrete column from the floor to `height`: a stepped
## plinth and bolted steel collar at the foot, recessed channels up each
## face, a hazard band at knee height and a stepped capital. An `accent`
## with alpha lights the channels' lower half in that colour.
static func pillar(parent: Node3D, pos: Vector3, height := 4.5, width := 0.9, rot_y_deg := 0.0, accent := Color(0.0, 0.0, 0.0, 0.0)) -> Node3D:
	var root := _root(parent, "Pillar", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var concrete := cast_concrete()
	var w := width
	batch.bevel_box(concrete, Vector3(w + 0.32, 0.45, w + 0.32), _at(0.0, 0.225, 0.0), 0.06, false)
	batch.bevel_box(gunmetal(), Vector3(w + 0.12, 0.3, w + 0.12), _at(0.0, 0.6, 0.0), 0.025, false)
	var shaft_bottom := 0.75
	var shaft_top := height - 0.6
	batch.bevel_box(concrete, Vector3(w, shaft_top - shaft_bottom, w), _at(0.0, (shaft_bottom + shaft_top) / 2.0, 0.0), 0.07, false)
	batch.bevel_box(GrimeMaterials.hazard_stripes(), Vector3(w + 0.02, 0.28, w + 0.02), _at(0.0, 1.15, 0.0), 0.015, false)
	batch.bevel_box(concrete, Vector3(w + 0.22, 0.3, w + 0.22), _at(0.0, height - 0.45, 0.0), 0.05, false)
	batch.bevel_box(concrete, Vector3(w + 0.44, 0.3, w + 0.44), _at(0.0, height - 0.15, 0.0), 0.06, false)
	var lit := accent.a > 0.0
	for face in 4:
		var turn := Basis(Vector3.UP, face * PI / 2.0)
		# A dark recessed channel and the collar's bolts on each face.
		batch.box(black_iron(), Vector3(0.12, shaft_top - shaft_bottom - 0.9, 0.02), Transform3D(turn, Vector3(0.0, (shaft_bottom + shaft_top) / 2.0 + 0.3, w / 2.0 + 0.002)), false)
		if lit:
			batch.box(glow(accent, 2.5), Vector3(0.04, 1.4, 0.02), Transform3D(turn, Vector3(0.0, 2.25, w / 2.0 + 0.008)), false)
		for k in 3:
			var x := (k - 1) * (w * 0.35)
			batch.cylinder(bright_metal(), 0.025, 0.03, Transform3D(turn * Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0.6, w / 2.0 + 0.07)))
	batch.add_solid(Vector3(w + 0.32, height, w + 0.32), _at(0.0, height / 2.0, 0.0))
	batch.build(root, "Mesh")
	return root


## A tapering concrete fin standing out `depth` from a wall, for breaking up
## long walls. Its back is on `pos`; it sticks out toward +Z.
static func wall_rib(parent: Node3D, pos: Vector3, height := 4.0, depth := 0.5, rot_y_deg := 0.0, thickness := 0.35) -> Node3D:
	var root := _root(parent, "WallRib", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var profile := PackedVector2Array([
		Vector2(0.0, 0.0), Vector2(depth, 0.0), Vector2(depth, 0.35), Vector2(depth * 0.55, height * 0.55),
		Vector2(depth * 0.4, height - 0.3), Vector2(depth * 0.55, height - 0.3), Vector2(depth * 0.55, height), Vector2(0.0, height),
	])
	# Profile across X (out from the wall) and Y, pushed along X: turn it so
	# the profile's X runs along +Z.
	batch.prism(cast_concrete(), profile, thickness, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO))
	batch.bevel_box(gunmetal(), Vector3(thickness + 0.04, 0.12, depth * 0.5), _at(0.0, 2.2, depth * 0.3), 0.015, false)
	batch.build(root, "Mesh")
	return root


## A heavy portal frame for a doorway or a guarded stair: chamfered
## concrete jambs, a deep lintel with a stepped crown, a steel inner frame
## with hazard-striped edges and two amber warning lamps. `width` and
## `height` are the clear opening.
static func gate_arch(parent: Node3D, pos: Vector3, width := 4.0, height := 3.4, rot_y_deg := 0.0, lamps := true) -> Node3D:
	var root := _root(parent, "GateArch", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var concrete := cast_concrete()
	var jamb := 0.9
	var depth := 1.2
	for side: float in [-1.0, 1.0]:
		var x := side * (width / 2.0 + jamb / 2.0)
		batch.bevel_box(concrete, Vector3(jamb, height, depth), _at(x, height / 2.0, 0.0), 0.08)
		batch.bevel_box(concrete, Vector3(jamb + 0.2, 0.5, depth + 0.2), _at(x, 0.25, 0.0), 0.06, false)
		# Steel liner and hazard edge inside the opening.
		batch.bevel_box(gunmetal(), Vector3(0.08, height, depth - 0.2), _at(side * (width / 2.0 - 0.04), height / 2.0, 0.0), 0.02, false)
		batch.box(GrimeMaterials.hazard_stripes(), Vector3(0.1, height - 0.2, 0.05), _at(side * (width / 2.0 - 0.02), height / 2.0, depth / 2.0 - 0.06), false)
		for k in 4:
			batch.cylinder(bright_metal(), 0.03, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(side * (width / 2.0 + 0.25), 0.6 + k * (height - 1.0) / 3.0, depth / 2.0 + 0.01)))
	var span := width + jamb * 2.0
	batch.bevel_box(concrete, Vector3(span + 0.3, 1.0, depth + 0.2), _at(0.0, height + 0.5, 0.0), 0.08)
	batch.bevel_box(concrete, Vector3(span - 0.6, 0.35, depth - 0.1), _at(0.0, height + 1.175, 0.0), 0.06, false)
	batch.bevel_box(concrete, Vector3(span - 1.8, 0.3, depth - 0.3), _at(0.0, height + 1.5, 0.0), 0.05, false)
	batch.bevel_box(gunmetal(), Vector3(width, 0.1, depth - 0.2), _at(0.0, height + 0.05, 0.0), 0.02, false)
	batch.box(black_iron(), Vector3(width * 0.6, 0.2, 0.03), _at(0.0, height + 0.55, depth / 2.0 + 0.1), false)
	if lamps:
		for side: float in [-1.0, 1.0]:
			var at := Vector3(side * (width / 2.0 + jamb / 2.0), height - 0.3, depth / 2.0 + 0.08)
			batch.bevel_box(black_iron(), Vector3(0.22, 0.22, 0.12), Transform3D(Basis.IDENTITY, at), 0.02, false)
			batch.cylinder(glow(Color(1.0, 0.55, 0.1), 3.0), 0.07, 0.1, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.0, 0.08)))
	batch.build(root, "Mesh")
	if lamps:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.15)
		light.light_energy = 1.2
		light.omni_range = 5.0
		light.position = Vector3(0.0, height - 0.4, depth / 2.0 + 0.6)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT))
	return root


# --- Barricades ------------------------------------------------------------------

## A concrete jersey barrier `length` long (along X), chamfered, with a
## worn hazard band and lifting loops on top.
static func jersey_barrier(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, length := 2.0, striped := true) -> Node3D:
	var root := _root(parent, "Barrier", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var profile := PackedVector2Array([
		Vector2(-0.3, 0.0), Vector2(0.3, 0.0), Vector2(0.3, 0.08), Vector2(0.17, 0.3),
		Vector2(0.11, 0.8), Vector2(0.08, 0.84), Vector2(-0.08, 0.84), Vector2(-0.11, 0.8),
		Vector2(-0.17, 0.3), Vector2(-0.3, 0.08),
	])
	# Profile across Z, pushed along X.
	batch.prism(cast_concrete(), profile, length, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO))
	if striped:
		for side: float in [-1.0, 1.0]:
			var face := Transform3D(Basis(Vector3.RIGHT, side * -0.12), Vector3(0.0, 0.58, side * 0.142))
			batch.box(GrimeMaterials.hazard_stripes(), Vector3(length - 0.1, 0.2, 0.01), face, false)
	for x: float in [-length / 2.0 + 0.35, length / 2.0 - 0.35]:
		batch.rod(black_iron(), 0.015, Vector3(x - 0.07, 0.84, 0.0), Vector3(x - 0.07, 0.92, 0.0))
		batch.rod(black_iron(), 0.015, Vector3(x + 0.07, 0.84, 0.0), Vector3(x + 0.07, 0.92, 0.0))
		batch.rod(black_iron(), 0.015, Vector3(x - 0.08, 0.92, 0.0), Vector3(x + 0.08, 0.92, 0.0))
	batch.build(root, "Mesh")
	return root


## A wall of scavenged steel plates welded over I-beam posts, braced from
## behind (-Z), with sharpened rebar along the top and a peep slot. `stencil`
## is sprayed across the front if given ("TOLL 20 KIN"). `seed` changes the
## plates. Solid, `width` along X.
static func plate_barricade(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, width := 4.0, height := 2.4, rng_seed := 0, stencil := "", stencil_color := Color(0.85, 0.15, 0.1)) -> Node3D:
	var root := _root(parent, "Barricade", pos, rot_y_deg)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var batch := MeshBatch.new()
	var plates: Array[Material] = [GrimeMaterials.rusted_metal(), paint(Color(0.32, 0.34, 0.3)), GrimeMaterials.container_metal(Color(0.55, 0.3, 0.22)), gunmetal()]
	# Ground beam and the posts behind.
	batch.bevel_box(GrimeMaterials.rusted_metal(), Vector3(width + 0.2, 0.22, 0.5), _at(0.0, 0.11, -0.12), 0.02)
	var posts := maxi(2, ceili(width / 1.6) + 1)
	for i in posts:
		var x := lerpf(-width / 2.0 + 0.15, width / 2.0 - 0.15, float(i) / (posts - 1))
		_ibeam(batch, Vector3(x, 0.0, -0.18), height + 0.25)
		# A kicker strut down to the floor behind.
		batch.rod(GrimeMaterials.rusted_metal(), 0.04, Vector3(x, height * 0.7, -0.25), Vector3(x, 0.05, -1.1))
		batch.bevel_box(GrimeMaterials.rusted_metal(), Vector3(0.25, 0.04, 0.25), _at(x, 0.02, -1.1), 0.01, false)
	# Overlapping plates, each a little off square.
	var x0 := -width / 2.0
	var layer := 0
	while x0 < width / 2.0 - 0.05:
		var w := minf(rng.randf_range(0.8, 1.4), width / 2.0 - x0)
		var h := height - rng.randf_range(0.0, 0.35)
		var tilt := rng.randf_range(-0.03, 0.03)
		var z := 0.02 + (layer % 2) * 0.035
		var plate := Transform3D(Basis(Vector3.BACK, tilt), Vector3(x0 + w / 2.0, 0.2 + h / 2.0, z))
		batch.bevel_box(plates[rng.randi() % plates.size()], Vector3(w + 0.08, h, 0.03), plate, 0.008, false)
		# Weld beads down the joins and bolt heads along the rails.
		batch.box(black_iron(), Vector3(0.025, h - 0.1, 0.02), plate * Transform3D(Basis.IDENTITY, Vector3(-w / 2.0 - 0.02, 0.0, 0.02)), false)
		for y: float in [-h / 2.0 + 0.25, h / 2.0 - 0.3]:
			for k in 3:
				var bx := lerpf(-w / 2.0 + 0.12, w / 2.0 - 0.12, k / 2.0)
				batch.cylinder(bright_metal(), 0.022, 0.025, plate * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(bx, y, 0.025)))
		x0 += w
		layer += 1
	# A peep slot with a sliding cover.
	var slot := Vector3(width * 0.2, 1.55, 0.09)
	batch.box(_flat("void", Color(0.01, 0.01, 0.01), 1.0, 0.0), Vector3(0.45, 0.1, 0.02), Transform3D(Basis.IDENTITY, slot), false)
	batch.bevel_box(gunmetal(), Vector3(0.6, 0.05, 0.04), Transform3D(Basis.IDENTITY, slot + Vector3(0.0, 0.09, 0.01)), 0.01, false)
	# Sharpened rebar along the top, leaning every which way.
	var rebar := GrimeMaterials.rusted_metal()
	var count := int(width / 0.22)
	for i in count:
		var x := -width / 2.0 + 0.1 + i * (width - 0.2) / maxf(count - 1, 1)
		var base := Vector3(x, height - 0.2, 0.06)
		var tip := base + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.45, 0.8), rng.randf_range(0.05, 0.3))
		batch.rod(rebar, 0.012, base, tip)
	batch.add_solid(Vector3(width, height + 0.4, 0.45), _at(0.0, (height + 0.4) / 2.0, -0.05))
	batch.build(root, "Mesh")
	if stencil != "":
		var label := _label(root, stencil, Vector3(0.0, height * 0.55, 0.11), 0.0, 0.009, Color(stencil_color, 0.85))
		label.shaded = true
		label.rotation_degrees.z = rng.randf_range(-4.0, 4.0)
	return root


## Coils of razor wire between two points, `radius` across, with barbs.
## No collision: put it on top of something solid.
static func razor_wire(parent: Node3D, from: Vector3, to: Vector3, radius := 0.28, coils_per_metre := 4.0) -> Node3D:
	var root := Node3D.new()
	root.name = "RazorWire"
	parent.add_child(root)
	var batch := MeshBatch.new()
	var axis := to - from
	var length := axis.length()
	if length < 0.01:
		return root
	var along := axis / length
	var side := along.cross(Vector3.UP)
	if side.length_squared() < 0.01:
		side = along.cross(Vector3.RIGHT)
	side = side.normalized()
	var up := side.cross(along).normalized()
	var steps := maxi(12, int(length * coils_per_metre * 10.0))
	var wire := bright_metal()
	var previous := from + up * radius
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var a := t * length * coils_per_metre * TAU
		# Coils sag a touch under their own weight.
		var sag := sin(t * PI) * radius * 0.4
		var point := from + axis * t + up * (cos(a) * radius - sag) + side * sin(a) * radius
		batch.rod(wire, 0.004, previous, point)
		if i % 3 == 0:
			var barb := (point - previous).cross(up).normalized() * 0.035
			batch.rod(wire, 0.003, point - barb, point + barb)
		previous = point
	batch.build(root, "Mesh", false)
	return root


## A site floodlight on a tripod, lamp at about 2.3 m tilted down by
## `tilt_deg`, shining toward +Z. With `lit`, a shadowless spotlight.
static func floodlight(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, color := Color(1.0, 0.92, 0.75), tilt_deg := 25.0, lit := true) -> Node3D:
	var root := _root(parent, "Floodlight", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var iron := black_iron()
	var top := Vector3(0.0, 1.9, 0.0)
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var foot := Vector3(cos(a) * 0.55, 0.0, sin(a) * 0.55)
		batch.rod(gunmetal(), 0.022, foot, top + Vector3(0.0, -0.4, 0.0))
		batch.bevel_box(GrimeMaterials.rubber(), Vector3(0.08, 0.03, 0.08), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.015, 0.0)), 0.01, false)
	batch.rod(gunmetal(), 0.03, top + Vector3(0.0, -0.5, 0.0), top + Vector3(0.0, 0.3, 0.0))
	var lamp := Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(tilt_deg)), top + Vector3(0.0, 0.42, 0.0))
	# Yoke either side, then the housing with its glass and guard bars.
	batch.bevel_box(iron, Vector3(0.62, 0.04, 0.06), Transform3D(Basis.IDENTITY, top + Vector3(0.0, 0.3, 0.0)), 0.01, false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(iron, Vector3(0.04, 0.22, 0.06), Transform3D(Basis.IDENTITY, top + Vector3(side * 0.29, 0.4, 0.0)), 0.01, false)
	batch.bevel_box(gunmetal(), Vector3(0.5, 0.36, 0.24), lamp, 0.035)
	for k in 5:
		batch.box(iron, Vector3(0.44, 0.015, 0.03), lamp * _at(0.0, -0.14 + k * 0.07, -0.13), false)
	batch.quad(glow(color, 4.0) if lit else _flat("deadglass", Color(0.3, 0.3, 0.28), 0.2, 0.0), Vector2(0.42, 0.28), lamp * _at(0.0, 0.0, 0.121))
	for k in 4:
		batch.box(iron, Vector3(0.012, 0.3, 0.012), lamp * _at(-0.15 + k * 0.1, 0.0, 0.14), false)
	batch.rod(GrimeMaterials.rubber(), 0.012, top + Vector3(0.0, 0.3, -0.1), Vector3(0.3, 0.0, -0.6))
	batch.add_solid(Vector3(0.5, 2.3, 0.5), _at(0.0, 1.15, 0.0))
	batch.build(root, "Mesh")
	if lit:
		var light := SpotLight3D.new()
		light.light_color = color
		light.light_energy = 4.0
		light.spot_range = 16.0
		light.spot_angle = 38.0
		light.spot_attenuation = 0.8
		light.transform = lamp * _at(0.0, 0.0, 0.2)
		light.rotate_object_local(Vector3.UP, PI)
		root.add_child(light)
	return root


## A faction banner hung from a crossbar at `pos` (the bar's centre): heavy
## cloth with a swallowtail hem, a border in `trim` and an optional emblem
## (any short text, e.g. a glyph or a name). Faces +Z.
static func banner(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, color := Color(0.45, 0.06, 0.05), trim := Color(0.85, 0.65, 0.2), width := 1.2, length := 2.4, emblem := "") -> Node3D:
	var root := _root(parent, "Banner", pos, rot_y_deg)
	var batch := MeshBatch.new()
	batch.rod(black_iron(), 0.025, Vector3(-width / 2.0 - 0.15, 0.0, 0.0), Vector3(width / 2.0 + 0.15, 0.0, 0.0), true)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(GrimeMaterials.metal_panel(Color(0.75, 0.6, 0.25)), Vector3(0.07, 0.07, 0.07), _at(side * (width / 2.0 + 0.18), 0.0, 0.0), 0.02, false)
	# Cloth in vertical strips that ripple slightly in and out.
	var body := cloth(color)
	var edge := cloth(trim)
	var strips := 8
	var tail := length * 0.18
	for i in strips:
		var u0 := float(i) / strips
		var u1 := float(i + 1) / strips
		var x0 := lerpf(-width / 2.0, width / 2.0, u0)
		var x1 := lerpf(-width / 2.0, width / 2.0, u1)
		var z0 := sin(u0 * TAU * 1.5) * 0.03
		var z1 := sin(u1 * TAU * 1.5) * 0.03
		# The hem dips toward the middle of each half: a swallowtail.
		var h0 := length - tail * clampf(1.0 - absf(u0 - 0.5) * 4.0, 0.0, 1.0)
		var h1 := length - tail * clampf(1.0 - absf(u1 - 0.5) * 4.0, 0.0, 1.0)
		var a := Vector3(x0, -0.05, z0)
		var b := Vector3(x1, -0.05, z1)
		var c := Vector3(x1, -h1, z1)
		var d := Vector3(x0, -h0, z0)
		var n := (b - a).cross(d - a).normalized()
		batch.triangle(body, a, b, c, Transform3D.IDENTITY)
		batch.triangle(body, a, c, d, Transform3D.IDENTITY)
		# The border down the sides and along the hem, a hair in front.
		var front := n * -0.004 if n.z < 0.0 else n * 0.004
		var band := 0.07
		if i == 0 or i == strips - 1:
			var bx := x0 if i == 0 else x1
			var bz := z0 if i == 0 else z1
			var bh := h0 if i == 0 else h1
			var inward := 1.0 if i == 0 else -1.0
			batch.quad(edge, Vector2(band, bh - 0.1), Transform3D(Basis.IDENTITY, Vector3(bx + inward * band / 2.0, -0.05 - (bh - 0.1) / 2.0, bz + 0.004)))
		batch.triangle(edge, d + front, c + front, c + front + Vector3(0.0, band, 0.0), Transform3D.IDENTITY)
		batch.triangle(edge, d + front, c + front + Vector3(0.0, band, 0.0), d + front + Vector3(0.0, band, 0.0), Transform3D.IDENTITY)
	batch.build(root, "Mesh", true)
	if emblem != "":
		var mark := _label(root, emblem, Vector3(0.0, -length * 0.42, 0.04), 0.0, 0.01, trim)
		mark.shaded = true
	return root


# --- Counters, kitchens and tables -----------------------------------------------

## A service counter `length` long: cast-concrete plinth and end caps,
## fluted steel front, a thick worn top overhanging the customer side (+Z)
## and a strip of `accent` light under the lip. The server stands at -Z.
static func service_counter(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, length := 4.0, accent := Color(1.0, 0.3, 0.45), body_tint := Color(0.5, 0.16, 0.13)) -> Node3D:
	var root := _root(parent, "Counter", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var concrete := cast_concrete()
	var depth := 0.7
	batch.bevel_box(black_iron(), Vector3(length - 0.3, 0.14, depth - 0.12), _at(0.0, 0.07, -0.03), 0.01, false)
	batch.bevel_box(paint(body_tint), Vector3(length - 0.3, 0.86, depth), _at(0.0, 0.57, 0.0), 0.03, false)
	# Fluted front: one rib every 0.2 m.
	var ribs := int((length - 0.5) / 0.2)
	for i in ribs + 1:
		var x := -(length - 0.5) / 2.0 + i * (length - 0.5) / ribs
		batch.bevel_box(steel(), Vector3(0.07, 0.72, 0.035), _at(x, 0.57, depth / 2.0 + 0.017), 0.012, false)
	batch.bevel_box(steel(), Vector3(length - 0.3, 0.06, 0.05), _at(0.0, 0.2, depth / 2.0 + 0.02), 0.015, false)
	# Ends of cast concrete, a touch proud of the body.
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(concrete, Vector3(0.22, 1.02, depth + 0.1), _at(side * (length / 2.0 - 0.11), 0.51, 0.0), 0.04, false)
	# The top: a thick slab with a rolled front edge and a lit strip below.
	batch.bevel_box(steel(), Vector3(length + 0.06, 0.07, depth + 0.3), _at(0.0, 1.055, 0.12), 0.025, false)
	batch.bevel_box(GrimeMaterials.rubber(), Vector3(length + 0.02, 0.05, 0.05), _at(0.0, 1.04, depth / 2.0 + 0.28), 0.02, false)
	batch.box(glow(accent, 3.5), Vector3(length - 0.5, 0.02, 0.02), _at(0.0, 1.005, depth / 2.0 + 0.2), false)
	# A pass shelf on the server's side, under the top.
	batch.bevel_box(steel(), Vector3(length - 0.5, 0.03, 0.16), _at(0.0, 0.72, -depth / 2.0 - 0.08), 0.01, false)
	batch.add_solid(Vector3(length, 1.1, depth), _at(0.0, 0.55, 0.0))
	batch.build(root, "Mesh")
	return root


## A heavy steel cooking range `length` long, worked from +Z: oven doors and
## knobs on the front, glowing burner rings on the hob (`burners` of them),
## and with `hood` an extractor hood and duct rising to `ceiling` metres.
## Returns the root; the burner centres are in its "burners" meta (local),
## to stand pots on.
static func cooking_range(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, length := 2.4, burners := 3, hood := true, ceiling := 3.2) -> Node3D:
	var root := _root(parent, "Range", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var depth := 0.7
	var body := steel()
	batch.bevel_box(body, Vector3(length, 0.78, depth), _at(0.0, 0.47, 0.0), 0.025, false)
	for x: float in [-length / 2.0 + 0.08, length / 2.0 - 0.08]:
		for z: float in [-depth / 2.0 + 0.08, depth / 2.0 - 0.08]:
			batch.bevel_box(black_iron(), Vector3(0.06, 0.08, 0.06), _at(x, 0.04, z), 0.01, false)
	batch.bevel_box(black_iron(), Vector3(length + 0.02, 0.05, depth + 0.02), _at(0.0, 0.885, 0.0), 0.012, false)
	batch.bevel_box(body, Vector3(length, 0.18, 0.06), _at(0.0, 0.99, -depth / 2.0 + 0.03), 0.015, false)
	# Oven doors with bar handles; a row of knobs above them.
	var doors := maxi(1, int(length / 0.9))
	var door_w := (length - 0.12) / doors
	for i in doors:
		var x := -length / 2.0 + 0.06 + door_w * (i + 0.5)
		batch.bevel_box(gunmetal(), Vector3(door_w - 0.06, 0.5, 0.03), _at(x, 0.4, depth / 2.0 + 0.012), 0.012, false)
		batch.rod(bright_metal(), 0.013, Vector3(x - door_w * 0.32, 0.6, depth / 2.0 + 0.07), Vector3(x + door_w * 0.32, 0.6, depth / 2.0 + 0.07), true)
		for side: float in [-1.0, 1.0]:
			batch.rod(bright_metal(), 0.01, Vector3(x + side * door_w * 0.3, 0.6, depth / 2.0 + 0.02), Vector3(x + side * door_w * 0.3, 0.6, depth / 2.0 + 0.07))
		batch.box(_flat("void", Color(0.01, 0.01, 0.01), 1.0, 0.0), Vector3(door_w * 0.5, 0.12, 0.005), _at(x, 0.42, depth / 2.0 + 0.029), false)
	var knobs := burners * 2
	for k in knobs:
		var x := lerpf(-length / 2.0 + 0.2, length / 2.0 - 0.2, (k + 0.5) / knobs)
		batch.cylinder(black_iron(), 0.028, 0.035, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0.78, depth / 2.0 + 0.02)))
	# Burner rings, glowing underneath a cast grate.
	var centres: Array[Vector3] = []
	for k in burners:
		var x := lerpf(-length / 2.0, length / 2.0, (k + 0.5) / burners)
		var c := Vector3(x, 0.91, 0.0)
		centres.append(c + Vector3(0.0, 0.02, 0.0))
		batch.cylinder(black_iron(), 0.2, 0.012, _at(c.x, c.y, c.z))
		batch.cylinder(glow(Color(1.0, 0.42, 0.12), 3.0), 0.12, 0.006, _at(c.x, c.y + 0.008, c.z))
		batch.cylinder(black_iron(), 0.06, 0.012, _at(c.x, c.y + 0.012, c.z))
		for spoke in 4:
			var a := spoke * PI / 4.0
			batch.box(black_iron(), Vector3(0.44, 0.02, 0.025), Transform3D(Basis(Vector3.UP, a), c + Vector3(0.0, 0.02, 0.0)), false)
	root.set_meta("burners", centres)
	if hood:
		var bottom := 1.9
		var hood_depth := depth + 0.15
		# A sloped steel hood narrowing to a square duct.
		_frustum(batch, body, Vector2(length + 0.1, hood_depth), Vector2(0.5, 0.45), 0.55, Transform3D(Basis.IDENTITY, Vector3(0.0, bottom + 0.15, -0.05)))
		batch.bevel_box(body, Vector3(length + 0.1, 0.15, hood_depth), _at(0.0, bottom + 0.075, -0.05), 0.015, false)
		batch.box(GrimeMaterials.floor_grate(), Vector3(length - 0.05, 0.01, hood_depth - 0.15), _at(0.0, bottom - 0.005, -0.05), false)
		batch.box(glow(Color(1.0, 0.85, 0.6), 2.0), Vector3(length - 0.3, 0.015, 0.04), _at(0.0, bottom - 0.01, hood_depth / 2.0 - 0.12), false)
		var duct_bottom := bottom + 0.7
		if ceiling > duct_bottom:
			batch.bevel_box(GrimeMaterials.metal_panel(Color(0.5, 0.5, 0.48)), Vector3(0.5, ceiling - duct_bottom, 0.45), _at(0.0, (ceiling + duct_bottom) / 2.0, -0.05), 0.02, false)
			for k in int((ceiling - duct_bottom) / 0.6):
				batch.bevel_box(black_iron(), Vector3(0.54, 0.04, 0.49), _at(0.0, duct_bottom + 0.3 + k * 0.6, -0.05), 0.01, false)
	batch.add_solid(Vector3(length, 1.0, depth), _at(0.0, 0.5, 0.0))
	batch.build(root, "Mesh")
	return root


## A welded steel table, `size` across (X) and deep (Z): a chamfered top on
## a deep apron, square-tube legs with feet and a cross rail. Solid.
static func steel_table(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, size := Vector2(1.4, 0.8), top_tint := Color(0.55, 0.55, 0.53)) -> Node3D:
	var root := _root(parent, "Table", pos, rot_y_deg)
	var batch := MeshBatch.new()
	batch.bevel_box(paint(top_tint), Vector3(size.x, 0.05, size.y), _at(0.0, 0.755, 0.0), 0.018, false)
	batch.bevel_box(gunmetal(), Vector3(size.x - 0.12, 0.09, size.y - 0.12), _at(0.0, 0.685, 0.0), 0.012, false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := Vector3(sx * (size.x / 2.0 - 0.1), 0.0, sz * (size.y / 2.0 - 0.1))
			batch.bevel_box(gunmetal(), Vector3(0.055, 0.69, 0.055), _at(leg.x, 0.345, leg.z), 0.01, false)
			batch.bevel_box(GrimeMaterials.rubber(), Vector3(0.075, 0.025, 0.075), _at(leg.x, 0.0125, leg.z), 0.008, false)
			batch.cylinder(bright_metal(), 0.012, 0.01, _at(sx * (size.x / 2.0 - 0.05), 0.782, sz * (size.y / 2.0 - 0.05)))
	for sx: float in [-1.0, 1.0]:
		batch.bevel_box(gunmetal(), Vector3(0.035, 0.035, size.y - 0.2), _at(sx * (size.x / 2.0 - 0.1), 0.16, 0.0), 0.006, false)
	batch.bevel_box(gunmetal(), Vector3(size.x - 0.2, 0.035, 0.035), _at(0.0, 0.16, 0.0), 0.006, false)
	batch.add_solid(Vector3(size.x, 0.78, size.y), _at(0.0, 0.39, 0.0))
	batch.build(root, "Mesh")
	return root


## A round café table on a cast pedestal, rubber-edged top in `top_color`.
static func round_table(parent: Node3D, pos: Vector3, top_color := Color(0.5, 0.2, 0.15), radius := 0.45) -> Node3D:
	var root := _root(parent, "RoundTable", pos, 0.0)
	var batch := MeshBatch.new()
	batch.cylinder(black_iron(), 0.3, 0.04, _at(0.0, 0.02, 0.0), true, false, 24)
	batch.cylinder(gunmetal(), 0.12, 0.08, _at(0.0, 0.08, 0.0), true, false, 16)
	batch.cylinder(gunmetal(), 0.045, 0.62, _at(0.0, 0.43, 0.0), false)
	batch.cylinder(gunmetal(), 0.1, 0.05, _at(0.0, 0.715, 0.0), true, false, 16)
	batch.cylinder(vinyl(top_color), radius, 0.035, _at(0.0, 0.755, 0.0), true, false, 36)
	batch.cylinder(GrimeMaterials.rubber(), radius + 0.015, 0.03, _at(0.0, 0.755, 0.0), false, false, 36)
	batch.add_solid(Vector3(radius * 1.4, 0.78, radius * 1.4), _at(0.0, 0.39, 0.0))
	batch.build(root, "Mesh")
	return root


## A cast-concrete slab bench on two steel trestles, `length` along X.
static func bench(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, length := 2.0) -> Node3D:
	var root := _root(parent, "Bench", pos, rot_y_deg)
	var batch := MeshBatch.new()
	batch.bevel_box(cast_concrete(), Vector3(length, 0.12, 0.46), _at(0.0, 0.42, 0.0), 0.03, false)
	var trestle := PackedVector2Array([Vector2(-0.24, 0.0), Vector2(0.24, 0.0), Vector2(0.18, 0.36), Vector2(-0.18, 0.36)])
	for side: float in [-1.0, 1.0]:
		var x := side * (length / 2.0 - 0.3)
		batch.prism(gunmetal(), trestle, 0.08, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, 0.0, 0.0)), false)
		batch.bevel_box(gunmetal(), Vector3(0.14, 0.02, 0.4), _at(x, 0.37, 0.0), 0.005, false)
	batch.add_solid(Vector3(length, 0.48, 0.46), _at(0.0, 0.24, 0.0))
	batch.build(root, "Mesh")
	return root


# --- Living quarters ---------------------------------------------------------------

## A welded tube-frame bunk, head toward -Z: a spring grate, a buttoned
## mattress, a pillow and a blanket in `blanket` turned back over the foot.
## With `double`, a second bunk above and a ladder at the foot.
static func bunk(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, blanket := Color(0.32, 0.3, 0.26), double := false) -> Node3D:
	var root := _root(parent, "Bunk", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var frame := bright_metal()
	var w := 0.95
	var l := 2.05
	var top := 1.75 if double else 0.95
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			batch.cylinder(frame, 0.022, top, _at(sx * w / 2.0, top / 2.0, sz * l / 2.0))
			batch.cylinder(GrimeMaterials.rubber(), 0.028, 0.03, _at(sx * w / 2.0, 0.015, sz * l / 2.0))
	var levels: Array[float] = [0.36]
	if double:
		levels.append(1.36)
	for y in levels:
		for sx: float in [-1.0, 1.0]:
			batch.rod(frame, 0.018, Vector3(sx * w / 2.0, y, -l / 2.0), Vector3(sx * w / 2.0, y, l / 2.0))
		batch.box(GrimeMaterials.floor_grate(), Vector3(w - 0.04, 0.02, l - 0.04), _at(0.0, y + 0.01, 0.0), false)
		_mattress(batch, Vector3(0.0, y + 0.02, 0.0), w - 0.06, l - 0.06, blanket)
	# Head and foot rails.
	for sz: float in [-1.0, 1.0]:
		for y: float in [0.62 if not double else 0.62, top - 0.04]:
			batch.rod(frame, 0.018, Vector3(-w / 2.0, y, sz * l / 2.0), Vector3(w / 2.0, y, sz * l / 2.0))
		for k in 3:
			var x := -w / 4.0 + k * w / 4.0
			batch.rod(frame, 0.01, Vector3(x, levels[0], sz * l / 2.0), Vector3(x, 0.62, sz * l / 2.0))
	if double:
		for k in 4:
			var y := 0.5 + k * 0.28
			batch.rod(frame, 0.012, Vector3(w / 2.0, y, l / 2.0 - 0.45), Vector3(w / 2.0, y, l / 2.0 - 0.05))
		batch.rod(frame, 0.018, Vector3(w / 2.0, 0.0, l / 2.0 - 0.45), Vector3(w / 2.0, top - 0.05, l / 2.0 - 0.45))
		batch.rod(frame, 0.018, Vector3(-w / 2.0, top - 0.04, -l / 2.0), Vector3(-w / 2.0, top - 0.04, l / 2.0))
		batch.rod(frame, 0.018, Vector3(w / 2.0, top - 0.04, -l / 2.0), Vector3(w / 2.0, top - 0.04, l / 2.0))
	batch.add_solid(Vector3(w, 0.6, l), _at(0.0, 0.3, 0.0))
	if double:
		batch.add_solid(Vector3(w, 0.15, l), _at(0.0, 1.45, 0.0))
	batch.build(root, "Mesh")
	return root


## A bank of `count` steel lockers, doors at +Z: louvred vents, a handle and
## hasp, a stencilled number and a sloped top. `first_number` labels the
## first door. Solid, centred on `pos`.
static func locker_bank(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, count := 3, tint := Color(0.36, 0.42, 0.38), first_number := 1) -> Node3D:
	var root := _root(parent, "Lockers", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var w := 0.46
	var total := w * count
	var depth := 0.5
	var height := 1.9
	batch.bevel_box(black_iron(), Vector3(total - 0.04, 0.1, depth - 0.06), _at(0.0, 0.05, -0.02), 0.01, false)
	batch.bevel_box(paint(tint), Vector3(total, height - 0.1, depth), _at(0.0, 0.1 + (height - 0.1) / 2.0, 0.0), 0.02, false)
	# Sloped top so nothing gets stashed up there.
	var slope := PackedVector2Array([Vector2(-depth / 2.0, 0.0), Vector2(depth / 2.0, 0.0), Vector2(depth / 2.0, 0.04), Vector2(-depth / 2.0, 0.2)])
	batch.prism(paint(tint), slope, total, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.0, height, 0.0)), false)
	var door_material := paint(tint.lightened(0.08))
	for i in count:
		var x := -total / 2.0 + w * (i + 0.5)
		var door := _at(x, 0.12 + (height - 0.16) / 2.0, depth / 2.0 + 0.008)
		batch.bevel_box(door_material, Vector3(w - 0.04, height - 0.2, 0.016), door, 0.006, false)
		for k in 5:
			batch.box(black_iron(), Vector3(w * 0.5, 0.012, 0.006), door * _at(0.0, (height - 0.2) / 2.0 - 0.14 - k * 0.045, 0.01), false)
			batch.box(black_iron(), Vector3(w * 0.5, 0.012, 0.006), door * _at(0.0, -(height - 0.2) / 2.0 + 0.1 + k * 0.045, 0.01), false)
		batch.bevel_box(bright_metal(), Vector3(0.03, 0.14, 0.03), door * _at(w * 0.32, 0.0, 0.02), 0.008, false)
		batch.bevel_box(bright_metal(), Vector3(0.06, 0.04, 0.02), door * _at(w * 0.32, -0.12, 0.015), 0.006, false)
		var number := _label(root, "%02d" % (first_number + i), Vector3(x, height - 0.55, depth / 2.0 + 0.02), 0.0, 0.0022, Color(0.85, 0.82, 0.7, 0.8))
		number.shaded = true
	batch.add_solid(Vector3(total, height + 0.1, depth), _at(0.0, (height + 0.1) / 2.0, 0.0))
	batch.build(root, "Mesh")
	return root


## A steel shelf on two welded brackets, its back on the wall at `pos`
## (height of the board), sticking out toward +Z. `clutter` fills it with
## tins, jars and boxes picked by `rng_seed`.
static func wall_shelf(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, width := 1.2, clutter := true, rng_seed := 0) -> Node3D:
	var root := _root(parent, "Shelf", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var depth := 0.3
	batch.bevel_box(gunmetal(), Vector3(width, 0.03, depth), _at(0.0, 0.0, depth / 2.0), 0.008, false)
	batch.bevel_box(gunmetal(), Vector3(width, 0.05, 0.012), _at(0.0, 0.035, depth - 0.006), 0.004, false)
	var bracket := PackedVector2Array([Vector2(0.0, 0.0), Vector2(depth - 0.03, 0.0), Vector2(0.0, -0.22)])
	for side: float in [-1.0, 1.0]:
		batch.prism(black_iron(), bracket, 0.02, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(side * (width / 2.0 - 0.12), -0.015, 0.0)), false)
	if clutter:
		var rng := RandomNumberGenerator.new()
		rng.seed = rng_seed
		var x := -width / 2.0 + 0.08
		var colours: Array[Color] = [Color(0.6, 0.48, 0.28), Color(0.45, 0.12, 0.1), Color(0.3, 0.38, 0.3), Color(0.7, 0.68, 0.6), Color(0.2, 0.25, 0.35)]
		while x < width / 2.0 - 0.1:
			var kind := rng.randi() % 4
			var c := colours[rng.randi() % colours.size()]
			var z := rng.randf_range(0.1, depth - 0.1)
			match kind:
				0, 1:
					var r := rng.randf_range(0.035, 0.05)
					var h := rng.randf_range(0.08, 0.14)
					batch.cylinder(paint(c), r, h, _at(x + r, 0.015 + h / 2.0, z))
					x += r * 2.0 + 0.02
				2:
					var r := rng.randf_range(0.04, 0.05)
					var h := rng.randf_range(0.12, 0.18)
					batch.cylinder(_flat("jar", Color(0.35, 0.4, 0.3, 1.0), 0.15, 0.0), r, h, _at(x + r, 0.015 + h / 2.0, z))
					batch.cylinder(bright_metal(), r * 0.9, 0.02, _at(x + r, 0.025 + h, z))
					x += r * 2.0 + 0.02
				_:
					var s := Vector3(rng.randf_range(0.12, 0.22), rng.randf_range(0.08, 0.2), rng.randf_range(0.1, 0.18))
					batch.bevel_box(GrimeMaterials.container_metal(Color(0.6, 0.55, 0.45)) if rng.randf() < 0.3 else _flat("card%d" % (rng.randi() % 3), Color(0.5, 0.4, 0.28), 0.95, 0.0), s, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), Vector3(x + s.x / 2.0, 0.015 + s.y / 2.0, depth / 2.0)), 0.01, false)
					x += s.x + 0.03
	batch.build(root, "Mesh")
	return root


## A rug laid flat at `pos`, `size` across, with a border in `trim` and a
## diamond in the middle.
static func rug(parent: Node3D, pos: Vector3, size := Vector2(1.8, 1.2), rot_y_deg := 0.0, color := Color(0.4, 0.12, 0.1), trim := Color(0.7, 0.55, 0.3)) -> Node3D:
	var root := _root(parent, "Rug", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	batch.bevel_box(cloth(color), Vector3(size.x, 0.012, size.y), _at(0.0, 0.006, 0.0), 0.004, false)
	var band := 0.08
	var y := 0.0125
	batch.quad(cloth(trim), Vector2(size.x - 0.1, band), Transform3D(flat, Vector3(0.0, y, size.y / 2.0 - 0.1)))
	batch.quad(cloth(trim), Vector2(size.x - 0.1, band), Transform3D(flat, Vector3(0.0, y, -size.y / 2.0 + 0.1)))
	batch.quad(cloth(trim), Vector2(band, size.y - 0.28), Transform3D(flat, Vector3(size.x / 2.0 - 0.1, y, 0.0)))
	batch.quad(cloth(trim), Vector2(band, size.y - 0.28), Transform3D(flat, Vector3(-size.x / 2.0 + 0.1, y, 0.0)))
	var d := minf(size.x, size.y) * 0.28
	batch.triangle(cloth(trim), Vector3(-d, y, 0.0), Vector3(0.0, y, d * 0.7), Vector3(d, y, 0.0), Transform3D.IDENTITY)
	batch.triangle(cloth(trim), Vector3(-d, y, 0.0), Vector3(d, y, 0.0), Vector3(0.0, y, -d * 0.7), Transform3D.IDENTITY)
	batch.build(root, "Mesh", false)
	# Fringe at the ends.
	var fringe := MeshBatch.new()
	for side: float in [-1.0, 1.0]:
		for k in int(size.x / 0.05):
			var x := -size.x / 2.0 + 0.025 + k * 0.05
			fringe.box(cloth(trim.darkened(0.2)), Vector3(0.012, 0.004, 0.06), _at(x, 0.004, side * (size.y / 2.0 + 0.03)), false)
	fringe.build(root, "Fringe", false)
	return root


## A pleated curtain hung on a wire from `from` to `to` (both the wire
## points), `drop` metres long, in `color`.
static func curtain(parent: Node3D, from: Vector3, to: Vector3, drop := 1.9, color := Color(0.45, 0.4, 0.32)) -> Node3D:
	var root := Node3D.new()
	root.name = "Curtain"
	parent.add_child(root)
	var batch := MeshBatch.new()
	batch.rod(black_iron(), 0.006, from, to)
	var axis := to - from
	var length := axis.length()
	if length < 0.01:
		return root
	var along := Basis(Vector3.UP, atan2(-axis.z, axis.x))
	var mid := (from + to) / 2.0
	# One sheet, with darker folds and lighter ridges laid over it so it
	# reads as pleated however it's lit, and a ragged hem.
	batch.box(cloth(color), Vector3(length, drop, 0.008), Transform3D(along, mid + Vector3(0.0, -drop / 2.0 - 0.02, 0.0)), false)
	var folds := maxi(4, int(length / 0.09))
	for i in folds:
		var x := -length / 2.0 + (i + 0.5) * length / folds
		var shade := color.darkened(0.3) if i % 2 == 0 else color.lightened(0.08)
		var hem := drop - (0.05 if i % 3 == 0 else 0.0)
		for face: float in [-1.0, 1.0]:
			batch.box(cloth(shade), Vector3(length / folds * 0.55, hem, 0.004), Transform3D(along, mid + along * Vector3(x, 0.0, face * 0.007) + Vector3(0.0, -hem / 2.0 - 0.02, 0.0)), false)
		if i % 2 == 0:
			batch.cylinder(bright_metal(), 0.012, 0.004, Transform3D(along * Basis(Vector3.RIGHT, PI / 2.0), mid + along * Vector3(x, 0.0, 0.0) + Vector3(0.0, -0.01, 0.0)))
	batch.build(root, "Mesh", false)
	return root


# --- Machines and screens ---------------------------------------------------------

## A chunky cogitator terminal: a pedestal, a raked keyboard deck and a deep
## monitor housing with a scanline screen in `color`. `lines` are printed on
## the screen. With `lit`, a little light spills off the screen.
static func terminal(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, color := Color(0.35, 1.0, 0.55), lines := "", lit := true) -> Node3D:
	var root := _root(parent, "Terminal", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var shell := gunmetal()
	batch.bevel_box(black_iron(), Vector3(0.6, 0.08, 0.5), _at(0.0, 0.04, 0.0), 0.015, false)
	batch.bevel_box(shell, Vector3(0.55, 0.82, 0.45), _at(0.0, 0.49, -0.02), 0.03, false)
	for k in 6:
		batch.box(black_iron(), Vector3(0.3, 0.015, 0.006), _at(0.0, 0.25 + k * 0.04, 0.206), false)
	# The keyboard deck, raked toward the user.
	var deck := PackedVector2Array([Vector2(-0.25, 0.0), Vector2(0.28, 0.0), Vector2(0.28, 0.05), Vector2(-0.25, 0.14)])
	batch.prism(shell, deck, 0.62, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(0.0, 0.9, 0.05)), false)
	var rake := Basis(Vector3.RIGHT, atan2(0.09, 0.53))
	for row in 4:
		for col in 10:
			var key := Vector3(-0.23 + col * 0.051, 0.0, -0.17 + row * 0.07)
			var on_deck := Transform3D(rake, Vector3(0.0, 0.9 + 0.105 - (key.z + 0.2) * 0.17, 0.05)) * Transform3D(Basis.IDENTITY, Vector3(key.x, 0.01, key.z + 0.03))
			batch.bevel_box(_flat("key", Color(0.62, 0.58, 0.5) if (row + col) % 7 != 0 else Color(0.55, 0.15, 0.1), 0.7, 0.0), Vector3(0.042, 0.018, 0.055), on_deck, 0.006, false)
	# The monitor: a deep housing with a thick bezel round a sunken screen.
	var monitor := _at(0.0, 1.32, -0.08)
	batch.bevel_box(shell, Vector3(0.62, 0.5, 0.48), monitor, 0.05, false)
	batch.bevel_box(black_iron(), Vector3(0.5, 0.38, 0.04), monitor * _at(0.0, 0.0, 0.23), 0.02, false)
	batch.quad(screen(color), Vector2(0.42, 0.3), monitor * _at(0.0, 0.0, 0.252))
	for side: float in [-1.0, 1.0]:
		for k in 5:
			batch.box(black_iron(), Vector3(0.006, 0.015, 0.25), monitor * _at(side * 0.312, -0.12 + k * 0.05, -0.05), false)
	batch.bevel_box(glow(Color(1.0, 0.25, 0.1), 3.0), Vector3(0.025, 0.025, 0.01), monitor * _at(0.24, -0.215, 0.24), 0.005, false)
	batch.rod(GrimeMaterials.rubber(), 0.018, Vector3(0.1, 1.2, -0.33), Vector3(0.18, 0.02, -0.55))
	batch.rod(GrimeMaterials.rubber(), 0.012, Vector3(-0.12, 1.15, -0.33), Vector3(-0.3, 0.02, -0.6))
	batch.add_solid(Vector3(0.62, 1.6, 0.55), _at(0.0, 0.8, -0.02))
	batch.build(root, "Mesh")
	if lines != "":
		var label := _label(root, lines, Vector3(0.0, 1.32, 0.18 + 0.01), 0.0, 0.0012, color.lightened(0.2))
		label.position.z = -0.08 + 0.255
		label.font_size = 28
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fit_label(label, Vector2(0.38, 0.26))
		# Left-aligned text starts at the label's origin.
		label.position.x = -0.19
	if lit:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = 0.6
		light.omni_range = 2.2
		light.position = Vector3(0.0, 1.3, 0.45)
		root.add_child(light)
	return root


## A wall-hung screen in a heavy frame, its back on the wall at `pos`
## (centre), showing `text` over scanlines in `color`. For adverts,
## decrees, menus and departure boards. `text_size` is the most it'll be:
## text too big for the screen is shrunk to fit it.
static func wall_screen(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, size := Vector2(1.6, 0.9), color := Color(0.3, 0.85, 1.0), text := "", text_size := 0.0022) -> Node3D:
	var root := _root(parent, "WallScreen", pos, rot_y_deg)
	var batch := MeshBatch.new()
	batch.bevel_box(gunmetal(), Vector3(size.x + 0.16, size.y + 0.16, 0.12), _at(0.0, 0.0, 0.1), 0.03, false)
	batch.quad(screen(color), size, _at(0.0, 0.0, 0.162))
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(black_iron(), Vector3(0.08, 0.16, 0.06), _at(side * size.x * 0.3, size.y / 2.0 + 0.04, 0.03), 0.01, false)
	for k in 4:
		batch.cylinder(bright_metal(), 0.015, 0.012, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3((-1.5 + k) * size.x / 3.5, -size.y / 2.0 - 0.045, 0.166)))
	batch.rod(GrimeMaterials.rubber(), 0.012, Vector3(size.x / 2.0, -size.y / 2.0 + 0.1, 0.05), Vector3(size.x / 2.0 + 0.15, -size.y / 2.0 - 0.6, 0.02))
	batch.build(root, "Mesh", false)
	if text != "":
		var label := _label(root, text, Vector3(0.0, 0.0, 0.168), 0.0, text_size, color.lightened(0.35))
		fit_label(label, size * Vector2(0.9, 0.88))
	return root


## A concrete trough of hydroponic greens under a grow-lamp bar, `length`
## along X. The magenta lamp lights them when `lit`.
static func planter(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, length := 1.6, lit := true, rng_seed := 0) -> Node3D:
	var root := _root(parent, "Planter", pos, rot_y_deg)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var batch := MeshBatch.new()
	batch.bevel_box(cast_concrete(), Vector3(length, 0.55, 0.55), _at(0.0, 0.275, 0.0), 0.04)
	batch.box(_flat("soil", Color(0.09, 0.07, 0.05), 1.0, 0.0), Vector3(length - 0.12, 0.02, 0.43), _at(0.0, 0.54, 0.0), false)
	var leaf := cloth(Color(0.22, 0.38, 0.14))
	var dead := cloth(Color(0.42, 0.36, 0.18))
	var plants := int(length / 0.22)
	for p in plants:
		var base := Vector3(-length / 2.0 + 0.15 + p * (length - 0.3) / maxf(plants - 1, 1), 0.55, rng.randf_range(-0.1, 0.1))
		for blade in 7:
			var a := rng.randf() * TAU
			var tall := rng.randf_range(0.18, 0.42)
			var lean := rng.randf_range(0.08, 0.2)
			var dir := Vector3(cos(a), 0.0, sin(a))
			var tip := base + dir * lean + Vector3(0.0, tall, 0.0)
			var wide := dir.cross(Vector3.UP) * rng.randf_range(0.02, 0.035)
			var material := dead if rng.randf() < 0.2 else leaf
			batch.triangle(material, base - wide, base + wide, tip, Transform3D.IDENTITY)
	# Lamp bar on two posts.
	for side: float in [-1.0, 1.0]:
		batch.rod(black_iron(), 0.015, Vector3(side * (length / 2.0 - 0.06), 0.55, -0.22), Vector3(side * (length / 2.0 - 0.06), 1.25, -0.22))
	batch.bevel_box(gunmetal(), Vector3(length - 0.05, 0.05, 0.12), _at(0.0, 1.25, -0.1), 0.012, false)
	batch.box(glow(Color(0.85, 0.3, 1.0), 3.0) if lit else black_iron(), Vector3(length - 0.15, 0.012, 0.06), _at(0.0, 1.222, -0.1), false)
	batch.build(root, "Mesh")
	if lit:
		var light := OmniLight3D.new()
		light.light_color = Color(0.8, 0.35, 1.0)
		light.light_energy = 0.8
		light.omni_range = 2.0
		light.position = Vector3(0.0, 1.0, 0.0)
		root.add_child(light)
	return root


# --- Lamps --------------------------------------------------------------------------

## An enamel industrial pendant (the HD scan) hung `drop` metres below the
## ceiling point `pos`, with a warm light under it.
static func pendant_lamp(parent: Node3D, pos: Vector3, drop := 0.9, color := Color(1.0, 0.78, 0.5), energy := 2.0, light_range := 6.0, kind := PracticalLight.Kind.STEADY) -> Node3D:
	var root := _root(parent, "PendantLamp", pos, 0.0)
	var lamp := GrimeKit.model(root, "hanging_industrial_lamp", Vector3(0.0, -drop, 0.0), 0.0, 1.0, false)
	var top := 0.0
	if lamp:
		top = GrimeKit.bounds_of(lamp).end.y
	var batch := MeshBatch.new()
	batch.rod(black_iron(), 0.005, Vector3.ZERO, Vector3(0.0, top - drop + 0.01 if lamp else -drop, 0.0))
	batch.cylinder(black_iron(), 0.04, 0.03, _at(0.0, -0.015, 0.0))
	batch.build(root, "Flex", false)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	light.position = Vector3(0.0, -drop - 0.15, 0.0)
	root.add_child(PracticalLight.make(light, kind))
	return root


## The ceiling fan scan hung from `pos` (a ceiling point), its blades
## turning at `turns_per_second`.
static func ceiling_fan(parent: Node3D, pos: Vector3, turns_per_second := 0.6) -> Node3D:
	var root := _root(parent, "CeilingFan", pos, 0.0)
	var fan := GrimeKit.model(root, "ceiling_fan", Vector3.ZERO, 0.0, 1.0, false)
	if fan == null:
		return root
	var bounds := GrimeKit.bounds_of(fan)
	fan.position.y = -bounds.end.y
	var blades := fan.find_child("ceiling_fan_blades", true, false) as MeshInstance3D
	if blades:
		# Spin about the vertical through the blades' own centre.
		var centre := blades.transform * blades.get_aabb().get_center()
		var spinner := KitSpinner.new()
		spinner.name = "Spinner"
		spinner.axis = Vector3.UP
		spinner.turns_per_second = turns_per_second
		spinner.position = Vector3(centre.x, 0.0, centre.z)
		var parent_node := blades.get_parent()
		parent_node.remove_child(blades)
		parent_node.add_child(spinner)
		blades.transform = spinner.transform.affine_inverse() * blades.transform
		spinner.add_child(blades)
	return root


# --- Laundry -------------------------------------------------------------------

## Scuffed, slightly green glass for portholes and screens.
static func glass() -> StandardMaterial3D:
	if not _materials.has("glass"):
		var material := StandardMaterial3D.new()
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(0.6, 0.72, 0.7, 0.22)
		material.roughness = 0.12
		material.metallic = 0.3
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materials["glass"] = material
	return _materials["glass"] as StandardMaterial3D


## A coin-op front-loading washer, worked from +Z: chipped enamel body on a
## black plinth, a chrome porthole with a rubber seal and a steel drum behind
## the glass, a raked control panel with a dial, a coin slot and a lamp.
## `running` fills the drum with grey suds and tumbling washing (it turns);
## `broken` tapes an OUT OF ORDER sign across the door and kills the lamp.
## `number` is stencilled on the panel. Solid.
static func washing_machine(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, tint := Color(0.78, 0.75, 0.66), running := false, broken := false, number := 0, rng_seed := 0) -> Node3D:
	var root := _root(parent, "Washer", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var w := 0.66
	var d := 0.64
	var h := 0.86
	batch.bevel_box(black_iron(), Vector3(w - 0.04, 0.08, d - 0.04), _at(0.0, 0.04, 0.0), 0.01, false)
	batch.bevel_box(paint(tint), Vector3(w, h - 0.08, d), _at(0.0, 0.08 + (h - 0.08) / 2.0, 0.0), 0.03, false)
	batch.add_solid(Vector3(w, h, d), _at(0.0, h / 2.0, 0.0))
	batch.bevel_box(paint(tint.darkened(0.12)), Vector3(w + 0.01, 0.03, d + 0.01), _at(0.0, h + 0.005, 0.0), 0.01, false)
	# The raked control panel along the back of the top.
	var panel := Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0.0, h + 0.07, -d / 2.0 + 0.07))
	batch.bevel_box(gunmetal(), Vector3(w, 0.14, 0.1), panel, 0.015, false)
	batch.cylinder(bright_metal(), 0.035, 0.03, panel * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.18, 0.0, 0.055)))
	batch.box(black_iron(), Vector3(0.012, 0.05, 0.012), panel * _at(-0.18, 0.01, 0.075), false)
	# Coin slot: a brass plate with a black slit.
	batch.bevel_box(paint(Color(0.7, 0.54, 0.26)), Vector3(0.1, 0.08, 0.02), panel * _at(0.14, 0.0, 0.055), 0.006, false)
	batch.box(black_iron(), Vector3(0.008, 0.045, 0.01), panel * _at(0.14, 0.0, 0.066), false)
	var lamp := Color(0.2, 0.9, 0.3) if running else (Color(0.9, 0.15, 0.1) if not broken else Color(0.08, 0.05, 0.04))
	batch.cylinder(glow(lamp, 2.5) if not broken else black_iron(), 0.012, 0.015, panel * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.26, 0.0, 0.055)))
	# Porthole: chrome ring, rubber seal, the drum's steel face and the glass.
	var door := Vector3(0.0, 0.42, d / 2.0)
	var face := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(bright_metal(), 0.215, 0.05, Transform3D(face, door + Vector3(0.0, 0.0, 0.02)), true, false, 32)
	batch.cylinder(black_iron(), 0.175, 0.056, Transform3D(face, door + Vector3(0.0, 0.0, 0.022)), true, false, 32)
	batch.cylinder(steel(), 0.17, 0.02, Transform3D(face, door + Vector3(0.0, 0.0, -0.2)), true, false, 24)
	batch.bevel_box(bright_metal(), Vector3(0.05, 0.11, 0.04), _at(0.21, 0.42, d / 2.0 + 0.045), 0.012, false)
	batch.cylinder(glass(), 0.168, 0.01, Transform3D(face, door + Vector3(0.0, 0.0, 0.05)), true, false, 32)
	# Scuffs and a rust bloom round the plinth.
	batch.quad(GrimeMaterials.rusted_metal(), Vector2(w - 0.1, 0.06), _at(0.0, 0.11, d / 2.0 + 0.002))
	if running:
		# Grey suds in the bottom of the drum, and washing that turns.
		batch.cylinder(_flat("suds", Color(0.62, 0.66, 0.68), 0.3, 0.0), 0.16, 0.02, Transform3D(face, door + Vector3(0.0, -0.08, -0.12)), true, false, 24)
		var spinner := KitSpinner.new()
		spinner.name = "Drum"
		spinner.axis = Vector3.BACK
		spinner.turns_per_second = 0.7
		spinner.position = door + Vector3(0.0, 0.0, -0.1)
		root.add_child(spinner)
		var washing := MeshBatch.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = rng_seed
		var colours: Array[Color] = [Color(0.45, 0.12, 0.1), Color(0.3, 0.32, 0.36), Color(0.7, 0.66, 0.56), Color(0.2, 0.26, 0.4), Color(0.4, 0.36, 0.2)]
		for k in 6:
			var a := TAU * k / 6.0 + rng.randf_range(-0.3, 0.3)
			var r := rng.randf_range(0.05, 0.12)
			var lump := Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a) * r, sin(a) * r, rng.randf_range(-0.04, 0.04)))
			washing.bevel_box(cloth(colours[k % colours.size()]), Vector3(rng.randf_range(0.08, 0.14), rng.randf_range(0.05, 0.09), 0.08), lump, 0.025, false)
		washing.build(spinner, "Washing", false)
	if broken:
		_label(root, "OUT OF\nORDER", door + Vector3(0.0, 0.02, 0.062), 0.0, 0.0011, Color(0.15, 0.1, 0.08))
		batch.quad(_flat("paper", Color(0.82, 0.78, 0.66), 0.9, 0.0), Vector2(0.26, 0.16), Transform3D(Basis(Vector3.BACK, 0.05), door + Vector3(0.0, 0.02, 0.058)))
		for side: float in [-1.0, 1.0]:
			batch.quad(_flat("tape", Color(0.62, 0.58, 0.48), 0.6, 0.0), Vector2(0.06, 0.03), Transform3D(Basis(Vector3.BACK, side * 0.5), door + Vector3(side * 0.13, 0.08, 0.06)))
	batch.build(root, "Machine")
	if number > 0:
		var plate := _label(root, "%02d" % number, Vector3(-0.02, h + 0.09, -d / 2.0 + 0.135), 0.0, 0.0011, Color(0.85, 0.8, 0.65))
		plate.rotation.x = -0.35
	return root


## A tumble dryer stack, two drums high on one steel frame, worked from +Z:
## big portholes over lint traps, a coin box each, and the top one glowing
## warm behind the glass when `running`. Solid.
static func dryer_stack(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, tint := Color(0.66, 0.64, 0.58), running := false, number := 0) -> Node3D:
	var root := _root(parent, "Dryers", pos, rot_y_deg)
	var batch := MeshBatch.new()
	var w := 0.78
	var d := 0.7
	var unit := 0.86
	batch.bevel_box(black_iron(), Vector3(w, 0.1, d - 0.04), _at(0.0, 0.05, 0.0), 0.01, false)
	batch.add_solid(Vector3(w, 0.1 + unit * 2.0, d), _at(0.0, (0.1 + unit * 2.0) / 2.0, 0.0))
	var face := Basis(Vector3.RIGHT, PI / 2.0)
	for k in 2:
		var base := 0.1 + unit * k
		batch.bevel_box(paint(tint if k == 0 else tint.darkened(0.06)), Vector3(w, unit - 0.02, d), _at(0.0, base + unit / 2.0, 0.0), 0.025, false)
		var door := Vector3(0.0, base + unit * 0.55, d / 2.0)
		batch.cylinder(bright_metal(), 0.27, 0.05, Transform3D(face, door + Vector3(0.0, 0.0, 0.02)), true, false, 32)
		batch.cylinder(black_iron(), 0.235, 0.056, Transform3D(face, door + Vector3(0.0, 0.0, 0.022)), true, false, 32)
		var inside: Material = glow(Color(1.0, 0.55, 0.25), 0.8) if running and k == 1 else steel()
		batch.cylinder(inside, 0.23, 0.02, Transform3D(face, door + Vector3(0.0, 0.0, -0.25)), true, false, 24)
		batch.cylinder(glass(), 0.228, 0.01, Transform3D(face, door + Vector3(0.0, 0.0, 0.05)), true, false, 32)
		batch.bevel_box(bright_metal(), Vector3(0.05, 0.14, 0.04), _at(0.3, door.y, d / 2.0 + 0.045), 0.012, false)
		# Lint trap slot and coin box under the door.
		batch.box(black_iron(), Vector3(0.42, 0.02, 0.02), _at(0.0, base + 0.12, d / 2.0 + 0.005), false)
		batch.bevel_box(paint(Color(0.7, 0.54, 0.26)), Vector3(0.12, 0.08, 0.03), _at(-0.26, base + 0.14, d / 2.0 + 0.01), 0.006, false)
		batch.box(black_iron(), Vector3(0.008, 0.05, 0.01), _at(-0.26, base + 0.14, d / 2.0 + 0.026), false)
		if number > 0:
			_label(root, "D%d" % (number + k), Vector3(0.26, base + 0.14, d / 2.0 + 0.004), 0.0, 0.0012, Color(0.2, 0.18, 0.15))
	batch.build(root, "Machine")
	return root


# --- Helpers -----------------------------------------------------------------------

static func _root(parent: Node3D, node_name: String, pos: Vector3, rot_y_deg: float) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root, true)
	return root


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _flat(key: String, color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var full := "%s%s%.2f%.2f" % [key, color.to_html(), roughness, metallic]
	if not _materials.has(full):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = roughness
		material.metallic = metallic
		_materials[full] = material
	return _materials[full] as StandardMaterial3D


## An I-beam post standing on `foot`, `height` tall, flanges facing ±Z.
static func _ibeam(batch: MeshBatch, foot: Vector3, height: float) -> void:
	var rust := GrimeMaterials.rusted_metal()
	batch.box(rust, Vector3(0.18, height, 0.02), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, height / 2.0, 0.08)), false)
	batch.box(rust, Vector3(0.18, height, 0.02), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, height / 2.0, -0.08)), false)
	batch.box(rust, Vector3(0.02, height, 0.16), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, height / 2.0, 0.0)), false)


## A buttoned mattress on top of `base`, with a pillow at -Z and a blanket
## turned back over the foot.
static func _mattress(batch: MeshBatch, base: Vector3, w: float, l: float, blanket: Color) -> void:
	var ticking := cloth(Color(0.58, 0.55, 0.48))
	batch.bevel_box(ticking, Vector3(w, 0.14, l), Transform3D(Basis.IDENTITY, base + Vector3(0.0, 0.07, 0.0)), 0.045, false)
	for ix in 3:
		for iz in 6:
			var p := base + Vector3((ix - 1) * w * 0.3, 0.142, -l / 2.0 + 0.2 + iz * (l - 0.4) / 5.0)
			batch.cylinder(cloth(Color(0.3, 0.28, 0.24)), 0.012, 0.006, Transform3D(Basis.IDENTITY, p))
	batch.bevel_box(cloth(Color(0.72, 0.7, 0.64)), Vector3(w * 0.62, 0.1, 0.34), Transform3D(Basis(Vector3.RIGHT, -0.12), base + Vector3(0.0, 0.18, -l / 2.0 + 0.24)), 0.045, false)
	var cover := cloth(blanket)
	var top := Transform3D(Basis(Vector3.UP, 0.03), base + Vector3(0.0, 0.155, l * 0.12))
	batch.bevel_box(cover, Vector3(w + 0.04, 0.03, l * 0.72), top, 0.012, false)
	# Turned back at the top edge, and hanging down one side.
	batch.bevel_box(cover, Vector3(w + 0.04, 0.035, 0.16), Transform3D(Basis(Vector3.UP, 0.03), base + Vector3(0.0, 0.18, l * 0.12 - l * 0.36 + 0.08)), 0.014, false)
	batch.bevel_box(cover, Vector3(0.025, 0.22, l * 0.7), Transform3D(Basis(Vector3.UP, 0.03), base + Vector3(w / 2.0 + 0.03, 0.06, l * 0.12)), 0.01, false)


## A hollow sloped hood: a rectangle `bottom` wide/deep narrowing to `top`
## over `height`, centred on `xform` (its base).
static func _frustum(batch: MeshBatch, material: Material, bottom: Vector2, top: Vector2, height: float, xform: Transform3D) -> void:
	var b := [Vector3(-bottom.x / 2.0, 0.0, -bottom.y / 2.0), Vector3(bottom.x / 2.0, 0.0, -bottom.y / 2.0), Vector3(bottom.x / 2.0, 0.0, bottom.y / 2.0), Vector3(-bottom.x / 2.0, 0.0, bottom.y / 2.0)]
	var t := [Vector3(-top.x / 2.0, height, -top.y / 2.0), Vector3(top.x / 2.0, height, -top.y / 2.0), Vector3(top.x / 2.0, height, top.y / 2.0), Vector3(-top.x / 2.0, height, top.y / 2.0)]
	for i in 4:
		var j := (i + 1) % 4
		var p0: Vector3 = b[i]
		var p1: Vector3 = b[j]
		var p2: Vector3 = t[j]
		var p3: Vector3 = t[i]
		# Wind each side so it faces outward (away from the axis).
		var mid := (p0 + p1 + p2 + p3) / 4.0
		var n := (p1 - p0).cross(p3 - p0)
		var outward := Vector3(mid.x, 0.0, mid.z)
		if n.dot(outward) < 0.0:
			batch.triangle(material, p0, p3, p2, xform)
			batch.triangle(material, p0, p2, p1, xform)
		else:
			batch.triangle(material, p0, p1, p2, xform)
			batch.triangle(material, p0, p2, p3, xform)


## Shrinks `label` until its text fits in `space` (metres). Text on a board or
## screen should go through this, so new words can't hang over the edge.
static func fit_label(label: Label3D, space: Vector2) -> void:
	var font := label.font if label.font else ThemeDB.fallback_font
	var area := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size)
	area.y += label.line_spacing * label.text.count("\n")
	label.pixel_size = minf(label.pixel_size, minf(space.x / area.x, space.y / area.y))


static func _label(parent: Node3D, text: String, pos: Vector3, rot_y_deg: float, pixel_size: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.shaded = false
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	parent.add_child(label)
	return label

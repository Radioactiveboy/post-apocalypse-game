class_name GrimeKit
extends RefCounted
## Drop-in props for the hive city's grimy streets: rubbish, litter, decals,
## roller shutters, pipes, cables, vents, signs, crates and lamps.
##
## Every builder adds its piece under `parent` at a local position and
## returns the node it added (a StaticBody3D when the piece is solid), except
## shutter(), which returns a loose node for the caller to place and animate.
## "Faces +Z" means the front looks toward +Z before `rot_y_deg` is applied.
## Models are CC0 scans from Poly Haven (see assets/kit/CREDITS.md); the
## materials come from GrimeMaterials. Everything works on the web renderer.

const MODELS := "res://assets/kit/models/"

## Every model in assets/kit/models, for model().
const MODEL_IDS: Array[String] = [
	"metal_trash_can", "trashbag", "cardboard_box_01", "old_tyre", "can_rusted",
	"barrel_03", "barrel_stove", "plastic_crate_03", "old_military_crate",
	"utility_box_01", "utility_box_02", "exterior_aircon_unit",
	"security_camera_01", "security_light", "mounted_fluorescent_lights",
	"caged_hanging_light", "steel_frame_shelves_01", "concrete_road_barrier_02",
	"water_manhole_cover", "rusted_wheel_rim_01", "spray_paint_bottles_02",
	# Furniture and fittings, see FurnitureKit.FURNITURE_MODELS.
	"metal_stool_01", "metal_stool_02", "plastic_monobloc_chair_01", "SchoolChair_01",
	"sofa_02", "metal_office_desk", "Television_01", "CashRegister_01",
	"pot_enamel_01", "russian_food_cans_01", "plastic_jerrycan", "propane_tank",
	"hanging_industrial_lamp", "industrial_wall_lamp", "portable_searchlight",
	"worn_metal_rack", "metal_tool_chest", "drawer_cabinet", "standing_chalkboard_01",
	"street_rat", "portable_generator", "ceiling_fan", "tool_cart",
	# The Residents' Association.
	"vintage_electric_kettle", "desk_lamp_arm_01", "binder_notebook", "chinese_tea_table",
	"painted_wooden_cabinet", "painted_wooden_bench", "korean_fire_extinguisher_01",
	"hanging_picture_frame_01", "potted_plant_04", "folding_wooden_stool", "modified_thermos",
	"wooden_bookshelf_worn", "Megaphone_01",
	# The tattoo room (SumiBa).
	"chinese_cabinet", "chinese_stool", "wooden_lantern_01",
	"ceramic_vase_01",
	# Ration Depot 7.
	"wooden_crate_01", "wooden_stool_01", "wooden_bucket_01", "wooden_ladder_02",
	"wooden_bowl_02", "vintage_suitcase", "hand_truck", "long_life_food",
	"sweet_potato", "concrete_cat_statue",
]

## Scans that hold more than one version side by side. model() keeps the
## one named by `variant` (the first is the default) and centres it.
const VARIANTS: Dictionary[String, Array] = {
	"metal_trash_can": ["clean", "rust"],
	"exterior_aircon_unit": ["clean", "rusted"],
	"spray_paint_bottles_02": ["clean", "dented"],
	"old_military_crate": ["a", "b"],
}

## Scans that were not authored in metres.
const MODEL_SCALE: Dictionary[String, float] = {
	"steel_frame_shelves_01": 0.1,
}

## Decal kinds for decal(). Floor ones read best flat, wall ones upright.
const DECAL_KINDS: Array[String] = [
	"dirt", "oil", "puddle", "scorch", "leak", "rust_streak",
	"graffiti_1", "graffiti_2", "graffiti_3", "stencil_sector", "stencil_warning",
	"water_free", "water_odds", "water_notice", "water_mould", "water_slime", "water_tank_1", "water_tank_2", "water_tank_3",
	"den_midnight", "den_midnight_door", "den_one_at_a_time", "den_always", "den_tally", "den_awake", "den_face",
]

## Small lift that keeps flat layers from flickering against the surface.
const LAYER_OFFSET := 0.008

## Beyond these distances (metres from the camera) small dressing isn't
## drawn at all. Haze hides it well before then, and it saves hundreds of
## draw calls when looking down a concourse.
const LITTER_RANGE := 30.0
const DECAL_RANGE := 45.0
## Groups every decal() and neon_sign() joins, so tools can find them
## (tools/world/check_wall_art.gd).
const DECAL_GROUP := "kit_decals"
const SIGN_GROUP := "kit_signs"
const CLUTTER_RANGE := 65.0

static var _scenes: Dictionary[String, PackedScene] = {}
static var _litter_materials: Array[StandardMaterial3D] = []


# --- Models --------------------------------------------------------------


## One of the scanned models (see MODEL_IDS), standing on `pos`. When
## `solid`, it gets a collision box fitted to its bounds. `variant` picks a
## version of the scans listed in VARIANTS, e.g. "rust" for the trash can.
static func model(parent: Node3D, asset: String, pos: Vector3, rot_y_deg := 0.0, scale := 1.0, solid := true, variant := "") -> Node3D:
	var instance := _instance(asset, variant)
	if instance == null:
		return null
	instance.scale = Vector3.ONE * scale * MODEL_SCALE.get(asset, 1.0)
	_centre(instance)
	if not solid:
		instance.position = pos
		instance.rotation_degrees.y = rot_y_deg
		parent.add_child(instance)
		return instance
	var body := StaticBody3D.new()
	body.name = asset.to_pascal_case()
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	body.add_child(instance)
	var bounds := bounds_of(instance)
	if bounds.size != Vector3.ZERO:
		var shape := BoxShape3D.new()
		shape.size = bounds.size
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = bounds.get_center()
		body.add_child(collision)
	parent.add_child(body)
	return body


## The box around every mesh under `node`, in `node`'s parent's space.
static func bounds_of(node: Node3D) -> AABB:
	var result := [AABB(), false]
	_grow_bounds(node, node.transform, result)
	return result[0]


# --- Floor dressing ------------------------------------------------------


## A heap of bin bags, boxes, cans and a tyre, with dirt and loose litter
## around it. `radius` is roughly how far it spreads, in metres; `seed`
## changes the arrangement. Has a low collision mound so you can't walk
## through the middle.
static func rubbish_pile(parent: Node3D, pos: Vector3, radius := 1.0, seed := 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed) ^ 0x5eed
	var pile := StaticBody3D.new()
	pile.name = "RubbishPile"
	pile.position = pos
	parent.add_child(pile)
	decal(pile, "dirt", Vector3.ZERO, Vector2.ONE * radius * 3.2, rng.randf() * 360.0)
	if rng.randf() < 0.5:
		decal(pile, "oil", _scatter(rng, radius * 0.6), Vector2.ONE * radius * 1.2, rng.randf() * 360.0)
	var bags := rng.randi_range(3, 4) + int(radius * 2.0)
	for i in bags:
		var spot := _scatter(rng, radius * 0.75)
		var size := rng.randf_range(0.85, 1.25) * clampf(radius, 0.8, 1.4)
		model(pile, "trashbag", spot, rng.randf() * 360.0, size, false)
	# A second layer of bags on top of the first, toward the middle.
	for i in int(radius * 2.0):
		var spot := _scatter(rng, radius * 0.35) + Vector3.UP * 0.25 * radius
		model(pile, "trashbag", spot, rng.randf() * 360.0, rng.randf_range(0.8, 1.1), false)
	for i in rng.randi_range(1, 2) + int(radius):
		var box := model(pile, "cardboard_box_01", _scatter(rng, radius * 0.9), rng.randf() * 360.0, rng.randf_range(0.7, 1.0), false)
		# Some boxes are knocked over.
		if rng.randf() < 0.5:
			box.rotate_object_local(Vector3.RIGHT, deg_to_rad(rng.randf_range(70.0, 95.0)))
			box.position.y += 0.15
	if rng.randf() < 0.6:
		var tyre := model(pile, "old_tyre", _scatter(rng, radius * 0.9), rng.randf() * 360.0, 1.0, false)
		tyre.rotate_object_local(Vector3.RIGHT, deg_to_rad(rng.randf_range(-15.0, 15.0)))
	for i in rng.randi_range(2, 5):
		var can := model(pile, "can_rusted", _scatter(rng, radius * 1.3), rng.randf() * 360.0, 1.0, false)
		if rng.randf() < 0.7:
			can.rotate_object_local(Vector3.RIGHT, PI / 2.0)
			can.position.y += 0.04
	litter(pile, Vector3.ZERO, radius * 1.8, int(18.0 * radius), rng.randi())
	var mound := CylinderShape3D.new()
	mound.radius = radius * 0.7
	mound.height = 0.7 * radius
	var collision := CollisionShape3D.new()
	collision.shape = mound
	collision.position.y = mound.height / 2.0
	pile.add_child(collision)
	# A pile is ~20 scans and decals; drawn as one mesh per material instead.
	merge_meshes(pile, CLUTTER_RANGE)
	return pile


## Loose paper and wrappers lying flat around `center`, `count` of them
## within `radius`. No collision; cheap (the whole patch is one mesh drawn
## in one call, each scrap picking its picture from the litter atlas).
static func litter(parent: Node3D, center: Vector3, radius: float, count := 30, seed := 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed) ^ 0x1177e2
	var root := MeshInstance3D.new()
	root.name = "Litter"
	root.position = center
	root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.visibility_range_end = LITTER_RANGE
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Vector2(0.28, 0.22) / 2.0
	var corners: Array[Vector3] = [Vector3(-half.x, 0.0, -half.y), Vector3(half.x, 0.0, -half.y), Vector3(half.x, 0.0, half.y), Vector3(-half.x, 0.0, half.y)]
	var uvs: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
	for i in count:
		var spot := _scatter(rng, radius)
		spot.y = LAYER_OFFSET + rng.randf() * 0.004
		var basis := Basis(Vector3.UP, rng.randf() * TAU)
		# Crumpled scraps sit a little tilted.
		basis = basis * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))
		basis = basis.scaled(Vector3.ONE * rng.randf_range(0.6, 1.4))
		var kind := rng.randi() % 4
		var cell := Vector2((kind % 2) * 0.5, int(kind / 2.0) * 0.5)
		var xform := Transform3D(basis, spot)
		var normal := (basis * Vector3.UP).normalized()
		for c: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(normal)
			st.set_uv(cell + uvs[c] * 0.5)
			st.add_vertex(xform * corners[c])
	st.set_material(_litter_material())
	root.mesh = st.commit()
	parent.add_child(root)
	return root


## A flat stain, streak or tag (see DECAL_KINDS), drawn as a blended quad so
## it shows on the web renderer too (Decal nodes don't). Lies on the floor at
## `pos`, or with `wall` true stands upright facing +Z, its centre at `pos`;
## put `pos` on the wall's surface.
static func decal(parent: Node3D, kind: String, pos: Vector3, size: Vector2, rot_y_deg := 0.0, wall := false) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.orientation = PlaneMesh.FACE_Z if wall else PlaneMesh.FACE_Y
	quad.material = GrimeMaterials.decal(kind)
	var instance := MeshInstance3D.new()
	instance.name = "Decal_" + kind
	instance.add_to_group(DECAL_GROUP)
	instance.mesh = quad
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.visibility_range_end = DECAL_RANGE
	instance.rotation_degrees.y = rot_y_deg
	var lift := Vector3.BACK if wall else Vector3.UP
	instance.position = pos + instance.basis * lift * LAYER_OFFSET
	parent.add_child(instance)
	return instance


# --- Shopfronts ----------------------------------------------------------


## A closed roller shutter, `width` x `height` metres, with a weighted bottom
## bar in hazard stripes. Origin at the bottom centre, front faces +Z, no
## collision. Not added to anything: place it in the opening and move it up
## to open (the slat texture travels with it).
static func shutter(width: float, height: float, rusty := true) -> Node3D:
	var root := Node3D.new()
	root.name = "Shutter"
	var slats := MeshInstance3D.new()
	slats.name = "Slats"
	var slab := BoxMesh.new()
	slab.size = Vector3(width, height, 0.05)
	slab.material = GrimeMaterials.shutter_metal(rusty)
	slats.mesh = slab
	slats.position.y = height / 2.0
	root.add_child(slats)
	var bar := MeshInstance3D.new()
	bar.name = "BottomBar"
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(width, 0.09, 0.09)
	bar_mesh.material = GrimeMaterials.hazard_stripes()
	bar.mesh = bar_mesh
	bar.position.y = 0.045
	root.add_child(bar)
	# Pull handles on the bar.
	for side in [-1.0, 1.0]:
		var handle := MeshInstance3D.new()
		var grip := BoxMesh.new()
		grip.size = Vector3(0.16, 0.03, 0.04)
		grip.material = GrimeMaterials.rusted_metal()
		handle.mesh = grip
		handle.position = Vector3(side * width * 0.25, 0.13, 0.05)
		root.add_child(handle)
	merge_meshes(root)
	return root


## The roll box above a shutter opening, plus guide rails down each side
## when `height` is given. `pos` is the top centre of the opening, front
## faces +Z. Solid (the housing and rails have collision).
static func shutter_housing(parent: Node3D, pos: Vector3, width: float, rot_y_deg := 0.0, height := 0.0) -> Node3D:
	var root := StaticBody3D.new()
	root.name = "ShutterHousing"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var metal := GrimeMaterials.metal_panel(Color(0.45, 0.47, 0.45))
	solid_box(root, Vector3(width + 0.3, 0.42, 0.38), Vector3(0.0, 0.21, 0.12), metal)
	# Bolted end caps.
	for side in [-1.0, 1.0]:
		solid_box(root, Vector3(0.05, 0.46, 0.42), Vector3(side * (width / 2.0 + 0.17), 0.21, 0.12), GrimeMaterials.rusted_metal())
	if height > 0.0:
		for side in [-1.0, 1.0]:
			solid_box(root, Vector3(0.1, height, 0.16), Vector3(side * (width / 2.0 + 0.05), -height / 2.0, 0.0), GrimeMaterials.rusted_metal())
	merge_meshes(root)
	return root


# --- Containers ------------------------------------------------------------


## A crate. `kind` is "cargo" (corrugated steel box with a frame, about
## 1.2 x 1 x 1 m), "military", "plastic" or "cardboard".
static func crate(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, kind := "cargo") -> Node3D:
	match kind:
		"military":
			return model(parent, "old_military_crate", pos, rot_y_deg)
		"plastic":
			return model(parent, "plastic_crate_03", pos, rot_y_deg)
		"cardboard":
			return model(parent, "cardboard_box_01", pos, rot_y_deg)
	var body := StaticBody3D.new()
	body.name = "CargoCrate"
	body.set_meta(Surfaces.IS, Surfaces.SHEET)
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	parent.add_child(body)
	var size := Vector3(1.2, 1.0, 1.0)
	mesh_box(body, size - Vector3(0.04, 0.04, 0.04), Vector3(0.0, size.y / 2.0, 0.0), GrimeMaterials.container_metal(Color(0.55, 0.3, 0.2)))
	# Steel frame: four corner posts and top and bottom rails.
	var frame := GrimeMaterials.rusted_metal(Color(0.6, 0.6, 0.6))
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			mesh_box(body, Vector3(0.08, size.y, 0.08), Vector3(x * (size.x / 2.0 - 0.03), size.y / 2.0, z * (size.z / 2.0 - 0.03)), frame)
	for y in [0.04, size.y - 0.04]:
		for z in [-1.0, 1.0]:
			mesh_box(body, Vector3(size.x, 0.08, 0.08), Vector3(0.0, y, z * (size.z / 2.0 - 0.03)), frame)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	body.add_child(collision)
	return body


## A rusty oil drum.
static func barrel(parent: Node3D, pos: Vector3, rot_y_deg := 0.0) -> Node3D:
	return model(parent, "barrel_03", pos, rot_y_deg)


## A burn barrel with a flickering fire glow inside, the kind people warm
## their hands over.
static func burn_barrel(parent: Node3D, pos: Vector3) -> Node3D:
	var body := model(parent, "barrel_stove", pos)
	var top := bounds_of(body.get_child(0) as Node3D).end.y
	var embers := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.22
	disc.bottom_radius = 0.22
	disc.height = 0.02
	disc.material = GrimeMaterials.glow(Color(1.0, 0.42, 0.1), 4.0)
	embers.mesh = disc
	embers.position.y = top - 0.12
	body.add_child(embers)
	var light := FlickerLight.new()
	light.light_color = Color(1.0, 0.55, 0.25)
	light.light_energy = 2.5
	light.omni_range = 6.0
	light.shadow_enabled = true
	# Omni shadows are costly: Atmosphere keeps them for the High preset.
	light.set_meta("optional_shadow", true)
	light.flicker = 0.3
	light.position.y = top + 0.35
	body.add_child(light)
	return body


## A dented metal bin, rusted through if `rusty`.
static func trash_can(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, rusty := false) -> Node3D:
	return model(parent, "metal_trash_can", pos, rot_y_deg, 1.0, true, "rust" if rusty else "clean")


# --- Pipes and cables --------------------------------------------------------


## A straight pipe from `from` to `to`, with flanges about every two metres
## and at both ends. No collision (pipes usually run along walls and
## ceilings; add a blocker if one runs at head height).
static func pipe_run(parent: Node3D, from: Vector3, to: Vector3, radius := 0.08, material: Material = null) -> Node3D:
	var root := Node3D.new()
	root.name = "Pipe"
	parent.add_child(root)
	var length := from.distance_to(to)
	if length < 0.01:
		return root
	if material == null:
		material = GrimeMaterials.rusted_metal(Color(0.8, 0.78, 0.75))
	var basis := _basis_along(to - from)
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = length
	tube.radial_segments = 14
	tube.rings = 1
	tube.material = material
	var pipe := MeshInstance3D.new()
	pipe.mesh = tube
	pipe.transform = Transform3D(basis, (from + to) / 2.0)
	root.add_child(pipe)
	var flange := CylinderMesh.new()
	flange.top_radius = radius * 1.45
	flange.bottom_radius = radius * 1.45
	flange.height = radius * 0.7
	flange.radial_segments = 14
	flange.rings = 1
	flange.material = GrimeMaterials.rusted_metal(Color(0.55, 0.5, 0.45))
	var joints := maxi(1, roundi(length / 2.0))
	for i in joints + 1:
		var collar := MeshInstance3D.new()
		collar.mesh = flange
		collar.transform = Transform3D(basis, from.lerp(to, float(i) / joints))
		root.add_child(collar)
	return root


## `count` cables slung from `from` to `to`, sagging `sag` metres in the
## middle (each one a little differently). No collision.
static func cable_run(parent: Node3D, from: Vector3, to: Vector3, sag := 0.5, count := 3) -> Node3D:
	var root := MeshInstance3D.new()
	root.name = "Cables"
	root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var across := (to - from).cross(Vector3.UP).normalized()
	if across == Vector3.ZERO:
		across = Vector3.RIGHT
	var mesh := ArrayMesh.new()
	for c in count:
		var offset := across * (c - (count - 1) / 2.0) * 0.05
		var dip := sag * (1.0 + 0.18 * c)
		var points: PackedVector3Array = []
		var steps := 24
		for i in steps + 1:
			var t := float(i) / steps
			points.append(from.lerp(to, t) + offset + Vector3.DOWN * dip * 4.0 * t * (1.0 - t))
		_add_tube(mesh, points, 0.012 + 0.006 * (c % 2))
		mesh.surface_set_material(c, GrimeMaterials.rubber(Color(0.05, 0.05, 0.05) if c % 3 else Color(0.12, 0.1, 0.06)))
	root.mesh = mesh
	parent.add_child(root)
	return root


# --- Wall fittings -----------------------------------------------------------


## A square wall vent with angled louvres and, if `fan`, a fan turning behind
## them. `pos` is the centre of its back on the wall; faces +Z.
static func vent(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, fan := true, size := 0.8) -> Node3D:
	var root := Node3D.new()
	root.name = "Vent"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var frame := GrimeMaterials.metal_panel(Color(0.5, 0.52, 0.5))
	var depth := 0.14
	var rim := 0.07
	# Frame sides and a dark throat behind the louvres.
	mesh_box(root, Vector3(size, rim, depth), Vector3(0.0, size / 2.0 - rim / 2.0, depth / 2.0), frame)
	mesh_box(root, Vector3(size, rim, depth), Vector3(0.0, -size / 2.0 + rim / 2.0, depth / 2.0), frame)
	mesh_box(root, Vector3(rim, size, depth), Vector3(size / 2.0 - rim / 2.0, 0.0, depth / 2.0), frame)
	mesh_box(root, Vector3(rim, size, depth), Vector3(-size / 2.0 + rim / 2.0, 0.0, depth / 2.0), frame)
	mesh_box(root, Vector3(size, size, 0.01), Vector3(0.0, 0.0, 0.005), GrimeMaterials.rubber(Color(0.02, 0.02, 0.02)))
	var louvre := GrimeMaterials.rusted_metal(Color(0.7, 0.68, 0.65))
	var slats := 7
	var inner := size - rim * 2.0
	for i in slats:
		var slat := mesh_box(root, Vector3(inner, inner / slats * 0.9, 0.012), Vector3(0.0, -inner / 2.0 + (i + 0.5) * inner / slats, depth - 0.02), louvre)
		slat.rotation_degrees.x = -40.0
	if fan:
		var spinner := KitSpinner.new()
		spinner.name = "Fan"
		spinner.position = Vector3(0.0, 0.0, 0.05)
		spinner.turns_per_second = randf_range(1.0, 2.5)
		root.add_child(spinner)
		var blade_material := GrimeMaterials.rubber(Color(0.15, 0.15, 0.14))
		for b in 4:
			var blade := mesh_box(spinner, Vector3(inner * 0.42, 0.09, 0.01), Vector3.ZERO, blade_material)
			blade.rotation_degrees = Vector3(18.0, 0.0, b * 90.0)
			blade.position = Basis(Vector3.FORWARD, deg_to_rad(b * 90.0)) * Vector3(inner * 0.22, 0.0, 0.0)
		mesh_box(spinner, Vector3(0.08, 0.08, 0.04), Vector3.ZERO, blade_material)
	merge_meshes(root, CLUTTER_RANGE, [root.get_node_or_null("Fan")])
	return root


## A rattling air-con unit to hang on walls (scan). `pos` is the bottom
## centre of its back; faces +Z.
static func aircon_unit(parent: Node3D, pos: Vector3, rot_y_deg := 0.0) -> Node3D:
	return model(parent, "exterior_aircon_unit", pos, rot_y_deg)


## A grimy electrical cabinet (scan) with a small status lamp. `variant` is
## 1 or 2.
static func junction_box(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, variant := 1) -> Node3D:
	var body := model(parent, "utility_box_0%d" % clampi(variant, 1, 2), pos, rot_y_deg)
	var top := bounds_of(body.get_child(0) as Node3D)
	var lamp := mesh_box(body, Vector3(0.03, 0.03, 0.02), Vector3(top.position.x + 0.08, top.end.y - 0.1, top.end.z + 0.005), GrimeMaterials.glow(Color(1.0, 0.15, 0.1), 6.0))
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return body


## A glowing shop or zone sign: dark steel backing, bright lettering and a
## neon border, lighting the wall around it. `pos` is its centre on the
## wall; faces +Z. With `flicker`, it stutters like a failing tube.
static func neon_sign(parent: Node3D, pos: Vector3, text: String, color: Color, rot_y_deg := 0.0, flicker := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Sign"
	root.add_to_group(SIGN_GROUP)
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var font_size := 96
	var pixel := 0.0035
	var width := maxf(0.8, text.length() * font_size * pixel * 0.62 + 0.4)
	var height := 0.55
	mesh_box(root, Vector3(width, height, 0.08), Vector3(0.0, 0.0, 0.04), GrimeMaterials.metal_panel(Color(0.22, 0.22, 0.24)))
	var tube := GrimeMaterials.glow(color, 4.0)
	if flicker:
		tube = tube.duplicate() as StandardMaterial3D
	for y in [-1.0, 1.0]:
		mesh_box(root, Vector3(width - 0.08, 0.025, 0.025), Vector3(0.0, y * (height / 2.0 - 0.05), 0.095), tube).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-1.0, 1.0]:
		mesh_box(root, Vector3(0.025, height - 0.08, 0.025), Vector3(x * (width / 2.0 - 0.05), 0.0, 0.095), tube).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = pixel
	label.outline_size = 0
	label.modulate = color.lightened(0.35)
	label.shaded = false
	label.double_sided = false
	label.position.z = 0.085
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(label)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.4
	light.omni_range = 3.5
	light.omni_attenuation = 1.6
	light.position.z = 0.5
	root.add_child(light)
	if flicker:
		var stutter := NeonFlicker.new()
		stutter.light = light
		stutter.targets.append(tube)
		root.add_child(stutter)
	merge_meshes(root)
	return root


## A ceiling strip light (scan) with a cold, slightly green glow. `pos` is
## where it hangs from the ceiling. With `flicker`, it stutters.
static func strip_light(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, flicker := false, color := Color(0.85, 0.95, 0.85)) -> Node3D:
	var lamp := model(parent, "mounted_fluorescent_lights", pos, rot_y_deg, 1.0, false)
	var bounds := bounds_of(lamp)
	lamp.position.y -= bounds.end.y - pos.y
	var light := SpotLight3D.new()
	light.light_color = color
	light.light_energy = 3.0
	light.spot_range = 9.0
	light.spot_angle = 70.0
	light.spot_attenuation = 0.8
	light.shadow_enabled = true
	light.set_meta("optional_shadow", true)
	light.rotation_degrees.x = -90.0
	light.position = Vector3(0.0, bounds.position.y - lamp.position.y - 0.05, 0.0)
	lamp.add_child(light)
	if flicker:
		var stutter := NeonFlicker.new()
		stutter.light = light
		lamp.add_child(stutter)
	return lamp


## A bare bulb in a wire cage on a short flex (scan), giving warm light.
## `pos` is the ceiling point it hangs from.
static func cage_lamp(parent: Node3D, pos: Vector3, color := Color(1.0, 0.75, 0.45)) -> Node3D:
	var lamp := model(parent, "caged_hanging_light", pos, 0.0, 1.0, false)
	var bounds := bounds_of(lamp)
	lamp.position.y -= bounds.end.y - pos.y
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 7.0
	light.shadow_enabled = true
	light.set_meta("optional_shadow", true)
	light.position.y = bounds.position.y - lamp.position.y + 0.12
	lamp.add_child(light)
	return lamp


## A security camera (scan), for the corp-owned corners.
static func security_camera(parent: Node3D, pos: Vector3, rot_y_deg := 0.0) -> Node3D:
	return model(parent, "security_camera_01", pos, rot_y_deg, 1.0, false)


## A stretch of stencilled hazard-stripe kerb or barrier edge, `length`
## metres along X. Solid.
static func hazard_kerb(parent: Node3D, pos: Vector3, length: float, rot_y_deg := 0.0, height := 0.15) -> Node3D:
	var body := StaticBody3D.new()
	body.name = "HazardKerb"
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	parent.add_child(body)
	solid_box(body, Vector3(length, height, 0.25), Vector3(0.0, height / 2.0, 0.0), GrimeMaterials.hazard_stripes())
	return body


# --- Helpers ---------------------------------------------------------------


static func _instance(asset: String, variant: String) -> Node3D:
	if not _scenes.has(asset):
		var path := MODELS + asset + "/" + asset + ".gltf"
		if not ResourceLoader.exists(path):
			push_warning("GrimeKit: missing model " + path)
			return null
		_scenes[asset] = load(path)
	var node: Node3D = _scenes[asset].instantiate()
	if VARIANTS.has(asset):
		var options: Array = VARIANTS[asset]
		if variant == "" or not options.has(variant):
			variant = options[0]
		for child in node.get_children():
			if _variant_of(String(child.name), options) != variant:
				node.remove_child(child)
				child.free()
	return node


## Which of `options` a scan part belongs to: the one its name is tagged
## with ("_rust", "_a"), or the first (untagged) one.
static func _variant_of(part: String, options: Array) -> String:
	for option: String in options:
		if part.ends_with("_" + option) or part.contains("_" + option + "_"):
			return option
	return options[0]


## Shifts a model so its footprint is centred on its origin and its base
## sits on it. Scans with variants were laid out side by side, off centre.
static func _centre(instance: Node3D) -> void:
	var bounds := bounds_of(instance)
	var centre := bounds.get_center()
	instance.position -= Vector3(centre.x, 0.0, centre.z)


static func _grow_bounds(node: Node, xform: Transform3D, result: Array) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var box: AABB = xform * (node as MeshInstance3D).mesh.get_aabb()
		result[0] = box if not result[1] else (result[0] as AABB).merge(box)
		result[1] = true
	for child in node.get_children():
		if child is Node3D:
			_grow_bounds(child, xform * (child as Node3D).transform, result)


## A random point on the ground within `radius`, denser toward the middle.
static func _scatter(rng: RandomNumberGenerator, radius: float) -> Vector3:
	var angle := rng.randf() * TAU
	var distance := sqrt(rng.randf()) * radius
	return Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)


static func _litter_material() -> StandardMaterial3D:
	if _litter_materials.is_empty():
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(GrimeMaterials.DECALS + "litter.png")
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.5
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.roughness = 0.9
		_litter_materials.append(material)
	return _litter_materials[0]


## A rotation whose Y axis points along `direction`.
static func _basis_along(direction: Vector3) -> Basis:
	var up := direction.normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	return Basis(side, up, side.cross(up)).orthonormalized()


## Batches the MeshInstance3Ds under `root` (except under `skip`), so a
## prop built from many parts costs a few draw calls instead of one per
## part. Primitive parts (boxes, quads) are baked into one mesh with a
## surface per material; materials are world triplanar, so no texture
## moves. Repeated scans become one MultiMesh per scan, which keeps their
## LODs. Shadow-casting and non-casting parts stay apart. `visibility_range`
## above zero hides the results beyond that distance.
static func merge_meshes(root: Node3D, visibility_range := 0.0, skip: Array = []) -> void:
	# cast_shadow setting -> {material: SurfaceTool}
	var baked: Dictionary = {}
	# [mesh, cast_shadow setting] -> Array of transforms
	var repeated: Dictionary = {}
	var parts: Dictionary = {}
	_collect_meshes(root, Transform3D.IDENTITY, skip, baked, repeated, parts)
	var done: Array[MeshInstance3D] = []
	for setting: int in baked:
		var tools: Dictionary = baked[setting]
		var mesh := ArrayMesh.new()
		for material: Material in tools:
			var st: SurfaceTool = tools[material]
			st.set_material(material)
			st.commit(mesh)
		_add_batched(root, mesh, null, setting, visibility_range)
		done.append_array(parts[["baked", setting]])
	for key: Array in repeated:
		var transforms: Array = repeated[key]
		if transforms.size() < 2:
			continue
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = key[0]
		multimesh.instance_count = transforms.size()
		for i in transforms.size():
			multimesh.set_instance_transform(i, transforms[i])
		_add_batched(root, null, multimesh, key[1], visibility_range)
		done.append_array(parts[key])
	if done.size() < 2:
		return
	for part in done:
		part.get_parent().remove_child(part)
		part.queue_free()


static func _add_batched(root: Node3D, mesh: Mesh, multimesh: MultiMesh, setting: int, visibility_range: float) -> void:
	var instance: GeometryInstance3D
	if mesh:
		instance = MeshInstance3D.new()
		(instance as MeshInstance3D).mesh = mesh
	else:
		instance = MultiMeshInstance3D.new()
		(instance as MultiMeshInstance3D).multimesh = multimesh
	instance.name = "Batched"
	instance.cast_shadow = setting as GeometryInstance3D.ShadowCastingSetting
	instance.visibility_range_end = visibility_range
	root.add_child(instance)


static func _collect_meshes(node: Node, xform: Transform3D, skip: Array, baked: Dictionary, repeated: Dictionary, parts: Dictionary) -> void:
	for child in node.get_children():
		if child in skip or not child is Node3D or child is Label3D:
			continue
		var child_xform := xform * (child as Node3D).transform
		if child is MeshInstance3D and (child as MeshInstance3D).mesh != null and (child as MeshInstance3D).skin == null:
			var part := child as MeshInstance3D
			var setting := int(part.cast_shadow)
			if part.mesh is PrimitiveMesh:
				if not baked.has(setting):
					baked[setting] = {}
					parts[["baked", setting]] = []
				var tools: Dictionary = baked[setting]
				for s in part.mesh.get_surface_count():
					var material := part.get_active_material(s)
					if not tools.has(material):
						var st := SurfaceTool.new()
						st.begin(Mesh.PRIMITIVE_TRIANGLES)
						tools[material] = st
					(tools[material] as SurfaceTool).append_from(part.mesh, s, child_xform)
				parts[["baked", setting]].append(part)
			elif not _has_overrides(part):
				var key := [part.mesh, setting]
				if not repeated.has(key):
					repeated[key] = []
					parts[key] = []
				repeated[key].append(child_xform)
				parts[key].append(part)
		_collect_meshes(child, child_xform, skip, baked, repeated, parts)


static func _has_overrides(part: MeshInstance3D) -> bool:
	if part.material_override or part.material_overlay:
		return true
	for s in part.get_surface_override_material_count():
		if part.get_surface_override_material(s):
			return true
	return false


## A plain box mesh (no collision) with `material`, centred on `pos`.
static func mesh_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	parent.add_child(instance)
	return instance


## A box mesh plus a matching collision shape on `body`.
static func solid_box(body: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var instance := mesh_box(body, size, pos, material)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = pos
	collision.set_meta(Surfaces.STUFF, material)
	body.add_child(collision)
	return instance


## Appends a round tube through `points` to `mesh` as a new surface.
static func _add_tube(mesh: ArrayMesh, points: PackedVector3Array, radius: float, sides := 6) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	var normals: Array[PackedVector3Array] = []
	for i in points.size():
		var ahead := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var basis := _basis_along(ahead)
		var ring: PackedVector3Array = []
		var ring_normals: PackedVector3Array = []
		for s in sides:
			var angle := TAU * s / sides
			var normal := basis.x * cos(angle) + basis.z * sin(angle)
			ring.append(points[i] + normal * radius)
			ring_normals.append(normal)
		rings.append(ring)
		normals.append(ring_normals)
	for i in points.size() - 1:
		for s in sides:
			var n := (s + 1) % sides
			for pair: Vector2i in [Vector2i(i, s), Vector2i(i + 1, s), Vector2i(i + 1, n), Vector2i(i, s), Vector2i(i + 1, n), Vector2i(i, n)]:
				st.set_normal(normals[pair.x][pair.y])
				st.add_vertex(rings[pair.x][pair.y])
	st.commit(mesh)

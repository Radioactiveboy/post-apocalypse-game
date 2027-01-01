class_name SecurityArmour
extends RefCounted
## Heavy corporate security plate. Each company has its own LIVERY: Wesland's
## guards wear orange; Dagbore's (DagboreGuard) wear blackened iron, half as
## thick again, edged in bronze, with the bull's horns on the helmet.
##
## Wesland's was first, and the rest are cut the same way: thick orange plate
## over a dark undersuit, chipped and grimy at the edges, with the company's
## markings sprayed on, and a full helmet with a mirrored visor behind which
## a sight sweeps from side to side.
##
## The plates are made from the wearer's own body, not stuck-on shapes: the
## body mesh is copied, cut into pieces by the bone each part of it follows
## (chest, belly, pauldrons, arm and leg plates, knee cops), smoothed, and
## lifted along its surface until it clears whatever clothes are over each
## spot (the undersuit, boots, gloves; see NpcOutfit), plus the plate's
## thickness. Each plate keeps the body's skinning, so it bends exactly as
## the body and clothes do and never cuts into them. The gaps between pieces
## show the undersuit, so it reads as segmented armour.
##
## The helmet is a dome shrink-wrapped round the head: in every direction out
## of the skull, as far as the head reaches plus a margin, smoothed, so it
## follows his skull without showing a nose or lips. It rides the head bone.
##
## Both are built once per source mesh and shared by every guard.

## Safety orange, scuffed and stained (the colour multiplies a grime scan).
const PLATE := Color(1.45, 0.62, 0.14)
## The dark rubberised trim: belt, collar, helmet rim.
const TRIM := Color(0.07, 0.07, 0.08)
const STEEL := Color(0.36, 0.36, 0.38)
const HAZARD := Color(0.95, 0.72, 0.1)
## The visor's sight glow.
const SIGHT := Color(1.0, 0.32, 0.08)
## Scan the plates are painted over (see GrimeMaterials).
const GRIME := "res://assets/kit/textures/concrete_wall_006/concrete_wall_006_diff.jpg"
const GRIME_ARM := "res://assets/kit/textures/concrete_wall_006/concrete_wall_006_arm.jpg"
## Painted markings (tools/character/armour_decals.py).
const DECAL_DIR := "res://assets/characters/armour/"
## Where they're painted: [texture, centre (rest pose), facing, size (w, h)].
## Each is projected straight onto the plates facing that way.
const DECALS := [
	["decal_chest.png", Vector3(0.0, 1.405, 0.2), Vector3(0.0, 0.0, 1.0), Vector2(0.3, 0.15)],
	["decal_pauldron_emblem.png", Vector3(0.27, 1.45, 0.02), Vector3(1.0, 0.4, 0.0), Vector2(0.11, 0.11)],
	["decal_pauldron_number.png", Vector3(-0.27, 1.45, 0.02), Vector3(-1.0, 0.4, 0.0), Vector2(0.12, 0.12)],
]
## What each company changes. "plate": the paint; "edge": the plates' worn
## edges; "sight": the visor's glow; "bulk": plate thickness against PLATES;
## "chips": how much paint is knocked off; "decals": as DECALS; "horns": the
## bull's horns.
const LIVERIES := {
	"wesland": {"plate": PLATE, "edge": Color(0.2, 0.19, 0.18), "sight": SIGHT, "bulk": 1.0, "chipped": CHIPPED, "decals": DECALS, "plates": PLATES, "horns": false},
	"dagbore": {
		"plate": Color(0.62, 0.55, 0.49), "edge": Color(0.34, 0.22, 0.12), "sight": Color(1.0, 0.5, 0.1), "bulk": 1.6, "chipped": Color(1.5, 1.0, 0.55),
		"decals": [
			["decal_dagbore_chest.png", Vector3(0.0, 1.39, 0.2), Vector3(0.0, 0.0, 1.0), Vector2(0.32, 0.16)],
			["decal_dagbore_pauldron.png", Vector3(0.27, 1.45, 0.02), Vector3(1.0, 0.4, 0.0), Vector2(0.15, 0.15)],
			["decal_dagbore_pauldron.png", Vector3(-0.27, 1.45, 0.02), Vector3(-1.0, 0.4, 0.0), Vector2(0.15, 0.15)],
		],
		"plates": HEAVY_PLATES, "horns": true,
	},
	"runetech": {
		"plate": Color(0.62, 0.66, 0.68), "edge": Color(0.2, 0.24, 0.16), "sight": Color(0.62, 1.0, 0.16), "bulk": 0.9, "chipped": Color(0.6, 0.62, 0.6),
		"decals": [
			["decal_runetech_chest.png", Vector3(0.0, 1.39, 0.2), Vector3(0.0, 0.0, 1.0), Vector2(0.32, 0.16)],
			["decal_runetech_pauldron.png", Vector3(0.27, 1.45, 0.02), Vector3(1.0, 0.4, 0.0), Vector2(0.14, 0.14)],
			["decal_runetech_pauldron.png", Vector3(-0.27, 1.45, 0.02), Vector3(-1.0, 0.4, 0.0), Vector2(0.14, 0.14)],
		],
		"plates": PLATES, "horns": false,
	},
	# Bone white and chlorine, and never a mark on it: Drax's contractors
	# (DraxContractor) are issued a clean set for every visit.
	"drax": {
		"plate": Color(2.0, 2.16, 2.2), "edge": Color(0.1, 0.11, 0.1), "sight": Color(0.77, 0.94, 0.14), "bulk": 1.25, "chipped": Color(0.62, 0.62, 0.6),
		"decals": [
			["decal_drax_chest.png", Vector3(0.0, 1.39, 0.2), Vector3(0.0, 0.0, 1.0), Vector2(0.32, 0.16)],
			["decal_drax_pauldron.png", Vector3(0.27, 1.45, 0.02), Vector3(1.0, 0.4, 0.0), Vector2(0.15, 0.15)],
			["decal_drax_pauldron.png", Vector3(-0.27, 1.45, 0.02), Vector3(-1.0, 0.4, 0.0), Vector2(0.15, 0.15)],
		],
		"plates": HEAVY_PLATES, "horns": false,
	},
	# Nobody's company: Jakob's, off Floor 3. Only the plates; what goes on his
	# head, shoulders and back is MechanicatorGear's.
	"jakob": {
		"plate": Color(0.085, 0.085, 0.095), "edge": Color(0.24, 0.24, 0.25), "sight": SIGHT, "bulk": 1.9, "chipped": Color(4.2, 4.1, 4.0),
		"decals": [["decal_jakob_chest.png", Vector3(0.0, 1.37, 0.2), Vector3(0.0, 0.0, 1.0), Vector2(0.24, 0.24)]],
		"plates": HEAVY_PLATES, "horns": false, "battered": true,
	},
}
## The horns (DagboreEmblem's) on the helmet: metres to an emblem unit, and
## where the emblem's middle goes from SKULL.
const HORN_SIZE := 0.25
const HORNS_AT := Vector3(0.0, -0.035, 0.0)
## The node holding the baton on his hip.
const HOLSTER := "HolsteredBaton"
## The wardrobe item the plates are cut from, and the body the helmet fits
## (and the arm plates are cut from, below the sleeves).
const SUIT := "survivor_male_worksuit01"
const BODY := "survivor_npcbody"

## Plates: [group, from, to, thickness (m), material]. A body triangle goes
## to the first plate of its group (the bone that moves it most) that it lies
## within. Limb groups measure along the bone (0 at the joint, 1 at the next
## one); trunk groups by height in metres. Anything else is left as
## undersuit showing between the plates. Thickness is how far the plate
## stands off the clothes under it.
const PLATES := [
	# Pauldron, riding high and thick over the shoulder, then the arm.
	["upperarm", -0.2, 0.42, 0.034, "plate"],
	["upperarm", 0.5, 0.9, 0.012, "plate"],
	["lowerarm", 0.06, 0.93, 0.012, "plate"],
	["thigh", 0.06, 0.46, 0.014, "plate"],
	["thigh", 0.52, 0.9, 0.014, "plate"],
	# Knee cop, standing proud, then the greave down over the boot.
	["calf", -0.12, 0.1, 0.024, "dark"],
	["calf", 0.16, 0.82, 0.014, "plate"],
	# Trunk, by height: breastplate, two belly bands, belt.
	["chest", 1.205, 9.0, 0.018, "plate"],
	["chest", 1.13, 1.18, 0.014, "plate"],
	["chest", 1.06, 1.115, 0.014, "plate"],
	["spine_01", 1.13, 1.18, 0.014, "plate"],
	["spine_01", 1.06, 1.115, 0.014, "plate"],
	["spine_01", 0.96, 1.045, 0.016, "trim"],
	["pelvis", 0.96, 1.045, 0.016, "trim"],
	# A rubber neck seal up into the helmet.
	["neck", 0.0, 9.0, 0.014, "trim"],
]
## Dagbore's cut: the same limbs with narrower gaps, and one deep plate over
## the belly in place of the bands.
const HEAVY_PLATES := [
	["upperarm", -0.2, 0.5, 0.036, "plate"],
	["upperarm", 0.54, 0.97, 0.012, "dark"],
	["lowerarm", 0.02, 0.97, 0.016, "plate"],
	["thigh", 0.02, 0.6, 0.017, "plate"],
	["thigh", 0.63, 0.93, 0.012, "dark"],
	["calf", -0.12, 0.12, 0.026, "plate"],
	["calf", 0.15, 0.84, 0.017, "plate"],
	["chest", 1.225, 9.0, 0.022, "plate"],
	["chest", 1.0, 1.215, 0.014, "dark"],
	["spine_01", 1.04, 1.215, 0.014, "dark"],
	["spine_01", 0.9, 1.035, 0.02, "trim"],
	["pelvis", 1.04, 1.215, 0.014, "dark"],
	["pelvis", 0.93, 1.035, 0.02, "trim"],
	["neck", 0.0, 9.0, 0.014, "trim"],
]
## How thick the plates' edges are, and how far in from an edge the paint
## is chipped (m).
const PLATE_THICKNESS := 0.009
const WEAR_REACH := 0.035
## Bare metal where the paint has chipped (multiplies the paint colour).
const CHIPPED := Color(0.32, 0.3, 0.29)
## Smoothing passes over each plate (see _relax).
const RELAX_PASSES := 12
const RIM_PASSES := 24
## Clothes closer to the body than this sideways count as under a point.
const CLOTH_REACH := 0.045
## Size of the grid cells clothes are sorted into to find them quickly.
const CLOTH_CELL := 0.05
## Limb bones (no side), each with the joint it runs towards.
const LIMBS := {"upperarm": "lowerarm", "lowerarm": "hand", "thigh": "calf", "calf": "foot"}
## Trunk bones and the plate group each belongs to. (The head is under the
## helmet, built separately.)
const TRUNK := {"spine_02": "chest", "spine_03": "chest", "spine_01": "spine_01", "pelvis": "pelvis", "neck_01": "neck"}

## Helmet: centre of the skull in rest pose, how far it stands off the head,
## and its grid (rings from the crown down, segments round).
const SKULL := Vector3(0.0, 1.735, 0.025)
const HELMET_MARGIN := 0.022
const HELMET_RINGS := 40
const HELMET_SEGMENTS := 72
## How far down the helmet comes, in degrees from the crown.
const HELMET_REACH := 130.0
## The visor band and sight slit: degrees from the crown, and how far round
## from the front either way.
const VISOR_TOP := 72.0
const VISOR_BOTTOM := 96.0
const VISOR_WIDTH := 78.0
const SLIT_TOP := 83.0
const SLIT_BOTTOM := 85.5
const SLIT_WIDTH := 52.0
## How far the visor glass sits in from the shell (m).
const VISOR_INSET := 0.005
## Fittings on the helmet: name -> (degrees from the crown, degrees round
## from the front, + to his left).
const HELMET_FITTINGS := {
	"ear_l": Vector2(90.0, 92.0), "ear_r": Vector2(90.0, -92.0),
	"lamp": Vector2(60.0, 0.0),
}
## The raised crest down the middle of the helmet: half its width (degrees),
## height (m) and where it stops above the visor (degrees from the crown).
const CREST_HALF_WIDTH := 5.5
const CREST_HEIGHT := 0.008
const CREST_START := 12.0
const CREST_END := 58.0
const VISOR_SHADER := """
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 sight : source_color = vec3(1.0, 0.32, 0.08);
uniform float slit_top = 0.461;
uniform float slit_bottom = 0.475;
uniform float slit_half_width = 0.145;

void fragment() {
	float across = abs(UV.x - 0.5);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(0.012, 0.012, 0.016);
	METALLIC = 0.85;
	ROUGHNESS = 0.04;
	SPECULAR = 1.0;
	float middle = (slit_top + slit_bottom) * 0.5;
	float half_height = (slit_bottom - slit_top) * 0.5;
	float inside = 1.0 - smoothstep(slit_half_width - 0.02, slit_half_width, across);
	float band = (1.0 - smoothstep(half_height * 0.6, half_height, abs(UV.y - middle))) * inside;
	// The sight's eye, sweeping side to side.
	float sweep = (UV.x - 0.5) / slit_half_width;
	float eye = exp(-pow((sweep - sin(TIME * 1.3) * 0.8) * 6.0, 2.0));
	float flicker = 0.93 + 0.07 * sin(TIME * 31.0) * sin(TIME * 7.0);
	vec3 glow = sight * band * (1.2 + 6.0 * eye) * flicker;
	// Its light spilling into the smoked glass round it.
	float halo = exp(-pow((UV.y - middle) * 55.0, 2.0)) * inside;
	glow += sight * halo * (0.18 + 0.9 * eye);
	// Faint display lines in the glass.
	glow += sight * 0.05 * step(0.8, fract(UV.y * 240.0)) * (1.0 - smoothstep(0.08, 0.16, across));
	// Light catching the edge of the glass at a glance.
	glow += vec3(0.35, 0.16, 0.08) * pow(1.0 - facing, 4.0) * 0.5;
	EMISSION = glow;
}
"""

## Source mesh instance id -> built mesh, shared by every guard.
static var _plates_cache := {}
static var _helmet_cache := {}
static var _battered_plates := {}
static var _materials := {}
static var _noise: FastNoiseLite
## The livery being made: a key of LIVERIES. Only apply() changes it, and
## puts it back.
static var _livery := "wesland"


## Armours a dressed CharacterModel (its outfit must include the suit) in a
## company's livery (LIVERIES).
static func apply(model: CharacterModel, livery := "wesland") -> void:
	_livery = livery
	_apply(model)
	_livery = "wesland"


static func _apply(model: CharacterModel) -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	var suit := skeleton.get_node_or_null(SUIT) as MeshInstance3D
	var body := skeleton.get_node_or_null(BODY) as MeshInstance3D
	if suit == null or body == null:
		push_warning("SecurityArmour: dress him in male_worksuit01 first")
		return
	plates_on(skeleton, _livery)

	var trim := _material("trim")
	var steel := _metal(STEEL)
	var helmet := _helmet_for(body, skeleton)
	var anchors: Dictionary = helmet["anchors"]
	var fittings: Array = [_mesh(helmet["mesh"], Vector3.ZERO, Vector3.ZERO)]
	# Comms housings over the ears, the left one with a status light.
	for ear: String in ["ear_l", "ear_r"]:
		fittings.append(_on_helmet(_cylinder(trim, 0.04, 0.046, 0.03, Vector3.ZERO, Vector3.ZERO), anchors[ear], 0.006))
		fittings.append(_on_helmet(_cylinder(steel, 0.028, 0.03, 0.012, Vector3.ZERO, Vector3.ZERO), anchors[ear], 0.024))
	fittings.append(_on_helmet(_box(_glow(LIVERIES[_livery]["sight"], 4.0), Vector3(0.012, 0.006, 0.012), Vector3(0.0, 0.0, -0.028), Vector3.ZERO), anchors["ear_l"], 0.022))
	# A lamp on the brow.
	fittings.append(_on_helmet(_box(trim, Vector3(0.05, 0.016, 0.026), Vector3.ZERO, Vector3.ZERO), anchors["lamp"], 0.004))
	fittings.append(_on_helmet(_box(_glow(Color(1.0, 0.88, 0.7), 2.5), Vector3(0.036, 0.004, 0.014), Vector3(0.0, 0.0, 0.004), Vector3.ZERO), anchors["lamp"], 0.012))
	if _livery == "dagbore":
		# A deep collar, up over the gap under the helmet.
		_fix(skeleton, "spine_03", [_cylinder(_material("dark"), 0.112, 0.152, 0.12, Vector3(0.0, 1.565, 0.0), Vector3(6.0, 0.0, 0.0)), _cylinder(DagboreEmblem.bronze(), 0.115, 0.115, 0.014, Vector3(0.0, 1.622, 0.006), Vector3(6.0, 0.0, 0.0))])
		_fix(skeleton, "pelvis", _belt())
	if LIVERIES[_livery]["horns"]:
		fittings.append(_horns())
	if _livery == "drax":
		fittings.append(_respirator())
	# A short antenna off the left side.
	fittings.append(_cylinder(steel, 0.003, 0.004, 0.15, Vector3(0.13, 1.83, -0.04), Vector3(-12.0, 0.0, -8.0)))
	_fix(skeleton, "head", fittings)
	_fix(skeleton, "spine_03", [
		# Power pack on the back, with two cooling fins and a status lamp.
		_box(trim, Vector3(0.28, 0.3, 0.1), Vector3(0.0, 1.33, -0.17), Vector3(4.0, 0.0, 0.0)),
		_box(_material("plate"), Vector3(0.3, 0.07, 0.11), Vector3(0.0, 1.45, -0.175), Vector3(4.0, 0.0, 0.0)),
		_box(steel, Vector3(0.025, 0.2, 0.04), Vector3(-0.08, 1.31, -0.235), Vector3(4.0, 0.0, 0.0)),
		_box(steel, Vector3(0.025, 0.2, 0.04), Vector3(0.08, 1.31, -0.235), Vector3(4.0, 0.0, 0.0)),
		_box(_glow(HAZARD, 1.5), Vector3(0.05, 0.02, 0.01), Vector3(0.0, 1.22, -0.223), Vector3(4.0, 0.0, 0.0)),
	])
	# Shock baton hung on the right hip, head down (HOLSTER, hidden while
	# it's drawn), and a pouch on the left.
	var holster := Node3D.new()
	holster.name = HOLSTER
	for part: Node3D in [
		_cylinder(trim, 0.018, 0.018, 0.42, Vector3(-0.235, 0.84, 0.03), Vector3(0.0, 0.0, -5.0)),
		_cylinder(steel, 0.04, 0.04, 0.11, Vector3(-0.241, 0.64, 0.03), Vector3(0.0, 0.0, -5.0)),
		_cylinder(_glow(Color(0.4, 0.7, 1.0), 2.0), 0.03, 0.03, 0.02, Vector3(-0.244, 0.58, 0.03), Vector3(0.0, 0.0, -5.0)),
	]:
		holster.add_child(part)
	_fix(skeleton, "pelvis", [
		holster,
		_box(trim, Vector3(0.07, 0.09, 0.05), Vector3(0.16, 0.99, 0.1), Vector3(0.0, 30.0, 0.0)),
	])


# --- Plates ------------------------------------------------------------------

## Only the plates, on a skeleton dressed in the suit; null without it.
static func plates_on(skeleton: Skeleton3D, livery: String) -> MeshInstance3D:
	var suit := skeleton.get_node_or_null(SUIT) as MeshInstance3D
	if suit == null:
		push_warning("SecurityArmour: dress him in male_worksuit01 first")
		return null
	var was := _livery
	_livery = livery
	var plates := MeshInstance3D.new()
	plates.name = "ArmourPlates"
	plates.mesh = _plates_for(suit, skeleton)
	plates.skin = suit.skin
	skeleton.add_child(plates)
	plates.skeleton = plates.get_path_to(skeleton)
	_livery = was
	return plates


static func _plates_for(suit: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	var key := "%s:%d" % [_livery, suit.mesh.get_instance_id()]
	if not _plates_cache.has(key):
		# The whole body, before NpcOutfit cut away the skin under the clothes.
		var body: ArrayMesh = NpcOutfit._meshes.get(NpcOutfit.BODY)
		if body == null:
			return ArrayMesh.new()
		var by_material := {}
		_cut_plates(by_material, body, NpcOutfit._skins[NpcOutfit.BODY], skeleton, LIVERIES[_livery]["plates"], _cloth_grid(skeleton))
		var flags: int = body.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		_plates_cache[key] = _plates_mesh(by_material, flags)
	return _plates_cache[key]


## Cuts `plates` out of `source` and adds them to `by_material` (material ->
## [vertices, normals, bones, weights, indices]).
static func _cut_plates(by_material: Dictionary, source: ArrayMesh, skin: Skin, skeleton: Skeleton3D, plates: Array, cloth: Dictionary) -> void:
	var arrays := source.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var per_vertex := bones.size() / verts.size()
	var point_of := _weld(verts)
	var normals := _smooth_normals(verts, indices, point_of)
	var bind_names := _bind_names(skin, skeleton)
	var joints := {}
	for i in skeleton.get_bone_count():
		joints[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i).origin

	# Per plate: the body vertices it uses (old index -> new) and its triangles.
	var plate_maps: Array[Dictionary] = []
	var plate_tris: Array[PackedInt32Array] = []
	for p in plates.size():
		plate_maps.append({})
		plate_tris.append(PackedInt32Array())
	for t in range(0, indices.size(), 3):
		var tri: Array[int] = [indices[t], indices[t + 1], indices[t + 2]]
		# The bone that moves this triangle most.
		var pull := {}
		for v in tri:
			for k in per_vertex:
				var w := weights[v * per_vertex + k]
				if w > 0.0:
					var bone_name: String = bind_names[bones[v * per_vertex + k]]
					pull[bone_name] = float(pull.get(bone_name, 0.0)) + w
		var top := ""
		for bone_name: String in pull:
			if top == "" or pull[bone_name] > pull[top]:
				top = bone_name
		var centre: Vector3 = (verts[tri[0]] + verts[tri[1]] + verts[tri[2]]) / 3.0
		var group := ""
		var along := 0.0
		var base := top.trim_suffix("_l").trim_suffix("_r")
		if base == "clavicle":
			# Out at the shoulder it's under the pauldron, else the chest. They
			# overlap a little, the pauldron riding over the breastplate's
			# edge, so there's no seam to see between them.
			if absf(centre.x) > 0.105:
				_assign(plates, plate_maps, plate_tris, "upperarm", -0.1, tri)
			if absf(centre.x) < 0.14:
				_assign(plates, plate_maps, plate_tris, "chest", centre.y, tri)
			continue
		elif LIMBS.has(base):
			var side := top.substr(base.length())
			var a: Vector3 = joints.get(top, Vector3.ZERO)
			var b: Vector3 = joints.get(str(LIMBS[base]) + side, a + Vector3.DOWN)
			group = base
			along = (centre - a).dot(b - a) / (b - a).length_squared()
		elif TRUNK.has(top):
			group = TRUNK[top]
			along = centre.y if group != "neck" else 0.5
		if group != "":
			_assign(plates, plate_maps, plate_tris, group, along, tri)

	# One surface per material, each plate pushed out by its own offset.
	for p in plates.size():
		if plate_tris[p].is_empty():
			continue
		var material: String = plates[p][4]
		if not by_material.has(material):
			by_material[material] = _new_surface()
		var out: Array = by_material[material]
		var out_verts: PackedVector3Array = out[0]
		var out_normals: PackedVector3Array = out[1]
		var out_bones: PackedInt32Array = out[2]
		var out_weights: PackedFloat32Array = out[3]
		var out_indices: PackedInt32Array = out[4]
		var out_colours: PackedColorArray = out[5]
		var start := out_verts.size()
		var order := PackedInt32Array()
		order.resize(plate_maps[p].size())
		for v: int in plate_maps[p]:
			order[plate_maps[p][v]] = v
		plate_tris[p] = _main_pieces(order, plate_tris[p], point_of)
		var offset: float = plates[p][3] * LIVERIES[_livery]["bulk"]
		# Lift each point clear of the clothes, then smooth the lot.
		var clear := {}
		var lifted := {}
		for v in order:
			var point := point_of[v]
			if not clear.has(point):
				clear[point] = _cloth_height(cloth, verts[v], normals[v])
				lifted[point] = verts[v] + normals[v] * (float(clear[point]) + offset)
		var relaxed := _relax(lifted, order, plate_tris[p], point_of)
		var placed := PackedVector3Array()
		for v in order:
			# Never let the smoothing sink it back into the clothes.
			var moved: Vector3 = relaxed[point_of[v]]
			var height := (moved - verts[v]).dot(normals[v])
			var lowest := float(clear[point_of[v]]) + 0.006
			placed.append(moved + normals[v] * maxf(lowest - height, 0.0))
		var colours := _wear(placed, order, plate_tris[p], point_of, material)
		for i in order.size():
			var v := order[i]
			out_verts.append(placed[i])
			out_normals.append(normals[v])
			out_colours.append(colours[i])
			for k in per_vertex:
				out_bones.append(bones[v * per_vertex + k])
				out_weights.append(weights[v * per_vertex + k])
		for index in plate_tris[p]:
			out_indices.append(start + index)
		by_material[material] = [out_verts, out_normals, out_bones, out_weights, out_indices, out_colours]
		# The plate's cut edge, turned under to give it thickness.
		if not by_material.has("edge"):
			by_material["edge"] = _new_surface()
		_add_edge(by_material["edge"], placed, normals, order, plate_tris[p], point_of, bones, weights, per_vertex)


## Adds triangle `tri` to the first plate of `group` it lies within.
static func _assign(plates: Array, plate_maps: Array[Dictionary], plate_tris: Array[PackedInt32Array], group: String, along: float, tri: Array[int]) -> void:
	for p in plates.size():
		var plate: Array = plates[p]
		if plate[0] == group and along >= plate[1] and along < plate[2]:
			for v in tri:
				if not plate_maps[p].has(v):
					plate_maps[p][v] = plate_maps[p].size()
				plate_tris[p].append(plate_maps[p][v])
			return


## Empty arrays for one surface: vertices, normals, bones, weights,
## indices, colours.
static func _new_surface() -> Array:
	return [PackedVector3Array(), PackedVector3Array(), PackedInt32Array(), PackedFloat32Array(), PackedInt32Array(), PackedColorArray()]


## Wear painted into the plate's vertex colours (multiplied into the paint):
## chips and scrapes down to dark metal near the plate's edges, where things
## knock it, and a little grime everywhere.
static func _wear(placed: PackedVector3Array, order: PackedInt32Array, tris: PackedInt32Array, point_of: PackedInt32Array, material: String) -> PackedColorArray:
	var colours := PackedColorArray()
	colours.resize(order.size())
	if material != "plate" and material != "dark":
		colours.fill(Color.WHITE)
		return colours
	# Distance from the rim, spread from the edge inwards along the mesh.
	var edge_uses := {}
	for t in range(0, tris.size(), 3):
		for k in 3:
			var a := point_of[order[tris[t + k]]]
			var b := point_of[order[tris[t + (k + 1) % 3]]]
			var key := Vector2i(mini(a, b), maxi(a, b))
			edge_uses[key] = int(edge_uses.get(key, 0)) + 1
	var where := {}
	for i in order.size():
		where[point_of[order[i]]] = placed[i]
	var from_rim := {}
	for edge: Vector2i in edge_uses:
		if edge_uses[edge] == 1:
			from_rim[edge.x] = 0.0
			from_rim[edge.y] = 0.0
	for pass_index in 8:
		for edge: Vector2i in edge_uses:
			var length := (where[edge.x] as Vector3).distance_to(where[edge.y])
			var a: float = from_rim.get(edge.x, 1.0)
			var b: float = from_rim.get(edge.y, 1.0)
			if a + length < b:
				from_rim[edge.y] = a + length
			elif b + length < a:
				from_rim[edge.x] = b + length
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 449
		_noise.frequency = 28.0
		_noise.fractal_octaves = 3
	for i in order.size():
		var at := placed[i]
		var rim := clampf(1.0 - float(from_rim.get(point_of[order[i]], 1.0)) / WEAR_REACH, 0.0, 1.0)
		var chips := _noise.get_noise_3dv(at) * 0.5 + 0.5
		var grime := _noise.get_noise_3dv(at * 0.15 + Vector3(7.0, 0.0, 0.0)) * 0.5 + 0.5
		var colour := Color.WHITE.lerp(Color(0.86, 0.84, 0.8), grime)
		if chips < rim * 0.75 + 0.06:
			colour = LIVERIES[_livery]["chipped"]
		colours[i] = colour
	return colours


## Walls round a plate's cut edge, from its face back towards the body, so
## it reads as a thick plate, not a skin.
static func _add_edge(out: Array, placed: PackedVector3Array, normals: PackedVector3Array, order: PackedInt32Array, tris: PackedInt32Array, point_of: PackedInt32Array, bones: PackedInt32Array, weights: PackedFloat32Array, per_vertex: int) -> void:
	var edge_uses := {}
	var sides := {}
	for t in range(0, tris.size(), 3):
		for k in 3:
			var a := tris[t + k]
			var b := tris[t + (k + 1) % 3]
			var key := Vector2i(mini(point_of[order[a]], point_of[order[b]]), maxi(point_of[order[a]], point_of[order[b]]))
			edge_uses[key] = int(edge_uses.get(key, 0)) + 1
			sides[key] = Vector2i(a, b)
	var verts: PackedVector3Array = out[0]
	var out_normals: PackedVector3Array = out[1]
	var out_bones: PackedInt32Array = out[2]
	var out_weights: PackedFloat32Array = out[3]
	var indices: PackedInt32Array = out[4]
	var colours: PackedColorArray = out[5]
	for key: Vector2i in edge_uses:
		if edge_uses[key] != 1:
			continue
		var side: Vector2i = sides[key]
		var start := verts.size()
		for local in [side.x, side.y]:
			var v := order[local]
			for depth: float in [0.0, PLATE_THICKNESS]:
				verts.append(placed[local] - normals[v] * depth)
				out_normals.append((placed[side.y] - placed[side.x]).cross(normals[v]).normalized())
				colours.append(Color.WHITE)
				for k in per_vertex:
					out_bones.append(bones[v * per_vertex + k])
					out_weights.append(weights[v * per_vertex + k])
		indices.append_array([start, start + 2, start + 1, start + 1, start + 2, start + 3])
	out[0] = verts
	out[1] = out_normals
	out[2] = out_bones
	out[3] = out_weights
	out[4] = indices
	out[5] = colours


static func _plates_mesh(by_material: Dictionary, flags: int) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for material: String in by_material:
		if material != "edge":
			# Shade the relaxed shape, not the cloth it came from.
			by_material[material][1] = _smooth_normals(by_material[material][0], by_material[material][4], _weld(by_material[material][0]))
	if by_material.has("plate"):
		for decal: Array in LIVERIES[_livery]["decals"]:
			by_material["decal:%s:%d" % [decal[0], signi(int(decal[1].x * 100.0))]] = _decal(by_material["plate"], decal)
	for material: String in by_material:
		var out: Array = by_material[material]
		if (out[4] as PackedInt32Array).is_empty():
			continue
		var surface := []
		surface.resize(Mesh.ARRAY_MAX)
		surface[Mesh.ARRAY_VERTEX] = out[0]
		surface[Mesh.ARRAY_NORMAL] = out[1]
		surface[Mesh.ARRAY_BONES] = out[2]
		surface[Mesh.ARRAY_WEIGHTS] = out[3]
		surface[Mesh.ARRAY_INDEX] = out[4]
		surface[Mesh.ARRAY_COLOR] = out[5]
		if out.size() > 6:
			surface[Mesh.ARRAY_TEX_UV] = out[6]
		var more := 0
		var battered: bool = LIVERIES[_livery].get("battered", false) and material in ["plate", "dark"]
		if battered:
			# Where each point was before he moved, so the marks stay put on it.
			surface[Mesh.ARRAY_CUSTOM0] = _floats(out[0])
			surface[Mesh.ARRAY_CUSTOM1] = _floats(out[1])
			more = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface, [], {}, flags | more)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _battered(material) if battered else _material(material))
	return mesh


static func _floats(points: PackedVector3Array) -> PackedFloat32Array:
	return points.to_byte_array().to_float32_array()


## Plate that's been in the wars: dents, scratches, rust and soot
## (tools/character/battered_plate.py).
static func _battered(kind: String) -> ShaderMaterial:
	var key := "battered:" + kind
	if not _battered_plates.has(key):
		var material := ShaderMaterial.new()
		material.shader = load("res://shaders/battered_plate.gdshader")
		for map: String in ["albedo", "normal", "orm"]:
			material.set_shader_parameter(map + "_map", load(DECAL_DIR + "battered_%s.jpg" % map))
		material.set_shader_parameter("shade", 1.0 if kind == "plate" else 0.7)
		_battered_plates[key] = material
	return _battered_plates[key]


## A copy of the plate triangles under a decal, a hair proud of them, with
## the decal projected on as UVs. Triangles at a slant to it are left out,
## so it doesn't smear down the sides.
static func _decal(plate: Array, decal: Array) -> Array:
	var verts: PackedVector3Array = plate[0]
	var normals: PackedVector3Array = plate[1]
	var indices: PackedInt32Array = plate[4]
	var centre: Vector3 = decal[1]
	var facing := (decal[2] as Vector3).normalized()
	var size: Vector2 = decal[3]
	var up := (Vector3.UP - facing * facing.y).normalized()
	var right := up.cross(facing)
	var per_vertex := (plate[2] as PackedInt32Array).size() / verts.size()
	var source_bones: PackedInt32Array = plate[2]
	var source_weights: PackedFloat32Array = plate[3]
	var out_verts := PackedVector3Array()
	var out_normals := PackedVector3Array()
	var out_bones := PackedInt32Array()
	var out_weights := PackedFloat32Array()
	var out_indices := PackedInt32Array()
	var out_colours := PackedColorArray()
	var uvs := PackedVector2Array()
	var copied := {}
	for t in range(0, indices.size(), 3):
		var keep := true
		var inside := false
		for k in 3:
			var v := indices[t + k]
			var d := verts[v] - centre
			if normals[v].dot(facing) < 0.1 or absf(d.dot(facing)) > 0.12:
				keep = false
				break
			if absf(d.dot(right)) < size.x * 0.5 + 0.02 and absf(d.dot(up)) < size.y * 0.5 + 0.02:
				inside = true
		if not keep or not inside:
			continue
		for k in 3:
			var v := indices[t + k]
			if not copied.has(v):
				copied[v] = out_verts.size()
				var d := verts[v] - centre
				out_verts.append(verts[v] + normals[v] * 0.0015)
				out_normals.append(normals[v])
				out_colours.append(Color.WHITE)
				uvs.append(Vector2(d.dot(right) / size.x + 0.5, 0.5 - d.dot(up) / size.y))
				for b in per_vertex:
					out_bones.append(source_bones[v * per_vertex + b])
					out_weights.append(source_weights[v * per_vertex + b])
			out_indices.append(copied[v])
	return [out_verts, out_normals, out_bones, out_weights, out_indices, out_colours, uvs]


## Every vertex of the clothes he has on (rest pose), sorted into a grid of
## CLOTH_CELL cubes: cell -> PackedVector3Array.
static func _cloth_grid(skeleton: Skeleton3D) -> Dictionary:
	var grid := {}
	for node in skeleton.get_children():
		var worn := node as MeshInstance3D
		if worn == null or worn.mesh == null or not worn.visible:
			continue
		if NpcOutfit.slot_of(str(worn.name).trim_prefix(NpcOutfit.PREFIX)) == "":
			continue  # The body, or a part of the head.
		for s in worn.mesh.get_surface_count():
			for v: Vector3 in worn.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var cell := Vector3i((v / CLOTH_CELL).floor())
				var in_cell: PackedVector3Array = grid.get(cell, PackedVector3Array())
				in_cell.append(v)
				grid[cell] = in_cell
	return grid


## How far out along `normal` the clothes reach over body point `at` (0 if
## it's bare).
static func _cloth_height(grid: Dictionary, at: Vector3, normal: Vector3) -> float:
	var height := 0.0
	var cell := Vector3i((at / CLOTH_CELL).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				var near: PackedVector3Array = grid.get(cell + Vector3i(x, y, z), PackedVector3Array())
				for v in near:
					var d := v - at
					var out := d.dot(normal)
					if out > height and d.length_squared() - out * out < CLOTH_REACH * CLOTH_REACH:
						height = out
	return minf(height, 0.07)


## The plate's triangles without the small loose pieces of the suit that
## lie on top of it (pockets, buckles, strap ends): they'd stand out as lumps
## or flicker against the plate. Keeps every piece at least a quarter the
## size of the biggest (so both legs, both arms).
static func _main_pieces(order: PackedInt32Array, tris: PackedInt32Array, point_of: PackedInt32Array) -> PackedInt32Array:
	var parent := {}
	for v in order:
		parent[point_of[v]] = point_of[v]
	for t in range(0, tris.size(), 3):
		var a := _root(parent, point_of[order[tris[t]]])
		for k in [1, 2]:
			var b := _root(parent, point_of[order[tris[t + k]]])
			if a != b:
				parent[b] = a
	var sizes := {}
	for point: int in parent:
		var root := _root(parent, point)
		sizes[root] = int(sizes.get(root, 0)) + 1
	var biggest := 0
	for root: int in sizes:
		biggest = maxi(biggest, sizes[root])
	var kept := PackedInt32Array()
	for t in range(0, tris.size(), 3):
		if sizes[_root(parent, point_of[order[tris[t]]])] * 4 >= biggest:
			kept.append_array([tris[t], tris[t + 1], tris[t + 2]])
	return kept


static func _root(parent: Dictionary, point: int) -> int:
	while parent[point] != point:
		parent[point] = parent[parent[point]]
		point = parent[point]
	return point


## Smooths one plate so it reads as a moulded shell: cloth folds, straps and
## buckles are ironed out of its surface, and its cut edge (ragged, as whole
## triangles were picked) is straightened. Returns point -> new position.
## `start` is point -> position; `order` lists the plate's vertices and
## `tris` indexes into it.
static func _relax(start: Dictionary, order: PackedInt32Array, tris: PackedInt32Array, point_of: PackedInt32Array) -> Dictionary:
	var positions := start.duplicate()
	var edge_uses := {}
	var neighbours := {}
	for t in range(0, tris.size(), 3):
		for k in 3:
			var a := point_of[order[tris[t + k]]]
			var b := point_of[order[tris[t + (k + 1) % 3]]]
			if a == b:
				continue
			var edge := Vector2i(mini(a, b), maxi(a, b))
			edge_uses[edge] = int(edge_uses.get(edge, 0)) + 1
			for pair: Vector2i in [Vector2i(a, b), Vector2i(b, a)]:
				if not neighbours.has(pair.x):
					neighbours[pair.x] = {}
				neighbours[pair.x][pair.y] = true
	# Along the cut edge, points only follow the edge's own neighbours.
	var rim := {}
	for edge: Vector2i in edge_uses:
		if edge_uses[edge] == 1:
			for pair: Vector2i in [edge, Vector2i(edge.y, edge.x)]:
				if not rim.has(pair.x):
					rim[pair.x] = []
				rim[pair.x].append(pair.y)
	for pass_index in RELAX_PASSES + RIM_PASSES:
		var next := positions.duplicate()
		# The last passes only straighten the rim, which zigzags the most.
		for point: int in positions if pass_index < RELAX_PASSES else rim:
			var around: Array = rim[point] if rim.has(point) else (neighbours[point] as Dictionary).keys() if neighbours.has(point) else []
			if around.is_empty() or (rim.has(point) and around.size() != 2):
				continue
			var mean := Vector3.ZERO
			for other: int in around:
				mean += positions[other]
			next[point] = (positions[point] as Vector3).lerp(mean / around.size(), 0.5)
		positions = next
	return positions


## Each skin bind's bone name.
static func _bind_names(skin: Skin, skeleton: Skeleton3D) -> Array[String]:
	var names: Array[String] = []
	for b in skin.get_bind_count():
		var bind_name := str(skin.get_bind_name(b))
		if bind_name == "":
			bind_name = skeleton.get_bone_name(skin.get_bind_bone(b))
		names.append(bind_name)
	return names


## Which point each vertex is: UV seams split one point into several
## vertices, and they must move together or the plate tears open.
static func _weld(verts: PackedVector3Array) -> PackedInt32Array:
	var by_point := {}
	var point_of := PackedInt32Array()
	point_of.resize(verts.size())
	for v in verts.size():
		var point_key := Vector3i((verts[v] * 2000.0).round())
		if not by_point.has(point_key):
			by_point[point_key] = by_point.size()
		point_of[v] = by_point[point_key]
	return point_of


## Vertex normals averaged over every copy of a point.
static func _smooth_normals(verts: PackedVector3Array, indices: PackedInt32Array, point_of: PackedInt32Array) -> PackedVector3Array:
	var sums := PackedVector3Array()
	sums.resize(verts.size())
	for t in range(0, indices.size(), 3):
		var a := verts[indices[t]]
		# Front faces wind clockwise, so this way round points out.
		var face := (verts[indices[t + 2]] - a).cross(verts[indices[t + 1]] - a)
		for k in 3:
			sums[point_of[indices[t + k]]] += face
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for v in verts.size():
		normals[v] = sums[point_of[v]].normalized()
	return normals


# --- Helmet ------------------------------------------------------------------

## Fitted to the wardrobe's shared body, so every guard shares one helmet.
static func _helmet_for(body: MeshInstance3D, skeleton: Skeleton3D) -> Dictionary:
	var source: ArrayMesh = NpcOutfit._meshes.get(NpcOutfit.BODY, body.mesh)
	var key := "%s:%d" % [_livery, source.get_instance_id()]
	if not _helmet_cache.has(key):
		_helmet_cache[key] = _build_helmet(source, body.skin, skeleton)
	return _helmet_cache[key]


## A dome over the head: how far the head reaches in each direction from
## SKULL, binned on the helmet's own grid, gaps filled, smoothed, plus the
## margin.
## Returns {"mesh": ArrayMesh, "anchors": fitting -> [point, outward]}.
static func _build_helmet(source: ArrayMesh, skin: Skin, skeleton: Skeleton3D) -> Dictionary:
	var arrays := source.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per_vertex := bones.size() / verts.size()
	var bind_names := _bind_names(skin, skeleton)
	var rings := HELMET_RINGS + 1
	var segments := HELMET_SEGMENTS
	var max_theta := deg_to_rad(HELMET_REACH)
	var reach := PackedFloat32Array()
	reach.resize(rings * segments)
	for v in verts.size():
		var on_head := 0.0
		for k in per_vertex:
			if bind_names[bones[v * per_vertex + k]] in ["head", "neck_01"]:
				on_head += weights[v * per_vertex + k]
		if on_head < 0.5:
			continue
		var d := verts[v] - SKULL
		var r := d.length()
		var theta := acos(clampf(d.y / r, -1.0, 1.0))
		if theta > max_theta + 0.1:
			continue
		var cell := _cell(theta / max_theta * HELMET_RINGS, atan2(d.x, d.z) / TAU * segments, segments)
		reach[cell] = maxf(reach[cell], r)
	# Fill directions nothing reached from their neighbours.
	for pass_index in 60:
		var filled := reach.duplicate()
		var empty := 0
		for cell in reach.size():
			if reach[cell] > 0.0:
				continue
			empty += 1
			var total := 0.0
			var count := 0
			for n in _neighbours(cell, rings, segments, 1):
				if reach[n] > 0.0:
					total += reach[n]
					count += 1
			if count > 0:
				filled[cell] = total / count
		reach = filled
		if empty == 0:
			break
	# Smooth it, never letting a direction sink below the head it covers.
	var floor_reach := reach.duplicate()
	for pass_index in 8:
		var smoothed := reach.duplicate()
		for cell in reach.size():
			var total := reach[cell] * 2.0
			var count := 2.0
			for n in _neighbours(cell, rings, segments, 2):
				total += reach[n]
				count += 1.0
			smoothed[cell] = maxf(total / count, floor_reach[cell])
		reach = smoothed
	var crown := 0.0
	for segment in segments:
		crown = maxf(crown, reach[segment])

	var points := PackedVector3Array()
	points.resize(rings * (segments + 1))
	for ring in rings:
		var theta := float(ring) / HELMET_RINGS * max_theta
		for segment in segments + 1:
			var phi := float(segment) / segments * TAU
			var r := (crown if ring == 0 else reach[ring * segments + segment % segments]) + HELMET_MARGIN
			# The visor sits a little in from the shell, so the shell frames it.
			var theta_deg := rad_to_deg(theta)
			var phi_deg := absf(wrapf(rad_to_deg(phi), -180.0, 180.0))
			if _visor_part(theta_deg, phi_deg):
				r -= VISOR_INSET
			elif theta_deg > CREST_START and theta_deg < CREST_END and absf(theta_deg * sin(phi)) < CREST_HALF_WIDTH * 0.9:
				r += CREST_HEIGHT
			points[ring * (segments + 1) + segment] = SKULL + Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi)) * r
	var tools := {}
	for part: String in ["plate", "visor", "trim"]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(0)
		tools[part] = tool
	for ring in HELMET_RINGS:
		var theta := rad_to_deg((ring + 0.5) / HELMET_RINGS * max_theta)
		for segment in segments:
			var phi := absf(wrapf(rad_to_deg((segment + 0.5) / segments * TAU), -180.0, 180.0))
			var part := "plate"
			if _visor_part(theta, phi):
				part = "visor"
			elif theta > VISOR_BOTTOM + 4.0 and phi < 32.0:
				part = "trim"  # The jaw guard's breathing grille.
			elif theta > HELMET_REACH - 6.0:
				part = "trim"  # Rubber seal round the bottom.
			elif theta > CREST_START and theta < CREST_END and absf(theta * sin(deg_to_rad((segment + 0.5) / segments * 360.0))) < CREST_HALF_WIDTH:
				part = "trim"  # The crest.
			var a := ring * (segments + 1) + segment
			var b := a + 1
			var c := a + segments + 1
			var d := c + 1
			var tool: SurfaceTool = tools[part]
			for index: int in [a, b, c, b, d, c]:
				# UV: x round the head (0.5 dead ahead), y down from the crown.
				var corner_ring := index / (segments + 1)
				var corner_segment := index % (segments + 1)
				tool.set_uv(Vector2(wrapf(float(corner_segment) / segments, -0.5, 0.5) + 0.5, float(corner_ring) / HELMET_RINGS * HELMET_REACH / 180.0))
				tool.add_vertex(points[index])
	var mesh := ArrayMesh.new()
	for part: String in tools:
		var tool: SurfaceTool = tools[part]
		tool.index()
		tool.generate_normals()
		var surface := tool.commit_to_arrays()
		if (surface[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
			continue
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _visor_material() if part == "visor" else _material(part))
	# Where fittings go on the shell: name -> [point, outward direction].
	var anchors := {}
	for fitting: String in HELMET_FITTINGS:
		var at: Vector2 = HELMET_FITTINGS[fitting]
		var theta := deg_to_rad(at.x)
		var phi := deg_to_rad(at.y)
		var cell := _cell(theta / max_theta * HELMET_RINGS, phi / TAU * segments, segments)
		var dir := Vector3(sin(theta) * sin(phi), cos(theta), sin(theta) * cos(phi))
		anchors[fitting] = [SKULL + dir * (reach[cell] + HELMET_MARGIN), dir]
	return {"mesh": mesh, "anchors": anchors}


static func _visor_part(theta: float, phi: float) -> bool:
	return theta > VISOR_TOP and theta < VISOR_BOTTOM and phi < VISOR_WIDTH


## The visor glass: smoked and mirror-glossy, with a warm sight strip lit
## behind it and a bright point sweeping slowly side to side along it, faint
## display lines in the glass, and a rim of reflected light at a glance.
static func _visor_material() -> Material:
	var key := _livery + ":visor_shader"
	if _materials.has(key):
		return _materials[key]
	var shader := Shader.new()
	shader.code = VISOR_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("sight", LIVERIES[_livery]["sight"])
	material.set_shader_parameter("slit_top", SLIT_TOP / 180.0)
	material.set_shader_parameter("slit_bottom", SLIT_BOTTOM / 180.0)
	material.set_shader_parameter("slit_half_width", SLIT_WIDTH / 360.0)
	_materials[key] = material
	return material


## Grid cell for a (ring, segment) position, rounded; segments wrap round.
static func _cell(ring: float, segment: float, segments: int) -> int:
	return clampi(roundi(ring), 0, HELMET_RINGS) * segments + posmod(roundi(segment), segments)


## Cells next to `cell`: up and down a ring, and `reach` segments either way.
static func _neighbours(cell: int, rings: int, segments: int, reach: int) -> PackedInt32Array:
	var ring := cell / segments
	var segment := cell % segments
	var out := PackedInt32Array()
	if ring > 0:
		out.append(cell - segments)
	if ring < rings - 1:
		out.append(cell + segments)
	for step in range(1, reach + 1):
		out.append(ring * segments + posmod(segment + step, segments))
		out.append(ring * segments + posmod(segment - step, segments))
	return out


## A heavy buckle with the badge on it, and an iron apron hung below.
static func _belt() -> Array:
	var root := Node3D.new()
	root.name = "Belt"
	root.position = Vector3(0.0, 0.975, 0.165)
	root.rotation_degrees.x = 4.0
	var batch := MeshBatch.new()
	var iron := _material("plate")
	for i in 3:
		var drop := -0.075 - i * 0.082
		batch.bevel_box(iron, Vector3(0.215 - i * 0.03, 0.094, 0.022), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, drop, 0.004 - i * 0.004)), 0.008, false)
		batch.box(DagboreEmblem.dark_bronze(), Vector3(0.205 - i * 0.03, 0.007, 0.026), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.0, drop - 0.042, 0.0 - i * 0.004)), false)
	batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(0.15, 0.1, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.01)), 0.01, false)
	batch.build(root, "Plates")
	DagboreEmblem.relief(root, Vector3(0.0, 0.0, 0.03), 0.048)
	return [root]


## The bull's horns, sprouting from the sides of the helmet.
static func _horns() -> Node3D:
	var root := Node3D.new()
	root.name = "Horns"
	var batch := MeshBatch.new()
	var place := Transform3D(Basis.from_scale(Vector3.ONE * HORN_SIZE), SKULL + HORNS_AT)
	for facet: Array in DagboreEmblem.facets():
		if facet[3] == "horn":
			batch.triangle(DagboreEmblem.horn_bronze(), facet[0], facet[1], facet[2], place)
	batch.build(root, "Horn")
	return root


## What makes a Drax helmet the company's badge: two fins swept up off the
## brow, a grille, and a filter either side of it.
static func _respirator() -> Node3D:
	var root := Node3D.new()
	root.name = "Respirator"
	var batch := MeshBatch.new()
	var plate := _material("plate")
	var dark := _material("dark")
	var lamp := _glow(LIVERIES["drax"]["sight"], 2.4)
	var fin := PackedVector2Array([Vector2(-0.06, -0.05), Vector2(0.055, -0.045), Vector2(0.03, 0.0), Vector2(-0.01, 0.045), Vector2(-0.075, 0.105), Vector2(-0.085, 0.03)])
	for s: float in [-1.0, 1.0]:
		# Its profile stands fore and aft; it leans out.
		var stand := Basis(Vector3.BACK, -s * 0.5) * Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT)
		batch.prism(plate, fin, 0.016, Transform3D(stand, SKULL + Vector3(s * 0.108, 0.045, 0.03)), false)
		var out := Vector3(s * 0.62, -0.3, 0.72).normalized()
		var side := out.cross(Vector3.UP).normalized()
		var can := Basis(side, out, side.cross(out))
		var at := SKULL + Vector3(s * 0.062, -0.125, 0.112)
		batch.cylinder(dark, 0.034, 0.05, Transform3D(can, at), true, false, 16)
		batch.cylinder(plate, 0.037, 0.014, Transform3D(can, at + out * 0.018), true, false, 16)
		batch.cylinder(lamp, 0.014, 0.006, Transform3D(can, at + out * 0.027), true, false, 12)
	batch.bevel_box(dark, Vector3(0.082, 0.1, 0.06), Transform3D(Basis(Vector3.RIGHT, 0.18), SKULL + Vector3(0.0, -0.125, 0.115)), 0.014, false)
	for k in 3:
		batch.box_at(plate, Vector3(0.011, 0.07, 0.012), SKULL + Vector3((k - 1) * 0.022, -0.125, 0.15), false)
	batch.build(root, "Parts", false)
	return root


# --- Materials and parts -----------------------------------------------------

## A material of a company's armour, for something that goes with it (a shield).
static func part(kind: String, livery: String) -> StandardMaterial3D:
	_livery = livery
	var material := _material(kind)
	_livery = "wesland"
	return material


## Shared materials by name: plate, dark, trim, visor, slit.
static func _material(kind: String) -> StandardMaterial3D:
	var key := _livery + ":" + kind
	if _materials.has(key):
		return _materials[key]
	var paint: Color = LIVERIES[_livery]["plate"]
	var material := StandardMaterial3D.new()
	if kind.begins_with("decal:"):
		material.albedo_texture = load(DECAL_DIR + kind.get_slice(":", 1))
		material.texture_repeat = false
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
		material.roughness = 0.8
		material.render_priority = 1
	match kind:
		"plate", "dark":
			# Painted plate, grimy: a stained concrete scan tinted orange.
			material.albedo_color = paint if kind == "plate" else paint.darkened(0.3)
			material.albedo_texture = load(GRIME)
			material.uv1_triplanar = true
			material.uv1_scale = Vector3.ONE * 1.5
			# Sheen varies with the same scan's roughness, so it isn't plastic.
			material.roughness_texture = load(GRIME_ARM)
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			material.roughness = 0.85
			material.metallic = 0.15
			# Chips and grime (see _wear).
			material.vertex_color_use_as_albedo = true
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		"edge":
			# The plate's thickness: paint worn off the edge to dark steel.
			material.albedo_color = LIVERIES[_livery]["edge"]
			material.metallic = 0.7
			material.roughness = 0.45
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		"trim":
			material.albedo_color = TRIM
			material.roughness = 0.8
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[key] = material
	return material


static func _metal(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.8
	material.roughness = 0.35
	return material


static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


## Stands `part` on the helmet at an anchor ([point, outward]), `lift`
## metres out, its Y axis pointing out and its Z axis as near forward as
## the surface allows. Keeps the part's own offset, in that frame.
static func _on_helmet(part: Node3D, anchor: Array, lift: float) -> Node3D:
	var out: Vector3 = anchor[1]
	var forward := Vector3.BACK - out * out.z
	if forward.length_squared() < 0.01:
		forward = Vector3.UP - out * out.y
	forward = forward.normalized()
	var basis := Basis(out.cross(forward), out, forward)
	part.transform = Transform3D(basis, (anchor[0] as Vector3) + out * lift) * part.transform
	return part


## Fixes `parts`, placed in rest-pose space, to a bone (like NpcGear.attach).
static func _fix(skeleton: Skeleton3D, bone_name: String, parts: Array) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "Armour" + bone_name.to_pascal_case()
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.transform = skeleton.get_bone_global_rest(bone).affine_inverse()
	attachment.add_child(holder)
	for part: Node3D in parts:
		holder.add_child(part)


static func _mesh(mesh: Mesh, pos: Vector3, rotation_deg: Vector3, material: Material = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	instance.rotation_degrees = rotation_deg
	return instance


static func _box(material: Material, size: Vector3, pos: Vector3, rotation_deg: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _mesh(box, pos, rotation_deg, material)


static func _cylinder(material: Material, top: float, bottom: float, height: float, pos: Vector3, rotation_deg: Vector3) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	cylinder.radial_segments = 16
	cylinder.rings = 1
	return _mesh(cylinder, pos, rotation_deg, material)

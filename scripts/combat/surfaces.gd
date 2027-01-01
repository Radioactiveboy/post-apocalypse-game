class_name Surfaces
extends RefCounted
## What something in the world is made of, for what a round does when it gets
## there: of() says which of KINDS a ray hit.
##
## Nobody has to say. Whatever builds something solid leaves the material on
## its collision shape (STUFF: MeshBatch, Scenery and GrimeKit do), and what
## that is comes from its picture's file name, or how shiny it is. To say
## outright (a picture made in code has no name), put one of KINDS on the
## material or the body: `body.set_meta(Surfaces.IS, "glass")`.

const CONCRETE := "concrete"
## Plate, girders and machines.
const METAL := "metal"
## Thin metal with nothing behind it: shutters, drums, ducts.
const SHEET := "sheet"
const WOOD := "wood"
const GLASS := "glass"
## Sandbags, cloth, rubber, cardboard, rubbish.
const SOFT := "soft"
const KINDS: Array[String] = [CONCRETE, METAL, SHEET, WOOD, GLASS, SOFT]

## Meta on a CollisionShape3D: the Material it's the shape of.
const STUFF := &"stuff"
## Meta on a body: one of KINDS. Also kept on a Material once it's known.
const IS := &"surface"

## Words in a file's or a node's name -> what it is. The first that fits.
const WORDS := [
	[SOFT, ["sandbag", "sack", "cloth", "fabric", "canvas", "carpet", "rug", "tatami", "cushion", "leather", "trashbag", "rubbish", "cardboard", "tyre", "sofa", "mattress", "rubber", "punchbag", "bedding", "basket"]],
	[SHEET, ["shutter", "container", "corrugated", "barrel", "drum", "trash_can", "can_rusted", "duct", "vent", "aircon", "locker", "utility_box", "fridge", "jerrycan"]],
	[GLASS, ["glass", "window", "mirror", "television"]],
	[WOOD, ["wood", "plank", "timber", "crate", "cabinet", "chinese_tea", "schoolchair", "chalkboard", "plastic"]],
	[METAL, ["metal", "steel", "iron", "rust", "grate", "plate", "chrome", "pipe", "railing", "girder", "generator", "rack", "propane", "tool_", "shelves"]],
	[CONCRETE, ["concrete", "brick", "stone", "rock", "plaster", "tile", "marble", "ground"]],
]
## Something plain and no bigger than this (m) is furniture; any bigger, it's
## the building.
const FURNITURE := 2.4


## What `hit` (from intersect_ray) landed on.
static func of(hit: Dictionary) -> String:
	var body := hit.get("collider") as CollisionObject3D
	if body == null:
		return CONCRETE
	if body.has_meta(IS):
		return body.get_meta(IS)
	var shape := _shape_of(body, hit.get("shape", -1))
	var stuff: Material = null
	if shape and shape.has_meta(STUFF):
		stuff = shape.get_meta(STUFF) as Material
	if stuff == null:
		stuff = _drawn_at(body, hit["position"])
	var kind := of_material(stuff)
	if kind == "":
		kind = of_name(body.name)
	if kind == "":
		kind = WOOD if stuff and shape and _across(shape.shape) < FURNITURE else CONCRETE
	return kind


## One of KINDS, or "" if there's no telling.
static func of_material(material: Material) -> String:
	if material == null:
		return ""
	if not material.has_meta(IS):
		material.set_meta(IS, _look_at(material))
	return material.get_meta(IS)


static func of_name(name: String) -> String:
	var lower := name.to_lower()
	for entry: Array in WORDS:
		for word: String in entry[1]:
			if lower.contains(word):
				return entry[0]
	return ""


static func _look_at(material: Material) -> String:
	var shaded := material as ShaderMaterial
	if shaded:
		var code := shaded.shader.code if shaded.shader else ""
		# The gym's floors (GymFinish.laid()); the rest are walls and floors.
		return WOOD if code.contains("#define BOARDS") else SOFT if code.contains("#define CANVAS") else CONCRETE
	var plain := material as BaseMaterial3D
	if plain == null:
		return ""
	if plain.albedo_texture and plain.albedo_texture.resource_path != "":
		var named := of_name(plain.albedo_texture.resource_path.get_file())
		if named != "":
			return named
	if plain.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or plain.emission_enabled:
		return GLASS
	if plain.metallic >= 0.5:
		return METAL
	if plain.metallic >= 0.25:
		return SHEET
	return SOFT if plain.roughness >= 0.99 else ""


static func _shape_of(body: CollisionObject3D, index: int) -> CollisionShape3D:
	if index < 0:
		return null
	return body.shape_owner_get_owner(body.shape_find_owner(index)) as CollisionShape3D


static func _across(shape: Shape3D) -> float:
	var size := shape.get_debug_mesh().get_aabb().size if not shape is BoxShape3D else (shape as BoxShape3D).size
	return maxf(size.x, maxf(size.y, size.z))


## The material of the smallest thing drawn round `at`, on the body or beside it.
static func _drawn_at(body: CollisionObject3D, at: Vector3) -> Material:
	var near: Array[Node] = body.find_children("*", "MeshInstance3D", true, false)
	if near.is_empty() and body.get_parent():
		near = body.get_parent().get_children()
	var best: Material = null
	var smallest := INF
	for node in near:
		var drawn := node as MeshInstance3D
		if drawn == null or drawn.mesh == null or drawn.mesh.get_surface_count() == 0:
			continue
		var box := drawn.get_aabb().grow(0.06)
		if box.get_volume() < smallest and box.has_point(drawn.global_transform.affine_inverse() * at):
			smallest = box.get_volume()
			best = drawn.get_active_material(0)
	return best

class_name Tailoring
extends RefCounted
## What a needle can do for clothes: Orie Kasuga's work (KasugaTailor,
## TailorWindow). A garment that's been worked on is an item of its own, whose
## id says what was done to it: "quilted_jacket+plated+pockets+indigo". Those
## are added to Items.DEFS when they're made (make()), so everything that takes
## an item id takes them too, and saved as a list of ids (save_state()).

## Work -> what it does. It protects whatever the garment covers just as well
## (Armour); "weight" and the rest are for a jacket, less on trousers and
## gloves (SHARE).
const WORKS := {
	"lined": {"name": "Quilt a lining", "short": "lined", "kin": 12, "scrap": 0, "protect": {"blunt": 0.12, "bite": 0.12}, "weight": 0.4, "says": "Three layers, stitched in diamonds. Softens a fist, and gives teeth something to get lost in."},
	"plated": {"name": "Sew in plates", "short": "plated", "kin": 18, "scrap": 3, "protect": {"blade": 0.16, "blunt": 0.08, "bullet": 0.1}, "weight": 1.4, "bulk": 0.04, "says": "Your scrap, cut to cards and stitched between the layers. Turns a blade. Slows a bullet."},
	"pockets": {"name": "Add pockets", "short": "pockets", "kin": 15, "scrap": 0, "weight": 0.2, "carry": 4.0, "says": "Bellows pockets, double-sewn. You carry more, and it hangs off your shoulders and not your hands."},
}
## Dye -> its name, the colour of the swatch, and what a garment's own
## colours are multiplied by.
const DYES := {
	"indigo": {"name": "Indigo", "color": Color(0.16, 0.25, 0.47)},
	"madder": {"name": "Madder red", "color": Color(0.52, 0.13, 0.1)},
	"persimmon": {"name": "Persimmon", "color": Color(0.58, 0.31, 0.13)},
	"moss": {"name": "Moss", "color": Color(0.27, 0.35, 0.17)},
	"ink": {"name": "Ink", "color": Color(0.1, 0.1, 0.12)},
	"bone": {"name": "Bone", "color": Color(0.74, 0.69, 0.57)},
}
const DYE_KIN := 5
## How much of a jacket each is: of the cloth, the plate, the pockets and
## the price.
const SHARE := {"torso": 1.0, "legs": 0.7, "hands": 0.4}
## What she can do to what. Anything not here, she won't touch.
const GARMENTS := {
	"stained_sweater": ["lined", "plated", "pockets", "dye"],
	"sashiko_coat": ["lined", "plated", "pockets", "dye"],
	"quilted_jacket": ["plated", "pockets", "dye"],
	"patched_trousers": ["lined", "plated", "pockets", "dye"],
	"plated_trousers": ["lined", "pockets", "dye"],
	"knuckle_wraps": ["lined", "dye"],
	"work_gloves": ["lined", "plated", "dye"],
	"padded_vest": ["pockets"],
	"plate_vest": ["pockets"],
}
const MARK := "+"
const ICON_SIZE := 128


## The garment under the work: "quilted_jacket" for "quilted_jacket+plated".
static func base(id: String) -> String:
	return id.get_slice(MARK, 0)


## True for a garment that's been worked on.
static func is_made(id: String) -> bool:
	return id.contains(MARK)


static func can_work(id: String) -> bool:
	return GARMENTS.has(base(id))


## Whether she'd do `work` ("dye" too) to this garment, done already or not.
static func takes(id: String, work: String) -> bool:
	return work in (GARMENTS.get(base(id), []) as Array)


static func has_work(id: String, work: String) -> bool:
	return work in id.split(MARK).slice(1)


## The dye it's in, or "".
static func dye_of(id: String) -> String:
	for part in id.split(MARK).slice(1):
		if DYES.has(part):
			return part
	return ""


## The id of this garment with `works` and `dye` ("" for as it was) on it, on
## top of what it has. Only a name: make() makes it an item.
static func id_with(id: String, works: Array, dye: String = "") -> String:
	var result := base(id)
	for work: String in WORKS:
		if has_work(id, work) or (work in works and takes(id, work)):
			result += MARK + work
	var colour := dye if DYES.has(dye) and takes(id, "dye") else dye_of(id)
	return result + MARK + colour if colour != "" else result


## What it costs to get from one to the other: {"kin": int, "scrap": int}.
static func price(from: String, to: String, scale: float = 1.0) -> Dictionary:
	var kin := 0.0
	var scrap := 0.0
	var share := _share(from)
	for work: String in WORKS:
		if has_work(to, work) and not has_work(from, work):
			kin += float(WORKS[work]["kin"]) * share
			scrap += float(WORKS[work]["scrap"]) * share
	if dye_of(to) != dye_of(from):
		kin += DYE_KIN
	return {"kin": ceili(kin * scale - 0.001), "scrap": roundi(scrap)}


## How much more its wearer can carry, in kg.
static func carry(id: String) -> float:
	return float(definition(id).get("carry", 0.0))


## An item's entry, as Items.DEFS has it or would once it's made.
static func definition(id: String) -> Dictionary:
	if Items.DEFS.has(id) or not is_made(id):
		return Items.DEFS.get(id, {})
	var def: Dictionary = (Items.DEFS.get(base(id), {}) as Dictionary).duplicate(true)
	if def.is_empty():
		return def
	var share := _share(id)
	var protect: Dictionary = def.get("protect", {})
	var words: PackedStringArray = []
	var worth := 0.0
	for work: String in WORKS:
		if not has_work(id, work):
			continue
		var does: Dictionary = WORKS[work]
		words.append(does["short"])
		for kind: String in does.get("protect", {}):
			protect[kind] = snappedf(float(protect.get(kind, 0.0)) + float(does["protect"][kind]), 0.01)
		def["weight"] = snappedf(float(def.get("weight", 0.0)) + float(does["weight"]) * share, 0.05)
		if does.has("bulk"):
			def["bulk"] = snappedf(float(def.get("bulk", 0.0)) + float(does["bulk"]) * share, 0.01)
		if does.has("carry"):
			def["carry"] = float(def.get("carry", 0.0)) + roundf(float(does["carry"]) * share)
		worth += float(does["kin"]) * share * 0.5
	if not protect.is_empty():
		def["protect"] = protect
	def["value"] = int(def.get("value", 0)) + floori(worth)
	var title: String = def["name"]
	var dye := dye_of(id)
	if dye != "":
		def["color"] = DYES[dye]["color"]
		title = "%s %s" % [DYES[dye]["name"], title[0].to_lower() + title.substr(1)]
	if not words.is_empty():
		title += " (%s)" % ", ".join(words)
	def["name"] = title
	return def


## Makes it an item, if it isn't one yet. False if there's no such garment.
static func make(id: String) -> bool:
	if Items.DEFS.has(id):
		return true
	if not is_made(id) or not GARMENTS.has(base(id)):
		return false
	# Only an id written the way id_with() writes it.
	if id_with(id, []) != id:
		return false
	Items.DEFS[id] = definition(id)
	if ItemIcons.icons.has(base(id)):
		ItemIcons.icons[id] = icon(id)
	return true


## The base garment's icon, dyed, with a mark in the corner for each work.
static func icon(id: String) -> Texture2D:
	var path := ItemIcons.ART_PATH % base(id)
	if not ResourceLoader.exists(path):
		return ItemIcons.icons.get(base(id))
	var image := (load(path) as Texture2D).get_image()
	if image == null:  # No picture to be had: no renderer.
		return load(path)
	image = image.duplicate() as Image
	if image.is_compressed():
		image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(ICON_SIZE, ICON_SIZE, Image.INTERPOLATE_LANCZOS)
	var dye := dye_of(id)
	if dye != "":
		_dye_image(image, DYES[dye]["color"])
	var at := Vector2i(6, ICON_SIZE - 30)
	for work: String in WORKS:
		if has_work(id, work):
			_mark(image, at, work)
			at.x += 28
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func save_state() -> Array:
	return Items.DEFS.keys().filter(is_made)


## Unmakes what the last run made, and makes what this one had.
static func load_state(state: Array) -> void:
	for id: String in save_state():
		Items.DEFS.erase(id)
		ItemIcons.icons.erase(id)
	for id: Variant in state:
		make(String(id))


static func _share(id: String) -> float:
	return SHARE.get(Items.equip_slot(base(id)), 1.0)


static func _dye_image(image: Image, color: Color) -> void:
	# Keep its own light and shade: how bright each point is next to the rest.
	var total := 0.0
	var count := 0
	for y in range(0, ICON_SIZE, 4):
		for x in range(0, ICON_SIZE, 4):
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.5:
				total += pixel.get_luminance()
				count += 1
	var middle := maxf(total / maxi(count, 1), 0.05)
	for y in ICON_SIZE:
		for x in ICON_SIZE:
			var pixel := image.get_pixel(x, y)
			if pixel.a > 0.0:
				var light := pixel.get_luminance() / middle * 0.85
				var dyed := color * light
				image.set_pixel(x, y, Color(minf(dyed.r, 1.0), minf(dyed.g, 1.0), minf(dyed.b, 1.0), pixel.a))


## A cloth tab, 24 px across: quilting, a riveted plate, or a buttoned pocket.
static func _mark(image: Image, at: Vector2i, work: String) -> void:
	var edge := Color(0.86, 0.8, 0.64)
	image.fill_rect(Rect2i(at, Vector2i(24, 24)), Color(0.07, 0.08, 0.12))
	for i in range(0, 24, 4):
		for spot: Vector2i in [Vector2i(i, 0), Vector2i(i, 22), Vector2i(0, i), Vector2i(22, i)]:
			image.fill_rect(Rect2i(at + spot, Vector2i(2, 2)), edge)
	match work:
		"lined":
			for i in range(5, 19):
				for y: int in [i, 23 - i]:
					image.fill_rect(Rect2i(at + Vector2i(i, y), Vector2i(2, 2)), Color(0.55, 0.7, 0.9))
		"plated":
			image.fill_rect(Rect2i(at + Vector2i(5, 5), Vector2i(14, 14)), Color(0.62, 0.62, 0.6))
			for spot: Vector2i in [Vector2i(6, 6), Vector2i(16, 6), Vector2i(6, 16), Vector2i(16, 16)]:
				image.fill_rect(Rect2i(at + spot, Vector2i(2, 2)), Color(0.15, 0.15, 0.15))
		"pockets":
			image.fill_rect(Rect2i(at + Vector2i(5, 5), Vector2i(14, 14)), Color(0.72, 0.52, 0.26))
			image.fill_rect(Rect2i(at + Vector2i(5, 10), Vector2i(14, 2)), Color(0.2, 0.13, 0.06))
			image.fill_rect(Rect2i(at + Vector2i(11, 11), Vector2i(3, 3)), Color(0.95, 0.9, 0.75))

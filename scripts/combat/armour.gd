class_name Armour
extends RefCounted
## What clothes do for you in a fight, and for anybody else. An item's
## "protect" (see Items) is the share of each kind of damage it takes off a blow
## that lands on it, by kind: {"blunt": 0.4, "bite": 0.05}. How good a piece is
## is all in those numbers (grade()). It only helps where it covers (COVERS, by
## the slot it's worn in, or its own "covers"): see HitZones. Whatever's worn
## over the same place adds up, to at most MAX. "bulk" is the price of the
## heavy things: how much more stamina sprinting and jumping take.
##
## Other people's comes from what can be stripped off them, and from PIECES of
## their look that can't.
##
## Which kind a blow is comes from whoever dealt it (kind_of()): an attacker
## can say with attack_kind() -> String, or else it's what's in their hand,
## and bare fists are blunt.

const BLUNT := "blunt"
const BLADE := "blade"
const BITE := "bite"
const BULLET := "bullet"
## In the order they're shown -> how a tooltip and the Equipment tab put it.
const KINDS := {
	BLUNT: "Blunt",
	BLADE: "Blades",
	BITE: "Bites",
	BULLET: "Bullets",
}
## However much you put on, this much of a blow is all it can stop.
const MAX := 0.7
## Somebody whose armour stops this much of your blow is seen to.
const SHOWS := 0.2
## What something worn in each slot covers (HitZones), unless it has "covers".
const COVERS := {
	"head": [HitZones.HEAD],
	"face": [HitZones.FACE, HitZones.JAW],
	"torso": [HitZones.CHEST, HitZones.BELLY, HitZones.BACK, HitZones.KIDNEYS],
	"hands": [HitZones.HAND],
	"legs": [HitZones.HIPS, HitZones.LEG],
	"feet": [HitZones.FOOT],
	"back": [HitZones.SHOULDER],
}
## The places the Equipment tab and tooltips name -> the zones in each. (The
## throat's nowhere: nothing covers that.)
const PLACES := {
	"Head": [HitZones.HEAD], "Face": [HitZones.FACE, HitZones.JAW],
	"Shoulders": [HitZones.SHOULDER], "Body": [HitZones.CHEST, HitZones.BELLY, HitZones.BACK, HitZones.KIDNEYS],
	"Arms": [HitZones.ARM], "Hands": [HitZones.HAND], "Legs": [HitZones.HIPS, HitZones.LEG], "Feet": [HitZones.FOOT],
}
## Wardrobe pieces and gear in people's looks (NpcLook) that are armour, and
## no item you can take: what they stop, and where.
const PIECES := {
	"culturalibre_motorcycle_helmet": {"protect": {BLUNT: 0.4, BLADE: 0.35, BITE: 0.5, BULLET: 0.1}, "covers": [HitZones.HEAD]},
	"scrap_helm": {"protect": {BLUNT: 0.35, BLADE: 0.5, BITE: 0.5, BULLET: 0.25}, "covers": [HitZones.HEAD, HitZones.FACE]},
	"strap_helmet": {"protect": {BLUNT: 0.35, BLADE: 0.45, BITE: 0.5, BULLET: 0.2}, "covers": [HitZones.HEAD]},
	"pot_helmet": {"protect": {BLUNT: 0.3, BLADE: 0.4, BITE: 0.5, BULLET: 0.15}, "covers": [HitZones.HEAD]},
	"headguard": {"protect": {BLUNT: 0.35, BLADE: 0.1, BITE: 0.2}, "covers": [HitZones.HEAD, HitZones.JAW]},
	"pauldron": {"protect": {BLUNT: 0.35, BLADE: 0.45, BITE: 0.4, BULLET: 0.2}, "covers": [HitZones.SHOULDER]},
	# The Boyz' (MechanicatorGear). A mask that's pushed up is only a hat.
	"weld_mask": {"protect": {BLUNT: 0.2, BLADE: 0.4, BITE: 0.5, BULLET: 0.1}, "covers": [HitZones.FACE, HitZones.JAW]},
	"weld_plate": {"protect": {BLUNT: 0.35, BLADE: 0.55, BITE: 0.6, BULLET: 0.3}, "covers": [HitZones.FACE, HitZones.JAW]},
	"cog_pad": {"protect": {BLUNT: 0.35, BLADE: 0.5, BITE: 0.5, BULLET: 0.25}, "covers": [HitZones.SHOULDER]},
	# And what some of them have bolted on. One arm's worth is half an arm's worth.
	"chest_sign": {"protect": {BLUNT: 0.25, BLADE: 0.45, BITE: 0.4, BULLET: 0.25}, "covers": [HitZones.CHEST]},
	"chest_boiler": {"protect": {BLUNT: 0.4, BLADE: 0.55, BITE: 0.5, BULLET: 0.4}, "covers": [HitZones.CHEST]},
	"chest_grate": {"protect": {BLUNT: 0.35, BLADE: 0.4, BITE: 0.45, BULLET: 0.2}, "covers": [HitZones.CHEST]},
	"arm_pipe_l": {"protect": {BLUNT: 0.1, BLADE: 0.15, BITE: 0.15, BULLET: 0.075}, "covers": [HitZones.ARM]},
	"arm_pipe_r": {"protect": {BLUNT: 0.1, BLADE: 0.15, BITE: 0.15, BULLET: 0.075}, "covers": [HitZones.ARM]},
	"arm_rebar_l": {"protect": {BLUNT: 0.1, BLADE: 0.125, BITE: 0.125, BULLET: 0.05}, "covers": [HitZones.ARM]},
	"arm_rebar_r": {"protect": {BLUNT: 0.1, BLADE: 0.125, BITE: 0.125, BULLET: 0.05}, "covers": [HitZones.ARM]},
	"arm_plate_l": {"protect": {BLUNT: 0.075, BLADE: 0.15, BITE: 0.15, BULLET: 0.075}, "covers": [HitZones.ARM]},
	"arm_plate_r": {"protect": {BLUNT: 0.075, BLADE: 0.15, BITE: 0.15, BULLET: 0.075}, "covers": [HitZones.ARM]},
	"shin_plate_l": {"protect": {BLUNT: 0.1, BLADE: 0.125, BITE: 0.15, BULLET: 0.06}, "covers": [HitZones.LEG]},
	"shin_plate_r": {"protect": {BLUNT: 0.1, BLADE: 0.125, BITE: 0.15, BULLET: 0.06}, "covers": [HitZones.LEG]},
	"shin_tread_l": {"protect": {BLUNT: 0.125, BLADE: 0.1, BITE: 0.15, BULLET: 0.04}, "covers": [HitZones.LEG]},
	"shin_tread_r": {"protect": {BLUNT: 0.125, BLADE: 0.1, BITE: 0.15, BULLET: 0.04}, "covers": [HitZones.LEG]},
	"pad_tread": {"protect": {BLUNT: 0.35, BLADE: 0.3, BITE: 0.35, BULLET: 0.12}, "covers": [HitZones.SHOULDER]},
	# Jakob's, which stops most things. Not the throat, and not much in the back.
	"jakob_helm": {"protect": {BLUNT: 0.5, BLADE: 0.7, BITE: 0.7, BULLET: 0.6}, "covers": [HitZones.HEAD, HitZones.FACE, HitZones.JAW]},
	"jakob_pads": {"protect": {BLUNT: 0.55, BLADE: 0.7, BITE: 0.7, BULLET: 0.65}, "covers": [HitZones.SHOULDER]},
	"jakob_plate": {"protect": {BLUNT: 0.45, BLADE: 0.6, BITE: 0.65, BULLET: 0.5}, "covers": [HitZones.CHEST, HitZones.BELLY, HitZones.ARM, HitZones.HIPS, HitZones.LEG]},
	"jakob_pack": {"protect": {BLUNT: 0.2, BLADE: 0.3, BITE: 0.4, BULLET: 0.15}, "covers": [HitZones.BACK, HitZones.KIDNEYS]},
	"jakob_limbs": {"protect": {BLUNT: 0.25, BLADE: 0.3, BITE: 0.35, BULLET: 0.25}, "covers": [HitZones.ARM, HitZones.HIPS, HitZones.LEG]},
	"weight_belt": {"protect": {BLUNT: 0.25, BLADE: 0.3, BITE: 0.3, BULLET: 0.05}, "covers": [HitZones.BELLY, HitZones.KIDNEYS]},
}
## Of those and the items, what gives: a blow that one of them stops lands with
## a slap and not a clang.
const SOFT: Array[String] = [
	"padded_vest", "quilted_jacket", "dagbore_jacket", "foreman_coat", "sashiko_coat", "stained_sweater", "knuckle_wraps", "work_gloves",
	"foundry_gauntlets", "patched_trousers", "dagbore_trousers", "hobnail_boots", "pit_boots",
	"headguard", "pad_tread", "shin_tread_l", "shin_tread_r", "weight_belt",
]
## How good a piece is, by what it takes off the kinds of blow on average:
## each of these is up to the number after it.
const GRADES := {"Flimsy": 0.12, "Rough": 0.22, "Decent": 0.32, "Good": 0.42, "First rate": 1.0}


## The share of `kind` damage one item takes off.
static func of_item(id: String, kind: String) -> float:
	return float((Items.DEFS.get(id, {}).get("protect", {}) as Dictionary).get(kind, 0.0))


static func bulk_of_item(id: String) -> float:
	return float(Items.DEFS.get(id, {}).get("bulk", 0.0))


## The zones an item covers when it's worn.
static func covers(id: String) -> Array:
	var def: Dictionary = Items.DEFS.get(id, {})
	return def.get("covers", COVERS.get(def.get("equip", ""), []))


## The share of `kind` damage everything worn over `zone` takes off, 0 to MAX.
static func at(equipment: Equipment, zone: String, kind: String) -> float:
	var sum := 0.0
	for slot: String in Equipment.SLOTS:
		var id := equipment.get_item(slot)
		if id != "" and zone in covers(id):
			sum += of_item(id, kind)
	return minf(sum, MAX)


## The same for one of the people in the block, with what they've on.
static func of_person(who: Node, zone: String, kind: String) -> float:
	var body := who.get("_body") as Corpse
	var share := at(body.equipment, zone, kind) if body else 0.0
	var look: Variant = who.get("look")
	if look is Dictionary:
		var pieces: Array = (look as Dictionary).get("outfit", []).duplicate()
		for gear: Array in (look as Dictionary).get("gear", []):
			pieces.append(gear[0])
		for piece: String in pieces:
			if PIECES.has(piece) and zone in PIECES[piece]["covers"]:
				# It may be the same thing as they can be stripped of.
				share = maxf(share, float(PIECES[piece]["protect"].get(kind, 0.0)))
	return share


## Whether the best of what they've on over `zone` is padding (SOFT), not plate.
static func is_soft(who: Node, zone: String) -> bool:
	var worn := who.get("equipment") as Equipment
	var body := who.get("_body") as Corpse
	if worn == null and body:
		worn = body.equipment
	var best := ""
	var most := 0.0
	if worn:
		for slot: String in Equipment.SLOTS:
			var id := worn.get_item(slot)
			if id != "" and zone in covers(id) and of_item(id, BLADE) > most:
				most = of_item(id, BLADE)
				best = id
	var look: Variant = who.get("look")
	if look is Dictionary:
		var pieces: Array = (look as Dictionary).get("outfit", []).duplicate()
		for gear: Array in (look as Dictionary).get("gear", []):
			pieces.append(gear[0])
		for piece: String in pieces:
			if PIECES.has(piece) and zone in PIECES[piece]["covers"] and float(PIECES[piece]["protect"].get(BLADE, 0.0)) > most:
				most = float(PIECES[piece]["protect"][BLADE])
				best = piece
	return best in SOFT


## Scale on the stamina that sprinting and jumping take; 1 with nothing heavy on.
static func stamina_scale(equipment: Equipment) -> float:
	var sum := 1.0
	for slot: String in Equipment.SLOTS:
		sum += bulk_of_item(equipment.get_item(slot))
	return sum


## What's left of a blow from `attacker` (null for none) to `zone` once clothes
## have had their share, as a scale on the damage. A blow from nowhere in
## particular ("") meets the middle of you.
static func let_through(equipment: Equipment, attacker: Node, zone: String) -> float:
	return 1.0 - at(equipment, zone if zone != "" else HitZones.CHEST, kind_of(attacker))


## The kind of damage `attacker` does.
static func kind_of(attacker: Node) -> String:
	if attacker == null:
		return BLUNT
	if attacker.has_method("attack_kind"):
		return attacker.call("attack_kind")
	var gun := attacker.get("gun") as Gun
	if gun and gun.gun != "":
		return BULLET
	var fists := attacker.get_node_or_null("Fists") as Fists
	return Weapons.kind(fists.weapon) if fists else BLUNT


## One of GRADES, or "" for an item that's no protection.
static func grade(id: String) -> String:
	var sum := 0.0
	for kind: String in KINDS:
		sum += of_item(id, kind)
	if sum <= 0.0:
		return ""
	for name: String in GRADES:
		if sum / KINDS.size() <= float(GRADES[name]):
			return name
	return ""


## "body, shoulders and arms", for a tooltip.
static func describe_cover(id: String) -> String:
	var zones := covers(id)
	var names: PackedStringArray = []
	for place: String in PLACES:
		if (PLACES[place] as Array).any(func(zone: String) -> bool: return zone in zones):
			names.append(place.to_lower())
	if names.size() < 2:
		return "".join(names)
	return "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]


## "Blunt 10%, bites 5%" for a tooltip; "" for an item that's no protection.
static func describe(id: String) -> String:
	var parts: PackedStringArray = []
	for kind: String in KINDS:
		var share := of_item(id, kind)
		if share > 0.0:
			var label: String = KINDS[kind]
			parts.append("%s %d%%" % [label if parts.is_empty() else label.to_lower(), roundi(share * 100.0)])
	return ", ".join(parts)

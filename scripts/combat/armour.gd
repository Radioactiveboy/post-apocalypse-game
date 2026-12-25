class_name Armour
extends RefCounted
## What clothes do for you in a fight. An item's "protect" (see Items) is the
## share of each kind of damage it takes off, by kind:
## {"blunt": 0.1, "bite": 0.05}. Everything worn adds up, to at most MAX. "bulk"
## is the price of the heavy things: how much more stamina sprinting and
## jumping take.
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


## The share of `kind` damage one item takes off.
static func of_item(id: String, kind: String) -> float:
	return float((Items.DEFS.get(id, {}).get("protect", {}) as Dictionary).get(kind, 0.0))


static func bulk_of_item(id: String) -> float:
	return float(Items.DEFS.get(id, {}).get("bulk", 0.0))


## The share of `kind` damage everything worn takes off, 0 to MAX.
static func total(equipment: Equipment, kind: String) -> float:
	var sum := 0.0
	for slot: String in Equipment.SLOTS:
		sum += of_item(equipment.get_item(slot), kind)
	return minf(sum, MAX)


## Scale on the stamina that sprinting and jumping take; 1 with nothing heavy on.
static func stamina_scale(equipment: Equipment) -> float:
	var sum := 1.0
	for slot: String in Equipment.SLOTS:
		sum += bulk_of_item(equipment.get_item(slot))
	return sum


## What's left of a blow from `attacker` (null for none) once clothes have
## had their share, as a scale on the damage.
static func let_through(equipment: Equipment, attacker: Node) -> float:
	return 1.0 - total(equipment, kind_of(attacker))


## The kind of damage `attacker` does.
static func kind_of(attacker: Node) -> String:
	if attacker == null:
		return BLUNT
	if attacker.has_method("attack_kind"):
		return attacker.call("attack_kind")
	var fists := attacker.get_node_or_null("Fists") as Fists
	return Weapons.kind(fists.weapon) if fists else BLUNT


## "Blunt 10%, bites 5%" for a tooltip; "" for an item that's no protection.
static func describe(id: String) -> String:
	var parts: PackedStringArray = []
	for kind: String in KINDS:
		var share := of_item(id, kind)
		if share > 0.0:
			var label: String = KINDS[kind]
			parts.append("%s %d%%" % [label if parts.is_empty() else label.to_lower(), roundi(share * 100.0)])
	return ", ".join(parts)

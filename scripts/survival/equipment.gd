class_name Equipment
extends RefCounted
## What the player is wearing: one item per body slot. Worn items don't count
## towards the backpack's weight limit; pockets and packs raise it ("carry").

signal changed

## Slot id -> label, in the order they show on the equipment tab.
const SLOTS := {
	"head": "Head",
	"face": "Face",
	"torso": "Torso",
	"hands": "Hands",
	"legs": "Legs",
	"feet": "Feet",
	"back": "Back",
	"weapon": "Weapon",
}

## The backpack of whoever wears this, which pockets make room in. Null for
## the dead and dressed-up.
var pack: Inventory:
	set(value):
		pack = value
		_set_room()

var _worn := {}  # slot id -> item id


static func slot_name(slot: String) -> String:
	return SLOTS.get(slot, slot.capitalize())


func get_item(slot: String) -> String:
	return _worn.get(slot, "")


## Wears the item from a backpack slot. Whatever was in that body slot goes
## back into the same backpack slot. Returns false if it can't be worn there.
func equip_from(inventory: Inventory, index: int, slot: String = "") -> bool:
	var stack := inventory.get_slot(index)
	if stack.is_empty():
		return false
	var id: String = stack["id"]
	if slot == "":
		slot = Items.equip_slot(id)
	if slot == "" or Items.equip_slot(id) != slot:
		return false
	var previous := get_item(slot)
	if not _room_without(inventory, slot, id, Items.weight(previous) - Items.weight(id)):
		return false
	inventory.take_from_slot(index, 1)
	if previous != "":
		if not inventory.put_in_slot(index, previous, 1) and inventory.add(previous, 1) == 0:
			# No room for the old item: put the new one back.
			if not inventory.put_in_slot(index, id, 1):
				inventory.add(id, 1)
			return false
	_worn[slot] = id
	_set_room()
	changed.emit()
	return true


## Takes an item off into a chosen backpack slot, or the first free one when
## index is -1. Returns false if the backpack has no room.
func unequip(inventory: Inventory, slot: String, index: int = -1) -> bool:
	var id := get_item(slot)
	if id == "":
		return false
	if not _room_without(inventory, slot, "", Items.weight(id)):
		return false
	var stored := inventory.put_in_slot(index, id, 1) if index >= 0 else false
	if not stored:
		stored = inventory.add(id, 1) == 1
	if not stored:
		return false
	_worn.erase(slot)
	_set_room()
	changed.emit()
	return true


## Empties a slot without putting the item anywhere (it was dropped).
func clear_slot(slot: String) -> void:
	_worn.erase(slot)
	_set_room()
	changed.emit()


## Puts an item straight into a slot, for starting gear.
func wear(slot: String, id: String) -> void:
	_worn[slot] = id
	_set_room()
	changed.emit()


func clear() -> void:
	_worn.clear()
	_set_room()
	changed.emit()


## How much more the clothes let their wearer carry, in kg.
func carry() -> float:
	var sum := 0.0
	for slot: String in _worn:
		sum += Tailoring.carry(_worn[slot])
	return sum


func _set_room() -> void:
	if pack:
		pack.extra_weight = carry()


## False if losing the pockets in `slot`, for `id` in their place, would leave
## more in the backpack than it holds.
func _room_without(inventory: Inventory, slot: String, id: String, added: float) -> bool:
	if inventory != pack:
		return true
	var lost := Tailoring.carry(get_item(slot)) - Tailoring.carry(id)
	return lost <= 0.0 or inventory.total_weight() + added <= inventory.max_weight() - lost + 0.0001


## For saves: body slot -> item id.
func save_state() -> Dictionary:
	return _worn.duplicate()


func load_state(state: Dictionary) -> void:
	_worn.clear()
	for slot: String in state:
		if SLOTS.has(slot) and Items.DEFS.has(state[slot]):
			_worn[slot] = state[slot]
	_set_room()
	changed.emit()

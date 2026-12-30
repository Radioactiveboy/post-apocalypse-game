class_name Inventory
extends RefCounted
## A backpack: a fixed number of slots, each holding one stack of a single
## item, and a total weight limit. Slots are kept in order so the player can
## arrange them; each slot is {} when empty or {"id": String, "count": int}.

signal changed

const SLOT_COUNT := 24
const MAX_WEIGHT := 25.0

## What the clothes of whoever carries this let them carry on top (Equipment).
var extra_weight := 0.0

var _slots: Array[Dictionary] = []


func _init() -> void:
	_slots.resize(SLOT_COUNT)
	for i in SLOT_COUNT:
		_slots[i] = {}


## Adds as many as fit by weight and free space, topping up existing stacks
## first. Returns how many were added.
func add(id: String, amount: int = 1) -> int:
	var room := how_many_fit(id, amount)
	var left := room
	for slot in _slots:
		if left == 0:
			break
		if slot.get("id", "") == id:
			var take := mini(left, Items.max_stack(id) - int(slot["count"]))
			slot["count"] = int(slot["count"]) + take
			left -= take
	for i in SLOT_COUNT:
		if left == 0:
			break
		if _slots[i].is_empty():
			var take := mini(left, Items.max_stack(id))
			_slots[i] = {"id": id, "count": take}
			left -= take
	if room > 0:
		changed.emit()
	return room


## How many of an item could be added right now, up to `amount`.
func how_many_fit(id: String, amount: int) -> int:
	var by_weight := amount
	var item_weight := Items.weight(id)
	if item_weight > 0.0:
		by_weight = int(floor((max_weight() - total_weight()) / item_weight + 0.0001))
	var by_space := 0
	for slot in _slots:
		if slot.is_empty():
			by_space += Items.max_stack(id)
		elif slot["id"] == id:
			by_space += Items.max_stack(id) - int(slot["count"])
	return clampi(mini(by_weight, by_space), 0, amount)


## Removes items, taking from the last stacks first. False if there are too few.
func remove(id: String, amount: int = 1) -> bool:
	if count(id) < amount:
		return false
	var left := amount
	for i in range(SLOT_COUNT - 1, -1, -1):
		if left == 0:
			break
		if _slots[i].get("id", "") == id:
			var take := mini(left, int(_slots[i]["count"]))
			_slots[i]["count"] = int(_slots[i]["count"]) - take
			left -= take
			if _slots[i]["count"] == 0:
				_slots[i] = {}
	changed.emit()
	return true


## Takes up to `amount` from one slot and returns what was taken ({} if none).
func take_from_slot(index: int, amount: int) -> Dictionary:
	var slot := _slots[index]
	if slot.is_empty() or amount <= 0:
		return {}
	var take := mini(amount, int(slot["count"]))
	var taken := {"id": slot["id"], "count": take}
	slot["count"] = int(slot["count"]) - take
	if slot["count"] == 0:
		_slots[index] = {}
	changed.emit()
	return taken


## Puts a stack into one slot if it is empty and the weight allows. Used when
## unequipping into a chosen slot.
func put_in_slot(index: int, id: String, amount: int) -> bool:
	if not _slots[index].is_empty() or amount > Items.max_stack(id):
		return false
	if total_weight() + Items.weight(id) * amount > max_weight() + 0.0001:
		return false
	_slots[index] = {"id": id, "count": amount}
	changed.emit()
	return true


## Drags the stack in slot `from` onto slot `to`: fills a matching stack as
## far as it goes, otherwise swaps the two slots.
func move(from: int, to: int) -> void:
	if from == to or _slots[from].is_empty():
		return
	var source := _slots[from]
	var target := _slots[to]
	if not target.is_empty() and target["id"] == source["id"]:
		var space := Items.max_stack(source["id"]) - int(target["count"])
		if space <= 0:
			_swap(from, to)
		else:
			var take := mini(space, int(source["count"]))
			target["count"] = int(target["count"]) + take
			source["count"] = int(source["count"]) - take
			if source["count"] == 0:
				_slots[from] = {}
	else:
		_swap(from, to)
	changed.emit()


## Moves half of a stack (rounded down) into the first empty slot.
func split(index: int) -> bool:
	var slot := _slots[index]
	if slot.is_empty() or int(slot["count"]) < 2:
		return false
	var empty := first_empty()
	if empty == -1:
		return false
	var half := floori(int(slot["count"]) / 2.0)
	slot["count"] = int(slot["count"]) - half
	_slots[empty] = {"id": slot["id"], "count": half}
	changed.emit()
	return true


## Merges partial stacks of the same item and moves everything to the front.
func sort() -> void:
	var totals := {}
	for slot in _slots:
		if not slot.is_empty():
			totals[slot["id"]] = int(totals.get(slot["id"], 0)) + int(slot["count"])
	for i in SLOT_COUNT:
		_slots[i] = {}
	var i := 0
	for id: String in Items.DEFS:
		var left: int = totals.get(id, 0)
		while left > 0 and i < SLOT_COUNT:
			var take := mini(left, Items.max_stack(id))
			_slots[i] = {"id": id, "count": take}
			left -= take
			i += 1
	changed.emit()


## Index of the first empty slot, or -1 if the backpack is full.
func first_empty() -> int:
	for i in SLOT_COUNT:
		if _slots[i].is_empty():
			return i
	return -1


func get_slot(index: int) -> Dictionary:
	return _slots[index]


func count(id: String) -> int:
	var total := 0
	for slot in _slots:
		if slot.get("id", "") == id:
			total += int(slot["count"])
	return total


func ids() -> Array:
	var found := []
	for slot in _slots:
		if not slot.is_empty() and not found.has(slot["id"]):
			found.append(slot["id"])
	return found


## The most it can hold, in kg.
func max_weight() -> float:
	return MAX_WEIGHT + extra_weight


func total_weight() -> float:
	var total := 0.0
	for slot in _slots:
		if not slot.is_empty():
			total += Items.weight(slot["id"]) * int(slot["count"])
	return total


func clear() -> void:
	for i in SLOT_COUNT:
		_slots[i] = {}
	changed.emit()


## For saves: what's in each slot.
func save_state() -> Array:
	return _slots.duplicate(true)


func load_state(state: Array) -> void:
	for i in SLOT_COUNT:
		var slot: Dictionary = state[i] if i < state.size() else {}
		# An item that's gone from the game since is left out.
		_slots[i] = slot.duplicate() if Items.DEFS.has(slot.get("id", "")) else {}
	changed.emit()


func _swap(a: int, b: int) -> void:
	var temp := _slots[a]
	_slots[a] = _slots[b]
	_slots[b] = temp

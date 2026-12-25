class_name GachaCollection
extends RefCounted
## What the player's had out of the gacha machines (GachaSets), and what the
## alley owes them for it. The things themselves live in the alley's cabinet
## (GachaCabinet) and not in the backpack.
##
## `state` is saved with the run (SaveGame):
##   "have"   {item id: how many}
##   "sets"   [ids of the sets that have been finished]
##   "turns"  goes on the machines, all told
##   "owed"   prize Kin there was no room for

const KIN := "imperial_kin"
const PRICE := 1
## Spares the swap machine wants for one you haven't got.
const SWAP := 5
const SET_PRIZE := 10
const ALL_PRIZE := 50
## Nodes in this group get refresh() when anything changes.
const GROUP := "gacha_watchers"

static var state := {}


## From a save, dropping anything the game no longer has.
static func load_state(saved: Dictionary) -> void:
	state = {}
	var have := {}
	for id: String in saved.get("have", {}):
		if GachaSets.set_of(id) != "":
			have[id] = int(saved["have"][id])
	if saved.is_empty():
		return
	state = {
		"have": have,
		"sets": (saved.get("sets", []) as Array).filter(func(id: String) -> bool: return GachaSets.SETS.has(id)),
		"turns": int(saved.get("turns", 0)),
		"owed": int(saved.get("owed", 0)),
	}


static func count(id: String) -> int:
	return int((state.get("have", {}) as Dictionary).get(id, 0))


## How many different things you have, in one set or altogether.
static func found(set_id := "") -> int:
	var total := 0
	for id: String in (GachaSets.ids() if set_id == "" else [set_id]):
		for item: String in GachaSets.items(id):
			total += 1 if count(item) > 0 else 0
	return total


static func size() -> int:
	var total := 0
	for id: String in GachaSets.ids():
		total += GachaSets.items(id).size()
	return total


static func is_finished(set_id: String) -> bool:
	return found(set_id) == GachaSets.items(set_id).size()


static func is_complete() -> bool:
	return found() == size()


## Second and later copies of anything.
static func spares() -> int:
	var total := 0
	for id: String in (state.get("have", {}) as Dictionary):
		total += maxi(count(id) - 1, 0)
	return total


## One go on a set's machine. Returns {"item", "new", "prize"}, or {} if
## they couldn't pay. "prize" is the Kin paid out if it finished the set.
static func turn(set_id: String, inventory: Inventory) -> Dictionary:
	if inventory.count(KIN) < PRICE:
		return {}
	inventory.remove(KIN, PRICE)
	state["turns"] = int(state.get("turns", 0)) + 1
	return _receive(GachaSets.draw(set_id), inventory)


## Feeds the swap machine SWAP spares for something you haven't got: {} if
## there aren't enough, or there's nothing left to get.
static func swap(inventory: Inventory) -> Dictionary:
	if spares() < SWAP or is_complete():
		return {}
	var have: Dictionary = state["have"]
	for i in SWAP:
		# Whatever there's most of goes first.
		var most := ""
		for id: String in have:
			if count(id) > 1 and (most == "" or count(id) > count(most)):
				most = id
		have[most] = count(most) - 1
	var missing: Array[String] = []
	for set_id: String in GachaSets.ids():
		for id: String in GachaSets.items(set_id):
			if count(id) == 0:
				missing.append(id)
	return _receive(missing.pick_random(), inventory)


static func _receive(id: String, inventory: Inventory) -> Dictionary:
	if not state.has("have"):
		state["have"] = {}
	var is_new := count(id) == 0
	state["have"][id] = count(id) + 1
	var prize := 0
	var set_id := GachaSets.set_of(id)
	var finished: Array = state.get("sets", [])
	if is_finished(set_id) and not set_id in finished:
		finished.append(set_id)
		state["sets"] = finished
		prize = SET_PRIZE + (ALL_PRIZE if is_complete() else 0)
		state["owed"] = int(state.get("owed", 0)) + prize
	pay_out(inventory)
	(Engine.get_main_loop() as SceneTree).call_group(GROUP, "refresh")
	return {"item": id, "new": is_new, "prize": prize}


## Hands over any prize Kin still owed, as far as there's room for it.
static func pay_out(inventory: Inventory) -> int:
	var owed := int(state.get("owed", 0))
	if owed <= 0:
		return 0
	var paid := inventory.add(KIN, owed)
	state["owed"] = owed - paid
	return paid

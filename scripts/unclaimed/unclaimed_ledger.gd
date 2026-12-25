class_name UnclaimedLedger
extends RefCounted
## What the player's had out of the tins at Unclaimed Effects (UnclaimedFiles).
## The things stand on the office's rack (UnclaimedRack) and not in the
## backpack.
##
## `state` is saved with the run (SaveGame):
##   "found"   [ids of things found]
##   "issue"   how much plain Dagbore issue is in hand
##   "closed"  [ids of the dead whose accounts have been closed]
##   "tins"    tins bought, all told
##   "owed"    Kin due that there was no room for

const KIN := "imperial_kin"
const PRICE := 1
## Pieces of issue the returns hopper wants for something that was somebody's.
const RETURNS := 5
## What Dagbore pays to have a file closed, and to have none left open.
const CLOSING := 10
const ALL_CLOSED := 50
## Nodes in this group get refresh() when anything changes.
const GROUP := "unclaimed_watchers"

static var state := {}


## From a save, dropping anything the game no longer has.
static func load_state(saved: Dictionary) -> void:
	state = {}
	if saved.is_empty():
		return
	state = {
		"found": (saved.get("found", []) as Array).filter(func(id: String) -> bool: return UnclaimedFiles.hand_of(id) != ""),
		"issue": int(saved.get("issue", 0)),
		"closed": (saved.get("closed", []) as Array).filter(func(id: String) -> bool: return UnclaimedFiles.HANDS.has(id)),
		"tins": int(saved.get("tins", 0)),
		"owed": int(saved.get("owed", 0)),
	}


static func has(id: String) -> bool:
	return id in (state.get("found", []) as Array)


static func issue() -> int:
	return int(state.get("issue", 0))


## How many things have been found, one hand's or everybody's.
static func found(hand := "") -> int:
	var total := 0
	for id: String in (UnclaimedFiles.ids() if hand == "" else [hand]):
		for item: String in UnclaimedFiles.items(id):
			total += 1 if has(item) else 0
	return total


static func size() -> int:
	var total := 0
	for id: String in UnclaimedFiles.ids():
		total += UnclaimedFiles.items(id).size()
	return total


static func is_closed(hand: String) -> bool:
	return found(hand) == UnclaimedFiles.items(hand).size()


static func all_closed() -> bool:
	return found() == size()


## Buys a tin from a hand's site. Returns {"item", "issue", "paid"}, or {} if
## they couldn't pay or there's nothing of that hand's left. "issue" is true
## if it was only that, and "paid" the Kin for closing the file.
static func buy(hand: String, inventory: Inventory) -> Dictionary:
	if is_closed(hand) or inventory.count(KIN) < PRICE:
		return {}
	inventory.remove(KIN, PRICE)
	state["tins"] = int(state.get("tins", 0)) + 1
	if randf() < UnclaimedFiles.ISSUE_CHANCE:
		state["issue"] = issue() + 1
		_tell()
		return {"item": UnclaimedFiles.ISSUE.keys().pick_random(), "issue": true, "paid": 0}
	return _find(_draw([hand]), inventory)


## Tips RETURNS pieces of issue down the hopper for something of anybody's.
static func hand_in(inventory: Inventory) -> Dictionary:
	if issue() < RETURNS or all_closed():
		return {}
	state["issue"] = issue() - RETURNS
	return _find(_draw(UnclaimedFiles.ids()), inventory)


## Something not found yet. The hidden things are the last to turn up.
static func _draw(hands: Array) -> String:
	var tins: Array[String] = []
	for hand: String in hands:
		for id: String in UnclaimedFiles.items(hand):
			if not has(id):
				for i in int(UnclaimedFiles.RARITY[UnclaimedFiles.item(id)["rarity"]]["tickets"]):
					tins.append(id)
	return tins.pick_random()


static func _find(id: String, inventory: Inventory) -> Dictionary:
	if not state.has("found"):
		state["found"] = []
	(state["found"] as Array).append(id)
	var paid := 0
	var hand := UnclaimedFiles.hand_of(id)
	var closed: Array = state.get("closed", [])
	if is_closed(hand) and not hand in closed:
		closed.append(hand)
		state["closed"] = closed
		paid = CLOSING + (ALL_CLOSED if all_closed() else 0)
		state["owed"] = int(state.get("owed", 0)) + paid
	pay_out(inventory)
	_tell()
	return {"item": id, "issue": false, "paid": paid}


static func _tell() -> void:
	(Engine.get_main_loop() as SceneTree).call_group(GROUP, "refresh")


## Hands over any Kin still owed, as far as there's room for it.
static func pay_out(inventory: Inventory) -> int:
	var owed := int(state.get("owed", 0))
	if owed <= 0:
		return 0
	var paid := inventory.add(KIN, owed)
	state["owed"] = owed - paid
	return paid

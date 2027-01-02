class_name Stash
extends Area3D
## A container the player can walk up to and press the interact key on: a
## locker, a footlocker, a bedroll. That opens a small menu (LootMenu) to
## search it, look it over or, if it's locked, pick the lock.
## Bodies are Stashes too (see Corpse), with clothes to strip as well.

## Something's been taken out of it.
signal taken

## What it's called in prompts and menus ("footlocker", "gang stash").
@export var label := "footlocker"
## Item id to amount.
@export var contents: Dictionary = {}
## What you see when you look it over.
@export_multiline var description := ""
@export var locked := false
## 1 to 3: how many pins the lock has past the first two, and how fine the
## margin is (see LockpickGame).
@export_range(1, 3) var lock_level := 1

## A Digi-Lock (DigilockGame) rather than one a pick goes in. Hacking it takes
## DigiLock.TOOL.
@export var digital := false

const LOCK_NAMES: Array[String] = ["A cheap tumbler latch", "A sturdy padlock", "A security-grade lock"]

## True once the player has looked inside.
var searched := false
## True once the player has picked its lock.
var picked := false


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = 0.6
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.3
	add_child(collision)


func save_key() -> String:
	return SaveGame.place_key("stash:" + label, self)


## Only once it's been touched, so the rest follow the game as it changes.
func save_state() -> Dictionary:
	if not searched and not picked:
		return {}
	return {"contents": contents.duplicate(), "locked": locked, "searched": searched, "picked": picked}


func load_state(state: Dictionary) -> void:
	contents = (state["contents"] as Dictionary).duplicate()
	for id: String in contents.keys():
		if not Items.DEFS.has(id):
			contents.erase(id)
	locked = state["locked"]
	searched = state["searched"]
	picked = state["picked"]


## The name with a capital, for menu headings.
func title() -> String:
	return label.capitalize() if label == label.to_lower() else label


func prompt() -> String:
	if locked:
		return "[E] %s  (locked)" % title()
	if searched and contents.is_empty():
		return "[E] %s  (empty)" % title()
	return "[E] %s" % title()


## What the on-screen marker shows (InteractMarker): a verb, a name, and a
## state tag with its colour.
func prompt_info() -> Dictionary:
	if locked:
		return {"verb": "Hack lock" if digital else "Pick lock", "name": title(), "tag": "LOCKED", "tag_color": Color(0.95, 0.32, 0.22)}
	if searched and contents.is_empty():
		return {"verb": "Search", "name": title(), "tag": "EMPTY", "tag_color": Color(0.6, 0.58, 0.52)}
	return {"verb": "Search", "name": title(), "tag": "", "tag_color": Color.WHITE}


## Where the marker sits, in world space.
func marker_position() -> Vector3:
	return global_position + Vector3(0.0, 0.7, 0.0)


## Radius of the glow on the floor round it.
func marker_radius() -> float:
	return 0.75


func interact(player: Node) -> void:
	LootMenu.open_for(self, player)


## Text for the Examine option.
func examine_text() -> String:
	var lines: PackedStringArray = []
	lines.append(description if description != "" else "A %s, scuffed and dented like everything else down here." % label)
	if locked:
		lines.append(lock_name() + ". Someone wanted this kept shut.")
	elif searched and contents.is_empty():
		lines.append("You've already been through it. Nothing left.")
	return "\n\n".join(lines)


func lock_name() -> String:
	return DigiLock.lock_name(lock_level) if digital else LOCK_NAMES[clampi(lock_level, 1, 3) - 1]


## The contents as an ordered list of stacks, for the loot window.
func stacks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: String in Items.DEFS:
		var left: int = contents.get(id, 0)
		while left > 0:
			var take := mini(left, Items.max_stack(id))
			result.append({"id": id, "count": take})
			left -= take
	return result


## Moves up to `amount` of an item into the player's backpack. Returns how
## many went in.
func take(id: String, amount: int, inventory: Inventory) -> int:
	var added := inventory.add(id, mini(amount, int(contents.get(id, 0))))
	if added > 0:
		contents[id] = int(contents[id]) - added
		if contents[id] <= 0:
			contents.erase(id)
		taken.emit()
	return added


## Puts a backpack stack in here.
func store(index: int, inventory: Inventory) -> bool:
	var taken := inventory.take_from_slot(index, 999)
	if taken.is_empty():
		return false
	contents[taken["id"]] = int(contents.get(taken["id"], 0)) + int(taken["count"])
	return true

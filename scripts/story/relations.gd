class_name Relations
extends RefCounted
## The survivor's standing with each faction (see Factions), from -100
## (Despised) to 100 (Honoured). Starts at each faction's "start" value.

signal changed(id: String)

const MIN_STANDING := -100
const MAX_STANDING := 100

var _standing := {}  # faction id -> int


func _init() -> void:
	for id: String in Factions.DEFS:
		_standing[id] = int(Factions.DEFS[id]["start"])


func standing(id: String) -> int:
	return int(_standing.get(id, 0))


func tier(id: String) -> Dictionary:
	return Factions.tier(standing(id))


## Moves a standing up or down, clamped to the scale.
func change(id: String, amount: int) -> void:
	set_standing(id, standing(id) + amount)


func set_standing(id: String, value: int) -> void:
	if not Factions.DEFS.has(id):
		push_warning("Unknown faction: %s" % id)
		return
	value = clampi(value, MIN_STANDING, MAX_STANDING)
	if value == standing(id):
		return
	_standing[id] = value
	changed.emit(id)


## For saves: faction id -> standing.
func save_state() -> Dictionary:
	return _standing.duplicate()


func load_state(state: Dictionary) -> void:
	for id: String in state:
		if Factions.DEFS.has(id):
			set_standing(id, int(state[id]))

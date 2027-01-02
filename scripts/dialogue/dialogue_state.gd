class_name DialogueState
extends RefCounted
## What the player has learned and done in conversations: whose names they
## know, and flags set by dialogue choices ("asked_about_lifts"). Kept for the
## whole run, and saved with it (SaveGame).

static var flags := {}
## Words lines can use in {braces} besides {name}: {pod}, the one you rented.
static var words := {}


static func has_flag(flag: String) -> bool:
	return flags.has(flag)


static func set_flag(flag: String) -> void:
	flags[flag] = true


static func clear_flag(flag: String) -> void:
	flags.erase(flag)


## True once this NPC has told the player their name.
static func knows(npc_id: String) -> bool:
	return flags.has("met:" + npc_id)


static func meet(npc_id: String) -> void:
	flags["met:" + npc_id] = true


## Whether an entry's "if" and "unless" (a flag each, or several) let it be had:
## a reply, an opening, one of a quest's options.
static func allows(entry: Dictionary) -> bool:
	return _flags_of(entry, "if").all(has_flag) and not _flags_of(entry, "unless").any(has_flag)


static func _flags_of(entry: Dictionary, key: String) -> Array:
	var wanted: Variant = entry.get(key, [])
	return wanted if wanted is Array else [wanted]

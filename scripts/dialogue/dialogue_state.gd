class_name DialogueState
extends RefCounted
## What the player has learned and done in conversations: whose names they
## know, and flags set by dialogue choices ("asked_about_lifts"). Kept for the
## whole run; saving will store `flags` once save games exist.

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

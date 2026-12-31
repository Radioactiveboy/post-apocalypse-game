class_name DigiLock
extends RefCounted
## What everything that can have a Digi-Lock on it (Stash, a flat's door,
## LockPick.open_digital) needs to know: what they're called, and what it
## takes to have a go at one. The game itself is DigilockGame.

## The equipment you need to be carrying. There's no such item in Items.DEFS
## yet, so for now nobody has one: add it there under this id and every
## Digi-Lock in the game can be hacked.
const TOOL := "digi_deck"

const NAMES: Array[String] = ["A civic-issue Digi-Lock", "A ciphered Digi-Lock", "A black-glass Digi-Lock"]


static func lock_name(level: int) -> String:
	return NAMES[clampi(level, 1, 3) - 1]


static func has_tool(inventory: Inventory) -> bool:
	return inventory.count(TOOL) > 0


## The menu option for one: [id, text, enabled].
static func option(inventory: Inventory) -> Array:
	if has_tool(inventory):
		return ["digilock", "Hack the Digi-Lock", true]
	return ["digilock", "Hack the Digi-Lock  ·  no equipment", false]

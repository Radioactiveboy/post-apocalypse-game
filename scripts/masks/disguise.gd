class_name Disguise
extends RefCounted
## Who people think you are with a mask on (MaskKit.WORN, Items "hides").
## Rob a shop in one and its keeper doesn't know it was you, only which mask
## it was: you aren't barred, and he tells you about it afterwards. Talk to
## him in that same mask, though, and he does know.
##
## A shop's "he knows it was you" function asks fooled() first. A keeper who's
## barred you already isn't taken in: he knew you before you covered up.
##
## DialogueState flags, for each shop in SHOPS: "<shop>_masked" (someone in a
## mask did it), "<shop>_masked_told" (he's told you), "<shop>_that_mask"
## (you've come back in it; only while you're talking). Words:
## "<shop>_culprit" (the mask, an item id) and "<shop>_mask" (what he calls it).
## And for Isamu Kure, who knows people by nothing else: "masks_on" and {mask},
## the one you're wearing.

## The conversation of each shop's keeper -> how its flags and actions start.
const SHOPS := {"electrician": "electrics", "bun_seller": "food", "water_seller": "water", "rune_clerk": "runetech"}
const CALLED := {"blank_mask": "blank white", "fox_mask": "fox", "demon_mask": "demon", "old_man_mask": "laughing old man", "fool_mask": "whistling fool", "plant_respirator": "gas"}

## Set while a keeper's putting two and two together, so the mask doesn't help.
static var _known := false


## The mask they have on, or "".
static func mask(player: Node) -> String:
	var equipment := player.get("equipment") as Equipment if player else null
	var worn := equipment.get_item("face") if equipment else ""
	return worn if Items.DEFS.get(worn, {}).get("hides", false) else ""


## True if whoever robbed `shop` can't be told from the mask they did it in.
static func fooled(shop: String, player: Node) -> bool:
	var worn := mask(player)
	if worn == "" or _known:
		return false
	if DialogueState.words.get(shop + "_culprit", "") != worn or not DialogueState.has_flag(shop + "_masked"):
		player.emit_signal("message", "They'll remember the mask. Not you.")
	DialogueState.set_flag(shop + "_masked")
	DialogueState.clear_flag(shop + "_masked_told")
	DialogueState.words[shop + "_culprit"] = worn
	DialogueState.words[shop + "_mask"] = CALLED[worn]
	return true


## Someone's about to talk to the player: do they know that mask?
static func look(conversation: String, player: Node) -> void:
	var worn := mask(player)
	if worn != "":
		DialogueState.set_flag("masks_on")
		DialogueState.words["mask"] = CALLED[worn]
	else:
		DialogueState.clear_flag("masks_on")
	var shop: String = SHOPS.get(conversation, "")
	if shop == "":
		return
	DialogueState.clear_flag(shop + "_that_mask")
	if DialogueState.has_flag(shop + "_masked") and worn != "" and DialogueState.words.get(shop + "_culprit", "") == worn:
		_known = true
		player.get_tree().call_group(DialogueBox.ACTION_GROUP, "dialogue_action", shop + "_bar", player)
		_known = false
		forget(shop)
		DialogueState.set_flag(shop + "_that_mask")


## It's settled, or it's known who it was.
static func forget(shop: String) -> void:
	for flag: String in ["_masked", "_masked_told", "_that_mask"]:
		DialogueState.clear_flag(shop + flag)
	DialogueState.words.erase(shop + "_culprit")
	DialogueState.words.erase(shop + "_mask")

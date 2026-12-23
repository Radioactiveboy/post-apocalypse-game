class_name DenSpot
extends DagboreSpot
## Something in the Midnight (DrugDen) the interact key works on: the still,
## the mattress, whoever's on the cot. `offered` says whether there's anything
## to do there now.

var offered := Callable()
## Tag colour: Glim's violet, or red for somebody dying.
var tint := DrugDen.GLIM


func prompt() -> String:
	if offered.is_valid() and not offered.call():
		return ""
	return super.prompt()


func prompt_info() -> Dictionary:
	var info := super.prompt_info()
	info["tag_color"] = tint
	return info

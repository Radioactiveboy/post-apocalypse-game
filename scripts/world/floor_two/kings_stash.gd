class_name KingsStash
extends Stash
## Something on Floor 2 with things in it (RoomGrid.stash()). Most of them
## are the Kings', and say so: KingsCrew minds those.

var is_theirs := true


func prompt_info() -> Dictionary:
	var info := super.prompt_info()
	if is_theirs and info["tag"] == "":
		info["tag"] = "KINGS'"
		info["tag_color"] = Color(0.95, 0.32, 0.22)
	return info

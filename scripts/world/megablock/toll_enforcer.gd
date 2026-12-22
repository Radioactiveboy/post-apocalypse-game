class_name TollEnforcer
extends KingsEnforcer
## One of the two men on the Kings' toll gate (KingsStair). Talk to him to pay
## the toll; until you have, his marker says what it costs.

const TOLL_COLOR := Color(0.95, 0.32, 0.22)

var toll: KingsToll


func _init() -> void:
	super._init()
	dialogue_id = "kings_enforcer"


func prompt_tag() -> Array:
	if toll == null or toll.is_paid():
		return ["KINGS", BrutalistKit.KINGS_RED]
	return ["TOLL %d KIN" % KingsToll.TOLL, TOLL_COLOR]

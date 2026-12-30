class_name UnclaimedDispenser
extends Area3D
## A tin dispenser at Unclaimed Effects: one Kin a tin, for whatever was in
## the pockets of a hand who died at that site (UnclaimedFiles). The node's
## on the floor at the middle of it, facing +Z. With no `hand` it's the
## returns hopper, which takes back what Dagbore issued. The interact key
## opens UnclaimedScreen.

var hand := ""

var _tag := ""


func _init(whose := "") -> void:
	hand = whose


func _ready() -> void:
	add_to_group(UnclaimedLedger.GROUP)
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.95, 2.0, 1.1)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.0, 0.25)
	add_child(collision)
	UnclaimedKit.dispenser(self, hand)
	refresh()


func title() -> String:
	return "%s effects" % UnclaimedFiles.HANDS[hand]["site"] if hand != "" else "Returns hopper"


## Called through UnclaimedLedger.GROUP when the ledger changes.
func refresh() -> void:
	if hand == "":
		_tag = "%d ISSUE" % UnclaimedLedger.issue()
	elif UnclaimedLedger.is_closed(hand):
		_tag = "FILE CLOSED"
	else:
		_tag = "%d OF %d" % [UnclaimedLedger.found(hand), UnclaimedFiles.items(hand).size()]


func prompt() -> String:
	return "[E] Buy a tin of %s" % title() if hand != "" else "[E] Hand in Dagbore issue"


func prompt_info() -> Dictionary:
	return {"verb": "Buy" if hand != "" else "Use", "name": title(), "tag": _tag, "tag_color": UnclaimedKit.SODIUM}


func marker_position() -> Vector3:
	return global_position + global_basis * Vector3(0.0, 1.15, 0.3)


func marker_radius() -> float:
	return 0.7


func interact(player: Node) -> void:
	UnclaimedScreen.open_for(self, player)

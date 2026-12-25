class_name GachaMachine
extends Area3D
## A capsule machine you can play in the gacha alley: one Kin a turn for
## something out of its set (GachaSets). The node's on the floor at the
## middle of the machine, which faces +Z. With no `set_id` it's the swap
## machine, which eats spares. The interact key opens GachaScreen.

const TOP := 1.68

var set_id := ""

var _tag := ""


func _init(which := "") -> void:
	set_id = which


func _ready() -> void:
	add_to_group(GachaCollection.GROUP)
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 1.8, 1.1)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 0.95, 0.25)
	add_child(collision)
	GachaKit.big_machine(self, set_id)
	# One out of the drum, turning on top, to show what you're missing.
	var toy := GachaToys.make(sample())
	toy.scale = Vector3.ONE * 0.42
	toy.visibility_range_end = GachaKit.CAPSULE_RANGE
	var turntable := KitSpinner.new()
	turntable.name = "Sample"
	turntable.axis = Vector3.UP
	turntable.turns_per_second = 0.12
	turntable.position.y = TOP
	turntable.add_child(toy)
	add_child(turntable)
	refresh()


## What stands on top of it.
func sample() -> String:
	if set_id == "":
		return "bun"
	return {"folk_1": "fukuda", "folk_2": "goro", "vermin": "rat_king", "badges": "badge_heights", "cards": "card_tree", "charms": "daruma"}[set_id]


func title() -> String:
	return GachaSets.SETS[set_id]["title"] if set_id != "" else "Swap machine"


## Called through GachaCollection.GROUP when the collection changes.
func refresh() -> void:
	if set_id == "":
		_tag = "%d SPARES" % GachaCollection.spares()
	elif GachaCollection.is_finished(set_id):
		_tag = "SET COMPLETE"
	else:
		_tag = "%d OF %d" % [GachaCollection.found(set_id), GachaSets.items(set_id).size()]


func prompt() -> String:
	return "[E] Play %s" % title() if set_id != "" else "[E] Swap your spares"


func prompt_info() -> Dictionary:
	return {"verb": "Play" if set_id != "" else "Feed", "name": title(), "tag": _tag, "tag_color": Color(1.0, 0.75, 0.3)}


func marker_position() -> Vector3:
	return global_position + global_basis * Vector3(0.0, 1.15, 0.3)


func marker_radius() -> float:
	return 0.7


func interact(player: Node) -> void:
	GachaScreen.open_for(self, player)

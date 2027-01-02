class_name WayThere
extends RefCounted
## The next door on the way from one area to another (AreaLoader), so a quest
## on another floor can still be pointed at from this one (QuestTracker).

## What's through a door from what. Anywhere else only leads back to the block.
const DOORS := {
	"megablock": ["wesland", "kings_gym", "floor_two", "laundrette", "baseline_boozer"],
	"floor_two": ["megablock", "floor_three", "sabos"],
	"sabos": ["floor_two"],
	"floor_three": ["floor_two", "floor_four"],
	"floor_four": ["floor_three"],
	"baseline_boozer": ["megablock", "boozer_toilets"],
	"boozer_toilets": ["baseline_boozer", "underhive_sewers"],
	"underhive_sewers": ["boozer_toilets"],
}
## How many floors up, for the ones that aren't on the ground.
const LEVELS := {"kings_gym": 2, "floor_two": 2, "sabos": 2, "floor_three": 3, "floor_four": 4, "underhive_sewers": -1}
const NAMES := {
	"megablock": "the ground floor", "wesland": "the Wesland Terminus", "kings_gym": "the Kings' gym", "floor_two": "Floor 2",
	"laundrette": "the laundrette", "baseline_boozer": "the Baseline Boozer", "sabos": "Sabo's", "floor_three": "Floor 3",
	"floor_four": "Floor 4", "boozer_toilets": "the Boozer's toilets", "underhive_sewers": "the sewers",
	"dagbore_depot": "Depot 9", "shaft_7": "Deep Shaft 7", "foundry_9": "Foundry 9",
}


## {"at": where to go (world space) or null, "text": what to do there}, or {} if
## there isn't a way.
static func next(loader: AreaLoader, to: String) -> Dictionary:
	var from := loader.current
	if from == to:
		return {}
	var first := _first_step(from, to)
	if first == "":
		return {}
	if first.begins_with("lift:"):
		var stop := LiftStops.of_area(from)
		return {"at": LiftStops.car_frame(stop) * Vector3(0.0, 1.5, 0.0), "text": "Take lift one to %s" % called(first.trim_prefix("lift:"))}
	var door := _door(loader, first)
	var storeys: int = LEVELS.get(first, 0) - LEVELS.get(from, 0)
	var way := "up to" if storeys > 0 else "down to" if storeys < 0 else "through to"
	if first == "megablock" and storeys == 0:
		way = "back out to"
	return {"at": door.global_position + Vector3.UP * 1.4 if door else null, "text": "Go %s %s" % [way, called(first)]}


static func called(area: String) -> String:
	return NAMES.get(area, "there")


## The fewest doors, or the lift where it's open at both ends and saves some.
static func _first_step(from: String, to: String) -> String:
	var steps := {from: ""}
	var queue: Array[String] = [from]
	while not queue.is_empty():
		var here: String = queue.pop_front()
		var ways: Array = (DOORS.get(here, ["megablock"]) as Array).duplicate()
		var stop := LiftStops.at(LiftStops.of_area(here))
		if not stop.is_empty() and LiftStops.is_open(stop):
			for other in LiftStops.LIST:
				if other != stop and LiftStops.is_open(other):
					ways.append("lift:" + String(other["area"]))
		for way: String in ways:
			var there := way.trim_prefix("lift:")
			if steps.has(there):
				continue
			steps[there] = way if here == from else steps[here]
			if there == to:
				return steps[there]
			queue.append(there)
	return ""


static func _door(loader: AreaLoader, to: String) -> AreaDoor:
	var inside: Node = loader.interior() if loader.current != "megablock" else loader.megablock
	if inside == null:
		return null
	var nearest: AreaDoor = null
	for node in inside.find_children("*", "AreaDoor", true, false):
		var door := node as AreaDoor
		if door.target != to or door.locked_message != "":
			continue
		if nearest == null or door.global_position.distance_squared_to(loader.player.global_position) < nearest.global_position.distance_squared_to(loader.player.global_position):
			nearest = door
	return nearest

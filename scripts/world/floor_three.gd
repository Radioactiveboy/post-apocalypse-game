class_name FloorThree
extends Node3D
## Floor 3 of Happy Heights: a war, between the Kronos Kings at the top of
## the stair from Floor 2 and Jakob's Boyz, who came down from four, shot the
## floor committee and kept the place. Loaded as its own area behind the climb
## up through the Kings' defences (StairClimb), in place over the block, the
## way FloorTwo is.
##
##   Gallery     ThirdFloor's collision, and what the fight's done to it
##               (WarGallery)
##   KingsFront  the south side: the stair head, Tannis's redoubt, the sick
##               bay
##   BoyzFront   the north side: the line, the committee's hall with Jakob in
##               it, the workshop, the way to Floor 4 (FloorFourStair), and
##               the space the lifts are to have
##   EastRows    the flats down the east side, blown out most of them, and the
##   WestRows    maintenance tunnels and rooms behind, from the Kings' back
##               hall round to the Boyz; the same on the west (WarRows)
##   Crew        everyone up here, and the fighting (WarCrew)
##
## Rebuilt on every visit from `state`. The named dead stay dead; the rest of
## a side are replaced from the back while the war goes on.

const AREA := "floor_three"
const TITLE := "Happy Heights  //  Floor 3"
const SUBTITLE := "Nobody's territory"

## save_key() -> save_state() of everything up here that's changed. Saved and
## cleared for a new run by SaveGame.
static var state := {}

## Set before it's added, by AreaLoader: you've come down from Floor 4, by the
## stair or the riser's ladder, not up from Floor 2.
var from_stair4 := false
var from_riser := false

var kings: KingsFront
var boyz: BoyzFront
var east: EastRows
var west: WestRows
var crew: WarCrew

var _keepers := {}


func _ready() -> void:
	add_to_group("saved_interior")
	# FloorGrime only darkens fronts near its own floor.
	FloorGrime.ground = ThirdFloor.FLOOR_Y
	var gallery := ThirdFloor.new()
	gallery.name = "Gallery"
	add_child(gallery)
	var war := WarGallery.new()
	war.name = "War"
	add_child(war)
	kings = KingsFront.new()
	kings.name = "KingsFront"
	add_child(kings)
	boyz = BoyzFront.new()
	boyz.name = "BoyzFront"
	add_child(boyz)
	east = EastRows.new()
	east.name = "EastRows"
	add_child(east)
	west = WestRows.new()
	west.name = "WestRows"
	add_child(west)
	FloorGrime.ground = SecondFloor.FLOOR_Y
	crew = WarCrew.new()
	crew.name = "Crew"
	crew.kings = kings
	crew.boyz = boyz
	crew.east = east
	crew.west = west
	add_child(crew)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Down to Floor 2"
	exit.target = FloorTwo.AREA
	exit.position = kings.position + Vector3((ThreeWell.HIGH_X.x + ThreeWell.HIGH_X.y) / 2.0, 0.0, KingsFront.WELL.position.y)
	exit.size = Vector3(ThreeWell.HIGH_X.y - ThreeWell.HIGH_X.x, 2.2, 1.2)
	add_child(exit)
	add_child(OutsideLamps.new())
	for node in get_tree().get_nodes_in_group(SaveGame.GROUP):
		if is_ancestor_of(node):
			_keepers[node] = node.call("save_key")
	_put_back()
	get_tree().set_group(FloorThreeFronts.GROUP, "visible", false)
	# Once the collision's all in the tree.
	crew.bake.call_deferred()
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.populate()


func _exit_tree() -> void:
	remember()
	get_tree().set_group(FloorThreeFronts.GROUP, "visible", true)


func in_place() -> bool:
	return true


## The floor itself: well below it and you've got out (AreaLoader).
func floor_y() -> float:
	return ThirdFloor.FLOOR_Y


func loading_line() -> String:
	return "Keep your head below the sandbags"


## At the top of the stair, behind the Kings' last sandbags, facing the gate
## and whatever's going on through it. Or wherever you've come down from four.
func arrival() -> Transform3D:
	if from_stair4:
		return boyz.stair.arrival()
	if from_riser:
		return east.riser_foot()
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0.2, ThirdFloor.FLOOR_Y + 0.1, 24.7))


## Writes what's changed up here to `state` (SaveGame, and on leaving).
func remember() -> void:
	for node: Node in _keepers:
		var kept: Dictionary = node.call("save_state") if is_instance_valid(node) else {}
		if not kept.is_empty():
			state[_keepers[node]] = kept


func _put_back() -> void:
	for node: Node in _keepers:
		if state.has(_keepers[node]):
			node.call("load_state", state[_keepers[node]])
	crew.settle_boxes()

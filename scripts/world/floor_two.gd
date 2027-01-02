class_name FloorTwo
extends Node3D
## Floor 2 of Happy Heights, loaded as its own area behind a loading screen
## (AreaLoader), so the block doesn't build it until someone goes up: the
## gallery right round the atrium, walkable like the first floor's, and what
## the Kronos Kings hold behind it. The only way up is their stair
## (KingsStair), and its doors on the west side lead back down.
##
##   Gallery   SecondFloor's collision and lamps
##   Quarter   the barrack, back corridors, flats and the King's distillery,
##             through the north and east fronts (KingsQuarter)
##   Stair3    the stair to Floor 3 (FloorThree), barricaded, on the south
##             (FloorThreeStair)
##   South     flats, maintenance corridors and Sabo's front, on the south
##             (SouthRows, Sabos)
##   Crew      everyone up here, and what they'll stand for (KingsCrew)
##   SouthFolk the south side's people and the lift toll, for the Crew
##
## Unlike the other interiors it's built in place (in_place()), over the
## block, which stays drawn: Tower already draws Floor 2 and everything you
## see from it, down to the ground floor and its crowds, and KingsStair the
## gallery side of its doors.
##
## Rebuilt on every visit, from `state`: what's been taken, picked open or
## killed. Anyone dead has been dragged off by the time you're back.

const AREA := "floor_two"
const TITLE := "Happy Heights  //  Floor 2"
const SUBTITLE := "Kronos Kings territory"

## save_key() -> save_state() of everything up here that's changed,
## KingsDistillery.BACK_KEY and KingsTheft.KEY. Saved and cleared for a new run by SaveGame.
static var state := {}

## You're coming down from Floor 3, not up from the block. Set before adding it.
var from_stair3 := false

var quarter: KingsQuarter
var stair: FloorThreeStair
var south: SouthRows
var crew: KingsCrew
var folk: SouthFolk
## Come out of Sabo's rather than up the stair (AreaLoader).
var from_sabos := false

## Every box and guard, to its save_key(). Kept because groups and places in
## the world are gone by the time _exit_tree() needs them.
var _keepers := {}


func _ready() -> void:
	add_to_group("saved_interior")
	var gallery := SecondFloor.new()
	gallery.name = "Gallery"
	add_child(gallery)
	quarter = KingsQuarter.new()
	quarter.name = "Quarter"
	add_child(quarter)
	stair = FloorThreeStair.new()
	stair.name = "Stair3"
	add_child(stair)
	south = SouthRows.new()
	south.name = "South"
	add_child(south)
	var shop := Node3D.new()
	shop.name = "SabosFront"
	shop.transform = south.transform
	add_child(shop)
	Sabos.build_front(shop).add_child(Sabos.front_door())
	crew = KingsCrew.new()
	crew.name = "Crew"
	crew.quarter = quarter
	crew.stair = stair
	crew.south = south
	add_child(crew)
	folk = SouthFolk.new()
	folk.name = "SouthFolk"
	folk.crew = crew
	folk.rows = south
	add_child(folk)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Back to the Kings' stair"
	exit.target = "megablock"
	exit.transform = KingsStair.frame() * Transform3D(Basis.IDENTITY, Vector3(_door_mid(), KingsStair.TOP_Y, KingsStair.FACADE_Z - 0.7))
	exit.size = Vector3(KingsStair.F2_DOOR.y - KingsStair.F2_DOOR.x, 2.4, 1.4)
	add_child(exit)
	for node in get_tree().get_nodes_in_group(SaveGame.GROUP):
		if is_ancestor_of(node):
			_keepers[node] = node.call("save_key")
	_put_back()
	get_tree().set_group(FloorTwoFronts.GROUP, "visible", false)
	# Once the collision's all in the tree.
	crew.bake.call_deferred()
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.populate()


func _exit_tree() -> void:
	remember()
	get_tree().set_group(FloorTwoFronts.GROUP, "visible", true)


## Built where it stands in the block, not off at the interiors' origin,
## and the block stays drawn round it.
func in_place() -> bool:
	return true


## The floor itself: well below it and you've got out (AreaLoader).
func floor_y() -> float:
	return SecondFloor.FLOOR_Y


func loading_line() -> String:
	return "Everything on this floor belongs to the Kings, including the floor"


## Where the player appears: on the gallery outside the stair doors, facing
## the Kings' post along it (KingsLanding), the Court over the atrium beside it.
## Or outside Sabo's, if that's where they've been, or down from Floor 3, at the
## foot of the barricade, facing out.
func arrival() -> Transform3D:
	if from_sabos:
		return global_transform * Sabos.outside()
	if from_stair3:
		return global_transform * Transform3D(Basis.IDENTITY, Vector3(-1.4, SecondFloor.FLOOR_Y + 0.1, FloorThreeStair.BARRICADE_Z - 1.6))
	var top := global_transform * KingsStair.frame()
	var local := Vector3(_door_mid(), KingsStair.TOP_Y + 0.1, KingsStair.FACADE_Z - 2.0)
	return Transform3D(Basis.looking_at(top.basis * Vector3(-1.0, 0.0, -0.45).normalized()), top * local)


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
	folk.settle_boxes()


static func _door_mid() -> float:
	return (KingsStair.F2_DOOR.x + KingsStair.F2_DOOR.y) / 2.0

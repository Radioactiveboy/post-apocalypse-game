class_name FloorTwo
extends Node3D
## Floor 2 of Happy Heights, loaded as its own area behind a loading screen
## (AreaLoader), so the block doesn't build it until someone goes up: the
## gallery right round the atrium, walkable like the first floor's. It's
## Kronos Kings turf; the only way up is their stair (KingsStair), and its
## doors on the west side lead back down.
##
## Unlike the other interiors it's built in place (in_place()), over the
## block, which stays drawn: Tower already draws Floor 2 and everything you
## see from it, down to the ground floor and its crowds, and KingsStair the
## gallery side of its doors. All this adds is what makes the floor
## walkable, SecondFloor's collision and lamps, and the way back down.
## Rebuilt on every visit; it keeps no state of its own.

const AREA := "floor_two"
const TITLE := "Happy Heights  //  Floor 2"
const SUBTITLE := "Kronos Kings territory"


func _ready() -> void:
	var gallery := SecondFloor.new()
	gallery.name = "Gallery"
	add_child(gallery)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Back to the Kings' stair"
	exit.target = "megablock"
	exit.transform = KingsStair.frame() * Transform3D(Basis.IDENTITY, Vector3(_door_mid(), KingsStair.TOP_Y, KingsStair.FACADE_Z - 0.7))
	exit.size = Vector3(KingsStair.F2_DOOR.y - KingsStair.F2_DOOR.x, 2.4, 1.4)
	add_child(exit)


## Built where it stands in the block, not off at the interiors' origin,
## and the block stays drawn round it.
func in_place() -> bool:
	return true


## Where the player appears: on the gallery outside the stair doors,
## facing the atrium.
func arrival() -> Transform3D:
	var stair := global_transform * KingsStair.frame()
	var local := Vector3(_door_mid(), KingsStair.TOP_Y + 0.1, KingsStair.FACADE_Z - 2.0)
	return Transform3D(Basis.looking_at(stair.basis * Vector3.FORWARD), stair * local)


static func _door_mid() -> float:
	return (KingsStair.F2_DOOR.x + KingsStair.F2_DOOR.y) / 2.0

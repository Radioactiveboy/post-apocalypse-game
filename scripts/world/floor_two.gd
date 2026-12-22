class_name FloorTwo
extends Node3D
## Floor 2 of Happy Heights, loaded as its own area behind a loading screen
## (AreaLoader), so the block doesn't build it until someone goes up: the
## gallery right round the atrium, walkable like the first floor's. It's
## Kronos Kings turf; the only way up is their stair (KingsStair), and its
## doors on the west side lead back down.
##
## Built at the block's own heights and frames, under a node lowered so the
## Floor 2 gallery is at this area's y = 0: Tower draws a few floors either
## side (Floor 1 to Floor 6, without the roof and screens), SecondFloor adds
## the collision and lamps, and KingsStair the gallery side of its doors.
## Down the shaft, the ground floor is a dim glow; up it, the tower goes on
## into the dark. Rebuilt on every visit; it keeps no state of its own.

const AREA := "floor_two"
const TITLE := "Happy Heights  //  Floor 2"
const SUBTITLE := "Kronos Kings territory"
## Tower floors drawn round the shaft, counting Floor 1 as the first.
const FLOORS_SHOWN := 6

var _block: Node3D


func _ready() -> void:
	_block = Node3D.new()
	_block.name = "Block"
	_block.position.y = -SecondFloor.FLOOR_Y
	add_child(_block)
	var tower := Tower.new()
	tower.name = "Tower"
	tower.base_y = FirstFloor.FLOOR_Y
	tower.floors = FLOORS_SHOWN
	tower.floor_height = Megablock.FLOOR_HEIGHT
	tower.shaft_half = Megablock.ATRIUM_HALF
	tower.facade_z = FirstFloor.FACADE_Z
	tower.extras = false
	_block.add_child(tower)
	var gallery := SecondFloor.new()
	gallery.name = "Gallery"
	_block.add_child(gallery)
	var doors := Node3D.new()
	doors.name = "KingsStairDoors"
	doors.transform = KingsStair.frame()
	_block.add_child(doors)
	KingsStair.build_f2_door(doors, false)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Back to the Kings' stair"
	exit.target = "megablock"
	exit.position = Vector3((KingsStair.F2_DOOR.x + KingsStair.F2_DOOR.y) / 2.0, KingsStair.TOP_Y, KingsStair.FACADE_Z - 0.7)
	exit.size = Vector3(KingsStair.F2_DOOR.y - KingsStair.F2_DOOR.x, 2.4, 1.4)
	doors.add_child(exit)
	_build_shaft()


## Where the player appears: on the gallery outside the stair doors,
## facing the atrium.
func arrival() -> Transform3D:
	var local := Vector3((KingsStair.F2_DOOR.x + KingsStair.F2_DOOR.y) / 2.0, KingsStair.TOP_Y + 0.1, KingsStair.FACADE_Z - 2.0)
	var stair := _block.global_transform * KingsStair.frame()
	return Transform3D(Basis.looking_at(stair.basis * Vector3.FORWARD), stair * local)


## What's down and up the shaft beyond the floors drawn: the ground floor's
## dim, warm concourse far below, and dark overhead.
func _build_shaft() -> void:
	var half := Megablock.ATRIUM_HALF
	var top := FirstFloor.FLOOR_Y + FLOORS_SHOWN * Megablock.FLOOR_HEIGHT
	var batch := MeshBatch.new()
	batch.box(MegablockKit.concrete_floor(), Vector3(half * 2.0 + 8.0, 0.2, half * 2.0 + 8.0), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, 0.0)), false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.025), 0.9), Vector3(half * 2.0 + 8.0, 0.3, half * 2.0 + 8.0), Transform3D(Basis.IDENTITY, Vector3(0.0, top + 0.15, 0.0)), false)
	# The ground floor's stalls and lamps, as glows through the haze.
	var rng := RandomNumberGenerator.new()
	rng.seed = 2020
	for i in 14:
		var spot := Vector3(rng.randf_range(-half + 2.0, half - 2.0), 0.02, rng.randf_range(-half + 2.0, half - 2.0))
		var tint := Color(1.0, 0.6, 0.3).lerp(Color(0.5, 0.8, 1.0), rng.randf() * 0.4)
		batch.box(MegablockKit.glow(tint, 1.2), Vector3(rng.randf_range(0.6, 2.4), 0.05, rng.randf_range(0.4, 1.2)), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), spot), false)
	# The concourse round the foot of the shaft, under the first-floor
	# gallery: shopfronts glowing in the dark.
	var wall_height := FirstFloor.FLOOR_Y - 0.5
	for side in 4:
		var frame := Megablock.side_frame(side)
		batch.box(MegablockKit.concrete(), Vector3(half * 2.0 + 4.0, wall_height, 0.3), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, wall_height / 2.0, half + 2.0)), false)
		var x := -half + rng.randf_range(1.0, 3.0)
		while x < half - 3.0:
			var width := rng.randf_range(3.0, 5.0)
			var tint := [Color(1.0, 0.55, 0.25), Color(0.4, 0.8, 1.0), Color(1.0, 0.3, 0.45), Color(0.95, 0.85, 0.5)][rng.randi() % 4] as Color
			batch.box(MegablockKit.glow(tint * 0.6, 1.0), Vector3(width, 2.4, 0.05), frame * Transform3D(Basis.IDENTITY, Vector3(x + width / 2.0, 1.4, half + 1.82)), false)
			batch.box(MegablockKit.glow(tint, 2.0), Vector3(width * 0.7, 0.4, 0.05), frame * Transform3D(Basis.IDENTITY, Vector3(x + width / 2.0, 3.2, half + 1.82)), false)
			x += width + rng.randf_range(1.5, 4.0)
	batch.build(_block, "Shaft", false)
	for spot: Vector3 in [Vector3(-8.0, 4.0, -8.0), Vector3(8.0, 4.0, 8.0), Vector3(6.0, 4.0, -9.0)]:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.62, 0.32)
		light.light_energy = 2.5
		light.omni_range = 14.0
		light.position = spot
		_block.add_child(light)

class_name FloorFourStair
extends BlockStair
## The stair from Floor 3 up to Floor 4, in from the west gallery and round
## from the back of the Boyz' rooms (BoyzFront's "Stair4"). Jakob's lot came
## down it. WayUp is the doors at the top, into FloorFour. The top landing is at
## Floor 4's height, and they open on its west gallery, on the Boyz' side of
## the welding.
##
## The same stair as the Kings' (BlockStair), in the west side's frame: +Z leads
## into the block, and y 0 is Floor 3.

## In the west side's frame.
const MIDDLE_X := (BoyzFront.STAIR_GATE.x + BoyzFront.STAIR_GATE.y) / 2.0
const FOOT_Z := 25.5
const INSIDE := Rect2(-16.25, 21.64, 7.7, 9.61)


func _init() -> void:
	transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(MIDDLE_X, 0.0, FOOT_Z))
	room = Rect2(INSIDE.position - Vector2(MIDDLE_X, FOOT_Z), INSIDE.size)
	side_way = Vector2(22.4, 25.4) - Vector2.ONE * FOOT_Z
	paint = Color(0.3, 0.33, 0.3)
	ground = ThirdFloor.FLOOR_Y


func _ready() -> void:
	super()
	_way_up()
	_dressing()
	_lights()


## On the top landing with your back to the doors, facing the stair.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, PI), top() + Vector3(0.0, 0.1, 0.7))


func _way_up() -> void:
	MegablockKit.wall_decal(self, "boyz_four", Vector3(top().x, TOP_Y + LINTEL + 0.54, front() + 0.004), RoomGrid.painted_size("boyz_four", 1.1), 0.0)
	var door := AreaDoor.new()
	door.name = "WayUp"
	door.label = "Go through to Floor 4"
	door.target = FloorFour.AREA
	door.position = top()
	door.size = Vector3(DOOR.y - DOOR.x, 2.4, 1.4)
	add_child(door)


## What they keep here, out of the way against the walls.
func _dressing() -> void:
	var batch := MeshBatch.new()
	BrutalistKit.sandbags(batch, Vector3(1.7, 0.0, front() + 0.35), Vector3(3.0, 0.0, front() + 0.35), 4)
	BrutalistKit.sandbags(batch, Vector3(-0.9, MID_Y, room.end.y - 0.4), Vector3(0.9, MID_Y, room.end.y - 0.4), 3)
	batch.build(self, "Sandbags", false)
	GrimeKit.model(self, "metal_stool_02", Vector3(1.0, 0.0, -0.6), 20.0)
	MegablockKit.crate(self, Vector3(2.5, 0.0, -0.55), 8.0, "military")
	MegablockKit.barrel(self, Vector3(2.7, 0.0, -1.5), 20.0)
	MegablockKit.crate(self, Vector3(2.55, MID_Y, room.end.y - 0.5), -6.0, "military")
	MegablockKit.wall_decal(self, "boyz_tag", Vector3(1.75, 1.15, -0.004), RoomGrid.painted_size("boyz_tag", 2.2), 180.0)
	MegablockKit.wall_decal(self, "boyz_mark", Vector3(-1.5, MID_Y + 1.9, room.end.y - 0.004), Vector2(1.6, 1.6), 180.0)
	MegablockKit.litter(self, Vector3(-0.6, 0.0, -1.8), 1.5, 14, 404)
	MegablockKit.litter(self, Vector3(-1.2, TOP_Y, -1.4), 1.2, 10, 405)
	MegablockKit.decal(self, "oil", Vector3(0.5, 0.03, -1.6), Vector3(1.6, 0.1, 1.2))


func _lights() -> void:
	for spot: Array in [
		[Vector3(0.0, 2.6, -1.8), Color(1.0, 0.65, 0.35), 1.2, 6.0, PracticalLight.Kind.STEADY],
		[Vector3(-1.6, MID_Y + 2.8, LANDING_Z + 1.1), Color(0.85, 0.95, 0.85), 1.3, 8.0, PracticalLight.Kind.FLUORESCENT],
		[Vector3(0.0, TOP_Y + 2.7, -1.2), Color(1.0, 0.45, 0.25), 1.6, 7.0, PracticalLight.Kind.STEADY],
	]:
		var light := OmniLight3D.new()
		light.position = spot[0]
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		add_child(PracticalLight.make(light, spot[4]))

class_name NorthDeck
extends RoomGrid
## The north of Floor 4 (FloorFour), and both sides of the weld. In the
## north side's frame: +Z leads away from the gallery, and x is the world's the
## other way about, so the Boyz' end, the west, is +X.
##
##   the Boyz' end (BoyzQuarter)
##     the mess      in from the gallery, and through it to the lifts
##     the lobby     three dead shafts (LiftCore)
##     the bunks     where the ones without families sleep, and the wash
##     4-01 .. 4-03  Jakob's flat, the children's, and old Nan Tallow's
##     control       looking out over the boilers
##     heat          number one, which has never gone out, and number two
##   the way through, and what it comes out in (Switchroom)
##     the run       two metres wide, behind the lift shafts
##     motor room    off it, and locked: what works the lifts (MotorRoom)
##     light         the switchroom for the whole lower block
##     fuse store    out onto the gallery the other side of the weld

const SIDE := 2
const HEIGHT := 3.2
## x ranges of the fronts, for FourthFloor.
const MESS_GATE := Vector2(-1.6, 2.4)
const FUSE_GATE := Vector2(-18.6, -16.6)
## Where the weld crosses the north gallery.
const WELD_X := -13.6
## The steel plate into the run, and its doorway.
const HATCH := Vector3(15.4, 0.0, 45.1)
## Along each room, what goes right up through the roof (PlantFittings.roof).
const CLEAR: Dictionary[String, Array] = {"Mess": [30.7, 31.1], "Heat": [21.4, 28.6], "Light": [-34.9, -25.6, -15.9]}
## The box of filters by it.
const FILTER_BOX := Vector3(13.9, 0.0, 44.2)


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, FourthFloor.FLOOR_Y, 0.0))
	areas = [
		["Mess", "hall", Rect2(-3.6, 21.4, 8.0, 12.0), HEIGHT],
		["LiftHall", "hall", Rect2(-3.6, 33.4, 8.0, 8.0), HEIGHT],
		["LiftLobby", "hall", Rect2(-7.6, 41.4, 15.0, 3.0), HEIGHT],
		["Bunks", "bunks", Rect2(-12.6, 21.4, 9.0, 14.0), HEIGHT],
		["Wash", "wash", Rect2(-12.6, 35.4, 9.0, 5.0), HEIGHT],
		["Flat4_01", "4-01", Rect2(4.4, 21.4, 6.0, 7.0), HEIGHT],
		["Flat4_02", "4-02", Rect2(10.4, 21.4, 6.0, 7.0), HEIGHT],
		["Flat4_03", "4-03", Rect2(16.4, 21.4, 6.0, 7.0), HEIGHT],
		["Row", "corridor", Rect2(4.4, 28.4, 18.0, 2.0), HEIGHT],
		["Control", "control", Rect2(4.4, 30.4, 9.0, 7.0), HEIGHT],
		["Pantry", "pantry", Rect2(4.4, 37.4, 9.0, 4.0), HEIGHT],
		["Heat", "heat", Rect2(13.4, 30.4, 22.0, 15.0), 6.4],
		["Hatch", "run", Rect2(13.4, 45.4, 3.0, 3.0), 2.5],
		["Run", "run", Rect2(-22.6, 48.4, 39.0, 2.0), 2.5],
		["Niche", "niche", Rect2(-3.6, 50.4, 5.0, 4.0), 2.5],
		["MotorRoom", "motor", MotorRoom.RECT, MotorRoom.HEIGHT],
		["Light", "light", Rect2(-36.6, 30.4, 22.0, 18.0), 5.4],
		["FuseStore", "fuse", Rect2(-24.6, 21.4, 10.0, 9.0), HEIGHT],
	]
	doors = [
		[across_z(MESS_GATE.x, MESS_GATE.y, 21.4), "gate"],
		[across_z(FUSE_GATE.x, FUSE_GATE.y, 21.4), "gate"],
		[across_x(-3.6, 26.4, 28.4), "door"],
		[across_z(-9.6, -7.6, 35.4), "door"],
		[across_x(-3.6, 37.4, 39.4), "door"],
		[across_x(4.4, 28.4, 30.4), "gate"],
		[across_z(6.4, 8.4, 28.4), "door"],
		[across_z(12.4, 14.4, 28.4), "door"],
		[across_z(18.4, 20.4, 28.4), "door"],
		[across_z(5.4, 7.4, 30.4), "door"],
		[across_x(4.4, 38.4, 40.4), "door"],
		[across_z(16.4, 19.4, 30.4), "gate"],
		[across_z(14.4, 16.4, 45.4), "door"],
		[across_z(2.4, 6.4, LiftCore.FRONT_Z), "open"],  # Lift 1 (LiftLanding walls it)
		[across_z(-1.6, 0.4, 50.4), "gate"],
		[across_z(MotorRoom.DOOR.x, MotorRoom.DOOR.y, 50.4), "door"],
		[across_z(-21.6, -19.6, 48.4), "door"],
		[across_z(-21.6, -19.6, 30.4), "door"],
	]


func _ready() -> void:
	main_pipe = FloorGrime.iron(Color(0.44, 0.39, 0.36))
	lay_out()
	for i in areas.size():
		shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
		if areas[i][0] in ["Row", "Run"]:
			corridor(i)
	BoyzQuarter.dress(self)
	Switchroom.dress(self)
	MotorRoom.dress(self)
	for i in areas.size():
		PlantFittings.roof(self, i, 4620 + i, CLEAR.get(areas[i][0], []), height(i) < 4.0)
		if areas[i][0] == "LiftLobby":
			continue
		var r := rect(i).grow(-0.35)
		FloorGrime.strew(self, i, r, int(r.get_area() * (0.25 if areas[i][0] in ["Heat", "Light"] else 0.5)), 4600 + i)
	finish()


## As above: the room's batch nearest `pos`, in one breath.
func batch(area: String, pos: Vector3) -> MeshBatch:
	return batch_at(index_of(area), pos)

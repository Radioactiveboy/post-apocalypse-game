class_name FloorFourStair
extends Node3D
## The stair from Floor 3 up to Floor 4, in from the west gallery and round
## from the back of the Boyz' rooms (BoyzFront's "Stair4"). Jakob's lot came
## down it. You go up to the half landing, round the post they keep there, and
## back over your own head to the top, where there's a door and it's shut:
## there's no Floor 4 yet, and WayUp is the door to it when there is. The top
## landing is at Floor 4's height, and the door opens on its west gallery.
##
## Built like FloorThreeStair, in the west side's frame: +Z leads into the
## block, and y 0 is Floor 3.

const FLIGHT_X := Vector2(-14.4, -10.4)
const HALL_X := Vector2(-16.4, -8.4)
const FOOT_Z := 25.0
const STEPS := 12
const RISE := 1.0 / 6.0
const TREAD := 0.3
const LANDING_Z := FOOT_Z + STEPS * TREAD
const BACK_Z := 33.4
const LANDING_Y := STEPS * RISE
## The second flight, back the way you came and up against the wall.
const BACK_X := Vector2(-16.35, -14.6)
const TOP_Y := LANDING_Y * 2.0
## Over the way through from the Boyz' rooms.
const TOP_X := Vector2(-16.35, -14.2)
const FRONT_Z := 21.4
const DOOR_X := Vector2(-16.2, -14.2)
## Where the top door goes: FloorFour.AREA once it can be opened, with no
## SHUT. Empty, it stays shut.
const LEADS_TO := ""
const SHUT := "Plate, and somebody's been round the edge of it with a torch, three times over. There's a light on underneath. You knock, and somebody turns it off. Not yet, then."


func _init() -> void:
	transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)


func _ready() -> void:
	_flight()
	_second_flight()
	_post()
	_way_up()
	_dressing()


## On the top landing with your back to the door, facing down the stair.
func top() -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3((DOOR_X.x + DOOR_X.y) / 2.0, TOP_Y + 0.1, FRONT_Z + 1.5))


func _flight() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var wide := FLIGHT_X.y - FLIGHT_X.x
	var x := (FLIGHT_X.x + FLIGHT_X.y) / 2.0
	for k in STEPS:
		var top := RISE * (k + 1)
		batch.box_at(MegablockKit.concrete_floor(), Vector3(wide, top, TREAD), Vector3(x, top / 2.0, FOOT_Z + TREAD * (k + 0.5)), false)
		batch.box_at(FurnitureKit.black_iron(), Vector3(wide, 0.03, 0.04), Vector3(x, top - 0.012, FOOT_Z + TREAD * k + 0.018), false)
	# You walk up a slope laid along the steps.
	var run := Vector2(STEPS * TREAD, LANDING_Y)
	var tilt := Basis(Vector3.RIGHT, -atan2(run.y, run.x))
	batch.add_solid(Vector3(wide, 0.3, run.length()), Transform3D(tilt, Vector3(x, LANDING_Y / 2.0, FOOT_Z + run.x / 2.0) - tilt.y * 0.15))
	var deep := BACK_Z - LANDING_Z
	batch.box_at(concrete, Vector3(HALL_X.y - HALL_X.x - 0.3, LANDING_Y, deep - 0.15), Vector3((HALL_X.x + HALL_X.y) / 2.0, LANDING_Y / 2.0, LANDING_Z + deep / 2.0 - 0.07))
	for s: float in [FLIGHT_X.y + 0.1]:
		var profile := PackedVector2Array([Vector2(FOOT_Z - 0.1, 0.0), Vector2(LANDING_Z, 0.0), Vector2(LANDING_Z, LANDING_Y + 0.95), Vector2(FOOT_Z - 0.1, 0.95)])
		batch.prism(concrete, profile, 0.2, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(s, 0.0, 0.0)), false)
		batch.add_solid(Vector3(0.2, LANDING_Y + 1.0, LANDING_Z - FOOT_Z), Transform3D(Basis.IDENTITY, Vector3(s, (LANDING_Y + 1.0) / 2.0, (FOOT_Z + LANDING_Z) / 2.0)))
	batch.build(self, "Flight", false)


## From the half landing to the top, solid to the floor.
func _second_flight() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var wide := BACK_X.y - BACK_X.x
	var x := (BACK_X.x + BACK_X.y) / 2.0
	for k in STEPS:
		var top := LANDING_Y + RISE * (k + 1)
		batch.box_at(MegablockKit.concrete_floor(), Vector3(wide, top, TREAD), Vector3(x, top / 2.0, LANDING_Z - TREAD * (k + 0.5)), false)
		batch.box_at(FurnitureKit.black_iron(), Vector3(wide, 0.03, 0.04), Vector3(x, top - 0.012, LANDING_Z - TREAD * k - 0.018), false)
	var run := Vector2(STEPS * TREAD, LANDING_Y)
	var tilt := Basis(Vector3.RIGHT, atan2(run.y, run.x))
	batch.add_solid(Vector3(wide, 0.3, run.length()), Transform3D(tilt, Vector3(x, LANDING_Y * 1.5, FOOT_Z + run.x / 2.0) - tilt.y * 0.15))
	batch.add_solid(Vector3(wide, LANDING_Y, run.x), Transform3D(Basis.IDENTITY, Vector3(x, LANDING_Y / 2.0, FOOT_Z + run.x / 2.0)))
	batch.add_solid(Vector3(wide, TOP_Y - 0.1, 0.2), Transform3D(Basis.IDENTITY, Vector3(x, TOP_Y / 2.0 - 0.05, FOOT_Z + 0.1)))
	# The wall between the two flights, breast high from the upper one.
	var profile := PackedVector2Array([Vector2(FOOT_Z - 0.1, 0.0), Vector2(LANDING_Z, 0.0), Vector2(LANDING_Z, LANDING_Y + 0.95), Vector2(FOOT_Z - 0.1, TOP_Y + 0.95)])
	batch.prism(concrete, profile, 0.2, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(FLIGHT_X.x - 0.1, 0.0, 0.0)))
	# The top landing, and its rail.
	batch.box_at(concrete, Vector3(TOP_X.y - TOP_X.x, 0.25, FOOT_Z - FRONT_Z), Vector3((TOP_X.x + TOP_X.y) / 2.0, TOP_Y - 0.125, (FOOT_Z + FRONT_Z) / 2.0))
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.02, 0.22, FOOT_Z - FRONT_Z), Vector3(TOP_X.y + 0.011, TOP_Y - 0.13, (FOOT_Z + FRONT_Z) / 2.0), false)
	var iron := FurnitureKit.black_iron()
	var edge := TOP_X.y - 0.06
	for y: float in [0.35, 0.7, 1.05]:
		batch.rod(iron, 0.022, Vector3(edge, TOP_Y + y, FRONT_Z + 0.1), Vector3(edge, TOP_Y + y, FOOT_Z - 0.05), true)
	for k in 5:
		var z := lerpf(FRONT_Z + 0.25, FOOT_Z - 0.05, k / 4.0)
		batch.rod(iron, 0.026, Vector3(edge, TOP_Y, z), Vector3(edge, TOP_Y + 1.05, z), true)
	batch.add_solid(Vector3(0.1, 1.1, FOOT_Z - FRONT_Z), Transform3D(Basis.IDENTITY, Vector3(edge, TOP_Y + 0.55, (FOOT_Z + FRONT_Z) / 2.0)))
	batch.build(self, "SecondFlight", false)


## What they've put across the half landing. There's a way round it, which you
## have to go round slowly and with your side to them.
func _post() -> void:
	FurnitureKit.plate_barricade(self, Vector3(FLIGHT_X.x - 0.05, LANDING_Y, LANDING_Z + 1.0), 90.0, 1.9, 2.0, 41)
	FurnitureKit.plate_barricade(self, Vector3(-9.6, LANDING_Y, LANDING_Z + 1.5), 180.0, 2.2, 1.5, 42)
	var batch := MeshBatch.new()
	BrutalistKit.sandbags(batch, Vector3(-13.2, LANDING_Y, LANDING_Z + 1.2), Vector3(-11.9, LANDING_Y, LANDING_Z + 1.2), 5)
	# The door that was here, off its hinges.
	var leant := Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(-10.2, LANDING_Y + 1.24, BACK_Z - 0.42))
	batch.bevel_box(GrimeMaterials.rusted_metal(), Vector3(2.2, 2.5, 0.12), leant, 0.02)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.24, 0.3, 0.27)), Vector3(1.6, 1.0, 0.05), leant * Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0.05, 0.45, -0.08)), 0.01, false)
	for y: float in [-0.75, -0.15, 1.0]:
		batch.box(FurnitureKit.black_iron(), Vector3(2.3, 0.1, 0.06), leant * Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.08)), false)
	batch.build(self, "Post", false)
	GrimeKit.model(self, "metal_stool_02", Vector3(-12.6, LANDING_Y, LANDING_Z + 2.3), 0.0)
	MegablockKit.crate(self, Vector3(-13.3, LANDING_Y, BACK_Z - 0.6), 8.0, "military")
	MegablockKit.wall_decal(self, "boyz_four", Vector3(-15.2, LANDING_Y + 1.9, BACK_Z - 0.17), RoomGrid.painted_size("boyz_four", 1.7), 180.0)


func _way_up() -> void:
	var batch := MeshBatch.new()
	var x := (DOOR_X.x + DOOR_X.y) / 2.0
	var z := FRONT_Z + 0.2
	var iron := FurnitureKit.black_iron()
	batch.bevel_box(GrimeMaterials.rusted_metal(), Vector3(1.7, 2.25, 0.1), Transform3D(Basis.IDENTITY, Vector3(x, TOP_Y + 1.13, z)), 0.02)
	for s: float in [-0.92, 0.92]:
		batch.box_at(iron, Vector3(0.14, 2.4, 0.2), Vector3(x + s, TOP_Y + 1.2, z), false)
	batch.box_at(iron, Vector3(1.98, 0.14, 0.2), Vector3(x, TOP_Y + 2.36, z), false)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.3, 0.33, 0.35)), Vector3(1.2, 0.8, 0.04), Transform3D(Basis(Vector3.BACK, -0.04), Vector3(x - 0.05, TOP_Y + 0.75, z + 0.07)), 0.01, false)
	for k in 10:
		batch.box_at(iron, Vector3(0.05, 0.05, 0.05), Vector3(x + (-0.74 if k < 5 else 0.74), TOP_Y + 0.25 + (k % 5) * 0.44, z + 0.06), false)
	batch.box_at(MegablockKit.flat(Color(0.01, 0.01, 0.01)), Vector3(0.34, 0.07, 0.02), Vector3(x, TOP_Y + 1.62, z + 0.052), false)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.78, 0.45), 2.2), Vector3(1.5, 0.02, 0.02), Vector3(x, TOP_Y + 0.012, z + 0.056), false)
	batch.build(self, "TopDoor", false)
	UnclaimedKit.words(self, "4", Vector3(x, TOP_Y + 1.95, z + 0.06), 0.0, 0.34, SealedLifts.YELLOW, UnclaimedKit.STENCIL)
	GrimeKit.cage_lamp(self, Vector3(-15.3, BoyzFront.STAIR_HEIGHT - 0.05, FRONT_Z + 1.9), Color(1.0, 0.35, 0.15))
	var door := AreaDoor.new()
	door.name = "WayUp"
	door.label = "Go through to Floor 4"
	door.target = LEADS_TO
	door.locked_message = SHUT if LEADS_TO == "" else ""
	door.position = Vector3(x, TOP_Y, z + 0.6)
	door.size = Vector3(1.8, 2.2, 1.2)
	add_child(door)


func _dressing() -> void:
	var batch := MeshBatch.new()
	BrutalistKit.sandbags(batch, Vector3(-10.0, 0.0, 23.2), Vector3(-8.9, 0.0, 23.2), 5)
	batch.build(self, "Sandbags", false)
	MegablockKit.wall_decal(self, "boyz_tag", Vector3(HALL_X.y - 0.17, 1.8, 28.0), RoomGrid.painted_size("boyz_tag", 3.0), -90.0)
	MegablockKit.wall_decal(self, "boyz_mark", Vector3(-12.9, LANDING_Y + 2.5, BACK_Z - 0.17), Vector2(1.6, 1.6), 180.0)
	GrimeKit.model(self, "metal_stool_02", Vector3(-9.3, 0.0, 24.6), 0.0)
	MegablockKit.crate(self, Vector3(-9.2, 0.0, 26.2), 8.0, "military")
	MegablockKit.litter(self, Vector3(-12.4, 0.0, 23.4), 2.0, 24, 404)
	for spot: Array in [[Vector3(-12.4, 3.2, 23.6), Color(0.5, 1.0, 0.8), 1.2, 7.0, PracticalLight.Kind.FLUORESCENT]]:
		var light := OmniLight3D.new()
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		light.position = spot[0]
		add_child(PracticalLight.make(light, spot[4]))
	GrimeKit.cage_lamp(self, Vector3(-12.1, BoyzFront.STAIR_HEIGHT - 0.05, LANDING_Z + 2.0), Color(1.0, 0.35, 0.15))

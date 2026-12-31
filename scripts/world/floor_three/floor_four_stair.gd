class_name FloorFourStair
extends Node3D
## The stair from Floor 3 up to Floor 4, in from the west gallery and round
## from the back of the Boyz' rooms (BoyzFront's "Stair4"). Jakob's lot came
## down it, and whatever they left up there, they've shut a door on it. You
## can climb to the half landing and no further: there's no Floor 4 yet, and
## WayUp is the door to it when there is.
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
const BARRICADE_Z := LANDING_Z + 1.9
const SHUT := "The door's plated on this side and hot to the touch. Somebody's welded it, and then gone over the weld. The Boyz came down from four and they don't mean to go back up. Not yet, then."


func _init() -> void:
	transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3.ZERO)


func _ready() -> void:
	_flight()
	_barricade()
	_dressing()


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
	for s: float in [FLIGHT_X.x - 0.1, FLIGHT_X.y + 0.1]:
		var profile := PackedVector2Array([Vector2(FOOT_Z - 0.1, 0.0), Vector2(LANDING_Z, 0.0), Vector2(LANDING_Z, LANDING_Y + 0.95), Vector2(FOOT_Z - 0.1, 0.95)])
		batch.prism(concrete, profile, 0.2, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(s, 0.0, 0.0)), false)
		batch.add_solid(Vector3(0.2, LANDING_Y + 1.0, LANDING_Z - FOOT_Z), Transform3D(Basis.IDENTITY, Vector3(s, (LANDING_Y + 1.0) / 2.0, (FOOT_Z + LANDING_Z) / 2.0)))
	# The next flight, going back over your head to the left.
	batch.box(concrete, Vector3(1.9, 0.3, 4.4), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(-15.3, LANDING_Y + 2.7, LANDING_Z + 0.6)), false)
	batch.build(self, "Flight", false)


## Plate, sandbags and a door with a bar across it, on the half landing.
func _barricade() -> void:
	FurnitureKit.plate_barricade(self, Vector3(-14.7, LANDING_Y, BARRICADE_Z), 180.0, 3.0, 2.3, 41)
	FurnitureKit.plate_barricade(self, Vector3(-9.8, LANDING_Y, BARRICADE_Z), 180.0, 2.5, 2.3, 42)
	var batch := MeshBatch.new()
	var door_x := -12.1
	batch.bevel_box(GrimeMaterials.rusted_metal(), Vector3(2.2, 2.5, 0.12), Transform3D(Basis.IDENTITY, Vector3(door_x, LANDING_Y + 1.25, BARRICADE_Z)), 0.02)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.24, 0.3, 0.27)), Vector3(1.6, 1.0, 0.05), Transform3D(Basis(Vector3.BACK, 0.03), Vector3(door_x + 0.05, LANDING_Y + 1.7, BARRICADE_Z - 0.08)), 0.01, false)
	for y: float in [0.5, 1.1, 2.2]:
		batch.box(FurnitureKit.black_iron(), Vector3(2.5, 0.12, 0.08), Transform3D(Basis(Vector3.BACK, 0.02 * (y - 1.0)), Vector3(door_x, LANDING_Y + y, BARRICADE_Z - 0.13)), false)
	for k in 12:
		batch.box_at(MegablockKit.flat(Color(0.2, 0.17, 0.15), 0.5, 0.7), Vector3(0.05, 0.09, 0.05), Vector3(door_x + (-1.1 if k < 6 else 1.1), LANDING_Y + 0.3 + (k % 6) * 0.38, BARRICADE_Z - 0.08), false)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.35, 0.1), 2.0), Vector3(2.0, 0.025, 0.02), Vector3(door_x, LANDING_Y + 0.02, BARRICADE_Z - 0.07), false)
	BrutalistKit.razor_wire(batch, Vector3(HALL_X.x + 0.3, LANDING_Y + 2.7, BARRICADE_Z), Vector3(HALL_X.y - 0.3, LANDING_Y + 2.75, BARRICADE_Z), 0.3)
	for x: Array in [[-16.0, -13.6], [-10.8, -8.8]]:
		BrutalistKit.sandbags(batch, Vector3(x[0], LANDING_Y, LANDING_Z + 0.8), Vector3(x[1], LANDING_Y, LANDING_Z + 0.8), 4)
	batch.build(self, "Barricade", false)
	MegablockKit.wall_decal(self, "boyz_four", Vector3(door_x + 0.05, LANDING_Y + 1.7, BARRICADE_Z - 0.115), RoomGrid.painted_size("boyz_four", 1.35), 180.0)
	var door := AreaDoor.new()
	door.name = "WayUp"
	door.label = "Climb to Floor 4"
	door.locked_message = SHUT
	door.position = Vector3(door_x, LANDING_Y, BARRICADE_Z - 0.7)
	door.size = Vector3(2.4, 2.2, 1.2)
	add_child(door)


func _dressing() -> void:
	var batch := MeshBatch.new()
	BrutalistKit.sandbags(batch, Vector3(-16.0, 0.0, 23.4), Vector3(-14.2, 0.0, 23.4), 5)
	batch.build(self, "Sandbags", false)
	MegablockKit.wall_decal(self, "boyz_tag", Vector3(HALL_X.y - 0.17, 1.8, 28.0), RoomGrid.painted_size("boyz_tag", 3.0), -90.0)
	MegablockKit.wall_decal(self, "boyz_mark", Vector3(-12.4, LANDING_Y + 2.3, BACK_Z - 0.17), Vector2(1.8, 1.8), 180.0)
	GrimeKit.model(self, "metal_stool_02", Vector3(-9.3, 0.0, 24.6), 0.0)
	MegablockKit.crate(self, Vector3(-9.2, 0.0, 26.2), 8.0, "military")
	MegablockKit.litter(self, Vector3(-12.4, 0.0, 23.4), 2.0, 24, 404)
	for spot: Array in [[Vector3(-12.4, 3.2, 23.6), Color(0.5, 1.0, 0.8), 1.2, 7.0, PracticalLight.Kind.FLUORESCENT], [Vector3(-12.1, LANDING_Y + 2.7, LANDING_Z + 0.4), Color(1.0, 0.4, 0.2), 1.5, 6.5, PracticalLight.Kind.STEADY]]:
		var light := OmniLight3D.new()
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		light.position = spot[0]
		add_child(PracticalLight.make(light, spot[4]))
	GrimeKit.cage_lamp(self, Vector3(-12.1, LANDING_Y + 3.0, BARRICADE_Z - 0.3), Color(1.0, 0.35, 0.15))

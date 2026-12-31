class_name FloorThreeStair
extends Node3D
## The stair from Floor 2 up to Floor 3, through the south fronts (GAP), and
## why nobody's using it: the Kronos Kings hold this end of it and somebody
## else holds the other. A gate in a barricade across the hall, and the stair
## behind it (ThreeWell), with whatever's going on up there heard and seen over
## the top. The Kings on it will let you
## through once you've told Brick you're going (StairUp), and the climb past
## the rest of what they've put in the way is the ride up to FloorThree
## (StairClimb).
##
## Built in the south side's frame, like KingsStair in the west's: local +Z
## leads into the block, and local y 0 is Floor 2.

const SIDE := 0
## The way in through the fronts, for SecondFloor.FACADE_OPENINGS.
const GAP := Vector2(-2.0, 1.0)
const HALL_X := Vector2(-4.4, 3.4)
const FRONT_Z := 21.4
## The hall in front of the stair (ThreeWell) stops where it starts.
const BACK_Z := ThreeWell.FOOT_Z
const LANDING_Y := ThreeWell.LANDING_Y
const HEIGHT := 3.7
const LID_Y := 5.6
const WALL := 0.3
## The gate, hung on its left, in line with the bottom flight.
const GATE_X := Vector2(-2.6, -0.45)
const GATE_TALL := 2.2
const BARRICADE_Z := 25.1
## Brick's said you can go up (FloorTwoLines), and that you're asking now.
const UP_FLAG := "kings_three_up"
const ASKED_FLAG := "kings_three_asked"
## Seconds between one lot of trouble upstairs and the next.
const TROUBLE_GAP := Vector2(6.0, 17.0)
const SOUNDS := ["distant_boom", "distant_clang_1", "distant_clang_2", "distant_boom", "distant_clang_3"]


## The way through the plate, by leave of whoever's minding it: Brick, while
## he's on his feet.
class StairUp:
	extends AreaDoor

	func interact(player: Node) -> void:
		var crew := KingsCrew.find(get_tree())
		var brick := crew.get_node_or_null("F2StairLeft") as KingsSentry if crew else null
		if brick == null or not brick.is_up() or DialogueState.has_flag(UP_FLAG):
			super.interact(player)
			return
		if brick.in_conversation or brick.is_brawling():
			return
		DialogueState.set_flag(ASKED_FLAG)
		DialogueBox.open_for(brick, player)
		DialogueState.clear_flag(ASKED_FLAG)


## Only the hall and the barricade, for StairClimb: Floor 3 has the stair.
var filmed := false
var gate: Node3D

var _flash: OmniLight3D
var _noise: AudioStreamPlayer3D
var _next := 4.0
var _concrete: Material


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, SecondFloor.FLOOR_Y, 0.0))


func _ready() -> void:
	_concrete = MegablockKit.concrete()
	_shell()
	_barricades()
	_dressing()
	set_process(not filmed)
	if not filmed:
		_stair()
		_trouble()


func _shell() -> void:
	var batch := MeshBatch.new()
	var mid_x := (HALL_X.x + HALL_X.y) / 2.0
	var wide := HALL_X.y - HALL_X.x
	# Thicker, like RoomGrid's, to stand clear of the block's front.
	var thick := WALL + RoomGrid.FRONT_SKIN
	var front := FRONT_Z + RoomGrid.FRONT_SKIN / 2.0
	var mid_z := (FRONT_Z + BACK_Z) / 2.0
	var deep := BACK_Z - FRONT_Z
	batch.box_at(GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT), Vector3(wide, 0.02, deep), Vector3(mid_x, 0.012, mid_z), false)
	batch.add_solid(Vector3(wide, 0.5, deep), Transform3D(Basis.IDENTITY, Vector3(mid_x, -0.25, mid_z)))
	batch.box_at(_concrete, Vector3(wide + 0.6, 0.28, deep), Vector3(mid_x, HEIGHT + 0.14, mid_z))
	for x: float in [HALL_X.x - WALL / 2.0, HALL_X.y + WALL / 2.0]:
		batch.box_at(_concrete, Vector3(WALL, HEIGHT, deep), Vector3(x, HEIGHT / 2.0, mid_z))
	# Across the back, either side of the stair.
	for side: Array in [[HALL_X.x, ThreeWell.SIDES.x], [ThreeWell.LOW_X.y - 0.02, HALL_X.y]]:
		batch.box_at(_concrete, Vector3(side[1] - side[0], HEIGHT, 0.1), Vector3((side[0] + side[1]) / 2.0, HEIGHT / 2.0, BACK_Z - 0.05), false)
	# The back of the fronts, and over the way in.
	for span in FirstFloor.spans_between(HALL_X.x, HALL_X.y, [GAP] as Array[Vector2]):
		batch.box_at(_concrete, Vector3(span.y - span.x, HEIGHT, thick), Vector3((span.x + span.y) / 2.0, HEIGHT / 2.0, front))
	batch.box_at(_concrete, Vector3(GAP.y - GAP.x, HEIGHT - 2.5, thick), Vector3((GAP.x + GAP.y) / 2.0, (HEIGHT + 2.5) / 2.0, front))
	FloorGrime.coat_floor(batch, Vector2(wide, deep), Vector3(mid_x, 0.022, mid_z))
	FloorGrime.coat_ceiling(batch, Vector2(wide, deep), Vector3(mid_x, HEIGHT, mid_z))
	FloorGrime.coat_wall(batch, Vector2(deep, HEIGHT), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(HALL_X.x, HEIGHT / 2.0, mid_z)))
	FloorGrime.coat_wall(batch, Vector2(deep, HEIGHT), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(HALL_X.y, HEIGHT / 2.0, mid_z)))
	# Nobody gets past the barricade.
	batch.add_solid(Vector3(wide, HEIGHT, 0.7), Transform3D(Basis.IDENTITY, Vector3(mid_x, HEIGHT / 2.0, BARRICADE_Z + 0.35)))
	batch.build(self, "Shell", false)


## The stair itself, and a dark lid where Floor 3 would be.
func _stair() -> void:
	var well := ThreeWell.new()
	well.name = "Well"
	add_child(well)
	var batch := MeshBatch.new()
	var hole := ThreeWell.HOLE
	var dark := MegablockKit.flat(Color(0.05, 0.043, 0.04), 0.95)
	var middle := hole.get_center()
	batch.box_at(dark, Vector3(hole.size.x + 0.6, 0.1, hole.size.y + 0.4), Vector3(middle.x, LID_Y, middle.y), false)
	for x: float in [hole.position.x - 0.2, hole.end.x + 0.2]:
		batch.box_at(dark, Vector3(0.1, LID_Y - HEIGHT, hole.size.y), Vector3(x, (LID_Y + HEIGHT) / 2.0, middle.y), false)
	for z: float in [hole.position.y - 0.05, hole.end.y + 0.05]:
		batch.box_at(dark, Vector3(hole.size.x + 0.6, LID_Y - HEIGHT, 0.1), Vector3(middle.x, (LID_Y + HEIGHT) / 2.0, z), false)
	batch.build(self, "Lid", false)


func _barricades() -> void:
	# Lengths of plate either side, and the Kings' gate between.
	FurnitureKit.plate_barricade(self, Vector3(-3.56, 0.0, BARRICADE_Z), 180.0, 1.6, 2.3, 31)
	FurnitureKit.plate_barricade(self, Vector3(2.35, 0.0, BARRICADE_Z + 0.1), 182.0, 2.1, 2.0, 32)
	_hang_gate()
	var batch := MeshBatch.new()
	var paint := FurnitureKit.paint(Color(0.45, 0.42, 0.36))
	# What's stuffed in beside it: a wardrobe on its end, a fridge, a door.
	batch.bevel_box(Scenery.wood(Color(0.36, 0.26, 0.18)), Vector3(0.9, 2.05, 0.5), Transform3D(Basis.from_euler(Vector3(0.03, 0.1, -0.06)), Vector3(0.24, 1.03, BARRICADE_Z)), 0.02, false)
	batch.rod(FurnitureKit.bright_metal(), 0.015, Vector3(0.3, 1.0, BARRICADE_Z - 0.3), Vector3(0.33, 1.3, BARRICADE_Z - 0.3))
	batch.bevel_box(paint, Vector3(0.7, 1.5, 0.6), Transform3D(Basis.from_euler(Vector3(0.0, -0.1, 0.05)), Vector3(1.05, 0.76, BARRICADE_Z - 0.05)), 0.05, false)
	batch.box(Scenery.wood(Color(0.3, 0.32, 0.3)), Vector3(0.85, 2.0, 0.06), Transform3D(Basis.from_euler(Vector3(-0.22, 0.1, 0.25)), Vector3(1.2, 1.05, BARRICADE_Z - 0.55)), false)
	for x: float in [-3.9, 0.35, 2.0, 3.0]:
		batch.rod(MegablockKit.rusted_metal(), 0.035, Vector3(x, 0.1, BARRICADE_Z - 0.95), Vector3(x + 0.1, 1.7, BARRICADE_Z - 0.12), true)
	# A girder across over the lot, for the wire to lie on.
	var over := 2.5
	batch.bevel_box(GrimeMaterials.rusted_metal(), Vector3(HALL_X.y - HALL_X.x, 0.16, 0.2), Transform3D(Basis.IDENTITY, Vector3((HALL_X.x + HALL_X.y) / 2.0, over, BARRICADE_Z + 0.12)), 0.01, false)
	for x: float in [GATE_X.x - 0.12, GATE_X.y + 0.12]:
		batch.bevel_box(GrimeMaterials.rusted_metal(), Vector3(0.14, over, 0.18), Transform3D(Basis.IDENTITY, Vector3(x, over / 2.0, BARRICADE_Z + 0.12)), 0.01, false)
	BrutalistKit.razor_wire(batch, Vector3(HALL_X.x + 0.2, over + 0.33, BARRICADE_Z + 0.12), Vector3(HALL_X.y - 0.2, over + 0.33, BARRICADE_Z + 0.12), 0.25)
	batch.build(self, "Barricade", false)
	if filmed:
		return
	var door := StairUp.new()
	door.name = "WayUp"
	door.label = "Climb to Floor 3"
	door.target = FloorThree.AREA
	door.position = Vector3((GATE_X.x + GATE_X.y) / 2.0, 0.0, BARRICADE_Z - 0.7)
	door.size = Vector3(GATE_X.y - GATE_X.x, 2.2, 1.2)
	add_child(door)


## A sheet of plate on a frame, hung by its left side. StairClimb swings it.
func _hang_gate() -> void:
	gate = Node3D.new()
	gate.name = "Gate"
	gate.position = Vector3(GATE_X.x, 0.0, BARRICADE_Z)
	add_child(gate)
	var batch := MeshBatch.new()
	var wide := GATE_X.y - GATE_X.x
	var rust := GrimeMaterials.rusted_metal()
	for k in 3:
		var w := wide / 3.0
		batch.bevel_box([rust, FurnitureKit.paint(Color(0.32, 0.34, 0.3)), GrimeMaterials.container_metal(Color(0.55, 0.3, 0.22))][k], Vector3(w + 0.03, GATE_TALL - 0.06 * k, 0.035), Transform3D(Basis(Vector3.BACK, 0.012 * (k - 1)), Vector3(w * (k + 0.5), 0.06 + GATE_TALL / 2.0, -0.02 * (k % 2))), 0.008, false)
	for y: float in [0.3, GATE_TALL - 0.25]:
		batch.bevel_box(rust, Vector3(wide, 0.1, 0.06), Transform3D(Basis.IDENTITY, Vector3(wide / 2.0, y, 0.06)), 0.01, false)
		batch.cylinder(FurnitureKit.black_iron(), 0.04, 0.22, Transform3D(Basis.IDENTITY, Vector3(-0.02, y, 0.03)), true, false, 10)
	var brace := Vector3(wide - 0.1, GATE_TALL - 0.3, 0.06) - Vector3(0.1, 0.35, 0.06)
	batch.bevel_box(rust, Vector3(brace.length(), 0.09, 0.05), Transform3D(Basis(Vector3.BACK, atan2(brace.y, brace.x)), Vector3(wide / 2.0, GATE_TALL / 2.0 + 0.02, 0.06)), 0.01, false)
	# A bar to pull it by.
	batch.rod(FurnitureKit.bright_metal(), 0.018, Vector3(wide - 0.16, 0.95, -0.09), Vector3(wide - 0.16, 1.3, -0.09), true)
	for k in 8:
		var x := 0.14 + k * (wide - 0.28) / 7.0
		batch.rod(rust, 0.011, Vector3(x, GATE_TALL - 0.1, 0.03), Vector3(x + 0.05 * (k % 3 - 1), GATE_TALL + 0.2, 0.05))
	batch.build(gate, "Plate", false)
	MegablockKit.wall_decal(gate, "kings_3_shut", Vector3(wide / 2.0, 1.25, -0.062), RoomGrid.painted_size("kings_3_shut", 1.6), 180.0)


func _dressing() -> void:
	var batch := MeshBatch.new()
	for x: Array in [[-4.2, -3.1], [1.9, 3.0]]:
		BrutalistKit.sandbags(batch, Vector3(x[0], 0.0, 23.0), Vector3(x[1], 0.0, 23.0), 3)
	batch.build(self, "Sandbags", false)
	MegablockKit.crate(self, Vector3(2.9, 0.0, 22.0), 12.0, "military")
	GrimeKit.model(self, "metal_stool_01", Vector3(-3.7, 0.0, 22.2), 0.0)
	GrimeKit.model(self, "portable_searchlight", Vector3(-3.95, 0.0, 24.3), 160.0)
	var out := WALL / 2.0 + 0.012
	MegablockKit.wall_decal(self, "kings_three", Vector3(HALL_X.x + 0.012, 1.7, 23.4), Vector2(2.6, 1.6), 90.0)
	MegablockKit.wall_decal(self, "kings_crown", Vector3(HALL_X.y - 0.012, 1.8, 23.4), Vector2(1.8, 1.6), -90.0)
	for at: Vector3 in [Vector3(-0.4, 0.05, 24.0), Vector3(-2.8, 0.05, 22.6)]:
		MegablockKit.decal(self, "scorch" if at.z > 23.0 else "oil", at, Vector3(2.0, 0.0, 1.7), at.x * 60.0)
	MegablockKit.litter(self, Vector3(-0.5, 0.0, 23.2), 2.4, 30, 304)
	MegablockKit.wall_decal(self, "kings_floor_3", Vector3((GAP.x + GAP.y) / 2.0, 3.0, FRONT_Z + RoomGrid.FRONT_SKIN + out), RoomGrid.painted_size("kings_floor_3", 1.9), 0.0)
	for spot: Array in [[Vector3(-0.5, 2.9, 23.2), Color(1.0, 0.45, 0.25), 1.5, 6.5, PracticalLight.Kind.FLUORESCENT], [Vector3(2.4, 2.2, 24.2), Color(1.0, 0.7, 0.42), 0.9, 4.5, PracticalLight.Kind.STEADY]]:
		var light := OmniLight3D.new()
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		light.position = spot[0]
		add_child(PracticalLight.make(light, spot[4]))
	GrimeKit.cage_lamp(self, Vector3(-0.5, HEIGHT - 0.45, FRONT_Z + 0.3), Color(1.0, 0.3, 0.15))
	for hook: Array in [["atmo_dust", Vector3(-0.5, 2.0, 27.0), {"extents": Vector3(2.0, 2.0, 3.0), "strength": 2.0}], ["atmo_steam_vent", Vector3(-1.0, LANDING_Y + 0.2, 30.3), {"direction": Vector3.UP, "strength": 0.6}]]:
		var marker := Marker3D.new()
		marker.position = hook[1]
		for key: String in hook[2]:
			marker.set_meta(key, hook[2][key])
		marker.add_to_group(hook[0])
		add_child(marker)


# --- What's going on up there ---------------------------------------------------------------

func _trouble() -> void:
	var glow := OmniLight3D.new()
	glow.name = "FireAbove"
	glow.light_color = Color(1.0, 0.36, 0.14)
	glow.light_energy = 1.8
	glow.omni_range = 6.0
	glow.position = Vector3(0.6, LANDING_Y + 2.9, 27.0)
	add_child(PracticalLight.make(glow, PracticalLight.Kind.FIRE))
	_flash = OmniLight3D.new()
	_flash.name = "Flash"
	_flash.light_color = Color(1.0, 0.8, 0.55)
	_flash.light_energy = 0.0
	_flash.omni_range = 9.0
	_flash.position = Vector3(-0.8, LANDING_Y + 3.0, 28.4)
	add_child(_flash)
	_noise = AudioStreamPlayer3D.new()
	_noise.name = "Noise"
	_noise.bus = &"SFX"
	_noise.unit_size = 6.0
	_noise.max_distance = 45.0
	_noise.position = Vector3(0.6, LANDING_Y + 3.0, 26.5)
	add_child(_noise)


func _process(delta: float) -> void:
	_flash.light_energy = move_toward(_flash.light_energy, 0.0, delta * 14.0)
	_next -= delta
	if _next > 0.0:
		return
	_next = randf_range(TROUBLE_GAP.x, TROUBLE_GAP.y)
	_noise.stream = load("res://assets/audio/ambience/%s.ogg" % SOUNDS.pick_random())
	_noise.pitch_scale = randf_range(0.9, 1.25)
	_noise.play()
	for shot in randi_range(1, 4):
		_flash.light_energy = randf_range(2.5, 5.0)
		await get_tree().create_timer(randf_range(0.08, 0.3)).timeout
		if not is_inside_tree():
			return

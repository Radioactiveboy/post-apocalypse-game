class_name FloorThreeStair
extends Node3D
## The stair from Floor 2 up to Floor 3, through the south fronts (GAP), and
## why nobody's using it: the Kronos Kings hold this end of it and somebody
## else holds the other. Two barricades, one across the foot and one on the
## half landing, wire, sandbags and scorch marks, with whatever's going on up
## there heard and seen through the gap at the top. The Kings on it will let you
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
const FOOT_Z := 25.8
const STEPS := 12
const RISE := 1.0 / 6.0
const TREAD := 0.3
const LANDING_Z := FOOT_Z + STEPS * TREAD
const BACK_Z := 31.4
const LANDING_Y := STEPS * RISE
const HEIGHT := 5.6
const WALL := 0.3
const FLIGHT_X := Vector2(-2.6, 1.6)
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


var _flash: OmniLight3D
var _noise: AudioStreamPlayer3D
var _next := 4.0
var _concrete: Material


func _init() -> void:
	transform = Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(0.0, SecondFloor.FLOOR_Y, 0.0))


func _ready() -> void:
	_concrete = MegablockKit.concrete()
	_shell()
	_flight()
	_barricades()
	_dressing()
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
	batch.box_at(_concrete, Vector3(wide + 0.6, 0.3, deep), Vector3(mid_x, HEIGHT + 0.15, mid_z))
	for x: float in [HALL_X.x - WALL / 2.0, HALL_X.y + WALL / 2.0]:
		batch.box_at(_concrete, Vector3(WALL, HEIGHT, deep), Vector3(x, HEIGHT / 2.0, mid_z))
	batch.box_at(_concrete, Vector3(wide + 0.6, HEIGHT, WALL), Vector3(mid_x, HEIGHT / 2.0, BACK_Z + WALL / 2.0))
	# The back of the fronts, and over the way in.
	for span in FirstFloor.spans_between(HALL_X.x, HALL_X.y, [GAP] as Array[Vector2]):
		batch.box_at(_concrete, Vector3(span.y - span.x, HEIGHT, thick), Vector3((span.x + span.y) / 2.0, HEIGHT / 2.0, front))
	batch.box_at(_concrete, Vector3(GAP.y - GAP.x, HEIGHT - 2.5, thick), Vector3((GAP.x + GAP.y) / 2.0, (HEIGHT + 2.5) / 2.0, front))
	for half in 2:
		var z := FRONT_Z + deep * (half + 0.5) / 2.0
		FloorGrime.coat_floor(batch, Vector2(wide, deep / 2.0), Vector3(mid_x, 0.022, z))
		FloorGrime.coat_ceiling(batch, Vector2(wide, deep / 2.0), Vector3(mid_x, HEIGHT, z))
		FloorGrime.coat_wall(batch, Vector2(deep / 2.0, HEIGHT), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(HALL_X.x, HEIGHT / 2.0, z)))
		FloorGrime.coat_wall(batch, Vector2(deep / 2.0, HEIGHT), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(HALL_X.y, HEIGHT / 2.0, z)))
	FloorGrime.coat_wall(batch, Vector2(wide, HEIGHT), Transform3D(Basis(Vector3.UP, PI), Vector3(mid_x, HEIGHT / 2.0, BACK_Z)))
	batch.build(self, "Shell", false)


## The bottom flight up to the half landing, where the next one turns back
## out of sight.
func _flight() -> void:
	var batch := MeshBatch.new()
	var wide := FLIGHT_X.y - FLIGHT_X.x
	var x := (FLIGHT_X.x + FLIGHT_X.y) / 2.0
	for k in STEPS:
		var top := RISE * (k + 1)
		batch.box_at(MegablockKit.concrete_floor(), Vector3(wide, top, TREAD), Vector3(x, top / 2.0, FOOT_Z + TREAD * (k + 0.5)), false)
		batch.box_at(FurnitureKit.black_iron(), Vector3(wide, 0.03, 0.04), Vector3(x, top - 0.012, FOOT_Z + TREAD * k + 0.018), false)
	batch.box_at(_concrete, Vector3(HALL_X.y - HALL_X.x, 0.3, BACK_Z - LANDING_Z), Vector3((HALL_X.x + HALL_X.y) / 2.0, LANDING_Y - 0.15, (LANDING_Z + BACK_Z) / 2.0), false)
	# Solid either side under the landing, and cheek walls up the flight.
	for side: Array in [[HALL_X.x, FLIGHT_X.x], [FLIGHT_X.y, HALL_X.y]]:
		var w: float = side[1] - side[0]
		batch.box_at(_concrete, Vector3(w, LANDING_Y, 0.25), Vector3(side[0] + w / 2.0, LANDING_Y / 2.0, LANDING_Z + 0.12), false)
	for cheek: float in [FLIGHT_X.x - 0.09, FLIGHT_X.y + 0.09]:
		var profile := PackedVector2Array([Vector2(FOOT_Z - 0.1, 0.0), Vector2(LANDING_Z, 0.0), Vector2(LANDING_Z, LANDING_Y + 0.9), Vector2(FOOT_Z - 0.1, 0.9)])
		batch.prism(_concrete, profile, 0.18, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(cheek, 0.0, 0.0)), false)
	# The next flight's underside, going up to the left and round.
	batch.box(_concrete, Vector3(3.6, 0.3, 1.9), Transform3D(Basis(Vector3.BACK, -0.5), Vector3(-2.4, LANDING_Y + 1.6, BACK_Z - 1.0)), false)
	# One box for all of it: nobody gets past the first barricade.
	batch.add_solid(Vector3(HALL_X.y - HALL_X.x, HEIGHT, BACK_Z - BARRICADE_Z), Transform3D(Basis.IDENTITY, Vector3((HALL_X.x + HALL_X.y) / 2.0, HEIGHT / 2.0, (BARRICADE_Z + BACK_Z) / 2.0)))
	batch.build(self, "Flight", false)


func _barricades() -> void:
	# Across the foot: two lengths of plate that don't quite meet, and what
	# they've stuffed the gap with.
	FurnitureKit.plate_barricade(self, Vector3(-3.1, 0.0, BARRICADE_Z), 176.0, 2.7, 2.3, 31)
	var shut := Basis(Vector3.UP, deg_to_rad(176.0))
	MegablockKit.wall_decal(self, "kings_3_shut", Vector3(-3.1, 1.25, BARRICADE_Z) + shut.z * 0.105, RoomGrid.painted_size("kings_3_shut", 1.7), 176.0)
	FurnitureKit.plate_barricade(self, Vector3(2.0, 0.0, BARRICADE_Z + 0.1), 185.0, 2.9, 2.0, 32)
	var batch := MeshBatch.new()
	var paint := FurnitureKit.paint(Color(0.45, 0.42, 0.36))
	# A wardrobe on its end, a fridge on its side on a fridge, a door.
	batch.bevel_box(Scenery.wood(Color(0.36, 0.26, 0.18)), Vector3(1.0, 2.1, 0.55), Transform3D(Basis.from_euler(Vector3(0.06, 0.12, -0.14)), Vector3(-1.1, 1.06, BARRICADE_Z)), 0.02, false)
	batch.rod(FurnitureKit.bright_metal(), 0.015, Vector3(-1.02, 1.0, BARRICADE_Z - 0.31), Vector3(-0.98, 1.3, BARRICADE_Z - 0.31))
	batch.bevel_box(paint, Vector3(0.72, 1.5, 0.66), Transform3D(Basis.from_euler(Vector3(0.0, -0.1, 0.1)), Vector3(-0.1, 0.76, BARRICADE_Z)), 0.05, false)
	batch.bevel_box(paint, Vector3(1.45, 0.62, 0.62), Transform3D(Basis.from_euler(Vector3(0.0, 0.15, 0.2)), Vector3(-0.15, 1.85, BARRICADE_Z + 0.05)), 0.05, false)
	batch.box(Scenery.wood(Color(0.3, 0.32, 0.3)), Vector3(0.85, 2.0, 0.06), Transform3D(Basis.from_euler(Vector3(-0.25, 0.1, 0.3)), Vector3(0.75, 1.2, BARRICADE_Z - 0.35)), false)
	for k in 5:
		var from := Vector3(-3.6 + k * 1.5, 0.1, BARRICADE_Z - 1.0 + 0.1 * (k % 2))
		batch.rod(MegablockKit.rusted_metal(), 0.035, from, Vector3(-3.5 + k * 1.5, 1.7, BARRICADE_Z - 0.1), true)
	BrutalistKit.razor_wire(batch, Vector3(HALL_X.x + 0.2, 2.5, BARRICADE_Z), Vector3(HALL_X.y - 0.2, 2.35, BARRICADE_Z), 0.3)
	BrutalistKit.razor_wire(batch, Vector3(-4.0, 0.25, BARRICADE_Z - 0.75), Vector3(-1.6, 0.25, BARRICADE_Z - 0.7), 0.24)
	BrutalistKit.razor_wire(batch, Vector3(0.9, 0.25, BARRICADE_Z - 0.8), Vector3(3.1, 0.25, BARRICADE_Z - 0.7), 0.24)
	# The one on the landing has been hit harder.
	for k in 6:
		var x := FLIGHT_X.x + 0.35 + k * 0.7
		batch.box(MegablockKit.metal_panel([Color(0.4, 0.3, 0.24), Color(0.3, 0.32, 0.32), Color(0.45, 0.4, 0.3)][k % 3]), Vector3(0.74, 1.5 + 0.35 * ((k * 5) % 3), 0.07), Transform3D(Basis.from_euler(Vector3(0.12 * ((k % 3) - 1), 0.0, 0.09 * ((k * 2) % 3 - 1))), Vector3(x, LANDING_Y + 0.8, LANDING_Z + 0.5)), false)
	BrutalistKit.sandbags(batch, Vector3(FLIGHT_X.x + 0.1, LANDING_Y, LANDING_Z + 0.15), Vector3(FLIGHT_X.y - 0.1, LANDING_Y, LANDING_Z + 0.15), 3, false)
	BrutalistKit.razor_wire(batch, Vector3(FLIGHT_X.x, LANDING_Y + 1.75, LANDING_Z + 0.45), Vector3(FLIGHT_X.y, LANDING_Y + 1.9, LANDING_Z + 0.45), 0.26)
	# What's rolled back down the steps.
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for k in 24:
		var step := rng.randi_range(0, STEPS - 1)
		var s := Vector3(rng.randf_range(0.08, 0.34), rng.randf_range(0.06, 0.2), rng.randf_range(0.08, 0.26))
		batch.box(_concrete, s, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))), Vector3(rng.randf_range(FLIGHT_X.x + 0.2, FLIGHT_X.y - 0.2), RISE * (step + 1) + s.y * 0.4, FOOT_Z + TREAD * (step + 0.5))), false)
	batch.build(self, "Barricade", false)
	var door := StairUp.new()
	door.name = "WayUp"
	door.label = "Climb to Floor 3"
	door.target = FloorThree.AREA
	door.position = Vector3(-0.6, 0.0, BARRICADE_Z - 0.7)
	door.size = Vector3(2.6, 2.2, 1.2)
	add_child(door)


func _dressing() -> void:
	var batch := MeshBatch.new()
	for x: Array in [[-3.9, -2.7], [1.9, 3.0]]:
		BrutalistKit.sandbags(batch, Vector3(x[0], 0.0, 23.0), Vector3(x[1], 0.0, 23.0), 3)
	batch.build(self, "Sandbags", false)
	MegablockKit.crate(self, Vector3(2.9, 0.0, 22.0), 12.0, "military")
	GrimeKit.model(self, "metal_stool_01", Vector3(-3.7, 0.0, 22.2), 0.0)
	GrimeKit.model(self, "portable_searchlight", Vector3(-3.6, 0.0, 24.1), 160.0)
	var out := WALL / 2.0 + 0.012
	MegablockKit.wall_decal(self, "kings_three", Vector3(HALL_X.x + 0.012, 1.7, 23.4), Vector2(2.6, 1.6), 90.0)
	MegablockKit.wall_decal(self, "kings_crown", Vector3(HALL_X.y - 0.012, 1.8, 23.4), Vector2(1.8, 1.6), -90.0)
	MegablockKit.wall_decal(self, "scorch", Vector3(0.6, LANDING_Y + 1.9, BACK_Z - 0.012), Vector2(3.0, 2.6), 180.0)
	MegablockKit.wall_decal(self, "scorch", Vector3(HALL_X.y - 0.012, 3.4, 28.2), Vector2(2.6, 2.4), -90.0)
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
	GrimeKit.cage_lamp(self, Vector3(-0.5, HEIGHT - 2.1, FRONT_Z + 0.3), Color(1.0, 0.3, 0.15))
	for hook: Array in [["atmo_dust", Vector3(-0.5, 2.8, 28.0), {"extents": Vector3(3.0, 2.5, 3.0), "strength": 2.0}], ["atmo_steam_vent", Vector3(1.0, LANDING_Y + 0.2, LANDING_Z + 0.9), {"direction": Vector3.UP, "strength": 0.6}]]:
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
	glow.position = Vector3(1.4, LANDING_Y + 2.4, BACK_Z - 1.0)
	add_child(PracticalLight.make(glow, PracticalLight.Kind.FIRE))
	_flash = OmniLight3D.new()
	_flash.name = "Flash"
	_flash.light_color = Color(1.0, 0.8, 0.55)
	_flash.light_energy = 0.0
	_flash.omni_range = 9.0
	_flash.position = Vector3(-1.6, LANDING_Y + 2.6, BACK_Z - 1.2)
	add_child(_flash)
	_noise = AudioStreamPlayer3D.new()
	_noise.name = "Noise"
	_noise.bus = &"SFX"
	_noise.unit_size = 6.0
	_noise.max_distance = 45.0
	_noise.position = Vector3(-1.0, LANDING_Y + 3.0, BACK_Z)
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

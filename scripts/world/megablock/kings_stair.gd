class_name KingsStair
extends Node3D
## The Kronos Kings' stair, from the first-floor gallery up to Floor 2 and
## their gym, on the west side: straight across the atrium from where the
## east stair comes out. The Kings have walled it off. A gatehouse of cast
## concrete buttresses, a spiked I-beam lintel, sandbags and razor wire
## stands out on the gallery round a steel gate, and two enforcers with
## metal poles (TollEnforcer) mind it. Pay either of them twenty Kin
## (KingsToll) and the gate slides open, and they send you
## up to see Brask; refuse and try to push through, and they'll put you on
## the floor.
##
## Inside, the stair is a dog-leg like the east stair's: a lower flight
## back into the block to a half landing, an upper flight turning back
## toward the atrium, and a landing at Floor 2 level over the gate room,
## where the gym's double doors (an AreaDoor into KingsGym) are in the end
## wall, and a pair of doors (F2_DOOR) leads out onto the Floor 2
## gallery, its own area behind a loading screen (FloorTwo).
##
## Built in the west side's frame (Megablock.side_frame(SIDE)), moved
## X_OFFSET along the side to clear the rusty riser up the fronts: local +Z
## looks out from the atrium, local X runs along the side. Floor heights
## are world heights:
##   gate       x OPENING, in the apartment fronts at FACADE_Z
##   gate room  z INNER_Z .. FOOT_Z at FLOOR_Y
##   flight A   x A_X, z FOOT_Z (FLOOR_Y) .. LANDING_Z (MID_Y)
##   flight B   x B_X, z LANDING_Z (MID_Y) .. FOOT_Z (TOP_Y)
##   top        z INNER_Z .. FOOT_Z at TOP_Y (and over flight A's foot)

const SIDE := 3
const X_OFFSET := 2.0
const FLOOR_Y := FirstFloor.FLOOR_Y
const TOP_Y := FLOOR_Y + Megablock.FLOOR_HEIGHT
const MID_Y := (FLOOR_Y + TOP_Y) / 2.0
const EDGE_Z := Megablock.ATRIUM_HALF
const FACADE_Z := EastStair.FACADE_Z
const INNER_Z := FACADE_Z + 0.4
## The gap in the apartment fronts the gate fills, and the lintel's height
## over the floor; FirstFloor and Tower leave FRONT_GAP (the same, in the
## side's own frame) open.
const OPENING := Vector2(-1.5, 1.5)
const FRONT_GAP := Vector2(OPENING.x + X_OFFSET, OPENING.y + X_OFFSET)
## The doors from the Floor 2 landing out onto the Floor 2 gallery
## (FloorTwo), straight ahead off the top of flight B; Tower leaves F2_GAP
## open in the Floor 2 fronts for them.
const F2_DOOR := Vector2(0.6, 2.6)
const F2_GAP := Vector2(F2_DOOR.x + X_OFFSET, F2_DOOR.y + X_OFFSET)
const LINTEL := FirstFloor.LINTEL_Y - FLOOR_Y
const WALL := 0.3
## Inner faces of the stair hall's side walls.
const HALL_X := Vector2(-3.1, 3.1)
const FOOT_Z := 24.0
const STEPS := 13
const RISE := (MID_Y - FLOOR_Y) / STEPS
const TREAD := 0.27
const LANDING_Z := FOOT_Z + TREAD * STEPS
const BACK_Z := 30.0
const A_X := Vector2(HALL_X.x, -0.25)
const B_X := Vector2(0.25, HALL_X.y)
## How far the Floor 2 landing runs back over flight A, keeping headroom.
const TOP_A_END := 25.4
const ROOF_Y := TOP_Y + 3.4
## The gatehouse out on the gallery: buttresses either side of the gate.
const PIER_X := Vector2(1.5, 2.6)
const PIER_FRONT := 20.2
## The gate leaves slide apart into the fronts either side.
const GATE_Z := FACADE_Z + 0.2
const GATE_HEIGHT := LINTEL
## The gym doors, in the end wall at -X, on the Floor 2 landing.
const GYM_DOOR_Z := 23.1
const GYM_DOOR_WIDTH := 2.0
## Where each enforcer stands (local, on the gallery), and who he is: face,
## hair, height, build, name, voice (DialogueVoice) and what you see.
const GUARDS: Array = [
	[Vector3(-2.1, 0.0, 19.8), {"seed": 5101, "race": "caucasian", "age": 0.45, "skin": "face_tattoos"}, Color(0.3, 0.27, 0.25), 1.1, 1.3,
		"Slab", {"pitch": 78.0, "vowels": "aou", "rasp": 0.55, "rate": 0.9},
		"The size of a door, in a red singlet, a lifting belt and a helmet beaten out of plate, with the face of a man nobody's finished an argument with. He leans on a length of scaffold pole with a lump welded on the end. Amber glows at the port in his shoulder. Behind him, sandbags, razor wire and a stair going up. You'd need friends for this. Big ones."],
	[Vector3(2.1, 0.0, 19.8), {"seed": 5133, "race": "african", "age": 0.35}, Color(0.1, 0.09, 0.08), 1.13, 1.34,
		"Hod", {"pitch": 88.0, "vowels": "aoe", "rasp": 0.4, "rate": 0.85},
		"Bigger than the other one, and the other one's the size of a door. Sleeves cut off his sweatshirt, a skullcap of strap iron and scrap, knuckles like bolts, red tape round the grip of his pole where it's worn through twice already. He's chewing something. He hasn't blinked since you walked up. The sign over his head says TOLL 20 KIN and nobody's arguing with it."],
]

var _concrete: Material
var _floor: Material
var _steel: Material
var _dark: Material
var _gate: Array[AnimatableBody3D] = []
var _gate_open := false
var _guards: Array[KingsEnforcer] = []
## One of theirs is on his way through the gate (let_by()): it's open for him
## and nobody else.
var _through: Node3D
var _ajar := 0.0
var _keep_out: CollisionShape3D


func _ready() -> void:
	transform = frame()
	_concrete = MegablockKit.concrete()
	_floor = MegablockKit.concrete_floor()
	_steel = MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	_dark = MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	_build_shell()
	_build_gate_room()
	_build_flights()
	_build_top_landing()
	_build_gym_doors()
	_build_f2_door()
	_build_gatehouse()
	_build_gate()
	_build_dressing()
	_build_lights()
	_add_toll()
	_add_people.call_deferred()
	# Paid on an earlier visit: the Kings remember.
	if DialogueState.has_flag(KingsToll.PAID_FLAG):
		_open_now()


## True once the toll's been paid (or the gate forced): the gate's open.
func is_open() -> bool:
	return _gate_open


func guards() -> Array[KingsEnforcer]:
	return _guards


# --- The hall: walls, roof, the fronts round the gate ------------------------

func _build_shell() -> void:
	var batch := MeshBatch.new()
	var depth := BACK_Z + WALL - INNER_Z
	var mid_z := INNER_Z + depth / 2.0
	var bottom := FLOOR_Y - 0.4
	var height := ROOF_Y - bottom
	for x: float in [HALL_X.x - WALL / 2.0, HALL_X.y + WALL / 2.0]:
		batch.box(_concrete, Vector3(WALL, height, depth), _at(Vector3(x, bottom + height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(HALL_X.y - HALL_X.x + WALL * 2.0, height, WALL), _at(Vector3(0.0, bottom + height / 2.0, BACK_Z + WALL / 2.0)))
	batch.box(_concrete, Vector3(HALL_X.y - HALL_X.x + WALL * 2.0, 0.3, depth + 0.4), _at(Vector3(0.0, ROOF_Y + 0.15, mid_z - 0.2)))
	# The Floor 2 front over the landing (Tower draws it; FirstFloor has the
	# first floor's), so the camera stays in, with the way out onto the
	# Floor 2 gallery cut through it.
	var full := Vector2(HALL_X.x - WALL, HALL_X.y + WALL)
	for span in FirstFloor.spans_between(full.x, full.y, [F2_DOOR] as Array[Vector2]):
		batch.add_solid(Vector3(span.y - span.x, ROOF_Y - TOP_Y, 0.4), _at(Vector3((span.x + span.y) / 2.0, (TOP_Y + ROOF_Y) / 2.0, FACADE_Z + 0.2)))
	batch.add_solid(Vector3(F2_DOOR.y - F2_DOOR.x, ROOF_Y - TOP_Y - LINTEL, 0.4), _at(Vector3((F2_DOOR.x + F2_DOOR.y) / 2.0, TOP_Y + LINTEL + (ROOF_Y - TOP_Y - LINTEL) / 2.0, FACADE_Z + 0.2)))
	# Inside face of the fronts, so the hall doesn't show Tower's back faces:
	# round the gate below, round the Floor 2 door above.
	for level: Array in [[FLOOR_Y, TOP_Y, OPENING], [TOP_Y, ROOF_Y, F2_DOOR]]:
		var bottom_y: float = level[0]
		var top_y: float = level[1]
		var gap: Vector2 = level[2]
		for span: Vector2 in [Vector2(HALL_X.x, gap.x), Vector2(gap.y, HALL_X.y)]:
			batch.box(_concrete, Vector3(span.y - span.x, top_y - bottom_y, 0.1), _at(Vector3((span.x + span.y) / 2.0, (bottom_y + top_y) / 2.0, INNER_Z - 0.05)), false)
		batch.box(_concrete, Vector3(gap.y - gap.x, top_y - bottom_y - LINTEL, 0.1), _at(Vector3((gap.x + gap.y) / 2.0, bottom_y + LINTEL + (top_y - bottom_y - LINTEL) / 2.0, INNER_Z - 0.05)), false)
	# Ribbed panels up the side walls: the brutalist rhythm of the place.
	# Round the gym doors they stop under the landing, so they don't run
	# through the door frame.
	var door_span := Vector2(GYM_DOOR_Z - GYM_DOOR_WIDTH / 2.0 - 0.45, GYM_DOOR_Z + GYM_DOOR_WIDTH / 2.0 + 0.45)
	for x: float in [HALL_X.x + 0.06, HALL_X.y - 0.06]:
		var z := INNER_Z + 0.9
		while z < BACK_Z - 0.4:
			var top := ROOF_Y - 0.1
			if x < 0.0 and z > door_span.x and z < door_span.y:
				top = TOP_Y - 0.35
			batch.box(_concrete, Vector3(0.12, top - FLOOR_Y - 0.1, 0.22), _at(Vector3(x, (FLOOR_Y + 0.1 + top) / 2.0, z)), false)
			z += 1.6
	batch.build(self, "Shell")


# --- Gate room, flights and landings -----------------------------------------

func _build_gate_room() -> void:
	var batch := MeshBatch.new()
	var width := HALL_X.y - HALL_X.x
	# Floor from the gallery threshold, through the gate, to the stairs.
	var from_z := FACADE_Z - 0.1
	batch.box(_floor, Vector3(width, 0.4, FOOT_Z - from_z), _at(Vector3(0.0, FLOOR_Y - 0.2, (from_z + FOOT_Z) / 2.0)))
	batch.box(MegablockKit.hazard_stripes(), Vector3(OPENING.y - OPENING.x, 0.02, 0.3), _at(Vector3(0.0, FLOOR_Y + 0.01, FACADE_Z + 0.2)), false)
	# Under flight B, the dead space is walled off: the Kings' toll booth.
	batch.box(_concrete, Vector3(B_X.y - B_X.x, MID_Y - FLOOR_Y, 0.2), _at(Vector3((B_X.x + B_X.y) / 2.0, (FLOOR_Y + MID_Y) / 2.0, FOOT_Z + 0.1)))
	batch.build(self, "GateRoom")
	MegablockKit.litter(self, Vector3(-1.0, FLOOR_Y, 22.8), 1.4, 12, 3101)
	MegablockKit.decal(self, "oil", Vector3(0.6, FLOOR_Y + 0.01, 22.6), Vector3(1.6, 0.1, 1.2))


func _build_flights() -> void:
	var batch := MeshBatch.new()
	var stripes := MegablockKit.hazard_stripes()
	# Flight A: up toward the back, solid to the floor.
	var a_mid := (A_X.x + A_X.y) / 2.0
	var a_width := A_X.y - A_X.x
	for i in STEPS:
		var top := FLOOR_Y + RISE * (i + 1)
		var z := FOOT_Z + TREAD * (i + 0.5)
		batch.box(_concrete, Vector3(a_width, top - FLOOR_Y + 0.2, TREAD), _at(Vector3(a_mid, (top + FLOOR_Y - 0.2) / 2.0, z)), false)
		batch.box(stripes, Vector3(a_width, 0.03, 0.05), _at(Vector3(a_mid, top + 0.005, FOOT_Z + TREAD * i + 0.025)), false)
	_ramp(batch, Vector3(a_mid, FLOOR_Y, FOOT_Z), Vector3(a_mid, MID_Y, LANDING_Z), a_width)
	# Half landing across the back, solid to the floor.
	var width := HALL_X.y - HALL_X.x
	batch.box(_concrete, Vector3(width, MID_Y - FLOOR_Y + 0.2, BACK_Z - LANDING_Z), _at(Vector3(0.0, (MID_Y + FLOOR_Y - 0.2) / 2.0, (LANDING_Z + BACK_Z) / 2.0)))
	batch.box(MegablockKit.floor_grate(), Vector3(width, 0.02, BACK_Z - LANDING_Z), _at(Vector3(0.0, MID_Y + 0.011, (LANDING_Z + BACK_Z) / 2.0)), false)
	# Flight B: back toward the front, up to Floor 2, solid to the floor.
	var b_mid := (B_X.x + B_X.y) / 2.0
	var b_width := B_X.y - B_X.x
	for i in STEPS:
		var top := MID_Y + RISE * (i + 1)
		var z := LANDING_Z - TREAD * (i + 0.5)
		batch.box(_concrete, Vector3(b_width, top - FLOOR_Y + 0.2, TREAD), _at(Vector3(b_mid, (top + FLOOR_Y - 0.2) / 2.0, z)), false)
		batch.box(stripes, Vector3(b_width, 0.03, 0.05), _at(Vector3(b_mid, top + 0.005, LANDING_Z - TREAD * i - 0.025)), false)
	_ramp(batch, Vector3(b_mid, MID_Y, LANDING_Z), Vector3(b_mid, TOP_Y, FOOT_Z), b_width)
	# The spine between them: up to the top floor under the landing, then a
	# parapet beside flight B.
	var spine := B_X.x - A_X.y
	batch.box(_concrete, Vector3(spine, TOP_Y - FLOOR_Y, LANDING_Z - FOOT_Z), _at(Vector3(0.0, (FLOOR_Y + TOP_Y) / 2.0, (FOOT_Z + LANDING_Z) / 2.0)))
	batch.box(_concrete, Vector3(spine, 1.0, LANDING_Z - TOP_A_END), _at(Vector3(0.0, TOP_Y + 0.5, (TOP_A_END + LANDING_Z) / 2.0)))
	# Handrails off the outer walls, and a rail on the spine's parapet.
	_rail(batch, Vector3(A_X.x + 0.12, FLOOR_Y, FOOT_Z), Vector3(A_X.x + 0.12, MID_Y, LANDING_Z), -1.0)
	_rail(batch, Vector3(B_X.y - 0.12, MID_Y, LANDING_Z), Vector3(B_X.y - 0.12, TOP_Y, FOOT_Z), 1.0)
	batch.rod(_steel, 0.035, Vector3(0.0, TOP_Y + 1.0, TOP_A_END), Vector3(0.0, TOP_Y + 1.0, LANDING_Z))
	batch.build(self, "Flights")


## Floor 2 level: over the gate room, and back over the foot of flight A
## (a railing at its edge, over the stairwell).
func _build_top_landing() -> void:
	var batch := MeshBatch.new()
	var a_mid := (HALL_X.x + B_X.x) / 2.0
	batch.box(_floor, Vector3(B_X.x - HALL_X.x, 0.35, TOP_A_END - INNER_Z), _at(Vector3(a_mid, TOP_Y - 0.175, (INNER_Z + TOP_A_END) / 2.0)))
	var b_mid := (B_X.x + B_X.y) / 2.0
	batch.box(_floor, Vector3(B_X.y - B_X.x, 0.35, FOOT_Z - INNER_Z), _at(Vector3(b_mid, TOP_Y - 0.175, (INNER_Z + FOOT_Z) / 2.0)))
	batch.box(MegablockKit.hazard_stripes(), Vector3(B_X.x - HALL_X.x, 0.15, 0.05), _at(Vector3(a_mid, TOP_Y - 0.3, TOP_A_END + 0.02)), false)
	# Railing over the stairwell, with mesh infill.
	var rail_y := TOP_Y + 1.05
	batch.rod(_steel, 0.035, Vector3(HALL_X.x, rail_y, TOP_A_END - 0.05), Vector3(0.0, rail_y, TOP_A_END - 0.05))
	for x: float in [HALL_X.x + 0.4, -1.5, -0.2]:
		batch.box(_steel, Vector3(0.06, 1.05, 0.06), _at(Vector3(x, TOP_Y + 0.52, TOP_A_END - 0.05)), false)
	batch.quad(MegablockKit.railing_mesh(), Vector2(-HALL_X.x, 0.9), Transform3D(Basis.IDENTITY, Vector3(HALL_X.x / 2.0, TOP_Y + 0.5, TOP_A_END - 0.05)), Color.WHITE, true)
	batch.add_solid(Vector3(-HALL_X.x, 1.1, 0.1), _at(Vector3(HALL_X.x / 2.0, TOP_Y + 0.55, TOP_A_END - 0.05)))
	batch.build(self, "TopLanding")
	MegablockKit.litter(self, Vector3(-1.2, TOP_Y, 23.0), 1.2, 10, 3102)


## The old wellness centre's double doors, in the end wall over the gate
## room: corporate brass sign with half its letters gone, the Kings' tag
## over it, and an AreaDoor into the gym.
func _build_gym_doors() -> void:
	var batch := MeshBatch.new()
	var face_x := HALL_X.x + 0.02
	# Local +Z of the frame looks into the hall (+X).
	var frame := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(face_x, TOP_Y, GYM_DOOR_Z))
	var w := GYM_DOOR_WIDTH
	batch.box(_dark, Vector3(w + 0.5, 2.9, 0.2), frame * _at(Vector3(0.0, 1.45, 0.0)), false)
	for side: float in [-1.0, 1.0]:
		var leaf := frame * _at(Vector3(side * w / 4.0, 1.25, 0.1))
		batch.box(MegablockKit.metal_panel(Color(0.42, 0.3, 0.22)), Vector3(w / 2.0 - 0.04, 2.5, 0.08), leaf, false)
		# Push bars and kick plates.
		batch.box(MegablockKit.metal_panel(Color(0.6, 0.55, 0.45)), Vector3(w / 2.0 - 0.3, 0.06, 0.06), leaf * _at(Vector3(0.0, -0.15, 0.07)), false)
		batch.box(_dark, Vector3(w / 2.0 - 0.1, 0.35, 0.02), leaf * _at(Vector3(0.0, -1.05, 0.05)), false)
		# Porthole windows, glowing from the gym's lights.
		batch.cylinder(MegablockKit.glow(Color(1.0, 0.55, 0.3), 1.4), 0.16, 0.02, leaf * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.55, 0.05)), true)
	batch.box(MegablockKit.hazard_stripes(), Vector3(w + 0.5, 0.15, 0.25), frame * _at(Vector3(0.0, 0.075, 0.05)), false)
	# The old corporate sign plate, and a crown sprayed across the wall.
	batch.box(MegablockKit.metal_panel(Color(0.6, 0.48, 0.25)), Vector3(3.2, 0.42, 0.05), frame * _at(Vector3(0.0, 3.25, 0.05)), false)
	BrutalistKit.crown_tag(batch, frame * _at(Vector3(-1.7, 1.7, 0.0)), 0.9)
	BrutalistKit.weight_plate(batch, frame * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(1.7, 0.24, 0.25)), 0.24)
	batch.build(self, "GymDoors")
	var sign := Label3D.new()
	sign.text = "HAPPY HEIGHTS WELL ESS CENT E"
	sign.font_size = 30
	sign.pixel_size = 0.0045
	sign.modulate = Color(0.25, 0.18, 0.08)
	sign.outline_size = 0
	sign.position = frame * Vector3(0.0, 3.25, 0.09)
	sign.rotation.y = PI / 2.0
	add_child(sign)
	MegablockKit.neon_sign(self, frame * Vector3(0.0, 2.75, 0.1), "KINGS GYM", Color(1.0, 0.15, 0.1), 90.0, 0.7)
	var door := AreaDoor.new()
	door.name = "GymEntrance"
	door.label = "Enter the Kings' gym"
	door.target = KingsGym.AREA
	door.position = Vector3(HALL_X.x + 0.8, TOP_Y, GYM_DOOR_Z)
	door.rotation.y = PI / 2.0
	door.size = Vector3(w, 2.4, 1.6)
	add_child(door)


## The way out from the Floor 2 landing onto the Floor 2 gallery: a pair
## of steel doors in the fronts, an AreaDoor through them into FloorTwo
## (its own area, behind a loading screen, so Floor 2 isn't built with the
## rest of the block).
func _build_f2_door() -> void:
	build_f2_door(self, true)
	var door := AreaDoor.new()
	door.name = "Floor2Door"
	door.label = "Out onto Floor 2"
	door.target = FloorTwo.AREA
	door.position = Vector3((F2_DOOR.x + F2_DOOR.y) / 2.0, TOP_Y, INNER_Z + 0.6)
	door.size = Vector3(F2_DOOR.y - F2_DOOR.x, 2.4, 1.4)
	add_child(door)


## The Floor 2 doors, built under `root` in the stair's frame (local +Z into
## the hall): shut leaves filling F2_DOOR (solid), the threshold, a steel
## frame and sign on the gallery side, and with `inside` the hall side's
## too.
static func build_f2_door(root: Node3D, inside: bool) -> void:
	var batch := MeshBatch.new()
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var mid := (F2_DOOR.x + F2_DOOR.y) / 2.0
	var width := F2_DOOR.y - F2_DOOR.x
	var door_z := (FACADE_Z + INNER_Z) / 2.0
	# Tower's front is cut to the slab below; fill the threshold.
	batch.box(MegablockKit.concrete_floor(), Vector3(width, 0.5, INNER_Z - FACADE_Z + 0.02), _at(Vector3(mid, TOP_Y - 0.25, door_z)), false)
	# Two plated leaves, a hazard band low down and a wired window each.
	var leaf_paint := MegablockKit.metal_panel(Color(0.36, 0.3, 0.26))
	for side: float in [-1.0, 1.0]:
		var leaf := _at(Vector3(mid + side * width / 4.0, TOP_Y + LINTEL / 2.0, door_z))
		batch.box(leaf_paint, Vector3(width / 2.0 - 0.03, LINTEL, 0.08), leaf, false)
		for face: float in [-1.0, 1.0]:
			batch.box(MegablockKit.hazard_stripes(), Vector3(width / 2.0 - 0.03, 0.2, 0.02), leaf * _at(Vector3(0.0, -LINTEL / 2.0 + 0.25, face * 0.05)), false)
			batch.box(MegablockKit.flat(Color(0.05, 0.05, 0.06), 0.2, 0.4), Vector3(0.3, 0.42, 0.02), leaf * _at(Vector3(-side * 0.18, 0.45, face * 0.05)), false)
			batch.box(MegablockKit.metal_panel(Color(0.6, 0.55, 0.45)), Vector3(0.05, 0.4, 0.05), leaf * _at(Vector3(-side * (width / 4.0 - 0.15), -0.1, face * 0.07)), false)
	batch.add_solid(Vector3(width, LINTEL, 0.4), _at(Vector3(mid, TOP_Y + LINTEL / 2.0, door_z)))
	var faces: Array[float] = [FACADE_Z - 0.06]
	if inside:
		faces.append(INNER_Z + 0.06)
	for face_z: float in faces:
		for x: float in [F2_DOOR.x - 0.1, F2_DOOR.y + 0.1]:
			batch.box(dark, Vector3(0.2, LINTEL, 0.14), _at(Vector3(x, TOP_Y + LINTEL / 2.0, face_z)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(width + 0.4, 0.2, 0.14), _at(Vector3(mid, TOP_Y + LINTEL + 0.1, face_z)), false)
	BrutalistKit.crown_tag(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(F2_DOOR.y + 1.4, TOP_Y + 1.9, FACADE_Z - 0.02)), 1.3)
	batch.build(root, "Floor2Doors")
	var signs: Array = [["KINGS' STAIR  ·  GYM", FACADE_Z - 0.012, PI]]
	if inside:
		signs.append(["FLOOR 2", INNER_Z + 0.012, 0.0])
	for entry: Array in signs:
		var label := Label3D.new()
		label.text = entry[0]
		label.font_size = 40
		label.pixel_size = 0.0045
		label.outline_size = 0
		label.modulate = Color(0.95, 0.3, 0.2) if entry[2] == PI else Color(0.95, 0.82, 0.55)
		label.position = Vector3(mid, TOP_Y + LINTEL + 0.45, entry[1])
		label.rotation.y = entry[2]
		root.add_child(label)


## Where coming back from Floor 2 puts the player (world space): on the
## landing just inside the doors, facing the top of the stairs.
func f2_exit() -> Transform3D:
	var local := Vector3((F2_DOOR.x + F2_DOOR.y) / 2.0, TOP_Y + 0.1, INNER_Z + 1.3)
	return Transform3D(Basis.looking_at(global_basis * Vector3.BACK), to_global(local))


## The stair's frame in the block (what _ready sets as its transform), for
## FloorTwo to build the other side of the doors in.
static func frame() -> Transform3D:
	return Megablock.side_frame(SIDE) * Transform3D(Basis.IDENTITY, Vector3(X_OFFSET, 0.0, 0.0))


## Where leaving the gym puts the player (world space): on the landing,
## facing the doors' way out (down the stairs side).
func gym_exit() -> Transform3D:
	var local := Vector3(HALL_X.x + 1.8, TOP_Y + 0.1, GYM_DOOR_Z)
	return Transform3D(Basis.looking_at(global_basis * Vector3.RIGHT), to_global(local))


# --- The gatehouse on the gallery ------------------------------------------

func _build_gatehouse() -> void:
	var batch := MeshBatch.new()
	var depth := FACADE_Z - PIER_FRONT
	# Up to the slab of the Floor 2 gallery overhead, as if holding it up.
	var height := FirstFloor.UPPER_Y - FLOOR_Y
	for side: float in [-1.0, 1.0]:
		var x := side * (PIER_X.x + PIER_X.y) / 2.0
		BrutalistKit.buttress(batch, _at(Vector3(x, FLOOR_Y, PIER_FRONT + depth / 2.0)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), Vector3(PIER_X.y - PIER_X.x, height, depth))
		# Weight plates bolted on as armour, and the crown on each.
		for k in 2:
			BrutalistKit.weight_plate(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(x, FLOOR_Y + 1.25 + k * 0.62, PIER_FRONT - 0.04)), 0.26 - k * 0.04)
		BrutalistKit.crown_tag(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(x, FLOOR_Y + 2.75, PIER_FRONT - 0.02)), 0.75)
	# A spiked I-beam lintel across the piers, the sign over it.
	var lintel_y := FLOOR_Y + LINTEL + 0.25
	BrutalistKit.girder(batch, Vector3(-PIER_X.y - 0.2, lintel_y, PIER_FRONT + 0.3), Vector3(PIER_X.y + 0.2, lintel_y, PIER_FRONT + 0.3), 0.5)
	BrutalistKit.spikes(batch, Vector3(-PIER_X.x, lintel_y - 0.22, PIER_FRONT + 0.16), Vector3(PIER_X.x, lintel_y - 0.22, PIER_FRONT + 0.16), Vector3(0.0, -0.1, -0.34), 0.2)
	var plate := Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, lintel_y + 0.5, PIER_FRONT + 0.2))
	batch.box(MegablockKit.metal_panel(Color(0.18, 0.17, 0.16)), Vector3(PIER_X.y * 2.0 - 0.3, 0.44, 0.04), plate, false)
	# Sandbag walls out from the piers, topped with razor wire, funnelling
	# whoever comes along the gallery past the men on the gate.
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * (PIER_X.y + 0.1), FLOOR_Y, FACADE_Z - 0.2)
		var to := Vector3(side * (PIER_X.y + 1.0), FLOOR_Y, FACADE_Z - 0.5)
		BrutalistKit.sandbags(batch, from, to, 4)
		BrutalistKit.razor_wire(batch, from + Vector3(0.0, 0.85, 0.0), to + Vector3(0.0, 0.85, 0.0), 0.18)
	batch.build(self, "Gatehouse")
	var words := Label3D.new()
	words.text = "KINGS' STAIR  ·  TOLL 20 KIN"
	words.font_size = 40
	words.pixel_size = 0.0048
	words.modulate = Color(0.95, 0.3, 0.2)
	words.outline_size = 0
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.position = plate.origin + Vector3(0.0, 0.0, -0.03)
	words.rotation.y = PI
	add_child(words)
	# Jersey barriers along the fronts either side, out of the way: the
	# gallery in front of the gate stays clear to walk along.
	FurnitureKit.jersey_barrier(self, Vector3(-5.3, FLOOR_Y, 20.75), 0.0, 1.8)
	FurnitureKit.jersey_barrier(self, Vector3(4.6, FLOOR_Y, 20.75), 0.0, 1.6)


## Two leaves of welded plate and bar, sliding apart into the fronts.
func _build_gate() -> void:
	var half := (OPENING.y - OPENING.x) / 2.0
	for side: float in [-1.0, 1.0]:
		var leaf := AnimatableBody3D.new()
		leaf.name = "GateLeft" if side < 0.0 else "GateRight"
		leaf.sync_to_physics = false
		leaf.position = Vector3(side * half / 2.0, FLOOR_Y, GATE_Z)
		add_child(leaf)
		var batch := MeshBatch.new()
		var bar := MegablockKit.metal_panel(Color(0.28, 0.26, 0.24))
		# Frame, a plated lower half, bars above.
		batch.box(bar, Vector3(half, 0.1, 0.12), _at(Vector3(0.0, GATE_HEIGHT - 0.05, 0.0)), false)
		batch.box(bar, Vector3(0.1, GATE_HEIGHT, 0.12), _at(Vector3(side * (half / 2.0 - 0.05), GATE_HEIGHT / 2.0, 0.0)), false)
		batch.box(bar, Vector3(0.1, GATE_HEIGHT, 0.12), _at(Vector3(-side * (half / 2.0 - 0.05), GATE_HEIGHT / 2.0, 0.0)), false)
		batch.box(MegablockKit.rusted_metal(), Vector3(half, 1.5, 0.06), _at(Vector3(0.0, 0.75, 0.0)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(half, 0.16, 0.08), _at(Vector3(0.0, 0.1, 0.0)), false)
		var bars := 5
		for i in bars:
			var x := -half / 2.0 + half * (i + 0.5) / bars
			batch.box(bar, Vector3(0.05, GATE_HEIGHT - 1.5, 0.05), _at(Vector3(x, 1.5 + (GATE_HEIGHT - 1.5) / 2.0, 0.0)), false)
		batch.box(bar, Vector3(half, 0.08, 0.1), _at(Vector3(0.0, 2.2, 0.0)), false)
		BrutalistKit.crown_tag(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.85, -0.04)), 0.7)
		BrutalistKit.spikes(batch, Vector3(-half / 2.0 + 0.1, GATE_HEIGHT - 0.6, -0.03), Vector3(half / 2.0 - 0.1, GATE_HEIGHT - 0.6, -0.03), Vector3(0.0, 0.0, -0.22), 0.25)
		batch.build(leaf, "Leaf", true)
		var shape := BoxShape3D.new()
		shape.size = Vector3(half, GATE_HEIGHT, 0.2)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = Vector3(0.0, GATE_HEIGHT / 2.0, 0.0)
		leaf.add_child(collision)
		_gate.append(leaf)


## The gate already open, no fuss.
func _open_now() -> void:
	_gate_open = true
	var half := (OPENING.y - OPENING.x) / 2.0
	for i in _gate.size():
		_gate[i].position.x = (-1.0 if i == 0 else 1.0) * (half / 2.0 + half - 0.12)


## Opens the gate: each leaf slides into the wall on its side.
func open_gate() -> void:
	if _gate_open:
		return
	_gate_open = true
	_through = null
	if _keep_out:
		_keep_out.set_deferred("disabled", true)
	var half := (OPENING.y - OPENING.x) / 2.0
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for i in _gate.size():
		var side := -1.0 if i == 0 else 1.0
		tween.tween_property(_gate[i], "position:x", side * (half / 2.0 + half - 0.12), 2.2)
	_gate_sound()


func _gate_sound() -> void:
	var sound := WorldSounds.emitter(self, -4.0, FLOOR_Y + 1.5, 30.0)
	sound.position.z = GATE_Z - 0.4
	sound.stream = WorldSounds.one("shutter_up")
	sound.play()
	sound.finished.connect(sound.queue_free)


## Where the Kings walk, from the gallery outside the gate up to the doors out
## onto Floor 2 (world space).
func way_up() -> Array[Vector3]:
	var a := (A_X.x + A_X.y) / 2.0
	var b := (B_X.x + B_X.y) / 2.0
	var way: Array[Vector3] = []
	for point: Vector3 in [
		Vector3(0.0, FLOOR_Y, 19.3), Vector3(0.0, FLOOR_Y, INNER_Z + 0.9), Vector3(a, FLOOR_Y, FOOT_Z - 0.3),
		Vector3(a, MID_Y, LANDING_Z + 0.9), Vector3(b, MID_Y, LANDING_Z + 0.9), Vector3(b, TOP_Y, FOOT_Z - 0.3),
		Vector3((F2_DOOR.x + F2_DOOR.y) / 2.0, TOP_Y, INNER_Z + 0.5),
	]:
		way.append(to_global(point))
	return way


## The gate for one of their own, on his way in or out: it opens as he comes
## up to it and shuts behind him. True once there's nothing in his way. You
## can't follow him through (_keep_out); that's still twenty Kin.
func let_by(who: Node3D) -> bool:
	if _gate_open or not _at_the_gate(who):
		return true
	if _through == null:
		_through = who
		if _keep_out == null:
			_build_keep_out()
		_keep_out.set_deferred("disabled", false)
		_gate_sound()
	return _ajar >= 0.85


func _at_the_gate(who: Node3D) -> bool:
	var at := to_local(who.global_position)
	return absf(at.y - FLOOR_Y) < 1.5 and absf(at.x) < 2.2 and absf(at.z - GATE_Z) < 2.0


func _physics_process(delta: float) -> void:
	if _gate_open or (_through == null and _ajar <= 0.0):
		return
	if _through and (not is_instance_valid(_through) or not _through.is_visible_in_tree() or _through.call("is_lost") or not _at_the_gate(_through)):
		_through = null
	var was := _ajar
	_ajar = move_toward(_ajar, 1.0 if _through else 0.0, delta / 1.4)
	var half := (OPENING.y - OPENING.x) / 2.0
	var slid := smoothstep(0.0, 1.0, _ajar) * (half - 0.12)
	for i in _gate.size():
		_gate[i].position.x = (-1.0 if i == 0 else 1.0) * (half / 2.0 + slid)
	if _ajar <= 0.0 and was > 0.0:
		_keep_out.set_deferred("disabled", true)


## Stops you and not them: it's on the enemies' layer, which they don't mind.
func _build_keep_out() -> void:
	var body := StaticBody3D.new()
	body.name = "KeepOut"
	body.collision_layer = 2
	body.collision_mask = 0
	_keep_out = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(OPENING.y - OPENING.x, GATE_HEIGHT, 0.2)
	_keep_out.shape = shape
	_keep_out.position = Vector3(0.0, FLOOR_Y + GATE_HEIGHT / 2.0, GATE_Z)
	body.add_child(_keep_out)
	add_child(body)


# --- Dressing ---------------------------------------------------------------

func _build_dressing() -> void:
	var batch := MeshBatch.new()
	# The toll booth under flight B: a table, a cash tin, Kronos tanks.
	var table := Vector3(1.7, FLOOR_Y, 23.2)
	batch.box(MegablockKit.metal_panel(Color(0.3, 0.28, 0.25)), Vector3(1.6, 0.06, 0.8), _at(table + Vector3(0.0, 0.78, 0.0)))
	for corner: Vector2 in [Vector2(-0.7, -0.32), Vector2(0.7, -0.32), Vector2(-0.7, 0.32), Vector2(0.7, 0.32)]:
		batch.box(_dark, Vector3(0.05, 0.76, 0.05), _at(table + Vector3(corner.x, 0.38, corner.y)), false)
	batch.box(MegablockKit.metal_panel(Color(0.5, 0.15, 0.1)), Vector3(0.36, 0.14, 0.24), _at(table + Vector3(-0.3, 0.88, 0.0)), false)
	BrutalistKit.kronos_tank(batch, _at(Vector3(2.65, FLOOR_Y, 23.6)))
	BrutalistKit.kronos_tank(batch, _at(Vector3(2.7, FLOOR_Y, 22.9)), 0.9)
	# Their iron, kept tight against the fronts so the gallery stays clear:
	# a barbell on the floor and a stack of plates.
	BrutalistKit.barbell(batch, _at(Vector3(-9.6, FLOOR_Y + 0.22, 20.85)), 1.6, 2)
	for k in 3:
		BrutalistKit.weight_plate(batch, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(5.85, FLOOR_Y + 0.03 + k * 0.055, 20.8)), 0.25 - k * 0.03)
	# The crown, big, sprayed on the fronts either side of the gatehouse.
	for x: float in [-6.8, 5.4]:
		BrutalistKit.crown_tag(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(x, FLOOR_Y + 2.4, FACADE_Z - 0.03)), 1.6)
	batch.build(self, "Dressing")
	GrimeKit.burn_barrel(self, Vector3(-8.1, FLOOR_Y, 20.65))
	MegablockKit.barrel(self, Vector3(-2.75, FLOOR_Y, 23.4), 20.0)
	MegablockKit.crate(self, Vector3(-2.5, FLOOR_Y, 22.3), 8.0, "military")
	MegablockKit.decal(self, "scorch", Vector3(-8.1, FLOOR_Y + 0.01, 20.4), Vector3(1.8, 0.1, 1.8))
	MegablockKit.decal(self, "dirt", Vector3(0.0, FLOOR_Y + 0.01, 19.8), Vector3(5.0, 0.1, 2.2))
	MegablockKit.litter(self, Vector3(0.0, FLOOR_Y, 19.6), 3.0, 20, 3103)


func _build_lights() -> void:
	var spots: Array = [
		# [position, colour, energy, range, kind]
		[Vector3(0.0, FLOOR_Y + 2.6, 19.6), Color(1.0, 0.2, 0.12), 2.2, 7.0, PracticalLight.Kind.STEADY],
		[Vector3(0.0, FLOOR_Y + 2.6, 22.8), Color(1.0, 0.65, 0.35), 1.2, 6.0, PracticalLight.Kind.STEADY],
		[Vector3(-1.6, MID_Y + 2.8, 28.6), Color(0.85, 0.95, 0.85), 1.3, 8.0, PracticalLight.Kind.FLUORESCENT],
		[Vector3(0.0, TOP_Y + 2.7, 22.8), Color(1.0, 0.45, 0.25), 1.6, 7.0, PracticalLight.Kind.STEADY],
	]
	for spot: Array in spots:
		var light := OmniLight3D.new()
		light.position = spot[0]
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		add_child(PracticalLight.make(light, spot[4]))
	# Red caged lamps hung off the lintel.
	for x: float in [-1.9, 1.9]:
		GrimeKit.cage_lamp(self, Vector3(x, FLOOR_Y + LINTEL - 0.1, PIER_FRONT - 0.05), Color(1.0, 0.22, 0.12))


# --- The toll and the men on the gate ---------------------------------------

func _add_toll() -> void:
	var toll := KingsToll.new()
	toll.name = "Toll"
	toll.stair = self
	toll.position = Vector3(0.0, FLOOR_Y, PIER_FRONT + 0.3)
	toll.size = Vector3(OPENING.y - OPENING.x, 2.4, 1.6)
	add_child(toll)


## The enforcers go in the level (the Megablock), not under the stair, so
## they bake their navigation from the gallery round them too.
func _add_people() -> void:
	var level := get_parent() as Node3D
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var facing := global_basis * Vector3.FORWARD
	for i in GUARDS.size():
		var entry: Array = GUARDS[i]
		var guard := TollEnforcer.new()
		guard.toll = get_node_or_null("Toll") as KingsToll
		guard.npc_id = "kings_enforcer_%d" % (i + 1)
		guard.display_name = entry[5]
		guard.voice = entry[6]
		guard.examine = entry[7]
		guard.name = "KingsEnforcer%d" % (i + 1)
		guard.look = KingsLook.guard(i, {"hair": entry[2], "height": entry[3], "build": entry[4], "face": NpcCast.face_for(entry[1])})
		guard.home = to_global(entry[0] + Vector3(0.0, FLOOR_Y, 0.0))
		guard.lurk_facing = facing
		guard.position = guard.home
		guard.add_to_group(GameMusic.ENEMY_GROUP)
		level.add_child(guard)
		guard.engaged_changed.connect(_on_guard_engaged)
		if player:
			guard.bind(player, player.get("stats"))
		_guards.append(guard)


## However the fight started (the menu, or a punch), the Kings hear of it.
func _on_guard_engaged(engaged: bool) -> void:
	var toll := get_node_or_null("Toll") as KingsToll
	if engaged and toll:
		toll.mark_fought(get_tree().get_first_node_in_group("player"))


# --- Helpers --------------------------------------------------------------------

static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)


## A walkable slope from one nosing line to the other (collision only).
func _ramp(batch: MeshBatch, from: Vector3, to: Vector3, width: float) -> void:
	var run := to - from
	var basis := Basis(Vector3.RIGHT, -atan2(run.y, absf(run.z)) * signf(run.z))
	var normal := basis.y
	batch.add_solid(Vector3(width, 0.3, run.length()), Transform3D(basis, (from + to) / 2.0 - normal * 0.15))


## A handrail on brackets off the wall on the `wall_side` (-1 or +1 in X).
func _rail(batch: MeshBatch, from: Vector3, to: Vector3, wall_side: float) -> void:
	var up := Vector3.UP * 0.95
	batch.rod(_steel, 0.035, from + up, to + up)
	var brackets := maxi(int(from.distance_to(to) / 1.5), 1)
	for i in brackets + 1:
		var p := from.lerp(to, float(i) / brackets) + up
		batch.rod(_steel, 0.02, p, p + Vector3(wall_side * 0.12, -0.1, 0.0))

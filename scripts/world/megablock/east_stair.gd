class_name EastStair
extends Node3D
## The stair hall on the east side of the concourse, in place of one shop
## unit: a dog-leg stair recessed into the shop row. The lower flight runs
## from an archway in the shop front back into the building, to a landing
## at mid height that bridges the service corridor; the doors off it lead
## into the back of the block, the Wesland Working Terminus (an AreaDoor
## into its own area, see AreaLoader) in the middle with a sealed records
## office and a welded maintenance hatch either side. The upper flight
## turns back toward the atrium, up through the concourse ceiling, and a
## short passage at first-floor level comes out through the apartment
## fronts onto the gallery (balcony) round the atrium. A "guard_post"
## marker sits beside the Wesland door.
##
## Built in the east side's frame (Megablock.side_frame(1)): local +Z looks
## out from the atrium, local X runs along the side. It takes shop slot
## SLOT (x SLOT_X0 .. SLOT_X1):
##   flight A   x A_X, z FOOT_Z (floor) .. LANDING_Z (landing)
##   flight B   x B_X, z LANDING_Z (landing) .. FOOT_Z (first floor)
##   landing    z LANDING_Z .. DOOR_Z at LANDING_Y, bridging the corridor
##   passage    x B_X, z FACADE_Z .. FOOT_Z at GALLERY_Y, out to the gallery

const SIDE := 1
## The shop slot the stair hall takes (Megablock skips the shop there).
const SLOT := 3
const SLOT_X0 := -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * SLOT
const SLOT_X1 := SLOT_X0 + Megablock.SLOT_WIDTH
const WALL := 0.3
const GALLERY_Y := Megablock.CEILING + Megablock.CEILING_THICKNESS
const LANDING_Y := GALLERY_Y / 2.0
const STEPS := 27
const RISE := LANDING_Y / STEPS
const TREAD := 0.24
const RUN := TREAD * STEPS
const FRONT_Z := Megablock.SHOP_FRONT
const FRONT_WALL := 0.4
const FOOT_Z := FRONT_Z + FRONT_WALL + 0.2
const LANDING_Z := FOOT_Z + RUN
## The shops' back wall, and the corridor's outer wall the doors are in.
const BACK_Z := Megablock.SHOP_FRONT + Shop.DEPTH + Shop.BACK_WALL
const DOOR_Z := Megablock.OUTER
## Flights: x ranges, A (lower) on the -X side, B (upper) on the +X side.
const A_X := Vector2(SLOT_X0 + WALL, SLOT_X0 + WALL + 3.6)
const B_X := Vector2(SLOT_X1 - WALL - 3.6, SLOT_X1 - WALL)
## The apartment fronts on the first floor (Tower.facade_z) and the gallery edge.
const FACADE_Z := 21.2
const EDGE_Z := Megablock.ATRIUM_HALF
## Opening cut in the concourse ceiling over the upper flight (x, z rect).
const CEILING_HOLE := Rect2(B_X.x, FRONT_Z + FRONT_WALL, B_X.y - B_X.x, 3.8)
const PASSAGE_HEIGHT := 3.2
const WESLAND_DOOR_X := (SLOT_X0 + SLOT_X1) / 2.0
const WESLAND_DOOR_WIDTH := 2.2
const SIDE_DOORS: Array = [[SLOT_X0 + 1.35, "ADMINISTRATUM RECORDS", "Sealed by order of the Administratum. A wax seal the size of your fist hangs off the bar."], [SLOT_X1 - 1.35, "MAINTENANCE 7E", "Locked. The keypad's been smashed in and someone's welded the frame shut."]]

var _concrete: Material
var _steel: Material
var _dark: Material


func _ready() -> void:
	transform = Megablock.side_frame(SIDE)
	_concrete = MegablockKit.concrete()
	_steel = MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	_dark = MegablockKit.metal_panel(Color(0.22, 0.21, 0.2))
	_build_hall()
	_build_flight_a()
	_build_flight_b()
	_build_landing()
	_build_doors()
	_build_passage()
	_build_gallery()
	_build_lights()


## True if the shop row should leave this side and slot to the stair.
static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


# --- The hall in the shop row ----------------------------------------------

## Shop front with an archway onto the lower flight, the side walls up to
## the concourse ceiling, and the shop back wall under the landing.
func _build_hall() -> void:
	var batch := MeshBatch.new()
	var h := Megablock.CEILING
	var fz := FRONT_Z + FRONT_WALL / 2.0
	var arch_top := 4.2
	# Front: solid beside the arch, a deep lintel over it.
	batch.box(_concrete, Vector3(WALL, h, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(SLOT_X0 + WALL / 2.0, h / 2.0, fz)))
	batch.box(_concrete, Vector3(SLOT_X1 - A_X.y, h, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((A_X.y + SLOT_X1) / 2.0, h / 2.0, fz)))
	batch.box(_concrete, Vector3(A_X.y - A_X.x, h - arch_top, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((A_X.x + A_X.y) / 2.0, arch_top + (h - arch_top) / 2.0, fz)))
	batch.box(MegablockKit.hazard_stripes(), Vector3(A_X.y - A_X.x + 0.3, 0.25, FRONT_WALL + 0.06), Transform3D(Basis.IDENTITY, Vector3((A_X.x + A_X.y) / 2.0, arch_top + 0.12, fz)), false)
	for x: float in [A_X.x + 0.1, A_X.y - 0.1]:
		batch.box(_dark, Vector3(0.2, arch_top, FRONT_WALL + 0.1), Transform3D(Basis.IDENTITY, Vector3(x, arch_top / 2.0, fz)), false)
	# Side walls, full depth from front wall to corridor.
	var depth := BACK_Z - FRONT_Z - FRONT_WALL
	for x: float in [SLOT_X0 + WALL / 2.0, SLOT_X1 - WALL / 2.0]:
		batch.box(_concrete, Vector3(WALL, h, depth), Transform3D(Basis.IDENTITY, Vector3(x, h / 2.0, FRONT_Z + FRONT_WALL + depth / 2.0)))
	# Back wall: up to the landing bridge, and a lintel at the top.
	var bz := BACK_Z - Shop.BACK_WALL / 2.0
	batch.box(_concrete, Vector3(SLOT_X1 - SLOT_X0, LANDING_Y - 0.4, Shop.BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(WESLAND_DOOR_X, (LANDING_Y - 0.4) / 2.0, bz)))
	batch.box(_concrete, Vector3(SLOT_X1 - SLOT_X0, 0.8, Shop.BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(WESLAND_DOOR_X, h - 0.4, bz)))
	batch.build(self, "Hall")

	# Over the arch: the Terminus sign and an aquila; a banner beside it.
	MegablockKit.neon_sign(self, Vector3((A_X.x + A_X.y) / 2.0, 5.4, FRONT_Z - 0.1), "WESLAND WORKING TERMINUS", Color(1.0, 0.72, 0.3), 180.0, 0.55)
	var deco := MeshBatch.new()
	_aquila(deco, Transform3D(Basis(Vector3.UP, PI), Vector3((A_X.x + A_X.y) / 2.0, 7.2, FRONT_Z - 0.06)), 1.4)
	var hang := Transform3D(Basis(Vector3.UP, PI), Vector3((B_X.x + B_X.y) / 2.0, 5.8, FRONT_Z - 0.04))
	deco.quad(MegablockKit.flat(Color(0.4, 0.06, 0.05), 0.95), Vector2(2.4, 6.0), hang, Color.WHITE, true)
	deco.box(MegablockKit.metal_panel(Color(0.75, 0.58, 0.25)), Vector3(2.8, 0.1, 0.1), hang * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.05, -0.05)), false)
	deco.build(self, "Frontage", false)
	var words := Label3D.new()
	words.text = "STAIRWAY\nACCESS TO\nLEVEL 1"
	words.font_size = 56
	words.pixel_size = 0.006
	words.modulate = Color(0.95, 0.82, 0.55)
	words.outline_size = 0
	words.position = hang.origin + Vector3(0.0, 0.6, -0.04)
	words.rotation.y = PI
	add_child(words)


# --- Flights ----------------------------------------------------------------

## The lower flight, solid down to the floor, rising toward the back (+Z).
func _build_flight_a() -> void:
	var batch := MeshBatch.new()
	var width := A_X.y - A_X.x
	var mid_x := (A_X.x + A_X.y) / 2.0
	for i in STEPS:
		var top := RISE * (i + 1)
		var z := FOOT_Z + TREAD * (i + 0.5)
		batch.box(_concrete, Vector3(width, top, TREAD), Transform3D(Basis.IDENTITY, Vector3(mid_x, top / 2.0, z)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(width, 0.03, 0.05), Transform3D(Basis.IDENTITY, Vector3(mid_x, top + 0.005, FOOT_Z + TREAD * i + 0.025)), false)
	_ramp(batch, Vector3(mid_x, 0.0, FOOT_Z), Vector3(mid_x, LANDING_Y, LANDING_Z), width)
	_rail(batch, Vector3(A_X.x + 0.12, 0.0, FOOT_Z), Vector3(A_X.x + 0.12, LANDING_Y, LANDING_Z), -1.0)
	# The spine wall between the flights, up to the ceiling.
	var h := Megablock.CEILING
	batch.box(_concrete, Vector3(B_X.x - A_X.y, h, LANDING_Z - FOOT_Z + 0.2), Transform3D(Basis.IDENTITY, Vector3((A_X.y + B_X.x) / 2.0, h / 2.0, (FOOT_Z + LANDING_Z) / 2.0 - 0.1)))
	batch.build(self, "FlightA")


## The upper flight, rising back toward the atrium (-Z), up through the
## concourse ceiling to first-floor level.
func _build_flight_b() -> void:
	var batch := MeshBatch.new()
	var width := B_X.y - B_X.x
	var mid_x := (B_X.x + B_X.y) / 2.0
	for i in STEPS:
		var top := LANDING_Y + RISE * (i + 1)
		var z := LANDING_Z - TREAD * (i + 0.5)
		batch.box(_concrete, Vector3(width, RISE + 0.35, TREAD), Transform3D(Basis.IDENTITY, Vector3(mid_x, top - (RISE + 0.35) / 2.0, z)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(width, 0.03, 0.05), Transform3D(Basis.IDENTITY, Vector3(mid_x, top + 0.005, LANDING_Z - TREAD * i - 0.025)), false)
	# Sloped soffit under the steps.
	var from := Vector3(mid_x, LANDING_Y - 0.35, LANDING_Z)
	var to := Vector3(mid_x, GALLERY_Y - 0.35, FOOT_Z)
	var angle := atan2(LANDING_Y, RUN)
	batch.box(_concrete, Vector3(width, 0.3, from.distance_to(to)), Transform3D(Basis(Vector3.RIGHT, angle), (from + to) / 2.0 + Vector3(0.0, -0.15, 0.0)), false)
	# The dead space under it, closed off at the front.
	batch.box(_concrete, Vector3(width, LANDING_Y, 0.3), Transform3D(Basis.IDENTITY, Vector3(mid_x, LANDING_Y / 2.0, FRONT_Z + FRONT_WALL + 0.15)), false)
	_ramp(batch, Vector3(mid_x, LANDING_Y, LANDING_Z), Vector3(mid_x, GALLERY_Y, FOOT_Z), width)
	_rail(batch, Vector3(B_X.y - 0.12, LANDING_Y, LANDING_Z), Vector3(B_X.y - 0.12, GALLERY_Y, FOOT_Z), 1.0)
	batch.build(self, "FlightB")


## A walkable slope from one nosing line to the other (collision only).
func _ramp(batch: MeshBatch, from: Vector3, to: Vector3, width: float) -> void:
	var run := to - from
	# Tilted about X so the slab's length follows the run, up toward +Z or -Z.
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


# --- Landing and doors -------------------------------------------------------

## The landing: solid at the top of the lower flight, then a bridge over the
## service corridor to the doors in its outer wall, walled in either side.
func _build_landing() -> void:
	var batch := MeshBatch.new()
	var width := SLOT_X1 - SLOT_X0 - WALL * 2.0
	var cx := WESLAND_DOOR_X
	var in_hall := BACK_Z - LANDING_Z
	batch.box(_concrete, Vector3(width, LANDING_Y, in_hall), Transform3D(Basis.IDENTITY, Vector3(cx, LANDING_Y / 2.0, LANDING_Z + in_hall / 2.0)))
	var bridge := DOOR_Z - BACK_Z
	batch.box(_concrete, Vector3(SLOT_X1 - SLOT_X0, 0.4, bridge), Transform3D(Basis.IDENTITY, Vector3(cx, LANDING_Y - 0.2, BACK_Z + bridge / 2.0)))
	batch.box(MegablockKit.hazard_stripes(), Vector3(SLOT_X1 - SLOT_X0, 0.15, 0.05), Transform3D(Basis.IDENTITY, Vector3(cx, LANDING_Y - 0.35, BACK_Z + 0.02)), false)
	batch.box(MegablockKit.floor_grate(), Vector3(width, 0.02, DOOR_Z - LANDING_Z), Transform3D(Basis.IDENTITY, Vector3(cx, LANDING_Y + 0.011, (LANDING_Z + DOOR_Z) / 2.0)), false)
	# Walls either side of the bridge, from the deck to the ceiling.
	var wall_h := Megablock.CEILING - LANDING_Y + 0.4
	for x: float in [SLOT_X0 + WALL / 2.0, SLOT_X1 - WALL / 2.0]:
		batch.box(_concrete, Vector3(WALL, wall_h, bridge), Transform3D(Basis.IDENTITY, Vector3(x, LANDING_Y - 0.4 + wall_h / 2.0, BACK_Z + bridge / 2.0)))
	# Beams under the bridge, seen from the corridor.
	for x: float in [SLOT_X0 + 1.0, SLOT_X1 - 1.0]:
		batch.box(_dark, Vector3(0.3, 0.5, bridge), Transform3D(Basis.IDENTITY, Vector3(x, LANDING_Y - 0.65, BACK_Z + bridge / 2.0)), false)
	batch.build(self, "Landing")
	MegablockKit.litter(self, Vector3(cx, LANDING_Y, LANDING_Z + 1.5), 1.6, 14, 932)


func _build_doors() -> void:
	var facing := Basis(Vector3.UP, PI)  # Local +Z of each door looks toward the stairs.
	var batch := MeshBatch.new()
	var face_z := DOOR_Z - 0.02
	# Wesland: a wide steel double door under a lit lintel and an aquila.
	var frame := Transform3D(facing, Vector3(WESLAND_DOOR_X, LANDING_Y, face_z))
	var w := WESLAND_DOOR_WIDTH
	batch.box(_dark, Vector3(w + 0.5, 3.0, 0.2), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -0.05)), false)
	for side: float in [-1.0, 1.0]:
		batch.box(MegablockKit.metal_panel(Color(0.32, 0.36, 0.38)), Vector3(w / 2.0 - 0.04, 2.6, 0.1), frame * Transform3D(Basis.IDENTITY, Vector3(side * w / 4.0, 1.3, 0.08)), false)
		batch.box(MegablockKit.glow(Color(0.4, 1.0, 0.55), 1.2), Vector3(0.3, 0.5, 0.02), frame * Transform3D(Basis.IDENTITY, Vector3(side * w / 4.0, 1.7, 0.14)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.75, 0.35), 2.5), Vector3(w + 0.2, 0.06, 0.06), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.7, 0.14)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(w + 0.5, 0.15, 0.25), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.075, 0.08)), false)
	_aquila(batch, frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.4, 0.1)), 0.9)
	MegablockKit.neon_sign(self, Vector3(WESLAND_DOOR_X, LANDING_Y + 4.1, face_z - 0.1), "WESLAND WORKING TERMINUS", Color(1.0, 0.72, 0.3), 180.0, 0.55)
	var entrance := AreaDoor.new()
	entrance.name = "WeslandEntrance"
	entrance.label = "Enter the Wesland Working Terminus"
	entrance.target = "wesland"
	entrance.position = Vector3(WESLAND_DOOR_X, LANDING_Y, DOOR_Z - 0.5)
	entrance.size = Vector3(w, 2.4, 1.6)
	add_child(entrance)

	# The two side doors: narrow, shut for good.
	for entry: Array in SIDE_DOORS:
		var x: float = entry[0]
		var side_frame := Transform3D(facing, Vector3(x, LANDING_Y, face_z))
		batch.box(_dark, Vector3(1.3, 2.5, 0.2), side_frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, -0.05)), false)
		batch.box(MegablockKit.rusted_metal(), Vector3(1.0, 2.2, 0.1), side_frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.08)), false)
		batch.box(MegablockKit.metal_panel(Color(0.5, 0.15, 0.1)), Vector3(1.2, 0.12, 0.1), side_frame * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.0, 1.2, 0.18)), false)
		var plate := Label3D.new()
		plate.text = entry[1]
		plate.font_size = 24
		plate.pixel_size = 0.004
		plate.modulate = Color(0.85, 0.8, 0.65)
		plate.outline_size = 0
		plate.width = 260.0
		plate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plate.position = Vector3(x, LANDING_Y + 2.4, face_z - 0.16)
		plate.rotation.y = PI
		add_child(plate)
		var locked := AreaDoor.new()
		locked.name = "LockedDoor"
		locked.label = "Try the door"
		locked.locked_message = entry[2]
		locked.position = Vector3(x, LANDING_Y, DOOR_Z - 0.5)
		locked.size = Vector3(1.0, 2.4, 1.2)
		add_child(locked)
	batch.build(self, "Doors")

	# Where the Wesland security officer stands: beside the door, looking
	# back down the landing toward the stairs.
	var post := Marker3D.new()
	post.name = "WeslandGuardPost"
	post.position = Vector3(WESLAND_DOOR_X + w / 2.0 + 0.6, LANDING_Y, DOOR_Z - 1.4)
	post.add_to_group("guard_post")
	add_child(post)
	post.set_meta("face", to_global(Vector3(WESLAND_DOOR_X, LANDING_Y + 1.6, LANDING_Z)))


## A crude two-headed eagle in brass: body, two heads and swept wings.
func _aquila(batch: MeshBatch, xform: Transform3D, size: float) -> void:
	var brass := MegablockKit.metal_panel(Color(0.75, 0.58, 0.25))
	batch.box(brass, Vector3(0.18, 0.5, 0.06) * size, xform, false)
	for side: float in [-1.0, 1.0]:
		batch.box(brass, Vector3(0.1, 0.12, 0.06) * size, xform * Transform3D(Basis.IDENTITY, Vector3(side * 0.1, 0.3, 0.0) * size), false)
		for k in 3:
			var span := (0.55 - k * 0.12) * size
			batch.box(brass, Vector3(span, 0.06 * size, 0.05 * size), xform * Transform3D(Basis(Vector3.BACK, side * (0.35 - k * 0.18)), Vector3(side * (0.08 * size + span / 2.0), (0.12 - k * 0.1) * size, 0.0)), false)


# --- Up through the ceiling and out to the gallery --------------------------

## The stairwell over the upper flight, and a passage at first-floor level
## on top of the concourse ceiling, out through the apartment fronts.
func _build_passage() -> void:
	var batch := MeshBatch.new()
	var top := GALLERY_Y + PASSAGE_HEIGHT
	var back := CEILING_HOLE.end.y + WALL
	var length := back - FACADE_Z
	var mid_z := FACADE_Z + length / 2.0
	var cx := (B_X.x + B_X.y) / 2.0
	var width := B_X.y - B_X.x
	# Walls either side, the end wall over the stairwell, and a roof.
	for x: float in [B_X.x - WALL / 2.0, B_X.y + WALL / 2.0]:
		batch.box(_concrete, Vector3(WALL, PASSAGE_HEIGHT + 0.4, length), Transform3D(Basis.IDENTITY, Vector3(x, GALLERY_Y + (PASSAGE_HEIGHT - 0.4) / 2.0, mid_z)))
	batch.box(_concrete, Vector3(width + WALL * 2.0, PASSAGE_HEIGHT + 0.8, WALL), Transform3D(Basis.IDENTITY, Vector3(cx, GALLERY_Y + PASSAGE_HEIGHT / 2.0 - 0.4, back - WALL / 2.0)))
	batch.box(_concrete, Vector3(width + WALL * 2.0, 0.3, length), Transform3D(Basis.IDENTITY, Vector3(cx, top + 0.15, mid_z)))
	# The passage floor (the ceiling slab itself has no collision).
	var floor_len := FOOT_Z - FACADE_Z
	batch.add_solid(Vector3(width, 0.5, floor_len), Transform3D(Basis.IDENTITY, Vector3(cx, GALLERY_Y - 0.25, FACADE_Z + floor_len / 2.0)))
	batch.box(MegablockKit.floor_grate(), Vector3(width, 0.02, CEILING_HOLE.position.y - FACADE_Z), Transform3D(Basis.IDENTITY, Vector3(cx, GALLERY_Y + 0.011, (FACADE_Z + CEILING_HOLE.position.y) / 2.0)), false)
	# A door frame where it comes out through the apartment fronts.
	var fz := FACADE_Z - 0.03
	for x: float in [B_X.x - 0.1, B_X.y + 0.1]:
		batch.box(_dark, Vector3(0.2, 2.9, 0.5), Transform3D(Basis.IDENTITY, Vector3(x, GALLERY_Y + 1.45, fz + 0.2)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(width + 0.4, 0.2, 0.5), Transform3D(Basis.IDENTITY, Vector3(cx, GALLERY_Y + 2.9, fz + 0.2)), false)
	# Pipes along the passage wall.
	batch.rod(MegablockKit.rusted_metal(), 0.08, Vector3(B_X.x + 0.15, GALLERY_Y + 2.6, FACADE_Z + 0.4), Vector3(B_X.x + 0.15, GALLERY_Y + 2.6, back - 0.4))
	batch.rod(_steel, 0.05, Vector3(B_X.x + 0.15, GALLERY_Y + 2.3, FACADE_Z + 0.4), Vector3(B_X.x + 0.15, GALLERY_Y + 2.3, back - 0.4))
	batch.build(self, "Passage")
	var label := Label3D.new()
	label.text = "STAIR TO MEZZANINE\nWESLAND WORKING TERMINUS"
	label.font_size = 28
	label.pixel_size = 0.004
	label.modulate = Color(0.95, 0.8, 0.5)
	label.outline_size = 0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = Vector3(cx, GALLERY_Y + 3.2, fz - 0.06)
	label.rotation.y = PI
	add_child(label)
	MegablockKit.litter(self, Vector3(cx, GALLERY_Y, 25.0), 1.5, 14, 933)


## The first-floor gallery on this side is walkable: collision for its
## floor, the apartment fronts (open at the passage), the railing and the
## gallery above (Tower is visuals only), and barricades where it turns the
## corners.
func _build_gallery() -> void:
	var batch := MeshBatch.new()
	var half := Megablock.ATRIUM_HALF
	# The floor reaches just past the edge to take in the fascia strip.
	var lip := EDGE_Z - 0.1
	batch.add_solid(Vector3(half * 2.0, 0.5, FACADE_Z - lip), Transform3D(Basis.IDENTITY, Vector3(0.0, GALLERY_Y - 0.25, (lip + FACADE_Z) / 2.0)))
	# The fronts run full height, up to the second-floor gallery overhead,
	# and stand 0.1 m proud to take in the sills and door frames.
	var upper := GALLERY_Y + Megablock.FLOOR_HEIGHT - 0.5
	for span: Vector2 in [Vector2(-half, B_X.x - WALL), Vector2(B_X.y + WALL, half)]:
		batch.add_solid(Vector3(span.y - span.x, upper - GALLERY_Y, 0.5), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, (GALLERY_Y + upper) / 2.0, FACADE_Z + 0.15)))
	# The lintel over the passage where it comes through the fronts.
	var lintel_y := GALLERY_Y + 2.5
	batch.add_solid(Vector3(B_X.y - B_X.x + WALL * 2.0, upper - lintel_y, 0.4), Transform3D(Basis.IDENTITY, Vector3((B_X.x + B_X.y) / 2.0, (lintel_y + upper) / 2.0, FACADE_Z + 0.2)))
	# That gallery's slab, so the camera can't swing up through it.
	batch.add_solid(Vector3(half * 2.0, 0.5, FACADE_Z - EDGE_Z), Transform3D(Basis.IDENTITY, Vector3(0.0, upper + 0.25, (EDGE_Z + FACADE_Z) / 2.0)))
	batch.add_solid(Vector3(half * 2.0, 1.4, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, GALLERY_Y + 0.7, EDGE_Z + 0.08)))
	# Barricades of welded mesh where the gallery turns the corners, right at
	# the ends so the end flats' doors (see Apartments) stay clear.
	for x: float in [-half + 0.3, half - 0.3]:
		batch.box(_steel, Vector3(0.08, 2.4, FACADE_Z - EDGE_Z), Transform3D(Basis.IDENTITY, Vector3(x, GALLERY_Y + 1.2, (EDGE_Z + FACADE_Z) / 2.0)))
		batch.quad(MegablockKit.railing_mesh(), Vector2(FACADE_Z - EDGE_Z, 2.3), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x + 0.05, GALLERY_Y + 1.15, (EDGE_Z + FACADE_Z) / 2.0)), Color.WHITE, true)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.1, 0.25, FACADE_Z - EDGE_Z), Transform3D(Basis.IDENTITY, Vector3(x, GALLERY_Y + 2.35, (EDGE_Z + FACADE_Z) / 2.0)), false)
	batch.build(self, "Gallery")
	# A crate against the railing at each end, out of the way of the doors.
	for x: float in [-half + 3.6, half - 1.6]:
		MegablockKit.crate(self, Vector3(x, GALLERY_Y, EDGE_Z + 0.65), 4.0 if x < 0.0 else -6.0)


func _build_lights() -> void:
	var spots: Array = [
		# [position, colour, energy, range, kind]
		[Vector3((A_X.x + A_X.y) / 2.0, 3.4, FOOT_Z + 1.5), Color(1.0, 0.75, 0.45), 1.6, 7.0, PracticalLight.Kind.STEADY],
		[Vector3((A_X.x + A_X.y) / 2.0, 8.6, LANDING_Z - 1.0), Color(0.85, 0.95, 0.85), 1.4, 8.0, PracticalLight.Kind.FLUORESCENT],
		[Vector3(WESLAND_DOOR_X, LANDING_Y + 3.6, DOOR_Z - 2.5), Color(1.0, 0.7, 0.4), 2.2, 8.0, PracticalLight.Kind.STEADY],
		[Vector3((B_X.x + B_X.y) / 2.0, GALLERY_Y + 2.6, CEILING_HOLE.end.y - 1.0), Color(0.85, 0.95, 0.85), 1.6, 8.0, PracticalLight.Kind.FLUORESCENT],
		[Vector3((B_X.x + B_X.y) / 2.0, GALLERY_Y + 2.8, FACADE_Z + 3.5), Color(0.85, 0.95, 0.85), 1.3, 7.0, PracticalLight.Kind.FLUORESCENT],
	]
	for spot: Array in spots:
		var light := OmniLight3D.new()
		light.position = spot[0]
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		add_child(PracticalLight.make(light, spot[4]))

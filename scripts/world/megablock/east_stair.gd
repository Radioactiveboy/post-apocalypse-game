class_name EastStair
extends Node3D
## The grand stair on the east side of the atrium: a brutalist dog-leg that
## climbs from the atrium floor to a landing halfway up, then turns back on
## itself to the first-floor gallery. Off the landing are three doors in the
## face of the Administratum annexe: the Wesland Working Terminus in the
## middle (an AreaDoor into its own area, see AreaLoader), with a sealed
## records office and a locked maintenance hatch either side. A guard post
## marker ("guard_post" group) sits beside the Wesland door.
##
## Built in the east side's frame (Megablock.side_frame(1)): local +Z looks
## out from the atrium, local X runs along the east edge. In that frame:
##   flight A  z 11.0 .. 14.4, x -7.0 (floor) .. 1.1 (landing)
##   landing   z 11.0 .. 18.0, x 1.1 .. 5.5, at LANDING_Y
##   annexe    z 11.0 .. 18.0, x 5.5 .. 9.5, up to GALLERY_Y
##   flight B  z 14.6 .. 18.0, x 1.1 (landing) .. -7.0 (top)
##   top       z 14.6 .. 18.0, x -9.6 .. -7.0, at GALLERY_Y, open to the gallery

const GALLERY_Y := 10.8
const LANDING_Y := GALLERY_Y / 2.0
const STEPS := 30
const RISE := LANDING_Y / STEPS
const TREAD := 0.27
const RUN := TREAD * STEPS
const FOOT_X := -7.0
const LANDING_X := FOOT_X + RUN
const DOOR_WALL_X := 5.5
const ANNEXE_BACK_X := 9.5
const INNER_Z := 11.0
const SPLIT_Z := 14.5
const EDGE_Z := 18.0
const TOP_X := -9.6
## Where the doors stand along the landing (local z) and how wide they are.
const WESLAND_DOOR_Z := 13.4
const WESLAND_DOOR_WIDTH := 2.2
const SIDE_DOORS: Array = [[11.9, "ADMINISTRATUM RECORDS", "Sealed by order of the Administratum. A wax seal the size of your fist hangs off the bar."], [16.9, "MAINTENANCE 7E", "Locked. The keypad's been smashed in and someone's welded the frame shut."]]
## Local frame of the stair in the level: the east side.
const SIDE := 1
## The bit of first-floor gallery railing (local x range) taken out where
## the stair arrives; Tower leaves it open.
const GALLERY_GAP := Vector2(-12.0, -6.0)

var _concrete: Material
var _steel: Material
var _dark: Material


func _ready() -> void:
	transform = Megablock.side_frame(SIDE)
	_concrete = MegablockKit.concrete()
	_steel = MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	_dark = MegablockKit.metal_panel(Color(0.22, 0.21, 0.2))
	_build_flight_a()
	_build_flight_b()
	_build_landing_and_annexe()
	_build_doors()
	_build_gallery()
	_build_dressing()


## Where flight A's foot meets the atrium floor, in level space (for keeping
## clutter clear and for the doors' approach).
static func footprint() -> Rect2:
	# Local x -9.6 .. 9.5, z 11 .. 18, turned into the east frame.
	var a := Megablock.side_frame(SIDE) * Vector3(TOP_X - 0.5, 0.0, INNER_Z - 1.0)
	var b := Megablock.side_frame(SIDE) * Vector3(ANNEXE_BACK_X, 0.0, EDGE_Z)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z)))


# --- Flights ----------------------------------------------------------------

## The lower flight, solid concrete down to the floor, rising toward +X.
func _build_flight_a() -> void:
	var batch := MeshBatch.new()
	var width := SPLIT_Z - INNER_Z - 0.1
	var mid_z := INNER_Z + width / 2.0
	for i in STEPS:
		var top := RISE * (i + 1)
		batch.box(_concrete, Vector3(TREAD, top, width), Transform3D(Basis.IDENTITY, Vector3(FOOT_X + TREAD * (i + 0.5), top / 2.0, mid_z)), false)
		# Worn hazard nosing on every step.
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.05, 0.03, width), Transform3D(Basis.IDENTITY, Vector3(FOOT_X + TREAD * i + 0.025, top + 0.005, mid_z)), false)
	_ramp(batch, Vector3(FOOT_X, 0.0, mid_z), Vector3(LANDING_X, LANDING_Y, mid_z), width)
	# Solid fill under the ramp so nobody walks in under it from the side.
	const FILL := 6
	for k in FILL:
		var x0 := FOOT_X + RUN * k / FILL
		var h := LANDING_Y * k / FILL
		if h > 0.05:
			batch.add_solid(Vector3(RUN / FILL, h, width), Transform3D(Basis.IDENTITY, Vector3(x0 + RUN / FILL / 2.0, h / 2.0, mid_z)))
	# Parapet on the atrium side.
	_parapet(batch, Vector3(FOOT_X, 0.0, INNER_Z + 0.1), Vector3(LANDING_X, LANDING_Y, INNER_Z + 0.1))
	batch.build(self, "FlightA")


## The upper flight, a slab on columns, rising back toward -X.
func _build_flight_b() -> void:
	var batch := MeshBatch.new()
	var z0 := SPLIT_Z + 0.1
	var width := EDGE_Z - z0
	var mid_z := z0 + width / 2.0
	for i in STEPS:
		var top := LANDING_Y + RISE * (i + 1)
		var x := LANDING_X - TREAD * (i + 0.5)
		batch.box(_concrete, Vector3(TREAD, RISE + 0.3, width), Transform3D(Basis.IDENTITY, Vector3(x, top - (RISE + 0.3) / 2.0, mid_z)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.05, 0.03, width), Transform3D(Basis.IDENTITY, Vector3(LANDING_X - TREAD * i - 0.025, top + 0.005, mid_z)), false)
	# Sloped soffit under the steps.
	var from := Vector3(LANDING_X, LANDING_Y - 0.3, mid_z)
	var to := Vector3(FOOT_X, GALLERY_Y - 0.3, mid_z)
	var length := from.distance_to(to)
	var angle := atan2(LANDING_Y, RUN)
	batch.box(_concrete, Vector3(length, 0.3, width), Transform3D(Basis(Vector3.BACK, -angle), (from + to) / 2.0 + Vector3(0.0, -0.15, 0.0)), false)
	_ramp(batch, Vector3(LANDING_X, LANDING_Y, mid_z), Vector3(FOOT_X, GALLERY_Y, mid_z), width)
	# Columns carrying it, and the spine wall between the two flights.
	for x: float in [-5.0, -1.5]:
		var h := LANDING_Y + LANDING_Y * (LANDING_X - x) / RUN - 0.4
		batch.box(_concrete, Vector3(0.5, h, 0.5), Transform3D(Basis.IDENTITY, Vector3(x, h / 2.0, EDGE_Z - 0.4)))
	const SPINE := 8
	for k in SPINE:
		var x0 := FOOT_X + RUN * k / SPINE
		var x1 := x0 + RUN / SPINE
		# Up to a metre over flight B at this segment's high end.
		var h := LANDING_Y + LANDING_Y * (LANDING_X - x0) / RUN + 1.0
		batch.box(_concrete, Vector3(x1 - x0, h, 0.2), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, h / 2.0, SPLIT_Z)))
	# Railing on the open, concourse side.
	_parapet(batch, Vector3(LANDING_X, LANDING_Y, EDGE_Z - 0.05), Vector3(FOOT_X, GALLERY_Y, EDGE_Z - 0.05))
	# The top landing, open to the gallery on +Z.
	var top_len := FOOT_X - TOP_X
	batch.box(_concrete, Vector3(top_len, 0.5, width), Transform3D(Basis.IDENTITY, Vector3(TOP_X + top_len / 2.0, GALLERY_Y - 0.25, mid_z)))
	batch.box(_concrete, Vector3(0.6, GALLERY_Y - 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(TOP_X + 0.4, (GALLERY_Y - 0.5) / 2.0, z0 + 0.4)))
	_parapet(batch, Vector3(TOP_X, GALLERY_Y, z0), Vector3(FOOT_X, GALLERY_Y, z0))
	_parapet(batch, Vector3(TOP_X, GALLERY_Y, z0), Vector3(TOP_X, GALLERY_Y, EDGE_Z))
	batch.build(self, "FlightB")


## A walkable slope from one nosing line to the other (collision only).
func _ramp(batch: MeshBatch, from: Vector3, to: Vector3, width: float) -> void:
	var run := to - from
	var length := run.length()
	# Tilted about Z so the slab's length follows the run, up toward +X or -X.
	var basis := Basis(Vector3.BACK, atan2(run.y, absf(run.x)) * signf(run.x))
	var normal := basis.y
	batch.add_solid(Vector3(length, 0.3, width), Transform3D(basis, (from + to) / 2.0 - normal * 0.15))


## A steel handrail with posts from one point to another, following any
## slope, with a solid (invisible) barrier under it.
func _parapet(batch: MeshBatch, from: Vector3, to: Vector3) -> void:
	var up := Vector3.UP * 1.0
	batch.rod(_steel, 0.035, from + up, to + up)
	batch.rod(_steel, 0.025, from + up * 0.5, to + up * 0.5)
	var length := Vector2(to.x - from.x, to.z - from.z).length()
	var posts := maxi(int(length / 1.5), 1)
	for i in posts + 1:
		var p := from.lerp(to, float(i) / posts)
		batch.rod(_steel, 0.03, p, p + up)
	var mid := (from + to) / 2.0 + up * 0.6
	var dir := to - from
	var flat := Vector3(dir.x, 0.0, dir.z)
	var yaw := atan2(-flat.z, flat.x)
	var pitch := atan2(dir.y, flat.length())
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch)
	batch.add_solid(Vector3(dir.length(), 1.4, 0.1), Transform3D(basis, mid))


# --- Landing, annexe and doors --------------------------------------------

func _build_landing_and_annexe() -> void:
	var batch := MeshBatch.new()
	var depth := EDGE_Z - INNER_Z
	var mid_z := INNER_Z + depth / 2.0
	var landing_len := DOOR_WALL_X - LANDING_X
	# The landing: a solid block from the floor.
	batch.box(_concrete, Vector3(landing_len, LANDING_Y, depth), Transform3D(Basis.IDENTITY, Vector3(LANDING_X + landing_len / 2.0, LANDING_Y / 2.0, mid_z)))
	batch.box(MegablockKit.floor_grate(), Vector3(landing_len, 0.02, depth - 0.2), Transform3D(Basis.IDENTITY, Vector3(LANDING_X + landing_len / 2.0, LANDING_Y + 0.011, mid_z)), false)
	# The annexe block the doors are set in, up to the gallery.
	var annexe_len := ANNEXE_BACK_X - DOOR_WALL_X
	batch.box(_concrete, Vector3(annexe_len, GALLERY_Y, depth), Transform3D(Basis.IDENTITY, Vector3(DOOR_WALL_X + annexe_len / 2.0, GALLERY_Y / 2.0, mid_z)))
	# A heavy cornice and pilasters on the door face.
	batch.box(_dark, Vector3(0.5, 0.6, depth + 0.2), Transform3D(Basis.IDENTITY, Vector3(DOOR_WALL_X - 0.2, GALLERY_Y - 0.3, mid_z)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(0.52, 0.2, depth + 0.22), Transform3D(Basis.IDENTITY, Vector3(DOOR_WALL_X - 0.2, GALLERY_Y - 0.7, mid_z)), false)
	for z: float in [INNER_Z + 0.25, 15.1, EDGE_Z - 0.25]:
		batch.box(_concrete, Vector3(0.4, GALLERY_Y - LANDING_Y, 0.5), Transform3D(Basis.IDENTITY, Vector3(DOOR_WALL_X - 0.2, LANDING_Y + (GALLERY_Y - LANDING_Y) / 2.0, z)))
	# Landing rails on both open sides.
	_parapet(batch, Vector3(LANDING_X, LANDING_Y, INNER_Z + 0.1), Vector3(DOOR_WALL_X - 0.4, LANDING_Y, INNER_Z + 0.1))
	_parapet(batch, Vector3(LANDING_X, LANDING_Y, EDGE_Z - 0.05), Vector3(DOOR_WALL_X - 0.4, LANDING_Y, EDGE_Z - 0.05))
	# The landing's face toward the atrium: plinth band and a dead vox horn.
	batch.box(_dark, Vector3(landing_len + annexe_len, 0.35, 0.1), Transform3D(Basis.IDENTITY, Vector3(LANDING_X + (landing_len + annexe_len) / 2.0, LANDING_Y - 0.2, INNER_Z - 0.05)), false)
	batch.build(self, "Landing")
	# Light over the doors: a hard sodium lamp on an arm.
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.4)
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lamp.position = Vector3(DOOR_WALL_X - 1.6, LANDING_Y + 4.0, 14.5)
	add_child(PracticalLight.make(lamp, PracticalLight.Kind.STEADY))
	var low := OmniLight3D.new()
	low.light_color = Color(0.9, 0.85, 0.7)
	low.light_energy = 1.2
	low.omni_range = 8.0
	low.position = Vector3(-3.0, 3.2, INNER_Z - 1.0)
	add_child(PracticalLight.make(low, PracticalLight.Kind.FLUORESCENT))


func _build_doors() -> void:
	var facing := Basis(Vector3.UP, -PI / 2.0)  # Local +Z of each door looks down -X.
	var batch := MeshBatch.new()
	# Wesland: a wide steel double door under a lit lintel and an aquila.
	var frame := Transform3D(facing, Vector3(DOOR_WALL_X - 0.4, LANDING_Y, WESLAND_DOOR_Z))
	var w := WESLAND_DOOR_WIDTH
	batch.box(_dark, Vector3(w + 0.6, 3.4, 0.2), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.7, -0.05)), false)
	for side: float in [-1.0, 1.0]:
		batch.box(MegablockKit.metal_panel(Color(0.32, 0.36, 0.38)), Vector3(w / 2.0 - 0.04, 2.6, 0.1), frame * Transform3D(Basis.IDENTITY, Vector3(side * w / 4.0, 1.3, 0.08)), false)
		batch.box(MegablockKit.glow(Color(0.4, 1.0, 0.55), 1.2), Vector3(0.3, 0.5, 0.02), frame * Transform3D(Basis.IDENTITY, Vector3(side * w / 4.0, 1.7, 0.14)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.75, 0.35), 2.5), Vector3(w + 0.2, 0.06, 0.06), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.7, 0.14)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(w + 0.6, 0.15, 0.25), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.075, 0.08)), false)
	_aquila(batch, frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.6, 0.1)), 1.2)
	# A card reader by the door, its light green.
	batch.box(_dark, Vector3(0.22, 0.32, 0.08), frame * Transform3D(Basis.IDENTITY, Vector3(w / 2.0 + 0.45, 1.3, 0.1)), false)
	batch.box(MegablockKit.glow(Color(0.3, 1.0, 0.4), 3.0), Vector3(0.06, 0.06, 0.02), frame * Transform3D(Basis.IDENTITY, Vector3(w / 2.0 + 0.45, 1.38, 0.15)), false)
	MegablockKit.neon_sign(self, Vector3(DOOR_WALL_X - 0.55, LANDING_Y + 4.5, WESLAND_DOOR_Z), "WESLAND WORKING TERMINUS", Color(1.0, 0.72, 0.3), -90.0, 0.85)
	var entrance := AreaDoor.new()
	entrance.name = "WeslandEntrance"
	entrance.label = "Enter the Wesland Working Terminus"
	entrance.target = "wesland"
	entrance.position = Vector3(DOOR_WALL_X - 0.9, LANDING_Y, WESLAND_DOOR_Z)
	entrance.size = Vector3(1.6, 2.4, w)
	add_child(entrance)

	# The two side doors: narrow, shut for good.
	for entry: Array in SIDE_DOORS:
		var z: float = entry[0]
		var side_frame := Transform3D(facing, Vector3(DOOR_WALL_X - 0.4, LANDING_Y, z))
		batch.box(_dark, Vector3(1.5, 2.6, 0.2), side_frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.3, -0.05)), false)
		batch.box(MegablockKit.rusted_metal(), Vector3(1.1, 2.2, 0.1), side_frame * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.08)), false)
		batch.box(MegablockKit.metal_panel(Color(0.5, 0.15, 0.1)), Vector3(1.3, 0.12, 0.1), side_frame * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.0, 1.2, 0.18)), false)
		var plate := Label3D.new()
		plate.text = entry[1]
		plate.font_size = 28
		plate.pixel_size = 0.004
		plate.modulate = Color(0.85, 0.8, 0.65)
		plate.outline_size = 0
		plate.width = 300.0
		plate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plate.position = Vector3(DOOR_WALL_X - 0.33, LANDING_Y + 2.45, z)
		plate.rotation.y = -PI / 2.0
		add_child(plate)
		var locked := AreaDoor.new()
		locked.name = "LockedDoor"
		locked.label = "Try the door"
		locked.locked_message = entry[2]
		locked.position = Vector3(DOOR_WALL_X - 0.9, LANDING_Y, z)
		locked.size = Vector3(1.2, 2.4, 1.1)
		add_child(locked)
	batch.build(self, "Doors")

	# Where the Wesland security officer stands: beside the door, looking
	# down the landing toward the stairs.
	var post := Marker3D.new()
	post.name = "WeslandGuardPost"
	post.position = Vector3(DOOR_WALL_X - 1.0, LANDING_Y, WESLAND_DOOR_Z + WESLAND_DOOR_WIDTH / 2.0 + 0.9)
	post.add_to_group("guard_post")
	add_child(post)
	post.set_meta("face", to_global(Vector3(LANDING_X, LANDING_Y + 1.6, post.position.z)))


## A crude two-headed eagle in brass: body, two heads and swept wings.
func _aquila(batch: MeshBatch, xform: Transform3D, size: float) -> void:
	var brass := MegablockKit.metal_panel(Color(0.75, 0.58, 0.25))
	batch.box(brass, Vector3(0.18, 0.5, 0.06) * size, xform, false)
	for side: float in [-1.0, 1.0]:
		batch.box(brass, Vector3(0.1, 0.12, 0.06) * size, xform * Transform3D(Basis.IDENTITY, Vector3(side * 0.1, 0.3, 0.0) * size), false)
		for k in 3:
			var span := (0.55 - k * 0.12) * size
			batch.box(brass, Vector3(span, 0.06 * size, 0.05 * size), xform * Transform3D(Basis(Vector3.BACK, side * (0.35 - k * 0.18)), Vector3(side * (0.08 * size + span / 2.0), (0.12 - k * 0.1) * size, 0.0)), false)


# --- The first-floor gallery -----------------------------------------------

## The east gallery at the top of the stair is walkable: collision for its
## floor, the apartment fronts and the railing (Tower is visuals only), and
## barricades where it turns the corners.
func _build_gallery() -> void:
	var batch := MeshBatch.new()
	var half := Megablock.ATRIUM_HALF
	var facade := 21.2
	batch.add_solid(Vector3(half * 2.0, 0.5, facade - EDGE_Z), Transform3D(Basis.IDENTITY, Vector3(0.0, GALLERY_Y - 0.25, (EDGE_Z + facade) / 2.0)))
	batch.add_solid(Vector3(half * 2.0, 3.0, 0.4), Transform3D(Basis.IDENTITY, Vector3(0.0, GALLERY_Y + 1.5, facade + 0.2)))
	for span: Vector2 in [Vector2(-half, TOP_X), Vector2(FOOT_X, half)]:
		batch.add_solid(Vector3(span.y - span.x, 1.4, 0.1), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, GALLERY_Y + 0.7, EDGE_Z + 0.08)))
	# Tower leaves its railing out over GALLERY_GAP; rail the bits either
	# side of the stair head again.
	_parapet(batch, Vector3(GALLERY_GAP.x, GALLERY_Y, EDGE_Z + 0.08), Vector3(TOP_X, GALLERY_Y, EDGE_Z + 0.08))
	_parapet(batch, Vector3(FOOT_X, GALLERY_Y, EDGE_Z + 0.08), Vector3(GALLERY_GAP.y, GALLERY_Y, EDGE_Z + 0.08))
	# Barricades of welded mesh and crates where the gallery turns the corners.
	for x: float in [-half + 1.0, half - 1.0]:
		batch.box(_steel, Vector3(0.08, 2.4, facade - EDGE_Z), Transform3D(Basis.IDENTITY, Vector3(x, GALLERY_Y + 1.2, (EDGE_Z + facade) / 2.0)))
		batch.quad(MegablockKit.railing_mesh(), Vector2(facade - EDGE_Z, 2.3), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x + 0.05, GALLERY_Y + 1.15, facade)), Color.WHITE)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.1, 0.25, facade - EDGE_Z), Transform3D(Basis.IDENTITY, Vector3(x, GALLERY_Y + 2.35, (EDGE_Z + facade) / 2.0)), false)
	batch.build(self, "Gallery")
	for x: float in [-half + 1.7, half - 1.7]:
		MegablockKit.crate(self, Vector3(x, GALLERY_Y, EDGE_Z + 1.6), 12.0 if x < 0.0 else -8.0)


# --- Dressing ---------------------------------------------------------------

func _build_dressing() -> void:
	# A banner of the Administratum down the annexe face toward the atrium.
	var banner := MeshBatch.new()
	var cloth := MegablockKit.flat(Color(0.4, 0.06, 0.05), 0.95)
	var trim := MegablockKit.metal_panel(Color(0.75, 0.58, 0.25))
	var hang := Transform3D(Basis(Vector3.UP, PI), Vector3(7.5, 7.2, INNER_Z - 0.03))
	banner.quad(cloth, Vector2(2.4, 5.6), hang * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), Color.WHITE)
	banner.box(trim, Vector3(2.8, 0.1, 0.1), hang * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.85, -0.05)), false)
	_aquila(banner, hang * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.4, -0.03)), 1.6)
	banner.build(self, "Banner")
	var words := Label3D.new()
	words.text = "WESLAND\nWORKING\nTERMINUS\n\nMEZZANINE"
	words.font_size = 64
	words.pixel_size = 0.006
	words.modulate = Color(0.95, 0.82, 0.55)
	words.outline_size = 0
	words.position = Vector3(7.5, 6.2, INNER_Z - 0.06)
	words.rotation.y = PI
	add_child(words)
	# Crates and a squat under the upper flight, out of the way.
	for c: Array in [[Vector3(-4.2, 0.0, 16.4), 10.0], [Vector3(-3.0, 0.0, 16.9), -5.0], [Vector3(-3.6, 1.0, 16.6), 30.0], [Vector3(-0.8, 0.0, 16.2), 45.0]]:
		MegablockKit.crate(self, c[0], c[1])
	MegablockKit.litter(self, Vector3(-2.0, 0.0, 16.3), 2.0, 25, 931)
	MegablockKit.decal(self, "oil", Vector3(-6.5, 0.0, 12.6), Vector3(2.0, 0.0, 1.4), 20.0)
	MegablockKit.litter(self, Vector3(3.3, LANDING_Y, 14.5), 1.6, 14, 932)

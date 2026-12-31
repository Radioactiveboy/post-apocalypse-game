class_name Residents
extends Node3D
## The Residents' Association and Permit Office (町内会), on the south
## concourse next to the alley: Kiku Hanada's counter, three service windows
## of which one works, and more files than floor. It hands out permits
## (ResidentsPermits), takes complaints, and has a board of small jobs that
## changes every morning (ResidentsErrands). Built like the other single
## units (the node on the front line, centred, concourse toward -Z, the unit
## running back to +Z).
##
## It keeps the hive's hours: at curfew the shutter comes down (ShopHours)
## and Hanada goes home. So does Osbert Tull, who's next in the queue.
##
## It has the corner: its front carries on to the alley and turns down it
## (ResidentsCorner), with a back door from the alley into the office and a
## stair up to the members' meeting hall (ResidentsHall), where they meet of an
## evening (ResidentsMeeting).
##
## The Association runs everything in the block that the Kings can't be
## bothered to, which is most of it, and nothing they can.
##
## DialogueState flags: "residents_registered" (you're on the register) and
## the rest of ResidentsPermits.DEFS; "residents_helper" (you've done enough
## for them that there's always tea).

const GROUP := "residents"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 0
const SLOT := 1
## What ShopHours and NpcErrands know it by. It doesn't trade.
const TRADER := "residents"
const KEEPER := "hanada"
const REGULAR := "tull"
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
## Where its corner reaches, at the alley, and the floor of the hall upstairs.
const EDGE := Megablock.SLOT_WIDTH - BackOfHouse.ALLEY_HALF
const UPSTAIRS := 3.85
## How far up its alley is open to the concourse.
const ALLEY_OPEN := 8.9
const DOOR := Vector2(-2.55, -0.85)
const DOOR_HEIGHT := 2.45
const WINDOW := Vector2(0.05, 3.45)
const WINDOW_Y := Vector2(0.95, 2.45)
const SHUTTER := Vector2(-2.75, 3.65)
const COUNTER_Z := 4.45
const COUNTER_DEEP := 0.62
const COUNTER_HEIGHT := 1.0
## The bays along the counter, in the order the plates number them, -X end last.
const BAYS: Array[Vector2] = [Vector2(-0.85, 1.55), Vector2(-2.7, -0.85), Vector2(1.55, 3.9)]
## The staff's way round the end of it.
const STAFF_WAY := Vector2(-3.7, -2.75)
const HEAD_Y := 2.3
## The ceiling panel that's hanging down, counted from the door.
const HANGING := Vector2i(0, 3)
## The hooks that still have a key on: nine, of eighty-four.
const KEYS_LEFT: Array[Vector2i] = [Vector2i(1, 0), Vector2i(4, 1), Vector2i(9, 0), Vector2i(12, 2), Vector2i(6, 3), Vector2i(2, 4), Vector2i(10, 4), Vector2i(11, 4), Vector2i(7, 5)]
const CEILING := 3.45
## The tatami platform.
const MATS := Rect2(1.62, 1.55, 2.28, 2.25)
const MATS_HIGH := 0.34
const BOARD := Vector3(-3.66, 1.62, 2.45)
const TICKETS := Vector3(-0.42, 0.0, 0.72)
## Where Hanada's visitors stand.
const WINDOW_ONE := Vector3(0.35, 0.0, COUNTER_Z - 0.85)

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var keeper: Npc
## Tull, who's next.
var regular: Npc
var shutter: RollerShutter
var errands: ResidentsErrands
var corner: ResidentsCorner
var hall: ResidentsHall
var meeting: ResidentsMeeting

var _day_lights: Array[Light3D] = []
var _night_light: OmniLight3D
var _steam: SteamVent
var _serving: Label3D
var _remarked := false
var _concrete: Material
var _timber: Material
var _pale: Material
var _paint: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X, for keeping rubbish out of its door.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if `px` along a side is on its front, or within `margin` of it.
static func covers(side: int, px: float, margin := 0.6) -> bool:
	return side == SIDE and px > center_x() - WIDTH / 2.0 - margin and px < center_x() + EDGE + margin


## True if the alley centred on `cx` along a side is the one it's on the corner of.
static func has_corner(side: int, cx: float) -> bool:
	return side == SIDE and absf(cx - (-Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 1.5))) < 0.1


## True if `px` along a side is over the mouth of its alley, where there's no
## wall to put anything on.
static func over_alley(side: int, px: float) -> bool:
	return side == SIDE and px > center_x() + EDGE - 0.5 and px < center_x() + EDGE + BackOfHouse.ALLEY_HALF * 2.0 + 0.5


static func find(tree: SceneTree) -> Residents:
	return tree.get_first_node_in_group(GROUP) as Residents if tree else null


## Outside its door, in the world, for anybody's waypoint.
static func front_position() -> Vector3:
	return Megablock.side_frame(SIDE) * Vector3(center_x() + (DOOR.x + DOOR.y) / 2.0, 1.2, Megablock.SHOP_FRONT)


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.seed = 1201
	_concrete = MegablockKit.old_concrete()
	_timber = BoozerKit.wood(Color(0.55, 0.4, 0.3), 0.75)
	_pale = BoozerKit.wood(Color(0.95, 0.76, 0.55), 0.7)
	_paint = ResidentsKit.aged(ResidentsKit.CELADON, 0.6)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_front], ["Sign", _build_signboard], ["Eave", _build_eave], ["Shell", _build_shell], ["Ceiling", _build_ceiling], ["Counter", _build_counter], ["Office", _build_office], ["Mats", _build_mats], ["Public", _build_public], ["Papers", _build_papers]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0], part[0] != "Papers")
	corner = ResidentsCorner.new()
	corner.name = "Corner"
	add_child(corner)
	hall = ResidentsHall.new()
	hall.name = "Hall"
	add_child(hall)
	_build_street()
	_build_props()
	_build_lights()
	_build_spots()
	_place_keeper()
	_build_hours()
	errands = ResidentsErrands.new()
	errands.name = "Errands"
	add_child(errands)
	meeting = ResidentsMeeting.new()
	meeting.name = "Meeting"
	meeting.office = self
	add_child(meeting)


# --- The front --------------------------------------------------------------------

func _build_front(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var h := frontage_height
	for span: Vector2 in [Vector2(-half, DOOR.x), Vector2(DOOR.y, WINDOW.x), Vector2(WINDOW.y, half)]:
		_wall(batch, span.x, span.y, 0.0, h)
	_wall(batch, DOOR.x, DOOR.y, DOOR_HEIGHT, h)
	_wall(batch, WINDOW.x, WINDOW.y, 0.0, WINDOW_Y.x)
	_wall(batch, WINDOW.x, WINDOW.y, WINDOW_Y.y, h)
	var z := FRONT_WALL / 2.0
	# Celadon boards up to the sill, plaster gone the colour of tea above.
	var plaster := ResidentsKit.aged(Color(0.36, 0.33, 0.24), 0.9)
	for span: Vector2 in [Vector2(-half, DOOR.x), Vector2(DOOR.y, half)]:
		_facing(batch, _paint, span, Vector2(0.0, 0.95), 0.03)
	for span: Vector2 in [Vector2(-half, DOOR.x), Vector2(DOOR.y, WINDOW.x), Vector2(WINDOW.y, half)]:
		_facing(batch, plaster, span, Vector2(0.95, 3.4), 0.02)
	_facing(batch, plaster, Vector2(-half, half), Vector2(DOOR_HEIGHT + 0.08, 3.4), 0.021)
	var x := -half + 0.1
	while x < half:
		if x < DOOR.x - 0.02 or x > DOOR.y + 0.02:
			batch.box(_paint, Vector3(0.03, 0.95, 0.02), Transform3D(Basis.IDENTITY, Vector3(x, 0.475, -0.036)), false)
		x += 0.2
	# The sill, from the door to the end of the front.
	batch.bevel_box(_timber, Vector3(half - DOOR.y, 0.07, 0.14), Transform3D(Basis.IDENTITY, Vector3((DOOR.y + half) / 2.0, 0.97, -0.05)), 0.012, false)
	# Timber round the openings.
	for edge: float in [DOOR.x, DOOR.y]:
		batch.box(_timber, Vector3(0.14, DOOR_HEIGHT, FRONT_WALL + 0.12), Transform3D(Basis.IDENTITY, Vector3(edge, DOOR_HEIGHT / 2.0, z)), false)
	batch.box(_timber, Vector3(DOOR.y - DOOR.x + 0.3, 0.16, FRONT_WALL + 0.12), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, DOOR_HEIGHT, z)), false)
	var mid := (WINDOW.x + WINDOW.y) / 2.0
	var wide := WINDOW.y - WINDOW.x
	var tall := WINDOW_Y.y - WINDOW_Y.x
	for y: float in [WINDOW_Y.x, WINDOW_Y.y]:
		batch.box(_timber, Vector3(wide + 0.2, 0.12, FRONT_WALL + 0.12), Transform3D(Basis.IDENTITY, Vector3(mid, y, z)), false)
	for i in 5:
		batch.box(_timber, Vector3(0.12 if i in [0, 4] else 0.06, tall, 0.1), Transform3D(Basis.IDENTITY, Vector3(WINDOW.x + wide * i / 4.0, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, 0.12)), false)
	# Glass above, paper below, and a rail between.
	batch.box(_timber, Vector3(wide, 0.05, 0.07), Transform3D(Basis.IDENTITY, Vector3(mid, WINDOW_Y.x + 0.52, 0.12)), false)
	batch.quad(BoozerKit.clear_glass(), Vector2(wide, tall - 0.52), Transform3D(Basis(Vector3.UP, PI), Vector3(mid, WINDOW_Y.y - (tall - 0.52) / 2.0, 0.12)), Color.WHITE, true)
	for i in 4:
		var pane := WINDOW.x + wide * (i + 0.5) / 4.0
		for turn: float in [0.0, PI]:
			batch.quad(BoozerKit.lit_paper(Color(0.8, 0.6, 0.34), 0.42 if i != 2 else 0.2), Vector2(wide / 4.0, 0.52), Transform3D(Basis(Vector3.UP, turn), Vector3(pane, WINDOW_Y.x + 0.26, 0.12)))
		for k in 3:
			batch.box(_timber, Vector3(0.018, 0.52, 0.03), Transform3D(Basis.IDENTITY, Vector3(pane - wide / 8.0 + wide / 4.0 * (k + 1) / 4.0, WINDOW_Y.x + 0.26, 0.11)), false)
		batch.box(_timber, Vector3(wide / 4.0, 0.018, 0.03), Transform3D(Basis.IDENTITY, Vector3(pane, WINDOW_Y.x + 0.26, 0.11)), false)
	batch.add_solid(Vector3(wide, tall, 0.12), Transform3D(Basis.IDENTITY, Vector3(mid, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, 0.12)))
	# The sliding door, pushed back as far as it goes: it stuck there in spring.
	_slide(batch, DOOR.y + 0.36, 0.5)
	batch.box(FurnitureKit.bright_metal(), Vector3(DOOR.y - DOOR.x + 0.8, 0.02, 0.05), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0 + 0.3, 0.012, FRONT_WALL + 0.09)), false)
	batch.box(_timber, Vector3(DOOR.y - DOOR.x + 1.1, 0.08, 0.1), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0 + 0.4, 2.42, FRONT_WALL + 0.09)), false)


## One sliding leaf, its centre at `x` and mostly behind the wall.
func _slide(batch: MeshBatch, x: float, wide: float) -> void:
	var z := FRONT_WALL + 0.09
	for side: float in [-1.0, 1.0]:
		batch.box(_timber, Vector3(0.07, 2.36, 0.045), Transform3D(Basis.IDENTITY, Vector3(x + side * wide / 2.0, 1.2, z)), false)
	for y: float in [0.06, 0.8, 2.34]:
		batch.box(_timber, Vector3(wide, 0.09, 0.045), Transform3D(Basis.IDENTITY, Vector3(x, y, z)), false)
	batch.box(_paint, Vector3(wide, 0.7, 0.02), Transform3D(Basis.IDENTITY, Vector3(x, 0.43, z)), false)
	batch.box(BoozerKit.lit_paper(Color(0.7, 0.5, 0.28), 0.25), Vector3(wide, 1.5, 0.012), Transform3D(Basis.IDENTITY, Vector3(x, 1.57, z)), false)


func _build_signboard(batch: MeshBatch) -> void:
	var y := 4.86
	batch.bevel_box(_timber, Vector3(6.9, 1.46, 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.12)), 0.02, false)
	batch.quad_from_sheet(ResidentsKit.sheet(0.22), Vector2(6.7, 1.309), Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, y, -0.2)), ResidentsKit.uv("signboard"))
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.12, 1.6, 0.22), Transform3D(Basis.IDENTITY, Vector3(side * 3.42, y, -0.13)), 0.02, false)
	# Three swan-neck lamps over it.
	for x: float in [-2.3, 0.0, 2.3]:
		batch.rod(FurnitureKit.black_iron(), 0.02, Vector3(x, 5.95, 0.0), Vector3(x, 6.05, -0.5))
		batch.rod(FurnitureKit.black_iron(), 0.02, Vector3(x, 6.05, -0.5), Vector3(x, 5.9, -0.78))
		batch.lathe(_paint, PackedVector2Array([Vector2(0.19, 0.0), Vector2(0.17, 0.03), Vector2(0.06, 0.13), Vector2(0.03, 0.17)]), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(x, 5.76, -0.76)))
		batch.cylinder(MegablockKit.glow(ResidentsKit.LAMP, 2.2 if x < 2.0 else 0.25), 0.07, 0.05, Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(x, 5.78, -0.75)))
	# The post for the sun, and its iron ring.
	batch.rod(FurnitureKit.black_iron(), 0.035, Vector3(0.0, 6.95, 0.0), Vector3(0.0, 6.95, -0.32))
	batch.cylinder(FurnitureKit.black_iron(), 0.82, 0.08, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 6.95, -0.3)), true, false, 40)
	# The one that sticks out, for people coming along the concourse.
	batch.bevel_box(_timber, Vector3(0.16, 1.9, 0.8), Transform3D(Basis.IDENTITY, Vector3(3.74, 5.0, -0.72)), 0.02, false)
	for side: float in [-1.0, 1.0]:
		batch.box(BoozerKit.lit_paper(Color(0.8, 0.56, 0.24), 0.45), Vector3(0.01, 1.74, 0.66), Transform3D(Basis.IDENTITY, Vector3(3.74 + side * 0.085, 5.0, -0.72)), false)
	for y1: float in [4.35, 5.65]:
		batch.rod(FurnitureKit.black_iron(), 0.028, Vector3(3.74, y1, 0.0), Vector3(3.74, y1, -0.35))


func _build_eave(batch: MeshBatch) -> void:
	ResidentsKit.eave(batch, -3.75, EDGE + 0.4, Vector2(3.95, 0.0), Vector2(3.36, -1.2))
	for x: float in [-3.55, -0.4, 3.55]:
		batch.rod(_timber, 0.05, Vector3(x, 2.85, 0.0), Vector3(x, 3.4, -0.85), true)
	# Bench under the window.
	for side: float in [-1.0, 1.0]:
		batch.box(_timber, Vector3(0.09, 0.4, 0.34), Transform3D(Basis.IDENTITY, Vector3(1.75 + side * 0.75, 0.2, -0.42)), false)
	batch.bevel_box(_pale, Vector3(1.9, 0.06, 0.4), Transform3D(Basis.IDENTITY, Vector3(1.75, 0.43, -0.42)), 0.012)


func _build_street() -> void:
	var sun := MeshInstance3D.new()
	sun.name = "EnamelSun"
	var quad := QuadMesh.new()
	quad.size = Vector2(1.56, 1.56)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_texture = load(ResidentsKit.SUN)
	enamel.albedo_color = Color(0.8, 0.78, 0.74)
	enamel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	enamel.roughness = 0.3
	enamel.emission_enabled = true
	enamel.emission_texture = load(ResidentsKit.SUN)
	enamel.emission_energy_multiplier = 0.25
	quad.material = enamel
	sun.mesh = quad
	sun.position = Vector3(0.0, 6.95, -0.35)
	sun.rotation_degrees = Vector3(0.0, 180.0, 4.0)
	add_child(sun)
	for side: float in [-1.0, 1.0]:
		for i in 2:
			ResidentsKit.lettering(self, "許可"[i], Vector3(3.74 + side * 0.1, 5.42 - i * 0.82, -0.72), side * 90.0, 0.62, Color(0.28, 0.04, 0.02), false, true)
	# Lanterns along the eave, one character each, and the last one out.
	for i in 5:
		var lit := i != 3
		BoozerKit.lantern(self, Vector3(3.0 - i * 1.5, 3.2, -1.0), 0.46, Color(0.85, 0.36, 0.08) if lit else Color(0.09, 0.07, 0.04), "", 180.0)
		ResidentsKit.lettering(self, "幸町内会へ"[i], Vector3(3.0 - i * 1.5, 2.97, -1.175), 180.0, 0.17, ResidentsKit.INK, false, true)
	var cloth := MeshBatch.new()
	var door := (DOOR.x + DOOR.y) / 2.0
	BoozerKit.noren(self, cloth, Transform3D(Basis(Vector3.UP, PI), Vector3(door, 2.36, -0.04)), Vector2(DOOR.y - DOOR.x - 0.12, 0.6), "町内会", Color(0.1, 0.19, 0.15), Color(0.62, 0.52, 0.32))
	# Missing people, outside where the shutter doesn't cover them.
	var board := Vector3(-3.38, 1.75, -0.05)
	cloth.bevel_box(_timber, Vector3(1.12, 1.5, 0.06), Transform3D(Basis.IDENTITY, board), 0.015, false)
	cloth.box(MegablockKit.flat(Color(0.2, 0.13, 0.08), 1.0), Vector3(1.02, 1.4, 0.065), Transform3D(Basis.IDENTITY, board), false)
	for i in 8:
		ResidentsKit.pin(cloth, "missing", i, board + Vector3(0.36 - (i % 3) * 0.35 + (0.17 if i > 5 else 0.0), 0.43 - (i / 3) * 0.45, -0.036 - (i % 2) * 0.004), 180.0, 0.29, _rng.randf_range(-0.09, 0.09))
	# And a few notices round the door and in the window.
	for spot: Array in [[4, Vector3(-0.4, 1.95, -0.03), 0.38], [2, Vector3(-0.4, 1.35, -0.032), 0.34], [6, Vector3(3.72, 1.75, -0.03), 0.36], [0, Vector3(0.45, 1.8, 0.1), 0.3], [5, Vector3(3.05, 1.85, 0.1), 0.3]]:
		ResidentsKit.pin(cloth, "notice", spot[0], spot[1], 180.0, spot[2], _rng.randf_range(-0.05, 0.05))
	cloth.build(self, "Cloth", false)
	GrimeKit.model(self, "Megaphone_01", Vector3(-3.3, 4.05, -0.35), 90.0, 1.5, false)
	for pot: Array in [[Vector3(3.35, 1.0, -0.06), 1.1], [Vector3(0.62, 0.46, -0.42), 1.0], [Vector3(2.95, 0.0, -0.5), 1.8], [Vector3(3.4, 0.0, -0.42), 1.4]]:
		GrimeKit.model(self, "potted_plant_04", pot[0], _rng.randf() * 360.0, pot[1], false)
	NpcNavigation.block(self, Vector3(3.1, 0.0, -0.45), 0.45)
	NpcNavigation.block(self, Vector3(1.75, 0.0, -0.42), 0.8)
	for stain: Array in [
		["leak", Vector3(-3.7, 5.2, -0.06), Vector2(0.7, 2.4)], ["rust_streak", Vector3(0.1, 5.95, -0.09), Vector2(1.3, 0.9)],
		["dirt", Vector3(1.6, 0.45, -0.05), Vector2(3.6, 0.95)], ["leak", Vector3(0.0, 2.95, -0.045), Vector2(1.5, 1.0)],
		["graffiti_2", Vector3(2.5, 0.52, -0.055), Vector2(1.4, 0.75)], ["rust_streak", Vector3(-2.3, 3.0, -0.045), Vector2(1.2, 1.2)],
	]:
		MegablockKit.wall_decal(self, stain[0], stain[1], stain[2], 180.0)
	MegablockKit.decal(self, "dirt", Vector3(-1.6, 0.0, -1.2), Vector3(2.8, 0.0, 2.0))
	MegablockKit.decal(self, "puddle", Vector3(2.0, 0.0, -1.6), Vector3(2.4, 0.0, 1.4), 40.0)
	MegablockKit.litter(self, Vector3(1.8, 0.0, -1.5), 1.8, 16, 1202)
	MegablockKit.pipe_run(self, Vector3(-3.88, 2.7, -0.1), Vector3(-3.88, 7.6, -0.1), 0.06)
	MegablockKit.cable_run(self, Vector3(3.8, 6.3, -0.3), Vector3(-3.8, 6.2, -0.3), 0.5, 3)


# --- Inside ------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var left := -half + SIDE_WALL
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(-half + SIDE_WALL / 2.0, frontage_height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0)))
	batch.box(_concrete, Vector3(WIDTH, 0.25, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, UPSTAIRS - 0.125, mid_z)))
	# The wall between it and the stair, with the way through at either end.
	var arch := ResidentsCorner.ARCH
	var office_way := ResidentsCorner.OFFICE_WAY
	var runs: Array[Vector2] = [Vector2(FRONT_WALL, arch.x), Vector2(arch.y, office_way.x), Vector2(office_way.y, DEPTH)]
	for run in runs:
		batch.box(_concrete, Vector3(0.08, UPSTAIRS - 0.25, run.y - run.x), Transform3D(Basis.IDENTITY, Vector3(half - 0.04, (UPSTAIRS - 0.25) / 2.0, (run.x + run.y) / 2.0)))
	for gap: Vector2 in [arch, office_way]:
		var over := UPSTAIRS - 0.25 - ResidentsCorner.WAY_HIGH
		batch.box(_concrete, Vector3(0.08, over, gap.y - gap.x), Transform3D(Basis.IDENTITY, Vector3(half - 0.04, ResidentsCorner.WAY_HIGH + over / 2.0, (gap.x + gap.y) / 2.0)))
	# Green and cream lino in squares, worn through to the screed along the
	# way from the door to the counter.
	var lino: Array[Material] = [ResidentsKit.aged(Color(0.1, 0.15, 0.12), 0.5), ResidentsKit.aged(Color(0.31, 0.27, 0.18), 0.5)]
	batch.box(MegablockKit.flat(Color(0.13, 0.11, 0.09), 0.95), Vector3(WIDTH - SIDE_WALL, 0.012, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 0.003, mid_z)), false)
	for i in 15:
		for j in 16:
			var at := Vector3(left + 0.255 + i * 0.51, 0.006, FRONT_WALL + 0.255 + j * 0.51)
			var path := absf(at.x - lerpf(-1.7, 0.2, clampf(at.z / COUNTER_Z, 0.0, 1.0)))
			if at.z < COUNTER_Z and path < 0.8 and _rng.randf() < 0.34 or _rng.randf() < 0.07:
				continue
			var lifted := Basis(Vector3(_rng.randf_range(-1.0, 1.0), 0.0, 1.0).normalized(), 0.035) if _rng.randf() < 0.06 else Basis.IDENTITY
			batch.box(lino[(i + j) % 2], Vector3(0.505, 0.014, 0.505), Transform3D(lifted, at), false)
	# Celadon to shoulder height, a brown rail, nicotine above.
	var cream := ResidentsKit.aged(Color(0.33, 0.29, 0.19), 0.9)
	var rail := BoozerKit.wood(Color(0.42, 0.28, 0.2))
	for face: Array in [
		[Vector3(left, 0.0, mid_z), PI / 2.0, DEPTH - FRONT_WALL],
		[Vector3(half - 0.08, 0.0, (arch.y + office_way.x) / 2.0), -PI / 2.0, office_way.x - arch.y], [Vector3(half - 0.08, 0.0, (office_way.y + DEPTH) / 2.0), -PI / 2.0, DEPTH - office_way.y],
		[Vector3(0.0, 0.0, DEPTH), PI, WIDTH],
	]:
		var turn := Basis(Vector3.UP, face[1])
		var foot: Vector3 = face[0]
		batch.box(_paint, Vector3(face[2], 1.25, 0.03), Transform3D(turn, foot + turn * Vector3(0.0, 0.625, 0.015)), false)
		batch.box(cream, Vector3(face[2], CEILING - 1.25, 0.02), Transform3D(turn, foot + turn * Vector3(0.0, (CEILING + 1.25) / 2.0, 0.01)), false)
		batch.box(rail, Vector3(face[2], 0.08, 0.05), Transform3D(turn, foot + turn * Vector3(0.0, 1.27, 0.025)), false)
		batch.box(rail, Vector3(face[2], 0.14, 0.04), Transform3D(turn, foot + turn * Vector3(0.0, 0.07, 0.02)), false)
	for gap: Vector2 in [arch, office_way]:
		batch.box(cream, Vector3(0.02, CEILING - ResidentsCorner.WAY_HIGH, gap.y - gap.x), Transform3D(Basis.IDENTITY, Vector3(half - 0.09, (CEILING + ResidentsCorner.WAY_HIGH) / 2.0, (gap.x + gap.y) / 2.0)), false)
	# The back of the front wall.
	for over: Array in [[DOOR, DOOR_HEIGHT], [WINDOW, WINDOW_Y.y]]:
		var gap: Vector2 = over[0]
		batch.box(cream, Vector3(gap.y - gap.x, CEILING - float(over[1]), 0.02), Transform3D(Basis.IDENTITY, Vector3((gap.x + gap.y) / 2.0, (CEILING + float(over[1])) / 2.0, FRONT_WALL + 0.01)), false)
	batch.box(_paint, Vector3(WINDOW.y - WINDOW.x, WINDOW_Y.x, 0.02), Transform3D(Basis.IDENTITY, Vector3((WINDOW.x + WINDOW.y) / 2.0, WINDOW_Y.x / 2.0, FRONT_WALL + 0.01)), false)
	for span: Vector2 in [Vector2(left, DOOR.x), Vector2(DOOR.y, WINDOW.x), Vector2(WINDOW.y, half)]:
		batch.box(cream, Vector3(span.y - span.x, CEILING, 0.02), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, CEILING / 2.0, FRONT_WALL + 0.01)), false)


## A hung ceiling of stained panels, some of them down.
func _build_ceiling(batch: MeshBatch) -> void:
	var board: Array[Material] = [ResidentsKit.aged(Color(0.34, 0.31, 0.22), 0.95), ResidentsKit.aged(Color(0.27, 0.23, 0.15), 0.95)]
	var strip := MegablockKit.flat(Color(0.2, 0.19, 0.15), 0.7)
	var left := -WIDTH / 2.0 + SIDE_WALL
	var wide := (WIDTH - SIDE_WALL) / 6.0
	var deep := (DEPTH - FRONT_WALL) / 7.0
	for i in 6:
		for j in 7:
			if Vector2i(i, j) in [Vector2i(1, 1), Vector2i(4, 5), Vector2i(5, 5), Vector2i(2, 2), Vector2i(3, 6)]:
				continue
			var at := Vector3(left + (i + 0.5) * wide, CEILING, FRONT_WALL + (j + 0.5) * deep)
			if Vector2i(i, j) == HANGING:
				# Let go along one side: it hangs by the other.
				var hung := Basis(Vector3.BACK, -1.15)
				batch.box(board[1], Vector3(wide - 0.02, 0.03, deep - 0.02), Transform3D(hung, at + Vector3(-wide / 2.0, 0.0, 0.0) + hung * Vector3(wide / 2.0, 0.0, 0.0)), false)
				continue
			var sag := Basis(Vector3.BACK, 0.05) if Vector2i(i, j) == Vector2i(1, 2) else Basis.IDENTITY
			batch.box(board[1 if _rng.randf() < 0.45 else 0], Vector3(wide - 0.02, 0.03, deep - 0.02), Transform3D(sag, at), false)
	for i in 7:
		batch.box(strip, Vector3(0.035, 0.04, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(left + i * wide, CEILING - 0.012, (DEPTH + FRONT_WALL) / 2.0)), false)
	for j in 8:
		batch.box(strip, Vector3(WIDTH - SIDE_WALL, 0.04, 0.035), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, CEILING - 0.012, FRONT_WALL + j * deep)), false)


## Three windows: one open, one buried, one shut for years.
func _build_counter(batch: MeshBatch) -> void:
	var left := STAFF_WAY.y
	var right := WIDTH / 2.0 - 0.08
	var mid := (left + right) / 2.0
	var wide := right - left
	var z := COUNTER_Z + COUNTER_DEEP / 2.0
	# The way round the end, for staff: a post, the head carried over, a
	# curtain and a flap that's been up since the hinge went.
	var way := (STAFF_WAY.x + STAFF_WAY.y) / 2.0
	var gap := STAFF_WAY.y - STAFF_WAY.x
	batch.bevel_box(_timber, Vector3(gap, 0.62, 0.1), Transform3D(Basis.IDENTITY, Vector3(way, HEAD_Y + 0.31, z)), 0.015, false)
	batch.box(_timber, Vector3(gap, CEILING - HEAD_Y - 0.62, 0.05), Transform3D(Basis.IDENTITY, Vector3(way, (CEILING + HEAD_Y + 0.62) / 2.0, z)), false)
	batch.box(_timber, Vector3(0.1, HEAD_Y, 0.14), Transform3D(Basis.IDENTITY, Vector3(STAFF_WAY.x + 0.05, HEAD_Y / 2.0, z)), false)
	batch.bevel_box(_pale, Vector3(0.05, 0.6, COUNTER_DEEP - 0.04), Transform3D(Basis(Vector3.BACK, 0.06), Vector3(left + 0.05, COUNTER_HEIGHT + 0.32, z)), 0.012, false)
	batch.box(_timber, Vector3(wide, COUNTER_HEIGHT - 0.05, COUNTER_DEEP - 0.12), Transform3D(Basis.IDENTITY, Vector3(mid, (COUNTER_HEIGHT - 0.05) / 2.0, z)))
	batch.bevel_box(_pale, Vector3(wide, 0.06, COUNTER_DEEP), Transform3D(Basis.IDENTITY, Vector3(mid, COUNTER_HEIGHT - 0.02, z)), 0.015)
	var x := left + 0.09
	while x < right:
		batch.box(_paint, Vector3(0.165, 0.78, 0.02), Transform3D(Basis.IDENTITY, Vector3(x, 0.52, COUNTER_Z + 0.05)), false)
		x += 0.18
	batch.box(_timber, Vector3(wide, 0.13, 0.04), Transform3D(Basis.IDENTITY, Vector3(mid, 0.065, COUNTER_Z + 0.045)), false)
	batch.box(BoozerKit.brass(), Vector3(wide, 0.025, 0.02), Transform3D(Basis.IDENTITY, Vector3(mid, 0.93, COUNTER_Z + 0.03)), false)
	# Posts, and a head over them for the plates to hang on.
	for post: float in [left + 0.06, -0.85, 1.55, right - 0.06]:
		batch.box(_timber, Vector3(0.12, CEILING - COUNTER_HEIGHT, 0.14), Transform3D(Basis.IDENTITY, Vector3(post, (CEILING + COUNTER_HEIGHT) / 2.0, z)), false)
	batch.bevel_box(_timber, Vector3(wide, 0.62, 0.1), Transform3D(Basis.IDENTITY, Vector3(mid, HEAD_Y + 0.31, z)), 0.015, false)
	BoozerKit.lattice(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(mid, (HEAD_Y + 0.62 + CEILING) / 2.0, z)), Vector2(wide, CEILING - HEAD_Y - 0.62), Color(0.75, 0.46, 0.2) * 0.3, _timber, 12)
	# Nobody climbs over.
	batch.add_solid(Vector3(wide, CEILING - COUNTER_HEIGHT, 0.1), Transform3D(Basis.IDENTITY, Vector3(mid, (CEILING + COUNTER_HEIGHT) / 2.0, z)))
	for i in 3:
		batch.quad_from_sheet(ResidentsKit.sheet(0.25), Vector2(0.86, 0.44), Transform3D(Basis(Vector3.UP, PI), Vector3((BAYS[i].x + BAYS[i].y) / 2.0 + (0.45 if i == 0 else 0.0), HEAD_Y + 0.31, z - 0.056)), ResidentsKit.uv("plate", i))
	# Window 3's shutter, behind the mats, and its bars.
	var shut := BAYS[2]
	batch.box(MegablockKit.tinted_metal_panel(), Vector3(shut.y - shut.x - 0.1, HEAD_Y - COUNTER_HEIGHT, 0.05), Transform3D(Basis.IDENTITY, Vector3((shut.x + shut.y) / 2.0, (HEAD_Y + COUNTER_HEIGHT) / 2.0, z)), false, MegablockKit.panel_tint(Color(0.2, 0.24, 0.26)))
	for i in 9:
		var y := COUNTER_HEIGHT + 0.08 + i * 0.145
		batch.box(FurnitureKit.steel(), Vector3(shut.y - shut.x - 0.12, 0.02, 0.07), Transform3D(Basis.IDENTITY, Vector3((shut.x + shut.y) / 2.0, y, z)), false)
	# Window 2: what's come in, in the order it came in.
	for i in 9:
		var px := -2.48 + i * 0.185
		ResidentsKit.pile(batch, Vector3(px, COUNTER_HEIGHT + 0.01, z + _rng.randf_range(-0.08, 0.08)), [0.75, 1.12, 0.5, 0.3, 0.42, 0.85, 1.05, 0.7, 0.35][i], _rng, Vector2(0.17, 0.3))
	for i in 5:
		ResidentsKit.pile(batch, Vector3(-2.52 + i * 0.33, 0.0, COUNTER_Z - 0.24), [0.8, 1.05, 0.6, 0.32, 0.2][i], _rng)
	batch.add_solid(Vector3(1.55, 1.0, 0.4), Transform3D(Basis.IDENTITY, Vector3(-1.93, 0.5, COUNTER_Z - 0.2)))
	# On window 1's sill: a rack of rubber stamps, the pad, the tray, her bell.
	var top := COUNTER_HEIGHT + 0.01
	batch.box(_timber, Vector3(0.5, 0.03, 0.12), Transform3D(Basis.IDENTITY, Vector3(1.15, top + 0.17, z)), false)
	for side: float in [-1.0, 1.0]:
		batch.box(_timber, Vector3(0.02, 0.18, 0.12), Transform3D(Basis.IDENTITY, Vector3(1.15 + side * 0.25, top + 0.09, z)), false)
	for i in 6:
		var at := Vector3(0.95 + i * 0.08, top + 0.14, z - 0.03)
		batch.box(FurnitureKit.paint(ResidentsKit.FILES[(i * 3) % 8]), Vector3(0.05, 0.03, 0.05), Transform3D(Basis.IDENTITY, at + Vector3(0.0, -0.05, 0.0)), false)
		batch.lathe(_pale, PackedVector2Array([Vector2(0.012, -0.03), Vector2(0.01, 0.03), Vector2(0.022, 0.07), Vector2(0.018, 0.1), Vector2(0.0, 0.105)]), Transform3D(Basis.IDENTITY, at), 10)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.18, 0.02, 0.12), Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.72, top + 0.01, z - 0.1)), 0.005, false)
	batch.box(MegablockKit.flat(Color(0.35, 0.04, 0.03), 0.6), Vector3(0.14, 0.004, 0.09), Transform3D(Basis(Vector3.UP, 0.2), Vector3(0.72, top + 0.022, z - 0.1)), false)
	batch.lathe(BoozerKit.brass(), PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.068, 0.02), Vector2(0.04, 0.045), Vector2(0.012, 0.052), Vector2(0.012, 0.066), Vector2(0.0, 0.068)]), Transform3D(Basis.IDENTITY, Vector3(-0.1, top, z - 0.16)))
	ResidentsKit.pile(batch, Vector3(-0.6, top, z), 0.34, _rng)
	ResidentsKit.pile(batch, Vector3(-0.32, top, z + 0.06), 0.12, _rng)
	for i in 4:
		batch.quad_from_sheet(ResidentsKit.sheet(), Vector2(0.2, 0.267), Transform3D(Basis(Vector3.UP, PI + _rng.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.36 + i * 0.03, top + 0.004 + i * 0.002, z - 0.05)), ResidentsKit.uv("poster", 2))


## Behind the counter.
func _build_office(batch: MeshBatch) -> void:
	var back := DEPTH - 0.05
	# Pigeonholes to the ceiling, one to a floor and flat, long since given up on.
	var holes := Rect2(-3.6, 0.2, 3.3, 3.1)
	var columns := 9
	var rows := 8
	batch.box(MegablockKit.flat(Color(0.05, 0.035, 0.025), 1.0), Vector3(holes.size.x, holes.size.y, 0.02), Transform3D(Basis.IDENTITY, Vector3(holes.position.x + holes.size.x / 2.0, holes.position.y + holes.size.y / 2.0, back)), false)
	for i in columns + 1:
		batch.box(_timber, Vector3(0.03, holes.size.y, 0.34), Transform3D(Basis.IDENTITY, Vector3(holes.position.x + holes.size.x * i / columns, holes.position.y + holes.size.y / 2.0, back - 0.17)), false)
	for j in rows + 1:
		batch.box(_timber, Vector3(holes.size.x, 0.03, 0.34), Transform3D(Basis.IDENTITY, Vector3(holes.position.x + holes.size.x / 2.0, holes.position.y + holes.size.y * j / rows, back - 0.17)), false)
	for i in columns:
		for j in rows:
			var foot := Vector3(holes.position.x + holes.size.x * (i + 0.5) / columns, holes.position.y + holes.size.y * j / rows + 0.02, back - 0.19)
			if _rng.randf() < 0.6:
				ResidentsKit.pile(batch, foot, _rng.randf_range(0.05, 0.3), _rng, Vector2(0.24, 0.3))
			elif _rng.randf() < 0.7:
				ResidentsKit.shelve(batch, foot + Vector3(0.16, 0.0, 0.0), Basis(Vector3.UP, PI), _rng.randf_range(0.12, 0.32), 0.3, _rng)
	# The key board: a hook for every lock in the block, and hardly a key.
	var keys := Vector3(1.05, 1.75, back)
	batch.bevel_box(_timber, Vector3(2.0, 1.2, 0.05), Transform3D(Basis.IDENTITY, keys), 0.015, false)
	batch.box(_paint, Vector3(1.88, 1.08, 0.055), Transform3D(Basis.IDENTITY, keys), false)
	for i in 14:
		for j in 6:
			var hook := keys + Vector3(0.84 - i * 0.13, 0.42 - j * 0.175, -0.03)
			batch.rod(BoozerKit.brass(), 0.004, hook, hook + Vector3(0.0, 0.0, -0.035))
			batch.box(ResidentsKit.paper(), Vector3(0.07, 0.028, 0.004), Transform3D(Basis.IDENTITY, hook + Vector3(0.0, 0.04, 0.0)), false, ResidentsKit.PAPER_EDGE)
			if Vector2i(i, j) in KEYS_LEFT:
				batch.box(BoozerKit.brass(), Vector3(0.012, 0.085, 0.005), Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.12, 0.12)), hook + Vector3(0.0, -0.05, -0.025)), false)
				batch.cylinder(BoozerKit.brass(), 0.02, 0.005, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), hook + Vector3(0.0, -0.012, -0.025)))
				batch.box(FurnitureKit.paint(ResidentsKit.FILES[_rng.randi() % 8]), Vector3(0.035, 0.05, 0.004), Transform3D(Basis.IDENTITY, hook + Vector3(0.012, -0.11, -0.02)), false)
	# Files on the floor, where the pigeonholes ran out.
	for i in 8:
		ResidentsKit.pile(batch, Vector3(-3.4 + i * 0.33 + _rng.randf_range(-0.05, 0.05), 0.0, 7.55 + _rng.randf_range(-0.2, 0.2)), _rng.randf_range(0.4, 1.7), _rng)
	batch.add_solid(Vector3(2.7, 1.5, 0.75), Transform3D(Basis.IDENTITY, Vector3(-2.3, 0.75, 7.6)))
	for i in 2:
		ResidentsKit.pile(batch, Vector3(3.6, 0.0, 5.32 + i * 0.36), [1.85, 1.2][i], _rng, Vector2(0.32, 0.26))
	# Her shrine, up in the corner, with a cup of something.
	var shrine := Vector3(3.2, 2.62, back - 0.2)
	batch.bevel_box(_pale, Vector3(0.95, 0.04, 0.36), Transform3D(Basis.IDENTITY, shrine), 0.01, false)
	batch.box(_pale, Vector3(0.36, 0.26, 0.18), Transform3D(Basis.IDENTITY, shrine + Vector3(0.0, 0.15, 0.03)), false)
	batch.prism(_timber, PackedVector2Array([Vector2(-0.27, 0.0), Vector2(0.27, 0.0), Vector2(0.0, 0.17)]), 0.3, Transform3D(Basis.IDENTITY, shrine + Vector3(0.0, 0.28, 0.02)), false)
	for side: float in [-1.0, 1.0]:
		batch.cylinder(MegablockKit.flat(Color(0.55, 0.53, 0.46), 0.3), 0.025, 0.07, Transform3D(Basis.IDENTITY, shrine + Vector3(side * 0.27, 0.055, -0.08)))
		batch.cylinder(MegablockKit.glow(Color(1.0, 0.55, 0.2), 2.5), 0.008, 0.03, Transform3D(Basis.IDENTITY, shrine + Vector3(side * 0.37, 0.09, -0.06)))
	batch.rod(BoozerKit.wood(Color(0.9, 0.75, 0.4)), 0.018, shrine + Vector3(-0.42, 0.52, -0.12), shrine + Vector3(0.42, 0.52, -0.12), true)


## The tatami corner: three and a half mats on a step, with a lamp behind
## the paper and a table nobody hurries you away from.
func _build_mats(batch: MeshBatch) -> void:
	var c := MATS.get_center()
	var front := FurnitureKit.black_iron()
	batch.box(_timber, Vector3(MATS.size.x, MATS_HIGH - 0.03, MATS.size.y), Transform3D(Basis.IDENTITY, Vector3(c.x, (MATS_HIGH - 0.03) / 2.0, c.y)))
	batch.bevel_box(_pale, Vector3(0.09, 0.09, MATS.size.y + 0.04), Transform3D(Basis.IDENTITY, Vector3(MATS.position.x, MATS_HIGH - 0.03, c.y)), 0.012, false)
	batch.bevel_box(_pale, Vector3(MATS.size.x, 0.09, 0.09), Transform3D(Basis.IDENTITY, Vector3(c.x, MATS_HIGH - 0.03, MATS.position.y)), 0.012, false)
	# A step up, so you can walk on.
	batch.bevel_box(_pale, Vector3(0.36, 0.17, 1.0), Transform3D(Basis.IDENTITY, Vector3(MATS.position.x - 0.18, 0.085, c.y)), 0.015, false)
	# (Solid as a slope, which feet are happier with.)
	var slope := Vector2(0.75, MATS_HIGH)
	batch.add_solid(Vector3(slope.length(), 0.04, 1.2), Transform3D(Basis(Vector3.BACK, slope.angle()), Vector3(MATS.position.x - slope.x / 2.0, slope.y / 2.0 - 0.02, c.y)))
	var high := MATS_HIGH
	ResidentsKit.tatami(batch, Vector3(MATS.position.x + 0.62, high, c.y - 0.555), Vector2(1.13, 1.1))
	ResidentsKit.tatami(batch, Vector3(MATS.position.x + 0.62, high, c.y + 0.565), Vector2(1.13, 1.1), 0.9)
	ResidentsKit.tatami(batch, Vector3(MATS.end.x - 0.55, high, c.y), Vector2(1.08, 2.22), 1.05)
	# Shoji along the wall with a lamp behind.
	BoozerKit.lattice(batch, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(MATS.end.x - 0.02, high + 0.98, c.y - 0.28)), Vector2(1.6, 1.85), Color(0.95, 0.55, 0.22) * 0.5, _timber, 31)
	# The alcove post and the scroll's backing.
	batch.rod(BoozerKit.wood(Color(0.7, 0.45, 0.3)), 0.05, Vector3(MATS.end.x - 0.06, high, c.y + 0.56), Vector3(MATS.end.x - 0.06, CEILING, c.y + 0.56))
	ResidentsKit.pin(batch, "scroll", 0, Vector3(MATS.end.x - 0.07, high + 1.42, c.y + 0.9), -90.0, 0.36)
	# Cushions, flat with use.
	for spot: Array in [[Vector3(2.32, 0.0, 2.55), 0.1, 0], [Vector3(3.35, 0.0, 2.6), -0.15, 1], [Vector3(2.85, 0.0, 1.86), 0.05, 0]]:
		batch.bevel_box(FurnitureKit.cloth([Color(0.36, 0.09, 0.06), Color(0.1, 0.17, 0.26)][spot[2]]), Vector3(0.5, 0.075, 0.5), Transform3D(Basis(Vector3.UP, spot[1]), (spot[0] as Vector3) + Vector3(0.0, high + 0.06, 0.0)), 0.03, false)
	# Tea on the table: pot, cups, a plate with one cracker.
	var table := Vector3(2.85, high + 0.355, 2.5)
	var glaze := MegablockKit.flat(Color(0.16, 0.24, 0.17), 0.25)
	batch.lathe(front, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.085, 0.04), Vector2(0.075, 0.09), Vector2(0.03, 0.105), Vector2(0.012, 0.12), Vector2(0.0, 0.125)]), Transform3D(Basis.IDENTITY, table))
	batch.rod(front, 0.011, table + Vector3(-0.07, 0.05, 0.0), table + Vector3(-0.13, 0.09, 0.0))
	for i in 3:
		var at: Vector3 = table + [Vector3(-0.2, 0.0, 0.1), Vector3(0.22, 0.0, 0.08), Vector3(0.05, 0.0, -0.2)][i]
		batch.lathe(glaze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.034, 0.03), Vector2(0.036, 0.06), Vector2(0.031, 0.06), Vector2(0.03, 0.045), Vector2(0.0, 0.045)]), Transform3D(Basis.IDENTITY, at), 14)
	batch.cylinder(MegablockKit.flat(Color(0.5, 0.47, 0.38), 0.35), 0.075, 0.012, Transform3D(Basis.IDENTITY, table + Vector3(0.2, 0.006, -0.14)))
	batch.cylinder(MegablockKit.flat(Color(0.45, 0.28, 0.12), 0.9), 0.035, 0.012, Transform3D(Basis.IDENTITY, table + Vector3(0.2, 0.018, -0.14)))


## The ticket machine, the job board, somewhere to wait.
func _build_public(batch: MeshBatch) -> void:
	var at := TICKETS
	var red := ResidentsKit.aged(Color(0.42, 0.08, 0.05), 0.45)
	batch.bevel_box(red, Vector3(0.44, 1.02, 0.34), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.51, 0.0)), 0.03)
	batch.bevel_box(red, Vector3(0.44, 0.3, 0.26), Transform3D(Basis(Vector3.RIGHT, -0.35), at + Vector3(0.0, 1.14, -0.01)), 0.03, false)
	batch.box(FurnitureKit.black_iron(), Vector3(0.18, 0.025, 0.02), Transform3D(Basis.IDENTITY, at + Vector3(0.06, 0.93, 0.172)), false)
	batch.quad(ResidentsKit.paper(), Vector2(0.09, 0.15), Transform3D(Basis(Vector3.RIGHT, 0.25), at + Vector3(0.06, 0.87, 0.19)), Color(0.6, 0.56, 0.45), true)
	batch.cylinder(MegablockKit.glow(ResidentsKit.MARIGOLD, 1.8), 0.045, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(-0.12, 0.92, 0.175)), true, false, 20)
	batch.box(BoozerKit.brass(), Vector3(0.24, 0.1, 0.01), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.7, 0.173)), false)
	# The job board, cork in a frame, under its own lamp.
	batch.bevel_box(_timber, Vector3(0.05, 1.42, 2.26), Transform3D(Basis.IDENTITY, BOARD), 0.015, false)
	batch.box(ResidentsKit.aged(Color(0.27, 0.17, 0.09), 1.0), Vector3(0.055, 1.28, 2.12), Transform3D(Basis.IDENTITY, BOARD), false)
	batch.box(_paint, Vector3(0.06, 0.26, 1.5), Transform3D(Basis.IDENTITY, BOARD + Vector3(0.0, 0.86, 0.0)), false)
	batch.rod(FurnitureKit.black_iron(), 0.014, BOARD + Vector3(0.0, 1.1, 0.0), BOARD + Vector3(0.42, 1.18, 0.0))
	batch.lathe(_paint, PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.05, 0.1), Vector2(0.02, 0.13)]), Transform3D(Basis.IDENTITY, BOARD + Vector3(0.42, 1.05, 0.0)))
	batch.cylinder(MegablockKit.glow(ResidentsKit.LAMP, 2.2), 0.05, 0.04, Transform3D(Basis.IDENTITY, BOARD + Vector3(0.42, 1.06, 0.0)))
	# Umbrellas nobody's come back for: it doesn't rain in here.
	batch.cylinder(BoozerKit.brass(), 0.14, 0.45, Transform3D(Basis.IDENTITY, Vector3(-3.3, 0.225, 0.75)), false)
	for i in 5:
		var a := i * 1.3
		batch.rod(FurnitureKit.cloth([Color(0.35, 0.08, 0.06), Color(0.1, 0.16, 0.25), Color(0.12, 0.2, 0.15)][i % 3]), 0.025, Vector3(-3.3 + cos(a) * 0.05, 0.05, 0.75 + sin(a) * 0.05), Vector3(-3.3 + cos(a) * 0.13, 0.85, 0.75 + sin(a) * 0.13), true)


## Everything pinned to the walls.
func _build_papers(batch: MeshBatch) -> void:
	var left := -WIDTH / 2.0 + SIDE_WALL + 0.035
	var right := WIDTH / 2.0 - 0.115
	var back := DEPTH - 0.06
	ResidentsKit.pin(batch, "poster", 1, Vector3(left, 1.95, 3.95), 90.0, 0.56, 0.01)
	ResidentsKit.pin(batch, "notice", 1, Vector3(left, 2.1, 1.05), 90.0, 0.34, 0.04)
	ResidentsKit.pin(batch, "notice", 7, Vector3(left, 1.6, 0.98), 90.0, 0.32, -0.05)
	ResidentsKit.pin(batch, "poster", 0, Vector3(2.55, 1.7, back - 0.02), 180.0, 0.55)
	ResidentsKit.pin(batch, "poster", 3, Vector3(1.0, 2.85, back - 0.035), 180.0, 0.6, 0.015)
	ResidentsKit.pin(batch, "notice", 2, Vector3(right, 2.45, 5.8), -90.0, 0.5, 0.03)
	ResidentsKit.pin(batch, "poster", 2, Vector3(right, 2.62, 7.8), -90.0, 0.5, -0.03)
	# Refused, returned, and stamped by the wrong people, along the counter head.
	var z := COUNTER_Z + COUNTER_DEEP / 2.0 - 0.058
	for spot: Array in [["poster", 2, -0.62, 0.3], ["notice", 2, -2.5, 0.27], ["notice", 4, -1.15, 0.27], ["notice", 0, 3.6, 0.27], ["notice", 3, 1.95, 0.27]]:
		ResidentsKit.pin(batch, spot[0], spot[1], Vector3(spot[2], HEAD_Y + 0.31, z), 180.0, spot[3], _rng.randf_range(-0.06, 0.06))
	# On window 3's shutter.
	ResidentsKit.pin(batch, "notice", 5, Vector3(2.2, 1.85, z - 0.0), 180.0, 0.36, 0.05)
	# The slips on the job board: the same ones, whatever's on it today.
	for i in 6:
		var at := BOARD + Vector3(0.031 + (i % 2) * 0.004, 0.22 - (i / 3) * 0.55, 0.68 - (i % 3) * 0.68)
		var turn := Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, _rng.randf_range(-0.07, 0.07))
		batch.quad(ResidentsKit.paper(), Vector2(0.42, 0.46), Transform3D(turn, at), [Color(0.52, 0.47, 0.35), Color(0.48, 0.43, 0.3), Color(0.44, 0.47, 0.36)][i % 3])
		batch.quad_from_sheet(ResidentsKit.sheet(), Vector2(0.2, 0.2), Transform3D(turn, at + Vector3(0.003, 0.09, 0.0)), ResidentsKit.uv("kind", i))
		for line in 3:
			batch.quad(ResidentsKit.paper(), Vector2(0.3 - line * 0.05, 0.012), Transform3D(turn, at + Vector3(0.003, -0.07 - line * 0.045, 0.0)), Color(0.12, 0.09, 0.07))
	ResidentsKit.lettering(self, "お手伝い　ODD JOBS", BOARD + Vector3(0.036, 0.86, 0.0), 90.0, 0.13, Color(0.75, 0.6, 0.32))


func _build_props() -> void:
	var z := COUNTER_Z + COUNTER_DEEP / 2.0
	GrimeKit.model(self, "chinese_tea_table", Vector3(2.85, MATS_HIGH + 0.02, 2.5), 0.0, 0.67)
	GrimeKit.model(self, "painted_wooden_bench", Vector3(0.4, 0.0, 0.7), 0.0)
	GrimeKit.model(self, "korean_fire_extinguisher_01", Vector3(-3.35, 0.0, 1.2), 60.0, 0.9)
	GrimeKit.model(self, "hanging_picture_frame_01", Vector3(1.0, 2.85, DEPTH - 0.055), 180.0, 1.12, false)
	GrimeKit.model(self, "desk_lamp_arm_01", Vector3(-0.72, COUNTER_HEIGHT + 0.44, z + 0.18), 130.0, 0.75, false)
	GrimeKit.model(self, "potted_plant_04", Vector3(1.38, COUNTER_HEIGHT + 0.01, z - 0.18), 0.0, 0.7, false)
	# Her side: the desk, the kettle that never goes off, the flask for later.
	GrimeKit.model(self, "metal_office_desk", Vector3(1.75, 0.0, 7.95), 180.0)
	GrimeKit.model(self, "Television_01", Vector3(2.3, 0.79, 8.05), 200.0, 0.85, false)
	GrimeKit.model(self, "binder_notebook", Vector3(1.4, 0.79, 7.85), 170.0, 1.0, false)
	GrimeKit.model(self, "painted_wooden_cabinet", Vector3(-0.3, 0.0, 7.45), 90.0)
	GrimeKit.model(self, "vintage_electric_kettle", Vector3(-0.3, 1.18, 7.2), 120.0, 1.0, false)
	GrimeKit.model(self, "modified_thermos", Vector3(-0.35, 1.18, 7.7), 30.0, 1.0, false)
	GrimeKit.model(self, "modified_thermos", Vector3(2.1, MATS_HIGH + 0.025, 1.7), 200.0, 1.0, false)
	GrimeKit.model(self, "wooden_bookshelf_worn", Vector3(3.6, 0.0, 7.9), -90.0, 0.95)
	GrimeKit.model(self, "folding_wooden_stool", Vector3(0.45, 0.0, 7.0), 10.0)
	GrimeKit.model(self, "SchoolChair_01", Vector3(1.75, 0.0, 7.15), 160.0)
	GrimeKit.model(self, "wall_clock", Vector3(-0.08, 2.75, DEPTH - 0.05), 180.0, 1.0, false)
	NewsTv.put(self, Transform3D(Basis(Vector3.UP, PI + 0.75) * Basis(Vector3.RIGHT, 0.14), Vector3(3.3, 2.75, 3.75)), CEILING, Vector2(0.78, 0.54), "", 0.42)
	FurnitureKit.ceiling_fan(self, Vector3(-1.4, CEILING - 0.02, 2.6), 0.25)
	for stain: Array in [
		["leak", Vector3(-3.66, 2.5, 5.2), Vector2(1.4, 1.8), 90.0], ["dirt", Vector3(-3.655, 0.6, 2.2), Vector2(3.2, 1.2), 90.0],
		["leak", Vector3(3.88, 2.5, 4.3), Vector2(1.2, 1.8), -90.0], ["water_mould", Vector3(-3.65, 2.6, 1.75), Vector2(1.2, 0.8), 90.0], ["water_mould", Vector3(3.885, 2.85, 5.4), Vector2(1.5, 1.1), -90.0],
		["leak", Vector3(2.6, 2.4, DEPTH - 0.035), Vector2(1.6, 2.2), 180.0], ["water_mould", Vector3(-0.2, 0.55, DEPTH - 0.045), Vector2(2.2, 1.0), 180.0], ["rust_streak", Vector3(-3.65, 1.9, 4.4), Vector2(1.0, 1.9), 90.0],
		["graffiti_1", Vector3(-1.5, 0.62, COUNTER_Z + 0.03), Vector2(1.5, 0.75), 180.0], ["dirt", Vector3(0.4, 0.45, COUNTER_Z + 0.035), Vector2(2.4, 0.85), 180.0],
	]:
		MegablockKit.wall_decal(self, stain[0], stain[1], stain[2], stain[3])
	for stain: Array in [["dirt", Vector3(-1.3, 0.014, 2.0), Vector3(2.6, 0.0, 3.0)], ["dirt", Vector3(0.3, 0.014, 3.5), Vector3(2.6, 0.0, 1.4)], ["oil", Vector3(0.7, 0.014, 5.9), Vector3(1.8, 0.0, 1.3)], ["puddle", Vector3(-2.75, 0.014, 3.75), Vector3(1.5, 0.0, 1.2)], ["dirt", Vector3(-2.6, 0.014, 0.9), Vector3(2.2, 0.0, 1.6)], ["dirt", Vector3(2.3, 0.014, 1.0), Vector3(2.0, 0.0, 1.8)],
		["dirt", Vector3(2.5, MATS_HIGH + 0.032, 2.4), Vector3(1.7, 0.0, 2.2)], ["oil", Vector3(3.0, MATS_HIGH + 0.034, 1.8), Vector3(1.0, 0.0, 0.8)]]:
		MegablockKit.decal(self, stain[0], stain[1], stain[2])
	MegablockKit.litter(self, Vector3(-2.4, 0.016, 3.2), 1.2, 30, 1203)
	MegablockKit.litter(self, Vector3(0.4, 0.016, 1.6), 1.2, 20, 1205)
	# What it drips into, and the bags nobody's come for since rubbish day.
	GrimeKit.model(self, "pot_enamel_01", Vector3(-2.75, 0.014, 3.85), 40.0, 1.0, false)
	GrimeKit.model(self, "trashbag", Vector3(-3.3, 0.0, 0.62), 70.0, 0.8, false)
	MegablockKit.litter(self, Vector3(0.6, 0.016, 6.4), 1.3, 18, 1204)
	# "Now serving", and what it says of the one before you.
	var sign := Vector3(-0.32, HEAD_Y + 0.31, z - 0.09)
	var box := MeshBatch.new()
	box.bevel_box(FurnitureKit.black_iron(), Vector3(0.62, 0.36, 0.07), Transform3D(Basis.IDENTITY, sign), 0.015, false)
	box.build(self, "ServingSign", false)
	ResidentsKit.lettering(self, "番号　NOW SERVING", sign + Vector3(0.0, 0.12, -0.04), 180.0, 0.05, Color(0.62, 0.52, 0.32))
	_serving = BoozerKit.text(self, "", sign + Vector3(0.0, -0.045, -0.04), 180.0, 64, Color(1.0, 0.2, 0.08), true, 0.0034)
	_serving.name = "Serving"
	_serving.font = MenuStyle.font(700, 3)
	show_serving(ResidentsErrands.serving())
	ResidentsKit.lettering(self, "番号札\nTAKE A NUMBER", TICKETS + Vector3(0.0, 1.17, 0.135), 0.0, 0.046, Color(0.75, 0.66, 0.42)).rotation.x = -0.35
	ResidentsKit.lettering(self, "SHUT SINCE THE KEYS WENT", Vector3(3.15, 1.75, z - 0.045), 180.0, 0.06, Color(0.55, 0.48, 0.34), true)
	var curtain := MeshBatch.new()
	BoozerKit.noren(self, curtain, Transform3D(Basis(Vector3.UP, PI), Vector3((STAFF_WAY.x + STAFF_WAY.y) / 2.0 + 0.03, HEAD_Y - 0.02, z)), Vector2(STAFF_WAY.y - STAFF_WAY.x - 0.2, 0.5), "関係者", Color(0.1, 0.13, 0.2), Color(0.62, 0.52, 0.32))
	curtain.build(self, "StaffCurtain", false)
	ResidentsKit.lettering(self, "STAFF", Vector3((STAFF_WAY.x + STAFF_WAY.y) / 2.0, HEAD_Y + 0.31, z - 0.056), 180.0, 0.15, Color(0.75, 0.6, 0.32))
	ResidentsKit.lettering(self, "SHOES OFF", Vector3(MATS.position.x - 0.05, 0.24, 2.0), -90.0, 0.07, Color(0.6, 0.5, 0.32), true)


## The number on the sign over window 1.
func show_serving(number: int) -> void:
	_serving.text = "%04d" % number


# --- Lights --------------------------------------------------------------------------

func _build_lights() -> void:
	var lamp := ResidentsKit.LAMP
	_day_lights.append(_lamp("EaveLight", Vector3(1.6, 2.7, -1.5), Color(1.0, 0.55, 0.22), 2.0, 5.0))
	_day_lights.append(_lamp("DoorLight", Vector3(-2.0, 2.6, -1.4), Color(1.0, 0.55, 0.22), 1.7, 4.5))
	_day_lights.append(_lamp("PublicLight", Vector3(-1.2, 2.8, 2.2), lamp, 1.0, 5.0))
	_day_lights.append(_lamp("MatsLight", Vector3(3.0, 2.0, 2.2), Color(1.0, 0.62, 0.3), 1.6, 3.6))
	_day_lights.append(_lamp("CounterLight", Vector3(0.2, 2.15, 4.2), lamp, 1.1, 3.2))
	_day_lights.append(_lamp("OfficeLight", Vector3(0.9, 2.8, 6.3), Color(1.0, 0.78, 0.48), 0.65, 5.5))
	_day_lights.append(_lamp("FilesLight", Vector3(-2.3, 2.5, 6.0), Color(0.85, 0.92, 0.62), 0.9, 4.5))
	_day_lights.append(_lamp("BoardLight", BOARD + Vector3(0.6, 0.85, 0.0), lamp, 1.2, 2.6))
	for at: Vector3 in [Vector3(-1.2, CEILING - 0.05, 3.3), Vector3(-1.9, CEILING - 0.05, 5.9)]:
		var tube := GrimeKit.strip_light(self, at, 90.0 if at.z > 4.0 else 0.0, at.x < -1.8, Color(0.85, 0.95, 0.68))
		for light: Node in tube.find_children("*", "Light3D", true, false):
			_day_lights.append(light as Light3D)
	# The sign's always lit: the Association pays for that itself.
	PracticalLight.make(_lamp("SignLight", Vector3(-0.8, 5.6, -1.5), Color(1.0, 0.76, 0.42), 2.6, 5.5), PracticalLight.Kind.STEADY)
	_night_light = _lamp("NightLight", Vector3(-1.4, 2.7, -1.2), Color(1.0, 0.55, 0.24), 1.2, 4.0)
	_night_light.visible = false
	_steam = SteamVent.new()
	_steam.name = "KettleSteam"
	_steam.strength = 0.12
	_steam.position = Vector3(-0.3, 1.5, 7.2)
	add_child(_steam)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15
	add_child(light)
	return light


# --- What you can do in here ------------------------------------------------------------

func _build_spots() -> void:
	_spot("JobBoard", BOARD * Vector3(1.0, 0.0, 1.0) + Vector3(0.8, 0.0, 0.0), "Look over", "Odd jobs board", Vector3(1.7, 2.0, 2.0), Vector3(-0.62, 1.7, 0.0), func(player: Node) -> void: ResidentsBoardScreen.open_for(player))
	_spot("Tickets", TICKETS + Vector3(0.0, 0.0, 0.6), "Take a ticket from", "Ticket machine", Vector3(0.9, 2.0, 1.0), Vector3(0.0, 1.15, -0.4), _take_ticket)
	_spot("Tea", Vector3(MATS.position.x + 0.45, MATS_HIGH, 2.5), "Sit down at", "Tea table", Vector3(1.4, 1.6, 1.8), Vector3(0.75, 0.6, 0.0), _drink_tea)
	_spot("MissingBoard", Vector3(-3.35, 0.0, -0.75), "Read", "Missing persons", Vector3(1.1, 2.0, 1.1), Vector3(0.0, 1.7, 0.6), _read_missing)


func _spot(node_name: String, pos: Vector3, verb: String, label: String, size: Vector3, marker: Vector3, use: Callable) -> void:
	var spot := DagboreSpot.new()
	spot.name = node_name
	spot.verb = verb
	spot.label = label
	spot.size = size
	spot.marker = marker
	spot.use = use
	spot.position = pos
	add_child(spot)


func _take_ticket(player: Node) -> void:
	var number := ResidentsErrands.take_ticket()
	BoozerKit.sound(self, "tap", TICKETS + Vector3.UP, -4.0)
	player.emit_signal("message", "Number %04d. The sign over the counter says %04d. There's nobody else in the queue." % [number, ResidentsErrands.serving()])
	get_tree().create_timer(2.5).timeout.connect(func() -> void:
		ResidentsErrands.call_next()
		BoozerKit.sound(self, "bar_bell", _serving.position, -14.0)
		show_serving(ResidentsErrands.serving())
		if keeper and hours.is_open:
			CombatText.say(keeper, "Number %04d, please! Oh, that's you. Come on, dear." % number))


func _drink_tea(player: Node) -> void:
	player.emit_signal("message", ResidentsErrands.drink_tea(player))


func _read_missing(player: Node) -> void:
	ResidentsPapersScreen.open_for(player, "missing")


# --- Hanada and her hours ------------------------------------------------------------------

func _place_keeper() -> void:
	var spot := Marker3D.new()
	spot.name = "Chairwoman"
	spot.position = WINDOW_ONE * Vector3(1.0, 0.0, 0.0) + Vector3(0.0, 0.05, COUNTER_Z + COUNTER_DEEP + 0.42)
	spot.set_meta("task", "residents")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(0.0, 1.5, 1.0)))
	spot.set_meta("customers", to_global(WINDOW_ONE + Vector3.UP * 1.6))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	var mid := (DOOR.x + DOOR.y) / 2.0
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, COUNTER_Z - FRONT_WALL)), Vector3(mid, 0.0, -1.4), Vector3(mid, 0.0, FRONT_WALL + 1.1))
	Townsfolk.add_spot(self, "residents_counter", Vector3(-0.35, 0.0, COUNTER_Z - 0.8), Vector3(0.3, 1.5, COUNTER_Z + 0.9))
	Townsfolk.add_spot(self, "residents_wait", Vector3(-2.35, 0.0, 1.75), Vector3(-1.0, 1.5, 4.4))


func _build_hours() -> void:
	shutter = RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = SHUTTER.y - SHUTTER.x
	shutter.height = 2.65
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Shut for curfew. A card says OPEN AT SIX, IF SPARED."
	shutter.position = Vector3((SHUTTER.x + SHUTTER.y) / 2.0, 0.0, -0.16)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = TRADER
	hours.hurry_message = "\"That's curfew, dear. Out you go, I've the shutter to do and only the one good arm.\""
	hours.shutters = [shutter]
	# (All of it, upstairs too: once the shutter's down there's only the back door.)
	hours.keep_clear = AABB(Vector3(-WIDTH / 2.0, -1.0, -1.0), Vector3(WIDTH / 2.0 + EDGE, 9.0, DEPTH + 1.0))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


func _on_hours_changed(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	_night_light.visible = not open
	_steam.visible = open
	_keeper_in(open)
	errands.keep_hours(open)
	corner.keep_hours(open)
	hall.keep_hours(open)
	meeting.keep_hours(open)
	_remarked = false


func _process(_delta: float) -> void:
	if keeper == null:
		_keeper_in(hours.is_open)
	_mind_the_office()


## She'll let you behind the counter. She'll mention it, once a day.
func _mind_the_office() -> void:
	if _remarked or keeper == null or not keeper.visible or keeper.in_conversation:
		return
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player == null:
		return
	var at := to_local(player.global_position)
	if at.z > COUNTER_Z + COUNTER_DEEP and at.z < DEPTH and at.y < 1.0 and absf(at.x) < WIDTH / 2.0:
		_remarked = true
		CombatText.say(keeper, "You're not to be back here, dear. Pass me that file while you are." if DialogueState.has_flag(ResidentsPermits.REGISTERED) else "Staff only, dear. Well. There's a staff of me. Mind the piles.", 4.5)


func _keeper_in(here: bool) -> void:
	if keeper == null:
		for node in get_tree().get_nodes_in_group("npcs"):
			var npc := node as Npc
			if npc and npc.npc_id == KEEPER:
				keeper = npc
			elif npc and npc.npc_id == REGULAR:
				regular = npc
	for npc: Npc in [keeper, regular]:
		if npc:
			npc.visible = here
			npc.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	if not action.begins_with("residents_"):
		return ""
	return errands.dialogue_action(action, player)


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))


## A skin over the front wall, `thick` proud of it.
func _facing(batch: MeshBatch, material: Material, x: Vector2, y: Vector2, thick: float) -> void:
	batch.box(material, Vector3(x.y - x.x, y.y - y.x, thick), Transform3D(Basis.IDENTITY, Vector3((x.x + x.y) / 2.0, (y.x + y.y) / 2.0, -thick / 2.0)), false)

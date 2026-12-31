class_name PawnBrokers
extends Node3D
## Grue's Pawn Brokers: a shop unit on the south concourse, next to the gate
## hall, in place of one of the shuttered fronts. Built like a Shop (the node
## on the front line, centred, concourse toward -Z, the unit running back to
## +Z) and the same size, so it slots into the row.
##
## From the concourse: two display windows behind thick welded bars either
## side of a narrow door with its security grille folded back, and the sign.
## Inside, a small customer lobby with the Ration-Mat vendor machine
## (VendingMachine) against one wall and a caged rack of odds and ends on the
## other, then a steel counter with a bulletproof glass screen right across
## the unit. You talk to Silas Grue (NpcCast, post "pawn") through a speaking
## grille in the glass and deal through the tray under it (ShopWindow).
## Behind him, shelves of pawned junk, a safe, and the back door out to the
## service corridor: plate steel with a card reader (CardLockDoor), which
## you can look over but not open.
##
## At curfew Grue rolls a shutter down over the whole frontage and stops
## dealing until morning (ShopHours, HiveClock).

## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 0
const SLOT := 5
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
const DOOR_WIDTH := 1.4
const DOOR_HEIGHT := 2.6
## Display windows: x ranges, and the sill and head height.
const WINDOWS: Array[Vector2] = [Vector2(-3.4, -1.25), Vector2(1.25, 3.4)]
const WINDOW_Y := Vector2(0.9, 2.55)
## The counter and glass screen across the unit.
const COUNTER_Z := 3.6
const COUNTER_DEPTH := 0.6
const COUNTER_HEIGHT := 1.05
const GLASS_TOP := 2.75
## The back door out to the service corridor.
const BACK_DOOR_X := 2.55
const BACK_DOOR_WIDTH := 1.1
const BACK_DOOR_HEIGHT := 2.3

@export var frontage_height := Megablock.CEILING

var _rng := RandomNumberGenerator.new()
var _concrete: Material
var _steel: Material
var _dark: Material
var _bars: Material


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


func _ready() -> void:
	_rng.seed = 5150
	_concrete = MegablockKit.old_concrete()
	_steel = MegablockKit.metal_panel(Color(0.45, 0.47, 0.46))
	_dark = MegablockKit.metal_panel(Color(0.2, 0.2, 0.21))
	_bars = MegablockKit.flat(Color(0.09, 0.09, 0.1), 0.45, 0.8)
	var batch := MeshBatch.new()
	_build_frontage(batch)
	_build_shell(batch)
	_build_back_wall(batch)
	batch.build(self, "Structure")
	_build_counter()
	_build_back_room()
	_build_lobby()
	_build_signs()
	_build_lights()
	_place_keeper()
	_build_night_shutter()


# --- Front -----------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var z := FRONT_WALL / 2.0
	var h := frontage_height
	var door := Vector2(-DOOR_WIDTH / 2.0, DOOR_WIDTH / 2.0)
	# Columns between the openings, then above and below the windows.
	for span: Vector2 in [Vector2(-half, WINDOWS[0].x), Vector2(WINDOWS[0].y, door.x), Vector2(door.y, WINDOWS[1].x), Vector2(WINDOWS[1].y, half)]:
		_wall(batch, span.x, span.y, 0.0, h, z)
	_wall(batch, door.x, door.y, DOOR_HEIGHT, h, z)
	for window: Vector2 in WINDOWS:
		_wall(batch, window.x, window.y, 0.0, WINDOW_Y.x, z)
		_wall(batch, window.x, window.y, WINDOW_Y.y, h, z)
		_barred_window(batch, window)
	# Kick plates, and a steel ledge over the openings.
	var plate := MegablockKit.metal_panel(Color(0.5, 0.48, 0.45))
	for span: Vector2 in [Vector2(-half, door.x - 0.01), Vector2(door.y + 0.01, half)]:
		batch.box(plate, Vector3(span.y - span.x, 0.7, 0.06), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 0.35, -0.03)), false)
	batch.box(plate, Vector3(WIDTH, 0.15, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 5.6, -0.2)), false)
	# A heavy door frame, and the security grille folded back against it.
	batch.box(_dark, Vector3(DOOR_WIDTH + 0.3, 0.2, 0.55), Transform3D(Basis.IDENTITY, Vector3(0.0, DOOR_HEIGHT + 0.1, z)), false)
	for x: float in [door.x - 0.08, door.y + 0.08]:
		batch.box(_dark, Vector3(0.16, DOOR_HEIGHT, 0.55), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, z)), false)
	for i in 6:
		var x := door.y - 0.06 - i * 0.035
		batch.box(_bars, Vector3(0.025, DOOR_HEIGHT - 0.15, 0.05), Transform3D(Basis(Vector3.UP, 0.5 if i % 2 == 0 else -0.5), Vector3(x, DOOR_HEIGHT / 2.0, -0.08)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(DOOR_WIDTH, 0.04, 0.4), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, z)), false)


## Glass, a frame, and thick bars welded over it on the concourse side.
func _barred_window(batch: MeshBatch, window: Vector2) -> void:
	var width := window.y - window.x
	var height := WINDOW_Y.y - WINDOW_Y.x
	var mid := Vector3((window.x + window.y) / 2.0, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, 0.0)
	# The glass, solid so nobody climbs through.
	batch.box(_glass(), Vector3(width, height, 0.03), Transform3D(Basis.IDENTITY, mid + Vector3(0.0, 0.0, FRONT_WALL / 2.0)))
	# Grime streaks on it.
	batch.quad(MegablockKit.flat(Color(0.2, 0.17, 0.12, 1.0)), Vector2(width, 0.12), Transform3D(Basis(Vector3.UP, PI), mid + Vector3(0.0, -height / 2.0 + 0.06, FRONT_WALL / 2.0 - 0.02)))
	# A steel frame round the opening, standing proud of the wall.
	for y: float in [WINDOW_Y.x, WINDOW_Y.y]:
		batch.box(_dark, Vector3(width + 0.24, 0.12, 0.16), Transform3D(Basis.IDENTITY, Vector3(mid.x, y, -0.06)), false)
	for x: float in [window.x, window.y]:
		batch.box(_dark, Vector3(0.12, height + 0.24, 0.16), Transform3D(Basis.IDENTITY, Vector3(x, mid.y, -0.06)), false)
	# Thick square bars every 16 cm, with two flat straps across.
	var count := int(width / 0.16)
	for i in range(1, count):
		var x := window.x + width * i / count
		batch.box(_bars, Vector3(0.045, height + 0.1, 0.045), Transform3D(Basis.IDENTITY, Vector3(x, mid.y, -0.1)), false)
	for t: float in [0.3, 0.72]:
		batch.box(_bars, Vector3(width + 0.1, 0.07, 0.03), Transform3D(Basis.IDENTITY, Vector3(mid.x, WINDOW_Y.x + height * t, -0.135)), false)
	# Bolts where the straps meet the frame.
	var bolt := MegablockKit.flat(Color(0.3, 0.28, 0.25), 0.4, 0.9)
	for t: float in [0.3, 0.72]:
		for x: float in [window.x - 0.02, window.y + 0.02]:
			batch.box(bolt, Vector3(0.06, 0.06, 0.04), Transform3D(Basis.IDENTITY, Vector3(x, WINDOW_Y.x + height * t, -0.16)), false)


# --- Shell -----------------------------------------------------------------------

## The left dividing wall (each unit builds its own, see Shop), the ceiling,
## and tiles on the walls.
func _build_shell(batch: MeshBatch) -> void:
	var x := -WIDTH / 2.0 + SIDE_WALL / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, frontage_height / 2.0, FRONT_WALL + (DEPTH - FRONT_WALL) / 2.0)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Lobby: grimy cream tiles to shoulder height.
	var tile := MegablockKit.metal_panel(Color(0.62, 0.6, 0.5))
	var inner := WIDTH / 2.0 - SIDE_WALL
	for side: float in [-1.0, 1.0]:
		batch.box(tile, Vector3(0.03, 1.6, COUNTER_Z - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(side * (inner - 0.015), 0.8, (FRONT_WALL + COUNTER_Z) / 2.0)), false)
	# A worn rubber mat inside the door.
	batch.box(MegablockKit.flat(Color(0.06, 0.06, 0.06), 1.0), Vector3(1.6, 0.02, 1.2), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, FRONT_WALL + 0.7)), false)
	# Behind the counter: bare plank floor laid over the concrete.
	batch.box(MegablockKit.flat(Color(0.22, 0.16, 0.11), 0.85), Vector3(WIDTH - SIDE_WALL * 2.0, 0.03, DEPTH - COUNTER_Z - COUNTER_DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, (COUNTER_Z + COUNTER_DEPTH + DEPTH) / 2.0)), false)


func _build_back_wall(batch: MeshBatch) -> void:
	var z := DEPTH + BACK_WALL / 2.0
	var half := WIDTH / 2.0
	var l := BACK_DOOR_X - BACK_DOOR_WIDTH / 2.0
	var r := BACK_DOOR_X + BACK_DOOR_WIDTH / 2.0
	for span: Vector2 in [Vector2(-half, l), Vector2(r, half)]:
		batch.box(_concrete, Vector3(span.y - span.x, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, frontage_height / 2.0, z)))
	var above := frontage_height - BACK_DOOR_HEIGHT
	batch.box(_concrete, Vector3(BACK_DOOR_WIDTH, above, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT + above / 2.0, z)))
	# The door itself: a riveted slab of plate, shut, flush on both faces.
	var plate := MegablockKit.metal_panel(Color(0.3, 0.32, 0.33))
	batch.box(plate, Vector3(BACK_DOOR_WIDTH, BACK_DOOR_HEIGHT, 0.12), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT / 2.0, z)))
	var outside := DEPTH + BACK_WALL
	var rivet := MegablockKit.flat(Color(0.22, 0.22, 0.22), 0.4, 0.9)
	for face: float in [outside + 0.005, DEPTH - 0.005]:
		for i in 6:
			for x: float in [l + 0.08, r - 0.08]:
				batch.box(rivet, Vector3(0.035, 0.035, 0.02), Transform3D(Basis.IDENTITY, Vector3(x, 0.2 + i * 0.38, face)), false)
		batch.box(_dark, Vector3(BACK_DOOR_WIDTH - 0.2, 0.08, 0.03), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, 1.15, face)), false)
	# Corridor side: hazard-striped frame, a heavy hinge side and the reader.
	var hazard := MegablockKit.hazard_stripes()
	for x: float in [l - 0.06, r + 0.06]:
		batch.box(hazard, Vector3(0.12, BACK_DOOR_HEIGHT, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, BACK_DOOR_HEIGHT / 2.0, outside + 0.03)), false)
	batch.box(hazard, Vector3(BACK_DOOR_WIDTH + 0.24, 0.12, 0.06), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT + 0.06, outside + 0.03)), false)
	var reader := Transform3D(Basis.IDENTITY, Vector3(r + 0.32, 1.3, outside + 0.05))
	batch.box(MegablockKit.flat(Color(0.08, 0.08, 0.09), 0.5, 0.5), Vector3(0.16, 0.26, 0.08), reader, false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02), 0.3, 0.2), Vector3(0.02, 0.14, 0.04), reader * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.05)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.08, 0.05), 4.0), Vector3(0.03, 0.03, 0.02), reader * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.045)), false)
	batch.box(MegablockKit.glow(Color(0.2, 0.25, 0.2), 0.5), Vector3(0.1, 0.04, 0.01), reader * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, 0.045)), false)
	var stencil := Label3D.new()
	stencil.text = "STAFF ONLY\nGRUE'S - NO ENTRY"
	stencil.font_size = 40
	stencil.pixel_size = 0.004
	stencil.modulate = Color(0.85, 0.82, 0.7)
	stencil.outline_size = 0
	# On the wall over the door frame.
	stencil.position = Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT + 0.4, outside + 0.012)
	add_child(stencil)
	var door := CardLockDoor.new()
	door.name = "BackDoor"
	door.label = "Staff door"
	door.owner_name = "Grue's Pawn Brokers"
	door.position = Vector3(BACK_DOOR_X + 0.15, 0.0, outside + 0.6)
	add_child(door)


# --- Counter and glass -------------------------------------------------------

func _build_counter() -> void:
	var batch := MeshBatch.new()
	var inner := WIDTH / 2.0 - SIDE_WALL
	var cz := COUNTER_Z + COUNTER_DEPTH / 2.0
	# Steel-clad counter, dented along the front where people kick it.
	batch.box(MegablockKit.metal_panel(Color(0.35, 0.36, 0.36)), Vector3(inner * 2.0, COUNTER_HEIGHT, COUNTER_DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, COUNTER_HEIGHT / 2.0, cz)))
	batch.box(MegablockKit.metal_panel(Color(0.55, 0.53, 0.5)), Vector3(inner * 2.0, 0.05, COUNTER_DEPTH + 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, COUNTER_HEIGHT + 0.025, cz)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(inner * 2.0, 0.12, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06, COUNTER_Z - 0.01)), false)
	# The screen: thick glass between steel posts, a deal tray under it and a
	# speaking grille in it.
	var glass_z := cz
	var glass_h := GLASS_TOP - COUNTER_HEIGHT - 0.05
	batch.box(_glass(), Vector3(inner * 2.0, glass_h, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.0, COUNTER_HEIGHT + 0.05 + glass_h / 2.0, glass_z)))
	for x: float in [-inner + 0.05, -1.3, 1.3, inner - 0.05]:
		batch.box(_dark, Vector3(0.1, glass_h, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, COUNTER_HEIGHT + 0.05 + glass_h / 2.0, glass_z)), false)
	batch.box(_dark, Vector3(inner * 2.0, 0.12, 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, GLASS_TOP + 0.06, glass_z)), false)
	# Partition from the glass to the ceiling.
	var wall_h := INSIDE_HEIGHT - GLASS_TOP - 0.12
	batch.box(MegablockKit.metal_panel(Color(0.3, 0.29, 0.27)), Vector3(inner * 2.0, wall_h, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, GLASS_TOP + 0.12 + wall_h / 2.0, glass_z)))
	# Deal tray: a steel scoop through the bottom of the glass.
	batch.box(MegablockKit.metal_panel(Color(0.6, 0.58, 0.55)), Vector3(0.5, 0.06, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, COUNTER_HEIGHT + 0.02, glass_z)), false)
	batch.box(MegablockKit.flat(Color(0.04, 0.04, 0.04)), Vector3(0.46, 0.02, 0.46), Transform3D(Basis.IDENTITY, Vector3(0.0, COUNTER_HEIGHT + 0.06, glass_z)), false)
	# Speaking grille: a round steel plate full of holes, at mouth height.
	# Off to one side of where Grue stands, so you see his face through the glass.
	var grille_at := Vector2(-0.55, 1.5)
	var grille := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(grille_at.x, grille_at.y, glass_z - 0.03))
	batch.cylinder(MegablockKit.metal_panel(Color(0.55, 0.55, 0.53)), 0.11, 0.015, grille, true)
	for i in 7:
		for j in 7:
			var p := Vector2(i - 3, j - 3) * 0.024
			if p.length() < 0.085:
				batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.012, 0.012, 0.01), Transform3D(Basis.IDENTITY, Vector3(grille_at.x + p.x, grille_at.y + p.y, glass_z - 0.04)), false)
	# A bell, an old till and a ledger behind the glass.
	batch.cylinder(MegablockKit.metal_panel(Color(0.75, 0.6, 0.3)), 0.05, 0.05, Transform3D(Basis.IDENTITY, Vector3(-0.7, COUNTER_HEIGHT + 0.08, COUNTER_Z + 0.12)), true)
	batch.box(MegablockKit.metal_panel(Color(0.32, 0.3, 0.25)), Vector3(0.45, 0.28, 0.35), Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.9, COUNTER_HEIGHT + 0.19, cz + 0.05)), false)
	batch.box(MegablockKit.glow(Color(0.3, 1.0, 0.5), 1.2), Vector3(0.3, 0.06, 0.01), Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.87, COUNTER_HEIGHT + 0.29, cz - 0.13)), false)
	batch.box(MegablockKit.flat(Color(0.35, 0.12, 0.08)), Vector3(0.32, 0.04, 0.24), Transform3D(Basis(Vector3.UP, -0.3), Vector3(-1.9, COUNTER_HEIGHT + 0.07, cz + 0.08)), false)
	batch.build(self, "Counter")

	var notice := Label3D.new()
	notice.text = "ALL SALES FINAL  -  NO CREDIT  -  NO KINGS\nSPEAK INTO THE GRILLE"
	notice.font_size = 32
	notice.pixel_size = 0.004
	notice.modulate = Color(0.95, 0.85, 0.6)
	notice.outline_size = 0
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.position = Vector3(0.0, GLASS_TOP + 0.45, glass_z - 0.11)
	notice.rotation.y = PI
	add_child(notice)


## A clear, slightly green, scuffed bulletproof glass.
func _glass() -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.55, 0.7, 0.65, 0.16)
	glass.roughness = 0.08
	glass.metallic = 0.2
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return glass


# --- Behind the counter --------------------------------------------------------

func _build_back_room() -> void:
	var batch := MeshBatch.new()
	var shelf := MegablockKit.metal_panel(Color(0.42, 0.42, 0.4))
	var racks: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-0.4, 0.0, DEPTH - 0.5)),
		Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-WIDTH / 2.0 + SIDE_WALL + 0.3, 0.0, 6.2)),
		Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(WIDTH / 2.0 - SIDE_WALL - 0.3, 0.0, 5.8)),
	]
	for rack in racks:
		_shelf(batch, shelf, rack)
		for y: float in [0.17, 0.77, 1.37, 1.97]:
			_stock_shelf(batch, rack, y)
	# A squat safe in the back corner, with a brass dial.
	var safe := Transform3D(Basis(Vector3.UP, 0.1), Vector3(-2.75, 0.55, DEPTH - 0.6))
	batch.box(MegablockKit.metal_panel(Color(0.22, 0.28, 0.24)), Vector3(1.0, 1.1, 0.8), safe)
	batch.cylinder(MegablockKit.metal_panel(Color(0.8, 0.62, 0.3)), 0.09, 0.04, safe * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.1, 0.15, -0.41)), true)
	batch.box(MegablockKit.metal_panel(Color(0.6, 0.6, 0.6)), Vector3(0.05, 0.3, 0.05), safe * Transform3D(Basis.IDENTITY, Vector3(0.35, 0.1, -0.42)), false)
	# Grue's stool.
	batch.cylinder(_dark, 0.04, 0.75, Transform3D(Basis.IDENTITY, Vector3(1.0, 0.375, COUNTER_Z + 1.2)), false)
	batch.cylinder(MegablockKit.flat(Color(0.35, 0.1, 0.08), 0.6), 0.2, 0.07, Transform3D(Basis.IDENTITY, Vector3(1.0, 0.77, COUNTER_Z + 1.2)), true, true)
	batch.build(self, "BackRoom")
	MegablockKit.crate(self, Vector3(2.4, 0.0, 7.2), 12.0, "cardboard")


## A bare steel shelving unit like Shop's, its back on the local +Z side.
func _shelf(batch: MeshBatch, material: Material, xform: Transform3D) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.2, 0.2]:
			batch.box(material, Vector3(0.05, 2.2, 0.05), xform * Transform3D(Basis.IDENTITY, Vector3(x, 1.1, z)), false)
	for y: float in [0.15, 0.75, 1.35, 1.95]:
		batch.box(material, Vector3(2.05, 0.04, 0.45), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false)
	batch.add_solid(Vector3(2.1, 2.2, 0.5), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.0)))


## Fills a shelf with pawned odds and ends: radios, boxed sets, jars,
## a lamp, tool cases, a helmet, a little screen still glowing.
func _stock_shelf(batch: MeshBatch, rack: Transform3D, y: float) -> void:
	var x := -0.9
	while x < 0.85:
		var kind := _rng.randi() % 7
		var w := _rng.randf_range(0.15, 0.4)
		var at := rack * Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.2, 0.2)), Vector3(x + w / 2.0, y, _rng.randf_range(-0.06, 0.06)))
		match kind:
			0:  # A boxy radio with a dial.
				var h := _rng.randf_range(0.15, 0.25)
				batch.box(_prop_material(), Vector3(w, h, 0.18), at * Transform3D(Basis.IDENTITY, Vector3(0.0, h / 2.0, 0.0)), false, _tint())
				batch.box(MegablockKit.flat(Color(0.75, 0.7, 0.55), 0.6), Vector3(w * 0.4, h * 0.35, 0.01), at * Transform3D(Basis.IDENTITY, Vector3(-w * 0.2, h * 0.55, -0.095)), false)
			1:  # Jars and canisters.
				for k in 2:
					var r := _rng.randf_range(0.04, 0.07)
					var h := _rng.randf_range(0.12, 0.24)
					batch.cylinder(MegablockKit.metal_panel(_tint()), r, h, at * Transform3D(Basis.IDENTITY, Vector3(-w / 4.0 + k * w / 2.0, h / 2.0, 0.0)), true)
			2:  # A little screen, still on.
				var h := 0.22
				batch.box(MegablockKit.flat(Color(0.12, 0.12, 0.12), 0.5), Vector3(0.28, h, 0.22), at * Transform3D(Basis.IDENTITY, Vector3(0.0, h / 2.0, 0.0)), false)
				batch.box(MegablockKit.glow(Color(0.3, 0.8, 1.0), 0.9), Vector3(0.2, 0.14, 0.01), at * Transform3D(Basis.IDENTITY, Vector3(0.0, h / 2.0, -0.112)), false)
				w = 0.28
			3:  # A case with a handle.
				batch.box(_prop_material(), Vector3(w, 0.12, 0.2), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06, 0.0)), false, _tint())
				batch.box(_dark, Vector3(w * 0.4, 0.03, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, 0.0)), false)
			4:  # A stack of boxed somethings.
				var h := 0.0
				for k in _rng.randi_range(1, 3):
					var bh := _rng.randf_range(0.06, 0.12)
					batch.box(_prop_material(), Vector3(w, bh, 0.25), at * Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.1, 0.1)), Vector3(0.0, h + bh / 2.0, 0.0)), false, _tint())
					h += bh
			5:  # A battered helmet.
				batch.cylinder(MegablockKit.metal_panel(Color(0.32, 0.36, 0.3)), 0.12, 0.13, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.065, 0.0)), true)
				batch.cylinder(MegablockKit.metal_panel(Color(0.32, 0.36, 0.3)), 0.15, 0.015, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, 0.0)), true)
				w = 0.3
			_:  # A lamp.
				batch.cylinder(_dark, 0.06, 0.03, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.0)), true)
				batch.rod(_dark, 0.01, at * Vector3(0.0, 0.03, 0.0), at * Vector3(0.0, 0.26, 0.0))
				batch.cylinder(MegablockKit.flat(Color(0.7, 0.55, 0.3), 0.8), 0.08, 0.1, at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.3, 0.0)), false)
				w = 0.16
		# A brown price tag on some.
		if _rng.randf() < 0.4:
			batch.box(MegablockKit.flat(Color(0.8, 0.72, 0.5)), Vector3(0.05, 0.03, 0.005), rack * Transform3D(Basis.IDENTITY, Vector3(x + w / 2.0, y - 0.04, -0.23)), false)
		x += w + _rng.randf_range(0.04, 0.12)


func _prop_material() -> StandardMaterial3D:
	if not has_meta("prop_material"):
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 0.6
		material.metallic = 0.25
		set_meta("prop_material", material)
	return get_meta("prop_material")


func _tint() -> Color:
	var colors: Array[Color] = [Color(0.45, 0.12, 0.1), Color(0.2, 0.3, 0.38), Color(0.55, 0.5, 0.42), Color(0.25, 0.3, 0.2), Color(0.6, 0.45, 0.2), Color(0.15, 0.15, 0.16), Color(0.5, 0.3, 0.2)]
	return colors[_rng.randi() % colors.size()]


# --- Lobby -----------------------------------------------------------------------

## The vendor machine on the left wall, and a caged rack of the better
## stock on the right: look but don't touch.
func _build_lobby() -> void:
	var machine := VendingMachine.new()
	machine.name = "RationMat"
	machine.position = Vector3(-WIDTH / 2.0 + SIDE_WALL + 0.45, 0.0, 2.3)
	machine.rotation.y = PI / 2.0
	add_child(machine)

	var batch := MeshBatch.new()
	var shelf := MegablockKit.metal_panel(Color(0.42, 0.42, 0.4))
	var rack := Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(WIDTH / 2.0 - SIDE_WALL - 0.3, 0.0, 2.0))
	_shelf(batch, shelf, rack)
	for y: float in [0.77, 1.37, 1.97]:
		_stock_shelf(batch, rack, y)
	# Welded mesh across its front, padlocked.
	var cage := rack * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 1.15, 0.3))
	batch.quad(MegablockKit.railing_mesh(), Vector2(2.2, 2.3), cage, Color.WHITE, true)
	batch.add_solid(Vector3(2.2, 2.3, 0.05), cage)
	for y: float in [0.0, 2.3]:
		batch.box(_dark, Vector3(2.25, 0.05, 0.05), rack * Transform3D(Basis.IDENTITY, Vector3(0.0, y + 0.02, 0.3)), false)
	for x: float in [-1.1, 0.0, 1.1]:
		batch.box(_dark, Vector3(0.05, 2.3, 0.05), rack * Transform3D(Basis.IDENTITY, Vector3(x, 1.15, 0.3)), false)
	batch.box(MegablockKit.metal_panel(Color(0.7, 0.6, 0.3)), Vector3(0.08, 0.1, 0.04), rack * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.34)), false)
	# A plate standing on the cage for the lettering.
	batch.box(_dark, Vector3(0.9, 0.24, 0.03), rack * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.45, 0.3)), false)
	batch.build(self, "Lobby")
	var ask := Label3D.new()
	ask.text = "ASK TO SEE"
	ask.font_size = 36
	ask.pixel_size = 0.004
	ask.modulate = Color(0.95, 0.8, 0.5)
	ask.outline_size = 0
	ask.position = rack * Vector3(0.0, 2.45, 0.32)
	ask.rotation.y = -PI / 2.0
	add_child(ask)
	MegablockKit.litter(self, Vector3(0.0, 0.0, 2.0), 1.6, 12, 515)
	MegablockKit.decal(self, "dirt", Vector3(0.0, 0.0, 2.0), Vector3(3.0, 0.0, 2.5), 40.0)


# --- Signs and lights ------------------------------------------------------------

func _build_signs() -> void:
	var sign_node := MegablockKit.neon_sign(self, Vector3(0.0, 4.6, 0.0), "PAWN BROKERS", Color(1.0, 0.75, 0.2), 180.0, 2.2, true)
	sign_node.name = "ShopSign"
	# A painted board over the door, on the front of the night shutter's roll
	# box (see _build_night_shutter), which would hide it on the wall.
	var front := -0.66
	var batch := MeshBatch.new()
	batch.box(MegablockKit.flat(Color(0.12, 0.05, 0.04), 0.8), Vector3(4.6, 0.5, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.1, front - 0.025)), false)
	batch.box(MegablockKit.metal_panel(Color(0.75, 0.6, 0.3)), Vector3(4.7, 0.04, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.36, front - 0.03)), false)
	batch.box(MegablockKit.metal_panel(Color(0.75, 0.6, 0.3)), Vector3(4.7, 0.04, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.84, front - 0.03)), false)
	batch.build(self, "Board", false)
	var board := Label3D.new()
	board.text = "S. GRUE  -  LOANS  -  GOLD  -  KIN  -  WE BUY ANYTHING"
	board.font_size = 40
	board.pixel_size = 0.0045
	board.modulate = Color(0.95, 0.8, 0.45)
	board.outline_size = 0
	board.position = Vector3(0.0, 3.1, front - 0.055)
	board.rotation.y = PI
	FurnitureKit.fit_label(board, Vector2(4.35, 0.4))
	add_child(board)


func _build_lights() -> void:
	# A cold tube over the lobby, a warm lamp behind the glass.
	var tube_glow := StandardMaterial3D.new()
	tube_glow.albedo_color = Color(0.85, 0.95, 0.9)
	tube_glow.emission_enabled = true
	tube_glow.emission = Color(0.8, 0.95, 0.9)
	tube_glow.emission_energy_multiplier = 2.5
	var tube := MeshBatch.new()
	tube.box(tube_glow, Vector3(1.6, 0.06, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT - 0.05, 1.9)), false)
	tube.box(MegablockKit.flat(Color(0.2, 0.2, 0.2), 0.5, 0.5), Vector3(1.8, 0.06, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT - 0.01, 1.9)), false)
	var fixture := tube.build(self, "TubeLight", false)
	var light := OmniLight3D.new()
	light.name = "LobbyLight"
	light.light_color = Color(0.75, 0.9, 0.85)
	light.light_energy = 1.0
	light.omni_range = 7.0
	light.position = Vector3(0.0, INSIDE_HEIGHT - 0.5, 1.9)
	add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT, tube_glow))
	light.set_meta("emissive_mesh", light.get_path_to(fixture))

	var shade := MeshBatch.new()
	shade.cylinder(MegablockKit.flat(Color(0.2, 0.3, 0.2), 0.6, 0.4), 0.3, 0.18, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.4, 6.0)), false)
	shade.rod(_dark, 0.01, Vector3(0.0, 3.5, 6.0), Vector3(0.0, INSIDE_HEIGHT, 6.0))
	shade.box(MegablockKit.glow(Color(1.0, 0.75, 0.4), 3.0), Vector3(0.12, 0.08, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.3, 6.0)), false)
	shade.build(self, "Lamp", false)
	var lamp := OmniLight3D.new()
	lamp.name = "BackRoomLight"
	lamp.light_color = Color(1.0, 0.72, 0.42)
	lamp.light_energy = 1.4
	lamp.omni_range = 6.5
	lamp.position = Vector3(0.0, 3.1, 6.0)
	add_child(PracticalLight.make(lamp, PracticalLight.Kind.STEADY))


## Silas Grue's post behind the glass (NpcCast entry "grue", post "pawn"),
## looking out through the grille at the lobby.
func _place_keeper() -> void:
	var spot := Marker3D.new()
	spot.name = "Pawn"
	spot.position = Vector3(0.0, 0.05, COUNTER_Z + COUNTER_DEPTH + 0.45)
	spot.set_meta("task", "pawn")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(0.0, 1.6, 1.0)))
	spot.set_meta("customers", to_global(Vector3(0.0, 1.6, 1.5)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	# Townsfolk come in to deal and to use the machine (NpcErrands). They
	# stand to the right of the tray, so there's room for you at the grille.
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, COUNTER_Z - FRONT_WALL + 0.3)), Vector3(0.0, 0.0, -1.4), Vector3(0.0, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "pawn_counter", Vector3(1.15, 0.0, COUNTER_Z - 0.65), Vector3(0.3, 1.5, COUNTER_Z + 1.0))
	var machine := get_node("RationMat") as VendingMachine
	var at_machine := Townsfolk.add_spot(self, "vend", machine.position + Vector3(0.85, 0.0, 0.0), machine.position + Vector3.UP)
	at_machine.set_meta("machine", machine)


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, z)))


# --- Curfew ----------------------------------------------------------------------

## A full-width shutter in front of the bars, down from curfew to first shift.
func _build_night_shutter() -> void:
	var shutter := RollerShutter.new()
	shutter.name = "NightShutter"
	shutter.scripted = true
	shutter.start_open = true
	shutter.locked_message = "Grue's shutter is down. Stencilled on it: CLOSED FOR CURFEW. THIEVES WILL BE RECYCLED."
	shutter.width = WIDTH - 0.8
	shutter.height = 2.8
	shutter.position = Vector3(0.0, 0.0, -0.35)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	var hours := ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = "pawnbroker"
	hours.hurry_message = "Silas Grue: \"Curfew. Out, unless you want locking in with me.\""
	hours.shutters.append(shutter)
	# The lobby, and the strip of concourse the shutter comes down on.
	hours.keep_clear = AABB(Vector3(-WIDTH / 2.0, -1.0, -1.2), Vector3(WIDTH, 5.0, DEPTH + 1.2))
	add_child(hours)

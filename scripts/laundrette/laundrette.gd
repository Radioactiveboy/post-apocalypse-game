class_name Laundrette
extends Node3D
## Fenn's Wash & Fold, a laundrette off the first-floor gallery on the south
## side, loaded as its own area like the flats (AreaLoader.enter()). Its
## shopfront on the gallery is build_front(); this is the inside.
##
## A long tiled room of coin-op washers down the west wall and stacked
## dryers along the back, a folding table, plastic chairs under the front
## window. In the back corner Fenn keeps his booth: a counter with armoured
## glass right across it, a speaking grille and a deal tray, and a steel door
## with a deadlock in its side wall (BoothDoor). Behind the glass are his
## desk, his till and the Kings' money he hasn't paid.
##
## Brask sends you here for the Kronos Kings' cut (KingsCutQuest). Fenn
## (LaundretteKeeper) won't pay through the glass; pick the lock, go in and
## he fights you until he's had enough, then hands it over. What has
## happened is kept in Apartments.state under UNIT (the door's lock) and in
## `state` here, so it stays that way for the session.
##
## Local layout, in metres, +Z toward the front (the way out):
##   room    x -HALF_WIDTH .. HALF_WIDTH, z -DEPTH .. 0, ceiling HEIGHT
##   door    x DOOR_X ± 0.6 in the front wall
##   booth   x BOOTH_X .. HALF_WIDTH, z -DEPTH .. COUNTER_Z, its door in
##           the wall at x BOOTH_X, centred on z BOOTH_DOOR_Z

const AREA := "laundrette"
const TITLE := "Fenn's Wash & Fold"
const SUBTITLE := "Happy Heights // Floor 1 // South gallery"
## The booth door's id in Apartments.state (its lock and knocks).
const UNIT := "laundrette_booth"
const HALF_WIDTH := 5.0
const DEPTH := 9.0
const HEIGHT := 3.0
const WALL := 0.25
const DOOR_X := -2.6
const WINDOW_X := Vector2(-1.3, 4.3)
const BOOTH_X := 1.6
const COUNTER_Z := -4.6
const COUNTER_HEIGHT := 1.0
const GLASS_TOP := 2.35
const BOOTH_DOOR_Z := -6.0
## Where Fenn stands at his counter, and where he backs off to once beaten.
const KEEPER_SPOT := Vector3(3.3, 0.0, -5.4)
const COWER_SPOT := Vector3(2.4, 0.0, -7.4)

## On the south gallery (side 0's frame): the shopfront takes the place of
## the hab unit centred at FRONT_X, its door where the unit's door was.
const SIDE := 0
const FRONT_X := -12.0
const FRONT_DOOR_X := FRONT_X - 0.9

## What's happened: "beaten" once Fenn's given up, "paid" once he's handed
## the money over.
static var state := {}

var keeper: LaundretteKeeper
var booth_door: BoothDoor

var _tile: Material
var _paint: Material
var _concrete: Material
var _dark: Material


func _ready() -> void:
	_tile = MegablockKit.flat(Color(0.34, 0.4, 0.36), 0.4)
	_paint = MegablockKit.metal_panel(Color(0.48, 0.5, 0.44))
	_concrete = MegablockKit.concrete()
	_dark = MegablockKit.metal_panel(Color(0.2, 0.2, 0.2))
	_build_shell()
	_build_machines()
	_build_public()
	_build_booth()
	_build_lights()
	_add_keeper()


## Where the player appears: just inside the front door, facing in.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(DOOR_X, 0.1, -1.4))


## Where the booth door is (world space), for the quest's waypoint.
func booth_door_position() -> Vector3:
	return to_global(Vector3(BOOTH_X - 0.6, 1.5, BOOTH_DOOR_Z))


# --- Out on the gallery ------------------------------------------------------------

## Where leaving puts the player: on the gallery outside the shop, facing
## away from it (world space).
static func outside() -> Transform3D:
	var frame := Megablock.side_frame(SIDE)
	var local := Vector3(FRONT_DOOR_X, FirstFloor.FLOOR_Y + 0.1, FirstFloor.FACADE_Z - 1.3)
	return Transform3D(Basis.looking_at(frame.basis * Vector3(0.0, 0.0, -1.0)), frame * local)


## The shop's door on the gallery (world space), for waypoints.
static func front_position() -> Vector3:
	return Megablock.side_frame(SIDE) * Vector3(FRONT_DOOR_X, FirstFloor.FLOOR_Y + 1.6, FirstFloor.FACADE_Z - 0.3)


## The shopfront over the hab unit at FRONT_X on the south gallery: a
## glazed steel door, a wide window glowing with the strip lights and
## portholes inside, a fascia with the shop's neon, and the Kings' crown
## sprayed on the pier to show who it pays. Its door takes you inside,
## except at curfew, when a shutter comes down over the lot.
static func build_front(level: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "LaundretteFront"
	root.transform = Megablock.side_frame(SIDE)
	level.add_child(root)
	var y := FirstFloor.FLOOR_Y
	var z := FirstFloor.FACADE_Z - 0.12
	var out := Basis(Vector3.UP, PI)  # Quads facing the gallery (-Z).
	var batch := MeshBatch.new()
	var frame_paint := MegablockKit.metal_panel(Color(0.18, 0.32, 0.3))
	var dark := MegablockKit.metal_panel(Color(0.16, 0.16, 0.16))
	var x0 := FRONT_X - 2.0
	var x1 := FRONT_X + 2.0
	# A painted steel surround over the whole unit, the fascia above.
	batch.box(frame_paint, Vector3(x1 - x0, 0.12, 0.16), Transform3D(Basis.IDENTITY, Vector3(FRONT_X, y + 0.06, z)), false)
	batch.box(frame_paint, Vector3(x1 - x0, 0.55, 0.2), Transform3D(Basis.IDENTITY, Vector3(FRONT_X, y + 2.62, z - 0.02)), false)
	for x: float in [x0 + 0.08, FRONT_DOOR_X + 0.68, x1 - 0.08]:
		batch.box(frame_paint, Vector3(0.16, 2.5, 0.18), Transform3D(Basis.IDENTITY, Vector3(x, y + 1.25, z)), false)
	# The door: a steel frame round wired glass, a push plate and a sign.
	var door := Vector3(FRONT_DOOR_X, y, z)
	batch.box(dark, Vector3(1.12, 0.1, 0.06), Transform3D(Basis.IDENTITY, door + Vector3(0.0, 2.2, 0.0)), false)
	batch.box(dark, Vector3(1.0, 0.35, 0.06), Transform3D(Basis.IDENTITY, door + Vector3(0.0, 0.18, 0.0)), false)
	for side: float in [-1.0, 1.0]:
		batch.box(dark, Vector3(0.1, 2.2, 0.06), Transform3D(Basis.IDENTITY, door + Vector3(side * 0.5, 1.1, 0.0)), false)
	batch.quad(MegablockKit.window_glow(), Vector2(0.9, 1.8), Transform3D(out, door + Vector3(0.0, 1.25, 0.01)), Color(0.5, 0.6, 0.56) * 0.5)
	batch.quad(FurnitureKit.glass(), Vector2(0.9, 1.8), Transform3D(out, door + Vector3(0.0, 1.25, -0.02)))
	batch.box(FurnitureKit.bright_metal(), Vector3(0.5, 0.06, 0.03), Transform3D(Basis.IDENTITY, door + Vector3(0.0, 1.05, -0.05)), false)
	# The window: strip-lit inside, a row of portholes behind the glass.
	var win_x0 := FRONT_DOOR_X + 0.76
	var win_x1 := x1 - 0.16
	# The glass stands proud of the hab front's sill.
	var wz := z - 0.1
	var win := Vector3((win_x0 + win_x1) / 2.0, y + 1.45, wz)
	var win_w := win_x1 - win_x0
	batch.box(dark, Vector3(win_w, 0.75, 0.08), Transform3D(Basis.IDENTITY, Vector3(win.x, y + 0.42, z)), false)
	batch.box(frame_paint, Vector3(win_w + 0.1, 1.6, 0.04), Transform3D(Basis.IDENTITY, win + Vector3(0.0, 0.0, 0.05)), false)
	batch.quad(MegablockKit.window_glow(), Vector2(win_w, 1.5), Transform3D(out, win + Vector3(0.0, 0.0, 0.02)), Color(0.5, 0.62, 0.56) * 0.55)
	var porthole_x := win_x0 + 0.35
	while porthole_x < win_x1 - 0.2:
		batch.cylinder(FurnitureKit.bright_metal(), 0.2, 0.01, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(porthole_x, y + 1.0, wz + 0.005)), true, false, 24)
		batch.cylinder(MegablockKit.flat(Color(0.12, 0.14, 0.15)), 0.16, 0.012, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(porthole_x, y + 1.0, wz - 0.001)), true, false, 24)
		porthole_x += 0.7
	batch.quad(FurnitureKit.glass(), Vector2(win_w, 1.5), Transform3D(out, win + Vector3(0.0, 0.0, -0.02)))
	for k in 3:
		batch.box(dark, Vector3(0.05, 1.5, 0.05), Transform3D(Basis.IDENTITY, Vector3(win_x0 + win_w * (k + 1) / 4.0, win.y, wz - 0.03)), false)
	# The Kings' crown sprayed on the pier beside the door: paid up, mostly.
	var pier := Vector2(x0 + 0.16, FRONT_DOOR_X - 0.55)
	var pier_x := (pier.x + pier.y) / 2.0
	batch.box(frame_paint, Vector3(pier.y - pier.x, 2.4, 0.2), Transform3D(Basis.IDENTITY, Vector3(pier_x, y + 1.2, z + 0.02)), false)
	BrutalistKit.crown_tag(batch, Transform3D(out, Vector3(pier_x, y + 1.5, z - 0.08)), 0.36)
	# A steel box off the hab front for the neon to bolt to.
	batch.box(dark, Vector3(2.95, 0.42, 0.26), Transform3D(Basis.IDENTITY, Vector3(FRONT_X + 0.2, y + 3.0, z - 0.01)), false)
	batch.build(root, "Shopfront", false)
	_front_label(root, "WASH 3 KIN  ·  DRY 2 KIN\nSERVICE WASH 6 KIN", Vector3(win.x, y + 1.72, wz - 0.062), 26, Color(1.0, 0.85, 0.5))
	_front_label(root, "OPEN", Vector3(FRONT_DOOR_X, y + 1.75, z - 0.04), 34, Color(0.4, 1.0, 0.6))
	# Up above the shutter's roll box.
	MegablockKit.neon_sign(root, Vector3(FRONT_X + 0.2, y + 3.0, z - 0.14), "FENN'S WASH & FOLD", Color(0.3, 0.85, 1.0), 180.0, 0.7)
	var light := OmniLight3D.new()
	light.light_color = Color(0.75, 0.9, 0.85)
	light.light_energy = 0.8
	light.omni_range = 4.0
	light.position = Vector3(FRONT_X + 0.6, y + 1.4, z - 0.9)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT))
	var entrance := AreaDoor.new()
	entrance.name = "LaundretteDoor"
	entrance.label = "Enter Fenn's Wash & Fold"
	entrance.target = AREA
	entrance.position = Vector3(FRONT_DOOR_X, y, z - 0.45)
	entrance.size = Vector3(1.2, 2.4, 1.0)
	root.add_child(entrance)
	_build_night_shutter(root, entrance, y, z)
	return root


## Fenn rolls a shutter down over the whole front at curfew and the door
## stays locked till first shift (ShopHours, HiveClock).
static func _build_night_shutter(root: Node3D, entrance: AreaDoor, y: float, z: float) -> void:
	var shutter := RollerShutter.new()
	shutter.name = "NightShutter"
	shutter.scripted = true
	shutter.start_open = true
	shutter.locked_message = "Fenn's shutter is down. A card taped to it: SHUT FOR CURFEW. NO SERVICE WASHES AFTER DARK."
	shutter.width = 4.0
	shutter.height = 2.3
	shutter.position = Vector3(FRONT_X, y, z - 0.35)
	shutter.rotation_degrees.y = 180.0
	root.add_child(shutter)
	var hours := ShopHours.new()
	hours.name = "ShopHours"
	hours.door = entrance
	hours.door_shut_message = "The shutter's down over Fenn's door. Shut for curfew."
	hours.hurry_message = "Someone inside Fenn's bangs on the glass: curfew, the shutter's coming down."
	hours.shutters.append(shutter)
	hours.keep_clear = AABB(Vector3(FRONT_X - 2.2, y - 1.0, z - 1.1), Vector3(4.4, 4.0, 1.2))
	root.add_child(hours)


static func _front_label(root: Node3D, text: String, pos: Vector3, font_size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.0045
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = pos
	label.rotation.y = PI
	root.add_child(label)


# --- The room ------------------------------------------------------------------------

func _build_shell() -> void:
	var batch := MeshBatch.new()
	var mid := -DEPTH / 2.0
	batch.box(MegablockKit.concrete_floor(), Vector3(HALF_WIDTH * 2.0, 0.4, DEPTH), _at(Vector3(0.0, -0.2, mid)))
	# Chequered lino worn through down the middle.
	var lino_a := MegablockKit.flat(Color(0.27, 0.26, 0.22), 0.75)
	var lino_b := MegablockKit.flat(Color(0.13, 0.15, 0.15), 0.7)
	var tile := 0.6
	for ix in int(HALF_WIDTH * 2.0 / tile):
		for iz in int(DEPTH / tile):
			var cx := -HALF_WIDTH + tile * (ix + 0.5)
			var cz := -DEPTH + tile * (iz + 0.5)
			if cx > BOOTH_X and cz < COUNTER_Z:
				continue  # The booth has its own floor.
			var worn := absf(cx - 0.0) < 1.2 and hash(Vector2i(ix, iz)) % 3 == 0
			if worn:
				continue
			batch.quad(lino_a if (ix + iz) % 2 == 0 else lino_b, Vector2(tile, tile), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(cx, 0.004, cz)))
	batch.box(_concrete, Vector3(HALF_WIDTH * 2.0, 0.3, DEPTH), _at(Vector3(0.0, HEIGHT + 0.15, mid)))
	# Side and back walls: tiled to shoulder height, painted above.
	for side: float in [-1.0, 1.0]:
		batch.box(_paint, Vector3(WALL, HEIGHT, DEPTH), _at(Vector3(side * (HALF_WIDTH + WALL / 2.0), HEIGHT / 2.0, mid)))
		batch.box(_tile, Vector3(0.02, 1.5, DEPTH), _at(Vector3(side * (HALF_WIDTH - 0.01), 0.75, mid)), false)
	batch.box(_paint, Vector3(HALF_WIDTH * 2.0 + WALL * 2.0, HEIGHT, WALL), _at(Vector3(0.0, HEIGHT / 2.0, -DEPTH - WALL / 2.0)))
	batch.box(_tile, Vector3(HALF_WIDTH * 2.0, 1.5, 0.02), _at(Vector3(0.0, 0.75, -DEPTH + 0.01)), false)
	# Tile grout lines, so it reads as tile.
	var grout := MegablockKit.flat(Color(0.22, 0.25, 0.22), 0.7)
	for k in 6:
		var gy := 0.25 * (k + 1)
		for side: float in [-1.0, 1.0]:
			batch.box(grout, Vector3(0.022, 0.012, DEPTH), _at(Vector3(side * (HALF_WIDTH - 0.012), gy, mid)), false)
		batch.box(grout, Vector3(HALF_WIDTH * 2.0, 0.012, 0.022), _at(Vector3(0.0, gy, -DEPTH + 0.012)), false)
	# The front wall: the door, and the big window onto the gallery.
	var door_l := DOOR_X - 0.6
	var door_r := DOOR_X + 0.6
	batch.box(_paint, Vector3(door_l + HALF_WIDTH, HEIGHT, WALL), _at(Vector3((door_l - HALF_WIDTH) / 2.0, HEIGHT / 2.0, WALL / 2.0)))
	batch.box(_paint, Vector3(1.2, HEIGHT - 2.2, WALL), _at(Vector3(DOOR_X, 2.2 + (HEIGHT - 2.2) / 2.0, WALL / 2.0)))
	batch.box(_paint, Vector3(WINDOW_X.x - door_r, HEIGHT, WALL), _at(Vector3((door_r + WINDOW_X.x) / 2.0, HEIGHT / 2.0, WALL / 2.0)))
	batch.box(_paint, Vector3(HALF_WIDTH - WINDOW_X.y, HEIGHT, WALL), _at(Vector3((WINDOW_X.y + HALF_WIDTH) / 2.0, HEIGHT / 2.0, WALL / 2.0)))
	var win_w := WINDOW_X.y - WINDOW_X.x
	var win_cx := (WINDOW_X.x + WINDOW_X.y) / 2.0
	batch.box(_paint, Vector3(win_w, 0.85, WALL), _at(Vector3(win_cx, 0.425, WALL / 2.0)))
	batch.box(_paint, Vector3(win_w, HEIGHT - 2.4, WALL), _at(Vector3(win_cx, 2.4 + (HEIGHT - 2.4) / 2.0, WALL / 2.0)))
	# Through the window: the gallery's amber haze and the far side of the shaft.
	batch.quad(MegablockKit.window_glow(), Vector2(win_w, 1.55), Transform3D(Basis(Vector3.UP, PI), Vector3(win_cx, 1.625, WALL + 0.3)), Color(0.9, 0.62, 0.38) * 0.45)
	batch.add_solid(Vector3(win_w, 1.55, 0.1), _at(Vector3(win_cx, 1.625, WALL / 2.0)))
	batch.quad(FurnitureKit.glass(), Vector2(win_w, 1.55), _at(Vector3(win_cx, 1.625, WALL / 2.0)), Color.WHITE, true)
	for k in 3:
		batch.box(_dark, Vector3(0.06, 1.55, 0.08), _at(Vector3(WINDOW_X.x + win_w * (k + 1) / 4.0, 1.625, WALL / 2.0)), false)
	batch.box(_dark, Vector3(win_w, 0.06, 0.3), _at(Vector3(win_cx, 0.85, 0.0)), false)
	# The inside of the glazed door.
	batch.box(_dark, Vector3(1.1, 2.2, 0.06), _at(Vector3(DOOR_X, 1.1, 0.0)))
	batch.quad(MegablockKit.window_glow(), Vector2(0.8, 1.6), _at(Vector3(DOOR_X, 1.3, -0.04)), Color(0.9, 0.62, 0.38) * 0.4)
	# Pipes along the ceiling, an extractor duct over the dryers.
	batch.rod(MegablockKit.rusted_metal(), 0.07, Vector3(-HALF_WIDTH + 0.25, HEIGHT - 0.22, 0.0), Vector3(-HALF_WIDTH + 0.25, HEIGHT - 0.22, -DEPTH))
	batch.rod(FurnitureKit.steel(), 0.04, Vector3(-HALF_WIDTH + 0.45, HEIGHT - 0.15, 0.0), Vector3(-HALF_WIDTH + 0.45, HEIGHT - 0.15, -DEPTH))
	batch.bevel_box(FurnitureKit.steel(), Vector3(BOOTH_X + HALF_WIDTH - 0.6, 0.35, 0.45), _at(Vector3((BOOTH_X - HALF_WIDTH) / 2.0, HEIGHT - 0.3, -DEPTH + 0.35)), 0.02, false)
	# Concrete beams across the ceiling.
	var concrete := FurnitureKit.cast_concrete()
	for z: float in [-1.6, -4.6, -7.6]:
		batch.bevel_box(concrete, Vector3(HALF_WIDTH * 2.0, 0.3, 0.32), _at(Vector3(0.0, HEIGHT - 0.15, z)), 0.03, false)
	batch.build(self, "Shell")
	MegablockKit.decal(self, "puddle", Vector3(-3.6, 0.0, -4.4), Vector3(1.4, 0.0, 1.8), 20.0)
	MegablockKit.decal(self, "dirt", Vector3(DOOR_X, 0.0, -1.0), Vector3(1.6, 0.0, 1.4), 0.0)
	MegablockKit.wall_decal(self, "dirt", Vector3(HALF_WIDTH - 0.02, 1.0, -2.4), Vector2(2.0, 1.4), -90.0)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Leave the laundrette"
	exit.target = "megablock"
	exit.position = Vector3(DOOR_X, 0.0, -0.55)
	exit.size = Vector3(1.2, 2.2, 1.0)
	add_child(exit)


## Washers down the west wall, a couple running, one dead; dryer stacks
## along the back, the end one warm.
func _build_machines() -> void:
	var tints: Array[Color] = [Color(0.78, 0.75, 0.66), Color(0.72, 0.72, 0.68), Color(0.8, 0.74, 0.6)]
	for i in 7:
		var z := -DEPTH + 0.75 + i * 0.74
		FurnitureKit.washing_machine(self, Vector3(-HALF_WIDTH + 0.36, 0.0, z), 90.0, tints[i % tints.size()], i == 1 or i == 4, i == 5, 7 - i, 700 + i)
	for i in 6:
		var x := -HALF_WIDTH + 1.45 + i * 0.82
		FurnitureKit.dryer_stack(self, Vector3(x, 0.0, -DEPTH + 0.4), 0.0, Color(0.66, 0.64, 0.58), i == 2, i * 2 + 1)
	# Detergent and a basket left on top of the washers.
	GrimeKit.model(self, "multi_cleaner_5_litre", Vector3(-HALF_WIDTH + 0.3, 0.9, -6.9), 70.0, 1.0, false)
	GrimeKit.model(self, "bleach_bottle", Vector3(-HALF_WIDTH + 0.35, 0.9, -5.0), 20.0, 1.0, false)
	GrimeKit.model(self, "wicker_basket_01", Vector3(-HALF_WIDTH + 0.36, 0.9, -3.8), 10.0, 0.8, false)


## The folding table, chairs under the window, the price board and notices.
func _build_public() -> void:
	var table := Vector3(-1.6, 0.0, -5.4)
	FurnitureKit.steel_table(self, table, 90.0, Vector2(2.2, 0.9), Color(0.6, 0.58, 0.52))
	var batch := MeshBatch.new()
	var folded: Array[Color] = [Color(0.6, 0.58, 0.5), Color(0.32, 0.34, 0.4), Color(0.5, 0.15, 0.12), Color(0.7, 0.68, 0.6)]
	for k in 4:
		var at := table + Vector3(0.05, 0.78 + (k % 2) * 0.06, -0.6 + k * 0.32)
		batch.bevel_box(FurnitureKit.cloth(folded[k]), Vector3(0.36, 0.06, 0.28), Transform3D(Basis(Vector3.UP, 0.1 * k), at), 0.02, false)
	batch.build(self, "Folded")
	GrimeKit.model(self, "wicker_basket_01", table + Vector3(-0.1, 0.78, 0.75), -20.0, 0.9, false)
	GrimeKit.model(self, "wicker_basket_01", Vector3(-1.0, 0.0, -3.4), 35.0, 1.0)
	for k in 3:
		GrimeKit.model(self, "plastic_monobloc_chair_01", Vector3(0.0 + k * 1.1, 0.0, -0.7), 180.0 + (k - 1) * 9.0)
	GrimeKit.model(self, "WetFloorSign_01", Vector3(-3.4, 0.0, -3.2), 30.0)
	GrimeKit.model(self, "metal_trash_can", Vector3(4.4, 0.0, -0.6), 0.0)
	FurnitureKit.wall_screen(self, Vector3(-0.6, 2.1, -DEPTH + 0.72), 0.0, Vector2(1.3, 0.5), Color(1.0, 0.7, 0.3), "WASH ...... 3 KIN\nDRY ....... 2 KIN\nSERVICE ... 6 KIN", 0.0018)
	FurnitureKit.wall_shelf(self, Vector3(HALF_WIDTH, 1.6, -2.6), -90.0, 1.2, true, 1406)
	_sign("NO DYEING  ·  NO SLEEPING\nNO KINGS COLOURS IN 1 TO 4", Vector3(HALF_WIDTH - 0.03, 2.15, -1.4), -90.0, 26, Color(0.2, 0.18, 0.15), Color(0.82, 0.78, 0.66))
	_sign("UNDER THE PROTECTION OF\nTHE KRONOS KINGS", Vector3(BOOTH_X - WALL / 2.0 - 0.03, 2.0, -7.9), -90.0, 24, Color(0.7, 0.1, 0.06), Color(0.75, 0.7, 0.6))
	MegablockKit.litter(self, Vector3(0.6, 0.0, -2.4), 2.2, 10, 1407)
	FurnitureKit.ceiling_fan(self, Vector3(-1.2, HEIGHT, -3.0), 0.4)
	NewsTv.put(self, Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.5) * Basis(Vector3.RIGHT, 0.14), Vector3(HALF_WIDTH - 0.6, 2.4, -3.7)), HEIGHT, Vector2(0.78, 0.54), "", 0.42)


## Fenn's booth: the counter and its armoured glass across the front, the
## side wall with his door, and his desk, till, telly and shelves inside.
func _build_booth() -> void:
	var batch := MeshBatch.new()
	var width := HALF_WIDTH - BOOTH_X
	var cx := (BOOTH_X + HALF_WIDTH) / 2.0
	# Booth floor: worn boards.
	batch.box(MegablockKit.flat(Color(0.32, 0.24, 0.17), 0.8), Vector3(width, 0.02, DEPTH + COUNTER_Z), _at(Vector3(cx, 0.01, (-DEPTH + COUNTER_Z) / 2.0)), false)
	# The counter: steel-faced, a lino top, solid to the glass.
	var counter := FurnitureKit.paint(Color(0.3, 0.36, 0.34))
	batch.bevel_box(counter, Vector3(width, COUNTER_HEIGHT, 0.6), _at(Vector3(cx, COUNTER_HEIGHT / 2.0, COUNTER_Z - 0.1)), 0.02)
	batch.bevel_box(MegablockKit.flat(Color(0.42, 0.38, 0.3), 0.5), Vector3(width, 0.04, 0.7), _at(Vector3(cx, COUNTER_HEIGHT + 0.02, COUNTER_Z - 0.1)), 0.01, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(width, 0.12, 0.02), _at(Vector3(cx, 0.06, COUNTER_Z + 0.21)), false)
	# Armoured glass from the counter up, steel posts, a partition above.
	var glass_h := GLASS_TOP - COUNTER_HEIGHT - 0.05
	var glass_y := COUNTER_HEIGHT + 0.05 + glass_h / 2.0
	batch.box(FurnitureKit.glass(), Vector3(width, glass_h, 0.04), _at(Vector3(cx, glass_y, COUNTER_Z)))
	for x: float in [BOOTH_X + 0.05, BOOTH_X + 0.85, HALF_WIDTH - 0.05]:
		batch.box(_dark, Vector3(0.1, glass_h, 0.12), _at(Vector3(x, glass_y, COUNTER_Z)), false)
	batch.box(_dark, Vector3(width, 0.12, 0.14), _at(Vector3(cx, GLASS_TOP + 0.06, COUNTER_Z)), false)
	batch.box(_paint, Vector3(width, HEIGHT - GLASS_TOP - 0.12, 0.2), _at(Vector3(cx, (GLASS_TOP + 0.12 + HEIGHT) / 2.0, COUNTER_Z)))
	# Deal tray through the bottom of the glass; a speaking grille.
	var tray_x := KEEPER_SPOT.x
	batch.box(FurnitureKit.bright_metal(), Vector3(0.45, 0.05, 0.5), _at(Vector3(tray_x, COUNTER_HEIGHT + 0.03, COUNTER_Z)), false)
	batch.box(MegablockKit.flat(Color(0.04, 0.04, 0.04)), Vector3(0.41, 0.02, 0.46), _at(Vector3(tray_x, COUNTER_HEIGHT + 0.06, COUNTER_Z)), false)
	# Off to one side of Fenn, so you see his face through the glass.
	var grille := Vector3(tray_x - 0.5, 1.55, COUNTER_Z + 0.03)
	batch.cylinder(FurnitureKit.steel(), 0.11, 0.015, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), grille), true, false, 24)
	for gx in 5:
		for gy in 5:
			var p := Vector2(gx - 2, gy - 2) * 0.035
			if p.length() < 0.085:
				batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.012, 0.012, 0.01), _at(grille + Vector3(p.x, p.y, 0.01)), false)
	# The side wall with the door in it.
	var door_lo := BOOTH_DOOR_Z - 0.6
	var door_hi := BOOTH_DOOR_Z + 0.6
	var back_len := door_lo + DEPTH
	batch.box(_paint, Vector3(WALL, HEIGHT, back_len), _at(Vector3(BOOTH_X, HEIGHT / 2.0, -DEPTH + back_len / 2.0)))
	var front_len := COUNTER_Z + 0.3 - door_hi
	batch.box(_paint, Vector3(WALL, HEIGHT, front_len), _at(Vector3(BOOTH_X, HEIGHT / 2.0, door_hi + front_len / 2.0)))
	batch.box(_paint, Vector3(WALL, HEIGHT - 2.3, 1.2), _at(Vector3(BOOTH_X, 2.3 + (HEIGHT - 2.3) / 2.0, BOOTH_DOOR_Z)))
	batch.box(_tile, Vector3(0.02, 1.5, back_len), _at(Vector3(BOOTH_X - WALL / 2.0 - 0.01, 0.75, -DEPTH + back_len / 2.0)), false)
	batch.box(_tile, Vector3(0.02, 1.5, front_len), _at(Vector3(BOOTH_X - WALL / 2.0 - 0.01, 0.75, door_hi + front_len / 2.0)), false)
	# A crown and DUE scrawled on the glass partition, in the Kings' red.
	BrutalistKit.crown_tag(batch, _at(Vector3(HALF_WIDTH - 0.4, 2.7, COUNTER_Z + 0.11)), 0.3)
	batch.build(self, "Booth")
	_sign("FENN'S WASH & FOLD\nCOLLECTIONS AT THE GLASS", Vector3(cx - 0.3, 2.585, COUNTER_Z + 0.12), 0.0, 18, Color(0.85, 0.8, 0.65), Color(0, 0, 0, 0))
	# Inside: desk and chair, the till on the counter, telly on a cabinet,
	# shelves of detergent, a clock, and the cash box on the desk.
	GrimeKit.model(self, "metal_office_desk", Vector3(4.35, 0.0, -7.4), -90.0)
	GrimeKit.model(self, "SchoolChair_01", Vector3(3.5, 0.0, -7.3), 80.0)
	GrimeKit.model(self, "CashRegister_01", Vector3(4.2, COUNTER_HEIGHT + 0.04, COUNTER_Z - 0.2), 180.0, 1.0, false)
	GrimeKit.model(self, "drawer_cabinet", Vector3(2.15, 0.0, -8.6), 0.0)
	GrimeKit.model(self, "Television_01", Vector3(2.15, 0.82, -8.55), 20.0, 0.7, false)
	GrimeKit.model(self, "steel_frame_shelves_01", Vector3(3.6, 0.0, -8.65), 0.0)
	GrimeKit.model(self, "bleach_bottle", Vector3(3.3, 1.05, -8.6), 10.0, 1.0, false)
	GrimeKit.model(self, "multi_cleaner_5_litre", Vector3(3.9, 0.35, -8.6), -15.0, 1.0, false)
	GrimeKit.model(self, "wall_clock", Vector3(4.3, 2.3, -DEPTH + 0.03), 0.0, 1.0, false)
	if not state.get("paid", false):
		var box := MeshBatch.new()
		var at := Vector3(4.4, 0.76, -7.6)
		box.bevel_box(MegablockKit.metal_panel(Color(0.2, 0.3, 0.22)), Vector3(0.36, 0.14, 0.24), _at(at + Vector3(0.0, 0.07, 0.0)), 0.012, false)
		box.box(MegablockKit.metal_panel(Color(0.7, 0.55, 0.28)), Vector3(0.05, 0.04, 0.01), _at(at + Vector3(0.0, 0.1, 0.125)), false)
		box.build(self, "CashBox", false)
	booth_door = BoothDoor.new()
	booth_door.name = "BoothDoor"
	booth_door.unit_id = UNIT
	booth_door.position = Vector3(BOOTH_X - WALL / 2.0, 0.0, BOOTH_DOOR_Z)
	booth_door.rotation.y = PI / 2.0
	booth_door.opened.connect(_on_booth_opened)
	add_child(booth_door)
	if state.get("beaten", false):
		booth_door.open(false)


## Strip lights down the shop, a pendant over Fenn's desk, a dim fill.
func _build_lights() -> void:
	GrimeKit.strip_light(self, Vector3(-2.6, HEIGHT, -2.4), 90.0)
	GrimeKit.strip_light(self, Vector3(-1.2, HEIGHT, -6.6), 90.0, true)
	FurnitureKit.pendant_lamp(self, Vector3(3.4, HEIGHT, -6.6), 0.8, Color(1.0, 0.75, 0.45), 1.6, 5.5)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.7, 0.8, 0.78)
	fill.light_energy = 0.5
	fill.omni_range = 9.0
	fill.position = Vector3(0.5, 1.6, -3.0)
	add_child(fill)


# --- Fenn ---------------------------------------------------------------------------

func _add_keeper() -> void:
	keeper = LaundretteKeeper.new()
	keeper.name = "Fenn"
	keeper.setup("launderer", UNIT)
	keeper.booth_door = booth_door
	var beaten: bool = state.get("beaten", false)
	keeper.position = COWER_SPOT if beaten else KEEPER_SPOT
	keeper.cower_spot = to_global(COWER_SPOT)
	add_child(keeper)
	keeper.face(to_global(Vector3(KEEPER_SPOT.x, 1.5, 0.0)))
	if beaten:
		keeper.already_beaten()
		if not state.get("paid", false):
			# You left before he'd handed it over.
			keeper.pay_up(get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D)


## The deadlock's picked and the door swings in: Fenn comes for you.
func _on_booth_opened() -> void:
	if not is_instance_valid(keeper) or state.get("beaten", false):
		return
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player:
		keeper.alarm(player, Apartments.state_of(UNIT).get("fenn_fought", false))
		Apartments.state_of(UNIT)["fenn_fought"] = true


# --- Helpers ------------------------------------------------------------------------

static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)


## A printed notice on a wall: `text` on a paper backing (`paper` with no
## alpha for none).
func _sign(text: String, pos: Vector3, rot_y_deg: float, font_size: int, color: Color, paper: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.004
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = pos + Basis(Vector3.UP, deg_to_rad(rot_y_deg)) * Vector3(0.0, 0.0, 0.006)
	label.rotation_degrees.y = rot_y_deg
	add_child(label)
	if paper.a <= 0.0:
		return
	var lines := text.split("\n")
	var longest := 0
	for line in lines:
		longest = maxi(longest, line.length())
	var size := Vector2(longest * font_size * 0.004 * 0.62 + 0.12, lines.size() * font_size * 0.004 * 1.3 + 0.1)
	var batch := MeshBatch.new()
	batch.quad(MegablockKit.flat(paper, 0.9), size, Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)), pos))
	batch.build(self, "Notice", false)

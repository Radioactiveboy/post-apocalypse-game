class_name BoozerFront
extends Node3D
## The Baseline Boozer from the south concourse: an old pub front jammed into
## a shop unit at the end of the row past the Pawn Brokers. Oxblood panels,
## leaded windows lit amber from inside, a recessed door, gilt lettering, a
## neon and a hanging sign with a pint on it. The door is a loading door
## (AreaDoor) into BaselineBoozer; there's nothing behind the windows.
##
## Built like the other units: the node on the front line, centred, the
## concourse toward -Z, the unit running back to +Z. It never shuts: at
## curfew Barlow bolts the door and calls it a lock-in, and lets you in.

## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 0
const SLOT := 7
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
## The doorway, set back into the front.
const DOOR := Vector2(-0.75, 0.75)
const DOOR_HEIGHT := 2.4
const RECESS := 0.7
const WINDOWS: Array[Vector2] = [Vector2(-3.25, -1.25), Vector2(1.25, 3.25)]
const WINDOW_Y := Vector2(1.0, 2.5)
## Lamplight through the frosted panes.
const WINDOW_LIGHT := Color(0.62, 0.3, 0.09)
## Top of the timber front; bare concrete above.
const FASCIA := Vector2(2.85, 3.55)

@export var frontage_height := Megablock.CEILING


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## Where leaving puts the player: on the concourse outside, back to the door
## (world space).
static func outside() -> Transform3D:
	var frame := Megablock.side_frame(SIDE)
	return Transform3D(Basis.looking_at(frame.basis * Vector3(0.0, 0.0, -1.0)), frame * Vector3(center_x(), 0.1, Megablock.SHOP_FRONT - 1.6))


func _ready() -> void:
	_build_structure()
	_build_timber()
	_build_signs()
	_build_step()
	var door := AreaDoor.new()
	door.name = "BoozerDoor"
	door.label = "Enter the Baseline Boozer"
	door.target = BaselineBoozer.AREA
	door.position = Vector3(0.0, 0.0, 0.1)
	door.size = Vector3(1.5, 2.4, 1.4)
	add_child(door)
	# The noise of the place through the door.
	BoozerKit.sound(self, "pub_murmur", Vector3(0.0, 1.6, 0.6), -9.0, true, 13.0)


## Concrete above and round the pub front, the dividing wall and the back.
func _build_structure() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var h := frontage_height
	batch.box_at(concrete, Vector3(WIDTH, h - FASCIA.y, FRONT_WALL), Vector3(0.0, (h + FASCIA.y) / 2.0, FRONT_WALL / 2.0))
	for side: float in [-1.0, 1.0]:
		var width := WIDTH / 2.0 - DOOR.y
		batch.box_at(concrete, Vector3(width, FASCIA.y, FRONT_WALL), Vector3(side * (DOOR.y + width / 2.0), FASCIA.y / 2.0, FRONT_WALL / 2.0 + 0.02))
	batch.box_at(concrete, Vector3(DOOR.y * 2.0, FASCIA.y - DOOR_HEIGHT, FRONT_WALL), Vector3(0.0, (FASCIA.y + DOOR_HEIGHT) / 2.0, FRONT_WALL / 2.0 + 0.02))
	batch.box_at(concrete, Vector3(SIDE_WALL, h, DEPTH - FRONT_WALL), Vector3(-WIDTH / 2.0 + SIDE_WALL / 2.0, h / 2.0, (DEPTH + FRONT_WALL) / 2.0))
	batch.box_at(concrete, Vector3(WIDTH, h, BACK_WALL), Vector3(0.0, h / 2.0, DEPTH + BACK_WALL / 2.0))
	# Rooms over the bar: two mean windows, one lit.
	var glow := Transform3D(Basis(Vector3.UP, PI), Vector3(-1.9, 6.4, -0.01))
	BoozerKit.pub_window(batch, glow, Vector2(1.1, 1.4), BoozerKit.AMBER * 0.2, MegablockKit.metal_panel(Color(0.16, 0.14, 0.12)), 31)
	glow.origin.x = 1.9
	BoozerKit.pub_window(batch, glow, Vector2(1.1, 1.4), Color(0.05, 0.05, 0.06), MegablockKit.metal_panel(Color(0.16, 0.14, 0.12)), 32)
	batch.build(self, "Structure")


func _build_timber() -> void:
	var batch := MeshBatch.new()
	var paint := BoozerKit.wood(Color(0.95, 0.42, 0.42), 0.42)
	var dark := BoozerKit.wood(Color(0.45, 0.4, 0.4), 0.45)
	var brass := BoozerKit.brass()
	var face := Basis(Vector3.UP, PI)
	for i in WINDOWS.size():
		var window := WINDOWS[i]
		var mid := (window.x + window.y) / 2.0
		var width := window.y - window.x
		# Stall riser with raised panels, a sill, the window, a rail above.
		batch.bevel_box(paint, Vector3(width + 0.5, WINDOW_Y.x, 0.16), Transform3D(Basis.IDENTITY, Vector3(mid, WINDOW_Y.x / 2.0, -0.06)), 0.015)
		for k in 3:
			batch.bevel_box(dark, Vector3(width / 3.0 - 0.08, 0.58, 0.05), Transform3D(Basis.IDENTITY, Vector3(window.x + width * (k + 0.5) / 3.0, 0.5, -0.145)), 0.018, false)
		batch.bevel_box(dark, Vector3(width + 0.5, 0.08, 0.3), Transform3D(Basis.IDENTITY, Vector3(mid, WINDOW_Y.x + 0.02, -0.12)), 0.02, false)
		BoozerKit.pub_window(batch, Transform3D(face, Vector3(mid, (WINDOW_Y.x + WINDOW_Y.y) / 2.0 + 0.03, -0.05)), Vector2(width, WINDOW_Y.y - WINDOW_Y.x), WINDOW_LIGHT, dark, 40 + i)
		batch.bevel_box(paint, Vector3(width + 0.5, FASCIA.x - WINDOW_Y.y, 0.16), Transform3D(Basis.IDENTITY, Vector3(mid, (FASCIA.x + WINDOW_Y.y) / 2.0 + 0.03, -0.06)), 0.015, false)
	# Fluted pilasters with brass feet and caps.
	for x: float in [-3.72, -1.0, 1.0, 3.72]:
		batch.bevel_box(paint, Vector3(0.34, FASCIA.x, 0.26), Transform3D(Basis.IDENTITY, Vector3(x, FASCIA.x / 2.0, -0.1)), 0.02, false)
		for k in 3:
			batch.box(dark, Vector3(0.03, 1.9, 0.02), Transform3D(Basis.IDENTITY, Vector3(x + (k - 1) * 0.085, 1.45, -0.235)), false)
		batch.bevel_box(brass, Vector3(0.37, 0.2, 0.29), Transform3D(Basis.IDENTITY, Vector3(x, 0.1, -0.1)), 0.02, false)
		batch.bevel_box(dark, Vector3(0.42, 0.14, 0.34), Transform3D(Basis.IDENTITY, Vector3(x, FASCIA.x - 0.07, -0.1)), 0.03, false)
	# The fascia, with a cornice over it.
	batch.bevel_box(dark, Vector3(WIDTH - 0.1, FASCIA.y - FASCIA.x, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, (FASCIA.x + FASCIA.y) / 2.0, -0.1)), 0.02, false)
	batch.bevel_box(paint, Vector3(WIDTH, 0.14, 0.52), Transform3D(Basis.IDENTITY, Vector3(0.0, FASCIA.y + 0.05, -0.18)), 0.04, false)
	for y: float in [FASCIA.x + 0.06, FASCIA.y - 0.08]:
		batch.box(brass, Vector3(WIDTH - 0.5, 0.018, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.255)), false)
	# The recess: panelled sides, and a pair of doors with lit panes.
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(paint, Vector3(0.1, DOOR_HEIGHT, RECESS), Transform3D(Basis.IDENTITY, Vector3(side * (DOOR.y + 0.03), DOOR_HEIGHT / 2.0, RECESS / 2.0)), 0.01, false)
		var x := side * DOOR.y / 2.0
		batch.bevel_box(paint, Vector3(DOOR.y - 0.02, DOOR_HEIGHT, 0.07), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, RECESS)), 0.012)
		batch.bevel_box(dark, Vector3(0.5, 0.75, 0.03), Transform3D(Basis.IDENTITY, Vector3(x, 0.58, RECESS - 0.045)), 0.012, false)
		BoozerKit.pub_window(batch, Transform3D(face, Vector3(x, 1.62, RECESS - 0.05)), Vector2(0.46, 1.0), WINDOW_LIGHT * 0.85, dark, 50 + int(side))
		batch.box(brass, Vector3(0.05, 0.42, 0.035), Transform3D(Basis.IDENTITY, Vector3(side * 0.09, 1.2, RECESS - 0.07)), false)
		batch.box(brass, Vector3(0.62, 0.16, 0.012), Transform3D(Basis.IDENTITY, Vector3(x, 0.1, RECESS - 0.045)), false)
	batch.box(dark, Vector3(DOOR.y * 2.0, 0.06, RECESS), Transform3D(Basis.IDENTITY, Vector3(0.0, DOOR_HEIGHT, RECESS / 2.0)), false)
	batch.build(self, "Timber")


func _build_signs() -> void:
	BoozerKit.text(self, "THE BASELINE BOOZER", Vector3(0.0, (FASCIA.x + FASCIA.y) / 2.0 - 0.01, -0.262), 180.0, 120, BoozerKit.GOLD, true, 0.0034)
	BoozerKit.text(self, "ALES  ·  STOUT  ·  SPIRITS", Vector3(-2.25, 2.7, -0.15), 180.0, 44, BoozerKit.GOLD.darkened(0.2), true)
	BoozerKit.text(self, "EST. BEFORE THE FLOORS WERE NUMBERED", Vector3(2.25, 2.7, -0.15), 180.0, 38, BoozerKit.GOLD.darkened(0.2), true)
	MegablockKit.neon_sign(self, Vector3(0.0, 4.35, -0.12), "OPEN LATE", Color(1.0, 0.42, 0.16), 180.0, 0.9)
	# The hanging sign, square on to people coming along the concourse.
	var sign := Node3D.new()
	sign.name = "HangingSign"
	sign.position = Vector3(-3.0, 4.35, -0.75)
	add_child(sign)
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	batch.bevel_box(BoozerKit.wood(Color(0.45, 0.4, 0.4)), Vector3(0.07, 1.1, 0.86), Transform3D.IDENTITY, 0.02, false)
	batch.rod(iron, 0.022, Vector3(0.0, 0.72, -0.5), Vector3(0.0, 0.72, 0.75))
	batch.rod(iron, 0.015, Vector3(0.0, 1.15, 0.75), Vector3(0.0, 0.72, -0.1))
	for z: float in [-0.3, 0.3]:
		batch.rod(iron, 0.008, Vector3(0.0, 0.72, z), Vector3(0.0, 0.54, z))
	for side: float in [-1.0, 1.0]:
		var out := Basis(Vector3.UP, side * PI / 2.0)
		batch.quad(MegablockKit.window_glow(), Vector2(0.74, 0.98), Transform3D(out, Vector3(side * 0.037, 0.0, 0.0)), Color(0.1, 0.045, 0.03))
		# A pint, with the survey line drawn straight through it.
		var pint := Transform3D(out, Vector3(side * 0.039, 0.1, 0.0))
		batch.prism(MegablockKit.glow(Color(0.95, 0.5, 0.12), 1.0), PackedVector2Array([Vector2(-0.12, -0.24), Vector2(0.12, -0.24), Vector2(0.16, 0.14), Vector2(-0.16, 0.14)]), 0.004, pint, false)
		batch.prism(MegablockKit.glow(Color(1.0, 0.9, 0.7), 1.0), PackedVector2Array([Vector2(-0.17, 0.14), Vector2(0.17, 0.14), Vector2(0.18, 0.2), Vector2(0.09, 0.25), Vector2(-0.1, 0.24), Vector2(-0.18, 0.2)]), 0.005, pint, false)
		batch.box(BoozerKit.brass(), Vector3(0.66, 0.018, 0.012), pint * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.06, 0.0)), false)
		BoozerKit.text(sign, "THE BASELINE", Vector3(side * 0.044, -0.3, 0.0), side * 90.0, 40, BoozerKit.GOLD, true, 0.0024)
		BoozerKit.text(sign, "0.00 M", Vector3(side * 0.044, -0.4, 0.0), side * 90.0, 34, BoozerKit.GOLD.darkened(0.25), true, 0.0022)
	batch.build(sign, "Board", false)
	# Lanterns either side of the door light the front.
	for x: float in [-1.0, 1.0]:
		var lamp := MeshBatch.new()
		var at := Vector3(x, 2.25, -0.4)
		var glow := MegablockKit.glow(BoozerKit.AMBER, 3.0)
		lamp.bevel_box(glow, Vector3(0.13, 0.2, 0.13), Transform3D(Basis.IDENTITY, at), 0.02, false)
		for y: float in [-0.13, 0.13]:
			lamp.bevel_box(iron, Vector3(0.18, 0.05, 0.18), Transform3D(Basis.IDENTITY, at + Vector3(0.0, y, 0.0)), 0.02, false)
		lamp.rod(iron, 0.012, at + Vector3(0.0, 0.18, 0.0), at + Vector3(0.0, 0.22, 0.2))
		lamp.build(self, "Lantern", false)
	var light := OmniLight3D.new()
	light.light_color = BoozerKit.AMBER
	light.light_energy = 1.7
	light.omni_range = 5.5
	light.position = Vector3(0.0, 2.3, -1.1)
	add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))


## The chalkboard, empties by the wall, and the worn mosaic of the step.
func _build_step() -> void:
	var batch := MeshBatch.new()
	var tiles: Array[Material] = [MegablockKit.flat(Color(0.3, 0.27, 0.22), 0.6), MegablockKit.flat(Color(0.2, 0.06, 0.05), 0.6)]
	for ix in 10:
		for iz in 6:
			batch.box(tiles[(ix + iz) % 2], Vector3(0.148, 0.012, 0.148), Transform3D(Basis.IDENTITY, Vector3(-0.675 + ix * 0.15, 0.006, -0.18 + iz * 0.15)), false)
	batch.build(self, "Step", false)
	BoozerKit.chalkboard(self, Vector3(1.95, 0.0, -1.1), 200.0, "TODAY\nBITTER   2\nSTOUT    3\nROTGUT   4\nNO CREDIT\nNO KNIVES")
	GrimeKit.crate(self, Vector3(3.2, 0.0, -0.62), 8.0, "plastic")
	GrimeKit.barrel(self, Vector3(-2.6, 0.0, -0.75), 40.0)

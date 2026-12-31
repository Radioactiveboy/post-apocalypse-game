class_name BoozerFront
extends Node3D
## The Baseline Boozer from the south concourse: a back-street izakaya
## bolted into a shop unit at the end of the row past the Pawn Brokers.
## Charred planks and rusting sheet steel, lattice screens lit from inside,
## a red curtain over a sliding door, a row of paper lanterns, a tall lit
## sign and the pub's mark in neon: a zero with the datum line through it.
## The door is a loading door (AreaDoor) into BaselineBoozer; there's nothing
## behind the screens.
##
## Built like the other units: the node on the front line, centred, the
## concourse toward -Z, the unit running back to +Z. It never shuts: at
## curfew the door's bolted and it's a private party, and you're let in.

## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 0
const SLOT := 7
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
## The doorway, set back into the front.
const DOOR := Vector2(-0.85, 0.85)
const DOOR_HEIGHT := 2.35
const RECESS := 0.7
const SCREENS: Array[Vector2] = [Vector2(-3.3, -1.35), Vector2(1.35, 2.75)]
const SCREEN_Y := Vector2(0.95, 2.3)
const SCREEN_LIGHT := Color(0.75, 0.26, 0.07)
## The steel band over the door, and the canopy on top of it.
const FASCIA := Vector2(2.75, 3.6)

@export var frontage_height := Megablock.CEILING

var _iron: Material
var _planks: Material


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
	_iron = FurnitureKit.black_iron()
	_planks = BoozerKit.wood(Color(0.34, 0.31, 0.33), 0.6)
	_build_structure()
	_build_cladding()
	_build_doorway()
	_build_signs()
	_build_street()
	var door := AreaDoor.new()
	door.name = "BoozerDoor"
	door.label = "Enter the Baseline Boozer"
	door.target = BaselineBoozer.AREA
	door.position = Vector3(0.0, 0.0, 0.1)
	door.size = Vector3(1.7, 2.4, 1.4)
	add_child(door)
	# The noise of the place through the door.
	BoozerKit.sound(self, "pub_murmur", Vector3(0.0, 1.6, 0.6), -9.0, true, 13.0)


## Concrete above and round the front, the dividing wall and the back.
func _build_structure() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.old_concrete()
	var h := frontage_height
	batch.box_at(concrete, Vector3(WIDTH, h - FASCIA.y, FRONT_WALL), Vector3(0.0, (h + FASCIA.y) / 2.0, FRONT_WALL / 2.0))
	for side: float in [-1.0, 1.0]:
		var width := WIDTH / 2.0 - DOOR.y
		batch.box_at(concrete, Vector3(width, FASCIA.y, FRONT_WALL), Vector3(side * (DOOR.y + width / 2.0), FASCIA.y / 2.0, FRONT_WALL / 2.0 + 0.02))
	batch.box_at(concrete, Vector3(DOOR.y * 2.0, FASCIA.y - DOOR_HEIGHT, FRONT_WALL), Vector3(0.0, (FASCIA.y + DOOR_HEIGHT) / 2.0, FRONT_WALL / 2.0 + 0.02))
	batch.box_at(concrete, Vector3(SIDE_WALL, h, DEPTH - FRONT_WALL), Vector3(-WIDTH / 2.0 + SIDE_WALL / 2.0, h / 2.0, (DEPTH + FRONT_WALL) / 2.0))
	batch.box_at(concrete, Vector3(WIDTH, h, BACK_WALL), Vector3(0.0, h / 2.0, DEPTH + BACK_WALL / 2.0))
	# Rooms over the bar: one lit red.
	BoozerKit.lattice(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(1.6, 7.4, -0.01)), Vector2(1.5, 1.2), Color(0.5, 0.05, 0.05), _iron, 31)
	batch.build(self, "Structure")


## Sheet steel at the foot, charred planks between steel posts, and the screens.
func _build_cladding() -> void:
	var batch := MeshBatch.new()
	var rust := MegablockKit.rusted_metal()
	var steel := MegablockKit.metal_panel(Color(0.2, 0.2, 0.23))
	var face := Basis(Vector3.UP, PI)
	for side: float in [-1.0, 1.0]:
		var from := DOOR.y + 0.14
		var width := WIDTH / 2.0 - from
		var mid := side * (from + width / 2.0)
		batch.box_at(steel, Vector3(width, 0.8, 0.1), Vector3(mid, 0.4, -0.04))
		# Corrugated: a rib every 12 cm.
		var ribs := int(width / 0.12)
		for i in ribs:
			batch.box_at(rust, Vector3(0.05, 0.76, 0.035), Vector3(side * (from + (i + 0.5) * width / ribs), 0.4, -0.1), false)
		batch.box_at(_planks, Vector3(width, FASCIA.x - 0.8, 0.08), Vector3(mid, (FASCIA.x + 0.8) / 2.0, -0.03))
		batch.bevel_box(_iron, Vector3(width, 0.07, 0.24), Transform3D(Basis.IDENTITY, Vector3(mid, 0.82, -0.1)), 0.012, false)
	for i in SCREENS.size():
		var screen := SCREENS[i]
		var size := Vector2(screen.y - screen.x, SCREEN_Y.y - SCREEN_Y.x)
		BoozerKit.lattice(batch, Transform3D(face, Vector3((screen.x + screen.y) / 2.0, (SCREEN_Y.x + SCREEN_Y.y) / 2.0, -0.085)), size, SCREEN_LIGHT, _iron, 40 + i)
	for x: float in [-3.86, -1.08, 1.08, 3.86]:
		batch.bevel_box(steel, Vector3(0.24, FASCIA.x, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, FASCIA.x / 2.0, -0.1)), 0.015, false)
		batch.box_at(MegablockKit.flat(Color(0.42, 0.04, 0.035), 0.6), Vector3(0.25, 0.5, 0.31), Vector3(x, 1.55, -0.1), false)
	# The band, and a sheet-steel canopy sloping out over the pavement.
	batch.bevel_box(steel, Vector3(WIDTH - 0.06, FASCIA.y - FASCIA.x, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, (FASCIA.x + FASCIA.y) / 2.0, -0.1)), 0.015, false)
	var slope := Basis(Vector3.RIGHT, 0.24)
	batch.box(rust, Vector3(WIDTH, 0.05, 1.2), Transform3D(slope, Vector3(0.0, FASCIA.y + 0.2, -0.55)), false)
	for i in 40:
		batch.box(rust, Vector3(0.06, 0.03, 1.2), Transform3D(slope, Vector3(-3.9 + i * 0.2, FASCIA.y + 0.235, -0.55)), false)
	for y: float in [FASCIA.x + 0.05, FASCIA.y - 0.06]:
		batch.box_at(MegablockKit.glow(BoozerKit.RED, 0.8), Vector3(WIDTH - 0.4, 0.02, 0.02), Vector3(0.0, y, -0.26), false)
	batch.build(self, "Cladding")


## The recess: a sliding lattice door, the curtain hung across the opening.
func _build_doorway() -> void:
	var batch := MeshBatch.new()
	var face := Basis(Vector3.UP, PI)
	for side: float in [-1.0, 1.0]:
		batch.box_at(_planks, Vector3(0.1, DOOR_HEIGHT, RECESS), Vector3(side * (DOOR.y + 0.03), DOOR_HEIGHT / 2.0, RECESS / 2.0), false)
		# One leaf slides behind the other.
		var x := side * DOOR.y / 2.0
		var z := RECESS - (0.05 if side > 0.0 else 0.0)
		batch.box_at(_iron, Vector3(DOOR.y + 0.03, DOOR_HEIGHT, 0.04), Vector3(x, DOOR_HEIGHT / 2.0, z + 0.03))
		BoozerKit.lattice(batch, Transform3D(face, Vector3(x, 1.35, z)), Vector2(DOOR.y - 0.1, 1.75), SCREEN_LIGHT * 0.9, _iron, 50 + int(side))
		batch.box_at(BoozerKit.brass(), Vector3(0.03, 0.26, 0.03), Vector3(side * 0.72, 1.1, z - 0.06), false)
	batch.box_at(_iron, Vector3(DOOR.y * 2.0, 0.08, RECESS), Vector3(0.0, DOOR_HEIGHT, RECESS / 2.0), false)
	BoozerKit.noren(self, batch, Transform3D(face, Vector3(0.0, DOOR_HEIGHT - 0.04, -0.06)), Vector2(1.62, 0.72), "酒処零", Color(0.42, 0.03, 0.03), Color(0.92, 0.84, 0.7))
	batch.box_at(FurnitureKit.steel(), Vector3(DOOR.y * 2.0, 0.015, 0.9), Vector3(0.0, 0.008, 0.2), false)
	batch.build(self, "Doorway")


func _build_signs() -> void:
	# The name along the band, in both alphabets.
	BoozerKit.neon(self, "THE BASELINE BOOZER", Vector3(-0.75, 3.18, -0.27), 180.0, 0.36, BoozerKit.MAGENTA)
	BoozerKit.neon(self, "営業中", Vector3(3.05, 3.18, -0.27), 180.0, 0.3, BoozerKit.TEAL)
	# The mark: a zero, and the line every level's measured from.
	var mark := MeshBatch.new()
	var tube := MegablockKit.glow(BoozerKit.RED, 0.9)
	var at := Vector3(-0.2, 5.55, -0.16)
	var steps := 40
	for ring: float in [1.0, 0.9]:
		for i in steps:
			var a := TAU * i / steps
			var b := TAU * (i + 1) / steps
			mark.rod(tube, 0.022, at + Vector3(cos(a), sin(a), 0.0) * ring, at + Vector3(cos(b), sin(b), 0.0) * ring)
	mark.rod(MegablockKit.glow(BoozerKit.TEAL, 0.9), 0.025, at + Vector3(-1.75, -0.62, -0.05), at + Vector3(1.75, -0.62, -0.05), true)
	for x: float in [-0.7, 0.7]:
		mark.box_at(_iron, Vector3(0.05, 2.3, 0.05), at + Vector3(x, 0.0, 0.08), false)
	mark.cylinder(_iron, 0.84, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.0, 0.03)), true, false, 40)
	# The tall box sign, square on to people coming along the concourse.
	var box := Vector3(3.35, 5.75, -0.75)
	mark.bevel_box(_iron, Vector3(0.24, 3.7, 0.94), Transform3D(Basis.IDENTITY, box), 0.02, false)
	for y: float in [-1.3, 1.3]:
		mark.rod(_iron, 0.03, box + Vector3(0.0, y, 0.0), box + Vector3(0.0, y, 0.8))
	for side: float in [-1.0, 1.0]:
		var out := Basis(Vector3.UP, side * PI / 2.0)
		mark.quad(MegablockKit.window_glow(), Vector2(0.82, 3.56), Transform3D(out, box + Vector3(side * 0.122, 0.0, 0.0)), Color(0.62, 0.035, 0.03))
		BoozerKit.lettering(self, "基準線酒場", box + Vector3(side * 0.13, 0.0, 0.0), side * 90.0, 0.62, Color(1.0, 0.9, 0.76), false, true)
	mark.build(self, "Signs", false)
	BoozerKit.neon(self, "零", at + Vector3(0.0, 0.08, -0.03), 180.0, 0.95, BoozerKit.RED)
	for i in 6:
		var x := -3.45 + i * 0.52 if i < 3 else 1.5 + (i - 3) * 0.52
		BoozerKit.lantern(self, Vector3(x, FASCIA.x + 0.12, -0.72), 0.52, BoozerKit.LANTERN, ["酒", "場", "零", "生", "酒", "肴"][i], 180.0)
	var lights: Array[Array] = [[Vector3(0.0, 2.3, -1.3), BoozerKit.LANTERN, 2.0, 5.5, PracticalLight.Kind.STEADY], [Vector3(1.2, 5.2, -1.6), BoozerKit.RED, 2.2, 6.5, PracticalLight.Kind.NEON]]
	for spec in lights:
		var light := OmniLight3D.new()
		light.position = spec[0]
		light.light_color = spec[1]
		light.light_energy = spec[2]
		light.omni_range = spec[3]
		add_child(PracticalLight.make(light, spec[4]))


## What's in front of it: a drinks machine, the board, crates, pipes and cables.
func _build_street() -> void:
	var batch := MeshBatch.new()
	# The machine, up against the last post.
	var at := Vector3(3.3, 0.0, -0.52)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.5, 0.06, 0.05)), Vector3(0.92, 1.9, 0.66), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.97, 0.0)), 0.03)
	var front := Transform3D(Basis(Vector3.UP, PI), at + Vector3(0.0, 0.0, -0.335))
	batch.quad(MegablockKit.window_glow(), Vector2(0.8, 0.92), front * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.35, 0.0)), Color(0.35, 0.62, 0.62))
	var cans: Array[Color] = [Color(0.7, 0.06, 0.05), Color(0.08, 0.3, 0.5), Color(0.8, 0.7, 0.5), Color(0.1, 0.4, 0.2), Color(0.08, 0.07, 0.08)]
	for row in 3:
		batch.box(_iron, Vector3(0.8, 0.02, 0.05), front * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.93 + row * 0.3, 0.02)), false)
		for i in 6:
			if (row * 6 + i) % 7 == 5:
				continue  # Sold out, since some time ago.
			batch.cylinder(MegablockKit.flat(cans[(row * 2 + i) % cans.size()], 0.4), 0.042, 0.17, front * Transform3D(Basis.IDENTITY, Vector3(-0.32 + i * 0.128, 1.03 + row * 0.3, 0.045)), true, false, 10)
	batch.box(_iron, Vector3(0.6, 0.2, 0.03), front * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.32, 0.005)), false)
	batch.box(MegablockKit.glow(BoozerKit.TEAL, 1.5), Vector3(0.12, 0.04, 0.02), front * Transform3D(Basis.IDENTITY, Vector3(0.28, 0.72, 0.01)), false)
	for i in 4:
		batch.rod(_iron, 0.014, Vector3(-3.9 + i * 0.07, FASCIA.y + 0.1, -0.05 - i * 0.02), Vector3(-3.3 + i * 0.4, frontage_height, -0.05 - i * 0.02))
	batch.rod(MegablockKit.rusted_metal(), 0.07, Vector3(-3.75, FASCIA.y, -0.1), Vector3(-3.75, frontage_height, -0.1))
	batch.build(self, "Street", false)
	BoozerKit.lettering(self, "冷たい", at + Vector3(0.0, 0.6, -0.345), 180.0, 0.15, Color(0.92, 0.88, 0.8))
	BoozerKit.chalkboard(self, Vector3(1.85, 0.0, -1.35), 196.0, "DRAFT    2\nSAKE     3\nSHOCHU   4\nNO CREDIT\nNO BLADES", "本日")
	GrimeKit.crate(self, Vector3(-2.9, 0.0, -0.62), 8.0, "plastic")
	GrimeKit.crate(self, Vector3(-2.35, 0.0, -0.66), -5.0, "plastic")
	GrimeKit.aircon_unit(self, Vector3(-2.4, 4.6, -0.3), 180.0)
	GrimeKit.vent(self, Vector3(-2.4, 6.6, -0.05), 180.0, true, 0.8)

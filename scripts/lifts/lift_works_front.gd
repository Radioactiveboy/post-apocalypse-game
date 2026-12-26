class_name LiftWorksFront
extends Node3D
## The lift works from the north concourse, a double unit past the alley from
## the lift lobby: a machine-green front of ribbed steel with a rope wheel as
## tall as two people behind a round window, 昇降機 painted down the side, and
## a board of forty-eight floor lamps over the door that's been dark for
## years. The door is a loading door (AreaDoor) into LiftWorks.
##
## What's been mended inside shows out here: the lamps light once there's
## power, and the wheel turns once Lift 2 runs (refresh()).
##
## Built like the other units: the node on the front line, centred, the
## concourse toward -Z, the unit running back to +Z.

const SIDE := 2
const SLOTS: Array[int] = [6, 7]
const WIDTH := Shop.WIDTH * 2.0
const HALF := WIDTH / 2.0
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const DOOR_HALF := 1.1
const DOOR_HEIGHT := 2.5
const RECESS := 0.75
## The steel stands this far out from the shop row's wall, up to here.
const OUT := 0.2
const CLAD_TOP := 9.3
## The round window: its middle and the wheel's radius.
const WHEEL := Vector3(0.0, 6.35, 0.1)
const WHEEL_RADIUS := 1.72
const FLOORS := 48
const TURN := 0.55

@export var frontage_height := Megablock.CEILING

var _wheel: Node3D
var _glow: OmniLight3D
var _lamps: StandardMaterial3D
var _here: StandardMaterial3D
var _status: StandardMaterial3D
var _running := false


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot in SLOTS


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOTS[0] + 1.0)


## True for a spot on the shop row's wall or doorstep that has to be left
## clear of rubbish and graffiti.
static func covers(side: int, x: float, margin := 0.6) -> bool:
	return side == SIDE and absf(x - center_x()) < HALF + margin


## Where leaving puts the player: on the concourse outside, back to the door
## (world space).
static func outside() -> Transform3D:
	var frame := Megablock.side_frame(SIDE)
	return Transform3D(Basis.looking_at(frame.basis * Vector3(0.0, 0.0, -1.0)), frame * Vector3(center_x(), 0.1, Megablock.SHOP_FRONT - 1.7))


func _ready() -> void:
	_lamps = LiftKit.bulb(LiftKit.LAMP, false, 2.2)
	_here = LiftKit.bulb(LiftKit.RED, true, 2.6)
	_status = LiftKit.bulb(LiftKit.RED, true, 3.0)
	_build_structure()
	_build_cladding()
	_build_wheel()
	_build_door()
	_build_signs()
	_build_street()
	var door := AreaDoor.new()
	door.name = "LiftWorksDoor"
	door.label = "Enter the lift works"
	door.target = LiftWorks.AREA
	door.position = Vector3(0.0, 0.0, 0.1)
	door.size = Vector3(2.2, 2.4, 1.5)
	add_child(door)
	# Where people come to ask (NpcErrands "ask_lifts").
	Townsfolk.add_spot(self, "lift_notice", Vector3(2.3, 0.0, -1.0), Vector3(2.3, 1.6, 0.5))
	refresh()
	visibility_changed.connect(refresh)


## Puts the lamps and the wheel as things stand inside. The block's shown
## again each time the player comes back out to it.
func refresh() -> void:
	if _wheel == null:
		return
	var power := DialogueState.has_flag("lift_power")
	_running = DialogueState.has_flag("lift_running")
	LiftKit.light_bulb(_lamps, power)
	_status.set_meta("color", LiftKit.JADE if _running else LiftKit.RED)
	_status.emission = LiftKit.JADE if _running else LiftKit.RED
	LiftKit.light_bulb(_status, true)
	_glow.light_energy = 3.4 if power else 1.3
	_glow.light_color = LiftKit.LAMP if power else Color(1.0, 0.36, 0.16)


func _process(delta: float) -> void:
	if _running and is_visible_in_tree():
		_wheel.rotation.z += TURN * delta


## Concrete above and round the front, the dividing walls and the back.
func _build_structure() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var h := frontage_height
	for s: float in [-1.0, 1.0]:
		var wide := HALF - WHEEL_RADIUS - 0.2
		batch.box_at(concrete, Vector3(wide, h, FRONT_WALL), Vector3(s * (HALF - wide / 2.0), h / 2.0, FRONT_WALL / 2.0))
		var jamb := WHEEL_RADIUS + 0.2 - DOOR_HALF
		batch.box_at(concrete, Vector3(jamb, DOOR_HEIGHT, FRONT_WALL), Vector3(s * (DOOR_HALF + jamb / 2.0), DOOR_HEIGHT / 2.0, FRONT_WALL / 2.0))
	var middle := (WHEEL_RADIUS + 0.2) * 2.0
	var under := WHEEL.y - WHEEL_RADIUS - 0.2
	batch.box_at(concrete, Vector3(middle, under - DOOR_HEIGHT, FRONT_WALL), Vector3(0.0, (under + DOOR_HEIGHT) / 2.0, FRONT_WALL / 2.0))
	var over := WHEEL.y + WHEEL_RADIUS + 0.2
	batch.box_at(concrete, Vector3(middle, h - over, FRONT_WALL), Vector3(0.0, (h + over) / 2.0, FRONT_WALL / 2.0))
	batch.box_at(concrete, Vector3(SIDE_WALL, h, DEPTH - FRONT_WALL), Vector3(-HALF + SIDE_WALL / 2.0, h / 2.0, (DEPTH + FRONT_WALL) / 2.0))
	batch.box_at(concrete, Vector3(WIDTH, h, BACK_WALL), Vector3(0.0, h / 2.0, DEPTH + BACK_WALL / 2.0))
	batch.build(self, "Structure")


## Green steel, ribbed like a machine's casing, over cream tiles to waist height.
func _build_cladding() -> void:
	var green := LiftKit.green()
	var cream := LiftKit.cream()
	var dark := LiftKit.dark()
	var tiles := BoozerKit.tiles(Color(0.5, 0.47, 0.36), 0.35)
	for s: float in [-1.0, 1.0]:
		var batch := MeshBatch.new()
		var from := 2.35
		var wide := HALF - from
		var mid := s * (from + wide / 2.0)
		batch.box_at(tiles, Vector3(wide, 1.05, OUT), Vector3(mid, 0.525, -OUT / 2.0))
		batch.bevel_box(dark, Vector3(wide, 0.09, OUT + 0.1), Transform3D(Basis.IDENTITY, Vector3(mid, 1.09, -OUT / 2.0 - 0.02)), 0.015, false)
		batch.box_at(green, Vector3(wide, CLAD_TOP - 1.1, OUT * 0.6), Vector3(mid, (CLAD_TOP + 1.1) / 2.0, -OUT * 0.3), false)
		# Ribs, each a rolled section with rivets where the bands cross.
		for i in int(wide / 0.94) + 1:
			var x := s * (from + 0.06 + i * 0.93)
			batch.bevel_box(green, Vector3(0.13, CLAD_TOP - 1.1, OUT), Transform3D(Basis.IDENTITY, Vector3(x, (CLAD_TOP + 1.1) / 2.0, -OUT * 0.6)), 0.025, false)
		for y: float in [3.62, 6.35, 9.1]:
			batch.bevel_box(cream if y < 4.0 else green, Vector3(wide, 0.24, OUT + 0.12), Transform3D(Basis.IDENTITY, Vector3(mid, y, -OUT * 0.6)), 0.03, false)
			for i in int(wide / 0.31):
				batch.cylinder(dark, 0.026, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * (from + 0.2 + i * 0.31), y, -OUT * 0.6 - 0.17)), true, false, 6)
		batch.build(self, "Cladding%s" % ("A" if s < 0.0 else "B"))
	_build_window(3.9)
	_build_intake(-5.4)


## Tall steel-framed panes to one side, too dirty to see through, some boarded.
func _build_window(x: float) -> void:
	var batch := MeshBatch.new()
	var dark := LiftKit.dark()
	var glow := MegablockKit.window_glow()
	const COLUMNS := 4
	const ROWS := 5
	var size := Vector2(2.2, 2.2)
	var corner := Vector3(x + size.x / 2.0, 1.25, -OUT - 0.02)
	batch.bevel_box(LiftKit.cream(), Vector3(size.x + 0.24, size.y + 0.24, 0.1), Transform3D(Basis.IDENTITY, Vector3(x, 1.25 + size.y / 2.0, -OUT)), 0.02, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	for row in ROWS:
		for column in COLUMNS:
			var cell := Vector2(size.x / COLUMNS, size.y / ROWS)
			var at := corner + Vector3(-(column + 0.5) * cell.x, (row + 0.5) * cell.y, -0.04)
			if rng.randf() < 0.2:
				batch.box(MegablockKit.rusted_metal(), Vector3(cell.x, cell.y, 0.02), Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), at), false)
				continue
			var warm := Color(0.62, 0.36, 0.13) * rng.randf_range(0.3, 0.75)
			batch.quad(glow, cell, Transform3D(Basis(Vector3.UP, PI), at), warm)
	for column in COLUMNS + 1:
		batch.box_at(dark, Vector3(0.035, size.y, 0.05), corner + Vector3(-column * size.x / COLUMNS, size.y / 2.0, -0.055), false)
	for row in ROWS + 1:
		batch.box_at(dark, Vector3(size.x, 0.035, 0.05), corner + Vector3(-size.x / 2.0, row * size.y / ROWS, -0.055), false)
	batch.build(self, "Panes", false)


## The other side: an air intake with a fan as big as a door, behind bars.
func _build_intake(x: float) -> void:
	var batch := MeshBatch.new()
	var dark := LiftKit.dark()
	var at := Vector3(x, 2.35, -OUT)
	var facing := Basis(Vector3.RIGHT, PI / 2.0)
	batch.bevel_box(LiftKit.cream(), Vector3(2.3, 2.3, 0.14), Transform3D(Basis.IDENTITY, at), 0.03, false)
	batch.cylinder(LiftKit.void_black(), 0.98, 0.02, Transform3D(facing, at + Vector3(0.0, 0.0, -0.08)), true, false, 32)
	for ring: float in [0.98, 0.7, 0.42]:
		for i in 32:
			var a := TAU * i / 32.0
			var b := TAU * (i + 1) / 32.0
			batch.rod(dark, 0.018 if ring < 0.9 else 0.045, at + Vector3(cos(a) * ring, sin(a) * ring, -0.2), at + Vector3(cos(b) * ring, sin(b) * ring, -0.2))
	for i in 6:
		var way := Vector3(cos(PI * i / 6.0), sin(PI * i / 6.0), 0.0) * 0.98
		batch.rod(dark, 0.016, at - way + Vector3(0.0, 0.0, -0.2), at + way + Vector3(0.0, 0.0, -0.2))
	for i in 5:
		var turn := Basis(Vector3.BACK, TAU * i / 5.0) * Basis(Vector3.UP, 0.5)
		batch.bevel_box(FurnitureKit.steel(), Vector3(0.36, 0.78, 0.03), Transform3D(turn, at + Vector3(0.0, 0.0, -0.13) + Basis(Vector3.BACK, TAU * i / 5.0) * Vector3(0.0, 0.5, 0.0)), 0.01, false)
	batch.cylinder(LiftKit.vermilion(), 0.16, 0.16, Transform3D(facing, at + Vector3(0.0, 0.0, -0.17)), true, false, 18)
	batch.build(self, "Intake", false)


## The round window, and the rope wheel behind it with its ropes running up
## into the block and down into the floor.
func _build_wheel() -> void:
	var batch := MeshBatch.new()
	var iron := MegablockKit.rusted_metal()
	var dark := LiftKit.dark()
	var green := LiftKit.green()
	const STEPS := 40
	var out := WHEEL_RADIUS + 0.62
	# A square of steel with a round hole, then the ring that finishes it.
	for i in STEPS:
		var a := TAU * i / STEPS
		var b := TAU * (i + 1) / STEPS
		var inner_a := Vector3(cos(a), sin(a), 0.0) * (WHEEL_RADIUS + 0.12)
		var inner_b := Vector3(cos(b), sin(b), 0.0) * (WHEEL_RADIUS + 0.12)
		var edge := func(angle: float) -> Vector3:
			return Vector3(cos(angle), sin(angle), 0.0) * out / maxf(absf(cos(angle)), absf(sin(angle)))
		var face := Transform3D(Basis.IDENTITY, Vector3(WHEEL.x, WHEEL.y, -OUT * 0.8))
		batch.triangle(green, inner_a, edge.call(b), edge.call(a), face)
		batch.triangle(green, inner_a, inner_b, edge.call(b), face)
		var ring := Vector3(WHEEL.x, WHEEL.y, -OUT)
		batch.rod(LiftKit.brass(), 0.1, ring + inner_a, ring + inner_b)
		if i % 4 == 0:
			batch.cylinder(dark, 0.05, 0.07, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), ring + Vector3(cos(a), sin(a), 0.0) * (WHEEL_RADIUS + 0.38)), true, false, 8)
	batch.box_at(green, Vector3(4.7, CLAD_TOP - WHEEL.y - out + 0.02, OUT * 0.8), Vector3(0.0, (CLAD_TOP + WHEEL.y + out) / 2.0, -OUT * 0.4), false)
	batch.box_at(LiftKit.void_black(), Vector3(out * 2.0, out * 2.0, 0.05), Vector3(WHEEL.x, WHEEL.y, 1.4), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(dark, Vector3(0.05, out * 2.0, 1.4), Vector3(s * (WHEEL_RADIUS + 0.2), WHEEL.y, 0.75), false)
		for k in 3:
			var x := s * (WHEEL_RADIUS - 0.1)
			var z := WHEEL.z + 0.52 + k * 0.09
			batch.rod(LiftKit.rope(), 0.022, Vector3(x, WHEEL.y - out if s < 0.0 else WHEEL.y, z), Vector3(x, WHEEL.y if s < 0.0 else WHEEL.y - out, z))
	# The bearing it hangs on.
	batch.bevel_box(dark, Vector3(0.6, 0.5, 0.3), Transform3D(Basis.IDENTITY, WHEEL + Vector3(0.0, 0.0, 1.05)), 0.05, false)
	batch.bevel_box(iron, Vector3(0.34, out, 0.24), Transform3D(Basis.IDENTITY, WHEEL + Vector3(0.0, -out / 2.0, 1.05)), 0.03, false)
	batch.build(self, "RoundWindow", false)
	_wheel = Node3D.new()
	_wheel.name = "Wheel"
	_wheel.position = WHEEL + Vector3(0.0, 0.0, 0.6)
	add_child(_wheel)
	sheave(_wheel, WHEEL_RADIUS - 0.08, 0.34)
	_glow = OmniLight3D.new()
	_glow.name = "WheelLight"
	_glow.omni_range = 5.5
	_glow.position = WHEEL + Vector3(0.0, -0.4, -0.5)
	add_child(_glow)
	# From the lamps over the name, so the front can be read from across the way.
	var wash := OmniLight3D.new()
	wash.light_color = Color(1.0, 0.8, 0.55)
	wash.light_energy = 4.0
	wash.omni_range = 8.0
	wash.position = Vector3(1.2, 4.6, -3.2)
	add_child(wash)


## A spoked rope wheel in the XY plane of `parent`, `wide` along Z.
static func sheave(parent: Node3D, radius: float, wide: float) -> void:
	var batch := MeshBatch.new()
	var iron := FurnitureKit.paint(Color(0.42, 0.2, 0.12))
	var facing := Basis(Vector3.RIGHT, PI / 2.0)
	const STEPS := 36
	for i in STEPS:
		var a := TAU * (i + 0.5) / STEPS
		var way := Vector3(cos(a), sin(a), 0.0)
		var turn := Basis(Vector3.BACK, a)
		var length := TAU * radius / STEPS + 0.02
		batch.box(iron, Vector3(0.1, length, wide), Transform3D(turn, way * (radius - 0.14)), false)
		for s: float in [-1.0, 1.0]:
			batch.box(iron, Vector3(0.14, length, 0.05), Transform3D(turn, way * (radius - 0.07) + Vector3(0.0, 0.0, s * wide / 2.0)), false)
	for i in 6:
		var a := TAU * i / 6.0
		var way := Vector3(cos(a), sin(a), 0.0)
		batch.bevel_box(iron, Vector3(radius - 0.2, 0.17, 0.1), Transform3D(Basis(Vector3.BACK, a), way * radius / 2.0), 0.03, false)
	batch.cylinder(iron, 0.3, wide * 0.9, Transform3D(facing, Vector3.ZERO), true, false, 24)
	batch.cylinder(LiftKit.brass(), 0.15, wide * 1.1, Transform3D(facing, Vector3.ZERO), true, false, 18)
	batch.build(parent, "Sheave", false)


## A pair of steel doors with wired glass, set back under the board.
func _build_door() -> void:
	var batch := MeshBatch.new()
	var dark := LiftKit.dark()
	var green := LiftKit.green()
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(LiftKit.cream(), Vector3(1.2, 3.72, OUT + 0.1), Transform3D(Basis.IDENTITY, Vector3(s * 1.72, 1.86, -OUT / 2.0)), 0.03)
		batch.box_at(dark, Vector3(0.08, DOOR_HEIGHT, RECESS), Vector3(s * (DOOR_HALF + 0.02), DOOR_HEIGHT / 2.0, RECESS / 2.0), false)
		var x := s * DOOR_HALF / 2.0
		batch.bevel_box(green, Vector3(DOOR_HALF - 0.02, DOOR_HEIGHT, 0.07), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, RECESS)), 0.015)
		batch.bevel_box(LiftKit.brass(), Vector3(0.86, 0.34, 0.02), Transform3D(Basis.IDENTITY, Vector3(x, 0.24, RECESS - 0.045)), 0.008, false)
		batch.quad(MegablockKit.window_glow(), Vector2(0.62, 0.9), Transform3D(Basis(Vector3.UP, PI), Vector3(x, 1.72, RECESS - 0.045)), Color(0.5, 0.3, 0.12))
		for i in 5:
			batch.rod(dark, 0.006, Vector3(x - 0.24 + i * 0.12, 1.27, RECESS - 0.06), Vector3(x - 0.24 + i * 0.12, 2.17, RECESS - 0.06))
			batch.rod(dark, 0.006, Vector3(x - 0.31, 1.36 + i * 0.18, RECESS - 0.06), Vector3(x + 0.31, 1.36 + i * 0.18, RECESS - 0.06))
		batch.rod(LiftKit.brass(), 0.018, Vector3(s * 0.12, 0.85, RECESS - 0.1), Vector3(s * 0.12, 1.4, RECESS - 0.1), true)
	batch.box_at(dark, Vector3(DOOR_HALF * 2.0 + 0.2, 0.08, RECESS), Vector3(0.0, DOOR_HEIGHT + 0.02, RECESS / 2.0), false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(DOOR_HALF * 2.0, 0.015, 0.3), Vector3(0.0, 0.01, -0.1), false)
	# The floor board: forty-eight lamps, ground on the left as you read it.
	batch.bevel_box(dark, Vector3(4.6, 0.98, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.06, -OUT - 0.08)), 0.04, false)
	batch.bevel_box(LiftKit.brass(), Vector3(4.66, 0.05, 0.34), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.57, -OUT - 0.08)), 0.012, false)
	batch.bevel_box(LiftKit.brass(), Vector3(4.66, 0.05, 0.34), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.56, -OUT - 0.08)), 0.012, false)
	var facing := Basis(Vector3.RIGHT, PI / 2.0)
	for i in FLOORS:
		var at := Vector3(2.02 - (i % 24) * 0.176, 2.92 if i < 24 else 2.74, -OUT - 0.24)
		batch.cylinder(LiftKit.brass(), 0.055, 0.02, Transform3D(facing, at), true, false, 12)
		batch.cylinder(_here if i == 6 else _lamps, 0.04, 0.03, Transform3D(facing, at + Vector3(0.0, 0.0, -0.01)), true, false, 10)
	batch.cylinder(_status, 0.07, 0.05, Transform3D(facing, Vector3(-1.98, 3.26, -OUT - 0.25)), true, false, 16)
	batch.build(self, "Door")
	LiftKit.lettering(self, "昇降機運転室", Vector3(0.35, 3.29, -OUT - 0.24), 180.0, 0.34, LiftKit.CREAM, false, false, true)
	# Paper, taped up in the years since: "under adjustment".
	_paper(Vector3(0.56, 1.42, RECESS - 0.075), -4.0, "調整中", "OUT OF ORDER\nBEING SEEN TO", Vector2(0.44, 0.6))
	_paper(Vector3(-1.72, 1.7, -OUT - 0.06), 3.0, "階段を", "PLEASE USE\nTHE STAIRS", Vector2(0.5, 0.66))


func _paper(at: Vector3, tilt: float, kanji: String, english: String, size: Vector2) -> void:
	var sheet := Node3D.new()
	sheet.name = "Paper"
	sheet.position = at
	sheet.rotation_degrees = Vector3(0.0, 180.0, tilt)
	add_child(sheet)
	var batch := MeshBatch.new()
	batch.box_at(MegablockKit.flat(Color(0.7, 0.65, 0.5), 0.95), Vector3(size.x, size.y, 0.004), Vector3.ZERO, false)
	for x: float in [-0.4, 0.4]:
		batch.box_at(MegablockKit.flat(Color(0.55, 0.46, 0.22), 0.6), Vector3(0.08, 0.05, 0.002), Vector3(x * size.x, size.y * 0.47, 0.004), false)
	batch.build(sheet, "Sheet", false)
	LiftKit.lettering(sheet, kanji, Vector3(0.0, size.y * 0.16, 0.006), 0.0, size.x * 0.28, Color(0.55, 0.06, 0.03), false, true)
	var small := LiftKit.caption(sheet, english, Vector3(0.0, -size.y * 0.24, 0.006), 0.0, 0.05, LiftKit.INK)
	FurnitureKit.fit_label(small, Vector2(size.x * 0.82, size.y * 0.3))


func _build_signs() -> void:
	var batch := MeshBatch.new()
	var dark := LiftKit.dark()
	# The tall painted board, on the side you come to first from the lobby.
	var board := Vector3(6.3, 6.35, -OUT - 0.16)
	batch.bevel_box(dark, Vector3(1.75, 5.2, 0.12), Transform3D(Basis.IDENTITY, board), 0.03, false)
	batch.bevel_box(LiftKit.vermilion(), Vector3(1.6, 5.05, 0.06), Transform3D(Basis.IDENTITY, board + Vector3(0.0, 0.0, -0.06)), 0.02, false)
	for y: float in [-2.42, 2.42]:
		batch.box_at(LiftKit.brass(), Vector3(1.4, 0.04, 0.02), board + Vector3(0.0, y, -0.1), false)
	# Two lamps on swan necks over it.
	for x: float in [-0.45, 0.45]:
		var foot := board + Vector3(x, 2.75, 0.0)
		batch.rod(dark, 0.02, foot, foot + Vector3(0.0, 0.25, -0.3))
		batch.rod(dark, 0.02, foot + Vector3(0.0, 0.25, -0.3), foot + Vector3(0.0, 0.1, -0.7))
		batch.lathe(LiftKit.green(), PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.15, 0.06), Vector2(0.05, 0.13), Vector2(0.0, 0.14)]), Transform3D(Basis(Vector3.RIGHT, 0.35), foot + Vector3(0.0, 0.0, -0.72)), 16)
		batch.cylinder(MegablockKit.glow(LiftKit.LAMP, 3.0), 0.1, 0.02, Transform3D(Basis(Vector3.RIGHT, 0.35), foot + Vector3(0.0, 0.0, -0.72)), true, false, 14)
	# The English, on the other side.
	var english := Vector3(-4.95, 5.0, -OUT - 0.16)
	batch.bevel_box(dark, Vector3(3.9, 1.4, 0.1), Transform3D(Basis.IDENTITY, english), 0.03, false)
	batch.bevel_box(LiftKit.cream(), Vector3(3.76, 1.26, 0.05), Transform3D(Basis.IDENTITY, english + Vector3(0.0, 0.0, -0.05)), 0.015, false)
	batch.build(self, "Boards", false)
	LiftKit.lettering(self, "昇降機", board + Vector3(0.0, 0.1, -0.1), 180.0, 1.42, LiftKit.CREAM, true)
	LiftKit.caption(self, "LIFT CONTROL", english + Vector3(0.0, 0.24, -0.085), 180.0, 0.34, LiftKit.INK)
	LiftKit.caption(self, "AND MACHINE ROOMS", english + Vector3(0.0, -0.12, -0.085), 180.0, 0.22, LiftKit.INK)
	LiftKit.lettering(self, "関係者以外立入禁止", english + Vector3(0.0, -0.42, -0.085), 180.0, 0.17, LiftKit.VERMILION)
	var lights: Array = [
		[board + Vector3(0.0, 1.6, -1.5), LiftKit.LAMP, 2.6, 5.5, PracticalLight.Kind.STEADY],
		[Vector3(0.0, 2.35, -1.2), Color(1.0, 0.82, 0.55), 1.5, 5.0, PracticalLight.Kind.FLUORESCENT],
		[english + Vector3(-0.4, 0.6, -1.6), LiftKit.LAMP, 1.5, 5.0, PracticalLight.Kind.STEADY],
	]
	for spec: Array in lights:
		var light := OmniLight3D.new()
		light.position = spec[0]
		light.light_color = spec[1]
		light.light_energy = spec[2]
		light.omni_range = spec[3]
		add_child(PracticalLight.make(light, spec[4]))


## What's been left on the doorstep: an old rope reel, spare guide rails, a
## bench with somebody's plant on it, and cables going everywhere.
func _build_street() -> void:
	var batch := MeshBatch.new()
	var dark := LiftKit.dark()
	reel(self, Vector3(-4.1, 0.0, -0.95), 12.0, 0.62)
	for i in 4:
		batch.rod(MegablockKit.rusted_metal(), 0.045, Vector3(-7.3 + i * 0.13, 0.03, -0.62), Vector3(-7.1 + i * 0.1, 3.3 - i * 0.2, -0.28), true)
	for i in 5:
		batch.rod(dark, 0.016, Vector3(-3.0 - i * 0.07, 3.75, -OUT - 0.1), Vector3(-2.6 - i * 0.55, frontage_height, -0.1))
	batch.rod(MegablockKit.rusted_metal(), 0.09, Vector3(7.72, 0.0, -0.32), Vector3(7.72, frontage_height, -0.32))
	batch.build(self, "Street", false)
	FurnitureKit.bench(self, Vector3(3.9, 0.0, -0.75), 180.0, 1.9)
	GrimeKit.model(self, "plastic_crate_03", Vector3(5.5, 0.0, -0.7), 14.0)
	GrimeKit.vent(self, Vector3(-4.9, 7.7, -OUT - 0.05), 180.0, true, 1.1)
	MegablockKit.wall_decal(self, "rust_streak", Vector3(-3.0, 7.4, -OUT - 0.14), Vector2(0.9, 2.2), 180.0)
	MegablockKit.decal(self, "oil", Vector3(-1.9, 0.0, -1.5), Vector3(1.8, 0.0, 1.4), 25.0)
	MegablockKit.wall_decal(self, "leak", Vector3(5.9, 5.6, -OUT - 0.03), Vector2(1.2, 3.0), 180.0)
	MegablockKit.wall_decal(self, "rust_streak", Vector3(2.7, 3.6, -OUT - 0.03), Vector2(0.8, 1.9), 180.0)
	MegablockKit.decal(self, "dirt", Vector3(0.6, 0.0, -1.2), Vector3(3.4, 0.0, 1.8), 10.0)
	MegablockKit.litter(self, Vector3(3.6, 0.0, -1.2), 2.2, 20, 4801)
	MegablockKit.rubbish_pile(self, Vector3(6.6, 0.0, -0.9), 0.7, 4802)


## A drum of lift rope lying on its rims, `radius` across the rims.
static func reel(parent: Node3D, pos: Vector3, rot_y_deg: float, radius: float, wound := 0.8, solid := true) -> void:
	var batch := MeshBatch.new()
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)), pos + Vector3.UP * radius) * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)
	var wide := radius * 1.25
	var timber := BoozerKit.wood(Color(0.6, 0.55, 0.46), 0.9)
	for s: float in [-1.0, 1.0]:
		batch.cylinder(timber, radius, 0.08, frame * Transform3D(Basis.IDENTITY, Vector3(0.0, s * wide / 2.0, 0.0)), true, false, 24)
		batch.cylinder(LiftKit.dark(), radius * 0.2, 0.1, frame * Transform3D(Basis.IDENTITY, Vector3(0.0, s * wide / 2.0, 0.0)), true, false, 12)
	batch.cylinder(timber, radius * 0.4, wide, frame, false, false, 16)
	if wound > 0.0:
		var turns := int(wide / 0.055)
		for i in turns:
			var y := -wide / 2.0 + 0.06 + i * (wide - 0.12) / maxf(turns - 1, 1)
			batch.cylinder(LiftKit.rope(), radius * wound + (0.012 if i % 2 == 0 else 0.0), 0.05, frame * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), true, false, 20)
	if solid:
		batch.add_solid(Vector3(radius * 1.6, wide, radius * 1.6), frame)
	batch.build(parent, "Reel")

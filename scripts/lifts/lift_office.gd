class_name LiftOffice
extends Node3D
## The lift office: a shopfront built out from the side of the lift hall and a
## good deep room behind it, where you'd go about a lost pass or a stuck car.
## Two people, four windows, a steel door with a Digi-Lock (LiftOfficeDoor),
## and the whole block on the other side of it. The board on the back wall has
## been red since ten past four in the morning, three nights ago.
##
## The node sits on the floor at the glass, facing out over the hall (+Z), with
## +X toward the lifts. What the people in it do is LiftCommotion's.

## In the north side's frame: the wall it's let into, and how much of it. The
## alley behind is moved over to make the room (BackOfHouse.LIFT_ALLEY_SHIFT).
const WALL_X := 8.0
const FROM_Z := 32.6
const TO_Z := 40.4
const HEIGHT := 3.5
const PLACE := Vector3(7.3, 0.0, 36.5)
const WIDE := 7.8
## From the glass to the back wall, and how much of that's out in the hall.
const DEEP := 4.8
const BAY := 0.7
const SILL := 1.02
const GLASS_TOP := 2.5
const AMBER := Color(1.0, 0.62, 0.2)
const SIGNAL := Color(1.0, 0.24, 0.1)
## Where the clerk stands, and where the superintendent hides.
const CLERK := Vector3(0.25, 0.0, -0.85)
const HIDING := Vector3(3.2, 0.0, -4.05)
const DOOR_X := -2.95
## The tops of the shelves in the cabinet Mr Fell hides behind.
const LEDGER_SHELVES: Array[float] = [1.16, 1.5, 1.8]
## Panes, by their edges along the glass.
const PANES: Array[float] = [-1.78, -0.43, 0.92, 2.27, 3.6]
## Over each window: what you'd have queued at it for.
const WINDOWS: Array = [["遺失券", "LOST PASSES"], ["案内", "ENQUIRIES"], ["閉込", "ENTRAPMENTS"], ["苦情", "COMPLAINTS"]]
const TICKER := "NOW SERVING 0031   只今 0031 番   TICKETS ISSUED TO 4207   PLEASE HAVE YOUR GRIEVANCE READY   運行停止中   "
## Set by what you find in here (LiftLines.NOTES writes them up).
const LOG_FLAG := "lift_log"
const LINE_FLAG := "lift_line_heard"
const LOG_TEXT := "The night log, in Mr Fell's hand until it isn't.\n\n\"Car 3, goods up, by arrangement. Six crates, four men, masks on. Consignor's name scraped off. Asked. Was told it was paid for.\"\n\nThe next night there's one line, in somebody else's writing: \"04:10. All stop.\""
const LINE_TEXT := "You put the handset to your ear. The line's open. No tone, no voice. A long way off, in a big room, something metal turns over, slowly, and doesn't catch. Then four knocks, close to the mouthpiece."
const BOARD_TEXT := "Three cars, fourteen landings. Every lamp's red but one row. Floor 4 isn't red. Floor 4 isn't anything: it's as if somebody had taken it out of the building."

var door: LiftOfficeDoor


func _ready() -> void:
	_shell()
	_front()
	_windows()
	_canopy()
	_sign()
	_blade()
	_far_sign()
	_door()
	_board()
	_desk()
	_lost_property()
	_relays()
	_camp()
	_stuck_on()
	_lights()
	LiftKit.keep(self, 48.0)


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


static func _steel() -> StandardMaterial3D:
	return MegablockKit.metal_panel(Color(0.24, 0.25, 0.26))


## Lit letters in the face the block's shop signs use for English.
static func _english(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color) -> Label3D:
	var label := BoozerKit.text(parent, words, pos, rot_y_deg, 64, color, true, size / 64.0)
	label.font = MenuStyle.font(900, 2)
	return label


# --- The room --------------------------------------------------------------------

func _shell() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var dado := MegablockKit.metal_panel(Color(0.17, 0.23, 0.21))
	var upper := MegablockKit.metal_panel(Color(0.5, 0.43, 0.31))
	var half := WIDE / 2.0
	batch.box_at(BoozerKit.tiles(Color(0.3, 0.27, 0.24), 0.45), Vector3(WIDE - 0.14, 0.03, DEEP - 0.07), Vector3(0.0, 0.016, -DEEP / 2.0 + 0.02), false)
	batch.box_at(MegablockKit.metal_panel(Color(0.2, 0.2, 0.2)), Vector3(WIDE - 0.14, 0.06, DEEP - 0.07), Vector3(0.0, HEIGHT - 0.06, -DEEP / 2.0 + 0.02), false)
	# Iron to waist height, a red line, and cream that hasn't been cream for years.
	batch.box_at(dado, Vector3(WIDE, 1.2, 0.06), Vector3(0.0, 0.6, -DEEP + 0.03))
	batch.box_at(upper, Vector3(WIDE, HEIGHT - 1.2, 0.05), Vector3(0.0, 1.2 + (HEIGHT - 1.2) / 2.0, -DEEP + 0.025))
	batch.box_at(LiftKit.vermilion(), Vector3(WIDE - 0.14, 0.07, 0.03), Vector3(0.0, 1.22, -DEEP + 0.07), false)
	for s: float in [-1.0, 1.0]:
		var long := DEEP - 0.3
		batch.box_at(dado, Vector3(0.06, 1.2, long), Vector3(s * (half - 0.03), 0.6, -0.3 - long / 2.0 + 0.055))
		batch.box_at(upper, Vector3(0.05, HEIGHT - 1.2, long), Vector3(s * (half - 0.025), 1.2 + (HEIGHT - 1.2) / 2.0, -0.3 - long / 2.0 + 0.055))
		batch.box_at(LiftKit.vermilion(), Vector3(0.03, 0.07, long - 0.6), Vector3(s * (half - 0.07), 1.22, -0.55 - long / 2.0), false)
	# Beams, and pipes low enough to hit your head on.
	for k in 3:
		batch.bevel_box(iron, Vector3(WIDE - 0.16, 0.2, 0.14), _at(0.0, HEIGHT - 0.18, -1.1 - k * 1.5), 0.02, false)
	for k in 3:
		batch.rod(ServiceFittings.rusty(), 0.055 - 0.01 * k, Vector3(-half + 0.1, HEIGHT - 0.35, -4.3 - k * 0.14), Vector3(half - 0.1, HEIGHT - 0.35, -4.3 - k * 0.14))
	batch.build(self, "Shell")
	# The air came from Floor Four as well.
	GrimeKit.vent(self, Vector3(half - 0.07, 2.75, -1.5), -90.0, false, 0.7)


## Everything that stands between them and the public: piers, sill, steel, and
## the wall over the glass.
func _front() -> void:
	var batch := MeshBatch.new()
	var steel := _steel()
	var iron := LiftKit.dark()
	var half := WIDE / 2.0
	for s: float in [-1.0, 1.0]:
		# A riveted pier at each end, and the cheek of the bay behind it.
		batch.bevel_box(MegablockKit.rusted_metal(), Vector3(0.3, HEIGHT, 0.34), _at(s * (half - 0.12), HEIGHT / 2.0, 0.02), 0.03)
		batch.box_at(steel, Vector3(0.1, HEIGHT - 0.03, BAY - 0.1), Vector3(s * (half - 0.035), HEIGHT / 2.0, -BAY / 2.0 - 0.05))
		for k in 9:
			batch.cylinder(iron, 0.022, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * (half - 0.15), 0.3 + k * 0.36, 0.195)), true, false, 8)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.32, 0.5, 0.36), Vector3(s * (half - 0.15), 0.26, 0.02), false)
	# The post between the door and the glass, which the lock's on.
	var post := (PANES[0] + DOOR_X + 0.66) / 2.0
	var post_wide := PANES[0] - DOOR_X - 0.66
	batch.bevel_box(steel, Vector3(post_wide, HEIGHT - 0.04, 0.24), _at(post, HEIGHT / 2.0 - 0.02, 0.0), 0.02)
	# Above the door and the windows.
	batch.bevel_box(iron, Vector3(WIDE - 0.6, HEIGHT - 2.86, 0.2), _at(0.0, (HEIGHT + 2.86) / 2.0, 0.0), 0.02)
	batch.bevel_box(steel, Vector3(1.36, 0.56, 0.18), _at(DOOR_X, 2.6, 0.0), 0.02)
	# Under the glass: a sill to lean on, and ribbed iron that's been kicked.
	var left := PANES[0]
	var right := PANES[PANES.size() - 1]
	var mid := (left + right) / 2.0
	var long := right - left
	batch.bevel_box(steel, Vector3(long, SILL, 0.2), _at(mid, SILL / 2.0, 0.0), 0.02)
	for k in 19:
		batch.bevel_box(iron, Vector3(0.1, SILL - 0.34, 0.05), _at(lerpf(left + 0.12, right - 0.12, k / 18.0), SILL / 2.0 + 0.1, 0.11), 0.02, false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(long, 0.2, 0.03), Vector3(mid, 0.14, 0.11), false)
	batch.bevel_box(FurnitureKit.bright_metal(), Vector3(long, 0.05, 0.42), _at(mid, SILL + 0.02, 0.1), 0.015)
	# The clerk's own counter, inside.
	batch.bevel_box(BoozerKit.wood(Color(0.5, 0.36, 0.25)), Vector3(long - 0.1, 0.05, 0.42), _at(mid, SILL - 0.05, -0.3), 0.012)
	for k in 5:
		batch.box_at(iron, Vector3(0.05, 0.4, 0.3), Vector3(lerpf(left + 0.15, right - 0.15, k / 4.0), SILL - 0.26, -0.24), false)
	batch.add_solid(Vector3(long, GLASS_TOP - SILL + 0.3, 0.08), _at(mid, (SILL + GLASS_TOP + 0.3) / 2.0, 0.0))
	batch.build(self, "Front")


## Armoured glass in iron frames, with bars, a brass speaking plate and a slot
## under it, and a lit panel over each. They got the shutter on the last one
## half down.
func _windows() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var brass := LiftKit.brass()
	var left := PANES[0]
	var right := PANES[PANES.size() - 1]
	for x in PANES:
		batch.bevel_box(iron, Vector3(0.13, 2.86 - SILL, 0.18), _at(clampf(x, left + 0.065, right - 0.065), (SILL + 2.86) / 2.0, 0.01), 0.02, false)
	batch.bevel_box(iron, Vector3(right - left, 0.07, 0.16), _at((left + right) / 2.0, GLASS_TOP, 0.01), 0.02, false)
	for k in PANES.size() - 1:
		var x := (PANES[k] + PANES[k + 1]) / 2.0
		var wide := PANES[k + 1] - PANES[k] - 0.13
		for bar in 5:
			var at := x + (bar - 2) * wide / 5.0
			batch.rod(iron, 0.01, Vector3(at, SILL, 0.07), Vector3(at, GLASS_TOP, 0.07))
		batch.rod(iron, 0.012, Vector3(x - wide / 2.0, 2.08, 0.07), Vector3(x + wide / 2.0, 2.08, 0.07))
		# The speaking plate, low in the pane.
		batch.cylinder(brass, 0.13, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 1.3, 0.02)), true, false, 20)
		for a in 8:
			batch.cylinder(iron, 0.014, 0.054, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x + cos(a * TAU / 8.0) * 0.08, 1.3 + sin(a * TAU / 8.0) * 0.08, 0.02)), true, false, 8)
		batch.box_at(brass, Vector3(0.4, 0.05, 0.05), Vector3(x, SILL + 0.08, 0.03), false)
		# What it's the window for.
		batch.box_at(BoozerKit.lit_paper(AMBER if k != 3 else SIGNAL, 0.55), Vector3(wide - 0.06, 0.27, 0.02), Vector3(x, 2.68, 0.04), false)
		LiftKit.lettering(self, WINDOWS[k][0], Vector3(x - wide * 0.27, 2.68, 0.054), 0.0, minf(0.19, 0.44 / String(WINDOWS[k][0]).length()), LiftKit.INK, false, false, true)
		var small := _english(self, WINDOWS[k][1], Vector3(x + wide * 0.21, 2.68, 0.054), 0.0, 0.085, LiftKit.INK)
		FurnitureKit.fit_label(small, Vector2(wide * 0.46, 0.2))
	for k in 7:
		batch.bevel_box(MegablockKit.rusted_metal(), Vector3(1.2, 0.1, 0.03), _at((PANES[3] + PANES[4]) / 2.0, GLASS_TOP - 0.07 - k * 0.102, 0.105), 0.02, false)
	batch.build(self, "Windows")
	var glass := MeshBatch.new()
	glass.box_at(BoozerKit.clear_glass(), Vector3(right - left, GLASS_TOP - SILL, 0.02), Vector3((left + right) / 2.0, (SILL + GLASS_TOP) / 2.0, 0.0), false)
	glass.build(self, "Glass", false)
	_crack(Vector3(0.62, 1.95, 0.014), 5)
	_crack(Vector3(-0.9, 1.84, 0.014), 9)
	_crack(Vector3(1.9, 1.62, 0.014), 12)


## Where something's hit the glass.
func _crack(at: Vector3, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var batch := MeshBatch.new()
	var white := MegablockKit.flat(Color(0.75, 0.85, 0.82), 0.4)
	for k in 9:
		var a := k * TAU / 9.0 + rng.randf_range(-0.2, 0.2)
		var from := at
		for bit in 3:
			var to := from + Vector3(cos(a), sin(a), 0.0) * rng.randf_range(0.05, 0.12)
			batch.rod(white, 0.0016, from, to)
			from = to
			a += rng.randf_range(-0.5, 0.5)
	batch.build(self, "Crack", false)


# --- What's over it ---------------------------------------------------------------

## A tin awning on brackets, lamps under it, and the number they're up to.
func _canopy() -> void:
	var batch := MeshBatch.new()
	var tin := MegablockKit.rusted_metal()
	var iron := LiftKit.dark()
	var pitch := atan2(0.2, 0.8)
	var slats := 39
	for k in slats:
		var x := lerpf(-WIDE / 2.0 + 0.1, WIDE / 2.0 - 0.1, k / float(slats - 1))
		batch.bevel_box(tin, Vector3(WIDE / slats * 0.94, 0.03 + 0.02 * (k % 2), 0.84), Transform3D(Basis(Vector3.RIGHT, pitch), Vector3(x, 3.44, 0.5)), 0.01, false)
	for k in 5:
		var x := lerpf(-WIDE / 2.0 + 0.15, WIDE / 2.0 - 0.15, k / 4.0)
		batch.rod(iron, 0.02, Vector3(x, 3.1, 0.12), Vector3(x, 3.33, 0.84))
	for k in 4:
		var x := (PANES[k] + PANES[k + 1]) / 2.0
		batch.box_at(iron, Vector3(0.7, 0.06, 0.12), Vector3(x, 3.33, 0.6), false)
		batch.box_at(MegablockKit.glow(Color(1.0, 0.82, 0.55), 2.2 if k != 2 else 0.3), Vector3(0.62, 0.03, 0.07), Vector3(x, 3.29, 0.6), false)
	batch.bevel_box(iron, Vector3(5.5, 0.3, 0.1), _at(0.9, 3.08, 0.14), 0.02, false)
	batch.build(self, "Canopy")
	var line := LedTicker.new()
	line.name = "Ticker"
	line.fit(0.21, 5.3)
	line.speed = 5.0
	line.message = TICKER
	line.modulate = SIGNAL
	line.position = Vector3(-1.74, 3.08, 0.195)
	add_child(line)


## The sign: as long as the office, and built to be read from the far side of
## the atrium.
func _sign() -> void:
	var face := Node3D.new()
	face.name = "Sign"
	face.position = Vector3(0.0, 4.55, 0.02)
	add_child(face)
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var back := MegablockKit.metal_panel(Color(0.1, 0.085, 0.08))
	batch.bevel_box(iron, Vector3(WIDE, 1.9, 0.36), Transform3D.IDENTITY, 0.05, false)
	# Plates, seams and rivets.
	for k in 4:
		batch.bevel_box(back, Vector3(WIDE / 4.0 - 0.06, 1.66, 0.03), _at(-WIDE * 0.375 + k * WIDE / 4.0, 0.0, 0.185), 0.012, false)
		for y: float in [-0.76, 0.76]:
			for s: float in [-1.0, 1.0]:
				batch.cylinder(LiftKit.brass(), 0.02, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-WIDE * 0.375 + k * WIDE / 4.0 + s * 0.88, y, 0.205)), true, false, 8)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.glow(AMBER, 2.0), Vector3(WIDE - 0.1, 0.045, 0.045), Vector3(0.0, s * 0.9, 0.2), false)
		batch.box_at(MegablockKit.glow(SIGNAL, 1.6), Vector3(WIDE - 0.3, 0.025, 0.03), Vector3(0.0, s * 0.81, 0.21), false)
		# Held up off the wall.
		batch.bevel_box(MegablockKit.rusted_metal(), Vector3(0.16, 2.1, BAY), _at(s * (WIDE / 2.0 - 0.5), 0.0, -0.42), 0.02, false)
		batch.rod(iron, 0.03, Vector3(s * 3.1, 0.9, 0.0), Vector3(s * 3.1, 1.75, -0.7))
	# The line between the two halves of it.
	batch.box_at(MegablockKit.glow(AMBER, 1.2), Vector3(2.6, 0.03, 0.03), Vector3(0.42, -0.14, 0.215), false)
	# A great round plate, like the dial over an old lift's doors, with its
	# hand on the floor nobody can raise.
	var dial := Vector3(3.0, 0.12, 0.26)
	var turn := Basis(Vector3.RIGHT, PI / 2.0)
	batch.cylinder(iron, 1.08, 0.24, Transform3D(turn, dial), true, false, 44)
	batch.cylinder(MegablockKit.flat(Color(0.025, 0.02, 0.02), 0.5), 0.98, 0.02, Transform3D(turn, dial + Vector3(0.0, 0.0, 0.125)), true, false, 44)
	for k in 44:
		var a := k * TAU / 44.0
		batch.box(MegablockKit.glow(SIGNAL, 2.2), Vector3(0.145, 0.035, 0.03), Transform3D(Basis(Vector3.BACK, a + PI / 2.0), dial + Vector3(cos(a), sin(a), 0.0) * 1.0 + Vector3(0.0, 0.0, 0.14)), false)
	for k in 15:
		var a := lerpf(PI * 1.18, -PI * 0.18, k / 14.0)
		var lit := k == 3
		batch.box(MegablockKit.glow(SIGNAL if lit else AMBER, 2.4 if lit else 0.8), Vector3(0.12, 0.03, 0.012), Transform3D(Basis(Vector3.BACK, a), dial + Vector3(cos(a), sin(a), 0.0) * 0.84 + Vector3(0.0, 0.0, 0.14)), false)
	batch.build(face, "Box")
	LiftKit.lettering(face, "昇", dial + Vector3(0.0, -0.03, 0.14), 0.0, 1.05, AMBER.lightened(0.35), false, false, true)
	# The words.
	LiftKit.lettering(face, "運転室", Vector3(-2.45, 0.0, 0.215), 0.0, 0.86, Color(1.0, 0.84, 0.56), false, false, true)
	FurnitureKit.fit_label(_english(face, "LIFT OFFICE", Vector3(0.42, 0.2, 0.215), 0.0, 0.56, SIGNAL.lightened(0.15)), Vector2(2.6, 0.9))
	FurnitureKit.fit_label(_english(face, "TICKETS  ·  ENQUIRIES  ·  ENTRAPMENTS", Vector3(0.42, -0.34, 0.215), 0.0, 0.16, AMBER.lightened(0.2)), Vector2(2.55, 0.3))
	LiftKit.lettering(face, "昇降機運転管理", Vector3(0.42, -0.62, 0.215), 0.0, 0.19, AMBER, false, false, true)


## A lit blade on the near corner, for anyone coming in off the concourse.
func _blade() -> void:
	var batch := MeshBatch.new()
	var centre := Vector3(-WIDE / 2.0 - 0.02, 4.75, 0.82)
	batch.bevel_box(LiftKit.dark(), Vector3(0.2, 2.5, 0.72), Transform3D(Basis.IDENTITY, centre), 0.04, false)
	for y: float in [-0.9, 0.9]:
		batch.rod(LiftKit.dark(), 0.025, centre + Vector3(0.0, y, -0.3), centre + Vector3(0.0, y, -1.2))
	for s: float in [-1.0, 1.0]:
		batch.box_at(BoozerKit.lit_paper(Color(1.0, 0.86, 0.66), 1.0), Vector3(0.02, 2.34, 0.58), centre + Vector3(s * 0.1, 0.0, 0.0), false)
	batch.build(self, "Blade", false)
	for s: float in [-1.0, 1.0]:
		LiftKit.lettering(self, "昇降機窓口", centre + Vector3(s * 0.114, 0.0, 0.0), s * 90.0, 0.44, Color(0.62, 0.05, 0.02), true, false, true)


## On the blank wall round the corner, facing the atrium.
func _far_sign() -> void:
	var root := Node3D.new()
	root.name = "FarSign"
	root.position = Vector3(Megablock.SHOP_FRONT - PLACE.z, 4.3, PLACE.x - 10.0)
	root.rotation_degrees.y = -90.0
	add_child(root)
	var batch := MeshBatch.new()
	batch.bevel_box(LiftKit.dark(), Vector3(3.3, 1.5, 0.2), _at(0.0, 0.0, 0.1), 0.05, false)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.1, 0.085, 0.08)), Vector3(3.12, 1.32, 0.02), _at(0.0, 0.0, 0.2), 0.01, false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.glow(AMBER, 1.8), Vector3(3.1, 0.035, 0.03), Vector3(0.0, s * 0.68, 0.215), false)
	for k in 3:
		for s: float in [-1.0, 1.0]:
			batch.box(MegablockKit.glow(SIGNAL, 2.2), Vector3(0.26, 0.06, 0.02), Transform3D(Basis(Vector3.BACK, -s * 0.8), Vector3(0.72 + k * 0.26, -0.3 + s * 0.08, 0.22)), false)
	batch.build(root, "Box", false)
	LiftKit.lettering(root, "運転室", Vector3(-0.1, 0.24, 0.215), 0.0, 0.62, Color(1.0, 0.84, 0.56), false, false, true)
	FurnitureKit.fit_label(_english(root, "LIFT OFFICE", Vector3(-0.5, -0.3, 0.215), 0.0, 0.3, SIGNAL.lightened(0.15)), Vector2(1.9, 0.5))


func _door() -> void:
	door = LiftOfficeDoor.new()
	door.name = "Door"
	door.position = Vector3(DOOR_X, 0.0, 0.0)
	door.rotation_degrees.y = 180.0
	add_child(door)
	var batch := MeshBatch.new()
	batch.box_at(BoozerKit.lit_paper(AMBER, 0.55), Vector3(1.16, 0.3, 0.02), Vector3(DOOR_X, 2.62, 0.1), false)
	batch.build(self, "DoorPanel", false)
	LiftKit.lettering(self, "係員専用", Vector3(DOOR_X - 0.24, 2.62, 0.114), 0.0, 0.14, LiftKit.INK, false, false, true)
	FurnitureKit.fit_label(_english(self, "STAFF", Vector3(DOOR_X + 0.3, 2.62, 0.114), 0.0, 0.12, LiftKit.INK), Vector2(0.44, 0.2))


# --- What's in it -------------------------------------------------------------------

## The board: a column for each lift, a row for each landing, and all of it red
## but one.
func _board() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var brass := LiftKit.brass()
	var z := -DEEP + 0.06
	var mid := 0.0
	batch.bevel_box(LiftKit.green(), Vector3(4.1, 2.5, 0.2), _at(mid, 1.9, z + 0.1), 0.04, false)
	batch.bevel_box(iron, Vector3(3.9, 2.0, 0.04), _at(mid, 1.78, z + 0.2), 0.02, false)
	var red := MegablockKit.glow(LiftKit.RED.darkened(0.15), 0.55)
	var dead := MegablockKit.flat(Color(0.07, 0.02, 0.018), 0.5)
	var amber := MegablockKit.glow(Color(0.9, 0.42, 0.08), 0.5)
	var rows := LiftHall.CALLS.size()
	for lift in 3:
		var x := mid - 1.28 + lift * 1.28
		for s: float in [-1.0, 1.0]:
			batch.cylinder(brass, 0.022, 1.96, _at(x + s * 0.55, 1.78, z + 0.24), true, false, 10)
		for row in rows:
			var y := 2.66 - row * 0.136
			var four := LiftHall.CALLS[row] == "4"
			for col in 4:
				var lit := not four and (row * 7 + col * 5 + lift * 3) % 5 != 0
				batch.box_at((amber if col == 3 else red) if lit else dead, Vector3(0.15, 0.07, 0.02), Vector3(x - 0.16 + col * 0.19, y, z + 0.225), false)
			LiftKit.led(self, LiftHall.CALLS[row], Vector3(x - 0.38, y, z + 0.225), 0.0, 0.1, Color(0.9, 0.8, 0.6) if not four else Color(0.25, 0.2, 0.17))
		LiftKit.led(self, "%d号機  LIFT %d" % [lift + 1, lift + 1], Vector3(x, 2.94, z + 0.205), 0.0, 0.17, LiftKit.CREAM)
	# Where they stopped: a clock with its hands on it, and knife switches
	# somebody's thrown by hand, and thrown back, and thrown again.
	var clock := Vector3(-2.55, 2.55, z)
	batch.cylinder(brass, 0.32, 0.08, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), clock + Vector3(0.0, 0.0, 0.04)), true, false, 28)
	batch.cylinder(MegablockKit.flat(Color(0.7, 0.63, 0.48), 0.5), 0.28, 0.082, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), clock + Vector3(0.0, 0.0, 0.045)), true, false, 28)
	for k in 12:
		var a := k * TAU / 12.0
		batch.box(MegablockKit.flat(LiftKit.INK), Vector3(0.012, 0.045, 0.004), Transform3D(Basis(Vector3.BACK, a), clock + Vector3(-sin(a), cos(a), 0.0) * 0.24 + Vector3(0.0, 0.0, 0.088)), false)
	for hand: Vector2 in [Vector2((4.0 + 10.0 / 60.0) / 12.0, 0.14), Vector2(10.0 / 60.0, 0.21)]:
		var a := -hand.x * TAU
		batch.box(MegablockKit.flat(LiftKit.INK), Vector3(0.018, hand.y, 0.006), Transform3D(Basis(Vector3.BACK, a), clock + Vector3(-sin(a), cos(a), 0.0) * hand.y / 2.0 + Vector3(0.0, 0.0, 0.094)), false)
	for k in 4:
		var at := Vector3(2.38 + k * 0.28, 1.75, z)
		batch.bevel_box(iron, Vector3(0.2, 0.5, 0.06), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, 0.03)), 0.015, false)
		batch.rod(brass, 0.014, at + Vector3(0.0, -0.1, 0.06), at + Vector3(0.0, 0.1 if k != 2 else -0.24, 0.22))
		batch.cylinder(LiftKit.vermilion(), 0.03, 0.1, Transform3D(Basis(Vector3.BACK, PI / 2.0), at + Vector3(0.0, 0.1 if k != 2 else -0.24, 0.22)), true, false, 10)
	batch.build(self, "Board", false)
	FurnitureKit.wall_screen(self, Vector3(2.8, 2.6, z), 0.0, Vector2(1.1, 0.7), Color(1.0, 0.2, 0.12), "FLOOR 4\nCONTROL\n\nNO SIGNAL", 0.0026)
	_spot("BoardSpot", Vector3(0.0, 0.0, z + 0.7), Vector3(2.6, 2.0, 1.1), Vector3(0.0, 1.9, -0.4), "Read", "Lift board", "", BOARD_TEXT)
	# The speaking line.
	var line := Vector3(-2.55, 1.55, z)
	var set_batch := MeshBatch.new()
	set_batch.bevel_box(LiftKit.vermilion(), Vector3(0.34, 0.46, 0.14), Transform3D(Basis.IDENTITY, line + Vector3(0.0, 0.0, 0.07)), 0.03, false)
	set_batch.cylinder(brass, 0.07, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), line + Vector3(0.0, 0.08, 0.15)), true, false, 16)
	set_batch.bevel_box(iron, Vector3(0.07, 0.24, 0.07), Transform3D(Basis(Vector3.BACK, 0.5), line + Vector3(0.14, -0.62, 0.12)), 0.025, false)
	set_batch.rod(iron, 0.009, line + Vector3(0.05, -0.2, 0.12), line + Vector3(0.12, -0.5, 0.12))
	set_batch.build(self, "SpeakingLine", false)
	LiftKit.plate(self, line + Vector3(0.0, 0.42, 0.0), 0.0, "四階直通", "FLOOR 4 DIRECT", 0.62)
	_spot("LineSpot", Vector3(line.x, 0.0, z + 0.6), Vector3(1.1, 2.0, 1.0), Vector3(0.0, 1.5, -0.4), "Listen to", "Speaking line", LINE_FLAG, LINE_TEXT)


## The duty desk, in the middle, with the night log open on it.
func _desk() -> void:
	var at := Vector3(0.35, 0.03, -2.75)
	GrimeKit.model(self, "metal_office_desk", at, 0.0)
	GrimeKit.model(self, "Television_01", at + Vector3(0.5, 0.77, -0.06), -14.0, 1.0, false)
	GrimeKit.model(self, "modified_thermos", at + Vector3(-0.62, 0.77, 0.16), 0.0, 1.0, false)
	GrimeKit.model(self, "desk_lamp_arm_01", at + Vector3(-0.62, 0.77, -0.16), 30.0, 1.0, false)
	GrimeKit.model(self, "binder_notebook", at + Vector3(-0.12, 0.77, 0.1), 8.0, 1.0, false)
	GrimeKit.model(self, "SchoolChair_01", Vector3(-0.15, 0.03, -3.6), 20.0)
	GrimeKit.model(self, "metal_trash_can", Vector3(1.35, 0.03, -3.75), 0.0)
	FurnitureKit.rug(self, Vector3(0.2, 0.032, -2.7), Vector2(2.9, 2.0), 0.0, Color(0.13, 0.03, 0.025), Color(0.24, 0.15, 0.06))
	_spot("LogSpot", at + Vector3(-0.2, 0.0, 0.7), Vector3(1.3, 1.6, 0.9), Vector3(0.1, 1.05, -0.5), "Read", "Night log", LOG_FLAG, LOG_TEXT)
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	# Every telephone in the place, off its hook and hanging.
	for k in 4:
		var x := -1.25 + k * 1.25
		batch.bevel_box(iron, Vector3(0.2, 0.1, 0.18), _at(x, SILL + 0.02, -0.33), 0.03, false)
		batch.bevel_box(LiftKit.vermilion(), Vector3(0.06, 0.05, 0.22), Transform3D(Basis(Vector3.UP, 0.5 + k), Vector3(x + 0.2, SILL, -0.36)), 0.02, false)
	# A mug, a rubber stamp and its rack.
	batch.cylinder(LiftKit.cream(), 0.04, 0.09, _at(0.72, SILL + 0.02, -0.38), true, false, 14)
	for k in 5:
		batch.cylinder(BoozerKit.wood(), 0.016, 0.1, _at(-0.5 + k * 0.06, SILL + 0.03, -0.42), true, false, 8)
	# Complaint slips, in drifts, and the spike that gave up on them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 410
	var paper := MegablockKit.flat(UnclaimedKit.PAPER, 0.95)
	for k in 90:
		var place := k % 3
		var spot := Vector3(rng.randf_range(-1.6, 3.4), SILL + 0.048 + 0.002 * (k % 5), rng.randf_range(0.02, 0.26))
		if place == 1:
			spot = Vector3(rng.randf_range(-1.6, 3.4), SILL - 0.022 + 0.002 * (k % 5), rng.randf_range(-0.46, -0.16))
		elif place == 2:
			spot = Vector3(rng.randf_range(-2.0, 3.4), 0.038 + 0.002 * (k % 5), rng.randf_range(-2.1, -0.6))
		batch.box(paper, Vector3(0.15, 0.002, 0.21), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), spot), false)
	for heap: Vector3 in [at + Vector3(0.14, 0.78, -0.2), Vector3(1.55, SILL - 0.02, -0.3), Vector3(2.5, SILL - 0.02, -0.28)]:
		for k in 9:
			batch.box(paper, Vector3(0.16, 0.03, 0.22), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), heap + Vector3(0.0, 0.015 + 0.03 * k, 0.0)), false)
	batch.build(self, "Slips", false)


## A wall of little drawers down the door side: every pass anyone's ever
## dropped in a lift.
func _lost_property() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2207
	var batch := MeshBatch.new()
	var wall := -WIDE / 2.0 + 0.1
	var out := Basis(Vector3.UP, PI / 2.0)
	batch.bevel_box(LiftKit.dark(), Vector3(0.3, 0.5, 2.5), _at(wall + 0.13, 0.28, -3.0), 0.02)
	UnclaimedKit.drawers(self, batch, Transform3D(out, Vector3(wall + 0.2, 0.55, -3.0)), 7, 7, rng)
	batch.box_at(LiftKit.dark(), Vector3(0.24, 1.8, 2.42), Vector3(wall + 0.06, 1.44, -3.0))
	batch.build(self, "LostPasses", false)
	LiftKit.plate(self, Vector3(wall - 0.03, 2.75, -3.0), 90.0, "遺失物", "LOST IN LIFTS", 1.1)
	var stash := Stash.new()
	stash.name = "LostProperty"
	stash.label = "lost property"
	stash.description = "Drawer after drawer of passes, gloves, teeth and single shoes, each with a tag saying which car. Nobody's ever come back for any of it. They'd have had to take the lift."
	stash.contents = {"imperial_kin": 9, "lockpick": 1, "scrap": 2}
	stash.position = Vector3(wall + 0.7, 0.3, -3.0)
	add_child(stash)


## Relay racks along the lift side. They used to chatter all day.
func _relays() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var wall := WIDE / 2.0 - 0.07
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	for k in 2:
		var z := -1.55 - k * 1.02
		batch.bevel_box(LiftKit.green(), Vector3(0.5, 2.3, 0.96), _at(wall - 0.25, 1.18, z), 0.03)
		batch.box_at(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.02, 1.9, 0.82), Vector3(wall - 0.505, 1.25, z), false)
		for row in 7:
			for col in 5:
				var at := Vector3(wall - 0.53, 0.46 + row * 0.26, z - 0.32 + col * 0.16)
				batch.bevel_box(iron, Vector3(0.07, 0.16, 0.11), Transform3D(Basis.IDENTITY, at), 0.012, false)
				batch.box_at(LiftKit.brass(), Vector3(0.02, 0.05, 0.07), at + Vector3(-0.045, 0.02, 0.0), false)
				if rng.randf() < 0.22:
					batch.box_at(MegablockKit.glow(LiftKit.RED, 2.0), Vector3(0.012, 0.018, 0.018), at + Vector3(-0.045, -0.05, 0.0), false)
		for c in 5:
			var from := Vector3(wall - 0.25, 2.32, z - 0.28 + c * 0.14)
			ServiceFittings.slack(batch, from, from + Vector3(-0.1 * c, HEIGHT - 2.45, 0.3 - 0.12 * c), 0.05, 0.016)
	batch.build(self, "Relays")


## Where Mr Fell's been in his meeting since Tuesday.
func _camp() -> void:
	GrimeKit.model(self, "drawer_cabinet", Vector3(2.12, 0.03, -3.75), -90.0)
	GrimeKit.model(self, "vintage_electric_kettle", Vector3(3.6, 0.03, -3.45), 30.0, 1.0, false)
	GrimeKit.model(self, "russian_food_cans_01", Vector3(2.9, 0.03, -4.5), 0.0, 1.0, false)
	GrimeKit.model(self, "vintage_suitcase", Vector3(3.5, 0.03, -4.55), 80.0, 1.0, false)
	var batch := MeshBatch.new()
	batch.bevel_box(FurnitureKit.cloth(Color(0.34, 0.2, 0.16)), Vector3(0.95, 0.07, 0.8), Transform3D(Basis(Vector3.UP, 0.1), Vector3(3.25, 0.066, -4.05)), 0.03, false)
	# Ledgers, and the forms that go in them, on the shelves he's behind.
	var rng := RandomNumberGenerator.new()
	rng.seed = 410
	var tones: Array[Color] = [Color(0.3, 0.08, 0.06), Color(0.14, 0.2, 0.17), Color(0.34, 0.26, 0.14), Color(0.1, 0.1, 0.12)]
	for shelf: float in LEDGER_SHELVES:
		var along := -0.5
		while along < 0.48:
			var thick := rng.randf_range(0.035, 0.07)
			if rng.randf() < 0.82:
				var tall := rng.randf_range(0.2, 0.27)
				batch.box(MegablockKit.flat(tones[rng.randi() % 4], 0.8), Vector3(0.2, tall, thick - 0.004), Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)), Vector3(2.12, shelf + tall / 2.0, -3.75 + along)), false)
			along += thick
	batch.build(self, "Camp", false)


func _spot(named: String, at: Vector3, size: Vector3, marker: Vector3, verb: String, label: String, flag: String, words: String) -> void:
	var spot := DagboreSpot.new()
	spot.name = named
	spot.verb = verb
	spot.label = label
	spot.size = size
	spot.marker = marker
	spot.position = at
	spot.use = func(player: Node) -> void:
		if player.has_signal("message"):
			player.emit_signal("message", words)
		if flag != "":
			DialogueState.set_flag(flag)
			get_tree().call_group(LiftCommotion.GROUP, "note", player)
	add_child(spot)


## Taped to the glass, from both sides.
func _stuck_on() -> void:
	LiftKit.notice(self, Vector3(1.28, 2.0, 0.085), 0.0, 3.0, "御知らせ", "PLEASE FORM\nA QUEUE", Vector2(0.4, 0.42))
	LiftKit.notice(self, Vector3(-0.72, 1.36, 0.085), 0.0, -6.0, "", "I DO NOT KNOW\nWHEN.\n\nDO NOT ASK\nME WHEN.", Vector2(0.3, 0.34))
	LiftKit.notice(self, Vector3(-1.38, 2.22, 0.085), 0.0, 4.0, "", "NO, NOT THE\nCARGO LIFT", Vector2(0.38, 0.24))
	UnclaimedKit.words(self, "LIARS", Vector3(2.9, 0.62, 0.142), 0.0, 0.3, Color(0.62, 0.06, 0.04), UnclaimedKit.STENCIL)
	MegablockKit.wall_decal(self, "rust_streak", Vector3(1.2, 2.3, -DEEP + 0.075), Vector2(0.9, 1.6), 0.0)
	MegablockKit.wall_decal(self, "leak", Vector3(-WIDE / 2.0 + 0.085, 2.4, -1.2), Vector2(1.0, 1.8), 90.0)


func _lights() -> void:
	# A warm lamp over the counter, and another over the desk.
	FurnitureKit.pendant_lamp(self, Vector3(-0.1, HEIGHT - 0.1, -1.35), 0.3, Color(1.0, 0.76, 0.46), 3.4, 5.5)
	FurnitureKit.pendant_lamp(self, Vector3(0.9, HEIGHT - 0.1, -3.05), 0.35, Color(1.0, 0.72, 0.42), 2.6, 5.0, PracticalLight.Kind.FLUORESCENT)
	for spec: Array in [
		# Off the board, off the canopy, and off the sign.
		[Vector3(0.0, 1.7, -3.9), Color(1.0, 0.16, 0.08), 2.4, 4.0, PracticalLight.Kind.STEADY],
		[Vector3(0.6, 2.9, 1.1), Color(1.0, 0.74, 0.44), 2.6, 4.5, PracticalLight.Kind.STEADY],
		[Vector3(1.0, 4.3, 2.0), Color(1.0, 0.4, 0.16), 3.0, 6.0, PracticalLight.Kind.NEON],
	]:
		var light := OmniLight3D.new()
		light.light_color = spec[1]
		light.light_energy = spec[2]
		light.omni_range = spec[3]
		light.position = spec[0]
		add_child(PracticalLight.make(light, spec[4]))

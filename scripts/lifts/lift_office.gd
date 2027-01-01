class_name LiftOffice
extends Node3D
## The lift office: a slot of a room let into the side of the lift hall, where
## you'd go about a lost pass or a stuck car. Two people, one window, and the
## whole block on the other side of it. The board on the back wall has been
## red since ten past four in the morning, three nights ago.
##
## The node sits on the floor at the glass, facing out over the hall (+Z), with
## +X toward the lifts. What the people in it do is LiftCommotion's.

## In the north side's frame: the wall it's let into, and how much of it.
const WALL_X := 8.0
const FROM_Z := 33.5
const TO_Z := 39.5
const HEIGHT := 3.4
const PLACE := Vector3(7.72, 0.0, 36.5)
const WIDE := 6.0
## From the glass to the back wall, which is the alley's.
const DEEP := 2.34
const SILL := 1.06
const GLASS_TOP := 2.46
const TEAL := Color(0.35, 1.0, 0.75)
## Where the clerk stands, the superintendent hides, and people shout from.
const CLERK := Vector3(0.45, 0.0, -0.62)
const HIDING := Vector3(-2.15, 0.0, -1.5)
## Panes, by their edges along the glass. The last is the staff door.
const PANES: Array[float] = [-2.9, -1.55, -0.2, 1.15, 1.9]


func _ready() -> void:
	_shell()
	_front()
	_fascia()
	_back_wall()
	_desk()
	_stuck_on()
	_lights()
	LiftKit.keep(self, 48.0)


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


func _shell() -> void:
	var batch := MeshBatch.new()
	var wall := MegablockKit.metal_panel(Color(0.34, 0.42, 0.37))
	batch.box_at(MegablockKit.flat(Color(0.13, 0.15, 0.13), 0.55), Vector3(WIDE - 0.14, 0.03, DEEP - 0.07), Vector3(0.0, 0.016, -DEEP / 2.0 + 0.02), false)
	batch.box_at(wall, Vector3(WIDE, HEIGHT, 0.05), Vector3(0.0, HEIGHT / 2.0, -DEEP + 0.025), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(wall, Vector3(0.06, HEIGHT, DEEP), Vector3(s * (WIDE / 2.0 - 0.03), HEIGHT / 2.0, -DEEP / 2.0))
	batch.box_at(MegablockKit.metal_panel(Color(0.25, 0.26, 0.25)), Vector3(WIDE - 0.14, 0.06, DEEP - 0.07), Vector3(0.0, HEIGHT - 0.3, -DEEP / 2.0 + 0.02), false)
	# Ceiling pipes, low enough to hit your head on.
	for k in 3:
		batch.rod(ServiceFittings.rusty(), 0.05, Vector3(-WIDE / 2.0, HEIGHT - 0.44, -0.5 - k * 0.16), Vector3(WIDE / 2.0, HEIGHT - 0.44, -0.5 - k * 0.16))
	batch.build(self, "Shell")


## Sill, counter, armoured glass with bars, one shutter half down.
func _front() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.28, 0.33, 0.31))
	var iron := LiftKit.dark()
	var left := PANES[0]
	var right := PANES[PANES.size() - 1]
	var mid := (left + right) / 2.0
	batch.bevel_box(steel, Vector3(right - left + 0.1, SILL, 0.22), _at(mid, SILL / 2.0, 0.0), 0.02)
	for k in 7:
		batch.bevel_box(iron, Vector3(0.05, SILL - 0.2, 0.05), _at(lerpf(left + 0.1, right - 0.1, k / 6.0), SILL / 2.0, 0.12), 0.015, false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(right - left, 0.2, 0.02), Vector3(mid, 0.14, 0.15), false)
	batch.bevel_box(FurnitureKit.bright_metal(), Vector3(right - left + 0.1, 0.05, 0.56), _at(mid, SILL + 0.02, 0.06), 0.015)
	for k in PANES.size():
		batch.bevel_box(steel, Vector3(0.12, GLASS_TOP - SILL, 0.16), _at(PANES[k], (SILL + GLASS_TOP) / 2.0, 0.0), 0.02, false)
	# The speaking plates, and the slot under each.
	for k in PANES.size() - 2:
		var x := (PANES[k] + PANES[k + 1]) / 2.0
		batch.cylinder(iron, 0.12, 0.04, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 1.3, 0.0)), true, false, 18)
		for a in 6:
			batch.cylinder(FurnitureKit.bright_metal(), 0.018, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x + cos(a * TAU / 6.0) * 0.065, 1.3 + sin(a * TAU / 6.0) * 0.065, 0.0)), true, false, 8)
	for k in 13:
		var x := lerpf(left + 0.2, right - 0.2, k / 12.0)
		batch.rod(iron, 0.009, Vector3(x, SILL, 0.055), Vector3(x, GLASS_TOP, 0.055))
	batch.rod(iron, 0.012, Vector3(left, 2.02, 0.055), Vector3(right, 2.02, 0.055))
	# The shutter they got half down, over the end window.
	for k in 7:
		batch.bevel_box(MegablockKit.rusted_metal(), Vector3(1.22, 0.1, 0.03), _at((PANES[0] + PANES[1]) / 2.0, GLASS_TOP - 0.05 - k * 0.102, 0.09), 0.02, false)
	# The staff door.
	var door := (right + WIDE / 2.0) / 2.0
	batch.bevel_box(LiftKit.green(), Vector3(WIDE / 2.0 - right - 0.08, GLASS_TOP, 0.12), _at(door, GLASS_TOP / 2.0, 0.0), 0.02)
	for y: float in [0.5, 1.2, 2.0]:
		batch.bevel_box(iron, Vector3(0.86, 0.09, 0.05), _at(door, y, 0.075), 0.015, false)
	batch.bevel_box(FurnitureKit.bright_metal(), Vector3(0.06, 0.2, 0.07), _at(right + 0.16, 1.02, 0.09), 0.02, false)
	# Solid glass from the sill up.
	batch.add_solid(Vector3(right - left, GLASS_TOP - SILL, 0.08), _at(mid, (SILL + GLASS_TOP) / 2.0, 0.0))
	batch.build(self, "Front")
	var glass := MeshBatch.new()
	glass.box_at(BoozerKit.clear_glass(), Vector3(right - left, GLASS_TOP - SILL, 0.02), Vector3(mid, (SILL + GLASS_TOP) / 2.0, 0.02), false)
	glass.build(self, "Glass", false)
	_crack(Vector3(0.78, 1.96, 0.034), 5)
	_crack(Vector3(-0.62, 1.84, 0.034), 9)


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


## The sign, and the number they're up to.
func _fascia() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.28, 0.33, 0.31))
	# A hood leaning out over the counter.
	var hood := PackedVector2Array([Vector2(-0.1, GLASS_TOP), Vector2(0.3, GLASS_TOP + 0.02), Vector2(0.42, GLASS_TOP + 0.16), Vector2(0.3, HEIGHT + 0.12), Vector2(-0.3, HEIGHT + 0.16), Vector2(-0.3, GLASS_TOP)])
	batch.prism(steel, hood, WIDE + 0.1, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3.ZERO), true)
	batch.box_at(MegablockKit.glow(TEAL, 1.5), Vector3(WIDE - 0.1, 0.03, 0.03), Vector3(0.0, GLASS_TOP + 0.02, 0.33), false)
	batch.build(self, "Hood")
	# The hood's face leans back by this much.
	var lean := rad_to_deg(atan2(0.12, HEIGHT + 0.12 - GLASS_TOP - 0.16))
	var face := Node3D.new()
	face.name = "Fascia"
	face.position = Vector3(0.0, (GLASS_TOP + 0.16 + HEIGHT + 0.12) / 2.0, 0.364)
	face.rotation_degrees.x = -lean
	add_child(face)
	LiftKit.lettering(face, "運転室", Vector3(-1.9, 0.0, 0.01), 0.0, 0.56, TEAL.lightened(0.3), false, false, true)
	LiftKit.led(face, "LIFT OFFICE", Vector3(0.1, 0.12, 0.01), 0.0, 0.38, TEAL)
	LiftKit.led(face, "ENQUIRIES  LOST PASSES  ENTRAPMENTS", Vector3(0.1, -0.2, 0.01), 0.0, 0.115, TEAL.darkened(0.2))
	var box := MeshBatch.new()
	box.bevel_box(LiftKit.dark(), Vector3(1.3, 0.62, 0.08), _at(2.2, 0.0, 0.02), 0.03, false)
	box.build(face, "Counter", false)
	LiftKit.led(face, "NOW SERVING 0031", Vector3(2.2, 0.13, 0.065), 0.0, 0.14, LiftKit.RED)
	LiftKit.led(face, "TICKETS TO  4207", Vector3(2.2, -0.13, 0.065), 0.0, 0.14, Color(1.0, 0.6, 0.15))


## The board: three columns of lamps for three lifts, and all of it red.
func _back_wall() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	var z := -DEEP + 0.05
	batch.bevel_box(LiftKit.cream(), Vector3(2.3, 1.75, 0.14), _at(0.5, 1.95, z + 0.07), 0.03, false)
	var red := MegablockKit.glow(LiftKit.RED, 1.2)
	var dead := MegablockKit.flat(Color(0.12, 0.03, 0.025), 0.5)
	var amber := MegablockKit.glow(Color(1.0, 0.5, 0.1), 1.1)
	for lift in 3:
		var x := -0.25 + lift * 0.75
		batch.box_at(iron, Vector3(0.5, 1.3, 0.02), Vector3(x, 1.86, z + 0.145), false)
		for row in 12:
			for col in 3:
				var four := row == 3
				var on := four or (row * 7 + col * 5 + lift * 3) % 4 != 0
				batch.box_at(red if on and col != 1 else (amber if on and row % 3 == 0 else dead), Vector3(0.09, 0.05, 0.02), Vector3(x - 0.14 + col * 0.14, 1.3 + row * 0.1, z + 0.16), false)
	# Gauges dead on their stops, and a knife switch somebody's thrown by hand.
	for k in 2:
		batch.cylinder(LiftKit.brass(), 0.15, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-1.2, 1.5 + k * 0.42, z + 0.03)), true, false, 20)
		batch.cylinder(LiftKit.cream(), 0.125, 0.052, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-1.2, 1.5 + k * 0.42, z + 0.034)), true, false, 20)
		batch.box(MegablockKit.flat(LiftKit.INK), Vector3(0.012, 0.11, 0.006), Transform3D(Basis(Vector3.BACK, 2.0), Vector3(-1.24, 1.47 + k * 0.42, z + 0.065)), false)
	batch.build(self, "Board", false)
	for lift in 3:
		LiftKit.led(self, "LIFT %d" % (lift + 1), Vector3(-0.25 + lift * 0.75, 2.66, z + 0.15), 0.0, 0.14, LiftKit.INK)
	FurnitureKit.wall_screen(self, Vector3(-2.15, 2.25, z), 0.0, Vector2(1.1, 0.7), Color(1.0, 0.2, 0.12), "FLOOR 4\nCONTROL\n\nNO SIGNAL\n71:53:20", 0.0026)
	FurnitureKit.wall_screen(self, Vector3(2.35, 2.2, z), 0.0, Vector2(0.9, 0.62), Color(0.3, 0.9, 1.0), "SHAFT 2\nCAR STUCK\n+1.42 M", 0.0022)


func _desk() -> void:
	GrimeKit.model(self, "metal_office_desk", Vector3(0.55, 0.03, -1.72), 0.0)
	GrimeKit.model(self, "Television_01", Vector3(1.05, 0.8, -1.8), -14.0, 1.0, false)
	GrimeKit.model(self, "drawer_cabinet", Vector3(-1.35, 0.03, -1.95), 0.0)
	GrimeKit.model(self, "SchoolChair_01", Vector3(1.9, 0.03, -0.9), 205.0)
	GrimeKit.model(self, "modified_thermos", Vector3(0.0, 0.8, -1.55), 0.0, 1.0, false)
	GrimeKit.model(self, "desk_lamp_arm_01", Vector3(-0.1, 0.8, -1.85), 30.0, 1.0, false)
	GrimeKit.model(self, "metal_trash_can", Vector3(2.5, 0.03, -1.7), 0.0)
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	# Every telephone in the place, off its hook and hanging.
	for k in 3:
		var x := -0.05 + k * 0.5
		var z := -0.3
		batch.bevel_box(iron, Vector3(0.2, 0.1, 0.18), _at(x - 1.0, SILL + 0.1, z + 0.14), 0.03, false)
		batch.bevel_box(iron, Vector3(0.06, 0.05, 0.22), Transform3D(Basis(Vector3.UP, 0.5 + k), Vector3(x - 0.86, SILL + 0.075, z + 0.12)), 0.02, false)
	# Complaint slips, in drifts, and the spike that gave up on them.
	var rng := RandomNumberGenerator.new()
	rng.seed = 410
	var paper := MegablockKit.flat(UnclaimedKit.PAPER, 0.95)
	for k in 46:
		var on_sill := k < 16
		var at := Vector3(rng.randf_range(-2.6, 1.7), SILL + 0.052 + 0.002 * (k % 5), rng.randf_range(0.04, 0.3)) if on_sill else Vector3(rng.randf_range(-2.4, 2.6), 0.036 + 0.002 * (k % 5), rng.randf_range(-1.9, -0.2))
		batch.box(paper, Vector3(0.15, 0.002, 0.21), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), false)
	for k in 9:
		batch.box(paper, Vector3(0.16, 0.03, 0.22), Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(0.55, 0.82 + 0.03 * k, -1.62)), false)
	batch.build(self, "Slips", false)


## Taped to the glass, from both sides.
func _stuck_on() -> void:
	LiftKit.notice(self, Vector3(1.52, 1.82, 0.075), 0.0, 3.0, "御知らせ", "PLEASE FORM\nA QUEUE", Vector2(0.4, 0.42))
	LiftKit.notice(self, Vector3(-1.28, 1.34, 0.075), 0.0, -6.0, "", "I DO NOT KNOW\nWHEN.\n\nDO NOT ASK\nME WHEN.", Vector2(0.3, 0.34))
	LiftKit.notice(self, Vector3(0.08, 2.22, 0.075), 0.0, 4.0, "", "NO, NOT THE\nCARGO LIFT", Vector2(0.38, 0.24))
	var door := (PANES[PANES.size() - 1] + WIDE / 2.0) / 2.0
	LiftKit.caption(self, "STAFF", Vector3(door, 1.6, 0.066), 0.0, 0.1, LiftKit.CREAM)
	UnclaimedKit.words(self, "LIARS", Vector3(door, 0.84, 0.068), 0.0, 0.26, Color(0.62, 0.06, 0.04), UnclaimedKit.STENCIL)


func _lights() -> void:
	var batch := MeshBatch.new()
	batch.box_at(MegablockKit.glow(Color(0.8, 1.0, 0.85), 3.0), Vector3(1.5, 0.04, 0.12), Vector3(0.5, HEIGHT - 0.4, -1.1), false)
	batch.build(self, "Tube", false)
	var tube := OmniLight3D.new()
	tube.light_color = Color(0.72, 1.0, 0.82)
	tube.light_energy = 4.5
	tube.omni_range = 5.0
	tube.position = Vector3(0.5, 2.5, -0.9)
	add_child(PracticalLight.make(tube, PracticalLight.Kind.FLUORESCENT))
	var sign_light := OmniLight3D.new()
	sign_light.light_color = TEAL
	sign_light.light_energy = 3.0
	sign_light.omni_range = 4.5
	sign_light.position = Vector3(0.0, 2.6, 1.1)
	add_child(PracticalLight.make(sign_light, PracticalLight.Kind.NEON))

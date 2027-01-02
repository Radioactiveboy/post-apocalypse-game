class_name LiftHall
extends Node3D
## The lift hall at the north end of the ground floor: three passenger lifts
## across the back wall, under the shafts on the floors above (LiftCore), the
## cargo lift in its cage (CargoLift), and the lift office down the side
## (LiftOffice), which is where everyone's shouting (LiftCommotion).
##
## The lifts stopped three nights ago, when Floor Four stopped answering. Lift
## 1's doors are shut. Lift 2's stuck part open with its car hung up above the
## floor, lights on. Somebody's prised lift 3's apart and there's nothing behind
## them. Trying any of them moves "Get home" on to finding another way up
## (see QuestLog).
##
## In the north side's frame (Megablock.side_frame(2)): +Z leads away from the
## atrium, the back wall's face is at FRONT, and the lifts face -Z.

const FRONT := Megablock.OUTER
const DOOR_HEIGHT := 2.7
const PORTAL := Vector2(3.2, 3.95)
## The LED board across all three, and the sign over it.
const BOARD_Y := 4.55
const SIGN_Y := 6.35
const MESSAGE := "HAB LIFTS 1-2-3 OUT OF SERVICE   全機運行停止   TECHNICAL FAULT: FLOOR 4 SYSTEMS NOT RESPONDING   四階応答無し   RESIDENTS ARE REMINDED THAT STAIRS EXIST   階段ヲ御利用下サイ   "
## What the ladders of lamps between the lifts call at. The lifts run
## express from the ground to the floors over the fifth.
const CALLS: Array[String] = ["48", "40", "36", "30", "24", "22", "15", "10", "6", "5", "4", "3", "2", "G"]
const RUNNING_MESSAGE := "HAB LIFT 1 IN SERVICE   一号機運転中   GROUND - 2 - 3 - 4   MIND THE DOORS   HAB LIFTS 2-3 REMAIN OUT OF SERVICE   PLEASE TAKE A NUMBER   "
const CAR_Y := 1.42
## Heard at the gap in lift 2's doors. Nobody knows what it means yet.
const SMELL_FLAG := "lift_smell"
const TRIED := [
	"You press the button. So has everyone else: it's worn through to the steel. Nothing lights. The notice says: TECHNICAL FAULT, FLOOR FOUR SYSTEMS. ENGINEERS HAVE BEEN INFORMED. It's three days old.",
	"You put your face to the gap. The car's hung up at head height, lights on, somebody's suitcase still in it. Under it the shaft goes up into the dark. There's no draught any more, and a smell coming down: sweet, like fruit on the turn.",
	"Somebody's had a bar to these doors. There's no car behind them. The cables hang dead straight and don't hum. A long way up, something knocks twice on steel, and stops.",
]


var _first_board: Array[Label3D] = []
var _ticker: LedTicker
var _was := ""


## Lift 1's own board, and the long one, once there's something else to say.
func _process(_delta: float) -> void:
	if not DialogueState.has_flag(LiftStops.RUNNING):
		return
	var lift := PassengerLift.find(get_tree())
	if lift == null:
		return
	var now := "here" if lift.is_at("g") else "coming" if lift.is_coming("g") else lift.shown_floor()
	if now == _was:
		return
	if _was == "" and _ticker:
		_ticker.message = RUNNING_MESSAGE
		_ticker.modulate = Color(0.4, 1.0, 0.7)
	_was = now
	_first_board[0].text = {"here": "開 G", "coming": "到着中"}.get(now, "%s 階" % now)
	_first_board[0].modulate = LiftKit.JADE
	_first_board[1].text = {"here": "IN SERVICE", "coming": "COMING DOWN"}.get(now, "IN SERVICE")
	_first_board[1].modulate = LiftKit.JADE


func _ready() -> void:
	for i in LiftCore.ACROSS.size():
		_portal(i)
		if i == 0:
			_first_landing()
			continue
		_shaft(i)
		_doors(i)
		_spot(i)
	_stuck_car()
	_open_shaft()
	_between(2.25)
	_between(-2.25)
	_ends()
	_board()
	_sign()
	_floor()
	_notices()
	_overhead()
	_stair_door()
	_lights()
	var cargo := CargoLift.new()
	cargo.name = "CargoLift"
	cargo.position = CargoLift.CENTRE
	add_child(cargo)
	var office := LiftOffice.new()
	office.name = "LiftOffice"
	office.position = LiftOffice.PLACE
	office.rotation_degrees.y = -90.0
	add_child(office)


# --- The lifts -----------------------------------------------------------------

static func _steel() -> StandardMaterial3D:
	return MegablockKit.metal_panel(Color(0.3, 0.31, 0.33))


static func _door_steel() -> StandardMaterial3D:
	return MegablockKit.metal_panel(Color(0.42, 0.44, 0.45))


## The black inside of a shaft, up to the ceiling.
func _shaft(i: int) -> void:
	var x := LiftCore.ACROSS[i]
	var batch := MeshBatch.new()
	var dark := MegablockKit.flat(Color(0.022, 0.022, 0.025), 0.95)
	var z0 := FRONT + 0.6
	var z1 := FRONT + 3.4
	var mid := (z0 + z1) / 2.0
	for s: float in [-1.0, 1.0]:
		batch.box_at(dark, Vector3(0.1, Megablock.CEILING, z1 - z0), Vector3(x + s * 1.3, Megablock.CEILING / 2.0, mid), false)
		# Guide rails for the car.
		batch.box_at(FurnitureKit.bright_metal(), Vector3(0.05, Megablock.CEILING, 0.08), Vector3(x + s * 1.2, Megablock.CEILING / 2.0, mid + 0.1), false)
	batch.box_at(dark, Vector3(2.6, Megablock.CEILING, 0.1), Vector3(x, Megablock.CEILING / 2.0, z1), false)
	for k in 5:
		batch.box_at(LiftKit.dark(), Vector3(2.5, 0.12, 0.06), Vector3(x, 0.9 + k * 1.9, z1 - 0.08), false)
	batch.box_at(LiftKit.void_black(), Vector3(2.5, 0.02, 2.7), Vector3(x, 0.012, mid), false)
	var shaft := batch.build(self, "Shaft%d" % (i + 1), false)
	shaft.add_to_group(DrawDistance.KEEP)
	shaft.visibility_range_end = 40.0


## A great chamfered frame round the doors, with the lift's number over them.
func _portal(i: int) -> void:
	var x := LiftCore.ACROSS[i]
	var batch := MeshBatch.new()
	var steel := _steel()
	var iron := LiftKit.dark()
	var half := PORTAL.x / 2.0
	for s: float in [-1.0, 1.0]:
		# Jambs, chamfered back toward the doors.
		var jamb := PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.5, 0.02), Vector2(0.5, -0.38), Vector2(0.34, -0.52), Vector2(0.14, -0.52), Vector2(0.0, -0.24)])
		if s < 0.0:
			for k in jamb.size():
				jamb[k].x = -jamb[k].x
		# The profile lies in plan: its Y is the frame's Z.
		batch.prism(steel, jamb, PORTAL.y, Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), Vector3(x + s * 1.1, PORTAL.y / 2.0, FRONT)), true)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.2, 0.9, 0.02), Vector3(x + s * 1.34, 0.55, FRONT - 0.53), false)
		for y: float in [1.35, 2.2, 3.05]:
			batch.bevel_box(iron, Vector3(0.3, 0.07, 0.08), Transform3D(Basis.IDENTITY, Vector3(x + s * 1.34, y, FRONT - 0.53)), 0.02, false)
	# The head, leaning out.
	var head := PackedVector2Array([Vector2(0.0, DOOR_HEIGHT), Vector2(-0.24, DOOR_HEIGHT), Vector2(-0.62, DOOR_HEIGHT + 0.3), Vector2(-0.62, PORTAL.y - 0.12), Vector2(-0.5, PORTAL.y), Vector2(0.0, PORTAL.y)])
	batch.prism(steel, head, PORTAL.x + 0.04, Transform3D(Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), Vector3(x, 0.0, FRONT)), true)
	# Liner through the thickness of the wall.
	batch.box_at(iron, Vector3(2.2, 0.06, 0.62), Vector3(x, DOOR_HEIGHT - 0.03, FRONT + 0.3), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.05, DOOR_HEIGHT, 0.62), Vector3(x + s * 1.075, DOOR_HEIGHT / 2.0, FRONT + 0.3), false)
	batch.box_at(FurnitureKit.bright_metal(), Vector3(2.16, 0.025, 0.5), Vector3(x, 0.014, FRONT + 0.22), false)
	# The dial: number, a strip of lamps, and what the board says.
	batch.bevel_box(iron, Vector3(2.5, 0.7, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, 3.4, FRONT - 0.63)), 0.02, false)
	batch.box_at(MegablockKit.glow(LiftKit.RED, 1.2), Vector3(2.3, 0.03, 0.02), Vector3(x, 3.1, FRONT - 0.665), false)
	batch.build(self, "Portal%d" % (i + 1))
	LiftKit.led(self, str(i + 1), Vector3(x + 0.86, 3.44, FRONT - 0.667), 180.0, 0.62, LiftKit.CYAN)
	var state := LiftKit.led(self, ["運行停止", "故障 1.4m", "空 EMPTY"][i], Vector3(x - 0.3, 3.5, FRONT - 0.667), 180.0, 0.3, LiftKit.RED)
	var words := LiftKit.led(self, ["OUT OF SERVICE", "CAR STUCK", "CAR NOT FOUND"][i], Vector3(x - 0.3, 3.24, FRONT - 0.667), 180.0, 0.14, Color(1.0, 0.55, 0.2))
	if i == 0:
		_first_board = [state, words]
		return
	# Nobody gets past, however the doors are.
	var block := MeshBatch.new()
	block.add_solid(Vector3(2.2, DOOR_HEIGHT, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, FRONT + 0.3)))
	block.build(self, "Doorway%d" % (i + 1))


## Lift 1's end of things here (LiftLanding): the one that can be mended.
func _first_landing() -> void:
	var landing := LiftLanding.new()
	landing.name = "LiftLanding"
	landing.floor_id = "g"
	landing.bare = true
	landing.tall = Megablock.CEILING
	landing.deep = 0.3
	landing.position = Vector3(LiftCore.ACROSS[0], 0.0, LiftCore.FRONT_Z)
	add_child(landing)


func _doors(i: int) -> void:
	var x := LiftCore.ACROSS[i]
	var batch := MeshBatch.new()
	# How far each leaf has been got open, left and right as you look.
	var open: Vector2 = [Vector2(0.01, 0.01), Vector2(0.52, 0.4), Vector2(0.16, 0.5)][i]
	var lean: float = [0.0, 0.0, 2.6][i]
	_leaf(batch, x, 1.0, open.x, lean)
	_leaf(batch, x, -1.0, open.y, 0.0)
	batch.build(self, "Doors%d" % (i + 1))
	if i == 0:
		# Three nights of fists and boots.
		for k in 5:
			MegablockKit.wall_decal(self, "rust_streak", Vector3(x - 0.8 + k * 0.4, 1.5 + 0.2 * (k % 2), FRONT + 0.145), Vector2(0.3, 1.1), 180.0)


## One door, `side` of the middle, slid `open` metres into the frame.
func _leaf(batch: MeshBatch, x: float, side: float, open: float, lean: float) -> void:
	var tilt := Basis(Vector3.BACK, deg_to_rad(lean * side))
	var wide := 1.1
	var centre := Vector3(x + side * (wide / 2.0 + open), DOOR_HEIGHT / 2.0, FRONT + 0.2)
	# What's slid into the frame would stick out of its far side.
	var keep := wide - open
	var at := Transform3D(tilt, centre + Vector3(-side * open / 2.0, 0.0, 0.0))
	batch.bevel_box(_door_steel(), Vector3(keep, DOOR_HEIGHT - 0.04, 0.09), at, 0.015, false)
	for y: float in [-0.86, 0.1, 0.92]:
		var tall: float = [0.72, 0.9, 0.5][[-0.86, 0.1, 0.92].find(y)]
		batch.bevel_box(_steel(), Vector3(maxf(keep - 0.2, 0.05), tall, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.055)), 0.02, false)
	# The edge that's meant to meet the other one.
	batch.box(MegablockKit.hazard_stripes(), Vector3(0.09, DOOR_HEIGHT - 0.06, 0.012), at * Transform3D(Basis.IDENTITY, Vector3(-side * (keep / 2.0 - 0.055), 0.0, -0.052)), false)
	batch.box(LiftKit.dark(), Vector3(0.03, DOOR_HEIGHT - 0.06, 0.1), at * Transform3D(Basis.IDENTITY, Vector3(-side * (keep / 2.0 + 0.005), 0.0, 0.0)), false)


## Lift 2, stopped with its floor at chest height. Its lights still work.
func _stuck_car() -> void:
	var car := Node3D.new()
	car.name = "StuckCar"
	car.position = Vector3(LiftCore.ACROSS[1], CAR_Y, FRONT + 1.85)
	add_child(car)
	var batch := MeshBatch.new()
	var cream := LiftKit.cream()
	batch.box_at(LiftKit.dark(), Vector3(2.16, 0.16, 2.1), Vector3(0.0, -0.08, 0.0), false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(2.14, 0.14, 0.02), Vector3(0.0, -0.08, -1.06), false)
	# The apron under the sill, bent.
	batch.box(_steel(), Vector3(1.9, 0.5, 0.03), Transform3D(Basis(Vector3.RIGHT, 0.24), Vector3(0.0, -0.38, -0.98)), false)
	batch.box_at(MegablockKit.floor_grate(), Vector3(2.1, 0.01, 2.0), Vector3(0.0, 0.006, 0.0), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(cream, Vector3(0.05, 2.3, 2.1), Vector3(s * 1.05, 1.15, 0.0), false)
		batch.rod(LiftKit.brass(), 0.02, Vector3(s * 0.98, 0.95, -0.9), Vector3(s * 0.98, 0.95, 0.9))
	batch.box_at(cream, Vector3(2.1, 2.3, 0.05), Vector3(0.0, 1.15, 1.03), false)
	for k in 3:
		batch.bevel_box(LiftKit.green(), Vector3(0.6, 0.8, 0.02), Transform3D(Basis.IDENTITY, Vector3(-0.68 + 0.68 * k, 0.48, 0.99)), 0.01, false)
	batch.rod(LiftKit.brass(), 0.02, Vector3(-0.95, 0.95, 0.94), Vector3(0.95, 0.95, 0.94))
	batch.box_at(LiftKit.dark(), Vector3(2.14, 0.06, 2.1), Vector3(0.0, 2.3, 0.0), false)
	batch.box_at(MegablockKit.glow(Color(0.8, 1.0, 0.95), 3.2), Vector3(1.5, 0.03, 0.14), Vector3(0.0, 2.25, 0.3), false)
	# Cables off the underside.
	batch.rod(LiftKit.dark(), 0.02, Vector3(0.3, -0.15, 0.2), Vector3(0.34, -CAR_Y + 0.02, 0.5))
	batch.rod(LiftKit.dark(), 0.014, Vector3(-0.5, -0.15, 0.0), Vector3(-0.4, -0.9, 0.05))
	batch.build(car, "Car", false)
	GrimeKit.model(car, "vintage_suitcase", Vector3(-0.12, 0.01, -0.45), 24.0, 1.0, false)
	LiftKit.lettering(car, "定員十二名", Vector3(0.0, 1.62, 0.99), 180.0, 0.17, LiftKit.INK)
	LiftKit.caption(car, "TWELVE PERSONS", Vector3(0.0, 1.44, 0.99), 180.0, 0.06, LiftKit.INK)
	var light := OmniLight3D.new()
	light.light_color = Color(0.72, 1.0, 0.95)
	light.light_energy = 3.4
	light.omni_range = 5.0
	light.position = Vector3(0.0, 1.5, -0.5)
	car.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT))
	LiftKit.keep(car)


## Lift 3: nothing but its cables, and a bar still jammed in the doors.
func _open_shaft() -> void:
	var x := LiftCore.ACROSS[2]
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	for k in 5:
		var off := Vector3(x - 0.5 + k * 0.17, 0.0, FRONT + 1.7 + 0.06 * (k % 2))
		if k == 3:
			continue
		batch.rod(FurnitureKit.bright_metal(), 0.016, off + Vector3(0.0, 0.25, 0.0), off + Vector3(0.0, Megablock.CEILING, 0.0))
	# One that's come down, in a heap.
	var last := Vector3(x + 0.1, 2.3, FRONT + 1.5)
	for k in 26:
		var a := k * 0.7
		var next := Vector3(x + 0.1 + cos(a) * (0.16 + 0.012 * k), maxf(2.3 - k * 0.22, 0.05 + 0.006 * k), FRONT + 1.5 + sin(a) * (0.14 + 0.01 * k))
		batch.rod(iron, 0.018, last, next)
		last = next
	batch.rod(MegablockKit.rusted_metal(), 0.018, Vector3(x - 0.14, 1.28, FRONT - 0.2), Vector3(x + 0.34, 0.94, FRONT + 0.34))
	batch.bevel_box(iron, Vector3(0.14, 0.2, 0.1), Transform3D(Basis.IDENTITY, Vector3(x - 0.1, 2.3, FRONT + 3.28)), 0.02, false)
	batch.box_at(MegablockKit.glow(LiftKit.RED, 4.0), Vector3(0.08, 0.1, 0.03), Vector3(x - 0.1, 2.3, FRONT + 3.22), false)
	var mesh := batch.build(self, "OpenShaft", false)
	mesh.add_to_group(DrawDistance.KEEP)
	mesh.visibility_range_end = 40.0
	var light := OmniLight3D.new()
	light.light_color = LiftKit.RED
	light.light_energy = 1.5
	light.omni_range = 3.4
	light.position = Vector3(x - 0.1, 2.1, FRONT + 2.6)
	add_child(PracticalLight.make(light, PracticalLight.Kind.NEON))


## The pier between two lifts: a ladder of lamps for the floors, with four
## lit, and the call buttons everyone's tried.
func _between(x: float) -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	batch.bevel_box(iron, Vector3(0.62, 2.5, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, 2.7, FRONT - 0.06)), 0.03, false)
	batch.bevel_box(_steel(), Vector3(0.44, 0.62, 0.14), Transform3D(Basis.IDENTITY, Vector3(x, 1.12, FRONT - 0.07)), 0.03, false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.7, 0.3, 0.05), Vector3(x, 0.2, FRONT - 0.025), false)
	for k in 2:
		batch.cylinder(FurnitureKit.bright_metal(), 0.07, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 1.24 - 0.22 * k, FRONT - 0.15)), true, false, 14)
		batch.cylinder(MegablockKit.flat(Color(0.14, 0.03, 0.02), 0.4), 0.045, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 1.24 - 0.22 * k, FRONT - 0.162)), true, false, 12)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.glow(LiftKit.CYAN, 1.0), Vector3(0.015, 2.3, 0.02), Vector3(x + s * 0.28, 2.7, FRONT - 0.125), false)
	var step := 2.3 / CALLS.size()
	for k in CALLS.size():
		if CALLS[k] == "4":
			batch.box_at(MegablockKit.glow(LiftKit.RED, 1.1), Vector3(0.46, step * 0.94, 0.012), Vector3(x, 3.85 - step * (k + 0.5), FRONT - 0.124), false)
	batch.build(self, "Pier", false)
	for k in CALLS.size():
		var four := CALLS[k] == "4"
		LiftKit.led(self, CALLS[k] + (" ERR" if four else ""), Vector3(x, 3.85 - step * (k + 0.5), FRONT - 0.134), 180.0, 0.14, LiftKit.INK if four else Color(0.62, 0.3, 0.1))


## Ribs and pipes up the wall either end of the lifts.
func _ends() -> void:
	for s: float in [-1.0, 1.0]:
		var batch := MeshBatch.new()
		for k in 2:
			batch.bevel_box(_steel(), Vector3(0.3, Megablock.CEILING, 0.42), Transform3D(Basis.IDENTITY, Vector3(s * (6.45 + k * 0.85), Megablock.CEILING / 2.0, FRONT - 0.2)), 0.05)
		batch.bevel_box(LiftKit.dark(), Vector3(0.5, 2.2, 0.16), Transform3D(Basis.IDENTITY, Vector3(s * 6.87, 1.5, FRONT - 0.1)), 0.03, false)
		for k in 7:
			batch.box_at(MegablockKit.glow(LiftKit.RED if k % 3 == 0 else Color(1.0, 0.6, 0.15), 2.0), Vector3(0.05, 0.03, 0.02), Vector3(s * (6.75 + 0.08 * (k % 4)), 2.3 - 0.1 * (k / 2), FRONT - 0.185), false)
		for k in 3:
			batch.rod(ServiceFittings.rusty(), 0.05, Vector3(s * (6.72 + 0.14 * k), 2.6, FRONT - 0.12), Vector3(s * (6.72 + 0.14 * k), Megablock.CEILING, FRONT - 0.12))
		batch.build(self, "EndRibs")


## The board right across all three, with the words going by.
func _board() -> void:
	var batch := MeshBatch.new()
	batch.bevel_box(LiftKit.dark(), Vector3(12.5, 0.78, 0.4), Transform3D(Basis.IDENTITY, Vector3(0.0, BOARD_Y, FRONT - 0.5)), 0.06, false)
	batch.box_at(LiftKit.void_black(), Vector3(12.2, 0.58, 0.02), Vector3(0.0, BOARD_Y, FRONT - 0.705), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.glow(LiftKit.RED, 1.2), Vector3(12.3, 0.02, 0.02), Vector3(0.0, BOARD_Y + s * 0.33, FRONT - 0.715), false)
		for k in 4:
			batch.rod(LiftKit.dark(), 0.03, Vector3(-5.4 + 3.6 * k, BOARD_Y + 0.35, FRONT - 0.4), Vector3(-5.4 + 3.6 * k, BOARD_Y + 1.1, FRONT))
	batch.build(self, "Board", false)
	var ticker := LedTicker.new()
	ticker.name = "Ticker"
	ticker.fit(0.46, 12.0)
	ticker.message = MESSAGE
	_ticker = ticker
	ticker.modulate = Color(1.0, 0.3, 0.1)
	ticker.position = Vector3(6.0, BOARD_Y, FRONT - 0.72)
	ticker.rotation_degrees.y = 180.0
	add_child(ticker)


## 昇降機, taller than a person, in tubes of which some still work.
func _sign() -> void:
	var batch := MeshBatch.new()
	var pink := MegablockKit.glow(Color(1.0, 0.1, 0.42), 1.5)
	batch.bevel_box(_steel(), Vector3(9.6, 2.3, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, SIGN_Y, FRONT - 0.45)), 0.05, false)
	batch.box_at(LiftKit.void_black(), Vector3(9.3, 2.0, 0.02), Vector3(0.0, SIGN_Y, FRONT - 0.555), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(pink, Vector3(9.4, 0.04, 0.04), Vector3(0.0, SIGN_Y + s * 1.05, FRONT - 0.58), false)
		batch.box_at(pink, Vector3(0.04, 2.1, 0.04), Vector3(s * 4.68, SIGN_Y, FRONT - 0.58), false)
		batch.rod(LiftKit.dark(), 0.05, Vector3(s * 3.6, SIGN_Y + 1.1, FRONT - 0.45), Vector3(s * 3.6, Megablock.CEILING, FRONT - 0.3))
	batch.build(self, "Sign", false)
	for k in 3:
		# The middle one's tubes have gone.
		var lit := k != 1
		LiftKit.lettering(self, "昇降機"[k], Vector3(3.55 - 1.75 * k, SIGN_Y, FRONT - 0.57), 180.0, 1.6, LiftKit.CYAN.lightened(0.25) if lit else Color(0.1, 0.16, 0.18), false, false, lit)
	LiftKit.lettering(self, "居住区行", Vector3(-2.9, SIGN_Y + 0.42, FRONT - 0.57), 180.0, 0.72, Color(1.0, 0.35, 0.55), false, false, true)
	LiftKit.led(self, "HAB LIFTS", Vector3(-2.9, SIGN_Y - 0.45, FRONT - 0.57), 180.0, 0.64, Color(1.0, 0.35, 0.55))
	# What the shafts are cased in, from the boards up into the ceiling.
	for i in LiftCore.ACROSS.size():
		var x := LiftCore.ACROSS[i]
		var riser := MeshBatch.new()
		for s: float in [-1.0, 1.0]:
			riser.bevel_box(_steel(), Vector3(0.34, Megablock.CEILING - PORTAL.y, 0.3), Transform3D(Basis.IDENTITY, Vector3(x + s * 1.42, (Megablock.CEILING + PORTAL.y) / 2.0, FRONT - 0.14)), 0.05, false)
			riser.box_at(MegablockKit.glow(LiftKit.CYAN if i != 2 else LiftKit.RED, 1.0), Vector3(0.03, 1.9, 0.02), Vector3(x + s * 1.42, 8.85, FRONT - 0.3), false)
		for k in 6:
			riser.bevel_box(LiftKit.dark(), Vector3(2.5, 0.14, 0.16), Transform3D(Basis.IDENTITY, Vector3(x, 4.2 + k, FRONT - 0.08)), 0.03, false)
		for k in 3:
			riser.rod(ServiceFittings.rusty() if k != 1 else ServiceFittings.painted(), 0.07, Vector3(x - 0.5 + 0.5 * k, PORTAL.y, FRONT - 0.2), Vector3(x - 0.5 + 0.5 * k, Megablock.CEILING, FRONT - 0.2))
		riser.build(self, "Riser%d" % (i + 1))


# --- The hall ------------------------------------------------------------------

## A working floor: guide lines to the lifts, water where the roof comes in,
## and what people who've slept here leave about.
func _floor() -> void:
	var paint := MeshBatch.new()
	var yellow := MegablockKit.flat(Color(0.4, 0.3, 0.07), 0.85)
	for i in LiftCore.ACROSS.size():
		var x := LiftCore.ACROSS[i]
		for s: float in [-1.0, 1.0]:
			paint.box_at(yellow, Vector3(0.09, 0.004, 2.6), Vector3(x + s * 1.05, 0.004, FRONT - 1.9), false)
		paint.box_at(MegablockKit.hazard_stripes(), Vector3(2.2, 0.006, 0.3), Vector3(x, 0.005, FRONT - 0.72), false)
	paint.build(self, "FloorPaint", false)
	for spec: Array in [
		["puddle", Vector3(1.2, 0.0, 40.4), Vector3(5.2, 0.0, 3.2), 14.0],
		["puddle", Vector3(-1.0, 0.0, 35.2), Vector3(3.4, 0.0, 2.6), 60.0],
		["puddle", Vector3(5.2, 0.0, 41.6), Vector3(2.6, 0.0, 2.0), 110.0],
		["oil", Vector3(-4.2, 0.0, 41.0), Vector3(2.4, 0.0, 2.0), 40.0],
		["dirt", Vector3(3.0, 0.0, 37.0), Vector3(4.0, 0.0, 3.4), 0.0],
	]:
		MegablockKit.decal(self, spec[0], spec[1], spec[2], spec[3])
	MegablockKit.litter(self, Vector3(1.5, 0.0, 38.6), 5.0, 46, 32)
	# Barriers put out on the first morning, and what the second did to them.
	_barrier(Vector3(5.2, 0.0, 42.2), 4.0, false)
	_barrier(Vector3(-2.3, 0.0, 42.7), -74.0, false)
	_barrier(Vector3(-5.0, 0.0, 41.9), 24.0, true)
	GrimeKit.model(self, "WetFloorSign_01", Vector3(1.9, 0.0, 41.5), 160.0)
	# A family's pitch against the wall: three nights of it.
	MegablockKit.rubbish_pile(self, Vector3(7.0, 0.0, 42.8), 0.8, 31)
	_bedding(Vector3(-6.7, 0.0, 40.2), 90.0, Color(0.3, 0.12, 0.13))
	_bedding(Vector3(-6.6, 0.0, 43.0), 76.0, Color(0.12, 0.2, 0.24))
	GrimeKit.model(self, "vintage_suitcase", Vector3(-5.7, 0.0, 43.1), 30.0)
	GrimeKit.model(self, "cardboard_box_01", Vector3(-5.6, 0.0, 40.0), 12.0)
	GrimeKit.model(self, "modified_thermos", Vector3(-5.9, 0.0, 41.0), 0.0, 1.0, false)


func _barrier(pos: Vector3, rot: float, down: bool) -> void:
	var root := Node3D.new()
	root.name = "Barrier"
	root.position = pos
	root.rotation_degrees = Vector3(-84.0 if down else 0.0, rot, 0.0)
	if down:
		root.position.y = 0.06
	add_child(root)
	var batch := MeshBatch.new()
	var steel := FurnitureKit.bright_metal()
	for s: float in [-1.0, 1.0]:
		batch.rod(steel, 0.022, Vector3(s * 1.0, 0.0, 0.0), Vector3(s * 1.0, 1.08, 0.0))
		batch.rod(steel, 0.018, Vector3(s * 0.8, 0.02, -0.26), Vector3(s * 0.8, 0.02, 0.26))
	for y: float in [0.22, 1.08]:
		batch.rod(steel, 0.022, Vector3(-1.0, y, 0.0), Vector3(1.0, y, 0.0))
	for k in 11:
		batch.rod(steel, 0.009, Vector3(-0.84 + 0.168 * k, 0.22, 0.0), Vector3(-0.84 + 0.168 * k, 1.08, 0.0))
	batch.box_at(MegablockKit.flat(Color(0.5, 0.1, 0.05), 0.7), Vector3(1.0, 0.26, 0.015), Vector3(0.0, 0.78, -0.025), false)
	if not down:
		batch.add_solid(Vector3(2.0, 1.1, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, 0.0)))
	batch.build(root, "Bars")
	LiftKit.lettering(root, "立入禁止", Vector3(0.0, 0.78, -0.035), 180.0, 0.19, LiftKit.CREAM)


func _bedding(pos: Vector3, rot: float, blanket: Color) -> void:
	var root := Node3D.new()
	root.name = "Bedding"
	root.position = pos
	root.rotation_degrees.y = rot
	add_child(root)
	var batch := MeshBatch.new()
	batch.bevel_box(MegablockKit.flat(Color(0.3, 0.24, 0.16), 1.0), Vector3(0.8, 0.03, 1.9), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.0)), 0.01, false)
	batch.bevel_box(FurnitureKit.cloth(blanket), Vector3(0.74, 0.1, 1.2), Transform3D(Basis(Vector3.UP, 0.08), Vector3(0.02, 0.08, 0.3)), 0.045, false)
	batch.bevel_box(FurnitureKit.cloth(blanket.lightened(0.1)), Vector3(0.66, 0.1, 0.4), Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.05, 0.15, 0.1)), 0.045, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.4, 0.37, 0.3)), Vector3(0.5, 0.12, 0.3), Transform3D(Basis(Vector3.UP, 0.15), Vector3(0.0, 0.09, -0.72)), 0.05, false)
	batch.build(root, "Bed", false)


func _notices() -> void:
	# In plain sight the whole time: whose badge that is (DraxKit).
	DraxKit.advert(self, Vector3(-7.58, 3.5, 40.6), 90.0, 1.5)
	var advert := DagboreSpot.new()
	advert.name = "DraxAdvert"
	advert.verb = "Look at"
	advert.label = "Advertisement"
	advert.size = Vector3(1.6, 2.4, 2.0)
	advert.marker = Vector3(-0.5, 2.2, 0.0)
	advert.position = Vector3(-6.9, 0.0, 40.6)
	advert.use = func(player: Node) -> void:
		if DialogueState.has_flag(LiftQuest.TECH_FOUND):
			var first := not DialogueState.has_flag(DraxKit.KNOWN)
			DialogueState.set_flag(DraxKit.KNOWN)
			player.emit_signal("message", "Six sides, and a drop hanging out of the bottom. It's the same shape. It's been on this wall the whole time, lit up: DRAX INDUSTRIES. PROUD SUPPLIERS TO HOUSE TAKAHASHI. The family in the picture are breathing in." if first else "DRAX INDUSTRIES. PROUD SUPPLIERS TO HOUSE TAKAHASHI. They're still smiling.")
		else:
			player.emit_signal("message", "DRAX INDUSTRIES. BREATHE EASY. A smiling family in a very clean room, and a green badge. Somebody's drawn moustaches on the children.")
	add_child(advert)
	var z := FRONT - 0.535
	for spec: Array in [
		[Vector3(3.16, 1.75, z), 2.0, "御知らせ", "HAB LIFTS 1, 2, 3\nOUT OF SERVICE\n\nTECHNICAL FAULT\nFLOOR 4 SYSTEMS\n\nENGINEERS HAVE\nBEEN INFORMED"],
		[Vector3(1.33, 1.72, z), -3.0, "御知らせ", "TECHNICAL FAULT\nFLOOR 4 SYSTEMS\n\nRESIDENTS ARE\nREMINDED THAT\nSTAIRS EXIST"],
		[Vector3(-1.34, 1.78, z), 4.0, "", "IF YOU GO UP BY\nFLOOR 3 TAKE\nSOMEBODY WITH YOU\n\nIF THEY SHOOT\nLIE DOWN"],
		[Vector3(-3.17, 1.7, z), -5.0, "尋ね人", "MISSING\nSINCE THE LIFTS\n\nWENT UP TO ASK\nHAS NOT\nCOME DOWN"],
	]:
		LiftKit.notice(self, spec[0], 180.0, spec[1], spec[2], spec[3], Vector2(0.34, 0.48))


## Cable trays and pipes across the ceiling, hung signs, and the picture of
## somewhere better over the office.
func _overhead() -> void:
	var batch := MeshBatch.new()
	for k in 3:
		batch.bevel_box(_steel(), Vector3(15.6, 0.45, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.1, 9.5, 34.4 + 3.6 * k if k < 2 else 42.4)), 0.04, false)
	for k in 4:
		batch.rod(ServiceFittings.rusty(), 0.12 - 0.02 * k, Vector3(0.4 + 0.42 * k, 8.9 + 0.1 * k, 32.6), Vector3(0.4 + 0.42 * k, 8.9 + 0.1 * k, FRONT))
	batch.build(self, "Overhead", false)
	for spec: Array in [
		[Vector3(-2.4, 9.3, 33.2), Vector3(7.6, 8.9, 41.8), 1.1],
		[Vector3(-2.5, 9.2, 39.4), Vector3(6.9, 7.6, FRONT - 0.3), 0.9],
		[Vector3(7.6, 9.1, 34.0), Vector3(-2.6, 9.0, 35.0), 1.3],
	]:
		MegablockKit.cable_run(self, spec[0], spec[1], spec[2], 4)
	_hanging_sign(Vector3(1.9, 0.0, 33.6), "昇降機", "LIFTS", LiftKit.CYAN)
	_advert()
	_mouth_sign()


## Somewhere better, for sale over the office: a tower in the sun, and how to
## get there.
func _advert() -> void:
	var root := Node3D.new()
	root.name = "Advert"
	root.position = Vector3(7.98, 7.35, 36.5)
	root.rotation_degrees.y = -90.0
	add_child(root)
	var batch := MeshBatch.new()
	batch.bevel_box(LiftKit.dark(), Vector3(5.9, 2.9, 0.16), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.09)), 0.05, false)
	batch.box_at(MegablockKit.glow(Color(0.2, 0.03, 0.26), 0.9), Vector3(5.6, 2.6, 0.02), Vector3(0.0, 0.0, 0.175), false)
	# The sun, in slats, behind the towers.
	var sun := MegablockKit.glow(Color(1.0, 0.36, 0.2), 1.2)
	for k in 9:
		var y := -0.72 + 0.18 * k
		var half := sqrt(maxf(0.0, 0.81 - y * y))
		batch.box_at(sun, Vector3(half * 2.0, 0.04 + 0.012 * k, 0.006), Vector3(-1.5, 0.15 + y, 0.19), false)
	var towers := MegablockKit.glow(Color(0.03, 0.01, 0.07), 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 48
	for k in 11:
		var tall := rng.randf_range(0.5, 1.5) if k != 5 else 2.1
		var x := -2.6 + 0.22 * k
		batch.box_at(towers, Vector3(0.2, tall, 0.008), Vector3(x, -1.3 + tall / 2.0, 0.2), false)
		for w in 5:
			if rng.randf() < 0.6:
				batch.box_at(MegablockKit.glow(Color(1.0, 0.75, 0.35), 1.2), Vector3(0.03, 0.03, 0.004), Vector3(x + rng.randf_range(-0.07, 0.07), -1.25 + rng.randf() * (tall - 0.1), 0.206), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.glow(Color(0.8, 0.25, 1.0), 1.5), Vector3(5.7, 0.03, 0.03), Vector3(0.0, s * 1.34, 0.19), false)
	batch.build(root, "Panel", false)
	var pale := Color(1.0, 0.85, 1.0)
	LiftKit.lettering(root, "上層生活", Vector3(1.35, 0.68, 0.19), 0.0, 0.62, pale, false, false, true)
	LiftKit.led(root, "LIVE HIGHER", Vector3(1.35, 0.08, 0.19), 0.0, 0.42, pale)
	LiftKit.led(root, "VISTA HABS  FLOORS 30-48", Vector3(1.35, -0.38, 0.19), 0.0, 0.2, Color(1.0, 0.6, 0.9))
	LiftKit.led(root, "ONLY A LIFT RIDE AWAY", Vector3(1.35, -0.72, 0.19), 0.0, 0.2, Color(0.4, 0.95, 1.0))
	LiftKit.keep(root)


## Over the way in, for finding it from the far side of the atrium.
func _mouth_sign() -> void:
	var batch := MeshBatch.new()
	var at := Vector3(2.9, 8.0, Megablock.SHOP_FRONT)
	batch.bevel_box(LiftKit.dark(), Vector3(5.4, 1.15, 0.2), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, -0.1)), 0.05, false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.glow(LiftKit.CYAN, 1.3), Vector3(5.2, 0.035, 0.03), at + Vector3(0.0, s * 0.5, -0.21), false)
	batch.build(self, "MouthSign", false)
	LiftKit.lettering(self, "昇降機", at + Vector3(1.35, 0.0, -0.21), 180.0, 0.72, LiftKit.CYAN.lightened(0.3), false, false, true)
	LiftKit.led(self, "LIFTS", at + Vector3(-0.9, 0.12, -0.21), 180.0, 0.5, LiftKit.CYAN.lightened(0.3))
	LiftKit.led(self, "OUT OF SERVICE", at + Vector3(-0.9, -0.27, -0.21), 180.0, 0.2, LiftKit.RED)


## A lit box hung off the ceiling beams, read downward from the atrium.
func _hanging_sign(pos: Vector3, kanji: String, english: String, color: Color) -> void:
	var batch := MeshBatch.new()
	var centre := pos + Vector3(0.0, 5.7, 0.0)
	batch.bevel_box(LiftKit.dark(), Vector3(0.9, 2.7, 0.22), Transform3D(Basis.IDENTITY, centre), 0.04, false)
	for s: float in [-1.0, 1.0]:
		batch.rod(LiftKit.dark(), 0.02, centre + Vector3(s * 0.35, 1.3, 0.0), centre + Vector3(s * 0.35, 3.9, 0.0))
		for face: float in [-1.0, 1.0]:
			batch.box_at(MegablockKit.glow(color, 2.6), Vector3(0.025, 2.55, 0.02), centre + Vector3(s * 0.41, 0.0, face * 0.115), false)
	batch.build(self, "HangingSign", false)
	for face: float in [-1.0, 1.0]:
		var rot := 0.0 if face > 0.0 else 180.0
		LiftKit.lettering(self, kanji, centre + Vector3(0.0, 0.2, face * 0.118), rot, 0.66, color.lightened(0.35), true, false, true)
		LiftKit.led(self, english, centre + Vector3(0.0, -1.14, face * 0.118), rot, 0.22, color.lightened(0.35))


## The door to the service stair, chained. It's come up before.
func _stair_door() -> void:
	var batch := MeshBatch.new()
	batch.box_at(MegablockKit.rusted_metal(), Vector3(0.1, 2.3, 1.3), Vector3(-7.62, 1.15, 41.7))
	batch.rod(MegablockKit.flat(Color(0.3, 0.28, 0.25), 0.5, 0.8), 0.03, Vector3(-7.53, 1.4, 41.1), Vector3(-7.53, 1.0, 42.3))
	batch.build(self, "StairDoor")
	UnclaimedKit.words(self, "NO STAIR HERE", Vector3(-7.56, 1.85, 41.7), 90.0, 0.13, LiftCore.YELLOW, UnclaimedKit.STENCIL)


func _lights() -> void:
	for spec: Array in [
		[Vector3(2.6, 3.9, 41.6), Color(1.0, 0.22, 0.1), 5.0, 8.5, PracticalLight.Kind.STEADY],
		[Vector3(-3.2, 3.9, 41.8), Color(1.0, 0.22, 0.1), 4.5, 7.5, PracticalLight.Kind.STEADY],
		[Vector3(1.0, 6.4, 40.6), Color(0.25, 0.75, 1.0), 7.0, 12.0, PracticalLight.Kind.NEON],
		[Vector3(4.6, 7.0, 36.2), Color(0.85, 0.3, 0.95), 2.8, 9.0, PracticalLight.Kind.STEADY],
	]:
		var light := OmniLight3D.new()
		light.light_color = spec[1]
		light.light_energy = spec[2]
		light.omni_range = spec[3]
		light.position = spec[0]
		add_child(PracticalLight.make(light, spec[4]))


# --- Trying them ----------------------------------------------------------------

func _spot(i: int) -> void:
	var spot := DagboreSpot.new()
	spot.name = "Lift%d" % (i + 1)
	spot.verb = ["Try", "Look into", "Look into"][i]
	spot.label = "Lift %d" % (i + 1)
	spot.tag = "OUT OF SERVICE"
	spot.size = Vector3(2.4, 2.4, 1.6)
	spot.marker = Vector3(0.0, 1.5, 0.3)
	spot.position = Vector3(LiftCore.ACROSS[i], 0.0, FRONT - 0.8)
	spot.use = _try.bind(i)
	add_child(spot)


func _try(player: Node, i: int) -> void:
	if i == 0:
		LiftKit.sound(self, "relay_1", Vector3(LiftCore.ACROSS[i] - 2.2, 1.2, FRONT - 0.2), -4.0)
	if i == 1:
		DialogueState.set_flag(SMELL_FLAG)
	if player.has_signal("message"):
		player.emit_signal("message", TRIED[i])
	if i == 1:
		get_tree().call_group(LiftCommotion.GROUP, "note", player)
	var quests := player.get("quests") as QuestLog
	if quests:
		quests.set_stage("get_home", "find_way_up")

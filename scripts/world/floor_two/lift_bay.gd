class_name LiftBay
extends RefCounted
## The lifts' place on Floor 2, behind the Kings' bunks, and the toll they've
## set up in front of it for the day the lifts run. The bay's cut through the
## barrack's back wall (KingsQuarter's "LiftBay"), right over the shafts in
## the ground floor's lobby (LiftCore), so the only way to it is through the
## middle of the barrack and round the barricades:
##
##   out front   sandbags one side, plate and wire the other, a gap between
##   behind it   a concrete barrier across the gap, so nobody runs straight in
##   the wall    a barred gate (KingsGate), the toll man's to open
##   the bay     three empty shafts, barred
##
## The first has a landing for Lift 1 (LiftLanding). The other two are real
## holes with nothing in them: when there are lifts, _shaft() is what to
## replace.
##
## In KingsQuarter's space: +X leads away from the north gallery, and the
## shafts are at z = -LiftCore.ACROSS.

const RECT := Rect2(LiftCore.LOBBY.position.y, -6.6, LiftCore.LOBBY.size.y, LiftCore.LOBBY.size.x)
## The hole in the barrack's back wall (z).
const WAY_IN := Vector2(-1.6, 1.4)
const GATE_KEY := "lift_gate"
const PAID_FLAG := "kings_lift_paid"
const TOLL := 20
## The line the barricades stand on, and the gap in it (z).
const LINE_X := 38.5
const SACKS_X := 38.08
const GAP := Vector2(-1.8, -0.1)
const NOTICE := "Three lift shafts with no lifts in them, going down into the dark. A draught comes up that smells of the ground floor. The Kings have already put up a toll board."
const PIT := 3.4


static func dress(q: KingsQuarter, i: int) -> KingsGate:
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	_back_wall(q, i)
	# Lift 1's own landing, and two dead shafts.
	LiftLanding.place(q, "2", Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(LiftCore.FRONT_Z, 0.0, -LiftCore.ACROSS[0])))
	for k in range(1, LiftCore.ACROSS.size()):
		_shaft(q, i, k)
	_dress_bay(q, i)
	_barricades(q)
	return _gate(q, i)


## The wall the shafts are in, cut round their doorways.
static func _back_wall(q: KingsQuarter, i: int) -> void:
	var x := LiftCore.FRONT_Z
	var doorways: Array[Vector2] = []
	for across in LiftCore.ACROSS:
		doorways.append(Vector2(-across - LiftCore.DOORWAY / 2.0, -across + LiftCore.DOORWAY / 2.0))
	doorways.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var tall := KingsQuarter.HEIGHT
	var out := Basis(Vector3.UP, -PI / 2.0)
	for span in FirstFloor.spans_between(RECT.position.y - 0.15, RECT.end.y + 0.15, doorways):
		var at := Vector3(x, (tall + RoomGrid.ROOF) / 2.0, (span.x + span.y) / 2.0)
		var batch := q.batch_at(i, at)
		batch.box_at(MegablockKit.concrete(), Vector3(RoomGrid.WALL, tall + RoomGrid.ROOF, span.y - span.x), at)
		FloorGrime.coat_wall(batch, Vector2(span.y - span.x, tall), Transform3D(out, Vector3(x - RoomGrid.WALL / 2.0, tall / 2.0, at.z)))
	for gap in doorways:
		var over := tall + RoomGrid.ROOF - LiftCore.DOOR_HEIGHT
		var at := Vector3(x, LiftCore.DOOR_HEIGHT + over / 2.0, (gap.x + gap.y) / 2.0)
		var batch := q.batch_at(i, at)
		batch.box_at(MegablockKit.concrete(), Vector3(RoomGrid.WALL, over, gap.y - gap.x), at)
		FloorGrime.coat_wall(batch, Vector2(gap.y - gap.x, tall - LiftCore.DOOR_HEIGHT), Transform3D(out, Vector3(x - RoomGrid.WALL / 2.0, (tall + LiftCore.DOOR_HEIGHT) / 2.0, at.z)))


## One shaft: a dark hole with its rails and dead cables, a steel surround
## with its number on, and what the Kings have shut it with.
static func _shaft(q: KingsQuarter, i: int, k: int) -> void:
	var z := -LiftCore.ACROSS[k]
	var x := LiftCore.FRONT_Z
	var half := LiftCore.DOORWAY / 2.0
	var batch := q.batch_at(i, Vector3(x, 0.0, z))
	var dark := GrimeMaterials.dirty_concrete(Color(0.24, 0.22, 0.2))
	var black := MegablockKit.flat(Color(0.012, 0.012, 0.014))
	var top := KingsQuarter.HEIGHT + RoomGrid.ROOF
	var tall := top + PIT
	var mid_y := (top - PIT) / 2.0
	var near := x + RoomGrid.WALL / 2.0
	var deep := LiftCore.DEPTH - RoomGrid.WALL / 2.0
	for s: float in [-1.0, 1.0]:
		batch.box_at(dark, Vector3(deep, tall, 0.2), Vector3(near + deep / 2.0, mid_y, z + s * 1.45), false)
	batch.box_at(dark, Vector3(0.2, tall, 3.1), Vector3(near + deep + 0.1, mid_y, z), false)
	for y: float in [top - 0.02, -PIT]:
		batch.box_at(black, Vector3(deep, 0.04, 2.8), Vector3(near + deep / 2.0, y, z), false)
	# Under the sill, where the slab stops.
	batch.box_at(dark, Vector3(0.05, PIT, 2.8), Vector3(near + 0.02, -PIT / 2.0 - 0.02, z), false)
	var rail := MegablockKit.metal_panel(Color(0.34, 0.33, 0.31))
	for s: float in [-1.0, 1.0]:
		batch.box_at(rail, Vector3(0.09, tall, 0.12), Vector3(near + 1.4, mid_y, z + s * 1.3), false)
	for cable in 4:
		var at := Vector3(near + 1.3 + 0.08 * (cable % 2), 0.0, z - 0.3 + cable * 0.17)
		var cut := -PIT if cable != k else 0.7 + 0.4 * k
		batch.rod(FurnitureKit.black_iron(), 0.018, at + Vector3.UP * top, at + Vector3.UP * cut)
	for rung in 9:
		batch.box_at(MegablockKit.rusted_metal(), Vector3(0.06, 0.05, 2.7), Vector3(near + deep - 0.03, -PIT + 0.8 * rung, z), false)
	# The surround.
	var frame := FloorGrime.iron(Color(0.44, 0.41, 0.37))
	var face := x - RoomGrid.WALL / 2.0 - 0.06
	for s: float in [-1.0, 1.0]:
		batch.box_at(frame, Vector3(0.14, LiftCore.DOOR_HEIGHT, 0.26), Vector3(face, LiftCore.DOOR_HEIGHT / 2.0, z + s * (half + 0.11)), false)
	batch.box_at(frame, Vector3(0.14, 0.36, LiftCore.DOORWAY + 0.48), Vector3(face, LiftCore.DOOR_HEIGHT + 0.16, z), false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.3, 0.03, LiftCore.DOORWAY), Vector3(x - 0.04, 0.03, z), false)
	UnclaimedKit.words(q.room_root(i), str(k + 1), Vector3(face - 0.08, LiftCore.DOOR_HEIGHT + 0.16, z), -90.0, 0.21, LiftCore.YELLOW, UnclaimedKit.STENCIL)
	_shut(batch, k, Vector3(x - 0.02, 0.0, z), half)
	batch.add_solid(Vector3(0.2, LiftCore.DOOR_HEIGHT, LiftCore.DOORWAY), Transform3D(Basis.IDENTITY, Vector3(x, LiftCore.DOOR_HEIGHT / 2.0, z)))
	# The call plate, prised off.
	var plate := Vector3(face - 0.03, 1.2, z + half + 0.62)
	batch.box_at(FurnitureKit.gunmetal(), Vector3(0.05, 0.34, 0.18), plate, false)
	batch.rod(MegablockKit.flat(Color(0.35, 0.08, 0.06)), 0.008, plate + Vector3(-0.03, 0.0, 0.0), plate + Vector3(-0.12, -0.3, 0.05))
	batch.rod(MegablockKit.flat(Color(0.1, 0.12, 0.3)), 0.008, plate + Vector3(-0.03, 0.05, 0.03), plate + Vector3(-0.08, -0.22, 0.1))


## The first two behind what's left of their lattice gates, the last with
## bars and boards.
static func _shut(batch: MeshBatch, k: int, foot: Vector3, half: float) -> void:
	var iron := FloorGrime.iron(Color(0.4, 0.35, 0.31))
	if k < 2:
		# The lattice, run out as far as it still goes.
		const FOLDS := 9
		for fold in FOLDS + 1:
			var z := lerpf(-half, half, fold / float(FOLDS))
			batch.box_at(iron, Vector3(0.035, LiftCore.DOOR_HEIGHT - 0.06, 0.03), foot + Vector3(0.0, LiftCore.DOOR_HEIGHT / 2.0, z), false)
			if fold == FOLDS:
				continue
			var step := half * 2.0 / FOLDS
			for y in 5:
				var low := foot + Vector3(-0.02, 0.2 + y * 0.44, z)
				batch.rod(iron, 0.009, low, low + Vector3(0.0, 0.4, step))
				batch.rod(iron, 0.009, low + Vector3(0.02, 0.4, 0.0), low + Vector3(0.02, 0.0, step))
		batch.rod(FurnitureKit.bright_metal(), 0.02, foot + Vector3(-0.06, 1.25, -0.35), foot + Vector3(-0.07, 1.05, 0.0))
		batch.rod(FurnitureKit.bright_metal(), 0.02, foot + Vector3(-0.07, 1.05, 0.0), foot + Vector3(-0.06, 1.3, 0.4))
		return
	for y in 6:
		var tilt := Basis(Vector3.RIGHT, [0.05, -0.08, 0.02, 0.11, -0.04, 0.06][y])
		var wood: Material = Scenery.wood([Color(0.42, 0.32, 0.21), Color(0.3, 0.24, 0.17), Color(0.36, 0.33, 0.28)][y % 3])
		batch.box(wood, Vector3(0.035, 0.22, LiftCore.DOORWAY + 0.3), Transform3D(tilt, foot + Vector3(-0.24, 0.3 + y * 0.37, 0.0)), false)
	for s: float in [-0.6, 0.6]:
		batch.box_at(iron, Vector3(0.05, LiftCore.DOOR_HEIGHT - 0.1, 0.09), foot + Vector3(-0.29, LiftCore.DOOR_HEIGHT / 2.0, s), false)


static func _dress_bay(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var barrack := q.index_of("Barrack")
	q.lamp(i, Vector3(42.9, KingsQuarter.HEIGHT - 0.1, -4.2), KingsQuarter.RED, 1.3, 5.5, PracticalLight.Kind.FLUORESCENT, true)
	q.lamp(i, Vector3(42.9, KingsQuarter.HEIGHT - 0.1, 3.6), KingsQuarter.SODIUM, 1.2, 5.5, PracticalLight.Kind.STEADY, true)
	# They're ready for the money: a table, a tin, a stool, somebody's sums.
	FurnitureKit.steel_table(room, Vector3(42.0, 0.0, -3.6), 90.0, Vector2(1.3, 0.6), Color(0.42, 0.38, 0.32))
	GrimeKit.model(room, "metal_stool_02", Vector3(42.9, 0.0, -3.5), 30.0)
	GrimeKit.model(room, "russian_food_cans_01", Vector3(42.0, 0.78, -4.0), 20.0, 1.0, false)
	q.stash(i, "lift toll tin", "A paint tin with a slot cut in the lid and LIFTS on it. There aren't any lifts. Somebody's paid in anyway.", {"imperial_kin": 17}, Vector3(42.0, 0.78, -3.3))
	MegablockKit.crate(room, Vector3(42.1, 0.0, 5.6), 8.0, "military")
	MegablockKit.crate(room, Vector3(42.1, 0.62, 5.6), 24.0, "plastic")
	GrimeKit.model(room, "old_tyre", Vector3(42.2, 0.0, 4.3), 0.0)
	GrimeKit.model(room, "trashbag", Vector3(43.8, 0.0, -2.3), 60.0)
	MegablockKit.litter(room, Vector3(42.9, 0.03, 0.0), 2.6, 26, 2501)
	MegablockKit.decal(room, "oil", Vector3(43.4, 0.05, 0.3), Vector3(1.7, 0.0, 1.5), 40.0)
	q.mark(i, "kings_crown", Vector3(42.9, 1.75, RECT.position.y), Vector2(1.7, 1.53), 0.0)
	q.mark(i, "leak", Vector3(42.7, 2.0, RECT.end.y), Vector2(1.5, 1.8), 180.0)
	q.painted(i, "kings_lift_up", Vector3(44.4, 1.75, 2.25), 1.5, -90.0)
	q.painted(barrack, "kings_lift_soon", Vector3(41.4, 1.75, -3.0), 1.7, -90.0)
	q.hook(i, "atmo_dust", Vector3(42.9, 1.6, 0.0), {"extents": q.world_extents(Vector3(1.4, 1.5, 6.0)), "strength": 0.7})
	q.hook(i, "atmo_drip", Vector3(43.4, 3.0, -1.4))
	FloorGrime.strew(q, i, RECT.grow(-0.35), 34, 2502)
	FloorGrime.cables(q, i, RECT.grow(-0.35), 2, 2503)
	var look := DagboreSpot.new()
	look.name = "Shafts"
	look.verb = "Look down"
	look.label = "Lift shafts"
	look.size = Vector3(1.2, 2.2, 2.4)
	look.position = Vector3(43.6, 0.0, 0.0)
	look.marker = Vector3(0.6, 1.3, 0.0)
	look.use = func(player: Node) -> void: player.message.emit(NOTICE if not DialogueState.has_flag(LiftStops.RUNNING) else "One shaft with a lift in it, which is one more than there was. The Kings' toll board has had a second nought painted on, and then painted out again.")
	room.add_child(look)


## In the barrack, across the only way to it.
static func _barricades(q: KingsQuarter) -> void:
	var i := q.index_of("Barrack")
	var room := q.room_root(i)
	var batch := q.batch_at(i, Vector3(LINE_X, 0.0, -1.0))
	var iron := FurnitureKit.black_iron()
	# In front of the end of the old party wall, not through it.
	var bags: Array[Vector3] = [Vector3(SACKS_X, 0.0, -4.0), Vector3(SACKS_X, 0.0, GAP.x - 0.15)]
	BrutalistKit.sandbags(batch, bags[0], bags[1], 4)
	BrutalistKit.sandbag_wire(batch, bags[0], bags[1], 4)
	FurnitureKit.plate_barricade(room, Vector3(LINE_X, 0.0, 0.9), -90.0, 2.0, 1.75, 61)
	BrutalistKit.spikes(batch, Vector3(LINE_X - 0.12, 0.35, 0.0), Vector3(LINE_X - 0.12, 0.35, 1.8), Vector3(-0.4, 0.18, 0.0), 0.3)
	FurnitureKit.jersey_barrier(room, Vector3(40.45, 0.0, -1.2), 90.0, 1.6)
	# The board over the gap, on two posts of scaffold.
	var board := Vector3(LINE_X, 2.62, (GAP.x + GAP.y) / 2.0)
	for z: float in [GAP.x - 0.12, GAP.y + 0.05]:
		batch.rod(MegablockKit.rusted_metal(), 0.045, Vector3(LINE_X, 0.0, z), Vector3(LINE_X, KingsQuarter.HEIGHT, z))
		batch.add_solid(Vector3(0.12, 2.2, 0.12), Transform3D(Basis.IDENTITY, Vector3(LINE_X, 1.1, z)))
	batch.bevel_box(MegablockKit.metal_panel(Color(0.2, 0.18, 0.15)), Vector3(0.05, 0.86, 2.3), Transform3D(Basis(Vector3.RIGHT, 0.02), board), 0.01, false)
	for z: float in [-0.9, 0.9]:
		batch.rod(iron, 0.014, board + Vector3(0.0, 0.4, z), Vector3(board.x, KingsQuarter.HEIGHT, board.z + z))
	var words := RoomGrid.painted_size("kings_lift_toll", 2.05)
	MegablockKit.wall_decal(room, "kings_lift_toll", board + Vector3(-0.045, 0.0, 0.0), words, -90.0)
	# What he takes it on, and the light in your eyes while he does.
	MegablockKit.crate(room, Vector3(40.95, 0.0, -2.5), 4.0, "military")
	batch.cylinder(MegablockKit.metal_panel(Color(0.5, 0.42, 0.2)), 0.11, 0.2, Transform3D(Basis.IDENTITY, Vector3(40.85, 0.72, -2.42)), true)
	FurnitureKit.floodlight(room, Vector3(40.9, 0.0, 1.62), -90.0, Color(1.0, 0.9, 0.7), 12.0, false)
	FurnitureKit.banner(room, Vector3(41.2, 3.0, 1.75), -90.0, Color(0.38, 0.05, 0.05), Color(0.9, 0.65, 0.2), 0.7, 1.9, "KK")
	q.lamp(i, Vector3(39.8, KingsQuarter.HEIGHT - 0.1, -0.9), KingsQuarter.SODIUM, 1.4, 5.0, PracticalLight.Kind.STEADY, true)
	MegablockKit.decal(room, "dirt", Vector3(39.4, 0.05, -0.4), Vector3(2.4, 0.0, 2.6), 15.0)


## The gate in the wall, with plate welded across the rest of the hole.
static func _gate(q: KingsQuarter, i: int) -> KingsGate:
	var gate := KingsGate.new()
	gate.name = "LiftGate"
	gate.state_key = GATE_KEY
	gate.title = "Lift toll gate"
	gate.lock_level = 3
	gate.key_flag = PAID_FLAG
	gate.wide = 1.42
	gate.high = 2.25
	# Hung on the far side of the hole, and folds back flat on the bay's wall.
	gate.swing = -2.98
	gate.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(41.64, 0.0, WAY_IN.y - 0.16))
	q.add_child(gate)
	var batch := q.batch_at(i, Vector3(41.6, 0.0, -0.8))
	var fixed := Vector2(WAY_IN.x + 0.14, WAY_IN.y - 0.16 - gate.wide - 0.03)
	var mid := (fixed.x + fixed.y) / 2.0
	var wide := fixed.y - fixed.x
	for k in 3:
		var sheet: Material = GrimeMaterials.rusted_metal() if k != 1 else MegablockKit.metal_panel(Color(0.32, 0.3, 0.27))
		batch.box(sheet, Vector3(0.03, 0.9, wide + 0.05), Transform3D(Basis(Vector3.RIGHT, [0.02, -0.03, 0.02][k]), Vector3(41.6 + 0.03 * (k % 2), 0.42 + k * 0.8, mid)), false)
	batch.box_at(FurnitureKit.black_iron(), Vector3(0.09, 2.5, 0.09), Vector3(41.64, 1.25, fixed.y), false)
	batch.add_solid(Vector3(0.14, 2.5, wide), Transform3D(Basis.IDENTITY, Vector3(41.62, 1.25, mid)))
	BrutalistKit.crown_tag(batch, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(41.55, 1.35, mid)), 0.7)
	return gate

class_name KingsDistillery
extends Node3D
## The old Happy Heights distillery, two floors high behind the east fronts
## of Floor 2 (KingsQuarter). The corp's copper is still here; what comes out
## of it now is Kronos. The King holds court on a dais at the back, his cooks
## work four small labs down the one side (KingsLabs), and there are guards on the gate,
## the floor and the King (KingsCrew).
##
## The way in's through the gate off the east gallery, past the enforcers on
## it. There's another: the delivery door off the back alley (BACK_DOOR),
## which has a security lock on it (lockpick, level 3) and nobody watching.
## Whether that's been picked is kept in FloorTwo.state.
##
## If its power's gone to run the lift (LiftPower), the lamps are out and the
## stills are cold, and it's as dark as that while you're in it.

const HEIGHT := KingsQuarter.STILL_HEIGHT
const COPPER := Color(0.62, 0.34, 0.19)
const LIQUOR := Color(1.0, 0.5, 0.1)
const BACK_LOCK := 3
const BACK_KEY := "back_door"
## The King's dais, and where he stands on it (KingsQuarter's space).
const DAIS := Rect2(-4.8, 39.9, 8.4, 4.2)
const DAIS_Y := 0.45
const KING_AT := Vector3(-0.6, DAIS_Y, 40.9)
const STILLS: Array[Vector3] = [Vector3(-13.6, 0.0, 26.8), Vector3(-13.6, 0.0, 32.4), Vector3(-13.6, 0.0, 38.0)]
const VATS: Array[Vector3] = [Vector3(-7.6, 0.0, 27.4), Vector3(-7.6, 0.0, 31.8), Vector3(-7.6, 0.0, 36.2)]
## The labs (KingsLabs): where each starts along Z. They're LAB.y deep, from x LAB_X to
## the wall.
const LABS: Array[float] = [22.4, 26.9, 31.4, 35.9]
const LAB_X := 3.8
const LAB := Vector2(4.45, 4.1)
## How dark it gets in here with the power gone (Atmosphere.gloom).
const POWER_GONE := 0.8

var back_lock: DagboreSpot
var _q: KingsQuarter
var _leaf: AnimatableBody3D
var _dark := 0.0


func _ready() -> void:
	set_process(KingsLabs.is_dark())


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player == null or _q == null:
		return
	var at := _q.to_local(player.global_position)
	var inside := absf(at.y - 1.0) < HEIGHT and KingsQuarter.DISTILLERY.has_point(Vector2(at.x, at.z))
	var to := move_toward(_dark, POWER_GONE if inside else 0.0, delta * 0.9)
	if to != _dark:
		_dark = to
		_set_gloom(_dark)


func _exit_tree() -> void:
	if _dark > 0.0:
		_set_gloom(0.0)


func _set_gloom(amount: float) -> void:
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.set_gloom(amount)


func dress(q: KingsQuarter, i: int) -> void:
	_q = q
	q.shell(i, GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT))
	for at: Vector3 in STILLS:
		_still(q, i, at)
	for at: Vector3 in VATS:
		_vat(q, i, at)
	for k in LABS.size():
		KingsLabs.build(q, i, k)
	_casks(q, i)
	_dais(q, i)
	_gate(q, i)
	_overhead(q, i)
	_walls(q, i)
	_stores(q, i)
	_bunks(q, i)
	_back_door()
	_filth(q, i)


## Everything that's been spilled, dropped and never picked up.
static func _filth(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	FloorGrime.strew(q, i, KingsQuarter.DISTILLERY.grow(-0.4), 170, 2301)
	FloorGrime.strew(q, i, Rect2(LAB_X, LABS[0], LAB.x, 18.0), 60, 2302)
	for k in 6:
		var at: Vector2 = [Vector2(-0.6, 30.0), Vector2(-8.4, 36.6), Vector2(6.0, 24.6), Vector2(6.0, 33.6), Vector2(-14.0, 42.4), Vector2(2.4, 38.0)][k]
		MegablockKit.litter(room, Vector3(at.x, 0.03, at.y), 2.8, 24, 2310 + k)
		MegablockKit.decal(room, ["oil", "puddle", "dirt"][k % 3], Vector3(at.x + 0.6, 0.05, at.y - 0.8), Vector3(3.0, 0.0, 2.3), k * 67.0)
	MegablockKit.rubbish_pile(room, Vector3(-18.6, 0.0, 22.6), 0.9, 2320)
	FloorGrime.cables(q, i, Rect2(-19.2, 22.0, 27.0, 21.8), 6, 2321)


# --- Copper ------------------------------------------------------------------------------

## A pot still on a brick firebox: pot, shoulder and swan neck, an arm over
## to a condenser by the wall, and the run-off into a barrel.
static func _still(q: KingsQuarter, i: int, at: Vector3) -> void:
	var batch := q.batch_at(i, at)
	var copper := MegablockKit.flat(COPPER, 0.32, 0.85)
	var iron := FurnitureKit.black_iron()
	batch.cylinder(MegablockKit.flat(Color(0.3, 0.15, 0.11), 0.95), 1.65, 0.9, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.45, 0.0)), true, true, 20)
	for y: float in [0.12, 0.8]:
		batch.cylinder(iron, 1.68, 0.08, Transform3D(Basis.IDENTITY, at + Vector3(0.0, y, 0.0)), false, false, 20)
	# The fire, seen through its door.
	batch.box_at(iron, Vector3(0.12, 0.62, 0.8), at + Vector3(1.64, 0.42, 0.0), false)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.36, 0.08), 3.0), Vector3(0.03, 0.14, 0.56), at + Vector3(1.71, 0.3, 0.0), false)
	batch.lathe(copper, PackedVector2Array([Vector2(1.45, 0.9), Vector2(1.52, 1.3), Vector2(1.5, 1.8), Vector2(1.32, 2.2), Vector2(0.95, 2.55), Vector2(0.6, 2.85), Vector2(0.42, 3.3), Vector2(0.36, 4.0), Vector2(0.3, 4.7), Vector2(0.3, 4.9)]), Transform3D(Basis.IDENTITY, at), 24)
	batch.add_solid(Vector3(2.1, 2.0, 2.1), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.6, 0.0)))
	for y: float in [1.55, 2.86]:
		var r := 1.54 if y < 2.0 else 0.62
		batch.cylinder(iron, r, 0.07, Transform3D(Basis.IDENTITY, at + Vector3(0.0, y, 0.0)), false, false, 24)
		for k in 16:
			var a := TAU * k / 16.0
			batch.cylinder(FurnitureKit.bright_metal(), 0.025, 0.1, Transform3D(Basis.IDENTITY, at + Vector3(cos(a) * r, y, sin(a) * r)), true, false, 6)
	# A manhole, a sight glass with the wrong colour in it, a gauge.
	batch.cylinder(copper, 0.28, 0.08, Transform3D(Basis(Vector3.BACK, -PI / 2.0 + 0.35), at + Vector3(1.28, 2.1, 0.0)), true)
	batch.cylinder(MegablockKit.glow(LIQUOR, 2.2), 0.1, 0.06, Transform3D(Basis(Vector3.BACK, PI / 2.0), at + Vector3(0.4, 3.6, 0.0)), true)
	batch.cylinder(MegablockKit.flat(Color(0.85, 0.82, 0.7), 0.5), 0.12, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), at + Vector3(1.52, 1.62, 0.55)), true)
	# Over the top and down to the condenser.
	var bend: Array[Vector3] = [Vector3(0.0, 4.85, 0.0), Vector3(-0.12, 5.25, 0.0), Vector3(-0.5, 5.45, 0.0), Vector3(-3.4, 5.1, 0.0), Vector3(-3.75, 4.95, 0.0), Vector3(-3.9, 4.5, 0.0)]
	for k in bend.size() - 1:
		batch.rod(copper, 0.29 - k * 0.03, at + bend[k], at + bend[k + 1], true)
	var cond := at + Vector3(-3.9, 0.0, 0.0)
	batch.cylinder(copper, 0.46, 3.4, Transform3D(Basis.IDENTITY, cond + Vector3(0.0, 2.8, 0.0)), true, false, 16)
	batch.cylinder(iron, 0.5, 0.1, Transform3D(Basis.IDENTITY, cond + Vector3(0.0, 1.2, 0.0)), true)
	batch.cylinder(iron, 0.5, 0.1, Transform3D(Basis.IDENTITY, cond + Vector3(0.0, 4.4, 0.0)), true)
	for k in 4:
		var a := TAU * k / 4.0 + 0.6
		batch.rod(iron, 0.05, cond + Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42), cond + Vector3(cos(a) * 0.42, 1.2, sin(a) * 0.42))
	batch.rod(copper, 0.04, cond + Vector3(0.0, 1.2, 0.0), cond + Vector3(0.0, 0.95, 0.0))
	batch.cylinder(MegablockKit.glow(LIQUOR, 1.8), 0.02, 0.4, Transform3D(Basis.IDENTITY, cond + Vector3(0.0, 0.8, 0.0)), false, false, 6)
	batch.cylinder(FurnitureKit.bright_metal(), 0.3, 0.55, Transform3D(Basis.IDENTITY, cond + Vector3(0.0, 0.28, 0.0)), false, false)
	batch.cylinder(MegablockKit.glow(LIQUOR, 1.4), 0.28, 0.02, Transform3D(Basis.IDENTITY, cond + Vector3(0.0, 0.48, 0.0)), true)
	batch.add_solid(Vector3(1.0, 4.4, 1.0), Transform3D(Basis.IDENTITY, cond + Vector3(0.0, 2.2, 0.0)))
	if not KingsLabs.is_dark():
		q.glow_light(i, at + Vector3(2.6, 0.7, 0.0), Color(1.0, 0.45, 0.15), 1.5, 5.0, PracticalLight.Kind.FIRE)
	q.hook(i, "atmo_steam_vent", at + Vector3(0.5, 4.4, 0.3), {"direction": Vector3.UP, "strength": 0.4})


## An open vat, the old washbacks, full of something amber that turns over by
## itself.
static func _vat(q: KingsQuarter, i: int, at: Vector3) -> void:
	var batch := q.batch_at(i, at)
	var staves := Scenery.wood(Color(0.34, 0.24, 0.16))
	batch.lathe(staves, PackedVector2Array([Vector2(1.22, 0.0), Vector2(1.36, 1.5), Vector2(1.36, 1.55), Vector2(1.26, 1.55), Vector2(1.24, 1.2)]), Transform3D(Basis.IDENTITY, at), 24)
	for y: float in [0.25, 0.8, 1.35]:
		batch.cylinder(FurnitureKit.black_iron(), 1.245 + y * 0.09, 0.07, Transform3D(Basis.IDENTITY, at + Vector3(0.0, y, 0.0)), false, false, 24)
	batch.cylinder(MegablockKit.glow(LIQUOR, 1.5), 1.25, 0.02, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.38, 0.0)), true, false, 24)
	# Scum and bubbles on top.
	for k in 26:
		var a := k * 2.399
		var spot := at + Vector3(cos(a), 0.0, sin(a)) * 1.1 * sqrt(k / 26.0) + Vector3.UP * 1.39
		batch.cylinder(MegablockKit.flat(Color(1.0, 0.78, 0.42), 0.3) if k % 3 else MegablockKit.glow(Color(1.0, 0.7, 0.3), 2.5), 0.03 + 0.03 * (k % 4), 0.03, Transform3D(Basis.IDENTITY, spot), true, false, 8)
	# The paddle, on a bar across.
	batch.rod(FurnitureKit.black_iron(), 0.05, at + Vector3(0.0, 1.62, -1.4), at + Vector3(0.0, 1.62, 1.4), true)
	batch.rod(FurnitureKit.bright_metal(), 0.035, at + Vector3(0.0, 1.62, 0.2), at + Vector3(0.45, 1.3, 0.5))
	batch.cylinder(FurnitureKit.gunmetal(), 0.16, 0.3, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.8, 0.2)), true)
	batch.add_solid(Vector3(2.0, 1.7, 2.0), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.85, 0.0)))
	batch.add_solid(Vector3(2.0, 1.7, 2.0), Transform3D(Basis(Vector3.UP, PI / 4.0), at + Vector3(0.0, 0.85, 0.0)))
	MegablockKit.decal(q.room_root(i), "puddle", at + Vector3(1.5, 0.05, 0.6), Vector3(1.6, 0.0, 1.3), at.z * 30.0)
	q.glow_light(i, at + Vector3(0.0, 2.3, 0.0), BrutalistKit.KRONOS_AMBER, 0.5 if KingsLabs.is_dark() else 1.7, 5.5)
	q.hook(i, "atmo_steam_vent", at + Vector3(0.0, 1.5, 0.0), {"direction": Vector3.UP, "strength": 0.5})


## Casks from when this place made something you'd want to drink, on their
## sides in a rack along the front wall.
static func _casks(q: KingsQuarter, i: int) -> void:
	var wood := Scenery.wood(Color(0.4, 0.28, 0.18))
	var iron := FurnitureKit.black_iron()
	var barrel := PackedVector2Array([Vector2(0.0, -0.45), Vector2(0.27, -0.45), Vector2(0.33, -0.22), Vector2(0.355, 0.0), Vector2(0.33, 0.22), Vector2(0.27, 0.45), Vector2(0.0, 0.45)])
	for k in 15:
		var at := Vector3(-18.6 + k * 0.92, 0.0, 22.35)
		var batch := q.batch_at(i, at)
		for row in 3:
			if (k * 5 + row * 3) % 11 == 0:
				continue
			var lie := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.55 + row * 0.92, 0.0))
			batch.lathe(wood, barrel, lie, 14)
			for hoop: float in [-0.3, 0.3]:
				batch.cylinder(iron, 0.325, 0.05, lie * Transform3D(Basis.IDENTITY, Vector3(0.0, hoop, 0.0)), false, false, 14)
	for row in 3:
		for z: float in [22.1, 22.65]:
			for half in 2:
				var mid := Vector3(-15.2 + half * 6.5, 0.17 + row * 0.92, z)
				q.batch_at(i, mid).box_at(iron, Vector3(6.6, 0.08, 0.08), mid, false)
	for k in 6:
		var post := Vector3(-19.1 + k * 2.74, 1.45, 22.38)
		q.batch_at(i, post).box_at(iron, Vector3(0.08, 2.9, 0.75), post, false)
	q.batch_at(i, Vector3(-12.2, 0.0, 22.4)).add_solid(Vector3(14.0, 3.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(-12.2, 1.5, 22.3)))


# --- Pins --------------------------------------------------------------------------------

## Kronos, ready to go: `count` pairs of amber pins with brass caps stood in a
## steel rack on `xform`'s origin, along its X.
static func pin_rack(batch: MeshBatch, xform: Transform3D, count: int) -> void:
	var glow := MegablockKit.glow(BrutalistKit.KRONOS_AMBER, 1.8)
	var brass := MegablockKit.flat(Color(0.72, 0.52, 0.2), 0.35, 0.8)
	var steel := FurnitureKit.gunmetal()
	var wide := count * 0.06 + 0.04
	for y: float in [0.012, 0.07]:
		batch.box(steel, Vector3(wide, 0.012, 0.15), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false)
	for side: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.012, 0.08, 0.15), xform * Transform3D(Basis.IDENTITY, Vector3(side * wide / 2.0, 0.04, 0.0)), false)
	for n in count * 2:
		var at := Vector3((n / 2 - (count - 1) / 2.0) * 0.06, 0.0, -0.035 if n % 2 == 0 else 0.035)
		batch.cylinder(glow, 0.016, 0.11, xform * Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.075, 0.0)), false, false, 6)
		batch.cylinder(brass, 0.018, 0.025, xform * Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.14, 0.0)), true, false, 6)


# --- The King's end ------------------------------------------------------------------------

## A dais of cast concrete with a throne on it, welded out of weight plates.
static func _dais(q: KingsQuarter, i: int) -> void:
	var c := Vector3(DAIS.get_center().x, 0.0, DAIS.get_center().y)
	var batch := q.batch_at(i, c)
	var room := q.room_root(i)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(DAIS.size.x, DAIS_Y, DAIS.size.y), Transform3D(Basis.IDENTITY, c + Vector3(0.0, DAIS_Y / 2.0, 0.0)), 0.04)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(DAIS.size.x - 0.1, 0.08, 0.02), c + Vector3(0.0, DAIS_Y - 0.08, -DAIS.size.y / 2.0 - 0.01), false)
	for k in 2:
		batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(3.6, DAIS_Y * (2 - k) / 3.0, 0.4), Transform3D(Basis.IDENTITY, Vector3(c.x, DAIS_Y * (2 - k) / 6.0, DAIS.position.y - 0.2 - k * 0.38)), 0.02, false)
	# A ramp's worth of collision under the steps, so nobody trips on them.
	batch.add_solid(Vector3(3.6, 0.1, 1.05), Transform3D(Basis(Vector3.RIGHT, -atan2(DAIS_Y, 0.95)), Vector3(c.x, DAIS_Y / 2.0 - 0.045, DAIS.position.y - 0.47)))
	FurnitureKit.rug(room, Vector3(c.x, 0.0, 35.6), Vector2(2.2, 6.4), 0.0, Color(0.17, 0.03, 0.03), Color(0.42, 0.3, 0.11))
	FurnitureKit.rug(room, Vector3(c.x, DAIS_Y, 41.2), Vector2(3.4, 2.2), 0.0, Color(0.17, 0.03, 0.03), Color(0.42, 0.3, 0.11))
	# The throne faces the gate.
	var seat := Vector3(c.x, DAIS_Y, 42.75)
	var iron := FurnitureKit.black_iron()
	for side: float in [-1.0, 1.0]:
		for k in 5:
			BrutalistKit.weight_plate(batch, Transform3D(Basis(Vector3.UP, PI / 2.0), seat + Vector3(side * (0.62 + k * 0.055), 0.36, 0.0)), 0.36 - (k % 2) * 0.03)
		batch.bevel_box(iron, Vector3(0.24, 0.1, 1.0), Transform3D(Basis.IDENTITY, seat + Vector3(side * 0.72, 0.78, 0.0)), 0.02, false)
		batch.rod(FurnitureKit.bright_metal(), 0.05, seat + Vector3(side * 0.72, 0.0, 0.45), seat + Vector3(side * 0.95, 2.7, 0.62), true)
		for k in 3:
			BrutalistKit.weight_plate(batch, Transform3D(Basis(Vector3.UP, side * 0.2), seat + Vector3(side * (0.92 + k * 0.03), 2.0 + k * 0.42, 0.55)), 0.34 - k * 0.07)
	batch.bevel_box(FurnitureKit.vinyl(Color(0.33, 0.06, 0.05)), Vector3(1.15, 0.2, 0.95), Transform3D(Basis.IDENTITY, seat + Vector3(0.0, 0.52, 0.0)), 0.06, false)
	batch.bevel_box(iron, Vector3(1.15, 0.42, 0.9), Transform3D(Basis.IDENTITY, seat + Vector3(0.0, 0.21, 0.0)), 0.02, false)
	batch.bevel_box(FurnitureKit.vinyl(Color(0.33, 0.06, 0.05)), Vector3(1.1, 1.2, 0.16), Transform3D(Basis(Vector3.RIGHT, 0.12), seat + Vector3(0.0, 1.25, 0.48)), 0.06, false)
	for k in 5:
		var a := (k - 2) * 0.32
		BrutalistKit.weight_plate(batch, Transform3D(Basis.IDENTITY, seat + Vector3(sin(a) * 0.85, 1.75 + cos(a) * 0.5, 0.62 + (k % 2) * 0.05)), 0.3)
	batch.add_solid(Vector3(1.9, 2.4, 1.1), Transform3D(Basis.IDENTITY, seat + Vector3(0.0, 1.2, 0.1)))
	# His own supply, either side, and hoses up to the throne.
	for side: float in [-1.0, 1.0]:
		var tank := seat + Vector3(side * 1.75, 0.0, 0.3)
		BrutalistKit.kronos_tank(batch, Transform3D(Basis.IDENTITY, tank), 1.7)
		batch.rod(FurnitureKit.black_iron(), 0.025, tank + Vector3(0.0, 1.7, 0.0), seat + Vector3(side * 0.8, 1.5, 0.5))
		batch.add_solid(Vector3(0.55, 1.7, 0.55), Transform3D(Basis.IDENTITY, tank + Vector3(0.0, 0.85, 0.0)))
		FurnitureKit.banner(room, Vector3(c.x + side * 3.0, 5.4, 44.15), 180.0, Color(0.38, 0.05, 0.05), Color(0.9, 0.65, 0.2), 1.5, 3.6, "KK")
	q.mark(i, "kings_crown", Vector3(c.x, 5.0, 44.4), Vector2(3.4, 3.05), 180.0)
	var spot := SpotLight3D.new()
	spot.name = "ThroneLight"
	spot.light_color = Color(1.0, 0.72, 0.38)
	spot.light_energy = 5.0
	spot.spot_range = 9.0
	spot.spot_angle = 34.0
	spot.position = Vector3(c.x, 6.4, 38.6)
	room.add_child(spot)
	spot.transform = Transform3D(Basis.looking_at(Vector3(c.x, 1.0, 41.8) - spot.position), spot.position)
	batch.cylinder(iron, 0.2, 0.4, Transform3D(Basis(Vector3.RIGHT, -0.95), spot.position), true)


## The gate off the gallery, seen from inside: sandbags, wire and a camera.
static func _gate(q: KingsQuarter, i: int) -> void:
	var batch := q.batch_at(i, Vector3(-0.6, 0.0, 23.0))
	for side: float in [-1.0, 1.0]:
		var x := -0.6 + side * 2.7
		BrutalistKit.sandbags(batch, Vector3(x - 0.7, 0.0, 24.6), Vector3(x + 0.7, 0.0, 24.6), 4)
		BrutalistKit.sandbag_wire(batch, Vector3(x - 0.7, 0.0, 24.6), Vector3(x + 0.7, 0.0, 24.6), 4)
		# The leaves, slid back against the wall inside.
		batch.box_at(MegablockKit.metal_panel(Color(0.36, 0.3, 0.26)), Vector3(1.9, 2.5, 0.1), Vector3(-0.6 + side * 3.0, 1.25, 21.68), false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(1.9, 0.22, 0.02), Vector3(-0.6 + side * 3.0, 0.35, 21.74), false)
	batch.box_at(FurnitureKit.black_iron(), Vector3(9.4, 0.12, 0.14), Vector3(-0.6, 2.62, 21.7), false)
	GrimeKit.security_camera(q.room_root(i), Vector3(1.9, 3.4, 21.65), 0.0)
	q.painted(i, "kings_heavier", Vector3(-0.6, 3.35, 21.4), 4.6, 0.0)


## Girders, the duct from the labs' hoods, pipes and hanging lamps.
static func _overhead(q: KingsQuarter, i: int) -> void:
	var r := KingsQuarter.DISTILLERY
	for z: float in [25.2, 30.0, 34.8, 39.6]:
		for half in 3:
			var from := Vector3(r.position.x + 0.2 + half * 9.2, HEIGHT - 0.35, z)
			BrutalistKit.girder(q.batch_at(i, from + Vector3(4.0, 0.0, 0.0)), from, from + Vector3(9.2, 0.0, 0.0), 0.5, false)
	var steel := MegablockKit.metal_panel(Color(0.42, 0.4, 0.37))
	for half in 2:
		var z := 22.0 + half * 11.0
		var duct := q.batch_at(i, Vector3(7.7, 0.0, z + 5.0))
		duct.box_at(steel, Vector3(0.7, 0.6, 11.0), Vector3(7.7, 5.6, z + 5.5), false)
		for k in 4:
			duct.box_at(FurnitureKit.black_iron(), Vector3(0.76, 0.66, 0.06), Vector3(7.7, 5.6, z + 1.0 + k * 2.9), false)
		var pipes := q.batch_at(i, Vector3(-9.6, 0.0, z + 5.0))
		pipes.rod(MegablockKit.flat(COPPER, 0.4, 0.8), 0.07, Vector3(-9.6, 5.2, z), Vector3(-9.6, 5.2, z + 11.0))
		pipes.rod(MegablockKit.rusted_metal(), 0.14, Vector3(-10.0, 5.5, z), Vector3(-10.0, 5.5, z + 11.0))
	for at: Vector3 in VATS:
		q.batch_at(i, at).rod(MegablockKit.flat(COPPER, 0.4, 0.8), 0.05, at + Vector3(-2.0, 5.2, 0.0), at + Vector3(-0.6, 5.2, 0.0))
		q.batch_at(i, at).rod(MegablockKit.flat(COPPER, 0.4, 0.8), 0.05, at + Vector3(-0.6, 5.2, 0.0), at + Vector3(-0.6, 2.1, 0.0), true)
	for at: Vector3 in [Vector3(-0.6, HEIGHT, 27.0), Vector3(-0.6, HEIGHT, 33.2), Vector3(-10.6, HEIGHT, 24.6), Vector3(-10.6, HEIGHT, 41.0), Vector3(6.4, HEIGHT, 42.0)]:
		if not KingsLabs.is_dark():
			FurnitureKit.pendant_lamp(q.room_root(i), at, 2.6, KingsQuarter.SODIUM, 1.9, 9.0)
	if KingsLabs.is_dark():
		# The battery light over the way out, and what the vats give off.
		q.glow_light(i, Vector3(-0.6, 3.4, 30.0), Color(1.0, 0.1, 0.05), 0.8, 9.0)
	q.hook(i, "atmo_hum", Vector3(-10.0, 3.0, 33.0), {"strength": 1.0})
	q.hook(i, "atmo_hum", Vector3(7.7, 4.0, 31.0), {"strength": 0.6})
	q.hook(i, "atmo_dust", Vector3(-3.0, 3.0, 32.0), {"extents": q.world_extents(Vector3(11.0, 3.0, 10.0)), "strength": 1.6})


static func _walls(q: KingsQuarter, i: int) -> void:
	var r := KingsQuarter.DISTILLERY
	q.mark(i, "kings_court", Vector3(r.position.x, 5.2, 33.0), Vector2(9.0, 1.83), 90.0)
	q.mark(i, "kings_scrawl_2", Vector3(2.6, 4.4, r.end.y) + Vector3(2.4, 0.0, 0.0), Vector2(4.6, 2.3), 180.0)
	q.mark(i, "kings_scrawl_1", Vector3(-15.6, 2.2, r.position.y), Vector2(5.0, 2.5), 0.0)
	q.mark(i, "kings_two", Vector3(r.position.x, 2.6, 41.8), Vector2(3.6, 1.8), 90.0)
	q.mark(i, "kings_tax", Vector3(-9.6, 2.4, r.end.y), Vector2(3.4, 2.1), 180.0)
	q.mark(i, "kings_count", Vector3(-14.8, 2.2, r.end.y), Vector2(3.0, 1.9), 180.0)
	q.mark(i, "leak", Vector3(-7.0, 4.6, r.end.y), Vector2(2.4, 3.2), 180.0)
	q.mark(i, "leak", Vector3(r.position.x, 3.4, 27.0), Vector2(2.4, 3.0), 90.0)
	q.painted(i, "kings_keep_out", Vector3(-6.8, 4.6, r.position.y), 2.6, 0.0)


## Crates by the back door, and what there is to take if nobody's looking.
static func _stores(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	for k in 6:
		MegablockKit.crate(room, Vector3(-18.4 + (k % 3) * 1.2, 0.0 if k < 3 else 0.62, 43.3), k * 23.0, ["military", "cargo", "plastic"][k % 3])
	for k in 4:
		MegablockKit.barrel(room, Vector3(-14.0 + k * 0.75, 0.0, 43.6), k * 50.0)
	FurnitureKit.steel_table(room, Vector3(5.0, 0.0, 43.8), 0.0, Vector2(1.8, 0.8), Color(0.45, 0.42, 0.38))
	pin_rack(q.batch_at(i, Vector3(5.0, 0.0, 43.8)), Transform3D(Basis.IDENTITY, Vector3(4.7, 0.78, 43.8)), 7)
	pin_rack(q.batch_at(i, Vector3(5.0, 0.0, 43.8)), Transform3D(Basis.IDENTITY, Vector3(5.3, 0.78, 43.85)), 7)
	q.stash(i, "shipping crate", "Kronos, packed for the lower floors: pins in straw, twenty to a tray, a crown stencilled on the lid. This one's short already.", {"kronos": 5}, Vector3(5.0, 0.0, 43.1))
	q.stash(i, "cook's cupboard", "What a cook keeps for when it goes wrong: burn salve, gauze and a clean respirator nobody's allowed to touch.", {"medkit": 1, "bandage_roll": 2, "hydrasol": 1}, Vector3(5.4, 0.0, LABS[3] + 1.2))
	q.stash(i, "King's coffer", "An ammunition box beside the throne, gold paint on the lid. He doesn't lock it. Nobody's ever been stupid enough for him to need to.", {"imperial_kin": 160, "kronos": 3}, Vector3(1.9, DAIS_Y, 41.4))
	MegablockKit.crate(room, Vector3(2.6, DAIS_Y, 41.6), 90.0, "military")
	MegablockKit.litter(room, Vector3(-3.0, 0.0, 30.0), 5.0, 40, 2030)
	MegablockKit.decal(room, "oil", Vector3(-10.6, 0.05, 30.0), Vector3(2.6, 0.0, 2.0), 30.0)
	MegablockKit.decal(room, "dirt", Vector3(-0.6, 0.05, 28.0), Vector3(4.0, 0.0, 3.4), 80.0)


## Where the cooks sleep, against the back wall with the still for warmth, and
## a blanket hung between them and the throne.
static func _bunks(q: KingsQuarter, i: int) -> void:
	var room := q.room_root(i)
	var back := KingsQuarter.DISTILLERY.end.y - RoomGrid.WALL / 2.0
	for k in KingsCrew.COOKS_BUNKS.size():
		var at := KingsCrew.COOKS_BUNKS[k]
		FurnitureKit.bunk(room, at, 180.0, [Color(0.3, 0.33, 0.28), Color(0.4, 0.13, 0.1), Color(0.3, 0.27, 0.22), Color(0.22, 0.27, 0.36)][k])
		if k > 0:
			GrimeKit.model(room, ["", "modified_thermos", "binder_notebook", "vintage_electric_kettle"][k], at + Vector3(-0.65, 0.0, 0.55), k * 70.0, 1.0, false)
	var batch := q.batch_at(i, Vector3(-8.4, 0.0, 43.0))
	# Aprons on a rail over the beds, and the line the blanket's on.
	batch.box_at(Scenery.wood(Color(0.3, 0.23, 0.16)), Vector3(5.0, 0.1, 0.03), Vector3(-8.45, 1.9, back - 0.015), false)
	for k in 6:
		var peg := Vector3(-10.6 + k * 0.86, 1.88, back - 0.03)
		batch.rod(FurnitureKit.bright_metal(), 0.01, peg, peg + Vector3(0.0, 0.03, -0.08), true)
		if k % 2 == 0:
			batch.box(MegablockKit.flat([Color(0.13, 0.12, 0.11), Color(0.36, 0.33, 0.25), Color(0.4, 0.38, 0.33)][k / 2], 0.5), Vector3(0.4, 0.72, 0.025), Transform3D(Basis(Vector3.BACK, 0.03 * (k - 2)), peg + Vector3(0.0, -0.38, -0.05)), false)
	# A caged bulb left on over them.
	batch.box_at(MegablockKit.glow(Color(1.0, 0.62, 0.3), 2.2), Vector3(0.09, 0.13, 0.09), Vector3(-8.45, 2.1, back - 0.09), false)
	batch.box_at(FurnitureKit.black_iron(), Vector3(0.14, 0.05, 0.18), Vector3(-8.45, 2.19, back - 0.09), false)
	q.glow_light(i, Vector3(-8.45, 1.95, back - 0.45), Color(1.0, 0.62, 0.3), 1.0, 4.2, PracticalLight.Kind.STEADY)
	batch.rod(FurnitureKit.black_iron(), 0.025, Vector3(-5.55, 0.0, 41.95), Vector3(-5.55, 2.1, 41.95))
	FurnitureKit.curtain(room, Vector3(-5.55, 2.05, 41.95), Vector3(-5.55, 2.05, back), 1.85, Color(0.34, 0.3, 0.24))


# --- The way round the back --------------------------------------------------------------------

## A steel delivery door off the alley, shut and locked till it's picked.
func _back_door() -> void:
	var at := KingsQuarter.BACK_DOOR
	var wide := 1.66
	_leaf = AnimatableBody3D.new()
	_leaf.name = "BackDoor"
	_leaf.position = at + Vector3(0.0, 0.0, wide / 2.0)
	add_child(_leaf)
	var batch := MeshBatch.new()
	var mid := Vector3(0.0, RoomGrid.DOOR_HEIGHT / 2.0, -wide / 2.0)
	batch.box_at(MegablockKit.metal_panel(Color(0.34, 0.28, 0.24)), Vector3(0.08, RoomGrid.DOOR_HEIGHT - 0.03, wide), mid, false)
	for side: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.02, 0.2, wide), mid + Vector3(side * 0.05, -0.9, 0.0), false)
		batch.box_at(FurnitureKit.bright_metal(), Vector3(0.05, 0.3, 0.05), mid + Vector3(side * 0.08, -0.1, -wide / 2.0 + 0.15), false)
	batch.build(_leaf, "Leaf")
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.12, RoomGrid.DOOR_HEIGHT, wide)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = mid
	_leaf.add_child(collision)
	if FloorTwo.state.get(BACK_KEY, false):
		_leaf.rotation.y = -1.7
		return
	back_lock = DagboreSpot.new()
	back_lock.name = "BackLock"
	back_lock.verb = "Pick lock"
	back_lock.label = "Delivery door"
	back_lock.tag = "LOCKED"
	back_lock.size = Vector3(1.4, 2.2, 1.8)
	back_lock.position = at + Vector3(0.9, 0.0, 0.0)
	back_lock.marker = Vector3(-0.75, 1.3, -0.5)
	back_lock.use = _pick
	add_child(back_lock)


func _pick(player: Node) -> void:
	if player.inventory.count("lockpick") == 0:
		player.message.emit("A security lock, and you've no lockpicks")
		return
	LockPick.open_for(player, "Delivery door", BACK_LOCK, open_back_door)


func open_back_door() -> void:
	if FloorTwo.state.get(BACK_KEY, false):
		return
	FloorTwo.state[BACK_KEY] = true
	if back_lock:
		back_lock.queue_free()
		back_lock = null
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_leaf, "rotation:y", -1.7, 0.9)

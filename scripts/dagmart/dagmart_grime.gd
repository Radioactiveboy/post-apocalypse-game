class_name DagMartGrime
extends RefCounted
## What everybody who's ever come in out of the hive has left on the Dag-Mart
## (DagMart): the stains, the damp, the tags and the rubbish. Dagbore pays for
## the lights. It doesn't pay for a cleaner.

const FRONT := -0.012


static func dress_front(shop: Node3D) -> void:
	for stain: Array in [
		["leak", Vector3(-3.0, 7.2, FRONT), Vector2(1.7, 4.6)], ["leak", Vector3(0.7, 7.4, FRONT), Vector2(1.8, 4.4)], ["leak", Vector3(2.5, 7.6, FRONT), Vector2(1.5, 3.8)],
		["rust_streak", Vector3(2.75, 5.7, FRONT), Vector2(1.1, 2.6)], ["rust_streak", Vector3(-0.1, 5.4, FRONT), Vector2(0.9, 2.0)], ["scorch", Vector3(1.75, 8.6, FRONT), Vector2(1.7, 1.9)],
		["graffiti_2", Vector3(1.6, 4.85, FRONT), Vector2(1.7, 0.95)],
		# On the fascia.
		["leak", Vector3(1.7, 3.71, -0.625), Vector2(1.1, 1.1)], ["leak", Vector3(-2.6, 3.71, -0.625), Vector2(1.3, 1.15)], ["rust_streak", Vector3(-0.6, 3.71, -0.625), Vector2(0.9, 1.15)],
		# The panels under the windows.
		["dirt", Vector3(-2.7, 0.18, -0.012), Vector2(1.7, 0.34)], ["dirt", Vector3(-0.9, 0.18, -0.012), Vector2(1.6, 0.34)], ["dirt", Vector3(2.9, 0.18, -0.012), Vector2(1.4, 0.34)],
	]:
		GrimeKit.decal(shop, stain[0], stain[1], stain[2], 180.0, true)
	for stain: Array in [
		["dirt", Vector3(1.0, 0.0, -1.3), Vector2(3.0, 2.0), 10.0], ["oil", Vector3(-1.2, 0.0, -1.2), Vector2(2.4, 1.5), 40.0],
		["puddle", Vector3(-2.6, 0.0, -1.6), Vector2(1.9, 1.2), 15.0], ["dirt", Vector3(3.0, 0.0, -1.0), Vector2(2.0, 1.8), 70.0],
	]:
		GrimeKit.decal(shop, stain[0], stain[1], stain[2], stain[3])
	# The bins, which nobody's come for.
	for bag: Array in [[Vector3(-3.4, 0.0, -1.1), 20.0, 0.95], [Vector3(-2.8, 0.0, -1.0), 140.0, 0.85], [Vector3(3.5, 0.0, -0.55), 230.0, 0.9]]:
		GrimeKit.model(shop, "trashbag", bag[0], bag[1], bag[2])
	NpcNavigation.block(shop, Vector3(-3.1, 0.0, -1.0), 0.9)
	NpcNavigation.block(shop, Vector3(3.5, 0.0, -0.55), 0.5)
	GrimeKit.litter(shop, Vector3(-1.5, 0.0, -1.4), 2.2, 34, 24)
	GrimeKit.litter(shop, Vector3(2.4, 0.0, -1.3), 1.5, 20, 25)
	GrimeKit.model(shop, "exterior_aircon_unit", Vector3(-0.35, 7.9, -0.32), 180.0, 1.0, false, "rusted")
	GrimeKit.cable_run(shop, Vector3(3.8, 7.9, -0.3), Vector3(-3.8, 8.3, -0.35), 0.6, 4)


static func dress_inside(shop: Node3D) -> void:
	var left := DagMart.LEFT + 0.028
	var right := DagMart.RIGHT - 0.028
	var back := DagMart.DEPTH - 0.028
	var chiller := DagMart.LEFT + DagMart.CHILLER_DEPTH + 0.02
	var counter := DagMart.COUNTER_X - 0.012
	for stain: Array in [
		# Damp down the walls, and black mould where it gets to.
		["leak", Vector3(left, 1.9, 7.1), Vector2(1.1, 2.6), 90.0], ["water_mould", Vector3(left, 0.7, 7.1), Vector2(1.1, 1.3), 90.0], ["leak", Vector3(left, 1.9, 0.95), Vector2(0.9, 2.6), 90.0],
		["leak", Vector3(right, 1.8, 1.1), Vector2(1.1, 2.8), -90.0], ["leak", Vector3(right, 1.7, 7.0), Vector2(1.7, 3.0), -90.0], ["water_mould", Vector3(right, 0.8, 7.5), Vector2(1.6, 1.5), -90.0], ["dirt", Vector3(right, 0.8, 5.9), Vector2(1.5, 1.4), -90.0],
		["leak", Vector3(3.55, 1.6, back), Vector2(0.8, 2.6), 180.0], ["water_mould", Vector3(3.5, 0.6, back), Vector2(0.9, 1.1), 180.0], ["dirt", Vector3(2.6, 1.0, back - 0.045), Vector2(0.85, 1.4), 180.0],
		# Knees and boots along the chiller and the counter.
		["dirt", Vector3(chiller, 0.22, 2.6), Vector2(1.9, 0.4), 90.0], ["leak", Vector3(chiller, 0.22, 4.1), Vector2(1.3, 0.4), 90.0], ["dirt", Vector3(chiller, 0.22, 5.5), Vector2(1.8, 0.4), 90.0],
		["dirt", Vector3(counter, 0.42, 2.4), Vector2(1.5, 0.75), -90.0], ["leak", Vector3(counter, 0.5, 3.5), Vector2(1.2, 0.8), -90.0], ["dirt", Vector3(counter, 0.4, 4.6), Vector2(1.7, 0.75), -90.0], ["graffiti_1", Vector3(counter, 0.42, 5.5), Vector2(1.1, 0.55), -90.0],
	]:
		GrimeKit.decal(shop, stain[0], stain[1], stain[2], stain[3], true)
	var floor_y := 0.017
	for stain: Array in [
		["dirt", Vector3(1.0, floor_y, 1.5), Vector2(2.2, 2.0), 20.0], ["dirt", Vector3(1.6, floor_y, 3.6), Vector2(1.3, 2.6), 0.0], ["oil", Vector3(1.6, floor_y, 5.6), Vector2(1.3, 1.6), 80.0],
		["dirt", Vector3(-2.25, floor_y, 3.4), Vector2(1.2, 3.2), 0.0], ["puddle", Vector3(-2.3, floor_y, 5.6), Vector2(1.0, 1.6), 0.0], ["dirt", Vector3(-0.35, floor_y, 4.3), Vector2(1.1, 3.2), 180.0],
		["dirt", Vector3(-1.8, floor_y, 7.0), Vector2(3.0, 1.3), 5.0], ["sewer_tide", Vector3(0.7, floor_y, 7.0), Vector2(2.4, 1.3), 0.0], ["oil", Vector3(3.4, floor_y, 3.4), Vector2(0.9, 2.2), 0.0],
		["puddle", Vector3(-2.3, floor_y + 0.002, 7.15), Vector2(1.3, 0.9), 60.0], ["dirt", Vector3(3.2, floor_y, 7.4), Vector2(1.6, 1.8), 40.0], ["dirt", Vector3(-1.6, floor_y, 1.6), Vector2(2.8, 1.4), 185.0],
	]:
		GrimeKit.decal(shop, stain[0], stain[1], stain[2], stain[3])
	# Brown rings on the ceiling.
	for ring: Array in [[Vector2(-2.4, 6.4), 1.8], [Vector2(1.9, 5.0), 1.5], [Vector2(-0.6, 2.7), 1.3], [Vector2(2.9, 1.9), 1.2], [Vector2(-2.9, 2.6), 1.2]]:
		var at: Vector2 = ring[0]
		var stain := GrimeKit.decal(shop, "dirt", Vector3.ZERO, Vector2.ONE * float(ring[1]), at.x * 70.0)
		stain.position = Vector3(at.x, DagMart.HEIGHT - 0.028, at.y)
		stain.rotation_degrees.x = 180.0
	GrimeKit.litter(shop, Vector3(-1.6, floor_y, 1.6), 1.3, 16, 26)
	GrimeKit.litter(shop, Vector3(1.6, floor_y, 5.6), 1.0, 14, 27)
	GrimeKit.litter(shop, Vector3(-1.2, floor_y, 6.9), 1.4, 18, 28)
	GrimeKit.model(shop, "trashbag", Vector3(DagMart.LEFT + 0.4, 0.0, 7.05), 75.0, 0.85)
	GrimeKit.model(shop, "trashbag", Vector3(3.6, 0.0, 6.6), 200.0, 0.7, false)
	# Under the drip.
	GrimeKit.model(shop, "pot_enamel_01", Vector3(-2.15, 0.0, 7.3), 30.0, 1.0, false)


## What's on the glass, as part of the glass: the windows, and hands all over
## the fridge doors, with whatever's grown in the one that died.
static func smear_glass(batch: MeshBatch) -> void:
	for smear: Array in [
		["dirt", Vector3(-2.7, 0.85, 0.186), Vector2(1.7, 0.9)], ["leak", Vector3(-1.25, 1.75, 0.186), Vector2(1.0, 1.9)], ["dirt", Vector3(-0.7, 0.8, 0.186), Vector2(1.2, 0.8)],
		["leak", Vector3(2.75, 1.7, 0.186), Vector2(1.0, 1.9)], ["dirt", Vector3(3.0, 0.8, 0.186), Vector2(1.2, 0.8)], ["graffiti_3", Vector3(-2.2, 1.05, 0.183), Vector2(1.5, 0.85)],
	]:
		_smear(batch, smear[0], smear[1], smear[2])
	var bay := (DagMart.FRIDGE_RIGHT - DagMart.LEFT) / DagMart.FRIDGE_DOORS
	for i in DagMart.FRIDGE_DOORS:
		var x := DagMart.FRIDGE_RIGHT - (i + 0.5) * bay
		var low := i % 2 == 0
		var kind := "dirt" if low else "leak"
		if i == DagMart.DEAD_FRIDGE:
			kind = "water_mould"
		_smear(batch, kind, Vector3(x, 0.8 if low else 1.2, DagMart.FRIDGE_Z - 0.01), Vector2(bay - 0.1, 1.1 if low else 1.8))


static func _smear(batch: MeshBatch, kind: String, at: Vector3, size: Vector2) -> void:
	batch.quad(GrimeMaterials.decal(kind), size, Transform3D(Basis(Vector3.UP, PI), at))

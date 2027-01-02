class_name FirstFloorLifts
extends RefCounted
## The lift lobby on Floor 1, behind the flats: three doorways over the lift
## hall's (LiftCore), as on every floor, and the way to it through the service
## corridors (FirstFloorBackways' LiftWay and LiftTurn), which come out facing
## Lift 1. That one runs (LiftLanding). The other two have shut their doors,
## and the residents have got used to having somewhere to sit: a bench, a
## notice board across Lift 2, and Lift 3's doors given over to whoever isn't
## coming back up in it.
##
## Laid out in the north side's frame, as the other floors' are: x across the
## shafts, z away from the atrium, and the floor at 0.

const FACE := LiftCore.FRONT_Z - FirstFloorBackways.WALL / 2.0
## The wall across from the shafts.
const FRONT := 41.4 + FirstFloorBackways.WALL / 2.0
const LANDING_HOLE := Vector2(-1.8, 2.0)


static func dress(ways: FirstFloorBackways, i: int) -> void:
	var lobby := Node3D.new()
	lobby.name = "Lifts"
	lobby.transform = Megablock.side_frame(FirstFloorBackways.SIDE).affine_inverse() * LiftCore.frame(FirstFloor.FLOOR_Y)
	ways._roots[i].add_child(lobby)
	_landing(lobby)
	var batch := MeshBatch.new()
	for k in range(1, LiftCore.ACROSS.size()):
		_shut_doors(batch, lobby, k)
	_floor_paint(batch)
	_notices(batch, lobby)
	_remembered(batch, lobby)
	batch.build(lobby, "Fittings", false)
	FurnitureKit.bench(lobby, Vector3(-3.5, 0.0, FRONT + 0.36), 0.0, 2.6)
	FurnitureKit.planter(lobby, Vector3(-5.75, 0.0, FRONT + 0.36), 0.0, 1.0, true, 61)
	LiftKit.plate(lobby, Vector3(-1.1, 1.95, FRONT + 0.02), 0.0, "一階", "FLOOR 1", 1.5)
	_lamp(lobby, Vector3(3.4, 3.1, 42.9), Color(0.85, 0.95, 0.85), PracticalLight.Kind.FLUORESCENT)
	_lamp(lobby, Vector3(-3.2, 3.1, 42.9), Color(1.0, 0.76, 0.48), PracticalLight.Kind.STEADY)
	_signs(lobby)


static func _landing(lobby: Node3D) -> void:
	var landing := LiftLanding.new()
	landing.name = "LiftLanding"
	landing.floor_id = "1"
	landing.walled = true
	landing.hole = LANDING_HOLE
	landing.wall_look = MegablockKit.old_gallery()
	# It's in the same world as the ground floor's, so only down into the slab.
	landing.deep = Megablock.CEILING_THICKNESS - 0.2
	landing.position = Vector3(LiftCore.ACROSS[0], 0.0, LiftCore.FRONT_Z)
	lobby.add_child(landing)


## The same green surround as Lift 1's, round doors that don't open.
static func _shut_doors(batch: MeshBatch, lobby: Node3D, k: int) -> void:
	var x := LiftCore.ACROSS[k]
	var green := LiftKit.green()
	var iron := LiftKit.dark()
	var door := LiftLanding.DOOR
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(green, Vector3(0.4, door.y + 0.4, 0.2), Transform3D(Basis.IDENTITY, Vector3(x + s * (door.x / 2.0 + 0.2), (door.y + 0.4) / 2.0, FACE - 0.08)), 0.05, false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.18, 0.6, 0.012), Vector3(x + s * (door.x / 2.0 + 0.2), 0.4, FACE - 0.185), false)
		var wide := door.x / 2.0
		var leaf := Vector3(x + s * wide / 2.0, door.y / 2.0, FACE - 0.03)
		batch.box_at(LiftHall._door_steel(), Vector3(wide, door.y, 0.05), leaf, false)
		for y: float in [-0.66, 0.5]:
			batch.bevel_box(green, Vector3(wide - 0.22, 0.8 if y < 0.0 else 1.1, 0.02), Transform3D(Basis.IDENTITY, leaf + Vector3(0.0, y, -0.03)), 0.008, false)
	batch.box_at(LiftKit.void_black(), Vector3(0.024, door.y, 0.008), Vector3(x, door.y / 2.0, FACE - 0.056), false)
	batch.bevel_box(green, Vector3(door.x + 0.84, 0.5, 0.24), Transform3D(Basis.IDENTITY, Vector3(x, door.y + 0.27, FACE - 0.1)), 0.05, false)
	batch.bevel_box(iron, Vector3(1.9, 0.36, 0.05), Transform3D(Basis.IDENTITY, Vector3(x, door.y + 0.27, FACE - 0.23)), 0.02, false)
	LiftKit.led(lobby, "運行停止", Vector3(x, door.y + 0.27, FACE - 0.262), 180.0, 0.17, LiftKit.RED.darkened(0.3))


static func _floor_paint(batch: MeshBatch) -> void:
	# A line to stand behind, worn through where everybody does.
	for span: Vector2 in [Vector2(-6.1, -4.9), Vector2(-4.3, -0.9), Vector2(-0.3, 2.9), Vector2(5.9, 6.3)]:
		batch.box_at(MegablockKit.flat(LiftCore.YELLOW, 0.95), Vector3(span.y - span.x, 0.004, 0.09), Vector3((span.x + span.y) / 2.0, 0.026, 43.1), false)


## Across Lift 2: everything there is to know on Floor 1.
static func _notices(batch: MeshBatch, lobby: Node3D) -> void:
	var x := LiftCore.ACROSS[1]
	batch.bevel_box(MegablockKit.flat(Color(0.3, 0.2, 0.12), 0.9), Vector3(1.7, 1.1, 0.04), Transform3D(Basis.IDENTITY, Vector3(x, 1.5, FACE - 0.1)), 0.012, false)
	batch.box_at(MegablockKit.flat(Color(0.45, 0.32, 0.2), 1.0), Vector3(1.6, 1.0, 0.01), Vector3(x, 1.5, FACE - 0.124), false)
	var paper: Array[Color] = [Color(0.8, 0.76, 0.66), Color(0.74, 0.62, 0.4), Color(0.6, 0.7, 0.68), Color(0.78, 0.6, 0.56)]
	var words: Array[String] = ["HEATING\nMEETING\nTHURS", "LOST:\nONE SHOE\n(LEFT)", "STAIRS\nROTA", "WHO HAS\nMY PRAM", "PAID\nTRIALS!", "QUIET\nAFTER\nBELL", "SOUP\n1-06\nFRIDAY", "CAT.\nNOT FOR\nSALE"]
	for k in words.size():
		var at := Vector3(x + 0.57 - 0.38 * (k % 4), 1.74 - 0.47 * (k / 4) + 0.02 * (k % 3), FACE - 0.132)
		var turn := 0.05 * ((k * 5) % 3 - 1)
		batch.box(MegablockKit.flat(paper[k % paper.size()], 0.95), Vector3(0.3, 0.38, 0.003), Transform3D(Basis(Vector3.BACK, turn), at), false)
		UnclaimedKit.words(lobby, words[k], at + Vector3(0.0, 0.0, -0.004), 180.0, 0.055, Color(0.12, 0.1, 0.09), UnclaimedKit.STENCIL)


## Lift 3's doors, and the people who went up in one and didn't come down.
static func _remembered(batch: MeshBatch, lobby: Node3D) -> void:
	var x := LiftCore.ACROSS[2]
	for k in 7:
		var at := Vector3(x - 0.72 + 0.24 * k, 1.5 + 0.17 * (k % 2), FACE - 0.07)
		batch.bevel_box(LiftKit.brass(), Vector3(0.18, 0.23, 0.02), Transform3D(Basis(Vector3.BACK, 0.04 * (k % 3 - 1)), at), 0.006, false)
		batch.box_at(MegablockKit.flat(Color(0.5, 0.46, 0.4).darkened(0.08 * (k % 4)), 0.8), Vector3(0.13, 0.18, 0.006), at + Vector3(0.0, 0.0, -0.011), false)
		batch.box_at(MegablockKit.flat(Color(0.14, 0.12, 0.11), 0.8), Vector3(0.06, 0.08, 0.004), at + Vector3(0.0, 0.01, -0.015), false)
	# Candles along the sill, some of them lit.
	for k in 9:
		var tall := 0.07 + 0.03 * ((k * 7) % 4)
		var at := Vector3(x - 0.8 + 0.2 * k, 0.03, FACE - 0.3 - 0.07 * (k % 3))
		batch.cylinder(MegablockKit.flat(Color(0.82, 0.77, 0.66), 0.7), 0.026, tall, Transform3D(Basis.IDENTITY, at + Vector3.UP * tall / 2.0), true, false, 10)
		if k % 3 != 1:
			batch.box_at(MegablockKit.glow(Color(1.0, 0.62, 0.22), 5.0), Vector3(0.01, 0.03, 0.01), at + Vector3.UP * (tall + 0.018), false)
	UnclaimedKit.words(lobby, "HOME BY THE OTHER STAIRS", Vector3(x, 2.02, FACE - 0.076), 180.0, 0.12, Color(0.74, 0.7, 0.6), UnclaimedKit.BRUSH)


static func _signs(lobby: Node3D) -> void:
	var spine := -FirstFloorBackways.GRID_OFFSET
	# In the spine, and where the north way in meets it.
	UnclaimedKit.words(lobby, "LIFTS  >", Vector3(spine - 5.2, 1.9, 29.4 + 0.17), 0.0, 0.34, LiftCore.YELLOW, UnclaimedKit.STENCIL)
	UnclaimedKit.words(lobby, "<  LIFTS", Vector3(spine - 11.5, 1.75, 33.4 - 0.17), 180.0, 0.34, LiftCore.YELLOW, UnclaimedKit.STENCIL)
	UnclaimedKit.words(lobby, "GALLERY", Vector3(5.43, 1.9, 37.2), -90.0, 0.3, LiftCore.YELLOW, UnclaimedKit.STENCIL)


static func _lamp(lobby: Node3D, at: Vector3, color: Color, kind: PracticalLight.Kind) -> void:
	var batch := MeshBatch.new()
	batch.box_at(LiftKit.dark(), Vector3(0.9, 0.08, 0.25), at + Vector3.UP * 0.02, false)
	batch.box_at(MegablockKit.glow(color, 2.5), Vector3(0.8, 0.05, 0.12), at - Vector3.UP * 0.04, false)
	batch.build(lobby, "LampBody", false)
	var light := OmniLight3D.new()
	light.name = "Lamp"
	light.light_color = color
	light.light_energy = 1.4
	light.omni_range = 7.0
	light.position = at - Vector3.UP * 0.3
	lobby.add_child(PracticalLight.make(light, kind))

class_name BoozerToilets
extends Node3D
## The toilets out the back of the Baseline Boozer: broken tiles, one tap
## that works, a row of squat stalls and, in the far corner, the hole two
## Sub-Rats came up through. An interior of its own (AreaLoader), reached
## through ToiletDoor and only leading back to the bar. OutOfOrderQuest runs
## the job; once Goro's paid you there's a plate over the hole, and once
## there's a reason to go down it (BelowBaselineQuest), a hatch in the plate. The
## hole leads to the Sewers.
##
## Which rats are dead, and where they fell, is kept in `state` so they stay
## dead between visits and in saves.
##
## The door is at z = 0 and the room runs back to -DEPTH.

signal cleared

const AREA := "boozer_toilets"
const TITLE := "The Boozer's Toilets"
const SUBTITLE := "Out the back // Ground floor // 0.00 m, and sinking"
const LOADING_LINES: Array[String] = [
	"The management accepts no liability for what comes up the drain.",
	"Flush twice. It's a long way down.",
	"Customers are reminded that the bucket is no longer available.",
]
const GROUP := "boozer_toilets"
const HALF_WIDTH := 4.0
const DEPTH := 9.5
const HEIGHT := 2.7
const WALL := 0.25
## Where the door back to the bar is.
const WAY_OUT := Vector3(-2.4, 0.0, 0.0)
const TILED := 1.85
## The stalls stand along the right-hand wall, from this x to the wall, each
## between two of these partitions. The last partition is down.
const STALL_X := 2.3
const PARTITIONS: Array[float] = [-1.4, -2.6, -3.8, -5.0]
const PARTITION := Vector2(0.14, 1.95)
const HOLE := Vector3(2.65, 0.0, -7.9)
const BASINS: Array[float] = [-2.3, -3.4, -4.5]
const NEST := "boozer_toilets"
## Each rat's place: where it gnaws, and which way it faces there.
const RATS: Array = [
	[Vector3(1.25, 0.0, -7.75), Vector3(1.0, 0.0, -0.1)],
	[Vector3(-2.3, 0.0, -8.55), Vector3(0.0, 0.0, -1.0)],
]
const GLAZE := Color(0.42, 0.56, 0.52)

## "dead": rat number -> {"position" (in here), "facing"}. Saved (SaveGame).
static var state := {}

var rats: Array[SubRat] = []
## Set before adding it: the player's coming back up the hole (Sewers).
var from_sewers := false

var _paid := false
var _nav_map := RID()
var _nav_region := RID()


static func find(tree: SceneTree) -> BoozerToilets:
	for node in tree.get_nodes_in_group(GROUP):
		if not node.is_queued_for_deletion():
			return node as BoozerToilets
	return null


func _ready() -> void:
	add_to_group(GROUP)
	_paid = DialogueState.has_flag("toilets_paid")
	_build_shell()
	_build_stalls()
	_build_basins()
	_build_trough()
	if _paid:
		_build_plate()
	else:
		_build_hole()
	_build_signs()
	_build_lights()
	_dress()
	_add_exit()
	_add_sounds()
	if not _paid:
		_build_navigation()
		_add_rats()
	if DialogueState.has_flag("toilets_clear"):
		_add_hole_notice()


func _exit_tree() -> void:
	for rid: RID in [_nav_region, _nav_map]:
		if rid.is_valid():
			NavigationServer3D.free_rid(rid)
	_nav_region = RID()
	_nav_map = RID()


## Where the player appears: just inside the door, facing in, or beside the
## hole with their back to it.
func arrival() -> Transform3D:
	if from_sewers:
		return global_transform * Transform3D(Basis.looking_at(Vector3(-1.0, 0.0, 0.7)), HOLE + Vector3(-1.55, 0.1, 0.9))
	return global_transform * Transform3D(Basis.IDENTITY, WAY_OUT + Vector3(0.0, 0.1, -1.1))


## For the loading card (AreaLoader.enter).
func loading_line() -> String:
	return LOADING_LINES.pick_random()


func rats_alive() -> int:
	return rats.filter(func(rat: SubRat) -> bool: return not rat.is_dead()).size()


# --- The room --------------------------------------------------------------------------

func _build_shell() -> void:
	var concrete := MegablockKit.concrete()
	var wall_tiles := BoozerKit.tiles(GLAZE)
	var mid := -DEPTH / 2.0
	# The floor and ceiling in quarters, so every part gets the lights near it.
	for ix in 2:
		for iz in 2:
			var tile := MeshBatch.new()
			var at := Vector3((ix - 0.5) * HALF_WIDTH, 0.0, -DEPTH * (iz + 0.5) / 2.0)
			tile.box_at(BoozerKit.tiles(Color(0.34, 0.35, 0.34), 0.22), Vector3(HALF_WIDTH, 0.3, DEPTH / 2.0), at + Vector3(0.0, -0.15, 0.0))
			tile.box_at(concrete, Vector3(HALF_WIDTH, 0.2, DEPTH / 2.0), at + Vector3(0.0, HEIGHT + 0.1, 0.0))
			tile.build(self, "Slab%d%d" % [ix, iz])
	var batch := MeshBatch.new()
	var trim := BoozerKit.tiles(Color(0.36, 0.1, 0.08))
	for side: float in [-1.0, 1.0]:
		var x := side * HALF_WIDTH
		batch.box_at(concrete, Vector3(WALL, HEIGHT, DEPTH), Vector3(x + side * WALL / 2.0, HEIGHT / 2.0, mid))
		batch.box_at(wall_tiles, Vector3(0.03, TILED, DEPTH), Vector3(x - side * 0.015, TILED / 2.0, mid), false)
		batch.box_at(trim, Vector3(0.04, 0.15, DEPTH), Vector3(x - side * 0.02, TILED + 0.075, mid), false)
	for z: float in [WALL / 2.0, -DEPTH - WALL / 2.0]:
		var face := -0.015 if z > 0.0 else -DEPTH + 0.015
		batch.box_at(concrete, Vector3(HALF_WIDTH * 2.0 + WALL * 2.0, HEIGHT, WALL), Vector3(0.0, HEIGHT / 2.0, z))
		batch.box_at(wall_tiles, Vector3(HALF_WIDTH * 2.0, TILED, 0.03), Vector3(0.0, TILED / 2.0, face), false)
		batch.box_at(trim, Vector3(HALF_WIDTH * 2.0, 0.15, 0.04), Vector3(0.0, TILED + 0.075, face), false)
	# A gully down the middle of the floor, under a grating.
	batch.box_at(MegablockKit.flat(Color(0.02, 0.022, 0.022), 0.4), Vector3(0.24, 0.006, DEPTH - 1.6), Vector3(0.6, 0.002, mid), false)
	for k in 52:
		batch.box_at(FurnitureKit.steel(), Vector3(0.24, 0.012, 0.03), Vector3(0.6, 0.008, -0.95 - k * 0.15), false)
	batch.build(self, "Walls")
	# Everybody upstairs' plumbing, on its way down.
	var rust := MegablockKit.rusted_metal()
	var pipes := MeshBatch.new()
	pipes.rod(rust, 0.11, Vector3(-3.6, HEIGHT - 0.16, 0.0), Vector3(-3.6, HEIGHT - 0.16, -DEPTH))
	pipes.rod(FurnitureKit.steel(), 0.05, Vector3(-3.35, HEIGHT - 0.1, 0.0), Vector3(-3.35, HEIGHT - 0.1, -DEPTH))
	pipes.rod(rust, 0.09, Vector3(-HALF_WIDTH, HEIGHT - 0.38, -6.6), Vector3(HALF_WIDTH, HEIGHT - 0.38, -6.6))
	pipes.rod(rust, 0.13, Vector3(3.8, 0.0, -9.25), Vector3(3.8, HEIGHT, -9.25))
	for z: float in [-1.2, -3.6, -6.0, -8.4]:
		pipes.box_at(FurnitureKit.black_iron(), Vector3(0.5, 0.03, 0.06), Vector3(-3.52, HEIGHT - 0.29, z), false)
		pipes.cylinder(rust, 0.15, 0.09, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-3.6, HEIGHT - 0.16, z - 0.5)), true, false, 14)
	pipes.build(self, "Pipes")


## Four squat stalls: engaged, open, off its hinge, and what's left of one.
func _build_stalls() -> void:
	var batch := MeshBatch.new()
	var paint := MegablockKit.metal_panel(Color(0.36, 0.42, 0.36))
	var iron := FurnitureKit.black_iron()
	var tall := PARTITION.y - PARTITION.x
	var y := (PARTITION.x + PARTITION.y) / 2.0
	var deep := HALF_WIDTH - STALL_X
	for z in PARTITIONS:
		batch.box_at(paint, Vector3(deep, tall, 0.04), Vector3(STALL_X + deep / 2.0, y, z))
		batch.box_at(iron, Vector3(0.06, PARTITION.y + 0.04, 0.1), Vector3(STALL_X, PARTITION.y / 2.0, z))
	batch.box_at(iron, Vector3(0.05, 0.05, 3.7), Vector3(STALL_X, PARTITION.y + 0.03, -3.2), false)
	# Doors, hinged at the partition nearer the way in.
	for spec: Array in [[0, 0.0, 0.0], [1, 1.25, 0.0], [2, 0.5, 0.09]]:
		var hinge := Vector3(STALL_X, y, PARTITIONS[spec[0]] - 0.05)
		var swing := Transform3D(Basis(Vector3.UP, -float(spec[1])) * Basis(Vector3.RIGHT, float(spec[2])), hinge)
		batch.box(paint, Vector3(0.035, tall - 0.05, 1.08), swing * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, -0.55)))
		batch.box(FurnitureKit.bright_metal(), Vector3(0.06, 0.07, 0.12), swing * Transform3D(Basis.IDENTITY, Vector3(-0.02, 0.05, -0.98)), false)
	var dial := MegablockKit.glow(Color(0.9, 0.08, 0.04), 0.7)
	batch.box_at(dial, Vector3(0.01, 0.03, 0.05), Vector3(STALL_X - 0.055, y + 0.05, PARTITIONS[0] - 1.03), false)
	for i in PARTITIONS.size():
		_squat_toilet(batch, Vector3(3.3, 0.0, PARTITIONS[i] - 0.6), i == 3)
	# The end partition, pulled down across its own stall.
	batch.box(paint, Vector3(deep, tall, 0.04), Transform3D(Basis(Vector3.RIGHT, -1.12) * Basis(Vector3.BACK, 0.06), Vector3(3.1, 0.62, -5.75)), false)
	batch.add_solid(Vector3(1.6, 1.0, 1.2), Transform3D(Basis.IDENTITY, Vector3(3.2, 0.5, -5.65)))
	batch.build(self, "Stalls")
	_notice("Knock", "The dial says engaged. It's said so for nine days. You knock. After a while, something knocks back. It's only the pipe. It's probably only the pipe.", Vector3(STALL_X - 0.4, 0.0, -2.0), Vector3(0.9, 2.0, 0.9))


## A squat pan set in the floor along X, its hood to the wall, with a cistern
## high up behind it.
func _squat_toilet(batch: MeshBatch, at: Vector3, smashed: bool) -> void:
	var china := MegablockKit.flat(Color(0.62, 0.6, 0.52), 0.18)
	var dark := MegablockKit.flat(Color(0.03, 0.035, 0.03), 0.15)
	batch.bevel_box(china, Vector3(0.7, 0.05, 0.34), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.02, 0.0)), 0.02, false)
	batch.box_at(dark, Vector3(0.52, 0.004, 0.17), at + Vector3(0.02, 0.046, 0.0), false)
	if smashed:
		for i in 6:
			var turn := Basis.from_euler(Vector3(i * 0.7, i * 1.9, 0.4))
			batch.box(china, Vector3(0.14, 0.03, 0.09), Transform3D(turn, at + Vector3(-0.5 + 0.17 * i, 0.05, 0.25 * sin(i * 2.4))), false)
	else:
		batch.cylinder(china, 0.15, 0.24, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.28, 0.06, 0.0)), true, false, 18)
	var wall := HALF_WIDTH - 0.03
	batch.rod(FurnitureKit.steel(), 0.022, Vector3(wall - 0.06, 0.1, at.z), Vector3(wall - 0.06, 1.75, at.z))
	batch.bevel_box(china, Vector3(0.2, 0.32, 0.46), Transform3D(Basis(Vector3.RIGHT, 0.2 if smashed else 0.0), Vector3(wall - 0.1, 1.95, at.z)), 0.03, false)
	batch.rod(FurnitureKit.black_iron(), 0.006, Vector3(wall - 0.16, 1.85, at.z + 0.16), Vector3(wall - 0.16, 1.1, at.z + 0.16))
	batch.box_at(BoozerKit.wood(), Vector3(0.03, 0.1, 0.03), Vector3(wall - 0.16, 1.06, at.z + 0.16), false)


## A long steel basin down the left-hand wall, three taps, one of them any
## good, under what's left of the mirror.
func _build_basins() -> void:
	var batch := MeshBatch.new()
	var steel := FurnitureKit.steel()
	var bright := FurnitureKit.bright_metal()
	var left := -HALF_WIDTH + 0.03
	var mid := BASINS[1]
	var length := 3.4
	batch.box_at(steel, Vector3(0.52, 0.04, length), Vector3(left + 0.26, 0.7, mid), false)
	for x: float in [0.015, 0.505]:
		batch.box_at(steel, Vector3(0.03, 0.2, length), Vector3(left + x, 0.8, mid), false)
	for side: float in [-1.0, 1.0]:
		batch.box_at(steel, Vector3(0.52, 0.2, 0.03), Vector3(left + 0.26, 0.8, mid + side * length / 2.0), false)
		batch.box_at(FurnitureKit.black_iron(), Vector3(0.4, 0.7, 0.05), Vector3(left + 0.22, 0.35, mid + side * (length / 2.0 - 0.3)), false)
	batch.box_at(MegablockKit.flat(Color(0.1, 0.085, 0.05), 0.08), Vector3(0.46, 0.004, length - 0.06), Vector3(left + 0.26, 0.732, mid), false)
	batch.add_solid(Vector3(0.54, 0.95, length), Transform3D(Basis.IDENTITY, Vector3(left + 0.27, 0.475, mid)))
	for z in BASINS:
		batch.rod(bright, 0.016, Vector3(left, 1.12, z), Vector3(left + 0.2, 1.12, z), true)
		batch.rod(bright, 0.014, Vector3(left + 0.2, 1.125, z), Vector3(left + 0.2, 1.04, z), true)
		batch.box_at(bright, Vector3(0.03, 0.025, 0.12), Vector3(left + 0.08, 1.16, z), false)
		batch.rod(MegablockKit.rusted_metal(), 0.025, Vector3(left + 0.2, 0.7, z), Vector3(left + 0.2, 0.0, z))
	# The mirror: three panes, the last one mostly on the floor.
	var mirror := StandardMaterial3D.new()
	mirror.albedo_color = Color(0.5, 0.58, 0.57)
	mirror.metallic = 0.45
	mirror.roughness = 0.12
	var crack := MegablockKit.flat(Color(0.02, 0.025, 0.025), 0.6)
	for i in 2:
		var at := Vector3(left + 0.012, 1.6, BASINS[i])
		batch.box_at(FurnitureKit.black_iron(), Vector3(0.012, 0.66, 1.02), at, false)
		batch.box_at(mirror, Vector3(0.01, 0.6, 0.96), at + Vector3(0.008, 0.0, 0.0), false)
	var hit := Vector3(left + 0.027, 1.68, BASINS[1] + 0.12)
	for i in 9:
		var a := i * TAU / 9.0 + 0.3 * sin(i * 4.0)
		var reach := Vector3(0.0, sin(a) * 0.4, cos(a) * 0.5)
		var end := hit + reach * (0.6 + 0.3 * sin(i * 2.7))
		end.y = clampf(end.y, 1.31, 1.89)
		end.z = clampf(end.z, BASINS[1] - 0.47, BASINS[1] + 0.47)
		batch.rod(crack, 0.0025, hit, end)
	batch.box_at(FurnitureKit.black_iron(), Vector3(0.012, 0.66, 1.02), Vector3(left + 0.012, 1.6, BASINS[2]), false)
	for i in 7:
		var turn := Basis.from_euler(Vector3(0.0, i * 1.3, 0.0))
		batch.box(mirror, Vector3(0.05 + 0.03 * (i % 3), 0.006, 0.09), Transform3D(turn, Vector3(left + 0.7 + 0.12 * (i % 3), 0.006, BASINS[2] - 0.35 + 0.12 * i)), false)
	batch.build(self, "Basins")
	var basin := WashBasin.new()
	basin.name = "WashBasin"
	basin.position = Vector3(left + 0.95, 0.0, BASINS[0])
	add_child(basin)
	_notice("Look in the mirror", "Four of you look back, and none of them has slept. Behind the third one, the stall door has moved. No. It hasn't.", Vector3(left + 0.95, 0.0, BASINS[1]), Vector3(0.9, 2.0, 0.9))


## The trough along the back wall.
func _build_trough() -> void:
	var batch := MeshBatch.new()
	var steel := FurnitureKit.steel()
	var back := -DEPTH + 0.03
	var span := Vector2(-3.75, -0.1)
	var width := span.y - span.x
	var x := (span.x + span.y) / 2.0
	batch.box_at(steel, Vector3(width, 1.05, 0.03), Vector3(x, 0.75, back + 0.02), false)
	batch.box_at(steel, Vector3(width, 0.04, 0.36), Vector3(x, 0.22, back + 0.18), false)
	batch.box_at(steel, Vector3(width, 0.2, 0.03), Vector3(x, 0.3, back + 0.36))
	batch.rod(FurnitureKit.bright_metal(), 0.018, Vector3(span.x, 1.34, back + 0.06), Vector3(span.y, 1.34, back + 0.06), true)
	batch.rod(MegablockKit.rusted_metal(), 0.03, Vector3(-0.4, 1.34, back + 0.06), Vector3(-0.4, HEIGHT, back + 0.06))
	# Dividers, less the one the rat's had.
	for i in [1, 3]:
		batch.box_at(steel, Vector3(0.02, 0.7, 0.34), Vector3(span.x + width * i / 4.0, 0.95, back + 0.18), false)
	batch.box(steel, Vector3(0.02, 0.7, 0.34), Transform3D(Basis(Vector3.BACK, 1.5) * Basis(Vector3.RIGHT, 0.4), Vector3(-1.7, 0.03, back + 0.95)), false)
	batch.add_solid(Vector3(width, 1.2, 0.38), Transform3D(Basis.IDENTITY, Vector3(x, 0.6, back + 0.19)))
	batch.build(self, "Trough")


## The way they came up: the corner of the floor heaved open over a drain
## that goes down a good deal further than it should.
func _build_hole() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var tiles := BoozerKit.tiles(Color(0.34, 0.35, 0.34), 0.22)
	batch.cylinder(MegablockKit.flat(Color(0.006, 0.007, 0.008), 1.0), 0.66, 0.012, Transform3D(Basis.IDENTITY, HOLE + Vector3(0.0, 0.008, 0.0)), true, false, 20)
	for i in 12:
		var a := i * TAU / 12.0
		var size := Vector3(0.32 + 0.12 * sin(i * 2.3), 0.1, 0.24 + 0.07 * cos(i * 1.7))
		var turn := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.25 + 0.2 * sin(i * 3.1))
		var slab := Transform3D(turn, HOLE + Vector3(cos(a), 0.0, sin(a)) * 0.74 + Vector3(0.0, 0.05, 0.0))
		batch.box(concrete, size, slab, false)
		batch.box(tiles, Vector3(size.x, 0.012, size.z), slab * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.056, 0.0)), false)
	var lid := Transform3D(Basis(Vector3.BACK, -0.85) * Basis(Vector3.UP, 0.4), HOLE + Vector3(0.85, 0.42, 0.2))
	batch.box(concrete, Vector3(1.0, 0.12, 0.8), lid, false)
	batch.box(tiles, Vector3(1.0, 0.012, 0.8), lid * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.066, 0.0)), false)
	for i in 4:  # Rebar bent up out of the edge.
		var foot := HOLE + Vector3(0.45 - i * 0.12, 0.04, -0.46 + i * 0.07)
		batch.rod(MegablockKit.rusted_metal(), 0.012, foot, foot + Vector3(-0.14, 0.24 + 0.05 * i, 0.08), true)
	_build_nest(batch)
	batch.build(self, "Hole", false)
	# Something down there is lit.
	var below := OmniLight3D.new()
	below.name = "Below"
	below.light_color = Color(1.0, 0.2, 0.08)
	below.light_energy = 1.4
	below.omni_range = 3.2
	below.position = HOLE + Vector3(0.0, 0.35, 0.0)
	add_child(PracticalLight.make(below, PracticalLight.Kind.STEADY))


## Paper towels, bar mats, bones and worse, dragged up round the hole.
func _build_nest(batch: MeshBatch) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	var shreds: Array[Material] = []
	for color: Color in [Color(0.6, 0.58, 0.5), Color(0.5, 0.47, 0.4), Color(0.34, 0.06, 0.05), Color(0.1, 0.1, 0.1), Color(0.3, 0.24, 0.17)]:
		shreds.append(MegablockKit.flat(color, 0.95))
	for i in 230:
		var a := rng.randf() * TAU
		var r := 0.8 + absf(rng.randfn(0.0, 0.34))
		var at := HOLE + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if at.x > HALF_WIDTH - 0.1 or at.z < -DEPTH + 0.1:
			continue
		at.y = rng.randf() * maxf(0.24 - absf(r - 0.98) * 0.5, 0.01)
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		batch.box(shreds[rng.randi() % shreds.size()], Vector3(rng.randf_range(0.08, 0.26), 0.01, rng.randf_range(0.02, 0.07)), Transform3D(turn, at), false)
	var bone := MegablockKit.flat(Color(0.72, 0.68, 0.56), 0.7)
	for i in 10:
		var at := HOLE + Vector3(rng.randf_range(-1.9, -0.7), 0.02, rng.randf_range(-1.1, 1.3))
		var along := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized() * rng.randf_range(0.05, 0.11)
		batch.rod(bone, 0.009, at - along, at + along, true)
		for end: float in [-1.0, 1.0]:
			batch.box(bone, Vector3.ONE * 0.026, Transform3D(Basis(Vector3.UP, i), at + along * end), false)
	var dropping := MegablockKit.flat(Color(0.05, 0.042, 0.035), 0.8)
	for i in 30:
		batch.box(dropping, Vector3(0.022, 0.02, 0.06), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf_range(-3.2, 2.0), 0.01, rng.randf_range(-8.9, -4.0))), false)


## Goro's plate over it, with more bolts than a plate needs.
func _build_plate() -> void:
	if Sewers.can_go_down():
		_build_hatch()
		return
	var batch := MeshBatch.new()
	batch.bevel_box(MegablockKit.metal_panel(Color(0.4, 0.4, 0.38)), Vector3(2.0, 0.05, 1.8), Transform3D(Basis.IDENTITY, HOLE + Vector3(0.05, 0.025, 0.0)), 0.015, false)
	for side: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(1.9, 0.006, 0.14), HOLE + Vector3(0.05, 0.053, side * 0.78), false)
		for i in 5:
			batch.cylinder(FurnitureKit.bright_metal(), 0.035, 0.03, Transform3D(Basis.IDENTITY, HOLE + Vector3(-0.8 + i * 0.42, 0.065, side * 0.6)), true, false, 6)
	batch.build(self, "Plate", false)
	var words := BoozerKit.text(self, "DO NOT", HOLE + Vector3(0.0, 0.056, 0.0), 0.0, 150, Color(0.75, 0.1, 0.06))
	words.rotation_degrees = Vector3(-90.0, 0.0, 0.0)


## The same plate with the middle cut out of it and hung on a hinge, open.
func _build_hatch() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.4, 0.4, 0.38))
	var at := HOLE + Vector3(0.05, 0.025, 0.0)
	batch.box_at(MegablockKit.flat(Color(0.006, 0.007, 0.008), 1.0), Vector3(1.1, 0.01, 1.1), at + Vector3(0.0, -0.015, 0.0), false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(steel, Vector3(2.0, 0.05, 0.36), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.0, side * 0.72)), 0.015, false)
		batch.bevel_box(steel, Vector3(0.46, 0.05, 1.08), Transform3D(Basis.IDENTITY, at + Vector3(side * 0.77, 0.0, 0.0)), 0.015, false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(1.9, 0.006, 0.14), at + Vector3(0.0, 0.028, side * 0.8), false)
		for i in 5:
			batch.cylinder(FurnitureKit.bright_metal(), 0.035, 0.03, Transform3D(Basis.IDENTITY, at + Vector3(-0.85 + i * 0.42, 0.04, side * 0.62)), true, false, 6)
		batch.rod(FurnitureKit.steel(), 0.03, at + Vector3(0.56, 0.05, side * 0.35 - 0.09), at + Vector3(0.56, 0.05, side * 0.35 + 0.09), true)
	# The lid, leaning back against the wall.
	var lid := Transform3D(Basis(Vector3.BACK, 1.25), at + Vector3(0.56, 0.05, 0.0))
	batch.bevel_box(steel, Vector3(1.08, 0.05, 1.08), lid * Transform3D(Basis.IDENTITY, Vector3(0.54, 0.0, 0.0)), 0.015, false)
	batch.rod(FurnitureKit.steel(), 0.018, lid * Vector3(0.92, 0.09, -0.16), lid * Vector3(0.92, 0.09, 0.16), true)
	SewerKit.rungs(batch, at + Vector3(-0.5, -0.32, 0.0), Vector3.RIGHT, 0.35, 0.4)
	batch.build(self, "Hatch", false)
	var words := BoozerKit.text(self, "KNOCK", lid * Vector3(0.5, 0.03, 0.0), 0.0, 130, Color(0.75, 0.1, 0.06))
	words.basis = lid.basis * Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
	var below := OmniLight3D.new()
	below.name = "Below"
	below.light_color = Color(1.0, 0.2, 0.08)
	below.light_energy = 1.1
	below.omni_range = 2.8
	below.position = HOLE + Vector3(0.0, 0.35, 0.0)
	add_child(PracticalLight.make(below, PracticalLight.Kind.STEADY))


func _build_signs() -> void:
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	# Over the trough.
	batch.bevel_box(iron, Vector3(1.3, 0.5, 0.03), Transform3D(Basis.IDENTITY, Vector3(-2.0, 2.3, -DEPTH + 0.02)), 0.01, false)
	BoozerKit.lettering(self, "節水", Vector3(-2.0, 2.38, -DEPTH + 0.04), 0.0, 0.24, Color(0.85, 0.8, 0.66)).shaded = true
	BoozerKit.text(self, "SAVE WATER. HOLD IT.", Vector3(-2.0, 2.16, -DEPTH + 0.04), 0.0, 36, Color(0.8, 0.76, 0.66))
	# Over the basins, facing the stalls.
	var left := -HALF_WIDTH + 0.02
	batch.bevel_box(iron, Vector3(0.03, 0.4, 1.5), Transform3D(Basis.IDENTITY, Vector3(left, 2.28, -1.05)), 0.01, false)
	BoozerKit.lettering(self, "手を洗え", Vector3(left + 0.02, 2.34, -1.05), 90.0, 0.2, Color(0.95, 0.62, 0.12)).shaded = true
	BoozerKit.text(self, "WASH YOUR HANDS. THEN WASH THE TAP.", Vector3(left + 0.02, 2.15, -1.05), 90.0, 27, Color(0.8, 0.76, 0.66))
	batch.build(self, "Signs", false)
	# Brushed on the wall over the hole, by somebody in a hurry.
	BoozerKit.lettering(self, "鼠", Vector3(2.1, 1.45, -DEPTH + 0.035), 0.0, 0.62, Color(0.6, 0.05, 0.03), true).shaded = true
	BoozerKit.text(self, "BIG ONES", Vector3(2.1, 1.02, -DEPTH + 0.035), 0.0, 60, Color(0.6, 0.05, 0.03))
	MegablockKit.wall_decal(self, "graffiti_1", Vector3(0.6, 1.4, -0.032), Vector2(1.9, 1.2), 180.0)


func _build_lights() -> void:
	# Two tubes, and the one at the hole end is on its way out.
	var tubes: Array[Array] = [[Vector3(-0.9, HEIGHT, -2.6), true], [Vector3(-0.6, HEIGHT, -7.4), _paid]]
	for spec in tubes:
		var at: Vector3 = spec[0]
		GrimeKit.strip_light(self, at, 0.0, not spec[1], Color(0.72, 0.95, 0.84))
		var spill := OmniLight3D.new()
		spill.light_color = Color(0.6, 0.92, 0.8)
		spill.light_energy = 1.1
		spill.omni_range = 5.5
		spill.position = at + Vector3(0.0, -0.75, 0.0)
		add_child(PracticalLight.make(spill, PracticalLight.Kind.STEADY if spec[1] else PracticalLight.Kind.FLUORESCENT))


func _dress() -> void:
	MegablockKit.decal(self, "puddle", Vector3(-2.7, 0.0, -4.5), Vector3(1.5, 0.0, 1.2), 20.0)
	MegablockKit.decal(self, "puddle", Vector3(0.7, 0.0, -5.6), Vector3(1.3, 0.0, 1.0), 80.0)
	MegablockKit.decal(self, "dirt", Vector3(-2.4, 0.0, -1.4), Vector3(2.0, 0.0, 2.0), 10.0)
	MegablockKit.decal(self, "dirt", Vector3(0.9, 0.0, -2.9), Vector3(2.4, 0.0, 2.8), 60.0)
	MegablockKit.decal(self, "oil", Vector3(-2.2, 0.0, -7.8), Vector3(2.0, 0.0, 1.5), 35.0)
	for at: Vector2 in [Vector2(-1.1, 1.3), Vector2(0.9, 1.5), Vector2(3.1, 1.2)]:
		MegablockKit.wall_decal(self, "leak", Vector3(at.x, 1.7, -DEPTH + 0.034), Vector2(at.y * 0.6, 1.8), 0.0)
	MegablockKit.wall_decal(self, "rust_streak", Vector3(-HALF_WIDTH + 0.034, 1.5, -6.6), Vector2(0.9, 1.9), 90.0)
	MegablockKit.wall_decal(self, "leak", Vector3(-HALF_WIDTH + 0.034, 1.4, -7.9), Vector2(1.0, 2.0), 90.0)
	MegablockKit.wall_decal(self, "graffiti_3", Vector3(HALF_WIDTH - 0.034, 1.5, -7.6), Vector2(1.7, 1.1), -90.0)
	GrimeKit.model(self, "WetFloorSign_01", Vector3(-0.7, 0.0, -3.0), 25.0, 1.0, false)
	GrimeKit.model(self, "metal_trash_can", Vector3(-3.6, 0.0, -5.75), 40.0, 1.0, true, "rust")
	GrimeKit.model(self, "trashbag", Vector3(-3.5, 0.0, -6.55), 100.0, 1.0, false)
	GrimeKit.model(self, "multi_cleaner_5_litre", Vector3(1.0, 0.0, -0.35), 200.0, 1.0, false)
	GrimeKit.model(self, "bleach_bottle", Vector3(1.35, 0.0, -0.3), 20.0, 1.0, false)
	GrimeKit.model(self, "cardboard_box_01", Vector3(3.3, 0.0, -0.6), 15.0, 1.0, true)


func _add_exit() -> void:
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	batch.bevel_box(MegablockKit.metal_panel(Color(0.26, 0.28, 0.3)), Vector3(1.05, 2.15, 0.08), Transform3D(Basis.IDENTITY, WAY_OUT + Vector3(0.0, 1.075, -0.07)), 0.015, false)
	for side: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.09, 2.26, 0.13), WAY_OUT + Vector3(side * 0.57, 1.13, -0.065), false)
	batch.box_at(iron, Vector3(1.23, 0.09, 0.13), WAY_OUT + Vector3(0.0, 2.21, -0.065), false)
	batch.rod(FurnitureKit.bright_metal(), 0.014, WAY_OUT + Vector3(0.4, 0.95, -0.17), WAY_OUT + Vector3(0.4, 1.22, -0.17), true)
	batch.build(self, "WayOut", false)
	BoozerKit.neon(self, "酒", WAY_OUT + Vector3(0.0, 2.46, -0.03), 180.0, 0.3, BoozerKit.RED)
	var glow := OmniLight3D.new()
	glow.light_color = BoozerKit.RED
	glow.light_energy = 0.8
	glow.omni_range = 2.6
	glow.position = WAY_OUT + Vector3(0.0, 2.3, -0.4)
	add_child(PracticalLight.make(glow, PracticalLight.Kind.STEADY))
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Back to the bar"
	exit.target = BaselineBoozer.AREA
	exit.position = WAY_OUT + Vector3(0.0, 0.0, -0.45)
	exit.size = Vector3(1.4, 2.2, 0.9)
	add_child(exit)


func _add_sounds() -> void:
	# The bar, through a steel door, and the tubes.
	BoozerKit.sound(self, "pub_murmur", WAY_OUT + Vector3(0.0, 1.2, 0.1), -20.0, true, 9.0)
	var buzz := WorldSounds.emitter(self, -14.0, HEIGHT, 9.0)
	var hum := (load("res://assets/audio/ambience/fluorescent_buzz.ogg") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	hum.loop = true
	buzz.stream = hum
	buzz.position += Vector3(-0.6, 0.0, -7.4)
	buzz.play()
	_drip()


func _drip() -> void:
	var timer := Timer.new()
	timer.name = "Drip"
	timer.wait_time = 2.3
	timer.autostart = true
	add_child(timer)
	var drip := WorldSounds.emitter(self, -8.0, 0.8, 12.0)
	drip.position += Vector3(-HALF_WIDTH + 0.3, 0.0, BASINS[2])
	timer.timeout.connect(func() -> void:
		drip.stream = load("res://assets/audio/ambience/drip_%d.ogg" % randi_range(1, 4))
		drip.play()
		timer.wait_time = randf_range(1.1, 4.2))


## Something to press E on and read.
func _notice(label: String, words: String, pos: Vector3, size: Vector3) -> void:
	var spot := AreaDoor.new()
	spot.name = label.to_pascal_case()
	spot.label = label
	spot.locked_message = words
	spot.position = pos
	spot.size = size
	add_child(spot)


func _add_hole_notice() -> void:
	var size := Vector3(2.4, 1.6, 2.4)
	if not Sewers.can_go_down():
		_notice("Look at the plate", "It was ten bolts. It's seven now, and the other three are on the floor. Put your hand flat on it and it's cold, and something underneath knocks back. Goro ought to hear about this.", HOLE, size)
		return
	# Cold air, rungs, and a red light over a numbered door.
	var way := AreaDoor.new()
	way.name = "WayDown"
	way.label = "Climb down the hole"
	way.target = Sewers.AREA
	way.position = HOLE
	way.size = size
	add_child(way)


# --- The rats ----------------------------------------------------------------------------

func _build_navigation() -> void:
	_nav_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_nav_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_nav_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_nav_map, true)
	_nav_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_nav_region, _nav_map)
	NavigationServer3D.region_set_transform(_nav_region, global_transform)
	var bounds := AABB(Vector3(-HALF_WIDTH, -0.5, -DEPTH), Vector3(HALF_WIDTH * 2.0, 2.5, DEPTH))
	NavigationServer3D.region_set_navigation_mesh(_nav_region, NpcNavigation.bake_mesh(self, bounds))


func _add_rats() -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	var dead: Dictionary = state.get("dead", {})
	for i in RATS.size():
		var rat := SubRat.new()
		rat.name = "SubRat%d" % (i + 1)
		rat.home = to_global(RATS[i][0])
		rat.home_facing = global_basis * (RATS[i][1] as Vector3)
		rat.nest = NEST
		rat.nav_map = _nav_map
		rat.position = RATS[i][0]
		add_child(rat)
		rats.append(rat)
		if dead.has(i):
			rat.load_state({"position": to_global(dead[i]["position"]), "facing": dead[i]["facing"], "faded": dead[i].get("faded", false)})
			rat.faded.connect(_note_body.bind(i))
			continue
		rat.add_to_group(GameMusic.ENEMY_GROUP)
		rat.defeated.connect(_on_defeated.bind(i))
		rat.faded.connect(_note_body.bind(i))
		if player:
			rat.bind(player, player.get("stats"))


func _on_defeated(index: int) -> void:
	_note_body(index)
	# Again once it's stopped sliding.
	var settle := Timer.new()
	settle.one_shot = true
	settle.wait_time = 1.0
	settle.autostart = true
	add_child(settle)
	settle.timeout.connect(_note_body.bind(index))
	if rats_alive() > 0:
		return
	cleared.emit()
	_add_hole_notice()


func _note_body(index: int) -> void:
	var fallen := rats[index].save_state()
	var dead: Dictionary = state.get_or_add("dead", {})
	dead[index] = {"position": to_local(fallen["position"]) * Vector3(1.0, 0.0, 1.0), "facing": fallen["facing"], "faded": fallen["faded"]}

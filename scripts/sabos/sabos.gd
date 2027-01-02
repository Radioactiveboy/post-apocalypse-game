class_name Sabos
extends Node3D
## Sabo's, General Provisions: a family food shop on Floor 2's south gallery,
## loaded as its own area (AreaLoader) like the laundrette. The front on the
## gallery is build_front(); this is the inside, and leaving puts you back up
## on Floor 2.
##
## Three generations live behind the counter and none of them owns it any
## more. Ilka sells ("sabos_ilka", Traders "sabos"), her father sits in the
## back room behind a curtain, her daughter Vesna fills the shelves, and
## Haunch, a King, stands by the window being protection. The best shelf in
## the shop is the KINGS' SHELF, which nobody pays for, and what's left of
## the takings goes in the Kings' tin on the counter.
##
## Take anything of the Kings' where Haunch can see and he goes for you. Pay
## the family's week for them instead (PAID_FLAG) and it's off their backs.
## Who's dead and what's gone is kept in FloorTwo.state, with the rest of the
## floor.
##
## Local layout, in metres, +Z toward the front (the way out):
##   room      x -HALF_WIDTH .. HALF_WIDTH, z -DEPTH .. 0, ceiling HEIGHT
##   door      x DOOR_X ± 0.6 in the front wall, the window beside it
##   counter   x -1.0 .. 3.0 at COUNTER_Z, Ilka behind it
##   back room x -HALF_WIDTH .. NOOK_X, z -DEPTH .. NOOK_Z, curtained off

const AREA := "sabos"
const TITLE := "Sabo's General Provisions"
const SUBTITLE := "Happy Heights // Floor 2 // South gallery"
const PAID_FLAG := "sabos_week_paid"
const MINDER_DEAD_FLAG := "sabos_minder_dead"
const WEEK := 40
const HALF_WIDTH := 4.2
const DEPTH := 8.4
const HEIGHT := 3.2
const WALL := 0.25
const DOOR_X := -2.5
const WINDOW_X := Vector2(-0.9, 3.5)
const COUNTER_Z := -5.1
const NOOK_X := -1.5
const NOOK_Z := -5.2
## The gap in the back room's front wall, with the curtain across it.
const NOOK_GAP := Vector2(-3.5, -2.3)

## On Floor 2's south side, in its frame (SouthRows): between the way in to
## the flats and 2-31, over one of the old front doors.
const SIDE := 0
const FRONT_X := 12.4
const FRONT_WIDE := 3.8
const FRONT_DOOR_X := FRONT_X - 1.1

const GOODS_WARM := Color(1.0, 0.74, 0.42)
const TINS: Array[Vector2i] = [Vector2i(0, 6), Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6)]
const DRIED: Array[Vector2i] = [Vector2i(0, 5), Vector2i(1, 5), Vector2i(6, 5), Vector2i(7, 5)]
const DRINK: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 0), Vector2i(4, 0)]
const FRESH: Array[Vector2i] = [Vector2i(4, 3), Vector2i(5, 3), Vector2i(6, 3), Vector2i(7, 3)]
const HOUSE: Array[Vector2i] = [Vector2i(4, 6), Vector2i(2, 5), Vector2i(3, 5), Vector2i(7, 6)]

var minder: KingsSentry
var people: Array[BoozerPatron] = []

var _player: Node3D
var _map := RID()
var _region := RID()
## What the Kings call theirs in here, to how much was in it.
var _theirs := {}
var _keepers := {}
var _look_in := 0.0
var _remark_in := 7.0


func _ready() -> void:
	name = "Sabos"
	add_to_group("saved_interior")
	add_to_group(DialogueBox.ACTION_GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	_build_shell()
	_build_shelves()
	_build_counter()
	_build_back_room()
	_build_lights()
	_add_family()
	_add_minder()
	for node in get_tree().get_nodes_in_group(SaveGame.GROUP):
		if is_ancestor_of(node):
			_keepers[node] = node.call("save_key")
			if FloorTwo.state.has(_keepers[node]):
				node.call("load_state", FloorTwo.state[_keepers[node]])
	for box: Stash in _theirs:
		_theirs[box] = KingsCrew._count(box)
	_bake.call_deferred()


func _exit_tree() -> void:
	remember()
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
	_region = RID()
	_map = RID()


## Just inside the front door, facing the counter.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.looking_at(Vector3(0.45, 0.0, -1.0)), Vector3(DOOR_X, 0.1, -1.3))


func loading_line() -> String:
	return "Everything's priced twice: once for the shop, once for the Kings"


## Writes what's changed in here to FloorTwo.state (SaveGame, and on leaving).
func remember() -> void:
	for node: Node in _keepers:
		var kept: Dictionary = node.call("save_state") if is_instance_valid(node) else {}
		if not kept.is_empty():
			FloorTwo.state[_keepers[node]] = kept


# --- Out on the gallery ------------------------------------------------------------

## Where leaving puts the player: outside the shop, facing over the atrium
## (world space).
static func outside() -> Transform3D:
	var frame := Megablock.side_frame(SIDE)
	var local := Vector3(FRONT_DOOR_X, SecondFloor.FLOOR_Y + 0.1, SecondFloor.FACADE_Z - 1.3)
	return Transform3D(Basis.looking_at(frame.basis * Vector3(-0.5, 0.0, -1.0).normalized()), frame * local)


## The way in, for FloorTwo to stand in the front (which is also there, shut,
## when Floor 2 isn't: FloorTwoFronts).
static func front_door() -> AreaDoor:
	var door := AreaDoor.new()
	door.name = "SabosDoor"
	door.label = "Enter Sabo's"
	door.target = AREA
	door.position = Vector3(FRONT_DOOR_X, 0.0, SecondFloor.FACADE_Z - 0.57)
	door.size = Vector3(1.2, 2.4, 1.0)
	return door


## The shopfront, over the hab unit at FRONT_X, made out of what the rest of
## the floor's made of: rusted plate, a jammed shutter, scaffold and a tarp,
## with one dirty window lit. The Kings have painted their word on it.
## `parent` is in the side's frame, on Floor 2's floor.
static func build_front(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "SabosFront"
	parent.add_child(root)
	var batch := MeshBatch.new()
	var z := SecondFloor.FACADE_Z - 0.12
	var out := Basis(Vector3.UP, PI)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8110
	var iron := FloorGrime.iron(Color(0.42, 0.36, 0.32))
	var black := FurnitureKit.black_iron()
	var pit := MegablockKit.flat(Color(0.03, 0.028, 0.025))
	var plates: Array[Material] = [GrimeMaterials.rusted_metal(Color(0.62, 0.52, 0.45)), GrimeMaterials.metal_panel(Color(0.3, 0.3, 0.27)), GrimeMaterials.container_metal(Color(0.34, 0.4, 0.34)), GrimeMaterials.rusted_metal(Color(0.4, 0.34, 0.3))]
	var x0 := FRONT_X - FRONT_WIDE / 2.0
	var x1 := FRONT_X + FRONT_WIDE / 2.0
	var door_l := FRONT_DOOR_X - 0.6
	var door_r := FRONT_DOOR_X + 0.6
	var win := Vector2(door_r + 0.16, x1 - 0.2)
	var mid := (win.x + win.y) / 2.0
	var wide := win.y - win.x
	# A back to it all, so none of the old front shows through.
	batch.box_at(pit, Vector3(FRONT_WIDE, 2.95, 0.06), Vector3(FRONT_X, 1.475, z + 0.07), false)
	# Old girder for the posts and the lintel.
	for x: float in [x0 + 0.08, door_r + 0.07, x1 - 0.08]:
		batch.box_at(iron, Vector3(0.15, 2.42, 0.03), Vector3(x, 1.21, z - 0.1), false)
		batch.box_at(iron, Vector3(0.03, 2.42, 0.16), Vector3(x, 1.21, z - 0.02), false)
	batch.box_at(iron, Vector3(FRONT_WIDE + 0.1, 0.03, 0.2), Vector3(FRONT_X, 2.43, z - 0.05), false)
	batch.box_at(iron, Vector3(FRONT_WIDE + 0.1, 0.14, 0.03), Vector3(FRONT_X, 2.36, z - 0.14), false)
	# The fascia: three sheets that don't match, bolted over each other.
	for sheet: Array in [[-1.18, 1.5, 0.6, 0.012, 3], [0.2, 1.62, 0.66, -0.016, 0], [1.42, 1.06, 0.54, 0.03, 1]]:
		var at := Vector3(FRONT_X + sheet[0], 2.77, z - 0.07 - 0.02 * (sheet[4] % 2))
		_bolted(batch, plates[sheet[4]], Vector2(sheet[1], sheet[2]), Transform3D(out * Basis(Vector3.BACK, sheet[3]), at))
	_front_door(batch, root, plates, z)
	# Under the window: whatever plate there was, and a patch over the patch.
	_bolted(batch, plates[3], Vector2(wide * 0.62, 0.84), Transform3D(out * Basis(Vector3.BACK, -0.012), Vector3(win.x + wide * 0.3, 0.44, z - 0.06)))
	_bolted(batch, plates[2], Vector2(wide * 0.52, 0.8), Transform3D(out * Basis(Vector3.BACK, 0.025), Vector3(win.y - wide * 0.24, 0.42, z - 0.085)))
	batch.box(iron, Vector3(wide + 0.14, 0.05, 0.24), Transform3D(Basis(Vector3.BACK, 0.008), Vector3(mid, 0.89, z - 0.1)), false)
	# The window: dim, filthy and barred, with a pane gone at one end.
	batch.quad(MegablockKit.window_glow(), Vector2(wide, 1.45), Transform3D(out, Vector3(mid, 1.63, z + 0.03)), GOODS_WARM * 0.15)
	var glowing := MegablockKit.window_glow()
	for k in 4:
		# Brighter low down and in the middle, where the lamp inside is.
		batch.quad(glowing, Vector2(wide * (0.72 - k * 0.15), 0.95 - k * 0.2), Transform3D(out, Vector3(mid + 0.12, 1.5 - k * 0.04, z + 0.028 - k * 0.002)), GOODS_WARM * (0.17 + k * 0.035))
	for y: float in [0.93, 1.4]:
		batch.box_at(iron, Vector3(wide, 0.02, 0.12), Vector3(mid, y - 0.013, z - 0.02), false)
		DagMartKit.stock_shelf(batch, rng, Transform3D(out, Vector3(win.y - 0.04, y, z - 0.07)), wide - 0.08, TINS if y < 1.0 else DRIED, 0.55, 1, false, false)
	batch.quad(FurnitureKit.glass(), Vector2(wide, 1.45), Transform3D(out, Vector3(mid, 1.63, z - 0.09)))
	for k in 9:
		var x := win.x + wide * (k + 0.5) / 9.0
		batch.rod(black, 0.011, Vector3(x + rng.randf_range(-0.012, 0.012), 0.9, z - 0.13), Vector3(x + rng.randf_range(-0.02, 0.02), 2.36, z - 0.13))
	for y: float in [1.22, 2.02]:
		batch.box(iron, Vector3(wide + 0.1, 0.045, 0.014), Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.012, 0.012)), Vector3(mid, y, z - 0.145)), false)
	for k in 3:
		var board := Transform3D(Basis(Vector3.BACK, [0.09, -0.05, 0.13][k]), Vector3(win.y - 0.3, 1.28 + k * 0.4, z - 0.165))
		batch.box(Scenery.wood([Color(0.3, 0.24, 0.17), Color(0.24, 0.2, 0.15), Color(0.33, 0.3, 0.25)][k]), Vector3(0.78 - 0.1 * k, 0.17, 0.025), board, false)
	# A shutter that came down a foot and never went up again.
	batch.box(GrimeMaterials.shutter_metal(true, Color(0.5, 0.45, 0.4)), Vector3(wide + 0.04, 0.34, 0.03), Transform3D(Basis(Vector3.BACK, -0.02), Vector3(mid, 2.2, z - 0.19)), false)
	_tarp(batch, z, x0, x1, rng)
	# The wire they get their light off, tacked up over the top.
	FloorGrime.sling(batch, Vector3(x1 + 0.25, 3.12, z + 0.02), Vector3(door_l - 0.2, 3.14, z - 0.05), 0.05, 2)
	batch.build(root, "Shopfront", false)
	# Hand-cut stencils, a long time ago.
	UnclaimedKit.words(root, "SABO'S", Vector3(FRONT_X + 0.12, 2.79, z - 0.125), 180.0, 0.4, Color(0.6, 0.53, 0.38), UnclaimedKit.STENCIL)
	UnclaimedKit.words(root, "FOOD", Vector3(FRONT_X + 1.42, 2.82, z - 0.125), 180.0, 0.2, Color(0.5, 0.45, 0.34), UnclaimedKit.STENCIL)
	UnclaimedKit.words(root, "WATER", Vector3(FRONT_X - 1.36, 2.8, z - 0.125), 180.0, 0.2, Color(0.5, 0.45, 0.34), UnclaimedKit.STENCIL)
	for mark: Array in [["rust_streak", FRONT_X + 0.5, 2.74, 0.13, Vector2(1.2, 0.6)]]:
		MegablockKit.wall_decal(root, mark[0], Vector3(mark[1], mark[2], z - mark[3]), mark[4], 180.0)
	MegablockKit.wall_decal(root, "kings_sabos", Vector3(mid, 0.46, z - 0.115), RoomGrid.painted_size("kings_sabos", 1.75), 180.0)
	# What's out on the gallery.
	MegablockKit.crate(root, Vector3(x1 - 0.5, 0.0, z - 0.52), 8.0, "plastic")
	GrimeKit.model(root, "barrel_03", Vector3(x1 + 0.32, 0.0, z - 0.42), 60.0)
	GrimeKit.model(root, "wicker_basket_01", Vector3(win.x + 0.42, 0.0, z - 0.45), 20.0, 0.9)
	for k in 5:
		GrimeKit.model(root, "sweet_potato", Vector3(win.x + 0.32 + 0.09 * (k % 3), 0.13 + 0.03 * (k % 2), z - 0.51 + 0.09 * (k / 3)), k * 67.0, 1.0, false)
	MegablockKit.decal(root, "oil", Vector3(FRONT_DOOR_X + 0.1, 0.02, z - 0.8), Vector3(1.5, 0.0, 1.1), 25.0)
	var light := OmniLight3D.new()
	light.name = "ShopGlow"
	light.light_color = GOODS_WARM
	light.light_energy = 1.1
	light.omni_range = 4.2
	light.position = Vector3(FRONT_X - 0.1, 1.9, z - 0.95)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
	return root


## A steel sheet held on with bolts round its edge; `at` faces +Z.
static func _bolted(batch: MeshBatch, steel: Material, size: Vector2, at: Transform3D) -> void:
	batch.box(steel, Vector3(size.x, size.y, 0.016), at, false)
	for s: float in [-1.0, 1.0]:
		var count := maxi(roundi(size.x / 0.3), 1)
		for k in count + 1:
			batch.box(FurnitureKit.black_iron(), Vector3(0.026, 0.026, 0.018), at * _at(Vector3((size.x / 2.0 - 0.05) * (2.0 * k / count - 1.0), s * (size.y / 2.0 - 0.045), 0.014)), false)


## Plate on plate, with a hatch to see who's knocking.
static func _front_door(batch: MeshBatch, root: Node3D, plates: Array[Material], z: float) -> void:
	var out := Basis(Vector3.UP, PI)
	var iron := FloorGrime.iron(Color(0.42, 0.36, 0.32))
	var foot := Vector3(FRONT_DOOR_X, 0.0, z - 0.04)
	batch.box_at(plates[1], Vector3(1.06, 2.3, 0.05), foot + Vector3(0.0, 1.17, 0.0), false)
	_bolted(batch, plates[0], Vector2(0.96, 0.74), Transform3D(out * Basis(Vector3.BACK, 0.02), foot + Vector3(0.02, 0.42, -0.034)))
	for y: float in [0.86, 1.3, 2.2]:
		batch.box_at(iron, Vector3(1.04, 0.07, 0.03), foot + Vector3(0.0, y, -0.035), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.07, 2.3, 0.03), foot + Vector3(s * 0.49, 1.16, -0.034), false)
	# The hatch, lit from inside, behind four bars.
	var hatch := foot + Vector3(0.0, 1.62, -0.03)
	batch.quad(MegablockKit.window_glow(), Vector2(0.5, 0.26), Transform3D(out, hatch), GOODS_WARM * 0.32)
	for s: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.6, 0.05, 0.05), hatch + Vector3(0.0, s * 0.155, -0.02), false)
		batch.box_at(iron, Vector3(0.05, 0.34, 0.05), hatch + Vector3(s * 0.275, 0.0, -0.02), false)
	for k in 4:
		batch.rod(FurnitureKit.black_iron(), 0.01, hatch + Vector3(-0.17 + k * 0.113, -0.14, -0.03), hatch + Vector3(-0.17 + k * 0.113, 0.14, -0.03))
	# A length of pipe for a handle, and the bolts the Kings made them move to the outside.
	batch.rod(FurnitureKit.bright_metal(), 0.016, foot + Vector3(0.38, 0.95, -0.1), foot + Vector3(0.38, 1.24, -0.1), true)
	for y: float in [0.97, 1.22]:
		batch.rod(FurnitureKit.black_iron(), 0.012, foot + Vector3(0.38, y, -0.03), foot + Vector3(0.38, y, -0.1))
	for y: float in [0.62, 1.98]:
		batch.box_at(iron, Vector3(0.24, 0.09, 0.03), foot + Vector3(0.34, y, -0.06), false)
		batch.rod(FurnitureKit.bright_metal(), 0.013, foot + Vector3(0.18, y, -0.085), foot + Vector3(0.54, y, -0.085), true)
	BrutalistKit.crown_tag(batch, Transform3D(out, foot + Vector3(-0.12, 1.98, -0.045)), 0.3)
	MegablockKit.wall_decal(root, "rust_streak", foot + Vector3(0.0, 1.1, -0.056), Vector2(0.8, 0.9), 180.0)


## A tarp over scaffold tube, sagging where the water sits, holed and patched.
static func _tarp(batch: MeshBatch, z: float, x0: float, x1: float, rng: RandomNumberGenerator) -> void:
	const ACROSS := 20
	const OUT := 7
	var tube := GrimeMaterials.rusted_metal(Color(0.6, 0.52, 0.46))
	var far := z - 1.02
	for x: float in [x0 + 0.05, x1 - 0.05]:
		batch.rod(tube, 0.022, Vector3(x, 2.44, z - 0.1), Vector3(x + 0.02, 2.13, far), true)
		batch.rod(tube, 0.016, Vector3(x, 1.72, z - 0.1), Vector3(x + 0.01, 2.2, z - 0.72))
	batch.rod(tube, 0.022, Vector3(x0 - 0.12, 2.15, far), Vector3(x1 + 0.14, 2.12, far), true)
	var cloth := BrutalistKit.sacking(Color(0.5, 0.5, 0.42), 2.0)
	var rows: Array[PackedVector3Array] = []
	for i in ACROSS + 1:
		var u := float(i) / ACROSS
		var row := PackedVector3Array()
		# Tied to the tube at five places, and hanging between.
		var tie := absf(sin(u * PI * 4.0))
		for j in OUT + 1:
			var v := minf(float(j) / (OUT - 1), 1.0)
			var y := lerpf(2.47, 2.16, v) - 0.11 * sin(v * PI) * (0.35 + 0.65 * sin(u * PI)) - 0.045 * tie * v
			var at := Vector3(lerpf(x0 - 0.05, x1 + 0.05, u), y + 0.012 * sin(u * 31.0 + v * 9.0), lerpf(z - 0.1, far, v))
			if j == OUT:  # The ragged edge, hanging over.
				at += Vector3(0.0, -0.1 - 0.13 * absf(sin(u * 23.0) * cos(u * 9.0)), -0.02)
			row.append(at)
		rows.append(row)
	# In strips, so each can be its own old cloth, with a tear left between two.
	var from := 0
	for strip: Array in [[7, Color(0.42, 0.45, 0.36)], [12, Color(0.5, 0.3, 0.22)], [ACROSS, Color(0.52, 0.47, 0.37)]]:
		var piece: Array[PackedVector3Array] = []
		for i in range(from, strip[0] + 1):
			var line := rows[i].duplicate()
			if i == from and from == 12:
				for j in OUT + 1:
					line[j].x += 0.09 * smoothstep(0.3, 1.0, float(j) / OUT)
			piece.append(line)
		batch.skin(cloth, piece, Transform3D.IDENTITY, strip[1])
		from = strip[0]
	# Patches, and rope round the tube.
	for patch: Array in [[4, 3, 0.34], [15, 2, 0.42]]:
		var over := rows[patch[0]][patch[1]] + Vector3.UP * 0.012
		var tilt := Basis(Vector3.RIGHT, PI / 2.0 - 1.9) * Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3))
		batch.quad(BrutalistKit.sacking(Color(0.6, 0.52, 0.4), 3.0), Vector2(patch[2], patch[2] * 0.7), Transform3D(tilt, over), Color(0.6, 0.55, 0.45), true)
	for k in 5:
		var x := lerpf(x0, x1, k / 4.0)
		batch.cylinder(FurnitureKit.cloth(Color(0.3, 0.25, 0.17)), 0.032, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, 2.135, far)), true, false, 8)


# --- The room ------------------------------------------------------------------------

static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)


func _build_shell() -> void:
	var batch := MeshBatch.new()
	var mid := -DEPTH / 2.0
	var wide := HALF_WIDTH * 2.0
	batch.box_at(GrimeMaterials.concrete_floor(RoomGrid.FLOOR_TINT), Vector3(wide, 0.4, DEPTH), Vector3(0.0, -0.2, mid))
	# Boards over the concrete, swept every day for forty years.
	var boards: Array[Material] = [Scenery.wood(Color(0.34, 0.25, 0.17)), Scenery.wood(Color(0.28, 0.21, 0.15)), Scenery.wood(Color(0.38, 0.29, 0.2))]
	var count := int(wide / 0.21)
	for k in count:
		var x := -HALF_WIDTH + wide * (k + 0.5) / count
		var cut := -DEPTH * (0.3 + 0.4 * ((k * 7) % 5) / 4.0)
		for piece: Vector2 in [Vector2(-DEPTH, cut), Vector2(cut, 0.0)]:
			batch.box_at(boards[(k * 5 + (0 if piece.y == 0.0 else 1)) % 3], Vector3(wide / count - 0.008, 0.012, piece.y - piece.x - 0.01), Vector3(x, 0.006, (piece.x + piece.y) / 2.0), false)
	batch.box_at(MegablockKit.concrete(), Vector3(wide, 0.3, DEPTH), Vector3(0.0, HEIGHT + 0.15, mid))
	var paint := Color(0.74, 0.7, 0.54)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.concrete(), Vector3(WALL, HEIGHT, DEPTH + WALL * 2.0), Vector3(s * (HALF_WIDTH + WALL / 2.0), HEIGHT / 2.0, mid))
		FloorGrime.coat_wall(batch, Vector2(DEPTH, HEIGHT), Transform3D(Basis(Vector3.UP, -s * PI / 2.0), Vector3(s * (HALF_WIDTH - 0.005), HEIGHT / 2.0, mid)), paint)
	batch.box_at(MegablockKit.concrete(), Vector3(wide, HEIGHT, WALL), Vector3(0.0, HEIGHT / 2.0, -DEPTH - WALL / 2.0))
	FloorGrime.coat_wall(batch, Vector2(wide, HEIGHT), _at(Vector3(0.0, HEIGHT / 2.0, -DEPTH + 0.005)), paint)
	# The front wall, round the door and the window.
	var parts: Array[Rect2] = [
		Rect2(-HALF_WIDTH, 0.0, DOOR_X - 0.6 + HALF_WIDTH, HEIGHT), Rect2(DOOR_X - 0.6, 2.2, 1.2, HEIGHT - 2.2),
		Rect2(DOOR_X + 0.6, 0.0, WINDOW_X.x - DOOR_X - 0.6, HEIGHT), Rect2(WINDOW_X.y, 0.0, HALF_WIDTH - WINDOW_X.y, HEIGHT),
		Rect2(WINDOW_X.x, 0.0, WINDOW_X.y - WINDOW_X.x, 0.85), Rect2(WINDOW_X.x, 2.4, WINDOW_X.y - WINDOW_X.x, HEIGHT - 2.4),
	]
	for part in parts:
		var at := Vector3(part.get_center().x, part.get_center().y, WALL / 2.0)
		batch.box_at(MegablockKit.concrete(), Vector3(part.size.x, part.size.y, WALL), at)
		FloorGrime.coat_wall(batch, part.size, Transform3D(Basis(Vector3.UP, PI), Vector3(at.x, at.y, -0.005)), paint)
	var out := Basis(Vector3.UP, PI)
	var win := (WINDOW_X.x + WINDOW_X.y) / 2.0
	var win_wide := WINDOW_X.y - WINDOW_X.x
	batch.quad(MegablockKit.window_glow(), Vector2(win_wide, 1.55), Transform3D(out, Vector3(win, 1.625, WALL + 0.2)), Color(0.9, 0.6, 0.36) * 0.4)
	batch.quad(FurnitureKit.glass(), Vector2(win_wide, 1.55), Transform3D(out, Vector3(win, 1.625, WALL / 2.0)), Color.WHITE, true)
	batch.add_solid(Vector3(win_wide, 1.55, 0.1), _at(Vector3(win, 1.625, WALL / 2.0)))
	var iron := FurnitureKit.black_iron()
	for k in 9:
		batch.rod(iron, 0.014, Vector3(WINDOW_X.x + win_wide * (k + 0.5) / 9.0, 0.85, WALL), Vector3(WINDOW_X.x + win_wide * (k + 0.5) / 9.0, 2.4, WALL))
	batch.bevel_box(boards[1], Vector3(win_wide + 0.1, 0.05, 0.34), _at(Vector3(win, 0.87, -0.02)), 0.01, false)
	var green := FurnitureKit.paint(Color(0.13, 0.27, 0.19))
	batch.box_at(green, Vector3(1.2, 2.2, 0.06), Vector3(DOOR_X, 1.1, 0.03))
	batch.quad(MegablockKit.window_glow(), Vector2(0.86, 1.2), Transform3D(out, Vector3(DOOR_X, 1.5, -0.005)), Color(0.9, 0.6, 0.36) * 0.4)
	for s: float in [-1.0, 1.0]:
		batch.box_at(boards[1], Vector3(0.1, 2.3, 0.1), Vector3(DOOR_X + s * 0.63, 1.15, -0.03), false)
	# The bell on its spring.
	batch.rod(iron, 0.008, Vector3(DOOR_X + 0.35, 2.32, 0.0), Vector3(DOOR_X + 0.35, 2.4, -0.2))
	batch.cylinder(FurnitureKit.bright_metal(), 0.05, 0.07, _at(Vector3(DOOR_X + 0.35, 2.34, -0.2)), true, true, 12)
	# Pipes and beams.
	for z: float in [-2.7, -5.2]:
		batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(wide, 0.24, 0.3), _at(Vector3(0.0, HEIGHT - 0.12, z)), 0.03, false)
	batch.rod(MegablockKit.rusted_metal(), 0.06, Vector3(-HALF_WIDTH + 0.2, HEIGHT - 0.36, 0.0), Vector3(-HALF_WIDTH + 0.2, HEIGHT - 0.36, NOOK_Z))
	batch.build(self, "Shell")
	FurnitureKit.rug(self, Vector3(DOOR_X + 0.1, 0.014, -1.1), Vector2(1.3, 0.9), 4.0, Color(0.28, 0.24, 0.16), Color(0.4, 0.36, 0.26))
	MegablockKit.wall_decal(self, "leak", Vector3(-HALF_WIDTH + 0.02, 2.0, -4.7), Vector2(1.0, 1.5), 90.0)
	MegablockKit.wall_decal(self, "kings_crown", Vector3(-1.6, 1.75, -0.03), Vector2(0.9, 0.85), 180.0)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Back out onto Floor 2"
	exit.target = FloorTwo.AREA
	exit.position = Vector3(DOOR_X, 0.0, -0.5)
	exit.size = Vector3(1.2, 2.2, 1.0)
	add_child(exit)


## A run of wooden shelves against a wall. `on` is its front's left foot,
## facing +Z; each of `rows` is [height, cells, how sold out it is].
func _shelving(on: Transform3D, length: float, rows: Array[Array], rng_seed: int, frame := Color(0.32, 0.23, 0.15)) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var batch := MeshBatch.new()
	var wood: Material = Scenery.wood(frame)
	const DEEP := 0.36
	for x: float in [0.02, length / 2.0, length - 0.02]:
		batch.box(wood, Vector3(0.04, 2.05, DEEP), on * _at(Vector3(x, 1.025, -DEEP / 2.0)), false)
	batch.box(wood, Vector3(length + 0.06, 0.04, DEEP + 0.03), on * _at(Vector3(length / 2.0, 2.06, -DEEP / 2.0)), false)
	for row in rows:
		var y: float = row[0]
		batch.box(wood, Vector3(length - 0.04, 0.03, DEEP), on * _at(Vector3(length / 2.0, y - 0.015, -DEEP / 2.0)), false)
		var cells: Array[Vector2i] = []
		cells.assign(row[1])
		DagMartKit.stock_shelf(batch, rng, on * _at(Vector3(0.05, y, -0.03)), length - 0.1, cells, row[2], 2)
	batch.add_solid(Vector3(length, 2.05, DEEP), on * _at(Vector3(length / 2.0, 1.025, -DEEP / 2.0)))
	batch.build(self, "Shelves")


func _build_shelves() -> void:
	var from_west := Basis(Vector3.UP, PI / 2.0)
	var from_east := Basis(Vector3.UP, -PI / 2.0)
	var thin: Array[Array] = [[0.3, HOUSE, 0.45], [0.75, TINS, 0.4], [1.2, DRIED, 0.55], [1.62, DRINK, 0.5]]
	_shelving(Transform3D(from_west, Vector3(-HALF_WIDTH + 0.38, 0.0, -1.7)), 3.1, thin, 8201)
	# Theirs: painted, full, and faced up like a parade.
	var full: Array[Array] = [[0.3, TINS, 0.0], [0.75, FRESH + TINS, 0.0], [1.2, DRINK, 0.0], [1.62, DRIED, 0.0]]
	_shelving(Transform3D(from_east, Vector3(HALF_WIDTH - 0.38, 0.0, -4.4)), 2.0, full, 8202, Color(0.36, 0.06, 0.05))
	MegablockKit.wall_decal(self, "kings_shelf", Vector3(HALF_WIDTH - 0.02, 2.46, -3.4), RoomGrid.painted_size("kings_shelf", 1.5), -90.0)
	_theirs[_stash("kings' shelf", "The best of everything in the shop, dusted and faced up. There's a line painted round it on the floor, and the family steps over the line.", {"canned_food": 3, "rice_ball": 2, "water": 2, "kaff_can": 2}, Vector3(HALF_WIDTH - 0.5, 0.75, -3.4))] = 0
	var line := MeshBatch.new()
	var red := MegablockKit.flat(BrutalistKit.KINGS_RED, 0.8)
	line.box_at(red, Vector3(0.05, 0.004, 2.5), Vector3(HALF_WIDTH - 1.0, 0.015, -3.4), false)
	for z: float in [-4.65, -2.15]:
		line.box_at(red, Vector3(1.0, 0.004, 0.05), Vector3(HALF_WIDTH - 0.5, 0.015, z), false)
	line.build(self, "Line", false)
	# The middle of the floor: what came up from the growers, such as it is.
	FurnitureKit.steel_table(self, Vector3(0.2, 0.0, -2.45), 90.0, Vector2(1.3, 0.8), Color(0.4, 0.33, 0.24))
	for k in 2:
		GrimeKit.model(self, "wicker_basket_01", Vector3(0.2, 0.8, -2.75 + k * 0.58), k * 35.0, 0.85, false)
	for k in 11:
		GrimeKit.model(self, "sweet_potato", Vector3(0.1 + 0.1 * (k % 3), 0.9 + 0.035 * (k % 2), -2.82 + 0.1 * (k / 3 % 2) + (0.58 if k > 6 else 0.0)), k * 71.0, 1.0, false)
	MegablockKit.crate(self, Vector3(-0.1, 0.0, -0.62), 3.0, "plastic")
	GrimeKit.model(self, "wooden_crate_01", Vector3(1.25, 0.0, -0.6), 92.0)
	GrimeKit.model(self, "cardboard_box_01", Vector3(-3.7, 0.0, -0.75), 12.0)
	GrimeKit.model(self, "plastic_jerrycan", Vector3(-3.75, 0.0, -1.35), 30.0)
	GrimeKit.model(self, "standing_chalkboard_01", Vector3(-1.35, 0.0, -0.45), 190.0)


func _build_counter() -> void:
	FurnitureKit.service_counter(self, Vector3(1.0, 0.0, COUNTER_Z), 0.0, 4.0, GOODS_WARM, Color(0.16, 0.26, 0.19))
	GrimeKit.model(self, "CashRegister_01", Vector3(0.3, 1.09, COUNTER_Z), 0.0, 0.9, false)
	GrimeKit.model(self, "vintage_electric_kettle", Vector3(2.6, 1.09, COUNTER_Z - 0.1), 40.0, 1.0, false)
	GrimeKit.model(self, "binder_notebook", Vector3(1.05, 1.09, COUNTER_Z + 0.05), 12.0, 1.0, false)
	var batch := MeshBatch.new()
	# Their tin: a big one, with the slot worn shiny.
	var tin := Vector3(1.85, 1.09, COUNTER_Z + 0.12)
	batch.cylinder(MegablockKit.metal_panel(Color(0.42, 0.07, 0.05)), 0.12, 0.24, _at(tin + Vector3.UP * 0.12), true, true, 18)
	batch.cylinder(FurnitureKit.bright_metal(), 0.123, 0.02, _at(tin + Vector3.UP * 0.24), true, false, 18)
	batch.box_at(MegablockKit.flat(Color(0.01, 0.01, 0.01)), Vector3(0.1, 0.004, 0.014), tin + Vector3.UP * 0.252, false)
	BrutalistKit.crown_tag(batch, _at(tin + Vector3(0.0, 0.12, 0.124)), 0.17)
	# A flap in the counter's end for the family, shut.
	batch.box_at(Scenery.wood(Color(0.32, 0.23, 0.15)), Vector3(1.15, 0.05, 0.6), Vector3(3.6, 1.05, COUNTER_Z), false)
	batch.add_solid(Vector3(1.2, 1.1, 0.5), _at(Vector3(3.6, 0.55, COUNTER_Z)))
	batch.box_at(Scenery.wood(Color(0.24, 0.18, 0.13)), Vector3(1.15, 0.95, 0.04), Vector3(3.6, 0.5, COUNTER_Z + 0.1), false)
	batch.build(self, "Counter")
	_theirs[_stash("kings' tin", "A paint tin with a crown on it and a slot in the lid, right by the till. The shop's takings go in the till. Then they go in here.", {"imperial_kin": 26}, tin + Vector3(0.0, 0.1, 0.1))] = 0
	# Behind it: the shelves they serve from.
	var behind: Array[Array] = [[0.75, DRINK, 0.3], [1.2, TINS + FRESH, 0.35], [1.62, HOUSE, 0.4]]
	_shelving(_at(Vector3(-1.0, 0.0, -DEPTH + 0.38)), 3.6, behind, 8203)
	GrimeKit.model(self, "wall_clock", Vector3(3.4, 2.1, -DEPTH + 0.03), 0.0, 1.0, false)
	GrimeKit.model(self, "folding_wooden_stool", Vector3(2.9, 0.0, -7.2), 20.0)
	UnclaimedKit.words(self, "NO CREDIT\nKINGS EXCEPTED", Vector3(1.0, 2.45, -DEPTH + 0.03), 0.0, 0.17, Color(0.5, 0.12, 0.08), UnclaimedKit.STENCIL)


## Where the three of them live: a double bunk, a stove, a table, behind a
## partition with half a curtain.
func _build_back_room() -> void:
	var batch := MeshBatch.new()
	var ply: Material = Scenery.wood(Color(0.4, 0.33, 0.24))
	for part: Vector2 in [Vector2(-HALF_WIDTH, NOOK_GAP.x), Vector2(NOOK_GAP.y, NOOK_X)]:
		batch.box_at(ply, Vector3(part.y - part.x, HEIGHT, 0.07), Vector3((part.x + part.y) / 2.0, HEIGHT / 2.0, NOOK_Z))
	batch.box_at(ply, Vector3(NOOK_GAP.y - NOOK_GAP.x, HEIGHT - 2.1, 0.07), Vector3((NOOK_GAP.x + NOOK_GAP.y) / 2.0, (HEIGHT + 2.1) / 2.0, NOOK_Z))
	# (Open at the counter end, so she can hear her father.)
	batch.box_at(ply, Vector3(0.07, HEIGHT, 2.0), Vector3(NOOK_X, HEIGHT / 2.0, -DEPTH + 1.0))
	batch.build(self, "Partition")
	FurnitureKit.curtain(self, Vector3(NOOK_GAP.x + 0.02, 2.08, NOOK_Z + 0.08), Vector3(NOOK_GAP.x + 0.42, 2.08, NOOK_Z + 0.08), 1.95, Color(0.46, 0.3, 0.2))
	FurnitureKit.bunk(self, Vector3(-3.0, 0.0, -DEPTH + 0.5), 90.0, Color(0.4, 0.26, 0.2), true)
	GrimeKit.model(self, "small_wooden_table_01", Vector3(-3.75, 0.0, -6.1), 90.0)
	GrimeKit.model(self, "wooden_bowl_02", Vector3(-3.75, _top("small_wooden_table_01"), -6.1), 0.0, 1.0, false)
	GrimeKit.model(self, "hanging_picture_frame_01", Vector3(-HALF_WIDTH + 0.03, 1.6, -6.1), 90.0, 1.0, false)


## Near enough how high the scan's top is, to stand things on.
static func _top(_asset: String) -> float:
	return 0.56


func _build_lights() -> void:
	for entry: Array in [[Vector3(-1.2, HEIGHT - 0.05, -2.2), 2.7, 6.0], [Vector3(1.4, HEIGHT - 0.05, -3.7), 2.7, 6.0], [Vector3(1.0, HEIGHT - 0.05, -6.6), 1.9, 5.0], [Vector3(-2.9, HEIGHT - 0.05, -6.6), 1.5, 4.0]]:
		FurnitureKit.pendant_lamp(self, entry[0], 0.02, GOODS_WARM, entry[1], entry[2])


func _stash(label_text: String, description: String, contents: Dictionary, pos: Vector3) -> KingsStash:
	var box := KingsStash.new()
	box.name = label_text.replace("'", "").to_pascal_case() + "Stash"
	box.label = label_text
	box.description = description
	box.contents = contents
	box.position = pos
	add_child(box)
	return box


# --- Who's here -----------------------------------------------------------------------

func _add_family() -> void:
	_person({
		"id": "sabos_ilka", "name": "Ilka Sabo", "role": "Shopkeeper", "dialogue": "sabos_ilka", "idle": "Idle_Hands_On_Hips",
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"], "top": Color(0.36, 0.42, 0.34), "hair": Color(0.34, 0.24, 0.18), "height": 0.94, "build": 1.0, "gear": [["hair_bun", Color(0.13, 0.09, 0.07)], ["apron", Color(0.5, 0.44, 0.32)]]},
		"face": {"seed": 8301, "race": "caucasian", "age": 0.5}, "voice": {"pitch": 168.0, "vowels": "aei", "rasp": 0.15, "rate": 1.05},
		"examine": "Sleeves rolled, pencil through her hair. She's got one smile for customers and one for the man by the window, and you can see the join.",
		"lines": ["Beans, water, rice. Potatoes if you're early.", "Vesna, face up the bottom row.", "It's fresh. It was fresh. It's fine."],
	}, Vector3(0.9, 0.0, -5.95), Vector3(0.6, 0.0, 0.0))
	_person({
		"id": "sabos_old", "name": "Old Sabo", "role": "Shopkeeper's father", "dialogue": "sabos_old", "seat": 0.46,
		"look": {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03", "rehmanpolanski_beard_viking"], "top": Color(0.4, 0.34, 0.26), "hair": Color(1.5, 1.48, 1.44), "height": 0.94, "build": 0.9},
		"face": {"seed": 8312, "race": "caucasian", "age": 0.95}, "voice": {"pitch": 98.0, "vowels": "oua", "rasp": 0.4, "rate": 0.8},
		"examine": "Hands like old rope, folded on nothing. He's facing the shop through the gap in the curtain, and his lips move when the till rings: he's still adding up.",
		"lines": ["Where did I put that? It was in my hand.", "We used to have queues, you know. Right down the gallery.", "Who's that? Is that a customer?"],
	}, Vector3(-2.5, 0.0, -6.55), Vector3(-2.7, 0.0, 0.0))
	_person({
		"id": "sabos_vesna", "name": "Vesna", "role": "Shelf stacker", "dialogue": "sabos_vesna", "idle": "Idle_Arms_Crossed",
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02"], "top": Color(0.52, 0.32, 0.22), "hair": Color(0.3, 0.2, 0.15), "height": 0.93, "build": 0.9, "gear": [["headband", Color(0.2, 0.36, 0.3)]]},
		"face": {"seed": 8323, "race": "caucasian", "age": 0.25}, "voice": {"pitch": 196.0, "vowels": "iea", "rasp": 0.05, "rate": 1.2},
		"examine": "Twenty or so, with her mother's chin. She's putting tins out one at a time, slowly, so that there's always a reason to have her back to the window.",
		"lines": ["Labels to the front. Labels to the front.", "He's had four of these today.", "One day I'm going to put a dead rat on that shelf."],
	}, Vector3(-3.1, 0.0, -3.4), Vector3(-4.2, 0.0, -3.5))
	# Whoever sits needs something under them.
	GrimeKit.model(self, "wooden_stool_01", Vector3(-2.5, 0.0, -6.55), 0.0, 1.0, false)


func _person(spec: Dictionary, at: Vector3, toward: Vector3) -> void:
	var person := BoozerPatron.new()
	person.name = String(spec["id"]).to_pascal_case()
	person.npc_id = spec["id"]
	person.display_name = spec["name"]
	person.role = spec["role"]
	person.faction = "heights_dwellers"
	person.dialogue_id = spec["dialogue"]
	person.idle = spec.get("idle", "Idle")
	person.voice = spec["voice"]
	person.examine = spec["examine"]
	person.lines = spec["lines"]
	person.seat = spec.get("seat", -1.0)
	var look: Dictionary = spec["look"]
	look["face"] = NpcCast.face_for(spec["face"])
	person.look = look
	person.anchored = true
	person.position = at
	person.home_look = toward
	add_child(person)
	person.settle()
	people.append(person)


func _add_minder() -> void:
	minder = KingsSentry.new()
	minder.name = "SabosHaunch"
	minder.look = KingsLook.guard(5, {"height": 1.1, "build": 1.36, "face": NpcCast.face_for({"seed": 8334, "race": "african", "age": 0.4})})
	minder.voice = {"pitch": 80.0, "vowels": "aou", "rasp": 0.5, "rate": 0.85}
	minder.lines.assign(["Protected premises, this.", "What's in the pie, Ilka?", "Oi. You buying or are you looking?", "Four Kin for beans. Two of that's mine.", "Anyone been bothering you, Ilka? Apart from me?"])
	minder.examine = "The shop's protection. He's leaning on the window frame eating something off the red shelf, and there's a drift of wrappers round his boots."
	minder.crew = "sabos"
	var at := Vector3(2.7, 0.0, -1.35)
	minder.home = to_global(at)
	minder.position = at
	minder.lurk_facing = Vector3(-0.72, 0.0, -0.69).normalized()
	minder.ground = func() -> RID: return _map
	minder.npc_id = "sabos_haunch"
	minder.display_name = "Haunch"
	minder.role = "Protection"
	minder.dialogue_id = "sabos_haunch"
	minder.add_to_group(GameMusic.ENEMY_GROUP)
	add_child(minder)
	minder.engaged_changed.connect(_on_engaged)
	minder.defeated.connect(DialogueState.set_flag.bind(MINDER_DEAD_FLAG))
	if _player:
		minder.bind(_player, _player.get("stats"))
	var zone := NpcTalkZone.new()
	zone.name = "TalkZone"
	zone.npc = minder
	zone.radius = KingsEnforcer.TALK_RADIUS
	zone.marker_height = KingsEnforcer.TALK_MARKER_HEIGHT
	minder.add_child(zone)


func _bake() -> void:
	var mesh := NpcNavigation.bake_mesh(self, AABB(Vector3(-HALF_WIDTH, -0.5, -DEPTH), Vector3(HALF_WIDTH * 2.0, 3.0, DEPTH)), 0.5)
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)
	NavigationServer3D.region_set_transform(_region, global_transform)
	NavigationServer3D.region_set_navigation_mesh(_region, mesh)
	minder._build_navigation()


func _on_engaged(engaged: bool) -> void:
	if not engaged or has_meta("fought"):
		return
	set_meta("fought", true)
	var relations := _player.get("relations") as Relations
	if relations:
		relations.change(KingsCrew.FACTION, KingsCrew.FIGHT_STANDING)


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = KingsCrew.LOOK_EVERY
		_mind_the_boxes()
	_remark_in -= delta
	if _remark_in <= 0.0:
		_remark_in = randf_range(6.0, 13.0)
		if not _player.get("input_locked") and not minder.is_engaged():
			var speakers: Array = [minder] + people
			(speakers.pick_random() as Node).call("remark")


func _mind_the_boxes() -> void:
	for box: KingsStash in _theirs:
		var left := KingsCrew._count(box)
		var before: int = _theirs[box]
		_theirs[box] = left
		if left < before and minder.sees_player() and not minder.is_engaged():
			minder.warn(["That's the KINGS' shelf!", "Hand out the tin! OUT!", "You're robbing my robbing!"].pick_random())
			minder.provoke()


func dialogue_action(action: String, player: Node) -> String:
	if action == "sabos_week":
		(player.get("karma") as Karma).record("Paid the Sabos' week to the Kings for them", 4)
	return ""

class_name MenYa
extends Node3D
## Men-ya (面屋), the mask maker's: a dark, narrow shop on the east side with a
## wall of masks at the end of it, all looking at whoever comes in
## (MaskWall). Isamu Kure carves them, and fits filters behind the teeth, for
## people who don't want to be known and people who don't want to breathe it
## in. He can't remember a face himself. Built like the other single units
## (the node on the front line, centred, concourse toward -Z, the unit
## running back to +Z).
##
## It keeps the hive's hours: at curfew the shutter comes down (ShopHours)
## and Kure goes home. What a mask does for you is in Disguise and BadAir.
##
## DialogueState flags: MaskWall's, "masks_gift" (he has something put by for
## you) and "masks_gifted" (you've had it).

const GROUP := "men_ya"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 1
const SLOT := 1
const TRADER := "masks"
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
## Half the width of the room inside: narrower than the unit.
const HALF := 2.5
const CEILING := 4.2
const DOOR := Vector2(0.3, 2.0)
const DOOR_HEIGHT := 2.45
const WINDOW := Vector2(-2.15, -0.15)
const WINDOW_Y := Vector2(0.75, 2.45)
const SHUTTER_WIDTH := 4.9
const SHUTTER_HEIGHT := 2.75
## His side of the shop: a counter down the room, with the bench behind it.
const COUNTER := Rect2(-0.95, 2.7, 0.55, 3.1)
const COUNTER_HEIGHT := 0.94

const VERMILION := Color(0.72, 0.1, 0.045)
const GOLD := Color(0.95, 0.7, 0.28)
const CANDLE := Color(1.0, 0.6, 0.26)
const SIGN_FONT := "res://assets/fonts/DelaGothicOne-Menya.ttf"
const BRUSH_FONT := "res://assets/fonts/YujiBoku-Menya.ttf"

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var keeper: Npc
var wall: MaskWall

## Lights that go off when he does.
var _day_lights: Array[Light3D] = []
var _concrete: Material
var _charred: Material
var _dark: Material
var _lacquer: Material
var _gilt: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if its front covers the wall at `px` along a side, or comes within
## `margin` metres of it.
static func covers(side: int, px: float, margin := 0.6) -> bool:
	return side == SIDE and absf(px - center_x()) < Megablock.SLOT_WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> MenYa:
	return tree.get_first_node_in_group(GROUP) as MenYa if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.seed = 8080
	_concrete = MegablockKit.old_concrete()
	_charred = BoozerKit.wood(Color(0.17, 0.145, 0.13), 0.8)
	_dark = BoozerKit.wood(Color(0.34, 0.24, 0.18), 0.6)
	_lacquer = FukuGrime.dirty(Color(0.2, 0.03, 0.02), 0.6)
	_gilt = FukuGrime.dirty(Color(0.4, 0.26, 0.09), 0.6)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Shell", _build_shell], ["Cladding", _build_cladding], ["Eave", _build_eave], ["Signboard", _build_signboard], ["Room", _build_room], ["BackWall", _build_back], ["Counter", _build_counter], ["Bench", _build_bench], ["Shelves", _build_shelves], ["Window", _build_window]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_signs()
	_build_masks()
	_build_dressing()
	_build_lights()
	_place_keeper()
	_build_hours()


# --- Outside -----------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var h := frontage_height
	for span: Vector2 in [Vector2(-half, WINDOW.x), Vector2(WINDOW.y, DOOR.x), Vector2(DOOR.y, half)]:
		_wall(batch, span.x, span.y, 0.0, h)
	_wall(batch, DOOR.x, DOOR.y, DOOR_HEIGHT, h)
	_wall(batch, WINDOW.x, WINDOW.y, 0.0, WINDOW_Y.x)
	_wall(batch, WINDOW.x, WINDOW.y, WINDOW_Y.y, h)
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	var deep := DEPTH - FRONT_WALL
	batch.box(_concrete, Vector3(SIDE_WALL, h, deep), Transform3D(Basis.IDENTITY, Vector3(-half + SIDE_WALL / 2.0, h / 2.0, mid_z)))
	# The unit's as wide as its neighbours. The room isn't.
	batch.box(_concrete, Vector3(half - SIDE_WALL - HALF, INSIDE_HEIGHT, deep), Transform3D(Basis.IDENTITY, Vector3(-(half - SIDE_WALL + HALF) / 2.0, INSIDE_HEIGHT / 2.0, mid_z)))
	batch.box(_concrete, Vector3(half - HALF, INSIDE_HEIGHT, deep), Transform3D(Basis.IDENTITY, Vector3((half + HALF) / 2.0, INSIDE_HEIGHT / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	batch.box(_concrete, Vector3(WIDTH, h, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, h / 2.0, DEPTH + BACK_WALL / 2.0)))


## Boards charred black against damp and beetles, and a frame to the openings.
func _build_cladding(batch: MeshBatch) -> void:
	var top := 7.6
	var x := -WIDTH / 2.0 + 0.09
	while x < WIDTH / 2.0:
		var bottom := 0.0
		if x > WINDOW.x - 0.08 and x < WINDOW.y + 0.08:
			bottom = WINDOW_Y.y
		elif x > DOOR.x - 0.08 and x < DOOR.y + 0.08:
			bottom = DOOR_HEIGHT
		if _rng.randf() < 0.07 and bottom == 0.0:
			# Fallen off, or gone on somebody's fire.
			x += 0.175
			continue
		var short := _rng.randf_range(0.0, 0.25) if _rng.randf() < 0.3 else 0.0
		var high := top - bottom - short
		var tone := 0.8 + _rng.randf() * 0.5
		batch.box(_charred, Vector3(0.165, high, 0.035), Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.002, 0.002)), Vector3(x, bottom + high / 2.0, -0.02 - _rng.randf() * 0.012)), false, Color(tone, tone, tone))
		if bottom == WINDOW_Y.y:
			batch.box(_charred, Vector3(0.165, WINDOW_Y.x, 0.035), Transform3D(Basis.IDENTITY, Vector3(x, WINDOW_Y.x / 2.0, -0.025)), false, Color(tone, tone, tone))
		x += 0.175
	# Tin nailed over what's rotted through.
	var tin := MegablockKit.rusted_metal()
	for patch: Array in [[Vector3(-3.25, 1.15, -0.055), Vector2(1.05, 1.5), 0.03], [Vector3(-1.55, 5.75, -0.055), Vector2(1.3, 0.95), -0.05], [Vector3(1.75, 6.95, -0.055), Vector2(1.0, 0.8), 0.07], [Vector3(-1.2, 0.36, -0.06), Vector2(1.5, 0.62), -0.02]]:
		batch.box(tin, Vector3((patch[1] as Vector2).x, (patch[1] as Vector2).y, 0.012), Transform3D(Basis(Vector3.BACK, patch[2]), patch[0]), false)
	for y: float in [3.9, 7.62]:
		batch.box(_dark, Vector3(WIDTH - 0.05, 0.14, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.06)), false)
	var red := FukuGrime.dirty(Color(0.27, 0.05, 0.03), 0.8)
	for span: Vector3 in [Vector3(DOOR.x, DOOR.y, 0.0), Vector3(WINDOW.x, WINDOW.y, WINDOW_Y.x)]:
		var high := DOOR_HEIGHT if span.z == 0.0 else WINDOW_Y.y
		for px: float in [span.x + 0.04, span.y - 0.04]:
			batch.box(red, Vector3(0.09, high - span.z, FRONT_WALL + 0.06), Transform3D(Basis.IDENTITY, Vector3(px, (high + span.z) / 2.0, FRONT_WALL / 2.0)), false)
		for y: float in ([high - 0.04] if span.z == 0.0 else [high - 0.04, span.z + 0.04]):
			batch.box(red, Vector3(span.y - span.x, 0.09, FRONT_WALL + 0.06), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, y, FRONT_WALL / 2.0)), false)
	# A worn stone step, and salt in two dishes to keep things out. Or in.
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(1.9, 0.05, 0.55), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, 0.02, -0.12)), 0.015, false)
	for px: float in [DOOR.x - 0.16, DOOR.y + 0.42]:
		batch.cylinder(_dark, 0.09, 0.03, Transform3D(Basis.IDENTITY, Vector3(px, 0.015, -0.34)))
		batch.lathe(MegablockKit.flat(Color(0.85, 0.84, 0.8), 0.95), PackedVector2Array([Vector2(0.07, 0.03), Vector2(0.035, 0.09), Vector2(0.0, 0.13)]), Transform3D(Basis.IDENTITY, Vector3(px, 0.0, -0.34)), 12)


## A little tiled roof over the front, missing some.
func _build_eave(batch: MeshBatch) -> void:
	var clay: Array[Material] = [MegablockKit.flat(Color(0.075, 0.08, 0.09), 0.42), MegablockKit.flat(Color(0.1, 0.1, 0.105), 0.5), MegablockKit.flat(Color(0.065, 0.075, 0.075), 0.55)]
	var high := Vector3(0.0, 3.86, -0.06)
	var low := Vector3(0.0, 3.32, -1.3)
	var slope := (low - high).normalized()
	var tilt := Basis(Vector3.RIGHT, -atan2(high.y - low.y, high.z - low.z))
	var run := high.distance_to(low)
	var middle := (high + low) / 2.0
	batch.box(_charred, Vector3(WIDTH - 0.12, 0.05, run), Transform3D(tilt, middle), false)
	var out := tilt.y
	for column in 21:
		var x := -WIDTH / 2.0 + 0.2 + column * 0.38
		for row in 5:
			if (column == 4 and row > 2) or (column == 15 and row == 4) or (column == 16 and row > 3):
				continue
			var at := high + slope * (run * (row + 0.5) / 5.0) + out * (0.05 + 0.012 * (row % 2)) + Vector3(x, 0.0, 0.0)
			batch.box(clay[_rng.randi() % 3], Vector3(0.37, 0.025, run / 5.0 + 0.03), Transform3D(tilt * Basis(Vector3.RIGHT, 0.05), at), false)
		var from := high + out * 0.075 + Vector3(x - 0.19, 0.0, 0.0)
		var to := low + out * 0.06 + Vector3(x - 0.19, 0.0, 0.0)
		if column != 16:
			batch.rod(clay[column % 3], 0.05, from, to, true)
			batch.cylinder(clay[1], 0.065, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), to + Vector3(0.0, 0.0, -0.01)))
	batch.rod(clay[0], 0.09, high + Vector3(-WIDTH / 2.0 + 0.05, 0.09, 0.0), high + Vector3(WIDTH / 2.0 - 0.05, 0.09, 0.0), true)
	batch.box(_dark, Vector3(WIDTH - 0.1, 0.1, 0.06), Transform3D(Basis.IDENTITY, low + Vector3(0.0, -0.02, 0.05)), false)
	# Rafters, and brackets down to the wall.
	for k in 14:
		var x := -WIDTH / 2.0 + 0.3 + k * 0.57
		batch.box(_dark, Vector3(0.06, 0.07, run - 0.1), Transform3D(tilt, middle - out * 0.06 + Vector3(x, 0.0, 0.0)), false)
	for x: float in [-3.75, 3.75]:
		batch.rod(_dark, 0.05, Vector3(x, 2.75, -0.03), Vector3(x, 3.4, -0.95), true)


## The board with his name for it, and the face over it.
func _build_signboard(batch: MeshBatch) -> void:
	var lean := Basis(Vector3.RIGHT, -0.12)
	batch.bevel_box(_dark, Vector3(3.7, 1.3, 0.12), Transform3D(lean, Vector3(0.0, 4.72, -0.34)), 0.03, false)
	batch.box(_lacquer, Vector3(3.44, 1.06, 0.02), Transform3D(lean, Vector3(0.0, 4.72, -0.34) + lean * Vector3(0.0, 0.0, -0.065)), false)
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		batch.box(_gilt, Vector3(0.3, 0.3, 0.02), Transform3D(lean, Vector3(0.0, 4.72, -0.34) + lean * Vector3(corner.x * 1.71, corner.y * 0.51, -0.06)), false)
	for x: float in [-1.5, 1.5]:
		batch.rod(FurnitureKit.black_iron(), 0.02, Vector3(x, 5.7, -0.03), Vector3(x, 5.3, -0.4), true)
	# A ring of red neon behind the great fox, one length of it dead.
	var tube := MegablockKit.glow(Color(1.0, 0.1, 0.04), 3.2)
	var dead := MegablockKit.flat(Color(0.2, 0.05, 0.045), 0.3)
	var centre := Vector3(0.0, 6.55, -0.16)
	for k in 40:
		var a := TAU * k / 40.0
		var b := TAU * (k + 1) / 40.0
		batch.rod(dead if k in [5, 6, 7, 8, 21, 22, 30, 31, 32, 33] else tube, 0.028, centre + Vector3(cos(a), sin(a), 0.0) * 1.22, centre + Vector3(cos(b), sin(b), 0.0) * 1.22)
	batch.cylinder(_lacquer, 1.12, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), centre + Vector3(0.0, 0.0, 0.08)), true, false, 40)
	for x: float in [-0.5, 0.5]:
		batch.rod(FurnitureKit.black_iron(), 0.03, Vector3(x, 6.6, 0.0), Vector3(x * 0.6, 6.6, -0.55), true)
	# Tall banners either side.
	for side: float in [-1.0, 1.0]:
		var cloth := FukuGrime.dirty(Color(0.32, 0.05, 0.03) if side > 0.0 else Color(0.07, 0.06, 0.06), 1.0)
		var x := side * 2.95
		batch.rod(FurnitureKit.black_iron(), 0.02, Vector3(x - 0.55, 7.35, -0.3), Vector3(x + 0.55, 7.35, -0.3), true)
		for px: float in [x - 0.4, x + 0.4]:
			batch.rod(FurnitureKit.black_iron(), 0.015, Vector3(px, 7.35, 0.0), Vector3(px, 7.35, -0.3))
		var folds := 9
		var drop := 10
		for i in folds:
			for j in drop:
				if (side < 0.0 and j == 9 and i in [2, 3, 6]) or (side > 0.0 and j == 9 and i in [0, 7, 8]):
					continue
				var corners: Array[Vector3] = []
				for step: Vector2i in [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0)]:
					var u := float(i + step.x) / folds
					var v := float(j + step.y) / drop
					corners.append(Vector3(x + 0.46 - u * 0.92, 7.35 - v * 3.1, -0.3 - 0.035 * v * sin(u * 9.0 + v * 2.0 + side)))
				batch.triangle(cloth, corners[0], corners[1], corners[2], Transform3D.IDENTITY)
				batch.triangle(cloth, corners[0], corners[2], corners[3], Transform3D.IDENTITY)
	# A bamboo rack of the cheap ones, on a chain, to the left of the door.
	var bamboo := MegablockKit.flat(Color(0.42, 0.33, 0.15), 0.55)
	for x: float in [2.58, 3.72]:
		batch.rod(bamboo, 0.028, Vector3(x, 0.0, -0.38), Vector3(x, 2.5, -0.12), true)
	for k in 5:
		batch.rod(bamboo, 0.018, Vector3(2.45, 0.42 + k * 0.48, -0.36 + k * 0.048), Vector3(3.85, 0.42 + k * 0.48, -0.36 + k * 0.048), true)


# --- Inside ------------------------------------------------------------------------

func _build_room(batch: MeshBatch) -> void:
	# Boards worn pale down the middle.
	for i in 20:
		var x := -HALF + 0.125 + i * 0.25
		var worn := 0.75 + 0.55 * exp(-pow((x - 0.9) / 0.7, 2.0)) + _rng.randf_range(-0.08, 0.08)
		batch.box(_dark, Vector3(0.243, 0.03, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, 0.0, (DEPTH + FRONT_WALL) / 2.0)), false, Color(worn, worn, worn))
	# Panelled to shoulder height, dark plaster over.
	var plaster := FukuGrime.dirty(Color(0.13, 0.095, 0.075), 0.9)
	for side: float in [-1.0, 1.0]:
		batch.box(plaster, Vector3(0.03, CEILING, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(side * (HALF - 0.015), CEILING / 2.0, (DEPTH + FRONT_WALL) / 2.0)), false)
		var z := FRONT_WALL + 0.11
		while z < DEPTH:
			var tone := _rng.randf_range(0.75, 1.15)
			batch.box(_charred, Vector3(0.03, 1.15, 0.21), Transform3D(Basis.IDENTITY, Vector3(side * (HALF - 0.04), 0.575, z)), false, Color(tone, tone, tone))
			z += 0.22
		batch.box(_dark, Vector3(0.09, 0.08, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(side * (HALF - 0.045), 1.18, (DEPTH + FRONT_WALL) / 2.0)), false)
		for pz: float in [0.5, 2.55, 5.95, 8.42]:
			batch.box(_dark, Vector3(0.14, CEILING, 0.14), Transform3D(Basis.IDENTITY, Vector3(side * (HALF - 0.07), CEILING / 2.0, pz)), false)
	batch.box(plaster, Vector3(HALF * 2.0, 0.04, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, CEILING + 0.1, DEPTH / 2.0)), false)
	for pz: float in [0.5, 1.5, 2.55, 3.7, 4.8, 5.95, 7.2, 8.42]:
		batch.box(_dark, Vector3(HALF * 2.0, 0.17, 0.13), Transform3D(Basis.IDENTITY, Vector3(0.0, CEILING, pz)), false)
	# Inside of the front wall.
	for span: Vector2 in [Vector2(-HALF, WINDOW.x), Vector2(WINDOW.y, DOOR.x), Vector2(DOOR.y, HALF)]:
		batch.box(plaster, Vector3(span.y - span.x, CEILING, 0.02), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, CEILING / 2.0, FRONT_WALL + 0.01)), false)
	batch.box(plaster, Vector3(HALF * 2.0, CEILING - DOOR_HEIGHT, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, (CEILING + DOOR_HEIGHT) / 2.0, FRONT_WALL + 0.01)), false)
	# A long red runner, from the door to the wall of them.
	var runner := FukuGrime.dirty(Color(0.15, 0.03, 0.025), 1.0)
	var border := FukuGrime.dirty(Color(0.2, 0.14, 0.07), 1.0)
	batch.box(runner, Vector3(1.05, 0.012, 6.2), Transform3D(Basis.IDENTITY, Vector3(1.05, 0.022, 4.1)), false)
	for x: float in [0.56, 1.54]:
		batch.box(border, Vector3(0.05, 0.014, 6.2), Transform3D(Basis.IDENTITY, Vector3(x, 0.023, 4.1)), false)


## Red lacquer boards behind the masks, a rail to each row, and the step below
## with its candles.
func _build_back(batch: MeshBatch) -> void:
	var z := DEPTH
	batch.box(_lacquer, Vector3(HALF * 2.0 - 0.28, CEILING - 0.1, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, CEILING / 2.0, z - 0.02)), false)
	for row in MaskWall.ROWS:
		batch.box(_dark, Vector3(HALF * 2.0 - 0.28, 0.035, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, MaskWall.LOWEST - 0.21 + row * MaskWall.PITCH.y, z - 0.06)), false)
	for x: float in [-1.6, 0.0, 1.6]:
		batch.box(_gilt, Vector3(0.02, CEILING - 1.0, 0.01), Transform3D(Basis.IDENTITY, Vector3(x * 1.02, CEILING / 2.0 + 0.35, z - 0.05)), false)
	batch.box(_charred, Vector3(HALF * 2.0 - 0.1, 0.5, 0.62), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, z - 0.36)))
	batch.box(_dark, Vector3(HALF * 2.0 - 0.1, 0.05, 0.7), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, z - 0.38)), false)
	batch.box(_charred, Vector3(HALF * 2.0 - 0.1, 0.2, 0.25), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.64, z - 0.15)), false)
	var wax := MegablockKit.flat(Color(0.78, 0.7, 0.55), 0.5)
	var red_wax := MegablockKit.flat(Color(0.5, 0.05, 0.03), 0.45)
	var flame := MegablockKit.glow(Color(1.0, 0.62, 0.22), 5.0)
	for k in 27:
		var x := -2.2 + k * 0.17 + _rng.randf_range(-0.05, 0.05)
		var tall := _rng.randf_range(0.05, 0.2)
		var at := Vector3(x, 0.545, z - _rng.randf_range(0.4, 0.62))
		if _rng.randf() < 0.45:
			at = Vector3(x, 0.74, z - 0.12)
		batch.cylinder(wax if k % 3 else red_wax, _rng.randf_range(0.018, 0.032), tall, Transform3D(Basis.IDENTITY, at + Vector3.UP * tall / 2.0))
		if _rng.randf() < 0.8:
			batch.lathe(flame, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.009, 0.014), Vector2(0.005, 0.034), Vector2(0.0, 0.052)]), Transform3D(Basis.IDENTITY, at + Vector3.UP * (tall + 0.006)), 6)
	# Offerings, and a bowl of sand stuck with incense.
	batch.lathe(MegablockKit.flat(Color(0.12, 0.2, 0.2), 0.25), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.17, 0.12), Vector2(0.15, 0.12), Vector2(0.0, 0.1)]), Transform3D(Basis.IDENTITY, Vector3(1.05, 0.545, z - 0.52)), 18)
	for k in 7:
		var foot := Vector3(1.05 + _rng.randf_range(-0.08, 0.08), 0.64, z - 0.52 + _rng.randf_range(-0.06, 0.06))
		var tip := foot + Vector3(_rng.randf_range(-0.02, 0.02), _rng.randf_range(0.12, 0.2), 0.0)
		batch.rod(red_wax, 0.003, foot, tip)
		batch.box(MegablockKit.glow(Color(1.0, 0.3, 0.08), 3.0), Vector3.ONE * 0.007, Transform3D(Basis.IDENTITY, tip), false)
	# A straw rope along the top, hung with paper.
	var straw := MegablockKit.flat(Color(0.5, 0.4, 0.2), 1.0)
	var before: Array[Vector3] = []
	for k in 61:
		var t := k / 60.0
		var middle := Vector3(lerpf(-2.3, 2.3, t), 3.98 - 0.16 * sin(PI * t * 3.0) * signf(sin(PI * t * 3.0)), z - 0.24)
		var now: Array[Vector3] = []
		for strand in 3:
			var a := t * 42.0 + strand * TAU / 3.0
			now.append(middle + Vector3(0.0, cos(a), sin(a)) * 0.03)
			if not before.is_empty():
				batch.rod(straw, 0.03, before[strand], now[strand])
		before = now
	var paper := MegablockKit.flat(Color(0.86, 0.83, 0.76), 0.95)
	for x: float in [-1.53, -0.77, 0.0, 0.77, 1.53]:
		var at := Vector3(x, 3.86, z - 0.28)
		for fold in 4:
			batch.box(paper, Vector3(0.085, 0.1, 0.003), Transform3D(Basis(Vector3.BACK, 0.12), at + Vector3(0.022 * (1 if fold % 2 else -1), -0.09 * fold, 0.002 * fold)), false)


## Down the middle of the room, so you see him side on, at work.
func _build_counter(batch: MeshBatch) -> void:
	var c := COUNTER.get_center()
	var x := COUNTER.end.x
	batch.box(_charred, Vector3(COUNTER.size.x - 0.06, COUNTER_HEIGHT - 0.06, COUNTER.size.y), Transform3D(Basis.IDENTITY, Vector3(c.x, (COUNTER_HEIGHT - 0.06) / 2.0, c.y)))
	batch.bevel_box(_lacquer, Vector3(COUNTER.size.x + 0.1, 0.06, COUNTER.size.y + 0.08), Transform3D(Basis.IDENTITY, Vector3(c.x, COUNTER_HEIGHT - 0.03, c.y)), 0.015, false)
	batch.box(_gilt, Vector3(0.012, 0.02, COUNTER.size.y + 0.08), Transform3D(Basis.IDENTITY, Vector3(x + 0.052, COUNTER_HEIGHT - 0.03, c.y)), false)
	# Lattice on the front of it, lit from behind.
	batch.box(MegablockKit.glow(Color(1.0, 0.42, 0.13), 0.55), Vector3(0.01, 0.6, COUNTER.size.y - 0.3), Transform3D(Basis.IDENTITY, Vector3(x - 0.026, 0.44, c.y)), false)
	var z := COUNTER.position.y + 0.15
	while z < COUNTER.end.y - 0.1:
		batch.box(_charred, Vector3(0.03, 0.64, 0.025), Transform3D(Basis.IDENTITY, Vector3(x - 0.01, 0.44, z)), false)
		z += 0.093
	for y: float in [0.14, 0.44, 0.74]:
		batch.box(_charred, Vector3(0.035, 0.035, COUNTER.size.y), Transform3D(Basis.IDENTITY, Vector3(x - 0.008, y, c.y)), false)
	# Returns to the wall at both ends: a screen at the front, a gate behind.
	for end: Array in [[COUNTER.position.y, 2.1], [COUNTER.end.y, 0.94]]:
		var width := COUNTER.position.x + HALF
		var high: float = end[1]
		var mid := Vector3(-HALF + width / 2.0, high / 2.0, end[0])
		batch.add_solid(Vector3(width, high, 0.08), Transform3D(Basis.IDENTITY, mid))
		for k in 9:
			batch.box(_charred, Vector3(0.035, high, 0.05), Transform3D(Basis.IDENTITY, Vector3(-HALF + 0.05 + k * (width - 0.05) / 8.0, high / 2.0, end[0])), false)
		for y: float in [0.1, high * 0.5, high - 0.04]:
			batch.box(_dark, Vector3(width, 0.06, 0.07), Transform3D(Basis.IDENTITY, Vector3(mid.x, y, end[0])), false)
	# An abacus, a hand mirror face down, a brass dish.
	var abacus := Transform3D(Basis(Vector3.UP, 0.2), Vector3(-0.62, COUNTER_HEIGHT + 0.015, 5.3))
	for dx: float in [-0.08, 0.08]:
		batch.box(_dark, Vector3(0.016, 0.03, 0.36), abacus * Transform3D(Basis.IDENTITY, Vector3(dx, 0.0, 0.0)), false)
	for k in 11:
		var dz := -0.16 + k * 0.032
		batch.rod(FurnitureKit.bright_metal(), 0.0025, abacus * Vector3(-0.08, 0.0, dz), abacus * Vector3(0.08, 0.0, dz))
		for bead in 5:
			batch.cylinder(_lacquer, 0.012, 0.011, abacus * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-0.065 + bead * 0.014 + (0.045 if (bead * 3 + k) % 4 > 1 else 0.0), 0.0, dz)))
	batch.cylinder(BoozerKit.brass(), 0.09, 0.012, Transform3D(Basis.IDENTITY, Vector3(-0.68, COUNTER_HEIGHT + 0.006, 3.05)))
	for k in 6:
		batch.cylinder(BoozerKit.brass(), 0.014, 0.004, Transform3D(Basis(Vector3.RIGHT, 0.1 * k), Vector3(-0.68 + _rng.randf_range(-0.05, 0.05), COUNTER_HEIGHT + 0.015, 3.05 + _rng.randf_range(-0.05, 0.05))))
	# Stands for the ones you can try.
	for sz: float in [3.42, 4.78]:
		_stand(batch, Vector3(-0.68, COUNTER_HEIGHT, sz), 0.2)


func _stand(batch: MeshBatch, foot: Vector3, high: float) -> void:
	batch.cylinder(_dark, 0.08, 0.025, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.012))
	batch.rod(_dark, 0.012, foot, foot + Vector3.UP * high, true)


## Where he works, along the wall behind him: blanks, gouges, paint, filters.
func _build_bench(batch: MeshBatch) -> void:
	var x := -HALF + 0.38
	var mid := 4.25
	var length := 2.9
	var top := 0.84
	batch.box(BoozerKit.wood(Color(0.62, 0.47, 0.33)), Vector3(0.66, 0.08, length), Transform3D(Basis.IDENTITY, Vector3(x, top - 0.04, mid)))
	batch.add_solid(Vector3(0.62, top, length), Transform3D(Basis.IDENTITY, Vector3(x, top / 2.0, mid)))
	for z: float in [mid - length / 2.0 + 0.1, mid, mid + length / 2.0 - 0.1]:
		batch.box(_dark, Vector3(0.55, top - 0.08, 0.08), Transform3D(Basis.IDENTITY, Vector3(x, (top - 0.08) / 2.0, z)), false)
	# Drawers under it, some of them not quite shut.
	for z: float in [3.15, 5.35]:
		for k in 3:
			var out := _rng.randf_range(0.0, 0.05)
			batch.box(_charred, Vector3(0.05 + out, 0.21, 0.6), Transform3D(Basis.IDENTITY, Vector3(x + 0.28 + out / 2.0, 0.15 + k * 0.235, z)), false)
			batch.cylinder(BoozerKit.brass(), 0.016, 0.02, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x + 0.315 + out, 0.15 + k * 0.235, z)))
	# Gouges in a roll, standing in pots, and on the wall in order of size.
	var steel := FurnitureKit.bright_metal()
	var handle := BoozerKit.wood(Color(0.85, 0.6, 0.38))
	for k in 14:
		var z := 3.0 + k * 0.1
		var size := 0.1 + k * 0.007
		batch.rod(handle, 0.011, Vector3(-HALF + 0.07, 1.5, z), Vector3(-HALF + 0.07, 1.5 + size, z), true)
		batch.rod(steel, 0.006, Vector3(-HALF + 0.07, 1.5, z), Vector3(-HALF + 0.07, 1.5 - size * 0.9, z), true)
	batch.box(_dark, Vector3(0.06, 0.05, 1.5), Transform3D(Basis.IDENTITY, Vector3(-HALF + 0.05, 1.48, 3.65)), false)
	for pot: Vector2 in [Vector2(x - 0.2, 5.45), Vector2(x - 0.2, 5.25)]:
		batch.cylinder(FurnitureKit.paint(Color(0.2, 0.26, 0.27)), 0.055, 0.13, Transform3D(Basis.IDENTITY, Vector3(pot.x, top + 0.065, pot.y)))
		for k in 7:
			var foot := Vector3(pot.x, top + 0.1, pot.y)
			batch.rod(handle, 0.005, foot, foot + Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(0.13, 0.2), _rng.randf_range(-0.05, 0.05)), true)
	# Paint, in whatever had a lid.
	var paints: Array[Color] = [Color(0.72, 0.07, 0.03), Color(0.86, 0.83, 0.75), Color(0.03, 0.03, 0.03), Color(0.75, 0.52, 0.12), Color(0.1, 0.25, 0.42), Color(0.6, 0.35, 0.28)]
	for k in 6:
		var at := Vector3(x + 0.16 + (k % 2) * 0.1, top + 0.03, 5.08 + k * 0.088)
		batch.cylinder(FurnitureKit.gunmetal(), 0.04, 0.06, Transform3D(Basis.IDENTITY, at))
		batch.cylinder(MegablockKit.flat(paints[k], 0.15), 0.034, 0.002, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.031))
	# Shavings, all over everything.
	var shaving := MegablockKit.flat(Color(0.62, 0.46, 0.28), 0.95)
	for k in 90:
		var on_bench := k < 45
		var at := Vector3(x + _rng.randf_range(-0.2, 0.3), top + 0.006, 4.1 + _rng.randf_range(-0.6, 0.6)) if on_bench else Vector3(_rng.randf_range(-1.75, -1.0), 0.022, 4.2 + _rng.randf_range(-1.1, 1.1))
		batch.box(shaving, Vector3(_rng.randf_range(0.02, 0.055), 0.004, 0.012), Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf() * TAU, _rng.randf_range(-0.5, 0.5))), at), false)
	# Blocks of cypress waiting their turn, and filter cans by the dozen.
	for k in 9:
		batch.box(FukuGrime.dirty(Color(0.55, 0.42, 0.26), 0.9), Vector3(0.24, 0.12, 0.3), Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.1, 0.1)), Vector3(x - 0.08, 1.98 + 0.125 * (k % 3), 3.1 + (k / 3) * 0.36)), false)
	batch.box(_dark, Vector3(0.42, 0.04, 2.9), Transform3D(Basis.IDENTITY, Vector3(-HALF + 0.24, 1.9, mid)), false)
	var can := FurnitureKit.paint(Color(0.25, 0.3, 0.24))
	for k in 24:
		var at := Vector3(-HALF + 0.16 + (k % 3) * 0.12, 1.975 + 0.1 * (k / 12), 4.45 + ((k % 12) / 3) * 0.13)
		batch.cylinder(can, 0.055, 0.09, Transform3D(Basis.IDENTITY, at))
		batch.cylinder(FurnitureKit.steel(), 0.035, 0.094, Transform3D(Basis.IDENTITY, at))


## The other wall: his chest of small drawers, boxes tied with cord, and a
## mirror with a cloth over it.
func _build_shelves(batch: MeshBatch) -> void:
	var x := HALF - 0.06
	# A stepped chest, the kind that was a staircase once.
	var z := 2.75
	for step in 4:
		var high := 0.55 + step * 0.42
		batch.box(_dark, Vector3(0.4, high, 0.62), Transform3D(Basis.IDENTITY, Vector3(x - 0.2, high / 2.0, z + step * 0.62)), false)
		var rows := 1 + step
		for r in rows:
			var y := 0.29 + r * 0.42
			for half: float in [-0.15, 0.15]:
				batch.box(_charred, Vector3(0.02, 0.34, 0.28), Transform3D(Basis.IDENTITY, Vector3(x - 0.41, y, z + step * 0.62 + half)), false)
				batch.box(FurnitureKit.black_iron(), Vector3(0.015, 0.09, 0.09), Transform3D(Basis.IDENTITY, Vector3(x - 0.42, y, z + step * 0.62 + half)), false)
				batch.box(BoozerKit.brass(), Vector3(0.025, 0.012, 0.06), Transform3D(Basis.IDENTITY, Vector3(x - 0.43, y - 0.02, z + step * 0.62 + half)), false)
	batch.add_solid(Vector3(0.42, 1.9, 2.5), Transform3D(Basis.IDENTITY, Vector3(x - 0.2, 0.95, 3.68)))
	# Boxes for masks, tied with red cord, on the steps and the shelf over them.
	var pale := FukuGrime.dirty(Color(0.5, 0.4, 0.26), 0.85)
	var cord := FurnitureKit.cloth(Color(0.45, 0.03, 0.03))
	var places: Array[Vector3] = [Vector3(x - 0.2, 0.55, 2.72), Vector3(x - 0.2, 0.71, 2.76), Vector3(x - 0.2, 1.39, 3.98), Vector3(x - 0.2, 1.81, 4.55), Vector3(x - 0.2, 1.97, 4.6), Vector3(x - 0.2, 2.13, 4.58)]
	for k in 7:
		places.append(Vector3(x - 0.17, 2.75, 1.25 + k * 0.42))
		if k % 3 != 1:
			places.append(Vector3(x - 0.17, 2.91, 1.27 + k * 0.42))
	for at in places:
		var turned := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12)), at + Vector3.UP * 0.075)
		var tone := _rng.randf_range(0.55, 0.95)
		batch.box(pale, Vector3(0.27, 0.15, 0.33), turned, false, Color(tone, tone, tone))
		batch.box(cord, Vector3(0.276, 0.156, 0.014), turned, false)
		batch.box(cord, Vector3(0.014, 0.156, 0.336), turned, false)
	batch.box(_dark, Vector3(0.36, 0.04, 3.2), Transform3D(Basis.IDENTITY, Vector3(x - 0.17, 2.73, 2.5)), false)
	# The mirror. He doesn't use it.
	batch.box(_lacquer, Vector3(0.05, 1.7, 0.85), Transform3D(Basis(Vector3.BACK, 0.05), Vector3(x - 0.03, 1.15, 1.65)), false)
	var sheet := FurnitureKit.cloth(Color(0.33, 0.3, 0.26))
	for k in 8:
		var dz := -0.4 + k * 0.1
		var a := Vector3(x - 0.1 - 0.02 * sin(k * 2.1), 0.62 + 0.08 * sin(k * 1.4), 1.65 + dz)
		var b := Vector3(x - 0.1 - 0.02 * sin((k + 1) * 2.1), 0.62 + 0.08 * sin((k + 1) * 1.4), 1.75 + dz)
		var up_a := Vector3(x - 0.075, 2.03, 1.65 + dz)
		var up_b := Vector3(x - 0.075, 2.03, 1.75 + dz)
		batch.triangle(sheet, a, b, up_b, Transform3D.IDENTITY)
		batch.triangle(sheet, a, up_b, up_a, Transform3D.IDENTITY)


func _build_window(batch: MeshBatch) -> void:
	var z := FRONT_WALL / 2.0
	var size := Vector2(WINDOW.y - WINDOW.x, WINDOW_Y.y - WINDOW_Y.x)
	var mid := Vector3((WINDOW.x + WINDOW.y) / 2.0, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, z)
	batch.box(FurnitureKit.glass(), Vector3(size.x, size.y, 0.03), Transform3D(Basis.IDENTITY, mid))
	for k in 4:
		batch.box(_charred, Vector3(0.03, size.y, 0.06), Transform3D(Basis.IDENTITY, Vector3(WINDOW.x + size.x * (0.03 + k * 0.313), mid.y, z)), false)
	# A stepped stand draped in red, and a black screen behind it.
	var red := FukuGrime.dirty(Color(0.24, 0.04, 0.025), 1.0)
	for step in 2:
		batch.box(red, Vector3(size.x - 0.1, 0.8 + step * 0.32, 0.3), Transform3D(Basis.IDENTITY, Vector3(mid.x, (0.8 + step * 0.32) / 2.0, FRONT_WALL + 0.2 + step * 0.3)), false)
	batch.add_solid(Vector3(size.x, 1.1, 0.75), Transform3D(Basis.IDENTITY, Vector3(mid.x, 0.55, FRONT_WALL + 0.38)))
	batch.box(_lacquer, Vector3(size.x + 0.1, 2.5, 0.04), Transform3D(Basis.IDENTITY, Vector3(mid.x, 1.25, FRONT_WALL + 0.78)))
	batch.cylinder(_gilt, 0.62, 0.01, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(mid.x, 1.72, FRONT_WALL + 0.755)), true, false, 36)
	batch.box(_charred, Vector3(size.x + 0.14, 0.08, 0.08), Transform3D(Basis.IDENTITY, Vector3(mid.x, 2.52, FRONT_WALL + 0.78)), false)
	# A scroll on the back of the screen, for the room.
	var paper := MegablockKit.flat(Color(0.62, 0.55, 0.42), 0.95)
	batch.box(paper, Vector3(0.62, 1.5, 0.008), Transform3D(Basis.IDENTITY, Vector3(mid.x, 1.55, FRONT_WALL + 0.808)), false)
	for y: float in [0.8, 2.3]:
		batch.rod(_charred, 0.022, Vector3(mid.x - 0.36, y, FRONT_WALL + 0.82), Vector3(mid.x + 0.36, y, FRONT_WALL + 0.82), true)
	for stand: Vector3 in [Vector3(mid.x, 1.12, 0.86), Vector3(mid.x - 0.62, 0.8, 0.62), Vector3(mid.x + 0.62, 0.8, 0.62)]:
		_stand(batch, stand, 0.34)


# --- Masks, signs, light -----------------------------------------------------------------

func _build_masks() -> void:
	wall = MaskWall.new()
	wall.name = "MaskWall"
	wall.position = Vector3(0.0, 0.0, DEPTH - 0.05)
	wall.rotation_degrees.y = 180.0
	add_child(wall)
	# The great one over the door.
	var great := MaskKit.hang(self, "fox", "white", Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.2), Vector3(0.0, 6.5, -0.75)), 6.4)
	great.name = "GreatFox"
	var rack := MaskRack.new()
	var out := Basis(Vector3.UP, PI)
	# On the bamboo by the door.
	var cheap: Array[Array] = [["fool", "pale"], ["fox", "red"], ["blank", "white"], ["old_man", "dark"], ["fool", "red"], ["demon", "blue"], ["fox", "white"], ["blank", "black"], ["maiden", "white"], ["demon", "red"], ["old_man", "pale"], ["fox", "black"]]
	for k in cheap.size():
		var row := k / 3
		rack.add(cheap[k][0], cheap[k][1], Transform3D(out * Basis(Vector3.RIGHT, 0.1) * Basis(Vector3.BACK, _rng.randf_range(-0.07, 0.07)), Vector3(2.78 + (k % 3) * 0.37, 0.76 + row * 0.48, -0.44 + row * 0.048)), 1.2)
	# In the window.
	var mid := (WINDOW.x + WINDOW.y) / 2.0
	rack.add("demon", "red", Transform3D(out, Vector3(mid, 1.62, 0.78)), 1.75)
	rack.add("fox", "white", Transform3D(out * Basis(Vector3.UP, 0.25), Vector3(mid + 0.62, 1.22, 0.52)), 1.3)
	rack.add("old_man", "pale", Transform3D(out * Basis(Vector3.UP, -0.25), Vector3(mid - 0.62, 1.24, 0.52)), 1.3)
	# On the counter, for trying.
	var across := Basis(Vector3.UP, PI / 2.0)
	rack.add("fox", "black", Transform3D(across * Basis(Vector3.UP, 0.2), Vector3(-0.62, COUNTER_HEIGHT + 0.2, 3.42)), 1.05)
	rack.add("blank", "white", Transform3D(across * Basis(Vector3.UP, -0.15), Vector3(-0.62, COUNTER_HEIGHT + 0.2, 4.78)), 1.05)
	# Half done on the bench, on their backs and against the wall.
	var flat := Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0 + 0.12)
	rack.add("demon", "wood", Transform3D(flat, Vector3(-2.02, 0.94, 4.1)), 1.0)
	rack.add("fool", "wood", Transform3D(across * Basis(Vector3.RIGHT, -0.4), Vector3(-2.32, 0.98, 3.4)), 1.0)
	rack.add("maiden", "wood", Transform3D(across * Basis(Vector3.RIGHT, -0.35), Vector3(-2.32, 0.98, 4.62)), 1.0)
	for k in 5:
		rack.add(["old_man", "blank", "fox", "tengu", "maiden"][k], "wood", Transform3D(across * Basis(Vector3.BACK, _rng.randf_range(-0.1, 0.1)), Vector3(-HALF + 0.1, 2.75 + 0.1 * (k % 2), 3.1 + k * 0.55)), 1.15)
	# And down the other side, watching you go by.
	for k in 9:
		var kind: Array = [["maiden", "white"], ["demon", "black"], ["tengu", "red"], ["old_man", "pale"], ["fox", "red"], ["blank", "black"], ["demon", "blue"], ["fool", "red"], ["maiden", "white"]][k]
		var z := 5.4 + (k / 3) * 0.62
		rack.add(kind[0], kind[1], Transform3D(Basis(Vector3.UP, -PI / 2.0 - 0.35) * Basis(Vector3.RIGHT, 0.06 * (k % 3 - 1)), Vector3(HALF - 0.16, 1.55 + (k % 3) * 0.62, z)), 1.3)
	rack.build(self, "Rack")


## `lettering()`, in the shop's own fonts.
func _write(words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, brush := true, upright := false) -> Label3D:
	var label := BoozerKit.lettering(self, words, pos, rot_y_deg, size, color, brush, upright)
	_own_font(label)
	return label


func _own_font(label: Label3D) -> void:
	label.font = load(BRUSH_FONT if label.font.resource_path == BoozerKit.BRUSH_FONT else SIGN_FONT)
	if label.text.contains("\n"):
		label.line_spacing = 128.0 - label.font.get_height(128)


func _build_signs() -> void:
	var lean := deg_to_rad(6.9)
	var sign_node := _write("面屋", Vector3(0.66, 4.74, -0.455), 180.0, 1.0, GOLD)
	sign_node.name = "ShopSign"
	sign_node.rotation.x = lean
	for line: Array in [["MEN-YA", 4.92, 0.25, GOLD], ["FILTER MASKS", 4.64, 0.115, Color(0.85, 0.62, 0.35)], ["御面・濾過面", 4.4, 0.17, Color(0.85, 0.62, 0.35)]]:
		var label := _write(line[0], Vector3(-1.02, line[1], -0.435 - ((line[1] as float) - 4.72) * 0.12), 180.0, line[2], line[3], false)
		label.rotation.x = lean
	_write("狐鬼翁", Vector3(2.95, 5.9, -0.36), 180.0, 0.68, Color(0.95, 0.86, 0.68), true, true)
	_write("貌売処", Vector3(-2.95, 5.9, -0.36), 180.0, 0.68, Color(0.8, 0.16, 0.08), true, true)
	var batch := MeshBatch.new()
	# The curtain in the doorway, and a short one along the window.
	var first := get_child_count()
	BoozerKit.noren(self, batch, Transform3D(Basis(Vector3.UP, PI), Vector3((DOOR.x + DOOR.y) / 2.0, 2.36, -0.02)), Vector2(1.58, 0.82), "面屋", Color(0.05, 0.04, 0.05), Color(0.85, 0.7, 0.48))
	# Slips on the lattice end, where his prices would be if he wrote them down.
	var tones: Array[Color] = [Color(0.72, 0.65, 0.48), Color(0.75, 0.36, 0.26), Color(0.6, 0.6, 0.5)]
	for k in 5:
		BoozerKit.slip(self, batch, Vector3(-2.2 + k * 0.29, 1.72, COUNTER.position.y - 0.045), 180.0, ["狐面", "般若", "翁", "無貌", "火男"][k], tones[k % 3])
	for k in get_child_count() - first:
		var label := get_child(first + k) as Label3D
		if label:
			_own_font(label)
	batch.build(self, "Cloth", false)
	_write("無貌", Vector3((WINDOW.x + WINDOW.y) / 2.0, 1.58, FRONT_WALL + 0.818), 0.0, 0.52, Color(0.05, 0.03, 0.025), true, true).shaded = true
	_write("手を触れるな", Vector3(0.0, 0.3, DEPTH - 0.675), 180.0, 0.16, Color(0.8, 0.55, 0.25), true)
	BoozerKit.text(self, "THEY DON'T LIKE BEING TOUCHED", Vector3(0.0, 0.14, DEPTH - 0.675), 180.0, 40, Color(0.7, 0.5, 0.26), false, 0.0014)


func _build_dressing() -> void:
	for at: Array in [[Vector3(-2.55, 3.15, -0.92), 0.62, "面"], [Vector3(2.3, 3.15, -0.92), 0.62, "屋"], [Vector3(-3.35, 3.2, -0.86), 0.5, "狐"]]:
		_lantern(at[0], at[1], Color(0.8, 0.5, 0.24), at[2], 180.0)
	_lantern(Vector3(1.05, 3.55, 2.0), 0.5, Color(1.0, 0.24, 0.1), "面", 180.0)
	_lantern(Vector3(1.05, 3.75, 5.0), 0.42, Color(1.0, 0.24, 0.1), "面", 180.0)
	for stain: Array in [
		["leak", Vector3(-3.4, 1.7, -0.045), Vector2(1.0, 2.8), 180.0], ["leak", Vector3(1.4, 6.4, -0.045), Vector2(1.4, 2.2), 180.0],
		["rust_streak", Vector3(-1.5, 6.3, -0.045), Vector2(0.9, 2.4), 180.0], ["dirt", Vector3(-3.0, 0.5, -0.07), Vector2(1.7, 0.9), 180.0],
		["graffiti_2", Vector3(-3.2, 1.25, -0.075), Vector2(1.25, 0.7), 180.0], ["rust_streak", Vector3(3.1, 4.3, -0.045), Vector2(0.9, 1.6), 180.0],
		["scorch", Vector3(-1.2, 2.75, -0.05), Vector2(2.4, 1.0), 180.0],
		["leak", Vector3(HALF - 0.035, 2.9, 1.5), Vector2(1.4, 2.4), -90.0], ["dirt", Vector3(HALF - 0.035, 2.2, 6.9), Vector2(2.4, 2.4), -90.0],
		["leak", Vector3(-HALF + 0.035, 2.9, 1.6), Vector2(1.6, 2.6), 90.0], ["scorch", Vector3(-HALF + 0.035, 2.9, 7.3), Vector2(2.0, 2.0), 90.0],
		["scorch", Vector3(-1.1, 1.5, DEPTH - 0.055), Vector2(2.2, 2.0), 180.0], ["scorch", Vector3(1.2, 1.4, DEPTH - 0.055), Vector2(2.0, 1.8), 180.0],
	]:
		MegablockKit.wall_decal(self, stain[0], stain[1], stain[2], stain[3])
	for stain: Array in [
		["dirt", Vector3(1.0, 0.0, -1.1), Vector3(2.8, 0.0, 1.6), 20.0], ["puddle", Vector3(-2.2, 0.0, -1.2), Vector3(1.9, 0.0, 1.1), 0.0],
		["dirt", Vector3(1.0, 0.03, 1.4), Vector3(2.2, 0.0, 1.8), 80.0], ["dirt", Vector3(0.6, 0.03, 6.7), Vector3(3.0, 0.0, 1.8), 15.0],
	]:
		MegablockKit.decal(self, stain[0], stain[1], stain[2], stain[3])
	MegablockKit.litter(self, Vector3(-1.6, 0.0, -1.3), 2.2, 26, 5151)
	MegablockKit.litter(self, Vector3(0.9, 0.03, 1.5), 1.1, 9, 5152)
	MegablockKit.litter(self, Vector3(-0.6, 0.03, 7.0), 1.3, 9, 5153)
	GrimeKit.model(self, "trashbag", Vector3(-2.75, 0.0, -0.55), 70.0, 0.85)
	GrimeKit.model(self, "exterior_aircon_unit", Vector3(-1.75, 6.75, -0.32), 180.0, 0.85, false, "rusted")
	MegablockKit.pipe_run(self, Vector3(-3.9, 0.0, -0.1), Vector3(-3.9, 7.6, -0.1), 0.06)
	MegablockKit.cable_run(self, Vector3(3.8, 7.75, -0.1), Vector3(-3.8, 7.7, -0.1), 0.25, 3)
	MegablockKit.cable_run(self, Vector3(0.9, 5.6, -0.12), Vector3(3.9, 7.4, -0.1), 0.3, 2)
	GrimeKit.model(self, "cardboard_box_01", Vector3(-3.35, 0.0, -0.42), 12.0, 1.0)
	GrimeKit.model(self, "metal_stool_01", Vector3(-1.45, 0.0, 5.3), 30.0, 1.0, false)


func _lantern(pos: Vector3, height: float, color: Color, words: String, rot_y_deg: float) -> void:
	var lantern := BoozerKit.lantern(self, pos, height, color, words, rot_y_deg)
	for node in lantern.get_children():
		if node is Label3D:
			_own_font(node)
			# Nobody's behind the ones under the eave to read the back.
			if pos.z < 0.0 and (node as Label3D).position.z < 0.0:
				node.queue_free()


func _build_lights() -> void:
	# Outside: the lanterns under the eave, and the ring behind the fox.
	_day_lights.append(_lamp("LanternLight", Vector3(0.2, 2.7, -1.5), Color(1.0, 0.68, 0.38), 1.9, 5.5))
	_lamp("FoxLight", Vector3(0.0, 5.7, -2.3), Color(1.0, 0.55, 0.36), 2.2, 5.0)
	_day_lights.append(_lamp("WindowLight", Vector3((WINDOW.x + WINDOW.y) / 2.0, 2.3, 0.3), Color(1.0, 0.78, 0.52), 1.5, 2.2))
	# Inside it's candles, his lamp, and two red lanterns.
	for x: float in [-1.2, 1.2]:
		var candles := _lamp("Candles", Vector3(x, 0.95, DEPTH - 1.0), CANDLE, 2.1, 4.6)
		PracticalLight.make(candles, PracticalLight.Kind.FIRE)
		_day_lights.append(candles)
	_day_lights.append(_lamp("BenchLight", Vector3(-1.5, 2.45, 4.1), Color(1.0, 0.76, 0.46), 2.3, 4.2))
	_day_lights.append(_lamp("RedLight", Vector3(1.05, 2.9, 2.4), Color(1.0, 0.34, 0.16), 1.7, 4.5))
	var batch := MeshBatch.new()
	batch.rod(FurnitureKit.black_iron(), 0.008, Vector3(-1.55, CEILING, 4.1), Vector3(-1.55, 2.72, 4.1))
	batch.lathe(FurnitureKit.paint(Color(0.1, 0.16, 0.13)), PackedVector2Array([Vector2(0.17, 2.56), Vector2(0.05, 2.7), Vector2(0.0, 2.74)]), Transform3D(Basis.IDENTITY, Vector3(-1.55, 0.0, 4.1)), 18)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.8, 0.5), 3.0), 0.04, 0.07, Transform3D(Basis.IDENTITY, Vector3(-1.55, 2.6, 4.1)))
	batch.build(self, "BenchLamp", false)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.25
	add_child(light, true)
	return light


# --- Kure and his hours --------------------------------------------------------------------------

func _place_keeper() -> void:
	var spot := Marker3D.new()
	spot.name = "MaskMaker"
	spot.position = Vector3(-1.4, 0.05, 4.1)
	spot.set_meta("task", "masks")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(1.0, 1.5, 3.6)))
	spot.set_meta("customers", to_global(Vector3(0.2, 1.6, 4.1)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	var mid := (DOOR.x + DOOR.y) / 2.0
	NpcInterior.add(self, AABB(Vector3(-HALF, -0.5, FRONT_WALL), Vector3(HALF * 2.0, 3.0, DEPTH - FRONT_WALL)), Vector3(mid, 0.0, -1.4), Vector3(mid, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "mask_counter", Vector3(0.35, 0.0, 4.2), Vector3(-1.4, 1.5, 4.1))


func _build_hours() -> void:
	var shutter := RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = SHUTTER_WIDTH
	shutter.height = SHUTTER_HEIGHT
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Shut for curfew. You'd swear something behind it just turned to look."
	shutter.position = Vector3(-0.06, 0.0, -0.16)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = TRADER
	hours.hurry_message = "\"Curfew. Out, whoever you are. They don't like being looked at after dark, and I don't blame them.\""
	hours.shutters = [shutter]
	hours.keep_clear = AABB(Vector3(-HALF - 0.2, -1.0, -1.0), Vector3(HALF * 2.0 + 0.4, 4.0, DEPTH + 1.0))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


func _on_hours_changed(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	keeper_in(open)


## Kure's at his bench by day and in his bed by night.
func keeper_in(here: bool) -> void:
	if keeper == null:
		for node in get_tree().get_nodes_in_group("npcs"):
			if node is Npc and (node as Npc).npc_id == "kure":
				keeper = node as Npc
				_wear_aside(keeper)
	if keeper == null:
		return
	keeper.visible = here
	keeper.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


## His own, pushed round to the side of his head.
func _wear_aside(npc: Npc) -> void:
	for skeleton: Skeleton3D in npc.find_children("*", "Skeleton3D", true, false):
		for bone in MaskKit.HEAD_BONES:
			if skeleton.find_bone(bone) == -1:
				continue
			var tied := BoneAttachment3D.new()
			tied.name = "OwnMask"
			tied.bone_name = bone
			skeleton.add_child(tied)
			var holder := Node3D.new()
			holder.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse()
			tied.add_child(holder)
			var side := Basis(Vector3.UP, 1.15) * Basis(Vector3.RIGHT, -0.45)
			MaskKit.hang(holder, "blank", "black", Transform3D(side, Vector3(0.082, 1.775, 0.035)), 0.92)
			return


func _process(_delta: float) -> void:
	# He's put in the level after the shop is.
	if keeper == null and hours:
		keeper_in(hours.is_open)


## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	if action == "masks_gift":
		DialogueState.clear_flag("masks_gift")
		DialogueState.set_flag("masks_gifted")
		var bag: Inventory = player.get("inventory")
		if bag.add("fool_mask", 1) == 0:
			var pickup := Pickup.new()
			pickup.item_id = "fool_mask"
			get_parent().add_child(pickup)
			pickup.global_position = to_global(Vector3(0.5, 0.1, 4.1))
			player.emit_signal("message", "Your backpack's full. He puts the mask down by your feet.")
		else:
			player.emit_signal("message", "Isamu Kure gave you his fool's mask")
	return ""


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))

class_name UnclaimedOffice
extends Node3D
## Unclaimed Effects (無縁品), between the alley and Fuku-Man. When one of
## Dagbore's hands dies and no kin come forward in ninety days, what they had
## on them is tinned and sold off to set against what they owed. Built like
## the other single units (the node on the front line, centred, concourse
## toward -Z, the unit running back to +Z). There's nobody on the counter and
## no counter; it's never shut, and the curfew's got nothing to pull down.
##
## Three dispensers a side, one to a site (UnclaimedDispenser), in front of
## walls of numbered drawers. Overhead are the clothes nobody came for, still
## on the hoists. At the back is the rack the block built for the dead
## themselves (UnclaimedRack), and the hopper that takes back company issue.

const GROUP := "unclaimed_office"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 1
const SLOT := 5
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
## The way in, between two cages, and how high the front's open.
const OPENING := 1.75
const OPENING_HEIGHT := 3.2
const LEFT := -WIDTH / 2.0 + SIDE_WALL
const RIGHT := WIDTH / 2.0
## Which hands' dispensers are down each wall, from the front.
const WALLS := [["krail", "vey", "renn"], ["nishida", "stack", "dray"]]
const DISPENSER_Z: Array[float] = [1.85, 3.7, 5.55]
const DRAWERS_Z := 0.72
const TABLE := Vector3(0.15, 0.0, 4.0)
const HOPPER := Vector3(2.75, 0.0, DEPTH - 0.36)
const RACK_X := -0.35
## The hum's only for somebody this close, and never in a power cut.
const EARSHOT := 14.0

@export var frontage_height := Megablock.CEILING

var dispensers: Array[UnclaimedDispenser] = []
var rack: UnclaimedRack

var _hum: AudioStreamPlayer3D
var _lamp_on: Light3D
var _listen_in := 0.0
var _concrete: Material
var _iron: Material
var _rust: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if `x` along `side` is in front of the unit, or within `margin` of it.
static func covers(side: int, x: float, margin := 0.6) -> bool:
	return side == SIDE and absf(x - center_x()) < WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> UnclaimedOffice:
	return tree.get_first_node_in_group(GROUP) as UnclaimedOffice if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	_rng.seed = 9041
	_concrete = MegablockKit.old_concrete()
	_iron = MegablockKit.metal_panel(Color(0.16, 0.14, 0.13))
	_rust = UnclaimedKit.rust()
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_front], ["Sign", _build_sign], ["Shell", _build_shell], ["Overhead", _build_overhead], ["LeftWall", _build_wall.bind(0)], ["RightWall", _build_wall.bind(1)], ["Table", _build_table], ["Back", _build_back]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_clothes()
	_build_lights()
	_build_clutter()
	_build_hum()
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, DEPTH - FRONT_WALL)), Vector3(-0.8, 0.0, -1.4), Vector3(-0.8, 0.0, FRONT_WALL + 1.0))
	# Going through the drawers, for a name.
	Townsfolk.add_spot(self, "unclaimed", Vector3(LEFT + 0.85, 0.0, 6.7), Vector3(LEFT, 1.2, 6.7))
	Townsfolk.add_spot(self, "unclaimed", Vector3(RIGHT - 0.85, 0.0, 0.95), Vector3(RIGHT, 1.2, 0.95))


# --- The hum ------------------------------------------------------------------------------

func _build_hum() -> void:
	_hum = AudioStreamPlayer3D.new()
	_hum.name = "Hum"
	var stream := (load(UnclaimedKit.SOUNDS % "room") as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	_hum.stream = stream
	_hum.bus = &"SFX"
	_hum.volume_db = -9.0
	_hum.unit_size = 3.0
	_hum.max_distance = EARSHOT
	_hum.position = Vector3(0.0, 3.4, 4.0)
	add_child(_hum)


func _process(delta: float) -> void:
	_listen_in -= delta
	if _listen_in > 0.0:
		return
	_listen_in = 0.4
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var on := _lamp_on.visible and player != null and player.global_position.distance_to(global_position) < EARSHOT
	if on != _hum.playing:
		_hum.playing = on


func is_humming() -> bool:
	return _hum.playing


# --- Front ------------------------------------------------------------------------------

func _build_front(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var mid := FRONT_WALL / 2.0
	batch.box(_concrete, Vector3(WIDTH, frontage_height - OPENING_HEIGHT, FRONT_WALL), _at(0.0, (frontage_height + OPENING_HEIGHT) / 2.0, mid))
	for s: float in [-1.0, 1.0]:
		batch.box(_concrete, Vector3(0.5, OPENING_HEIGHT, FRONT_WALL), _at(s * (half - 0.25), OPENING_HEIGHT / 2.0, mid))
		# Riveted posts, up past the sign.
		batch.bevel_box(_rust, Vector3(0.34, 6.1, 0.2), _at(s * (half - 0.2), 3.05, -0.1), 0.02, false)
		for k in 15:
			for x: float in [-0.11, 0.11]:
				batch.cylinder(FurnitureKit.gunmetal(), 0.018, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(s * (half - 0.2) + x, 0.35 + k * 0.4, -0.208)), true, false, 6)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.36, 0.5, 0.22), _at(s * (half - 0.2), 0.25, -0.1), false)
		# A cage either side of the way in: plate to the waist, then bars.
		var wide := half - 0.5 - OPENING
		var x := s * (OPENING + wide / 2.0)
		batch.box(_iron, Vector3(wide, 0.95, 0.1), _at(x, 0.475, mid))
		batch.box(_rust, Vector3(wide + 0.06, 0.09, 0.2), _at(x, 0.98, mid), false)
		batch.box(_rust, Vector3(0.12, OPENING_HEIGHT, 0.14), _at(s * (OPENING + 0.03), OPENING_HEIGHT / 2.0, mid))
		batch.quad(MegablockKit.railing_mesh(), Vector2(wide, OPENING_HEIGHT - 1.0), _at(x, (OPENING_HEIGHT + 1.0) / 2.0, mid + 0.02), Color.WHITE, true)
		batch.add_solid(Vector3(wide, OPENING_HEIGHT - 1.0, 0.06), _at(x, (OPENING_HEIGHT + 1.0) / 2.0, mid))
		for k in 7:
			var bar := s * (OPENING + wide * (k + 0.5) / 7.0)
			batch.rod(FurnitureKit.black_iron(), 0.016, Vector3(bar, 1.0, mid - 0.03), Vector3(bar, OPENING_HEIGHT, mid - 0.03))
		batch.box(FurnitureKit.black_iron(), Vector3(wide, 0.05, 0.04), _at(x, 2.1, mid - 0.03), false)
	# The shutter over the way in, jammed most of the way up since they lost
	# the handle.
	batch.box(_rust, Vector3(OPENING * 2.0 + 0.3, 0.42, 0.36), _at(0.0, OPENING_HEIGHT - 0.1, mid + 0.05), false)
	for k in 5:
		batch.box(FurnitureKit.steel() if k % 3 else _rust, Vector3(OPENING * 2.0 - 0.02, 0.075, 0.035), Transform3D(Basis(Vector3.BACK, 0.012), Vector3(0.0, OPENING_HEIGHT - 0.35 - k * 0.08, mid)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(OPENING * 2.0, 0.09, 0.06), Transform3D(Basis(Vector3.BACK, 0.012), Vector3(0.0, OPENING_HEIGHT - 0.76, mid)), false)
	# Corrugated iron over the front, holed and hanging at one end.
	var high := Vector3(0.0, 3.62, -0.05)
	var low := Vector3(0.0, 3.36, -1.05)
	var slope := Basis(Vector3.RIGHT, -atan2(high.y - low.y, high.z - low.z))
	for k in 11:
		if k == 7:
			continue
		var x := (k - 5) * 0.7
		var sag := Basis(Vector3.BACK, -0.09) if k > 8 else Basis(Vector3.BACK, _rng.randf_range(-0.02, 0.02))
		var sheet := Transform3D(slope * sag, (high + low) / 2.0 + Vector3(x, -0.06 * maxf(0.0, k - 8.0) + 0.006 * (k % 2), 0.0))
		batch.box(_rust if k % 3 != 1 else FurnitureKit.steel(), Vector3(0.74, 0.014, 1.04 - 0.12 * _rng.randf()), sheet, false)
		for ridge in 5:
			batch.box(_rust if k % 3 != 1 else FurnitureKit.steel(), Vector3(0.045, 0.03, 1.0), sheet * _at(-0.3 + ridge * 0.15, 0.012, 0.0), false)
	for x: float in [-3.6, -1.2, 1.2, 3.6]:
		batch.rod(FurnitureKit.black_iron(), 0.022, Vector3(x, 3.3, 0.0), Vector3(x, low.y - 0.05, low.z + 0.1))
		batch.rod(FurnitureKit.black_iron(), 0.022, Vector3(x, 3.58, 0.0), Vector3(x, low.y - 0.03, low.z + 0.06))
	# What they are, on plates wired to the cages.
	for sign: Array in [[-2.62, ["DEAD LETTERS", "DEAD MEN'S BOOTS", "NO ENQUIRIES"]], [2.62, ["1 KIN A TIN", "UNSORTED", "NO RETURNS"]]]:
		batch.box(FurnitureKit.paint(Color(0.24, 0.19, 0.14)), Vector3(1.3, 0.66, 0.02), Transform3D(Basis(Vector3.BACK, 0.03), Vector3(sign[0], 1.62, mid - 0.08)), false)
		for k in 3:
			UnclaimedKit.words(self, sign[1][k], Vector3(sign[0], 1.79 - k * 0.17, mid - 0.095), 180.0, 0.115 if k == 0 else 0.095, UnclaimedKit.BONE, UnclaimedKit.STENCIL).rotation.z = -0.03


func _build_sign(batch: MeshBatch) -> void:
	# A backing of old hull plate, no two bits the same age.
	for col in 5:
		for row in 2:
			var tone := _iron if (col * 3 + row) % 4 else _rust
			batch.bevel_box(tone, Vector3(1.4, 1.14, 0.1), _at((col - 2) * 1.42, 4.55 + row * 1.16, -0.08 - 0.012 * ((col + row) % 2)), 0.014, false)
			for x: float in [-0.6, 0.6]:
				for y: float in [-0.47, 0.47]:
					batch.cylinder(FurnitureKit.gunmetal(), 0.024, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3((col - 2) * 1.42 + x, 4.55 + row * 1.16 + y, -0.15)), true, false, 6)
	batch.box(_rust, Vector3(7.4, 0.12, 0.3), _at(0.0, 6.36, -0.12), false)
	batch.box(_rust, Vector3(7.4, 0.1, 0.26), _at(0.0, 3.92, -0.12), false)
	DagboreEmblem.relief(self, Vector3(2.45, 5.14, -0.3), 1.08, 180.0, 0.012)
	UnclaimedKit.words(self, "DAGBORE INDUSTRIES", Vector3(-0.76, 5.93, -0.16), 180.0, 0.36, Color(0.7, 0.47, 0.24), UnclaimedKit.STENCIL)
	UnclaimedKit.words(self, "UNCLAIMED", Vector3(-0.76, 5.25, -0.16), 180.0, 0.74, UnclaimedKit.BONE, UnclaimedKit.STENCIL)
	UnclaimedKit.words(self, "EFFECTS", Vector3(-0.76, 4.5, -0.16), 180.0, 0.74, UnclaimedKit.BONE, UnclaimedKit.STENCIL)
	# What the block calls it, put up over the top by hand.
	batch.box(_rust, Vector3(0.94, 2.5, 0.07), Transform3D(Basis(Vector3.BACK, 0.025), Vector3(-3.3, 5.05, -0.22)), false)
	UnclaimedKit.words(self, "無縁品", Vector3(-3.3, 5.05, -0.265), 180.0, 0.74, UnclaimedKit.BONE, UnclaimedKit.BRUSH, true).rotation.z = -0.025
	# Lamps over it on brackets, a dead one among them.
	for lamp: Array in [[-2.6, true], [0.0, true], [2.45, false]]:
		var x: float = lamp[0]
		batch.rod(FurnitureKit.black_iron(), 0.028, Vector3(x, 6.5, 0.0), Vector3(x, 6.92, -0.62), true)
		batch.rod(FurnitureKit.black_iron(), 0.028, Vector3(x, 6.92, -0.62), Vector3(x, 6.8, -0.92), true)
		batch.lathe(_rust, PackedVector2Array([Vector2(0.24, -0.16), Vector2(0.2, -0.05), Vector2(0.07, 0.04), Vector2(0.0001, 0.06)]), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(x, 6.78, -0.95)), 18)
		batch.cylinder(MegablockKit.glow(UnclaimedKit.SODIUM, 3.0) if lamp[1] else MegablockKit.flat(Color(0.1, 0.08, 0.06)), 0.09, 0.1, Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(x, 6.67, -0.9)))
	# Its feed, and a duct that's nothing to do with it.
	for k in 4:
		batch.rod(MegablockKit.flat(Color(0.05, 0.04, 0.035)), 0.018, Vector3(-3.75 + k * 0.06, 6.4, -0.05), Vector3(-3.72 + k * 0.05, frontage_height, -0.05))
	batch.rod(_rust, 0.13, Vector3(3.6, 6.45, -0.2), Vector3(3.6, frontage_height, -0.2))
	for y: float in [7.2, 8.4]:
		batch.cylinder(FurnitureKit.gunmetal(), 0.17, 0.08, _at(3.6, y, -0.2), true, false, 16)


# --- Inside -------------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	var length := DEPTH - FRONT_WALL
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, length), _at(-WIDTH / 2.0 + SIDE_WALL / 2.0, frontage_height / 2.0, mid_z))
	batch.box(_concrete, Vector3(WIDTH, frontage_height, BACK_WALL), _at(0.0, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), _at(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0), false)
	batch.box(MegablockKit.old_concrete(), Vector3(RIGHT - LEFT, 0.02, length), _at((LEFT + RIGHT) / 2.0, 0.002, mid_z), false)
	# A gully up each side with a grate on it: they used to hose it down.
	for x: float in [-2.05, 2.35]:
		batch.box(MegablockKit.flat(Color(0.015, 0.012, 0.01)), Vector3(0.36, 0.008, length - 1.2), _at(x, 0.012, mid_z), false)
		for k in 86:
			batch.box(FurnitureKit.gunmetal(), Vector3(0.36, 0.01, 0.03), _at(x, 0.018, mid_z + (k - 42.5) * 0.08), false)
		for s: float in [-1.0, 1.0]:
			batch.box(_rust, Vector3(0.03, 0.018, length - 1.2), _at(x + s * 0.19, 0.014, mid_z), false)


## Joists, pipes, and the pulleys the clothes hang from.
func _build_overhead(batch: MeshBatch) -> void:
	for k in 5:
		var z := 1.2 + k * 1.65
		batch.box(_rust, Vector3(RIGHT - LEFT, 0.2, 0.05), _at((LEFT + RIGHT) / 2.0, INSIDE_HEIGHT - 0.12, z), false)
		for y: float in [-0.22, -0.02]:
			batch.box(_rust, Vector3(RIGHT - LEFT, 0.025, 0.16), _at((LEFT + RIGHT) / 2.0, INSIDE_HEIGHT + y, z), false)
	for x: float in [-3.35, 3.6]:
		batch.rod(FurnitureKit.gunmetal(), 0.07, Vector3(x, 4.3, FRONT_WALL), Vector3(x, 4.3, DEPTH))
	batch.rod(_rust, 0.045, Vector3(3.4, 4.2, FRONT_WALL), Vector3(3.4, 4.2, DEPTH))


## One long wall of drawers, with the dispensers stood in front.
func _build_wall(batch: MeshBatch, wall: int) -> void:
	var out := 1.0 if wall == 0 else -1.0
	var turn := Basis(Vector3.UP, out * PI / 2.0)
	var x := LEFT if wall == 0 else RIGHT
	for k in 3:
		var bay := Transform3D(turn, Vector3(x + out * 0.05, 0.12, DRAWERS_Z + UnclaimedKit.DRAWER.x * 3.5 + k * (UnclaimedKit.DRAWER.x * 7.0 + 0.07)))
		UnclaimedKit.drawers(self, batch, bay, 7, 15, _rng)
		var letters := "ABCDEF"
		batch.box(_rust, Vector3(0.42, 0.36, 0.09), bay * _at(0.0, 4.02, 0.0), false)
		UnclaimedKit.words(self, letters[wall * 3 + k], bay * Vector3(0.0, 4.02, 0.05), out * 90.0, 0.27, UnclaimedKit.BONE, UnclaimedKit.STENCIL)
	batch.add_solid(Vector3(0.16, INSIDE_HEIGHT, DEPTH - 1.0), _at(x + out * 0.08, INSIDE_HEIGHT / 2.0, DEPTH / 2.0 + 0.3))
	# A ladder on a rail, for the top rows.
	var rail := x + out * 0.3
	batch.rod(FurnitureKit.steel(), 0.022, Vector3(rail, 3.55, 0.7), Vector3(rail, 3.55, 8.0))
	var foot := Vector3(x + out * 0.72, 0.0, 2.77 if wall == 0 else 4.62)
	for s: float in [-0.18, 0.18]:
		batch.rod(_rust, 0.02, foot + Vector3(0.0, 0.0, s), Vector3(rail, 3.7, foot.z + s), true)
	for k in 11:
		var t := (k + 0.7) / 11.6
		var at := foot.lerp(Vector3(rail, 3.7, foot.z), t)
		batch.rod(_rust, 0.014, at + Vector3(0.0, 0.0, -0.18), at + Vector3(0.0, 0.0, 0.18))
	for k in 3:
		var hand: String = WALLS[wall][k]
		var machine := UnclaimedDispenser.new(hand)
		machine.name = hand.to_pascal_case()
		machine.position = Vector3(x + out * 0.46, 0.0, DISPENSER_Z[k])
		machine.basis = turn
		add_child(machine)
		dispensers.append(machine)
		batch.add_solid(Vector3(0.64, 2.0, 0.98), _at(x + out * 0.46, 1.0, DISPENSER_Z[k]))


## Where they're sorted, into tins and not tins.
func _build_table(batch: MeshBatch) -> void:
	var steel := FurnitureKit.steel()
	var size := Vector3(1.05, 0.86, 2.3)
	batch.box(steel, Vector3(size.x, 0.04, size.z), _at(TABLE.x, size.y, TABLE.z), false)
	batch.box(steel, Vector3(size.x - 0.1, 0.03, size.z - 0.1), _at(TABLE.x, 0.24, TABLE.z), false)
	for sx: float in [-1.0, 1.0]:
		batch.box(_rust, Vector3(0.025, 0.1, size.z), _at(TABLE.x + sx * size.x / 2.0, size.y + 0.03, TABLE.z), false)
		for sz: float in [-1.0, 1.0]:
			batch.box(_rust, Vector3(0.06, size.y, 0.06), _at(TABLE.x + sx * 0.46, size.y / 2.0, TABLE.z + sz * 1.08), false)
	batch.add_solid(Vector3(size.x, size.y, size.z), _at(TABLE.x, size.y / 2.0, TABLE.z))
	var top := TABLE + Vector3(0.0, size.y + 0.02, 0.0)
	# Tins: stacked at the far end and under the table, one left open.
	for k in 16:
		var tones := UnclaimedFiles.ids()
		var tin := UnclaimedThings.tin(UnclaimedFiles.HANDS[tones[k % 6]]["tone"])
		tin.scale = Vector3.ONE * 0.3
		var level := k / 6
		if k < 11:
			tin.position = top + Vector3(-0.3 + 0.33 * (k % 3) + _rng.randf_range(-0.02, 0.02), 0.1 * (k / 6), 0.62 + 0.27 * ((k / 3) % 2))
		else:
			tin.position = Vector3(TABLE.x - 0.25 + 0.45 * (k % 2), 0.256, TABLE.z - 0.8 + 0.42 * (k - 11))
		tin.rotation.y = _rng.randf_range(-0.12, 0.12) + (PI if level % 2 else 0.0)
		add_child(tin)
	var open := UnclaimedThings.tin(UnclaimedFiles.HANDS["krail"]["tone"])
	open.scale = Vector3.ONE * 0.34
	open.position = top + Vector3(-0.2, 0.0, -0.35)
	open.rotation.y = PI - 0.4
	(open.get_node("Lid") as Node3D).rotation.x = -1.9
	add_child(open)
	# Scales, with a boot's worth on them.
	var scale_at := top + Vector3(0.22, 0.0, 0.1)
	batch.bevel_box(FurnitureKit.paint(Color(0.24, 0.27, 0.23)), Vector3(0.3, 0.16, 0.34), Transform3D(Basis.IDENTITY, scale_at + Vector3(0.0, 0.08, 0.0)), 0.02, false)
	batch.box(steel, Vector3(0.36, 0.015, 0.36), Transform3D(Basis.IDENTITY, scale_at + Vector3(0.0, 0.2, 0.0)), false)
	batch.cylinder(MegablockKit.flat(UnclaimedKit.BONE.darkened(0.15)), 0.06, 0.01, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), scale_at + Vector3(0.0, 0.085, -0.17)), true, false, 18)
	batch.box(MegablockKit.flat(UnclaimedKit.INK), Vector3(0.006, 0.05, 0.004), Transform3D(Basis(Vector3.BACK, 0.7), scale_at + Vector3(0.012, 0.095, -0.177)), false)
	# Issue, in a heap, for the hopper.
	for k in 14:
		var bit := UnclaimedThings.make(UnclaimedFiles.ISSUE.keys()[k % 4])
		bit.scale = Vector3.ONE * 0.15
		bit.position = top + Vector3(_rng.randf_range(0.02, 0.42), 0.012 * (k / 5), _rng.randf_range(-0.95, -0.35))
		bit.rotation = Vector3(-1.2 if k % 4 == 3 else 0.0, _rng.randf() * TAU, 0.0)
		add_child(bit)
	batch.quad_from_sheet(UnclaimedThings.papers(), Vector2(0.24, 0.24), Transform3D(Basis(Vector3.UP, PI + 0.3) * Basis(Vector3.RIGHT, -PI / 2.0), top + Vector3(-0.28, 0.004, -0.85)), UnclaimedThings.paper_uv(UnclaimedThings.TIN_LABEL))


func _build_back(batch: MeshBatch) -> void:
	rack = UnclaimedRack.new()
	rack.name = "Rack"
	rack.position = Vector3(RACK_X, 0.0, DEPTH - UnclaimedRack.DEPTH - 0.04)
	rack.rotation.y = PI
	add_child(rack)
	UnclaimedKit.words(self, "無縁仏", Vector3(RACK_X, 4.07, DEPTH - 0.02), 180.0, 0.5, Color(0.5, 0.42, 0.3))
	UnclaimedKit.words(self, "THEY WERE SOMEBODY'S", Vector3(RACK_X, 3.6, DEPTH - 0.02), 180.0, 0.15, Color(0.5, 0.42, 0.3))
	var hopper := UnclaimedDispenser.new("")
	hopper.name = "Hopper"
	hopper.position = HOPPER
	hopper.rotation.y = PI
	add_child(hopper)
	dispensers.append(hopper)
	batch.add_solid(Vector3(0.98, 2.0, 0.64), _at(HOPPER.x, 1.0, HOPPER.z))
	UnclaimedKit.words(self, "RETURN COMPANY ISSUE", Vector3(HOPPER.x, 2.62, DEPTH - 0.02), 180.0, 0.15, UnclaimedKit.BONE, UnclaimedKit.STENCIL)
	UnclaimedKit.words(self, "5 PIECES = 1 ITEM", Vector3(HOPPER.x, 2.42, DEPTH - 0.02), 180.0, 0.12, UnclaimedKit.BONE, UnclaimedKit.STENCIL)
	# Notes, for people who aren't going to read them.
	for k in 15:
		var spot := Vector2(-3.42 + 0.34 * (k % 4) + _rng.randf_range(-0.05, 0.05), 1.15 + 0.4 * (k / 4) + _rng.randf_range(-0.06, 0.06))
		var place := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, _rng.randf_range(-0.12, 0.12)), Vector3(spot.x, spot.y, DEPTH - 0.012 - k * 0.0012))
		if k % 3 == 1:
			batch.quad_from_sheet(UnclaimedThings.papers(), Vector2(0.3, 0.3), place, UnclaimedThings.paper_uv([4, 5, 3][k / 3 % 3]))
		else:
			batch.quad_from_sheet(UnclaimedKit.portraits(), Vector2(0.24, 0.32), place, UnclaimedKit.photo_uv(UnclaimedFiles.HANDS.size() + (k * 2 / 3) % UnclaimedKit.NOTICES))


## What nobody came for, up on the hoists over your head.
func _build_clothes() -> void:
	var chains := MeshBatch.new()
	var chain := FurnitureKit.black_iron()
	var k := 0
	for row in 5:
		for col in 4:
			k += 1
			if (row * 4 + col) in [2, 9, 15, 17, 18]:
				continue
			var hook := Vector3(-1.95 + col * 1.32 + 0.3 * (row % 2) + _rng.randf_range(-0.12, 0.12), 4.28 - 0.14 * _rng.randf(), 1.25 + row * 1.3 + _rng.randf_range(-0.15, 0.15))
			var set_of := MeshInstance3D.new()
			set_of.name = "Clothes%d" % k
			set_of.mesh = UnclaimedKit.clothes((k * 7 + row) % 4)
			set_of.position = hook
			set_of.rotation.y = _rng.randf() * TAU
			set_of.visibility_range_end = 34.0
			add_child(set_of)
			chains.rod(chain, 0.009, hook, Vector3(hook.x, INSIDE_HEIGHT, hook.z))
			# Along the ceiling and down the wall, to be tied off.
			var side := LEFT + 0.32 if col < 2 else RIGHT - 0.32
			chains.rod(chain, 0.006, Vector3(hook.x, INSIDE_HEIGHT - 0.05, hook.z), Vector3(side, INSIDE_HEIGHT - 0.12, hook.z))
	chains.build(self, "Chains", false)


# --- Lamps and clutter ----------------------------------------------------------------------

func _build_lights() -> void:
	_lamp("SignLamp", Vector3(-1.2, 6.2, -1.7), UnclaimedKit.SODIUM, 3.0, 5.5)
	_lamp("BullLamp", Vector3(2.5, 5.9, -1.6), UnclaimedKit.SODIUM, 1.5, 3.6)
	_lamp_on = _lamp("DoorLamp", Vector3(0.0, 2.7, 0.5), Color(1.0, 0.7, 0.4), 1.6, 5.0)
	# Low over the table, so the coats are lit from underneath.
	FurnitureKit.pendant_lamp(self, Vector3(TABLE.x, INSIDE_HEIGHT, TABLE.z), 2.15, Color(1.0, 0.7, 0.4), 2.6, 5.5)
	_lamp("LeftLamp", Vector3(LEFT + 1.3, 2.3, 5.4), UnclaimedKit.SODIUM, 1.5, 4.0)
	_lamp("RightLamp", Vector3(RIGHT - 1.3, 2.3, 2.6), UnclaimedKit.SODIUM, 1.5, 4.0)
	var tube := GrimeKit.strip_light(self, Vector3(2.75, 3.15, DEPTH - 1.0), 0.0, true, Color(0.72, 0.86, 0.7))
	for light: Light3D in tube.find_children("*", "Light3D", true, false):
		light.light_energy *= 0.4


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.2
	light.position = pos
	add_child(light)
	return light


func _build_clutter() -> void:
	FurnitureKit.bench(self, Vector3(-3.0, 0.0, DEPTH - 0.45), 0.0, 1.2)
	GrimeKit.model(self, "old_military_crate", Vector3(3.45, 0.0, DEPTH - 1.45), 82.0)
	GrimeKit.model(self, "cardboard_box_01", Vector3(-0.9, 0.0, 1.5), 24.0)
	GrimeKit.model(self, "metal_stool_01", Vector3(1.15, 0.0, 3.7), 20.0)
	GrimeKit.model(self, "security_camera_01", Vector3(LEFT + 0.25, 4.05, 0.62), 120.0, 1.0, false)
	GrimeKit.vent(self, Vector3(-2.9, 3.9, DEPTH - 0.03), 180.0, true, 0.7)
	GrimeKit.litter(self, Vector3(0.0, 0.02, 4.5), 3.2, 30, 41)
	for mark: Array in [["dirt", Vector3(-1.9, 0.02, 3.0), Vector2(2.2, 3.4)], ["oil", Vector3(1.6, 0.021, 5.6), Vector2(1.5, 1.7)], ["puddle", Vector3(-1.4, 0.022, 6.3), Vector2(1.3, 0.9)], ["dirt", Vector3(1.2, 0.02, 1.6), Vector2(2.4, 1.8)]]:
		GrimeKit.decal(self, mark[0], mark[1], mark[2], 15.0)
	for streak: Array in [["rust_streak", Vector3(-1.4, 7.9, -0.01), Vector2(1.2, 2.4)], ["leak", Vector3(1.4, 7.8, -0.01), Vector2(1.6, 2.4)]]:
		GrimeKit.decal(self, streak[0], streak[1], streak[2], 180.0, true)


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

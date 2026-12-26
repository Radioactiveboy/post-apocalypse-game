class_name LiftWorks
extends Node3D
## The lift works: where the block's lifts are run from, behind the north
## concourse, an interior of its own (AreaLoader). LiftQuest runs the job of
## getting Lift 2 going; LiftService is what it's for.
##
## You come into the control room, a desk of dead dials with a long window
## over the machine hall. The hall's a floor down, through a gate: three
## winding machines, a caretaker's shrine between them, and the three shafts
## at the back. The substation is off it to the left, the rope store to the
## right.
##
## What's been done is in flags, so it's all rebuilt as it was left:
##   lift_gate      the machine hall gate's open
##   lift_fuses     new fuses are in the board
##   lift_power     a feeder's been switched over, and the lights are on
##   lift_parts     Lift 2's relay rack has its missing parts
##   lift_relays    and its circuit's been made
##   lift_geared    the bronze wheel's in Lift 2's gearbox
##   lift_salvaged  it came out of Lift 1's
##   lift_slung     the new rope's off its reel and on the crane
##   lift_roped     it's on the drum, and the car and weight are hung on it
##   lift_running   it's been tested, and it runs
## and `state` has the stashes, the rats and how far the hauling's got.
##
## The door's at z = 0 and the works run back along -Z.

signal changed

const AREA := "lift_works"
const TITLE := "Lift Works"
const SUBTITLE := "Control and machine rooms  //  Happy Heights, north side"
const LOADING_LINES: Array[String] = [
	"Going up. Please mind the doors.",
	"Forty-eight floors, three lifts, one attendant.",
	"The next car will be along shortly. This notice is nineteen years old.",
]
const GROUP := "lift_works"
## What the side rooms are drawn on, see _part_the_lights().
const ROOM_LAYER := 1 << 12
const DESK_LAYER := 1 << 13
## The control room: half its width, how far back it goes, how high it is.
const DESK_ROOM := Vector3(7.0, 3.7, 8.0)
const WINDOW := Rect2(-6.4, 1.12, 8.8, 1.45)
const GATE := Vector2(4.1, 5.9)
const GATE_HEIGHT := 2.5
const WALL := 0.4
## The machine hall.
const FLOOR := -3.0
const HALL_HALF := 14.0
const HALL_TOP := 6.4
const HALL_NEAR := -8.4
const HALL_FAR := -30.0
const STAIR := Vector3(6.6, 11.6, -10.3)
const WINDERS: Array[float] = [-8.5, 0.0, 8.5]
const WINDER_Z := -17.2
const SHAFT_HALF := 1.75
const SHAFT_DEEP := 3.4
const SHAFT_HEAD := 3.4
const SHEAVE := Vector2(5.1, -28.9)
const SUBSTATION := Rect2(-26.0, -23.0, 11.6, 12.0)
const STORE := Rect2(14.4, -25.0, 11.6, 12.0)
const ROOM_HIGH := 4.2
const SUB_DOOR := Vector2(-17.2, -15.2)
const STORE_DOOR := Vector2(-20.4, -18.0)
const KEEPER_AT := Vector3(3.15, 0.0, -6.3)
const WAY_IN := Vector3(0.0, 0.1, -1.4)
## Where Lift 2's car hangs, stuck, and where it stands level with the hall.
const STUCK := Vector2(0.9, 0.045)
const LEVEL := -2.6
## Metres the car's drawn to move for each floor (they're closer than life, to
## fit in what you can see of the shaft).
const PER_FLOOR := 7.0
const HAULS := 3
const NEEDS_FUSES := {"fuse_pack": 2}
const NEEDS_RELAYS := {"copper_coil": 2, "circuit_board": 1}
const GEAR := "lift_gear"
## Each rat: where, which way it faces there, its nest, its level.
const RATS := {
	"SwitchRat1": [Vector3(-22.6, FLOOR + 0.05, -13.6), Vector3(-0.5, 0.0, 1.0), "substation", 1],
	"SwitchRat2": [Vector3(-18.0, FLOOR + 0.05, -20.8), Vector3(1.0, 0.0, -0.4), "substation", 2],
	"RopeRat": [Vector3(22.6, FLOOR + 0.05, -22.4), Vector3(0.4, 0.0, -1.0), "store", 2],
}
## Whose supply gets cut to run the lift: [flag, what's said, standings].
const FEEDERS := {
	"gym": ["lift_fed_gym", "Somewhere over your head a row of treadmills stops, and somebody starts swearing", {"kronos_kings": -6, "heights_dwellers": 4}],
	"sign": ["lift_fed_sign", "The bull outside the Employment Centre goes dark for the first time in living memory", {"dagbore_industries": -6, "heights_dwellers": 3}],
	"heat": ["lift_fed_heat", "The hot pipes tick as they start to cool. Four floors of people reach for a blanket", {"heights_dwellers": -4}],
}

## "stashes": id -> Stash.save_state(). "dead": rat's name -> {"position" (in
## here), "facing", "faded"}. "hauls": pulls taken on the rope. Saved (SaveGame).
static var state := {}

var keeper: Npc
var rats: Array[SubRat] = []
var spots := {}
var winders: Array[LiftWinder] = []
## Where Lift 2 is, in floors from the ground. The test moves it.
var lift_at := 0.0
## Something else (the test) is moving it.
var driven := false

var _player: CharacterBody3D
var _stashes := {}
var _nav_map := RID()
var _nav_region := RID()
## Lights and lamps that need power: [light, energy] and materials.
var _powered: Array = []
var _bulbs: Array[StandardMaterial3D] = []
## Lights for when there's none: [light, energy].
var _makeshift: Array = []
var _needles: Array = []
var _rack_lamps: Array[StandardMaterial3D] = []
var _here_lamp: MeshInstance3D
var _car: Node3D
var _weight: Node3D
var _ropes: Node3D
var _sling: Node3D
var _full_reel: Node3D
var _gate_leaf: Node3D
var _gate_shape: CollisionShape3D
var _hum: AudioStreamPlayer3D
var _motor: AudioStreamPlayer3D
var _busy := false
var _going_to := 0.0
var _waiting := 4.0
var _blink := 0.0


static func find(tree: SceneTree) -> LiftWorks:
	for node in tree.get_nodes_in_group(GROUP):
		if not node.is_queued_for_deletion():
			return node as LiftWorks
	return null


static func has(flag: String) -> bool:
	return DialogueState.has_flag("lift_" + flag)


## The next thing to be done in here, in order: "gate", "power", "relays",
## "gear", "rope", "test", or "" once it runs.
static func next_job() -> String:
	if has("running"):
		return ""
	for job: Array in [["gate", "gate"], ["power", "power"], ["relays", "relays"], ["geared", "gear"], ["roped", "rope"]]:
		if not has(job[0]):
			return job[1]
	return "test"


func _init() -> void:
	name = "LiftWorks"


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("saved_interior")
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as CharacterBody3D
	_build_walls()
	_build_desk()
	_build_board()
	_build_racks()
	_build_corner()
	_build_lobby()
	_build_gate()
	_build_stair()
	_build_hall()
	_build_winders()
	_build_shafts()
	_build_ropes()
	_build_shrine()
	_build_substation()
	_build_store()
	_add_keeper()
	_add_spots()
	_add_stashes()
	_add_notices()
	_add_filth()
	_add_sounds()
	_build_navigation()
	_part_the_lights()
	for id: String in RATS:
		var spec: Array = RATS[id]
		_add_rat(id, spec[0], spec[1], spec[2], spec[3])
	_put_back()


func _exit_tree() -> void:
	remember()
	for rid: RID in [_nav_region, _nav_map]:
		if rid.is_valid():
			NavigationServer3D.free_rid(rid)
	_nav_region = RID()
	_nav_map = RID()


## Notes down what's been taken from where (SaveGame asks before saving).
func remember() -> void:
	var kept: Dictionary = state.get_or_add("stashes", {})
	for id: String in _stashes:
		var saved: Dictionary = (_stashes[id] as Stash).save_state()
		if not saved.is_empty():
			kept[id] = saved


## Where the player appears: inside the door, facing the desk and the window.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, WAY_IN)


## For the loading card (AreaLoader.enter).
func loading_line() -> String:
	return LOADING_LINES.pick_random()


## Where there's something to do (world space), for the quest's waypoint.
func work_position() -> Vector3:
	var job := next_job()
	if job != "gate" and job != "relays" and job != "test" and job != "" and _player:
		# Upstairs still: the gate's the way.
		var here := to_local(_player.global_position)
		if here.y > -1.0 and here.z > HALL_NEAR:
			return to_global(Vector3((GATE.x + GATE.y) / 2.0, 1.3, HALL_NEAR))
	match job:
		"gate":
			return _spot_at("gate")
		"power":
			return _spot_at("feeders" if has("fuses") else "fuses")
		"relays":
			return _spot_at("relays")
		"gear":
			# Known to be missing, and none in hand: Lift 1's is the near one.
			var looking := has("gear_wanted") and not has("salvaged") and _player != null and (_player.get("inventory") as Inventory).count(GEAR) == 0
			return _spot_at("salvage" if looking else "gear")
		"rope":
			return _spot_at("haul" if has("slung") else "reel")
		"test":
			return _spot_at("lever")
	return to_global(Vector3(0.0, 1.4, -0.3))


func _spot_at(id: String) -> Vector3:
	return (spots[id] as DagboreSpot).marker_position()


# --- Walls ------------------------------------------------------------------------------------

static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


## A wall seen from +Z of `frame`, running `length` along its X from 0, from
## `bottom` to `top`, with `holes` through it (left to right, not overlapping).
static func wall(batch: MeshBatch, material: Material, frame: Transform3D, length: float, bottom: float, top: float, holes: Array[Rect2] = [], thick := WALL) -> void:
	var x := 0.0
	var piece := func(from: float, to: float, low: float, high: float) -> void:
		if to - from > 0.01 and high - low > 0.01:
			batch.box(material, Vector3(to - from, high - low, thick), frame * _at((from + to) / 2.0, (low + high) / 2.0, -thick / 2.0))
	for hole in holes:
		piece.call(x, hole.position.x, bottom, top)
		piece.call(hole.position.x, hole.end.x, bottom, hole.position.y)
		piece.call(hole.position.x, hole.end.x, hole.end.y, top)
		x = hole.end.x
	piece.call(x, length, bottom, top)


static func _face(origin: Vector3, yaw_deg: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), origin)


## In pieces no bigger than a room, for the web's sake.
func _build_walls() -> void:
	var concrete := MegablockKit.concrete()
	var floor_stone := MegablockKit.concrete_floor()
	var lino := BoozerKit.tiles(Color(0.23, 0.25, 0.2), 0.4)
	var room := DESK_ROOM
	var desk := MeshBatch.new()
	desk.box_at(lino, Vector3(room.x * 2.0 + 0.8, 0.3, room.z + 0.8), Vector3(0.0, -0.15, -room.z / 2.0))
	desk.box_at(concrete, Vector3(room.x * 2.0 + 0.8, 0.3, room.z + 0.8), Vector3(0.0, room.y + 0.15, -room.z / 2.0))
	wall(desk, concrete, _face(Vector3(-room.x, 0.0, 0.0), 90.0), room.z, 0.0, room.y)
	wall(desk, concrete, _face(Vector3(room.x, 0.0, -room.z), -90.0), room.z, 0.0, room.y)
	wall(desk, concrete, _face(Vector3(room.x, 0.0, 0.0), 180.0), room.x * 2.0, 0.0, room.y)
	# Green to shoulder height all round, and a brass line along the top of it.
	var dado := BoozerKit.tiles(Color(0.2, 0.34, 0.28), 0.3)
	for spec: Array in [[_face(Vector3(-room.x, 0.0, 0.0), 90.0), room.z], [_face(Vector3(room.x, 0.0, -room.z), -90.0), room.z], [_face(Vector3(room.x, 0.0, 0.0), 180.0), room.x * 2.0]]:
		desk.box(dado, Vector3(spec[1], 1.3, 0.03), (spec[0] as Transform3D) * _at(float(spec[1]) / 2.0, 0.65, 0.012), false)
		desk.box(LiftKit.vermilion(), Vector3(spec[1], 0.06, 0.05), (spec[0] as Transform3D) * _at(float(spec[1]) / 2.0, 1.33, 0.015), false)
	for x: float in [-3.5, 0.0, 3.5]:
		desk.bevel_box(LiftKit.green(), Vector3(0.24, 0.3, room.z), _at(x, room.y - 0.13, -room.z / 2.0), 0.03, false)
	desk.build(self, "DeskRoom")
	# The wall between: the window and the gate, seen from both sides.
	var between := MeshBatch.new()
	var frame := _face(Vector3(-HALL_HALF, 0.0, -room.z), 0.0)
	var window := Rect2(WINDOW.position.x + HALL_HALF, WINDOW.position.y, WINDOW.size.x, WINDOW.size.y)
	var gate := Rect2(GATE.x + HALL_HALF, 0.0, GATE.y - GATE.x, GATE_HEIGHT)
	wall(between, concrete, frame, HALL_HALF * 2.0, 0.0, HALL_TOP, [window, gate])
	between.build(self, "Between", false)
	between = MeshBatch.new()
	wall(between, concrete, frame, HALL_HALF * 2.0, FLOOR, 0.0)
	between.build(self, "Beneath", false)
	var trim := MeshBatch.new()
	var back := -room.z + 0.02
	trim.box_at(dado, Vector3(room.x + WINDOW.position.x, 1.3, 0.03), Vector3((-room.x + WINDOW.position.x) / 2.0, 0.65, back), false)
	trim.box_at(dado, Vector3(GATE.x - WINDOW.end.x, 1.3, 0.03), Vector3((GATE.x + WINDOW.end.x) / 2.0, 0.65, back), false)
	trim.box_at(dado, Vector3(room.x - GATE.y, 1.3, 0.03), Vector3((GATE.y + room.x) / 2.0, 0.65, back), false)
	_build_window(trim)
	trim.build(self, "Trim", false)
	# The hall, its floor and roof in quarters.
	for i in 2:
		for k in 2:
			var piece := MeshBatch.new()
			var size := Vector2(HALL_HALF, (HALL_NEAR - HALL_FAR) / 2.0)
			var at := Vector2(-HALL_HALF + (i + 0.5) * size.x, HALL_FAR + (k + 0.5) * size.y)
			piece.box_at(floor_stone, Vector3(size.x, 0.4, size.y), Vector3(at.x, FLOOR - 0.2, at.y))
			piece.build(self, "Floor%d%d" % [i, k], false)
			piece = MeshBatch.new()
			piece.box_at(concrete, Vector3(size.x, 0.3, size.y), Vector3(at.x, HALL_TOP + 0.15, at.y))
			piece.build(self, "Roof%d%d" % [i, k], false)
	for spec: Array in [
		[_face(Vector3(-HALL_HALF, 0.0, HALL_NEAR), 90.0), Rect2(HALL_NEAR - SUB_DOOR.y, FLOOR, SUB_DOOR.y - SUB_DOOR.x, 2.5), "Left"],
		[_face(Vector3(HALL_HALF, 0.0, HALL_FAR), -90.0), Rect2(STORE_DOOR.x - HALL_FAR, FLOOR, STORE_DOOR.y - STORE_DOOR.x, 2.7), "Right"],
	]:
		var side := MeshBatch.new()
		wall(side, concrete, spec[0], HALL_NEAR - HALL_FAR, FLOOR, 1.5, [spec[1]])
		side.build(self, "%sWall" % spec[2], false)
		side = MeshBatch.new()
		wall(side, concrete, spec[0], HALL_NEAR - HALL_FAR, 1.5, HALL_TOP)
		side.build(self, "%sWallTop" % spec[2], false)
	var from := 0.0
	for i in 3:
		var mouth := WINDERS[i] + HALL_HALF
		var to: float = [WINDERS[0] / 2.0 + HALL_HALF, WINDERS[2] / 2.0 + HALL_HALF, HALL_HALF * 2.0][i]
		var part := MeshBatch.new()
		wall(part, concrete, _face(Vector3(-HALL_HALF + from, 0.0, HALL_FAR), 0.0), to - from, FLOOR, HALL_TOP, [Rect2(mouth - SHAFT_HALF - from, FLOOR, SHAFT_HALF * 2.0, SHAFT_HEAD - FLOOR)])
		part.build(self, "ShaftWall%d" % (i + 1), false)
		from = to


## The long window over the hall: iron bars, thick glass, a cracked pane.
func _build_window(batch: MeshBatch) -> void:
	var dark := LiftKit.dark()
	var mid := Vector3(WINDOW.get_center().x, WINDOW.get_center().y, -DESK_ROOM.z - WALL / 2.0)
	for y: float in [WINDOW.position.y, WINDOW.end.y]:
		batch.bevel_box(LiftKit.green(), Vector3(WINDOW.size.x + 0.2, 0.12, WALL + 0.14), _at(mid.x, y, mid.z), 0.02, false)
	for i in 6:
		var x := WINDOW.position.x + WINDOW.size.x * i / 5.0
		batch.bevel_box(dark, Vector3(0.07, WINDOW.size.y, 0.12), _at(x, mid.y, mid.z), 0.012, false)
	batch.quad(FurnitureKit.glass(), Vector2(WINDOW.size.x, WINDOW.size.y), _at(mid.x, mid.y, mid.z), Color.WHITE, true)
	batch.add_solid(Vector3(WINDOW.size.x, WINDOW.size.y, 0.1), _at(mid.x, mid.y, mid.z))
	var crack := MegablockKit.flat(Color(0.6, 0.66, 0.62), 0.4)
	var hub := Vector3(1.55, 2.0, mid.z + 0.012)
	for i in 9:
		var a := i * 0.7 + sin(i * 3.0) * 0.2
		batch.rod(crack, 0.002, hub, hub + Vector3(cos(a), sin(a), 0.0) * (0.25 + 0.2 * absf(sin(i * 2.1))))


# --- The control room ------------------------------------------------------------------------------

## Eight metres of desk under the window. The panel leans at you, set with
## gauges in threes, one bay to a lift, and Lift 2's lever's the one that's used.
func _build_desk() -> void:
	var batch := MeshBatch.new()
	var green := LiftKit.green()
	var dark := LiftKit.dark()
	var cream := LiftKit.cream()
	const FRONT := -6.55
	var along := Basis(Vector3.UP, PI / 2.0)
	var profile := PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.95, 0.0), Vector2(0.95, 1.08), Vector2(0.75, 1.08), Vector2(0.0, 0.8), Vector2(0.0, 0.68), Vector2(0.1, 0.62)])
	batch.prism(green, profile, 8.6, Transform3D(along, Vector3(-2.0, 0.0, FRONT)))
	batch.box_at(dark, Vector3(8.6, 0.1, 0.02), Vector3(-2.0, 0.06, FRONT - 0.09), false)
	batch.rod(LiftKit.brass(), 0.022, Vector3(-6.3, 0.74, FRONT + 0.04), Vector3(2.3, 0.74, FRONT + 0.04), true)
	var tilt := Basis(Vector3.RIGHT, -deg_to_rad(69.5))
	var on := func(x: float, up: float, out := 0.0) -> Transform3D:
		return Transform3D(tilt, Vector3(x, 0.8 + 0.28 * up, FRONT - 0.75 * up)) * _at(0.0, 0.0, out)
	var dial := LiftKit.bulb(Color(1.0, 0.78, 0.45), false, 0.55)
	_bulbs.append(dial)
	for bay in 3:
		var x := -4.9 + bay * 2.86
		batch.bevel_box(cream, Vector3(2.66, 0.7, 0.03), on.call(x, 0.5, 0.0), 0.012, false)
		for i in 3:
			var needle := LiftKit.gauge(self, batch, on.call(x - 0.92 + i * 0.4, 0.6, 0.02), 0.15, dial)
			# Lift 1's and 3's stay where they fell.
			_needles.append([needle, [0.4, -0.7, 0.9][i] if bay == 1 else 1.9, 2.2])
			needle.rotation.z = 2.2 + 0.03 * i
		for i in 8:
			batch.cylinder(LiftKit.brass(), 0.026, 0.03, (on.call(x - 1.1 + i * 0.12, 0.22, 0.02) as Transform3D) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 10)
			var lamp := LiftKit.bulb([LiftKit.JADE, LiftKit.LAMP, LiftKit.RED][i % 3], false, 2.4)
			if bay == 1 or i == 2:
				_bulbs.append(lamp)
			batch.cylinder(lamp, 0.019, 0.04, (on.call(x - 1.1 + i * 0.12, 0.22, 0.024) as Transform3D) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 10)
		var handle := LiftKit.lever(self, batch, Transform3D(Basis.IDENTITY, Vector3(x + 0.72, 0.99, FRONT - 0.42)), 0.36, LiftKit.VERMILION if bay == 1 else Color(0.08, 0.08, 0.08))
		handle.name = "Lever%d" % (bay + 1)
		handle.rotation.x = 0.5
		var small := on.call(x + 0.72, 0.16, 0.022) as Transform3D
		var tag := LiftKit.lettering(self, "%d号機" % (bay + 1), small.origin, 0.0, 0.1, LiftKit.INK)
		tag.basis = small.basis
	# What somebody was in the middle of: a mug, a logbook, a bell, a fan.
	batch.box_at(MegablockKit.flat(Color(0.72, 0.68, 0.56), 0.9), Vector3(0.34, 0.03, 0.26), Vector3(1.55, 1.1, FRONT - 0.85), false)
	batch.cylinder(MegablockKit.flat(Color(0.85, 0.84, 0.78), 0.3), 0.045, 0.1, _at(1.95, 1.13, FRONT - 0.85), true, false, 14)
	batch.lathe(LiftKit.brass(), PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.07, 0.02), Vector2(0.055, 0.05), Vector2(0.0, 0.07)]), _at(-6.05, 1.08, FRONT - 0.85), 16)
	batch.build(self, "Desk")
	GrimeKit.model(self, "metal_stool_02", Vector3(-2.75, 0.0, FRONT + 0.75), 30.0)
	GrimeKit.model(self, "SchoolChair_01", Vector3(-4.6, 0.0, FRONT + 0.85), 170.0)


## The board over the window: a row of forty-eight lamps for each lift.
func _build_board() -> void:
	var batch := MeshBatch.new()
	var z := -DESK_ROOM.z + 0.1
	var mid := WINDOW.get_center().x
	batch.bevel_box(LiftKit.dark(), Vector3(9.0, 0.86, 0.16), _at(mid, 3.12, z - 0.02), 0.03, false)
	batch.bevel_box(LiftKit.cream(), Vector3(8.86, 0.72, 0.04), _at(mid, 3.12, z + 0.07), 0.012, false)
	var out := Basis(Vector3.RIGHT, PI / 2.0)
	for lift in 3:
		var y := 3.34 - lift * 0.22
		var row := LiftKit.bulb(LiftKit.LAMP, false, 1.3)
		if lift == 1:
			_bulbs.append(row)
		for i in LiftWorksFront.FLOORS:
			var at := _board_at(i, lift)
			batch.cylinder(LiftKit.brass(), 0.043, 0.02, Transform3D(out, at), true, false, 10)
			batch.cylinder(row, 0.03, 0.03, Transform3D(out, at + Vector3(0.0, 0.0, 0.004)), true, false, 8)
		LiftKit.lettering(self, "%d号機" % (lift + 1), Vector3(-6.0, y, z + 0.1), 0.0, 0.14, LiftKit.INK)
	batch.build(self, "Board", false)
	for floor_number: int in [0, 11, 23, 35, 47]:
		LiftKit.caption(self, "G" if floor_number == 0 else str(floor_number), _board_at(floor_number, 0) + Vector3(0.0, 0.1, 0.0), 0.0, 0.05, LiftKit.INK)
	# Where Lift 2 thinks it is. It moves.
	var spot := MeshBatch.new()
	spot.cylinder(MegablockKit.glow(LiftKit.RED, 4.0), 0.036, 0.034, Transform3D(out, Vector3.ZERO), true, false, 12)
	_here_lamp = spot.build(self, "Here", false)


func _board_at(floor_number: float, lift: int) -> Vector3:
	return Vector3(-5.55 + floor_number * 0.164, 3.34 - lift * 0.22, -DESK_ROOM.z + 0.2)


## Down the left wall: a rack of relays for each lift, and one more nobody
## will own up to. Lift 2's is standing open.
func _build_racks() -> void:
	for i in 4:
		var batch := MeshBatch.new()
		var lamps: Array[StandardMaterial3D] = []
		for row in 6:
			var lamp := LiftKit.bulb(LiftKit.JADE if i == 1 else LiftKit.LAMP, false, 3.0)
			lamps.append(lamp)
			if i == 1:
				_rack_lamps.append(lamp)
		var frame := _face(Vector3(-DESK_ROOM.x + 0.04, 0.0, -1.1 - i * 1.42), 90.0)
		LiftKit.relay_rack(batch, frame, 1.3, 2.4, lamps, i == 1, 90 + i)
		batch.build(self, "Rack%d" % i, false)
		var words: String = ["1号機", "2号機", "3号機", "不明"][i]
		LiftKit.lettering(self, words, frame * Vector3(0.0, 2.32, 0.49), 90.0, 0.13, LiftKit.CREAM)
	for i in 3:
		GrimeKit.cable_run(self, Vector3(-DESK_ROOM.x + 0.3, 2.45, -1.6 - i * 1.42), Vector3(-DESK_ROOM.x + 0.2, 3.45, -2.4 - i * 1.42), 0.12, 4)


## The attendant's corner: a raised floor of straw mats with a low table, a
## kettle, bedding, and nineteen years of hats.
func _build_corner() -> void:
	const HIGH := 0.26
	var from := Vector3(3.5, 0.0, -0.25)
	var size := Vector2(3.4, 3.3)
	var mid := Vector3(from.x + size.x / 2.0, 0.0, from.z - size.y / 2.0)
	var wood := BoozerKit.wood(Color(0.62, 0.5, 0.4), 0.6)
	var batch := MeshBatch.new()
	batch.bevel_box(wood, Vector3(size.x, HIGH - 0.03, size.y), _at(mid.x, (HIGH - 0.03) / 2.0, mid.z), 0.02)
	for i in 4:
		var mat := Vector3(mid.x + (-0.84 if i % 2 == 0 else 0.84), HIGH, mid.z + (0.8 if i < 2 else -0.8))
		batch.box_at(LiftKit.tatami(), Vector3(1.62, 0.05, 1.54), mat, false)
		for s: float in [-1.0, 1.0]:
			batch.box_at(MegablockKit.flat(Color(0.12, 0.17, 0.12), 0.9), Vector3(1.62, 0.054, 0.05), mat + Vector3(0.0, 0.0, s * 0.75), false)
	# Paper screens round the back of it.
	BoozerKit.lattice(batch, _face(Vector3(DESK_ROOM.x - 0.05, HIGH + 0.85, mid.z), -90.0), Vector2(3.1, 1.62), Color(0.62, 0.4, 0.18), wood, 71)
	# The table with its quilt, and what's on it.
	var table := Vector3(mid.x - 0.1, HIGH, mid.z - 0.1)
	var quilt := FurnitureKit.cloth(Color(0.42, 0.1, 0.09))
	batch.bevel_box(quilt, Vector3(1.5, 0.22, 1.5), _at(table.x, HIGH + 0.13, table.z), 0.09, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.7, 0.6, 0.42)), Vector3(1.12, 0.1, 1.12), _at(table.x, HIGH + 0.27, table.z), 0.04, false)
	batch.bevel_box(wood, Vector3(0.92, 0.045, 0.92), _at(table.x, HIGH + 0.36, table.z), 0.015, false)
	batch.lathe(MegablockKit.flat(Color(0.12, 0.13, 0.13), 0.35, 0.5), PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.105, 0.03), Vector2(0.11, 0.07), Vector2(0.07, 0.12), Vector2(0.03, 0.13), Vector2(0.0, 0.15)]), _at(table.x - 0.2, HIGH + 0.385, table.z + 0.1), 18)
	for i in 2:
		batch.cylinder(MegablockKit.flat(Color(0.35, 0.5, 0.42), 0.25), 0.035, 0.06, _at(table.x + 0.1 + i * 0.16, HIGH + 0.415, table.z + 0.16 - i * 0.24), true, false, 12)
	batch.cylinder(MegablockKit.flat(Color(0.85, 0.42, 0.08), 0.6), 0.036, 0.05, _at(table.x + 0.28, HIGH + 0.41, table.z - 0.28), true, false, 10)
	batch.cylinder(MegablockKit.flat(Color(0.85, 0.42, 0.08), 0.6), 0.036, 0.05, _at(table.x + 0.2, HIGH + 0.41, table.z - 0.32), true, false, 10)
	# Bedding, folded, by the wall.
	for i in 3:
		batch.bevel_box(FurnitureKit.cloth([Color(0.62, 0.6, 0.54), Color(0.2, 0.26, 0.36), Color(0.68, 0.64, 0.56)][i]), Vector3(0.95 - i * 0.05, 0.15, 0.62), _at(5.0, HIGH + 0.1 + i * 0.15, -0.62), 0.05, false)
	# A shelf of caps, one for each girl who used to stand in the cars.
	batch.bevel_box(wood, Vector3(2.4, 0.04, 0.3), _at(5.0, 1.95, -0.17), 0.01, false)
	for i in 6:
		var at := Vector3(4.05 + i * 0.38, 1.97, -0.17)
		var cloth := FurnitureKit.cloth(Color(0.1, 0.17, 0.3) if i != 2 else Color(0.46, 0.07, 0.07))
		batch.cylinder(cloth, 0.115, 0.09, _at(at.x, at.y + 0.05, at.z), true, false, 18)
		batch.cylinder(LiftKit.brass(), 0.117, 0.014, _at(at.x, at.y + 0.025, at.z), false, false, 18)
	# White gloves on a line, drying.
	batch.rod(LiftKit.dark(), 0.004, Vector3(3.55, 1.72, -0.12), Vector3(3.55, 1.72, -3.5))
	for i in 5:
		var glove := Vector3(3.55, 1.62, -0.6 - i * 0.5)
		batch.box_at(FurnitureKit.cloth(Color(0.86, 0.85, 0.8)), Vector3(0.012, 0.13, 0.085), glove, false)
		for k in 4:
			batch.box_at(FurnitureKit.cloth(Color(0.86, 0.85, 0.8)), Vector3(0.012, 0.07, 0.016), glove + Vector3(0.0, -0.1, -0.032 + k * 0.021), false)
	# Shoes, side by side, on the step.
	for i in 2:
		batch.bevel_box(MegablockKit.flat(Color(0.06, 0.05, 0.06), 0.3), Vector3(0.24, 0.07, 0.09), _at(3.3, 0.04, -1.9 - i * 0.13), 0.03, false)
	batch.build(self, "Corner")
	SewerKit.keep_back(self, Vector3(from.x + 0.1, 0.0, from.z), Vector3(from.x + 0.1, 0.0, from.z - size.y))
	SewerKit.keep_back(self, Vector3(from.x, 0.0, from.z - size.y + 0.1), Vector3(from.x + size.x, 0.0, from.z - size.y + 0.1))
	GrimeKit.model(self, "Television_01", Vector3(6.55, HIGH + 0.02, -3.05), -140.0, 1.0, false)
	BoozerKit.lantern(self, Vector3(mid.x - 0.1, 3.1, mid.z), 0.62, BoozerKit.PAPER, "")
	_lamp(Vector3(mid.x - 0.2, 2.2, mid.z - 0.1), Color(1.0, 0.68, 0.36), 2.2, 5.0)
	FurnitureKit.rug(self, Vector3(1.9, 0.0, -2.3), Vector2(2.4, 1.7), 90.0, Color(0.34, 0.09, 0.08), Color(0.62, 0.48, 0.26))


## By the door: lockers, a time clock, a board of keys, and the rules.
func _build_lobby() -> void:
	var batch := MeshBatch.new()
	var dark := LiftKit.dark()
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(LiftKit.green(), Vector3(1.0, 2.5, 0.08), _at(s * 0.51, 1.25, -0.03), 0.015, false)
		batch.quad(MegablockKit.window_glow(), Vector2(0.56, 0.9), _face(Vector3(s * 0.51, 1.7, -0.08), 180.0), Color(0.36, 0.3, 0.2))
		batch.box_at(LiftKit.cream(), Vector3(0.14, 2.62, 0.16), Vector3(s * 1.1, 1.31, -0.05), false)
		batch.rod(LiftKit.brass(), 0.018, Vector3(s * 0.1, 0.85, -0.13), Vector3(s * 0.1, 1.4, -0.13), true)
	batch.box_at(LiftKit.cream(), Vector3(2.34, 0.14, 0.16), Vector3(0.0, 2.6, -0.05), false)
	# Keys on hooks, most of them gone.
	batch.bevel_box(BoozerKit.wood(Color(0.55, 0.45, 0.36)), Vector3(0.9, 0.6, 0.04), _at(-1.85, 1.75, -0.03), 0.01, false)
	for i in 15:
		var at := Vector3(-2.2 + (i % 5) * 0.175, 1.95 - floorf(i / 5.0) * 0.19, -0.06)
		batch.rod(LiftKit.brass(), 0.006, at, at + Vector3(0.0, 0.0, -0.04))
		if i in [1, 6, 7, 13]:
			batch.box_at(LiftKit.brass(), Vector3(0.022, 0.09, 0.006), at + Vector3(0.0, -0.05, -0.03), false)
	# A clock that's right twice a day.
	batch.cylinder(dark, 0.24, 0.06, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(1.75, 2.75, -0.04)), true, false, 26)
	batch.cylinder(MegablockKit.flat(Color(0.82, 0.78, 0.66), 0.5), 0.21, 0.07, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(1.75, 2.75, -0.045)), true, false, 26)
	batch.rod(dark, 0.007, Vector3(1.75, 2.75, -0.085), Vector3(1.69, 2.85, -0.085))
	batch.rod(dark, 0.005, Vector3(1.75, 2.75, -0.085), Vector3(1.9, 2.68, -0.085))
	batch.build(self, "Lobby")
	FurnitureKit.locker_bank(self, Vector3(-4.2, 0.0, -0.3), 180.0, 4, Color(0.4, 0.38, 0.28), 1)
	GrimeKit.model(self, "drawer_cabinet", Vector3(-5.9, 0.0, -0.45), 180.0)
	LiftKit.lettering(self, "上へ参ります", Vector3(-4.0, 2.72, -0.03), 180.0, 0.36, LiftKit.VERMILION, false, true)
	LiftKit.caption(self, "GOING UP", Vector3(-4.0, 2.42, -0.03), 180.0, 0.11, LiftKit.INK)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Back out to the concourse"
	exit.target = "megablock"
	exit.position = Vector3(0.0, 0.0, -0.3)
	exit.size = Vector3(2.0, 2.3, 1.0)
	add_child(exit)
	# The two lamps that never went off, on a line somebody ran in from the street.
	_lamp(Vector3(-1.6, 3.0, -3.0), Color(1.0, 0.76, 0.46), 1.6, 7.0)
	GrimeKit.cage_lamp(self, Vector3(-1.6, DESK_ROOM.y, -3.0))
	GrimeKit.cable_run(self, Vector3(-1.6, DESK_ROOM.y - 0.05, -3.0), Vector3(-0.9, 2.75, -0.1), 0.25, 1)
	# Yone reads the fault book by this one.
	_lamp(Vector3(2.3, 1.75, -5.7), Color(1.0, 0.72, 0.42), 1.5, 4.5)
	# And the ones that did.
	for x: float in [-4.4, 1.8]:
		GrimeKit.model(self, "hanging_industrial_lamp", Vector3(x, DESK_ROOM.y - 0.42, -5.0), 0.0, 0.8, false)
		_power_lamp(Vector3(x, 2.5, -4.9), Color(1.0, 0.85, 0.6), 2.6, 7.5)


# --- Down into the hall --------------------------------------------------------------------------------

func _build_gate() -> void:
	var frame := MeshBatch.new()
	var dark := LiftKit.dark()
	var z := -DESK_ROOM.z - WALL / 2.0
	var mid := (GATE.x + GATE.y) / 2.0
	for x: float in [GATE.x, GATE.y]:
		frame.bevel_box(LiftKit.vermilion(), Vector3(0.12, GATE_HEIGHT, WALL + 0.12), _at(x, GATE_HEIGHT / 2.0, z), 0.02, false)
	frame.bevel_box(LiftKit.vermilion(), Vector3(GATE.y - GATE.x + 0.12, 0.12, WALL + 0.12), _at(mid, GATE_HEIGHT, z), 0.02, false)
	frame.build(self, "GateFrame", false)
	LiftKit.plate(self, Vector3(mid, 2.95, -DESK_ROOM.z + 0.01), 0.0, "機械室", "MACHINE HALL", 1.3)
	_gate_leaf = Node3D.new()
	_gate_leaf.name = "Gate"
	_gate_leaf.position = Vector3(GATE.x + 0.06, 0.0, z)
	add_child(_gate_leaf)
	var leaf := MeshBatch.new()
	var wide := GATE.y - GATE.x - 0.12
	for y: float in [0.1, 1.0, 1.22, GATE_HEIGHT - 0.14]:
		leaf.box_at(dark, Vector3(wide, 0.06, 0.05), Vector3(wide / 2.0, y, 0.0), false)
	for i in 13:
		leaf.rod(dark, 0.016, Vector3(0.03 + i * (wide - 0.06) / 12.0, 0.1, 0.0), Vector3(0.03 + i * (wide - 0.06) / 12.0, GATE_HEIGHT - 0.14, 0.0))
	leaf.bevel_box(LiftKit.brass(), Vector3(0.24, 0.32, 0.1), _at(wide - 0.16, 1.11, 0.0), 0.02, false)
	leaf.box_at(LiftKit.void_black(), Vector3(0.03, 0.08, 0.11), Vector3(wide - 0.16, 1.08, 0.0), false)
	leaf.build(_gate_leaf, "Leaf", false)
	var body := StaticBody3D.new()
	body.name = "GateBody"
	_gate_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(GATE.y - GATE.x, GATE_HEIGHT, 0.12)
	_gate_shape.shape = box
	_gate_shape.position = Vector3(mid, GATE_HEIGHT / 2.0, z)
	body.add_child(_gate_shape)
	add_child(body)


## A landing outside the gate, and a flight down along the wall.
func _build_stair() -> void:
	var batch := MeshBatch.new()
	var grate := MegablockKit.floor_grate()
	var dark := LiftKit.dark()
	var wide := HALL_NEAR - STAIR.z
	var z := (HALL_NEAR + STAIR.z) / 2.0
	var left := 3.4
	batch.box_at(grate, Vector3(STAIR.x - left, 0.07, wide), Vector3((left + STAIR.x) / 2.0, -0.035, z), false)
	batch.add_solid(Vector3(STAIR.x - left, 0.24, wide), _at((left + STAIR.x) / 2.0, -0.12, z))
	for x: float in [left + 0.1, STAIR.x - 0.1]:
		batch.box_at(dark, Vector3(0.12, -FLOOR, 0.12), Vector3(x, FLOOR / 2.0, STAIR.z + 0.1))
	const STEPS := 15
	var run := (STAIR.y - STAIR.x) / STEPS
	for i in STEPS:
		batch.box_at(grate, Vector3(run + 0.04, 0.04, wide - 0.1), Vector3(STAIR.x + run * (i + 0.5), FLOOR * (i + 0.5) / STEPS, z), false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.03, 0.06, wide - 0.1), Vector3(STAIR.x + run * (i + 1.0), FLOOR * (i + 0.5) / STEPS, z), false)
	for side: float in [HALL_NEAR - 0.06, STAIR.z + 0.05]:
		batch.box(dark, Vector3(Vector2(STAIR.y - STAIR.x, FLOOR).length(), 0.2, 0.06), Transform3D(Basis(Vector3.BACK, atan2(FLOOR, STAIR.y - STAIR.x)), Vector3((STAIR.x + STAIR.y) / 2.0, FLOOR / 2.0 - 0.1, side)), false)
	var slope := ConvexPolygonShape3D.new()
	var hull := PackedVector3Array()
	for side: float in [HALL_NEAR, STAIR.z]:
		for corner: Vector2 in [Vector2(STAIR.x, 0.0), Vector2(STAIR.y, FLOOR), Vector2(STAIR.x, -0.24), Vector2(STAIR.y - 0.3, FLOOR)]:
			hull.append(Vector3(corner.x, corner.y, side))
	slope.points = hull
	var body := StaticBody3D.new()
	body.name = "Slope"
	var collision := CollisionShape3D.new()
	collision.shape = slope
	body.add_child(collision)
	add_child(body)
	SewerKit.rail(self, batch, Vector3(left, 0.0, STAIR.z), Vector3(STAIR.x, 0.0, STAIR.z))
	SewerKit.rail(self, batch, Vector3(left, 0.0, HALL_NEAR), Vector3(left, 0.0, STAIR.z))
	for y: float in [0.55, 1.05]:
		batch.rod(SewerKit.iron(), 0.028, Vector3(STAIR.x, y, STAIR.z), Vector3(STAIR.y, FLOOR + y, STAIR.z), true)
	for i in 4:
		var foot := Vector3(STAIR.x, 0.0, STAIR.z).lerp(Vector3(STAIR.y, FLOOR, STAIR.z), (i + 1) / 4.0)
		batch.rod(SewerKit.iron(), 0.035, foot, foot + Vector3.UP * 1.05)
	batch.build(self, "Stair", false)
	SewerKit.keep_back(self, Vector3(STAIR.x, 0.0, STAIR.z), Vector3(STAIR.y - 0.6, 0.0, STAIR.z))
	_lamp(Vector3(5.0, 2.3, -9.4), Color(1.0, 0.52, 0.22), 1.6, 7.0)
	SewerKit.lamp(self, Vector3(3.2, 2.1, HALL_NEAR), 180.0, Color(1.0, 0.5, 0.2), 0.0)


## Ribs, a crane, trunking, and three great lamps that want power.
func _build_hall() -> void:
	var concrete := MegablockKit.concrete()
	var dark := LiftKit.dark()
	# Buttresses down both sides, and beams over from one to the other.
	for i in 4:
		var z := -11.4 - i * 5.4
		var batch := MeshBatch.new()
		for s: float in [-1.0, 1.0]:
			if (s < 0.0 and z < SUB_DOOR.y + 0.5 and z > SUB_DOOR.x - 0.5) or (s > 0.0 and z < STORE_DOOR.y + 0.5 and z > STORE_DOOR.x - 0.5) or (s > 0.0 and i == 0):
				continue
			batch.bevel_box(concrete, Vector3(0.7, HALL_TOP - FLOOR, 0.9), _at(s * (HALL_HALF - 0.35), (HALL_TOP + FLOOR) / 2.0, z), 0.1)
			batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.74, 0.5, 0.94), Vector3(s * (HALL_HALF - 0.35), FLOOR + 0.85, z), false)
		batch.bevel_box(concrete, Vector3(HALL_HALF * 2.0, 0.6, 0.6), _at(0.0, HALL_TOP - 0.3, z), 0.08, false)
		batch.build(self, "Rib%d" % i, false)
	# The travelling crane, over the machines, in what's left of its yellow.
	var crane := MeshBatch.new()
	var yellow := FurnitureKit.paint(Color(0.72, 0.5, 0.12))
	for z: float in [WINDER_Z - 0.35, WINDER_Z + 0.35]:
		for y: float in [4.72, 5.18]:
			crane.box_at(yellow, Vector3(HALL_HALF * 2.0 - 1.4, 0.06, 0.26), Vector3(0.0, y, z), false)
		crane.box_at(yellow, Vector3(HALL_HALF * 2.0 - 1.4, 0.44, 0.05), Vector3(0.0, 4.95, z), false)
	for s: float in [-1.0, 1.0]:
		crane.bevel_box(yellow, Vector3(0.5, 0.5, 1.5), _at(s * (HALL_HALF - 0.95), 4.9, WINDER_Z), 0.04, false)
	crane.build(self, "Crane", false)
	LiftKit.lettering(self, "安全第一", Vector3(-4.3, 4.95, WINDER_Z + 0.38), 0.0, 0.42, LiftKit.INK)
	LiftKit.caption(self, "SAFETY FIRST    MAX 5 TONNES", Vector3(1.4, 4.94, WINDER_Z + 0.38), 0.0, 0.17, LiftKit.INK)
	# Trunking along the near wall under the window, and pipes over the shafts.
	var runs := MeshBatch.new()
	for i in 4:
		runs.rod(MegablockKit.rusted_metal() if i % 2 == 0 else dark, 0.09 - i * 0.012, Vector3(-HALL_HALF, 0.1 - i * 0.24, HALL_NEAR - 0.14), Vector3(3.2, 0.1 - i * 0.24, HALL_NEAR - 0.14))
	for i in 9:
		runs.box_at(dark, Vector3(0.06, 1.05, 0.08), Vector3(-13.0 + i * 2.0, -0.24, HALL_NEAR - 0.05), false)
	runs.build(self, "Trunking", false)
	for x: float in WINDERS:
		GrimeKit.model(self, "hanging_industrial_lamp", Vector3(x, 4.2, WINDER_Z + 3.4), 0.0, 1.7, false)
		_power_lamp(Vector3(x, 3.5, WINDER_Z + 3.6), Color(1.0, 0.83, 0.56), 7.5, 13.0)
	# And two more over the shafts.
	for x: float in [-4.25, 4.25]:
		GrimeKit.model(self, "hanging_industrial_lamp", Vector3(x, 4.2, -25.4), 0.0, 1.4, false)
		_power_lamp(Vector3(x, 3.3, -25.4), Color(1.0, 0.83, 0.56), 6.5, 11.5)
	# Until then: a fire in a barrel's worth of light from the work lamps.
	for spec: Array in [
		[Vector3(-12.8, 0.6, -22.0), LiftKit.RED, 2.6, 9.0],
		[Vector3(4.2, 1.2, -25.6), LiftKit.RED, 2.4, 9.0],
		[Vector3(-4.2, 2.8, -13.0), Color(0.42, 0.56, 0.6), 1.7, 13.0],
		[Vector3(9.0, 2.6, -14.5), Color(0.42, 0.56, 0.6), 1.5, 12.0],
	]:
		_lamp(spec[0], spec[1], spec[2], spec[3])
	SewerKit.lamp(self, Vector3(-13.3, 0.3, -22.2), 90.0, LiftKit.RED, 0.0)
	SewerKit.lamp(self, Vector3(4.25, 1.0, HALL_FAR), 0.0, LiftKit.RED, 0.0)
	for spec: Array in [["oil", 0.4, -14.6, 3.2], ["oil", -8.0, -14.4, 2.4], ["puddle", 4.6, -26.4, 2.6], ["dirt", -5.0, -12.0, 4.0], ["dirt", 11.6, -15.0, 3.6], ["dirt", -11.4, -26.6, 3.4], ["scorch", 7.4, -14.8, 2.0]]:
		MegablockKit.decal(self, spec[0], Vector3(spec[1], FLOOR, spec[2]), Vector3(spec[3], 0.0, spec[3] * 0.8), float(spec[1]) * 40.0)
	for spec: Array in [["leak", -6.2, 1.4], ["rust_streak", 4.3, 1.0], ["leak", 12.3, 1.2]]:
		MegablockKit.wall_decal(self, spec[0], Vector3(spec[1], 1.2, HALL_FAR + 0.004), Vector2(spec[2], 3.0), 0.0)
	GrimeKit.model(self, "tool_cart", Vector3(1.6, FLOOR, -11.2), 70.0)
	GrimeKit.model(self, "barrel_03", Vector3(-12.7, FLOOR, -12.6), 10.0)
	GrimeKit.model(self, "barrel_03", Vector3(-12.0, FLOOR, -11.7), 80.0)
	GrimeKit.model(self, "propane_tank", Vector3(12.6, FLOOR, -25.6), 0.0)
	GrimeKit.crate(self, Vector3(11.8, FLOOR, -27.4), 12.0)
	GrimeKit.vent(self, Vector3(-9.0, 4.4, HALL_NEAR - 0.02), 180.0, true, 1.4)
	GrimeKit.vent(self, Vector3(9.5, 4.4, HALL_NEAR - 0.02), 180.0, true, 1.4)
	LiftKit.lettering(self, "油断大敵", Vector3(-10.6, 1.9, HALL_NEAR - 0.012), 180.0, 0.62, LiftKit.VERMILION, false, true)
	LiftKit.caption(self, "CARELESSNESS IS THE ENEMY", Vector3(-10.6, 1.42, HALL_NEAR - 0.012), 180.0, 0.13, LiftKit.CREAM)


func _build_winders() -> void:
	for i in 3:
		var winder := LiftWinder.new()
		winder.name = "Winder%d" % (i + 1)
		winder.number = i + 1
		winder.kind = [LiftWinder.Kind.SEIZED, LiftWinder.Kind.WAITING, LiftWinder.Kind.STRIPPED][i]
		winder.position = Vector3(WINDERS[i], FLOOR, WINDER_Z)
		add_child(winder)
		winders.append(winder)
	# Walkway lines round them, worn off where people walked.
	var paint := MegablockKit.flat(Color(0.62, 0.5, 0.18), 0.9)
	var lines := MeshBatch.new()
	for x: float in WINDERS:
		for s: float in [-1.0, 1.0]:
			lines.box_at(paint, Vector3(6.6, 0.006, 0.09), Vector3(x, FLOOR + 0.004, WINDER_Z + s * 2.4), false)
	lines.build(self, "Lines", false)


## Three shafts, one to a lift: a dead car, a stuck one, and nothing.
func _build_shafts() -> void:
	var dirty := FurnitureKit.cast_concrete()
	for i in 3:
		var x := WINDERS[i]
		var batch := MeshBatch.new()
		var back := HALL_FAR - WALL
		const LOW := -16.0
		const HIGH := 15.0
		var mid := (LOW + HIGH) / 2.0
		for s: float in [-1.0, 1.0]:
			batch.box_at(dirty, Vector3(0.3, HIGH - LOW, SHAFT_DEEP), Vector3(x + s * (SHAFT_HALF + 0.15), mid, back - SHAFT_DEEP / 2.0))
			# Guide rails, and brackets for them.
			batch.box_at(FurnitureKit.bright_metal(), Vector3(0.1, HIGH - LOW, 0.06), Vector3(x + s * (SHAFT_HALF - 0.08), mid, back - 1.5), false)
			for k in 14:
				batch.box_at(LiftKit.dark(), Vector3(0.12, 0.1, 0.4), Vector3(x + s * (SHAFT_HALF - 0.06), LOW + 1.0 + k * 2.2, back - 1.5), false)
		batch.box_at(dirty, Vector3(SHAFT_HALF * 2.0 + 0.6, HIGH - LOW, 0.3), Vector3(x, mid, back - SHAFT_DEEP - 0.15))
		batch.box_at(dirty, Vector3(SHAFT_HALF * 2.0, HIGH - HALL_TOP, 0.3), Vector3(x, (HIGH + HALL_TOP) / 2.0, back + 0.15), false)
		batch.box_at(dirty, Vector3(SHAFT_HALF * 2.0, FLOOR - LOW, 0.3), Vector3(x, (FLOOR + LOW) / 2.0, back + 0.15), false)
		for y: float in [LOW, HIGH]:
			batch.box_at(LiftKit.void_black(), Vector3(SHAFT_HALF * 2.0, 0.1, SHAFT_DEEP), Vector3(x, y, back - SHAFT_DEEP / 2.0), false)
		batch.build(self, "Shaft%d" % (i + 1), false)
		# A surround, the number over it, and a gate across it at waist height.
		var edge := MeshBatch.new()
		var paint := LiftKit.vermilion() if i == 1 else LiftKit.green()
		for s: float in [-1.0, 1.0]:
			edge.bevel_box(paint, Vector3(0.3, SHAFT_HEAD - FLOOR, WALL + 0.24), _at(x + s * (SHAFT_HALF + 0.05), (SHAFT_HEAD + FLOOR) / 2.0, HALL_FAR - WALL / 2.0), 0.03, false)
		edge.bevel_box(paint, Vector3(SHAFT_HALF * 2.0 + 0.4, 0.34, WALL + 0.24), _at(x, SHAFT_HEAD, HALL_FAR - WALL / 2.0), 0.03, false)
		edge.box_at(MegablockKit.hazard_stripes(), Vector3(SHAFT_HALF * 2.0, 0.02, 0.4), Vector3(x, FLOOR + 0.012, HALL_FAR + 0.2), false)
		SewerKit.rail(self, edge, Vector3(x - SHAFT_HALF, FLOOR, HALL_FAR + 0.05), Vector3(x + SHAFT_HALF, FLOOR, HALL_FAR + 0.05))
		edge.quad(MegablockKit.railing_mesh(), Vector2(SHAFT_HALF * 2.0, 1.0), _at(x, FLOOR + 0.55, HALL_FAR + 0.06), Color.WHITE, true)
		# The slot the ropes go through to it, and the wheel they turn over.
		edge.box_at(LiftKit.void_black(), Vector3(1.3, 1.2, 0.02), Vector3(x, 5.0, HALL_FAR + 0.012), false)
		for s: float in [-1.0, 1.0]:
			edge.bevel_box(LiftKit.dark(), Vector3(0.12, 1.5, 1.3), _at(x + s * 0.62, SHEAVE.x - 0.1, HALL_FAR + 0.65), 0.03, false)
		edge.build(self, "ShaftFront%d" % (i + 1), false)
		if i != 2:
			var wheel := Node3D.new()
			wheel.name = "Sheave%d" % (i + 1)
			wheel.position = Vector3(x, SHEAVE.x, SHEAVE.y)
			wheel.rotation.y = PI / 2.0
			add_child(wheel)
			LiftWorksFront.sheave(wheel, 0.72, 0.9)
		LiftKit.lettering(self, "%d号機" % (i + 1), Vector3(x, SHAFT_HEAD + 0.62, HALL_FAR + 0.012), 0.0, 0.5, LiftKit.CREAM)
	# Light from far up and far down, so it reads as deep.
	for spec: Array in [
		[Vector3(WINDERS[0], 1.8, HALL_FAR - 1.6), Color(0.5, 0.62, 0.66), 1.6, 7.0],
		[Vector3(WINDERS[1], -9.0, HALL_FAR - 1.6), Color(1.0, 0.3, 0.1), 2.2, 9.0],
		[Vector3(WINDERS[2], -10.0, HALL_FAR - 1.9), Color(0.3, 0.6, 0.62), 2.6, 10.0],
		[Vector3(WINDERS[2], 5.5, HALL_FAR - 1.4), Color(0.5, 0.62, 0.66), 1.6, 8.0],
	]:
		_lamp(spec[0], spec[1], spec[2], spec[3])
	# Lift 1, where it came to rest.
	var dead := Node3D.new()
	dead.name = "DeadCar"
	dead.position = Vector3(WINDERS[0], -4.9, HALL_FAR - WALL - 1.6)
	dead.rotation = Vector3(0.12, 0.05, -0.16)
	add_child(dead)
	build_car(dead, false)
	# Lift 3: only its weight, on two chains, turning a little.
	var weight := Node3D.new()
	weight.name = "LooseWeight"
	weight.position = Vector3(WINDERS[2] + 0.2, -0.6, HALL_FAR - WALL - 2.5)
	weight.rotation.z = 0.06
	add_child(weight)
	_build_weight(weight, 13.0)
	_car = Node3D.new()
	_car.name = "Car"
	add_child(_car)
	build_car(_car, true)
	_weight = Node3D.new()
	_weight.name = "Weight"
	add_child(_weight)
	_build_weight(_weight, 14.0)


## A lift car, the middle of its floor at the node: green outside, brass and
## worn red inside, a lattice gate, and a lamp if it's `lit`.
static func build_car(parent: Node3D, lit: bool) -> void:
	var batch := MeshBatch.new()
	var size := Vector3(2.8, 2.5, 2.3)
	var out := LiftKit.green() if lit else MegablockKit.rusted_metal()
	batch.bevel_box(out, Vector3(size.x, 0.18, size.z), _at(0.0, -0.09, 0.0), 0.03, false)
	batch.bevel_box(out, Vector3(size.x, 0.16, size.z), _at(0.0, size.y + 0.08, 0.0), 0.03, false)
	batch.box_at(BoozerKit.wood(Color(0.7, 0.36, 0.26)), Vector3(size.x, size.y, 0.08), Vector3(0.0, size.y / 2.0, -size.z / 2.0 + 0.04), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(out, Vector3(0.08, size.y, size.z), Vector3(s * (size.x / 2.0 - 0.04), size.y / 2.0, 0.0), false)
		batch.box_at(LiftKit.brass(), Vector3(0.06, size.y, 0.1), Vector3(s * (size.x / 2.0 - 0.05), size.y / 2.0, size.z / 2.0), false)
	batch.rod(LiftKit.brass(), 0.025, Vector3(-1.2, 1.0, -size.z / 2.0 + 0.16), Vector3(1.2, 1.0, -size.z / 2.0 + 0.16), true)
	# The crosshead it hangs from.
	batch.bevel_box(LiftKit.dark(), Vector3(size.x + 0.3, 0.26, 0.3), _at(0.0, size.y + 0.3, 0.0), 0.04, false)
	batch.bevel_box(LiftKit.dark(), Vector3(0.5, 0.4, 0.4), _at(0.0, size.y + 0.55, 0.0), 0.05, false)
	for k in 7:
		var x := -size.x / 2.0 + 0.1 + k * 0.4
		var z := size.z / 2.0 - 0.05
		batch.rod(LiftKit.brass(), 0.012, Vector3(x, 0.05, z), Vector3(x + 0.4, 1.25, z))
		batch.rod(LiftKit.brass(), 0.012, Vector3(x + 0.4, 1.25, z), Vector3(x, 2.4, z))
		batch.rod(LiftKit.brass(), 0.012, Vector3(x + 0.4, 0.05, z), Vector3(x, 1.25, z))
		batch.rod(LiftKit.brass(), 0.012, Vector3(x, 1.25, z), Vector3(x + 0.4, 2.4, z))
	batch.cylinder(MegablockKit.glow(LiftKit.LAMP, 3.0) if lit else MegablockKit.flat(Color(0.1, 0.09, 0.08)), 0.2, 0.05, _at(0.0, size.y - 0.04, 0.0), true, false, 18)
	batch.build(parent, "Body", false)
	if lit:
		var light := OmniLight3D.new()
		light.light_color = LiftKit.LAMP
		light.light_energy = 2.0
		light.omni_range = 4.0
		light.position = Vector3(0.0, 1.9, 0.2)
		parent.add_child(light)


## A stack of iron slabs in a frame, on `rope` metres of its own rope.
static func _build_weight(parent: Node3D, rope: float) -> void:
	var batch := MeshBatch.new()
	for i in 9:
		batch.bevel_box(MegablockKit.rusted_metal(), Vector3(1.1, 0.2, 0.26), _at(0.0, 0.11 + i * 0.22, 0.0), 0.015, false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(LiftKit.dark(), Vector3(0.08, 2.3, 0.3), Vector3(s * 0.58, 1.05, 0.0), false)
	batch.bevel_box(LiftKit.vermilion(), Vector3(1.26, 0.16, 0.32), _at(0.0, 2.16, 0.0), 0.02, false)
	for x: float in [-0.16, 0.16]:
		batch.rod(LiftKit.rope(), 0.02, Vector3(x, 2.2, 0.0), Vector3(x, 2.2 + rope, 0.0))
	batch.build(parent, "Slabs", false)


## From each drum up over its wheel and into the shaft: Lift 1's, which have
## never moved since, and Lift 2's, once they're on.
func _build_ropes() -> void:
	var one := Node3D.new()
	one.name = "Ropes1"
	add_child(one)
	_string(one, WINDERS[0])
	_ropes = Node3D.new()
	_ropes.name = "Ropes2"
	add_child(_ropes)
	_string(_ropes, WINDERS[1])
	# The rope on the crane's hook, before it's wound on.
	_sling = Node3D.new()
	_sling.name = "Sling"
	_sling.position = Vector3(WINDERS[1] + 0.2, FLOOR, WINDER_Z)
	add_child(_sling)
	var hook := MeshBatch.new()
	hook.bevel_box(FurnitureKit.paint(Color(0.72, 0.5, 0.12)), Vector3(0.7, 0.5, 1.0), _at(0.0, 7.7, 0.0), 0.05, false)
	hook.rod(LiftKit.dark(), 0.025, Vector3(0.0, 7.5, 0.0), Vector3(0.0, 6.1, 0.0))
	hook.build(_sling, "Hook", false)
	for i in 4:
		var coil := MeshBatch.new()
		for k in 26:
			var a := TAU * k / 26.0
			var b := TAU * (k + 1) / 26.0
			var wide := 0.62 - i * 0.03
			coil.rod(LiftKit.rope(), 0.035, Vector3(cos(a) * wide, 5.4 + sin(a) * wide * 1.15, -0.12 + i * 0.075), Vector3(cos(b) * wide, 5.4 + sin(b) * wide * 1.15, -0.12 + i * 0.075))
		coil.build(_sling, "Coil", false)


func _string(parent: Node3D, x: float) -> void:
	var batch := MeshBatch.new()
	var drum := Vector3(0.0, FLOOR + LiftWinder.AXLE, WINDER_Z)
	for i in 4:
		var at := x - 0.3 + i * 0.2
		var way := Vector3(0.0, SHEAVE.x, SHEAVE.y) - drum
		# Square to the rope, on its upper side.
		var off := Vector3(0.0, -way.z, way.y).normalized()
		batch.rod(LiftKit.rope(), 0.022, Vector3(at, 0.0, 0.0) + drum + off * (LiftWinder.RADIUS - 0.08), Vector3(at, SHEAVE.x, SHEAVE.y) + off * 0.68)
	batch.build(parent, "Strings", false)


## A little shrine to whatever keeps lifts up, on a stone between the first
## two machines, with a rope of lift cable and white paper on it.
func _build_shrine() -> void:
	var root := Node3D.new()
	root.name = "Shrine"
	root.position = Vector3(-4.25, FLOOR, -22.4)
	add_child(root)
	var batch := MeshBatch.new()
	var red := MegablockKit.flat(Color(0.62, 0.1, 0.05), 0.55)
	var wood := BoozerKit.wood(Color(0.5, 0.4, 0.32), 0.7)
	var stone := FurnitureKit.cast_concrete()
	batch.bevel_box(stone, Vector3(2.2, 0.3, 1.9), _at(0.0, 0.15, 0.0), 0.04)
	batch.bevel_box(stone, Vector3(1.3, 0.5, 0.9), _at(0.0, 0.55, -0.35), 0.03)
	# The house: a box with doors and a sweeping roof.
	batch.box_at(wood, Vector3(0.9, 0.72, 0.6), Vector3(0.0, 1.16, -0.38))
	batch.box_at(LiftKit.void_black(), Vector3(0.44, 0.5, 0.01), Vector3(0.0, 1.14, -0.074), false)
	batch.cylinder(MegablockKit.flat(Color(0.8, 0.8, 0.76), 0.08, 0.9), 0.13, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 1.16, -0.07)), true, false, 22)
	for s: float in [-1.0, 1.0]:
		batch.box(wood, Vector3(0.24, 0.52, 0.02), Transform3D(Basis(Vector3.UP, s * 1.0), Vector3(s * 0.3, 1.14, 0.02)), false)
		batch.box(red, Vector3(1.36, 0.06, 0.62), Transform3D(Basis(Vector3.RIGHT, s * 0.55), Vector3(0.0, 1.68, -0.38 + s * 0.24)), false)
		batch.rod(LiftKit.brass(), 0.02, Vector3(s * 0.6, 1.82, -0.2), Vector3(s * 0.6, 2.04, -0.52), true)
		batch.rod(LiftKit.brass(), 0.02, Vector3(s * 0.6, 1.82, -0.56), Vector3(s * 0.6, 2.04, -0.24), true)
	batch.rod(LiftKit.brass(), 0.05, Vector3(-0.66, 1.83, -0.38), Vector3(0.66, 1.83, -0.38), true)
	# A gate in front of it, just taller than you.
	for s: float in [-1.0, 1.0]:
		batch.cylinder(red, 0.09, 2.5, _at(s * 0.95, 1.25, 1.35), true, true, 14)
		batch.cylinder(LiftKit.dark(), 0.11, 0.3, _at(s * 0.95, 0.15, 1.35), true, false, 14)
	batch.box_at(red, Vector3(2.2, 0.12, 0.1), Vector3(0.0, 2.08, 1.35), false)
	batch.bevel_box(red, Vector3(2.7, 0.15, 0.17), _at(0.0, 2.5, 1.35), 0.02, false)
	batch.bevel_box(LiftKit.dark(), Vector3(2.9, 0.07, 0.24), _at(0.0, 2.61, 1.35), 0.02, false)
	# The rope across it, off a lift that wore it out, and folded paper.
	for i in 12:
		var a := -0.85 + i * 0.142
		var sag := func(x: float) -> float: return 1.9 - 0.16 * cos(x * 1.7)
		batch.rod(LiftKit.rope(), 0.045, Vector3(a, sag.call(a), 1.35), Vector3(a + 0.142, sag.call(a + 0.142), 1.35))
	var paper := FurnitureKit.cloth(Color(0.92, 0.9, 0.84))
	for i in 4:
		for k in 3:
			batch.box(paper, Vector3(0.07, 0.11, 0.004), Transform3D(Basis(Vector3.BACK, 0.35 if k % 2 == 0 else -0.35), Vector3(-0.6 + i * 0.4 + 0.025 * (k % 2), 1.67 - k * 0.1, 1.36)), false)
	# What people have left: cups, coins, a floor button, two oranges.
	for i in 5:
		batch.cylinder(MegablockKit.flat([Color(0.85, 0.84, 0.78), Color(0.35, 0.5, 0.42)][i % 2], 0.25), 0.035, 0.055, _at(-0.46 + i * 0.13, 0.83, 0.02), true, false, 10)
	for i in 2:
		batch.cylinder(MegablockKit.flat(Color(0.85, 0.42, 0.08), 0.6), 0.045, 0.06, _at(0.32 + i * 0.1, 0.83, 0.0), true, false, 10)
	for i in 3:
		batch.rod(MegablockKit.flat(Color(0.3, 0.42, 0.2)), 0.006, Vector3(-0.02 + i * 0.015, 0.83, 0.05), Vector3(-0.03 + i * 0.03, 1.0, 0.06))
	batch.build(root, "House")
	LiftKit.lettering(root, "昇", Vector3(0.0, 2.29, 1.44), 0.0, 0.26, LiftKit.BRASS, false, true)
	for s: float in [-1.0, 1.0]:
		BoozerKit.lantern(root, Vector3(s * 0.72, 2.06, 1.32), 0.34, BoozerKit.LANTERN, "")
	_lamp(root.position + Vector3(0.0, 1.7, 1.5), Color(1.0, 0.5, 0.2), 2.0, 5.5)


# --- The side rooms ---------------------------------------------------------------------------------------

func _side_room(rect: Rect2, door: Vector2, door_high: float, on_left: bool, label: String) -> void:
	var mid := rect.get_center()
	var concrete := MegablockKit.concrete()
	var top := FLOOR + ROOM_HIGH
	var batch := MeshBatch.new()
	batch.box_at(MegablockKit.concrete_floor(), Vector3(rect.size.x + 0.8, 0.4, rect.size.y + 0.4), Vector3(mid.x, FLOOR - 0.2, mid.y))
	batch.box_at(concrete, Vector3(rect.size.x + 0.4, 0.3, rect.size.y + 0.4), Vector3(mid.x, top + 0.15, mid.y))
	wall(batch, concrete, _face(Vector3(rect.position.x, 0.0, rect.position.y), 0.0), rect.size.x, FLOOR, top)
	wall(batch, concrete, _face(Vector3(rect.end.x, 0.0, rect.end.y), 180.0), rect.size.x, FLOOR, top)
	if on_left:
		wall(batch, concrete, _face(Vector3(rect.position.x, 0.0, rect.end.y), 90.0), rect.size.y, FLOOR, top)
	else:
		wall(batch, concrete, _face(Vector3(rect.end.x, 0.0, rect.position.y), -90.0), rect.size.y, FLOOR, top)
	batch.build(self, label, false)
	# A frame round the doorway, both sides of the wall.
	var x := (-HALL_HALF if on_left else HALL_HALF) + (-WALL / 2.0 if on_left else WALL / 2.0)
	var trim := MeshBatch.new()
	for z: float in [door.x, door.y]:
		trim.bevel_box(LiftKit.green(), Vector3(WALL + 0.16, door_high, 0.14), _at(x, FLOOR + door_high / 2.0, z), 0.02, false)
	trim.bevel_box(LiftKit.green(), Vector3(WALL + 0.16, 0.16, door.y - door.x + 0.14), _at(x, FLOOR + door_high, (door.x + door.y) / 2.0), 0.02, false)
	trim.build(self, label + "Door", false)


## Switchgear along the back, a transformer in a cage, and the board.
func _build_substation() -> void:
	_side_room(SUBSTATION, SUB_DOOR, 2.5, true, "Substation")
	LiftKit.plate(self, Vector3(-HALL_HALF + 0.01, FLOOR + 3.0, (SUB_DOOR.x + SUB_DOOR.y) / 2.0), 90.0, "変電室", "SUBSTATION", 1.3, LiftKit.VERMILION, LiftKit.CREAM)
	var left := SUBSTATION.position.x
	var far := SUBSTATION.position.y
	var dark := LiftKit.dark()
	var grey := FurnitureKit.paint(Color(0.38, 0.42, 0.42))
	# The feeders: three tall cubicles on the far wall, a lever to each.
	var gear := MeshBatch.new()
	for i in 4:
		var x := -23.6 + i * 1.5
		gear.bevel_box(grey, Vector3(1.4, 2.6, 0.8), _at(x, FLOOR + 1.3, far + 0.42), 0.03)
		gear.bevel_box(dark, Vector3(1.1, 0.7, 0.04), _at(x, FLOOR + 0.55, far + 0.83), 0.01, false)
		for k in 5:
			gear.box(grey, Vector3(0.9, 0.05, 0.03), Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(x, FLOOR + 0.32 + k * 0.12, far + 0.86)), false)
		var dial := LiftKit.bulb(Color(1.0, 0.78, 0.45), false, 0.6)
		_bulbs.append(dial)
		var needle := LiftKit.gauge(self, gear, _at(x - 0.28, FLOOR + 2.15, far + 0.83), 0.19, dial)
		_needles.append([needle, [0.2, -0.5, 0.7, 1.4][i], 2.2])
		needle.rotation.z = 2.2
		var lamp := LiftKit.bulb([LiftKit.JADE, LiftKit.JADE, LiftKit.JADE, LiftKit.RED][i], false, 3.0)
		_bulbs.append(lamp)
		gear.cylinder(lamp, 0.055, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x + 0.3, FLOOR + 2.25, far + 0.84)), true, false, 14)
		gear.box_at(LiftKit.vermilion(), Vector3(0.2, 0.5, 0.05), Vector3(x + 0.3, FLOOR + 1.45, far + 0.84), false)
		gear.rod(FurnitureKit.bright_metal(), 0.022, Vector3(x + 0.3, FLOOR + 1.4, far + 0.86), Vector3(x + 0.3, FLOOR + 1.6, far + 1.06), true)
		LiftKit.caption(self, ["GYM, FL. 2", "DAGBORE SIGN", "HEATING 1-4", "LIFTS"][i], Vector3(x, FLOOR + 1.82, far + 0.835), 0.0, 0.085, LiftKit.CREAM if i < 3 else LiftKit.BRASS)
	gear.build(self, "Feeders", false)
	# The transformer: finned, humming if it's anything, behind mesh.
	var core := MeshBatch.new()
	var at := Vector3(left + 2.4, FLOOR, -14.6)
	core.bevel_box(FurnitureKit.cast_concrete(), Vector3(2.8, 0.24, 2.6), _at(at.x, FLOOR + 0.12, at.z), 0.03)
	core.bevel_box(grey, Vector3(1.7, 1.7, 1.3), _at(at.x, FLOOR + 1.1, at.z), 0.05)
	for s: float in [-1.0, 1.0]:
		for i in 10:
			core.box_at(grey, Vector3(0.05, 1.4, 0.3), Vector3(at.x - 0.75 + i * 0.166, FLOOR + 1.1, at.z + s * 0.8), false)
	for i in 3:
		var foot := Vector3(at.x - 0.5 + i * 0.5, FLOOR + 1.95, at.z)
		for k in 5:
			core.cylinder(MegablockKit.flat(Color(0.36, 0.16, 0.09), 0.2), 0.1 if k % 2 == 0 else 0.065, 0.09, _at(foot.x, foot.y + 0.05 + k * 0.09, foot.z), true, false, 14)
		core.cylinder(LiftKit.brass(), 0.03, 0.16, _at(foot.x, foot.y + 0.55, foot.z), true, false, 10)
		core.rod(dark, 0.025, foot + Vector3(0.0, 0.6, 0.0), Vector3(foot.x, FLOOR + 3.7, foot.z - 0.2))
		core.rod(dark, 0.025, Vector3(foot.x, FLOOR + 3.7, foot.z - 0.2), Vector3(-22.0 + i * 1.5, FLOOR + 3.7, far + 0.5))
	core.build(self, "Transformer", false)
	var cage := MeshBatch.new()
	SewerKit.rail(self, cage, Vector3(at.x + 1.7, FLOOR, at.z - 1.6), Vector3(at.x + 1.7, FLOOR, at.z + 1.6))
	SewerKit.rail(self, cage, Vector3(left, FLOOR, at.z - 1.6), Vector3(at.x + 1.7, FLOOR, at.z - 1.6))
	cage.quad(MegablockKit.railing_mesh(), Vector2(3.2, 2.2), _face(Vector3(at.x + 1.72, FLOOR + 1.1, at.z), 90.0), Color.WHITE, true)
	cage.build(self, "Cage", false)
	LiftKit.plate(self, Vector3(at.x + 1.76, FLOOR + 1.5, at.z + 0.7), 90.0, "危険高圧", "DANGER. HIGH VOLTAGE", 0.9, Color(0.78, 0.6, 0.14))
	# The fuse board, on the wall by the door, its door hanging.
	var board := MeshBatch.new()
	var on := _face(Vector3(-HALL_HALF - WALL, FLOOR + 1.5, -19.6), -90.0)
	board.bevel_box(dark, Vector3(1.7, 1.3, 0.16), on * _at(0.0, 0.0, 0.08), 0.02)
	board.bevel_box(MegablockKit.flat(Color(0.2, 0.2, 0.21), 0.3), Vector3(1.56, 1.16, 0.03), on * _at(0.0, 0.0, 0.17), 0.01, false)
	for row in 3:
		for i in 7:
			var hole := on * _at(-0.6 + i * 0.2, 0.36 - row * 0.36, 0.2)
			board.box(LiftKit.brass(), Vector3(0.05, 0.26, 0.03), hole, false)
			if row != 1 or i > 3:
				board.cylinder(MegablockKit.flat(Color(0.8, 0.77, 0.68) if (row + i) % 4 != 0 else Color(0.32, 0.2, 0.12), 0.4), 0.034, 0.15, hole * _at(0.0, 0.0, 0.03), true, false, 12)
	board.bevel_box(dark, Vector3(1.6, 1.24, 0.04), on * Transform3D(Basis(Vector3.UP, 1.9), Vector3(0.86, -0.03, 0.18)) * _at(0.8, 0.0, 0.0), 0.012, false)
	board.build(self, "FuseBoard", false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	SewerKit.nest(self, Vector3(-22.6, FLOOR, -12.5), 0.6, rng)
	SewerKit.nest(self, Vector3(-16.4, FLOOR, -21.6), 0.6, rng)
	GrimeKit.model(self, "utility_box_02", Vector3(-15.0, FLOOR, -12.0), -90.0)
	GrimeKit.model(self, "worn_metal_rack", Vector3(-18.6, FLOOR, -11.6), 180.0)
	MegablockKit.decal(self, "scorch", Vector3(-20.0, FLOOR, -20.9), Vector3(2.6, 0.0, 1.8), 10.0)
	MegablockKit.decal(self, "puddle", Vector3(-17.4, FLOOR, -15.6), Vector3(2.0, 0.0, 1.7), 60.0)
	_lamp(Vector3(-17.2, FLOOR + 2.8, -17.6), LiftKit.RED, 3.0, 8.5)
	SewerKit.lamp(self, Vector3(-17.2, FLOOR + 3.1, far), 0.0, LiftKit.RED, 0.0)
	_lamp(Vector3(-22.6, FLOOR + 2.6, -18.6), Color(0.4, 0.58, 0.62), 1.9, 8.5)
	_power_lamp(Vector3(-20.6, FLOOR + 3.4, -17.6), Color(0.9, 0.95, 0.85), 3.6, 11.0)
	GrimeKit.model(self, "mounted_fluorescent_lights", Vector3(-20.6, FLOOR + ROOM_HIGH - 0.12, -17.6), 0.0, 1.0, false)


## Where the ropes come from: reels as tall as you, a lathe, a bench, and
## somebody's still.
func _build_store() -> void:
	_side_room(STORE, STORE_DOOR, 2.7, false, "Store")
	LiftKit.plate(self, Vector3(HALL_HALF - 0.01, FLOOR + 3.2, (STORE_DOOR.x + STORE_DOOR.y) / 2.0), -90.0, "索具庫", "ROPE STORE", 1.3)
	var far := STORE.position.y
	var near := STORE.end.y
	LiftWorksFront.reel(self, Vector3(16.4, FLOOR, -23.4), 0.0, 1.0, 0.6)
	LiftWorksFront.reel(self, Vector3(24.4, FLOOR, -14.6), 25.0, 0.85, 0.0)
	LiftWorksFront.reel(self, Vector3(22.0, FLOOR, -14.3), 80.0, 0.62, 0.7)
	# The good one: on a stand, still in its paint, with its number.
	_full_reel = Node3D.new()
	_full_reel.name = "NewRope"
	_full_reel.position = Vector3(20.0, FLOOR, -23.2)
	add_child(_full_reel)
	LiftWorksFront.reel(_full_reel, Vector3(0.0, 0.3, 0.0), 0.0, 1.15, 0.86, false)
	var stand := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		stand.bevel_box(LiftKit.vermilion(), Vector3(0.16, 1.5, 0.3), _at(20.0 + s * 0.95, FLOOR + 0.75, -23.2), 0.02)
		stand.bevel_box(LiftKit.vermilion(), Vector3(0.2, 0.14, 1.8), _at(20.0 + s * 0.95, FLOOR + 0.07, -23.2), 0.02, false)
	stand.rod(FurnitureKit.bright_metal(), 0.06, Vector3(18.8, FLOOR + 1.45, -23.2), Vector3(21.2, FLOOR + 1.45, -23.2), true)
	stand.add_solid(Vector3(2.0, 2.4, 2.0), _at(20.0, FLOOR + 1.2, -23.2))
	stand.build(self, "ReelStand", false)
	LiftKit.lettering(self, "2号機用", Vector3(20.0, FLOOR + 3.1, far + 0.012), 0.0, 0.34, LiftKit.VERMILION, false, true)
	LiftKit.caption(self, "FOR LIFT 2. DO NOT SELL THIS", Vector3(20.0, FLOOR + 2.8, far + 0.012), 0.0, 0.1, LiftKit.CREAM)
	# The lathe.
	var lathe := MeshBatch.new()
	var at := Vector3(25.3, FLOOR, -20.4)
	lathe.bevel_box(LiftKit.green(), Vector3(0.7, 0.75, 2.8), _at(at.x, FLOOR + 0.375, at.z), 0.04)
	lathe.bevel_box(LiftKit.green(), Vector3(0.66, 0.62, 0.7), _at(at.x, FLOOR + 1.12, at.z - 0.95), 0.05, false)
	lathe.box_at(FurnitureKit.bright_metal(), Vector3(0.3, 0.1, 1.9), Vector3(at.x, FLOOR + 0.82, at.z + 0.3), false)
	var along := Basis(Vector3.RIGHT, PI / 2.0)
	lathe.cylinder(FurnitureKit.bright_metal(), 0.19, 0.18, Transform3D(along, Vector3(at.x, FLOOR + 1.15, at.z - 0.52)), true, false, 20)
	lathe.cylinder(LiftKit.bronze(), 0.09, 0.8, Transform3D(along, Vector3(at.x, FLOOR + 1.15, at.z - 0.05)), true, false, 16)
	lathe.bevel_box(LiftKit.dark(), Vector3(0.36, 0.5, 0.3), _at(at.x, FLOOR + 1.08, at.z + 1.05), 0.03, false)
	lathe.cylinder(LiftKit.brass(), 0.14, 0.03, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(at.x - 0.37, FLOOR + 0.95, at.z + 0.35)), true, false, 18)
	lathe.add_solid(Vector3(0.7, 0.8, 2.8), _at(at.x, FLOOR + 1.1, at.z))
	lathe.build(self, "Lathe", false)
	FurnitureKit.steel_table(self, Vector3(17.6, FLOOR, near - 0.55), 0.0, Vector2(2.4, 0.8), Color(0.42, 0.36, 0.28))
	# Shackles, sockets and a pulley, laid out on it for a job in the diary.
	var bits := MeshBatch.new()
	for i in 6:
		var spot := Vector3(16.7 + i * 0.33, FLOOR + 0.87, near - 0.55 + 0.1 * sin(i * 2.0))
		if i % 2 == 0:
			bits.cylinder(LiftKit.dark(), 0.07, 0.05, _at(spot.x, spot.y, spot.z), true, false, 12)
		else:
			bits.bevel_box(LiftKit.brass(), Vector3(0.08, 0.06, 0.18), _at(spot.x, spot.y, spot.z), 0.015, false)
	bits.build(self, "Bits", false)
	FurnitureKit.wall_shelf(self, Vector3(17.6, FLOOR + 1.7, near), 180.0, 2.2, true, 12)
	for i in 5:
		var hang := MeshBatch.new()
		var spot := Vector3(STORE.end.x - 0.08, FLOOR + 2.4, -16.0 - i * 0.55)
		hang.rod(LiftKit.dark(), 0.015, spot + Vector3(0.06, 0.32, 0.0), spot + Vector3(-0.08, 0.32, 0.0), true)
		for k in 18:
			var a := TAU * k / 18.0
			var b := TAU * (k + 1) / 18.0
			hang.rod(LiftKit.rope() if i % 2 == 0 else FurnitureKit.cloth(Color(0.5, 0.42, 0.26)), 0.02, spot + Vector3(-0.03, sin(a) * 0.3, cos(a) * 0.17), spot + Vector3(-0.03, sin(b) * 0.3, cos(b) * 0.17))
		hang.build(self, "Coil%d" % i, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 34
	SewerKit.nest(self, Vector3(23.2, FLOOR, -23.6), 0.7, rng)
	GrimeKit.model(self, "steel_frame_shelves_01", Vector3(15.0, FLOOR, -15.6), 90.0)
	MegablockKit.decal(self, "oil", Vector3(24.0, FLOOR, -19.6), Vector3(2.2, 0.0, 1.8), 15.0)
	MegablockKit.decal(self, "dirt", Vector3(19.0, FLOOR, -18.4), Vector3(4.0, 0.0, 3.4), 45.0)
	_lamp(Vector3(17.8, FLOOR + 2.6, -20.6), Color(1.0, 0.62, 0.3), 2.8, 9.0)
	SewerKit.lamp(self, Vector3(18.0, FLOOR + 2.5, far), 0.0, SewerKit.SODIUM, 0.0)
	_lamp(Vector3(23.6, FLOOR + 2.6, -16.4), Color(0.42, 0.56, 0.6), 1.7, 8.5)
	_power_lamp(Vector3(20.4, FLOOR + 3.4, -18.6), Color(1.0, 0.85, 0.6), 3.6, 11.0)
	GrimeKit.model(self, "hanging_industrial_lamp", Vector3(20.4, FLOOR + 3.3, -18.6), 0.0, 1.2, false)


# --- Lights -----------------------------------------------------------------------------------------------

func _omni(pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = pos
	add_child(light)
	return light


## A light that's on whatever's been mended.
func _lamp(pos: Vector3, color: Color, energy: float, reach: float) -> void:
	_makeshift.append([_omni(pos, color, energy, reach), energy])


## One that wants the power back.
func _power_lamp(pos: Vector3, color: Color, energy: float, reach: float) -> void:
	_powered.append([_omni(pos, color, 0.0, reach), energy])


## The web's renderer lights any one mesh with eight lamps at most, so each
## room's are kept to it. Everything that moves is on other layers, lit by all.
func _part_the_lights() -> void:
	var room_of := func(at: Vector3) -> int:
		if absf(at.x) > HALL_HALF:
			return ROOM_LAYER
		return DESK_LAYER if at.z > HALL_NEAR + WALL / 2.0 and at.y > 0.0 and absf(at.x) < DESK_ROOM.x + 0.5 else 1
	for child: Node in get_children():
		if child is OmniLight3D:
			var mine: int = room_of.call((child as OmniLight3D).position)
			for layer: int in [1, ROOM_LAYER, DESK_LAYER]:
				if layer != mine and layer != 1:
					(child as OmniLight3D).light_cull_mask &= ~layer
		elif child is MeshInstance3D:
			var middle := ((child as MeshInstance3D).transform * (child as MeshInstance3D).get_aabb()).get_center()
			(child as MeshInstance3D).layers = room_of.call(middle)


## Switches the mains on: lamps, dials and all. `slowly` with a show.
func _set_power(on: bool, slowly := false) -> void:
	if slowly:
		LiftKit.sound(self, "power_up", Vector3(-20.0, FLOOR + 1.5, -20.0), 8.0, 90.0)
	for i in _powered.size():
		var light: OmniLight3D = _powered[i][0]
		var energy: float = _powered[i][1] if on else 0.0
		if slowly:
			var tween := create_tween()
			tween.tween_interval(1.4 + i * 0.32)
			for flick: float in [0.8, 0.1, 1.0]:
				tween.tween_property(light, "light_energy", energy * flick, 0.09)
		else:
			light.light_energy = energy
	for pair: Array in _makeshift:
		var light: OmniLight3D = pair[0]
		var keep := 0.45 if on and light.light_color.b > light.light_color.r else 1.0
		light.light_energy = float(pair[1]) * keep
	for i in _bulbs.size():
		if slowly:
			get_tree().create_timer(1.6 + (i % 12) * 0.13).timeout.connect(LiftKit.light_bulb.bind(_bulbs[i], on))
		else:
			LiftKit.light_bulb(_bulbs[i], on)
	for spec: Array in _needles:
		var to: float = spec[1] if on else spec[2]
		if slowly:
			create_tween().tween_property(spec[0], "rotation:z", to, 1.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT).set_delay(1.8)
		else:
			(spec[0] as Node3D).rotation.z = to
	if on and _hum == null:
		_hum = LiftKit.sound(self, "hum_loop", Vector3(-3.0, 1.0, -6.0), -14.0, 26.0, true)


# --- Things to do ---------------------------------------------------------------------------------------------

func _spot(id: String, verb: String, label: String, at: Vector3, size: Vector3, marker: Vector3, use: Callable) -> DagboreSpot:
	var spot := DagboreSpot.new()
	spot.name = "Spot" + id.to_pascal_case()
	spot.verb = verb
	spot.label = label
	spot.position = at
	spot.size = size
	spot.marker = marker
	spot.use = use
	add_child(spot)
	spots[id] = spot
	return spot


func _add_spots() -> void:
	_spot("gate", "Open", "Machine hall gate", Vector3((GATE.x + GATE.y) / 2.0, 0.0, -DESK_ROOM.z + 0.5), Vector3(1.8, 2.2, 1.2), Vector3(0.5, 1.25, -0.6), _use_gate)
	_spot("fuses", "Mend", "Fuse board", Vector3(-15.4, FLOOR, -19.6), Vector3(1.6, 2.2, 1.9), Vector3(0.8, 1.6, 0.0), _use_fuses)
	_spot("feeders", "Switch", "Feeder switches", Vector3(-21.4, FLOOR, -21.2), Vector3(5.6, 2.2, 1.8), Vector3(0.0, 1.7, -0.9), _use_feeders)
	_spot("relays", "Mend", "Lift 2's relays", Vector3(-5.7, 0.0, -2.52), Vector3(1.6, 2.2, 1.3), Vector3(-0.8, 1.5, 0.0), _use_relays)
	_spot("gear", "Look at", "Lift 2's gearbox", Vector3(WINDERS[1] + 2.9, FLOOR, WINDER_Z), Vector3(1.1, 2.4, 2.2), Vector3(-0.6, LiftWinder.AXLE, 0.0), _use_gear)
	_spot("salvage", "Look at", "Lift 1's gearbox", Vector3(WINDERS[0] + 2.9, FLOOR, WINDER_Z), Vector3(1.1, 2.4, 2.2), Vector3(-0.6, LiftWinder.AXLE, 0.0), _use_salvage)
	_spot("reel", "Sling", "Reel of lift rope", Vector3(20.0, FLOOR, -21.6), Vector3(2.4, 2.4, 1.6), Vector3(0.0, 1.5, -0.7), _use_reel)
	_spot("haul", "Haul on", "Lift 2's rope", Vector3(WINDERS[1], FLOOR, WINDER_Z + 2.4), Vector3(2.4, 2.4, 1.6), Vector3(0.0, 1.6, -0.9), _use_haul)
	_spot("lever", "Work", "Lift 2 lever", Vector3(-1.32, 0.0, -6.0), Vector3(1.5, 2.2, 1.2), Vector3(0.0, 1.25, -0.9), _use_lever)


## Takes `needs` off the player if they've all of it. Otherwise says what's short.
func _hand_over(player: Node, needs: Dictionary, what: String) -> bool:
	var short: Array[String] = []
	var inventory: Inventory = player.inventory
	for id: String in needs:
		var missing: int = int(needs[id]) - inventory.count(id)
		if missing > 0:
			short.append("%d x %s" % [missing, (Items.DEFS[id]["name"] as String).to_lower()])
	if not short.is_empty():
		player.message.emit("%s still wants %s. Arata Denki sells them" % [what, " and ".join(short)])
		return false
	for id: String in needs:
		inventory.remove(id, needs[id])
	return true


func _done(flag: String) -> void:
	DialogueState.set_flag("lift_" + flag)
	_show_progress()
	changed.emit()


## Turns the player to face what they're working on.
func _face_player(player: Node3D, at: Vector3) -> void:
	var towards := to_global(at) - player.global_position
	towards.y = 0.0
	(player.get_node("Model") as CharacterModel).snap_facing(towards.normalized())


func _use_gate(player: Node) -> void:
	if has("gate"):
		return
	if DialogueState.has_flag("permit_lift_works"):
		player.message.emit("The permit goes in the slot, and the key turns twice. In that order. It checked")
		_open_gate()
		return
	DialogueState.set_flag("lift_permit_wanted")
	ChoiceMenu.open_for(player, {
		"kicker": "Machine hall",
		"title": "Locked gate",
		"status": "Permit holders only",
		"options": [["look", "Read the notice", true], ["pick", "Pick the lock", player.inventory.count("lockpick") > 0], ["leave", "Leave it", true]],
		"on_choose": func(id: String) -> Variant:
			match id:
				"look":
					return "ENTRY BY PERMIT. Apply to the Residents' Association, in person, in triplicate, in office hours. There's a slot for the permit and a hole for a key. The hole looks friendlier."
				"pick":
					LockPick.open_for.call_deferred(player, "Machine hall gate", 2, _open_gate)
			return null,
	})


func _open_gate() -> void:
	LiftKit.sound(self, "gate", _gate_leaf.position + Vector3(0.8, 1.2, 0.0), 2.0)
	_gate_shape.set_deferred("disabled", true)
	create_tween().tween_property(_gate_leaf, "rotation:y", 1.75, 1.1).set_trans(Tween.TRANS_SINE)
	_done("gate")


func _use_fuses(player: Node) -> void:
	if has("fuses"):
		player.message.emit("Nice and white, all of them. The feeders are the big grey cubicles")
		return
	if not _hand_over(player, NEEDS_FUSES, "The board"):
		return
	_face_player(player as Node3D, Vector3(-HALL_HALF, 0.0, -19.6))
	for i in 3:
		get_tree().create_timer(i * 0.28).timeout.connect(func() -> void: LiftKit.sound(self, "relay_%d" % (i % 3 + 1), Vector3(-14.8, FLOOR + 1.5, -19.6), 4.0))
	player.message.emit("Four fuses, pushed home. Now it only needs something to come down the wire")
	_done("fuses")


## There isn't a spare feeder. It has to be somebody's.
func _use_feeders(player: Node) -> void:
	if has("power"):
		player.message.emit("The lifts' feeder is live, and it's warm to the touch. Leave it alone")
		return
	if not has("fuses"):
		player.message.emit("You throw the lift feeder over. Nothing. There's a gap in the fuse board where four of them should be")
		LiftKit.sound(self, "contactor", Vector3(-19.1, FLOOR + 1.5, -22.4))
		return
	ChoiceMenu.open_for(player, {
		"kicker": "Substation",
		"title": "Whose power?",
		"status": "The lifts need a whole feeder. All three are in use",
		"options": [["gym", "The Kings' gym, Floor 2", true], ["sign", "Dagbore's sign", true], ["heat", "Heating, Floors 1 to 4", true], ["leave", "Think about it", true]],
		"on_choose": func(id: String) -> Variant:
			if FEEDERS.has(id):
				_switch_feeder(player, id)
			return null,
	})


func _switch_feeder(player: Node, id: String) -> void:
	var feeder: Array = FEEDERS[id]
	DialogueState.set_flag(feeder[0])
	var relations: Relations = player.get("relations")
	for faction: String in feeder[2]:
		relations.change(faction, feeder[2][faction])
	_set_power(true, true)
	player.call("shake", 0.5)
	_done("power")
	await get_tree().create_timer(3.2).timeout
	if is_instance_valid(player):
		player.message.emit(feeder[1])


func _use_relays(player: Node) -> void:
	if has("relays"):
		player.message.emit("Six green lamps, all the way up. It's thinking about lifts")
		return
	if not has("power"):
		player.message.emit("Half of it's dead and the rest is missing. No sense starting till there's power on it")
		return
	if not has("parts"):
		if not _hand_over(player, NEEDS_RELAYS, "The rack"):
			return
		LiftKit.sound(self, "relay_2", Vector3(-6.6, 1.4, -2.5), 4.0)
		_done("parts")
	RelayBoard.open_for(player, func() -> void:
		LiftKit.sound(self, "contactor", Vector3(-6.6, 1.4, -2.5), 4.0)
		player.message.emit("Every relay on the rack drops in, one after another, like applause")
		_done("relays"))


func _use_gear(player: Node) -> void:
	if has("geared"):
		player.message.emit("New bronze on an old shaft. It'll outlast both of you")
		return
	if player.inventory.count(GEAR) == 0:
		DialogueState.set_flag("lift_gear_wanted")
		player.message.emit("The big bronze wheel's gone out of it. Foundry 9 could cast one, or there's its twin in Lift 1's gearbox")
		changed.emit()
		return
	if not has("relays"):
		player.message.emit("One thing at a time. Get the relays talking first, or there's nothing to tell it when to stop")
		return
	player.inventory.remove(GEAR, 1)
	_face_player(player as Node3D, Vector3(WINDERS[1], 0.0, WINDER_Z))
	LiftKit.sound(self, "gear_home", Vector3(WINDERS[1] + 2.2, FLOOR + 2.0, WINDER_Z), 5.0, 50.0)
	player.call("shake", 0.6)
	player.message.emit("It drops onto the shaft, thinks about it, and seats with a note you feel in your teeth")
	_done("geared")


## Lift 1's wheel would do. It'd never run again, but it wasn't going to.
func _use_salvage(player: Node) -> void:
	if has("salvaged"):
		player.message.emit("An empty case, and a clean ring in the grease where the wheel was")
		return
	var needed: bool = not has("geared") and player.inventory.count(GEAR) == 0
	ChoiceMenu.open_for(player, {
		"kicker": "Lift 1",
		"title": "Seized gearbox",
		"status": "The bronze wheel's worn, but whole",
		"options": [["look", "Look closer", true], ["take", "Lever the wheel out", needed and has("power")], ["leave", "Leave it be", true]],
		"on_choose": func(id: String) -> Variant:
			match id:
				"look":
					return "Same maker, same size as the one Lift 2 lost. Take it, and nobody's ever going to mend Lift 1. Somebody's written on the case in chalk: SORRY OLD GIRL." if needed else "Same maker, same size as Lift 2's. You don't need it now. Leave the old girl her teeth."
				"take":
					_take_wheel(player)
			return null,
	})


func _take_wheel(player: Node) -> void:
	if player.inventory.add(GEAR, 1) == 0:
		player.message.emit("You've no room for something that size")
		return
	LiftKit.sound(self, "ratchet", Vector3(WINDERS[0] + 2.2, FLOOR + 2.0, WINDER_Z), 4.0)
	winders[0].set_gear(false)
	player.message.emit("It comes off the shaft with a groan. Lift 1 isn't going anywhere now, in either direction")
	_done("salvaged")


func _use_reel(player: Node) -> void:
	if has("slung"):
		return
	if not has("geared"):
		player.message.emit("Ninety metres of new rope, painted for Lift 2. It can wait till there's a machine to put it on")
		return
	LiftKit.sound(self, "ratchet", Vector3(20.0, FLOOR + 1.5, -23.0), 3.0)
	player.message.emit("You hook it to the crane and send it down the hall. It swings over Lift 2's drum")
	_done("slung")


func _use_haul(player: Node) -> void:
	if has("roped"):
		player.message.emit("Tight as a drum, on a drum")
		return
	if not has("slung"):
		player.message.emit("The drum's bare. There's a reel marked for it in the rope store" if has("geared") else "A bare drum, and nothing in the gearbox to hold it. Wheel first, then rope")
		return
	if _busy:
		return
	_busy = true
	player.input_locked = true
	_face_player(player as Node3D, Vector3(WINDERS[1], 0.0, WINDER_Z))
	LiftKit.sound(self, "ratchet", Vector3(WINDERS[1], FLOOR + 2.0, WINDER_Z), 4.0)
	winders[1].set_rope(true)
	var pulls := int(state.get("hauls", 0)) + 1
	state["hauls"] = pulls
	var tween := create_tween()
	tween.tween_method(func(_t: float) -> void: winders[1].spin(-0.02), 0.0, 1.0, 1.4)
	await tween.finished
	if not (player.stats as SurvivalStats).dead:
		player.input_locked = false
	_busy = false
	if pulls < HAULS:
		player.message.emit("Up over the wheel and down the shaft. Again" if pulls == 1 else "You feel it take the weight of the car. Once more")
		return
	LiftKit.sound(self, "brake", Vector3(WINDERS[1], FLOOR + 1.0, HALL_FAR), 5.0, 60.0)
	player.call("shake", 0.8)
	player.message.emit("The counterweight drops a hand's width and the car comes up level. It's hanging")
	_done("roped")


func _use_lever(player: Node) -> void:
	if has("running"):
		player.message.emit("It's running itself. Leave it be, and it might keep doing that")
		return
	if next_job() != "test":
		player.message.emit("It moves, but nothing's listening on the other end" if has("power") else "Dead as the rest of the desk")
		return
	driven = true
	winders[1].set_brake(false)
	LevellingGame.open_for(player, self, func(done: bool) -> void:
		driven = false
		winders[1].set_brake(true)
		_quiet_motor()
		if not done:
			lift_at = 0.0
			place_lift()
			return
		LiftKit.sound(self, "bell", Vector3(0.0, 2.0, -7.0), 4.0)
		player.message.emit("The board goes green from one end to the other")
		_done("running"))


## Everything as the flags have it, at once and in silence.
func _put_back() -> void:
	if has("gate"):
		_gate_leaf.rotation.y = 1.75
		_gate_shape.disabled = true
	_set_power(has("power"))
	if has("salvaged"):
		winders[0].set_gear(false)
	_show_progress()


func _show_progress() -> void:
	var two := winders[1]
	two.set_gear(has("geared"))
	two.set_rope(has("roped") or int(state.get("hauls", 0)) > 0)
	two.set_ready(has("running"))
	_ropes.visible = has("roped") or int(state.get("hauls", 0)) > 0
	_sling.visible = has("slung") and not has("roped")
	_full_reel.visible = not has("slung")
	for lamp in _rack_lamps:
		LiftKit.light_bulb(lamp, has("relays"))
	# Done with, and in the way of what's behind them.
	for spec: Array in [["gate", "gate"], ["reel", "slung"]]:
		if has(spec[1]):
			for shape in (spots[spec[0]] as Node).get_children():
				(shape as CollisionShape3D).set_deferred("disabled", true)
	place_lift()


## Puts the car, its weight and the board's lamp where `lift_at` says.
func place_lift() -> void:
	var back := HALL_FAR - WALL - 1.6
	if has("roped"):
		_car.position = Vector3(WINDERS[1], LEVEL + lift_at * PER_FLOOR, back)
		_car.rotation = Vector3.ZERO
		_weight.position = Vector3(WINDERS[1], 1.2 - lift_at * PER_FLOOR, HALL_FAR - WALL - SHAFT_DEEP + 0.3)
	else:
		_car.position = Vector3(WINDERS[1], STUCK.x, back)
		_car.rotation = Vector3(0.0, 0.0, STUCK.y)
		_weight.position = Vector3(WINDERS[1], -5.0, HALL_FAR - WALL - SHAFT_DEEP + 0.3)
	_here_lamp.position = _board_at(lift_at if has("roped") else 6.0, 1) + Vector3(0.0, 0.0, 0.006)


## Moves Lift 2 by so many floors, with everything that goes round.
func drive(by: float) -> void:
	lift_at += by
	winders[1].spin(by * PER_FLOOR / LiftWinder.RADIUS)
	(get_node("Sheave2") as Node3D).rotate_object_local(Vector3.BACK, by * PER_FLOOR / 0.72)
	place_lift()
	if _motor == null:
		_motor = LiftKit.sound(self, "winder_loop", Vector3(WINDERS[1], FLOOR + 1.6, WINDER_Z), -40.0, 45.0, true)
	var speed := clampf(absf(by) / maxf(get_process_delta_time(), 0.001) / 0.7, 0.0, 1.0)
	_motor.volume_db = lerpf(_motor.volume_db, lerpf(-24.0, 0.0, speed), 0.2)
	_motor.pitch_scale = lerpf(0.6, 1.05, speed)


func _quiet_motor() -> void:
	if _motor:
		_motor.queue_free()
		_motor = null


func _process(delta: float) -> void:
	_blink += delta
	if has("relays") and int(_blink * 5.0) != int((_blink - delta) * 5.0):
		# The rack's thinking: now one row's lamp, now another.
		LiftKit.light_bulb(_rack_lamps.pick_random(), randf() > 0.3)
	if _here_lamp and not has("roped"):
		_here_lamp.visible = fmod(_blink, 1.4) < 0.9
	else:
		_here_lamp.visible = true
	if not has("running") or driven:
		return
	# Back in service: up and down between the floors it can reach.
	if _waiting > 0.0:
		_waiting -= delta
		if _waiting <= 0.0:
			_going_to = float([0, 1, 2].filter(func(stop: int) -> bool: return absf(stop - lift_at) > 0.5).pick_random())
			winders[1].set_brake(false)
			LiftKit.sound(self, "brake", Vector3(0.0, FLOOR + 2.0, WINDER_Z), -8.0)
		return
	var left := _going_to - lift_at
	var step := clampf(left, -1.0, 1.0) * minf(1.0, absf(left) * 1.4 + 0.06) * 0.42 * delta
	drive(step)
	if absf(left) < 0.004:
		lift_at = _going_to
		_waiting = randf_range(5.0, 11.0)
		winders[1].set_brake(true)
		_quiet_motor()
		LiftKit.sound(self, "bell", Vector3(0.0, 2.0, HALL_FAR), -10.0, 40.0)


# --- Who's here -----------------------------------------------------------------------------------------------

func _add_keeper() -> void:
	keeper = Npc.new()
	keeper.name = "Yone"
	keeper.npc_id = "lift_yone"
	keeper.display_name = "Yone Kuramoto"
	keeper.role = "Lift attendant"
	keeper.dialogue_id = "lift_attendant"
	keeper.anchored = true
	keeper.idle = "Idle_Hands_Behind"
	keeper.voice = {"pitch": 196.0, "vowels": "aie", "rasp": 0.25, "rate": 0.95}
	keeper.look = keeper_look()
	keeper.position = KEEPER_AT
	add_child(keeper)
	keeper.face(to_global(WAY_IN + Vector3.UP * 1.5))


## Yone in uniform. She's in the car too, once it runs (LiftRide).
static func keeper_look() -> Dictionary:
	return {
		"outfit": ["toigo_male_suit_3", "shoes03", "toigo_gloves_short"],
		"top": Color(0.36, 0.46, 0.78), "wraps": Color(3.0, 3.0, 2.9), "hair": Color(2.3, 2.3, 2.4),
		"height": 0.88, "build": 0.84,
		"face": NpcCast.face_for({"seed": 48, "race": "asian", "age": 0.86}),
		"gear": [["cap", Color(0.1, 0.17, 0.32)]],
	}


func _add_stashes() -> void:
	_stash("lockers", "attendants' lockers", "Four of them. Inside: a pressed collar, a tin of boiled sweets fused into one, and what people put by for a shift that never came.", Vector3(-4.2, 0.0, -0.75), {"imperial_kin": 9, "barley_tea": 1, "fuse_pack": 1})
	_stash("electrician", "electrician's crate", "ARATA & SON is stencilled on the lid, in an older hand than Jiro's. It's been here since the last time anybody was paid to come.", Vector3(-24.9, FLOOR, -20.2), {"copper_coil": 1, "batteries": 1, "imperial_kin": 16}, true, 1)
	GrimeKit.model(self, "old_military_crate", Vector3(-24.9, FLOOR, -20.2), 90.0)
	_stash("rigger", "rigger's chest", "Grease, sawdust and good tools, all wrapped in a towel from the bathhouse on 12.", Vector3(22.0, FLOOR, -17.2), {"scaffold_pole": 1, "bandage_roll": 2, "lockpick": 1, "imperial_kin": 18})
	GrimeKit.model(self, "metal_tool_chest", Vector3(22.0, FLOOR, -17.2), 200.0)


func _stash(id: String, label: String, words: String, at: Vector3, contents: Dictionary, locked := false, level := 1) -> void:
	var stash := Stash.new()
	stash.name = "Stash" + id.to_pascal_case()
	stash.label = label
	stash.description = words
	stash.contents = contents
	stash.locked = locked
	stash.lock_level = level
	stash.position = at
	add_child(stash)
	_stashes[id] = stash
	var saved: Dictionary = (state.get("stashes", {}) as Dictionary).get(id, {})
	if not saved.is_empty():
		stash.load_state(saved.duplicate(true))


func _add_notices() -> void:
	_notice("Look at the shrine", "A mirror, two oranges, and a brass floor button marked 48, polished by thumbs. There are forty-eight floors, counting the ground, so the top one's 47. Nobody's ever had to explain that to a lift.", Vector3(-4.25, FLOOR, -19.9), Vector3(2.0, 2.2, 1.6))
	_notice("Look down the shaft", "Lift 1's car, about two metres down and not quite straight. The lamp's out. There's a hat on the floor of it. Nobody was hurt. Nobody went back for the hat, either.", Vector3(WINDERS[0], FLOOR, HALL_FAR + 0.8), Vector3(3.0, 2.2, 1.4))
	_notice("Look down the shaft", "No car, no ropes, no bottom. One counterweight on its own chains, turning very slowly, as if something had just let go of it. You drop a washer. You're still listening.", Vector3(WINDERS[2], FLOOR, HALL_FAR + 0.8), Vector3(3.0, 2.2, 1.4))


## Something to press E on and read.
func _notice(label: String, words: String, pos: Vector3, size: Vector3) -> void:
	var spot := AreaDoor.new()
	spot.name = label.to_pascal_case()
	spot.label = label
	spot.locked_message = words
	spot.position = pos
	spot.size = size
	add_child(spot, true)


## Nobody's swept in here since they let the cleaners go.
func _add_filth() -> void:
	var room := DESK_ROOM
	for spec: Array in [["dirt", 0.6, -2.4, 3.6], ["dirt", -4.4, -4.9, 2.8], ["puddle", 3.4, -3.6, 1.7], ["oil", -5.2, -2.4, 1.5], ["dirt", 4.4, -6.6, 2.4]]:
		MegablockKit.decal(self, spec[0], Vector3(spec[1], 0.002, spec[2]), Vector3(spec[3], 0.0, float(spec[3]) * 0.75), float(spec[1]) * 50.0)
	MegablockKit.litter(self, Vector3(-3.0, 0.0, -3.2), 2.6, 16, 4810)
	MegablockKit.litter(self, Vector3(3.8, 0.0, -6.8), 1.4, 9, 4811)
	for spec: Array in [["leak", 4.4, 2.6, 1.1], ["rust_streak", -2.6, 2.9, 0.7], ["leak", -6.0, 2.7, 0.9]]:
		MegablockKit.wall_decal(self, spec[0], Vector3(spec[1], spec[2], -0.006), Vector2(spec[3], 1.8), 180.0)
	for spec: Array in [["leak", -1.7, 1.2], ["rust_streak", -7.1, 0.7]]:
		MegablockKit.wall_decal(self, spec[0], Vector3(room.x - 0.006, 2.6, spec[1]), Vector2(spec[2], 1.9), -90.0)
	MegablockKit.wall_decal(self, "graffiti_2", Vector3(5.0, 1.75, -0.03), Vector2(1.7, 0.95), 180.0)
	# The hall.
	for spec: Array in [[-10.8, -14.6, 2.6, 18], [6.0, -24.0, 3.4, 22], [11.6, -21.6, 1.8, 14], [-4.4, -28.0, 2.4, 14]]:
		MegablockKit.litter(self, Vector3(spec[0], FLOOR, spec[1]), spec[2], spec[3], 4820 + int(spec[0]))
	MegablockKit.rubbish_pile(self, Vector3(-12.7, FLOOR, -28.6), 1.2, 4830)
	MegablockKit.rubbish_pile(self, Vector3(12.6, FLOOR, -23.4), 0.8, 4831)
	for spec: Array in [[-13.0, -20.4, "leak", 1.6], [-13.0, -25.0, "rust_streak", 1.0]]:
		MegablockKit.wall_decal(self, spec[2], Vector3(-HALL_HALF + 0.006, 2.2, spec[1]), Vector2(spec[3], 3.4), 90.0)
	for spec: Array in [[-13.6, "leak", 1.7], [-24.4, "rust_streak", 1.0], [-28.6, "leak", 1.3]]:
		MegablockKit.wall_decal(self, spec[1], Vector3(HALL_HALF - 0.006, 2.2, spec[0]), Vector2(spec[2], 3.4), -90.0)
	MegablockKit.wall_decal(self, "graffiti_1", Vector3(HALL_HALF - 0.008, FLOOR + 1.6, -15.2), Vector2(2.2, 1.2), -90.0)
	MegablockKit.wall_decal(self, "graffiti_3", Vector3(-4.25, FLOOR + 2.9, HALL_FAR + 0.008), Vector2(2.0, 1.1), 0.0)
	# And the rooms off it.
	MegablockKit.litter(self, Vector3(-19.8, FLOOR, -17.4), 3.0, 18, 4840)
	MegablockKit.litter(self, Vector3(20.6, FLOOR, -17.0), 3.0, 18, 4841)
	MegablockKit.rubbish_pile(self, Vector3(-25.0, FLOOR, -11.9), 0.9, 4842)


func _add_sounds() -> void:
	for x: float in [WINDERS[0], WINDERS[2]]:
		SewerKit.sound(self, "flow_loop", Vector3(x, -9.0, HALL_FAR - 1.5), -16.0, 22.0, true).pitch_scale = 0.45


# --- The rats ---------------------------------------------------------------------------------------------------

func _build_navigation() -> void:
	_nav_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_nav_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_nav_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_nav_map, true)
	_nav_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_nav_region, _nav_map)
	NavigationServer3D.region_set_transform(_nav_region, global_transform)
	var bounds := AABB(Vector3(SUBSTATION.position.x, FLOOR - 0.5, HALL_FAR), Vector3(STORE.end.x - SUBSTATION.position.x, 3.9, HALL_NEAR - HALL_FAR))
	NavigationServer3D.region_set_navigation_mesh(_nav_region, NpcNavigation.bake_mesh(self, bounds))


func _add_rat(id: String, at: Vector3, facing: Vector3, nest: String, level: int) -> void:
	var rat := SubRat.new()
	rat.name = id
	rat.home = to_global(at)
	rat.home_facing = global_basis * facing
	rat.nest = "lifts_" + nest
	rat.level = level
	rat.nav_map = _nav_map
	rat.position = at
	add_child(rat)
	rats.append(rat)
	rat.faded.connect(_note_body.bind(rat))
	var dead: Dictionary = state.get("dead", {})
	if dead.has(id):
		rat.load_state({"position": to_global(dead[id]["position"]), "facing": dead[id]["facing"], "faded": dead[id].get("faded", false)})
		return
	rat.add_to_group(GameMusic.ENEMY_GROUP)
	rat.defeated.connect(_on_defeated.bind(rat))
	if _player:
		rat.bind(_player, _player.get("stats"))


func _on_defeated(rat: SubRat) -> void:
	_note_body(rat)
	# Again once it's stopped sliding.
	var settle := Timer.new()
	settle.one_shot = true
	settle.wait_time = 1.0
	settle.autostart = true
	add_child(settle)
	settle.timeout.connect(_note_body.bind(rat))


func _note_body(rat: SubRat) -> void:
	var fallen := rat.save_state()
	var dead: Dictionary = state.get_or_add("dead", {})
	dead[String(rat.name)] = {"position": to_local(fallen["position"]), "facing": fallen["facing"], "faded": fallen["faded"]}

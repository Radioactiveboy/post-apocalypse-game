class_name Sewers
extends Node3D
## The first of the Underhive: Sewerway B-417, a storm main under Happy
## Heights, down the rungs in the Baseline Boozer's toilets. An interior of
## its own (AreaLoader). BelowBaselineQuest runs the job.
##
## The main runs along X, a brick vault with a walkway down each side of a deep
## channel, and it's full to the brim. Two sluice wheels, one in the filter hall
## and one in the pump room off the far walkway, let it out. Then there are
## steps down into the channel, and at its far end a low culvert the water had
## covered, leading to where an old mineshaft has broken through: the Sub-Rats'
## nest, which is what the water drove them out of. Past it is the way on down.
##
## What's been done is kept in `state` and in flags, so it's as you left it:
##   sewers_job      Goro's asked, or you've been down anyway
##   sewers_drained  both sluices are open
##   sewers_nest     the brood mother's dead
##   sewers_called   you've heard what's under the shaft
##
## The rungs are at z = 0; the main is centred on z = MAIN_Z.

signal wheel_opened
signal drained
signal nest_cleared

const AREA := "underhive_sewers"
const TITLE := "The Underhive"
const SUBTITLE := "Sewerway B-417 // Under Happy Heights // -41 m"
const LOADING_LINES: Array[String] = [
	"Nothing down here is on the plans. The plans are down here.",
	"Forty-one metres of rungs. Count them on the way back up.",
	"Everything the hive has ever poured away is still going somewhere.",
]
const GROUP := "underhive_sewers"
## What the side rooms are drawn on, see _part_the_lights().
const ROOM_LAYER := 1 << 11
const MAIN := Vector2(-30.0, 32.0)
const MAIN_Z := -11.0
const HALF := 5.0
const CHANNEL := 3.2
const BED := -2.6
const SPRING := 2.4
const RISE := 3.4
## Where the walkways' inner edges and the walls behind them are.
const NEAR_EDGE := MAIN_Z + CHANNEL
const FAR_EDGE := MAIN_Z - CHANNEL
const NEAR_WALL := MAIN_Z + HALF
const FAR_WALL := MAIN_Z - HALF
## Water levels: with both sluices shut, one open, and both.
const LEVELS: Array[float] = [-0.1, -1.25, -2.44]
const LANDING := Vector3(2.0, 7.0, 5.0)
const BRIDGES: Array[float] = [-6.0, 12.0]
const BRIDGE_HALF := 0.85
## The far walkway's fallen in between these.
const FALLEN := Vector2(1.0, 6.5)
## The steps down to the channel: the platform at the top, then the flight.
const STEPS := Vector3(20.6, 22.0, 26.2)
const STEPS_WIDE := 1.3
const FILTER := Rect2(-17.0, -29.0, 14.0, 12.0)
const PUMPS := Rect2(10.0, -27.0, 12.0, 10.0)
const NEZU_ROOM := Rect2(-20.5, -5.0, 7.0, 5.0)
const NEZU_AT := Vector3(-17.9, 0.0, -2.3)
## The sluice wheels: where, and which way they face.
const WHEELS := {
	"filter": [Vector3(-10.0, 0.0, -28.2), 0.0, "Filter hall sluice"],
	"pumps": [Vector3(20.6, 0.0, -24.6), -90.0, "Pump room sluice"],
}
const CULVERT_END := 46.0
const CULVERT_HALF := 1.7
## The cave's floor is a step up out of the wet, and it runs on along X.
const CAVE_Y := -2.3
const CAVE_LONG := 35.0
const PIT := Vector2(22.5, 29.5)
const PIT_DEEP := 34.0
const NEST_AT := Vector2(0.6, 14.5)
const WAY_IN := Vector3(0.0, 0.1, -1.5)
## Each rat: where, which way it faces there, its nest, its level.
const RATS := {
	"FilterRat1": [Vector3(-6.0, 0.05, -26.6), Vector3(0.6, 0.0, -1.0), "filter", 1],
	"FilterRat2": [Vector3(-12.2, 0.05, -24.4), Vector3(-1.0, 0.0, -0.4), "filter", 2],
	"PumpRat1": [Vector3(13.0, 0.05, -20.2), Vector3(-1.0, 0.0, -0.3), "pumps", 2],
	"PumpRat2": [Vector3(18.0, 0.05, -25.4), Vector3(0.0, 0.0, -1.0), "pumps", 2],
}
## In the cave: x across it and metres in.
const NEST_RATS := {
	"NestRat1": [Vector2(-2.6, 10.6), 2],
	"NestRat2": [Vector2(3.6, 12.0), 2],
}
const MOTHER := "BroodMother"
const MOTHER_LEVEL := 3
const MOTHER_BULK := 1.65
const MOTHER_BUILD := 1.25

## "wheels": id -> true once open. "dead": rat's name -> {"position" (in here),
## "facing", "faded"}. "stashes": id -> Stash.save_state(). Saved (SaveGame).
static var state := {}

var rats: Array[SubRat] = []
var mother: SubRat
var wheels := {}
var keeper: Npc

var _water: Node3D
var _water_material: ShaderMaterial
var _falls: Array[MeshInstance3D] = []
var _steps_gate: Array[Node] = []
var _stashes := {}
var _rock: RockKit.Dug
var _nav_map := RID()
var _nav_region := RID()
var _player: CharacterBody3D
var _stride := 0.0
var _drip_in := 1.0


static func find(tree: SceneTree) -> Sewers:
	for node in tree.get_nodes_in_group(GROUP):
		if not node.is_queued_for_deletion():
			return node as Sewers
	return null


## The way down from the Boozer's toilets: through the hole while it's open,
## and through Goro's plate once there's a reason to undo it.
static func can_go_down() -> bool:
	if not DialogueState.has_flag("toilets_clear"):
		return false
	return DialogueState.has_flag("sewers_job") or not DialogueState.has_flag("toilets_paid")


static func wheels_open() -> int:
	return (state.get("wheels", {}) as Dictionary).size()


static func is_drained() -> bool:
	return wheels_open() >= WHEELS.size()


func _init() -> void:
	name = "Sewers"


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("saved_interior")
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as CharacterBody3D
	_build_landing()
	_build_main()
	_build_water()
	_build_filter_hall()
	_build_pump_room()
	_build_nezu_room()
	_build_culvert()
	_build_cave()
	_add_wheels()
	_add_stashes()
	_add_notices()
	_add_sounds()
	_build_navigation()
	_part_the_lights()
	for id: String in RATS:
		var spec: Array = RATS[id]
		_add_rat(id, spec[0], spec[1], spec[2], spec[3])
	if is_drained():
		_open_steps()
		_add_nest_rats()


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


## Where the player appears: at the foot of the rungs, facing the door.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, WAY_IN)


## For the loading card (AreaLoader.enter).
func loading_line() -> String:
	return LOADING_LINES.pick_random()


func water_level() -> float:
	return _water.position.y


## Where there's something to do (world space), for the quest's waypoint.
func work_position() -> Vector3:
	for id: String in WHEELS:
		if not (wheels[id] as SluiceWheel).is_open:
			return (wheels[id] as SluiceWheel).marker_position()
	if not DialogueState.has_flag("sewers_nest"):
		# The steps first, then the nest itself.
		if _player and to_local(_player.global_position).y > -1.5:
			return to_global(Vector3((STEPS.x + STEPS.y) / 2.0, 1.0, NEAR_EDGE - 0.6))
		return mother.global_position + Vector3.UP * 0.9 if mother else to_global(cave(NEST_AT.x, NEST_AT.y, 1.0))
	return to_global(Vector3(0.0, 1.4, -0.4))


## A point in the cave: `x` metres across from its middle, `d` in.
func cave(x: float, d: float, y := 0.0) -> Vector3:
	return Vector3(CULVERT_END + d, CAVE_Y + y, MAIN_Z + _cave_shape(d).x + x)


## The web's renderer lights any one mesh with eight lamps at most, and the
## main's lamps reach through the walls into the side rooms' share of them (and
## the other way about). So the side rooms are on a layer that the main's lamps
## don't light. Everything that moves is on other layers, lit by both.
func _part_the_lights() -> void:
	for child: Node in get_children():
		if child is OmniLight3D:
			var at := (child as OmniLight3D).position
			if at.x < CULVERT_END and at.z > FAR_WALL and at.z < NEAR_WALL:
				(child as OmniLight3D).light_cull_mask &= ~ROOM_LAYER
		elif child is MeshInstance3D:
			var box := (child as MeshInstance3D).transform * (child as MeshInstance3D).get_aabb()
			var middle := box.get_center().z
			if box.end.x < CULVERT_END and (middle < FAR_WALL - 1.0 or middle > NEAR_WALL + 1.0):
				(child as MeshInstance3D).layers = ROOM_LAYER


func _process(delta: float) -> void:
	_drip_in -= delta
	if _player == null:
		return
	var here := to_local(_player.global_position)
	if _drip_in <= 0.0:
		_drip_in = randf_range(0.7, 2.8)
		_drip(here + Vector3(randf_range(-9.0, 9.0), 0.0, randf_range(-5.0, 5.0)))
	# A boot in the wet.
	if here.y < water_level() + 0.05 and here.y > BED - 0.5 and _player.is_on_floor():
		_stride += Vector2(_player.velocity.x, _player.velocity.z).length() * delta
		if _stride > 0.85:
			_stride = 0.0
			SewerKit.sound(self, "splash_%d" % randi_range(1, 4), here, -9.0, 18.0).pitch_scale = randf_range(0.9, 1.12)
	if here.x > CULVERT_END + PIT.x - 4.5 and not DialogueState.has_flag("sewers_called") and (mother == null or mother.is_dead()):
		_something_calls()


func _drip(at: Vector3) -> void:
	var drip := WorldSounds.emitter(self, -9.0, 0.0, 16.0)
	drip.position = Vector3(at.x, 0.3, at.z)
	drip.stream = load("res://assets/audio/ambience/drip_%d.ogg" % randi_range(1, 4))
	drip.pitch_scale = randf_range(0.75, 1.05)
	drip.finished.connect(drip.queue_free)
	drip.play()


## The first look over the edge.
func _something_calls() -> void:
	DialogueState.set_flag("sewers_called")
	await get_tree().create_timer(1.2).timeout
	SewerKit.sound(self, "deep_call", cave(0.0, 26.0, -14.0), 8.0, 120.0)
	await get_tree().create_timer(2.6).timeout
	if is_instance_valid(_player):
		_player.call("shake", 1.2)
		_player.emit_signal("message", "That wasn't a rat")


# --- The landing ----------------------------------------------------------------------------

## The foot of forty metres of rungs, and the door Goro's customers have been
## seeing the light of.
func _build_landing() -> void:
	var batch := MeshBatch.new()
	var brick := SewerKit.brick(Color(0.7, 0.68, 0.66))
	var size := LANDING
	batch.box_at(SewerKit.stone(), Vector3(size.x * 2.0 + 1.0, 0.4, size.z + 1.5), Vector3(0.0, -0.2, -size.z / 2.0 - 0.25))
	for side: float in [-1.0, 1.0]:
		batch.box_at(brick, Vector3(0.4, size.y, size.z), Vector3(side * (size.x + 0.2), size.y / 2.0, -size.z / 2.0))
	batch.box_at(brick, Vector3(size.x * 2.0 + 0.8, size.y, 0.4), Vector3(0.0, size.y / 2.0, 0.2))
	# Over the doorway, the shaft's own wall (the main's stops at the arch).
	batch.box_at(brick, Vector3(size.x * 2.0 + 0.8, size.y - 2.5, 0.4), Vector3(0.0, (size.y + 2.5) / 2.0, -size.z - 0.2))
	# It goes up out of the light.
	batch.box_at(MegablockKit.flat(Color(0.004, 0.004, 0.005), 1.0), Vector3(size.x * 2.0, 0.1, size.z), Vector3(0.0, size.y, -size.z / 2.0))
	SewerKit.rungs(batch, Vector3(0.0, 0.0, 0.0), Vector3.FORWARD, size.y, 0.5)
	SewerKit.surround(batch, 0.0, -size.z, 1.4, 2.2, 1.0)
	batch.rod(SewerKit.iron(), 0.11, Vector3(-1.75, 0.0, -0.3), Vector3(-1.75, size.y, -0.3))
	batch.rod(SewerKit.iron(), 0.07, Vector3(-1.5, 0.0, -0.22), Vector3(-1.5, size.y, -0.22))
	# The door, standing open into the main, a corner of it peeled back.
	var steel := MegablockKit.metal_panel(Color(0.24, 0.27, 0.27))
	var leaf := Transform3D(Basis(Vector3.UP, deg_to_rad(-7.0)), Vector3(-0.95, 0.0, NEAR_WALL - 0.12))
	batch.bevel_box(steel, Vector3(1.3, 1.6, 0.08), leaf * Transform3D(Basis.IDENTITY, Vector3(-0.65, 1.4, 0.0)), 0.02)
	batch.bevel_box(steel, Vector3(0.8, 0.6, 0.08), leaf * Transform3D(Basis.IDENTITY, Vector3(-0.4, 0.3, 0.0)), 0.02, false)
	batch.bevel_box(steel, Vector3(0.56, 0.62, 0.07), leaf * Transform3D(Basis(Vector3.UP, -0.35), Vector3(-1.02, 0.31, -0.08)), 0.02, false)
	batch.build(self, "Landing")
	SewerKit.number_plate(self, Vector3(0.0, 2.35, -size.z + 0.13), 0.0, "B-0000417")
	SewerKit.lamp(self, Vector3(0.0, 2.95, -size.z + 0.1), 0.0, SewerKit.RED, 2.6, 7.5)
	SewerKit.tide(self, -size.x, size.x, -0.005, -1.0, 0.45, 1.2)
	MegablockKit.decal(self, "dirt", Vector3(0.6, 0.0, -3.0), Vector3(1.6, 0.0, 1.4), 30.0)
	MegablockKit.decal(self, "dirt", Vector3(-0.4, 0.0, -2.0), Vector3(3.0, 0.0, 3.0), 70.0)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Climb up to the Boozer"
	exit.target = BoozerToilets.AREA
	exit.position = Vector3(0.0, 0.0, -0.4)
	exit.size = Vector3(1.4, 2.2, 0.8)
	add_child(exit)


# --- The main ---------------------------------------------------------------------------------

func _build_main() -> void:
	var frame := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, MAIN_Z))
	var over := SewerKit.arch(HALF, SPRING, RISE, SPRING, 20)
	SewerKit.sweep(self, frame, MAIN.x, MAIN.y, over, SewerKit.brick(), "Vault")
	var walls := MeshBatch.new()
	var stretch := 0
	# In lengths, each its own mesh, for the web's sake.
	var x := MAIN.x
	while x < MAIN.y - 0.1:
		var to := minf(x + SewerKit.STRETCH, MAIN.y)
		_wall_length(walls, x, to, NEAR_WALL, 1.0, [Rect2(-0.7, 0.0, 1.4, 2.2), Rect2(-17.7, 0.0, 1.4, 2.2)])
		_wall_length(walls, x, to, FAR_WALL, -1.0, [Rect2(-11.5, 0.0, 3.0, 2.3), Rect2(15.3, 0.0, 1.4, 2.2)])
		_walkway(walls, x, to, NEAR_EDGE, NEAR_WALL)
		if to <= FALLEN.x or x >= FALLEN.y:
			_walkway(walls, x, to, FAR_WALL, FAR_EDGE)
		else:
			if x < FALLEN.x:
				_walkway(walls, x, FALLEN.x, FAR_WALL, FAR_EDGE)
			if to > FALLEN.y:
				_walkway(walls, FALLEN.y, to, FAR_WALL, FAR_EDGE)
		walls.box_at(SewerKit.stone(), Vector3(to - x, 0.4, HALF * 2.0), Vector3((x + to) / 2.0, BED - 0.2, MAIN_Z))
		walls.build(self, "Main%d" % stretch, false)
		stretch += 1
		x = to
	_build_ribs(frame)
	_build_ends()
	_build_rails()
	_build_steps()
	_build_fallen()
	_dress_main()


## One length of wall, with whichever of `holes` fall in it. A hole across a
## joint is cut from both sides.
func _wall_length(batch: MeshBatch, from: float, to: float, z: float, back: float, holes: Array) -> void:
	var mine: Array[Rect2] = []
	for hole: Rect2 in holes:
		var left := maxf(hole.position.x, from)
		var right := minf(hole.end.x, to)
		if right > left:
			mine.append(Rect2(left, 0.0, right - left, hole.size.y))
	SewerKit.wall_x(batch, from, to, z, back, 0.0, SPRING + 0.1, mine)


## A length of walkway between two lines of z: brick, with a stone kerb.
func _walkway(batch: MeshBatch, from: float, to: float, z0: float, z1: float) -> void:
	var low := minf(z0, z1)
	var wide := absf(z1 - z0)
	var mid := Vector3((from + to) / 2.0, 0.0, low + wide / 2.0)
	batch.box_at(SewerKit.brick(Color(0.62, 0.62, 0.58)), Vector3(to - from, -BED - 0.14, wide), mid + Vector3.UP * (BED - 0.14) / 2.0)
	batch.box_at(SewerKit.stone(), Vector3(to - from, 0.14, wide + 0.08), mid + Vector3.DOWN * 0.07)


func _build_ribs(frame: Transform3D) -> void:
	var profile := SewerKit.arch(HALF, SPRING, RISE, 0.0, 20)
	# Eight metres apart, and set so that none of them's across a doorway.
	var at := MAIN.x + 0.5
	while at < MAIN.y - 2.0:
		var batch := MeshBatch.new()
		SewerKit.rib(batch, frame, at - 0.3, at + 0.3, profile, 0.22)
		batch.build(self, "Rib%d" % roundi(at), false)
		at += 8.0


## West, the outfall everything comes in by. East, the culvert it goes out by.
func _build_ends() -> void:
	var batch := MeshBatch.new()
	var brick := SewerKit.brick()
	var high := SPRING + RISE + 0.2
	batch.box_at(brick, Vector3(1.0, high - BED, HALF * 2.0), Vector3(MAIN.x - 0.5, (high + BED) / 2.0, MAIN_Z))
	# A pipe you could drive a hauler down, and most of its grille.
	var mouth := Vector3(MAIN.x, 0.6, MAIN_Z)
	var along := Basis(Vector3.BACK, PI / 2.0)
	batch.cylinder(SewerKit.stone(), 2.1, 0.5, Transform3D(along, mouth + Vector3(0.1, 0.0, 0.0)), true, false, 32)
	batch.cylinder(MegablockKit.flat(Color(0.008, 0.009, 0.008), 1.0), 1.75, 0.02, Transform3D(along, mouth + Vector3(0.37, 0.0, 0.0)), true, false, 32)
	for i in 9:
		var z := -1.52 + i * 0.38
		if i in [5, 6]:
			continue
		var reach := sqrt(1.78 * 1.78 - z * z)
		batch.rod(SewerKit.iron(), 0.035, mouth + Vector3(0.44, -reach, z), mouth + Vector3(0.44, reach, z))
	batch.rod(SewerKit.iron(), 0.04, mouth + Vector3(0.46, 0.5, -1.7), mouth + Vector3(0.46, 0.5, 0.3))
	# The east wall, round the culvert.
	var wall_x := MAIN.y + 0.5
	batch.box_at(brick, Vector3(1.0, high + 0.1, HALF * 2.0), Vector3(wall_x, (high - 0.1) / 2.0, MAIN_Z))
	for side: float in [-1.0, 1.0]:
		var wide := HALF - CULVERT_HALF - 0.1
		batch.box_at(brick, Vector3(1.0, -BED - 0.1, wide), Vector3(wall_x, (BED - 0.1) / 2.0, MAIN_Z + side * (HALF - wide / 2.0)))
	batch.build(self, "Ends")
	var tag := BoozerKit.text(self, "B-417   OUTFALL", Vector3(MAIN.y - 0.012, 0.75, MAIN_Z), -90.0, 110, Color(0.66, 0.62, 0.48))
	tag.pixel_size = 0.0035


func _build_rails() -> void:
	var batch := MeshBatch.new()
	var iron := SewerKit.iron()
	# Along both edges, broken for the bridges, the steps and the fallen part.
	var near: Array = [[MAIN.x, BRIDGES[0] - BRIDGE_HALF], [BRIDGES[0] + BRIDGE_HALF, BRIDGES[1] - BRIDGE_HALF], [BRIDGES[1] + BRIDGE_HALF, STEPS.x], [STEPS.y, MAIN.y]]
	var far: Array = [[MAIN.x, BRIDGES[0] - BRIDGE_HALF], [BRIDGES[0] + BRIDGE_HALF, FALLEN.x], [FALLEN.y, BRIDGES[1] - BRIDGE_HALF], [BRIDGES[1] + BRIDGE_HALF, MAIN.y]]
	for spec: Array in [[near, NEAR_EDGE + 0.06], [far, FAR_EDGE - 0.06]]:
		for run: Array in spec[0]:
			SewerKit.rail(self, batch, Vector3(run[0], 0.0, spec[1]), Vector3(run[1], 0.0, spec[1]))
	for x: float in [FALLEN.x - 0.15, FALLEN.y + 0.15]:
		SewerKit.rail(self, batch, Vector3(x, 0.0, FAR_WALL), Vector3(x, 0.0, FAR_EDGE))
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.05, 0.2, 1.7), Transform3D(Basis(Vector3.RIGHT, 0.07), Vector3(x, 0.82, (FAR_WALL + FAR_EDGE) / 2.0)), false)
	for x in BRIDGES:
		batch.box_at(MegablockKit.floor_grate(), Vector3(BRIDGE_HALF * 2.0, 0.06, CHANNEL * 2.0 + 0.3), Vector3(x, 0.0, MAIN_Z), false)
		batch.add_solid(Vector3(BRIDGE_HALF * 2.0, 0.2, CHANNEL * 2.0 + 0.3), Transform3D(Basis.IDENTITY, Vector3(x, -0.07, MAIN_Z)))
		for side: float in [-1.0, 1.0]:
			var edge := x + side * BRIDGE_HALF
			batch.box_at(iron, Vector3(0.09, 0.26, CHANNEL * 2.0 + 0.3), Vector3(edge, -0.12, MAIN_Z), false)
			SewerKit.rail(self, batch, Vector3(edge, 0.0, NEAR_EDGE), Vector3(edge, 0.0, FAR_EDGE))
	batch.build(self, "Rails", false)


## Down into the channel, under water until it's drained.
func _build_steps() -> void:
	var batch := MeshBatch.new()
	var stone := SewerKit.stone()
	var brick := SewerKit.brick(Color(0.62, 0.62, 0.58))
	var z := NEAR_EDGE - STEPS_WIDE / 2.0
	batch.box_at(brick, Vector3(STEPS.y - STEPS.x, -BED - 0.14, STEPS_WIDE), Vector3((STEPS.x + STEPS.y) / 2.0, (BED - 0.14) / 2.0, z))
	batch.box_at(stone, Vector3(STEPS.y - STEPS.x, 0.14, STEPS_WIDE), Vector3((STEPS.x + STEPS.y) / 2.0, -0.07, z))
	var count := 13
	var run := (STEPS.z - STEPS.y) / count
	for i in count:
		var top := BED * (i + 0.5) / count
		batch.box_at(stone, Vector3(run + 0.02, top - BED, STEPS_WIDE), Vector3(STEPS.y + run * (i + 0.5), (top + BED) / 2.0, z), false)
	var slope := ConvexPolygonShape3D.new()
	var hull := PackedVector3Array()
	for side: float in [-0.5, 0.5]:
		for corner: Vector2 in [Vector2(STEPS.y, 0.0), Vector2(STEPS.z, BED), Vector2(STEPS.y, BED)]:
			hull.append(Vector3(corner.x, corner.y, z + side * STEPS_WIDE))
	slope.points = hull
	var body := StaticBody3D.new()
	body.name = "Slope"
	var collision := CollisionShape3D.new()
	collision.shape = slope
	body.add_child(collision)
	add_child(body)
	var open_side := NEAR_EDGE - STEPS_WIDE + 0.05
	SewerKit.rail(self, batch, Vector3(STEPS.x + 0.05, 0.0, NEAR_EDGE), Vector3(STEPS.x + 0.05, 0.0, open_side))
	SewerKit.rail(self, batch, Vector3(STEPS.x, 0.0, open_side), Vector3(STEPS.y, 0.0, open_side))
	# A handrail down the flight, for looks.
	for y: float in [0.55, 1.05]:
		batch.rod(SewerKit.iron(), 0.028, Vector3(STEPS.y, y, open_side), Vector3(STEPS.z, BED + y, open_side), true)
	for i in 4:
		var foot := Vector3(STEPS.y, 0.0, open_side).lerp(Vector3(STEPS.z, BED, open_side), i / 3.0)
		batch.rod(SewerKit.iron(), 0.035, foot + Vector3.DOWN * 0.2, foot + Vector3.UP * 1.05)
	batch.build(self, "Steps", false)
	# Chained off till then.
	var chain := MeshBatch.new()
	for y: float in [0.62, 0.95]:
		for i in 8:
			var a := i / 8.0
			var b := (i + 1) / 8.0
			var sag := func(t: float) -> Vector3: return Vector3(lerpf(STEPS.x, STEPS.y, t), y - 0.2 * sin(PI * t), NEAR_EDGE + 0.06)
			chain.rod(FurnitureKit.steel(), 0.014, sag.call(a), sag.call(b), true)
	_steps_gate.append(chain.build(self, "Chain", false))
	_steps_gate.append(SewerKit.keep_back(self, Vector3(STEPS.x, 0.0, NEAR_EDGE + 0.06), Vector3(STEPS.y, 0.0, NEAR_EDGE + 0.06)))
	if not is_drained():
		var look := _notice("Look at the steps", "Steps, going down into it. The third one's the last you can see. There's a tide mark on the wall above your head, so it's been worse, and there'll be a way to let it out.", Vector3((STEPS.x + STEPS.y) / 2.0, 0.0, NEAR_EDGE + 0.7), Vector3(1.6, 2.0, 1.2))
		_steps_gate.append(look)


## Where the far walkway went into the channel.
func _build_fallen() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var batch := MeshBatch.new()
	for i in 34:
		var at := Vector3(rng.randf_range(FALLEN.x + 0.2, FALLEN.y - 0.2), 0.0, FAR_WALL + absf(rng.randfn(0.0, 1.2)))
		at.y = BED + 0.15 + rng.randf() * maxf(1.3 - (at.z - FAR_WALL) * 0.45, 0.05)
		var turn := Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU)
		var big := rng.randf() < 0.35
		batch.box(SewerKit.stone() if big else SewerKit.brick(Color(0.62, 0.62, 0.58)), Vector3(rng.randf_range(0.6, 1.2), 0.16, rng.randf_range(0.4, 0.8)) if big else Vector3(0.44, 0.3, 0.5) * rng.randf_range(0.7, 1.4), Transform3D(turn, at), false)
	batch.add_solid(Vector3(FALLEN.y - FALLEN.x, 1.2, 2.0), Transform3D(Basis.IDENTITY, Vector3((FALLEN.x + FALLEN.y) / 2.0, BED + 0.6, FAR_WALL + 1.0)))
	batch.build(self, "Fallen")


func _dress_main() -> void:
	# Lamps, where they still work. Red over doors is the numbers'.
	for spec: Array in [
		[Vector3(-3.0, 2.1, NEAR_WALL), 180.0, 2.6, PracticalLight.Kind.STEADY],
		[Vector3(-12.7, 2.1, FAR_WALL), 0.0, 2.6, PracticalLight.Kind.STEADY],
		[Vector3(-23.5, 2.1, FAR_WALL), 0.0, 2.2, PracticalLight.Kind.FLUORESCENT],
		[Vector3(9.4, 2.1, FAR_WALL), 0.0, 2.2, PracticalLight.Kind.FLUORESCENT],
		[Vector3(19.3, 2.1, FAR_WALL), 0.0, 2.6, PracticalLight.Kind.STEADY],
		[Vector3(23.4, 2.1, NEAR_WALL), 180.0, 2.6, PracticalLight.Kind.STEADY],
		[Vector3(3.8, 2.1, NEAR_WALL), 180.0, 0.0, PracticalLight.Kind.STEADY],
		[Vector3(-25.4, 2.1, NEAR_WALL), 180.0, 2.2, PracticalLight.Kind.STEADY],
	]:
		SewerKit.lamp(self, spec[0], spec[1], SewerKit.SODIUM, spec[2], 10.5, spec[3])
	for x: float in [-23.0, -9.0, 5.0, 19.0, 29.0]:
		SewerKit.fill(self, Vector3(x, 2.6, MAIN_Z), 1.1, 12.0)
	SewerKit.numbered_door(self, Transform3D(Basis(Vector3.UP, PI), Vector3(7.5, 0.0, NEAR_WALL)), "B-0000418")
	SewerKit.numbered_door(self, Transform3D(Basis(Vector3.UP, PI), Vector3(-23.0, 0.0, NEAR_WALL)), "B-0000419", false)
	SewerKit.tide(self, MAIN.x, MAIN.y, NEAR_EDGE, -1.0, -0.25, 2.3)
	SewerKit.tide(self, MAIN.x, FALLEN.x, FAR_EDGE, 1.0, -0.25, 2.3)
	SewerKit.tide(self, FALLEN.y, MAIN.y, FAR_EDGE, 1.0, -0.25, 2.3)
	# Pipes along the crown's shoulders, and what they drop.
	var batch := MeshBatch.new()
	for x in range(int(MAIN.x), int(MAIN.y), 8):
		batch.rod(SewerKit.iron(), 0.16, Vector3(x, 3.0, FAR_WALL + 0.35), Vector3(x + 8, 3.0, FAR_WALL + 0.35))
		batch.rod(SewerKit.iron(), 0.06, Vector3(x, 2.72, FAR_WALL + 0.16), Vector3(x + 8, 2.72, FAR_WALL + 0.16))
		batch.cylinder(SewerKit.iron(), 0.22, 0.1, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x + 1.2, 3.0, FAR_WALL + 0.35)), true, false, 14)
		batch.box_at(FurnitureKit.black_iron(), Vector3(0.06, 0.05, 0.5), Vector3(x + 5.0, 2.82, FAR_WALL + 0.25), false)
		batch.build(self, "Pipes%d" % x, false)
	# The old raise, up the near wall at the west end (the way Crew 41 come home).
	var raise := MeshBatch.new()
	SewerKit.rungs(raise, Vector3(-28.2, 0.0, NEAR_WALL), Vector3.FORWARD, 2.5)
	raise.cylinder(MegablockKit.flat(Color(0.006, 0.006, 0.007), 1.0), 0.55, 0.02, Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(-28.2, 3.42, NEAR_WALL - 0.32)), true, false, 20)
	raise.build(self, "Raise", false)
	BoozerKit.text(self, "41", Vector3(-27.3, 1.62, NEAR_WALL - 0.012), 180.0, 190, Color(0.82, 0.8, 0.72))
	BoozerKit.text(self, "HOME >", Vector3(-26.95, 1.3, NEAR_WALL - 0.012), 180.0, 70, Color(0.82, 0.8, 0.72))
	var rng := RandomNumberGenerator.new()
	rng.seed = 417
	for spec: Array in [[Vector3(4.6, 0.0, -6.25), 16], [Vector3(-29.4, 0.0, -15.6), 20], [Vector3(-20.6, 0.0, -15.7), 12], [Vector3(30.8, 0.0, -6.35), 22], [Vector3(13.6, 0.0, -6.3), 9], [Vector3(8.4, 0.0, -15.75), 14]]:
		SewerKit.glowcaps(self, spec[0], spec[1], rng)
	for spec: Array in [["puddle", -9.0, -6.9, 1.6], ["puddle", 5.4, -6.9, 1.4], ["puddle", 17.5, -15.1, 1.7], ["puddle", -14.5, -15.0, 1.5], ["dirt", -2.0, -6.9, 1.7], ["dirt", 14.6, -6.9, 1.7], ["dirt", 27.0, -6.9, 1.7], ["dirt", -21.0, -6.9, 1.7], ["dirt", -8.0, -15.1, 1.7], ["oil", 20.0, -15.1, 1.5]]:
		MegablockKit.decal(self, spec[0], Vector3(spec[1], 0.0, spec[2]), Vector3(spec[3], 0.0, spec[3]), spec[1] * 40.0)
	for spec: Array in [["leak", 3.5, 1.0], ["leak", -11.0, 1.2], ["rust_streak", 15.0, 0.8], ["leak", 29.0, 1.2]]:
		MegablockKit.wall_decal(self, spec[0], Vector3(spec[1], 1.3, NEAR_WALL - 0.004), Vector2(spec[2], 2.1), 180.0)
	for spec: Array in [["leak", -19.0, 1.2], ["rust_streak", -7.2, 0.8], ["leak", 21.8, 1.1]]:
		MegablockKit.wall_decal(self, spec[0], Vector3(spec[1], 1.3, FAR_WALL + 0.004), Vector2(spec[2], 2.1), 0.0)
	GrimeKit.model(self, "old_tyre", Vector3(-24.6, BED, -9.4), 20.0, 1.0, false)
	GrimeKit.model(self, "trashbag", Vector3(9.6, 0.0, -6.4), 10.0, 1.0, false)
	for spec: Array in [[Vector3(-25.0, BED, -12.6), 1.0, 3], [Vector3(9.0, BED, -9.2), 0.9, 7], [Vector3(29.5, BED, -13.2), 0.8, 8]]:
		MegablockKit.rubbish_pile(self, spec[0], spec[1], spec[2])
	for x: float in [-20.0, 0.0, 20.0]:
		SewerKit.mist(self, Vector3(x, 0.4, MAIN_Z), Vector3(9.0, 0.5, 3.0))


# --- Water ----------------------------------------------------------------------------------

func _build_water() -> void:
	_water_material = SewerKit.water_material()
	_water = SewerKit.water(self, Vector2(MAIN.x, MAIN_Z - HALF), Vector2(CULVERT_END, MAIN_Z + HALF), _water_material)
	_water.position.y = LEVELS[wheels_open()]
	_water_looks(_water.position.y)
	# What comes out of the outfall.
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.4, 1.0)
	sheet.material = _fall_material()
	var fall := MeshInstance3D.new()
	fall.name = "Fall"
	fall.mesh = sheet
	fall.rotation.y = PI / 2.0
	fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fall)
	_falls.append(fall)
	_set_fall(_water.position.y)


static func _fall_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D ripples : filter_linear_mipmap, repeat_enable;
void fragment() {
	float run = texture(ripples, vec2(UV.x * 1.7, UV.y * 0.55 - TIME * 0.9)).x;
	float fine = texture(ripples, vec2(UV.x * 4.1 + 0.3, UV.y * 0.8 - TIME * 1.5)).y;
	float edge = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	float water = clamp(run * 0.7 + fine * 0.6 - 0.2, 0.0, 1.0);
	ALBEDO = mix(vec3(0.07, 0.075, 0.04), vec3(0.42, 0.42, 0.32), smoothstep(0.35, 0.75, water));
	ALPHA = edge * mix(0.55, 0.95, water);
	ROUGHNESS = 0.25;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("ripples", load(SewerKit.TEXTURES + "sewer_water_nor.jpg"))
	return material


## The outfall's sheet of water, from its lip to the surface at `level`.
func _set_fall(level: float) -> void:
	var top := 0.6 - 1.2
	var drop := maxf(top - level, 0.0)
	_falls[0].visible = drop > 0.05
	_falls[0].scale.y = maxf(drop, 0.05)
	_falls[0].position = Vector3(MAIN.x + 0.62, (top + level) / 2.0, MAIN_Z)


func _water_looks(level: float) -> void:
	var low := inverse_lerp(LEVELS[0], LEVELS[-1], level)
	_water_material.set_shader_parameter("clarity", low * 0.9)
	_water_material.set_shader_parameter("foam", lerpf(0.75, 0.35, low))


func _set_level(level: float) -> void:
	_water.position.y = level
	_water_looks(level)
	_set_fall(level)


func _on_wheel(id: String) -> void:
	(state.get_or_add("wheels", {}) as Dictionary)[id] = true
	var all := is_drained()
	SewerKit.sound(self, "sluice_open", (wheels[id] as Node3D).position, 6.0, 70.0)
	_player.call("shake", 1.4)
	var level: float = LEVELS[wheels_open()]
	if all:
		DialogueState.set_flag("sewers_drained")
	wheel_opened.emit()
	await get_tree().create_timer(2.6).timeout
	SewerKit.sound(self, "drain_away", Vector3(16.0, -1.0, MAIN_Z), 9.0, 90.0)
	_player.emit_signal("message", "Something under the floor lets go. The water's going down" if not all else "The main roars, gulps, and empties")
	var tween := create_tween()
	tween.tween_method(_set_level, _water.position.y, level, 6.0).set_trans(Tween.TRANS_SINE)
	if all:
		_add_nest_rats()
		await tween.finished
		_open_steps()
		drained.emit()


func _open_steps() -> void:
	for node in _steps_gate:
		if is_instance_valid(node):
			node.queue_free()
	_steps_gate.clear()


# --- Off the far walkway -----------------------------------------------------------------------

## Two rows of vaults over sand beds nobody's changed in sixty years.
func _build_filter_hall() -> void:
	var room := FILTER
	var left := room.position.x
	var right := room.end.x
	var back := room.position.y
	var front := room.end.y
	var mid := (back + front) / 2.0
	var brick := SewerKit.brick(Color(0.8, 0.8, 0.76))
	var profile := SewerKit.arch(3.0, 2.6, 1.1, 2.6, 14)
	for z: float in [mid + 3.0, mid - 3.0]:
		SewerKit.sweep(self, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, z)), left, right, profile, brick, "FilterVault%d" % int(-z))
	var walls := MeshBatch.new()
	walls.box_at(SewerKit.stone(), Vector3(room.size.x + 0.6, 0.4, room.size.y + 1.0), Vector3((left + right) / 2.0, -0.2, mid + 0.5))
	for x: float in [left - 0.3, right + 0.3]:
		walls.box_at(brick, Vector3(0.6, 3.9, room.size.y), Vector3(x, 1.95, mid))
	walls.build(self, "FilterSides", false)
	SewerKit.wall_x(walls, left - 0.6, right + 0.6, back, -1.0, 0.0, 2.7, [], 0.6, Color(0.8, 0.8, 0.76))
	walls.build(self, "FilterBack", false)
	walls.box_at(brick, Vector3(room.size.x, 0.4, 0.3), Vector3((left + right) / 2.0, 2.65, front + 0.15))
	SewerKit.surround(walls, -10.0, FAR_WALL, 3.0, 2.2, 1.0)
	# The beam down the middle, on its columns.
	walls.box_at(brick, Vector3(room.size.x, 0.45, 0.6), Vector3((left + right) / 2.0, 2.46, mid))
	for x: float in [-14.0, -7.0]:
		walls.box_at(brick, Vector3(0.6, 2.3, 0.6), Vector3(x, 1.15, mid))
		walls.bevel_box(SewerKit.stone(), Vector3(0.8, 0.22, 0.8), Transform3D(Basis.IDENTITY, Vector3(x, 0.11, mid)), 0.04)
		walls.bevel_box(SewerKit.stone(), Vector3(0.8, 0.18, 0.8), Transform3D(Basis.IDENTITY, Vector3(x, 2.16, mid)), 0.04, false)
	walls.build(self, "FilterColumns")
	var still := SewerKit.water_material(Vector2(0.03, 0.02), 0.95)
	var beds := MeshBatch.new()
	for at: Vector2 in [Vector2(-14.7, -19.6), Vector2(-14.7, -26.9), Vector2(-5.3, -19.6), Vector2(-5.0, -23.6)]:
		var size := Vector2(3.4, 2.6)
		for s: float in [-1.0, 1.0]:
			beds.box_at(SewerKit.stone(), Vector3(size.x, 0.5, 0.22), Vector3(at.x, 0.25, at.y + s * (size.y / 2.0 - 0.11)))
			beds.box_at(SewerKit.stone(), Vector3(0.22, 0.5, size.y - 0.44), Vector3(at.x + s * (size.x / 2.0 - 0.11), 0.25, at.y))
		beds.add_solid(Vector3(size.x, 0.5, size.y), Transform3D(Basis.IDENTITY, Vector3(at.x, 0.25, at.y)))
		SewerKit.water(self, at - size / 2.0 + Vector2.ONE * 0.2, at + size / 2.0 - Vector2.ONE * 0.2, still).position.y = 0.4
		beds.rod(SewerKit.iron(), 0.09, Vector3(at.x, 0.2, at.y), Vector3(at.x, 3.2, at.y))
	beds.build(self, "FilterBeds", false)
	SewerKit.fill(self, Vector3(-10.0, 2.0, -22.0), 1.2, 11.0)
	SewerKit.lamp(self, Vector3(-8.2, 2.05, back), 0.0, SewerKit.SODIUM, 2.6, 10.0)
	SewerKit.lamp(self, Vector3(left, 2.05, -22.0), 90.0, SewerKit.SODIUM, 2.0, 8.0, PracticalLight.Kind.FLUORESCENT)
	SewerKit.tide(self, left, right, back + 0.004, 1.0, 0.5, 1.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 60
	for spec: Array in [[Vector3(-3.4, 0.0, -28.5), 18], [Vector3(-16.6, 0.0, -23.0), 14], [Vector3(-3.5, 0.0, -17.5), 9]]:
		SewerKit.glowcaps(self, spec[0], spec[1], rng)
	SewerKit.nest(self, Vector3(-6.0, 0.0, -27.4), 0.75, rng)
	SewerKit.nest(self, Vector3(-12.9, 0.0, -24.6), 0.6, rng)
	BoozerKit.text(self, "FILTER HALL", Vector3(-10.0, 2.36, FAR_WALL + 0.155), 0.0, 72, Color(0.16, 0.14, 0.11))
	MegablockKit.decal(self, "dirt", Vector3(-10.2, 0.0, -21.0), Vector3(2.2, 0.0, 2.0), 25.0)
	MegablockKit.decal(self, "dirt", Vector3(-10.0, 0.0, -26.4), Vector3(3.0, 0.0, 3.0), 80.0)
	GrimeKit.model(self, "plastic_crate_03", Vector3(-3.7, 0.0, -21.4), 15.0)


## Two great pumps, dead, and the wheel they left you to do by hand.
func _build_pump_room() -> void:
	const HIGH := 3.7
	var room := PUMPS
	var mid := room.get_center()
	var concrete := MegablockKit.concrete()
	var brick := SewerKit.brick(Color(0.78, 0.78, 0.76))
	var batch := MeshBatch.new()
	batch.box_at(SewerKit.stone(), Vector3(room.size.x + 0.6, 0.4, room.size.y + 1.0), Vector3(mid.x, -0.2, mid.y + 0.5))
	batch.box_at(concrete, Vector3(room.size.x + 0.6, 0.3, room.size.y + 0.6), Vector3(mid.x, HIGH + 0.15, mid.y))
	batch.build(self, "PumpFloor", false)
	for x: float in [room.position.x - 0.2, room.end.x + 0.2]:
		batch.box_at(brick, Vector3(0.4, HIGH, room.size.y), Vector3(x, HIGH / 2.0, mid.y))
	SewerKit.wall_x(batch, room.position.x - 0.4, room.end.x + 0.4, room.position.y, -1.0, 0.0, HIGH, [], 0.4, Color(0.78, 0.78, 0.76))
	batch.box_at(brick, Vector3(room.size.x, HIGH - 2.45, 0.3), Vector3(mid.x, (HIGH + 2.45) / 2.0, room.end.y + 0.15))
	for z: float in [-19.5, -22.0, -24.5]:
		batch.box_at(concrete, Vector3(room.size.x, 0.35, 0.4), Vector3(mid.x, HIGH - 0.17, z), false)
	SewerKit.surround(batch, 16.0, FAR_WALL, 1.4, 2.2, 1.0)
	batch.build(self, "PumpWalls", false)
	var green := MegablockKit.metal_panel(Color(0.22, 0.33, 0.27))
	var dark := FurnitureKit.black_iron()
	var iron := SewerKit.iron()
	for at: Vector3 in [Vector3(12.7, 0.0, -23.6), Vector3(16.4, 0.0, -23.6)]:
		var pump := MeshBatch.new()
		pump.bevel_box(SewerKit.stone(), Vector3(2.3, 0.3, 2.3), Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.15), 0.04)
		pump.cylinder(green, 0.92, 1.1, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.85), true, true, 28)
		pump.cylinder(iron, 1.02, 0.12, Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.42), true, false, 28)
		pump.cylinder(iron, 1.02, 0.12, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.36), true, false, 28)
		for k in 14:
			var out := Vector3(cos(TAU * k / 14.0), 0.0, sin(TAU * k / 14.0)) * 0.95
			pump.cylinder(dark, 0.045, 0.08, Transform3D(Basis.IDENTITY, at + out + Vector3.UP * 1.51), true, false, 6)
		# The motor on top, finned, and the main it fed.
		pump.cylinder(green, 0.5, 0.95, Transform3D(Basis.IDENTITY, at + Vector3.UP * 1.95), true, false, 22)
		for k in 6:
			pump.cylinder(dark, 0.56, 0.03, Transform3D(Basis.IDENTITY, at + Vector3.UP * (1.62 + k * 0.14)), true, false, 22)
		pump.bevel_box(dark, Vector3(0.4, 0.34, 0.3), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.95, 0.56)), 0.03, false)
		pump.rod(iron, 0.27, at + Vector3(0.0, 0.8, -0.8), at + Vector3(0.0, 0.8, -2.2))
		pump.rod(iron, 0.27, at + Vector3(0.0, 0.6, -2.2), at + Vector3(0.0, HIGH, -2.2))
		pump.add_solid(Vector3(0.7, HIGH, 1.6), Transform3D(Basis.IDENTITY, at + Vector3(0.0, HIGH / 2.0, -2.0)))
		for y: float in [1.4, 2.9]:
			pump.cylinder(iron, 0.36, 0.12, Transform3D(Basis.IDENTITY, at + Vector3(0.0, y, -2.2)), true, false, 18)
		pump.build(self, "Pump%d" % int(at.x))
	SewerKit.number_plate(self, Vector3(16.0, 2.35, FAR_WALL + 0.13), 0.0, "PUMPS")
	SewerKit.fill(self, Vector3(16.0, 2.0, -20.5), 1.0, 10.0)
	SewerKit.lamp(self, Vector3(room.end.x, 2.1, -20.4), -90.0, SewerKit.SODIUM, 2.8, 10.0)
	SewerKit.lamp(self, Vector3(room.position.x, 2.1, -20.8), 90.0, SewerKit.SODIUM, 2.0, 8.0, PracticalLight.Kind.FLUORESCENT)
	SewerKit.tide(self, room.position.x, room.end.x, room.position.y + 0.004, 1.0, 0.5, 1.3)
	BoozerKit.text(self, "No. 1 DEAD.  No. 2 DEAD.  USE THE WHEEL.", Vector3(18.7, 1.75, room.position.y + 0.012), 0.0, 60, Color(0.8, 0.78, 0.7))
	MegablockKit.decal(self, "oil", Vector3(14.6, 0.0, -21.6), Vector3(3.0, 0.0, 2.4), 15.0)
	MegablockKit.decal(self, "dirt", Vector3(18.6, 0.0, -19.6), Vector3(2.0, 0.0, 1.8), 50.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	SewerKit.nest(self, Vector3(12.2, 0.0, -20.4), 0.7, rng)
	SewerKit.glowcaps(self, Vector3(10.4, 0.0, -26.5), 16, rng)
	SewerKit.glowcaps(self, Vector3(18.6, 0.0, -26.6), 10, rng)
	GrimeKit.model(self, "utility_box_01", Vector3(room.position.x + 0.25, 0.0, -18.3), 90.0)
	GrimeKit.model(self, "barrel_03", Vector3(21.3, 0.0, -17.7), 40.0)


# --- The flusher ----------------------------------------------------------------------------------

## A valve room somebody's lived in for a long time.
func _build_nezu_room() -> void:
	const HIGH := 2.7
	var room := NEZU_ROOM
	var mid := room.get_center()
	var brick := SewerKit.brick(Color(0.95, 0.9, 0.84))
	var batch := MeshBatch.new()
	batch.box_at(SewerKit.stone(), Vector3(room.size.x + 0.8, 0.4, room.size.y + 1.0), Vector3(mid.x, -0.2, mid.y - 0.5))
	batch.box_at(MegablockKit.concrete(), Vector3(room.size.x + 0.8, 0.3, room.size.y + 0.4), Vector3(mid.x, HIGH + 0.15, mid.y))
	for x: float in [room.position.x - 0.2, room.end.x + 0.2]:
		batch.box_at(brick, Vector3(0.4, HIGH, room.size.y), Vector3(x, HIGH / 2.0, mid.y))
	batch.box_at(brick, Vector3(room.size.x + 0.8, HIGH, 0.4), Vector3(mid.x, HIGH / 2.0, 0.2))
	batch.box_at(brick, Vector3(room.size.x, 0.3, 0.2), Vector3(mid.x, 2.6, room.position.y + 0.1))
	SewerKit.surround(batch, -17.0, NEAR_WALL, 1.4, 2.2, -1.0)
	batch.rod(SewerKit.iron(), 0.13, Vector3(room.position.x, 2.4, -0.35), Vector3(room.end.x, 2.4, -0.35))
	# A shelf of jars: one from every year, by the colour of them.
	for y: float in [1.15, 1.6]:
		batch.box_at(MegablockKit.flat(Color(0.5, 0.38, 0.22), 0.8), Vector3(2.6, 0.045, 0.28), Vector3(-15.4, y, -0.14), false)
		for i in 11:
			var tone := Color(0.36, 0.46, 0.16).lerp(Color(0.8, 0.45, 0.12), fmod(i * 0.37 + y, 1.0))
			batch.cylinder(MegablockKit.flat(tone, 0.12), 0.055, 0.17, Transform3D(Basis.IDENTITY, Vector3(-16.55 + i * 0.23, y + 0.11, -0.14)), true, false, 12)
	batch.build(self, "NezuRoom")
	# A bunk of planks.
	var bunk := MeshBatch.new()
	bunk.bevel_box(BoozerKit.wood(), Vector3(0.95, 0.14, 2.0), Transform3D(Basis.IDENTITY, Vector3(-19.95, 0.42, -1.2)), 0.02)
	for z: float in [-2.1, -0.3]:
		bunk.box_at(BoozerKit.wood(), Vector3(0.9, 0.36, 0.1), Vector3(-19.95, 0.18, z), false)
	bunk.bevel_box(FurnitureKit.cloth(Color(0.24, 0.27, 0.22)), Vector3(0.9, 0.13, 1.94), Transform3D(Basis.IDENTITY, Vector3(-19.95, 0.55, -1.2)), 0.05, false)
	bunk.bevel_box(FurnitureKit.cloth(Color(0.45, 0.4, 0.32)), Vector3(0.6, 0.12, 0.34), Transform3D(Basis.IDENTITY, Vector3(-19.95, 0.66, -0.45)), 0.05, false)
	bunk.build(self, "Bunk")
	GrimeKit.model(self, "barrel_stove", Vector3(-19.7, 0.0, -4.2), 60.0)
	GrimeKit.model(self, "metal_stool_01", Vector3(-18.6, 0.0, -3.9), 20.0, 1.0, false)
	GrimeKit.model(self, "worn_metal_rack", Vector3(-13.95, 0.0, -3.0), -90.0)
	GrimeKit.model(self, "pot_enamel_01", Vector3(-14.9, 0.0, -0.5), 30.0, 1.0, false)
	GrimeKit.model(self, "plastic_jerrycan", Vector3(-14.3, 0.0, -0.6), 200.0, 1.0, false)
	var fire := OmniLight3D.new()
	fire.name = "Stove"
	fire.light_color = Color(1.0, 0.5, 0.18)
	fire.light_energy = 1.8
	fire.omni_range = 5.0
	fire.position = Vector3(-19.3, 1.1, -3.8)
	add_child(PracticalLight.make(fire, PracticalLight.Kind.FIRE))
	SewerKit.lamp(self, Vector3(-17.4, 2.1, 0.0), 180.0, Color(1.0, 0.8, 0.52), 1.8, 7.5)
	BoozerKit.text(self, "KNOCK. I'M SAT DOWN.", Vector3(-17.0, 2.35, NEAR_WALL - 0.155), 180.0, 44, Color(0.14, 0.1, 0.07))
	keeper = Npc.new()
	keeper.name = "Nezu"
	keeper.npc_id = "nezu"
	keeper.display_name = "Nezu"
	keeper.role = "Old flusher"
	keeper.dialogue_id = "sewer_flusher"
	keeper.anchored = true
	keeper.idle = "Idle_Hands_Behind"
	keeper.voice = {"pitch": 112.0, "vowels": "uoa", "rasp": 0.5, "rate": 0.86}
	keeper.look = {
		"outfit": ["male_worksuit01", "rehmanpolanski_viking_boots", "toigo_gloves_short", "rehmanpolanski_beard_viking", "jujube_newsboy_cap"],
		"top": Color(0.62, 0.6, 0.3), "hat": Color(0.3, 0.28, 0.2), "hair": Color(1.2, 1.18, 1.1),
		"skin": Color(0.9, 0.88, 0.86), "height": 0.93, "build": 0.95,
		"face": NpcCast.face_for({"seed": 417, "race": "asian", "age": 0.95}),
	}
	keeper.position = NEZU_AT
	add_child(keeper)
	keeper.face(to_global(Vector3(-17.0, 1.5, NEAR_WALL)))


# --- Under the water ---------------------------------------------------------------------------------

func _build_culvert() -> void:
	var frame := Transform3D(Basis.IDENTITY, Vector3(0.0, BED, MAIN_Z))
	var profile := SewerKit.arch(CULVERT_HALF, 1.5, 0.95, 0.0, 12)
	SewerKit.sweep(self, frame, MAIN.y, CULVERT_END, profile, SewerKit.brick(Color(0.55, 0.58, 0.5)), "Culvert")
	var batch := MeshBatch.new()
	batch.box_at(SewerKit.stone(), Vector3(CULVERT_END - MAIN.y + 0.4, 0.4, 5.0), Vector3((MAIN.y + CULVERT_END) / 2.0 + 0.2, BED - 0.2, MAIN_Z))
	SewerKit.arch_face(batch, frame, MAIN.y - 0.004, profile, CULVERT_HALF + 0.12, -BED - 0.08)
	SewerKit.arch_face(batch, frame, CULVERT_END, profile, 4.6, 4.6)
	SewerKit.rib(batch, frame, MAIN.y - 0.12, MAIN.y + 0.3, profile, 0.12)
	SewerKit.rib(batch, frame, 39.0, 39.4, profile, 0.12)
	# Up out of the wet onto the cave's floor.
	var lift := CAVE_Y - BED
	batch.prism(SewerKit.stone(), PackedVector2Array([Vector2(-1.1, 0.0), Vector2(0.1, 0.0), Vector2(0.1, lift)]), CULVERT_HALF * 2.0, Transform3D(Basis.IDENTITY, Vector3(CULVERT_END, BED, MAIN_Z)))
	batch.build(self, "CulvertEnds", false)
	SewerKit.tide(self, MAIN.y, CULVERT_END, MAIN_Z + CULVERT_HALF, -1.0, BED + 1.35, 1.5)
	SewerKit.tide(self, MAIN.y, CULVERT_END, MAIN_Z - CULVERT_HALF, 1.0, BED + 1.35, 1.5)
	# The one thing still lit in here has been under water for three weeks.
	SewerKit.lamp(self, Vector3(38.2, BED + 1.45, MAIN_Z - CULVERT_HALF), 0.0, SewerKit.SODIUM, 1.3, 6.0, PracticalLight.Kind.FLUORESCENT)
	SewerKit.mist(self, Vector3(39.0, BED + 0.7, MAIN_Z), Vector3(6.0, 0.4, 1.0), 8)


## Middle, half width and height of the cave, `d` metres in (RockKit).
func _cave_shape(d: float) -> Vector3:
	var room := smoothstep(1.5, 7.0, d) * (1.0 - smoothstep(18.0, 22.5, d))
	var half := lerpf(2.6, 7.2, room)
	var tall := lerpf(3.1, 6.4, room)
	var shaft := smoothstep(20.5, 24.0, d)
	return Vector3(0.9 * sin(d * 0.16) * smoothstep(2.0, 6.0, d) * (1.0 - shaft), lerpf(half, 5.2, shaft), lerpf(tall, 7.5, shaft))


## Where an old mineshaft and the sewer found each other.
func _build_cave() -> void:
	var root := Node3D.new()
	root.name = "Cave"
	# Along the culvert: the rock runs out along its -Z, which is our +X.
	root.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(CULVERT_END, CAVE_Y, MAIN_Z))
	add_child(root)
	_rock = RockKit.tunnel(root, CAVE_LONG, _cave_shape, 420, [PIT], true)
	RockKit.pit(root, _rock, PIT, PIT_DEEP, 421)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4200
	# Rocks and the wall's own brick, where it came through.
	var rocks: Array = []
	for i in 30:
		var d := rng.randf_range(2.5, 20.5)
		var side := -1.0 if i % 2 == 0 else 1.0
		var foot := _rock.wall(d, side, 0.1).origin
		var size := rng.randf_range(0.25, 1.1)
		rocks.append([foot + Vector3(-side * rng.randf_range(0.0, size * 0.6), size * 0.2, 0.0), size])
	RockKit.boulders(root, "Rubble", rocks, rng)
	SewerKit.nest(self, cave(NEST_AT.x, NEST_AT.y), 1.9, rng)
	SewerKit.nest(self, cave(-3.4, 10.2), 0.8, rng)
	SewerKit.nest(self, cave(4.4, 11.6), 0.9, rng)
	for spec: Array in [[-4.6, 7.0, 26, 1.5], [5.2, 9.6, 30, 1.5], [-5.6, 14.6, 34, 1.7], [4.8, 17.6, 28, 1.5], [-3.4, 20.2, 20, 1.2], [3.6, 31.2, 26, 1.3]]:
		SewerKit.glowcaps(self, cave(spec[0], spec[1]), spec[2], rng, spec[3], 0.7)
	_build_old_workings(root)
	SewerKit.fill(self, cave(0.0, 9.0, 3.2), 5.0, 14.0, Color(0.42, 0.72, 0.66))
	SewerKit.fill(self, cave(0.0, 18.0, 3.2), 5.0, 14.0, Color(0.42, 0.72, 0.66))
	SewerKit.fill(self, cave(0.0, 30.0, 2.6), 3.0, 11.0, Color(0.42, 0.72, 0.66))
	# What light there is comes up the shaft.
	for spec: Array in [[Vector3(CULVERT_END + 26.0, CAVE_Y - 7.0, MAIN_Z), 5.0, 16.0], [Vector3(CULVERT_END + 26.0, CAVE_Y - 20.0, MAIN_Z), 7.0, 18.0]]:
		var glow := OmniLight3D.new()
		glow.light_color = Color(0.16, 0.62, 0.6)
		glow.light_energy = spec[1]
		glow.omni_range = spec[2]
		glow.position = spec[0]
		add_child(glow)
	var deep := MeshBatch.new()
	deep.box_at(MegablockKit.flat(Color(0.004, 0.012, 0.013), 1.0), Vector3(12.0, 0.2, 16.0), Vector3(CULVERT_END + 26.0, CAVE_Y - PIT_DEEP + 1.0, MAIN_Z), false)
	deep.build(self, "Deep", false)
	SewerKit.mist(self, cave(0.0, 26.0, -5.0), Vector3(3.0, 2.0, 4.0), 16, 0.07)
	SewerKit.mist(self, cave(0.0, 12.0, 0.4), Vector3(6.0, 0.3, 4.0), 12)
	# The next door, on the far side of it.
	SewerKit.numbered_door(self, Transform3D(Basis(Vector3.UP, -PI / 2.0), cave(0.0, CAVE_LONG - 1.1)), "B-0000420")


## Pit props, and rails that go over the edge.
func _build_old_workings(root: Node3D) -> void:
	var timber := MegablockKit.flat(Color(0.2, 0.15, 0.1), 0.95)
	var iron := SewerKit.iron()
	var batch := MeshBatch.new()
	for spec: Array in [[19.0, 0.04, 0.0], [21.6, -0.1, 0.12], [30.8, 0.03, 0.0]]:
		var d: float = spec[0]
		var here := _cave_shape(d)
		var half := minf(here.y - 0.7, 3.2)
		for s: float in [-1.0, 1.0]:
			batch.box(timber, Vector3(0.26, 3.4, 0.26), Transform3D(Basis(Vector3.BACK, s * 0.06 + float(spec[2])), Vector3(here.x + s * half, 1.65, -d)))
		batch.box(timber, Vector3(half * 2.0 + 0.7, 0.28, 0.3), Transform3D(Basis(Vector3.BACK, spec[1]), Vector3(here.x, 3.4, -d)), false)
	for x: float in [-0.42, 0.42]:
		batch.rod(iron, 0.035, Vector3(x, 0.07, -17.6), Vector3(x, 0.07, -PIT.x))
		batch.rod(iron, 0.035, Vector3(x, 0.07, -PIT.x), Vector3(x * 1.1, -0.5, -PIT.x - 1.5), true)
		batch.rod(iron, 0.035, Vector3(x * 1.1, -0.5, -PIT.x - 1.5), Vector3(x * 1.4, -2.2, -PIT.x - 2.4), true)
		batch.rod(iron, 0.035, Vector3(x, 0.07, -PIT.y), Vector3(x, 0.07, -CAVE_LONG + 2.0))
	for k in 6:
		batch.box(timber, Vector3(1.3, 0.07, 0.2), Transform3D(Basis(Vector3.UP, 0.05 * sin(k * 2.0)), Vector3(0.0, 0.03, -17.8 - k * 0.8)), false)
	# A baulk across the edge, and rungs going down past it.
	var wide := _cave_shape(PIT.x).y
	batch.box(timber, Vector3(wide * 2.0, 0.3, 0.3), Transform3D(Basis(Vector3.BACK, 0.02), Vector3(0.0, 0.62, -PIT.x + 0.45)))
	for x: float in [-2.8, 0.0, 2.8]:
		batch.box(timber, Vector3(0.24, 0.7, 0.24), Transform3D(Basis.IDENTITY, Vector3(x, 0.32, -PIT.x + 0.45)))
	batch.build(root, "OldWorkings")
	SewerKit.keep_back(self, cave(-wide - 1.0, PIT.x - 0.45), cave(wide + 1.0, PIT.x - 0.45))


# --- Things to use ------------------------------------------------------------------------------------

func _add_wheels() -> void:
	for id: String in WHEELS:
		var spec: Array = WHEELS[id]
		var wheel := SluiceWheel.new()
		wheel.name = id.to_pascal_case() + "Wheel"
		wheel.label = spec[2]
		wheel.position = spec[0]
		wheel.rotation_degrees.y = spec[1]
		add_child(wheel)
		wheels[id] = wheel
		if (state.get("wheels", {}) as Dictionary).has(id):
			wheel.set_open()
		wheel.opened.connect(_on_wheel.bind(id))


func _add_stashes() -> void:
	_stash("filter", "ration tin", "A flusher's ration tin, dry inside. They built these to last. The flushers, less so.", Vector3(-3.8, 0.0, -20.6), {"canned_food": 1, "kaff_can": 2, "bandage_roll": 1})
	GrimeKit.model(self, "metal_tool_chest", Vector3(-3.8, 0.0, -20.6), -90.0)
	_stash("pumps", "pump-man's locker", "Steel, grey, and dented from the inside by somebody in a temper. SHIFT B is stencilled on it.", Vector3(11.0, 0.0, -17.7), {"batteries": 1, "medkit": 1, "imperial_kin": 14, "lockpick": 2}, true, 1)
	GrimeKit.model(self, "old_military_crate", Vector3(11.0, 0.0, -17.7), 0.0)
	_stash("channel", "drowned strongbox", "It's been at the bottom of the main for years. Somebody threw it in. Nobody throws a strongbox in empty.", Vector3(-27.6, BED, -13.2), {"imperial_kin": 38, "wrist_chrono": 1, "copper_coil": 1}, true, 2)
	GrimeKit.model(self, "old_military_crate", Vector3(-27.6, BED, -13.2), 65.0, 1.0, true, "b")
	_stash("nest", "flusher's satchel", "Waxed canvas, chewed at the corners. There's a name inked inside the flap: HANA, B SHIFT.", cave(3.0, 16.4), {"pipe_wrench": 1, "imperial_kin": 22, "bandage_roll": 2, "brass_lighter": 1})
	var bag := MeshBatch.new()
	var canvas := FurnitureKit.cloth(Color(0.34, 0.29, 0.18))
	bag.bevel_box(canvas, Vector3(0.5, 0.3, 0.2), Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.UP, 0.4), cave(3.0, 16.4, 0.14)), 0.05, false)
	bag.bevel_box(canvas, Vector3(0.48, 0.05, 0.24), Transform3D(Basis(Vector3.RIGHT, -0.2) * Basis(Vector3.UP, 0.4), cave(3.0, 16.4, 0.3)), 0.02, false)
	bag.build(self, "Satchel", false)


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
	var size := Vector3(1.5, 2.2, 1.2)
	_notice("Try the door", "B-0000418. No handle this side, and it's warm. The one you came in by was 417. Whoever started counting didn't start here.", Vector3(7.5, 0.0, NEAR_WALL - 0.6), size)
	_notice("Try the door", "B-0000419. It's been welded shut, neatly, all the way round. The weld's on the inside.", Vector3(-23.0, 0.0, NEAR_WALL - 0.6), size)
	_notice("Look up the raise", "A round hole, rungs, and cold air coming down it. The dirt on them's fresh, from big boots, one careful pair after another. Somebody's chalked 41 on the wall and an arrow, for the ones behind.", Vector3(-28.2, 0.0, NEAR_WALL - 0.6), size)
	_notice("Look over the edge", "An old shaft, much older than the sewer. The rails go straight over. There are rungs a long way down, and lights that might be mushrooms, and past those it opens out into something with no walls at all. There's a door across from you, and no way to it. Not from up here.", cave(0.0, PIT.x - 1.3), Vector3(2.4, 2.2, 5.0))


## Something to press E on and read.
func _notice(label: String, words: String, pos: Vector3, size: Vector3) -> AreaDoor:
	var spot := AreaDoor.new()
	spot.name = label.to_pascal_case()
	spot.label = label
	spot.locked_message = words
	spot.position = pos
	spot.size = size
	add_child(spot, true)
	return spot


func _add_sounds() -> void:
	SewerKit.sound(self, "fall_loop", Vector3(MAIN.x + 1.0, -0.6, MAIN_Z), 0.0, 34.0, true)
	for x: float in [-14.0, 6.0, 26.0]:
		SewerKit.sound(self, "flow_loop", Vector3(x, -1.0, MAIN_Z), -7.0, 24.0, true)


# --- The rats --------------------------------------------------------------------------------------------

func _build_navigation() -> void:
	_nav_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_nav_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_nav_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_nav_map, true)
	_nav_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_nav_region, _nav_map)
	NavigationServer3D.region_set_transform(_nav_region, global_transform)
	var bounds := AABB(Vector3(MAIN.x, BED - 0.5, FILTER.position.y - 0.5), Vector3(CULVERT_END + PIT.x - MAIN.x, 4.6, 30.0))
	NavigationServer3D.region_set_navigation_mesh(_nav_region, NpcNavigation.bake_mesh(self, bounds))


func _add_nest_rats() -> void:
	if mother:
		return
	for id: String in NEST_RATS:
		var spot: Vector2 = NEST_RATS[id][0]
		_add_rat(id, cave(spot.x, spot.y, 0.05), Vector3(-0.4, 0.0, signf(spot.x)), "nest", NEST_RATS[id][1])
	mother = _add_rat(MOTHER, cave(NEST_AT.x, NEST_AT.y, 0.05), Vector3.LEFT, "nest", MOTHER_LEVEL)


func _add_rat(id: String, at: Vector3, facing: Vector3, nest: String, level: int) -> SubRat:
	var rat := SubRat.new()
	rat.name = id
	rat.home = to_global(at)
	rat.home_facing = global_basis * facing
	rat.nest = "sewers_" + nest
	rat.level = level
	rat.nav_map = _nav_map
	rat.position = at
	if id == MOTHER:
		rat.title = "Brood Mother"
		rat.bulk = MOTHER_BULK
		rat.build = MOTHER_BUILD
		rat.gnawing = false
	add_child(rat)
	rats.append(rat)
	rat.faded.connect(_note_body.bind(rat))
	var dead: Dictionary = state.get("dead", {})
	if dead.has(id):
		rat.load_state({"position": to_global(dead[id]["position"]), "facing": dead[id]["facing"], "faded": dead[id].get("faded", false)})
		return rat
	rat.add_to_group(GameMusic.ENEMY_GROUP)
	rat.defeated.connect(_on_defeated.bind(rat))
	if _player:
		rat.bind(_player, _player.get("stats"))
	return rat


func _on_defeated(rat: SubRat) -> void:
	_note_body(rat)
	if rat == mother:
		DialogueState.set_flag("sewers_nest")
		nest_cleared.emit()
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

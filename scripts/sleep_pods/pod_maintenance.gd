class_name PodMaintenance
extends Node3D
## The maintenance bay across the service corridor from the sleep pod shop:
## where the pods' lighting circuit comes through, and where two Sub-Rats
## (SubRat) have moved in. They've come up through a broken drain in the
## corner, made a nest of shredded sheathing, and chewed the lighting run
## through in two places (ChewedCable).
##
## One of the walk-in back rooms (BackOfHouse.BACK_ROOMS, "cable_bay"): the
## node is the middle of its floor, with the door in from the corridor at
## (0.5, -4) and the door out to the back lane at (3.5, 4). The room's shell,
## ceiling and main light come from BackOfHouse; it dresses the west half.
## BadWiringQuest runs what happens here.

const GROUP := "pod_maintenance"
const HALF := Vector2(5.55, 4.05)
const TRAY_HEIGHT := 2.35
## Each rat's place: where it gnaws, and which way it faces there.
const RATS: Array = [
	[Vector3(-1.9, 0.0, 3.05), Vector3(0.0, 0.0, 1.0)],
	[Vector3(-4.62, 0.0, 0.1), Vector3(-1.0, 0.0, 0.0)],
]
const NEST := "pod_maintenance"
const DRAIN := Vector3(-4.3, 0.0, 2.75)

var rats: Array[SubRat] = []
var cables: Array[ChewedCable] = []

var _nav_map := RID()
var _nav_region := RID()


static func find(tree: SceneTree) -> PodMaintenance:
	return tree.get_first_node_in_group(GROUP) as PodMaintenance if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	var batch := MeshBatch.new()
	_build_plant(batch)
	_build_run(batch)
	_build_drain(batch)
	batch.build(self, "Plant")
	_add_cables()
	_dress()
	_add_rats.call_deferred()


func _exit_tree() -> void:
	for rid: RID in [_nav_region, _nav_map]:
		if rid.is_valid():
			NavigationServer3D.free_rid(rid)
	_nav_region = RID()
	_nav_map = RID()


func rats_alive() -> int:
	var count := 0
	for rat in rats:
		count += int(not rat.is_dead())
	return count


## True if `point` (world space) is inside the bay.
func has_point(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < HALF.x and absf(local.z) < HALF.y and local.y > -1.0 and local.y < 4.0


# --- Fittings --------------------------------------------------------------------------

## The transformer and switchgear along the corridor wall.
func _build_plant(batch: MeshBatch) -> void:
	var green := MegablockKit.metal_panel(Color(0.27, 0.36, 0.33))
	var dark := MegablockKit.metal_panel(Color(0.2, 0.2, 0.21))
	var hazard := MegablockKit.hazard_stripes()
	var at := Vector3(-3.9, 0.0, -HALF.y + 0.62)
	batch.bevel_box(green, Vector3(2.0, 1.75, 1.0), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.0, 0.0)), 0.04)
	batch.box(dark, Vector3(2.1, 0.13, 1.1), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.065, 0.0)), false)
	batch.box(hazard, Vector3(2.02, 0.12, 1.02), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.24, 0.0)), false)
	for i in 9:  # Cooling fins.
		batch.box(dark, Vector3(0.03, 1.1, 0.1), Transform3D(Basis.IDENTITY, at + Vector3(-0.72 + i * 0.18, 1.1, 0.53)), false)
	for i in 3:  # Insulators, with the feed coming off them.
		var post := at + Vector3(-0.6 + i * 0.6, 1.88, 0.0)
		for k in 3:
			batch.cylinder(MegablockKit.flat(Color(0.34, 0.16, 0.1), 0.25), 0.09 - k * 0.012, 0.06, Transform3D(Basis.IDENTITY, post + Vector3(0.0, 0.05 + k * 0.085, 0.0)), true)
		batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.06), 0.6), 0.025, post + Vector3(0.0, 0.3, 0.0), Vector3(post.x, BackOfHouse.ROOM_CEILING, post.z))
	# Breaker cabinets by the door, one hanging open.
	for i in 2:
		var cab := Vector3(-1.95 + i * 0.86, 0.0, -HALF.y + 0.26)
		batch.box(dark, Vector3(0.8, 1.9, 0.5), Transform3D(Basis.IDENTITY, cab + Vector3(0.0, 0.95, 0.0)))
		batch.box(MegablockKit.metal_panel(Color(0.42, 0.43, 0.4)), Vector3(0.74, 1.8, 0.03), Transform3D(Basis(Vector3.UP, 0.0 if i == 0 else 1.9), cab + (Vector3(0.0, 0.97, 0.265) if i == 0 else Vector3(0.52, 0.97, 0.6))), false)
		for k in 5:
			for j in 4:
				if i == 1:
					batch.box(MegablockKit.flat(Color(0.08, 0.08, 0.09), 0.5), Vector3(0.12, 0.2, 0.05), Transform3D(Basis.IDENTITY, cab + Vector3(-0.26 + j * 0.17, 0.5 + k * 0.27, 0.26)), false)
					batch.box(MegablockKit.glow(Color(1.0, 0.25, 0.1) if (k * 4 + j) % 3 == 0 else Color(0.3, 1.0, 0.4), 2.0), Vector3(0.025, 0.012, 0.01), Transform3D(Basis.IDENTITY, cab + Vector3(-0.26 + j * 0.17, 0.62 + k * 0.27, 0.288)), false)


## The lighting run: a cable tray round two walls, loaded with cable, with
## drops into junction boxes at each end of the chewed lengths.
func _build_run(batch: MeshBatch) -> void:
	var tray := MegablockKit.metal_panel(Color(0.36, 0.36, 0.35))
	var y := TRAY_HEIGHT
	var back := HALF.y - 0.24
	var west := -HALF.x + 0.24
	batch.box(tray, Vector3(HALF.x + 2.3, 0.04, 0.4), Transform3D(Basis.IDENTITY, Vector3(-HALF.x / 2.0 + 1.15, y, back)), false)
	batch.box(tray, Vector3(0.4, 0.04, HALF.y * 2.0), Transform3D(Basis.IDENTITY, Vector3(west, y, 0.0)), false)
	var colors: Array[Color] = [ChewedCable.SHEATH, Color(0.07, 0.07, 0.08), Color(0.5, 0.42, 0.1), Color(0.09, 0.16, 0.34), Color(0.4, 0.07, 0.06), Color(0.07, 0.07, 0.08)]
	for i in colors.size():
		var cable := MegablockKit.flat(colors[i], 0.6)
		var off := -0.15 + i * 0.06
		batch.rod(cable, 0.028, Vector3(west - off, y + 0.05, back - off), Vector3(2.2, y + 0.05, back - off), true)
		batch.rod(cable, 0.028, Vector3(west - off, y + 0.05, back - off), Vector3(west - off, y + 0.05, -HALF.y + 0.05), true)
	for x: float in [-3.6, -0.4, 1.8]:
		batch.box(tray, Vector3(0.05, 0.3, 0.42), Transform3D(Basis.IDENTITY, Vector3(x, y - 0.12, back)), false)
	# Drops down the walls to where each chewed run begins and ends.
	var orange := MegablockKit.flat(ChewedCable.SHEATH, 0.6)
	var box := MegablockKit.metal_panel(Color(0.4, 0.42, 0.4))
	for x: float in [-3.1, -0.7]:
		batch.rod(orange, 0.035, Vector3(x, y, HALF.y - 0.12), Vector3(x, 0.9, HALF.y - 0.12))
		batch.box(box, Vector3(0.3, 0.34, 0.18), Transform3D(Basis.IDENTITY, Vector3(x, 0.78, HALF.y - 0.1)), false)
	for z: float in [-1.15, 1.35]:
		batch.rod(orange, 0.035, Vector3(-HALF.x + 0.12, y, z), Vector3(-HALF.x + 0.12, 0.9, z))
		batch.box(box, Vector3(0.18, 0.34, 0.3), Transform3D(Basis.IDENTITY, Vector3(-HALF.x + 0.1, 0.78, z)), false)
	var stencil := Label3D.new()
	stencil.text = "LIGHTING  -  SLEEP PODS\nDO NOT ISOLATE"
	stencil.font_size = 40
	stencil.pixel_size = 0.0042
	stencil.modulate = Color(0.85, 0.8, 0.6)
	stencil.outline_size = 0
	stencil.double_sided = false
	stencil.position = Vector3(-1.9, 1.75, HALF.y - 0.012)
	stencil.rotation.y = PI
	add_child(stencil)


## The way they came up: a slab of floor heaved aside over a drain, and the
## wall cracked above it.
func _build_drain(batch: MeshBatch) -> void:
	var concrete := MegablockKit.concrete()
	batch.cylinder(MegablockKit.flat(Color(0.012, 0.012, 0.014), 1.0), 0.62, 0.012, Transform3D(Basis.IDENTITY, DRAIN + Vector3(0.0, 0.008, 0.0)), true, false, 20)
	for i in 11:
		var a := i * TAU / 11.0
		var size := Vector3(0.3 + 0.12 * sin(i * 2.3), 0.09, 0.22 + 0.06 * cos(i * 1.7))
		var turn := Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.25 + 0.2 * sin(i * 3.1))
		batch.box(concrete, size, Transform3D(turn, DRAIN + Vector3(cos(a), 0.0, sin(a)) * 0.7 + Vector3(0.0, 0.05, 0.0)), false)
	batch.box(concrete, Vector3(1.1, 0.12, 0.8), Transform3D(Basis(Vector3.BACK, 0.7) * Basis(Vector3.UP, 0.4), DRAIN + Vector3(-0.72, 0.42, 0.35)), false)
	# Rebar bent up out of the edge.
	for i in 4:
		var foot := DRAIN + Vector3(0.45 - i * 0.12, 0.04, -0.42 + i * 0.07)
		batch.rod(MegablockKit.rusted_metal(), 0.012, foot, foot + Vector3(0.16, 0.22 + 0.05 * i, -0.08), true)


func _add_cables() -> void:
	var back := ChewedCable.new()
	back.name = "ChewedCable1"
	back.position = Vector3(-1.9, 0.0, HALF.y - 0.16)
	back.reach = Vector2(-1.1, 1.1)
	add_child(back)
	cables.append(back)
	var west := ChewedCable.new()
	west.name = "ChewedCable2"
	west.position = Vector3(-HALF.x + 0.16, 0.0, 0.1)
	# Its wall (+Z) is the west one.
	west.rotation.y = -PI / 2.0
	west.reach = Vector2(-1.15, 1.15)
	add_child(west)
	cables.append(west)


## The nest: a drift of shredded sheathing, rag and paper round the hole,
## bones and tins, and droppings of a size you'd rather not think about.
func _dress() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6606
	var batch := MeshBatch.new()
	var shreds: Array[Material] = [MegablockKit.flat(ChewedCable.SHEATH * 1.3, 0.95), MegablockKit.flat(Color(0.1, 0.1, 0.1), 0.95), MegablockKit.flat(Color(0.5, 0.46, 0.36), 0.95), MegablockKit.flat(Color(0.32, 0.27, 0.22), 0.95), MegablockKit.flat(Color(0.14, 0.18, 0.3), 0.95)]
	for i in 210:
		var a := rng.randf() * TAU
		var r := 0.75 + absf(rng.randfn(0.0, 0.32))
		var at := DRAIN + Vector3(cos(a) * r, 0.0, sin(a) * r * 0.8)
		if absf(at.x) > HALF.x - 0.1 or at.z > HALF.y - 0.1:
			continue
		var pile := maxf(0.24 - absf(r - 0.95) * 0.5, 0.01)
		at.y = rng.randf() * pile
		var turn := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf() * TAU, rng.randf_range(-0.5, 0.5)))
		batch.box(shreds[rng.randi() % shreds.size()], Vector3(rng.randf_range(0.08, 0.26), 0.01, rng.randf_range(0.014, 0.04)), Transform3D(turn, at), false)
	var bone := MegablockKit.flat(Color(0.72, 0.68, 0.56), 0.7)
	for i in 9:
		var at := DRAIN + Vector3(rng.randf_range(0.4, 1.7), 0.02, rng.randf_range(-1.4, 0.3))
		var along := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized() * rng.randf_range(0.05, 0.11)
		batch.rod(bone, 0.009, at - along, at + along, true)
		for end: float in [-1.0, 1.0]:
			batch.box(bone, Vector3.ONE * 0.026, Transform3D(Basis(Vector3.UP, i), at + along * end), false)
	var dropping := MegablockKit.flat(Color(0.05, 0.042, 0.035), 0.8)
	for i in 34:
		batch.box(dropping, Vector3(0.022, 0.02, 0.06), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(rng.randf_range(-5.2, 0.6), 0.01, rng.randf_range(-2.4, 3.6))), false)
	batch.build(self, "Nest", false)
	GrimeKit.model(self, "can_rusted", DRAIN + Vector3(1.3, 0.0, -0.5), 40.0, 1.0, false)
	GrimeKit.model(self, "can_rusted", DRAIN + Vector3(0.9, 0.0, -1.1), 190.0, 1.0, false)
	MegablockKit.barrel(self, Vector3(4.8, 0.0, -3.1), 30.0)
	MegablockKit.crate(self, Vector3(4.7, 0.0, -1.7), 12.0, "plastic")
	MegablockKit.decal(self, "puddle", DRAIN + Vector3(1.2, 0.0, -0.8), Vector3(2.4, 0.0, 1.8), 30.0)
	MegablockKit.decal(self, "oil", Vector3(-3.6, 0.0, -2.1), Vector3(2.2, 0.0, 1.4), 10.0)
	MegablockKit.decal(self, "scorch", Vector3(-1.9, 0.0, 3.5), Vector3(1.4, 0.0, 1.0), 0.0)
	var tag := Label3D.new()
	tag.text = "MAINTENANCE\nN-0  CABLE BAY"
	tag.font_size = 44
	tag.pixel_size = 0.0045
	tag.modulate = Color(0.9, 0.84, 0.6)
	tag.outline_size = 0
	tag.double_sided = false
	# On the corridor side, beside the door.
	tag.position = Vector3(BackOfHouse.ROOM_DOOR_IN - 1.6, 1.9, -HALF.y - 0.615)
	tag.rotation.y = PI
	add_child(tag)


# --- The rats ----------------------------------------------------------------------------

func _add_rats() -> void:
	var level := get_parent()
	while level and not level is Megablock:
		level = level.get_parent()
	if level == null:
		return
	_build_navigation(level as Node3D)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	for i in RATS.size():
		var rat := SubRat.new()
		rat.name = "SubRat%d" % (i + 1)
		rat.home = to_global(RATS[i][0])
		rat.home_facing = global_basis * (RATS[i][1] as Vector3)
		rat.nest = NEST
		rat.nav_map = _nav_map
		rat.position = rat.home
		rat.add_to_group(GameMusic.ENEMY_GROUP)
		level.add_child(rat)
		if player:
			rat.bind(player, player.get("stats"))
		var bar := EnemyHealthBar.new()
		bar.name = "SubRatBar%d" % (i + 1)
		bar.row = i
		level.add_child(bar)
		bar.bind(rat)
		rats.append(rat)


## Floor for rats: the bay, the corridor outside, the shop and the lane.
func _build_navigation(level: Node3D) -> void:
	var centre := global_position
	var bounds := AABB(centre - Vector3(18.0, 0.5, 18.0), Vector3(36.0, 2.5, 36.0))
	_nav_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_nav_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_nav_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_nav_map, true)
	_nav_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_nav_region, _nav_map)
	NavigationServer3D.region_set_navigation_mesh(_nav_region, NpcNavigation.bake_mesh(level, bounds, 0.5))

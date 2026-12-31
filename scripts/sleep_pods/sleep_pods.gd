class_name SleepPods
extends Node3D
## Crake's Sleep Pods: a small shop on the north concourse where you can rent
## a bed in a drawer. Built like the Pawn Brokers (the node on the front
## line, centred, concourse toward -Z, the unit running back to +Z) and in
## place of one of the empty units.
##
## It was No. 4 cold store once, and most of it still is: rusting enamel, lagged
## pipes with ice on them, a drain down the floor. Crake painted 引出し宿
## ("drawer inn") over the sign. PodKit has the parts, and PodNeon is the
## sleeper in lights over the door.
##
## Inside: a bank of fifteen pods (SleepPod) down the right-hand wall, a
## counter on the left with Wendel Crake behind it (NpcCast, post "pods"),
## a rack for everybody's boots with a board of lamps over the bench that says
## which pods are taken, and a shutter at the back onto the service corridor. Outside, a Kronos
## King with a bat minds the door, one of three who take turns (PodGuard). It never shuts: curfew is when
## people want a bed.
##
## Renting: Crake's conversation takes the Kin and calls dialogue_action(),
## which picks you one of the pods free at the time (others come and go) and
## puts its number in his next line. The pod's yours for one sleep
## (PodSleep).
##
## The lights in the pods stutter until the wiring behind the shop is mended
## (PodMaintenance, BadWiringQuest); set_lights_fixed() steadies them.

const GROUP := "sleep_pods"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 2
const SLOT := 0
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
const DOOR := Vector2(-1.9, -0.3)
const DOOR_HEIGHT := 2.6
const WINDOWS: Array[Vector2] = [Vector2(-3.4, -2.4), Vector2(0.4, 3.5)]
const WINDOW_Y := Vector2(0.75, 2.6)
## The bank of pods: its face, its rows and columns.
const BANK_X := 1.8
const ROWS := 3
const COLUMNS := 5
const BANK_Z := 2.05
const PITCH := Vector2(1.22, 0.94)
const PLINTH := 0.24
const COUNTER_Z := 4.5
const COUNTER_X := Vector2(-3.7, -0.85)
const BACK_DOOR := Vector2(-0.6, 1.0)
const BACK_DOOR_HEIGHT := 2.5
## The pod that's been out of order since before anyone can remember.
const BROKEN_POD := 7
## How many pods are free: by day, and through curfew.
const FREE_BY_DAY := Vector2i(4, 8)
const FREE_AT_NIGHT := Vector2i(2, 4)
const LIGHT := Color(0.42, 0.58, 1.0)
## How brightly the pods' windows glow.
const GLOW := 1.1
const PANE_GLOW := 0.62
## The signs that are on the pods' wiring, lit: how much each glows.
const RULES_GLOW := 0.5
## How far out over the aisle a drawer comes.
const DRAWER_LINE := BANK_X - SleepPod.TRAVEL - 0.05
const AISLE_LIGHT := 3.4
const PRICE := 10
const TERMINAL := "PODS 15\nIN USE\nLIGHTS %s"
const FRIEND_PRICE := 5
## DialogueState flags the conversation reads.
const FLAG_RENTED := "pod_rented"
const FLAG_FRIEND := "pods_friend"
## Beyond this from the player the lights don't bother to flicker (m).
const FLICKER_DISTANCE := 34.0

@export var frontage_height := Megablock.CEILING

var pods: Array[SleepPod] = []
## The pod you've paid for, or null.
var rented: SleepPod
var lights_fixed := false
var back_shutter: RollerShutter
## Whoever's on the door just now, or was when it was left empty.
var guard: PodGuard
var rota: GuardRota

## Pods with one of the townsfolk in them (NpcRoutine), who keep them till
## they get up.
var _guests: Array[SleepPod] = []
var _rng := RandomNumberGenerator.new()
var _concrete: Material
var _dark: Material
## Three circuits, so the pods don't all blink together.
var _glows: Array[StandardMaterial3D] = []
## The pods' windows, on the same three.
var _panes: Array[StandardMaterial3D] = []
## The lit rules over the bank, on the second.
var _rules: StandardMaterial3D
var _enamel: Material
var _levels: Array[float] = [1.0, 1.0, 1.0]
var _next_blink: Array[float] = [0.4, 1.1, 0.2]
var _blink: Array[float] = [0.0, 0.0, 0.0]
var _aisle_light: OmniLight3D
## What the terminal on the counter says.
var _readout: Label3D
var _last_hour := -1


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X, for keeping rubbish out of its door.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


static func find(tree: SceneTree) -> SleepPods:
	return tree.get_first_node_in_group(GROUP) as SleepPods if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	add_to_group(SaveGame.GROUP)
	_rng.randomize()
	_concrete = MegablockKit.old_concrete()
	_dark = MegablockKit.metal_panel(Color(0.2, 0.2, 0.22))
	_enamel = FurnitureKit.paint(PodKit.ENAMEL)
	for i in 3:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.5, 0.6, 0.8)
		glow.emission_enabled = true
		glow.emission = LIGHT
		glow.emission_energy_multiplier = GLOW
		_glows.append(glow)
		var pane := PodKit.pane_material()
		pane.emission_energy_multiplier = PANE_GLOW
		_panes.append(pane)
	_rules = PodKit.painted("rules", RULES_GLOW).duplicate() as StandardMaterial3D
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Fascia", _build_fascia], ["Shell", _build_shell], ["Back", _build_back_wall], ["Bank", _build_bank], ["Plant", _build_plant], ["Counter", _build_counter], ["Linen", _build_linen], ["Lobby", _build_lobby]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_board()
	_build_filth()
	_build_lights()
	_place_clerk()
	_fill_pods()
	_add_guard.call_deferred()
	_bind_clock.call_deferred()


# --- Renting --------------------------------------------------------------------

## Called by DialogueBox for a choice with "do". Returns the node to go to
## next, or "" to follow the choice's own.
func dialogue_action(action: String, player: Node) -> String:
	if action != "rent_pod":
		return ""
	var pod := assign()
	if pod == null:
		return "pods_full"
	if player.has_signal("message"):
		player.message.emit("%s is yours for one sleep" % pod.title())
	return ""


## Picks you a free pod and lights its lamp blue.
func assign() -> SleepPod:
	if rented:
		return rented
	var free: Array[SleepPod] = []
	for pod in pods:
		if pod.status == SleepPod.Status.VACANT:
			free.append(pod)
	if free.is_empty():
		return null
	rented = free[_rng.randi_range(0, free.size() - 1)]
	rented.status = SleepPod.Status.YOURS
	DialogueState.set_flag(FLAG_RENTED)
	DialogueState.words["pod"] = str(rented.number)
	DialogueState.words["pod_where"] = where_is(rented)
	return rented


## You've had your sleep: the pod goes back on the board.
func check_out() -> void:
	if rented:
		rented.status = SleepPod.Status.VACANT
	rented = null
	DialogueState.clear_flag(FLAG_RENTED)


func save_key() -> String:
	return "sleep_pods"


func save_state() -> Dictionary:
	return {"rented": rented.number if rented else 0, "lights_fixed": lights_fixed}


## The other pods' sleepers come and go anyway; yours has to be yours.
func load_state(state: Dictionary) -> void:
	var number: int = state["rented"]
	if number >= 1 and number <= pods.size():
		rented = pods[number - 1]
		rented.status = SleepPod.Status.YOURS
	if state["lights_fixed"]:
		set_lights_fixed()


## A drawer for one of the townsfolk, near the floor, or null if there isn't
## one. It never costs you a bed: with only a couple free, they get one
## somebody has just left instead.
func check_in_guest() -> SleepPod:
	var wanted := SleepPod.Status.VACANT if free_count() > FREE_AT_NIGHT.x else SleepPod.Status.OCCUPIED
	for row in ROWS - 1:  # Nobody climbs to the top one if they can help it.
		var picks: Array[SleepPod] = []
		for pod in pods:
			if (pod.number - 1) % ROWS == row and pod.status == wanted and pod not in _guests:
				picks.append(pod)
		if not picks.is_empty():
			var pod: SleepPod = picks[_rng.randi_range(0, picks.size() - 1)]
			pod.status = SleepPod.Status.OCCUPIED
			_guests.append(pod)
			return pod
	return null


func check_out_guest(pod: SleepPod) -> void:
	if pod in _guests:
		_guests.erase(pod)
		pod.status = SleepPod.Status.VACANT


func free_count() -> int:
	var count := 0
	for pod in pods:
		count += int(pod.status == SleepPod.Status.VACANT)
	return count


## "Bottom row, third along".
func where_is(pod: SleepPod) -> String:
	var index := pod.number - 1
	var row: String = ["Bottom", "Middle", "Top"][index % ROWS]
	var along: String = ["first", "second", "third", "fourth", "last"][index / ROWS]
	return "%s row, %s along" % [row, along]


func _bind_clock() -> void:
	var clock := HiveClock.find(get_tree())
	if clock:
		clock.time_changed.connect(_on_time_changed)


## People turn in and check out as the hours go by.
func _on_time_changed(hour: float) -> void:
	if int(hour) == _last_hour:
		return
	_last_hour = int(hour)
	var wanted := FREE_AT_NIGHT if HiveClock.curfew_at(hour) else FREE_BY_DAY
	for _i in 3:
		var pod := pods[_rng.randi_range(0, pods.size() - 1)]
		if pod in _guests:
			continue
		if pod.status == SleepPod.Status.VACANT and free_count() > wanted.x:
			pod.status = SleepPod.Status.OCCUPIED
		elif pod.status == SleepPod.Status.OCCUPIED and free_count() < wanted.y:
			pod.status = SleepPod.Status.VACANT


func _fill_pods() -> void:
	for pod in pods:
		pod.status = SleepPod.Status.OCCUPIED
	pods[BROKEN_POD - 1].status = SleepPod.Status.BROKEN
	while free_count() < 6:
		var pod := pods[_rng.randi_range(0, pods.size() - 1)]
		if pod.status == SleepPod.Status.OCCUPIED:
			pod.status = SleepPod.Status.VACANT


# --- The lights --------------------------------------------------------------------

func set_lights_fixed() -> void:
	lights_fixed = true
	for i in _glows.size():
		_set_level(i, 1.0)
	_aisle_light.light_energy = AISLE_LIGHT
	_readout.text = TERMINAL % "OK"


func _process(delta: float) -> void:
	if lights_fixed:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > FLICKER_DISTANCE:
		return
	# Mostly browned out, with fits of coming back on.
	for i in _glows.size():
		_next_blink[i] -= delta
		if _next_blink[i] <= 0.0:
			var fit := _rng.randf() < 0.7
			_next_blink[i] = _rng.randf_range(0.03, 0.14) if fit else _rng.randf_range(0.5, 1.8)
			_blink[i] = _rng.randf_range(0.5, 1.0) if _rng.randf() < 0.45 else _rng.randf_range(0.02, 0.16)
		_set_level(i, lerpf(_levels[i], _blink[i], 1.0 - exp(-delta * 45.0)))
	_aisle_light.light_energy = 0.3 + (AISLE_LIGHT - 0.3) * (_levels[0] + _levels[1] + _levels[2]) / 3.0


func _set_level(circuit: int, level: float) -> void:
	_levels[circuit] = level
	_glows[circuit].emission_energy_multiplier = 0.04 + GLOW * level
	_panes[circuit].emission_energy_multiplier = 0.03 + PANE_GLOW * level
	if circuit == 1:
		_rules.emission_energy_multiplier = 0.03 + RULES_GLOW * level
	for i in range(circuit, pods.size(), 3):
		pods[i].light_level = level


# --- Front ---------------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var h := frontage_height
	for span: Vector2 in [Vector2(-half, WINDOWS[0].x), Vector2(WINDOWS[0].y, DOOR.x), Vector2(DOOR.y, WINDOWS[1].x), Vector2(WINDOWS[1].y, half)]:
		_wall(batch, span.x, span.y, 0.0, h)
	_wall(batch, DOOR.x, DOOR.y, DOOR_HEIGHT, h)
	var z := FRONT_WALL / 2.0
	for window in WINDOWS:
		_wall(batch, window.x, window.y, 0.0, WINDOW_Y.x)
		_wall(batch, window.x, window.y, WINDOW_Y.y, h)
		var size := Vector2(window.y - window.x, WINDOW_Y.y - WINDOW_Y.x)
		var mid := Vector3((window.x + window.y) / 2.0, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, z)
		batch.box(FurnitureKit.glass(), Vector3(size.x, size.y, 0.03), Transform3D(Basis.IDENTITY, mid))
		for y: float in [WINDOW_Y.x, WINDOW_Y.y]:
			batch.box(_dark, Vector3(size.x + 0.2, 0.1, FRONT_WALL + 0.08), Transform3D(Basis.IDENTITY, Vector3(mid.x, y, z)), false)
		for x: float in [window.x, window.y]:
			batch.box(_dark, Vector3(0.1, size.y + 0.1, FRONT_WALL + 0.08), Transform3D(Basis.IDENTITY, Vector3(x, mid.y, z)), false)
	# A mullion in the big window.
	batch.box(_dark, Vector3(0.07, WINDOW_Y.y - WINDOW_Y.x, 0.1), Transform3D(Basis.IDENTITY, Vector3(1.2, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, z)), false)
	# The doorway: a rounded-off steel surround with a lit edge, like the
	# mouth of a pod.
	var mid_x := (DOOR.x + DOOR.y) / 2.0
	var trim := FurnitureKit.paint(Color(0.34, 0.37, 0.36))
	batch.box(trim, Vector3(DOOR.y - DOOR.x + 0.44, 0.22, 0.56), Transform3D(Basis.IDENTITY, Vector3(mid_x, DOOR_HEIGHT + 0.11, z)), false)
	for x: float in [DOOR.x - 0.11, DOOR.y + 0.11]:
		batch.box(trim, Vector3(0.22, DOOR_HEIGHT, 0.56), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, z)), false)
	for side: float in [-1.0, 1.0]:
		var corner := Vector3(mid_x + side * ((DOOR.y - DOOR.x) / 2.0 - 0.11), DOOR_HEIGHT - 0.11, z)
		batch.box(trim, Vector3(0.36, 0.12, 0.54), Transform3D(Basis(Vector3.BACK, -side * PI / 4.0), corner), false)
	batch.box(_glows[0], Vector3(DOOR.y - DOOR.x + 0.3, 0.05, 0.03), Transform3D(Basis.IDENTITY, Vector3(mid_x, DOOR_HEIGHT + 0.11, -0.1)), false)
	# Kick plates, and the cold store's own insulated panels up the piers.
	var plate := FurnitureKit.gunmetal()
	for span: Vector2 in [Vector2(-half, DOOR.x - 0.2), Vector2(DOOR.y + 0.2, half)]:
		batch.box(plate, Vector3(span.y - span.x, 0.62, 0.06), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 0.31, -0.03)), false)
	for span: Vector2 in [Vector2(-half, WINDOWS[0].x - 0.07), Vector2(WINDOWS[0].y + 0.07, DOOR.x - 0.23), Vector2(DOOR.y + 0.23, WINDOWS[1].x - 0.07), Vector2(WINDOWS[1].y + 0.07, half)]:
		var x := (span.x + span.y) / 2.0
		for k in 3:
			batch.bevel_box(_enamel, Vector3(span.y - span.x - 0.012, 0.8, 0.05), PodKit.at(x, 1.035 + k * 0.815, -0.032), 0.014, false)
			for side: float in [-1.0, 1.0]:
				for y: float in [-0.33, 0.33]:
					batch.cylinder(FurnitureKit.black_iron(), 0.014, 0.012, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x + side * ((span.y - span.x) / 2.0 - 0.05), 1.035 + k * 0.815 + y, -0.061)), true, false, 6)
	for window in WINDOWS:
		# Bars, for the hours Dozer's looking the other way.
		var bars := roundi((window.y - window.x) / 0.26)
		for k in range(1, bars):
			batch.rod(FurnitureKit.black_iron(), 0.011, Vector3(lerpf(window.x, window.y, float(k) / bars), WINDOW_Y.x, 0.02), Vector3(lerpf(window.x, window.y, float(k) / bars), WINDOW_Y.y, 0.02))
	# Its strip curtain's still up, what's left of it.
	StripCurtain.hang(self, Vector3(mid_x, DOOR_HEIGHT - 0.02, FRONT_WALL - 0.06), 0.0, DOOR.y - DOOR.x - 0.03, 1.0, 404)
	batch.box(FurnitureKit.steel(), Vector3(DOOR.y - DOOR.x, 0.06, 0.05), PodKit.at(mid_x, DOOR_HEIGHT - 0.03, FRONT_WALL - 0.06), false)


## The sign across the front, the sleeper in neon over it, and what still
## keeps the place cold bolted to the wall above.
func _build_fascia(batch: MeshBatch) -> void:
	var iron := FurnitureKit.black_iron()
	batch.bevel_box(FurnitureKit.gunmetal(), Vector3(WIDTH - 0.3, 1.58, 0.3), PodKit.at(0.0, 3.98, -0.33), 0.02, false)
	for y: float in [3.17, 4.8]:
		batch.bevel_box(iron, Vector3(WIDTH - 0.14, 0.09, 0.42), PodKit.at(0.0, y, -0.32), 0.012, false)
	for x: float in [-3.86, 3.86]:
		batch.bevel_box(iron, Vector3(0.09, 1.7, 0.4), PodKit.at(x, 3.98, -0.32), 0.012, false)
	batch.quad_from_sheet(PodKit.painted("sign", 0.4), Vector2(WIDTH - 0.44, 1.5), PodKit.at(0.0, 3.985, -0.487, 180.0), Rect2(0.0, 0.0, 1.0, 1.0))
	batch.box(_glows[0], Vector3(WIDTH - 0.7, 0.035, 0.05), PodKit.at(0.0, 3.11, -0.44), false)
	for x: float in [-2.9, 0.0, 2.9]:
		batch.rod(iron, 0.03, Vector3(x, 5.35, 0.0), Vector3(x, 4.82, -0.4))
	# 眠, "sleep", on a round lamp like a harvest moon.
	var facing := Basis(Vector3.RIGHT, PI / 2.0)
	var moon := Vector3(2.75, 6.45, -0.36)
	batch.cylinder(iron, 0.8, 0.2, Transform3D(facing, moon), true, false, 32)
	PodKit.paper(batch, "moon", Vector2(1.5, 1.5), PodKit.at(moon.x, moon.y, moon.z - 0.108, 180.0), 0.9)
	batch.rod(iron, 0.04, moon + Vector3(0.0, 0.7, 0.0), Vector3(moon.x, moon.y + 1.2, 0.0))
	batch.rod(iron, 0.05, moon, Vector3(moon.x, moon.y, 0.0))
	var neon := PodNeon.new()
	neon.name = "Neon"
	neon.position = Vector3(-0.75, 6.35, 0.0)
	neon.rotation.y = PI
	add_child(neon)
	# The cold comes down the wall, and in behind the sign.
	for x: float in [-3.45, -3.12]:
		PodKit.lagged_pipe(batch, Vector3(x, 4.8, -0.2), Vector3(x, frontage_height, -0.2), 0.09)
		for y: float in [5.6, 7.4, 9.2]:
			batch.box(iron, Vector3(0.26, 0.05, 0.22), PodKit.at(x, y, -0.11), false)
	GrimeKit.aircon_unit(self, Vector3(0.2, 7.6, 0.0), 180.0)


# --- Shell -----------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var x := -WIDTH / 2.0 + SIDE_WALL / 2.0
	var inner := WIDTH / 2.0 - SIDE_WALL
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, frontage_height / 2.0, FRONT_WALL + (DEPTH - FRONT_WALL) / 2.0)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Next door's wall is their colour, not ours.
	batch.box(_concrete, Vector3(0.03, INSIDE_HEIGHT, DEPTH - FRONT_WALL), PodKit.at(WIDTH / 2.0 - 0.015, INSIDE_HEIGHT / 2.0, (DEPTH + FRONT_WALL) / 2.0), false)
	# Tiled to head height, so it could be hosed down.
	var back := DEPTH - FRONT_WALL
	var middle := (DEPTH + FRONT_WALL) / 2.0
	batch.quad(BoozerKit.tiles(Color(0.36, 0.42, 0.38)), Vector2(back, 1.95), PodKit.at(-inner + 0.007, 0.975, middle, 90.0))
	batch.box(FurnitureKit.black_iron(), Vector3(0.05, 0.05, back), PodKit.at(-inner + 0.025, 1.97, middle), false)
	# Concrete, never quite dry, and a drain the length of the drawers.
	batch.box(BoozerKit.wet_floor(), Vector3(WIDTH - SIDE_WALL, 0.02, back), PodKit.at(SIDE_WALL / 2.0, 0.005, middle), false)
	var drain := COLUMNS * PITCH.x
	var drain_z := BANK_Z - PITCH.x / 2.0
	batch.box(MegablockKit.flat(Color(0.012, 0.014, 0.014), 0.4), Vector3(0.24, 0.014, drain), PodKit.at(1.5, 0.012, drain_z + drain / 2.0), false)
	for k in int(drain / 0.081):
		batch.box(FurnitureKit.gunmetal(), Vector3(0.28, 0.014, 0.035), PodKit.at(1.5, 0.02, drain_z + 0.04 + k * 0.081), false)
	# How far the drawers come out, in paint that feet have mostly had off.
	var yellow := MegablockKit.flat(Color(0.40, 0.29, 0.06), 0.8)
	var wear := RandomNumberGenerator.new()
	wear.seed = 15
	var z := drain_z
	while z < drain_z + drain:
		var dash := minf(wear.randf_range(0.12, 0.7), drain_z + drain - z)
		batch.box(yellow, Vector3(wear.randf_range(0.05, 0.075), 0.01, dash), PodKit.at(DRAWER_LINE, 0.0125, z + dash / 2.0), false)
		z += dash + wear.randf_range(0.02, 0.22)
	var underfoot := Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
	for spot: float in [3.0, 6.1]:
		PodKit.paper(batch, "mind_the_drawer", Vector2(1.5, 0.75), Transform3D(underfoot, Vector3(0.6, 0.022, spot)))
	batch.box(MegablockKit.flat(Color(0.05, 0.05, 0.06), 1.0), Vector3(1.5, 0.02, 0.9), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, 0.016, FRONT_WALL + 0.6)), false)
	# Joists, with everything that runs overhead going wall to wall.
	for beam: float in [1.3, 3.2, 5.1, 7.0]:
		batch.box(MegablockKit.rusted_metal(), Vector3(WIDTH - SIDE_WALL, 0.2, 0.05), PodKit.at(SIDE_WALL / 2.0, INSIDE_HEIGHT - 0.1, beam), false)
		batch.box(MegablockKit.rusted_metal(), Vector3(WIDTH - SIDE_WALL, 0.03, 0.18), PodKit.at(SIDE_WALL / 2.0, INSIDE_HEIGHT - 0.21, beam), false)
	for k in 4:
		batch.rod(MegablockKit.flat([Color(0.5, 0.1, 0.08), Color(0.08, 0.08, 0.09), Color(0.55, 0.45, 0.1), Color(0.1, 0.18, 0.4)][k], 0.6), 0.018, Vector3(-0.2 + k * 0.06, INSIDE_HEIGHT - 0.25, FRONT_WALL), Vector3(-0.2 + k * 0.06, INSIDE_HEIGHT - 0.25, DEPTH))


func _build_back_wall(batch: MeshBatch) -> void:
	var z := DEPTH + BACK_WALL / 2.0
	var half := WIDTH / 2.0
	for span: Vector2 in [Vector2(-half, BACK_DOOR.x), Vector2(BACK_DOOR.y, half)]:
		batch.box(_concrete, Vector3(span.y - span.x, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, frontage_height / 2.0, z)))
	var above := frontage_height - BACK_DOOR_HEIGHT
	var width := BACK_DOOR.y - BACK_DOOR.x
	var mid := (BACK_DOOR.x + BACK_DOOR.y) / 2.0
	batch.box(_concrete, Vector3(width, above, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(mid, BACK_DOOR_HEIGHT + above / 2.0, z)))
	var hazard := MegablockKit.hazard_stripes()
	for x: float in [BACK_DOOR.x - 0.06, BACK_DOOR.y + 0.06]:
		batch.box(hazard, Vector3(0.12, BACK_DOOR_HEIGHT, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, BACK_DOOR_HEIGHT / 2.0, DEPTH + BACK_WALL + 0.03)), false)
	PodKit.paper(batch, "staff_only", Vector2(1.1, 0.55), PodKit.at(mid, BACK_DOOR_HEIGHT + 0.42, DEPTH - 0.032, 180.0), 0.12)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(1.16, 0.61, 0.03), PodKit.at(mid, BACK_DOOR_HEIGHT + 0.42, DEPTH - 0.015), 0.008, false)
	PodKit.paper(batch, "cold_store", Vector2(1.9, 0.95), PodKit.at(2.45, 2.35, DEPTH - 0.012, 180.0))
	PodKit.paper(batch, "cold_store", Vector2(1.9, 0.95), PodKit.at(-2.3, 1.75, DEPTH + BACK_WALL + 0.012))
	back_shutter = RollerShutter.new()
	back_shutter.name = "BackShutter"
	back_shutter.width = width
	back_shutter.height = BACK_DOOR_HEIGHT
	back_shutter.locked = true
	back_shutter.locked_message = "Bolted. Staff only, says the stencil, and it's Crake's bolt."
	back_shutter.position = Vector3(mid, 0.0, DEPTH + BACK_WALL / 2.0)
	add_child(back_shutter)


## Crake draws the bolt on the back shutter for you.
func unlock_back() -> void:
	back_shutter.locked = false
	back_shutter.set_open(true)


# --- The pods ----------------------------------------------------------------------------

## The carcass the drawers run in: ribs, shelves, a plinth and a back, with
## a pod node in each hole. Numbers run up each column, then along.
func _build_bank(batch: MeshBatch) -> void:
	var shell := FurnitureKit.paint(Color(0.30, 0.34, 0.32))
	var liner := MegablockKit.flat(Color(0.11, 0.12, 0.15), 0.6, 0.2)
	var depth := WIDTH / 2.0 - BANK_X
	var cx := BANK_X + depth / 2.0
	var z0 := BANK_Z - PITCH.x / 2.0
	var length := COLUMNS * PITCH.x
	var top := PLINTH + ROWS * PITCH.y
	var rib := PITCH.x - SleepPod.WIDTH
	for i in COLUMNS + 1:
		batch.box(shell, Vector3(depth, top, rib), Transform3D(Basis.IDENTITY, Vector3(cx, top / 2.0, z0 + i * PITCH.x)), false)
	var gap := PITCH.y - SleepPod.HEIGHT
	for r in ROWS + 1:
		var y := PLINTH + r * PITCH.y - gap / 2.0
		batch.box(shell, Vector3(depth, gap, length + rib), Transform3D(Basis.IDENTITY, Vector3(cx, y, z0 + length / 2.0)), false)
	batch.box(_dark, Vector3(depth - 0.12, PLINTH - gap, length), Transform3D(Basis.IDENTITY, Vector3(cx + 0.06, (PLINTH - gap) / 2.0, z0 + length / 2.0)), false)
	batch.box(liner, Vector3(0.05, top, length), Transform3D(Basis.IDENTITY, Vector3(WIDTH / 2.0 - 0.03, top / 2.0, z0 + length / 2.0)), false)
	batch.add_solid(Vector3(depth, top, length + rib), Transform3D(Basis.IDENTITY, Vector3(cx, top / 2.0, z0 + length / 2.0)))
	# A fascia over it with the board of rules, and rungs up the ribs.
	batch.box(_dark, Vector3(0.1, 0.42, length + rib), Transform3D(Basis.IDENTITY, Vector3(BANK_X + 0.05, top + 0.21, z0 + length / 2.0)), false)
	batch.box(_glows[1], Vector3(0.02, 0.03, length), Transform3D(Basis.IDENTITY, Vector3(BANK_X - 0.01, top + 0.03, z0 + length / 2.0)), false)
	for i in COLUMNS + 1:
		for k in 5:
			batch.box(FurnitureKit.bright_metal(), Vector3(0.05, 0.025, 0.1), Transform3D(Basis.IDENTITY, Vector3(BANK_X - 0.025, 0.55 + k * 0.42, z0 + i * PITCH.x)), false)
	batch.quad_from_sheet(_rules, Vector2(length + rib - 0.06, 0.36), PodKit.at(BANK_X - 0.006, top + 0.23, z0 + length / 2.0, -90.0), Rect2(0.0, 0.0, 1.0, 1.0))
	# The end of the bank fills half the window: it's the advert.
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(1.94, 1.54, 0.05), Transform3D(Basis.IDENTITY, Vector3(cx, 1.72, z0 - rib / 2.0 - 0.02)), 0.012, false)
	batch.quad_from_sheet(PodKit.painted("advert", 0.45), Vector2(1.82, 1.41), PodKit.at(cx, 1.72, z0 - rib / 2.0 - 0.05, 180.0), Rect2(0.0, 0.0, 1.0, 1.0))
	for c in COLUMNS:
		for r in ROWS:
			var pod := SleepPod.new()
			pod.number = pods.size() + 1
			pod.name = "Pod%02d" % pod.number
			pod.glow = _glows[(pod.number - 1) % 3]
			pod.pane = _panes[(pod.number - 1) % 3]
			pod.position = Vector3(BANK_X, PLINTH + r * PITCH.y, BANK_Z + c * PITCH.x)
			pod.rotation.y = PI / 2.0
			add_child(pod)
			pods.append(pod)


## What used to keep them fresh, and now does for air: a duct with a hose to
## every column, and the cold main along the front of the bank, which nobody
## has ever managed to shut off.
func _build_plant(batch: MeshBatch) -> void:
	var top := PLINTH + ROWS * PITCH.y
	var steel := FurnitureKit.steel()
	var rubber := GrimeMaterials.rubber(Color(0.09, 0.09, 0.10))
	var duct := Vector3(0.9, INSIDE_HEIGHT - 0.46, (DEPTH + FRONT_WALL) / 2.0)
	batch.box(steel, Vector3(0.6, 0.36, DEPTH - FRONT_WALL), PodKit.at(duct.x, duct.y, duct.z), false)
	var cold := Vector3(1.52, 3.78, 0.0)
	PodKit.lagged_pipe(batch, Vector3(cold.x, cold.y, FRONT_WALL), Vector3(cold.x, cold.y, DEPTH), 0.11)
	for i in COLUMNS:
		var z := BANK_Z + i * PITCH.x
		batch.box(FurnitureKit.black_iron(), Vector3(0.64, 0.4, 0.05), PodKit.at(duct.x, duct.y, z - PITCH.x / 2.0), false)
		# The air hose: out of the duct, over the main and down.
		batch.cylinder(steel, 0.14, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(1.22, duct.y + 0.03, z)), true)
		var last := Vector3(1.2, duct.y + 0.03, z)
		for k in range(1, 9):
			var turn := PI / 2.0 * k / 8.0
			var next := Vector3(1.2 + 1.0 * sin(turn), duct.y + 0.03 - 0.5 * (1.0 - cos(turn)), z)
			batch.rod(rubber, 0.1, last, next, true)
			last = next
		batch.rod(rubber, 0.1, last, Vector3(last.x, top, z), true)
		# A branch off the main, with its valve.
		var branch := z + 0.36
		batch.rod(BoozerKit.brass(), 0.03, Vector3(cold.x, cold.y, branch), Vector3(1.99, cold.y, branch), true)
		batch.rod(BoozerKit.brass(), 0.03, Vector3(1.99, cold.y, branch), Vector3(1.99, top, branch), true)
		batch.rod(FurnitureKit.bright_metal(), 0.012, Vector3(1.7, cold.y, branch), Vector3(1.7, cold.y - 0.14, branch))
		NigoriMizu.hand_wheel(batch, FurnitureKit.paint(Color(0.55, 0.08, 0.05)), Transform3D(Basis.IDENTITY, Vector3(1.7, cold.y - 0.15, branch)), 0.075)
		# Ice, hanging off the lagging.
		PodKit.paper(batch, "frost", Vector2(0.95, 0.3), PodKit.at(cold.x - 0.02, cold.y - 0.2, z - 0.3 + 0.13 * (i % 3), -90.0))
	for i in 2:
		var spot := Vector3(cold.x - 0.02, cold.y, 2.35 + i * 3.4)
		batch.cylinder(BoozerKit.brass(), 0.018, 0.2, Transform3D(Basis(Vector3.BACK, PI / 2.0), spot + Vector3(-0.1, 0.0, 0.0)))
		PodKit.gauge(batch, PodKit.at(spot.x - 0.2, spot.y, spot.z, -90.0), 0.1, [0.9, -1.7][i])
	# Rods up to the joists, at each of them.
	for beam: float in [1.3, 3.2, 5.1, 7.0]:
		batch.rod(FurnitureKit.black_iron(), 0.01, Vector3(cold.x, cold.y, beam), Vector3(cold.x, INSIDE_HEIGHT - 0.2, beam))
	# The ladder for the top row, on its rail, parked at the end.
	var rail := Vector3(BANK_X - 0.1, top + 0.02, 0.0)
	batch.rod(FurnitureKit.bright_metal(), 0.018, Vector3(rail.x, rail.y, BANK_Z - 0.6), Vector3(rail.x, rail.y, DEPTH))
	for i in COLUMNS + 1:
		batch.box(FurnitureKit.black_iron(), Vector3(0.11, 0.03, 0.03), PodKit.at(BANK_X - 0.05, rail.y, BANK_Z + (i - 0.5) * PITCH.x + 0.012), false)
	PodKit.ladder(batch, Vector3(1.24, 0.015, 7.76), Vector3(rail.x, rail.y + 0.05, 7.76), Vector3(0.0, 0.0, 0.34))
	var leak := SteamVent.new()
	leak.name = "ColdLeak"
	leak.position = Vector3(cold.x, cold.y - 0.1, 4.2)
	leak.direction = Vector3.DOWN
	leak.strength = 0.3
	leak.color = Color(0.66, 0.74, 0.82, 0.16)
	leak.off_time = Vector2(5.0, 14.0)
	add_child(leak)


# --- Counter and lobby ----------------------------------------------------------------------

## Built out of the drawers that wouldn't run any more.
func _build_counter(batch: MeshBatch) -> void:
	var length := COUNTER_X.y - COUNTER_X.x
	var cx := (COUNTER_X.x + COUNTER_X.y) / 2.0
	var iron := FurnitureKit.black_iron()
	var top := BoozerKit.wood(Color(0.62, 0.54, 0.46), 0.45)
	# The counter, and its return running back to the wall.
	batch.box(_dark, Vector3(length, 1.0, 0.55), Transform3D(Basis.IDENTITY, Vector3(cx, 0.5, COUNTER_Z)))
	for i in 3:
		var x := COUNTER_X.x + length * (i + 0.5) / 3.0
		var size := Vector2(length / 3.0 - 0.05, 0.7)
		batch.bevel_box(_enamel, Vector3(size.x, size.y, 0.05), PodKit.at(x, 0.5, COUNTER_Z - 0.29), 0.016, false)
		PodKit.front(batch, [3, 1, 5][i], size - Vector2.ONE * 0.035, PodKit.at(x, 0.5, COUNTER_Z - 0.317, 180.0))
		batch.rod(FurnitureKit.bright_metal(), 0.015, Vector3(x - 0.24, 0.3, COUNTER_Z - 0.37), Vector3(x + 0.24, 0.3, COUNTER_Z - 0.37), true)
		for side: float in [-0.21, 0.21]:
			batch.box(iron, Vector3(0.03, 0.03, 0.07), PodKit.at(x + side, 0.3, COUNTER_Z - 0.345), false)
	batch.box(iron, Vector3(length, 0.12, 0.05), PodKit.at(cx, 0.06, COUNTER_Z - 0.28), false)
	batch.bevel_box(top, Vector3(length + 0.06, 0.06, 0.76), PodKit.at(cx + 0.03, 1.03, COUNTER_Z - 0.01), 0.014, false)
	batch.bevel_box(iron, Vector3(length + 0.07, 0.03, 0.02), PodKit.at(cx + 0.035, 1.02, COUNTER_Z - 0.4), 0.006, false)
	batch.box(_glows[2], Vector3(length - 0.1, 0.03, 0.02), Transform3D(Basis.IDENTITY, Vector3(cx, 0.94, COUNTER_Z - 0.32)), false)
	var run := DEPTH - COUNTER_Z - 0.27
	var mid := COUNTER_Z + 0.27 + run / 2.0
	var side_x := COUNTER_X.y - 0.06
	batch.box(_dark, Vector3(0.12, 1.0, run), Transform3D(Basis.IDENTITY, Vector3(side_x, 0.5, mid)))
	for i in 4:
		batch.bevel_box(_enamel, Vector3(0.03, 0.78, run / 4.0 - 0.04), PodKit.at(COUNTER_X.y + 0.012, 0.52, COUNTER_Z + 0.27 + run * (i + 0.5) / 4.0), 0.01, false)
	batch.bevel_box(top, Vector3(0.22, 0.05, run), Transform3D(Basis.IDENTITY, Vector3(side_x, 1.03, mid)), 0.012, false)
	# Mesh from there up: nobody climbs over for the key safe.
	batch.quad(MegablockKit.railing_mesh(), Vector2(run, 1.5), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(side_x, 1.8, mid)), Color.WHITE, true)
	batch.add_solid(Vector3(0.06, 1.5, run), Transform3D(Basis.IDENTITY, Vector3(side_x, 1.8, mid)))
	for z: float in [COUNTER_Z + 0.3, DEPTH - 0.05]:
		batch.box(_dark, Vector3(0.06, 1.55, 0.06), Transform3D(Basis.IDENTITY, Vector3(side_x, 1.8, z)), false)
	batch.box(_dark, Vector3(0.06, 0.06, run), Transform3D(Basis.IDENTITY, Vector3(side_x, 2.57, mid)), false)
	# On it: a ledger, a bell, a tin of earplugs and what it all costs.
	var turned := Basis(Vector3.UP, 0.25)
	batch.box(MegablockKit.flat(Color(0.3, 0.1, 0.09)), Vector3(0.36, 0.04, 0.26), Transform3D(turned, Vector3(-1.45, 1.082, COUNTER_Z + 0.05)), false)
	batch.box(MegablockKit.flat(Color(0.62, 0.57, 0.44)), Vector3(0.33, 0.012, 0.23), Transform3D(turned, Vector3(-1.45, 1.107, COUNTER_Z + 0.05)), false)
	batch.lathe(BoozerKit.brass(), PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.06, 0.015), Vector2(0.05, 0.02), Vector2(0.046, 0.045), Vector2(0.026, 0.065), Vector2(0.006, 0.07), Vector2(0.006, 0.085), Vector2(0.0, 0.086)]), PodKit.at(-1.95, 1.06, COUNTER_Z - 0.16), 18)
	batch.cylinder(MegablockKit.rusted_metal(), 0.07, 0.13, Transform3D(Basis.IDENTITY, Vector3(-3.42, 1.125, COUNTER_Z - 0.16)), true)
	var card := Transform3D(Basis(Vector3.UP, PI + 0.2) * Basis(Vector3.RIGHT, -0.2), Vector3(-1.08, 1.21, COUNTER_Z - 0.12))
	batch.box(iron, Vector3(0.3, 0.3, 0.01), card * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.008)), false)
	PodKit.paper(batch, "tariff", Vector2(0.3, 0.3), card)
	var terminal := FurnitureKit.terminal(self, Vector3(-3.0, 1.06, COUNTER_Z + 0.05), 180.0, Color(0.45, 0.65, 1.0), TERMINAL % "FAULT", true)
	terminal.scale = Vector3.ONE * 0.62
	_readout = terminal.find_children("*", "Label3D", false, false)[0] as Label3D


## Behind the counter: pigeonholes of clean linen, more or less, the tags for
## the drawers over them, and the rest of it drying.
func _build_linen(batch: MeshBatch) -> void:
	var board := BoozerKit.wood(Color(0.7, 0.66, 0.6), 0.8)
	var hole := Vector2(0.62, 0.42)
	for i in 4:
		for j in 4:
			var at := Vector3(-3.35 + i * hole.x, 0.75 + j * hole.y, DEPTH - 0.24)
			batch.box(board, Vector3(hole.x, 0.03, 0.44), Transform3D(Basis.IDENTITY, at - Vector3(0.0, hole.y / 2.0, 0.0)), false)
			batch.box(board, Vector3(0.03, hole.y, 0.44), Transform3D(Basis.IDENTITY, at - Vector3(hole.x / 2.0, 0.0, 0.0)), false)
			for k in (i * 7 + j * 3) % 4:
				batch.bevel_box(FurnitureKit.cloth([Color(0.44, 0.42, 0.36), Color(0.10, 0.13, 0.25), Color(0.36, 0.32, 0.25)][(i + j + k) % 3]), Vector3(0.5, 0.08, 0.36), Transform3D(Basis(Vector3.UP, 0.05 * (k - 1)), at + Vector3(0.0, -hole.y / 2.0 + 0.06 + k * 0.085, -0.02)), 0.03, false)
	batch.box(board, Vector3(0.03, hole.y * 4.0, 0.44), Transform3D(Basis.IDENTITY, Vector3(-3.35 + 3.5 * hole.x, 0.75 + 1.5 * hole.y, DEPTH - 0.24)), false)
	batch.box(board, Vector3(hole.x * 4.0, 0.03, 0.44), Transform3D(Basis.IDENTITY, Vector3(-3.35 + 1.5 * hole.x, 0.75 + 3.5 * hole.y, DEPTH - 0.24)), false)
	# A tag to a drawer, as there always was.
	batch.box(board, Vector3(2.5, 0.09, 0.025), PodKit.at(-2.4, 2.72, DEPTH - 0.0135), false)
	for i in SleepPods.ROWS * SleepPods.COLUMNS:
		var x := -1.26 - i * 0.163
		batch.rod(BoozerKit.brass(), 0.006, Vector3(x, 2.71, DEPTH - 0.02), Vector3(x, 2.72, DEPTH - 0.055))
		PodKit.paper(batch, "tag", Vector2(0.2, 0.2), Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, sin(i * 2.7) * 0.12), Vector3(x, 2.66, DEPTH - 0.042 - 0.002 * (i % 2))))
	# Washing lines, from the wall to a hook in the joists.
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for z: float in [5.8, 7.0]:
		var hook := Vector3(-0.5, 3.85, z)
		batch.rod(FurnitureKit.black_iron(), 0.012, hook, Vector3(hook.x, INSIDE_HEIGHT, z))
		WashingLine.hang(batch, Vector3(-WIDTH / 2.0 + SIDE_WALL, 3.85, z), hook, rng, 0.08, 0.85)
	GrimeKit.model(self, "wicker_basket_01", Vector3(-3.25, 0.015, 6.0), 25.0, 1.0, false)
	GrimeKit.model(self, "bleach_bottle", Vector3(-3.45, 0.015, 6.5), 70.0, 1.0, false)


func _build_lobby(batch: MeshBatch) -> void:
	var left := -WIDTH / 2.0 + SIDE_WALL
	var rng := RandomNumberGenerator.new()
	rng.seed = 30
	PodKit.boot_rack(batch, PodKit.at(left + 0.01, 0.0, 0.9, 90.0), Vector2i(3, 5), Vector2(0.27, 0.29), rng)
	PodKit.paper(batch, "boots_off", Vector2(0.86, 0.43), PodKit.at(left + 0.022, 1.78, 0.9, 90.0))
	# The pairs that didn't fit, and house slippers going the other way.
	for pair: Array in [[Vector3(-3.12, 0.015, 0.62), 70.0, 0, 0.2], [Vector3(-3.05, 0.015, 1.02), 115.0, 2, 0.14], [Vector3(-2.35, 0.015, 0.62), 172.0, 4, 0.025], [Vector3(-2.05, 0.015, 0.6), 185.0, 4, 0.025]]:
		var stand := PodKit.at(0.0, 0.0, 0.0, pair[1])
		stand.origin = pair[0]
		for side: float in [-1.0, 1.0]:
			PodKit.boot(batch, stand * PodKit.at(side * 0.07, 0.0, side * 0.02, side * 6.0), PodKit.BOOTS[pair[2]], pair[3], -0.04)
	# Quilting behind the bench, gone shiny where people lean on it.
	var quilt := FurnitureKit.vinyl(Color(0.13, 0.035, 0.035))
	for k in 3:
		batch.bevel_box(quilt, Vector3(0.05, 0.56, 0.56), PodKit.at(left + 0.032, 0.86, 1.74 + k * 0.57), 0.024, false)
	FurnitureKit.bench(self, Vector3(-3.3, 0.0, 2.3), 90.0, 1.7)
	PodKit.paper(batch, "quiet", Vector2(0.46, 0.46), PodKit.at(1.38, 1.75, DEPTH - 0.012, 180.0))
	NewsTv.put(self, Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.14), Vector3(-2.5, 2.6, 4.1)), INSIDE_HEIGHT, Vector2(0.72, 0.42), "teal", 0.2)
	var tin := Stash.new()
	tin.name = "FirstAidTin"
	tin.label = "first-aid tin"
	tin.description = "A dented first-aid tin at the end of the aisle, for sleepers who meet the shelf above on the way up."
	tin.contents = {"medkit": 1}
	tin.position = Vector3(1.4, 0.0, DEPTH - 0.45)
	add_child(tin)
	MegablockKit.crate(self, tin.position + Vector3(0.15, 0.0, 0.05), 8.0, "plastic")


## 空室案内, vacancies: a lamp for each drawer, laid out as they are, the same
## colours as the ones on the drawers.
func _build_board() -> void:
	var board := Node3D.new()
	board.name = "Vacancies"
	board.position = Vector3(-WIDTH / 2.0 + SIDE_WALL, 2.62, 2.3)
	board.rotation.y = PI / 2.0
	add_child(board)
	var batch := MeshBatch.new()
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(1.66, 1.18, 0.09), PodKit.at(0.0, 0.0, 0.045), 0.015, false)
	batch.bevel_box(_enamel, Vector3(1.56, 1.08, 0.03), PodKit.at(0.0, 0.0, 0.085), 0.008, false)
	PodKit.paper(batch, "vacancies", Vector2(0.92, 0.46), PodKit.at(0.0, 0.28, 0.108), 0.3)
	var spacing := Vector2(0.29, 0.165)
	for pod in pods:
		var index := pod.number - 1
		var spot := Vector3((index / ROWS - (COLUMNS - 1) / 2.0) * spacing.x, -0.44 + (index % ROWS) * spacing.y, 0.1)
		batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.26, 0.14, 0.012), Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 0.0, 0.004)), 0.004, false)
		var lamp := MeshInstance3D.new()
		lamp.name = "Lamp%02d" % pod.number
		var bulb := SphereMesh.new()
		bulb.radius = 0.03
		bulb.height = 0.06
		bulb.radial_segments = 10
		bulb.rings = 5
		lamp.mesh = bulb
		lamp.position = spot + Vector3(-0.075, 0.0, 0.012)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.visibility_range_end = SleepPod.DETAIL_DISTANCE
		lamp.material_override = SleepPod.lamp_material(pod.status)
		board.add_child(lamp)
		pod.status_changed.connect(func() -> void: lamp.material_override = SleepPod.lamp_material(pod.status))
		var number := Label3D.new()
		number.text = "%02d" % pod.number
		number.font = SleepPod.STENCIL
		number.font_size = 48
		number.pixel_size = 0.0021
		number.modulate = Color(0.62, 0.56, 0.42)
		number.outline_size = 0
		number.double_sided = false
		number.position = spot + Vector3(0.045, 0.0, 0.013)
		number.visibility_range_end = 12.0
		board.add_child(number)
	batch.build(board, "Board", false)


## Sixty years of leaks, and one of Crake's mopping.
func _build_filth() -> void:
	var left := -WIDTH / 2.0 + SIDE_WALL + 0.004
	var right := WIDTH / 2.0 - 0.034
	# Kind, where, size, and which way it faces.
	for stain: Array in [
		["water_mould", Vector3(left + 0.006, 0.6, 3.9), Vector2(2.4, 1.2), 90.0],
		["water_mould", Vector3(left + 0.006, 0.6, 6.4), Vector2(2.6, 1.2), 90.0],
		["rust_streak", Vector3(left + 0.006, 1.2, 3.6), Vector2(0.7, 1.4), 90.0],
		["leak", Vector3(left, 3.3, 1.1), Vector2(2.0, 1.7), 90.0],
		["leak", Vector3(left, 3.2, 4.6), Vector2(2.2, 1.9), 90.0],
		["water_mould", Vector3(right, 0.7, 0.9), Vector2(0.95, 1.3), -90.0],
		["leak", Vector3(right, 2.9, 0.9), Vector2(0.95, 1.8), -90.0],
		["water_mould", Vector3(1.5, 0.6, DEPTH), Vector2(0.9, 1.2), 180.0],
		["leak", Vector3(2.6, 3.7, DEPTH), Vector2(2.2, 1.5), 180.0],
		["rust_streak", Vector3(-1.0, 3.6, DEPTH), Vector2(1.2, 1.7), 180.0],
		# Out front, under the plant and the sign.
		["rust_streak", Vector3(-3.3, 7.2, 0.0), Vector2(1.2, 2.6), 180.0],
		["leak", Vector3(2.7, 5.3, 0.0), Vector2(2.0, 1.2), 180.0],
		["leak", Vector3(-0.6, 7.9, 0.0), Vector2(3.0, 2.4), 180.0],
	]:
		GrimeKit.decal(self, stain[0], stain[1], stain[2], stain[3], true)
	for stain: Array in [
		["puddle", Vector2(1.25, 4.1), Vector2(1.5, 1.1), 80.0],
		["puddle", Vector2(1.1, 6.6), Vector2(1.2, 0.8), 20.0],
		["dirt", Vector2(-0.8, 2.2), Vector2(3.0, 2.4), 25.0],
		["dirt", Vector2(0.4, 5.6), Vector2(2.4, 3.2), 0.0],
		["dirt", Vector2(-2.3, 6.4), Vector2(2.6, 2.4), 60.0],
		["oil", Vector2(-2.7, 3.4), Vector2(1.1, 0.9), 0.0],
	]:
		var spot: Vector2 = stain[1]
		GrimeKit.decal(self, stain[0], Vector3(spot.x, 0.026, spot.y), stain[2], stain[3])
	GrimeKit.litter(self, Vector3(-0.6, 0.026, 2.4), 1.6, 9, 2020)


func _build_lights() -> void:
	_aisle_light = OmniLight3D.new()
	_aisle_light.name = "AisleLight"
	_aisle_light.light_color = LIGHT
	_aisle_light.light_energy = 1.0
	_aisle_light.omni_range = 7.5
	_aisle_light.position = Vector3(0.4, 2.9, 4.4)
	add_child(_aisle_light)
	FurnitureKit.pendant_lamp(self, Vector3(-1.5, INSIDE_HEIGHT, COUNTER_Z + 0.2), 1.1, Color(1.0, 0.74, 0.45), 3.6, 7.0)
	# A paper lantern over the bench, on a flex.
	var hang := Vector3(-2.75, 3.75, 2.2)
	BoozerKit.lantern(self, hang, 0.46, Color(0.95, 0.5, 0.18))
	var flex := MeshBatch.new()
	flex.rod(FurnitureKit.black_iron(), 0.008, hang, Vector3(hang.x, INSIDE_HEIGHT, hang.z))
	flex.build(self, "Flex", false)
	_lamp("LobbyLight", hang + Vector3(0.0, -0.75, 0.0), PodKit.WARM, 1.8, 4.8)
	_lamp("SignLight", Vector3(0.0, 4.6, -2.0), Color(1.0, 0.86, 0.66), 1.5, 6.0)
	_lamp("NeonGlow", Vector3(-0.8, 6.3, -1.2), Color(0.55, 0.42, 1.0), 1.6, 4.5)
	# A lamp over the door, so you can see who's standing under it.
	var door_light := SpotLight3D.new()
	door_light.name = "DoorLight"
	door_light.light_color = Color(0.85, 0.86, 1.0)
	door_light.light_energy = 5.0
	door_light.spot_range = 6.0
	door_light.spot_angle = 48.0
	door_light.position = Vector3(-2.0, 3.9, -2.4)
	door_light.rotation_degrees = Vector3(-62.0, 180.0, 0.0)
	add_child(door_light)
	# And one out over the step, where Dozer does his work at night (PodRaid).
	var step_light := OmniLight3D.new()
	step_light.name = "StepLight"
	step_light.light_color = Color(0.72, 0.8, 1.0)
	step_light.light_energy = 2.2
	step_light.omni_range = 8.0
	step_light.position = Vector3(-1.2, 3.7, -3.6)
	add_child(step_light)


## Wendel Crake's post behind the counter, looking out at the door.
func _place_clerk() -> void:
	var spot := Marker3D.new()
	spot.name = "PodClerk"
	spot.position = Vector3(-2.3, 0.05, COUNTER_Z + 0.75)
	spot.set_meta("task", "pods")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(-2.0, 1.6, 2.0)))
	spot.set_meta("customers", to_global(Vector3(-2.2, 1.6, 3.4)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	# Townsfolk come in for a bed (NpcErrands), standing at the aisle end of
	# the counter.
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, DEPTH - FRONT_WALL)), Vector3((DOOR.x + DOOR.y) / 2.0, 0.0, -1.4), Vector3((DOOR.x + DOOR.y) / 2.0, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "pod_desk", Vector3(-1.35, 0.0, COUNTER_Z - 0.8), Vector3(-2.2, 1.5, COUNTER_Z + 0.75))


## The King on the door goes in the level, so his navigation covers the
## concourse outside.
func _add_guard() -> void:
	rota = PodGuard.post(self, Vector3(-2.95, 0.0, -0.85), Vector3(0.35, 0.0, -1.0))
	if rota == null:
		return
	guard = rota.members[0] as PodGuard
	rota.changed.connect(func(who: Node3D) -> void: guard = who as PodGuard)
	add_child(rota)
	PodGuard.lead_home(rota)


# --- Helpers --------------------------------------------------------------------------------

func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15
	add_child(light)
	return light

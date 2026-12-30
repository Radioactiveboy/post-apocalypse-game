class_name SleepPods
extends Node3D
## Crake's Sleep Pods: a small shop on the north concourse where you can rent
## a bed in a drawer. Built like the Pawn Brokers (the node on the front
## line, centred, concourse toward -Z, the unit running back to +Z) and in
## place of one of the empty units.
##
## Inside: a bank of fifteen pods (SleepPod) down the right-hand wall, a
## counter on the left with Wendel Crake behind it (NpcCast, post "pods"),
## and a shutter at the back onto the service corridor. Outside, a Kronos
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
const GLOW := 1.5
const AISLE_LIGHT := 2.4
const PRICE := 10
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
var _levels: Array[float] = [1.0, 1.0, 1.0]
var _next_blink: Array[float] = [0.4, 1.1, 0.2]
var _blink: Array[float] = [0.0, 0.0, 0.0]
var _aisle_light: OmniLight3D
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
	_concrete = MegablockKit.concrete()
	_dark = MegablockKit.metal_panel(Color(0.2, 0.2, 0.22))
	for i in 3:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.5, 0.6, 0.8)
		glow.emission_enabled = true
		glow.emission = LIGHT
		glow.emission_energy_multiplier = GLOW
		_glows.append(glow)
	var batch := MeshBatch.new()
	_build_frontage(batch)
	_build_shell(batch)
	_build_back_wall(batch)
	_build_bank(batch)
	batch.build(self, "Structure")
	_build_counter()
	_build_lobby()
	_build_signs()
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
	var trim := FurnitureKit.paint(Color(0.42, 0.46, 0.58))
	batch.box(trim, Vector3(DOOR.y - DOOR.x + 0.44, 0.22, 0.56), Transform3D(Basis.IDENTITY, Vector3(mid_x, DOOR_HEIGHT + 0.11, z)), false)
	for x: float in [DOOR.x - 0.11, DOOR.y + 0.11]:
		batch.box(trim, Vector3(0.22, DOOR_HEIGHT, 0.56), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, z)), false)
	for side: float in [-1.0, 1.0]:
		var corner := Vector3(mid_x + side * ((DOOR.y - DOOR.x) / 2.0 - 0.11), DOOR_HEIGHT - 0.11, z)
		batch.box(trim, Vector3(0.36, 0.12, 0.54), Transform3D(Basis(Vector3.BACK, -side * PI / 4.0), corner), false)
	batch.box(_glows[0], Vector3(DOOR.y - DOOR.x + 0.3, 0.05, 0.03), Transform3D(Basis.IDENTITY, Vector3(mid_x, DOOR_HEIGHT + 0.11, -0.1)), false)
	# Kick plates and a ledge under the sign.
	var plate := FurnitureKit.paint(Color(0.26, 0.29, 0.38))
	for span: Vector2 in [Vector2(-half, DOOR.x - 0.2), Vector2(DOOR.y + 0.2, half)]:
		batch.box(plate, Vector3(span.y - span.x, 0.62, 0.06), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 0.31, -0.03)), false)
	batch.box(plate, Vector3(WIDTH, 0.15, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 5.6, -0.2)), false)


# --- Shell -----------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var x := -WIDTH / 2.0 + SIDE_WALL / 2.0
	var inner := WIDTH / 2.0 - SIDE_WALL
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, frontage_height / 2.0, FRONT_WALL + (DEPTH - FRONT_WALL) / 2.0)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Quilted vinyl to shoulder height, gone shiny where people lean on it.
	var quilt := FurnitureKit.vinyl(Color(0.16, 0.18, 0.3))
	var z := FRONT_WALL + 0.35
	while z < DEPTH - 0.2:
		for row in 2:
			batch.bevel_box(quilt, Vector3(0.05, 0.68, 0.66), Transform3D(Basis.IDENTITY, Vector3(-inner + 0.025, 0.42 + row * 0.7, z)), 0.03, false)
		z += 0.68
	batch.box(FurnitureKit.bright_metal(), Vector3(0.06, 0.04, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(-inner + 0.03, 1.49, (DEPTH + FRONT_WALL) / 2.0)), false)
	# Dark lino, with a lighter strip worn down the aisle.
	batch.box(MegablockKit.flat(Color(0.09, 0.1, 0.13), 0.55), Vector3(WIDTH - SIDE_WALL, 0.02, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(SIDE_WALL / 2.0, 0.005, (DEPTH + FRONT_WALL) / 2.0)), false)
	batch.box(MegablockKit.flat(Color(0.17, 0.18, 0.21), 0.7), Vector3(1.2, 0.02, DEPTH - FRONT_WALL - 0.4), Transform3D(Basis.IDENTITY, Vector3(0.35, 0.009, (DEPTH + FRONT_WALL) / 2.0)), false)
	batch.box(MegablockKit.flat(Color(0.05, 0.05, 0.06), 1.0), Vector3(1.5, 0.02, 0.9), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, 0.016, FRONT_WALL + 0.6)), false)
	# Air ducts and conduit under the ceiling, feeding the bank.
	batch.box(FurnitureKit.steel(), Vector3(0.6, 0.4, DEPTH - 1.0), Transform3D(Basis.IDENTITY, Vector3(0.9, INSIDE_HEIGHT - 0.24, DEPTH / 2.0 + 0.2)), false)
	for i in COLUMNS:
		var bz := BANK_Z + i * PITCH.x
		batch.cylinder(FurnitureKit.gunmetal(), 0.12, 1.3, Transform3D(Basis(Vector3.BACK, 0.9), Vector3(1.75, INSIDE_HEIGHT - 0.7, bz)), false)
	for k in 4:
		batch.rod(MegablockKit.flat([Color(0.5, 0.1, 0.08), Color(0.08, 0.08, 0.09), Color(0.55, 0.45, 0.1), Color(0.1, 0.18, 0.4)][k], 0.6), 0.018, Vector3(-0.2 + k * 0.06, INSIDE_HEIGHT - 0.12, 0.6), Vector3(-0.2 + k * 0.06, INSIDE_HEIGHT - 0.12, DEPTH))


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
	var shell := FurnitureKit.paint(Color(0.30, 0.33, 0.43))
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
	_text("ONE SLEEPER PER DRAWER   ·   NO BOOTS   ·   NO PETS   ·   KEEP LIMBS INSIDE WHEN CLOSING", Vector3(BANK_X - 0.005, top + 0.24, z0 + length / 2.0), -90.0, 40, Color(0.75, 0.8, 0.95), 0.0036, length - 0.2)
	# The end of the bank fills half the window: it's the advert.
	batch.box(_dark, Vector3(1.9, 1.5, 0.05), Transform3D(Basis.IDENTITY, Vector3(cx, 1.72, z0 - rib / 2.0 - 0.02)), false)
	batch.box(MegablockKit.flat(Color(0.05, 0.06, 0.13), 0.35), Vector3(1.78, 1.38, 0.02), Transform3D(Basis.IDENTITY, Vector3(cx, 1.72, z0 - rib / 2.0 - 0.05)), false)
	var ad_z := z0 - rib / 2.0 - 0.066
	_text("LIE DOWN.", Vector3(cx, 2.1, ad_z), 180.0, 96, Color(0.75, 0.82, 1.0), 0.0032)
	_text("%d KIN A SLEEP" % PRICE, Vector3(cx, 1.72, ad_z), 180.0, 72, Color(1.0, 0.78, 0.4), 0.003)
	_text("CLEAN LINEN  ·  DRY DRAWERS\nWE DO NOT ASK WHAT HAPPENED TO YOU", Vector3(cx, 1.34, ad_z), 180.0, 34, Color(0.6, 0.66, 0.85), 0.0028, 1.66)
	for c in COLUMNS:
		for r in ROWS:
			var pod := SleepPod.new()
			pod.number = pods.size() + 1
			pod.name = "Pod%02d" % pod.number
			pod.glow = _glows[(pod.number - 1) % 3]
			pod.position = Vector3(BANK_X, PLINTH + r * PITCH.y, BANK_Z + c * PITCH.x)
			pod.rotation.y = PI / 2.0
			add_child(pod)
			pods.append(pod)


# --- Counter and lobby ----------------------------------------------------------------------

func _build_counter() -> void:
	var batch := MeshBatch.new()
	var length := COUNTER_X.y - COUNTER_X.x
	var cx := (COUNTER_X.x + COUNTER_X.y) / 2.0
	var body := FurnitureKit.vinyl(Color(0.2, 0.22, 0.36))
	var top := FurnitureKit.steel()
	# The counter, and its return running back to the wall.
	batch.box(_dark, Vector3(length, 1.0, 0.55), Transform3D(Basis.IDENTITY, Vector3(cx, 0.5, COUNTER_Z)))
	var panels := int(length / 0.55)
	for i in panels:
		var x := COUNTER_X.x + length * (i + 0.5) / panels
		batch.bevel_box(body, Vector3(length / panels - 0.03, 0.72, 0.05), Transform3D(Basis.IDENTITY, Vector3(x, 0.52, COUNTER_Z - 0.29)), 0.025, false)
	batch.bevel_box(top, Vector3(length + 0.08, 0.05, 0.72), Transform3D(Basis.IDENTITY, Vector3(cx, 1.03, COUNTER_Z)), 0.012, false)
	batch.box(_glows[2], Vector3(length - 0.1, 0.03, 0.02), Transform3D(Basis.IDENTITY, Vector3(cx, 0.94, COUNTER_Z - 0.32)), false)
	var run := DEPTH - COUNTER_Z - 0.27
	batch.box(_dark, Vector3(0.12, 1.0, run), Transform3D(Basis.IDENTITY, Vector3(COUNTER_X.y - 0.06, 0.5, COUNTER_Z + 0.27 + run / 2.0)))
	batch.bevel_box(top, Vector3(0.2, 0.05, run), Transform3D(Basis.IDENTITY, Vector3(COUNTER_X.y - 0.06, 1.03, COUNTER_Z + 0.27 + run / 2.0)), 0.012, false)
	# Mesh from there up: nobody climbs over for the key safe.
	batch.quad(MegablockKit.railing_mesh(), Vector2(run, 1.5), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(COUNTER_X.y - 0.06, 1.8, COUNTER_Z + 0.27 + run / 2.0)), Color.WHITE, true)
	batch.add_solid(Vector3(0.06, 1.5, run), Transform3D(Basis.IDENTITY, Vector3(COUNTER_X.y - 0.06, 1.8, COUNTER_Z + 0.27 + run / 2.0)))
	for z: float in [COUNTER_Z + 0.3, DEPTH - 0.05]:
		batch.box(_dark, Vector3(0.06, 1.55, 0.06), Transform3D(Basis.IDENTITY, Vector3(COUNTER_X.y - 0.06, 1.8, z)), false)
	batch.box(_dark, Vector3(0.06, 0.06, run), Transform3D(Basis.IDENTITY, Vector3(COUNTER_X.y - 0.06, 2.57, COUNTER_Z + 0.27 + run / 2.0)), false)
	# On it: a ledger, a bell and a tin of earplugs.
	batch.box(MegablockKit.flat(Color(0.3, 0.1, 0.09)), Vector3(0.36, 0.04, 0.26), Transform3D(Basis(Vector3.UP, 0.25), Vector3(-1.45, 1.075, COUNTER_Z + 0.05)), false)
	batch.box(MegablockKit.flat(Color(0.8, 0.77, 0.66)), Vector3(0.33, 0.012, 0.23), Transform3D(Basis(Vector3.UP, 0.25), Vector3(-1.45, 1.1, COUNTER_Z + 0.05)), false)
	batch.cylinder(MegablockKit.metal_panel(Color(0.8, 0.64, 0.3)), 0.05, 0.05, Transform3D(Basis.IDENTITY, Vector3(-1.95, 1.08, COUNTER_Z - 0.16)), true)
	batch.cylinder(MegablockKit.metal_panel(Color(0.45, 0.3, 0.2)), 0.07, 0.13, Transform3D(Basis.IDENTITY, Vector3(-3.35, 1.12, COUNTER_Z - 0.1)), true)
	# Behind: pigeonholes of clean linen, more or less, on the back wall.
	var hole := Vector2(0.62, 0.42)
	for i in 4:
		for j in 4:
			var at := Vector3(-3.35 + i * hole.x, 0.75 + j * hole.y, DEPTH - 0.24)
			batch.box(_dark, Vector3(hole.x, 0.03, 0.44), Transform3D(Basis.IDENTITY, at - Vector3(0.0, hole.y / 2.0, 0.0)), false)
			batch.box(_dark, Vector3(0.03, hole.y, 0.44), Transform3D(Basis.IDENTITY, at - Vector3(hole.x / 2.0, 0.0, 0.0)), false)
			for k in (i * 7 + j * 3) % 4:
				batch.bevel_box(FurnitureKit.cloth([Color(0.62, 0.62, 0.58), Color(0.24, 0.28, 0.42), Color(0.5, 0.48, 0.42)][(i + j + k) % 3]), Vector3(0.5, 0.08, 0.36), Transform3D(Basis(Vector3.UP, 0.05 * (k - 1)), at + Vector3(0.0, -hole.y / 2.0 + 0.06 + k * 0.085, -0.02)), 0.03, false)
	batch.box(_dark, Vector3(0.03, hole.y * 4.0, 0.44), Transform3D(Basis.IDENTITY, Vector3(-3.35 + 3.5 * hole.x, 0.75 + 1.5 * hole.y, DEPTH - 0.24)), false)
	batch.box(_dark, Vector3(hole.x * 4.0, 0.03, 0.44), Transform3D(Basis.IDENTITY, Vector3(-3.35 + 1.5 * hole.x, 0.75 + 3.5 * hole.y, DEPTH - 0.24)), false)
	batch.build(self, "Counter")
	FurnitureKit.terminal(self, Vector3(-3.0, 1.05, COUNTER_Z + 0.05), 180.0, Color(0.45, 0.65, 1.0), "PODS 15\nIN USE\nLIGHTS FAULT", true).scale = Vector3.ONE * 0.62


func _build_lobby() -> void:
	FurnitureKit.bench(self, Vector3(-3.3, 0.0, 2.3), 90.0, 1.7)
	FurnitureKit.wall_screen(self, Vector3(-WIDTH / 2.0 + SIDE_WALL + 0.02, 2.35, 2.3), 90.0, Vector2(1.5, 0.85), Color(0.45, 0.6, 1.0), "ONE SLEEP  %d KIN\nREST IS A\nPRODUCTIVITY TOOL" % PRICE, 0.0024)
	var tin := Stash.new()
	tin.name = "FirstAidTin"
	tin.label = "first-aid tin"
	tin.description = "A dented first-aid tin at the end of the aisle, for sleepers who meet the shelf above on the way up."
	tin.contents = {"medkit": 1}
	tin.position = Vector3(1.4, 0.0, DEPTH - 0.45)
	add_child(tin)
	MegablockKit.crate(self, tin.position + Vector3(0.15, 0.0, 0.05), 8.0, "plastic")
	MegablockKit.litter(self, Vector3(-0.4, 0.0, 2.6), 1.6, 9, 2020)
	MegablockKit.decal(self, "dirt", Vector3(-0.8, 0.0, 2.2), Vector3(3.0, 0.0, 2.4), 25.0)


func _build_signs() -> void:
	var sign_node := MegablockKit.neon_sign(self, Vector3(0.0, 4.6, 0.0), "SLEEP PODS", Color(0.5, 0.5, 1.0), 180.0, 2.2, true)
	sign_node.name = "ShopSign"
	_text("W. CRAKE, PROP.   ·   DRAWERS BY THE NIGHT   ·   OPEN THROUGH CURFEW", Vector3(0.0, 3.25, -0.02), 180.0, 44, Color(0.72, 0.76, 0.95), 0.0042)
	_text("STAFF ONLY", Vector3(BACK_DOOR.x + 0.8, BACK_DOOR_HEIGHT + 0.42, DEPTH - 0.02), 180.0, 48, Color(0.85, 0.75, 0.4), 0.004)


func _build_lights() -> void:
	_aisle_light = OmniLight3D.new()
	_aisle_light.name = "AisleLight"
	_aisle_light.light_color = LIGHT
	_aisle_light.light_energy = 1.0
	_aisle_light.omni_range = 7.5
	_aisle_light.position = Vector3(0.4, 2.9, 4.4)
	add_child(_aisle_light)
	FurnitureKit.pendant_lamp(self, Vector3(-1.5, INSIDE_HEIGHT, COUNTER_Z + 0.2), 1.1, Color(1.0, 0.74, 0.45), 3.6, 7.0)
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
	_find_guards_way()


## Their way home, once the navigation they share is baked and in use.
func _find_guards_way() -> void:
	var one := rota.members[0] as PodGuard
	while rota.way_home.is_empty():
		await get_tree().physics_frame
		if not is_inside_tree() or not is_instance_valid(one):
			return
		if one.knows_the_way():
			rota.way_home = one.way_home()
			return


# --- Helpers --------------------------------------------------------------------------------

func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))


func _text(text: String, pos: Vector3, rot_y_deg: float, font_size: int, color: Color, pixel_size: float, fit_width := INF) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	label.visibility_range_end = 30.0
	FurnitureKit.fit_label(label, Vector2(fit_width, INF))
	add_child(label)

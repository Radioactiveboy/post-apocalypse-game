class_name TengokuParlour
extends Node3D
## Tengoku (天国, "heaven"): the pachinko parlour that's opened in the
## burnt-out unit next to the Baseline Boozer, scorch marks and all. Built
## like the other single units (the node on the front line, centred, concourse
## toward -Z, the unit running back to +Z). It never shuts: through curfew it's
## the loudest thing on the concourse, and the last one lit.
##
## Four rows of machines, numbered from the door: 1 to 6 down the left wall, 7
## to 12 and 13 to 18 back to back down the middle, 19 to 24 on the right,
## where the last two are what the fire left. Free ones are PachinkoMachines;
## the rest have people at them (Punter), or are no good. No. 4 has been out
## of order since the day it opened, and nobody's asked for it back.
##
## Banri has the prize counter at the far end (PrizeCounter, PrizeCase). The
## hatch that buys the prizes back is through the back wall, on the service
## corridor, and has nothing to do with them (PrizeHatch).
##
## The Kings keep a man on the step (TengokuMinder): `minder` is whoever's on.
##
## Tengoku keeps the books. ParlourFront and ParlourBack build the two ends.

const GROUP := "tengoku_parlour"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 1
const SLOT := 0
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const LEFT := -Shop.WIDTH / 2.0 + Shop.SIDE_WALL
const RIGHT := Shop.WIDTH / 2.0 - 0.06
const CEILING := 3.55
## Where the carpet stops and the counter's floor starts.
const FLOOR_BREAK := 6.05

const PER_ROW := 6
const PITCH := 0.66
const FIRST_Z := 1.5
const ROWS: Array[Dictionary] = [
	{"model": 0, "x": LEFT + 0.31, "turn": 90.0, "tone": Color(0.24, 0.06, 0.04)},
	{"model": 1, "x": -0.2, "turn": -90.0, "tone": Color(0.09, 0.17, 0.15)},
	{"model": 2, "x": 0.52, "turn": 90.0, "tone": Color(0.14, 0.09, 0.17)},
	{"model": 0, "x": RIGHT - 0.31, "turn": -90.0, "tone": Color(0.24, 0.06, 0.04)},
]
const SODIUM := Color(1.0, 0.6, 0.27)
const SICKLY := Color(0.72, 0.8, 0.5)
const UNLUCKY := 4
const BURNT: Array[int] = [23, 24]
## Where townsfolk have their go: nobody's put its stool back.
const STANDING := 19
## Machines with somebody at them (see REGULARS in TengokuLines).
const TAKEN: Array[int] = [8, 15, 17]

@export var frontage_height := Megablock.CEILING

var machines: Array[PachinkoMachine] = []
var punters: Array[Punter] = []
var minder: KingsEnforcer

## If this is out, so is everything.
var _witness: Light3D
var _roar: Array[AudioStreamPlayer3D] = []
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if `x` along `side` is in front of it, or within `margin` metres.
static func covers(side: int, x: float, margin := 0.6) -> bool:
	return side == SIDE and absf(x - center_x()) < WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> TengokuParlour:
	return tree.get_first_node_in_group(GROUP) as TengokuParlour if tree else null


## The machines the player can have a go on.
static func playable_numbers() -> Array[int]:
	var numbers: Array[int] = []
	for number in range(1, PER_ROW * ROWS.size() + 1):
		if number != UNLUCKY and number != STANDING and not number in BURNT and not number in TAKEN:
			numbers.append(number)
	return numbers


## A machine's place: on the floor under its front, facing whoever plays it.
static func machine_at(number: int) -> Transform3D:
	var row := ROWS[(number - 1) / PER_ROW]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(row["turn"])), Vector3(row["x"], 0.0, FIRST_Z + ((number - 1) % PER_ROW) * PITCH))


static func model_of(number: int) -> Dictionary:
	return Tengoku.MODELS[ROWS[(number - 1) / PER_ROW]["model"]]


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	add_to_group(Gun.HEARS_SHOTS)
	_rng.seed = 1009
	_build_lights()
	ParlourFront.build(self, frontage_height)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	_part("Shell", _build_shell)
	_part("Ceiling", _build_ceiling)
	for row in ROWS.size():
		_part("Row%d" % (row + 1), _build_row.bind(row))
	_part("IslandEnds", _build_island_ends)
	ParlourBack.build(self, frontage_height)
	_place_machines()
	_place_people()
	_start_sounds()
	_post_minder.call_deferred()
	var clock := HiveClock.find(get_tree())
	if clock:
		clock.curfew_changed.connect(_on_curfew)


func _part(part_name: String, make: Callable) -> void:
	var batch := MeshBatch.new()
	make.call(batch)
	batch.build(self, part_name)


# --- Running it -----------------------------------------------------------------------

func has_power() -> bool:
	return _witness == null or _witness.visible


func _post_minder() -> void:
	var rota := TengokuMinder.on_the_door(self)
	if rota == null:
		return
	rota.changed.connect(func(who: Node3D) -> void: minder = who as KingsEnforcer)
	add_child(rota)
	PodGuard.lead_home(rota)


## Somebody's fired a gun (Gun tells everyone in Gun.HEARS_SHOTS). In here,
## that's what the minder's for.
func heard_shot(at: Vector3, shooter: Node3D) -> void:
	if shooter == null or not shooter.is_in_group(Npc.PLAYER_GROUP) or not is_inside(at):
		return
	if is_instance_valid(minder) and not minder.is_fighting():
		minder.start_fight(shooter)


func is_inside(at: Vector3) -> bool:
	var here := to_local(at)
	return here.x > LEFT and here.x < RIGHT and here.z > 0.0 and here.z < DEPTH and absf(here.y) < 3.0


## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	if action == "tengoku_counter":
		# Once the conversation's put away.
		var box := get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
		if box:
			box.close()
		PrizeCounter.open_for(player)
	return ""


## First thing in the morning Banri goes down the rows with his little hammer.
func _on_curfew(on: bool) -> void:
	if on:
		return
	Tengoku.new_day()
	_tell_hachi()
	var tap := AudioStreamPlayer3D.new()
	tap.stream = TengokuKit.stream("tap")
	tap.bus = &"SFX"
	tap.max_distance = 12.0
	tap.position = machine_at(Tengoku.loosest()).origin + Vector3.UP
	tap.finished.connect(tap.queue_free)
	add_child(tap)
	tap.play()


## What {loose} says in his lines.
func _tell_hachi() -> void:
	DialogueState.words["loose"] = str(Tengoku.loosest())


func _process(_delta: float) -> void:
	var on := has_power()
	for sound in _roar:
		if sound.stream_paused == on:
			sound.stream_paused = not on


func _start_sounds() -> void:
	for spec: Array in [[Vector3(0.0, 1.8, 3.2), -7.0, 17.0], [Vector3(-1.0, 2.2, -0.8), -15.0, 24.0]]:
		var player := AudioStreamPlayer3D.new()
		player.name = "Roar"
		player.stream = TengokuKit.stream("parlour", true)
		player.bus = &"SFX"
		player.position = spec[0]
		player.volume_db = spec[1]
		player.unit_size = 4.0
		player.max_distance = spec[2]
		add_child(player)
		player.play(7.0 * _roar.size())
		_roar.append(player)


func _place_machines() -> void:
	for number in playable_numbers():
		var machine := PachinkoMachine.new()
		machine.name = "Machine%d" % number
		machine.number = number
		machine.model = model_of(number)
		machine.parlour = self
		machine.transform = machine_at(number)
		add_child(machine)
		machines.append(machine)


func _place_people() -> void:
	var spot := Marker3D.new()
	spot.name = "PachinkoManager"
	spot.position = ParlourBack.BANRI
	spot.set_meta("task", "pachinko")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(ParlourBack.BANRI.x, 1.6, 2.0)))
	spot.set_meta("customers", to_global(Vector3(ParlourBack.BANRI.x, 1.6, ParlourBack.COUNTER_Z - 0.9)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	var door := (ParlourFront.DOOR.x + ParlourFront.DOOR.y) / 2.0
	NpcInterior.add(self, AABB(Vector3(LEFT, -0.5, FRONT_WALL), Vector3(RIGHT - LEFT, 3.0, ParlourBack.COUNTER_Z - 0.4 - FRONT_WALL)), Vector3(door, 0.0, -1.5), Vector3(door, 0.0, FRONT_WALL + 0.75))
	var seat := machine_at(STANDING)
	Townsfolk.add_spot(self, "pachinko_play", seat * Vector3(0.0, 0.0, 0.62), seat * Vector3(0.0, 1.2, 0.0))
	for spec in TengokuLines.REGULARS:
		var punter := Punter.new()
		punter.take_seat(spec, self)
		add_child(punter)
		punter.talk_started.connect(_tell_hachi)
		punters.append(punter)


# --- The room ---------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var concrete := MegablockKit.old_concrete()
	var wide := RIGHT - LEFT
	var mid := (LEFT + RIGHT) / 2.0
	batch.box(concrete, Vector3(Shop.SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(LEFT - Shop.SIDE_WALL / 2.0, frontage_height / 2.0, (DEPTH + FRONT_WALL) / 2.0)))
	batch.box(concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, Shop.INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Somebody's carpet, off a floor a long way up, glued down over the ash.
	var flat_down := Basis(Vector3.RIGHT, -PI / 2.0)
	batch.quad(TengokuKit.picture("carpet.webp", 0.0, 2.3), Vector2(wide, FLOOR_BREAK - FRONT_WALL), Transform3D(flat_down, Vector3(mid, 0.012, (FLOOR_BREAK + FRONT_WALL) / 2.0)))
	batch.box(FurnitureKit.gunmetal(), Vector3(wide, 0.016, 0.05), Transform3D(Basis.IDENTITY, Vector3(mid, 0.008, FLOOR_BREAK)), false)
	# Heaven down both walls, painted on tin and nailed up as far as the money
	# went, over plate that's older than any of it.
	var plate := MegablockKit.metal_panel(Color(0.3, 0.26, 0.23))
	var rust := TengokuKit.rust()
	var top := 3.3
	var foot := 1.98
	for spec: Array in [[LEFT, 1.0, 5.5], [RIGHT, -1.0, 3.3]]:
		var x: float = spec[0]
		var side: float = spec[1]
		var facing := Basis(Vector3.UP, side * PI / 2.0)
		var from := FRONT_WALL + 0.05
		batch.box(plate, Vector3(0.05, CEILING, DEPTH - 0.45), Transform3D(Basis.IDENTITY, Vector3(x, CEILING / 2.0, (DEPTH + FRONT_WALL) / 2.0)), false)
		for i in 7:
			batch.box(rust, Vector3(0.09, CEILING, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, CEILING / 2.0, 0.6 + i * 1.12)), false)
		var sheets := roundi(float(spec[2]) / 1.1)
		for i in sheets:
			if side > 0.0 and i == 3:
				continue  # That one went for scrap.
			var along := (i if side > 0.0 else 4 - i) / 5.0
			var hang := Basis(Vector3.BACK, _rng.randf_range(-0.03, 0.03))
			var at := Vector3(x + side * 0.055, (top + foot) / 2.0 + _rng.randf_range(-0.03, 0.03), from + (i + 0.5) * 1.1)
			batch.box(rust, Vector3(1.09, top - foot, 0.008), Transform3D(facing * hang, at - facing.z * 0.006), false)
			batch.quad_from_sheet(TengokuKit.picture("mural.webp"), Vector2(1.06, top - foot - 0.03), Transform3D(facing * hang, at), Rect2(along, 0.08, 0.2, 0.76))
	for spec: Array in [[LEFT + 0.06, 1.7, 4.0, 90.0], [LEFT + 0.06, 1.2, 5.6, 90.0], [RIGHT - 0.06, 1.8, 2.6, -90.0]]:
		MegablockKit.wall_decal(self, "leak", Vector3(spec[0], spec[1], spec[2]), Vector2(1.3, 2.6), spec[3])
	for spec: Array in [[-1.9, 1.6, 2.2], [-1.6, 4.4, 2.0], [2.2, 2.4, 2.4], [0.4, 0.8, 1.8]]:
		MegablockKit.decal(self, "dirt", Vector3(spec[0], 0.016, spec[1]), Vector3(spec[2], 0.0, spec[2] * 0.8), spec[1] * 70.0)
	MegablockKit.litter(self, Vector3(-1.7, 0.02, 3.2), 1.7, 16, 7)
	MegablockKit.litter(self, Vector3(2.0, 0.02, 2.4), 1.6, 16, 8)
	batch.add_solid(Vector3(0.1, 4.0, DEPTH), Transform3D(Basis.IDENTITY, Vector3(RIGHT + 0.04, 2.0, DEPTH / 2.0)))


## Steel trays, brown with smoke, and most of them down. Over the burnt
## corner there's only what holds it up.
func _build_ceiling(batch: MeshBatch) -> void:
	var columns := 7
	var rows := 6
	var cell := Vector2((RIGHT - LEFT) / columns, (FLOOR_BREAK - FRONT_WALL) / rows)
	var soot := MegablockKit.flat(Color(0.025, 0.022, 0.02), 0.98)
	var tray := TengokuKit.chipped(Color(0.15, 0.115, 0.075))
	for column in columns:
		for row in rows:
			var at := Vector3(LEFT + (column + 0.5) * cell.x, CEILING + 0.02, FRONT_WALL + (row + 0.5) * cell.y)
			var luck := _rng.randf()
			if _is_burnt(at):
				if luck < 0.3:
					# Hanging by a corner.
					batch.box(soot, Vector3(cell.x * 0.9, 0.02, cell.y * 0.9), Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.7, 0.7)), at + Vector3(0.0, -0.14, 0.0)), false)
			elif luck > 0.24:
				batch.box(tray, Vector3(cell.x - 0.04, 0.02, cell.y - 0.04), Transform3D(Basis(Vector3.BACK, _rng.randf_range(-0.012, 0.012) if luck < 0.93 else 0.13), at), false)
	var frame := TengokuKit.rust()
	for column in columns + 1:
		var x := LEFT + column * cell.x
		var length := FLOOR_BREAK - FRONT_WALL if x < 1.9 else 3.2 - FRONT_WALL
		batch.box(frame, Vector3(0.05, 0.05, length), Transform3D(Basis.IDENTITY, Vector3(x, CEILING - 0.01, FRONT_WALL + length / 2.0)), false)
	for row in rows + 1:
		var z := FRONT_WALL + row * cell.y
		var width := RIGHT - LEFT if z < 3.4 else 1.9 - LEFT
		batch.box(frame, Vector3(width, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3(LEFT + width / 2.0, CEILING - 0.01, z)), false)
	# Charred joists, and the wires that did it. Or that's what Banri says.
	for i in 5:
		batch.box(soot, Vector3(2.2, 0.16, 0.07), Transform3D(Basis(Vector3.BACK, 0.0 if i != 2 else -0.14), Vector3(2.9, CEILING + 0.35 - (0.2 if i == 2 else 0.0), 3.5 + i * 0.52)), false)
	for i in 7:
		var at := Vector3(_rng.randf_range(2.2, 3.7), Shop.INSIDE_HEIGHT, _rng.randf_range(3.6, 5.6))
		batch.rod([soot, MegablockKit.flat(Color(0.3, 0.06, 0.04), 0.8)][i % 2], 0.009, at, at + Vector3(_rng.randf_range(-0.2, 0.2), -_rng.randf_range(0.9, 1.7), _rng.randf_range(-0.1, 0.1)))
	# A tube fitting for each half of an aisle, and not a tube in all of them.
	for spec: Array in [[-1.8, 1.9, 1.3, SODIUM], [-1.8, 4.3, 0.0, SODIUM], [2.0, 2.0, 1.1, SICKLY]]:
		var at := Vector3(spec[0], CEILING - 0.13, spec[1])
		batch.box(frame, Vector3(0.2, 0.05, 1.3), Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05), false)
		for x: float in [-0.05, 0.05]:
			var works := float(spec[2]) > 0.0 and x < 0.0
			batch.rod(MegablockKit.glow(spec[3], spec[2]) if works else MegablockKit.flat(Color(0.3, 0.28, 0.24), 0.4), 0.014, at + Vector3(x, 0.0, -0.58), at + Vector3(x, 0.0, 0.58), true)


static func _is_burnt(at: Vector3) -> bool:
	return at.x > 1.9 and at.z > 3.2


## A row of machines on its cabinet, with its lamps, its numbers and its stools.
func _build_row(batch: MeshBatch, row: int) -> void:
	var spec := ROWS[row]
	var tone: Color = spec["tone"]
	var model: Dictionary = Tengoku.MODELS[spec["model"]]
	var first := row * PER_ROW + 1
	var facing := Basis(Vector3.UP, deg_to_rad(spec["turn"]))
	var length := PER_ROW * PITCH
	var mid := Transform3D(facing, Vector3(spec["x"], 0.0, FIRST_Z + (PER_ROW - 1) * PITCH / 2.0))
	var sound := length if row != 3 else (PER_ROW - BURNT.size()) * PITCH
	# On that wall local X runs away from the door.
	var off := -(length - sound) / 2.0
	var at := func(x: float, y: float, z: float) -> Transform3D: return mid * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	var paint := TengokuKit.chipped(tone)
	var black := MegablockKit.flat(Color(0.03, 0.028, 0.03), 0.4)
	var rust := TengokuKit.rust()
	var foot := TengokuKit.MACHINE_FOOT
	var head := foot + TengokuKit.MACHINE.y
	# Whose they were, before.
	for i in 2:
		BoozerKit.text(self, "DAGBORE INDUSTRIES - WELFARE HALL %d" % [31, 7, 112, 31][row], mid * Vector3(off + sound * (i - 0.5) * 0.52, 0.42, -0.004), spec["turn"], 44, Color(0.42, 0.34, 0.24), false, 0.0012)
	batch.add_solid(Vector3(length, 2.05, 0.34), at.call(0.0, 1.02, -0.13))
	batch.box(paint, Vector3(sound, foot - 0.03, 0.3), at.call(off, (foot - 0.03) / 2.0, -0.16), false)
	batch.box(black, Vector3(sound, 0.12, 0.31), at.call(off, 0.06, -0.15), false)
	batch.box(rust, Vector3(sound, 0.02, 0.31), at.call(off, 0.13, -0.15), false)
	batch.bevel_box(black, Vector3(sound, 0.045, 0.46), at.call(off, foot - 0.022, -0.06), 0.012, false)
	batch.box(rust, Vector3(sound, 0.016, 0.012), at.call(off, foot - 0.022, 0.172), false)
	# Overhead: a lamp and a number for every machine, and the row's own name.
	batch.box(black, Vector3(sound, 0.5, 0.28), at.call(off, head + 0.25, -0.13), false)
	batch.box(paint, Vector3(sound, 0.07, 0.34), at.call(off, head + 0.53, -0.13), false)
	batch.box(rust, Vector3(sound, 0.018, 0.35), at.call(off, head + 0.49, -0.13), false)
	TengokuKit.bulbs(batch, TengokuKit.GOLD, mid * Vector3(off - sound / 2.0 + 0.05, head + 0.53, 0.046), mid * Vector3(off + sound / 2.0 - 0.05, head + 0.53, 0.046), facing, 0.2)
	batch.box(TengokuKit.chipped(tone * 1.5), Vector3(sound - 0.1, 0.22, 0.012), at.call(off, head + 0.365, 0.012), false)
	for i in 2:
		var x: float = off + sound * (i - 0.5) * 0.5
		TengokuKit.lettering(self, model["kanji"], mid * Vector3(x, head + 0.365, 0.024), spec["turn"], 0.18, Color(0.72, 0.6, 0.42), false, false)
	for i in PER_ROW:
		var number := first + i
		var place := machine_at(number)
		if number in BURNT:
			_burnt_machine(batch, place, number)
			continue
		var lamp := place * Transform3D(Basis.IDENTITY, Vector3(-0.13, head + 0.13, 0.012))
		batch.quad_from_sheet(TengokuKit.picture("numbers.webp", 0.3), Vector2(0.26, 0.13), lamp, Rect2(((number - 1) % 6) / 6.0, ((number - 1) / 6) / 4.0, 1.0 / 6.0, 0.25))
		var lit := number != UNLUCKY
		batch.lathe(MegablockKit.glow(Color(0.8, 0.1, 0.03), 0.45) if lit and _rng.randf() < 0.25 else TengokuKit.enamel(Color(0.2, 0.05, 0.03)), PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.05, 0.06), Vector2(0.035, 0.09), Vector2(0.0, 0.1)]), place * Transform3D(Basis.IDENTITY, Vector3(0.14, head + 0.07, 0.035)), 12)
		if lit:
			TengokuKit.machine(batch, place, model["id"], number)
		else:
			_dead_machine(batch, place)
		_shelf_clutter(batch, place, number)
		if number == STANDING:
			continue
		var seat := place * Vector3(_rng.randf_range(-0.03, 0.03), 0.0, 0.58)
		TengokuKit.stool(batch, seat, [Color(0.24, 0.07, 0.05), Color(0.13, 0.12, 0.1), Color(0.2, 0.15, 0.09)][_rng.randi() % 3], _rng.randf() < 0.6)


## What people leave on the ledge under a machine.
func _shelf_clutter(batch: MeshBatch, place: Transform3D, number: int) -> void:
	var y := TengokuKit.MACHINE_FOOT + 0.001
	var side := place * Transform3D(Basis.IDENTITY, Vector3(0.325, y, 0.115))
	match number % 4:
		0, 2:
			# An ashtray, full.
			batch.lathe(FurnitureKit.bright_metal(), PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.035, 0.004), Vector2(0.045, 0.028), Vector2(0.05, 0.028), Vector2(0.042, 0.0)]), side, 12)
			for k in 4:
				var a := number + k * 1.7
				batch.rod(MegablockKit.flat(Color(0.85, 0.8, 0.7), 0.95), 0.0045, side * Vector3(cos(a) * 0.012, 0.012, sin(a) * 0.012), side * Vector3(cos(a) * 0.045, 0.034, sin(a) * 0.045), true)
		1:
			batch.cylinder(TengokuKit.enamel(Color(0.3, 0.13, 0.05)), 0.03, 0.11, side * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.055, 0.0)), true, false, 12)
			batch.cylinder(FurnitureKit.bright_metal(), 0.027, 0.004, side * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.112, 0.0)), true, false, 12)
		3:
			batch.box(TengokuKit.enamel(Color(0.75, 0.72, 0.66)), Vector3(0.055, 0.022, 0.085), side * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.0, 0.011, 0.0)), false)
			batch.box(TengokuKit.enamel(Color(0.7, 0.1, 0.08)), Vector3(0.056, 0.0225, 0.03), side * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.0, 0.0112, 0.0)), false)


## No. 4: dark glass, and a card in it.
func _dead_machine(batch: MeshBatch, place: Transform3D) -> void:
	var mid := TengokuKit.MACHINE_FOOT + TengokuKit.MACHINE.y / 2.0
	batch.box(FurnitureKit.gunmetal(), Vector3(TengokuKit.MACHINE.x, TengokuKit.MACHINE.y, 0.2), place * Transform3D(Basis.IDENTITY, Vector3(0.0, mid, -0.1)), false)
	batch.cylinder(MegablockKit.flat(Color(0.02, 0.02, 0.025), 0.12), 0.255, 0.01, place * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, mid + 0.07, 0.005)), true, false, 32)
	batch.box(TengokuKit.enamel(Color(0.5, 0.43, 0.32), 0.95), Vector3(0.32, 0.2, 0.004), place * Transform3D(Basis(Vector3.BACK, 0.07), Vector3(0.0, mid + 0.08, 0.014)), false)
	var turn := rad_to_deg(place.basis.get_euler().y)
	TengokuKit.lettering(self, "調整中", place * Vector3(0.0, mid + 0.11, 0.02), turn, 0.08, Color(0.7, 0.05, 0.05), false, false).rotation.z = 0.07
	BoozerKit.text(self, "OUT OF ORDER. DON'T ASK.", place * Vector3(0.0, mid + 0.035, 0.02), turn, 40, Color(0.1, 0.08, 0.08), false, 0.0005).rotation.z = 0.07


## What's left at the end of the right-hand wall, behind a bit of tape.
func _burnt_machine(batch: MeshBatch, place: Transform3D, number: int) -> void:
	var soot := MegablockKit.flat(Color(0.03, 0.026, 0.024), 0.97)
	var rust := TengokuKit.rust()
	var tilt := Basis(Vector3.BACK, 0.12 if number == BURNT[0] else -0.2) * Basis(Vector3.RIGHT, 0.12)
	batch.box(soot, Vector3(PITCH, 0.55, 0.3), place * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.275, -0.16)), false)
	batch.box(rust, Vector3(PITCH - 0.06, 0.1, 0.36), place * Transform3D(Basis(Vector3.BACK, -0.06), Vector3(0.0, 0.58, -0.1)), false)
	batch.box(soot, Vector3(0.58, 0.62, 0.18), place * Transform3D(tilt, Vector3(0.02, 0.92, -0.1)), false)
	# The rim, still round, and the pins, still in.
	var rim := place * Transform3D(tilt, Vector3(0.02, 0.98, 0.002))
	for i in 20:
		var a := TAU * i / 20.0
		var b := TAU * (i + 1) / 20.0
		batch.rod(rust, 0.012, rim * Vector3(cos(a) * 0.23, sin(a) * 0.23, 0.0), rim * Vector3(cos(b) * 0.23, sin(b) * 0.23, 0.0))
	for i in 26:
		var spot := Vector2.from_angle(i * 2.4) * sqrt(i / 26.0) * 0.2
		batch.box(BoozerKit.brass(), Vector3(0.005, 0.005, 0.02), rim * Transform3D(Basis.IDENTITY, Vector3(spot.x, spot.y, 0.01)), false)
	batch.rod(rust, 0.014, place * Vector3(-0.3, 1.2, -0.2), place * Vector3(0.28, 1.75, -0.24))
	batch.rod(soot, 0.02, place * Vector3(0.3, 0.6, -0.24), place * Vector3(0.24, 2.2, -0.26))
	# A stool's post with nothing on it.
	batch.cylinder(rust, 0.15, 0.025, Transform3D(Basis.IDENTITY, place * Vector3(0.0, 0.0125, 0.58)), true, false, 14)
	batch.rod(rust, 0.03, place * Vector3(0.0, 0.0, 0.58), place * Vector3(0.05, 0.38, 0.6), true)


## The two ends of the middle island: a poster by the door, and at the counter end the house rules.
func _build_island_ends(batch: MeshBatch) -> void:
	var mid := (float(ROWS[1]["x"]) + float(ROWS[2]["x"])) / 2.0
	var wide: float = ROWS[2]["x"] - ROWS[1]["x"] - 0.02
	var length := PER_ROW * PITCH
	var from := FIRST_Z - PITCH / 2.0
	var red := TengokuKit.chipped(ParlourFront.OXBLOOD)
	for spec: Array in [[from - 0.03, PI], [from + length + 0.03, 0.0]]:
		var facing := Transform3D(Basis(Vector3.UP, spec[1]), Vector3(mid, 0.0, spec[0]))
		batch.bevel_box(red, Vector3(wide + 0.12, 2.06, 0.07), facing * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.03, 0.0)), 0.015)
		for x: float in [-1.0, 1.0]:
			TengokuKit.bulbs(batch, TengokuKit.GOLD, facing * Vector3(x * wide / 2.0, 0.2, 0.04), facing * Vector3(x * wide / 2.0, 2.0, 0.04), facing.basis, 0.15)
		if spec[1] != 0.0:
			batch.quad_from_sheet(TengokuKit.picture("poster_raijin.webp", 0.12), Vector2(0.58, 0.87), facing * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.38, 0.041)), Rect2(0.0, 0.0, 1.0, 1.0))
		else:
			batch.box(TengokuKit.enamel(Color(0.5, 0.42, 0.3), 0.95), Vector3(0.52, 0.78, 0.01), facing * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.4, 0.04)), false)
			TengokuKit.lettering(self, "磁石禁止", facing * Vector3(0.0, 1.66, 0.05), 0.0, 0.115, Color(0.75, 0.05, 0.05), false, false)
			BoozerKit.text(self, "NO MAGNETS\nNO CREDIT\nNO CRYING ON\nTHE MACHINES", facing * Vector3(0.0, 1.32, 0.05), 0.0, 56, Color(0.12, 0.06, 0.05), false, 0.001)
	# Along the top, what feeds them: a hopper of balls that never stops
	# rattling, and a pipe down to every machine.
	var rust := TengokuKit.rust()
	var iron := FurnitureKit.gunmetal()
	var high := 2.62
	for x: float in [-0.13, 0.13]:
		batch.rod(rust, 0.055, Vector3(mid + x, high, from + 0.1), Vector3(mid + x, high, from + length - 0.1), true)
	batch.rod(iron, 0.03, Vector3(mid, high + 0.16, from), Vector3(mid, high + 0.16, from + length), true)
	for i in PER_ROW:
		var z := FIRST_Z + i * PITCH
		for x: float in [-1.0, 1.0]:
			var elbow := Vector3(mid + x * 0.24, high - 0.12, z + x * 0.08)
			batch.rod(iron, 0.026, Vector3(mid + x * 0.13, high, z + x * 0.08), elbow, true)
			batch.rod(iron, 0.026, elbow, Vector3(elbow.x, 1.96, elbow.z), true)
			batch.cylinder(rust, 0.042, 0.05, Transform3D(Basis.IDENTITY, Vector3(elbow.x, 2.16, elbow.z)), true, false, 8)
	for z: float in [from + 1.0, from + length - 0.9]:
		batch.bevel_box(TengokuKit.chipped(Color(0.22, 0.17, 0.08)), Vector3(0.46, 0.4, 0.62), Transform3D(Basis.IDENTITY, Vector3(mid, high + 0.24, z)), 0.02, false)
		batch.box(rust, Vector3(0.5, 0.05, 0.66), Transform3D(Basis.IDENTITY, Vector3(mid, high + 0.45, z)), false)
		for x: float in [-0.2, 0.2]:
			batch.rod(iron, 0.012, Vector3(mid + x, high + 0.45, z), Vector3(mid + x, CEILING, z), true)


# --- Lights --------------------------------------------------------------------------------

func _build_lights() -> void:
	_witness = _lamp("LeftAisle", Vector3(-1.8, 2.9, 2.6), SODIUM, 4.4, 6.5)
	PracticalLight.make(_lamp("RightAisle", Vector3(2.0, 2.9, 2.2), SICKLY, 3.6, 6.0), PracticalLight.Kind.FLUORESCENT)
	_lamp("CounterLight", Vector3(-1.3, 2.35, 6.35), Color(1.0, 0.68, 0.36), 5.0, 4.8)
	_lamp("StepLight", Vector3(-0.2, 2.35, -0.9), Color(1.0, 0.5, 0.22), 2.4, 6.0)
	_lamp("SignLight", Vector3(0.2, 5.4, -2.6), Color(1.0, 0.3, 0.12), 3.2, 8.0)
	# The burnt end has a work lamp somebody never came back for.
	PracticalLight.make(_lamp("BurntLight", Vector3(2.9, 2.1, 4.7), Color(1.0, 0.8, 0.55), 1.1, 3.5), PracticalLight.Kind.FLUORESCENT)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15  # No bare bulbs glaring back off the glass.
	add_child(light)
	return light

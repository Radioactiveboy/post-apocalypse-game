class_name FourRoutine
extends Node
## What one of the people on Floor 4 does all day: where they like to be at
## each hour of the HiveClock (PLANS), and what they do once they're there
## (PLACES). They walk between them, sit, eat, work, wash and go to bed, in
## shifts, since there are more of them than there are beds. FourCrew runs it,
## and only walks them about where you might see: the rest of the time they're
## simply where they ought to be.
##
## Anyone a job needs (Nan Tallow, Ines, Peg) keeps near where its marker says
## till it's over.

## id -> where, on one of the grids (FloorFour.north and the rest):
##   at    where they stand, or the middle of what they sit on
##   look  what they face
##   sit   how they sit there (an Npc action); `look` is the way out of the seat
##   from  where they get on and off it, if it's not straight in front
##   hold  what they do stood there (Npc.ACTIONS), several to take turns at
##   bed   how the bed's turned (degrees), its head to the grid's -Z at 0
const PLACES := {
	"mess_1": {"at": Vector3(1.75, 0.0, 24.1), "look": Vector3(2.5, 0.0, 24.1), "sit": "sit_forward", "from": Vector3(1.25, 0.0, 24.1)},
	"mess_2": {"at": Vector3(1.75, 0.0, 25.1), "look": Vector3(2.5, 0.0, 25.1), "sit": "sit_forward", "from": Vector3(1.25, 0.0, 25.1)},
	"mess_3": {"at": Vector3(1.75, 0.0, 26.85), "look": Vector3(2.5, 0.0, 26.85), "sit": "sit_forward", "from": Vector3(1.25, 0.0, 26.85)},
	"mess_4": {"at": Vector3(1.75, 0.0, 27.85), "look": Vector3(1.0, 0.0, 27.85), "sit": "sit"},
	"mess_serve": {"at": Vector3(1.0, 0.0, 29.6), "look": Vector3(2.5, 0.0, 28.4), "hold": ["eat"]},
	"barrel_1": {"at": Vector3(-1.35, 0.0, 22.7), "look": Vector3(-2.3, 0.0, 22.5), "hold": ["warm", "warm_rub", "warm"]},
	"barrel_2": {"at": Vector3(-2.1, 0.0, 23.5), "look": Vector3(-2.3, 0.0, 22.5), "hold": ["warm_blow", "warm", "warm_rub"]},
	"stove": {"at": Vector3(-2.0, 0.0, 30.2), "look": Vector3(-3.0, 0.0, 30.2), "hold": ["stir"]},
	"stove_2": {"at": Vector3(-2.0, 0.0, 31.4), "look": Vector3(-3.0, 0.0, 31.4), "hold": ["stir", "counter"]},
	"chop": {"at": Vector3(-2.25, 0.0, 25.3), "look": Vector3(-3.0, 0.0, 25.3), "hold": ["chop"]},
	"pantry": {"at": Vector3(8.8, 0.0, 40.1), "look": Vector3(8.8, 0.0, 41.0), "hold": ["rummage", "counter"]},
	"hall_bench": {"at": Vector3(-3.2, 0.0, 36.0), "look": Vector3(-1.0, 0.0, 36.0), "sit": "sit"},
	"hall_bench_2": {"at": Vector3(-3.2, 0.0, 36.8), "look": Vector3(-1.0, 0.0, 36.8), "sit": "sit_forward"},
	"hall_chat_1": {"at": Vector3(0.9, 0.0, 35.4), "look": Vector3(1.9, 0.0, 35.9), "hold": ["talk", "explain", ""]},
	"hall_chat_2": {"at": Vector3(1.9, 0.0, 35.9), "look": Vector3(0.9, 0.0, 35.4), "hold": ["", "talk", "argue"]},
	"cards_1": {"at": Vector3(-8.95, 0.0, 25.0), "look": Vector3(-8.0, 0.0, 25.2), "sit": "sit_forward", "from": Vector3(-9.55, 0.0, 24.85)},
	"cards_2": {"at": Vector3(-7.15, 0.0, 25.7), "look": Vector3(-8.0, 0.0, 25.2), "sit": "sit_forward", "from": Vector3(-6.6, 0.0, 26.0)},
	"tv_1": {"at": Vector3(-8.5, 0.0, 32.05), "look": Vector3(-8.5, 0.0, 29.9), "sit": "sit"},
	"tv_2": {"at": Vector3(-7.5, 0.0, 32.05), "look": Vector3(-7.5, 0.0, 29.9), "sit": "sit"},
	"sink_1": {"at": Vector3(-10.25, 0.0, 39.3), "look": Vector3(-10.25, 0.0, 40.2), "hold": ["counter"]},
	"sink_2": {"at": Vector3(-8.15, 0.0, 39.3), "look": Vector3(-8.15, 0.0, 40.2), "hold": ["counter"]},
	"machine": {"at": Vector3(-11.35, 0.0, 37.2), "look": Vector3(-12.2, 0.0, 37.2), "hold": ["rummage", "counter"]},
	"wash_bench": {"at": Vector3(-6.6, 0.0, 35.85), "look": Vector3(-6.6, 0.0, 37.5), "sit": "sit_forward"},
	"work_1": {"at": Vector3(14.85, 0.0, 34.6), "look": Vector3(14.0, 0.0, 34.6), "hold": ["hammer", "screw", "counter"]},
	"work_2": {"at": Vector3(14.85, 0.0, 35.6), "look": Vector3(14.0, 0.0, 35.6), "hold": ["screw", "counter", "screw"]},
	"plate_bench": {"at": Vector3(14.5, 0.0, 30.85), "look": Vector3(14.5, 0.0, 33.0), "sit": "sit"},
	"plate_bench_2": {"at": Vector3(15.35, 0.0, 30.85), "look": Vector3(15.35, 0.0, 33.0), "sit": "sit_forward"},
	"stoke": {"at": Vector3(21.9, 0.0, 34.9), "look": Vector3(21.4, 0.0, 37.0), "hold": ["warm", "", "warm_rub"]},
	"coal": {"at": Vector3(23.1, 0.0, 35.7), "look": Vector3(25.0, 0.0, 36.4), "hold": ["rummage"]},
	"number_two": {"at": Vector3(28.6, 0.0, 35.2), "look": Vector3(28.6, 0.0, 37.0), "hold": ["screw", "", "hammer"]},
	"heat_sofa": {"at": Vector3(34.25, 0.0, 32.55), "look": Vector3(32.5, 0.0, 32.55), "sit": "sit", "from": Vector3(33.55, 0.0, 31.7)},
	"dials_1": {"at": Vector3(11.75, 0.0, 34.9), "look": Vector3(12.8, 0.0, 34.9), "hold": ["type", "", "counter"]},
	"dials_2": {"at": Vector3(9.3, 0.0, 35.75), "look": Vector3(9.3, 0.0, 36.8), "hold": ["counter", "type"]},
	"dials_desk": {"at": Vector3(6.05, 0.0, 33.1), "look": Vector3(5.1, 0.0, 33.1), "hold": ["counter", ""]},
	"dials_chart": {"at": Vector3(8.5, 0.0, 31.4), "look": Vector3(8.5, 0.0, 30.5), "hold": [""]},
	"dials_stool": {"at": Vector3(11.7, 0.0, 33.4), "look": Vector3(9.7, 0.0, 33.4), "sit": "sit_forward"},
	"nan_chair": {"at": Vector3(19.5, 0.0, 26.5), "look": Vector3(19.5, 0.0, 28.5), "sit": "sit"},
	"nan_kettle": {"at": Vector3(20.6, 0.0, 26.85), "look": Vector3(20.6, 0.0, 26.0), "hold": ["counter", ""]},
	"nan_plants": {"at": Vector3(17.55, 0.0, 25.3), "look": Vector3(16.7, 0.0, 25.3), "hold": ["counter", ""]},
	"nan_coats": {"at": Vector3(21.3, 0.0, 27.35), "look": Vector3(21.3, 0.0, 28.3), "hold": [""]},
	"nan_little_ones": {"at": Vector3(13.6, 0.0, 23.2), "look": Vector3(13.4, 0.0, 22.0), "hold": ["counter", ""]},
	"plate_stand": {"at": Vector3(17.5, 0.0, 44.3), "look": Vector3(16.2, 0.0, 42.0), "hold": [""]},
	"plate_sit": {"at": Vector3(17.2, 0.0, 44.6), "look": Vector3(16.2, 0.0, 42.0), "hold": ["sit_ground"]},
	"plate_open": {"at": Vector3(15.4, 0.0, 44.1), "look": Vector3(15.4, 0.0, 45.2), "hold": [""]},
	"stair_post": {"grid": "west", "at": Vector3(-15.2, 0.0, 19.9), "look": Vector3(-10.0, 0.0, 19.2), "hold": [""]},
	"stair_rail": {"grid": "west", "at": Vector3(-12.2, 0.0, 19.4), "look": Vector3(-12.2, 0.0, 10.0), "hold": [""]},
	"bed_0": {"at": Vector3(-11.35, 0.0, 22.4), "bed": 90.0},
	"bed_1": {"at": Vector3(-11.35, 0.0, 25.0), "bed": 90.0},
	"bed_2": {"at": Vector3(-11.35, 0.0, 27.6), "bed": 90.0},
	"bed_4": {"at": Vector3(-11.35, 0.0, 34.1), "bed": 90.0},
	"bed_5": {"at": Vector3(-4.85, 0.0, 22.4), "bed": -90.0},
	"bed_7": {"at": Vector3(-4.85, 0.0, 34.1), "bed": -90.0},
	"bed_nan": {"at": Vector3(17.4, 0.0, 22.9), "bed": 0.0},
	# Round the table for the toast (FourCrew.welcome).
	"toast_1": {"at": Vector3(-0.6, 0.0, 25.6), "look": Vector3(0.2, 0.0, 22.0), "hold": [""]},
	"toast_2": {"at": Vector3(0.5, 0.0, 26.2), "look": Vector3(0.2, 0.0, 22.0), "hold": [""]},
	"toast_3": {"at": Vector3(-1.5, 0.0, 26.6), "look": Vector3(0.2, 0.0, 22.0), "hold": [""]},
	"toast_4": {"at": Vector3(-0.2, 0.0, 27.3), "look": Vector3(0.2, 0.0, 22.0), "hold": [""]},
	"toast_5": {"at": Vector3(0.9, 0.0, 27.6), "look": Vector3(0.2, 0.0, 22.0), "hold": [""]},
	"toast_6": {"at": Vector3(-1.2, 0.0, 28.1), "look": Vector3(0.2, 0.0, 22.0), "hold": [""]},
}
const MEAL: Array = ["mess_1", "mess_2", "mess_3", "mess_4", "mess_serve"]
const IDLING: Array = ["cards_1", "cards_2", "tv_1", "tv_2", "barrel_1", "barrel_2", "hall_chat_1", "hall_chat_2", "plate_bench", "plate_bench_2"]
const WASH: Array = ["sink_1", "sink_2", "machine", "wash_bench"]
const WORK: Array = ["work_1", "work_2", "number_two", "coal", "hall_bench", "hall_bench_2", "barrel_1"]
const WATCH: Array = ["stair_post", "stair_rail"]
## Who -> [hour it starts, places], round the clock. `after` takes over for
## someone with a job to be found for, once `till` has happened.
const PLANS := {
	"four_boy_0": {"plan": [[6.0, ["bed_0"]], [13.0, WASH], [14.0, MEAL], [15.5, IDLING], [20.0, WORK]]},
	"four_boy_1": {"plan": [[7.0, WASH], [8.0, MEAL], [9.5, WORK], [16.0, IDLING], [19.0, MEAL], [20.5, IDLING], [23.0, ["bed_1"]]]},
	"four_boy_2": {"plan": [[6.0, WASH], [7.0, MEAL], [8.0, WORK], [14.0, WATCH], [18.0, MEAL], [19.5, IDLING], [22.0, ["bed_2"]]]},
	"four_boy_3": {"plan": [[6.5, MEAL], [8.0, WATCH], [14.0, WORK], [18.5, MEAL], [20.0, WASH], [21.0, IDLING], [22.5, ["bed_0"]]]},
	"four_boy_4": {"plan": [[0.0, WORK], [7.0, MEAL], [8.0, ["bed_7"]], [15.0, WASH], [16.0, IDLING], [20.0, MEAL], [21.5, WORK]]},
	"four_boy_5": {"plan": [[6.0, ["bed_4"]], [13.0, MEAL], [14.5, IDLING], [17.5, MEAL], [18.5, WATCH]]},
	"four_hobb": {"plan": [[8.0, ["bed_1"]], [15.0, MEAL], [16.0, ["stoke", "coal", "stoke", "heat_sofa", "number_two"]]]},
	"four_cook": {"plan": [[5.0, ["stove", "chop", "stove_2", "pantry", "stove"]], [21.5, ["bed_4"]]]},
	"four_dials": {"plan": [[0.0, ["dials_1", "dials_stool", "dials_2"]], [7.0, ["dials_1", "dials_2", "dials_desk", "dials_chart", "dials_stool"]]], "till": "lift_running",
		"after": [[1.0, ["bed_7"]], [7.5, ["dials_1", "dials_2", "dials_desk", "dials_chart"]], [13.0, MEAL], [14.0, ["dials_1", "dials_2", "dials_desk", "dials_stool"]], [19.0, MEAL], [20.5, IDLING]]},
	"four_tallow": {"plan": [[0.0, ["nan_chair"]], [6.0, ["nan_chair", "nan_kettle", "nan_plants", "nan_coats"]], [22.0, ["nan_chair"]]], "till": "lift_running",
		"after": [[6.0, ["nan_kettle", "nan_plants", "nan_chair"]], [10.0, ["nan_little_ones", "nan_chair"]], [12.0, MEAL], [13.0, ["nan_chair", "nan_plants", "nan_coats", "nan_little_ones"]], [18.0, MEAL], [19.5, ["nan_chair", "nan_kettle"]], [23.0, ["bed_nan"]]]},
	"four_peg": {"plan": [[0.0, ["plate_stand", "plate_sit"]]], "till": "four_done",
		"after": [[7.0, MEAL], [8.5, ["plate_open", "barrel_1", "barrel_2", "work_2"]], [13.0, MEAL], [14.0, IDLING], [18.0, MEAL], [19.0, ["plate_open", "cards_1", "cards_2", "tv_1"]], [22.0, ["bed_5"]]]},
}
## Seconds in one place, and with one thing to do there.
const STAY := Vector2(35.0, 90.0)
const HOLD_SPELL := Vector2(8.0, 18.0)
## Longest they'll spend getting anywhere.
const TRIP := 70.0
## Feet in front of the middle of a seat (tools/character/npc_motion.py).
const SEAT_BACK := 0.47
const LIE_TIME := 0.8
const MATTRESS := 0.47
## From the middle of a bed: where their feet go lying down, and where they
## stand to get in, at the foot of it.
const FEET := 0.84
const FOOT_END := 1.42
## How long they stop for you.
const GREET_TIME := 4.5

enum State { WAIT, GOING, THERE, BED, GREET }

var person: BoozerPatron
var crew: FourCrew
var state := State.WAIT
## Where they are, or are on the way to (PLACES).
var place := ""
## Somewhere they've been asked to be, whatever the hour.
var called := ""

var _timer := 0.0
var _hold_in := 0.0
var _lump: Node3D
var _was := State.WAIT
var _moving: Tween


func _ready() -> void:
	person.arrived.connect(_on_arrived)
	# As near as they can get: they'll try somewhere else.
	person.blocked.connect(func() -> void:
		if state == State.GOING:
			_give_up())


static func has_plan(id: String) -> bool:
	return PLANS.has(id)


## Where they might be at this hour.
func likes(hour: float) -> Array:
	if called != "":
		return [called]
	var mine: Dictionary = PLANS[person.npc_id]
	var plan: Array = mine["plan"]
	if mine.has("till") and DialogueState.has_flag(mine["till"]):
		plan = mine["after"]
	var now: Array = plan[-1]
	for block: Array in plan:
		if hour >= float(block[0]):
			now = block
	return now[1]


func is_asleep() -> bool:
	return state == State.BED


## Under the blankets, and only a lump.
func is_tucked_in() -> bool:
	return is_instance_valid(_lump)


func is_settled() -> bool:
	return state in [State.THERE, State.BED]


## `seen`: you might be looking.
func tick(delta: float, hour: float, seen: bool) -> void:
	if person.in_conversation:
		return
	_timer -= delta
	var wanted := likes(hour)
	match state:
		State.WAIT:
			if _timer <= 0.0:
				_choose(wanted, seen)
		State.GOING:
			if not seen or _timer <= 0.0:
				_put_at(place)
			elif place not in wanted:
				_choose(wanted, seen)
		State.THERE:
			if place not in wanted or (_timer <= 0.0 and wanted.size() > 1):
				_choose(wanted, seen)
			else:
				_carry_on(delta)
		State.BED:
			if place not in wanted:
				if seen and is_tucked_in():
					_get_up()
				elif not seen:
					_rise()
					_choose(wanted, seen)
		State.GREET:
			if _timer <= 0.0:
				person.stop_action()
				if _was == State.GOING:
					state = State.GOING
					_timer = TRIP
					person.walk_to(_way_in(place))
				else:
					_arrive(place)


func _choose(wanted: Array, seen: bool) -> void:
	var free := wanted.filter(func(id: String) -> bool: return id != place and crew.is_free(id, self))
	if free.is_empty():
		if place in wanted:
			_timer = randf_range(STAY.x, STAY.y)
			return
		# Somebody's in it: wait about for it, out of the way.
		free = ["hall_bench", "hall_bench_2", "barrel_2", "plate_bench_2", "hall_chat_1", "wash_bench"].filter(func(id: String) -> bool: return id != place and crew.is_free(id, self))
		if free.is_empty() or (state == State.THERE and seen and _timer > 0.0):
			return
	place = free.pick_random()
	person.stop_action()
	if seen:
		state = State.GOING
		_timer = TRIP
		person.walk_to(_way_in(place))
	else:
		_put_at(place)


func _give_up() -> void:
	place = ""
	state = State.WAIT
	_timer = randf_range(1.0, 3.0)


func _on_arrived() -> void:
	if state == State.GOING:
		_arrive(place)


# --- Places ------------------------------------------------------------------------------

func _grid(id: String) -> RoomGrid:
	return crew.floor_four.get((PLACES[id] as Dictionary).get("grid", "north")) as RoomGrid


func _world(id: String, spot: Vector3) -> Vector3:
	return _grid(id).to_global(spot)


static func _out(spec: Dictionary) -> Vector3:
	return ((spec["look"] as Vector3) - (spec["at"] as Vector3)).normalized()


## Where they walk to, for it.
func _way_in(id: String) -> Vector3:
	return _world(id, way_in(id))


## The same, on its grid.
static func way_in(id: String) -> Vector3:
	var spec: Dictionary = PLACES[id]
	if spec.has("bed"):
		return (spec["at"] as Vector3) + Basis(Vector3.UP, deg_to_rad(spec["bed"])) * Vector3(0.0, 0.0, FOOT_END)
	if spec.has("sit"):
		return spec.get("from", (spec["at"] as Vector3) + _out(spec) * (SEAT_BACK + 0.45))
	return spec["at"]


func _arrive(id: String) -> void:
	var spec: Dictionary = PLACES[id]
	state = State.THERE
	_timer = randf_range(STAY.x, STAY.y)
	_hold_in = 0.0
	if spec.has("bed"):
		_get_in()
		return
	person.home_look = crew.to_local(_world(id, spec["look"]))
	if spec.has("sit"):
		if not person.is_perched():
			person.perch(_seat(id), _world(id, spec["look"]), spec["sit"])
	else:
		person.face(_world(id, spec["look"]))


func _seat(id: String) -> Vector3:
	var spec: Dictionary = PLACES[id]
	return _world(id, (spec["at"] as Vector3) + _out(spec) * SEAT_BACK)


## There at once, as if they'd been there a while.
func _put_at(id: String) -> void:
	if state == State.BED:
		_rise()
	var spec: Dictionary = PLACES[id]
	place = id
	person.stop()
	person.forget_perch()
	person.global_position = _way_in(id)
	person.velocity = Vector3.ZERO
	state = State.THERE
	_timer = randf_range(STAY.x * 0.3, STAY.y)
	_hold_in = 0.0
	if spec.has("bed"):
		state = State.BED
		_hold(true)
		_tuck_in()
		return
	person.home_look = crew.to_local(_world(id, spec["look"]))
	if spec.has("sit"):
		person.perch(_seat(id), _world(id, spec["look"]), spec["sit"], true)
	else:
		person.settle()


## For the first time, as you come up.
func begin(hour: float) -> void:
	var free := likes(hour).filter(func(id: String) -> bool: return crew.is_free(id, self))
	if free.is_empty():
		free = IDLING.filter(func(id: String) -> bool: return crew.is_free(id, self))
	_put_at(free.pick_random())


func _carry_on(delta: float) -> void:
	var spec: Dictionary = PLACES[place]
	if person.is_perched() or not spec.has("hold"):
		return
	_hold_in -= delta
	if _hold_in > 0.0:
		return
	_hold_in = randf_range(HOLD_SPELL.x, HOLD_SPELL.y)
	var next: String = (spec["hold"] as Array).pick_random()
	if next == "":
		person.stop_action()
	elif not person.is_acting(next):
		person.play_action(next)


# --- Bed ---------------------------------------------------------------------------------

func _bed() -> Transform3D:
	var spec: Dictionary = PLACES[place]
	return _grid(place).global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(spec["bed"])), spec["at"])


func _get_in() -> void:
	state = State.BED
	_hold(true)
	var bed := _bed()
	# Flat on their back, head to the wall, and then the blanket over.
	_turn(bed.basis.z, 0.5)
	person.model.play_action_smooth("death", LIE_TIME, true)
	_move(bed * Vector3(0.0, MATTRESS, FEET), LIE_TIME)
	_moving.tween_interval(1.6)
	_moving.tween_callback(_tuck_in)


func _tuck_in() -> void:
	if is_tucked_in():
		return
	var batch := MeshBatch.new()
	PlantKit.sleeper(batch, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.0)), BoyzFront.BLANKETS[absi(hash(place)) % BoyzFront.BLANKETS.size()])
	_lump = Node3D.new()
	_lump.name = "%sAsleep" % person.name
	crew.add_child(_lump)
	_lump.global_transform = _bed()
	batch.build(_lump, "Blanket", false)
	person.visible = false


func _get_up() -> void:
	var bed := _bed()
	_lump.queue_free()
	_lump = null
	person.visible = true
	person.global_position = bed * Vector3(0.0, MATTRESS, FEET)
	_turn(bed.basis.z, 0.0)
	person.model.play_action_smooth("death", 0.0, true)
	_moving = person.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_moving.tween_interval(0.5)
	_moving.tween_callback(person.model.play_action_smooth.bind("interact", LIE_TIME))
	_moving.tween_property(person, "global_position", bed * Vector3(0.0, 0.0, FOOT_END), LIE_TIME)
	_moving.tween_callback(func() -> void:
		_rise()
		state = State.WAIT
		_timer = 0.3)


## On their feet by the bed, and their own again.
func _rise() -> void:
	if _moving:
		_moving.kill()
	if is_tucked_in():
		_lump.queue_free()
	_lump = null
	person.global_position = _way_in(place)
	_hold(false)
	person.visible = true


func _hold(held: bool) -> void:
	person.stop()
	person.stop_action()
	person.velocity = Vector3.ZERO
	person.set_physics_process(not held)
	person.collision_layer = 0 if held else 1
	person.agent.avoidance_enabled = not held
	var zone := person.get_node_or_null("TalkZone") as Area3D
	if zone:
		zone.monitorable = not held


func _move(to: Vector3, time: float) -> void:
	_moving = person.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_moving.tween_property(person, "global_position", to, time)


func _turn(way: Vector3, time: float) -> void:
	var to := atan2(-way.x, -way.z)
	if time <= 0.0:
		person.model.global_rotation.y = to
		return
	var from := person.model.global_rotation.y
	person.create_tween().tween_property(person.model, "global_rotation:y", from + angle_difference(from, to), time)


# --- You ---------------------------------------------------------------------------------

## Could stop and say something to you.
func can_greet() -> bool:
	return state in [State.WAIT, State.GOING, State.THERE] and not person.in_conversation


func greet(player: Node3D, line: String) -> void:
	person.glance_at(player, GREET_TIME)
	person.say(line)
	if person.is_perched() or state == State.WAIT:
		return
	_was = state
	state = State.GREET
	_timer = GREET_TIME
	person.stop()
	person.face(player.global_position)
	person.play_action("explain")

class_name TunnelRoutine
extends Node
## One person's day in the service ways (TunnelFolk.plan_of()): which place
## they're at, getting to the next, and being gone altogether when it isn't one
## you can follow them to. TunnelLife ticks it.

const STAY := Vector2(30.0, 80.0)
const HOLD_SPELL := Vector2(7.0, 16.0)
const TRIP := 60.0
## Feet in front of the middle of a seat (tools/character/npc_motion.py).
const SEAT_BACK := 0.47

enum State { WAIT, GOING, THERE }

var person: BoozerPatron
var life: TunnelLife
var spec: Dictionary
var plan: Array
var state := State.WAIT
var place := ""
## Somewhere they've been told to be, whatever the hour.
var called := ""
var run := false
## Following somebody, or otherwise not their own master.
var held := false

var _timer := 0.0
var _hold_in := 0.0


func _ready() -> void:
	person.arrived.connect(func() -> void:
		if state == State.GOING:
			_arrive())
	person.blocked.connect(func() -> void:
		if state == State.GOING:
			# Somebody's in the way. Have another go, or go somewhere else.
			place = ""
			state = State.WAIT
			_timer = randf_range(0.4, 1.6))


func likes(hour: float) -> Array:
	if not DialogueState.allows(spec):
		return ["out_shelf"]
	if called != "":
		return [called]
	var now: Array = plan[-1]
	for block: Array in plan:
		if hour >= float(block[0]):
			now = block
	return life.moved(now[1])


func is_gone() -> bool:
	return state == State.THERE and where().get("gone", false)


func is_there() -> bool:
	return state == State.THERE and not is_gone()


func where() -> Dictionary:
	return TunnelFolk.PLACES.get(place, {})


## `seen`: you might be looking.
func tick(delta: float, hour: float, seen: bool) -> void:
	if held or person.in_conversation:
		return
	_timer -= delta
	var wanted := likes(hour)
	match state:
		State.WAIT:
			if _timer <= 0.0:
				_choose(wanted, seen)
		State.GOING:
			if (not seen and called == "") or _timer <= 0.0:
				put_at(place)
			elif place not in wanted:
				_choose(wanted, seen)
		State.THERE:
			if place not in wanted or (_timer <= 0.0 and wanted.size() > 1):
				_choose(wanted, seen)
			elif seen:
				_carry_on(delta)


func _choose(wanted: Array, seen: bool) -> void:
	var free := wanted.filter(func(id: String) -> bool: return id != place and life.is_free(id, self))
	if free.is_empty():
		_timer = randf_range(4.0, 9.0) if place not in wanted else randf_range(STAY.x, STAY.y)
		if place in wanted or state == State.GOING:
			return
		# Somebody's in it. They'll come back.
		free = ["out_shelf"]
		if place == "out_shelf":
			return
	var from_nowhere := is_gone()
	place = free.pick_random()
	person.stop_action()
	if spec.get("fixed", false) or not seen and from_nowhere or (from_nowhere and where().get("gone", false)):
		put_at(place)
	elif not seen:
		put_at(place)
	else:
		life.put_about(person, true)
		state = State.GOING
		_timer = TRIP
		person.walk_to(life.world(_way_in(place)), run)


static func _flat(at: Vector2) -> Vector3:
	return Vector3(at.x, TunnelLooks.Y + 0.05, at.y)


static func _way_in(id: String) -> Vector3:
	var it: Dictionary = TunnelFolk.PLACES[id]
	if it.has("sit"):
		return _flat(it["at"]) + _out(it) * (SEAT_BACK + 0.4)
	return _flat(it["at"])


static func _out(it: Dictionary) -> Vector3:
	return (_flat(it["look"]) - _flat(it["at"])).normalized()


func _arrive() -> void:
	state = State.THERE
	_timer = randf_range(STAY.x, STAY.y) * (0.5 if spec.get("child", false) or spec.has("cart") else 1.0)
	_hold_in = 0.0
	var it := where()
	if it.get("gone", false):
		person.stop()
		life.put_about(person, false)
		return
	person.home_look = life.world(_flat(it["look"]))
	if it.has("sit"):
		if not person.is_perched():
			person.perch(life.world(_flat(it["at"]) + _out(it) * SEAT_BACK), life.world(_flat(it["look"])), it["sit"])
	else:
		person.face(life.world(_flat(it["look"])))


## There at once, as if they'd been there a while.
func put_at(id: String) -> void:
	place = id
	var it := where()
	person.stop()
	person.forget_perch()
	person.stop_action()
	person.global_position = life.world(_way_in(id))
	person.velocity = Vector3.ZERO
	state = State.THERE
	_timer = randf_range(STAY.x * 0.2, STAY.y)
	_hold_in = 0.0
	var gone: bool = it.get("gone", false)
	life.put_about(person, not gone)
	if gone:
		return
	person.home_look = life.world(_flat(it["look"]))
	if it.has("sit"):
		person.perch(life.world(_flat(it["at"]) + _out(it) * SEAT_BACK), life.world(_flat(it["look"])), it["sit"], true)
	else:
		person.settle()


func _carry_on(delta: float) -> void:
	var it := where()
	if person.is_perched() or not it.has("hold") or life.is_chatting(person):
		return
	_hold_in -= delta
	if _hold_in > 0.0:
		return
	_hold_in = randf_range(HOLD_SPELL.x, HOLD_SPELL.y)
	var next: String = (it["hold"] as Array).pick_random()
	if next == "":
		person.stop_action()
	elif not person.is_acting(next):
		person.play_action(next)

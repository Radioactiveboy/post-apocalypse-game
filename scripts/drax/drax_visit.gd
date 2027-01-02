class_name DraxVisit
extends Node3D
## Drax Industries come about a lost case. Once somebody's told you what was in
## it (LiftQuest.CHEMIST), the transit gate opens the next time it's shop hours,
## the klaxon goes and the PA tells everybody to keep out of their way: there's
## a white carrier in the lock, and Julian Ashgrove (DraxRep) gets down from it
## with two contractors (DraxContractor) who don't say much. They walk the
## length of the atrium to the lifts and wait there. At curfew they walk back out the way they came, and they're back in
## the morning, till he's got what he came for, or it's too late and he's told
## you so (GONE). Then he goes off up a service alley instead.
##
## Come down later in the day, or load a game, and they're there already. Go
## indoors while they're on their way, and they've got there by the time you
## come out.
##
## Lay a hand on them, and the contractors turn round. He leaves that to them.
##
## Child of the level, in the north side's frame (LiftHall). Flags only.

const VISIT := "drax_visit"
const GONE := "drax_gone"
const FACTION := "drax"
const REP := Vector3(1.0, 0.0, 37.6)
const GUARDS: Array[Vector3] = [Vector3(-0.5, 0.0, 38.7), Vector3(2.5, 0.0, 38.7)]
const LOOKS_AT := Vector3(1.0, 0.0, 30.0)
const FAR_OFF := 30.0
## Beside the carrier, and the way in from there (world space): round its nose,
## past Vetch and through the gap in the Kings' barricade to where the floor's
## mesh starts.
const SET_DOWN := Vector3(3.0, 0.0, 47.6)
const WAY_IN: Array[Vector3] = [Vector3(2.7, 0.0, 44.3), Vector3(-0.3, 0.0, 42.4), Vector3(-0.3, 0.0, 31.0)]
const ABREAST := 0.8
## They walk in at this hour. Later than that they've been here a while.
const ARRIVES_TILL := HiveClock.CURFEW_END + 1.0
## Once the PA's done saying good morning (hours).
const AFTER_ALL_CLEAR := 0.15
## Stuck on the way for this long (s), he's there as soon as you look away.
const WALK_TIMEOUT := 150.0
## What breaking a contractor does to how they think of you.
const BROKEN := -15
## What the PA says, by take (tools/audio/pa_announcements.py, "visitors").
const PA_EVENT := "visitors"
const PA_WORDS: Array[String] = [
	"Attention. A party from Drax Industries is arriving, by Transit Gate 14 South. Hive dwellers will steer clear of their party, to avoid repercussions.",
	"Notice. Drax Industries has arrived. Hive dwellers are to steer clear of their party. Do not approach them. Do not speak to them. There will be repercussions.",
]

## "away", "gate" (waiting for it to open), "in", "here", "out" (to the gate,
## or the alley), "gate_out" or "off" (through it).
var stage := "away"

var _rep: DraxRep
var _squad: Array[DraxContractor] = []
var _look := 1.0
var _spoken := false
var _down := {}
var _timer := 0.0
var _walking_for := 0.0
var _tannoy: LiftCommotion.Tannoy


func _ready() -> void:
	_tannoy = LiftCommotion.Tannoy.new()
	_tannoy.name = "Tannoy"
	add_child(_tannoy)
	_listen.call_deferred()


func _listen() -> void:
	var pa := get_tree().get_first_node_in_group(PaSystem.GROUP) as PaSystem
	if pa:
		pa.event_announced.connect(_on_announced)


## In writing too, after the chime: it's a bad tannoy.
func _on_announced(event: String, take: int) -> void:
	if event != PA_EVENT or not is_visible_in_tree():
		return
	await get_tree().create_timer(1.6, false).timeout
	var player := _player_node()
	if player and is_inside_tree():
		_tannoy.global_position = player.global_position
		OverheardLines.hear(_tannoy, PA_WORDS[take - 1], 9.5)


func _process(delta: float) -> void:
	_on_the_way(delta)
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.7
	if is_instance_valid(_rep) and _rep.in_conversation and DialogueState.has_flag(LiftQuest.PROOF):
		_spoken = true
	var due := wanted() and _open_hours() and not _spoken
	match stage:
		"away":
			if due and is_visible_in_tree():
				_come()
		"here":
			if not due and not _rep.in_conversation and not _is_fight():
				_leave()
		_:
			# You've gone indoors: nobody's watching them walk.
			if not is_visible_in_tree() or (_walking_for > WALK_TIMEOUT and _unseen()):
				_skip()


static func wanted() -> bool:
	return DialogueState.has_flag(LiftQuest.CHEMIST) and not DialogueState.has_flag(GONE)


func _open_hours() -> bool:
	var clock := HiveClock.find(get_tree())
	return clock == null or not clock.curfew


func _player_node() -> Node3D:
	return get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D


## Nobody near him, nor near where he'll be.
func _unseen() -> bool:
	var player := _player_node()
	if player == null:
		return true
	if is_instance_valid(_rep) and player.global_position.distance_to(_rep.global_position) < FAR_OFF:
		return false
	return player.global_position.distance_to(global_transform * REP) > FAR_OFF


func _standing() -> Array[DraxContractor]:
	var up: Array[DraxContractor] = []
	for one: Variant in _squad:
		if is_instance_valid(one) and not (one as DraxContractor).stats.dead:
			up.append(one)
	return up


func _is_fight() -> bool:
	return _standing().any(func(one: DraxContractor) -> bool: return one.is_engaged())


# --- Coming -----------------------------------------------------------------------

func _come() -> void:
	var clock := HiveClock.find(get_tree())
	var first := not DialogueState.has_flag(VISIT)
	if clock and clock.hour >= HiveClock.CURFEW_END and clock.hour < HiveClock.CURFEW_END + AFTER_ALL_CLEAR:
		return
	if first or (clock and clock.hour >= HiveClock.CURFEW_END and clock.hour < ARRIVES_TILL):
		var gate := TransitGate.find(get_tree())
		if gate == null or not gate.let_visitors():
			return
		_bring(SET_DOWN, Vector3.FORWARD)
		for one in _standing():
			one.global_position = SET_DOWN + Vector3(_flank(one), 0.0, 1.3)
			one.escort(_rep, _flank(one))
			one.add_collision_exception_with(gate.barrier)
		_rep.add_collision_exception_with(gate.barrier)
		_rep.stand(false)
		_go("gate", TransitGate.UNBOLT_TIME + TransitGate.OPEN_TIME - 0.6)
		PaSystem.announce_event(get_tree(), PA_EVENT)
		if first and _player_node():
			_player_node().emit_signal("message", "A klaxon, from the south end. Somebody's opening the transit gate")
	elif _unseen():
		_bring(global_transform * REP, global_basis * Vector3.FORWARD)
		for one in _standing():
			one.global_position = _post(one)
		_settle()
	else:
		return
	DialogueState.set_flag(VISIT)


func _bring(at: Vector3, facing: Vector3) -> void:
	_clear_away()
	_rep = DraxRep.new()
	_rep.name = "DraxRep"
	_rep.top_level = true
	_rep.position = at
	add_child(_rep)
	_rep.model.snap_facing(facing.normalized())
	_rep.led.connect(_on_led)
	_rep.arrived.connect(_on_arrived)
	_rep.blocked.connect(_on_blocked)
	for k in GUARDS.size():
		if _down.has(k):
			continue
		var one := DraxContractor.new()
		one.name = "DraxContractor%d" % k
		one.set_meta("post", k)
		one.be(k)
		one.home = at
		one.position = at
		one.lurk_facing = facing.normalized()
		one.top_level = true
		add_child(one)
		var player := _player_node()
		if player:
			one.bind(player, player.get("stats"))
		one.add_to_group(GameMusic.ENEMY_GROUP)
		one.defeated.connect(_on_broken.bind(k))
		_squad.append(one)


func _on_broken(k: int) -> void:
	_down[k] = true
	var player := _player_node()
	if player and player.get("relations") is Relations:
		(player.get("relations") as Relations).change(FACTION, BROKEN)


func _post(one: DraxContractor) -> Vector3:
	return global_transform * GUARDS[int(one.get_meta("post"))]


func _flank(one: DraxContractor) -> float:
	return -ABREAST if int(one.get_meta("post")) == 0 else ABREAST


## Where they stand all day.
func _settle() -> void:
	stage = "here"
	var facing := (global_basis * Vector3.FORWARD).normalized()
	_rep.stand(true)
	_rep.face(global_transform * LOOKS_AT)
	for one in _standing():
		one.take_post(_post(one), facing)


# --- Going ------------------------------------------------------------------------

func _leave() -> void:
	_rep.stand(false)
	for one in _standing():
		one.escort(_rep, _flank(one))
	if _spoken:
		DialogueState.set_flag(GONE)
	_go("out")
	_rep.walk_to(_way_out())


## Done with this block's front door, or only for the night.
func _way_out() -> Vector3:
	return Townsfolk.HOME_DOORS[2] if _spoken else WAY_IN[-1]


func _go(to: String, wait := 0.0) -> void:
	stage = to
	_timer = wait
	_walking_for = 0.0


func _on_the_way(delta: float) -> void:
	if not is_instance_valid(_rep) or stage == "here":
		return
	var fight := _is_fight()
	_rep.waiting = fight
	if fight or _rep.in_conversation:
		return
	_walking_for += delta
	if _timer <= 0.0:
		return
	_timer -= delta
	if _timer > 0.0:
		return
	match stage:
		"gate":
			stage = "in"
			_rep.lead(WAY_IN)
		"in":
			_rep.walk_to(global_transform * REP)
		"out":
			_rep.walk_to(_way_out())
		"gate_out":
			stage = "off"
			var back: Array[Vector3] = WAY_IN.slice(0, 2)
			back.reverse()
			back.append(SET_DOWN)
			_rep.lead(back)
		"off":
			_clear_away()


## The end of the bit with no mesh under it.
func _on_led() -> void:
	var gate := TransitGate.find(get_tree())
	if gate:
		gate.visitors_done()
	if stage == "in":
		_rep.walk_to(global_transform * REP)
	elif stage == "off":
		# Not till the leaves have met.
		_timer = TransitGate.SHUT_TIME + 0.3


func _on_arrived() -> void:
	if stage == "in":
		_settle()
	elif stage == "out" and _spoken:
		_clear_away()
	elif stage == "out":
		var gate := TransitGate.find(get_tree())
		if gate and gate.let_visitors():
			_go("gate_out", TransitGate.UNBOLT_TIME + TransitGate.OPEN_TIME - 0.6)
			for one in _standing():
				one.add_collision_exception_with(gate.barrier)
			_rep.add_collision_exception_with(gate.barrier)
		else:
			_timer = 3.0


## Somebody in the way. He waits for them to notice who he is.
func _on_blocked() -> void:
	_timer = 1.5


## On to where they were going.
func _skip() -> void:
	var gate := TransitGate.find(get_tree())
	if gate:
		gate.visitors_done()
	if stage in ["gate", "in"]:
		_rep.global_position = global_transform * REP
		_rep.model.snap_facing((global_basis * Vector3.FORWARD).normalized())
		for one in _standing():
			one.global_position = _post(one)
		_settle()
	else:
		_clear_away()


func _clear_away() -> void:
	stage = "away"
	if is_instance_valid(_rep):
		_rep.queue_free()
	_rep = null
	var bodies: Array[DraxContractor] = []
	for one: Variant in _squad:
		if not is_instance_valid(one):
			continue
		# Anybody they've left behind is the Recyclers' business.
		if (one as DraxContractor).stats.dead and not _unseen():
			bodies.append(one)
		else:
			(one as Node).queue_free()
	_squad = bodies

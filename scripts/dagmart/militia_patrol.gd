class_name MilitiaPatrol
extends Node
## Dagbore's night watch on the Dag-Mart (DagMart adds it): two Militia
## conscripts (MilitiaMan) who turn up once curfew's on, walk along the front,
## down the alley and past the staff door, and back, and go home when it
## lifts, once nobody's looking. While they're round one side they can't see
## the other.
##
## Like the NightProwlers they're made with the level and switched off by
## day, and anybody who's killed is replaced the next night.

const ARRIVAL := Vector2(5.0, 12.0)
const CHECK_TIME := 1.0
const UNSEEN_DISTANCE := 25.0
## How far off they'll notice the shop being robbed, if they can see it.
const WATCH_RANGE := 14.0
## Along the front, down the alley two units along, and up the service
## corridor to the staff door: from the shop's front, in its space.
const BEAT: Array[Vector3] = [
	Vector3(-0.5, 0.0, -3.4), Vector3(-2.6, 0.0, -4.6), Vector3(8.0, 0.0, -4.0), Vector3(16.0, 0.0, -2.5), Vector3(16.0, 0.0, 10.2),
	Vector3(8.0, 0.0, 10.4), Vector3(2.6, 0.0, 10.4), Vector3(8.0, 0.0, 10.2), Vector3(16.0, 0.0, 10.2), Vector3(16.0, 0.0, -2.5), Vector3(8.0, 0.0, -5.5),
]
## Where they come from, if that's out of your sight: the alley.
const FIRST := 4
const HOME := Vector3(-0.5, 0.0, -4.2)
const MATE_AT := Vector3(1.4, 0.0, -0.6)

var men: Array[MilitiaMan] = [null, null]
var out := false

var _shop: Node3D
var _level: Node3D
var _player: Node3D
var _pending := false
var _wait := 0.0
var _curfew := false


## `level` is what they walk about on, and get added to.
func bind(shop: Node3D, level: Node3D, player: Node3D) -> void:
	_shop = shop
	_level = level
	_player = player
	for i in men.size():
		_spawn(i)
	var clock := HiveClock.find(get_tree())
	if clock:
		clock.curfew_changed.connect(_on_curfew_changed)
		if clock.curfew:
			_on_curfew_changed(true)


## Sets them on the player, if either's near enough to `at` to see it (or,
## without `by_eye`, to hear it).
func notice(at: Vector3, by_eye := true) -> bool:
	if not out:
		return false
	for man in men:
		if _alive(man) and man.global_position.distance_to(at) < WATCH_RANGE and not (by_eye and _blocked(man.global_position, _player.global_position)):
			for other in men:
				if _alive(other):
					other.raise_alarm()
			return true
	return false


func _on_curfew_changed(curfew: bool) -> void:
	_curfew = curfew
	_pending = true
	_wait = randf_range(ARRIVAL.x, ARRIVAL.y) if curfew else 0.0
	if curfew:
		for i in men.size():
			if not _alive(men[i]):
				_spawn(i)


func _process(delta: float) -> void:
	if not _pending:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = CHECK_TIME
	if out == _curfew:
		_pending = false
		return
	if _curfew:
		# From wherever on their beat you aren't looking.
		for i in BEAT.size():
			var start := (i + FIRST) % BEAT.size()
			if _unseen(_shop.to_global(BEAT[start])):
				_set_out(true, start)
				return
		return
	for man in men:
		if _alive(man) and (man.is_fighting() or man.in_conversation or not _unseen(man.global_position)):
			return
	_set_out(false)


func _set_out(now_out: bool, start := FIRST) -> void:
	out = now_out
	_pending = false
	for man in men:
		if _alive(man):
			_switch(man, now_out)
			if now_out:
				man.start_at(start)


func _alive(man: MilitiaMan) -> bool:
	return man != null and is_instance_valid(man) and man.state != Thug.State.DOWN


func _spawn(i: int) -> void:
	var man := MilitiaMan.new()
	man.name = "Militia%d" % (i + 1)
	man.dress_as(i)
	man.home = _shop.to_global(HOME + (MATE_AT if i == 1 else Vector3.ZERO))
	man.lurk_facing = _shop.global_basis * Vector3.RIGHT
	for point in BEAT:
		man.patrol.append(_shop.to_global(point))
	if i == 1:
		man.leader = men[0]
		man.mate = men[0]
	man.position = man.home
	_level.add_child(man, true)
	man.bind(_player, _player.get("stats"))
	men[i] = man
	if i == 0 and _alive(men[1]):
		men[1].leader = man
	_switch(man, false)


func _switch(man: MilitiaMan, on: bool) -> void:
	if on:
		man.process_mode = Node.PROCESS_MODE_INHERIT
		man.show()
		man.reset_to_home()
	else:
		man.hide()
		# Also takes him out of the physics world (disable_mode REMOVE).
		man.process_mode = Node.PROCESS_MODE_DISABLED


func _unseen(point: Vector3) -> bool:
	return _player.global_position.distance_to(point) > UNSEEN_DISTANCE or _blocked(_player.global_position, point)


func _blocked(from: Vector3, to: Vector3) -> bool:
	var exclude: Array[RID] = []
	if _player is CollisionObject3D:
		exclude.append((_player as CollisionObject3D).get_rid())
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.6, to + Vector3.UP * 1.3, 1, exclude)
	return not _shop.get_world_3d().direct_space_state.intersect_ray(query).is_empty()

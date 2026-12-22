class_name NightProwlers
extends Node
## The Kronos Kings' night crew (NightThug): once curfew is on (HiveClock)
## they come out one by one and walk beats on the north, east and west
## concourses, where Dagbore's lamps are dimmest, and jump anyone still
## about. When curfew lifts they slink off, once nobody's watching. Nobody
## walks the south side: that's where the gate is, and where you come round
## after a beating.
##
## They're built when the level is (so each bakes its navigation mesh at
## load, not in the middle of the night) and kept switched off, hidden and
## out of the physics world, by day. One who's killed stays dead and a
## fresh one takes his beat the next night.
##
## Add it to the world, then bind() it with the player.

## Seconds between curfew and each of them turning up, so they arrive
## one by one rather than all at the klaxon.
const ARRIVAL_DELAY := Vector2(8.0, 45.0)
## He only appears or goes when the player is at least this far off or
## can't see his spot.
const UNSEEN_DISTANCE := 25.0
const CHECK_TIME := 1.0
## The beats, in world space: where each starts (his home, the centre of his
## leash) and the loop he walks.
const BEATS: Array[Dictionary] = [
	# West concourse, past the Kings' stair.
	{"home": Vector3(-26.0, 0.0, 0.0), "patrol": [Vector3(-26.0, 0.0, 0.0), Vector3(-25.0, 0.0, -13.0), Vector3(-27.0, 0.0, 0.0), Vector3(-25.5, 0.0, 13.0)]},
	# North concourse, in front of the hab lifts.
	{"home": Vector3(0.0, 0.0, -26.0), "patrol": [Vector3(0.0, 0.0, -26.0), Vector3(13.0, 0.0, -25.0), Vector3(0.0, 0.0, -27.0), Vector3(-13.0, 0.0, -25.5)]},
	# East concourse, by the stairs up.
	{"home": Vector3(26.0, 0.0, 0.0), "patrol": [Vector3(26.0, 0.0, 0.0), Vector3(25.0, 0.0, 13.0), Vector3(27.0, 0.0, 0.0), Vector3(25.5, 0.0, -13.0)]},
]

var _player: Node3D
var _player_stats: SurvivalStats
## One per beat: the thug walking it and his health bar.
var _thugs: Array[NightThug] = []
var _bars: Array[EnemyHealthBar] = []
## Whether each is out on his beat, and whether he's due to change that
## (out at curfew, off in the morning) once `_wait` runs down.
var _out: Array[bool] = []
var _pending: Array[bool] = []
var _wait: Array[float] = []
var _curfew := false


func bind(player: Node3D, player_stats: SurvivalStats) -> void:
	_player = player
	_player_stats = player_stats
	for i in BEATS.size():
		_thugs.append(null)
		_bars.append(null)
		_out.append(false)
		_pending.append(false)
		_wait.append(0.0)
		_spawn(i)
	_bind_clock.call_deferred()


func _bind_clock() -> void:
	var clock := HiveClock.find(get_tree())
	if clock == null:
		return
	clock.curfew_changed.connect(_on_curfew_changed)
	if clock.curfew:
		_on_curfew_changed(true)


func _on_curfew_changed(curfew: bool) -> void:
	_curfew = curfew
	for i in _thugs.size():
		if not curfew and not _alive(i):
			# Morning: a fresh one for any beat whose man went down.
			_spawn(i)
		_pending[i] = true
		_wait[i] = randf_range(ARRIVAL_DELAY.x, ARRIVAL_DELAY.y) if curfew else 0.0


func _process(delta: float) -> void:
	for i in _thugs.size():
		if not _pending[i]:
			continue
		_wait[i] -= delta
		if _wait[i] > 0.0:
			continue
		_wait[i] = CHECK_TIME
		if not _alive(i) or _out[i] == _curfew:
			_pending[i] = false
			continue
		var thug := _thugs[i]
		if _curfew and _unseen(thug.home):
			_set_out(i, true)
			_pending[i] = false
		elif not _curfew and not thug.is_engaged() and _unseen(thug.global_position):
			_set_out(i, false)
			_pending[i] = false


func _alive(i: int) -> bool:
	var thug := _thugs[i]
	return thug != null and is_instance_valid(thug) and thug.state != Thug.State.DOWN


## A new thug for beat `i`, switched off until curfew.
func _spawn(i: int) -> void:
	var beat: Dictionary = BEATS[i]
	var thug := NightThug.new()
	thug.name = "NightThug%d" % (i + 1)
	thug.home = beat["home"]
	var points: Array = beat["patrol"]
	for point: Vector3 in points:
		thug.patrol.append(point)
	var first: Vector3 = points[1] - points[0]
	thug.lurk_facing = Vector3(first.x, 0.0, first.z).normalized()
	thug.position = thug.home
	# Beside the level (not under this node), so his navigation mesh is
	# baked from it.
	get_parent().add_child(thug, true)
	thug.bind(_player, _player_stats)
	if _bars[i] and is_instance_valid(_bars[i]):
		_bars[i].queue_free()
	var bar := EnemyHealthBar.new()
	bar.name = "NightThugBar%d" % (i + 1)
	add_child(bar)
	bar.bind(thug)
	_bars[i] = bar
	_thugs[i] = thug
	_out[i] = true
	_set_out(i, false)


func _set_out(i: int, out: bool) -> void:
	var thug := _thugs[i]
	if out == _out[i]:
		return
	_out[i] = out
	if out:
		thug.process_mode = Node.PROCESS_MODE_INHERIT
		thug.show()
		thug.reset_to_home()
		thug.add_to_group(GameMusic.ENEMY_GROUP)
	else:
		thug.remove_from_group(GameMusic.ENEMY_GROUP)
		thug.hide()
		# Also takes him out of the physics world (disable_mode REMOVE).
		thug.process_mode = Node.PROCESS_MODE_DISABLED


## True if the player is far from `point`, or can't see it.
func _unseen(point: Vector3) -> bool:
	if _player == null:
		return true
	if _player.global_position.distance_to(point) > UNSEEN_DISTANCE:
		return true
	var space := _player.get_world_3d().direct_space_state
	var exclude: Array[RID] = []
	if _player is CollisionObject3D:
		exclude.append((_player as CollisionObject3D).get_rid())
	var query := PhysicsRayQueryParameters3D.create(_player.global_position + Vector3.UP * 1.6, point + Vector3.UP * 1.2, 1, exclude)
	return not space.intersect_ray(query).is_empty()

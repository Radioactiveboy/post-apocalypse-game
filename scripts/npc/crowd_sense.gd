class_name CrowdSense
extends Node
## What makes a crowd look like one: people look up at somebody walking past,
## watch a fight nearby, and get out of the way of one that's too close.
##
## One node looks round for everyone, a few of them at a time, so it costs
## next to nothing however many there are. Townsfolk adds it.

## People looked round for each time.
const AT_A_TIME := 4
const EVERY := 0.1
## Somebody walking by this close may get a look, for so long (s), and then
## not from the same person for a while.
const PASSING := 3.6
const MOVING := 0.5
const GLANCE := Vector2(0.9, 2.2)
const GLANCE_CHANCE := 0.5
const GLANCE_REST := Vector2(3.0, 9.0)
## A fight's watched from this far off, and backed away from within the second
## of these, to the third.
const FIGHT_SEEN := 15.0
const FIGHT_CLOSE := 5.5
const FIGHT_CLEAR := 8.0
## They get on with it this long after the last of it (ms).
const FIGHT_OVER := 4000
## Heads bent over these: no looking up.
const BUSY: Array[String] = ["pray", "fix", "asleep"]

var town: Townsfolk

var _wait := 0.0
var _next := 0
var _rested := {}  # Npc -> when they may glance again (ms)
var _watching := {}  # NpcRoutine -> when they last had a fight to watch (ms)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or town == null:
		return
	_wait = EVERY
	var crowd := get_tree().get_nodes_in_group("npcs")
	if crowd.is_empty():
		return
	var brawlers := _brawlers()
	for i in mini(AT_A_TIME, crowd.size()):
		_next = (_next + 1) % crowd.size()
		var npc := crowd[_next] as Npc
		if npc == null or not npc.visible or not npc.can_process() or npc.in_conversation:
			continue
		if not _mind_fight(npc, brawlers):
			_mind_passers(npc, crowd)
	for routine: NpcRoutine in _watching.keys():
		if not is_instance_valid(routine):
			_watching.erase(routine)
		elif Time.get_ticks_msec() - int(_watching[routine]) > FIGHT_OVER:
			_watching.erase(routine)
			routine.dismiss()


func _brawlers() -> Array[Node3D]:
	var brawlers: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if node is Thug and (node as Thug).is_brawling():
			brawlers.append(node)
	return brawlers


func _mind_fight(npc: Npc, brawlers: Array[Node3D]) -> bool:
	var nearest: Node3D = null
	var distance := FIGHT_SEEN
	for brawler in brawlers:
		var off := npc.global_position.distance_to(brawler.global_position)
		if brawler != npc and off < distance and absf(npc.global_position.y - brawler.global_position.y) < 2.5:
			nearest = brawler
			distance = off
	if nearest == null:
		return false
	npc.glance_at(nearest, 1.5)
	var routine := town.routine_for(npc)
	if routine == null:
		return true
	if _watching.has(routine):
		_watching[routine] = Time.get_ticks_msec()
		npc.face(nearest.global_position)
	if distance < FIGHT_CLOSE and (routine.is_free() or (_watching.has(routine) and routine.has_joined())):
		var away := npc.global_position - nearest.global_position
		away.y = 0.0
		var target := nearest.global_position + away.normalized() * FIGHT_CLEAR
		var point := NavigationServer3D.map_get_closest_point(npc.get_world_3d().navigation_map, target)
		if point.distance_to(nearest.global_position) > FIGHT_CLOSE:
			_watching[routine] = Time.get_ticks_msec()
			routine.attend(point, nearest.global_position, true)
	return true


func _mind_passers(npc: Npc, crowd: Array[Node]) -> void:
	if npc.is_glancing() or npc.is_acting("kneel") or Time.get_ticks_msec() < int(_rested.get(npc, 0)):
		return
	var routine := town.routine_for(npc)
	if routine and routine.task_name() in BUSY:
		return
	for node in crowd:
		var other := node as Npc
		if other == null or other == npc or not other.visible or Vector2(other.velocity.x, other.velocity.z).length() < MOVING:
			continue
		var to_other := other.global_position - npc.global_position
		if to_other.length() > PASSING or to_other.dot(-npc.model.global_basis.z) < 0.3:
			continue
		_rested[npc] = Time.get_ticks_msec() + int(randf_range(GLANCE_REST.x, GLANCE_REST.y) * 1000.0)
		if randf() < GLANCE_CHANCE:
			npc.glance_at(other, randf_range(GLANCE.x, GLANCE.y))
		return

class_name DraxVisit
extends Node3D
## Drax Industries come about a lost case. Once somebody's told you what was in
## it (LiftQuest.CHEMIST), Julian Ashgrove (DraxRep) is in the lift hall from
## the next time you're not looking, in shop hours, with two contractors
## (DraxContractor) who don't say much. They're gone at curfew, and back
## in the morning, till he's got what he came for, or it's too late and he's
## told you so (GONE).
##
## Lay a hand on them, and the contractors turn round. He leaves that to them.
##
## Child of the level, in the north side's frame (LiftHall). Flags only.

const VISIT := "drax_visit"
const GONE := "drax_gone"
const REP := Vector3(1.0, 0.0, 37.6)
const GUARDS: Array[Vector3] = [Vector3(-0.5, 0.0, 38.7), Vector3(2.5, 0.0, 38.7)]
const LOOKS_AT := Vector3(1.0, 0.0, 30.0)
const FAR_OFF := 30.0

var _rep: DraxRep
var _squad: Array[DraxContractor] = []
var _look := 1.0
var _spoken := false
var _down := {}


func _process(delta: float) -> void:
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.7
	var here := is_instance_valid(_rep)
	if here and _rep.in_conversation and DialogueState.has_flag(LiftQuest.PROOF):
		_spoken = true
	if (wanted() and _open_hours() and not _spoken) == here or (here and (_rep.in_conversation or _is_fight())):
		return
	if not _unseen():
		return
	if here:
		_send_away()
	elif is_visible_in_tree():
		_bring()


static func wanted() -> bool:
	return DialogueState.has_flag(LiftQuest.CHEMIST) and not DialogueState.has_flag(GONE)


func _open_hours() -> bool:
	var clock := HiveClock.find(get_tree())
	return clock == null or not clock.curfew


func _unseen() -> bool:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player == null:
		return true
	return player.global_position.distance_to(global_transform * REP) > FAR_OFF


func _is_fight() -> bool:
	return _squad.any(func(one: Variant) -> bool: return is_instance_valid(one) and (one as DraxContractor).is_engaged())


func _bring() -> void:
	DialogueState.set_flag(VISIT)
	_rep = DraxRep.new()
	_rep.name = "DraxRep"
	_rep.position = REP
	add_child(_rep)
	# A model's facing is measured from whatever it's in, and the hall's turned round.
	_rep.global_rotation = Vector3.ZERO
	_turn(_rep)
	for k in GUARDS.size():
		if _down.has(k):
			continue
		var one := DraxContractor.new()
		one.name = "DraxContractor%d" % k
		var at := global_transform * GUARDS[k]
		one.home = at
		one.position = at
		one.lurk_facing = (global_basis * Vector3.FORWARD).normalized()
		one.top_level = true
		var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
		add_child(one)
		if player:
			one.bind(player, player.get("stats"))
		one.add_to_group(GameMusic.ENEMY_GROUP)
		one.defeated.connect(func() -> void: _down[k] = true)
		_squad.append(one)


func _turn(who: BoozerPatron) -> void:
	var toward := global_transform * LOOKS_AT
	who.model.snap_facing((toward - who.global_position).normalized())
	who.face(toward)


func _send_away() -> void:
	if _spoken:
		DialogueState.set_flag(GONE)
	_rep.queue_free()
	_rep = null
	for one: Variant in _squad:
		if is_instance_valid(one):
			(one as Node).queue_free()
	_squad.clear()

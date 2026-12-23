extends AtriumEvent
## Something comes down the shaft: somebody, a crate of upper-floor
## groceries, or a washing machine. A shout, a shadow on the floor and a couple
## of seconds to not be standing there. Then everyone who saw it jumps, backs
## off, and comes back for a proper look; and if it was food, for the food.

const KINDS := {"fitter": 0.8, "clerk": 0.8, "gentleman": 0.6, "crate": 1.0, "washer": 0.7}
## People this near when it lands jump out of their skins.
const STARTLED := 13.0
const BACK_OFF := 6.0
const LOOKERS := 6
## A wreck's cleared away this long after, once you're not by it.
const WRECK_STAY := 45.0

## Set to choose what falls (tools/events/check.gd).
var what := ""

var _spot := Vector3.INF
var _thing: FallenThing


func can_start() -> bool:
	if is_instance_valid(director.fallen) and not director.fallen.is_queued_for_deletion():
		return false
	_spot = stage(1.4, 3.6, 12.0)
	return _spot != Vector3.INF


func run() -> void:
	if what == "":
		what = KINDS.keys()[_rng.rand_weighted(PackedFloat32Array(KINDS.values()))]
	_thing = FallenThing.new()
	_thing.name = "Fallen"
	_thing.setup(what)
	# It outlives the event, so it belongs to the director.
	_thing.position = director.to_local(_spot)
	director.add_child(_thing, true)
	director.fallen = _thing
	_thing.fall()
	_warn()
	await _thing.hit_floor
	sound("crowd_gasp", _spot + Vector3.UP * 1.6, 2.0)
	_startle()
	await wait(2.6)
	if _thing.is_body():
		await _over_a_body()
	else:
		await _over_a_wreck()


func _warn() -> void:
	await wait(0.7)
	for who in town.onlookers(_spot, 1, 16.0):
		who.npc.face(_spot + Vector3.UP * 20.0)
		who.npc.say(EventLines.LINES["look_out"].pick_random(), 2.0)
		town.hold_barks()


## Everyone near it flinches, and those nearest run back a few steps.
func _startle() -> void:
	for who in town.onlookers(_spot, 12, STARTLED):
		var from := who.npc.global_position - _spot
		from.y = 0.0
		if from.length() < BACK_OFF:
			var back := on_mesh(_spot + from.normalized() * (BACK_OFF + randf_range(0.5, 2.0)), 1.5)
			if back != Vector3.INF:
				who.attend(back, _spot, true)
				_crowd.append(who)
				continue
		who.attend(who.npc.global_position, _spot)
		who.npc.play_action("hit")
		_crowd.append(who)


func _over_a_body() -> void:
	_come_and_look(2.4)
	await wait(3.0)
	heckle(EventLines.LINES["splat_first"], 4.0)
	await wait(4.0)
	heckle(EventLines.LINES["splat_others"], 4.0)
	await wait(4.0)
	# With a crowd round him somebody always does; with none, the crew's own
	# round finds him in the end.
	if not crowd().is_empty():
		heckle(EventLines.LINES["splat_recyclers"], 4.0)
		town.call_recyclers(_thing)
	# They've all had their say (NpcRoutine), so they don't start again.
	for i in NpcRoutine.BODY_SPEAKERS:
		town.speak_about(_thing)
	await wait(5.0)
	heckle(EventLines.LINES["splat_others"], 4.0)
	await wait(5.0)


func _over_a_wreck() -> void:
	var kind := "crate" if what == "crate" else "washer"
	if what == "crate":
		_scramble()
	else:
		_come_and_look(2.6)
	await wait(2.2)
	heckle(EventLines.LINES[kind + "_first"])
	await wait(4.5)
	heckle(EventLines.LINES[kind + "_others"])
	await wait(4.5)
	heckle(EventLines.LINES[kind + "_others"])
	await wait(4.0)
	dismiss_crowd()
	await wait(WRECK_STAY)
	while is_instance_valid(_thing) and (to_player(_spot) < 14.0 or busy()):
		await wait(1.0)
	if is_instance_valid(_thing):
		_thing.queue_free()


func _come_and_look(radius: float) -> void:
	dismiss_crowd()
	await wait(2.8)  # dismiss() leaves them standing a moment.
	gather(_spot, radius, LOOKERS)


## Pip and anyone else quick on their feet help themselves, a tin at a time.
func _scramble() -> void:
	dismiss_crowd()
	await wait(0.1)
	var pip := town.routine_of("pip")
	if pip and pip.is_free() and pip.npc.global_position.distance_to(_spot) < 30.0:
		pip.attend(_spot + (pip.npc.global_position - _spot).normalized() * 1.5, _spot, true)
		_crowd.append(pip)
	gather(_spot, 1.6, 3, true)
	for grab in 8:
		await wait(3.2)
		var here := crowd().filter(func(who: NpcRoutine) -> bool: return who.has_joined())
		var stash := _thing.stash() if is_instance_valid(_thing) else null
		if here.is_empty() or stash == null:
			continue
		# Not out from under your hands.
		if busy() or stash.contents.is_empty():
			continue
		var npc: Npc = (here.pick_random() as NpcRoutine).npc
		npc.play_action("pick_up")
		var id: String = stash.contents.keys().pick_random()
		stash.contents[id] -= 1
		if int(stash.contents[id]) <= 0:
			stash.contents.erase(id)

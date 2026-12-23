extends AtriumEvent
## Skiv and Mott corner somebody for their Kin in the middle of the atrium.
## See them off, buy them off, join in for a cut, or do what everybody else
## is doing and look at the floor.

const PATIENCE := 32.0
## After curfew there's nobody about to watch, only somebody caught out late.
const ONLOOKERS := 3

var _spot := Vector3.INF
var _thugs: Array[StreetFighter] = []
var _victim: Npc
## The victim's own routine, if they're one of the townsfolk.
var _borrowed: NpcRoutine


func can_start() -> bool:
	_spot = stage(2.2)
	return _spot != Vector3.INF


func run() -> void:
	await _bring_victim()
	if not alive(_victim):
		return
	var door := entrance(_spot)
	_thugs = [spawn_fighter(EventLines.THUG, door), spawn_fighter(EventLines.THUG_MATE, door + Vector3(0.8, 0.0, 0.5))]
	for thug in _thugs:
		thug.provoked.connect(func() -> void: answer = "fight")
	walk(_thugs[1], _beside(1.3, 0.6))
	await walk(_thugs[0], _beside(1.3, -0.6))
	if _thugs[0].is_fighting():
		answer = "fight"
	for thug in _thugs:
		thug.face(_victim.global_position)
	_victim.face(_thugs[0].global_position)
	_thugs[0].dialogue_id = "event_shakedown"
	gather(_spot, 5.0, ONLOOKERS)
	await _squeeze()
	hush(_thugs[0])
	match answer:
		"fight":
			await _see_them_off()
		"pay":
			deed("Paid off two thugs for a stranger", 3, {"heights_dwellers": 3, "local_thugs": 1})
			await line(_victim, EventLines.LINES["victim_thanks"][1])
		"join":
			await line(_victim, "You as well?")
			_victim.play_action("interact")
			pay_player(_rng.randi_range(6, 10))
			deed("Helped two thugs rob a shopper", -4, {"heights_dwellers": -5, "local_thugs": 5})
			await line(_thugs[0], "Your cut. See you around, partner.")
		_:
			_victim.play_action("interact")
			sound(CLINK, _spot + Vector3.UP, -4.0)
			await line(_thugs[0], "There. Was that so hard?")
	for thug in _thugs:
		if alive(thug) and not thug.has_meta("sent_off"):
			leave(thug)
	await wait(2.0)
	if _borrowed:
		_borrowed.dismiss()
	else:
		leave(_victim)


func _bring_victim() -> void:
	var near := town.onlookers(_spot, 4, 20.0).filter(func(who: NpcRoutine) -> bool: return who.npc.faction == "heights_dwellers")
	if not near.is_empty():
		_borrowed = near.pick_random()
		_victim = _borrowed.npc
		_borrowed.attend(_spot, player.global_position)
		var left := 25.0
		while left > 0.0 and alive(_victim) and _borrowed.is_attending() and not _borrowed.has_joined():
			await wait(0.3)
			left -= 0.3
		return
	_victim = spawn(EventLines.SHOPPER, entrance(_spot))
	await walk(_victim, _spot)


## A point `out` metres from the victim, `side` metres along.
func _beside(out: float, side: float) -> Vector3:
	var away := (player.global_position - _spot).normalized()
	var at := _spot + Vector3(away.x, 0.0, away.z) * out + away.cross(Vector3.UP) * side
	var found := on_mesh(at)
	return found if found != Vector3.INF else at


## They lean on him till you do something about it, or don't.
func _squeeze() -> void:
	var lines: Array = [[_thugs[0], "Evening. You're stood on our floor."], [_victim, EventLines.LINES["victim"].pick_random()], [_thugs[1], "Our floor, he says."], [_thugs[0], "Standing charge. All of it, please."], [_victim, "I'll shout! I will!"], [_thugs[0], "Shout, then. Look round. See who comes."]]
	var next := 0.0
	var left := PATIENCE
	while left > 0.0 and answer == "":
		if not busy():
			left -= 0.25
			next -= 0.25
		if next <= 0.0:
			next = 4.2
			if not lines.is_empty():
				var said: Array = lines.pop_front()
				if alive(said[0]) and not said[0].in_conversation:
					said[0].say(said[1], 4.0)
			else:
				heckle(EventLines.LINES["shakedown_crowd"])
		await wait(0.25)
	while busy():
		await wait(0.2)


func _see_them_off() -> void:
	react("crowd_gasp", _spot, 0.3)
	if not await fight_it_out(_thugs):
		return
	deed("Stood up for a stranger against two thugs", 5, {"heights_dwellers": 5, "local_thugs": -5})
	react("res://assets/audio/boozer/cheer.ogg", _spot, 0.8, -4.0)
	await wait(1.2)
	while busy():
		await wait(0.2)
	if alive(_victim):
		_victim.face(player.global_position)
		await line(_victim, EventLines.LINES["victim_thanks"][0], 1.5)
		_victim.play_action("interact")
		pay_player(8)

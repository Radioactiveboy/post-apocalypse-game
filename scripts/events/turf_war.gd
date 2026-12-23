extends AtriumEvent
## After curfew: two Kronos Kings and three local thugs settle whose floor it
## is. Keep out of it, or pick a side by who you hit: beat the other lot with
## them and they'll see you right. If the thugs win and you've done nothing
## for them, you're next.

const APART := 1.6
const TIME_LIMIT := 80.0
## The winners notice you this near (less if you're hard to see).
const NOTICE := 15.0
const STANDING := 4

var _spot := Vector3.INF
var _kings: Array[StreetFighter] = []
var _thugs: Array[StreetFighter] = []
## Those you've laid a hand on.
var _hit: Array[StreetFighter] = []


func can_start() -> bool:
	_spot = stage(3.0, 9.0, 21.0)
	return _spot != Vector3.INF


func run() -> void:
	var door := entrance(_spot)
	var doors := Townsfolk.HOME_DOORS.filter(func(at: Vector3) -> bool: return at != door and to_player(at) > ENTER_BEYOND)
	var other: Vector3 = doors.pick_random() if not doors.is_empty() else door
	_kings = [_fighter(EventLines.KING, 3, door), _fighter(EventLines.MUSCLE, 3, door + Vector3(0.8, 0.0, 0.5))]
	_thugs = [_fighter(EventLines.THUG, 3, other), _fighter(EventLines.THUG_MATE, 2, other + Vector3(0.8, 0.0, 0.5)), _fighter(EventLines.MUGGER, 2, other + Vector3(-0.6, 0.0, 0.8))]
	var across := (other - door)
	across.y = 0.0
	across = across.normalized() if across.length() > 1.0 else Vector3.RIGHT
	for side: Array in [[_kings, -1.0], [_thugs, 1.0]]:
		var gang: Array[StreetFighter] = side[0]
		for i in gang.size():
			walk(gang[i], _place(across * APART * float(side[1]) + across.cross(Vector3.UP) * (i - (gang.size() - 1) / 2.0) * 1.3))
	await _all_there()
	if _hit.is_empty():
		await _have_words()
	await _fight()
	await _afterwards()
	for fighter in _kings + _thugs:
		if alive(fighter) and not fighter.has_meta("sent_off"):
			leave(fighter)


## A fighter from EventLines, at a level that makes it a fair fight.
func _fighter(spec: Dictionary, level: int, at: Vector3) -> StreetFighter:
	var own := spec.duplicate()
	own["level"] = level
	own.erase("dialogue")
	var fighter := spawn_fighter(own, at)
	fighter.provoked.connect(func() -> void: _hit.append(fighter))
	return fighter


func _place(offset: Vector3) -> Vector3:
	var found := on_mesh(_spot + offset)
	return found if found != Vector3.INF else _spot


func _all_there() -> void:
	await wait(1.0)
	var left := 30.0
	while left > 0.0 and _hit.is_empty() and (_kings + _thugs).any(func(who: StreetFighter) -> bool: return alive(who) and who.is_walking()):
		await wait(0.3)
		left -= 0.3


func _have_words() -> void:
	for said: Array in [[_kings[0], "turf_kings"], [_thugs[0], "turf_thugs"]]:
		for fighter in _kings + _thugs:
			if alive(fighter):
				fighter.face(_spot)
		if _hit.is_empty():
			await line(said[0], EventLines.LINES[said[1]].pick_random())


func _standing(gang: Array[StreetFighter]) -> Array[StreetFighter]:
	var up: Array[StreetFighter] = []
	for fighter in gang:
		if alive(fighter) and not fighter.is_beaten():
			up.append(fighter)
	return up


## Till one side's had enough. Whoever's free takes on the nearest of the
## others; the beaten leg it.
func _fight() -> void:
	sound("crowd_gasp", _spot + Vector3.UP * 1.6, -6.0)
	var left := TIME_LIMIT
	while left > 0.0 and not player_down():
		var kings := _standing(_kings)
		var thugs := _standing(_thugs)
		for fighter in _kings + _thugs:
			if alive(fighter) and fighter.is_beaten() and not fighter.has_meta("sent_off"):
				fighter.set_meta("sent_off", true)
				leave(fighter, true)
		if kings.is_empty() or thugs.is_empty():
			return
		for fighter in kings + thugs:
			if not fighter.is_fighting():
				fighter.start_fight(_nearest(thugs if fighter in kings else kings, fighter))
		await wait(0.25)
		left -= 0.25


func _nearest(foes: Array[StreetFighter], to: StreetFighter) -> StreetFighter:
	var best := foes[0]
	for foe in foes:
		if flat(foe.global_position, to.global_position) < flat(best.global_position, to.global_position):
			best = foe
	return best


func _afterwards() -> void:
	var kings_won := _standing(_thugs).is_empty()
	var winners := _standing(_kings if kings_won else _thugs)
	var losers := _thugs if kings_won else _kings
	if winners.is_empty() or not _standing(losers).is_empty() or player_down():
		for fighter in _standing(_kings) + _standing(_thugs):
			if fighter.is_fighting() and not fighter.is_engaged():
				fighter._calm_down()
		return
	var wronged := winners.any(func(who: StreetFighter) -> bool: return who in _hit)
	var helped := not wronged and losers.any(func(who: StreetFighter) -> bool: return who in _hit)
	await wait(1.2)
	var notice := NOTICE * (float(player.call("visibility")) if player.has_method("visibility") else 1.0)
	if not wronged and to_player(winners[0].global_position) > notice:
		return
	var said := "turf_kings" if kings_won else "turf_thugs"
	if helped:
		await line(winners[0], EventLines.LINES[said + "_thanks"].pick_random())
		pay_player(_rng.randi_range(8, 14))
		_take_sides(kings_won)
		return
	if not wronged:
		await line(winners[0], EventLines.LINES[said + "_won"].pick_random())
		if kings_won:
			return
	if await fight_it_out(winners):
		pay_player(_rng.randi_range(10, 18))
	if wronged:
		_take_sides(not kings_won)


func _take_sides(with_kings: bool) -> void:
	player.relations.change("kronos_kings", STANDING if with_kings else -STANDING)
	player.relations.change("local_thugs", -STANDING if with_kings else STANDING)

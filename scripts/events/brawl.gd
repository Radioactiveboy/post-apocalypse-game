extends AtriumEvent
## Tusk of the Kronos Kings and Corrigan of the Dock 7 loaders settle
## something in a ring of people, and Ambrose takes bets on it at two to one.
## Lay a hand on either of them and all bets are off.

const RING := 3.6
const CROWD := 7
const BETTING := 24.0
## They call it a draw after this.
const ROUND_LIMIT := 75.0

var _spot := Vector3.INF
var _king: StreetFighter
var _docker: StreetFighter
var _bookie: Npc
## Who you backed ("king" or "dock") and for how much.
var _backed := ""
var _stake := 0
var _spoiled: StreetFighter


func can_start() -> bool:
	_spot = stage(RING, 8.0, 21.0)
	return _spot != Vector3.INF and town.onlookers(_spot, 3).size() == 3


func owed() -> int:
	return _stake


func on_action(action: String) -> String:
	if action.begins_with("bet_"):
		var parts := action.split("_")
		_backed = parts[1]
		_stake = int(parts[2])
		return ""
	return super.on_action(action)


func run() -> void:
	var door := entrance(_spot)
	_king = spawn_fighter(EventLines.KING, door)
	_docker = spawn_fighter(EventLines.LOADER, _other_door(door))
	for fighter: StreetFighter in [_king, _docker]:
		fighter.provoked.connect(func() -> void: _spoiled = fighter)
	_bookie = spawn(EventLines.BOOKIE, door + Vector3(1.0, 0.0, 0.6))
	var away := player.global_position - _spot
	away.y = 0.0
	var stand := on_mesh(_spot + away.normalized() * (RING - 0.4))
	walk(_bookie, stand if stand != Vector3.INF else _spot)
	walk(_docker, _spot + Vector3(1.1, 0.0, 0.0))
	await walk(_king, _spot + Vector3(-1.1, 0.0, 0.0))
	var left := 12.0
	while left > 0.0 and alive(_docker) and _docker.is_walking():
		await wait(0.3)
		left -= 0.3
	gather(_spot, RING, CROWD)
	_square_up()
	if _spoiled == null:
		await _take_bets()
	if _spoiled == null:
		await _fight()
	if _spoiled:
		await _spoil()
	for someone: Npc in [_king, _docker, _bookie]:
		if alive(someone) and not someone.has_meta("sent_off"):
			leave(someone)


func _other_door(door: Vector3) -> Vector3:
	var doors := Townsfolk.HOME_DOORS.filter(func(at: Vector3) -> bool: return at != door and to_player(at) > ENTER_BEYOND)
	return doors.pick_random() if not doors.is_empty() else door


func _square_up() -> void:
	_king.face(_docker.global_position)
	_docker.face(_king.global_position)
	if alive(_bookie):
		_bookie.face(_spot + Vector3.UP)


func _take_bets() -> void:
	var patter: Array = [[_king, "Say it again. Say it to my FACE."], [_docker, "I said the queue starts BEHIND me."], [_bookie, "Bets! Bets, please! Two to one, either way!"], [_king, "I'll put you in the queue for the vats."], [_docker, "Talk, talk. Do they pay you Kings by the word?"], [_bookie, "Last bets! Last bets, they've gone red!"]]
	var left := BETTING
	var next := 0.0
	while left > 0.0 and _spoiled == null:
		if not _bookie.in_conversation:
			left -= 0.25
			next -= 0.25
			if next <= 0.0 and not patter.is_empty():
				next = 3.9
				var said: Array = patter.pop_front()
				if alive(said[0]):
					said[0].say(said[1], 3.6)
					_square_up()
		await wait(0.25)
	DialogueState.set_flag("event_bets_closed")


func _fight() -> void:
	_king.start_fight(_docker)
	_docker.start_fight(_king)
	react("res://assets/audio/boozer/cheer.ogg", _spot, 0.8, -3.0)
	var left := ROUND_LIMIT
	var next := 3.0
	while left > 0.0 and _spoiled == null and not _king.is_beaten() and not _docker.is_beaten():
		await wait(0.25)
		left -= 0.25
		next -= 0.25
		if next <= 0.0:
			next = _rng.randf_range(2.6, 4.6)
			heckle(EventLines.LINES["brawl_crowd" if left > 25.0 else "brawl_draw"])
	if _spoiled:
		return
	if left <= 0.0:
		for fighter: StreetFighter in [_king, _docker]:
			fighter._calm_down()
		await line(_bookie, "It's a DRAW! Stakes back! Go home!")
		_settle(_stake)
		return
	var king_won := _docker.is_beaten()
	var loser := _docker if king_won else _king
	loser.set_meta("sent_off", true)
	react("res://assets/audio/boozer/cheer.ogg", _spot, 0.9)
	await wait(1.5)
	leave(loser)
	await line(_bookie, "It's %s! %s takes it!" % (["the KING", "Tusk"] if king_won else ["DOCK SEVEN", "Corrigan"]), 2.0)
	while busy():
		await wait(0.2)
	if _stake > 0:
		if (_backed == "king") == king_won:
			_bookie.play_action("interact")
			await line(_bookie, "And you, friend, had an eye for it. Don't tell anybody I pay.", 1.0)
			_settle(_stake * 2)
		else:
			_settle(0)
			await line(_bookie, "Hard luck, friend. The house thanks you for your donation.")
			tell("You lost your bet")


## The bet's over, and this is what comes back of it.
func _settle(kin_back: int) -> void:
	_stake = 0
	if kin_back > 0:
		pay_player(kin_back)


## You've joined in. Whoever you hit takes it up with you.
func _spoil() -> void:
	react("crowd_boo", _spot, 0.7)
	_bookie.say("NO BET! No bet! He's touched the merchandise! Stakes are void!", 4.0)
	_settle(_stake)
	var other := _docker if _spoiled == _king else _king
	if alive(other) and other.is_fighting() and not other.is_beaten():
		other._calm_down()
	var mine: Array[StreetFighter] = [_spoiled]
	var won := await fight_it_out(mine)
	if _spoiled == _king:
		player.relations.change("kronos_kings", -4)
		player.relations.change("heights_dwellers", 2)
	else:
		player.relations.change("heights_dwellers", -4)
	if won and alive(other):
		await line(other, "I HAD him. I had him right where I wanted him.")

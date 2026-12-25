extends AtriumEvent
## After curfew: Vex steps out in front of you and Hobb steps out behind. Pay
## them, plead poverty (it only works if it's true), or fight the pair of them.

const PRICE := 15
## They follow you about this long before they give it up.
const STALK_LIMIT := 40.0
const REACH := 2.2
## They run till they're this near, then stroll.
const STROLL_FROM := 13.0

var _pair: Array[StreetFighter] = []


func can_start() -> bool:
	return maxf(absf(player.global_position.x), absf(player.global_position.z)) < 31.0


func on_action(action: String) -> String:
	if action == "empty" and kin() < PRICE:
		answer = "poor"
		return "poor"
	return super.on_action(action)


func run() -> void:
	var door := entrance(player.global_position)
	_pair = [spawn_fighter(EventLines.HIGHWAYMAN, door), spawn_fighter(EventLines.HIGHWAYMAN_MATE, door + Vector3(0.7, 0.0, 0.7))]
	for fighter in _pair:
		fighter.provoked.connect(func() -> void: answer = "fight")
	if not await _close_in():
		_go()
		return
	if answer == "" and not _in_a_fight():
		_pair[0].face(player.global_position)
		_pair[1].face(player.global_position)
		_pair[0].say(EventLines.LINES["stickup"].pick_random(), 2.0)
		await wait(0.7)
		if answer == "":
			_pair[0].dialogue_id = "event_stickup"
			await talk(_pair[0])
	if player_down():
		_go()
		return
	match answer:
		"pay":
			tell("Paid %d Kin to be left alone" % PRICE)
			_go()
			return
		"poor":
			_go()
			return
	# Anything else, walking off included, is a no.
	if await fight_it_out(_pair):
		pay_player(_rng.randi_range(9, 18))
		deed("Saw off two muggers after curfew", 2, {"heights_dwellers": 2, "local_thugs": -3})
	_go()


## One in front, one behind. False if you got away, or they lost interest.
func _close_in() -> bool:
	var left := STALK_LIMIT
	while left > 0.0:
		await wait(0.3)
		left -= 0.3
		if player_down() or not alive(_pair[0]) or not alive(_pair[1]):
			return false
		if answer != "":
			return true
		var at := to_player(_pair[0].global_position)
		if at < REACH and not busy():
			return true
		_pair[0].walk_to(player.global_position, at > STROLL_FROM)
		var behind := player.global_position + (player.global_position - _pair[0].global_position).normalized() * 1.7
		var spot := on_mesh(behind)
		var far := to_player(_pair[1].global_position) > STROLL_FROM * 0.5
		_pair[1].walk_to(spot if spot != Vector3.INF else player.global_position, far)
	return false


## You've got your hands full already, which suits them.
func _in_a_fight() -> bool:
	for enemy in get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if enemy.has_method("is_engaged") and enemy.call("is_engaged"):
			return true
	return false


func _go() -> void:
	for fighter in _pair:
		if alive(fighter) and not fighter.has_meta("sent_off"):
			leave(fighter)

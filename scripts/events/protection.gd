extends AtriumEvent
## The Kings' collector, Rusk, does the rounds of the shops with Dreg to help
## him count. One pays up. The next, the shop nearest you, is eight Kin short,
## and you can cover it, make it worse, or tell the Kronos Kings to walk.

const NAMES := {"ozzo": "Ozzo", "grue": "Grue", "crake": "Crake"}
const PATIENCE := 26.0
## A gift from a keeper you've stood up for.
const THANKS := {"ozzo": "noodle_bowl", "grue": "bandage_roll", "crake": "kaff_can"}

var _rusk: StreetFighter
var _dreg: StreetFighter
var _hit := false


func can_start() -> bool:
	if HiveClock.is_curfew(get_tree()):
		return false
	for shop: String in COUNTER_TASKS:
		if town.person(shop) == null:
			return false
	return true


func run() -> void:
	# Nearest to you last, so you're there for it.
	var shops: Array = COUNTER_TASKS.keys()
	shops.sort_custom(func(a: String, b: String) -> bool: return to_player(town.person(a).global_position) > to_player(town.person(b).global_position))
	# Two's enough to see: the furthest has had its visit already.
	shops.remove_at(0)
	var door := entrance(town.person(shops[0]).global_position)
	_rusk = spawn_fighter(EventLines.COLLECTOR, door)
	_dreg = spawn_fighter(EventLines.MUSCLE, door + Vector3(0.9, 0.0, 0.7))
	for king: StreetFighter in [_rusk, _dreg]:
		king.provoked.connect(func() -> void: _hit = true)
	for i in shops.size():
		if not await _call_on(shops[i], i == shops.size() - 1):
			break
	if _hit and answer == "":
		var kings: Array[StreetFighter] = [_rusk, _dreg]
		if await fight_it_out(kings):
			_beaten("Beat up the Kings' collectors")
		else:
			player.relations.change("kronos_kings", -6)
	for king: StreetFighter in [_rusk, _dreg]:
		if alive(king) and not king.has_meta("sent_off"):
			leave(king)


## False if it's all over.
func _call_on(shop: String, short: bool) -> bool:
	var keeper := town.person(shop)
	var at := counter(shop, _rusk.global_position)
	_follow()
	await walk(_rusk, at, false, 70.0, AT_COUNTER)
	if _hit or not alive(_rusk):
		return false
	_rusk.face(keeper.global_position)
	_dreg.face(keeper.global_position)
	await _exchange(EventLines.ROUNDS[shop].slice(0, 2) if short else EventLines.ROUNDS[shop], keeper)
	if _hit:
		return false
	if not short:
		sound(CLINK, keeper.global_position + Vector3.UP, -4.0)
		await wait(1.5)
		return not _hit
	await _exchange(EventLines.SHORT[shop], keeper)
	await _settle(shop, keeper)
	return false


## Dreg keeps a couple of steps behind till Rusk stops.
func _follow() -> void:
	await wait(0.8)
	while alive(_dreg) and alive(_rusk) and _rusk.is_walking() and not _hit:
		if flat(_dreg.global_position, _rusk.global_position) > 1.9:
			_dreg.walk_to(_rusk.global_position)
		else:
			_dreg.stop()
		await wait(0.4)


func _exchange(lines: Array, keeper: Npc) -> void:
	for said: Array in lines:
		if _hit:
			return
		await line(_rusk if said[0] == "rusk" else keeper, said[1])


func _settle(shop: String, keeper: Npc) -> void:
	DialogueState.set_flag("event_short")
	if to_player(_rusk.global_position) < 12.0:
		tell("%s is short on his protection money" % NAMES[shop])
	gather(_rusk.global_position, 4.6, 3)
	var left := PATIENCE
	while left > 0.0 and answer == "" and not _hit:
		await wait(0.25)
		if not busy():
			left -= 0.25
	while busy():
		await wait(0.2)
	if _hit:
		return
	hush(_rusk)
	match answer:
		"cover":
			deed("Covered a shopkeeper's protection money", 3, {"heights_dwellers": 4, "kronos_kings": 1})
			await line(keeper, "You didn't have to do that. I'm glad you did, but you didn't have to.")
		"lean":
			_dreg.play_action("interact")
			sound("res://assets/audio/boozer/glass_smash.ogg", keeper.global_position + Vector3.UP)
			await line(keeper, "All RIGHT! It was under the tray! You rat. You absolute rat.")
			pay_player(5)
			deed("Informed on a shopkeeper to the Kings", -4, {"heights_dwellers": -5, "kronos_kings": 4})
			await line(_rusk, "Finder's fee. See? We're reasonable people.")
		"fight":
			var kings: Array[StreetFighter] = [_rusk, _dreg]
			if await fight_it_out(kings):
				_beaten("Ran the Kings' collectors off a shopkeeper")
				while busy():
					await wait(0.2)
				await line(keeper, EventLines.KEEPER_THANKS[shop])
				if player.inventory.add(THANKS[shop], 1) > 0:
					tell("Received %s" % Items.display_name(THANKS[shop]).to_lower())
			else:
				player.relations.change("kronos_kings", -4)
		_:
			_dreg.play_action("interact")
			sound("res://assets/audio/boozer/glass_smash.ogg", keeper.global_position + Vector3.UP)
			await line(_rusk, "That's the reminder. Next week it's your fingers.")
			await line(keeper, "Next week. You'll have it next week.")


func _beaten(what: String) -> void:
	deed(what, 4, {"heights_dwellers": 6, "kronos_kings": -8})
	react("res://assets/audio/boozer/cheer.ogg", player.global_position, 0.8, -4.0)

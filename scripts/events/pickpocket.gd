extends AtriumEvent
## Somebody brushes past you and your pocket's lighter. He runs; catch him,
## and it's up to you what happens to your Kin and to him.

const SHARE := 0.15
const LEAST := 5
const MOST := 30
const REACH := 1.25
## Follows you about this long before he thinks better of it.
const STALK_LIMIT := 40.0

var _took := 0


func can_start() -> bool:
	return kin() >= LEAST


func owed() -> int:
	return _took


func run() -> void:
	var thief := spawn(EventLines.PICKPOCKET, entrance(player.global_position), Runner.new()) as Runner
	if not await _sidle_up(thief):
		leave(thief)
		return
	_took = mini(clampi(roundi(kin() * SHARE), LEAST, MOST), kin())
	player.inventory.remove(KIN, _took)
	thief.play_action("interact")
	thief.role = "Pickpocket"
	sound(CLINK, thief.global_position + Vector3.UP, -2.0)
	tell("He's lifted %d Kin off you! Catch him!" % _took)
	thief.say(EventLines.LINES["pickpocket_run"].pick_random())
	_point_him_out(thief)
	if not await chase(thief):
		if alive(thief):
			thief.say(EventLines.LINES["thief_away"].pick_random())
			tell("He's away, and %d of your Kin with him" % _took)
			_took = 0
			thief.queue_free()
		return
	thief.say(EventLines.LINES["thief_caught"].pick_random())
	await collar(thief, "event_pickpocket")
	match answer:
		"let_keep":
			deed("Let a pickpocket keep what he took", 3, {"heights_dwellers": 2})
		"shake_down":
			pay_player(_took + _rng.randi_range(4, 8))
			deed("Robbed a pickpocket back, with interest", -2, {"local_thugs": -2})
		_:
			pay_player(_took)
	_took = 0
	leave(thief, true)


## Comes over as if he's going somewhere else, and gets within arm's reach.
func _sidle_up(thief: Runner) -> bool:
	var left := STALK_LIMIT
	while left > 0.0:
		if to_player(thief.global_position) < REACH and not busy():
			return true
		thief.walk_to(player.global_position)
		await wait(0.3)
		left -= 0.3
		if not alive(thief) or player_down() or kin() < LEAST:
			return false
	return false


func _point_him_out(thief: Runner) -> void:
	await wait(1.2)
	for who in town.onlookers(player.global_position, 1, 14.0):
		who.npc.face(thief.global_position)
		who.npc.say(EventLines.LINES["pickpocket_seen"].pick_random())

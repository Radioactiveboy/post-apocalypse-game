extends AtriumEvent
## A customer snatches Ozzo's or Grue's takings and runs for the far side of
## the concourse. Catch him and take them back to the shop (the keeper pays a
## finder's fee, whenever you get round to it: see AtriumEvents), keep them,
## or let him go.

const NEAR := 26.0
const BAG := "till_takings"

var _shop := ""


func can_start() -> bool:
	if player.inventory.count(BAG) > 0 or HiveClock.is_curfew(get_tree()):
		return false
	var shops := AtriumEvents.SHOPS.duplicate()
	shops.shuffle()
	for shop: String in shops:
		var keeper := town.person(shop)
		if keeper and to_player(keeper.global_position) < NEAR and not keeper.in_conversation:
			_shop = shop
			return true
	return false


func run() -> void:
	var keeper := town.person(_shop)
	var door := entrance(keeper.global_position)
	var spot := counter(_shop, door)
	var thief := spawn(EventLines.ROBBER, door, Runner.new()) as Runner
	if not await walk(thief, spot, false, WALK_LIMIT, AT_COUNTER):
		leave(thief)
		return
	thief.face(keeper.global_position)
	await line(thief, "Just looking.", 2.0)
	# Not while you're at the counter yourself with a window open.
	while busy():
		await wait(0.3)
	if not alive(thief):
		return
	thief.play_action("interact")
	thief.role = "Shop thief"
	sound(CLINK, thief.global_position + Vector3.UP, 0.0)
	await wait(0.5)
	keeper.say(EventLines.LINES["stop_thief"].pick_random(), 4.0)
	town.hold_barks()
	tell("%s's been robbed! Stop the thief!" % ("Ozzo" if _shop == "ozzo" else "The pawnbroker"))
	_call_out()
	if not await chase(thief):
		if alive(thief):
			thief.queue_free()
			await line(keeper, "Gone. A whole day's work, gone.")
		return
	thief.say(EventLines.LINES["thief_caught"].pick_random())
	await collar(thief, "event_robber")
	match answer:
		"return":
			_hand_over()
			DialogueState.set_flag("takings_" + _shop)
			tell("Take the takings back to %s" % ("Ozzo at the noodle stall" if _shop == "ozzo" else "the pawnbroker"))
		"keep":
			pay_player(_rng.randi_range(AtriumEvents.TAKINGS.x, AtriumEvents.TAKINGS.y))
			deed("Caught a shop thief, and kept the takings", -4, {"heights_dwellers": -4})
		_:
			deed("Let a shop thief run", -1, {"heights_dwellers": -1, "local_thugs": 2})
	leave(thief, true)


func _hand_over() -> void:
	if player.inventory.add(BAG, 1) > 0:
		return
	var pickup := Pickup.new()
	pickup.item_id = BAG
	player.get_parent().add_child(pickup)
	pickup.global_position = player.global_position + Vector3(0.7, 0.0, 0.0)


func _call_out() -> void:
	await wait(1.6)
	for who in town.onlookers(player.global_position, 1, 14.0):
		who.npc.say(EventLines.LINES["robbery_crowd"].pick_random())

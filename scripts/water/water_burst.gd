extends WaterEvent
## A joint lets go and sprays across the shop floor. The valve's a red wheel
## on the wall by the counter; shut it and there's something boiled in it for
## you. Otherwise Shimizu does it himself, in the end.

const PATIENCE := 24.0
const FLOOR_HIT := Vector3(0.4, 0.05, 1.5)
const SOAK := 0.8

var _jet: WaterJet
var _valve: BurstValve
var _soaked := false


func run() -> void:
	water_sound("pipe_gurgle", NigoriMizu.BURST)
	await wait(1.1)
	_jet = WaterJet.new()
	add_child(_jet)
	_jet.aim(NigoriMizu.BURST, FLOOR_HIT)
	WaterSounds.loop(_jet, "burst_loop", -2.0, 26.0).position = NigoriMizu.BURST
	_valve = BurstValve.new()
	_valve.position = NigoriMizu.VALVE
	add_child(_valve)
	keeper().say(WaterLines.LINES["burst"][0])
	var left := PATIENCE
	while left > 0.0 and not _valve.is_shut:
		await wait(0.2)
		left -= 0.2
		if absf(left - PATIENCE + 3.0) < 0.1 or absf(left - PATIENCE + 13.0) < 0.1:
			keeper().say(WaterLines.LINES["burst"][1])
		_soak_player()
	var helped := _valve.is_shut
	if not helped:
		await line(keeper(), WaterLines.LINES["burst_alone"][0])
		keeper().play_action("interact")
		water_sound("valve_squeak", NigoriMizu.VALVE)
		await wait(0.8)
	_valve.queue_free()
	_jet.queue_free()
	await wait(1.0)
	while busy():
		await wait(0.2)
	if helped:
		await line(keeper(), WaterLines.LINES["burst_fixed"], 1.2)
		keeper().play_action("interact")
		give("barley_tea")
		deed("Shut off a burst pipe at Nigori Mizu", 2, {"heights_dwellers": 2})
	else:
		await line(keeper(), WaterLines.LINES["burst_alone"][1])


## Walk through it and you get wet. Some of it goes in.
func _soak_player() -> void:
	var feet: Vector3 = shop.to_local(player.global_position)
	if _soaked or Vector2(feet.x - FLOOR_HIT.x, feet.z - FLOOR_HIT.z).length() > SOAK:
		return
	_soaked = true
	player.stats.drink(4.0)
	tell("You're soaked. Some of it went in your mouth. You'd rather not think about it.")

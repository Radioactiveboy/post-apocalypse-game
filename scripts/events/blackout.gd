extends AtriumEvent
## The PA warns of a load-shedding notice, then the power goes: every lamp,
## sign and screen in the block, till it comes back a minute or so later. Red
## emergency lamps come on at the atrium's edge, people feel their way to the
## fires, and in the dark somebody may have plans for your pockets.

const WARNING := 13.0
const DARK := Vector2(52.0, 70.0)
const MUGGER_CHANCE := 0.55
const BARRELS: Array[Vector3] = [Vector3(-11.0, 0.0, 9.5), Vector3(12.5, 0.0, -10.0), Vector3(-12.0, 0.0, -13.0)]
## Not when the shutters are about to change over, which moves lamps about.
const CHANGEOVERS: Array[float] = [5.9, 21.9]
## Areas on the block's own supply, besides the block itself and its flats.
const ON_MAINS: Array[String] = [FloorTwo.AREA, FloorThree.AREA, Sabos.AREA, KingsGym.AREA, Laundrette.AREA, BaselineBoozer.AREA, BoozerToilets.AREA]

var cut: PowerCut
## Whether somebody comes for you in the dark this time.
var has_mugger := randf() < MUGGER_CHANCE

var _creel: StreetFighter
## You're somewhere it reaches, and out in the block rather than indoors.
var _on_mains := true
var _in_block := true


func can_start() -> bool:
	var clock := HiveClock.find(get_tree())
	if clock:
		for hour in CHANGEOVERS:
			if clock.hour > hour - 1.6 and clock.hour < hour + 0.3:
				return false
	return true


func goes_with_you() -> bool:
	return true


func on_moving() -> void:
	if cut:
		cut.suspend()


## The dark goes with you up to Floor 2 and into the block's other rooms.
## Anywhere further off has its own power, and it's still out when you come
## back, if you're quick.
func on_area(area: String) -> void:
	_in_block = area == "megablock"
	_on_mains = _in_block or ON_MAINS.has(area) or Apartments.is_flat(area)
	if not _in_block and alive(_creel):
		_creel.queue_free()
	if cut == null:
		return
	cut.suspend()
	if _on_mains:
		cut.resume(director.get_parent(), director.loader.interior())


func run() -> void:
	PaSystem.announce_event(get_tree(), "blackout")
	tell("The PA: a power cut's coming")
	cut = PowerCut.new()
	cut.name = "PowerCut"
	add_child(cut)
	cut.prepare(director.get_parent())
	await wait(WARNING)
	await _go_dark()
	if _on_mains and not player.flashlight.is_on and player.inventory.count(Flashlight.ITEM) > 0:
		tell("Press [F] for your flashlight")
	_to_the_fires()
	var left := _rng.randf_range(DARK.x, DARK.y)
	if has_mugger:
		_mugger()
	await wait(3.5)
	_shout(EventLines.LINES["blackout_first"])
	while left > 0.0:
		await wait(1.0)
		left -= 1.0
		if int(left) % 14 == 0:
			_shout(EventLines.LINES["blackout_mid"])
	# He doesn't get the lights back in the middle of it.
	while _mugging():
		await wait(0.5)
	await _come_back()
	if _on_mains:
		PaSystem.announce_event(get_tree(), "blackout_end")
	await wait(1.5)
	_shout(EventLines.LINES["blackout_end"])
	await wait(4.0)


func _shout(lines: Array) -> void:
	if _in_block:
		heckle(lines)


func _overhead(file: String) -> void:
	if not _on_mains:
		return
	sound("res://assets/audio/boozer/%s.ogg" % file, player.global_position + Vector3(0.0, 9.0, 0.0), 4.0, 80.0)


func _go_dark() -> void:
	_overhead("power_down")
	for flick in 3:
		cut.set_out(true)
		await wait(0.07 + flick * 0.05)
		cut.set_out(false)
		await wait(0.16 - flick * 0.04)
	cut.set_out(true)
	if _in_block:
		sound("crowd_gasp", player.global_position + Vector3(4.0, 1.6, -4.0), -4.0)
	await wait(1.6)
	cut.set_lamps(true)


func _come_back() -> void:
	_overhead("power_up")
	await wait(0.4)
	for flick in 2:
		cut.set_out(false)
		await wait(0.08)
		cut.set_out(true)
		await wait(0.12)
	cut.set_lamps(false)
	cut.set_out(false)


func _to_the_fires() -> void:
	for barrel in BARRELS:
		gather(barrel, 1.9, 4, false, 16.0)


func _mugging() -> bool:
	return alive(_creel) and _creel.is_engaged()


## Out of the dark behind you.
func _mugger() -> void:
	await wait(_rng.randf_range(8.0, 16.0))
	if player_down() or not _in_block:
		return
	_creel = spawn_fighter(EventLines.MUGGER, entrance(player.global_position))
	var left := 40.0
	while left > 0.0 and alive(_creel) and not _creel.is_fighting():
		if to_player(_creel.global_position) < 2.4 and not busy():
			break
		_creel.walk_to(player.global_position, to_player(_creel.global_position) > 14.0)
		await wait(0.4)
		left -= 0.4
	if left <= 0.0 or not alive(_creel) or not cut.is_out:
		leave(_creel, true)
		return
	var alone: Array[StreetFighter] = [_creel]
	if await fight_it_out(alone) and alive(_creel):
		pay_player(_rng.randi_range(5, 12))
		tell("He dropped somebody else's Kin on his way out")
	if alive(_creel) and not _creel.has_meta("sent_off"):
		leave(_creel, true)

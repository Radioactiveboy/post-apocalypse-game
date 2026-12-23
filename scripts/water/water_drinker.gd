extends WaterEvent
## A regular has a bottle of the cloudy. It's the fourth one.


func run() -> void:
	var pavo := await customer(WaterLines.DRINKER)
	if pavo == null:
		return
	await line(pavo, WaterLines.LINES["drinker_asks"])
	await line(keeper(), WaterLines.LINES["drinker_warned"])
	keeper().play_action("interact")
	sound("res://assets/audio/boozer/pour.ogg", at(Vector3(0.0, 1.2, NigoriMizu.COUNTER_Z)), -4.0)
	await wait(1.8)
	if not alive(pavo):
		return
	pavo.play_action("interact")
	sound("res://assets/audio/boozer/gulp.ogg", pavo.global_position + Vector3.UP * 1.6)
	await wait(1.2)
	await line(pavo, WaterLines.LINES["drinker_down"])
	await line(pavo, WaterLines.LINES["drinker_sick"], 0.7)
	if not alive(pavo):
		return
	# Over the drain, at least.
	await walk(pavo, at(Vector3(0.3, 0.0, 1.9)), true, 5.0, 0.6)
	if not alive(pavo):
		return
	pavo.play_action("crouch")
	sound(WaterSounds.DIR % "retch", pavo.global_position + Vector3.UP, 0.0, 22.0)
	await wait(2.6)
	pavo.stop_action()
	await line(keeper(), WaterLines.LINES["drinker_after"][0])
	await line(keeper(), WaterLines.LINES["drinker_after"][1])
	await line(pavo, WaterLines.LINES["drinker_leaves"])
	leave(pavo)

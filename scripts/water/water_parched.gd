extends WaterEvent
## Hobb's been docked a whole shift and can't raise one Kin for a cup of the
## cloudy. Stand him it, give him something better, or leave him to it.

const PATIENCE := 24.0

var _hobb: Npc


func run() -> void:
	_hobb = await customer(WaterLines.PARCHED)
	if _hobb == null:
		return
	var lines: Array = WaterLines.LINES["parched_asks"]
	await line(_hobb, lines[0])
	if answer == "":
		await line(keeper(), lines[1])
	if answer == "":
		await line(_hobb, lines[2])
	if answer == "" and alive(_hobb) and to_player(_hobb.global_position) < 8.0:
		_hobb.face(player.global_position)
	await hear_out(PATIENCE)
	if not alive(_hobb):
		return
	hush(_hobb)
	_hobb.face(keeper().global_position)
	match answer:
		"paid":
			deed("Stood a thirsty docker a drink", 2, {"heights_dwellers": 2})
			await _drink()
			await line(_hobb, WaterLines.LINES["parched_paid"])
		"clean":
			deed("Gave a thirsty docker your clean water", 4, {"heights_dwellers": 4})
			sound("res://assets/audio/boozer/gulp.ogg", _hobb.global_position + Vector3.UP * 1.6)
			await wait(1.2)
			await line(_hobb, WaterLines.LINES["parched_clean"])
		_:
			await wait(1.0)
			await line(keeper(), WaterLines.LINES["parched_nobody"][0])
			await _drink()
			await line(_hobb, WaterLines.LINES["parched_nobody"][1])
	leave(_hobb)


func _drink() -> void:
	keeper().play_action("interact")
	sound("res://assets/audio/boozer/pour.ogg", at(Vector3(0.0, 1.2, NigoriMizu.COUNTER_Z)), -4.0)
	await wait(1.8)
	if alive(_hobb):
		_hobb.play_action("interact")
		sound("res://assets/audio/boozer/gulp.ogg", _hobb.global_position + Vector3.UP * 1.6)
	await wait(1.2)

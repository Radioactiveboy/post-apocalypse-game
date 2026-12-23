extends WaterEvent
## Something comes down the main and all three tanks go red. It's probably
## rust. Two bottles of it, free, to anyone who doesn't ask.

const RED := Color(0.62, 0.05, 0.03)
const RED_TIME := 9.0


func can_start() -> bool:
	return not DialogueState.has_flag("water_cut")


func run() -> void:
	water_sound("pipe_gurgle", Vector3(NigoriMizu.TANK_X, 2.8, 2.0))
	await wait(1.4)
	for flick in 3:
		shop.color_tanks(RED)
		await wait(0.12)
		shop.color_tanks()
		await wait(0.1)
	shop.color_tanks(RED)
	var lines: Array = WaterLines.LINES["red"]
	await line(keeper(), lines[0])
	await line(keeper(), lines[1])
	await line(keeper(), lines[2], 0.8)
	keeper().play_action("interact")
	put_on_counter("recycled_water", 2)
	await wait(RED_TIME)
	water_sound("pipe_gurgle", Vector3(NigoriMizu.TANK_X, 2.8, 2.0), -4.0)
	shop.color_tanks()
	await line(keeper(), WaterLines.LINES["red_after"])


func _exit_tree() -> void:
	super()
	shop.color_tanks()

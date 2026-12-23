extends WaterEvent
## Morami's auditor has lost four hundred litres a shift and has an idea where
## they've gone. If you've been in the back room and read the pipe, you could
## tell him, for forty Kin, and Shimizu's off the main for good. Or lie. Say
## nothing and he'll be round again another day.

const PATIENCE := 26.0
const REWARD := 40


func can_start() -> bool:
	return not DialogueState.has_flag("water_cut") and not DialogueState.has_flag("water_covered") and not DialogueState.has_flag("water_barred")


func run() -> void:
	var lisle := await customer(WaterLines.INSPECTOR)
	if lisle == null:
		return
	var lines: Array = WaterLines.LINES["inspector_opens"]
	for i in lines.size():
		if answer == "":
			await line(lisle if i % 2 == 0 else keeper(), lines[i])
	if answer == "":
		if alive(lisle):
			lisle.face(player.global_position)
		await line(lisle, WaterLines.LINES["inspector_asks"], 0.5)
	await hear_out(PATIENCE)
	if not alive(lisle):
		return
	hush(lisle)
	match answer:
		"cover":
			DialogueState.set_flag("water_covered")
			deed("Lied to Morami for a water seller", 2, {"heights_dwellers": 5})
			await line(lisle, WaterLines.LINES["inspector_covered"][0])
			leave(lisle)
			await wait(2.5)
			await line(keeper(), WaterLines.LINES["inspector_covered"][1], 1.0)
			keeper().play_action("interact")
			give("water_jug")
		"snitch":
			pay_player(REWARD)
			deed("Sold a water seller out to Morami", -5, {"heights_dwellers": -8})
			shop.cut_off()
			shop.bar(player, false)
			await line(lisle, WaterLines.LINES["inspector_snitched"][0])
			water_sound("pipe_gurgle", Vector3(NigoriMizu.TANK_X, 2.8, 2.0))
			leave(lisle)
			await line(keeper(), WaterLines.LINES["inspector_snitched"][1])
		_:
			await line(lisle, WaterLines.LINES["inspector_leaves"])
			leave(lisle)

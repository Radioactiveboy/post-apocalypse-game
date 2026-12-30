extends SceneTree
## Works out what Tengoku's machines give back, for setting Tengoku.MODELS and
## the nails: shoots a few thousand balls to see how many find each pocket,
## then reckons the jackpots from the odds, which come up too seldom to count.
## The dial is turned right up while the big gate's open, as a player would.
##
##     godot --headless --path . --script res://tools/pachinko/odds.gd -- [balls=1500] [dial=40] [nails=0.0]
##     godot --headless --path . --script res://tools/pachinko/odds.gd -- sweep     # round the dial

const FRAME := 1.0 / 60.0


func _initialize() -> void:
	var options := {"balls": 1500.0, "dial": 40.0, "nails": 0.0}
	var sweep := false
	for arg in OS.get_cmdline_user_args():
		var parts := arg.split("=")
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = float(parts[1])
		sweep = sweep or arg == "sweep"
	var catch := _gate_catch()
	for dial: float in (range(0, 101, 10) if sweep else [options["dial"]]):
		var found := _shoot(dial / 100.0, options["nails"], int(options["balls"]))
		var line := "dial %3d  nails %+.1f  start %4.1f  pockets %4.1f  back %4.1f  gate %2.0f%%" % [dial, options["nails"], found["start"], found["pocket"], found["foul"], catch * 100.0]
		for model in Tengoku.MODELS:
			line += "   %s %3.0f%%" % [model["id"], returns(model, found, catch) * 100.0]
		print(line)
	quit()


## What a hundred balls do with no jackpots about.
static func _shoot(power: float, nails: float, shots: int) -> Dictionary:
	var model := Tengoku.MODELS[0].duplicate()
	model["odds"] = INF
	var board := PachinkoBoard.new(model, nails, 11)
	var tally := {"start": 0, "pocket": 0, "foul": 0}
	board.happened.connect(func(what: String, _at: Vector2) -> void: if tally.has(what): tally[what] += 1)
	var shot := 0
	while shot < shots or not board.balls.is_empty():
		if shot < shots and board.can_shoot():
			board.shoot(power)
			shot += 1
		board.advance(FRAME)
	for what: String in tally:
		tally[what] = tally[what] * 100.0 / shot
	return tally


## The share of hard shots the open gate catches.
static func _gate_catch() -> float:
	var model := Tengoku.MODELS[2].duplicate()
	model["round_balls"] = 9999
	var board := PachinkoBoard.new(model, 0.0, 3)
	board.phase = PachinkoBoard.Phase.FEVER
	var shot := 0
	while shot < 200 or not board.balls.is_empty():
		if shot < 200 and board.can_shoot():
			board.shoot(1.0)
			shot += 1
		board.phase_time = 0.0
		board.advance(FRAME)
	return board.in_gate / float(shot)


## Balls back for each one shot, from one jackpot to the next.
static func returns(model: Dictionary, found: Dictionary, catch: float) -> float:
	var p := 1.0 / float(model["odds"])
	var lucky := minf(p * float(model["heaven_odds"]), 1.0)
	var missed := pow(1.0 - lucky, float(model["heaven_spins"]))
	var turns := (1.0 - missed) / lucky + missed / p
	var shot := turns * 100.0 / maxf(found["start"], 0.01)
	var back: float = shot / 100.0 * (found["start"] * model["start_pays"] + found["pocket"] * model["pocket_pays"] + found["foul"])
	var in_gate := float(model["rounds"]) * float(model["round_balls"])
	return (back + in_gate * float(model["gate_pays"])) / (shot + in_gate / maxf(catch, 0.01))

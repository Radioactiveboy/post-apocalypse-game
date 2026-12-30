class_name PachinkoBoard
extends RefCounted
## A pachinko machine's playfield, as a game: steel balls shot up round the
## rail, falling through brass pins, and what happens when one goes in
## somewhere. No drawing: PachinkoFace shows it and PachinkoScreen runs it.
##
## Everything is in the face's own pixels (PachinkoFace.SIZE), y downward.
##
##  - The start pocket, under the display, pays a few balls and spins the
##    reels. Spins wait their turn, up to HOLDS of them.
##  - Three alike is a jackpot: the big gate low on the right opens for some
##    rounds, each ending after so many balls or so many seconds. Only a ball
##    shot hard goes round to that side, so the dial has to be turned up.
##  - After a jackpot comes Heaven Time: a few spins at better odds, with the
##    start pocket's wings open.
##  - The small pockets low on the left pay a few balls and nothing else.
##
## What's different from machine to machine is its model (Tengoku.MODELS) and
## its nails: `nails` is how far, in pixels, the two pins over the start
## pocket have been tapped apart (Tengoku.nails()).

## Something for the screen to show and sound: "pin", "launch", "foul",
## "start", "pocket", "gate", "warp", "out", "spin", "reach", "miss",
## "jackpot", "round", "fever_end", "heaven_end".
signal happened(what: String, at: Vector2)
## Balls for the player.
signal paid(balls: int)

const CENTRE := Vector2(320.0, 292.0)
const RADIUS := 262.0
const BALL := 6.5
const PIN := 2.0
const GRAVITY := 620.0
const STEP := 1.0 / 240.0
const BOUNCE := 0.42
## Where the rail lets go of a ball, on the left (degrees above level).
const MOUTH_ANGLE := 6.0
## The inner rail's distance in from the outer one, below the mouth.
const RAIL := 17.0
## How fast the slowest and the hardest shots leave the mouth.
const SHOT := Vector2(265.0, 760.0)
const SHOT_SPREAD := 7.0
## Past this angle on the right a rubber stop takes the speed off a ball.
const RUBBER_ANGLE := 32.0
const LAUNCH_EVERY := 0.42
const MOST_BALLS := 40
const HOLDS := 4

const DISPLAY := Rect2(222.0, 166.0, 196.0, 132.0)
## The surround of the display: a shallow roof, and straight sides.
const ROOF_TOP := Vector2(320.0, 132.0)
const ROOF_LEFT := Vector2(204.0, 172.0)
const ROOF_RIGHT := Vector2(436.0, 172.0)
const SURROUND_FOOT := 314.0
## A hole in the left side of the surround that drops balls over the start.
const WARP := Rect2(191.0, 204.0, 14.0, 13.0)
const WARP_OUT := Vector2(320.0, 326.0)
const START := Vector2(320.0, 400.0)
const START_HALF := 11.0
## Half the gap between the pins over it, before the nails' share.
const LIFE_HALF := 10.4
const WINGS_HALF := 27.0
const POCKETS: Array[Vector2] = [Vector2(168.0, 420.0), Vector2(214.0, 452.0), Vector2(262.0, 474.0)]
const POCKET_HALF := 9.5
const GATE := Rect2(424.0, 392.0, 92.0, 16.0)
const MILLS: Array[Vector2] = [Vector2(158.0, 296.0), Vector2(478.0, 300.0)]
const MILL := 12.0
const FLOOR := CENTRE.y + RADIUS - 22.0

const SPIN_TIME := 2.1
const REACH_TIME := 2.6
const RESULT_TIME := 0.7
const FANFARE_TIME := 2.4
const ROUND_TIME := 9.0
const ROUND_GAP := 0.7
const GRID := 24.0
const MARKS := 8

enum Phase { IDLE, SPIN, REACH, RESULT, FANFARE, FEVER, GAP }

class Ball:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	## Still on its way up the rail.
	var rising := true
	var age := 0.0
	var slow := 0.0
	## Where the dial was when it was shot.
	var power := 0.0
	## So that a ball rattling on one pin only sounds once.
	var last_pin := -1


var pins: PackedVector2Array = []
var balls: Array[Ball] = []
## Which way the reels stand, 1 to 7: left, middle, right.
var reels := [1, 3, 5]
var stopped := [true, true, true]
var phase := Phase.IDLE
var phase_time := 0.0
var holds := 0
var rounds_left := 0
var round_number := 0
var in_gate := 0
var heaven := 0
var wings := 0.0
var gate_open := 0.0
var mill_turn: Array[float] = [0.0, 0.0]
var mill_speed: Array[float] = [0.0, 0.0]
## Since the last jackpot.
var spins := 0
var jackpots := 0

## Where the dial stood for the last MARKS balls that went in the start
## pocket, and in the gate: what somebody sat here has learnt of its spring.
var start_marks: Array[float] = []
var gate_marks: Array[float] = []

var model := {}
## How strong this machine's own spring is: added to the dial.
var spring := 0.0
var _rng := RandomNumberGenerator.new()
var _left_over := 0.0
var _until_shot := 0.0
var _grid := {}
var _result := [1, 3, 5]
var _wins := false
var _reach := false


func _init(machine_model: Dictionary, nails := 0.0, rng_seed := -1) -> void:
	model = machine_model
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	_set_pins(nails)


# --- The nails --------------------------------------------------------------------

func _set_pins(nails: float) -> void:
	# The two that matter.
	for side: float in [-1.0, 1.0]:
		pins.append(START + Vector2(side * (LIFE_HALF + nails), -16.0))
	# The crown, over the display.
	for i in 9:
		var t := (i - 4) / 4.0
		if i != 4:
			pins.append(Vector2(320.0 + t * 104.0, 98.0 + t * t * 34.0))
	for i in 4:
		pins.append(Vector2(320.0 + (i - 1.5) * 44.0, 66.0 + absf(i - 1.5) * 6.0))
	# The left field, staggered rows.
	for row in 7:
		for column in 6:
			var at := Vector2(74.0 + column * 27.0 + (13.5 if row % 2 == 1 else 0.0), 142.0 + row * 25.0)
			if at.x > 192.0 or at.distance_to(CENTRE) > RADIUS - 30.0:
				continue
			if at.distance_to(MILLS[0]) < MILL + 21.0 or WARP.grow(17.0).has_point(at):
				continue
			pins.append(at)
	# The road: close-set pins a ball can roll along, in to the middle.
	var road := PackedVector2Array([Vector2(182.0, 346.0), Vector2(290.0, 377.0)])
	for i in 11:
		if i in [3, 7]:
			continue  # Where it leaks.
		pins.append(road[0].lerp(road[1], i / 10.0))
	for i in 3:
		pins.append(Vector2(112.0 + i * 11.0, 332.0 + i * 5.0))
	# Round the small pockets.
	for pocket in POCKETS:
		pins.append(pocket + Vector2(-POCKET_HALF - 3.0, -9.0))
		pins.append(pocket + Vector2(POCKET_HALF + 3.0, -9.0))
	for at: Vector2 in [Vector2(112.0, 392.0), Vector2(136.0, 378.0), Vector2(142.0, 410.0), Vector2(190.0, 396.0), Vector2(236.0, 412.0), Vector2(262.0, 432.0), Vector2(286.0, 436.0)]:
		pins.append(at)
	# The right: few pins, a long drop, and a slope down on to the gate.
	for at: Vector2 in [Vector2(470.0, 186.0), Vector2(500.0, 206.0), Vector2(530.0, 226.0), Vector2(466.0, 236.0), Vector2(498.0, 254.0), Vector2(528.0, 272.0), Vector2(454.0, 268.0)]:
		pins.append(at)
	for i in 5:
		pins.append(Vector2(568.0 - i * 10.0, 335.0 + i * 9.5))
	for i in 4:
		pins.append(Vector2(396.0 + i * 8.0, 352.0 + i * 9.0))
	for at: Vector2 in [Vector2(366.0, 384.0), Vector2(378.0, 418.0), Vector2(402.0, 440.0), Vector2(444.0, 438.0), Vector2(474.0, 446.0), Vector2(506.0, 432.0), Vector2(354.0, 440.0)]:
		pins.append(at)
	for i in pins.size():
		var cell := Vector2i(pins[i] / GRID)
		for x in range(-1, 2):
			for y in range(-1, 2):
				var key := cell + Vector2i(x, y)
				if not _grid.has(key):
					_grid[key] = PackedInt32Array()
				var list: PackedInt32Array = _grid[key]
				list.append(i)
				_grid[key] = list


# --- Playing ------------------------------------------------------------------------

## True if there's room on the rail for another ball now.
func can_shoot() -> bool:
	return _until_shot <= 0.0 and balls.size() < MOST_BALLS


## Shoots a ball with the dial at `power`, 0 to 1.
func shoot(power: float) -> void:
	_until_shot = LAUNCH_EVERY
	var ball := Ball.new()
	ball.power = power
	var angle := deg_to_rad(MOUTH_ANGLE)
	ball.pos = CENTRE + Vector2(-cos(angle), -sin(angle)) * (RADIUS - BALL)
	var speed := lerpf(SHOT.x, SHOT.y, clampf(power + spring, 0.0, 1.08)) + _rng.randfn(0.0, SHOT_SPREAD)
	ball.vel = Vector2(sin(angle), -cos(angle)) * speed
	balls.append(ball)
	happened.emit("launch", ball.pos)


## Spins waiting, turning, or a jackpot being paid.
func is_busy() -> bool:
	return phase != Phase.IDLE or holds > 0


func in_fever() -> bool:
	return phase in [Phase.FANFARE, Phase.FEVER, Phase.GAP]


func advance(delta: float) -> void:
	_until_shot -= delta
	for i in 2:
		mill_turn[i] += mill_speed[i] * delta
		mill_speed[i] = move_toward(mill_speed[i], 0.0, delta * 9.0)
	wings = move_toward(wings, 1.0 if heaven > 0 and not in_fever() else 0.0, delta * 5.0)
	gate_open = move_toward(gate_open, 1.0 if phase == Phase.FEVER else 0.0, delta * 7.0)
	_left_over = minf(_left_over + delta, 0.1)
	while _left_over >= STEP:
		_left_over -= STEP
		for i in range(balls.size() - 1, -1, -1):
			if _move(balls[i]):
				balls.remove_at(i)
	_run_reels(delta)


## One step for one ball. True when it's gone.
func _move(ball: Ball) -> bool:
	ball.vel.y += GRAVITY * STEP
	ball.pos += ball.vel * STEP
	ball.age += STEP
	_hit_rail(ball)
	if ball.rising:
		# Off the rail once it's falling, or away from the wall.
		var from_wall := RADIUS - ball.pos.distance_to(CENTRE)
		if ball.pos.x < CENTRE.x - RADIUS + 44.0 and ball.vel.y > 0.0 and ball.pos.y > CENTRE.y - 32.0:
			happened.emit("foul", ball.pos)
			paid.emit(1)  # Rolls back down to the tray.
			return true
		if from_wall > BALL * 2.4 or ball.pos.x > CENTRE.x + 60.0:
			ball.rising = false
	_hit_surround(ball)
	_hit_mills(ball)
	_hit_pins(ball)
	if ball.vel.length_squared() < 500.0:
		ball.slow += STEP
		if ball.slow > 0.35:
			ball.slow = 0.0
			ball.vel += Vector2(_rng.randf_range(-60.0, 60.0), -40.0)
	return _drops_in(ball) or ball.pos.y > FLOOR or ball.age > 14.0


func _hit_rail(ball: Ball) -> void:
	var out := ball.pos - CENTRE
	var reach := RADIUS - BALL
	if not ball.rising and out.x < 0.0 and out.y > -RADIUS * sin(deg_to_rad(MOUTH_ANGLE)):
		reach -= RAIL
	var distance := out.length()
	if distance <= reach:
		return
	var n := out / distance
	ball.pos = CENTRE + n * reach
	var into := ball.vel.dot(n)
	if into > 0.0:
		ball.vel -= n * into * (1.0 if ball.rising else 1.35)
	if out.x > 0.0 and rad_to_deg(atan2(-out.y, out.x)) < RUBBER_ANGLE and ball.vel.length() > 260.0:
		ball.vel *= 0.35
		ball.vel.x -= _rng.randf_range(10.0, 70.0)
		ball.rising = false


func _hit_surround(ball: Ball) -> void:
	var p := ball.pos
	if p.x < ROOF_LEFT.x - BALL or p.x > ROOF_RIGHT.x + BALL or p.y > SURROUND_FOOT + BALL or p.y < ROOF_TOP.y - BALL:
		return
	if WARP.has_point(p + Vector2(BALL - 1.0, 0.0)) and ball.vel.x > 0.0:
		happened.emit("warp", p)
		ball.pos = WARP_OUT + Vector2(_rng.randf_range(-30.0, 30.0), 0.0)
		ball.vel = Vector2(_rng.randf_range(-22.0, 22.0), 20.0)
		return
	_hit_line(ball, ROOF_LEFT, ROOF_TOP)
	_hit_line(ball, ROOF_TOP, ROOF_RIGHT)
	_hit_line(ball, Vector2(ROOF_LEFT.x, SURROUND_FOOT), ROOF_LEFT)
	_hit_line(ball, ROOF_RIGHT, Vector2(ROOF_RIGHT.x, SURROUND_FOOT))


func _hit_line(ball: Ball, a: Vector2, b: Vector2) -> void:
	var near := Geometry2D.get_closest_point_to_segment(ball.pos, a, b)
	var way := ball.pos - near
	var distance := way.length()
	if distance >= BALL or distance < 0.0001:
		return
	_bounce(ball, near, way / distance, BALL, 0.25)


func _hit_mills(ball: Ball) -> void:
	for i in MILLS.size():
		var way := ball.pos - MILLS[i]
		var reach := BALL + MILL
		if way.length_squared() >= reach * reach:
			continue
		var n := way.normalized() if way.length_squared() > 0.001 else Vector2.UP
		_bounce(ball, MILLS[i], n, reach, 0.2)
		var side := signf(way.x + _rng.randf_range(-5.0, 5.0))
		ball.vel.x += side * 38.0
		mill_speed[i] = side * 11.0


func _hit_pins(ball: Ball) -> void:
	var near: Variant = _grid.get(Vector2i(ball.pos / GRID))
	if near == null:
		return
	const REACH := BALL + PIN
	for i: int in near as PackedInt32Array:
		var way := ball.pos - pins[i]
		if absf(way.x) >= REACH or absf(way.y) >= REACH:
			continue
		var distance := way.length()
		if distance >= REACH:
			continue
		var n := way / distance if distance > 0.001 else Vector2(_rng.randf_range(-1.0, 1.0), -1.0).normalized()
		n = n.rotated(_rng.randfn(0.0, 0.05))
		var hard := -ball.vel.dot(n)
		_bounce(ball, pins[i], n, REACH, BOUNCE)
		if hard > 45.0 and i != ball.last_pin:
			happened.emit("pin", pins[i])
		ball.last_pin = i


func _bounce(ball: Ball, from: Vector2, n: Vector2, reach: float, spring: float) -> void:
	ball.pos = from + n * reach
	var into := ball.vel.dot(n)
	if into < 0.0:
		ball.vel -= n * into * (1.0 + spring)


func _drops_in(ball: Ball) -> bool:
	if ball.rising or ball.vel.y < 0.0:
		return false
	var p := ball.pos
	var half := lerpf(START_HALF, WINGS_HALF, wings)
	var lip := lerpf(START.y, START.y - 34.0, wings)
	if absf(p.x - START.x) < half and p.y > lip and p.y < START.y + 14.0:
		_mark(start_marks, ball)
		happened.emit("start", START)
		paid.emit(int(model["start_pays"]))
		if holds < HOLDS and not in_fever():
			holds += 1
		return true
	for pocket in POCKETS:
		if absf(p.x - pocket.x) < POCKET_HALF and p.y > pocket.y and p.y < pocket.y + 12.0:
			happened.emit("pocket", pocket)
			paid.emit(int(model["pocket_pays"]))
			return true
	if gate_open > 0.5 and GATE.has_point(p + Vector2(0.0, BALL)):
		_mark(gate_marks, ball)
		happened.emit("gate", p)
		paid.emit(int(model["gate_pays"]))
		in_gate += 1
		return true
	return false


static func _mark(marks: Array[float], ball: Ball) -> void:
	marks.append(ball.power)
	if marks.size() > MARKS:
		marks.pop_front()


# --- The reels --------------------------------------------------------------------------

func _run_reels(delta: float) -> void:
	phase_time += delta
	match phase:
		Phase.IDLE:
			if holds > 0:
				holds -= 1
				_spin()
		Phase.SPIN:
			# Left stops, then right, then the middle.
			var quick := 0.6 if heaven > 0 else 1.0
			if not stopped[0] and phase_time > SPIN_TIME * 0.45 * quick:
				_stop(0)
			if not stopped[2] and phase_time > SPIN_TIME * 0.72 * quick:
				_stop(2)
				if _reach:
					_enter(Phase.REACH)
					happened.emit("reach", DISPLAY.get_center())
					return
			if phase_time > SPIN_TIME * quick:
				_stop(1)
				_enter(Phase.RESULT)
				happened.emit("miss", DISPLAY.get_center())
		Phase.REACH:
			if phase_time > REACH_TIME:
				_stop(1)
				if _wins:
					_win()
				else:
					_enter(Phase.RESULT)
					happened.emit("miss", DISPLAY.get_center())
		Phase.RESULT:
			if phase_time > RESULT_TIME:
				_enter(Phase.IDLE)
				if heaven > 0:
					heaven -= 1
					if heaven == 0:
						happened.emit("heaven_end", DISPLAY.get_center())
		Phase.FANFARE:
			if phase_time > FANFARE_TIME:
				_next_round()
		Phase.FEVER:
			if in_gate >= int(model["round_balls"]) or phase_time > ROUND_TIME:
				rounds_left -= 1
				_enter(Phase.GAP)
		Phase.GAP:
			if phase_time > ROUND_GAP:
				if rounds_left > 0:
					_next_round()
				else:
					heaven = int(model["heaven_spins"])
					happened.emit("fever_end", DISPLAY.get_center())
					_enter(Phase.IDLE)


func _enter(next: Phase) -> void:
	phase = next
	phase_time = 0.0


func _spin() -> void:
	spins += 1
	var odds := 1.0 / float(model["odds"])
	if heaven > 0:
		odds *= float(model["heaven_odds"])
	_wins = _rng.randf() < odds
	_reach = _wins or _rng.randf() < 0.13
	var left := _rng.randi_range(1, 7)
	var right := left if _reach else 1 + (left - 1 + _rng.randi_range(1, 6)) % 7
	var middle := left
	if not _wins:
		# So near.
		middle = 1 + (left - 1 + ([1, 6].pick_random() if _reach else _rng.randi_range(1, 6))) % 7
	_result = [left, middle, right]
	stopped = [false, false, false]
	_enter(Phase.SPIN)
	happened.emit("spin", DISPLAY.get_center())


func _stop(reel: int) -> void:
	reels[reel] = _result[reel]
	stopped[reel] = true


func _win() -> void:
	jackpots += 1
	spins = 0
	heaven = 0
	round_number = 0
	rounds_left = int(model["rounds"])
	_enter(Phase.FANFARE)
	happened.emit("jackpot", DISPLAY.get_center())


func _next_round() -> void:
	round_number += 1
	in_gate = 0
	_enter(Phase.FEVER)
	happened.emit("round", GATE.get_center())

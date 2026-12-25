class_name RelayBoard
extends LiftScreen
## Lift 2's relay circuit: a board of copper links on turning pegs. The mains
## come in on the left; the doors, the drive and the brake are on the right.
## Turn the links till all three are live. Every board can be done: the links
## are laid out joined up, then each is given a turn.
##
## WASD or the mouse picks a link, E or a click turns it.

const COLUMNS := 6
const ROWS := 5
const CELL := 74.0
const SOURCE := 2
const OUTPUTS := {0: ["扉", "DOORS"], 2: ["駆動", "DRIVE"], 4: ["制動", "BRAKE"]}
## The four ways off a peg, clockwise from up. A link is a bit for each.
const WAYS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DEAD := Color(0.42, 0.22, 0.11)
const TURN_TIME := 0.13
const DONE_TIME := 1.5

var links: PackedInt32Array = []
var live := {}
## The links as they were laid, joined up (one way to do it).
var answer: PackedInt32Array = []
var solved := false

var _on_done: Callable
var _at := Vector2i(0, SOURCE)
var _turned := {}
var _done_time := 0.0
var _rng := RandomNumberGenerator.new()


static func open_for(player: Node, on_done: Callable) -> RelayBoard:
	var board := RelayBoard.new()
	board.name = "RelayBoard"
	board._on_done = on_done
	board._rng.randomize()
	board.lay_out()
	board._start(player)
	return board


## Grows paths from the mains to each output, then turns every link.
func lay_out() -> void:
	links.resize(COLUMNS * ROWS)
	links.fill(0)
	var joined := {Vector2i(0, SOURCE): true}
	_join(Vector2i(0, SOURCE), 3)
	for row: int in OUTPUTS:
		var end := Vector2i(COLUMNS - 1, row)
		_join(end, 1)
		var here := end
		# Back toward the mains, wandering, till it meets what's laid already.
		var been := {here: true}
		var trail: Array[Vector2i] = [here]
		while not joined.has(here):
			var open: Array[int] = []
			for way in 4:
				var next := here + WAYS[way]
				if _on_board(next) and not been.has(next):
					open.append(way)
			if open.is_empty():
				trail.pop_back()
				here = trail.back()
				continue
			# Left more often than not, or it never gets there.
			var way: int = 3 if 3 in open and _rng.randf() < 0.45 else open[_rng.randi() % open.size()]
			here += WAYS[way]
			been[here] = true
			trail.append(here)
		for i in trail.size() - 1:
			var way := WAYS.find(trail[i + 1] - trail[i])
			_join(trail[i], way)
			_join(trail[i + 1], (way + 2) % 4)
			joined[trail[i]] = true
	for i in links.size():
		if links[i] == 0:
			# Something in every hole, to be wrong with.
			links[i] = [3, 5, 3, 7][_rng.randi() % 4]
	answer = links.duplicate()
	while true:
		for i in links.size():
			links[i] = turned(links[i], _rng.randi() % 4)
		trace()
		if live_outputs() == 0:
			break


func _join(cell: Vector2i, way: int) -> void:
	links[_index(cell)] |= 1 << way


static func _index(cell: Vector2i) -> int:
	return cell.y * COLUMNS + cell.x


static func _on_board(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < COLUMNS and cell.y < ROWS


## A link given `quarters` clockwise.
static func turned(link: int, quarters: int) -> int:
	return ((link << quarters) | (link >> (4 - quarters))) & 15


## Works out which links the mains reach.
func trace() -> void:
	live = {}
	var start := Vector2i(0, SOURCE)
	if not links[_index(start)] & (1 << 3):
		return
	var next: Array[Vector2i] = [start]
	live[start] = true
	while not next.is_empty():
		var cell: Vector2i = next.pop_back()
		for way in 4:
			var beside := cell + WAYS[way]
			if links[_index(cell)] & (1 << way) and _on_board(beside) and not live.has(beside) and links[_index(beside)] & (1 << ((way + 2) % 4)):
				live[beside] = true
				next.append(beside)


func is_live(row: int) -> bool:
	var end := Vector2i(COLUMNS - 1, row)
	return live.has(end) and links[_index(end)] & (1 << 1)


func live_outputs() -> int:
	return OUTPUTS.keys().filter(is_live).size()


func turn(cell: Vector2i) -> void:
	if solved or not _on_board(cell):
		return
	var before := live_outputs()
	links[_index(cell)] = turned(links[_index(cell)], 1)
	_turned[cell] = TURN_TIME
	trace()
	var now := live_outputs()
	if _panel:
		LiftKit.click(self, "tile", -6.0, randf_range(0.94, 1.08))
		if now > before:
			LiftKit.click(self, "relay_%d" % randi_range(1, 3), 0.0)
	if now == OUTPUTS.size():
		solved = true
		if _panel:
			LiftKit.click(self, "contactor", -2.0)


func _work(delta: float) -> void:
	for cell: Vector2i in _turned.keys():
		_turned[cell] -= delta
		if _turned[cell] <= 0.0:
			_turned.erase(cell)
	if solved:
		_done_time += delta
		if _done_time > DONE_TIME:
			close()


func _closed() -> void:
	if solved:
		_on_done.call()


func _press(key: Key, at: Vector2) -> void:
	match key:
		KEY_NONE:
			var cell := Vector2i(((at - _corner()) / CELL).floor())
			if _on_board(cell):
				_at = cell
				turn(cell)
		KEY_W, KEY_UP:
			_move(Vector2i.UP)
		KEY_S, KEY_DOWN:
			_move(Vector2i.DOWN)
		KEY_A, KEY_LEFT:
			_move(Vector2i.LEFT)
		KEY_D, KEY_RIGHT:
			_move(Vector2i.RIGHT)
		KEY_E, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER:
			turn(_at)


func _move(by: Vector2i) -> void:
	_at = (_at + by).clamp(Vector2i.ZERO, Vector2i(COLUMNS - 1, ROWS - 1))


func _corner() -> Vector2:
	return (_panel.size - Vector2(COLUMNS, ROWS) * CELL) / 2.0 + Vector2(0.0, 14.0)


func _draw_on(canvas: Control, view: Vector2) -> void:
	var corner := _corner()
	var board := Rect2(corner, Vector2(COLUMNS, ROWS) * CELL)
	var rect := Rect2(view.x / 2.0 - 390.0, board.position.y - 92.0, 780.0, board.size.y + 158.0)
	_plate(canvas, view, rect)
	_name(canvas, rect.position + Vector2(40.0, 20.0), "継電器", "LIFT 2 RELAYS")
	var made := live_outputs()
	FoundryArt.write(canvas, MenuStyle.font(700, 1), rect.position + Vector2(400.0, 48.0), "Every circuit made. Stand clear." if solved else "Bring the mains across.   %d of 3" % made, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, JADE if solved else CREAM)
	# Black slate, a peg to each link.
	canvas.draw_rect(board.grow(12.0), BRASS_DARK)
	canvas.draw_rect(board.grow(10.0), Color(0.045, 0.042, 0.04))
	for y in ROWS:
		for x in COLUMNS:
			canvas.draw_rect(Rect2(corner + Vector2(x, y) * CELL, Vector2.ONE * CELL).grow(-3.0), Color(0.085, 0.078, 0.072))
	var pulse := 0.82 + 0.18 * sin(time * 9.0)
	# The mains in, and what's wanted out.
	var feed := corner + Vector2(-10.0, (SOURCE + 0.5) * CELL)
	canvas.draw_line(feed + Vector2(-86.0, 0.0), feed + Vector2(10.0, 0.0), LIT * pulse, 9.0)
	_lamp_at(canvas, feed + Vector2(-92.0, 0.0), 13.0, LIT, true)
	FoundryArt.centred(canvas, feed + Vector2(-60.0, -20.0), "MAINS", 12, CREAM)
	_kanji(canvas, "電源", feed + Vector2(-80.0, 34.0), 20, CREAM)
	for row: int in OUTPUTS:
		var out := corner + Vector2(COLUMNS * CELL + 10.0, (row + 0.5) * CELL)
		var on := is_live(row)
		canvas.draw_line(out + Vector2(-10.0, 0.0), out + Vector2(24.0, 0.0), LIT * pulse if on else DEAD, 9.0)
		_lamp_at(canvas, out + Vector2(38.0, 0.0), 14.0, JADE, on)
		_kanji(canvas, OUTPUTS[row][0], out + Vector2(62.0, 4.0), 22, CREAM)
		FoundryArt.write(canvas, MenuStyle.font(700, 1), out + Vector2(62.0, 20.0), OUTPUTS[row][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(CREAM, 0.75))
	for y in ROWS:
		for x in COLUMNS:
			_draw_link(canvas, Vector2i(x, y), pulse)
	var hover := Vector2i(((mouse() - corner) / CELL).floor())
	for cell: Vector2i in [_at, hover]:
		if _on_board(cell) and not solved:
			canvas.draw_rect(Rect2(corner + Vector2(cell) * CELL, Vector2.ONE * CELL).grow(-2.0), Color(LIT, 0.95 if cell == _at else 0.4), false, 2.0)
	_hints(canvas, rect, [["WASD", "PICK A LINK"], ["E", "TURN IT"], ["ESC", "STEP AWAY"]])


func _draw_link(canvas: Control, cell: Vector2i, pulse: float) -> void:
	var middle := _corner() + (Vector2(cell) + Vector2.ONE * 0.5) * CELL
	var on := live.has(cell)
	# Coming round from where it was a moment ago.
	var turn_left: float = _turned.get(cell, 0.0) / TURN_TIME
	canvas.draw_set_transform(middle, -PI / 2.0 * turn_left)
	for way in 4:
		if links[_index(cell)] & (1 << way):
			var end := Vector2(WAYS[way]) * (CELL / 2.0 - 1.0)
			canvas.draw_line(Vector2.ZERO, end, Color(0.0, 0.0, 0.0, 0.5), 18.0)
			canvas.draw_line(Vector2.ZERO, end, LIT * pulse if on else DEAD, 12.0)
			canvas.draw_line(Vector2.ZERO, end, Color(1.0, 0.95, 0.8, 0.9) if on else Color(0.66, 0.4, 0.22), 3.0)
	canvas.draw_set_transform(Vector2.ZERO)
	if on:
		FoundryArt.halo(canvas, middle, 16.0, LIT, 0.5 * pulse)
	FoundryArt.bolt(canvas, middle, 10.0, 0.6)

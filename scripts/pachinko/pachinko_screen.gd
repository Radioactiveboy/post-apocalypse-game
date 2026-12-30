class_name PachinkoScreen
extends ParlourScreen
## Sat at one of Tengoku's pachinko machines (PachinkoMachine): its face on
## the left (PachinkoFace), and beside it what to do next and where the dial is
## (PachinkoGuide), the balls you've got, and somewhere to feed Kin in for more.
##
## Hold the mouse button or Space to keep the dial's spring firing, and turn it
## with A and D, the wheel, or by dragging it round. Wedge a Kin in the dial
## (C) and it fires by itself. What comes back goes in the tray. Getting up
## (Esc) leaves the machine as it is; balls in the air are its to keep.

const GROUP := "pachinko_screen"
const FACE_SCALE := 0.965
const FACE_AT := Vector2(38.0, 13.0)
const PANEL_AT := Rect2(684.0, 18.0, 560.0, 684.0)
## How far the dial goes round for a tap, and in a second held.
const NUDGE := 0.01
const TURN := 0.32
const HINT_TIME := 5.0

var machine: PachinkoMachine
var board: PachinkoBoard
var face: PachinkoFace
var power := 0.3
## A Kin's stuck in the dial, so it stays round by itself.
var wedged := false

var _held := false
var _dragging := false
var _turning := 0.0
var _turned_for := 0.0
var _message_left := 0.0
var _fever: AudioStreamPlayer
var _message: Label
var _balls: Label
var _spins: Label
var _wins: Label
var _kin: Label
var _guide: PachinkoGuide
var _buy: Button
var _wedge: Button


static func open_for(at: PachinkoMachine, player: Node) -> void:
	var screen := fetch(player.get_tree(), GROUP, func() -> ParlourScreen: return PachinkoScreen.new()) as PachinkoScreen
	screen.start(at, player)


func _ready() -> void:
	super()
	_fever = AudioStreamPlayer.new()
	_fever.bus = &"SFX"
	_fever.volume_db = -9.0
	add_child(_fever)


func start(at: PachinkoMachine, player: Node) -> void:
	if is_open():
		return
	machine = at
	board = at.board()
	wedged = false
	_held = false
	_dragging = false
	_turning = 0.0
	open(player, board.model["color"])
	board.happened.connect(_on_happened)
	board.paid.connect(_on_paid)
	inventory().changed.connect(_refresh)
	GameMusic.duck(get_tree(), true)
	if board.in_fever():
		_start_fever()
	_refresh()
	if Tengoku.balls() > 0:
		_say("Hold SPACE to shoot. Follow the arrows.")
	else:
		_say("The tray's empty. Put some Kin in.")


func _on_closing() -> void:
	board.balls.clear()
	board.happened.disconnect(_on_happened)
	board.paid.disconnect(_on_paid)
	if inventory() and inventory().changed.is_connected(_refresh):
		inventory().changed.disconnect(_refresh)
	_fever.stop()
	GameMusic.duck(get_tree(), false)
	face = null
	board = null
	machine = null


func _process(delta: float) -> void:
	if not is_open():
		return
	if player_gone() or not is_instance_valid(machine):
		close()
		return
	if not machine.has_power():
		_player.emit_signal("message", "Every machine in the place dies at once. Somebody screams.")
		close()
		return
	_turn_dial(delta)
	var firing := (_held or wedged) and Tengoku.balls() > 0 and not face.dead
	if firing and board.can_shoot():
		Tengoku.add_balls(-1)
		Tengoku.count(machine.number, -1)
		board.shoot(power)
	board.advance(delta)
	face.firing = firing
	face.power = power
	face.tray = Tengoku.balls()
	if machine.is_done() and not face.dead:
		face.dead = true
		wedged = false
		_say("PAID OUT. That's all it's giving anybody today.")
	_refresh()
	_message_left -= delta
	if _message_left <= 0.0 and _message.text != "":
		_message.modulate.a = move_toward(_message.modulate.a, 0.35, delta)


func _turn_dial(delta: float) -> void:
	if _turning == 0.0:
		return
	_turned_for += delta
	if _turned_for > 0.22:
		_set_power(power + _turning * TURN * delta)


func _set_power(to: float) -> void:
	power = clampf(to, 0.0, 1.0)


func _buy_tray() -> void:
	if Tengoku.buy_tray(inventory()):
		play("coins", -3.0)
		_say("%d Kin in, %d balls out." % [Tengoku.TRAY_KIN, Tengoku.TRAY_BALLS])
	else:
		play_file(DENIED_SOUND, -10.0)
		_say("You haven't got %d Kin." % Tengoku.TRAY_KIN)


func _toggle_wedge() -> void:
	if inventory().count(Tengoku.KIN) < 1 and not wedged:
		play_file(DENIED_SOUND, -10.0)
		_say("You'd need a Kin to jam in it.")
		return
	wedged = not wedged
	play("stop", -4.0)
	_say("A Kin jammed in the dial. Now it plays itself." if wedged else "You take your Kin back out of the dial.")


# --- What the machine does -----------------------------------------------------------------

func _on_happened(what: String, _at: Vector2) -> void:
	match what:
		"pin":
			play("pin_%d" % randi_range(1, 3), randf_range(-24.0, -17.0), 0, randf_range(0.9, 1.15))
		"launch":
			play("launch", -14.0, 1, randf_range(0.95, 1.05))
		"foul":
			play("foul", -10.0, 1)
			_say("Too soft. It rolled back down.", 2.0)
		"start":
			play("start", -5.0, 1)
		"pocket":
			play("pocket", -8.0, 1)
		"gate":
			play("gate", -7.0, 1)
			play("pour", -9.0, 1, randf_range(0.92, 1.08))
		"spin":
			play("spin", -13.0)
		"reach":
			play("reach", -3.0)
			_say("リーチ! Two alike. One more.")
		"miss":
			play("miss", -14.0)
		"jackpot":
			play("jackpot", 0.0)
			Tengoku.note_jackpot()
			_say("大当り! JACKPOT. Turn the dial right up, into the red.", 9.0)
			_shake()
		"round":
			play("round", -5.0)
			_start_fever()
		"fever_end":
			_fever.stop()
			_say("Heaven Time. Dial back down to the amber.", 8.0)
		"heaven_end":
			_say("Heaven's over.")


func _on_paid(balls: int) -> void:
	Tengoku.add_balls(balls)
	Tengoku.count(machine.number, balls)


func _start_fever() -> void:
	if not _fever.playing:
		_fever.stream = TengokuKit.stream("fever", true)
		_fever.play()


func _shake() -> void:
	var tween := face.create_tween()
	for i in 10:
		var throw := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 7.0 * (1.0 - i / 10.0)
		tween.tween_property(face, "position", FACE_AT + throw, 0.035)
	tween.tween_property(face, "position", FACE_AT, 0.05)


# --- Input ---------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	if event is InputEventKey:
		_on_key(event as InputEventKey)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		_on_click(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _dragging:
		_drag_to((event as InputEventMouseMotion).position)


func _on_key(key: InputEventKey) -> void:
	match key.physical_keycode:
		KEY_SPACE, KEY_ENTER:
			_held = key.pressed
			return
		KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT:
			if key.echo:
				return
			var way := -1.0 if key.physical_keycode in [KEY_A, KEY_LEFT] else 1.0
			if key.pressed:
				_turning = way
				_turned_for = 0.0
				_set_power(power + way * NUDGE)
			elif _turning == way:
				_turning = 0.0
			return
	if not key.pressed or key.echo or just_opened():
		return
	if key.is_action_pressed("release_mouse") or key.physical_keycode == KEY_E:
		close()
		return
	match key.physical_keycode:
		KEY_B:
			_buy_tray()
		KEY_C:
			_toggle_wedge()


func _on_click(click: InputEventMouseButton) -> void:
	var at := _on_face(click.position)
	var over := Rect2(Vector2.ZERO, PachinkoFace.SIZE).has_point(at)
	match click.button_index:
		MOUSE_BUTTON_LEFT:
			if not click.pressed:
				_held = false
				_dragging = false
			elif over:
				if at.distance_to(PachinkoFace.DIAL) < 66.0:
					_dragging = true
					_drag_to(click.position)
				else:
					_held = true
				get_viewport().set_input_as_handled()
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if click.pressed:
				_set_power(power + (NUDGE if click.button_index == MOUSE_BUTTON_WHEEL_UP else -NUDGE))
				get_viewport().set_input_as_handled()


func _on_face(at: Vector2) -> Vector2:
	return face.get_global_transform().affine_inverse() * at


## Round the dial from lower left to lower right, by way of the top.
func _drag_to(at: Vector2) -> void:
	var way := _on_face(at) - PachinkoFace.DIAL
	if way.length() < 8.0:
		return
	_set_power(inverse_lerp(-2.2, 2.2, Vector2.UP.angle_to(way)))


# --- Layout ------------------------------------------------------------------------------------

func _build() -> void:
	face = PachinkoFace.new()
	face.setup(board)
	face.position = FACE_AT
	face.scale = Vector2.ONE * FACE_SCALE
	_stage.add_child(face)

	var tone: Color = board.model["color"]
	var box := PanelContainer.new()
	box.position = PANEL_AT.position
	box.size = PANEL_AT.size
	box.add_theme_stylebox_override("panel", panel(Color(0.36, 0.27, 0.2)))
	_stage.add_child(box)
	box.add_child(UiStyle.grunge_overlay())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	box.add_child(column)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 14)
	heading.add_child(kanji(board.model["kanji"], 34, tone.lerp(Color.WHITE, 0.35)))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_child(MenuStyle.label("%s  -  %s" % [(board.model["name"] as String).to_upper(), board.model["tag"]], 15, PAPER, 800, 1))
	names.add_child(MenuStyle.label(board.model["about"], 13, PAPER_DIM, 500))
	heading.add_child(names)
	heading.add_child(kanji("%d番" % machine.number, 26, TengokuKit.GOLD))
	column.add_child(heading)

	_guide = PachinkoGuide.new()
	_guide.board = board
	column.add_child(_guide)

	var figures := HBoxContainer.new()
	figures.add_theme_constant_override("separation", 8)
	var balls := counter("BALLS", TengokuKit.GOLD, 40)
	var kin := counter("KIN ON YOU", PAPER, 40)
	var spins := counter("SPINS", PAPER_DIM, 26)
	var wins := counter("JACKPOTS", PachinkoFace.HOT, 26)
	(balls[0] as Control).size_flags_stretch_ratio = 1.7
	for figure: Array in [balls, kin, spins, wins]:
		(figure[1] as Label).size_flags_vertical = Control.SIZE_EXPAND_FILL
		(figure[1] as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		figures.add_child(figure[0])
	_balls = balls[1]
	_kin = kin[1]
	_spins = spins[1]
	_wins = wins[1]
	column.add_child(figures)

	_message = MenuStyle.label("", 16, PAPER, 600)
	_message.add_theme_font_override("font", _mixed_font())
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(_message)

	_buy = button("[B]  %d KIN FOR %d BALLS" % [Tengoku.TRAY_KIN, Tengoku.TRAY_BALLS], TengokuKit.GOLD, _buy_tray)
	_buy.add_theme_font_size_override("font_size", 17)
	column.add_child(_buy)
	var others := HBoxContainer.new()
	others.add_theme_constant_override("separation", 8)
	_wedge = button("", Color(0.7, 0.6, 0.55), _toggle_wedge)
	for other: Button in [_wedge, button("[ESC]  GET UP", Color(0.7, 0.6, 0.55), close)]:
		other.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		others.add_child(other)
	column.add_child(others)
	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	keys.add_theme_constant_override("separation", 8)
	for hint: Array in [[["SPACE"], "hold to shoot"], [["A", "D"], "turn the dial"], [["WHEEL"], "same"]]:
		for cap: String in hint[0]:
			keys.add_child(key_cap(cap))
		var does := MenuStyle.label(hint[1], 14, PAPER, 500)
		does.custom_minimum_size.x = does.get_minimum_size().x + 12.0
		keys.add_child(does)
	column.add_child(keys)


## The menus' font, with the parlour's own behind it for the kanji.
static func _mixed_font() -> Font:
	var font := MenuStyle.font(600).duplicate() as FontVariation
	font.fallbacks = [TengokuKit.font()]
	return font


func _say(words: String, seconds := HINT_TIME) -> void:
	_message.text = words
	_message.modulate.a = 1.0
	_message_left = seconds


func _refresh() -> void:
	if not is_open() or face == null:
		return
	var kin := inventory().count(Tengoku.KIN)
	_balls.text = str(Tengoku.balls())
	_spins.text = str(board.spins)
	_wins.text = str(board.jackpots)
	_kin.text = str(kin)
	_guide.power = power
	_buy.disabled = kin < Tengoku.TRAY_KIN
	_wedge.text = "[C]  TAKE THE KIN OUT" if wedged else "[C]  WEDGE THE DIAL"
	# Nothing left to shoot: what there is to do about it.
	var empty := Tengoku.balls() == 0 and not _buy.disabled
	_buy.modulate = Color.WHITE.lerp(Color(1.6, 1.4, 1.1), 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if empty else Color.WHITE

class_name PachinkoScreen
extends ParlourScreen
## Sat at one of Tengoku's pachinko machines (PachinkoMachine): its face on
## the left (PachinkoFace), and beside it the lamp that tells its fortune, the
## balls you've got, and somewhere to feed Kin in for more.
##
## Hold the mouse button or Space to keep the dial's spring firing, and turn it
## with A and D, the wheel, or by dragging it round. Wedge a Kin in the dial
## (C) and it fires by itself. What comes back goes in the tray. Getting up
## (Esc) leaves the machine as it is; balls in the air are its to keep.

const GROUP := "pachinko_screen"
const FACE_SCALE := 0.965
const FACE_AT := Vector2(118.0, 13.0)
const PANEL_AT := Rect2(772.0, 40.0, 396.0, 640.0)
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
var _dial: Label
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
		_say("Hold SPACE or the mouse button to shoot. Find where the balls drop on the middle pocket.")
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
			_say("大当り! JACKPOT. Turn the dial right up and shoot for the gate.", 9.0)
			_shake()
		"round":
			play("round", -5.0)
			_start_fever()
		"fever_end":
			_fever.stop()
			_say("Heaven Time: for a few spins the odds are kinder and the wings are open. Dial back down to the middle.", 8.0)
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
	box.add_theme_stylebox_override("panel", panel(tone))
	_stage.add_child(box)
	box.add_child(UiStyle.grunge_overlay())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	box.add_child(column)

	var heading := HBoxContainer.new()
	var title := kanji(board.model["kanji"], 38, tone.lerp(Color.WHITE, 0.35))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(kanji("%d番" % machine.number, 24, TengokuKit.GOLD))
	column.add_child(heading)
	var under := HBoxContainer.new()
	var english := MenuStyle.label((board.model["name"] as String).to_upper(), 14, PAPER, 700, 3)
	english.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	under.add_child(english)
	under.add_child(MenuStyle.label(board.model["tag"], 12, tone.lerp(Color.WHITE, 0.3), 800, 3))
	column.add_child(under)
	var about := MenuStyle.label("%s  1 in %d." % [board.model["about"], int(board.model["odds"])], 12, PAPER_DIM, 500)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(about)

	var fortune := HBoxContainer.new()
	fortune.add_theme_constant_override("separation", 8)
	var spins := counter("SPINS SINCE", Color(0.4, 1.0, 0.55))
	var wins := counter("JACKPOTS", Color(1.0, 0.35, 0.3))
	fortune.add_child(spins[0])
	fortune.add_child(wins[0])
	_spins = spins[1]
	_wins = wins[1]
	column.add_child(fortune)
	var balls := counter("BALLS", TengokuKit.GOLD, 46)
	_balls = balls[1]
	column.add_child(balls[0])
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 8)
	purse.add_child(KinChit.new(22.0))
	_kin = MenuStyle.label("0", 16, TengokuKit.GOLD, 700)
	_kin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	purse.add_child(_kin)
	_dial = MenuStyle.label("", 16, PAPER, 700, 1)
	purse.add_child(_dial)
	column.add_child(purse)

	_message = MenuStyle.label("", 14, PAPER, 600)
	_message.add_theme_font_override("font", _mixed_font())
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(_message)

	_buy = button("BUY %d BALLS FOR %d KIN  [B]" % [Tengoku.TRAY_BALLS, Tengoku.TRAY_KIN], TengokuKit.GOLD, _buy_tray)
	column.add_child(_buy)
	_wedge = button("", tone, _toggle_wedge)
	column.add_child(_wedge)
	column.add_child(button("GET UP  [ESC]", Color(0.7, 0.6, 0.55), close))
	var keys := MenuStyle.label("SPACE or MOUSE  shoot     A / D or WHEEL  dial", 11, PAPER_DIM, 500)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	_kin.text = "%d Kin" % kin
	_dial.text = "DIAL  %d" % roundi(power * 100.0)
	_buy.disabled = kin < Tengoku.TRAY_KIN
	_wedge.text = "TAKE THE KIN OUT OF THE DIAL  [C]" if wedged else "WEDGE THE DIAL WITH A KIN  [C]"

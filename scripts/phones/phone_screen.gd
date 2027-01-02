class_name PhoneScreen
extends MachineScreen
## Using the pay phone: the phone itself on the left, to dial on, and the
## line on the right. Dial a number, or pick one out of the directory; it
## takes its Kin, and you watch the call climb the block till somebody picks
## up. Home (HomeCall) comes with a picture of the two of them (HomePicture)
## and things to say back; everybody else (PhoneBook) is a recording.
##
## Controls: number keys or the mouse on the keypad; up and down over the
## directory and what you can say; E, Enter or a click to pick, or to hurry
## them along; left and right, or the mouse, to tune when the line goes. Esc
## hangs up (twice, if somebody's talking), and then leaves. There's no way
## to fail a call, and somebody without the Kin has it put on their wages.

enum State { IDLE, DIALLING, RINGING, TALK, RECORDING, OVER }

const CANVAS := Vector2(1280.0, 720.0)
const PHONE := Rect2(48.0, 104.0, 330.0, 560.0)
const LINE := Rect2(408.0, 104.0, 824.0, 560.0)
const PICTURE := Rect2(408.0, 104.0, 500.0, 312.0)
const SIDE := Rect2(922.0, 104.0, 310.0, 312.0)
const TALK := Rect2(408.0, 428.0, 824.0, 236.0)
const KEY := Vector2(76.0, 50.0)
const KEYS_AT := Vector2(89.0, 288.0)
const GAP := 8.0
const ROW := 62.0
const STOREYS := 16
## How close the dial has to be to hear anything.
const REACH := 0.075
const HEARD := "THIS LINE IS HEARD.  SPEAK WELL OF THE HOUSE.  CALLS ARE TAKEN OUT OF WAGES.  GRIEF IS LIMITED TO THREE MINUTES.  "

var state := State.IDLE
## The dial, 0 to 1, and where they are on it.
var tune := 0.5
var station := 0.5

var _digits := ""
var _row := 0
var _entry := {}
var _wait := 0.0
var _since := 0.0
var _free := false
var _picture: HomePicture
var _node := {}
var _says: Array = []
var _text := ""
var _lines: Array[String] = []
var _shown := 0.0
var _plan: Array[Dictionary] = []
var _pause := 0.0
var _speaker := ""
var _offered: Array[Dictionary] = []
var _choice := 0
var _tuning := false
var _clarity := 1.0
var _log: Array[Array] = []
var _levels: PackedFloat32Array = []
var _level := 0.0
var _sampled := 0.0
var _time := 0.0
var _sure := 0.0
var _over := ""
var _pressed := {}
var _windows: PackedByteArray = []
var _voice: AudioStreamPlayer
var _loop: AudioStreamPlayer
var _hiss: AudioStreamPlayer
var _phone_sign: Font
var _phone_led: Font


## `answering` when it's they who rang.
static func open_for(by: Node, answering := false) -> PhoneScreen:
	if by.get_tree().get_first_node_in_group(GROUP) != null:
		return null
	var screen := PhoneScreen.new()
	screen.name = "PhoneScreen"
	by.get_tree().current_scene.add_child(screen)
	screen._open(by)
	if answering:
		screen._free = true
		screen._digits = PhoneBook.HOME
		screen._entry = PhoneBook.find(PhoneBook.HOME)
		screen._ring(0.7)
	return screen


func _open(by: Node) -> void:
	_phone_sign = load(PhoneKit.SIGN_FONT)
	_phone_led = load(PhoneKit.LED_FONT)
	_levels.resize(64)
	var rng := RandomNumberGenerator.new()
	rng.seed = 15
	for k in STOREYS * 14:
		_windows.append(int(rng.randf() < 0.42))
	super._open(by)
	_glass.set_shader_parameter("phosphor", PhoneKit.INK)
	_glass.set_shader_parameter("lamp", PhoneKit.RED)
	_voice = _speaker_on(PhoneSounds.bus(), 0.0)
	_loop = _speaker_on(PhoneSounds.bus(), -6.0)
	_hiss = _speaker_on(PhoneSounds.bus(), -24.0)
	_hiss.stream = PhoneSounds.hiss()
	_hiss.play()
	_play(PhoneSounds.lift(), -4.0)
	_hum(PhoneSounds.tone())
	for who: String in HomeCall.VOICES:
		DialogueVoice.warm_up(HomeCall.VOICES[who])


func _speaker_on(bus: StringName, db: float) -> AudioStreamPlayer:
	var speaker := AudioStreamPlayer.new()
	speaker.bus = bus
	speaker.volume_db = db
	add_child(speaker)
	return speaker


func _play(stream: AudioStream, db := -8.0) -> void:
	var speaker := _speaker_on(&"SFX", db)
	speaker.stream = stream
	speaker.finished.connect(speaker.queue_free)
	speaker.play()


## What's in your ear while nobody's talking, or nothing.
func _hum(stream: AudioStream) -> void:
	_loop.stop()
	if stream:
		_loop.stream = stream
		_loop.play()


# --- Dialling -------------------------------------------------------------------------

func _press(key: String) -> void:
	_pressed[key] = 1.0
	_play(PhoneSounds.key(key), -14.0)
	if state == State.OVER:
		_idle()
	if state != State.IDLE:
		return
	if key == "*" or key == "#":
		_digits = ""
		_hum(PhoneSounds.tone())
		return
	_hum(null)
	_digits += key
	for k in PhoneBook.NUMBERS.size():
		if PhoneBook.NUMBERS[k]["number"] == _digits:
			_row = k
	if _digits.length() >= 4:
		_connect()


## Rings a number out of the directory, a digit at a time.
func _dial(number: String) -> void:
	_digits = ""
	_hum(null)
	state = State.DIALLING
	_entry = PhoneBook.find(number)
	_since = 0.0


func _connect() -> void:
	_entry = PhoneBook.find(_digits)
	_free = _entry.get("free", false)
	if not _free and player.inventory.count("imperial_kin") >= PhoneBook.COST:
		player.inventory.remove("imperial_kin", PhoneBook.COST)
		_play(PhoneSounds.coin(), -7.0)
	_ring(3.9 if _is_home() else 2.9)


func _ring(time: float) -> void:
	state = State.RINGING
	_wait = time
	_since = 0.0
	if time > 1.0:
		_hum(PhoneSounds.ringing())
	else:
		_hum(null)


func _is_home() -> bool:
	return _entry.get("number", "") == PhoneBook.HOME


func _idle() -> void:
	state = State.IDLE
	_digits = ""
	_entry = {}
	_log.clear()
	_hum(PhoneSounds.tone())


func _picked_up() -> void:
	_hum(null)
	_play(PhoneSounds.lift(), -10.0)
	_time = 0.0
	_log.clear()
	jolt(0.4)
	if _is_home():
		state = State.TALK
		_picture = HomePicture.new()
		_picture.size = PICTURE.size
		add_child(_picture)
		# Under the lettering, over the glass.
		move_child(_picture, face.get_index())
		_go(HomeCall.opening(get_tree()))
	else:
		state = State.RECORDING
		_says = PhoneBook.says(_entry).duplicate()
		_next_recorded()


func _next_recorded() -> void:
	if _says.is_empty():
		_end("THEY HUNG UP")
		return
	_speaker = _entry["name"]
	_say(_says.pop_front(), _entry["voice"])


# --- Talking ---------------------------------------------------------------------------

func _go(id: String) -> void:
	if id == "":
		_end("CALL ENDED")
		return
	_node = HomeCall.NODES[id]
	for flag: String in _node.get("set", []):
		DialogueState.set_flag(flag)
	_speaker = _node["who"]
	_offered = HomeCall.choices(_node)
	_choice = 0
	_tuning = _node.get("lost", false)
	if _tuning:
		station = 0.22 if tune > 0.5 else 0.78
		_play(PhoneSounds.cut(), -6.0)
		jolt(0.8)
		_picture.jolt = 1.0
	_picture.look(_speaker, _node.get("mood", "calm"))
	var words: Variant = _node["text"]
	_say(words if words is String else (words as Array).pick_random(), HomeCall.VOICES[_speaker])


func _say(said: String, voice: Dictionary) -> void:
	_text = said
	_lines = _wrap(said, _plain, 20, TALK.size.x - 48.0)
	_shown = 0.0
	_pause = 0.3
	_plan = DialogueVoice.plan(said, voice)


func _voice_now() -> Dictionary:
	return HomeCall.VOICES[_speaker] if state == State.TALK else _entry["voice"]


func _is_said() -> bool:
	return _shown >= _text.length()


func _said_it() -> void:
	_log.append([HomeCall.NAMES.get(_speaker, _speaker), _text])
	_pause = 1.5
	if _tuning:
		_tuning = false
		click("relay_1", -12.0, 1.3)


func _on_from_here() -> void:
	if state == State.RECORDING:
		_next_recorded()
	elif _offered.is_empty():
		_go(HomeCall.after(_node))


func _answer(k: int) -> void:
	if k < 0 or k >= _offered.size():
		return
	var choice := _offered[k]
	for flag: String in choice.get("set", []):
		DialogueState.set_flag(flag)
	_log.append(["YOU", choice["text"]])
	_offered = []
	click("relay_1", -14.0, 1.5)
	_go(choice["next"])


func _end(why: String) -> void:
	_over = why
	state = State.OVER
	_since = 0.0
	_sure = 0.0
	_tuning = false
	_offered = []
	_voice.stop()
	_play(PhoneSounds.cut(), -5.0)
	_hum(PhoneSounds.engaged())
	jolt(0.5)
	if _picture:
		_picture.queue_free()
		_picture = null


func shut() -> void:
	if not closing:
		_play(PhoneSounds.hang_up(), -5.0)
		for speaker: AudioStreamPlayer in [_voice, _loop, _hiss]:
			speaker.stop()
		if _picture:
			_picture.queue_free()
			_picture = null
	super.shut()


# --- Every frame -----------------------------------------------------------------------

func _tick(delta: float) -> void:
	_since += delta
	_sure = maxf(_sure - delta, 0.0)
	_glass.set_shader_parameter("heart", face.size * Vector2(0.62, 0.46))
	for key: String in _pressed:
		_pressed[key] = maxf(float(_pressed[key]) - delta * 5.0, 0.0)
	_level = maxf(_level - delta * 5.0, 0.0)
	_sampled += delta
	while _sampled > 0.033:
		_sampled -= 0.033
		_levels.remove_at(0)
		_levels.append(_level * randf_range(0.55, 1.0) + randf() * (0.07 + 0.75 * (1.0 - _clarity)))
	match state:
		State.DIALLING:
			var due := mini(int((_since - 0.15) / 0.17), 4)
			if _digits.length() < due:
				var key: String = (_entry["number"] as String)[_digits.length()]
				_digits += key
				_pressed[key] = 1.0
				_play(PhoneSounds.key(key), -14.0)
			elif _since > 1.25:
				_connect()
		State.RINGING:
			if _since > _wait:
				_picked_up()
		State.TALK, State.RECORDING:
			_time += delta
			_listen(delta)
	if _picture and is_instance_valid(_picture):
		_picture.position = _off() + PICTURE.position
		_picture.lost = lerpf(_picture.lost, 1.0 - _clarity, 1.0 - exp(-7.0 * delta))
		_picture.modulate.a = face.modulate.a
	_hiss.volume_db = linear_to_db(0.05 + 0.5 * (1.0 - _clarity))


## Says what's being said, as fast as it's said, or as well as it's heard.
func _listen(delta: float) -> void:
	if _tuning:
		var turn := Input.get_axis("move_left", "move_right") + Input.get_axis("ui_left", "ui_right")
		tune = clampf(tune + clampf(turn, -1.0, 1.0) * delta * 0.36, 0.0, 1.0)
		var off := absf(tune - station) / REACH
		_clarity = exp(-off * off)
	else:
		_clarity = lerpf(_clarity, 1.0, 1.0 - exp(-6.0 * delta))
	if _is_said():
		_pause -= delta
		if _pause <= 0.0 and _offered.is_empty():
			_on_from_here()
		return
	_pause -= delta
	if _pause > 0.0 or (_tuning and _clarity < 0.45):
		return
	var voice := _voice_now()
	var before := int(_shown)
	_shown = minf(_shown + DialogueVoice.chars_per_second(voice) * delta, _text.length())
	while not _plan.is_empty() and int(_plan[0]["at"]) < int(_shown):
		var syllable: Dictionary = _plan.pop_front()
		var said := DialogueVoice.speak(_voice, voice, syllable["id"], syllable["pitch"], syllable["db"])
		_level = 1.0
		if _picture:
			_picture.speak(said, syllable["pitch"], syllable["db"])
	for k in range(before, mini(int(_shown), _text.length() - 1)):
		if _text[k] in ".!?" and _text[k + 1] == " ":
			_pause = 0.32
		elif _text[k] in ",;:" and _text[k + 1] == " ":
			_pause = 0.13
	if _is_said():
		_said_it()


# --- Being told what to do --------------------------------------------------------------

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and not closing:
		var digit := -1
		if key.keycode >= KEY_0 and key.keycode <= KEY_9:
			digit = key.keycode - KEY_0
		elif key.keycode >= KEY_KP_0 and key.keycode <= KEY_KP_9:
			digit = key.keycode - KEY_KP_0
		if digit != -1:
			get_viewport().set_input_as_handled()
			if state == State.TALK and not _offered.is_empty() and _is_said():
				_answer(digit - 1)
			else:
				_press(str(digit))
			return
		if key.keycode == KEY_BACKSPACE and state == State.IDLE:
			get_viewport().set_input_as_handled()
			_press("*")
			return
	super._input(event)


func _act(what: String) -> void:
	if what == "no":
		_step_back()
		return
	match state:
		State.IDLE:
			if what in ["up", "down"]:
				_row = posmod(_row + (1 if what == "down" else -1), PhoneBook.NUMBERS.size())
				click("relay_1", -18.0, 1.4)
			elif what == "yes":
				_dial(PhoneBook.NUMBERS[_row]["number"])
		State.TALK, State.RECORDING:
			if what == "yes":
				if not _is_said():
					_hurry()
				elif not _offered.is_empty():
					_answer(_choice)
				else:
					_on_from_here()
			elif _is_said() and not _offered.is_empty():
				var step := {"up": -1, "down": 1, "left": -1, "right": 1}
				if _offered.size() > 3:
					step["up"] = -2
					step["down"] = 2
				var to: int = _choice + step[what]
				if to >= 0 and to < _offered.size():
					_choice = to
					click("relay_1", -18.0, 1.4)
		State.OVER:
			if what == "yes":
				_idle()


## Hangs up, if somebody's there; then leaves.
func _step_back() -> void:
	match state:
		State.IDLE:
			shut()
		State.OVER:
			_idle()
		State.TALK, State.RECORDING:
			if _sure > 0.0 or state == State.RECORDING:
				_end("YOU HUNG UP")
			else:
				_sure = 2.5
				click("relay_2", -12.0)
		_:
			_idle()


## All of it at once; but not what you're having to listen for.
func _hurry() -> void:
	if _tuning:
		return
	_shown = _text.length()
	_plan.clear()
	_said_it()


func _on_face_input(event: InputEvent) -> void:
	if closing:
		return
	if event is InputEventMouseMotion:
		var at: Vector2 = event.position - _off()
		if state == State.IDLE:
			for k in PhoneBook.NUMBERS.size():
				if _row_rect(k).has_point(at):
					_row = k
		elif state == State.TALK:
			for k in _offered.size():
				if _is_said() and _choice_rect(k).has_point(at):
					_choice = k
			if _tuning and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_tune_to(at)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_clicked(event.position - _off())


func _clicked(at: Vector2) -> void:
	for k in 12:
		if _key_rect(k).has_point(at):
			_press(PhoneSounds.KEYS[k])
			return
	if _hook_rect().has_point(at):
		if state == State.TALK:
			_sure = 1.0
		_step_back()
		return
	match state:
		State.IDLE:
			for k in PhoneBook.NUMBERS.size():
				if _row_rect(k).has_point(at):
					_row = k
					_dial(PhoneBook.NUMBERS[k]["number"])
		State.TALK, State.RECORDING:
			if _tuning:
				_tune_to(at)
			elif _is_said() and not _offered.is_empty():
				for k in _offered.size():
					if _choice_rect(k).has_point(at):
						_answer(k)
						return
			elif TALK.has_point(at):
				_act("yes")
		State.OVER:
			if LINE.has_point(at):
				_idle()


func _tune_to(at: Vector2) -> void:
	var band := _band()
	if band.grow(14.0).has_point(at):
		tune = clampf((at.x - band.position.x) / band.size.x, 0.0, 1.0)


# --- Where things are -------------------------------------------------------------------

## The screen's drawn at one size and stood in the middle of a wider one.
func _off() -> Vector2:
	return ((face.size - CANVAS) / 2.0).max(Vector2.ZERO).round()


func _key_rect(k: int) -> Rect2:
	return Rect2(KEYS_AT + Vector2((k % 3) * (KEY.x + GAP), (k / 3) * (KEY.y + GAP)), KEY)


func _hook_rect() -> Rect2:
	return Rect2(PHONE.position + Vector2(20.0, 438.0), Vector2(PHONE.size.x - 40.0, 102.0))


func _row_rect(k: int) -> Rect2:
	return Rect2(LINE.position + Vector2(0.0, 44.0 + k * ROW), Vector2(430.0, ROW - 8.0))


func _band() -> Rect2:
	return Rect2(TALK.position + Vector2(24.0, 166.0), Vector2(TALK.size.x - 48.0, 34.0))


## What you can say is one under another, or two across once there's a lot.
func _choice_rect(k: int) -> Rect2:
	var wide := TALK.size.x - 40.0
	var tall := 31.0
	if _offered.size() <= 3:
		return Rect2(TALK.position + Vector2(20.0, TALK.size.y - 10.0 - (_offered.size() - k) * tall), Vector2(wide, tall - 4.0))
	var rows := ceili(_offered.size() / 2.0)
	return Rect2(TALK.position + Vector2(20.0 + (k % 2) * wide / 2.0, TALK.size.y - 10.0 - (rows - k / 2) * tall), Vector2(wide / 2.0 - 6.0, tall - 4.0))


func _wrap(said: String, font: Font, size: int, wide: float) -> Array[String]:
	var lines: Array[String] = [""]
	for word in said.split(" "):
		var longer := (lines[-1] + " " + word) if lines[-1] != "" else word
		if font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > wide:
			lines.append(word)
		else:
			lines[-1] = longer
	return lines


# --- Drawing ----------------------------------------------------------------------------

func _paint() -> void:
	face.draw_set_transform(_off())
	_paint_heading()
	_paint_phone()
	match state:
		State.IDLE:
			_paint_directory()
		State.DIALLING, State.RINGING:
			_paint_connecting()
		State.TALK, State.RECORDING:
			_paint_call()
		State.OVER:
			_paint_over()
	face.draw_set_transform(Vector2.ZERO)


func _paint_heading() -> void:
	PhoneKit.sun(face, Vector2(70.0, 57.0), 24.0, PhoneKit.GOLD)
	var wide := words("公衆電話", Vector2(106.0, 72.0), _phone_sign, 36, PhoneKit.GOLD, 0.8)
	words("CIVIC LINE", Vector2(124.0 + wide, 57.0), _bold, 20, PhoneKit.PALE)
	words("WESLAND LANDING  //  TELEPHONE 3 OF 4  //  TELEPHONES WORKING: 1", Vector2(124.0 + wide, 74.0), _small, 10, PhoneKit.DIM)
	face.draw_line(Vector2(48.0, 90.0), Vector2(1232.0, 90.0), Color(PhoneKit.GOLD, 0.35), 1.0)
	# What the House has to say about it goes past along the bottom.
	var run := _small.get_string_size(HEARD, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var x := 1232.0 - 470.0 - fmod(clock * 34.0, run)
	var keys: Array = [["0-9", "dial"], ["W  S", "choose"], ["E", "ring"], ["ESC", "leave"]]
	match state:
		State.DIALLING, State.RINGING:
			keys = [["ESC", "hang up"]]
		State.TALK:
			keys = [["A  D", "find them"], ["ESC", "hang up"]] if _tuning else [["W  S", "choose"], ["E", "say it"], ["ESC", "hang up"]]
		State.RECORDING:
			keys = [["E", "go on"], ["ESC", "hang up"]]
		State.OVER:
			keys = [["E", "dial again"], ["ESC", "put it down"]]
	var at := 48.0
	for pair: Array in keys:
		var cap := _small.get_string_size(pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		plate(Rect2(at, 680.0, cap + 16.0, 20.0), 5.0, Color(PhoneKit.INK, 0.1), Color(PhoneKit.INK, 0.5), 1.0)
		words(pair[0], Vector2(at + 8.0, 694.0), _small, 11, PhoneKit.INK)
		at += cap + 26.0
		at += words(pair[1], Vector2(at, 694.0), _plain, 12, PhoneKit.DIM) + 22.0
	# Only whole letters, so nothing has to be clipped.
	for k in HEARD.length() * 2:
		var letter := HEARD[k % HEARD.length()]
		if x > 762.0 and x < 1222.0:
			var ends := minf(smoothstep(762.0, 800.0, x), 1.0 - smoothstep(1190.0, 1222.0, x))
			face.draw_string(_small, Vector2(x, 694.0), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(PhoneKit.RED, 0.75 * ends))
		x += _small.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x


func _paint_phone() -> void:
	plate(PHONE, 16.0, Color(0.27, 0.022, 0.026, 0.94), PhoneKit.GOLD, 2.0)
	plate(PHONE.grow(-7.0), 13.0, Color(0, 0, 0, 0), Color(PhoneKit.GOLD, 0.3), 1.0)
	for corner: Vector2 in [Vector2(24, 18), Vector2(306, 18), Vector2(24, 542), Vector2(306, 542)]:
		face.draw_circle(PHONE.position + corner, 3.0, Color(PhoneKit.GOLD, 0.6))
	# The tube: what you've dialled.
	var tube := Rect2(PHONE.position + Vector2(36.0, 30.0), Vector2(PHONE.size.x - 72.0, 88.0))
	face.draw_rect(tube, PhoneKit.BACK)
	face.draw_rect(tube, Color(PhoneKit.INK, 0.5), false, 1.5)
	for k in 4:
		var digit := _digits[k] if k < _digits.length() else "-"
		words_mid(digit, tube.position + Vector2(48.0 + k * 54.0, 54.0), _phone_led, 50, PhoneKit.INK if k < _digits.length() else Color(PhoneKit.INK, 0.2), 1.0 if k < _digits.length() else 0.0)
	var status := "NUMBER, PLEASE"
	match state:
		State.DIALLING, State.RINGING:
			status = "THEY ARE RINGING YOU" if _wait < 1.0 and state == State.RINGING else "RINGING" + ".".repeat(int(clock * 3.0) % 4)
		State.TALK, State.RECORDING:
			status = "CONNECTED  %d:%02d" % [int(_time) / 60, int(_time) % 60]
			if _tuning:
				status = "LINE LOST"
		State.OVER:
			status = _over
	words_mid(status, tube.position + Vector2(tube.size.x / 2.0, 77.0), _small, 11, PhoneKit.RED if state == State.OVER or _tuning else PhoneKit.INK)
	# The slot, and what you've got to put in it.
	var slot := PHONE.position + Vector2(36.0, 132.0)
	var kin: int = player.inventory.count("imperial_kin")
	face.draw_rect(Rect2(slot, Vector2(34.0, 36.0)), Color(PhoneKit.GOLD, 0.85))
	face.draw_rect(Rect2(slot + Vector2(15.0, 6.0), Vector2(4.0, 24.0)), Color.BLACK)
	words("%d KIN A CALL" % PhoneBook.COST, slot + Vector2(46.0, 14.0), _small, 11, PhoneKit.GOLD)
	words("You have %d." % kin if kin >= PhoneBook.COST else "Goes on your wages.", slot + Vector2(46.0, 32.0), _plain, 13, PhoneKit.PALE)
	for k in 12:
		var key := PhoneSounds.KEYS[k]
		var down: float = _pressed.get(key, 0.0)
		var rect := _key_rect(k)
		rect.position.y += down * 3.0
		face.draw_rect(Rect2(_key_rect(k).position + Vector2(0.0, 4.0), KEY), Color(0.05, 0.005, 0.008))
		face.draw_rect(rect, Color(0.63, 0.58, 0.48).lerp(PhoneKit.INK, down * 0.8))
		face.draw_rect(Rect2(rect.position, Vector2(KEY.x, 3.0)), Color(1, 1, 1, 0.25))
		words_mid(key, rect.get_center() + Vector2(0.0, 12.0 if key != "*" else 17.0), _bold, 28, Color(0.12, 0.05, 0.04))
	# The receiver: on its hook, or off it while there's a call.
	var hook := _hook_rect()
	var off := state in [State.TALK, State.RECORDING, State.RINGING, State.DIALLING]
	var hover := hook.has_point(face.get_local_mouse_position() - _off())
	plate(hook, 10.0, Color(0.09, 0.008, 0.012, 0.95), Color(PhoneKit.GOLD, 0.8 if hover else 0.35), 1.0)
	var mid := hook.position + Vector2(hook.size.x / 2.0, 36.0 + (sin(clock * 2.0) * 1.5 if off else 0.0))
	var black := Color(0.025, 0.02, 0.025)
	for pass_k in 2:
		var tone := Color(PhoneKit.GOLD, 0.5) if pass_k == 0 else black
		var more := 1.5 if pass_k == 0 else 0.0
		face.draw_arc(mid + Vector2(0.0, 62.0), 88.0, -PI / 2.0 - 0.85, -PI / 2.0 + 0.85, 26, tone, 20.0 + more * 2.0, true)
		for side: float in [-1.0, 1.0]:
			face.draw_circle(mid + Vector2(side * 70.0, 8.0), 22.0 + more, tone)
	words_mid("SURE?  PRESS AGAIN" if _sure > 0.0 else ("HANG UP" if off else "PUT IT DOWN"), hook.position + Vector2(hook.size.x / 2.0, 90.0), _small, 11, PhoneKit.RED if _sure > 0.0 else (PhoneKit.GOLD if hover else PhoneKit.DIM))


func _paint_directory() -> void:
	words("NUMBERS YOU KNOW", LINE.position + Vector2(0.0, 24.0), _small, 12, PhoneKit.DIM)
	for k in PhoneBook.NUMBERS.size():
		var entry := PhoneBook.NUMBERS[k]
		var rect := _row_rect(k)
		var on := k == _row
		var mine: bool = entry.get("mine", false)
		var ink := PhoneKit.GOLD if mine else PhoneKit.INK
		plate(rect, 8.0, Color(ink, 0.16 if on else 0.045), Color(ink, 0.9 if on else 0.22), 2.0 if on else 1.0)
		words(entry["number"], rect.position + Vector2(16.0, 36.0), _phone_led, 30, ink, 1.0 if on else 0.3)
		words(entry["name"], rect.position + Vector2(112.0, 24.0), _bold, 17, PhoneKit.PALE if on else Color(PhoneKit.PALE, 0.75))
		words(entry["note"], rect.position + Vector2(112.0, 42.0), _plain, 13, PhoneKit.DIM)
		if entry.get("free", false):
			words_right("FREE", rect.position + Vector2(rect.size.x - 14.0, 23.0), _small, 10, PhoneKit.DIM)
	passage("Or dial any number you like. Somebody in the block might still be in.", LINE.position + Vector2(0.0, 426.0), 430.0, 13, PhoneKit.DIM)
	# What they want, next to it.
	var card := Rect2(LINE.position + Vector2(458.0, 44.0), Vector2(LINE.size.x - 458.0, 362.0))
	plate(card, 14.0, Color(0.012, 0.045, 0.042, 0.92), Color(PhoneKit.INK, 0.45))
	var x := card.position.x + 24.0
	var wide := card.size.x - 48.0
	words("MUM & DAD", Vector2(x, card.position.y + 44.0), _bold, 26, PhoneKit.GOLD, 0.6)
	words("HAPPY HEIGHTS, FLOOR 15", Vector2(x, card.position.y + 64.0), _small, 11, PhoneKit.DIM)
	face.draw_line(Vector2(x, card.position.y + 80.0), Vector2(x + wide, card.position.y + 80.0), Color(PhoneKit.INK, 0.3), 1.0)
	if DialogueState.has_flag(HomeCall.CALLED):
		words("LAST THEY SAID", Vector2(x, card.position.y + 112.0), _small, 11, PhoneKit.INK)
		var said := passage("\"There's something up here we have to show you.\"", Vector2(x, card.position.y + 126.0), wide, 21, PhoneKit.PALE)
		said += passage("You told them you'd come." if DialogueState.has_flag("home_promised") else "You told them you'd try.", Vector2(x, card.position.y + 142.0 + said), wide, 15, PhoneKit.DIM) + 24.0
		if HomeCall.wants_you():
			words("THEY'VE BEEN RINGING", Vector2(x, card.position.y + 160.0 + said), _small, 12, PhoneKit.RED)
	else:
		words("11", Vector2(x, card.position.y + 168.0), _phone_led, 88, PhoneKit.RED, 1.0)
		words("MISSED", Vector2(x + 104.0, card.position.y + 132.0), _bold, 22, PhoneKit.PALE)
		words("CALLS", Vector2(x + 104.0, card.position.y + 160.0), _bold, 22, PhoneKit.PALE)
		var cut := DialogueState.has_flag(HomeCall.CUT_OFF)
		passage("You got through, and then it went dead. They'll think the worst." if cut else "Your handset died on the line at Foundry Nine, with all of them on it. The last one said: come home, we need you.", Vector2(x, card.position.y + 190.0), wide, 15, PhoneKit.PALE)
	_wave(Rect2(x, card.end.y - 52.0, wide, 30.0), Color(PhoneKit.INK, 0.6))
	# A number the last caller left.
	passage("Scratched into the enamel: IF A WOMAN ANSWERS ON 1111, HANG UP.", LINE.position + Vector2(458.0, 426.0), 366.0, 13, PhoneKit.DIM)


## The call going up through the block to whoever it's for.
func _paint_connecting() -> void:
	var tower := Rect2(LINE.position + Vector2(40.0, 24.0), Vector2(290.0, 480.0))
	var tall := tower.size.y / STOREYS
	var floor_to: int = _entry.get("floor", -1)
	var ring := state == State.RINGING
	var went := clampf(_since / maxf(minf(_wait - 0.6, 2.4), 0.2), 0.0, 1.0) if ring else 0.0
	var at := 1.0 + went * (floor_to - 1.0) if floor_to >= 0 else 1.0 - went
	for k in STOREYS:
		var y := tower.end.y - (k + 1) * tall
		var near := clampf(1.0 - absf(k - at) / 1.6, 0.0, 1.0)
		var there := k == floor_to
		face.draw_rect(Rect2(tower.position.x, y + 1.0, tower.size.x, tall - 2.0), Color(PhoneKit.GOLD if there else PhoneKit.INK, 0.05 + near * 0.16 + (0.1 if there else 0.0)))
		for w in 14:
			if w in [6, 7]:
				continue
			var lit := _windows[k * 14 + w] == 1
			face.draw_rect(Rect2(tower.position.x + 10.0 + w * 19.6, y + 9.0, 11.0, 12.0), Color(PhoneKit.GOLD if there else PhoneKit.INK, (0.28 if lit else 0.06) + near * 0.4))
		words_right("G" if k == 0 else str(k), Vector2(tower.position.x - 10.0, y + 20.0), _small, 11, PhoneKit.GOLD if there else Color(PhoneKit.DIM, 0.5 + near))
	var shaft := tower.position.x + tower.size.x / 2.0
	var from := tower.end.y - 1.5 * tall
	var to := tower.end.y - (at + 0.5) * tall
	face.draw_line(Vector2(shaft, from), Vector2(shaft, to), Color(PhoneKit.RED, 0.9), 3.0)
	for k in 5:
		face.draw_circle(Vector2(shaft, lerpf(from, to, fmod(clock * 0.9 + k * 0.2, 1.0))), 3.5, PhoneKit.PALE)
	face.draw_circle(Vector2(shaft, from), 6.0, PhoneKit.RED)
	words("YOU", Vector2(tower.end.x + 14.0, from + 5.0), _small, 12, PhoneKit.RED)
	if went >= 1.0 and floor_to >= 0:
		for k in 3:
			var out := fmod(clock * 1.2 + k / 3.0, 1.0)
			face.draw_arc(Vector2(shaft, to), 8.0 + out * 60.0, 0.0, TAU, 40, Color(PhoneKit.GOLD, 1.0 - out), 2.0, true)
	var x := tower.end.x + 84.0
	words("RINGING" if ring else "DIALLING", Vector2(x, LINE.position.y + 70.0), _small, 13, PhoneKit.DIM)
	words(_entry["name"], Vector2(x, LINE.position.y + 116.0), _bold, 34, PhoneKit.GOLD if _is_home() else PhoneKit.PALE, 0.8)
	words(_entry["number"], Vector2(x, LINE.position.y + 166.0), _phone_led, 44, PhoneKit.INK, 1.0)
	passage(_entry["note"] if _entry["note"] != "" else "You don't know whose this is.", Vector2(x, LINE.position.y + 184.0), 340.0, 15, PhoneKit.DIM)
	if _is_home():
		passage("Pick up. Pick up.", Vector2(x, LINE.position.y + 250.0), 340.0, 22, Color(PhoneKit.PALE, smoothstep(0.6, 1.8, _since)))
	_wave(Rect2(x, LINE.position.y + 420.0, 340.0, 46.0), PhoneKit.INK)


func _paint_call() -> void:
	# Over the picture there's only its frame.
	if state == State.RECORDING:
		face.draw_rect(PICTURE, Color(PhoneKit.BACK, 0.9))
		PhoneKit.sun(face, PICTURE.get_center() + Vector2(0.0, -26.0), 84.0 + _level * 5.0, Color(PhoneKit.GOLD, 0.35 + _level * 0.35))
		words_mid("RECORDED FOR YOUR CONVENIENCE", PICTURE.position + Vector2(PICTURE.size.x / 2.0, PICTURE.size.y - 64.0), _small, 11, PhoneKit.DIM)
		_wave(Rect2(PICTURE.position + Vector2(50.0, PICTURE.size.y - 50.0), Vector2(PICTURE.size.x - 100.0, 34.0)), PhoneKit.GOLD)
	face.draw_rect(PICTURE, Color(PhoneKit.INK, 0.45), false, 1.5)
	brackets(PICTURE.grow(4.0), 22.0, PhoneKit.GOLD)
	if state == State.TALK:
		face.draw_circle(PICTURE.position + Vector2(20.0, 22.0), 5.0, Color(PhoneKit.RED, 0.5 + 0.5 * sin(clock * 5.0)))
		words("HEARD BY THE HOUSE", PICTURE.position + Vector2(32.0, 26.0), _small, 10, PhoneKit.PALE)
		words_right("FLOOR 15", PICTURE.position + Vector2(PICTURE.size.x - 16.0, 26.0), _small, 10, PhoneKit.PALE)
		if _tuning and _clarity < 0.45:
			words_mid("FIND THEM", PICTURE.get_center() + Vector2(0.0, 8.0), _bold, 30, Color(PhoneKit.PALE, 0.6 + 0.4 * sin(clock * 6.0)), 1.0)
	_paint_log()
	plate(TALK, 12.0, Color(0.01, 0.035, 0.033, 0.93), Color(PhoneKit.INK, 0.4))
	words(HomeCall.NAMES.get(_speaker, _speaker), TALK.position + Vector2(24.0, 30.0), _bold, 17, PhoneKit.GOLD, 0.5)
	_paint_words(TALK.position + Vector2(24.0, 60.0))
	if _tuning:
		_paint_dial()
	elif _is_said():
		for k in _offered.size():
			_paint_choice(k)
		if _offered.is_empty():
			words_right("E", TALK.end - Vector2(20.0, 16.0), _small, 12, Color(PhoneKit.INK, 0.5 + 0.5 * sin(clock * 5.0)))


## What's been said so far; and on a bad line, what might have been.
func _paint_words(at: Vector2) -> void:
	var before := 0
	for line in _lines:
		var heard := clampi(int(_shown) - before, 0, line.length())
		var wide := words(line.substr(0, heard), at, _plain, 20, PhoneKit.PALE)
		if _tuning and heard < line.length():
			var noise := ""
			for k in range(heard, line.length()):
				noise += line[k] if line[k] == " " else "#/=+%:-~"[absi(hash(k * 31 + int(clock * 14.0))) % 8]
			words(noise, at + Vector2(wide, 0.0), _plain, 20, Color(PhoneKit.INK, 0.2))
		before += line.length() + 1
		at.y += 27.0


func _paint_choice(k: int) -> void:
	var rect := _choice_rect(k)
	var on := k == _choice
	plate(rect, 6.0, Color(PhoneKit.GOLD, 0.17 if on else 0.04), Color(PhoneKit.GOLD, 0.9 if on else 0.2), 1.5 if on else 1.0)
	words(str(k + 1), rect.position + Vector2(11.0, 19.0), _small, 12, PhoneKit.GOLD)
	var said: String = _offered[k]["text"]
	var size := 16
	while size > 11 and _plain.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > rect.size.x - 42.0:
		size -= 1
	words(said, rect.position + Vector2(31.0, 19.0), _plain, size, PhoneKit.PALE if on else Color(PhoneKit.PALE, 0.72))


func _paint_dial() -> void:
	var band := _band()
	words("THE LINE'S GONE. TURN THE DIAL TILL YOU CAN HEAR THEM." if _clarity < 0.45 else "THERE. HOLD IT THERE.", band.position + Vector2(0.0, -10.0), _small, 11, PhoneKit.RED if _clarity < 0.45 else PhoneKit.INK)
	face.draw_rect(band, PhoneKit.BACK)
	face.draw_rect(band, Color(PhoneKit.INK, 0.4), false, 1.0)
	# It's louder where they are, so there's something to steer by.
	for k in 97:
		var x := k / 96.0
		var near := exp(-pow((x - station) / 0.13, 2.0))
		var high := 4.0 + near * 20.0 * absf(sin(clock * 9.0 + k * 1.7)) + 4.0 * absf(sin(clock * 5.0 + k * 0.9))
		face.draw_line(Vector2(band.position.x + x * band.size.x, band.end.y - 2.0), Vector2(band.position.x + x * band.size.x, band.end.y - 2.0 - high), Color(PhoneKit.INK, 0.25 + near * 0.6), 2.0)
	var needle := band.position.x + tune * band.size.x
	face.draw_rect(Rect2(needle - 1.5, band.position.y - 5.0, 3.0, band.size.y + 10.0), PhoneKit.RED)
	face.draw_colored_polygon(PackedVector2Array([Vector2(needle - 8.0, band.end.y + 14.0), Vector2(needle + 8.0, band.end.y + 14.0), Vector2(needle, band.end.y + 4.0)]), PhoneKit.RED)


## Everything said on the call, newest at the bottom, and how the line is.
func _paint_log() -> void:
	plate(SIDE, 12.0, Color(0.01, 0.035, 0.033, 0.88), Color(PhoneKit.INK, 0.3), 1.0)
	words("LINE", SIDE.position + Vector2(18.0, 26.0), _small, 11, PhoneKit.DIM)
	for k in 8:
		var on := k < roundi(_clarity * 7.0 + (1.0 if sin(clock * 1.3) > -0.4 else 0.0))
		face.draw_rect(Rect2(SIDE.position + Vector2(74.0 + k * 9.0, 28.0 - 4.0 - k * 1.6), Vector2(6.0, 4.0 + k * 1.6)), Color(PhoneKit.INK if _clarity > 0.45 else PhoneKit.RED, 0.9 if on else 0.15))
	words_right("%d:%02d" % [int(_time) / 60, int(_time) % 60], SIDE.position + Vector2(SIDE.size.x - 18.0, 28.0), _phone_led, 18, PhoneKit.INK)
	_wave(Rect2(SIDE.position + Vector2(18.0, 42.0), Vector2(SIDE.size.x - 36.0, 34.0)), PhoneKit.INK if _clarity > 0.45 else PhoneKit.RED)
	face.draw_line(SIDE.position + Vector2(18.0, 86.0), SIDE.position + Vector2(SIDE.size.x - 18.0, 86.0), Color(PhoneKit.INK, 0.25), 1.0)
	var wide := SIDE.size.x - 36.0
	var y := SIDE.size.y - 14.0
	for k in range(_log.size() - 1, -1, -1):
		var said: Array = _log[k]
		var high := _plain.get_multiline_string_size(said[1], HORIZONTAL_ALIGNMENT_LEFT, wide, 12).y
		y -= high + 18.0
		if y < 90.0:
			break
		var faint := clampf((y - 60.0) / 120.0, 0.25, 1.0)
		words(said[0], SIDE.position + Vector2(18.0, y + 10.0), _small, 9, Color(PhoneKit.RED if said[0] == "YOU" else PhoneKit.GOLD, faint))
		passage(said[1], SIDE.position + Vector2(18.0, y + 13.0), wide, 12, Color(PhoneKit.PALE, 0.72 * faint))


func _paint_over() -> void:
	var mid := LINE.get_center()
	var home := _is_home()
	face.draw_line(Vector2(LINE.position.x, mid.y - 130.0), Vector2(LINE.end.x, mid.y - 130.0), Color(PhoneKit.RED, 0.6 * exp(-_since * 1.5) + 0.15), 2.0)
	words_mid(_over, mid + Vector2(0.0, -70.0), _bold, 40, PhoneKit.RED, 1.0)
	words_mid("%s    %d:%02d" % [_entry.get("name", ""), int(_time) / 60, int(_time) % 60], mid + Vector2(0.0, -34.0), _small, 14, PhoneKit.DIM)
	if home and _since > 0.7:
		var say := "They're still up there, in the dark, listening for you on the stairs."
		if DialogueState.has_flag(HomeCall.CALLED):
			say = "Floor 15. There's something they have to show you, and they won't say what." if _over != "YOU HUNG UP" else "They'll have heard the click."
		passage(say, mid + Vector2(-270.0, 0.0), 540.0, 20, Color(PhoneKit.PALE, smoothstep(0.7, 1.6, _since)), null, true)
	_wave(Rect2(mid + Vector2(-200.0, 120.0), Vector2(400.0, 30.0)), Color(PhoneKit.RED, 0.5))


func _wave(rect: Rect2, color: Color) -> void:
	var step := rect.size.x / _levels.size()
	for k in _levels.size():
		var high := maxf(_levels[k] * rect.size.y * (0.6 + 0.4 * absf(sin(k * 2.1))), 1.5)
		face.draw_rect(Rect2(rect.position.x + k * step, rect.get_center().y - high / 2.0, step * 0.55, high), Color(color, color.a * (0.35 + 0.65 * k / _levels.size())))

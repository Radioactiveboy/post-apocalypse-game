class_name MachineScreen
extends CanvasLayer
## One of the Mechanicators' machines, filling the screen: what the lift's
## panel (LiftPanel) and the drive's power board (PowerBoard) have in common.
## Dark glass that warms up (machine_glass.gdshader), lettering in phosphor
## and lamp light, sounds, and holding the player still while it's up.
##
## Each kind draws itself on `face` in _paint(), and answers to _act().

const GROUP := "machine_screen"
const JADE := Color(0.42, 1.0, 0.7)
const LAMP := Color(1.0, 0.72, 0.36)
const ALARM := Color(1.0, 0.3, 0.2)
const PALE := Color(0.88, 0.96, 0.9)
const DIM := Color(0.5, 0.64, 0.57)
const GRACE_MS := 200

var player: Node
var face: Control
## 0 to 1 as it warms up, and back.
var boot := 0.0
var clock := 0.0
var closing := false

var _glass: ShaderMaterial
var _jolt := 0.0
var _opened := 0
var _had_mouse := false
var _led: Font
var _sign: Font
var _bold: Font
var _plain: Font
var _small: Font


func _open(by: Node) -> void:
	player = by
	layer = 7
	add_to_group(GROUP)
	_opened = Time.get_ticks_msec()
	player.set("input_locked", true)
	_had_mouse = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_led = load(LiftKit.LED_FONT)
	_sign = load(LiftKit.SIGN_FONT)
	_bold = MenuStyle.font(900, 2)
	_plain = MenuStyle.font(500, 0)
	_small = MenuStyle.font(700, 3)
	var back := ColorRect.new()
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://scripts/lifts/machine_glass.gdshader")
	back.material = _glass
	add_child(back)
	face = Control.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_STOP
	face.draw.connect(_paint)
	face.gui_input.connect(_on_face_input)
	add_child(face)
	click("contactor", -10.0, 1.4)


func _process(delta: float) -> void:
	clock += delta
	boot = move_toward(boot, 0.0 if closing else 1.0, delta / (0.28 if closing else 0.75))
	_jolt = move_toward(_jolt, 0.0, delta * 2.2)
	_glass.set_shader_parameter("screen", face.size)
	_glass.set_shader_parameter("clock", clock)
	_glass.set_shader_parameter("boot", boot)
	_glass.set_shader_parameter("jolt", _jolt + (1.0 - boot) * 0.5)
	face.modulate.a = smoothstep(0.35, 0.8, boot)
	_tick(delta)
	face.queue_redraw()
	if closing and boot <= 0.0:
		queue_free()
	elif not closing and player.stats.dead:
		shut()


## Each frame, for what moves.
func _tick(_delta: float) -> void:
	pass


func _paint() -> void:
	pass


## "up", "down", "left", "right", "yes" or "no".
func _act(_what: String) -> void:
	pass


func _on_face_input(_event: InputEvent) -> void:
	pass


func shut() -> void:
	if closing:
		return
	closing = true
	click("relay_2", -8.0)
	if _had_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	player.set("input_locked", false)
	player.call("refresh_prompt")


func jolt(amount := 1.0) -> void:
	_jolt = amount


func _input(event: InputEvent) -> void:
	if closing or not event.is_pressed() or event.is_echo() or event is InputEventMouse:
		return
	var what := ""
	if event.is_action("ui_cancel"):
		what = "no"
	elif event.is_action("ui_up") or event.is_action("move_forward"):
		what = "up"
	elif event.is_action("ui_down") or event.is_action("move_back"):
		what = "down"
	elif event.is_action("ui_left") or event.is_action("move_left"):
		what = "left"
	elif event.is_action("ui_right") or event.is_action("move_right"):
		what = "right"
	elif event.is_action("interact") or event.is_action("ui_accept"):
		what = "yes"
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
	if what != "" and Time.get_ticks_msec() - _opened > GRACE_MS:
		_act(what)


func click(file: String, volume_db := -8.0, pitch := 1.0) -> void:
	var speaker := AudioStreamPlayer.new()
	speaker.bus = &"SFX"
	speaker.stream = load(LiftKit.SOUNDS % file if not file.begins_with("res://") else file)
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()


# --- Drawing --------------------------------------------------------------------------

## Words with their glow, `at` the left end of their baseline. Returns how
## wide they came out.
func words(text: String, at: Vector2, font: Font, size: int, color: Color, glow := 0.0) -> float:
	if glow > 0.0:
		for k in 3:
			face.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4 + k * 5, Color(color, color.a * 0.07 * glow))
	face.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


func words_right(text: String, at: Vector2, font: Font, size: int, color: Color, glow := 0.0) -> void:
	words(text, at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x, 0.0), font, size, color, glow)


func words_mid(text: String, at: Vector2, font: Font, size: int, color: Color, glow := 0.0) -> void:
	words(text, at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0, 0.0), font, size, color, glow)


## Words wrapped into `wide`, from the top of the first line.
func passage(text: String, at: Vector2, wide: float, size: int, color: Color, font: Font = null, mid := false) -> float:
	var with := font if font else _plain
	face.draw_multiline_string(with, at + Vector2(0.0, with.get_ascent(size)), text, HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_LEFT, wide, size, -1, color)
	return with.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide, size).y


## A plate with two corners cut off it.
func plate(rect: Rect2, cut: float, fill: Color, edge: Color, width := 1.5) -> void:
	var a := rect.position
	var b := rect.end
	var points := PackedVector2Array([a + Vector2(cut, 0.0), Vector2(b.x, a.y), Vector2(b.x, b.y - cut), b - Vector2(cut, 0.0), Vector2(a.x, b.y), a + Vector2(0.0, cut)])
	if fill.a > 0.0:
		face.draw_colored_polygon(points, fill)
	if edge.a > 0.0:
		points.append(points[0])
		face.draw_polyline(points, edge, width, true)


## Corner brackets round something.
func brackets(rect: Rect2, arm: float, color: Color, width := 2.0) -> void:
	for corner: Array in [[rect.position, Vector2(1, 1)], [Vector2(rect.end.x, rect.position.y), Vector2(-1, 1)], [rect.end, Vector2(-1, -1)], [Vector2(rect.position.x, rect.end.y), Vector2(1, -1)]]:
		var at: Vector2 = corner[0]
		var way: Vector2 = corner[1]
		face.draw_line(at, at + Vector2(arm * way.x, 0.0), color, width)
		face.draw_line(at, at + Vector2(0.0, arm * way.y), color, width)


## A warning triangle standing on `at`.
func warning(at: Vector2, size: float, color: Color) -> void:
	var points := PackedVector2Array([at + Vector2(0.0, -size), at + Vector2(size * 0.58, 0.0), at + Vector2(-size * 0.58, 0.0), at + Vector2(0.0, -size)])
	face.draw_polyline(points, color, 2.0, true)
	face.draw_line(at + Vector2(0.0, -size * 0.68), at + Vector2(0.0, -size * 0.34), color, 2.5)
	face.draw_circle(at + Vector2(0.0, -size * 0.17), 1.8, color)


## The title across the top and the keys along the bottom.
func heading(kanji: String, title: String, under: String, keys: Array) -> void:
	var size := face.size
	var wide := words(kanji, Vector2(48.0, 74.0), _sign, 40, JADE, 1.0)
	words(title, Vector2(66.0 + wide, 58.0), _bold, 20, PALE)
	words(under, Vector2(66.0 + wide, 76.0), _small, 10, DIM)
	face.draw_line(Vector2(48.0, 92.0), Vector2(size.x - 48.0, 92.0), Color(JADE, 0.3), 1.0)
	face.draw_rect(Rect2(48.0, 91.0, 120.0 + 40.0 * sin(clock * 0.8), 3.0), JADE)
	var x := 48.0
	for pair: Array in keys:
		var cap := _small.get_string_size(pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		plate(Rect2(x, size.y - 48.0, cap + 16.0, 20.0), 5.0, Color(JADE, 0.1), Color(JADE, 0.5), 1.0)
		words(pair[0], Vector2(x + 8.0, size.y - 34.0), _small, 11, JADE)
		x += cap + 26.0
		x += words(pair[1], Vector2(x, size.y - 34.0), _plain, 12, DIM) + 24.0

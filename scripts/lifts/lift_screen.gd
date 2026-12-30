class_name LiftScreen
extends CanvasLayer
## A panel of the lift works' own drawn over the game: the relay board, the
## levelling test and the floor buttons. This is what they share: holding the
## player still, the mouse, the dimmed room behind, scaling to the window, and
## the green enamel plate it's all mounted on. Everything's drawn for a screen
## 720 lines tall.
##
## Esc steps away.

const GROUP := "lift_screen"
const GREEN := Color(0.105, 0.17, 0.145)
const GREEN_LIT := Color(0.17, 0.27, 0.23)
const CREAM := Color(0.87, 0.81, 0.65)
const BRASS := Color(0.79, 0.57, 0.26)
const BRASS_DARK := Color(0.36, 0.24, 0.1)
const INK := Color(0.07, 0.055, 0.045)
const VERMILION := Color(0.8, 0.2, 0.09)
const LIT := Color(1.0, 0.72, 0.34)
const JADE := Color(0.42, 1.0, 0.68)
const FADE := 0.18

var time := 0.0

var _player: Node
var _panel: Control
var _shut := false
var _had_mouse_captured := false
var _sign: Font


# --- For each panel ------------------------------------------------------------

## A frame of it.
func _work(_delta: float) -> void:
	pass


func _draw_on(_canvas: Control, _view: Vector2) -> void:
	pass


## A key (physical keycode) going down, or a click at `at` (KEY_NONE).
func _press(_key: Key, _at: Vector2) -> void:
	pass


## Stepped away from it, or done with it.
func _closed() -> void:
	pass


# --- Running it ------------------------------------------------------------------

func _start(player: Node) -> void:
	_player = player
	add_to_group(GROUP)
	layer = 6
	player.get_tree().current_scene.add_child(self)
	player.set("input_locked", true)
	player.set("velocity", Vector3.ZERO)
	player.emit_signal("prompt_changed", "")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_sign = load(LiftKit.SIGN_FONT)
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.draw.connect(func() -> void: _draw_on(_panel, _panel.size))
	_panel.modulate.a = 0.0
	add_child(_panel)
	_fit()
	_panel.create_tween().tween_property(_panel, "modulate:a", 1.0, FADE)


func close() -> void:
	if _shut:
		return
	_shut = true
	set_process(false)
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if is_instance_valid(_player):
		if not (_player.get("stats") as SurvivalStats).dead:
			_player.set("input_locked", false)
		_player.call("refresh_prompt")
	_closed()
	var tween := _panel.create_tween()
	tween.tween_property(_panel, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or (_player.get("stats") as SurvivalStats).dead:
		close()
		return
	time += delta
	_fit()
	_work(delta)
	_panel.queue_redraw()


func _unit() -> float:
	var window := get_viewport().get_visible_rect().size
	return maxf(minf(window.y / 720.0, window.x / 1120.0), 0.4)


func _fit() -> void:
	var unit := _unit()
	_panel.scale = Vector2.ONE * unit
	_panel.size = get_viewport().get_visible_rect().size / unit
	FoundryArt.sharpness = unit


func mouse() -> Vector2:
	return get_viewport().get_mouse_position() / _unit()


func _input(event: InputEvent) -> void:
	if _shut:
		return
	var click := event as InputEventMouseButton
	var key := event as InputEventKey
	if click == null and key == null:
		return
	get_viewport().set_input_as_handled()
	if event.is_echo() or not event.is_pressed() or time < 0.15:
		return
	if event.is_action_pressed("release_mouse"):
		close()
	elif click and click.button_index == MOUSE_BUTTON_LEFT:
		_press(KEY_NONE, click.position / _unit())
	elif key:
		_press(key.physical_keycode, Vector2.INF)


# --- Drawing ------------------------------------------------------------------------

## The room behind, dimmed, and the plate: riveted, chipped, brass-edged.
func _plate(canvas: Control, view: Vector2, rect: Rect2, dim := 0.62) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, view), Color(0.01, 0.012, 0.012, dim))
	canvas.draw_rect(rect.grow(9.0), Color(0.0, 0.0, 0.0, 0.45))
	canvas.draw_colored_polygon(FoundryArt.chamfered(rect.grow(5.0), 16.0), BRASS_DARK)
	canvas.draw_colored_polygon(FoundryArt.chamfered(rect.grow(3.0), 15.0), BRASS)
	canvas.draw_colored_polygon(FoundryArt.chamfered(rect, 14.0), GREEN)
	FoundryArt.gradient(canvas, Rect2(rect.position + Vector2(14.0, 2.0), Vector2(rect.size.x - 28.0, 60.0)), Color(GREEN_LIT, 0.9), Color(GREEN_LIT, 0.0))
	FoundryArt.gradient(canvas, Rect2(rect.position + Vector2(14.0, rect.size.y - 82.0), Vector2(rect.size.x - 28.0, 80.0)), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.35))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var at := rect.position + Vector2(20.0, 20.0) + corner * (rect.size - Vector2(40.0, 40.0))
		FoundryArt.bolt(canvas, at, 6.0, corner.x * 1.3 + corner.y)
	# Paint gone, where hands go.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 26:
		var spot := rect.position + Vector2(rng.randf() * rect.size.x, 6.0 + (rect.size.y - 12.0) * roundf(rng.randf()) + rng.randf_range(-3.0, 3.0))
		canvas.draw_circle(spot.clamp(rect.position + Vector2.ONE * 16.0, rect.end - Vector2.ONE * 16.0), rng.randf_range(1.0, 3.4), Color(0.3, 0.17, 0.09, 0.6), true, -1.0, true)


## A cream plate with the kanji and the English beside it.
func _name(canvas: Control, at: Vector2, kanji: String, english: String, wide := 330.0) -> void:
	var rect := Rect2(at, Vector2(wide, 46.0))
	canvas.draw_rect(rect.grow(2.0), INK)
	canvas.draw_rect(rect, CREAM)
	_kanji(canvas, kanji, at + Vector2(14.0, 34.0), 28, VERMILION)
	var taken := _sign.get_string_size(kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	FoundryArt.write(canvas, MenuStyle.font(800, 2), at + Vector2(28.0 + taken, 29.0), english, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, INK)


func _kanji(canvas: Control, words: String, at: Vector2, size: int, color: Color) -> void:
	FoundryArt.write(canvas, _sign, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _lamp_at(canvas: Control, at: Vector2, r: float, color: Color, lit: bool) -> void:
	FoundryArt.lamp(canvas, at, r, color, 1.0 if lit else 0.0)


## The keys, along the foot of `rect`: [key, words] each.
func _hints(canvas: Control, rect: Rect2, keys: Array) -> void:
	var wide := 0.0
	for hint: Array in keys:
		wide += FoundryArt.hint_width(hint[0], hint[1])
	var at := Vector2(rect.get_center().x - wide / 2.0, rect.end.y - 26.0)
	for hint: Array in keys:
		at.x += FoundryArt.key_hint(canvas, at, hint[0], hint[1])

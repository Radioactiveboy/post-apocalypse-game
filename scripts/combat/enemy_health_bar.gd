class_name EnemyHealthBar
extends CanvasLayer
## The health of whoever you're fighting, along the top of the screen: their
## name over a bar that drains as you land punches, with a pale trail showing
## the last chunk taken off. Shows while a fight is on, lingers briefly after.

const WIDTH := 360.0
const HEIGHT := 12.0
## The trail waits this long, then catches up.
const TRAIL_DELAY := 0.4
const TRAIL_SPEED := 0.6
const LINGER := 2.0

var _panel: Control
var _name_label: Label
var _fill: ColorRect
var _trail: ColorRect
var _fraction := 1.0
var _trail_fraction := 1.0
var _trail_wait := 0.0
var _hide_in := -1.0
## Which bar this is, top down, when several enemies are fighting at once.
var row := 0


func _ready() -> void:
	layer = 2
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.custom_minimum_size = Vector2(WIDTH, 40.0)
	_panel.position = Vector2(-WIDTH / 2.0, 72.0 + row * 44.0)
	_panel.size = Vector2(WIDTH, 40.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 16)
	_name_label.add_theme_color_override("font_color", UiStyle.TEXT)
	_name_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_name_label.add_theme_constant_override("outline_size", 4)
	_name_label.size = Vector2(WIDTH, 20.0)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(_name_label)

	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.BG_DARK, UiStyle.EDGE, 1, 2))
	frame.position = Vector2(-2.0, 22.0)
	frame.size = Vector2(WIDTH + 4.0, HEIGHT + 4.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(frame)
	_trail = _bar(Color(0.95, 0.85, 0.7, 0.8))
	_fill = _bar(Color(0.72, 0.12, 0.08))


## Follows `enemy`: a Thug, or anyone with the same three signals
## (health_changed, engaged_changed, defeated) and a bar_name() method.
func bind(enemy: Node) -> void:
	var title: String = enemy.call("bar_name") if enemy.has_method("bar_name") else Thug.DISPLAY_NAME
	_name_label.text = title.to_upper()
	enemy.connect("health_changed", _on_health_changed)
	enemy.connect("engaged_changed", _on_engaged_changed)
	enemy.connect("defeated", _on_engaged_changed.bind(false))


func _process(delta: float) -> void:
	if _trail_wait > 0.0:
		_trail_wait -= delta
	elif _trail_fraction > _fraction:
		_trail_fraction = maxf(_trail_fraction - TRAIL_SPEED * delta, _fraction)
	_trail_fraction = maxf(_trail_fraction, _fraction)
	_fill.size.x = WIDTH * _fraction
	_trail.size.x = WIDTH * _trail_fraction
	if _hide_in > 0.0:
		_hide_in -= delta
		if _hide_in <= 0.0:
			_panel.visible = false


func _on_health_changed(health: float, max_health: float) -> void:
	var fraction := clampf(health / max_health, 0.0, 1.0)
	if fraction < _fraction:
		_trail_wait = TRAIL_DELAY
	else:
		_trail_fraction = fraction
	_fraction = fraction


func _on_engaged_changed(engaged: bool) -> void:
	if engaged:
		_panel.visible = true
		_hide_in = -1.0
	elif _panel.visible:
		_hide_in = LINGER


func _bar(color: Color) -> ColorRect:
	var bar := ColorRect.new()
	bar.color = color
	bar.position = Vector2(0.0, 24.0)
	bar.size = Vector2(WIDTH, HEIGHT)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(bar)
	return bar

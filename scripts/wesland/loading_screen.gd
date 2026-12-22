class_name LoadingScreen
extends CanvasLayer
## A full-screen card shown while AreaLoader swaps one area for another:
## the area's name, a line of Imperial propaganda, a brass progress bar and
## a turning cog. Fades in over the game, holds while the next area is
## built, then fades out.

const FADE := 0.35
const MOTTOS: Array[String] = [
	"Labour is prayer. Idleness is theft from the Emperor.",
	"A full quota is a full heart.",
	"The Administratum remembers every name. Be sure yours is spelled correctly.",
	"Report unlicensed thought to your pod supervisor.",
	"Imperial Kin: honest wages for honest toil.",
	"Do not look at the sky. There is nothing up there for you.",
	"Your hab rent is due. It is always due.",
]

var _root: Control
var _title: Label
var _subtitle: Label
var _motto: Label
var _bar: ProgressBar
var _cog: Control
var _tween: Tween


func _ready() -> void:
	layer = 20
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.modulate.a = 0.0
	add_child(_root)

	var back := ColorRect.new()
	back.color = Color(0.025, 0.022, 0.02)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(back)
	var grime := TextureRect.new()
	grime.texture = UiStyle.grunge()
	grime.stretch_mode = TextureRect.STRETCH_TILE
	grime.set_anchors_preset(Control.PRESET_FULL_RECT)
	grime.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(grime)
	# Hazard bands top and bottom.
	for top: bool in [true, false]:
		var band := ColorRect.new()
		band.color = Color(0.55, 0.38, 0.1, 0.5)
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		band.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
		band.custom_minimum_size.y = 6.0
		if top:
			band.offset_top = 40.0
			band.offset_bottom = 46.0
		else:
			band.offset_top = -46.0
			band.offset_bottom = -40.0
		_root.add_child(band)

	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 72)
	column.offset_top = -260.0
	column.offset_bottom = -90.0
	column.offset_right = 760.0
	column.grow_vertical = Control.GROW_DIRECTION_BEGIN
	column.add_theme_constant_override("separation", 10)
	_root.add_child(column)
	_subtitle = UiStyle.title("", 14, UiStyle.TEXT_DIM)
	column.add_child(_subtitle)
	_title = UiStyle.title("", 40, UiStyle.ACCENT)
	column.add_child(_title)
	_motto = Label.new()
	_motto.add_theme_font_size_override("font_size", 16)
	_motto.add_theme_color_override("font_color", UiStyle.TEXT)
	_motto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_motto)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(520, 8)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_bar.add_theme_stylebox_override("background", UiStyle.box(Color(0.08, 0.07, 0.06), UiStyle.EDGE_DIM, 1, 0))
	_bar.add_theme_stylebox_override("fill", UiStyle.box(Color(0.78, 0.56, 0.22), Color(0.95, 0.75, 0.4), 0, 0))
	column.add_child(_bar)

	_cog = Control.new()
	_cog.custom_minimum_size = Vector2(64, 64)
	_cog.size = Vector2(64, 64)
	_cog.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 72)
	_cog.offset_top -= 40.0
	_cog.offset_bottom -= 40.0
	_cog.pivot_offset = Vector2(32, 32)
	_cog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cog.draw.connect(_draw_cog)
	_root.add_child(_cog)


func _process(delta: float) -> void:
	if visible:
		_cog.rotation += delta * 1.4


## Fades the card in over the game. Await it before swapping areas. With no
## `line` to show under the title, there's one of MOTTOS.
func show_card(title: String, subtitle: String, line := "") -> void:
	_title.text = title.to_upper()
	_subtitle.text = subtitle.to_upper()
	_motto.text = line if line != "" else "\"%s\"" % MOTTOS.pick_random()
	_bar.value = 0.0
	visible = true
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 1.0, FADE)
	await _tween.finished


## Moves the bar along (0..1) over `seconds`. Await it.
func progress(to: float, seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_bar, "value", to * 100.0, seconds).set_trans(Tween.TRANS_SINE)
	await tween.finished


## Fades the card out to the new area.
func hide_card() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_root, "modulate:a", 0.0, FADE * 1.5)
	await _tween.finished
	visible = false


func _draw_cog() -> void:
	var center := Vector2(32, 32)
	var brass := Color(0.7, 0.52, 0.22)
	for i in 10:
		var a := TAU * i / 10.0
		var tooth := PackedVector2Array()
		for corner: Vector2 in [Vector2(-0.12, 20.0), Vector2(0.12, 20.0), Vector2(0.09, 29.0), Vector2(-0.09, 29.0)]:
			var angle := a + corner.x
			tooth.append(center + Vector2(cos(angle), sin(angle)) * corner.y)
		_cog.draw_colored_polygon(tooth, brass)
	_cog.draw_circle(center, 22.0, brass)
	_cog.draw_circle(center, 13.0, Color(0.025, 0.022, 0.02))
	# A skull-ish stamp in the hub: two eye holes.
	_cog.draw_circle(center + Vector2(-4, -2), 2.5, brass)
	_cog.draw_circle(center + Vector2(4, -2), 2.5, brass)
	_cog.draw_rect(Rect2(center + Vector2(-4, 4), Vector2(8, 3)), brass)

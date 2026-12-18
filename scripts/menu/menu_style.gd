class_name MenuStyle
extends RefCounted
## Look of the front-end menus: gunmetal panels, sodium-amber neon, Orbitron.

const AMBER := Color(1.0, 0.66, 0.24)
const AMBER_DIM := Color(0.62, 0.42, 0.18)
const RED := Color(0.92, 0.16, 0.2)
const CYAN := Color(0.2, 0.85, 0.95)
const STEEL := Color(0.72, 0.74, 0.78)
const STEEL_DIM := Color(0.4, 0.42, 0.46)
const PANEL := Color(0.035, 0.04, 0.05, 0.9)

const FONT_PATH := "res://assets/fonts/Orbitron-Variable.ttf"

static var _fonts: Dictionary[int, Font] = {}


## Orbitron at a given weight (400 to 900) and extra letter spacing.
static func font(weight: int = 500, spacing: int = 0) -> Font:
	var key := weight * 100 + spacing
	if _fonts.has(key):
		return _fonts[key]
	var variation := FontVariation.new()
	variation.base_font = load(FONT_PATH) as Font
	var weight_tag := TextServerManager.get_primary_interface().name_to_tag("weight")
	variation.variation_opentype = {weight_tag: weight}
	variation.spacing_glyph = spacing
	_fonts[key] = variation
	return variation


static func label(text: String, size: int, color: Color, weight: int = 500, spacing: int = 0) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_override("font", font(weight, spacing))
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	return result


static func panel_box() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = AMBER_DIM
	style.border_width_left = 3
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.set_content_margin_all(28.0)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 24
	return style


## A big, borderless menu entry with an amber bar that lights up on hover.
static func style_menu_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	normal.border_width_left = 3
	normal.border_color = Color(0, 0, 0, 0)
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.66, 0.24, 0.08)
	hover.border_color = AMBER
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(1.0, 0.66, 0.24, 0.16)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", normal)
	button.add_theme_font_override("font", font(600))
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", STEEL)
	button.add_theme_color_override("font_hover_color", AMBER)
	button.add_theme_color_override("font_focus_color", AMBER)
	button.add_theme_color_override("font_pressed_color", AMBER)
	button.add_theme_color_override("font_hover_pressed_color", AMBER)
	button.add_theme_color_override("font_disabled_color", Color(STEEL_DIM, 0.6))
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT


## Smaller bordered button for panels (Back, Apply and so on).
static func style_panel_button(button: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.085, 0.1)
	normal.border_color = STEEL_DIM
	normal.set_border_width_all(1)
	normal.content_margin_left = 22
	normal.content_margin_right = 22
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover := normal.duplicate() as StyleBoxFlat
	hover.border_color = AMBER
	hover.bg_color = Color(0.14, 0.11, 0.07)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_font_override("font", font(600))
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", STEEL)
	button.add_theme_color_override("font_hover_color", AMBER)
	button.add_theme_color_override("font_focus_color", AMBER)


static func style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.14, 0.15, 0.17)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var filled := StyleBoxFlat.new()
	filled.bg_color = AMBER_DIM
	filled.content_margin_top = 3
	filled.content_margin_bottom = 3
	var filled_hover := filled.duplicate() as StyleBoxFlat
	filled_hover.bg_color = AMBER
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled_hover)
	slider.add_theme_icon_override("grabber", _grabber(STEEL))
	slider.add_theme_icon_override("grabber_highlight", _grabber(AMBER))


static func _grabber(color: Color) -> Texture2D:
	var image := Image.create_empty(10, 20, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


static func style_check(check: CheckButton) -> void:
	check.add_theme_font_override("font", font(500))
	check.add_theme_font_size_override("font_size", 15)
	check.add_theme_color_override("font_color", STEEL)
	check.add_theme_color_override("font_hover_color", AMBER)
	check.add_theme_color_override("font_pressed_color", STEEL)
	check.add_theme_color_override("font_hover_pressed_color", AMBER)
	check.add_theme_color_override("font_focus_color", AMBER)
	check.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

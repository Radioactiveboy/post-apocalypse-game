class_name UiStyle
extends RefCounted
## Shared look for menus: worn canvas and leather colours, brass accents.

const BG := Color(0.12, 0.11, 0.09, 0.97)
const BG_DARK := Color(0.06, 0.06, 0.05, 0.92)
const EDGE := Color(0.42, 0.34, 0.22)
const EDGE_DIM := Color(0.26, 0.23, 0.18)
const ACCENT := Color(0.9, 0.72, 0.38)
const TEXT := Color(0.88, 0.84, 0.76)
const TEXT_DIM := Color(0.6, 0.56, 0.48)

static var _grunge: Texture2D
static var _title_font: Font


static func box(bg: Color, edge: Color, border: int = 1, radius: int = 3, margin: float = 0.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	if margin > 0.0:
		style.set_content_margin_all(margin)
	return style


## The outer window: dark canvas, brass edge, soft drop shadow.
static func window_box() -> StyleBoxFlat:
	var style := box(BG, EDGE, 2, 4, 16.0)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 18
	return style


## A tileable stain-and-scratch texture laid over panels so they don't look flat.
static func grunge() -> Texture2D:
	if _grunge:
		return _grunge
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.0, 0.0, 0.0, 0.32))
	ramp.set_color(1, Color(0.55, 0.45, 0.3, 0.1))
	ramp.add_point(0.5, Color(0.0, 0.0, 0.0, 0.0))
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.noise = noise
	texture.color_ramp = ramp
	_grunge = texture
	return texture


## Bold, letter-spaced font for headings.
static func title_font() -> Font:
	if _title_font:
		return _title_font
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.6
	font.spacing_glyph = 2
	_title_font = font
	return font


static func title(text: String, size: int = 14, color: Color = ACCENT) -> Label:
	var label := Label.new()
	label.text = text.to_upper()
	label.add_theme_font_override("font", title_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


static func label(text: String, size: int = 13, color: Color = TEXT) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	return result


## A texture overlay that fills its parent and ignores the mouse.
static func grunge_overlay() -> TextureRect:
	var overlay := TextureRect.new()
	overlay.texture = grunge()
	overlay.stretch_mode = TextureRect.STRETCH_TILE
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	return overlay


static func style_tabs(tabs: TabContainer) -> void:
	var selected := box(Color(0.25, 0.2, 0.14), EDGE, 0, 2, 0.0)
	selected.border_width_bottom = 2
	selected.border_color = ACCENT
	selected.content_margin_left = 18
	selected.content_margin_right = 18
	selected.content_margin_top = 6
	selected.content_margin_bottom = 6
	var unselected := selected.duplicate() as StyleBoxFlat
	unselected.bg_color = Color(0.1, 0.09, 0.07, 0.8)
	unselected.border_color = EDGE_DIM
	var hovered := unselected.duplicate() as StyleBoxFlat
	hovered.bg_color = Color(0.18, 0.15, 0.11)
	tabs.add_theme_stylebox_override("tab_selected", selected)
	tabs.add_theme_stylebox_override("tab_unselected", unselected)
	tabs.add_theme_stylebox_override("tab_hovered", hovered)
	tabs.add_theme_stylebox_override("tab_focus", StyleBoxEmpty.new())
	tabs.add_theme_stylebox_override("tabbar_background", StyleBoxEmpty.new())
	tabs.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0.28), EDGE_DIM, 1, 3, 12.0))
	tabs.add_theme_font_override("font", title_font())
	tabs.add_theme_font_size_override("font_size", 13)
	tabs.add_theme_color_override("font_selected_color", ACCENT)
	tabs.add_theme_color_override("font_unselected_color", TEXT_DIM)
	tabs.add_theme_color_override("font_hovered_color", TEXT)
	tabs.add_theme_constant_override("side_margin", 0)
	tabs.get_tab_bar().focus_mode = Control.FOCUS_NONE


static func style_button(button: Button) -> void:
	var normal := box(Color(0.2, 0.17, 0.12), EDGE, 1, 3, 0.0)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.3, 0.24, 0.15)
	hover.border_color = ACCENT
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.12, 0.1, 0.07)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_font_override("font", title_font())
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", ACCENT)
	button.focus_mode = Control.FOCUS_NONE

class_name MenuArt
extends RefCounted
## The character menu's painted artwork (made by tools/ui/paint_character_menu.py)
## and the few styles built from it.

const BACKDROP := preload("res://assets/ui/character_menu/backdrop.jpg")
const LINEUP := preload("res://assets/ui/character_menu/lineup.jpg")
const PAPER := preload("res://assets/ui/character_menu/paper.jpg")
const SCHEMATIC := preload("res://assets/ui/character_menu/schematic.jpg")
const RELATIONS := preload("res://assets/ui/character_menu/relations.jpg")
const FRAME := preload("res://assets/ui/character_menu/frame.png")
const ICONS := {
	"inventory": preload("res://assets/ui/character_menu/icon_inventory.png"),
	"equipment": preload("res://assets/ui/character_menu/icon_equipment.png"),
	"quests": preload("res://assets/ui/character_menu/icon_quests.png"),
	"journal": preload("res://assets/ui/character_menu/icon_journal.png"),
	"map": preload("res://assets/ui/character_menu/icon_map.png"),
	"relations": preload("res://assets/ui/character_menu/icon_relations.png"),
	"skills": preload("res://assets/ui/character_menu/icon_skills.png"),
	"locked": preload("res://assets/ui/character_menu/icon_locked.png"),
}

## Ink colour for writing on the journal's paper.
const INK := Color(0.16, 0.13, 0.1)
const INK_FADED := Color(0.3, 0.25, 0.2, 0.85)
## Schematic lines on the map.
const BLUEPRINT := Color(0.55, 0.85, 0.88)


## The riveted gunmetal panel with brass corners, as a stylebox.
static func frame_box(margin: float = 22.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = FRAME
	style.set_texture_margin_all(48.0)
	style.set_content_margin_all(margin)
	return style


## A framed panel holding content, with an optional heading.
static func framed(content: Control, heading: String = "", margin: float = 22.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", frame_box(margin))
	if heading == "":
		panel.add_child(content)
		return panel
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.add_child(heading_label(heading))
	column.add_child(content)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(column)
	return panel


static func heading_label(text: String, size: int = 13, color: Color = UiStyle.ACCENT) -> Label:
	var label := MenuStyle.label(text.to_upper(), size, color, 700, 3)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


## A picture that fills its parent, cropped to keep its shape.
static func cover(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	return rect


static func icon_rect(icon: String, size: float, tint: Color = Color.WHITE) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = ICONS[icon]
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(size, size)
	rect.modulate = tint
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

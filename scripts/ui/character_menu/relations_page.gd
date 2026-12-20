class_name RelationsPage
extends PanelContainer
## The character menu's Relations page. A placeholder for now: the wall of
## faceless ID cards, and the groups whose standing will be tracked here.

const GROUPS: Array[String] = ["Gangs", "Corporations", "Block folk", "Traders"]


func _init() -> void:
	name = "Relations"
	add_theme_stylebox_override("panel", MenuArt.frame_box(16.0))
	add_child(MenuArt.cover(MenuArt.RELATIONS))

	var shade := TextureRect.new()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0, 0, 0, 0.0))
	ramp.set_color(1, Color(0.02, 0.015, 0.01, 0.96))
	ramp.add_point(0.55, Color(0.02, 0.015, 0.01, 0.85))
	var fade := GradientTexture2D.new()
	fade.gradient = ramp
	fade.fill_from = Vector2(0.5, 0.2)
	fade.fill_to = Vector2(0.5, 1.0)
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	column.add_theme_constant_override("separation", 10)
	var inset := MarginContainer.new()
	for side: String in ["left", "right", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 28)
	inset.add_child(column)
	add_child(inset)

	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 12)
	title.add_child(MenuArt.icon_rect("locked", 26, UiStyle.ACCENT))
	title.add_child(MenuStyle.label("NOBODY KNOWS YOUR NAME YET", 22, UiStyle.TEXT, 800, 2))
	column.add_child(title)
	var text := UiStyle.label("Who owes you, who wants you dead and who'll still serve you a bowl of noodles. Standing with the block's gangs, its corporations and its people will be kept here.", 14, UiStyle.TEXT_DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 560
	text.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(text)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	for group in GROUPS:
		chips.add_child(_chip(group))
	column.add_child(chips)


func _chip(text: String) -> Control:
	var chip := PanelContainer.new()
	var style := UiStyle.box(Color(0, 0, 0, 0.55), UiStyle.EDGE_DIM, 1, 2)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiStyle.title(text, 11, UiStyle.TEXT_DIM))
	row.add_child(UiStyle.label("unknown", 11, Color(UiStyle.TEXT_DIM, 0.6)))
	chip.add_child(row)
	return chip

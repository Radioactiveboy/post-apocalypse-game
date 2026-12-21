class_name ItemActionMenu
extends Control
## A small menu that pops up beside an item when it's clicked, listing what can
## be done with it (wear, eat, drink, use, split, details, drop). Covers the
## whole screen while open so a click anywhere else closes it.
## Call open() with the slot and a list of [label, Callable] pairs.

const WIDTH := 190.0
const GAP := 6.0

var _panel: PanelContainer
var _title: Label
var _details: Label
var _buttons: VBoxContainer
var _anchor_rect := Rect2()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_panel = PanelContainer.new()
	var style := UiStyle.box(UiStyle.BG, UiStyle.EDGE, 1, 3)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size.x = WIDTH
	add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_panel.add_child(column)
	_title = UiStyle.title("", 13)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	_details = UiStyle.label("", 12, UiStyle.TEXT_DIM)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_details.custom_minimum_size.x = WIDTH - 20.0
	_details.visible = false
	column.add_child(_details)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 4)
	column.add_child(_buttons)


## Opens beside `anchor` (a slot) with one button per [label, Callable] pair.
## A "Details" button is always added; it shows the item's description inline.
func open(anchor: Control, id: String, actions: Array) -> void:
	# Removed straight away, so the panel sizes to the new buttons only.
	for child in _buttons.get_children():
		_buttons.remove_child(child)
		child.queue_free()
	_title.text = Items.display_name(id).to_upper()
	var lines := Items.describe(id).split("\n")
	lines.remove_at(0)  # The name, already the title.
	_details.text = "\n".join(lines)
	_details.visible = false
	for action: Array in actions:
		_add_button(action[0], action[1])
	_add_button("Details", _show_details, false)
	visible = true
	_anchor_rect = anchor.get_global_rect()
	_panel.reset_size()
	_place(_anchor_rect)


func close() -> void:
	visible = false


func _add_button(text: String, callback: Callable, closes: bool = true) -> void:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	UiStyle.style_button(button)
	button.pressed.connect(func() -> void:
		if closes:
			close()
		callback.call())
	_buttons.add_child(button)


func _show_details() -> void:
	_details.visible = not _details.visible
	_panel.reset_size()
	# Keep it on screen now it's taller.
	_place(_anchor_rect)


## Puts the panel to the right of `rect`, or to its left if there's no room,
## kept inside the screen.
func _place(rect: Rect2) -> void:
	var screen := get_viewport_rect().size
	var panel_size := _panel.get_combined_minimum_size()
	var pos := Vector2(rect.end.x + GAP, rect.position.y)
	if pos.x + panel_size.x > screen.x:
		pos.x = rect.position.x - GAP - panel_size.x
	pos.x = clampf(pos.x, 0.0, maxf(0.0, screen.x - panel_size.x))
	pos.y = clampf(pos.y, 0.0, maxf(0.0, screen.y - panel_size.y))
	_panel.position = pos


func _gui_input(event: InputEvent) -> void:
	# A click outside the panel closes the menu.
	var click := event as InputEventMouseButton
	if click and click.pressed:
		close()
		accept_event()


func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.is_action_pressed("release_mouse"):
		close()
		get_viewport().set_input_as_handled()

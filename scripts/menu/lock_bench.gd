class_name LockBench
extends PanelContainer
## Practice locks, off the main menu: either kind (LockpickGame and
## DigilockGame) at any level, with picks to spare. Nothing here touches a run.

signal closed

const PICKS := 10
const KINDS := [
	["TUMBLER LOCKS", "Push the binding pin up to the line and let go.", false],
	["DIGI-LOCKS", "Brake each ring as its glyph comes under the gate.", true],
]

var _result: Label
var _first: Button
var _last: Button
## Over everything else on the menu, whatever order it's in the tree.
var _over: CanvasLayer
var _pick: LockpickGame
var _hack: DigilockGame


func _ready() -> void:
	add_theme_stylebox_override("panel", MenuStyle.panel_box())
	custom_minimum_size = Vector2(560, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.add_child(MenuStyle.label("LOCK BENCH", 26, MenuStyle.AMBER, 800, 4))
	column.add_child(MenuStyle.label("Practice. Costs nothing, opens nothing.", 13, MenuStyle.STEEL_DIM))
	for kind: Array in KINDS:
		var space := MarginContainer.new()
		space.add_theme_constant_override("margin_top", 14)
		space.add_child(MenuStyle.label(kind[0], 15, MenuStyle.STEEL, 700, 3))
		column.add_child(space)
		column.add_child(MenuStyle.label(kind[1], 12, MenuStyle.STEEL_DIM))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		column.add_child(row)
		for level in [1, 2, 3]:
			var button := _button("LEVEL %d" % level, _try.bind(kind[2], level))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(button)
			if _first == null:
				_first = button
	_result = MenuStyle.label(" ", 14, MenuStyle.STEEL, 600)
	column.add_child(_result)
	var back := _button("BACK", close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(back)


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	MenuStyle.style_panel_button(button)
	button.pressed.connect(action)
	return button


func open() -> void:
	_result.text = " "
	show()
	_first.grab_focus.call_deferred()


func close() -> void:
	hide()
	closed.emit()


func _try(digital: bool, level: int) -> void:
	if _over == null:
		_over = CanvasLayer.new()
		add_child(_over)
		_pick = LockpickGame.new()
		_pick.finished.connect(_done)
		_over.add_child(_pick)
		_hack = DigilockGame.new()
		_hack.finished.connect(_done)
		_over.add_child(_hack)
	_last = get_viewport().gui_get_focus_owner() as Button
	if _last:
		_last.release_focus()
	if digital:
		_hack.start(level, "Practice lock")
		return
	var bag := Inventory.new()
	bag.add("lockpick", PICKS)
	_pick.start(level, bag, "Practice lock")


func _done(success: bool) -> void:
	_result.text = "Open. Nicely done." if success else "Still locked. Have another go."
	_result.add_theme_color_override("font_color", MenuStyle.AMBER if success else MenuStyle.STEEL)
	if _last:
		_last.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("release_mouse")):
		get_viewport().set_input_as_handled()
		close()

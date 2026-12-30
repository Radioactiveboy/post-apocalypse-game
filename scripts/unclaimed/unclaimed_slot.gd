class_name UnclaimedSlot
extends PanelContainer
## An evidence pocket with one dead hand's thing in it, for UnclaimedScreen
## and UnclaimedBook: its picture if you've found it, a smudge if not.

signal picked(id: String)

var id := ""

var _picture: TextureRect


func _init(item: String, side: float) -> void:
	id = item
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_picture = TextureRect.new()
	_picture.texture = UnclaimedKit.picture(id)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	show_found(false)


func show_found(found: bool, lit := false) -> void:
	_picture.modulate = Color.WHITE if found else Color(0.0, 0.0, 0.0, 0.32)
	var edge := UnclaimedKit.SODIUM if lit else Color(0.36, 0.25, 0.14) if found else Color(0.22, 0.17, 0.11)
	add_theme_stylebox_override("panel", UiStyle.box(Color(0.11, 0.08, 0.055, 0.96) if found else Color(0.2, 0.155, 0.1, 0.5), edge, 2 if lit else 1, 1, 4.0))
	tooltip_text = UnclaimedFiles.item(id)["name"] if found else "Not found"


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(id)

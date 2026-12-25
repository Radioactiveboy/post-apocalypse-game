class_name GachaSlot
extends PanelContainer
## A square with one gacha toy in it, for GachaScreen and GachaAlbum: its
## picture if you've got it, only its shadow if you haven't, and how many.

signal picked(id: String)

var id := ""

var _picture: TextureRect
var _count: Label
var _small := false


func _init(item: String, side: float) -> void:
	id = item
	_small = side < 80.0
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var stack := Control.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stack)
	_picture = TextureRect.new()
	_picture.texture = GachaKit.picture(id)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_picture)
	_count = GachaKit.label("", 11 if _small else 15, GachaKit.YELLOW, 6)
	_count.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_count.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_count.offset_right = -6.0
	_count.offset_bottom = -2.0
	stack.add_child(_count)
	if not _small:
		var tier := GachaKit.label(GachaKit.stars(id), 11, GachaSets.rarity(id)["color"], 5)
		tier.position = Vector2(8.0, 4.0)
		stack.add_child(tier)


func show_count(count: int, lit := false) -> void:
	_picture.modulate = Color.WHITE if count > 0 else Color(0.0, 0.0, 0.0, 0.75)
	_count.text = "x%d" % count if count > 1 else ""
	var tone: Color = GachaSets.SETS[GachaSets.set_of(id)]["tone"]
	var style := UiStyle.box(tone.darkened(0.45) if count > 0 else Color(0.2, 0.16, 0.2, 0.95), GachaKit.YELLOW if lit else tone.lightened(0.1) if count > 0 else Color(0.25, 0.2, 0.25), 3 if lit else 1 if _small else 2, 6 if _small else 12, 0.0)
	add_theme_stylebox_override("panel", style)
	tooltip_text = GachaSets.item(id)["name"] if count > 0 else "Not found yet"


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(id)

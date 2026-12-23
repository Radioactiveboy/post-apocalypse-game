class_name GunSight
extends CanvasLayer
## With a gun in hand: a crosshair that opens out as the shots would, and the
## rounds in it and the backpack, bottom right. Call bind() with the player.

const LIME := Color(0.66, 1.0, 0.24)
const LOW := Color(1.0, 0.5, 0.16)
const BAD := Color(0.95, 0.24, 0.18)
const HIT_TIME := 0.18
## The most rounds drawn as ticks in a row.
const ROW := 12
const TICK := Vector2(5.0, 15.0)

var _player: Node3D
var _gun: Gun
var _cross: Control
var _plate: PanelContainer
var _name: Label
var _count: Label
var _spare: Label
var _ticks: Control
var _hit_left := 0.0


func _ready() -> void:
	layer = 2
	_cross = Control.new()
	_cross.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.draw.connect(_draw_cross)
	add_child(_cross)
	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.04, 0.82)
	style.border_color = Color(0.32, 0.45, 0.16)
	style.set_border_width_all(1)
	style.border_width_right = 3
	style.set_corner_radius_all(2)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 7.0
	_plate.add_theme_stylebox_override("panel", style)
	_plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(column)
	_name = _text("", 11, MenuStyle.STEEL)
	column.add_child(_name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	_ticks = Control.new()
	_ticks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticks.draw.connect(_draw_ticks)
	row.add_child(_ticks)
	_count = _text("", 22, LIME)
	row.add_child(_count)
	_spare = _text("", 12, MenuStyle.STEEL)
	row.add_child(_spare)
	visible = false


func bind(player: Node3D, gun: Gun) -> void:
	_player = player
	_gun = gun
	gun.changed.connect(_refresh)
	gun.landed.connect(func(_target: Node3D, _damage: float) -> void: _hit_left = HIT_TIME)
	_refresh()


func _refresh() -> void:
	visible = _gun.gun != ""
	if not visible:
		return
	var def: Dictionary = Guns.DEFS[_gun.gun]
	_name.text = Items.display_name(_gun.gun).to_upper()
	_count.text = "%d" % _gun.rounds()
	_count.add_theme_color_override("font_color", _color())
	_spare.text = "/ %d" % _gun.spare()
	if _gun.rounds() == 0 and not _gun.is_reloading():
		_spare.text += "   [R]" if _gun.spare() > 0 else "   EMPTY"
	var held: int = def["magazine"]
	var rows := ceili(float(held) / ROW)
	_ticks.custom_minimum_size = Vector2(mini(held, ROW) * (TICK.x + 2.0), rows * (TICK.y / rows + 2.0))
	_ticks.queue_redraw()
	# Shrinks back round fewer words.
	_plate.reset_size()


func _color() -> Color:
	var held: int = Guns.DEFS[_gun.gun]["magazine"]
	if _gun.rounds() == 0:
		return BAD
	return LOW if _gun.rounds() <= held / 4 else LIME


func _process(delta: float) -> void:
	if not visible or _gun == null:
		return
	_hit_left = maxf(_hit_left - delta, 0.0)
	_cross.visible = not _player.get("input_locked") and not (_player.get("stats") as SurvivalStats).dead
	_cross.queue_redraw()
	if _gun.is_reloading():
		_ticks.queue_redraw()


func _draw_ticks() -> void:
	if _gun == null or _gun.gun == "":
		return
	var held: int = Guns.DEFS[_gun.gun]["magazine"]
	var rows := ceili(float(held) / ROW)
	var tick := Vector2(TICK.x, TICK.y / rows)
	var filled := _gun.rounds()
	var coming := filled
	if _gun.is_reloading():
		coming = filled + 1 if Guns.DEFS[_gun.gun].has("by_shell") else int(_gun.reload_progress() * held)
	for i in held:
		var at := Vector2(i % ROW * (tick.x + 2.0), i / ROW * (tick.y + 2.0))
		var color := Color(_color(), 1.0 if i < filled else 0.15)
		if i >= filled and i < coming:
			color = Color(LIME, 0.5)
		_ticks.draw_rect(Rect2(at, tick), color)


func _draw_cross() -> void:
	var view := _cross.size
	var middle := view / 2.0
	# As wide as the shots go, at this field of view.
	var camera := get_viewport().get_camera_3d()
	var half_view := deg_to_rad(camera.fov if camera else 75.0) / 2.0
	var gap := 3.0 + tan(deg_to_rad(_gun.spread())) / tan(half_view) * middle.y
	var alpha := 0.95 if _gun.is_up() else 0.5
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_cross.draw_line(middle + way * (gap - 1.0), middle + way * (gap + 9.0), Color(0, 0, 0, alpha * 0.6), 4.0)
		_cross.draw_line(middle + way * gap, middle + way * (gap + 8.0), Color(0.93, 0.96, 0.88, alpha), 2.0)
	_cross.draw_circle(middle, 1.5, Color(LIME, alpha))
	if _hit_left > 0.0:
		for way: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_cross.draw_line(middle + way * 6.0, middle + way * 12.0, Color(1.0, 0.35, 0.2, _hit_left / HIT_TIME), 2.0)


func _text(text: String, size: int, color: Color) -> Label:
	var label := MenuStyle.label(text, size, color, 700, 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

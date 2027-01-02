class_name EvidenceCard
extends CanvasLayer
## EVIDENCE FOUND, on the right: what the piece is, what it shows, how
## many that makes, and the key that opens the journal on it. Evidence calls
## announce(). Waits for conversations and menus to finish, and for the
## card before it.

const SOUND := "res://assets/audio/ui/confirm.ogg"
const COLOR := Color(0.45, 0.85, 0.95)
const WIDE := 300.0
const RISE := 0.35
const LEAST := 6.0
## Off the bottom: over the ammunition, and clear of what people are saying.
const CLEAR := 205.0

var _player: Node3D
var _waiting: Array = []
var _time := -1.0
var _lasts := LEAST
var _plate: PanelContainer
var _count: Label
var _title: Label
var _shows: Label
var _sound: AudioStreamPlayer


func _ready() -> void:
	layer = 2
	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.045, 0.055, 0.93)
	style.border_color = COLOR
	style.set_border_width_all(1)
	style.border_width_left = 4
	style.set_corner_radius_all(2)
	style.set_content_margin_all(12.0)
	style.content_margin_left = 16.0
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 10
	_plate.add_theme_stylebox_override("panel", style)
	_plate.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate.visible = false
	add_child(_plate)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	_plate.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var kind := MenuStyle.label("EVIDENCE FOUND", 11, COLOR, 700, 3)
	kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(kind)
	_count = MenuStyle.label("", 11, COLOR, 700, 1)
	top.add_child(_count)
	_title = MenuStyle.label("", 16, UiStyle.TEXT, 700, 0)
	_shows = UiStyle.label("", 15, UiStyle.TEXT)
	for label: Label in [_title, _shows]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = WIDE
		column.add_child(label)
	column.add_child(UiStyle.label("[J]  Read it in your journal", 12, UiStyle.TEXT_DIM))
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.volume_db = -4.0
	if ResourceLoader.exists(SOUND):
		_sound.stream = load(SOUND)
	add_child(_sound)


func bind(player: Node3D) -> void:
	_player = player


## `piece` is one of Evidence.DEFS; `so_far` how many that makes.
func announce(piece: Dictionary, so_far: int) -> void:
	_waiting.append([piece, so_far])


func _process(delta: float) -> void:
	if _player and bool(_player.get("input_locked")):
		_plate.visible = false
		return
	if _time < 0.0:
		if not _waiting.is_empty():
			_begin(_waiting.pop_front())
		return
	_time += delta
	_plate.visible = _time < _lasts
	if not _plate.visible:
		_time = -1.0
		return
	var share := minf(ease(clampf(_time / RISE, 0.0, 1.0), 0.3), clampf((_lasts - _time) / RISE, 0.0, 1.0))
	_plate.modulate.a = share
	_plate.reset_size()
	var view := _plate.get_viewport_rect().size
	_plate.position = view - _plate.size - Vector2(16.0 - 40.0 * (1.0 - share), CLEAR)


func _begin(entry: Array) -> void:
	var piece: Dictionary = entry[0]
	_time = 0.0
	_count.text = "%d OF %d" % [entry[1], Evidence.DEFS.size()]
	_title.text = piece["title"]
	_shows.text = "It shows: " + String(piece["shows"])
	_lasts = maxf(LEAST, 2.0 + _shows.text.length() / 16.0)
	_sound.play()

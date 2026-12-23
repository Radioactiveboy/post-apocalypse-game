class_name HaulCounter
extends CanvasLayer
## The shift's tally while you're down an ore drive: which drive it is, a
## square for every piece of the quota, and how much of that's been strange.
## Under the quest tracker's corner, and gone when the drive is.

const SIZE := Vector2(268.0, 92.0)
const PIP := 22.0
const GAP := 7.0

var drive := ""

var _panel: Control
var _shown := 0
var _flash := 0.0


func _ready() -> void:
	layer = 2
	_panel = Control.new()
	_panel.custom_minimum_size = SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_panel.draw.connect(_draw_panel)
	_shown = DagboreShift.mined()


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
	# Out of the way of a cutscene, a conversation or a menu.
	_panel.visible = player != null and not player.get("input_locked") or _flash > 0.0
	if DagboreShift.mined() != _shown:
		_shown = DagboreShift.mined()
		_flash = 1.0
	if _flash > 0.0 or _panel.visible:
		_flash = maxf(_flash - delta * 1.4, 0.0)
		_panel.queue_redraw()


func _draw_panel() -> void:
	var font := MenuStyle.font(800)
	var quota := DagboreShift.QUOTA
	var full := _shown >= quota
	_panel.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.03, 0.025, 0.02, 0.72))
	_panel.draw_rect(Rect2(0.0, 0.0, 4.0, SIZE.y), DagboreEmblem.EMBER)
	_panel.draw_string(font, Vector2(16.0, 22.0), drive.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 24.0, 14, DagboreEmblem.HORN_COLOR)
	for i in quota:
		var spot := Rect2(16.0 + i * (PIP + GAP), 33.0, PIP, PIP)
		if i < _shown:
			var lit := _flash if i == _shown - 1 else 0.0
			_panel.draw_rect(spot, DagboreEmblem.EMBER.lerp(Color.WHITE, lit * 0.7))
		_panel.draw_rect(spot, DagboreEmblem.BRONZE, false, 1.5)
	var words := "ORE  %d / %d" % [_shown, quota]
	if full:
		words = "QUOTA MET. CAGE UP WHEN YOU'RE READY" if _shown == quota else "QUOTA MET.  %d OVER" % (_shown - quota)
	_panel.draw_string(font, Vector2(16.0, 78.0), words, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 20.0, 12, Color(0.62, 0.95, 0.6) if full else Color(0.85, 0.78, 0.66))

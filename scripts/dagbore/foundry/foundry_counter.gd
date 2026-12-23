class_name FoundryCounter
extends CanvasLayer
## The shift's tally on the foundry floor: which heat it is, how far through
## its four jobs, and what's on the pallets against the quota. Gone when the
## floor is.

const SIZE := Vector2(268.0, 112.0)
const JOBS: Array[String] = ["BLAST", "SKIM", "POUR", "STACK"]
const DONE := Color(0.62, 0.95, 0.6)

var _panel: Control


func _ready() -> void:
	layer = 2
	_panel = Control.new()
	_panel.custom_minimum_size = SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_panel.draw.connect(_draw_panel)


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
	# Out of the way of a job, a conversation or a menu.
	_panel.visible = player != null and not player.get("input_locked")
	_panel.queue_redraw()


func _draw_panel() -> void:
	var font := MenuStyle.font(800)
	var done := FoundryShift.flag("foundry_done")
	var step := FoundryShift.step()
	_panel.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.03, 0.025, 0.02, 0.72))
	_panel.draw_rect(Rect2(0.0, 0.0, 4.0, SIZE.y), DagboreEmblem.EMBER)
	var head := "SHIFT OVER. SEE KOLVANE" if done else "HEAT %d OF %d" % [FoundryShift.number("foundry_heat") + 1, FoundryShift.HEATS]
	if FoundryShift.flag("foundry_paid"):
		head = "SHIFT OVER. GO HOME"
	_panel.draw_string(font, Vector2(16.0, 22.0), head, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 24.0, 14, DagboreEmblem.HORN_COLOR)
	for i in JOBS.size():
		var spot := Rect2(16.0 + i * 61.0, 33.0, 55.0, 20.0)
		var now := not done and i == step
		if done or i < step:
			_panel.draw_rect(spot, DagboreEmblem.BRONZE_DARK)
		elif now:
			_panel.draw_rect(spot, DagboreEmblem.EMBER)
		_panel.draw_rect(spot, DagboreEmblem.BRONZE, false, 1.5)
		_panel.draw_string(font, spot.position + Vector2(0.0, 14.5), JOBS[i], HORIZONTAL_ALIGNMENT_CENTER, spot.size.x, 10, Color(0.08, 0.05, 0.03) if now else Color(0.85, 0.78, 0.66))
	var stacked := FoundryShift.number("foundry_stacked")
	var most := FoundryShift.HEATS * PourGame.MOULDS
	for i in most:
		var pip := Rect2(16.0 + i * 24.0, 64.0, 18.0, 12.0)
		if i < stacked:
			_panel.draw_rect(pip, DONE if stacked >= FoundryShift.QUOTA else DagboreEmblem.EMBER)
		_panel.draw_rect(pip, DagboreEmblem.BRONZE, false, 1.5)
	# Where the quota is.
	var mark := 16.0 + FoundryShift.QUOTA * 24.0 - 3.0
	_panel.draw_line(Vector2(mark, 60.0), Vector2(mark, 80.0), Color.WHITE, 2.0)
	var words := "CASTINGS  %d / %d" % [stacked, FoundryShift.QUOTA]
	_panel.draw_string(font, Vector2(16.0, 98.0), words + ("  QUOTA MET" if stacked >= FoundryShift.QUOTA else ""), HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - 20.0, 12, DONE if stacked >= FoundryShift.QUOTA else Color(0.85, 0.78, 0.66))

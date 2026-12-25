class_name FoundryCounter
extends CanvasLayer
## The shift's tally on the foundry floor, cast in iron: which heat it is, how
## far through its four jobs, and the castings on the pallets, glowing, against
## the quota. After each heat a docket's slapped down beside it with how the
## four jobs went. Gone when the floor is.

const SIZE := Vector2(268.0, 188.0)
const DOCKET := Vector2(268.0, 176.0)
const DOCKET_TIME := 7.0

var _panel: Control
## How the last heat went: [grade, words] for each job. Empty once it's gone.
var _docket: Array = []
var _docket_heat := 0
var _docket_age := 0.0
var _time := 0.0
## Stacked castings as shown: they arrive one at a time, hot.
var _shown := -1.0


static func find(tree: SceneTree) -> FoundryCounter:
	return tree.get_first_node_in_group("foundry_counter") as FoundryCounter if tree else null


func _ready() -> void:
	add_to_group("foundry_counter")
	layer = 2
	_panel = Control.new()
	_panel.custom_minimum_size = SIZE
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	_panel.draw.connect(_draw_panel)


## Puts down the docket for heat `heat`: [grade 0 to 1, words] a job.
func show_docket(heat: int, jobs: Array) -> void:
	_docket = jobs
	_docket_heat = heat
	_docket_age = 0.0


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
	# Out of the way of a job, a conversation or a menu.
	_panel.visible = player != null and not player.get("input_locked")
	if not _panel.visible:
		return
	_time += delta
	var stacked := float(FoundryShift.number("foundry_stacked"))
	_shown = stacked if _shown < 0.0 or _shown > stacked else minf(_shown + delta * 5.0, stacked)
	if not _docket.is_empty():
		_docket_age += delta
		if _docket_age >= DOCKET_TIME:
			_docket.clear()
	_panel.queue_redraw()


func _draw_panel() -> void:
	FoundryArt.sharpness = 1.0
	var done := FoundryShift.flag("foundry_done")
	var step := int(FoundryShift.step())
	FoundryArt.plate(_panel, Rect2(Vector2.ZERO, SIZE), 14.0)
	DagboreEmblem.draw_badge(_panel, Vector2(38.0, 34.0), 13.0, _time * 0.3)
	var head := "SHIFT OVER" if done else "HEAT %d OF %d" % [FoundryShift.number("foundry_heat") + 1, FoundryShift.HEATS]
	var under := ("GO HOME" if FoundryShift.flag("foundry_paid") else "SEE KOLVANE") if done else "NUMBER TWO LINE"
	FoundryArt.cast(_panel, Vector2(152.0, 33.0), head, 18, FoundryArt.BRASS, 2)
	FoundryArt.centred(_panel, Vector2(152.0, 48.0), under, 9, Color(FoundryArt.ENAMEL, 0.6), 700, 2)
	# The four jobs on a pipe that runs hot as far as you've got.
	_panel.draw_line(Vector2(40.0, 80.0), Vector2(228.0, 80.0), Color(0.04, 0.03, 0.03), 9.0)
	var along := 188.0 if done else 188.0 * step / 3.0
	if along > 0.0:
		_panel.draw_line(Vector2(40.0, 80.0), Vector2(40.0 + along, 80.0), FoundryArt.heat_color(0.62 + 0.05 * sin(_time * 4.0)), 5.0)
	for i in 4:
		var at := Vector2(40.0 + i * 62.67, 80.0)
		var now := not done and i == step
		var past := done or i < step
		if now:
			FoundryArt.halo(_panel, at, 17.0, DagboreEmblem.EMBER, 2.0 + sin(_time * 4.0))
		_panel.draw_circle(at, 18.0, FoundryArt.BRASS if now else FoundryArt.BRASS_DARK, true, -1.0, true)
		_panel.draw_circle(at, 15.5, FoundryArt.heat_color(0.55) if now else (Color(0.3, 0.13, 0.05) if past else Color(0.06, 0.05, 0.045)), true, -1.0, true)
		FoundryArt.job_icon(_panel, i, at, 10.0, FoundryArt.INK if now else (FoundryArt.heat_color(0.7) if past else Color(0.42, 0.36, 0.3)))
	# Two pallets, five to a pile.
	var stacked := FoundryShift.number("foundry_stacked")
	for i in FoundryShift.HEATS * PourGame.MOULDS:
		var pile := i / PourGame.MOULDS
		var row := i % PourGame.MOULDS
		var box := Rect2(26.0 + pile * 72.0, 160.0 - (row + 1) * 10.5, 60.0, 9.5)
		if i < ceili(_shown):
			FoundryArt.ingot(_panel, box, 0.25 + 0.75 * clampf(_shown - i, 0.0, 1.0) * (0.35 if i < stacked - 1 else 0.6 + 0.1 * sin(_time * 3.0)))
		else:
			_panel.draw_rect(box, Color(0.5, 0.42, 0.33, 0.35), false, 1.0)
		if i == FoundryShift.QUOTA - 1:
			_panel.draw_line(Vector2(box.position.x - 6.0, box.position.y), Vector2(box.end.x + 6.0, box.position.y), Color.WHITE, 2.0)
	for pile in 2:
		_panel.draw_rect(Rect2(22.0 + pile * 72.0, 161.0, 68.0, 5.0), Color(0.42, 0.29, 0.17))
	var met := stacked >= FoundryShift.QUOTA
	FoundryArt.drums(_panel, Vector2(210.0, 130.0), stacked, 2, 22)
	FoundryArt.centred(_panel, Vector2(210.0, 163.0), "QUOTA MET" if met else "OF %d WANTED" % FoundryShift.QUOTA, 9, FoundryArt.GOOD if met else FoundryArt.ENAMEL, 800, 1)
	if not _docket.is_empty():
		_draw_docket()


func _draw_docket() -> void:
	var shown := ease(clampf(_docket_age / 0.35, 0.0, 1.0), 0.25) * (1.0 - smoothstep(DOCKET_TIME - 0.5, DOCKET_TIME, _docket_age))
	_panel.draw_set_transform(Vector2(SIZE.x / 2.0 + (1.0 - shown) * 340.0, SIZE.y + 24.0 + DOCKET.y / 2.0), -0.03 + (1.0 - shown) * 0.3)
	var sheet := Rect2(-DOCKET / 2.0, DOCKET)
	FoundryArt.paper(_panel, sheet)
	var ink := FoundryArt.INK
	var bold := MenuStyle.font(900, 1)
	FoundryArt.write(_panel, bold, sheet.position + Vector2(16.0, 26.0), "HEAT %d DOCKET" % _docket_heat, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	_panel.draw_line(sheet.position + Vector2(14.0, 34.0), sheet.position + Vector2(DOCKET.x - 14.0, 34.0), ink, 2.0)
	for i in _docket.size():
		var y := sheet.position.y + 54.0 + i * 27.0
		var grade: float = _docket[i][0]
		FoundryArt.job_icon(_panel, i, Vector2(sheet.position.x + 26.0, y), 9.0, ink)
		FoundryArt.write(_panel, bold, Vector2(sheet.position.x + 44.0, y + 1.0), StationGame.JOBS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
		FoundryArt.write(_panel, MenuStyle.font(600), Vector2(sheet.position.x + 44.0, y + 12.0), _docket[i][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(ink, 0.7))
		for k in 3:
			var at := Vector2(sheet.end.x - 76.0 + k * 24.0, y + 2.0)
			_panel.draw_arc(at, 8.0, 0.0, TAU, 20, Color(ink, 0.35), 1.5, true)
			# Stamped one after another as it lands.
			var landed := clampf((_docket_age - 0.5 - i * 0.22 - k * 0.07) / 0.12, 0.0, 1.0)
			if k < StationGame.studs(grade) and landed > 0.0:
				_panel.draw_circle(at, 7.0 * lerpf(2.0, 1.0, landed), Color(FoundryArt.STAMP_RED, landed), true, -1.0, true)
				FoundryArt.mark(_panel, at, true, 4.0, Color(FoundryArt.PAPER, landed), 2.0)
	_panel.draw_set_transform(Vector2.ZERO)

class_name ResidentsSlip
extends CanvasLayer
## The job you've got from the Residents' Association, as a paper slip on the
## right of the screen under the quest tracker, with a box to tick for each
## thing to do, and a green marker over the nearest of them. It keeps out of
## the way while a menu or a conversation is up.

const TINT := Color(0.5, 1.1, 0.75)
const TOP := 150.0

var _panel: PanelContainer
var _title: Label
var _goal: Label
var _ticks: Control
var _marker: QuestTracker.WaypointMarker
var _player: Node3D


func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_marker = QuestTracker.WaypointMarker.new()
	_marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.modulate = TINT
	root.add_child(_marker)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := UiStyle.box(Color(0.80, 0.74, 0.58, 0.94), Color(0.23, 0.38, 0.31), 0, 1, 10.0)
	paper.border_width_left = 5
	paper.shadow_color = Color(0, 0, 0, 0.45)
	paper.shadow_size = 5
	_panel.add_theme_stylebox_override("panel", paper)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	_panel.offset_top = TOP
	_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(column)
	_title = _label("", 15, ResidentsKit.SIGN_FONT, Color(0.17, 0.3, 0.24))
	column.add_child(_title)
	_goal = _label("", 15, ResidentsKit.HAND_FONT, Color(0.16, 0.11, 0.08))
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal.custom_minimum_size.x = 220
	column.add_child(_goal)
	_ticks = Control.new()
	_ticks.custom_minimum_size.y = 20
	_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticks.draw.connect(_draw_ticks)
	column.add_child(_ticks)
	refresh()


static func _label(words: String, size: int, font: String, color: Color) -> Label:
	var label := UiStyle.label(words, size, color)
	label.add_theme_font_override("font", load(font))
	return label


func refresh() -> void:
	if _title == null:
		return
	var job := ResidentsErrands.job()
	if job.is_empty():
		return
	var def: Dictionary = ResidentsErrands.KINDS[job["kind"]]
	_title.text = "町内会  " + String(def["title"])
	if ResidentsErrands.is_ready():
		_goal.text = "Done. Back to window 1 for %d Kin" % int(job["kin"])
	elif job.has("item"):
		_goal.text = "Bring %s to window 1" % ResidentsErrands.wanted(job)
	else:
		_goal.text = def["goal"]
	_ticks.visible = not (job["places"] as Array).is_empty()
	_ticks.queue_redraw()
	_panel.reset_size()


func _draw_ticks() -> void:
	var job := ResidentsErrands.job()
	if job.is_empty():
		return
	for i in (job["places"] as Array).size():
		var box := Rect2(2.0 + i * 24.0, 3.0, 14.0, 14.0)
		_ticks.draw_rect(box, Color(0.16, 0.11, 0.08), false, 1.5)
		if i < (job["done"] as Array).size():
			_ticks.draw_polyline(PackedVector2Array([box.position + Vector2(2, 7), box.position + Vector2(6, 12), box.position + Vector2(17, -3)]), Color(0.66, 0.13, 0.09), 2.5, true)


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
	var shown := not ResidentsErrands.job().is_empty() and not _busy()
	_panel.visible = shown
	_marker.visible = false
	var camera := get_viewport().get_camera_3d()
	if not shown or camera == null:
		return
	var errands := get_parent() as ResidentsErrands
	var target := Vector3.INF
	for point in errands.targets():
		if _player.global_position.distance_squared_to(point) < _player.global_position.distance_squared_to(target):
			target = point
	if target != Vector3.INF:
		_aim(camera, target)


## As QuestTracker: held to the screen's edge, with an arrow, when it's off it.
func _aim(camera: Camera3D, target: Vector3) -> void:
	var distance := _player.global_position.distance_to(target)
	if distance < QuestTracker.ARRIVE_DISTANCE:
		return
	var view := get_viewport().get_visible_rect().size
	var behind := camera.is_position_behind(target)
	var point := camera.unproject_position(target)
	if behind:
		point = view - point
	var bounds := Rect2(Vector2.ONE * QuestTracker.EDGE_MARGIN, view - Vector2.ONE * QuestTracker.EDGE_MARGIN * 2.0)
	var direction := Vector2.ZERO
	if behind or not bounds.has_point(point):
		var offset := point - view / 2.0
		if offset.length_squared() < 1.0:
			offset = Vector2(0, 1)
		var half := bounds.size / 2.0
		direction = offset.normalized()
		point = view / 2.0 + offset * minf(half.x / maxf(absf(offset.x), 0.001), half.y / maxf(absf(offset.y), 0.001))
	_marker.visible = true
	_marker.set_target(point, direction, distance)


func _busy() -> bool:
	if _player == null or bool(_player.get("input_locked")) or (_player.get("stats") as SurvivalStats).dead:
		return true
	var loader := get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	return loader != null and loader.current != "megablock"

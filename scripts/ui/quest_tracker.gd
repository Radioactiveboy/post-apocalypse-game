class_name QuestTracker
extends CanvasLayer
## The quest call to action on screen (see QuestLog):
## - a banner across the upper middle of the screen when a quest starts or
##   moves on, with a low brass sting;
## - the current quest and its objective in the top right, under the Kin;
## - a waypoint diamond over where the objective is, with the distance, held
##   to the screen edge (with an arrow) when it's off screen.
## - Quest Complete when one is finished (QuestComplete); the tracker then
##   goes back to the last quest still under way, or away.
## Call bind() with the player and their QuestLog; whoever drives a quest
## says where its objective is with set_waypoint().

const STING := "res://assets/audio/ui/quest_update.ogg"
const STING_DB := -4.0
## Seconds the banner stays up, between fading in and out.
const BANNER_HOLD := 4.5
## How big the banner's title is, and the most room it gets before it's made
## smaller.
const BANNER_TITLE := 34
const BANNER_WIDE := 640.0
const BRASS := Color(0.9, 0.7, 0.32)
## The waypoint goes when you're this close (m).
const ARRIVE_DISTANCE := 3.0
## Margin from the screen edge for a waypoint that's off screen.
const EDGE_MARGIN := 56.0

var _player: Node3D
var _quests: QuestLog
var _quest_id := ""
## Quests under way, the one last touched at the end.
var _recent: Array[String] = []
## Quest id -> where its objective is, in world space.
var _waypoints := {}
## Quest id -> the area to show it in, if it isn't the megablock.
var _areas := {}
var _complete: QuestComplete
var _tracker: PanelContainer
var _tracker_title: Label
var _tracker_objective: Label
var _banner: Control
var _banner_kind: Label
var _banner_title: Label
var _banner_objective: Label
var _banner_tween: Tween
var _marker: WaypointMarker
var _sound: AudioStreamPlayer


func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_marker = WaypointMarker.new()
	_marker.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_marker)

	_build_tracker(root)
	_build_banner(root)

	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.volume_db = STING_DB
	add_child(_sound)

	_complete = QuestComplete.new()
	_complete.name = "QuestComplete"
	add_child(_complete)


## Where `quest_id`'s objective is (a Vector3, world space), or null for
## nowhere in particular. Shown while it's the quest on screen. `area` is the
## AreaLoader area the place is in: the quest and its marker only show there.
func set_waypoint(quest_id: String, position: Variant, area := "megablock") -> void:
	_areas[quest_id] = area
	if position == null:
		_waypoints.erase(quest_id)
	else:
		_waypoints[quest_id] = position


func bind(player: Node3D, quests: QuestLog) -> void:
	_player = player
	_quests = quests
	_complete.bind(player)
	quests.updated.connect(_on_updated)
	quests.completed.connect(_on_completed)
	for id in quests.active():
		_show_quest(id)


func _process(_delta: float) -> void:
	_update_marker()


## Hides the tracker and waypoint while a menu, a conversation or a loading
## screen has the player, they're dead, or the quest is in another area.
func _player_busy() -> bool:
	if _player == null:
		return true
	if bool(_player.get("input_locked")):
		return true
	var stats := _player.get("stats") as SurvivalStats
	if stats and stats.dead:
		return true
	var loader := get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	return loader != null and loader.current != String(_areas.get(_quest_id, "megablock"))


func _update_marker() -> void:
	var busy := _player_busy()
	_tracker.visible = _quest_id != "" and not busy
	var camera := get_viewport().get_camera_3d()
	var waypoint: Variant = _waypoints.get(_quest_id)
	if busy or waypoint == null or camera == null:
		_marker.visible = false
		return
	var target: Vector3 = waypoint
	var distance := _player.global_position.distance_to(target)
	if distance < ARRIVE_DISTANCE:
		_marker.visible = false
		return
	_marker.visible = true
	var view := get_viewport().get_visible_rect().size
	var behind := camera.is_position_behind(target)
	var point := camera.unproject_position(target)
	if behind:
		# Mirror it, so the edge arrow points the way to turn.
		point = view - point
	var bounds := Rect2(Vector2.ONE * EDGE_MARGIN, view - Vector2.ONE * EDGE_MARGIN * 2.0)
	var on_screen := not behind and bounds.has_point(point)
	var direction := Vector2.ZERO
	if not on_screen:
		var center := view / 2.0
		var offset := point - center
		if behind and offset.length_squared() < 1.0:
			offset = Vector2(0, 1)
		# Push it out along its direction from the centre to the edge.
		var half := bounds.size / 2.0
		var scale_to_edge := minf(half.x / maxf(absf(offset.x), 0.001), half.y / maxf(absf(offset.y), 0.001))
		direction = offset.normalized()
		point = center + offset * scale_to_edge
	_marker.set_target(point, direction, distance)


func _on_updated(quest_id: String, started: bool) -> void:
	if _quests.is_complete(quest_id):
		return
	_show_quest(quest_id)
	_show_banner("NEW QUEST" if started else "QUEST UPDATED", _quests.title(quest_id), _quests.objective(quest_id))


func _on_completed(quest_id: String) -> void:
	_recent.erase(quest_id)
	_waypoints.erase(quest_id)
	if _quest_id == quest_id:
		if _recent.is_empty():
			_quest_id = ""
		else:
			_show_quest(_recent[-1])
	if _banner_tween:
		_banner_tween.kill()
	_banner.visible = false
	var rewards := _quests.rewards(quest_id).duplicate()
	rewards.append("+%d XP" % Progression.XP_REWARDS["quest_stage"])
	_complete.announce(_quests.title(quest_id), _quests.objective(quest_id), rewards)


func _show_quest(quest_id: String) -> void:
	_recent.erase(quest_id)
	_recent.append(quest_id)
	_quest_id = quest_id
	_tracker_title.text = _quests.title(quest_id).to_upper()
	_tracker_objective.text = _quests.objective(quest_id)
	# A brass flash on the panel as it changes.
	_tracker.modulate = Color(1.6, 1.35, 0.8)
	create_tween().tween_property(_tracker, "modulate", Color.WHITE, 1.2)


func _show_banner(kind: String, title: String, objective: String) -> void:
	# One piece of news at a time.
	while _complete.is_busy():
		await _complete.finished
	_banner_kind.text = kind
	_banner_title.text = title.to_upper()
	var wide := _banner_title.get_theme_font("font").get_string_size(_banner_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, BANNER_TITLE).x
	_banner_title.add_theme_font_size_override("font_size", mini(BANNER_TITLE, int(BANNER_TITLE * BANNER_WIDE / maxf(wide, 1.0))))
	_banner_objective.text = objective
	if _banner_tween:
		_banner_tween.kill()
	_banner.visible = true
	_banner.modulate.a = 0.0
	_banner.pivot_offset = _banner.size / 2.0
	_banner.scale = Vector2(1.08, 1.08)
	_banner_tween = create_tween()
	_banner_tween.set_parallel()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.5)
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_banner_tween.chain().tween_interval(BANNER_HOLD)
	_banner_tween.chain().tween_property(_banner, "modulate:a", 0.0, 0.9)
	_banner_tween.chain().tween_callback(func() -> void: _banner.visible = false)
	if ResourceLoader.exists(STING):
		_sound.stream = load(STING)
		_sound.play()


# --- Layout ----------------------------------------------------------------

## Top right, under the Kin counter: the quest's name over its objective, on
## a dark plate with a brass edge like the Kin's.
func _build_tracker(root: Control) -> void:
	_tracker = PanelContainer.new()
	_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.04, 0.78)
	style.border_color = Color(0.45, 0.34, 0.16)
	style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.content_margin_left = 12.0
	style.content_margin_right = 14.0
	style.content_margin_top = 7.0
	style.content_margin_bottom = 8.0
	_tracker.add_theme_stylebox_override("panel", style)
	_tracker.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	_tracker.offset_top = 62.0
	_tracker.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_tracker.visible = false
	root.add_child(_tracker)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tracker.add_child(column)
	_tracker_title = MenuStyle.label("", 12, BRASS, 700, 3)
	_tracker_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	column.add_child(_tracker_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var bullet := Control.new()
	bullet.custom_minimum_size = Vector2(10, 18)
	bullet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bullet.draw.connect(func() -> void:
		var c := Vector2(5, 9)
		bullet.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]), BRASS))
	row.add_child(bullet)
	_tracker_objective = UiStyle.label("", 15, UiStyle.TEXT)
	_tracker_objective.add_theme_color_override("font_outline_color", Color.BLACK)
	_tracker_objective.add_theme_constant_override("outline_size", 3)
	_tracker_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tracker_objective.custom_minimum_size.x = 230
	row.add_child(_tracker_objective)


## Across the upper middle: a dark band that fades out at the ends, the kind
## of quest change in small amber caps, the name large between brass rules,
## and the objective under it.
func _build_banner(root: Control) -> void:
	_banner = Control.new()
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.anchor_top = 0.2
	_banner.anchor_bottom = 0.2
	_banner.offset_left = -360.0
	_banner.offset_right = 360.0
	_banner.offset_top = 0.0
	_banner.offset_bottom = 132.0
	_banner.visible = false
	root.add_child(_banner)

	var band := TextureRect.new()
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
	fade.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.03, 0.025, 0.02, 0.78), Color(0.03, 0.025, 0.02, 0.78), Color(0, 0, 0, 0)])
	var band_texture := GradientTexture2D.new()
	band_texture.gradient = fade
	band_texture.width = 256
	band_texture.height = 4
	band.texture = band_texture
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.set_anchors_preset(Control.PRESET_FULL_RECT)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(band)

	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(column)

	_banner_kind = MenuStyle.label("", 13, MenuStyle.AMBER, 600, 6)
	_banner_kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_banner_kind)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 18)
	title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title_row)
	title_row.add_child(_rule(true))
	_banner_title = MenuStyle.label("", BANNER_TITLE, UiStyle.TEXT, 800, 6)
	_banner_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_banner_title.add_theme_constant_override("shadow_offset_y", 2)
	title_row.add_child(_banner_title)
	title_row.add_child(_rule(false))

	_banner_objective = UiStyle.label("", 17, UiStyle.TEXT)
	_banner_objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_objective.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner_objective.add_theme_constant_override("outline_size", 4)
	column.add_child(_banner_objective)


## A brass rule that fades toward the outside, with a diamond on its inner end.
func _rule(left: bool) -> Control:
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(90, 34)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func() -> void:
		var y := rule.size.y / 2.0
		var inner := rule.size.x - 6.0 if left else 6.0
		var outer := 0.0 if left else rule.size.x
		var steps := 12
		for i in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			var x0 := lerpf(outer, inner, t0)
			var x1 := lerpf(outer, inner, t1)
			rule.draw_line(Vector2(x0, y), Vector2(x1, y), Color(BRASS, t1 * 0.9), 2.0)
		var d := Vector2(inner, y)
		rule.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -5), d + Vector2(5, 0), d + Vector2(0, 5), d + Vector2(-5, 0)]), BRASS))
	return rule


## The waypoint itself: a brass diamond with a dark centre and the distance
## under it, gently pulsing. At the screen edge it grows an arrow pointing
## the way to go.
class WaypointMarker:
	extends Control

	var _point := Vector2.ZERO
	var _direction := Vector2.ZERO
	var _distance := 0.0
	var _time := 0.0
	var _font: Font

	func _ready() -> void:
		_font = MenuStyle.font(700, 1)

	func set_target(point: Vector2, direction: Vector2, distance: float) -> void:
		_point = point
		_direction = direction
		_distance = distance
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta

	func _draw() -> void:
		var pulse := 0.5 + 0.5 * sin(_time * 3.0)
		var size := 9.0 + pulse * 1.5
		var outline := PackedVector2Array([_point + Vector2(0, -size), _point + Vector2(size, 0), _point + Vector2(0, size), _point + Vector2(-size, 0), _point + Vector2(0, -size)])
		var glow := Color(QuestTracker.BRASS, 0.18 + 0.12 * pulse)
		draw_circle(_point, size + 7.0, glow)
		draw_colored_polygon(outline.slice(0, 4), Color(0.05, 0.04, 0.03, 0.75))
		draw_polyline(outline, QuestTracker.BRASS, 2.5, true)
		draw_circle(_point, 2.5, QuestTracker.BRASS)
		if _direction != Vector2.ZERO:
			var tip := _point + _direction * (size + 14.0)
			var side := _direction.orthogonal() * 6.0
			var base := _point + _direction * (size + 5.0)
			draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), QuestTracker.BRASS)
		var text := "%d m" % roundi(_distance)
		var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 13)
		var at := _point + Vector2(-text_size.x / 2.0, size + 20.0)
		if _direction.y > 0.5:
			# On the bottom edge: put the distance above instead.
			at.y = _point.y - size - 10.0
		draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.9))
		draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiStyle.TEXT)

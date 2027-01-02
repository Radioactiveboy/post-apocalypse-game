class_name QuestTracker
extends CanvasLayer
## The quest call to action on screen (see QuestLog):
## - a banner across the upper middle of the screen when a quest starts or
##   moves on, with a low brass sting;
## - the current quest (QuestLog.current()) in the top right, under the Kin: how
##   far along it is, its objective, how to do it and where, and, if it's
##   somewhere else, which way to go first. With others under way, K goes on to
##   the next of them;
## - a waypoint diamond over where the objective is, with the distance, held
##   to the screen edge (with an arrow) when it's off screen. If it's in another
##   area the diamond's on the way there (WayThere);
## - a CHOOSE marker on everyone you could take a decision to, with what may
##   come of it once you're near (set_choices()).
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
## Anything that's up to you.
const CHOOSE := Color(0.45, 0.85, 0.95)
const TEXT_WIDE := 248.0
## The waypoint goes when you're this close (m).
const ARRIVE_DISTANCE := 3.0
## Close enough (m) to read what may come of choosing somebody.
const READ_DISTANCE := 14.0
## Seconds between looks at which way to go.
const LOOK_EVERY := 1.0
## Margin from the screen edge for a waypoint that's off screen.
const EDGE_MARGIN := 56.0

var _player: Node3D
var _quests: QuestLog
var _quest_id := ""
## Another quest that's just started or moved on: K goes there first.
var _offered := ""
## Quest id -> where its objective is, in world space.
var _waypoints := {}
## Quest id -> the area that's in, if it isn't the megablock.
var _areas := {}
## Quest id -> the people or places it could be taken to (set_choices()).
var _choices := {}
## What's marked for the quest on screen: [{"at", "tag", "name", "outcome"}].
var _marks: Array[Dictionary] = []
var _look_in := 0.0
var _complete: QuestComplete
var _tracker: PanelContainer
var _tracker_column: VBoxContainer
var _tracker_title: Label
var _tracker_bar: QuestsPage.Progress
var _tracker_keys: Label
var _tracker_objective: Label
var _tracker_hint: Label
var _tracker_way: Label
var _tracker_count: Label
var _tracker_options: VBoxContainer
var _banner: Control
var _banner_kind: Label
var _banner_title: Label
var _banner_objective: Label
var _banner_tween: Tween
## One for each of _marks, and spares.
var _markers: Array[WaypointMarker] = []
var _marker_root: Control
var _sound: AudioStreamPlayer


func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_marker_root = Control.new()
	_marker_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marker_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_marker_root)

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
## AreaLoader area the place is in: from anywhere else, the marker's on the
## way there.
func set_waypoint(quest_id: String, position: Variant, area := "megablock") -> void:
	if _areas.get(quest_id) != area or (position == null) != (not _waypoints.has(quest_id)):
		_look_in = 0.0
	_areas[quest_id] = area
	if position == null:
		_waypoints.erase(quest_id)
	else:
		_waypoints[quest_id] = position


## Instead of one waypoint, several people or places any of which will do.
## Each is {"name", "area", "at" (world space, or null if it isn't loaded)},
## and, for a decision (QuestLog's "options"), "outcome". [] for none.
func set_choices(quest_id: String, choices: Array) -> void:
	if (_choices.get(quest_id, []) as Array).size() != choices.size():
		_look_in = 0.0
	if choices.is_empty():
		_choices.erase(quest_id)
	else:
		_choices[quest_id] = choices


func bind(player: Node3D, quests: QuestLog) -> void:
	_player = player
	_quests = quests
	_complete.bind(player)
	quests.updated.connect(_on_updated)
	quests.completed.connect(_on_completed)
	quests.tracked.connect(func(_id: String) -> void: _show_current())
	_show_current()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("next_quest") and not event.is_echo() and _tracker.visible and _quests.active().size() > 1:
		if _quests.is_active(_offered):
			_quests.track(_offered)
		else:
			_quests.track_next()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	var busy := _player_busy()
	_tracker.visible = _quest_id != "" and not busy
	_marker_root.visible = _tracker.visible
	# The banner has the same news, bigger: one at a time.
	_marker_root.modulate.a = move_toward(_marker_root.modulate.a, 0.0 if _banner.visible and _banner.modulate.a > 0.5 else 1.0, delta * 3.0)
	_tracker_column.modulate.a = _marker_root.modulate.a
	_tracker.self_modulate.a = _marker_root.modulate.a
	if not _tracker.visible:
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_find_way()
	_follow()
	_place_markers()


## Hides the tracker and waypoints while a menu, a conversation or a loading
## screen has the player, or they're dead.
func _player_busy() -> bool:
	if _player == null or bool(_player.get("input_locked")):
		return true
	var stats := _player.get("stats") as SurvivalStats
	return stats != null and stats.dead


func _loader() -> AreaLoader:
	return get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader


## Works out what to mark, and says which way to go if it's in another area.
func _find_way() -> void:
	_marks.clear()
	var loader := _loader()
	var here := loader.current if loader else "megablock"
	var ways: PackedStringArray = []
	if _choices.has(_quest_id):
		# Everyone through the same door is on the one marker.
		var through := {}
		for k in (_choices[_quest_id] as Array).size():
			var choice: Dictionary = _choices[_quest_id][k]
			var tag := "CHOOSE" if choice.has("outcome") else "EITHER"
			if choice["area"] == here:
				_marks.append({"choice": k, "at": choice["at"], "tag": tag, "name": choice["name"], "outcome": choice.get("outcome", "")})
				continue
			var way := WayThere.next(loader, choice["area"])
			if way.is_empty() or way["at"] == null:
				continue
			var others: String = choice["name"]
			if through.has(way["text"]):
				through[way["text"]]["name"] += ", " + others
				continue
			through[way["text"]] = {"at": way["at"], "tag": tag, "name": others, "outcome": way["text"], "way": true}
			_marks.append(through[way["text"]])
	else:
		var area := String(_areas.get(_quest_id, here))
		if area != here and loader:
			var way := WayThere.next(loader, area)
			if not way.is_empty():
				ways.append(way["text"])
				_marks.append({"at": way["at"], "tag": "", "name": "", "outcome": ""})
		elif _waypoints.has(_quest_id):
			_marks.append({"at": _waypoints[_quest_id], "tag": "", "name": "", "outcome": "", "here": true})
	_tracker_way.text = "\n".join(ways)
	_tracker_way.visible = not ways.is_empty()
	var found := Evidence.found().size()
	_tracker_count.visible = _quest_id == Evidence.CASE and found > 0
	_tracker_count.text = "EVIDENCE  %d OF %d   [J]" % [found, Evidence.DEFS.size()]
	_tracker.reset_size()


## Keeps up with whoever's being pointed at.
func _follow() -> void:
	for mark in _marks:
		if mark.has("choice"):
			var choices: Array = _choices.get(_quest_id, [])
			mark["at"] = choices[mark["choice"]]["at"] if mark["choice"] < choices.size() else null
		elif mark.has("here"):
			mark["at"] = _waypoints.get(_quest_id)


func _place_markers() -> void:
	while _markers.size() < _marks.size():
		var marker := WaypointMarker.new()
		marker.set_anchors_preset(Control.PRESET_FULL_RECT)
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_marker_root.add_child(marker)
		_markers.append(marker)
	var camera := get_viewport().get_camera_3d()
	# The nearest gets the room it wants; the others keep clear of it.
	var order := range(_marks.size())
	order.sort_custom(func(a: int, b: int) -> bool: return _distance(_marks[a]) < _distance(_marks[b]))
	var middle := (get_viewport().get_visible_rect().size.x - Nameplates.CLOCK_SIZE.x) / 2.0
	var placed: Array[Rect2] = [_tracker.get_global_rect(), Rect2(Vector2.ZERO, Nameplates.CARD_CORNER), Rect2(Vector2(middle, 0.0), Nameplates.CLOCK_SIZE)]
	for k in _markers.size():
		_markers[k].visible = false
	for k: int in order:
		if camera and _marks[k]["at"] != null:
			_place(_markers[k], _marks[k], camera, placed, k == order[0])


func _distance(mark: Dictionary) -> float:
	return INF if mark["at"] == null else _player.global_position.distance_to(mark["at"])


func _place(marker: WaypointMarker, mark: Dictionary, camera: Camera3D, placed: Array[Rect2], nearest: bool) -> void:
	var target: Vector3 = mark["at"]
	var distance := _player.global_position.distance_to(target)
	if distance < ARRIVE_DISTANCE and mark["tag"] == "":
		return
	marker.visible = true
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
	marker.say(mark["tag"], mark["name"], mark["outcome"] if mark.has("way") or (nearest and on_screen and distance < READ_DISTANCE) else "")
	if mark["tag"] != "":
		# All of it on the screen, and clear of the others.
		var box := marker.bounds()
		var from := Vector2(8.0, 8.0) - box.position
		point = point.clamp(from, (view - Vector2(8.0, 8.0) - box.end).max(from))
		for attempt in 8:
			var hit := placed.filter(func(other: Rect2) -> bool: return other.intersects(Rect2(point + box.position, box.size)))
			if hit.is_empty():
				break
			point.y = (hit[0] as Rect2).end.y + 4.0 - box.position.y
		placed.append(Rect2(point + box.position, box.size))
	marker.set_target(point, direction, distance)


func _on_updated(quest_id: String, started: bool) -> void:
	if _quests.is_complete(quest_id):
		return
	_show_current()
	var kind := "NEW QUEST" if started else "QUEST UPDATED"
	if not _quests.options(quest_id).is_empty():
		kind = "YOUR CHOICE"
	var place := _quests.place(quest_id)
	var words := _quests.objective(quest_id) + ("\n" + place if place != "" else "")
	if quest_id != _quest_id:
		_offered = quest_id
		words += "\n[K] switch to it. Your current quest is still %s" % _quests.title(_quest_id)
	_show_banner(kind, _quests.title(quest_id), words)


func _on_completed(quest_id: String) -> void:
	_waypoints.erase(quest_id)
	_choices.erase(quest_id)
	_show_current()
	if _banner_tween:
		_banner_tween.kill()
	_banner.visible = false
	var rewards := _quests.rewards(quest_id).duplicate()
	rewards.append("+%d XP" % Progression.XP_REWARDS["quest_stage"])
	_complete.announce(_quests.title(quest_id), _quests.objective(quest_id), rewards)


func _show_current() -> void:
	var quest_id := _quests.current()
	_quest_id = quest_id
	_offered = ""
	if quest_id == "":
		return
	var others := _quests.active().size() - 1
	_tracker_keys.text = "[O] ALL QUESTS" if others == 0 else "[K] NEXT OF %d QUESTS   [O] ALL" % (others + 1)
	_tracker_bar.show_far(_quests.progress(quest_id))
	_tracker_title.text = _quests.title(quest_id).to_upper()
	_tracker_objective.text = _quests.objective(quest_id)
	_tracker_hint.text = _quests.hint(quest_id)
	_tracker_hint.visible = _tracker_hint.text != ""
	for child in _tracker_options.get_children():
		_tracker_options.remove_child(child)
		child.queue_free()
	var options := _quests.options(quest_id)
	_tracker_options.visible = not options.is_empty()
	if _tracker_options.visible:
		_tracker_options.add_child(MenuStyle.label("CHOOSE ONE   [O] DETAILS", 10, CHOOSE, 700, 2))
	for option: Dictionary in options:
		var line := UiStyle.label("%s: %s" % [option["who"], option["short"]], 13)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = TEXT_WIDE
		_tracker_options.add_child(line)
	_tracker_way.visible = false
	_look_in = 0.0
	_tracker.reset_size()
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
	_banner.offset_bottom = 132.0 + 27.0 * maxi(objective.count("\n") - 1, 0)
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
	_tracker_column = column
	_tracker_title = MenuStyle.label("", 12, BRASS, 700, 3)
	_tracker_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_tracker_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tracker_title.custom_minimum_size.x = TEXT_WIDE
	column.add_child(_tracker_title)
	_tracker_bar = QuestsPage.Progress.new([0, 1], BRASS, 3.0)
	column.add_child(_tracker_bar)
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
	_tracker_objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_tracker_objective)
	_tracker_hint = UiStyle.label("", 13, Color(0.74, 0.7, 0.62))
	_tracker_way = UiStyle.label("", 13, BRASS)
	_tracker_count = MenuStyle.label("", 10, EvidenceCard.COLOR, 700, 1)
	for label: Label in [_tracker_hint, _tracker_way, _tracker_count]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = TEXT_WIDE
		label.visible = false
		column.add_child(label)
	_tracker_options = VBoxContainer.new()
	_tracker_options.add_theme_constant_override("separation", 2)
	_tracker_options.visible = false
	column.add_child(_tracker_options)
	_tracker_keys = MenuStyle.label("", 9, UiStyle.TEXT_DIM, 600, 1)
	column.add_child(_tracker_keys)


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
	_banner_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner_objective.custom_minimum_size.x = 600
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
## the way to go. With a tag (CHOOSE) it's blue, and has a plate over it with
## who that is and, close to, what may come of it.
class WaypointMarker:
	extends Control

	const OUTCOME_WIDE := 250.0

	var _point := Vector2.ZERO
	var _direction := Vector2.ZERO
	var _distance := 0.0
	var _time := 0.0
	var _font: Font
	var _tag := ""
	var _name := ""
	var _outcome := ""
	## The plate, round the point.
	var _plate := Rect2()

	func _ready() -> void:
		_font = MenuStyle.font(700, 1)

	func say(tag: String, who: String, outcome: String) -> void:
		if tag == _tag and who == _name and outcome == _outcome:
			return
		_tag = tag
		_name = who
		_outcome = outcome
		_plate = Rect2()
		if tag == "":
			return
		var words := UiStyle.title_font()
		var wide := maxf(_font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, words.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
		var tall := 36.0
		if outcome != "":
			wide = maxf(wide, minf(OUTCOME_WIDE, ThemeDB.fallback_font.get_string_size(outcome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 2.0))
			tall += ThemeDB.fallback_font.get_multiline_string_size(outcome, HORIZONTAL_ALIGNMENT_LEFT, wide, 13).y + 6.0
		var all := Vector2(wide + 20.0, tall + 6.0)
		_plate = Rect2(Vector2(-all.x / 2.0, -all.y - 20.0), all)

	## Everything it draws, round the point.
	func bounds() -> Rect2:
		return _plate.merge(Rect2(-20.0, -20.0, 40.0, 56.0))

	func _draw_plate(color: Color) -> void:
		var rect := Rect2(_point + _plate.position, _plate.size)
		draw_rect(rect, Color(0.03, 0.045, 0.055, 0.88))
		draw_rect(Rect2(rect.position, Vector2(3.0, rect.size.y)), color)
		var at := rect.position + Vector2(11.0, 15.0)
		draw_string(_font, at, _tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, color)
		draw_string(UiStyle.title_font(), at + Vector2(0.0, 18.0), _name, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiStyle.TEXT)
		if _outcome != "":
			draw_multiline_string(ThemeDB.fallback_font, at + Vector2(0.0, 38.0), _outcome, HORIZONTAL_ALIGNMENT_LEFT, _plate.size.x - 20.0, 13, -1, Color(0.8, 0.8, 0.76))

	func set_target(point: Vector2, direction: Vector2, distance: float) -> void:
		_point = point
		_direction = direction
		_distance = distance
		queue_redraw()

	func _process(delta: float) -> void:
		_time += delta

	func _draw() -> void:
		var color := QuestTracker.BRASS if _tag == "" else QuestTracker.CHOOSE
		var pulse := 0.5 + 0.5 * sin(_time * 3.0)
		var size := 9.0 + pulse * 1.5
		var outline := PackedVector2Array([_point + Vector2(0, -size), _point + Vector2(size, 0), _point + Vector2(0, size), _point + Vector2(-size, 0), _point + Vector2(0, -size)])
		var glow := Color(color, 0.18 + 0.12 * pulse)
		draw_circle(_point, size + 7.0, glow)
		draw_colored_polygon(outline.slice(0, 4), Color(0.05, 0.04, 0.03, 0.75))
		draw_polyline(outline, color, 2.5, true)
		draw_circle(_point, 2.5, color)
		if _direction != Vector2.ZERO:
			var tip := _point + _direction * (size + 14.0)
			var side := _direction.orthogonal() * 6.0
			var base := _point + _direction * (size + 5.0)
			draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), color)
		var text := "%d m" % roundi(_distance)
		var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, 13)
		var at := _point + Vector2(-text_size.x / 2.0, size + 20.0)
		if _direction.y > 0.5 and _tag == "":
			# On the bottom edge: put the distance above instead.
			at.y = _point.y - size - 10.0
		draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.9))
		draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiStyle.TEXT)
		if _tag != "":
			_draw_plate(color)

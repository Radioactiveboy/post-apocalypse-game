class_name QuestComplete
extends CanvasLayer
## QUEST COMPLETE, across the upper half of the screen: a dark band wipes
## open, a brass seal is stamped down in the middle of it with a ring of
## sparks, and the quest's name, what came of it and what you got for it
## come up underneath. QuestTracker calls announce().
##
## It waits its turn: nothing shows while a conversation or a menu has the
## player, and finishing two quests at once shows them one after the other.

## The last one waiting has gone.
signal finished

const SOUND := "res://assets/audio/ui/quest_complete.ogg"
const SOUND_DB := -3.0
## Seconds: when the seal lands (the sound is made to match), when it starts
## to go, and when it's gone.
const STAMP := 0.42
const LEAVE := 5.6
const GONE := 6.3
const BRASS := QuestTracker.BRASS
const PALE := Color(1.0, 0.9, 0.62)
const SEAL_RADIUS := 44.0
const SEAL_Y := 66.0
const SIZE := Vector2(860.0, 340.0)
const SPARKS := 46

var _player: Node3D
var _waiting: Array[Dictionary] = []
var _time := -1.0
var _stamped := false
var _root: Control
var _art: Control
var _kind: Label
var _title: Label
var _outcome: Label
var _rewards: HBoxContainer
var _sound: AudioStreamPlayer
## Each spark: [direction, speed, size, life].
var _sparks: Array = []


func _ready() -> void:
	layer = 4
	_build()
	set_process(false)


func bind(player: Node3D) -> void:
	_player = player


func announce(title: String, outcome: String, rewards: Array) -> void:
	_waiting.append({"title": title, "outcome": outcome, "rewards": rewards})
	set_process(true)


## True from announce() until the last one has gone.
func is_busy() -> bool:
	return _time >= 0.0 or not _waiting.is_empty()


func _process(delta: float) -> void:
	if _time < 0.0:
		if not _player_free():
			return
		_begin(_waiting.pop_front())
		return
	_time += delta
	if not _stamped and _time >= STAMP:
		_stamped = true
	_pose()
	if _time < GONE:
		return
	_time = -1.0
	_root.visible = false
	if _waiting.is_empty():
		set_process(false)
		finished.emit()


func _player_free() -> bool:
	if _player == null:
		return true
	var stats := _player.get("stats") as SurvivalStats
	return not bool(_player.get("input_locked")) and not (stats and stats.dead)


func _begin(news: Dictionary) -> void:
	_time = 0.0
	_stamped = false
	_title.text = String(news["title"]).to_upper()
	_outcome.text = news["outcome"]
	for child in _rewards.get_children():
		child.free()
	for reward: String in news["rewards"]:
		_rewards.add_child(_chip(reward))
	_sparks.clear()
	for i in SPARKS:
		var angle := randf() * TAU
		_sparks.append([Vector2(cos(angle), sin(angle) * 0.75), randf_range(110.0, 420.0), randf_range(1.0, 2.6), randf_range(0.5, 1.5)])
	_root.visible = true
	_pose()
	if ResourceLoader.exists(SOUND):
		_sound.stream = load(SOUND)
		_sound.play()


# --- Movement -----------------------------------------------------------------

## Sets everything out as it is at `_time`.
func _pose() -> void:
	var leaving := 1.0 - _ease_in(LEAVE, GONE)
	_root.modulate.a = leaving
	# The seal's landing knocks everything down a touch.
	var knock := maxf(_time - STAMP, 0.0)
	_root.position.y = (5.0 * exp(-knock * 11.0) * cos(knock * 46.0) if _stamped else 0.0) - 14.0 * (1.0 - leaving)
	_rise(_kind, 0.55, 0.0)
	_rise(_title, 0.72, 12.0)
	_rise(_outcome, 0.95, 10.0)
	var chips := _rewards.get_children()
	for i in chips.size():
		var chip := chips[i] as Control
		var at := 1.3 + i * 0.17
		var shown := _ease_out(at, at + 0.35)
		chip.modulate = Color(1.0, 1.0, 1.0, shown).lerp(Color(1.7, 1.5, 1.0, shown), maxf(1.0 - (_time - at) / 0.6, 0.0))
		chip.pivot_offset = chip.size / 2.0
		chip.scale = Vector2.ONE * lerpf(1.1, 1.0, shown)
	_art.queue_redraw()


func _rise(label: Label, at: float, from: float) -> void:
	var shown := _ease_out(at, at + 0.5)
	label.modulate.a = shown
	label.position.y = float(label.get_meta("y")) + from * (1.0 - shown)


func _ease_out(from: float, to: float) -> float:
	return 1.0 - pow(1.0 - clampf((_time - from) / (to - from), 0.0, 1.0), 3.0)


func _ease_in(from: float, to: float) -> float:
	return pow(clampf((_time - from) / (to - from), 0.0, 1.0), 2.0)


# --- Drawing ------------------------------------------------------------------

func _draw_art() -> void:
	var middle := SIZE.x / 2.0
	var open := _ease_out(0.0, 0.45)
	_draw_band(middle, open)
	var center := Vector2(middle, SEAL_Y)
	# Brass lines run out from the seal either side, thinning as they go.
	var out := _ease_out(STAMP, STAMP + 0.7)
	if out > 0.0:
		for side: float in [-1.0, 1.0]:
			var from := center + Vector2(side * (SEAL_RADIUS + 14.0), 0.0)
			_fading_line(from, from + Vector2(side * 270.0 * out, 0.0), BRASS, 2.0)
			_fading_line(from + Vector2(side * 10.0, 6.0), from + Vector2(side * 180.0 * out, 6.0), Color(BRASS, 0.5), 1.0)
			_diamond(from, 4.5, BRASS)
	if _stamped:
		_draw_burst(center)
	_draw_seal(center)


func _draw_band(middle: float, open: float) -> void:
	var half := SIZE.x / 2.0 * open
	if half < 1.0:
		return
	var dark := Color(0.03, 0.025, 0.02, 0.88)
	var clear := Color(dark, 0.0)
	var top := 22.0
	var bottom := SIZE.y - 14.0
	for side: float in [-1.0, 1.0]:
		var edge := middle + side * half
		var shoulder := middle + side * half * 0.5
		_art.draw_polygon(PackedVector2Array([Vector2(middle, top), Vector2(shoulder, top), Vector2(shoulder, bottom), Vector2(middle, bottom)]), PackedColorArray([dark, dark, dark, dark]))
		_art.draw_polygon(PackedVector2Array([Vector2(shoulder, top), Vector2(edge, top), Vector2(edge, bottom), Vector2(shoulder, bottom)]), PackedColorArray([dark, clear, clear, dark]))
		for y: float in [top, bottom]:
			_fading_line(Vector2(middle, y), Vector2(edge, y), Color(BRASS, 0.55), 1.0)


## A flash, a ring racing outward, and sparks that fall as they die.
func _draw_burst(center: Vector2) -> void:
	var since := _time - STAMP
	var flash := exp(-since * 7.0)
	for i in 5:
		_art.draw_circle(center, SEAL_RADIUS + 12.0 + i * 13.0, Color(PALE, 0.13 * flash))
	var ring := 1.0 - exp(-since * 4.5)
	if ring < 0.985:
		_art.draw_arc(center, SEAL_RADIUS + 130.0 * ring, 0.0, TAU, 72, Color(PALE, 0.7 * (1.0 - ring)), 3.0 * (1.0 - ring) + 0.5, true)
	for spark: Array in _sparks:
		var age: float = since / float(spark[3])
		if age >= 1.0:
			continue
		var way: Vector2 = spark[0]
		var reach: float = spark[1] * (1.0 - exp(-since * 3.0)) / 3.0
		var at := center + way * (SEAL_RADIUS * 0.9 + reach) + Vector2(0.0, 70.0 * since * since)
		var trail := (way * float(spark[1]) * exp(-since * 3.0) + Vector2(0.0, 140.0 * since)) * 0.03
		var color := PALE.lerp(Color(1.0, 0.42, 0.1), age)
		_art.draw_line(at - trail, at, Color(color, 1.0 - age * age), spark[2])


## A cogged brass seal with a tick cut into it, as it falls and once it's
## down. A glint crosses it now and then.
func _draw_seal(center: Vector2) -> void:
	var fall := _ease_in(0.12, STAMP)
	if fall <= 0.0:
		return
	var size := lerpf(2.6, 1.0, fall)
	var turn := lerpf(-0.5, 0.0, fall)
	var alpha := fall
	_art.draw_set_transform(center, turn, Vector2.ONE * size)
	var r := SEAL_RADIUS
	_art.draw_circle(Vector2(0.0, 3.0), r + 3.0, Color(0.0, 0.0, 0.0, 0.55 * alpha))
	var teeth := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		var out := r if i % 4 < 2 else r - 5.0
		teeth.append(Vector2(cos(a), sin(a)) * out)
	_art.draw_colored_polygon(teeth, Color(BRASS.darkened(0.45), alpha))
	_art.draw_circle(Vector2.ZERO, r - 7.0, Color(BRASS, alpha), true, -1.0, true)
	_art.draw_circle(Vector2.ZERO, r - 11.0, Color(BRASS.darkened(0.62), alpha), true, -1.0, true)
	# Lit from above: a bright lip along the top of the rim.
	_art.draw_arc(Vector2.ZERO, r - 8.0, -PI * 0.9, -PI * 0.1, 40, Color(PALE, 0.9 * alpha), 2.0, true)
	for i in 24:
		var a := TAU * i / 24.0
		_art.draw_line(Vector2(cos(a), sin(a)) * (r - 13.0), Vector2(cos(a), sin(a)) * (r - 17.0), Color(BRASS, 0.55 * alpha), 1.5)
	var tick := PackedVector2Array([Vector2(-14.0, 1.0), Vector2(-4.0, 11.0), Vector2(15.0, -11.0)])
	var under := PackedVector2Array([tick[0] + Vector2(0, 2), tick[1] + Vector2(0, 2), tick[2] + Vector2(0, 2)])
	_art.draw_polyline(under, Color(0.0, 0.0, 0.0, 0.6 * alpha), 7.0, true)
	_art.draw_polyline(tick, Color(PALE, alpha), 6.0, true)
	if _stamped:
		var heat := exp(-(_time - STAMP) * 3.0)
		_art.draw_circle(Vector2.ZERO, r - 6.0, Color(1.0, 0.75, 0.35, 0.65 * heat))
		_draw_glint(r - 7.0)
	_art.draw_set_transform(Vector2.ZERO)


func _draw_glint(r: float) -> void:
	var across := fposmod(_time - STAMP - 0.5, 2.4) / 0.55
	if _time < STAMP + 0.5 or across > 1.0:
		return
	var x := lerpf(-r * 1.3, r * 1.3, across)
	# A slanted strip, cut to the circle.
	for i in 9:
		var y := lerpf(-r, r, (i + 0.5) / 9.0)
		var half := sqrt(maxf(r * r - y * y, 0.0))
		var at := x - y * 0.4
		var from := clampf(at - 7.0, -half, half)
		var to := clampf(at + 7.0, -half, half)
		if to > from:
			_art.draw_rect(Rect2(from, y - r / 9.0, to - from, r * 2.0 / 9.0), Color(1.0, 0.97, 0.85, 0.28))


func _fading_line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	_art.draw_polyline_colors(PackedVector2Array([from, from.lerp(to, 0.55), to]), PackedColorArray([color, Color(color, color.a * 0.6), Color(color, 0.0)]), width, true)


func _diamond(at: Vector2, size: float, color: Color) -> void:
	_art.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -size), at + Vector2(size, 0), at + Vector2(0, size), at + Vector2(-size, 0)]), color)


# --- Layout -------------------------------------------------------------------

func _build() -> void:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.anchor_left = 0.5
	holder.anchor_right = 0.5
	holder.anchor_top = 0.14
	holder.anchor_bottom = 0.14
	holder.offset_left = -SIZE.x / 2.0
	holder.offset_right = SIZE.x / 2.0
	holder.offset_bottom = SIZE.y
	add_child(holder)
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.size = SIZE
	_root.visible = false
	holder.add_child(_root)
	_art = Control.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.size = SIZE
	_art.draw.connect(_draw_art)
	_root.add_child(_art)

	_kind = _line(MenuStyle.label("QUEST COMPLETE", 17, MenuStyle.AMBER, 700, 10), 124.0, 24.0)
	_title = _line(MenuStyle.label("", 40, UiStyle.TEXT, 800, 6), 150.0, 54.0)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_title.add_theme_constant_override("shadow_offset_y", 3)
	_outcome = _line(UiStyle.label("", 18, UiStyle.TEXT), 212.0, 28.0)
	_outcome.add_theme_color_override("font_outline_color", Color.BLACK)
	_outcome.add_theme_constant_override("outline_size", 4)

	_rewards = HBoxContainer.new()
	_rewards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rewards.alignment = BoxContainer.ALIGNMENT_CENTER
	_rewards.add_theme_constant_override("separation", 12)
	_rewards.position = Vector2(0.0, 262.0)
	_rewards.size = Vector2(SIZE.x, 36.0)
	_root.add_child(_rewards)

	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.volume_db = SOUND_DB
	add_child(_sound)


func _line(label: Label, y: float, height: float) -> Label:
	label.position = Vector2(0.0, y)
	label.size = Vector2(SIZE.x, height)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_meta("y", y)
	_root.add_child(label)
	return label


## One thing you got, on a small brass-edged plate.
func _chip(text: String) -> Control:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.095, 0.05, 0.92)
	style.border_color = Color(0.6, 0.45, 0.2)
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	plate.add_theme_stylebox_override("panel", style)
	plate.add_child(MenuStyle.label(text, 14, PALE, 600, 1))
	return plate

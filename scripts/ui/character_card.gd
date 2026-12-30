class_name CharacterCard
extends Control
## Top-left HUD card, styled as a hab-block bio-monitor: a scanlined headshot
## of the player beside a big health readout (a number, a status word, a
## segmented bar and a heartbeat trace that races as health falls), with thin
## Food, Water and Stamina gauges underneath. Call bind() with the player's
## stats and set_model() with their model scene and equipment, so worn gear
## shows on the headshot.

const CARD_SIZE := Vector2(344.0, 140.0)
const PORTRAIT_SIZE := 96
const PORTRAIT_POS := Vector2(12.0, 30.0)
## Left edge and width of the readout column beside the portrait.
const COLUMN_X := 122.0
const COLUMN_W := 208.0
const CHAMFER := 14.0

const HEALTH_SEGMENTS := 20
const SEGMENT_GAP := 2.0
const SEGMENT_SLANT := 3.0
const HEALTH_BAR_Y := 58.0
const HEALTH_BAR_H := 15.0
const ECG_Y := 77.0
const ECG_H := 20.0
## How far the heartbeat trace scrolls each second, in pixels.
const ECG_SPEED := 90.0
const GAUGE_Y := 103.0
const GAUGE_STEP := 11.0
const GAUGE_H := 5.0
const GAUGE_LABEL_W := 56.0

const WOUNDED := 0.5
const CRITICAL := 0.25
## Seconds the lost-health ghost holds before it drains down to the bar.
const GHOST_HOLD := 0.45
const GHOST_DRAIN := 0.6

const HEALTH_COLOR := Color(0.93, 0.17, 0.15)
const HEALTH_EMPTY := Color(0.24, 0.05, 0.05, 0.9)
const GHOST_COLOR := Color(1.0, 0.86, 0.62)
const FOOD_COLOR := Color(1.0, 0.66, 0.24)
const WATER_COLOR := Color(0.2, 0.8, 0.95)
const STAMINA_COLOR := Color(0.85, 0.87, 0.8)
const TEXT_COLOR := Color(0.92, 0.93, 0.95)

var _stats: SurvivalStats
var _portrait: CharacterPortrait
var _overlay: Control
## Health and gauges as shown, 0 to 1; the shown health eases toward the real
## value so hits read as a drop rather than a jump.
var _health := 1.0
var _ghost := 1.0
var _ghost_hold := 0.0
var _food := 1.0
var _water := 1.0
var _stamina := 1.0
var _exhausted := false
var _dead := false
## Heartbeat phase in beats, and a clock for blinking and pulsing.
var _beat := 0.0
var _clock := 0.0
## 1 right after a hit, fading to 0: flashes the frame and the headshot.
var _hit := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE

	var frame := Control.new()
	frame.position = PORTRAIT_POS
	frame.size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	_portrait = CharacterPortrait.new()
	# Rendered at twice the shown size so it stays sharp on high-DPI screens.
	_portrait.size = Vector2i(PORTRAIT_SIZE * 2, PORTRAIT_SIZE * 2)
	frame.add_child(_portrait)

	var picture := TextureRect.new()
	picture.texture = _portrait.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)

	# Scanlines, brackets and the hit flash sit over the headshot.
	_overlay = Control.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	frame.add_child(_overlay)


func bind(stats: SurvivalStats) -> void:
	_stats = stats
	stats.changed.connect(_refresh)
	_refresh()
	_health = _stats.health / _stats.max_health
	_ghost = _health


func set_model(model_path: String, equipment: Equipment = null) -> void:
	_portrait.set_model_path(model_path)
	_portrait.set_equipment(equipment)


## Their Wounds show on the headshot too.
func set_wounds_of(who: Node) -> void:
	_portrait.set_wounds_of(who)


## Redraws the headshot. Gear changes already redraw it on their own.
func refresh_portrait() -> void:
	_portrait.refresh()


func _refresh() -> void:
	var health := _stats.health / _stats.max_health
	# A drop bigger than a trickle (starving) counts as a hit.
	if health < _health - 0.01:
		_hit = 1.0
		_ghost = maxf(_ghost, _health)
		_ghost_hold = GHOST_HOLD
	_food = _stats.hunger / SurvivalStats.MAX_VALUE
	_water = _stats.thirst / SurvivalStats.MAX_VALUE
	_stamina = _stats.stamina / SurvivalStats.MAX_VALUE
	_exhausted = _stats.exhausted
	_dead = _stats.dead


func _process(delta: float) -> void:
	_clock += delta
	if _stats:
		var target := _stats.health / _stats.max_health
		_health = move_toward(_health, target, delta * 1.5)
		if _ghost_hold > 0.0:
			_ghost_hold -= delta
		else:
			_ghost = move_toward(_ghost, _health, delta * GHOST_DRAIN)
		_ghost = maxf(_ghost, _health)
	_hit = maxf(_hit - delta * 2.5, 0.0)
	if not _dead:
		_beat += delta * _bpm() / 60.0
	queue_redraw()
	_overlay.queue_redraw()


## Resting pulse when healthy, racing as health runs out.
func _bpm() -> float:
	return lerpf(150.0, 68.0, clampf(_health, 0.0, 1.0))


## 0 to 1, for blinking warnings.
func _pulse(speed: float = 5.0) -> float:
	return 0.5 + 0.5 * sin(_clock * speed)


func _status() -> Array:
	if _dead:
		return ["FLATLINE", HEALTH_COLOR]
	if _health <= CRITICAL:
		return ["CRITICAL", HEALTH_COLOR.lerp(Color.WHITE, 0.4 * _pulse(8.0))]
	if _health <= WOUNDED:
		return ["WOUNDED", MenuStyle.AMBER]
	return ["STABLE", MenuStyle.STEEL]


func _draw() -> void:
	_draw_frame()
	_draw_header()
	_draw_health()
	_draw_ecg()
	_draw_gauge(0, "FOOD", _food, FOOD_COLOR)
	_draw_gauge(1, "WATER", _water, WATER_COLOR)
	var stamina_color := STAMINA_COLOR
	if _exhausted:
		stamina_color = Color(STAMINA_COLOR, 0.45)
	_draw_gauge(2, "STAMINA", _stamina, stamina_color, false)


func _draw_frame() -> void:
	var w := CARD_SIZE.x
	var h := CARD_SIZE.y
	var outline := PackedVector2Array([
		Vector2(0, 0), Vector2(w - CHAMFER, 0), Vector2(w, CHAMFER),
		Vector2(w, h), Vector2(CHAMFER, h), Vector2(0, h - CHAMFER),
	])
	draw_colored_polygon(outline, Color(MenuStyle.PANEL, 0.84))
	var border := MenuStyle.AMBER_DIM
	if _dead or _health <= CRITICAL:
		border = border.lerp(HEALTH_COLOR, 0.35 + 0.65 * _pulse(6.0))
	border = border.lerp(HEALTH_COLOR, _hit)
	var closed := outline.duplicate()
	closed.append(outline[0])
	draw_polyline(closed, border, 1.0)
	# The thick amber spine the menus use, down the left edge.
	draw_line(Vector2(1.5, 0), Vector2(1.5, h - CHAMFER), border, 3.0)
	# Hazard hatching in the bottom-right corner.
	for i in 4:
		var x := w - 10.0 - i * 7.0
		draw_line(Vector2(x, h - 2.0), Vector2(x + 6.0, h - 8.0), Color(MenuStyle.AMBER_DIM, 0.7), 2.0)
	# Header rule.
	draw_line(Vector2(10, 23), Vector2(w - 10, 23), Color(MenuStyle.STEEL_DIM, 0.45), 1.0)
	# Backdrop behind the headshot: dark glass with a faint grid.
	var back := Rect2(PORTRAIT_POS, Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE))
	draw_rect(back, Color(0.07, 0.08, 0.08, 0.95))
	var grid := Color(MenuStyle.AMBER, 0.06)
	for i in range(1, 6):
		var t := PORTRAIT_SIZE * i / 6.0
		draw_line(back.position + Vector2(t, 0), back.position + Vector2(t, PORTRAIT_SIZE), grid)
		draw_line(back.position + Vector2(0, t), back.position + Vector2(PORTRAIT_SIZE, t), grid)


func _draw_header() -> void:
	var small := MenuStyle.font(700, 2)
	var live := MenuStyle.RED if fmod(_clock, 1.2) < 0.7 and not _dead else Color(MenuStyle.RED, 0.25)
	draw_circle(Vector2(16, 13), 3.0, live)
	draw_string(small, Vector2(25, 17), "BIO-MONITOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MenuStyle.AMBER)
	draw_string(MenuStyle.font(500, 1), Vector2(CARD_SIZE.x - 200.0, 17), "HAB CITIZEN 0479-K",
			HORIZONTAL_ALIGNMENT_RIGHT, 180.0, 9, MenuStyle.STEEL_DIM)


func _draw_health() -> void:
	var status := _status()
	draw_string(MenuStyle.font(600, 2), Vector2(COLUMN_X, 38), "HEALTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MenuStyle.STEEL_DIM)
	draw_string(MenuStyle.font(800, 2), Vector2(COLUMN_X, 53), status[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, status[1])

	# Big number, right-aligned, with the max (which levelling raises) after it.
	var number := str(ceili(_stats.health)) if _stats else str(roundi(SurvivalStats.MAX_VALUE))
	var big := MenuStyle.font(800)
	var max_text := "/%d" % roundi(_stats.max_health if _stats else SurvivalStats.MAX_VALUE)
	var max_w := MenuStyle.font(500).get_string_size(max_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var right := COLUMN_X + COLUMN_W
	var number_color: Color = TEXT_COLOR if _health > CRITICAL else status[1]
	number_color = number_color.lerp(HEALTH_COLOR, _hit)
	draw_string(big, Vector2(right - max_w - 2.0 - 90.0, 53), number, HORIZONTAL_ALIGNMENT_RIGHT, 90.0, 28, number_color)
	draw_string(MenuStyle.font(500), Vector2(right - max_w, 53), max_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MenuStyle.STEEL_DIM)

	# Slanted segments: the bright part is health, the pale part what was just
	# lost, the dark part empty.
	var seg_w := (COLUMN_W - SEGMENT_SLANT - SEGMENT_GAP * (HEALTH_SEGMENTS - 1)) / HEALTH_SEGMENTS
	var fill := HEALTH_COLOR
	if _health <= CRITICAL and not _dead:
		fill = fill.lerp(Color(1.0, 0.55, 0.5), 0.45 * _pulse(8.0))
	for i in HEALTH_SEGMENTS:
		var x := COLUMN_X + i * (seg_w + SEGMENT_GAP)
		var lo := float(i) / HEALTH_SEGMENTS
		var hi := float(i + 1) / HEALTH_SEGMENTS
		_draw_segment(x, seg_w, 1.0, HEALTH_EMPTY)
		var ghost_part := clampf((_ghost - lo) / (hi - lo), 0.0, 1.0)
		if ghost_part > 0.0:
			_draw_segment(x, seg_w, ghost_part, GHOST_COLOR)
		var part := clampf((_health - lo) / (hi - lo), 0.0, 1.0)
		if part > 0.0:
			_draw_segment(x, seg_w, part, fill)
	# Quarter ticks under the bar.
	for q in range(1, 4):
		var tx := COLUMN_X + COLUMN_W * q / 4.0
		draw_line(Vector2(tx, HEALTH_BAR_Y + HEALTH_BAR_H + 1.0), Vector2(tx, HEALTH_BAR_Y + HEALTH_BAR_H + 3.0), MenuStyle.STEEL_DIM)


## One slanted bar segment, filled from the left by part (0 to 1).
func _draw_segment(x: float, w: float, part: float, color: Color) -> void:
	var top := HEALTH_BAR_Y
	var bottom := HEALTH_BAR_Y + HEALTH_BAR_H
	var fw := w * part
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + SEGMENT_SLANT, top), Vector2(x + SEGMENT_SLANT + fw, top),
		Vector2(x + fw, bottom), Vector2(x, bottom),
	]), color)


## A scrolling heartbeat trace that speeds up as health falls, and flatlines
## at death.
func _draw_ecg() -> void:
	var rect := Rect2(COLUMN_X, ECG_Y, COLUMN_W, ECG_H)
	draw_rect(rect, Color(0.0, 0.0, 0.0, 0.35))
	draw_line(Vector2(rect.position.x, rect.get_center().y), Vector2(rect.end.x, rect.get_center().y), Color(HEALTH_COLOR, 0.12))
	var color := HEALTH_COLOR if _health > CRITICAL or _dead else HEALTH_COLOR.lerp(Color.WHITE, 0.3 * _pulse(8.0))
	var beats_per_px := _bpm() / 60.0 / ECG_SPEED
	var amplitude := ECG_H * 0.46 * lerpf(0.6, 1.0, clampf(_health * 2.0, 0.0, 1.0))
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var step := 2.0
	var count := int(COLUMN_W / step)
	for i in count + 1:
		var px := i * step
		var y := 0.0
		if not _dead:
			y = _ecg_wave(fposmod(_beat - (COLUMN_W - px) * beats_per_px, 1.0))
		points.append(Vector2(rect.position.x + px, rect.get_center().y - y * amplitude))
		# Fades from the tail to the bright head on the right.
		colors.append(Color(color, 0.15 + 0.85 * pow(float(i) / count, 1.2)))
	draw_polyline_colors(points, colors, 2.0, true)
	draw_circle(points[points.size() - 1], 2.0, Color(1.0, 0.8, 0.75))


## Height of one heartbeat at a point through it (0 to 1): a small P bump,
## the sharp QRS spike, then a rounded T wave.
static func _ecg_wave(f: float) -> float:
	if f < 0.12:
		return 0.15 * sin(f / 0.12 * PI)
	if f < 0.2:
		return 0.0
	if f < 0.23:
		return -0.25 * (f - 0.2) / 0.03
	if f < 0.27:
		return lerpf(-0.25, 1.0, (f - 0.23) / 0.04)
	if f < 0.31:
		return lerpf(1.0, -0.45, (f - 0.27) / 0.04)
	if f < 0.35:
		return lerpf(-0.45, 0.0, (f - 0.31) / 0.04)
	if f < 0.5:
		return 0.0
	if f < 0.68:
		return 0.3 * sin((f - 0.5) / 0.18 * PI)
	return 0.0


## A thin labelled gauge; its label blinks red when it runs low.
func _draw_gauge(row: int, label: String, value: float, color: Color, warn: bool = true) -> void:
	var y := GAUGE_Y + row * GAUGE_STEP
	var label_color := MenuStyle.STEEL_DIM
	if warn and value <= CRITICAL:
		label_color = HEALTH_COLOR if fmod(_clock, 0.8) < 0.5 else MenuStyle.STEEL_DIM
	draw_string(MenuStyle.font(600, 1), Vector2(COLUMN_X, y + GAUGE_H + 1.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, label_color)
	var bar := Rect2(COLUMN_X + GAUGE_LABEL_W, y, COLUMN_W - GAUGE_LABEL_W, GAUGE_H)
	draw_rect(bar, Color(color, 0.14))
	if value > 0.0:
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(value, 0.0, 1.0), bar.size.y)), color)
	# Notches every tenth, cut into the bar.
	for n in range(1, 10):
		var nx := bar.position.x + bar.size.x * n / 10.0
		draw_line(Vector2(nx, y), Vector2(nx, y + GAUGE_H), Color(0.0, 0.0, 0.0, 0.6), 1.0)


func _draw_overlay() -> void:
	var s := float(PORTRAIT_SIZE)
	# Monitor scanlines.
	for y in range(0, PORTRAIT_SIZE, 3):
		_overlay.draw_line(Vector2(0, y + 0.5), Vector2(s, y + 0.5), Color(0.0, 0.0, 0.0, 0.18))
	# Bottom shade, so the headshot sits into the frame.
	var shade := PackedVector2Array([Vector2(0, s * 0.7), Vector2(s, s * 0.7), Vector2(s, s), Vector2(0, s)])
	_overlay.draw_polygon(shade, PackedColorArray([
		Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55),
	]))
	# Red wash on a hit, and a slow red throb while critical or dead.
	var red := _hit * 0.45
	if _dead:
		red = maxf(red, 0.4)
	elif _health <= CRITICAL:
		red = maxf(red, 0.12 + 0.12 * _pulse(6.0))
	if red > 0.0:
		_overlay.draw_rect(Rect2(0, 0, s, s), Color(HEALTH_COLOR, red))
	# Amber corner brackets.
	var c := MenuStyle.AMBER
	var l := 11.0
	var e := s - 1.0
	for corner: Vector2 in [Vector2(1, 1), Vector2(e, 1), Vector2(1, e), Vector2(e, e)]:
		var dx := l if corner.x < s * 0.5 else -l
		var dy := l if corner.y < s * 0.5 else -l
		_overlay.draw_line(corner, corner + Vector2(dx, 0), c, 2.0)
		_overlay.draw_line(corner, corner + Vector2(0, dy), c, 2.0)
	if _dead:
		_overlay.draw_string(MenuStyle.font(800, 2), Vector2(0, s * 0.55), "NO SIGNAL",
				HORIZONTAL_ALIGNMENT_CENTER, s, 11, Color.WHITE)

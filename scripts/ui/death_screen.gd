class_name DeathScreen
extends Control
## Shown when the player dies, styled as the bio-monitor losing its signal:
## the world drains to a grey, red-vignetted, scanlined feed with a burst of
## static, then a gunmetal card flickers in with a glitching FLATLINE, the
## last heartbeat running out into a flat trace, what killed you and how long
## you lasted. After PROMPT_DELAY the prompts fade in: start again, or
## load the last save if this run has one.
## Call bind() with the player's stats.

## Seconds after death before the player can start again.
const PROMPT_DELAY := 1.8
const FADE_TIME := 1.4
## Between the choices under the card.
const OPTION_GAP := 40.0
const CARD_SIZE := Vector2(560.0, 262.0)
const CHAMFER := 22.0
const ECG_H := 44.0
## Seconds the final heartbeat takes to cross the trace.
const ECG_SWEEP := 1.1

const RED := Color(0.93, 0.17, 0.15)
const RED_DIM := Color(0.5, 0.08, 0.07)
const TEXT_COLOR := Color(0.92, 0.93, 0.95)

const SHADER := "
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
uniform float flash = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// The odd torn band of picture, as the feed breaks up.
	float band = floor(uv.y * 48.0);
	float tear = step(0.985 - flash * 0.4, hash(vec2(band, floor(TIME * 14.0))));
	uv.x += tear * (hash(vec2(band, TIME)) - 0.5) * 0.04 * amount;
	vec3 c = texture(screen_tex, uv).rgb;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	vec3 col = mix(c, vec3(g) * vec3(1.0, 0.84, 0.8), amount * 0.88);
	col *= mix(1.0, 0.34, amount);
	float d = distance(SCREEN_UV, vec2(0.5)) * 1.25;
	col = mix(col, vec3(0.09, 0.0, 0.0), smoothstep(0.2, 0.9, d) * amount * 0.95);
	col *= 1.0 - amount * 0.14 * step(0.5, fract(FRAGCOORD.y / 3.0));
	float n = hash(FRAGCOORD.xy + fract(TIME) * 1000.0) - 0.5;
	col += n * (0.05 * amount + 0.5 * flash);
	col = mix(col, vec3(0.55, 0.02, 0.0), flash * 0.45);
	COLOR = vec4(col, 1.0);
}
"

var _stats: SurvivalStats
var _feed: ColorRect
var _feed_material: ShaderMaterial
var _card: Control
var _prompt: Control
var _beep: AudioStreamPlayer
var _shown := false
## This run has a save to go back to.
var _can_load := false
## Seconds since death, and a free-running clock for flicker.
var _t := 0.0
var _clock := 0.0
## Frozen at the moment of death so they don't tick on.
var _cause := ""
var _survived := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	var shader := Shader.new()
	shader.code = SHADER
	_feed_material = ShaderMaterial.new()
	_feed_material.shader = shader
	_feed = ColorRect.new()
	_feed.material = _feed_material
	_feed.set_anchors_preset(Control.PRESET_FULL_RECT)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed)

	_card = Control.new()
	_card.size = CARD_SIZE
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_draw_card)
	add_child(_card)

	_prompt = Control.new()
	_prompt.size = Vector2(CARD_SIZE.x, 40.0)
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.draw.connect(_draw_prompt)
	add_child(_prompt)

	_beep = AudioStreamPlayer.new()
	_beep.stream = _make_flatline_tone()
	_beep.volume_db = -14.0
	_beep.bus = &"SFX"
	add_child(_beep)


func bind(stats: SurvivalStats) -> void:
	_stats = stats
	stats.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if _stats.dead == _shown:
		return
	_shown = _stats.dead
	visible = _shown
	if _shown:
		_t = 0.0
		_cause = _stats.cause_of_death if _stats.cause_of_death != "" else "UNKNOWN"
		_survived = _format_time(_stats.time_alive)
		_can_load = SaveGame.latest_of_run() != ""
		_beep.play()
	else:
		_beep.stop()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_clock += delta
	var fade := clampf(_t / FADE_TIME, 0.0, 1.0)
	_feed_material.set_shader_parameter("amount", 1.0 - pow(1.0 - fade, 3.0))
	_feed_material.set_shader_parameter("flash", clampf(1.0 - _t / 0.35, 0.0, 1.0))

	var centre := get_viewport_rect().size * 0.5
	_card.position = (centre - CARD_SIZE * 0.5 - Vector2(0.0, 24.0)).round()
	_prompt.position = _card.position + Vector2(0.0, CARD_SIZE.y + 22.0)
	# The card flickers on like a monitor catching a weak signal.
	var appear := clampf((_t - 0.3) / 0.5, 0.0, 1.0)
	var flicker := 1.0
	if appear < 1.0:
		flicker = 0.35 if fmod(_t * 23.0, 1.0) < 0.4 else 1.0
	_card.modulate.a = appear * flicker
	_prompt.modulate.a = clampf((_t - PROMPT_DELAY) / 0.4, 0.0, 1.0)
	_card.queue_redraw()
	_prompt.queue_redraw()


func _draw_card() -> void:
	var w := CARD_SIZE.x
	var h := CARD_SIZE.y
	var outline := PackedVector2Array([
		Vector2(0, 0), Vector2(w - CHAMFER, 0), Vector2(w, CHAMFER),
		Vector2(w, h), Vector2(CHAMFER, h), Vector2(0, h - CHAMFER),
	])
	_card.draw_colored_polygon(outline, Color(MenuStyle.PANEL, 0.9))
	# Faint scanlines over the glass.
	for y in range(2, int(h) - 2, 3):
		_card.draw_line(Vector2(4, y + 0.5), Vector2(w - 4, y + 0.5), Color(0, 0, 0, 0.16))
	var pulse := 0.5 + 0.5 * sin(_clock * 3.0)
	var border := MenuStyle.AMBER_DIM.lerp(RED, 0.5 + 0.5 * pulse)
	var closed := outline.duplicate()
	closed.append(outline[0])
	_card.draw_polyline(closed, border, 1.0)
	_card.draw_line(Vector2(2, 0), Vector2(2, h - CHAMFER), border, 4.0)
	for i in 5:
		var x := w - 14.0 - i * 9.0
		_card.draw_line(Vector2(x, h - 3.0), Vector2(x + 8.0, h - 11.0), Color(MenuStyle.AMBER_DIM, 0.7), 2.0)

	# Header: the bio-monitor's own, with the live light gone dark.
	var small := MenuStyle.font(700, 2)
	_card.draw_circle(Vector2(22, 20), 4.0, Color(MenuStyle.RED, 0.25))
	_card.draw_string(small, Vector2(34, 25), "BIO-MONITOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, MenuStyle.AMBER)
	var no_signal_color := RED if fmod(_clock, 1.0) < 0.6 else RED_DIM
	_card.draw_string(small, Vector2(164, 25), "// NO SIGNAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, no_signal_color)
	_card.draw_string(MenuStyle.font(500, 1), Vector2(w - 260.0, 25), "HAB CITIZEN 0479-K",
			HORIZONTAL_ALIGNMENT_RIGHT, 240.0, 12, MenuStyle.STEEL_DIM)
	_card.draw_line(Vector2(14, 38), Vector2(w - 14, 38), Color(MenuStyle.STEEL_DIM, 0.45), 1.0)

	# FLATLINE, with a red and cyan split and a sideways jolt now and then.
	_card.draw_string(MenuStyle.font(600, 3), Vector2(0, 66), "LIFE SIGNS", HORIZONTAL_ALIGNMENT_CENTER, w, 12, MenuStyle.STEEL_DIM)
	var title_font := MenuStyle.font(900, 8)
	var title_pos := Vector2(0, 124)
	var glitch := fmod(_clock * 1.7, 2.3) < 0.12 or _t < 0.9
	var split := 3.0 if glitch else 1.2
	var jolt := Vector2(randf_range(-7.0, 7.0), 0.0) if glitch and randf() < 0.5 else Vector2.ZERO
	_card.draw_string(title_font, title_pos + jolt + Vector2(-split, 0), "FLATLINE", HORIZONTAL_ALIGNMENT_CENTER, w, 56, Color(MenuStyle.CYAN, 0.35))
	_card.draw_string(title_font, title_pos + jolt + Vector2(split, 0), "FLATLINE", HORIZONTAL_ALIGNMENT_CENTER, w, 56, Color(1.0, 0.0, 0.05, 0.6))
	_card.draw_string(title_font, title_pos + jolt, "FLATLINE", HORIZONTAL_ALIGNMENT_CENTER, w, 56, RED)
	if glitch:
		# A slice cut out of the word.
		var cut_y := title_pos.y - randf_range(10.0, 40.0)
		_card.draw_rect(Rect2(w * 0.2, cut_y, w * 0.6, 3.0), Color(MenuStyle.PANEL, 0.95))

	_draw_trace(Rect2(28, 140, w - 56, ECG_H))

	# What did it, and how long you lasted.
	var label_font := MenuStyle.font(600, 2)
	var value_font := MenuStyle.font(800, 2)
	var col_w := (w - 56.0) * 0.5
	for i in 2:
		var x := 28.0 + i * col_w
		var label := "CAUSE OF DEATH" if i == 0 else "TIME SURVIVED"
		var value := _cause if i == 0 else _survived
		var align := HORIZONTAL_ALIGNMENT_LEFT if i == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		_card.draw_string(label_font, Vector2(x, 210), label, align, col_w, 11, MenuStyle.STEEL_DIM)
		_card.draw_string(value_font, Vector2(x, 234), value, align, col_w, 18, TEXT_COLOR)
	_card.draw_string(MenuStyle.font(500, 1), Vector2(0, 252), "GEAR AND INVENTORY LOST",
			HORIZONTAL_ALIGNMENT_CENTER, w, 10, Color(RED, 0.75))


## The last heartbeat sweeping across, then nothing but the flat line.
func _draw_trace(rect: Rect2) -> void:
	_card.draw_rect(rect, Color(0, 0, 0, 0.4))
	var grid := Color(RED, 0.08)
	for i in range(1, 12):
		var gx := rect.position.x + rect.size.x * i / 12.0
		_card.draw_line(Vector2(gx, rect.position.y), Vector2(gx, rect.end.y), grid)
	var mid := rect.get_center().y
	_card.draw_line(Vector2(rect.position.x, mid), Vector2(rect.end.x, mid), Color(RED, 0.15))
	# The head runs left to right once, drawing the trace behind it; the beat
	# sits a quarter of the way along, so everything after it is flat.
	var head := clampf((_t - 0.2) / ECG_SWEEP, 0.0, 1.0)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var step := 2.0
	var count := int(rect.size.x / step)
	var head_i := int(count * head)
	for i in head_i + 1:
		var f := float(i) / count
		var y := 0.0
		if f > 0.14 and f < 0.3:
			y = CharacterCard._ecg_wave((f - 0.14) / 0.16 * 0.7 + 0.08) * 0.85
		points.append(Vector2(rect.position.x + i * step, mid - y * rect.size.y * 0.45))
		colors.append(Color(RED, 0.25 + 0.75 * f))
	if points.size() >= 2:
		_card.draw_polyline_colors(points, colors, 2.0, true)
	if points.size() >= 1:
		var tip := points[points.size() - 1]
		var glow := 0.6 + 0.4 * sin(_clock * 8.0)
		_card.draw_circle(tip, 5.0, Color(RED, 0.25 * glow))
		_card.draw_circle(tip, 2.5, Color(1.0, 0.8, 0.75))


func _draw_prompt() -> void:
	var pulse := 0.5 + 0.5 * sin(_clock * 4.0)
	var options: Array[PackedStringArray] = [PackedStringArray([_key_for("interact"), "START AGAIN"])]
	if _can_load:
		options.append(PackedStringArray([_key_for("load_last_save"), "LOAD LAST SAVE"]))
	var widths: Array[float] = []
	var total := OPTION_GAP * (options.size() - 1)
	for option in options:
		widths.append(_option_width(option))
		total += widths[-1]
	var x := (_prompt.size.x - total) * 0.5
	for i in options.size():
		_draw_option(options[i], x, pulse)
		x += widths[i] + OPTION_GAP


func _key_width(key: String) -> float:
	return maxf(30.0, MenuStyle.font(800).get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 16.0)


func _option_width(option: PackedStringArray) -> float:
	return _key_width(option[0]) + 14.0 + MenuStyle.font(700, 4).get_string_size(option[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x


## A key in a box and what it does.
func _draw_option(option: PackedStringArray, x: float, pulse: float) -> void:
	var key_w := _key_width(option[0])
	var key_rect := Rect2(x, 4, key_w, 30)
	_prompt.draw_rect(key_rect, Color(MenuStyle.AMBER, 0.12 + 0.12 * pulse))
	_prompt.draw_rect(key_rect, MenuStyle.AMBER, false, 1.5)
	_prompt.draw_string(MenuStyle.font(800), Vector2(x, 25), option[0], HORIZONTAL_ALIGNMENT_CENTER, key_w, 15, MenuStyle.AMBER)
	_prompt.draw_string(MenuStyle.font(700, 4), Vector2(x + key_w + 14.0, 25), option[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
			TEXT_COLOR.lerp(MenuStyle.AMBER, 0.35 * pulse))


## The key bound to an action, as the player would see it on the keyboard.
static func _key_for(action: String) -> String:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key := event as InputEventKey
			if key.physical_keycode != KEY_NONE:
				return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key.physical_keycode))
			return OS.get_keycode_string(key.keycode)
	return "?"


static func _format_time(seconds: float) -> String:
	var total := int(seconds)
	if total >= 3600:
		return "%d:%02d:%02d" % [total / 3600, total / 60 % 60, total % 60]
	return "%02d:%02d" % [total / 60, total % 60]


## A monitor's flatline tone: a steady, slightly buzzy beep that dies away.
static func _make_flatline_tone() -> AudioStreamWAV:
	var rate := 22050
	var length := 2.4
	var count := int(rate * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var t := float(i) / rate
		var envelope := minf(t / 0.02, 1.0) * clampf((length - t) / 1.2, 0.0, 1.0)
		var wave := sin(TAU * 880.0 * t) * 0.8 + sin(TAU * 1760.0 * t) * 0.12
		data.encode_s16(i * 2, int(clampf(wave * envelope, -1.0, 1.0) * 32767.0 * 0.6))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream

class_name PodSleep
extends CanvasLayer
## A sleep in a rented pod, from climbing in to climbing out. The drawer
## runs out, you lie down in it and it slides you home; then a panel asks how
## long you want (1 to 12 hours) and shows when you'd wake and what it'll do
## for you. Sleep, and your eyes close, the hive's clock runs on (HiveClock),
## your wounds mend, and you wake hungrier and thirstier than you lay down.
##
## Eight hours mends you completely. Hunger and thirst fall, but a sleep
## can't starve you: they stop at SLEEP_FLOOR. Nobody sleeps with something
## trying to kill them.
##
## Keys: A/D or left/right to change the hours, E or Enter to sleep, Esc to
## climb out again without using the pod up. The slider and buttons take the
## mouse.

const MIN_HOURS := 1
const MAX_HOURS := 12
const FULL_HEAL_HOURS := 8.0
const HUNGER_PER_HOUR := 3.0
const THIRST_PER_HOUR := 4.0
const SLEEP_FLOOR := 8.0
## Real seconds the clock takes to run round, however long you sleep.
const SLEEP_TIME := 3.6
const EYES_TIME := 1.3
const PANEL_WIDTH := 460.0
const FOV := 68.0
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const PICK_SOUND := "res://assets/audio/ui/dialogue_pick.ogg"

const EYELIDS := """
shader_type canvas_item;
uniform float shut : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	// Two lids closing on a curve, soft at the lashes, dimming as they go.
	float across = (UV.x - 0.5) * 2.0;
	float gap = (1.0 - shut) * (0.62 - 0.16 * across * across) ;
	float away = abs(UV.y - 0.5);
	float lid = smoothstep(gap - 0.10 * min(shut * 4.0, 1.0), gap + 0.02, away);
	COLOR = vec4(0.004, 0.003, 0.006, max(lid * step(0.001, shut), shut * shut * shut));
}
"""

signal finished(slept: bool)

## True while anyone's in a pod.
static var asleep := false

var hours := 8

var _pod: SleepPod
var _player: Node3D
var _stats: SurvivalStats
var _model: Node3D
var _camera: Camera3D
var _previous_camera: Camera3D
var _had_mouse_captured := false
var _lids: ShaderMaterial
var _panel: PanelContainer
var _hours_label: Label
var _wake_label: Label
var _slider: HSlider
var _bars := {}
var _clock_label: Label
var _choosing := false
var _sound: AudioStreamPlayer
var _breath := 0.0


## Puts `player` to bed in `pod`, unless something's after them.
static func begin(pod: SleepPod, player: Node) -> PodSleep:
	if asleep or bool(player.get("input_locked")):
		return null
	for enemy in player.get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if enemy.has_method("is_engaged") and enemy.call("is_engaged"):
			player.message.emit("Not with someone trying to kill you")
			return null
	var sleep := PodSleep.new()
	sleep.name = "PodSleep"
	sleep._pod = pod
	sleep._player = player as Node3D
	player.get_tree().current_scene.add_child(sleep)
	return sleep


## What `count` hours would leave someone with: health, hunger and thirst.
static func outcome(stats: SurvivalStats, count: float) -> Dictionary:
	return {
		"health": minf(stats.health + stats.max_health * count / FULL_HEAL_HOURS, stats.max_health),
		"hunger": maxf(stats.hunger - HUNGER_PER_HOUR * stats.needs_scale * count, minf(stats.hunger, SLEEP_FLOOR)),
		"thirst": maxf(stats.thirst - THIRST_PER_HOUR * stats.needs_scale * count, minf(stats.thirst, SLEEP_FLOOR)),
	}


func _ready() -> void:
	layer = 7
	asleep = true
	_stats = _player.get("stats")
	_model = _player.get_node_or_null("Model") as Node3D
	_player.set("input_locked", true)
	(_player.get("flashlight") as Flashlight).switch_off()
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	_build()
	_run()


func _exit_tree() -> void:
	asleep = false


func _process(delta: float) -> void:
	if _camera and _camera.has_meta("lying"):
		# Breathing, slowly.
		_breath += delta
		_camera.position.y = float(_camera.get_meta("lying")) + 0.006 * sin(_breath * 1.7)


# --- The night ---------------------------------------------------------------------

func _run() -> void:
	# Watch the drawer come out from beside it, standing clear.
	_previous_camera = get_viewport().get_camera_3d()
	_stand_beside()
	_camera = Camera3D.new()
	_camera.name = "PodCamera"
	_camera.far = 300.0
	_camera.near = 0.03
	_camera.fov = 58.0
	get_tree().current_scene.add_child(_camera)
	var eye := _pod.to_global(Vector3(-1.5, 1.75 - _pod.position.y, -3.0))
	var look := _pod.to_global(Vector3(0.1, 0.3, -0.5))
	_camera.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(look)
	_camera.make_current()
	await _pod.slide(true).finished
	await _wait(0.25)
	await _close_eyes(1.0, 0.3)
	# In: head on the pillow at the deep end, looking down your own length.
	if _model:
		_model.visible = false
	_camera.reparent(_pod.drawer(), false)
	_camera.fov = FOV
	_camera.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 1.78)).looking_at(Vector3(0.0, 0.52, 0.0))
	_camera.set_meta("lying", 0.42)
	await _close_eyes(0.0, 0.4)
	await _pod.slide(false).finished
	_open_panel()


func _sleep() -> void:
	if not _choosing:
		return
	_choosing = false
	_play(PICK_SOUND)
	_fade(_panel, 0.0, 0.3)
	GameMusic.duck(get_tree(), true)
	await _close_eyes(1.0, EYES_TIME)
	var clock := HiveClock.find(get_tree())
	var result := outcome(_stats, hours)
	var before := clock.hour if clock else 0.0
	_clock_label.text = HiveClock.format(before)
	_fade(_clock_label.get_parent(), 1.0, 0.5)
	# The clock spins on the black; the hive's own moves with it.
	var done := 0.0
	var time := 0.0
	while time < SLEEP_TIME:
		await get_tree().process_frame
		time += get_process_delta_time()
		var through := smoothstep(0.0, 1.0, minf(time / SLEEP_TIME, 1.0)) * hours
		if clock:
			clock.sleep(through - done)
		done = through
		_clock_label.text = HiveClock.format(before + done)
	_stats.rest(result["health"], result["hunger"], result["thirst"])
	await _wait(0.5)
	_fade(_clock_label.get_parent(), 0.0, 0.4)
	GameMusic.duck(get_tree(), false)
	# One bleary false start, then up.
	await _close_eyes(0.72, 0.7)
	await _close_eyes(0.9, 0.35)
	await _close_eyes(0.0, 0.9)
	await _climb_out()
	SleepPods.find(get_tree()).check_out()
	var woke := HiveClock.format(clock.hour) if clock else "later"
	_player.message.emit("Slept %d %s. It's %s." % [hours, "hour" if hours == 1 else "hours", woke])
	_finish(true)


## Changed your mind: the pod's still yours.
func _leave() -> void:
	if not _choosing:
		return
	_choosing = false
	_fade(_panel, 0.0, 0.2)
	await _climb_out()
	_finish(false)


func _climb_out() -> void:
	await _pod.slide(true).finished
	await _close_eyes(1.0, 0.3)
	if _model:
		_model.visible = true
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	_camera.queue_free()
	_camera = null
	await _close_eyes(0.0, 0.4)
	_pod.slide(false).finished.connect(_pod.strip)


func _finish(slept: bool) -> void:
	_player.set("input_locked", false)
	if _player.has_method("refresh_prompt"):
		_player.call("refresh_prompt")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _had_mouse_captured else Input.MOUSE_MODE_VISIBLE
	finished.emit(slept)
	if slept:
		AutoSave.request(get_tree())
	queue_free()


## Out of the drawer's way, facing it.
func _stand_beside() -> void:
	var spot := _pod.to_global(Vector3(0.95, 0.0, -1.25))
	spot.y = _player.global_position.y
	_player.global_position = spot
	_player.set("velocity", Vector3.ZERO)
	var to_pod := _pod.to_global(Vector3(0.0, 0.0, -0.6)) - spot
	if _model:
		_model.rotation.y = atan2(-to_pod.x, -to_pod.z)


# --- The panel -------------------------------------------------------------------------

func _open_panel() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_hours(hours, false)
	_choosing = true
	_panel.visible = true
	_fade(_panel, 1.0, 0.25)


func _set_hours(value: int, sound := true) -> void:
	value = clampi(value, MIN_HOURS, MAX_HOURS)
	if sound and value != hours:
		_play(MOVE_SOUND)
	hours = value
	_slider.set_value_no_signal(hours)
	_hours_label.text = "%d %s" % [hours, "HOUR" if hours == 1 else "HOURS"]
	var clock := HiveClock.find(get_tree())
	if clock:
		var wake := clock.hour + hours
		_wake_label.text = "%s now   ·   wake at %s%s%s" % [HiveClock.format(clock.hour), HiveClock.format(wake), " tomorrow" if wake >= 24.0 else "", "   ·   curfew" if HiveClock.curfew_at(fposmod(wake, 24.0)) else ""]
	var result := outcome(_stats, hours)
	for key: String in _bars:
		var bar: Dictionary = _bars[key]
		var most: float = _stats.max_health if key == "health" else SurvivalStats.MAX_VALUE
		var now: float = _stats.get(key)
		var then: float = result[key]
		(bar["now"] as ColorRect).anchor_right = minf(now, then) / most
		(bar["change"] as ColorRect).anchor_left = minf(now, then) / most
		(bar["change"] as ColorRect).anchor_right = maxf(now, then) / most
		(bar["text"] as Label).text = "%d  >  %d" % [roundi(now), roundi(then)]


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if not _choosing or not key.pressed:
		return
	match key.physical_keycode:
		KEY_A, KEY_LEFT, KEY_S, KEY_DOWN:
			_set_hours(hours - 1)
		KEY_D, KEY_RIGHT, KEY_W, KEY_UP:
			_set_hours(hours + 1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not key.echo:
				_sleep()
		KEY_ESCAPE:
			_leave()


func _build() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = EYELIDS
	_lids = ShaderMaterial.new()
	_lids.shader = shader
	shade.material = _lids
	add_child(shade)

	# The hour, spinning on the dark.
	var dark := CenterContainer.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.modulate.a = 0.0
	add_child(dark)
	_clock_label = MenuStyle.label("00:00", 64, Color(0.62, 0.7, 0.95), 500, 6)
	dark.add_child(_clock_label)

	_panel = PanelContainer.new()
	var style := MenuStyle.panel_box()
	style.set_content_margin_all(24.0)
	style.bg_color = Color(0.03, 0.035, 0.05, 0.92)
	style.border_color = Color(0.42, 0.5, 0.85)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -PANEL_WIDTH / 2.0
	_panel.offset_right = PANEL_WIDTH / 2.0
	_panel.offset_bottom = -56.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.modulate.a = 0.0
	_panel.visible = false
	add_child(_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 9)
	_panel.add_child(column)
	column.add_child(MenuStyle.label("%s   ·   CRAKE'S SLEEP PODS" % _pod.title().to_upper(), 10, Color(0.55, 0.62, 0.9), 700, 3))
	var heading := HBoxContainer.new()
	column.add_child(heading)
	var ask := MenuStyle.label("SLEEP FOR", 19, UiStyle.TEXT, 700, 1)
	ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(ask)
	_hours_label = MenuStyle.label("8 HOURS", 24, MenuStyle.AMBER, 800, 1)
	heading.add_child(_hours_label)
	_slider = HSlider.new()
	_slider.min_value = MIN_HOURS
	_slider.max_value = MAX_HOURS
	_slider.step = 1
	_slider.tick_count = MAX_HOURS - MIN_HOURS + 1
	_slider.ticks_on_borders = true
	_slider.focus_mode = Control.FOCUS_NONE
	_slider.custom_minimum_size.y = 26.0
	MenuStyle.style_slider(_slider)
	_slider.value_changed.connect(func(value: float) -> void: _set_hours(roundi(value)))
	column.add_child(_slider)
	_wake_label = UiStyle.label("", 14, UiStyle.TEXT)
	column.add_child(_wake_label)
	var rule := ColorRect.new()
	rule.color = Color(0.42, 0.5, 0.85, 0.35)
	rule.custom_minimum_size.y = 1
	column.add_child(rule)
	_add_bar(column, "health", "WOUNDS", Color(0.7, 0.16, 0.12), Color(0.45, 0.9, 0.45))
	_add_bar(column, "hunger", "FOOD", Color(0.72, 0.5, 0.2), Color(0.45, 0.22, 0.1))
	_add_bar(column, "thirst", "WATER", Color(0.25, 0.5, 0.75), Color(0.13, 0.24, 0.4))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	column.add_child(buttons)
	for entry: Array in [["SLEEP  [E]", _sleep], ["CLIMB OUT  [ESC]", _leave]]:
		var button := Button.new()
		button.text = entry[0]
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		MenuStyle.style_panel_button(button)
		button.pressed.connect(entry[1])
		buttons.add_child(button)
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.volume_db = -8.0
	add_child(_sound)


## A bar with what you have now, and what the sleep adds or takes.
func _add_bar(column: VBoxContainer, key: String, title: String, color: Color, change: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var name_label := MenuStyle.label(title, 11, UiStyle.TEXT_DIM, 600, 1)
	name_label.custom_minimum_size.x = 74.0
	row.add_child(name_label)
	var track := ColorRect.new()
	track.color = Color(0.1, 0.11, 0.14)
	track.custom_minimum_size.y = 9.0
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(track)
	var parts := {}
	for part: Array in [["now", color], ["change", change]]:
		var fill := ColorRect.new()
		fill.color = part[1]
		fill.anchor_bottom = 1.0
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(fill)
		parts[part[0]] = fill
	var text := UiStyle.label("", 13, UiStyle.TEXT)
	text.custom_minimum_size.x = 82.0
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(text)
	parts["text"] = text
	_bars[key] = parts


func _close_eyes(shut: float, time: float) -> void:
	var from: Variant = _lids.get_shader_parameter("shut")
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(value: float) -> void: _lids.set_shader_parameter("shut", value), float(from) if from != null else 0.0, shut, time)
	await tween.finished


func _fade(control: Control, alpha: float, time: float) -> void:
	create_tween().tween_property(control, "modulate:a", alpha, time)


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _play(path: String) -> void:
	if ResourceLoader.exists(path):
		_sound.stream = load(path)
		_sound.play()

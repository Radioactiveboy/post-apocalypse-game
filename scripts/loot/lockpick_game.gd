class_name LockpickGame
extends Control
## The lock picking minigame: a cutaway of a pin tumbler lock under a work
## lamp, with the world blurred and darkened behind it.
##
## Each pin is a brass key pin under a steel driver pin, pushed down by a
## spring. The tension wrench turns the plug a hair, so one pin at a time
## binds. Lift that pin until the gap between its two halves sits on the
## shear line (the plug's top edge) and let go: it sets with a click and the
## next pin binds. Pins that aren't binding lift loose and fall straight back.
## Lift too far and the pick strains; strain it too much and it snaps, costing
## a lockpick and letting a set pin slip. Set every pin and the lock turns.
##
## Controls: mouse or A/D to move the pick between pins, hold the left mouse
## button (or W, Up or Space) to lift, release to let go, Esc to give up.
## Call start(), then wait for finished.

signal finished(success: bool)

## Chance that a lock picked open sets the PA off about tampering.
const PA_WARNING_CHANCE := 0.3

## Per lock level (Stash.lock_level 1 to 3).
const PIN_COUNTS: Array[int] = [3, 4, 5]
## How close to the shear line the gap has to be, in lift units (a key pin's
## full travel is about 1).
const WINDOWS: Array[float] = [0.1, 0.075, 0.055]
const LIFT_SPEEDS: Array[float] = [0.6, 0.72, 0.85]
## A binding pin drags; a loose one flies up.
const BINDING_SPEED := 0.65
const LOOSE_SPEED := 1.35
const MAX_LIFT := 0.95
## Strain is 0 to 1; at 1 the pick snaps.
const STRAIN_OVERSET := 0.22
const STRAIN_AT_TOP := 0.8
const STRAIN_DECAY := 0.06
const PICK_SPEED := 14.0
const WIN_TIME := 1.5
const LOSE_TIME := 1.6

const BRASS := Color(0.86, 0.66, 0.3)
const BRASS_DARK := Color(0.45, 0.31, 0.12)
const STEEL := Color(0.7, 0.72, 0.76)
const STEEL_DARK := Color(0.26, 0.27, 0.3)
const HOUSING := Color(0.16, 0.16, 0.17)
const HOUSING_EDGE := Color(0.32, 0.31, 0.3)
const SHEAR := Color(0.35, 0.95, 1.0)
const SET_GLOW := Color(1.0, 0.78, 0.3)
const DANGER := Color(0.95, 0.25, 0.18)

const BACKDROP_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float darkness = 0.62;
uniform vec4 tint : source_color = vec4(1.0, 0.62, 0.32, 1.0);
void fragment() {
	vec2 step_size = SCREEN_PIXEL_SIZE * 7.0;
	vec3 sum = vec3(0.0);
	float total = 0.0;
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			float k = exp(-float(x * x + y * y) / 7.0);
			sum += textureLod(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * step_size, 2.5).rgb * k;
			total += k;
		}
	}
	vec3 col = sum / total;
	float grey = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(grey), col, 0.3) * tint.rgb;
	float vignette = smoothstep(0.9, 0.2, distance(SCREEN_UV, vec2(0.45, 0.5)) * 1.25);
	col *= (1.0 - darkness) * mix(0.25, 1.15, vignette);
	float grain = fract(sin(dot(SCREEN_UV * 731.0 + TIME * 3.1, vec2(12.9898, 78.233))) * 43758.5453);
	col += (grain - 0.5) * 0.035;
	COLOR = vec4(col, 1.0);
}
"""

## Each pin: key (key pin length), lift (current), set, flash (0..1 after setting),
## drop (0..1 bounce after falling back).
var _pins: Array[Dictionary] = []
var _order: Array[int] = []
var _bind_step := 0
var _level := 1
var _window := 0.1
var _lift_speed := 0.6
var _target := 0
var _pick_x := 0.0
var _lifting := false
var _strain := 0.0
var _at_top := false
var _inventory: Inventory
var _state := "idle"  # idle, play, won, lost
var _state_time := 0.0
var _time := 0.0
var _shake := 0.0
## 0..1: a fresh pick sliding in after one snaps.
var _pick_in := 1.0
var _felt_pin := -1
var _dust: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _font: Font
var _bold: Font

var _backdrop: ColorRect
var _status: Label
var _picks_label: Label
var _pins_label: Label
var _lock_label: Label
var _title_label: Label
var _strain_bar: ProgressBar
var _face: LockFace
var _sound: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = MenuStyle.font(500, 1)
	_bold = MenuStyle.font(800, 4)
	_backdrop = ColorRect.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = BACKDROP_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	_backdrop.material = material
	_backdrop.show_behind_parent = true
	add_child(_backdrop)
	_build_side_panel()
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.max_polyphony = 4
	add_child(_sound)
	for i in 40:
		_dust.append(Vector3(randf(), randf(), randf()))
	visible = false


## Starts a lock of level 1 to 3 for a container called `title`, using
## lockpicks from `inventory`. `window_bonus` widens the shear line window
## (0.16 for 16% wider; the Lockpicking skill).
func start(level: int, inventory: Inventory, title: String, window_bonus: float = 0.0) -> void:
	_rng.randomize()
	_level = clampi(level, 1, 3)
	_inventory = inventory
	_window = WINDOWS[_level - 1] * (1.0 + window_bonus)
	_lift_speed = LIFT_SPEEDS[_level - 1]
	_pins.clear()
	_order.clear()
	var count := PIN_COUNTS[_level - 1]
	for i in count:
		# Key pins of different lengths, so each gap sits at its own height.
		_pins.append({"key": _rng.randf_range(0.28, 0.72), "lift": 0.0, "set": false, "flash": 0.0, "drop": 0.0})
		_order.append(i)
	_shuffle(_order)
	_bind_step = 0
	_target = 0
	_pick_x = 0.0
	_lifting = false
	_strain = 0.0
	_at_top = false
	_pick_in = 0.0
	_felt_pin = -1
	_shake = 0.0
	_state = "play"
	_state_time = 0.0
	_title_label.text = title.to_upper()
	_lock_label.text = Stash.LOCK_NAMES[_level - 1]
	_face.angle = 0.0
	_face.gold = 0.0
	_set_status("Feel for the pin that binds. Lift it to the shear line and let go.", UiStyle.TEXT)
	_refresh_panel()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func _shuffle(list: Array[int]) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var temp := list[i]
		list[i] = list[j]
		list[j] = temp


func _binding_pin() -> int:
	return _order[_bind_step] if _bind_step < _order.size() else -1


# --- Input ---------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible or _state != "play":
		if visible and event is InputEventKey:
			get_viewport().set_input_as_handled()
		return
	var handled := true
	if event is InputEventKey and event.is_echo():
		pass
	elif event.is_action_pressed("release_mouse"):
		_give_up()
	elif _is_lift_event(event):
		if event.is_pressed():
			_lifting = true
		elif _lifting:
			_release()
	elif not _lifting and _is_key(event, [KEY_A, KEY_LEFT]):
		_move_pick(-1)
	elif not _lifting and _is_key(event, [KEY_D, KEY_RIGHT]):
		_move_pick(1)
	elif event is InputEventMouseMotion and not _lifting:
		var pin := _pin_under_mouse((event as InputEventMouseMotion).position)
		if pin != -1 and pin != _target:
			_target = pin
			_felt_pin = -1
		handled = false
	elif event is InputEventKey:
		pass
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _is_lift_event(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click:
		return click.button_index == MOUSE_BUTTON_LEFT
	var key := event as InputEventKey
	return key != null and key.physical_keycode in [KEY_W, KEY_UP, KEY_SPACE]


func _is_key(event: InputEvent, keys: Array) -> bool:
	var key := event as InputEventKey
	return key != null and key.pressed and key.physical_keycode in keys


func _move_pick(step: int) -> void:
	_target = clampi(_target + step, 0, _pins.size() - 1)
	_felt_pin = -1


func _give_up() -> void:
	_lifting = false
	_state = "lost"
	_state_time = LOSE_TIME - 0.25
	_set_status("You ease the pick out.", UiStyle.TEXT_DIM)


# --- Play ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_shake = maxf(_shake - delta * 2.5, 0.0)
	_pick_in = minf(_pick_in + delta * 2.2, 1.0)
	for i in _pins.size():
		var pin := _pins[i]
		pin["flash"] = maxf(float(pin["flash"]) - delta * 1.6, 0.0)
		pin["drop"] = maxf(float(pin["drop"]) - delta * 3.0, 0.0)
		if i != _target or not _lifting:
			pin["lift"] = move_toward(float(pin["lift"]), 0.0, delta * 6.0)
	for i in _dust.size():
		var mote := _dust[i]
		mote.y -= delta * (0.01 + mote.z * 0.02)
		mote.x += sin(_time * 0.3 + i) * delta * 0.004
		if mote.y < 0.0:
			mote = Vector3(randf(), 1.0, randf())
		_dust[i] = mote

	match _state:
		"play":
			_play(delta)
		"won":
			_state_time += delta
			_face.angle = ease(minf(_state_time / 0.7, 1.0), -2.0) * PI / 2.0
			_face.gold = minf(_state_time / 0.5, 1.0)
			if _state_time >= WIN_TIME:
				_finish(true)
		"lost":
			_state_time += delta
			if _state_time >= LOSE_TIME:
				_finish(false)
	_face.queue_redraw()
	queue_redraw()


func _current() -> Dictionary:
	return _pins[_target] if _target < _pins.size() else {}


func _play(delta: float) -> void:
	_pick_x = move_toward(_pick_x, float(_target), delta * PICK_SPEED * maxf(absf(float(_target) - _pick_x), 0.3))
	var pin := _current()
	var arrived := absf(_pick_x - _target) < 0.05
	# Resting the pick on the binding pin, you feel it: a tick and a tremor.
	if arrived and not _lifting and _felt_pin != _target and not pin["set"]:
		_felt_pin = _target
		if _target == _binding_pin():
			_play_sound(LootSounds.tick(), -10.0, 1.0)
			_set_status("That one's binding. Lift it gently.", UiStyle.ACCENT)
		else:
			_set_status("Loose. It's not holding the plug.", UiStyle.TEXT_DIM)
	if _lifting and arrived and not pin["set"]:
		var binding := _target == _binding_pin()
		var speed := _lift_speed * (BINDING_SPEED if binding else LOOSE_SPEED)
		pin["lift"] = minf(float(pin["lift"]) + speed * delta, MAX_LIFT)
		if pin["lift"] >= MAX_LIFT:
			if not _at_top:
				_at_top = true
				_strain += 0.08
				_set_status("Too far. The spring's bottomed out. Ease off!", DANGER)
			_strain += STRAIN_AT_TOP * delta
		_strain_check()
	else:
		_at_top = false
		_strain = maxf(_strain - STRAIN_DECAY * delta, 0.0)
	_strain_bar.value = _strain * 100.0
	_refresh_strain_color()


func _release() -> void:
	_lifting = false
	_at_top = false
	var pin := _current()
	if pin.is_empty() or pin["set"] or float(pin["lift"]) < 0.04:
		return
	var gap := float(pin["lift"]) + float(pin["key"])
	var on_line := absf(gap - 1.0) <= _window
	if _target == _binding_pin() and on_line:
		pin["set"] = true
		pin["flash"] = 1.0
		pin["lift"] = 0.0
		_bind_step += 1
		_felt_pin = -1
		_play_sound(LootSounds.set_pin(), -4.0, _rng.randf_range(0.95, 1.08))
		if _bind_step >= _pins.size():
			_win()
		else:
			_set_status("Click. Pin set. Find the next one that binds.", SET_GLOW)
	else:
		pin["drop"] = 1.0
		_play_sound(LootSounds.drop(), -8.0, _rng.randf_range(0.9, 1.1))
		if _target != _binding_pin():
			_set_status("It springs back. That pin wasn't binding.", UiStyle.TEXT_DIM)
		elif gap > 1.0:
			_strain += STRAIN_OVERSET
			_set_status("Overset. The pick bends as the pin slams down.", DANGER)
			_strain_check()
		else:
			_set_status("Not high enough. It drops back.", UiStyle.TEXT_DIM)
	_refresh_panel()


func _strain_check() -> void:
	if _strain < 1.0:
		return
	_strain = 0.0
	_lifting = false
	_at_top = false
	_shake = 1.0
	_play_sound(LootSounds.snap(), -2.0, 1.0)
	_inventory.remove("lockpick", 1)
	# The tension slips and the last pin that set falls back.
	if _bind_step > 0:
		_bind_step -= 1
		var slipped: Dictionary = _pins[_order[_bind_step]]
		slipped["set"] = false
		slipped["drop"] = 1.0
	for pin in _pins:
		pin["lift"] = 0.0
	if _inventory.count("lockpick") <= 0:
		_state = "lost"
		_state_time = 0.0
		_set_status("SNAP. That was your last pick.", DANGER)
	else:
		_pick_in = 0.0
		_set_status("SNAP. The pick breaks and a pin slips. You fit another.", DANGER)
	_refresh_panel()


func _win() -> void:
	_state = "won"
	_state_time = 0.0
	_play_sound(LootSounds.unlock(), 0.0, 1.0)
	_set_status("The plug turns. It's open.", SET_GLOW)
	# Now and then the PA happens to remind everyone about tampering.
	if randf() < PA_WARNING_CHANCE:
		PaSystem.announce_event(get_tree(), "lockpick")


func _finish(success: bool) -> void:
	if _state == "idle":
		return
	_state = "idle"
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func() -> void:
		visible = false
		finished.emit(success))


func _play_sound(stream: AudioStream, volume_db: float, pitch: float) -> void:
	_sound.stream = stream
	_sound.volume_db = volume_db
	_sound.pitch_scale = pitch
	_sound.play()


# --- Side panel ----------------------------------------------------------------

func _build_side_panel() -> void:
	var panel := PanelContainer.new()
	var style := MenuStyle.panel_box()
	style.set_content_margin_all(24.0)
	style.bg_color = Color(0.03, 0.03, 0.035, 0.82)
	panel.add_theme_stylebox_override("panel", style)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -400.0
	panel.offset_right = -48.0
	panel.offset_top = -300.0
	panel.offset_bottom = 300.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)

	column.add_child(MenuStyle.label("PICKING THE LOCK", 11, MenuStyle.AMBER_DIM, 700, 4))
	_title_label = MenuStyle.label("", 22, UiStyle.TEXT, 800, 2)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title_label)
	_lock_label = UiStyle.label("", 13, UiStyle.TEXT_DIM)
	column.add_child(_lock_label)

	_face = LockFace.new()
	_face.custom_minimum_size = Vector2(0, 150)
	column.add_child(_face)

	column.add_child(_rule())
	_pins_label = MenuStyle.label("", 13, UiStyle.TEXT, 600, 2)
	column.add_child(_pins_label)
	var strain_row := HBoxContainer.new()
	strain_row.add_theme_constant_override("separation", 10)
	strain_row.add_child(MenuStyle.label("STRAIN", 11, UiStyle.TEXT_DIM, 700, 2))
	_strain_bar = ProgressBar.new()
	_strain_bar.show_percentage = false
	_strain_bar.custom_minimum_size = Vector2(0, 10)
	_strain_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_strain_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_strain_bar.add_theme_stylebox_override("background", UiStyle.box(Color(0, 0, 0, 0.6), UiStyle.EDGE_DIM, 1, 2))
	_strain_bar.add_theme_stylebox_override("fill", UiStyle.box(STEEL, Color(0, 0, 0, 0), 0, 2))
	strain_row.add_child(_strain_bar)
	column.add_child(strain_row)
	_picks_label = MenuStyle.label("", 13, UiStyle.TEXT, 600, 2)
	column.add_child(_picks_label)

	column.add_child(_rule())
	_status = UiStyle.label("", 15, UiStyle.TEXT)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.y = 64
	column.add_child(_status)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(spacer)
	for line: Array in [["MOUSE  /  A D", "choose a pin"], ["HOLD CLICK  /  W", "lift"], ["RELEASE", "on the shear line to set"], ["ESC", "give up"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var key := MenuStyle.label(line[0], 10, MenuStyle.AMBER, 700, 2)
		key.custom_minimum_size.x = 140
		row.add_child(key)
		row.add_child(UiStyle.label(line[1], 12, UiStyle.TEXT_DIM))
		column.add_child(row)


func _rule() -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(MenuStyle.AMBER_DIM, 0.4)
	rule.custom_minimum_size.y = 1
	return rule


func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


func _refresh_panel() -> void:
	var marks := ""
	for i in _pins.size():
		marks += "■ " if _pins[_order[i]]["set"] and i < _bind_step else "□ "
	_pins_label.text = "PINS   %s  %d / %d" % [marks, _bind_step, _pins.size()]
	var picks := _inventory.count("lockpick") if _inventory else 0
	_picks_label.text = "LOCKPICKS   × %d" % picks
	_picks_label.add_theme_color_override("font_color", DANGER if picks <= 1 else UiStyle.TEXT)
	_strain_bar.value = _strain * 100.0


func _refresh_strain_color() -> void:
	var fill := _strain_bar.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = STEEL.lerp(DANGER, clampf((_strain - 0.2) * 1.5, 0.0, 1.0))


# --- Drawing -------------------------------------------------------------------

## The housing's rectangle, left of the side panel.
func _lock_rect() -> Rect2:
	var space := Vector2(size.x - 460.0, size.y)
	var width := minf(space.x * 0.78, 980.0)
	var height := width * 0.56
	var centre := Vector2(space.x * 0.5 + 20.0, size.y * 0.5)
	return Rect2(centre - Vector2(width, height) / 2.0, Vector2(width, height))


func _layout() -> Dictionary:
	var r := _lock_rect()
	var unit := r.size.y * 0.25
	var chamber_top := r.position.y + r.size.y * 0.07
	var shear := chamber_top + unit * 1.6
	var rest := shear + unit
	var plug_bottom := rest + unit * 0.62
	var first := r.position.x + r.size.x * 0.3
	var last := r.position.x + r.size.x * 0.88
	var spacing := (last - first) / maxf(_pins.size() - 1, 1)
	return {"rect": r, "unit": unit, "top": chamber_top, "shear": shear, "rest": rest, "plug_bottom": plug_bottom, "first": first, "spacing": spacing, "width": minf(spacing * 0.5, unit * 0.46)}


func _pin_x(layout: Dictionary, index: float) -> float:
	return layout["first"] + layout["spacing"] * index


func _pin_under_mouse(at: Vector2) -> int:
	var layout := _layout()
	var r: Rect2 = layout["rect"]
	if at.x < r.position.x - 40.0 or at.x > r.end.x + 40.0:
		return -1
	return clampi(roundi((at.x - layout["first"]) / layout["spacing"]), 0, _pins.size() - 1)


func _draw() -> void:
	if _pins.is_empty():
		return
	var shake := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * 10.0
	draw_set_transform(shake)
	var layout := _layout()
	var r: Rect2 = layout["rect"]
	_draw_lamp(r)
	_draw_housing(layout)
	for i in _pins.size():
		_draw_pin(layout, i)
	_draw_shear_line(layout)
	_draw_tools(layout)
	_draw_heading(r)
	if _state == "won":
		_draw_unlocked(r)
	draw_set_transform(Vector2.ZERO)


## A warm pool of lamp light behind the lock, and dust drifting through it.
func _draw_lamp(r: Rect2) -> void:
	var centre := r.get_center() + Vector2(0, -r.size.y * 0.1)
	var radius := r.size.x * 0.85
	for i in 14:
		var t := float(i) / 14.0
		draw_circle(centre, radius * (1.0 - t * 0.9), Color(1.0, 0.62, 0.28, 0.012 + t * 0.006))
	for mote in _dust:
		var at := Vector2(r.position.x - r.size.x * 0.2 + mote.x * r.size.x * 1.4, r.position.y - r.size.y * 0.5 + mote.y * r.size.y * 2.0)
		var glow := clampf(1.0 - at.distance_to(centre) / radius, 0.0, 1.0)
		draw_circle(at, 1.0 + mote.z * 1.8, Color(1.0, 0.85, 0.6, 0.35 * glow))


func _draw_housing(layout: Dictionary) -> void:
	var r: Rect2 = layout["rect"]
	var unit: float = layout["unit"]
	# Drop shadow, then the steel body with a bevel.
	draw_rect(Rect2(r.position + Vector2(14, 18), r.size), Color(0, 0, 0, 0.5))
	draw_rect(r, HOUSING)
	_vertical_gradient(r, Color(1, 1, 1, 0.07), Color(0, 0, 0, 0.25))
	# Machined cutaway hatching.
	var hatch := Color(1, 1, 1, 0.025)
	var x := r.position.x - r.size.y
	while x < r.end.x:
		var a := Vector2(maxf(x, r.position.x), r.position.y + maxf(r.position.x - x, 0.0))
		var b_x := minf(x + r.size.y, r.end.x)
		var b := Vector2(b_x, r.position.y + (b_x - x))
		draw_line(a, b, hatch, 2.0)
		x += 16.0
	draw_rect(r, HOUSING_EDGE, false, 3.0)
	draw_line(r.position + Vector2(3, 3), Vector2(r.end.x - 3, r.position.y + 3), Color(1, 1, 1, 0.12), 2.0)
	# Screws in the corners.
	for corner: Vector2 in [r.position + Vector2(22, 22), Vector2(r.end.x - 22, r.position.y + 22), Vector2(r.position.x + 22, r.end.y - 22), r.end - Vector2(22, 22)]:
		draw_circle(corner, 9.0, Color(0.1, 0.1, 0.1))
		draw_circle(corner, 7.0, Color(0.42, 0.41, 0.39))
		draw_line(corner + Vector2(-5, -2), corner + Vector2(5, 2), Color(0.08, 0.08, 0.08), 2.0)

	# The brass plug, from the shear line down.
	var plug := Rect2(Vector2(r.position.x + 18.0, layout["shear"]), Vector2(r.size.x - 36.0, layout["plug_bottom"] - layout["shear"]))
	var plug_color := BRASS.lerp(SET_GLOW, _won_glow())
	draw_rect(plug, plug_color.darkened(0.25))
	_vertical_gradient(plug, Color(1, 0.95, 0.8, 0.28), Color(0.2, 0.1, 0.0, 0.35))
	draw_rect(plug, BRASS_DARK, false, 2.0)
	# The keyway: a dark slot along the bottom of the plug for the pick.
	var keyway := Rect2(Vector2(r.position.x, layout["rest"] + unit * 0.05), Vector2(r.size.x * 0.94, unit * 0.42))
	draw_rect(keyway, Color(0.03, 0.025, 0.02))
	draw_line(keyway.position, Vector2(keyway.end.x, keyway.position.y), Color(0, 0, 0, 0.8), 3.0)

	# Chambers bored through the housing and plug.
	var width: float = layout["width"]
	for i in _pins.size():
		var cx := _pin_x(layout, i)
		var bore := Rect2(Vector2(cx - width / 2.0 - 3.0, layout["top"]), Vector2(width + 6.0, layout["rest"] - layout["top"] + 4.0))
		draw_rect(bore, Color(0.04, 0.04, 0.045))
		draw_line(bore.position, Vector2(bore.position.x, bore.end.y), Color(0, 0, 0, 0.9), 3.0)
		draw_line(Vector2(bore.end.x, bore.position.y), bore.end, Color(1, 1, 1, 0.06), 2.0)


func _draw_pin(layout: Dictionary, i: int) -> void:
	var pin := _pins[i]
	var unit: float = layout["unit"]
	var width: float = layout["width"]
	var cx := _pin_x(layout, i)
	var shear: float = layout["shear"]
	var lift := float(pin["lift"])
	var key_len := float(pin["key"]) * unit
	var driver_len := (1.3 - float(pin["key"])) * unit
	var bounce := sin(float(pin["drop"]) * PI * 3.0) * float(pin["drop"]) * unit * 0.06
	var tremor := 0.0
	if i == _target and i == _binding_pin() and _state == "play" and not pin["set"]:
		tremor = sin(_time * (70.0 if _lifting else 9.0)) * unit * (0.012 if _lifting else 0.005)
	var key_bottom: float = layout["rest"] - lift * unit + bounce + tremor
	var driver_bottom := key_bottom - key_len
	if pin["set"]:
		# The driver is caught above the shear line; the key pin drops back.
		key_bottom = layout["rest"] + bounce
		driver_bottom = shear - 1.0
	var driver_top := driver_bottom - driver_len
	# Spring from the top of the chamber to the driver.
	_draw_spring(Vector2(cx, layout["top"] + 2.0), Vector2(cx, driver_top), width * 0.42)
	# Driver pin: steel, flat ends.
	var driver := Rect2(Vector2(cx - width / 2.0, driver_top), Vector2(width, driver_len))
	draw_rect(driver, STEEL_DARK.lerp(STEEL, 0.55))
	draw_rect(Rect2(driver.position + Vector2(width * 0.15, 2), Vector2(width * 0.18, driver_len - 4)), Color(1, 1, 1, 0.35))
	draw_rect(driver, STEEL_DARK, false, 1.5)
	# Key pin: brass, rounded tip where the pick pushes.
	var key_top := key_bottom - key_len
	var tip := width * 0.35
	var points := PackedVector2Array([
		Vector2(cx - width / 2.0, key_top), Vector2(cx + width / 2.0, key_top),
		Vector2(cx + width / 2.0, key_bottom - tip), Vector2(cx, key_bottom), Vector2(cx - width / 2.0, key_bottom - tip)])
	var brass := BRASS.lerp(SET_GLOW, float(pin["flash"]) * 0.6)
	draw_colored_polygon(points, brass)
	draw_rect(Rect2(Vector2(cx - width * 0.32, key_top + 2), Vector2(width * 0.16, key_len - tip - 2)), Color(1, 0.95, 0.75, 0.45))
	points.append(points[0])
	draw_polyline(points, BRASS_DARK, 1.5)
	# The gap between them, marked so you can see it ride up to the line.
	if not pin["set"]:
		var near := clampf(1.0 - absf(driver_bottom - shear) / (unit * 0.35), 0.0, 1.0)
		draw_line(Vector2(cx - width * 0.7, driver_bottom), Vector2(cx + width * 0.7, driver_bottom), Color(SHEAR, 0.25 + near * 0.6), 2.0)
	if float(pin["flash"]) > 0.0:
		var f := float(pin["flash"])
		draw_arc(Vector2(cx, shear), width * (1.0 + (1.0 - f) * 2.5), 0.0, TAU, 32, Color(SET_GLOW, f * 0.8), 3.0)


func _draw_spring(from: Vector2, to: Vector2, half_width: float) -> void:
	var length := to.y - from.y
	var coils := 9
	var points := PackedVector2Array([from])
	for k in coils * 2:
		var t := (k + 0.5) / float(coils * 2)
		var side := half_width if k % 2 == 0 else -half_width
		points.append(Vector2(from.x + side, from.y + length * t))
	points.append(to)
	draw_polyline(points, Color(0.55, 0.56, 0.58), 2.0, true)


## The shear line: where the plug meets the housing. Glows brightest over the
## pin under the pick.
func _draw_shear_line(layout: Dictionary) -> void:
	var r: Rect2 = layout["rect"]
	var y: float = layout["shear"]
	draw_line(Vector2(r.position.x + 18.0, y), Vector2(r.end.x - 18.0, y), Color(SHEAR, 0.22), 2.0)
	var width: float = layout["width"]
	for i in _pins.size():
		var cx := _pin_x(layout, i)
		var set_pin: bool = _pins[i]["set"]
		var color := SET_GLOW if set_pin else SHEAR
		var strength := 1.0 if set_pin or i == _target else 0.4
		for k in 3:
			draw_line(Vector2(cx - width, y), Vector2(cx + width, y), Color(color, strength * (0.12 + 0.25 * (2 - k) / 2.0)), 2.0 + k * 4.0)
		draw_line(Vector2(cx - width, y), Vector2(cx + width, y), Color(color, strength), 1.5)
	draw_string(_font, Vector2(r.end.x + 14.0, y + 5.0), "SHEAR LINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(SHEAR, 0.55))


func _draw_tools(layout: Dictionary) -> void:
	var r: Rect2 = layout["rect"]
	var unit: float = layout["unit"]
	# Tension wrench: an L of flat steel in the bottom of the keyway.
	var wrench_y: float = layout["rest"] + unit * 0.36
	var bite := _target == _binding_pin() and _state == "play"
	var wrench_color := STEEL_DARK.lerp(MenuStyle.AMBER, 0.5 if bite else 0.0)
	draw_line(Vector2(r.position.x + 30.0, wrench_y), Vector2(r.position.x - 40.0, wrench_y), wrench_color, 7.0)
	draw_line(Vector2(r.position.x - 40.0, wrench_y - 3.0), Vector2(r.position.x - 40.0, wrench_y + unit * 1.1), wrench_color, 7.0)

	# The pick: grip outside the lock, shaft through the keyway, hook up under
	# the key pin. It tilts as you lift and slides in fresh after a snap.
	var pin := _current()
	var lift := float(pin.get("lift", 0.0)) if not pin.get("set", false) else 0.0
	var slide := (1.0 - ease(_pick_in, 0.4)) * r.size.x * 0.7
	var tip_x := _pin_x(layout, _pick_x) - slide
	var tip_y: float = layout["rest"] - lift * unit
	var pivot := Vector2(r.position.x - 10.0 - slide, layout["rest"] + unit * 0.3)
	var hook := Vector2(tip_x, tip_y + unit * 0.02)
	var heel := Vector2(tip_x - unit * 0.16, tip_y + unit * 0.24)
	var strain_color := STEEL.lerp(DANGER, clampf((_strain - 0.3) * 1.6, 0.0, 1.0))
	var tremble := Vector2(0, sin(_time * 90.0) * _strain * 2.5) if _lifting else Vector2.ZERO
	var handle_end := pivot + (pivot - heel).normalized() * r.size.x * 0.32
	draw_line(handle_end, heel + tremble, Color(0, 0, 0, 0.5), 9.0)
	draw_line(pivot, heel + tremble, strain_color, 5.0)
	draw_line(heel + tremble, hook + tremble, strain_color, 5.0)
	draw_circle(hook + tremble, 3.0, strain_color)
	# Rag-wrapped grip.
	var grip_dir := (handle_end - pivot).normalized()
	var grip_start := pivot + grip_dir * r.size.x * 0.06
	draw_line(grip_start, handle_end, Color(0.32, 0.1, 0.07), 16.0)
	for k in 8:
		var at := grip_start.lerp(handle_end, (k + 0.5) / 8.0)
		var across := grip_dir.orthogonal() * 8.0
		draw_line(at - across + grip_dir * 3.0, at + across - grip_dir * 3.0, Color(0.18, 0.05, 0.03), 2.0)


func _draw_heading(r: Rect2) -> void:
	var at := Vector2(r.position.x, r.position.y - 30.0)
	draw_string(_bold, at, "PIN TUMBLER  ·  CUTAWAY", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(MenuStyle.AMBER, 0.75))
	draw_line(at + Vector2(0, 10), at + Vector2(r.size.x, 10), Color(MenuStyle.AMBER_DIM, 0.35), 1.0)


func _draw_unlocked(r: Rect2) -> void:
	var t := minf(_state_time / 0.35, 1.0)
	var grow := lerpf(1.6, 1.0, ease(t, 0.3))
	var text := "UNLOCKED"
	var font_size := int(64 * grow)
	var width := _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(r.get_center().x - width / 2.0, r.end.y + 90.0)
	draw_string(_bold, at + Vector2(3, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.6 * t))
	draw_string(_bold, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(SET_GLOW, t))


func _won_glow() -> float:
	return minf(_state_time / 0.5, 1.0) if _state == "won" else 0.0


func _vertical_gradient(r: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))


## The lock seen from the front: a brass face with its keyway, turning when it opens.
class LockFace:
	extends Control

	var angle := 0.0
	var gold := 0.0

	func _draw() -> void:
		var centre := size / 2.0
		var radius := minf(size.x, size.y) * 0.42
		draw_circle(centre + Vector2(4, 6), radius + 8.0, Color(0, 0, 0, 0.45))
		draw_circle(centre, radius + 8.0, Color(0.2, 0.2, 0.21))
		draw_arc(centre, radius + 8.0, 0.0, TAU, 48, Color(0.4, 0.39, 0.37), 2.0)
		var face := LockpickGame.BRASS.lerp(LockpickGame.SET_GLOW, gold * 0.7)
		for i in 10:
			var t := float(i) / 10.0
			draw_circle(centre - Vector2(radius, radius) * 0.18 * t, radius * (1.0 - t * 0.55), face.lerp(Color(1, 0.95, 0.8), t * 0.35))
		draw_arc(centre, radius, 0.0, TAU, 48, LockpickGame.BRASS_DARK, 3.0)
		# Keyway, turned by `angle`.
		draw_set_transform(centre, angle)
		var slot := PackedVector2Array([Vector2(-4, -radius * 0.62), Vector2(4, -radius * 0.62), Vector2(4, radius * 0.1), Vector2(10, radius * 0.25), Vector2(4, radius * 0.4), Vector2(4, radius * 0.62), Vector2(-4, radius * 0.62)])
		draw_colored_polygon(slot, Color(0.05, 0.035, 0.02))
		draw_set_transform(Vector2.ZERO)
		if gold > 0.0:
			draw_arc(centre, radius + 14.0 + gold * 6.0, 0.0, TAU, 48, Color(LockpickGame.SET_GLOW, (1.0 - gold) * 0.8), 3.0)

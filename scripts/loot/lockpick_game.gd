class_name LockpickGame
extends Control
## The lock picking minigame: a pin tumbler lock sawn in half under a work
## lamp (LockModel, in 3D), with the world blurred and darkened behind it.
##
## Each pin is a brass key pin under a steel driver pin, pushed down by a
## spring. The tension wrench turns the plug a hair, so one pin at a time
## binds. Push that pin up until the gap between its two halves sits on the
## shear line (the plug's top edge) and let go: it sets with a click, the plug
## gives a little and the next pin binds. Pins that aren't binding ride up
## loose and fall straight back.
##
## A pin that's binding strains the pick for as long as you hold it up, and
## pushing past the line strains it a lot more. At full strain it snaps,
## costing a lockpick and letting a set pin slip.
##
## Better locks have spools (from SPOOLS): drivers shaped like cotton reels,
## which hang up short of the line. The plug kicks as if it had set, but it
## hasn't. Let go, then push it again to carry it the rest of the way.
##
## Controls: mouse or A/D to move the pick between pins. Hold the left mouse
## button and push the mouse up to lift (it follows your hand, down as well as
## up), or hold W, Up or Space to lift steadily. Let go to set. Esc to give up.
## Call start(), then wait for finished.

signal finished(success: bool)

## Chance that a lock picked open sets the PA off about tampering.
const PA_WARNING_CHANCE := 0.3

## Per lock level (Stash.lock_level 1 to 3).
const PIN_COUNTS: Array[int] = [3, 4, 5]
const SPOOLS: Array[int] = [0, 1, 2]
## How close to the shear line the gap has to be, in lift units (a key pin's
## full travel is about 1).
const WINDOWS: Array[float] = [0.1, 0.075, 0.055]
## Lifting with a key, in lift units a second.
const LIFT_SPEEDS: Array[float] = [0.42, 0.5, 0.58]
## The most a pin can move in a second however hard the mouse is pushed: a
## binding pin drags, a loose one flies up.
const BINDING_SPEED := 0.95
const LOOSE_SPEED := 3.5
const MAX_LIFT := 0.95
## How far short of the line a spool hangs up.
const SPOOL_SHORT := 0.17
## Strain is 0 to 1; at 1 the pick snaps. A second of holding a binding pin,
## of holding it past the line, and letting go from there.
const STRAIN_HOLD: Array[float] = [0.07, 0.1, 0.13]
const STRAIN_PAST_LINE := 0.55
const STRAIN_OVERSET := 0.22
const STRAIN_DECAY := 0.09
const PICK_SPEED := 14.0
## How far the plug gives for each pin set, and when a spool hangs up.
const TURN_PER_PIN := 0.022
const TURN_SPOOL := 0.05
const WIN_TIME := 1.7
const LOSE_TIME := 1.6

const SHEAR := LockModel.SHEAR
const SET_GLOW := Color(1.0, 0.78, 0.3)
const DANGER := Color(1.0, 0.36, 0.26)
const PLAIN := Color(0.9, 0.88, 0.84)
const DIM := Color(0.68, 0.66, 0.62)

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

## Each pin: key (key pin length), spool, caught (the spool's hung up), lift
## (current), set, flash (0..1 after setting), drop (0..1 bounce after falling
## back).
var _pins: Array[Dictionary] = []
var _order: Array[int] = []
var _bind_step := 0
var _level := 1
var _window := 0.1
var _target := 0
var _pick_x := 0.0
var _lifting := false
## Lifting with the mouse: where it was pressed and how far it's gone since.
var _by_mouse := false
var _press_y := 0.0
var _press_lift := 0.0
var _hand := 0.0
var _strain := 0.0
var _warned := false
var _in_window := false
var _inventory: Inventory
var _state := "idle"  # idle, play, won, lost
var _state_time := 0.0
var _time := 0.0
var _shake := 0.0
var _turn := 0.0
## 0..1: a fresh pick sliding in after one snaps.
var _pick_in := 1.0
var _felt_pin := -1
## Sparks off the lock: position, velocity, life left, colour.
var _sparks: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _font: Font
var _bold: Font

var _model: LockModel
var _front: Control
var _halo: Control
var _pool: TextureRect
var _hud: LockHud
var _sound: AudioStreamPlayer
var _creak: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = MenuStyle.font(600, 2)
	_bold = MenuStyle.font(900, 10)
	add_child(make_backdrop(Color(1.0, 0.62, 0.32), 0.7))
	# The lamp's pool of light on whatever's behind.
	_pool = TextureRect.new()
	_pool.texture = soft_spot()
	_pool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pool.modulate = Color(1.0, 0.6, 0.27, 0.34)
	add_child(_pool)
	_model = LockModel.new()
	_model.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_model)
	_halo = Control.new()
	_halo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.material = CanvasItemMaterial.new()
	(_halo.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.draw.connect(_draw_halo)
	add_child(_halo)
	_front = Control.new()
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_hud = LockHud.new("PICKING THE LOCK", MenuStyle.AMBER, [
		["MOUSE  /  A D", "choose a pin"], ["HOLD CLICK + PUSH UP  /  W", "lift it"],
		["LET GO", "on the line to set it"], ["ESC", "give up"]])
	add_child(_hud)
	_sound = _player(4)
	_creak = _player(1)
	visible = false


func _player(voices: int) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.bus = &"SFX"
	audio.max_polyphony = voices
	add_child(audio)
	return audio


## A round glow, white in the middle and fading to nothing.
static func soft_spot() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	gradient.add_point(0.35, Color(1, 1, 1, 0.38))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	return texture


## The world behind a lock game, blurred, darkened and tinted.
static func make_backdrop(tint: Color, darkness: float) -> ColorRect:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = BACKDROP_SHADER
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("darkness", darkness)
	backdrop.material = material
	return backdrop


## Starts a lock of level 1 to 3 for a container called `title`, using
## lockpicks from `inventory`. `window_bonus` widens the shear line window
## (0.16 for 16% wider; the Lockpicking skill).
func start(level: int, inventory: Inventory, title: String, window_bonus: float = 0.0) -> void:
	_rng.randomize()
	_level = clampi(level, 1, 3)
	_inventory = inventory
	_window = WINDOWS[_level - 1] * (1.0 + window_bonus)
	_pins.clear()
	_order.clear()
	for i in PIN_COUNTS[_level - 1]:
		# Key pins of different lengths, so each gap sits at its own height.
		_pins.append({"key": _rng.randf_range(0.28, 0.72), "spool": false, "caught": false, "lift": 0.0, "set": false, "flash": 0.0, "drop": 0.0})
		_order.append(i)
	_shuffle(_order)
	# Never the first to bind, so the lock shows you an honest pin first.
	for k in SPOOLS[_level - 1]:
		_pins[_order[_order.size() - 1 - k]]["spool"] = true
	_bind_step = 0
	_target = 0
	_pick_x = 0.0
	_lifting = false
	_strain = 0.0
	_pick_in = 0.0
	_felt_pin = -1
	_shake = 0.0
	_turn = 0.0
	_sparks.clear()
	_state = "play"
	_state_time = 0.0
	_model.build(_pins)
	_hud.name_lock(title, Stash.LOCK_NAMES[_level - 1])
	_hud.say("Feel for the pin that binds. Push it up to the line, then let go.", PLAIN)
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
	var motion := event as InputEventMouseMotion
	if event is InputEventKey and event.is_echo():
		pass
	elif event.is_action_pressed("release_mouse"):
		_give_up()
	elif _is_lift_event(event):
		var click := event as InputEventMouseButton
		if event.is_pressed() and not _lifting:
			_grab(click.position.y if click else 0.0, click != null)
		elif not event.is_pressed() and _lifting and _by_mouse == (click != null):
			_release()
	elif not _lifting and _is_key(event, [KEY_A, KEY_LEFT]):
		_move_pick(-1)
	elif not _lifting and _is_key(event, [KEY_D, KEY_RIGHT]):
		_move_pick(1)
	elif motion:
		if _lifting:
			if _by_mouse:
				_hand = _press_lift + (_press_y - motion.position.y) / _model.travel_pixels()
		else:
			var pin := _model.pin_under(motion.position)
			if pin != -1 and pin != _target:
				_target = pin
				_felt_pin = -1
		handled = false
	elif not event is InputEventKey:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# The button can come up in another window, where we'd never hear of it.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _lifting:
		_lifting = false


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


func _grab(mouse_y: float, by_mouse: bool) -> void:
	_lifting = true
	_by_mouse = by_mouse
	_press_y = mouse_y
	_press_lift = float(_pins[_target]["lift"])
	_hand = _press_lift
	_warned = false
	_in_window = false


func _give_up() -> void:
	_lifting = false
	_state = "lost"
	_state_time = LOSE_TIME - 0.25
	_hud.say("You ease the pick out.", DIM)


# --- Play ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_shake = maxf(_shake - delta * 2.5, 0.0)
	_pick_in = minf(_pick_in + delta * 1.8, 1.0)
	for i in _pins.size():
		var pin := _pins[i]
		pin["flash"] = maxf(float(pin["flash"]) - delta * 1.6, 0.0)
		pin["drop"] = maxf(float(pin["drop"]) - delta * 3.0, 0.0)
		if i != _target or not _lifting:
			pin["lift"] = move_toward(float(pin["lift"]), _resting_lift(pin), delta * 6.0)
	_move_sparks(delta)
	var turned := 0.0
	match _state:
		"play":
			_play(delta)
			turned = _bind_step * TURN_PER_PIN + (TURN_SPOOL if _spool_caught() else 0.0)
		"won":
			_state_time += delta
			turned = PI / 2.0
			if _state_time >= WIN_TIME:
				_finish(true)
		"lost":
			_state_time += delta
			if _state_time >= LOSE_TIME:
				_finish(false)
	if _state == "won":
		_turn = lerpf(_bind_step * TURN_PER_PIN, turned, ease(clampf((_state_time - 0.12) / 0.75, 0.0, 1.0), -2.4))
	else:
		_turn = lerpf(_turn, turned, 1.0 - exp(-delta * 16.0))
	_model.position = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * 9.0
	_model.show_state({
		"pins": _pins, "target": _target, "pick_x": _pick_x, "binding": _binding_pin() if _state == "play" else -1,
		"lifting": _lifting, "strain": _strain, "pick_in": _pick_in, "turn": _turn,
		"won": minf(_state_time / 0.5, 1.0) if _state == "won" else 0.0, "time": _time}, delta)
	var pool := Vector2(size.y * 2.1, size.y * 1.5)
	_pool.size = pool
	_pool.position = (size - pool) / 2.0 + (get_local_mouse_position() - size / 2.0).limit_length(size.x / 2.0) * 0.12
	_halo.queue_redraw()
	_front.queue_redraw()


func _spool_caught() -> bool:
	return _pins.any(func(pin: Dictionary) -> bool: return pin["caught"] and not pin["set"])


## Where a pin sits when the pick's off it: at the bottom, unless it's a spool
## that's hung up.
func _resting_lift(pin: Dictionary) -> float:
	return 1.0 - SPOOL_SHORT - float(pin["key"]) if pin["caught"] and not pin["set"] else 0.0


func _play(delta: float) -> void:
	_pick_x = move_toward(_pick_x, float(_target), delta * PICK_SPEED * maxf(absf(float(_target) - _pick_x), 0.3))
	var pin := _pins[_target]
	var arrived := absf(_pick_x - _target) < 0.05 and _pick_in > 0.6
	var binding := _target == _binding_pin()
	# Resting the pick on the binding pin, you feel it: a tick and a tremor.
	if arrived and not _lifting and _felt_pin != _target and not pin["set"]:
		_felt_pin = _target
		if binding:
			_play_sound(LootSounds.tick(), -10.0, 1.0)
			_hud.say("That one's binding. Push it up gently.", MenuStyle.AMBER)
		else:
			_hud.say("Loose. It's not holding the plug.", DIM)
	var creaking := false
	if _lifting and arrived and not pin["set"]:
		_lift(pin, binding, delta)
		creaking = binding and float(pin["lift"]) > 0.05
	else:
		_strain = maxf(_strain - STRAIN_DECAY * delta, 0.0)
	_creak_along(creaking, float(pin["lift"]) + float(pin["key"]))


func _lift(pin: Dictionary, binding: bool, delta: float) -> void:
	if not _by_mouse:
		_hand += LIFT_SPEEDS[_level - 1] * (1.0 if binding else 2.0) * delta
	var most := MAX_LIFT
	var hung: bool = binding and pin["spool"] and not pin["caught"]
	if hung:
		most = 1.0 - SPOOL_SHORT - float(pin["key"])
	_hand = minf(_hand, MAX_LIFT)
	var speed := BINDING_SPEED if binding else LOOSE_SPEED
	pin["lift"] = clampf(move_toward(float(pin["lift"]), _hand, speed * delta), _resting_lift(pin), most)
	if not binding:
		return
	if hung and is_equal_approx(float(pin["lift"]), most):
		pin["caught"] = true
		_press_lift = most
		_hand = most
		_lifting = false
		pin["flash"] = 0.35
		_play_sound(LootSounds.false_set(), -3.0, 1.0)
		_hud.say("It catches, but it isn't set. A spool. Push it again.", SHEAR)
		return
	var past := float(pin["lift"]) + float(pin["key"]) - 1.0
	_strain += STRAIN_HOLD[_level - 1] * delta
	if absf(past) <= _window:
		if not _in_window:
			_in_window = true
			_play_sound(LootSounds.tick(), -5.0, 1.35)
			_hud.say("There. Let go.", SHEAR)
	else:
		_in_window = false
	if past > _window:
		_strain += STRAIN_PAST_LINE * delta
		if not _warned:
			_warned = true
			_hud.say("Too far. The pick's bending. Ease it down!", DANGER)
	_strain_check()


func _release() -> void:
	_lifting = false
	var pin := _pins[_target]
	var lift := float(pin["lift"])
	if pin["set"] or lift - _resting_lift(pin) < 0.04:
		return
	var gap := lift + float(pin["key"])
	if _target == _binding_pin() and absf(gap - 1.0) <= _window:
		pin["set"] = true
		pin["flash"] = 1.0
		pin["lift"] = 0.0
		_bind_step += 1
		_felt_pin = -1
		_spark(_model.shear_on_screen(_target), 14, SET_GLOW)
		_play_sound(LootSounds.set_pin(), -4.0, 0.92 + 0.07 * _bind_step)
		if _bind_step >= _pins.size():
			_win()
		else:
			_hud.say("Click. It's set, and the plug gives. Find the next.", SET_GLOW)
		return
	pin["drop"] = 1.0
	_play_sound(LootSounds.drop(), -8.0, _rng.randf_range(0.9, 1.1))
	if _target != _binding_pin():
		_hud.say("It springs back. That pin wasn't binding.", DIM)
	elif gap > 1.0:
		_strain += STRAIN_OVERSET
		_hud.say("Overset. The pick bends as the pin slams down.", DANGER)
		_strain_check()
	else:
		_hud.say("Not high enough. It drops back.", DIM)


func _strain_check() -> void:
	if _strain < 1.0:
		return
	_strain = 0.0
	_lifting = false
	_shake = 1.0
	_spark(_model.shear_on_screen(_target) + Vector2(0.0, _model.travel_pixels()), 22, Color(0.85, 0.9, 1.0))
	_play_sound(LootSounds.snap(), -2.0, 1.0)
	_inventory.remove("lockpick", 1)
	for pin in _pins:
		pin["caught"] = false
	# The tension slips and the last pin that set falls back.
	if _bind_step > 0:
		_bind_step -= 1
		var slipped: Dictionary = _pins[_order[_bind_step]]
		slipped["set"] = false
		slipped["drop"] = 1.0
	_pick_in = 0.0
	_felt_pin = -1
	if _inventory.count("lockpick") <= 0:
		_state = "lost"
		_state_time = 0.0
		_hud.say("SNAP. That was your last pick.", DANGER)
	else:
		_hud.say("SNAP. A pin slips. You fit another pick.", DANGER)


func _win() -> void:
	_state = "won"
	_state_time = 0.0
	_play_sound(LootSounds.unlock(), 0.0, 1.0)
	_hud.say("The plug turns. It's open.", SET_GLOW)
	for i in _pins.size():
		_spark(_model.shear_on_screen(i), 8, SET_GLOW)
	# Now and then the PA happens to remind everyone about tampering.
	if randf() < PA_WARNING_CHANCE:
		PaSystem.announce_event(get_tree(), "lockpick")


func _finish(success: bool) -> void:
	if _state == "idle":
		return
	_state = "idle"
	_creak.stop()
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


## Metal under load: rises as the gap nears the line.
func _creak_along(on: bool, gap: float) -> void:
	if not on:
		_creak.stop()
		return
	if not _creak.playing:
		_creak.stream = LootSounds.creak()
		_creak.play()
	_creak.pitch_scale = clampf(0.6 + gap * 0.6, 0.6, 1.5)
	_creak.volume_db = lerpf(-24.0, -10.0, clampf(_strain, 0.0, 1.0))


# --- Drawn over the lock ----------------------------------------------------------

func _spark(at: Vector2, amount: int, color: Color) -> void:
	for i in amount:
		var way := Vector2.from_angle(_rng.randf_range(-PI, 0.0)) * _rng.randf_range(60.0, 330.0)
		_sparks.append({"at": at, "speed": way, "life": _rng.randf_range(0.3, 0.8), "color": color})


func _move_sparks(delta: float) -> void:
	for spark in _sparks:
		spark["speed"] = (spark["speed"] as Vector2) * (1.0 - delta * 1.5) + Vector2(0.0, 620.0 * delta)
		spark["at"] = (spark["at"] as Vector2) + (spark["speed"] as Vector2) * delta
		spark["life"] = float(spark["life"]) - delta
	_sparks = _sparks.filter(func(spark: Dictionary) -> bool: return spark["life"] > 0.0)


## Light spilling from the shear line, brightest as a pin comes up to it.
func _draw_halo() -> void:
	for i in _pins.size():
		var pin := _pins[i]
		var strength := 0.0
		var color := SHEAR
		if pin["set"]:
			color = SET_GLOW
			strength = 0.3 + float(pin["flash"]) * 0.7
		elif i == _target and _state == "play":
			var near := clampf(1.0 - absf(float(pin["lift"]) + float(pin["key"]) - 1.0) / 0.3, 0.0, 1.0)
			strength = 0.12 + near * near * 0.55
		if strength > 0.0:
			var across := _model.travel_pixels() * (1.1 + strength * 0.8)
			var spot := Vector2(across, across * 0.8)
			_halo.draw_texture_rect(_pool.texture, Rect2(_model.shear_on_screen(i) - spot / 2.0, spot), false, Color(color, strength))


func _draw_front() -> void:
	if _pins.is_empty():
		return
	for spark in _sparks:
		var at: Vector2 = spark["at"]
		var tail: Vector2 = spark["speed"]
		_front.draw_line(at, at - tail * 0.035, Color(spark["color"], minf(float(spark["life"]) * 3.0, 1.0)), 2.0, true)
	for i in _pins.size():
		var flash := float(_pins[i]["flash"])
		if flash > 0.0 and _pins[i]["set"]:
			_front.draw_arc(_model.shear_on_screen(i), 22.0 + (1.0 - flash) * 70.0, 0.0, TAU, 48, Color(SET_GLOW, flash * flash * 0.8), 3.0, true)
	if _state == "play" and _pick_in >= 1.0:
		_draw_pointer()
	_draw_gauges()
	if _state == "won":
		_draw_unlocked()


## A small bracket over the pin the pick's under, saying what you can feel.
func _draw_pointer() -> void:
	var top := _model.point_on_screen(Vector3(_model.pin_x(_pick_x), LockModel.BODY_TOP + 0.3, 0.1))
	var color := DIM
	var word := "LOOSE"
	if _pins[_target]["set"]:
		color = SET_GLOW
		word = "SET"
	elif _target == _binding_pin():
		color = SHEAR if _pins[_target]["caught"] else MenuStyle.AMBER
		word = "SPOOL" if _pins[_target]["caught"] else "BINDING"
	_front.draw_colored_polygon(PackedVector2Array([top + Vector2(-6, -9), top + Vector2(6, -9), top]), color)
	_front.draw_string(_font, top + Vector2(-60.0, -17.0), word, HORIZONTAL_ALIGNMENT_CENTER, 120.0, 11, color)


## Top right: a mark for each pin, the picks you've left, and the strain.
func _draw_gauges() -> void:
	var right := size.x - LockHud.EDGE
	var y := 52.0
	var count := _pins.size()
	for i in count:
		var box := Rect2(right - (count - i) * 30.0 + 8.0, y - 8.0, 22.0, 8.0)
		var done := i < _bind_step
		_front.draw_rect(box, Color(SET_GLOW, 0.95) if done else Color(1, 1, 1, 0.13))
	_front.draw_string(_font, Vector2(right - 420.0, y), "PINS", HORIZONTAL_ALIGNMENT_RIGHT, 408.0 - count * 30.0, 11, DIM)

	y += 30.0
	var picks := _inventory.count("lockpick") if _inventory else 0
	var shown := mini(picks, 10)
	var color := DANGER if picks <= 1 else Color(0.8, 0.83, 0.88)
	for i in shown:
		var x := right - 4.0 - i * 11.0
		_front.draw_polyline(PackedVector2Array([Vector2(x - 3.0, y - 12.0), Vector2(x, y - 9.0), Vector2(x, y + 5.0)]), color, 2.0, true)
	_front.draw_string(_font, Vector2(right - 420.0, y), "PICKS  %d" % picks, HORIZONTAL_ALIGNMENT_RIGHT, 408.0 - shown * 11.0, 11, color if picks <= 1 else DIM)

	y += 30.0
	var bar := Rect2(right - 142.0, y - 8.0, 142.0, 8.0)
	_front.draw_rect(bar, Color(1, 1, 1, 0.13))
	var strain := clampf(_strain, 0.0, 1.0)
	_front.draw_rect(Rect2(bar.position, Vector2(bar.size.x * strain, bar.size.y)), Color(0.8, 0.83, 0.88).lerp(DANGER, clampf(strain * 1.6 - 0.2, 0.0, 1.0)))
	_front.draw_string(_font, Vector2(right - 420.0, y), "STRAIN", HORIZONTAL_ALIGNMENT_RIGHT, 266.0, 11, DANGER if strain > 0.6 else DIM)


func _draw_unlocked() -> void:
	var t := clampf((_state_time - 0.45) / 0.35, 0.0, 1.0)
	if t <= 0.0:
		return
	var font_size := int(lerpf(76.0, 58.0, ease(t, 0.3)))
	var at := Vector2(0.0, size.y - 138.0)
	_front.draw_string(_bold, at + Vector2(3, 4), "UNLOCKED", HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(0, 0, 0, 0.6 * t))
	_front.draw_string(_bold, at, "UNLOCKED", HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(SET_GLOW, t))

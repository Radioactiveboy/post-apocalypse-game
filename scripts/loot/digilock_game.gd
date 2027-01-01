class_name DigilockGame
extends Control
## The Digi-Lock minigame: hacking an electronic lock, the way LockpickGame
## picks a mechanical one.
##
## The lock is a set of cipher rings turning round a core. Each ring has
## glyphs spaced round it, one of which is its key. The core shows the key for
## the ring you're on. Hold to brake the ring, and let go as its key glyph
## passes under the gate at the top: it locks, and the beam gets that much
## nearer the core. Take them in any order, but each one that falls sets the
## rest turning faster. On better locks they change direction too.
##
## Two things push back. The trace creeps round the outside all the time,
## quicker while you're holding, and jumps if you let go on the wrong glyph
## (between glyphs is safe). And a red sweep goes round and round: be holding
## a ring when it crosses the gate and it burns you. Trace full, you're out.
##
## Controls: mouse, or W/S, A/D or the arrows, to choose a ring. Hold the left
## mouse button or Space to brake it, let go to lock it. Esc to pull out.
## Call start(), then wait for finished. What equipment it takes is up to
## whoever calls it (DigiLock).
##
## The picture is digilock_dial.gdshader; this keeps the numbers in it.

signal finished(success: bool)

## Per lock level, 1 to 3.
const RING_COUNTS: Array[int] = [3, 4, 5]
const SLOT_COUNTS: Array[int] = [6, 7, 8]
const RING_STEPS: Array[float] = [0.2, 0.16, 0.125]
const HALF_BANDS: Array[float] = [0.07, 0.06, 0.053]
## How far off the gate a glyph can be, in radians.
const TOLERANCES: Array[float] = [0.2, 0.155, 0.12]
## Radians a second, slowest and fastest.
const SPEEDS: Array[Vector2] = [Vector2(0.7, 0.95), Vector2(0.85, 1.2), Vector2(1.0, 1.45)]
const FASTER_PER_RING := 0.1
const BRAKED := 0.3
## Seconds for the sweep to go round.
const SWEEP_TIMES: Array[float] = [8.0, 6.5, 5.2]
const SWEEP_WARNING := 0.9
## The trace is 0 to 1; at 1 you're caught.
const TRACE_IDLE: Array[float] = [0.007, 0.009, 0.011]
const TRACE_HOLDING := 0.02
const TRACE_WRONG: Array[float] = [0.12, 0.15, 0.18]
const TRACE_BURNT: Array[float] = [0.15, 0.18, 0.22]
const OUTER_RADIUS := 0.8
const MOST_RINGS := 5
const MOST_SLOTS := 8
const BOOT_TIME := 1.1
const WIN_TIME := 1.9
const LOSE_TIME := 1.9
const DIAL := preload("res://scripts/loot/digilock_dial.gdshader")

const CYAN := Color(0.5, 0.92, 1.0)
const HOT := Color(1.0, 0.36, 0.7)
const OPEN := Color(0.4, 1.0, 0.68)
const ALARM := Color(1.0, 0.36, 0.32)
const PLAIN := Color(0.86, 0.93, 1.0)
const DIM := Color(0.56, 0.66, 0.76)

## Five rows of five, top first. No two alike even at a glance.
const GLYPHS: Array[String] = [
	"#####" + "#...#" + "#.#.#" + "#...#" + "#####",
	"..#.." + "..#.." + "#####" + "..#.." + "..#..",
	"#...#" + ".#.#." + "..#.." + ".#.#." + "#...#",
	"#####" + "....#" + "..###" + "....." + "..#..",
	"#.#.#" + "#.#.#" + "#####" + "....." + "#####",
	"..#.." + ".#.#." + "#...#" + ".#.#." + "..#..",
	"#...." + "#.###" + "#.#.#" + "###.#" + "....#",
	"###.." + "#.#.." + "#####" + "..#.#" + "..###",
	"#####" + "....." + "#####" + "....." + "#####",
	"#####" + ".###." + "..#.." + ".###." + "#####",
	"##.##" + "##.##" + "....." + "##.##" + "##.##",
	"#...." + "##..." + "#.#.." + "#..#." + "#####",
]

## Each ring: angle, speed (what it wants), going (what it's doing), way (1 or
## -1), turn_in (seconds to a change of direction), glyphs (GLYPHS index for
## each slot), key (which slot), locked, shown (0..1 easing to locked), chosen
## (0..1), flash.
var _rings: Array[Dictionary] = []
var _level := 1
var _tolerance := 0.2
var _target := 0
var _holding := false
var _trace := 0.0
var _sweep := 0.0
var _warned := false
var _state := "idle"  # idle, boot, play, won, lost
var _state_time := 0.0
var _time := 0.0
var _jolt := 0.0
var _burn := 0.0
var _lean := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _bits: PackedInt32Array = []

var _dial: ShaderMaterial
var _front: Control
var _hud: LockHud
var _log: Label
var _lines: PackedStringArray = []
var _font: Font
var _bold: Font
## Several, taken in turn: a player given a new sound drops the old one, and
## the notes should ring on over each other.
var _voices: Array[AudioStreamPlayer] = []
var _hum: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = MenuStyle.font(600, 2)
	_bold = MenuStyle.font(900, 10)
	for rows in GLYPHS:
		var bits := 0
		for i in 25:
			if rows[i] == "#":
				bits |= 1 << i
		_bits.append(bits)
	add_child(LockpickGame.make_backdrop(Color(0.35, 0.55, 1.0), 0.74))
	var face := ColorRect.new()
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial = ShaderMaterial.new()
	_dial.shader = DIAL
	face.material = _dial
	add_child(face)
	_front = Control.new()
	_front.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_hud = LockHud.new("HACKING THE DIGI-LOCK", CYAN, [
		["MOUSE  /  W S", "choose a ring"], ["HOLD CLICK  /  SPACE", "brake it"],
		["LET GO", "when its glyph is in the gate"], ["ESC", "pull out"]])
	add_child(_hud)
	_log = MenuStyle.label("", 10, Color(CYAN, 0.6), 500, 1)
	_log.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_log.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_log.offset_left = LockHud.EDGE
	_log.offset_top = -124.0
	_log.offset_bottom = -124.0
	_log.add_theme_constant_override("line_spacing", 5)
	add_child(_log)
	for i in 4:
		_voices.append(_player(0.0))
	_hum = _player(-17.0)
	visible = false


func _player(volume_db: float) -> AudioStreamPlayer:
	var audio := AudioStreamPlayer.new()
	audio.bus = &"SFX"
	audio.volume_db = volume_db
	add_child(audio)
	return audio


## Starts a Digi-Lock of level 1 to 3 on something called `title`.
## `window_bonus` widens the gate (0.16 for 16% wider; the Lockpicking skill).
func start(level: int, title: String, window_bonus: float = 0.0) -> void:
	_rng.randomize()
	_level = clampi(level, 1, 3)
	var slots := SLOT_COUNTS[_level - 1]
	# Never so wide that there's no safe gap left between two glyphs.
	_tolerance = minf(TOLERANCES[_level - 1] * (1.0 + window_bonus), TAU / slots * 0.4)
	_rings.clear()
	var keys := _some_glyphs(RING_COUNTS[_level - 1])
	for i in RING_COUNTS[_level - 1]:
		var glyphs := _some_glyphs(slots, keys[i])
		var key := _rng.randi_range(0, slots - 1)
		glyphs[key] = keys[i]
		var speeds := SPEEDS[_level - 1]
		var way := 1.0 if i % 2 == 0 else -1.0
		_rings.append({
			"angle": _rng.randf_range(0.0, TAU), "speed": _rng.randf_range(speeds.x, speeds.y), "going": 0.0, "way": way,
			"turn_in": _rng.randf_range(4.0, 9.0), "glyphs": glyphs, "key": key, "locked": false,
			"shown": 0.0, "chosen": 0.0, "flash": 0.0})
	_target = 0
	_holding = false
	_trace = 0.0
	_sweep = PI * 0.75
	_warned = false
	_jolt = 0.0
	_burn = 0.0
	_state = "boot"
	_state_time = 0.0
	_lines.clear()
	_note("link up  /  %s" % title.to_lower())
	_note("%d rings, %d glyphs to a ring" % [_rings.size(), slots])
	_hud.name_lock(title, DigiLock.lock_name(_level))
	_hud.say("Match each ring to the glyph in the core.", PLAIN)
	_send_glyphs()
	_show_dial(0.0)
	_play(DigilockSounds.hold(), -8.0, 0.6)
	_hum.stream = DigilockSounds.hum()
	_hum.play()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


## This many different glyphs, none of them `not_this`.
func _some_glyphs(count: int, not_this := -1) -> Array[int]:
	var all: Array[int] = []
	for i in GLYPHS.size():
		if i != not_this:
			all.append(i)
	for i in range(all.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var temp := all[i]
		all[i] = all[j]
		all[j] = temp
	all.resize(count)
	return all


# --- Input ---------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible or _state in ["idle", "won", "lost"]:
		if visible and event is InputEventKey:
			get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	var key := event as InputEventKey
	var motion := event as InputEventMouseMotion
	if motion:
		if not _holding:
			_choose(_ring_under(motion.position))
		return
	if event.is_action_pressed("release_mouse"):
		_pull_out()
	elif (click and click.button_index == MOUSE_BUTTON_LEFT) or (key and key.physical_keycode == KEY_SPACE and not key.echo):
		if event.is_pressed():
			_hold()
		elif _holding:
			_let_go()
	elif key and key.pressed and not _holding:
		match key.physical_keycode:
			KEY_W, KEY_UP, KEY_A, KEY_LEFT:
				_step(-1)
			KEY_S, KEY_DOWN, KEY_D, KEY_RIGHT:
				_step(1)
	if key or click:
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# The button can come up in another window, where we'd never hear of it.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_holding = false


## Where the dial's middle is, in half screen heights from the screen's.
func _centre() -> Vector2:
	return Vector2(0.0, -0.105)


func _zoom() -> float:
	return 0.87


func _radius(ring: int) -> float:
	return OUTER_RADIUS - ring * RING_STEPS[_level - 1]


## The ring nearest the mouse that's still turning, or -1 if it's off the dial.
func _ring_under(mouse: Vector2) -> int:
	var half := size.y / 2.0
	var out := ((mouse - size / 2.0) / half - _centre()).length() / _zoom()
	if out > OUTER_RADIUS + 0.25:
		return -1
	var best := -1
	var least := INF
	for i in _rings.size():
		var away := absf(out - _radius(i))
		if not _rings[i]["locked"] and away < least:
			least = away
			best = i
	return best


func _step(way: int) -> void:
	var next := _target + way
	while next >= 0 and next < _rings.size():
		if not _rings[next]["locked"]:
			_choose(next)
			return
		next += way


func _choose(ring: int) -> void:
	if ring == -1 or ring == _target:
		return
	_target = ring
	_play(DigilockSounds.blip(), -14.0, 1.0 + ring * 0.12)


func _hold() -> void:
	if _state != "play" or _holding or _rings[_target]["locked"]:
		return
	_holding = true
	_play(DigilockSounds.hold(), -9.0, 1.0)


func _pull_out() -> void:
	_holding = false
	_state = "lost"
	_state_time = LOSE_TIME - 0.3
	_hud.say("You pull the link.", DIM)


# --- Play ----------------------------------------------------------------------

func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_state_time += delta
	_jolt = maxf(_jolt - delta * 2.4, 0.0)
	_burn = maxf(_burn - delta * 1.5, 0.0)
	for i in _rings.size():
		var ring := _rings[i]
		ring["flash"] = maxf(float(ring["flash"]) - delta * 1.7, 0.0)
		ring["shown"] = move_toward(float(ring["shown"]), 1.0 if ring["locked"] else 0.0, delta * 5.0)
		ring["chosen"] = move_toward(float(ring["chosen"]), 1.0 if i == _target and not ring["locked"] else 0.0, delta * 7.0)
	match _state:
		"boot":
			_turn_rings(delta)
			if _state_time >= BOOT_TIME:
				_state = "play"
		"play":
			_turn_rings(delta)
			_move_sweep(delta)
			if _state == "play":
				_add_trace((TRACE_IDLE[_level - 1] + (TRACE_HOLDING if _holding else 0.0)) * delta)
		"won":
			if _state_time >= WIN_TIME:
				_finish(true)
		"lost":
			_turn_rings(delta * 0.3)
			if _state_time >= LOSE_TIME:
				_finish(false)
	_hum.pitch_scale = 1.0 + _trace * 0.5
	_show_dial(delta)
	_front.queue_redraw()


func _breached() -> int:
	return _rings.reduce(func(sum: int, ring: Dictionary) -> int: return sum + (1 if ring["locked"] else 0), 0)


func _turn_rings(delta: float) -> void:
	var rush := 1.0 + _breached() * FASTER_PER_RING
	for i in _rings.size():
		var ring := _rings[i]
		if ring["locked"]:
			# Falls the last hair into line.
			ring["angle"] = float(ring["angle"]) - _off_gate(ring) * (1.0 - exp(-delta * 14.0))
			continue
		var braking := _holding and i == _target
		if _level > 1 and not braking:
			ring["turn_in"] = float(ring["turn_in"]) - delta
			if ring["turn_in"] <= 0.0:
				ring["turn_in"] = _rng.randf_range(5.0, 10.0)
				ring["way"] = -float(ring["way"])
		var want := float(ring["speed"]) * float(ring["way"]) * rush * (BRAKED if braking else 1.0)
		ring["going"] = lerpf(float(ring["going"]), want, 1.0 - exp(-delta * (13.0 if braking else 4.0)))
		ring["angle"] = fposmod(float(ring["angle"]) + float(ring["going"]) * delta, TAU)


## How far a ring's key glyph is from the gate, in radians.
func _off_gate(ring: Dictionary) -> float:
	return wrapf(float(ring["angle"]) + int(ring["key"]) * TAU / SLOT_COUNTS[_level - 1], -PI, PI)


## How far the nearest glyph of any kind is.
func _off_nearest(ring: Dictionary) -> float:
	var wide := TAU / SLOT_COUNTS[_level - 1]
	return wrapf(float(ring["angle"]), -wide / 2.0, wide / 2.0)


func _sweep_left() -> float:
	return (TAU - _sweep) / TAU * SWEEP_TIMES[_level - 1]


func _move_sweep(delta: float) -> void:
	_sweep += TAU / SWEEP_TIMES[_level - 1] * delta
	if not _warned and _sweep_left() < SWEEP_WARNING:
		_warned = true
		if _holding:
			_play(DigilockSounds.warn(), -9.0, 1.0)
	if _sweep < TAU:
		return
	_sweep -= TAU
	_warned = false
	if not _holding:
		return
	_holding = false
	_burn = 1.0
	_jolt = 1.0
	_play(DigilockSounds.deny(), -4.0, 0.8)
	_note("sweep hit on ring %d" % (_target + 1))
	_hud.say("The sweep catches you holding. Let go before it crosses the gate.", ALARM)
	_add_trace(TRACE_BURNT[_level - 1])


func _let_go() -> void:
	_holding = false
	if _state != "play":
		return
	var ring := _rings[_target]
	if absf(_off_gate(ring)) <= _tolerance:
		ring["locked"] = true
		ring["flash"] = 1.0
		_note("ring %d matched" % (_target + 1))
		_play(DigilockSounds.lock(), -5.0, DigilockSounds.STEPS[_breached() - 1])
		if _breached() == _rings.size():
			_win()
			return
		_hud.say("Matched. The rest pick up speed.", OPEN)
		_choose_next()
	elif absf(_off_nearest(ring)) <= _tolerance:
		_jolt = maxf(_jolt, 0.6)
		_play(DigilockSounds.deny(), -7.0, 1.0)
		_note("bad glyph on ring %d" % (_target + 1))
		_hud.say("Wrong glyph. The trace jumps.", ALARM)
		_add_trace(TRACE_WRONG[_level - 1])
	else:
		_hud.say("Between glyphs. Nothing lost, nothing gained.", DIM)


## On to the nearest ring that's still turning.
func _choose_next() -> void:
	for away in range(1, _rings.size()):
		for ring: int in [_target + away, _target - away]:
			if ring >= 0 and ring < _rings.size() and not _rings[ring]["locked"]:
				_target = ring
				return


func _add_trace(amount: float) -> void:
	var before := _trace
	_trace = minf(_trace + amount, 1.0)
	for mark: float in [0.5, 0.75]:
		if before < mark and _trace >= mark:
			_note("trace at %d%%" % roundi(mark * 100.0))
	if _trace < 1.0:
		return
	_holding = false
	_state = "lost"
	_state_time = 0.0
	_jolt = 1.0
	_hum.stop()
	_play(DigilockSounds.traced(), -4.0, 1.0)
	_note("link cut from the far end")
	_hud.say("Traced. It throws you out and scrambles itself.", ALARM)


func _win() -> void:
	_state = "won"
	_state_time = 0.0
	_hum.stop()
	_play(DigilockSounds.granted(), -3.0, 1.0)
	_play(LootSounds.unlock(), -4.0, 1.0)
	_note("cipher broken")
	_hud.say("The bolts draw back by themselves.", OPEN)
	# Now and then the PA happens to remind everyone about tampering.
	if randf() < LockpickGame.PA_WARNING_CHANCE:
		PaSystem.announce_event(get_tree(), "lockpick")


func _finish(success: bool) -> void:
	if _state == "idle":
		return
	_state = "idle"
	_hum.stop()
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func() -> void:
		visible = false
		finished.emit(success))


func _play(stream: AudioStream, volume_db: float, pitch: float) -> void:
	var voice: AudioStreamPlayer = _voices.pop_front()
	_voices.append(voice)
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = pitch
	voice.play()


func _note(line: String) -> void:
	_lines.append("> " + line)
	if _lines.size() > 6:
		_lines.remove_at(0)
	_log.text = "\n".join(_lines)


# --- The picture -----------------------------------------------------------------

func _send_glyphs() -> void:
	var all := PackedInt32Array()
	all.resize(MOST_RINGS * MOST_SLOTS)
	var radii := PackedFloat32Array()
	for i in MOST_RINGS:
		radii.append(_radius(i))
		if i < _rings.size():
			var glyphs: Array[int] = _rings[i]["glyphs"]
			for slot in glyphs.size():
				all[i * MOST_SLOTS + slot] = _bits[glyphs[slot]]
	_dial.set_shader_parameter("glyphs", all)
	_dial.set_shader_parameter("radius", radii)
	_dial.set_shader_parameter("rings", _rings.size())
	_dial.set_shader_parameter("slots", SLOT_COUNTS[_level - 1])
	_dial.set_shader_parameter("half_band", HALF_BANDS[_level - 1])
	_dial.set_shader_parameter("tolerance", _tolerance)
	_dial.set_shader_parameter("centre", _centre())
	_dial.set_shader_parameter("zoom", _zoom())


func _show_dial(delta: float) -> void:
	var mouse := (get_local_mouse_position() / size.max(Vector2.ONE)).clamp(Vector2.ZERO, Vector2.ONE) - Vector2(0.5, 0.5)
	_lean = _lean.lerp(mouse * 2.0 + Vector2(sin(_time * 0.5), cos(_time * 0.37)) * 0.12, 1.0 - exp(-delta * 4.0))
	for part: String in ["angle", "shown", "chosen", "flash"]:
		var values := PackedFloat32Array()
		values.resize(MOST_RINGS)
		for i in _rings.size():
			values[i] = _rings[i][part]
		_dial.set_shader_parameter("locked" if part == "shown" else part, values)
	var ring := _rings[_target]
	_dial.set_shader_parameter("screen", size)
	_dial.set_shader_parameter("clock", _time)
	_dial.set_shader_parameter("lean", _lean)
	_dial.set_shader_parameter("wanted", _bits[ring["glyphs"][ring["key"]]])
	_dial.set_shader_parameter("held", 1.0 if _holding else 0.0)
	_dial.set_shader_parameter("ready", 1.0 if not ring["locked"] and absf(_off_gate(ring)) <= _tolerance else 0.0)
	_dial.set_shader_parameter("sweep", _sweep)
	_dial.set_shader_parameter("danger", maxf(_burn, 1.0 if _state == "play" and _sweep_left() < SWEEP_WARNING else 0.0))
	_dial.set_shader_parameter("trace", _trace)
	_dial.set_shader_parameter("boot", minf(_state_time / BOOT_TIME, 1.0) if _state == "boot" else 1.0)
	_dial.set_shader_parameter("won", clampf(_state_time / 1.1, 0.0, 1.0) if _state == "won" else 0.0)
	_dial.set_shader_parameter("lost", clampf(_state_time / LOSE_TIME, 0.0, 1.0) if _state == "lost" else 0.0)
	_dial.set_shader_parameter("jolt", _jolt)


## Down the right: how close the trace is, and the key to every ring.
func _draw_front() -> void:
	if _rings.is_empty():
		return
	var wide := 190.0
	var left := size.x - LockHud.EDGE - wide
	var heat := CYAN.lerp(MenuStyle.AMBER, smoothstep(0.2, 0.45, _trace)).lerp(ALARM, smoothstep(0.55, 0.8, _trace))
	_front.draw_string(_font, Vector2(left, 52.0), "TRACE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	_front.draw_string(MenuStyle.font(800, 1), Vector2(left, 86.0), "%d%%" % floori(_trace * 100.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, heat)

	var tall := 62.0
	var y := size.y * 0.5 - _rings.size() * tall / 2.0 - 20.0
	_front.draw_string(_font, Vector2(left, y - 14.0), "CIPHER KEY", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	for i in _rings.size():
		var ring := _rings[i]
		var box := Rect2(left, y + i * tall, wide, tall - 8.0)
		var done := float(ring["shown"])
		var lit := float(ring["chosen"])
		var color := CYAN.lerp(OPEN, done)
		_front.draw_rect(box, Color(color, 0.05 + lit * 0.12 + float(ring["flash"]) * 0.4))
		_front.draw_rect(Rect2(box.position, Vector2(3.0, box.size.y)), Color(color, maxf(maxf(lit, done), 0.25)))
		_draw_glyph(ring["glyphs"][ring["key"]], box.position + Vector2(33.0, box.size.y / 2.0), 6.0, Color(color.lerp(Color.WHITE, 0.4), maxf(maxf(lit, done), 0.6)))
		_front.draw_string(_font, box.position + Vector2(66.0, 24.0), "RING %d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(PLAIN, 0.6 + 0.4 * lit))
		var word := "MATCHED" if ring["locked"] else ("BRAKING" if i == _target and _holding else "TURNING")
		_front.draw_string(_font, box.position + Vector2(66.0, 41.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, color if ring["locked"] or word == "BRAKING" else DIM)
	if _state == "won" or (_state == "lost" and _trace >= 1.0):
		_draw_verdict("ACCESS GRANTED" if _state == "won" else "TRACED", OPEN if _state == "won" else ALARM)


func _draw_glyph(glyph: int, middle: Vector2, cell: float, color: Color) -> void:
	for i in 25:
		if (_bits[glyph] >> i) & 1:
			_front.draw_rect(Rect2(middle + (Vector2(i % 5, i / 5) - Vector2(2.5, 2.5)) * cell, Vector2.ONE * (cell - 1.0)), color)


func _draw_verdict(text: String, color: Color) -> void:
	var t := clampf((_state_time - 0.35) / 0.3, 0.0, 1.0)
	if t <= 0.0:
		return
	var font_size := int(lerpf(72.0, 54.0, ease(t, 0.3)))
	var at := Vector2(0.0, size.y * (0.5 + _centre().y / 2.0) + font_size * 0.35)
	_front.draw_rect(Rect2(size.x / 2.0 - 370.0, at.y - font_size * 1.15, 740.0, font_size * 1.6), Color(0.0, 0.02, 0.04, 0.62 * t))
	_front.draw_string(_bold, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, Color(color, t))

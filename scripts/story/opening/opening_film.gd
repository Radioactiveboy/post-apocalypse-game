class_name OpeningFilm
extends CanvasLayer
## The opening film, before a new game: the end of a shift at Foundry 9, a
## call from home, Ichiro Prime from orbit, the carrier back to Happy
## Heights, the title, and in through the transit gate to where the game
## starts. OpeningScript has the running order.
##
## Each place is a RideStage in a small world of its own, all built behind
## black before it starts, one shown at a time and let go once it's done
## with. The game's own world stands still till the last scene, which is
## filmed in it (OpeningHall). E or Esc skips to the start of play.
##
## The menu's New Game asks for it (`wanted`) and World starts it.

signal finished

const GROUP := "opening_film"
const BARS := 0.085
## Seconds the score takes to go once it's skipped, and the black to lift.
const LETS_GO := 0.9
## Out of step with the score by more than this, it jumps to catch up (s).
const DRIFT := 0.12
## The score, on its own and under somebody talking (dB), and how quickly it
## gets from one to the other (dB a second).
const SCORE := -3.0
const UNDER := -14.0
## The same for the foundry's own din, under Mum: hers is a bad line.
const DIN_UNDER := -12.0
const DIPS := 24.0
## Over everything it's shot through: a dark edge, and the grain of the stock.
const STOCK := """
shader_type canvas_item;
uniform float clock = 0.0;
uniform float much = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(443.897, 441.423));
	p += dot(p, p.yx + 19.19);
	return fract((p.x + p.y) * p.x);
}

void fragment() {
	vec2 off = (UV - 0.5) * vec2(1.0, 0.86);
	float edge = smoothstep(0.30, 0.78, length(off)) * 0.48 * much;
	float grain = (hash(floor(UV * vec2(1280.0, 720.0)) / 720.0 + fract(floor(clock * 24.0) * 0.137)) - 0.5) * 0.065 * much;
	float over = 1.0 - (1.0 - edge) * (1.0 - abs(grain));
	COLOR = vec4(vec3(grain > 0.0 ? grain / max(over, 0.001) : 0.0), over);
}
"""
const SMALL := Color(0.86, 0.8, 0.7)

## Set by New Game, for the next world to be built. Loads and tests don't.
static var wanted := false

var time := 0.0
var running := false
var over := false

var _player: Node3D
var _game_view: Viewport
var _views := {}
var _stages := {}
var _hall: OpeningHall
var _in_hall := false
var _canvas: Control
var _stock: ColorRect
var _shot := -1
var _score: AudioStreamPlayer
var _hum: AudioStreamPlayer
var _ring: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _said := {}
var _hidden: Array[CanvasLayer] = []
var _hint := 0.0
var _lift := 0.0
var _was_locked := false
var _glow: GradientTexture2D


static func find(tree: SceneTree) -> OpeningFilm:
	return tree.get_first_node_in_group(GROUP) as OpeningFilm if tree else null


## Waits for the film, if one's on.
static func wait(tree: SceneTree) -> void:
	var film := find(tree)
	if film and not film.over:
		await film.finished


func _init() -> void:
	name = "OpeningFilm"
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS


func bind(player: Node3D) -> void:
	_player = player


func _ready() -> void:
	add_to_group(GROUP)
	_game_view = get_viewport()
	_game_view.disable_3d = true
	get_tree().paused = true
	_was_locked = _player.get("input_locked")
	_player.set("input_locked", true)
	_player.set_physics_process(false)
	GameMusic.drown(get_tree(), 0.0)
	_stock = ColorRect.new()
	_stock.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stock := ShaderMaterial.new()
	stock.shader = Shader.new()
	stock.shader.code = STOCK
	_stock.material = stock
	add_child(_stock)
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_draw_over)
	add_child(_canvas)
	_glow = GradientTexture2D.new()
	_glow.gradient = Gradient.new()
	_glow.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
	_glow.gradient.set_color(0, Color.WHITE)
	_glow.gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 0.0)
	_glow.width = 256
	_glow.height = 256
	_score = _sound(load(OpeningScript.SOUNDS % "score"), &"Music", SCORE)
	_hum = _sound(_looped("res://assets/audio/dagbore/carrier_loop.ogg"), &"SFX", -60.0)
	_ring = _sound(load(OpeningScript.SOUNDS % "call"), &"SFX", -7.0)
	for voice: Array in OpeningScript.VOICES:
		_voices.append(_sound(load(OpeningScript.SOUNDS % voice[1]), &"Voices", 1.0))
	_hall = OpeningHall.new()
	_hall.name = "OpeningHall"
	_hall.process_mode = Node.PROCESS_MODE_ALWAYS
	get_parent().add_child.call_deferred(_hall)
	_set_up.call_deferred()


## Builds every place, and has each drawn once while it's still black, so
## nothing's being compiled when it's cut to.
func _set_up() -> void:
	_hall.bind(_player)
	await get_tree().process_frame
	for which: int in [OpeningScript.Set.FOUNDRY, OpeningScript.Set.RIDE, OpeningScript.Set.ORBIT]:
		if over:
			return
		_build(which)
		_stages[which].move(0.0, 0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		_show(-1)
	if over:
		return
	running = true
	_score.play()


func _build(which: int) -> void:
	var view := SubViewportContainer.new()
	view.stretch = true
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	move_child(view, 0)
	var film := SubViewport.new()
	film.own_world_3d = true
	film.handle_input_locally = false
	film.msaa_3d = _game_view.msaa_3d
	film.screen_space_aa = _game_view.screen_space_aa
	film.scaling_3d_scale = _game_view.scaling_3d_scale
	film.positional_shadow_atlas_size = 0
	view.add_child(film)
	var stage: RideStage = [OpeningFoundry, OpeningOrbit, OpeningRide][which].new()
	film.add_child(stage)
	_views[which] = view
	_stages[which] = stage
	if which == OpeningScript.Set.FOUNDRY:
		# On a bus of its own, so the whole place can be turned down at once.
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, OpeningScript.DIN)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, &"SFX")
		for sound: AudioStreamPlayer3D in stage.find_children("*", "AudioStreamPlayer3D", true, false):
			sound.bus = OpeningScript.DIN


## Shows one place, and only that one's heard.
func _show(which: int) -> void:
	for key: int in _views:
		var view := _views[key] as SubViewportContainer
		view.visible = key == which
		(view.get_child(0) as SubViewport).audio_listener_enable_3d = key == which
		view.process_mode = Node.PROCESS_MODE_INHERIT if key == which else Node.PROCESS_MODE_DISABLED


func _process(delta: float) -> void:
	_canvas.queue_redraw()
	(_stock.material as ShaderMaterial).set_shader_parameter("clock", time)
	(_stock.material as ShaderMaterial).set_shader_parameter("much", 1.0 - smoothstep(OpeningScript.LENGTH - 1.5, OpeningScript.LENGTH, time))
	if over:
		_stock.hide()
		_lift = move_toward(_lift, 0.0, delta / LETS_GO)
		return
	if not running:
		return
	delta = minf(delta, 0.1)
	time += delta
	if _score.playing:
		var heard := _score.get_playback_position() + AudioServer.get_time_since_last_mix()
		if absf(heard - time) > DRIFT:
			time = heard
	_hint = move_toward(_hint, 1.0 if time > 1.5 and time < 7.0 else 0.0, delta * 1.5)
	_score.volume_db = move_toward(_score.volume_db, UNDER if OpeningScript.talking(time + 0.35) else SCORE, DIPS * delta)
	_speak()
	_play(delta)
	if time >= OpeningScript.LENGTH:
		_end(false)


func _play(delta: float) -> void:
	var shot := OpeningScript.shot_at(time)
	var row: Array = OpeningScript.SHOTS[shot]
	var which: int = row[1]
	if shot != _shot:
		_shot = shot
		_show(which)
		_let_go()
	var ends := OpeningScript.shot_end(shot)
	var part := clampf((time - float(row[0])) / (ends - float(row[0])), 0.0, 0.9999)
	# The game's own world starts up again behind the title.
	if not _in_hall and time > OpeningScript.TITLE + 2.5:
		_enter_hall()
	if which == OpeningScript.Set.HALL:
		_hall.move(row[2], delta)
	elif _stages.has(which):
		var stage := _stages[which] as RideStage
		if which == OpeningScript.Set.FOUNDRY:
			_run_call(stage as OpeningFoundry)
		stage.move(int(row[2]) + part, delta)
	var riding: bool = which == OpeningScript.Set.RIDE and int(row[2]) > 0
	_hum.volume_db = move_toward(_hum.volume_db, -13.0 if riding else -60.0, delta * (120.0 if riding else 50.0))
	if riding and not _hum.playing:
		_hum.play()


func _run_call(foundry: OpeningFoundry) -> void:
	if time >= OpeningScript.RINGS and not _said.has("ring"):
		_said["ring"] = true
		_ring.play()
	foundry.handset.screen = OpeningHandset.Screen.TALKING if time >= OpeningScript.ANSWERED else OpeningHandset.Screen.RINGING
	foundry.speaking = not OpeningScript.said(time).is_empty()
	var din := AudioServer.get_bus_index(OpeningScript.DIN)
	AudioServer.set_bus_volume_db(din, move_toward(AudioServer.get_bus_volume_db(din), DIN_UNDER if OpeningScript.talking(time + 0.35) else 0.0, DIPS * get_process_delta_time()))


func _speak() -> void:
	for i in _voices.size():
		var voice: Array = OpeningScript.VOICES[i]
		if time < float(voice[0]) or _said.has(voice[1]):
			continue
		_said[voice[1]] = true
		_voices[i].play(maxf(time - float(voice[0]), 0.0))
		if voice[1] == "driver":
			_hall.say(" ".join((voice[2] as Array).map(func(line: Array) -> String: return line[2])))


## Drops the places there's no going back to.
func _let_go() -> void:
	for which: int in _views.keys():
		var again := false
		for i in range(_shot, OpeningScript.SHOTS.size()):
			again = again or OpeningScript.SHOTS[i][1] == which
		if not again:
			(_views[which] as Node).queue_free()
			_views.erase(which)
			_stages.erase(which)


func _enter_hall() -> void:
	_in_hall = true
	for node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var hud := node as CanvasLayer
		if hud.visible and (hud is Hud or hud is QuestTracker or hud is KinCounter or hud is Nameplates or hud is HiveClockDisplay or hud is OverheardLines or hud is GunSight or hud is StanceGauge or hud is FlashlightGauge):
			hud.hide()
			_hidden.append(hud)
	_hall.dress()
	_game_view.disable_3d = false
	get_tree().paused = false


## Straight to the game.
func skip() -> void:
	if not over:
		_end(true)


func _end(skipped: bool) -> void:
	over = true
	running = false
	_lift = 1.0 if skipped else 0.0
	for which: int in _views.keys():
		(_views[which] as Node).queue_free()
	_views.clear()
	_stages.clear()
	_hall.finish(skipped)
	for hud in _hidden:
		if is_instance_valid(hud):
			hud.show()
	_hidden.clear()
	_game_view.disable_3d = false
	_player.set_physics_process(true)
	_player.set("input_locked", _was_locked)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_tree().paused = false
	finished.emit()
	# The score's tail, or as much as it takes to fade.
	var tail := create_tween().set_parallel()
	for sound: AudioStreamPlayer in [_score, _hum, _ring] + _voices:
		tail.tween_property(sound, "volume_db", -60.0, LETS_GO if skipped else 4.0)
	await tail.finished
	GameMusic.drown(get_tree(), 1.0)
	queue_free()


func _exit_tree() -> void:
	var din := AudioServer.get_bus_index(OpeningScript.DIN)
	if din > 0:
		AudioServer.remove_bus(din)
	if not over:
		get_tree().paused = false
		_game_view.disable_3d = false


func _input(event: InputEvent) -> void:
	if over:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		skip()
	if event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()


func _sound(stream: AudioStream, bus: StringName, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = bus
	player.volume_db = volume
	add_child(player)
	return player


static func _looped(path: String) -> AudioStream:
	var stream := (load(path) as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	return stream


# --- Over the picture ---------------------------------------------------------

func _draw_over() -> void:
	var size := _canvas.size
	var unit := size.y / 720.0
	if over:
		if _lift > 0.0:
			_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, _lift))
		return
	if not running:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
		return
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), OpeningScript.veil(time))
	# The bars go as the game takes over.
	var bars := size.y * BARS * (1.0 - smoothstep(OpeningScript.LENGTH - 1.2, OpeningScript.LENGTH, time))
	_canvas.draw_rect(Rect2(0.0, 0.0, size.x, bars), Color.BLACK)
	_canvas.draw_rect(Rect2(0.0, size.y - bars, size.x, bars), Color.BLACK)
	_draw_captions(size, unit)
	if time >= OpeningScript.TITLE and time < OpeningScript.TITLE_GONE:
		_draw_title(size, unit)
	_draw_words(size, unit)
	if _hint > 0.0:
		var font := MenuStyle.font(600)
		_canvas.draw_string(font, Vector2(0.0, size.y - 22.0 * unit), "[E] SKIP", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 40.0 * unit, int(13 * unit), Color(SMALL, 0.6 * _hint))


func _draw_captions(size: Vector2, unit: float) -> void:
	for caption: Array in OpeningScript.CAPTIONS:
		var from: float = caption[0]
		var to: float = caption[1]
		if time < from or time > to:
			continue
		var shown := smoothstep(from, from + 0.5, time) * (1.0 - smoothstep(to - 0.6, to, time))
		var at := Vector2(64.0 * unit, size.y * (1.0 - BARS) - 112.0 * unit)
		_canvas.draw_rect(Rect2(at.x, at.y - 24.0 * unit, 3.0 * unit, 54.0 * unit), Color(MenuStyle.AMBER, shown))
		# Typed out.
		var big: String = caption[2]
		big = big.left(int((time - from) * 26.0))
		_shadowed(MenuStyle.font(800, 2), at + Vector2(16.0 * unit, 0.0), big, int(25 * unit), Color(1.0, 0.86, 0.62, shown))
		_shadowed(MenuStyle.font(500, 2), at + Vector2(16.0 * unit, 25.0 * unit), caption[3], int(13 * unit), Color(SMALL, shown * smoothstep(from + 0.8, from + 1.3, time)))


func _shadowed(font: Font, at: Vector2, text: String, big: int, color: Color) -> void:
	_canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, maxi(big / 5, 2), Color(0.0, 0.0, 0.0, 0.55 * color.a))
	_canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, color)


func _draw_words(size: Vector2, unit: float) -> void:
	var said := OpeningScript.said(time)
	if said.is_empty():
		return
	var font := ThemeDB.fallback_font
	var big := int(25 * unit)
	var y := size.y * (1.0 - BARS) - 26.0 * unit
	var words: String = said[1]
	# A soft dark bed as well as an edge: the city's lights are bright behind it.
	for wide: float in [26.0, 18.0, 12.0]:
		_canvas.draw_string_outline(font, Vector2(0.0, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, big, int(wide * unit), Color(0.0, 0.0, 0.0, 0.22))
	_canvas.draw_string_outline(font, Vector2(0.0, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, big, int(7 * unit), Color(0.0, 0.0, 0.0, 0.9))
	_canvas.draw_string(font, Vector2(0.0, y), words, HORIZONTAL_ALIGNMENT_CENTER, size.x, big, Color(0.97, 0.94, 0.88))
	if said[0] != "":
		var name_font := MenuStyle.font(700, 2)
		_canvas.draw_string_outline(name_font, Vector2(0.0, y - 32.0 * unit), said[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, int(12 * unit), int(5 * unit), Color(0.0, 0.0, 0.0, 0.8))
		_canvas.draw_string(name_font, Vector2(0.0, y - 32.0 * unit), said[0], HORIZONTAL_ALIGNMENT_CENTER, size.x, int(12 * unit), MenuStyle.AMBER)


## The game's name, struck like a sign: it stutters on, settles and creeps nearer.
func _draw_title(size: Vector2, unit: float) -> void:
	var t := time - OpeningScript.TITLE
	var gone := smoothstep(OpeningScript.TITLE_GONE - 1.3, OpeningScript.TITLE_GONE, time)
	var strike := 1.0
	if t < 0.55:
		strike = [1.0, 0.25, 0.9, 0.1, 0.75, 1.0][mini(int(t / 0.09), 5)]
	var alpha := strike * (1.0 - gone)
	var grown := 1.0 + 0.012 * t
	var font := MenuStyle.font(900, 10)
	var big := 132
	var wide := font.get_string_size("HIVE CITY", HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var spill := Vector2(1240.0, 460.0) * unit * grown
	_canvas.draw_texture_rect(_glow, Rect2(size / 2.0 - spill / 2.0 - Vector2(0.0, 14.0 * unit), spill), false, Color(1.0, 0.5, 0.16, 0.24 * alpha))
	_canvas.draw_set_transform(size / 2.0, 0.0, Vector2.ONE * unit * grown)
	var at := Vector2(-wide / 2.0, 22.0)
	# Its colours come apart when it's hit, and now and then after.
	var split := 14.0 * exp(-t * 5.0) + (5.0 if fmod(t * 1.7 + 0.4, 2.3) < 0.09 else 1.4)
	_canvas.draw_string(font, at + Vector2(-split, 0.0), "HIVE CITY", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(MenuStyle.RED, 0.75 * alpha))
	_canvas.draw_string(font, at + Vector2(split, 0.0), "HIVE CITY", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(MenuStyle.CYAN, 0.55 * alpha))
	for glow: Vector2 in [Vector2(26.0, 0.05), Vector2(14.0, 0.09), Vector2(6.0, 0.16)]:
		_canvas.draw_string_outline(font, at, "HIVE CITY", HORIZONTAL_ALIGNMENT_LEFT, -1, big, int(glow.x), Color(1.0, 0.5, 0.15, glow.y * alpha))
	_canvas.draw_string(font, at, "HIVE CITY", HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color(MenuStyle.AMBER, alpha))
	var under := smoothstep(0.9, 1.9, t) * (1.0 - gone)
	var small := MenuStyle.font(700, 13)
	var second := small.get_string_size("THE THIRTEENTH SON", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	for s: float in [-1.0, 1.0]:
		_canvas.draw_line(Vector2(s * (second / 2.0 + 22.0), 78.0), Vector2(s * lerpf(second / 2.0 + 22.0, wide / 2.0, under), 78.0), Color(MenuStyle.RED, 0.8 * under), 2.0)
	_canvas.draw_string(small, Vector2(-second / 2.0 + 6.0, 89.0), "THE THIRTEENTH SON", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(MenuStyle.RED, under))
	_canvas.draw_set_transform(Vector2.ZERO)

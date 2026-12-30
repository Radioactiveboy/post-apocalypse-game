class_name ParlourScreen
extends CanvasLayer
## What Tengoku's two screens have in common, PachinkoScreen and PrizeCounter:
## the parlour blurred behind, a stage of STAGE pixels scaled to fit the
## window, the player held still while it's open, and the look of the panels.

const STAGE := Vector2(1280.0, 720.0)
const OPEN_GRACE_MS := 200
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const DENIED_SOUND := "res://assets/audio/ui/card_denied.ogg"
const LACQUER := Color(0.055, 0.02, 0.03, 0.95)
const PAPER := Color(1.0, 0.93, 0.8)
const PAPER_DIM := Color(0.75, 0.62, 0.55)

var _player: Node
var _stage: Control
var _opened_at := 0
var _had_mouse_captured := false
var _voices: Array[AudioStreamPlayer] = []


func _ready() -> void:
	layer = 6
	visible = false
	# Pins would cut everything else off if they shared a player.
	for i in 3:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"SFX"
		voice.max_polyphony = 5
		add_child(voice)
		_voices.append(voice)


## The one of its kind in the scene, made the first time it's wanted.
static func fetch(tree: SceneTree, group: String, make: Callable) -> ParlourScreen:
	var screen := tree.get_first_node_in_group(group) as ParlourScreen
	if screen == null:
		screen = make.call() as ParlourScreen
		screen.name = group.to_pascal_case()
		screen.add_to_group(group)
		tree.current_scene.add_child(screen)
	return screen


func is_open() -> bool:
	return _player != null


## Shows the screen, laid out by _build().
func open(player: Node, tint: Color) -> void:
	_player = player
	_opened_at = Time.get_ticks_msec()
	player.set("input_locked", true)
	player.emit_signal("prompt_changed", "")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = LockpickGame.BACKDROP_SHADER
	material.set_shader_parameter("tint", tint.lerp(Color.WHITE, 0.35))
	material.set_shader_parameter("darkness", 0.68)
	backdrop.material = material
	add_child(backdrop)
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.size = STAGE
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_fit()
	if not get_viewport().size_changed.is_connected(_fit):
		get_viewport().size_changed.connect(_fit)
	_build()
	visible = true
	_stage.modulate.a = 0.0
	_stage.create_tween().tween_property(_stage, "modulate:a", 1.0, 0.15)


func close() -> void:
	if not is_open():
		return
	_on_closing()
	play_file(CLOSE_SOUND, -8.0)
	for child in get_children():
		if child is Control:
			remove_child(child)
			child.queue_free()
	_stage = null
	visible = false
	var player := _player
	_player = null
	if is_instance_valid(player):
		player.set("input_locked", false)
		if player.has_method("refresh_prompt"):
			player.call("refresh_prompt")
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## True while it's too soon after opening to take the key that opened it.
func just_opened() -> bool:
	return Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS


func inventory() -> Inventory:
	return _player.get("inventory") as Inventory if is_instance_valid(_player) else null


func player_gone() -> bool:
	return not is_instance_valid(_player) or (_player.get("stats") as SurvivalStats).dead


## Lays everything out in _stage.
func _build() -> void:
	pass


func _on_closing() -> void:
	pass


func _fit() -> void:
	if _stage == null:
		return
	var window := get_viewport().get_visible_rect().size
	var fit := minf(window.x / STAGE.x, window.y / STAGE.y)
	_stage.scale = Vector2.ONE * fit
	_stage.position = (window - STAGE * fit) / 2.0


# --- Sound ------------------------------------------------------------------------------

## One of the parlour's sounds. Voice 0 is for pins, 1 for balls, 2 for the machine.
func play(file: String, volume_db := 0.0, voice := 2, pitch := 1.0) -> void:
	_play_stream(TengokuKit.stream(file), volume_db, voice, pitch)


func play_file(path: String, volume_db := 0.0) -> void:
	if ResourceLoader.exists(path):
		_play_stream(load(path) as AudioStream, volume_db, 2, 1.0)


func _play_stream(stream: AudioStream, volume_db: float, voice: int, pitch: float) -> void:
	if stream == null:
		return
	var player := _voices[voice]
	# Changing the stream stops what's playing, so each voice keeps a mixer going.
	if not player.stream is AudioStreamPolyphonic:
		var mixer := AudioStreamPolyphonic.new()
		mixer.polyphony = 8
		player.stream = mixer
	if not player.playing:
		player.play()
	(player.get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(stream, 0.0, volume_db, pitch)


# --- Look --------------------------------------------------------------------------------

static func panel(tone: Color, margin := 18.0) -> StyleBoxFlat:
	var style := UiStyle.box(LACQUER, tone, 2, 6, margin)
	style.shadow_color = Color(tone, 0.22)
	style.shadow_size = 16
	return style


## Words in the parlour's own lettering, for anything with kanji in it.
static func kanji(words: String, points: int, tone: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", TengokuKit.font())
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", tone)
	return label


static func button(words: String, tone: Color, action: Callable) -> Button:
	var made := Button.new()
	made.text = words
	made.focus_mode = Control.FOCUS_NONE
	var normal := UiStyle.box(tone.darkened(0.78), tone.darkened(0.25), 2, 5, 9.0)
	normal.border_width_bottom = 4
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = tone.darkened(0.6)
	hover.border_color = tone
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.border_width_bottom = 2
	pressed.border_width_top = 4
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.border_color = tone.darkened(0.7)
	for state: Array in [["normal", normal], ["hover", hover], ["pressed", pressed], ["disabled", disabled], ["focus", StyleBoxEmpty.new()]]:
		made.add_theme_stylebox_override(state[0], state[1])
	made.add_theme_font_override("font", MenuStyle.font(700, 1))
	made.add_theme_font_size_override("font_size", 14)
	made.add_theme_color_override("font_color", PAPER)
	made.add_theme_color_override("font_hover_color", Color.WHITE)
	made.add_theme_color_override("font_disabled_color", Color(PAPER_DIM, 0.45))
	made.pressed.connect(action)
	return made


## A key, to press.
static func key_cap(words: String) -> Control:
	var cap := PanelContainer.new()
	var style := UiStyle.box(Color(0.2, 0.16, 0.13), Color(0.6, 0.5, 0.4), 1, 4, 3.0)
	style.border_width_bottom = 3
	style.content_margin_left = 9.0
	style.content_margin_right = 9.0
	cap.add_theme_stylebox_override("panel", style)
	cap.add_child(MenuStyle.label(words, 13, PAPER, 800))
	return cap


## A number lit up in a black window, with what it counts underneath.
static func counter(under: String, tone: Color, points := 30) -> Array:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", UiStyle.box(Color(0.01, 0.005, 0.01), Color(0.25, 0.2, 0.18), 2, 4, 8.0))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	box.add_child(column)
	var number := MenuStyle.label("0", points, tone, 800, 1)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(number)
	var words := MenuStyle.label(under, 11, PAPER_DIM, 600, 1)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(words)
	return [box, number]

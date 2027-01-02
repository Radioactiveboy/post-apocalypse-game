extends Control
## Title screen for "Hive City - The Thirteenth Son": animated hive-city
## backdrop, the menu theme on the Music bus, and Continue (the latest save,
## when there is one) / New Game / Load Game / Lock Bench / Options / Credits /
## Quit.

const MUSIC_PATH := "res://assets/audio/music/hive_city_theme.ogg"
const HOVER_PATH := "res://assets/audio/ui/hover.ogg"
const CONFIRM_PATH := "res://assets/audio/ui/confirm.ogg"
const BACKGROUND_SHADER := "res://scripts/menu/menu_background.gdshader"
const MUSIC_FADE_IN := 2.5
const START_FADE := 1.2

var _music: AudioStreamPlayer
var _hover: AudioStreamPlayer
var _confirm: AudioStreamPlayer
var _menu: VBoxContainer
var _buttons: Array[Button] = []
var _options: OptionsPanel
var _saves: SavePanel
var _credits: CreditsPanel
var _bench: LockBench
var _continue: Button
var _load_button: Button
var _options_button: Button
var _credits_button: Button
var _bench_button: Button
var _fade: ColorRect
var _loading: Label
var _title_layers: Array[Label] = []
var _glitch_time := 0.0
var _next_glitch := 3.0
var _starting := false


func _ready() -> void:
	InputSetup.register()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_add_audio()
	_add_background()
	_add_title_and_menu()
	_add_footer()
	_add_options()
	_add_fade()
	_intro()


func _process(delta: float) -> void:
	_animate_title(delta)


# --- Building ------------------------------------------------------------

func _add_audio() -> void:
	_music = AudioStreamPlayer.new()
	var stream := load(MUSIC_PATH) as AudioStreamOggVorbis
	stream.loop = true
	_music.stream = stream
	_music.bus = &"Music"
	_music.volume_db = -40.0
	add_child(_music)
	_music.play()
	create_tween().tween_property(_music, "volume_db", 0.0, MUSIC_FADE_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_hover = AudioStreamPlayer.new()
	_hover.stream = load(HOVER_PATH)
	_hover.bus = &"SFX"
	_hover.volume_db = -14.0
	add_child(_hover)
	_confirm = AudioStreamPlayer.new()
	_confirm.stream = load(CONFIRM_PATH)
	_confirm.bus = &"SFX"
	_confirm.volume_db = -8.0
	add_child(_confirm)


func _add_background() -> void:
	var material := ShaderMaterial.new()
	material.shader = load(BACKGROUND_SHADER) as Shader
	var background := ColorRect.new()
	background.name = "Background"
	background.material = material
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)


func _add_title_and_menu() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 90)
	margin.add_theme_constant_override("margin_top", 80)
	margin.add_theme_constant_override("margin_bottom", 120)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	column.add_child(_title())

	var rule := HBoxContainer.new()
	rule.add_theme_constant_override("separation", 14)
	var bar := ColorRect.new()
	bar.color = MenuStyle.RED
	bar.custom_minimum_size = Vector2(46, 3)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.add_child(bar)
	rule.add_child(MenuStyle.label("THE THIRTEENTH SON", 24, MenuStyle.RED, 700, 9))
	column.add_child(rule)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 6)
	_menu.custom_minimum_size.x = 340
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_menu)

	_continue = _add_button("CONTINUE", _on_continue)
	_add_button("NEW GAME", _on_new_game)
	_load_button = _add_button("LOAD GAME", _on_load)
	_bench_button = _add_button("LOCK BENCH", _on_bench)
	_options_button = _add_button("OPTIONS", _on_options)
	_credits_button = _add_button("CREDITS", _on_credits)
	if not OS.has_feature("web"):
		_add_button("QUIT", _on_quit)
	_set_menu_enabled(true)


## "HIVE CITY" in amber neon, with red and cyan copies behind it that split
## apart for a moment when the sign glitches.
func _title() -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(760, 112)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var glow := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(MenuStyle.AMBER, 0.22))
	gradient.set_color(1, Color(MenuStyle.AMBER, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 256
	texture.height = 64
	glow.texture = texture
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.position = Vector2(-120, -50)
	glow.size = Vector2(900, 210)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(glow)

	for color: Color in [Color(MenuStyle.RED, 0.0), Color(MenuStyle.CYAN, 0.0), MenuStyle.AMBER]:
		var layer := MenuStyle.label("HIVE CITY", 96, color, 900, 6)
		layer.add_theme_color_override("font_outline_color", Color(1.0, 0.5, 0.15, 0.25))
		layer.add_theme_constant_override("outline_size", 4 if color == MenuStyle.AMBER else 0)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(layer)
		_title_layers.append(layer)
	return holder


func _add_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	MenuStyle.style_menu_button(button)
	button.mouse_entered.connect(_on_hover.bind(button))
	button.focus_entered.connect(_on_hover.bind(button))
	button.pressed.connect(action)
	_menu.add_child(button)
	_buttons.append(button)
	return button


func _add_footer() -> void:
	var world := MenuStyle.label("ICHIRO PRIME", 12, MenuStyle.STEEL_DIM, 600, 5)
	world.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	world.position += Vector2(92, -34)
	add_child(world)
	var version := MenuStyle.label("v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0"),
		12, MenuStyle.STEEL_DIM, 500)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.position += Vector2(-28, -34)
	add_child(version)


func _add_options() -> void:
	_options = OptionsPanel.new()
	_options.sfx_preview = _confirm
	_options.hide()
	_options.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_options.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_options.grow_vertical = Control.GROW_DIRECTION_BOTH
	_options.offset_right = -90
	_options.closed.connect(_on_options_closed)
	add_child(_options)
	_saves = SavePanel.new()
	_saves.hide()
	_saves.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_saves.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_saves.grow_vertical = Control.GROW_DIRECTION_BOTH
	_saves.offset_right = -90
	_saves.closed.connect(_on_saves_closed)
	_saves.chosen.connect(_load_slot)
	add_child(_saves)
	_credits = CreditsPanel.new()
	_credits.hide()
	_credits.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_credits.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_credits.grow_vertical = Control.GROW_DIRECTION_BOTH
	_credits.offset_right = -90
	_credits.closed.connect(_on_credits_closed)
	add_child(_credits)
	_bench = LockBench.new()
	_bench.hide()
	_bench.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_bench.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_bench.grow_vertical = Control.GROW_DIRECTION_BOTH
	_bench.offset_right = -90
	_bench.closed.connect(_on_bench_closed)
	add_child(_bench)


func _add_fade() -> void:
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_loading = MenuStyle.label("DESCENDING INTO THE UNDERHIVE", 16, MenuStyle.AMBER_DIM, 600, 6)
	_loading.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_loading.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.modulate.a = 0.0
	_fade.add_child(_loading)


# --- Animation -----------------------------------------------------------

func _intro() -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	_menu.modulate.a = 0.0
	tween.tween_property(_menu, "modulate:a", 1.0, 0.6)
	tween.tween_callback(_focus_first)
	_glitch_time = 0.5


func _animate_title(delta: float) -> void:
	_next_glitch -= delta
	if _next_glitch <= 0.0:
		_glitch_time = randf_range(0.12, 0.35)
		_next_glitch = randf_range(3.0, 7.0)
	var main_label := _title_layers[2]
	if _glitch_time > 0.0:
		_glitch_time -= delta
		var jitter := randf_range(-6.0, 6.0)
		_title_layers[0].position = Vector2(jitter - 4.0, randf_range(-2.0, 2.0))
		_title_layers[1].position = Vector2(-jitter + 4.0, randf_range(-2.0, 2.0))
		_title_layers[0].add_theme_color_override("font_color", Color(MenuStyle.RED, 0.75))
		_title_layers[1].add_theme_color_override("font_color", Color(MenuStyle.CYAN, 0.6))
		main_label.modulate.a = 1.0 if randf() > 0.3 else 0.35
	else:
		_title_layers[0].add_theme_color_override("font_color", Color(MenuStyle.RED, 0.0))
		_title_layers[1].add_theme_color_override("font_color", Color(MenuStyle.CYAN, 0.0))
		# A slow neon hum in the brightness.
		var t := Time.get_ticks_msec() / 1000.0
		main_label.modulate.a = 0.93 + 0.07 * sin(t * 2.3)


# --- Actions -------------------------------------------------------------

func _on_hover(button: Button) -> void:
	if button.disabled or _starting:
		return
	if not button.has_focus():
		button.grab_focus()
		return
	_hover.play()


func _focus_first() -> void:
	(_continue if _continue.visible else _buttons[1]).grab_focus()


func _on_new_game() -> void:
	if _starting:
		return
	SaveGame.prepare_new()
	OpeningFilm.wanted = true
	_start()


func _on_continue() -> void:
	_load_slot(SaveGame.latest_slot())


func _load_slot(slot: String) -> void:
	if _starting:
		return
	var problem := SaveGame.prepare(slot)
	if problem != "":
		if not _saves.visible:
			_on_load()
		_saves.say(problem, true)
		return
	_start()


## Fades out and starts the game scene, on a new run or a loaded one.
func _start() -> void:
	_starting = true
	_confirm.play()
	_set_menu_enabled(false)
	var tween := create_tween().set_parallel()
	tween.tween_property(_fade, "color:a", 1.0, START_FADE).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_music, "volume_db", -40.0, START_FADE + 0.3)
	tween.chain().tween_property(_loading, "modulate:a", 1.0, 0.3)
	# Give the label a frame on screen before the level load stalls drawing.
	tween.chain().tween_interval(0.1)
	tween.chain().tween_callback(get_tree().change_scene_to_file.bind(SaveGame.GAME_SCENE))


func _on_load() -> void:
	_confirm.play()
	_set_menu_enabled(false)
	create_tween().tween_property(_menu, "modulate:a", 0.35, 0.15)
	_saves.modulate.a = 0.0
	_saves.open(false)
	create_tween().tween_property(_saves, "modulate:a", 1.0, 0.2)


func _on_saves_closed() -> void:
	if _starting:
		return
	_set_menu_enabled(true)
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)
	if _load_button.disabled:  # Deleted the last of them.
		_focus_first()
	else:
		_load_button.grab_focus()


func _on_options() -> void:
	_confirm.play()
	_set_menu_enabled(false)
	var tween := create_tween()
	tween.tween_property(_menu, "modulate:a", 0.35, 0.15)
	_options.modulate.a = 0.0
	_options.open()
	create_tween().tween_property(_options, "modulate:a", 1.0, 0.2)


func _on_options_closed() -> void:
	_set_menu_enabled(true)
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)
	_options_button.grab_focus()


func _on_credits() -> void:
	_confirm.play()
	_set_menu_enabled(false)
	create_tween().tween_property(_menu, "modulate:a", 0.35, 0.15)
	_credits.modulate.a = 0.0
	_credits.open()
	create_tween().tween_property(_credits, "modulate:a", 1.0, 0.2)


func _on_credits_closed() -> void:
	_set_menu_enabled(true)
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)
	_credits_button.grab_focus()


func _on_bench() -> void:
	_confirm.play()
	_set_menu_enabled(false)
	create_tween().tween_property(_menu, "modulate:a", 0.35, 0.15)
	_bench.modulate.a = 0.0
	_bench.open()
	create_tween().tween_property(_bench, "modulate:a", 1.0, 0.2)


func _on_bench_closed() -> void:
	_set_menu_enabled(true)
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)
	_bench_button.grab_focus()


func _on_quit() -> void:
	GameSettings.save()
	get_tree().quit()


func _set_menu_enabled(enabled: bool) -> void:
	var saved := SaveGame.has_saves()
	_continue.visible = saved
	for button: Button in _buttons:
		button.disabled = not enabled or (button == _load_button and not saved)
		button.focus_mode = Control.FOCUS_NONE if button.disabled else Control.FOCUS_ALL

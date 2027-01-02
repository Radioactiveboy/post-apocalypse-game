class_name PauseMenu
extends CanvasLayer
## Esc in game: freezes the world (SceneTree.paused) and shows Resume /
## Save Game / Load Game / Options / Quit to Title / Quit, in the title screen's look (MenuStyle).
## Esc or Resume carries on. Only opens when no other menu has the player
## (they use Esc to close themselves first).
##
## Also owns freeing the mouse without pausing: Alt toggles the cursor so the
## interact prompts can be clicked; clicking the world grabs it again.
##
## On the web, the browser itself takes Esc to leave pointer lock and may not
## pass the key on, so losing the captured mouse unasked counts as Esc there.

const TITLE_SCENE := "res://scenes/main_menu.tscn"
const HOVER_PATH := "res://assets/audio/ui/hover.ogg"
const CONFIRM_PATH := "res://assets/audio/ui/confirm.ogg"
const FADE := 0.18
const CONFIRM_TIMEOUT := 3.0

var player: Node

var _root: Control
var _menu: VBoxContainer
var _buttons: Array[Button] = []
var _resume: Button
var _options_button: Button
var _save_button: Button
var _load_button: Button
var _quit_title: Button
var _options: OptionsPanel
var _saves: SavePanel
## The game as it looked when the menu opened, for a save's picture.
var _picture: Image
var _hover: AudioStreamPlayer
var _confirm: AudioStreamPlayer
var _fade: ColorRect
var _open := false
var _leaving := false
var _confirm_left := 0.0
var _last_mouse_mode := Input.MOUSE_MODE_VISIBLE
## HUD layers tucked away while paused, so they don't sit over the menu.
var _hidden_layers: Array[CanvasLayer] = []


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_audio()
	_build()
	_root.hide()


func bind(the_player: Node) -> void:
	player = the_player


func is_open() -> bool:
	return _open


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	if _open:
		if event.is_action_pressed("pause_menu") and not _options.visible and not _saves.visible:
			get_viewport().set_input_as_handled()
			resume()
		return
	if not _can_open():
		return
	if event.is_action_pressed("pause_menu"):
		get_viewport().set_input_as_handled()
		open()
	elif event.is_action_pressed("free_mouse") and not event.is_echo():
		get_viewport().set_input_as_handled()
		var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if captured else Input.MOUSE_MODE_CAPTURED
		# Asked for, so the web check below mustn't read it as Esc.
		_last_mouse_mode = Input.mouse_mode


func _process(delta: float) -> void:
	var mode := Input.mouse_mode
	if OS.has_feature("web") and not _open and _can_open() \
			and _last_mouse_mode == Input.MOUSE_MODE_CAPTURED and mode != Input.MOUSE_MODE_CAPTURED:
		open()
		mode = Input.mouse_mode
	_last_mouse_mode = mode

	if _confirm_left > 0.0:
		_confirm_left -= delta
		if _confirm_left <= 0.0:
			_quit_title.text = "QUIT TO TITLE"


func _can_open() -> bool:
	return player != null and is_instance_valid(player) and not bool(player.get("input_locked"))


func open() -> void:
	if _open:
		return
	_open = true
	_picture = SaveGame.take_picture(get_viewport())
	player.set("input_locked", true)
	get_tree().paused = true
	GameMusic.duck(get_tree(), true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_last_mouse_mode = Input.mouse_mode
	_quit_title.text = "QUIT TO TITLE"
	_confirm_left = 0.0
	_set_menu_enabled(true)
	_refresh_saves()
	_menu.modulate.a = 1.0
	_root.modulate.a = 0.0
	_root.show()
	create_tween().tween_property(_root, "modulate:a", 1.0, FADE).set_trans(Tween.TRANS_SINE)
	_resume.grab_focus.call_deferred()
	_hide_hud()


func resume() -> void:
	if not _open:
		return
	_open = false
	if _options.visible:
		_options.hide()
		GameSettings.save()
	_saves.hide()
	_picture = null
	get_tree().paused = false
	GameMusic.duck(get_tree(), false)
	player.set("input_locked", false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_last_mouse_mode = Input.mouse_mode
	for hud: CanvasLayer in _hidden_layers:
		if is_instance_valid(hud):
			hud.show()
	_hidden_layers.clear()
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE * 0.7)
	tween.tween_callback(_root.hide)


func _hide_hud() -> void:
	_hidden_layers.clear()
	for node: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var hud := node as CanvasLayer
		if hud.visible and (hud is Hud or hud is QuestTracker or hud is KinCounter or hud is Nameplates or hud is AutoSave):
			hud.hide()
			_hidden_layers.append(hud)


# --- Building ------------------------------------------------------------

func _add_audio() -> void:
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


func _build() -> void:
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	# The frozen world stays visible behind a dark wash that deepens to the
	# left, where the menu sits, like the title screen's column.
	var wash := ColorRect.new()
	wash.color = Color(0.01, 0.012, 0.016, 0.55)
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wash)
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.0, 0.0, 0.0, 0.85))
	gradient.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.0, 0.5)
	texture.fill_to = Vector2(0.62, 0.5)
	texture.width = 256
	texture.height = 4
	var shade := TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	# Thin amber rule down the left edge, the panels' accent.
	var edge := ColorRect.new()
	edge.color = Color(MenuStyle.AMBER_DIM, 0.6)
	edge.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	edge.offset_left = 0.0
	edge.offset_right = 3.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(edge)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 90)
	margin.add_theme_constant_override("margin_top", 80)
	margin.add_theme_constant_override("margin_bottom", 120)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	var title := MenuStyle.label("HIVE CITY", 56, MenuStyle.AMBER, 900, 5)
	title.add_theme_color_override("font_outline_color", Color(1.0, 0.5, 0.15, 0.25))
	title.add_theme_constant_override("outline_size", 3)
	column.add_child(title)

	var rule := HBoxContainer.new()
	rule.add_theme_constant_override("separation", 14)
	var bar := ColorRect.new()
	bar.color = MenuStyle.RED
	bar.custom_minimum_size = Vector2(46, 3)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rule.add_child(bar)
	rule.add_child(MenuStyle.label("PAUSED", 22, MenuStyle.RED, 700, 9))
	column.add_child(rule)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", 6)
	_menu.custom_minimum_size.x = 380
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(_menu)

	_resume = _add_button("RESUME", resume)
	_save_button = _add_button("SAVE GAME", _on_saves.bind(true))
	_load_button = _add_button("LOAD GAME", _on_saves.bind(false))
	_options_button = _add_button("OPTIONS", _on_options)
	_quit_title = _add_button("QUIT TO TITLE", _on_quit_title)
	if not OS.has_feature("web"):
		_add_button("QUIT TO DESKTOP", _on_quit)

	var hints := MenuStyle.label("ESC  RESUME   ·   ALT  FREE THE MOUSE (CLICK TO TAKE IT BACK)", 11, MenuStyle.STEEL_DIM, 600, 3)
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hints.position += Vector2(92, -34)
	_root.add_child(hints)

	_options = OptionsPanel.new()
	_options.sfx_preview = _confirm
	_options.hide()
	_options.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_options.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_options.grow_vertical = Control.GROW_DIRECTION_BOTH
	_options.offset_right = -90
	_options.closed.connect(_on_options_closed)
	_root.add_child(_options)

	_saves = SavePanel.new()
	_saves.in_game = true
	_saves.hide()
	_saves.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_saves.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_saves.grow_vertical = Control.GROW_DIRECTION_BOTH
	_saves.offset_right = -90
	_saves.closed.connect(_on_saves_closed)
	_saves.chosen.connect(_on_slot_chosen)
	_root.add_child(_saves)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)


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


# --- Actions -------------------------------------------------------------

func _on_hover(button: Button) -> void:
	if button.disabled or _leaving:
		return
	if not button.has_focus():
		button.grab_focus()
		return
	_hover.play()


func _on_options() -> void:
	_confirm.play()
	_set_menu_enabled(false)
	create_tween().tween_property(_menu, "modulate:a", 0.35, 0.15)
	_options.modulate.a = 0.0
	_options.open()
	create_tween().tween_property(_options, "modulate:a", 1.0, 0.2)


func _on_options_closed() -> void:
	if not _open:
		return
	_set_menu_enabled(true)
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)
	_options_button.grab_focus()


## Save needs somewhere quiet (SaveGame.blocked_reason()); Load needs a save.
func _refresh_saves() -> void:
	var reason := SaveGame.blocked_reason(get_tree())
	_set_enabled(_save_button, reason == "")
	_save_button.tooltip_text = reason
	_set_enabled(_load_button, SaveGame.has_saves())


func _on_saves(to_save: bool) -> void:
	_confirm.play()
	_set_menu_enabled(false)
	create_tween().tween_property(_menu, "modulate:a", 0.35, 0.15)
	_saves.modulate.a = 0.0
	_saves.open(to_save)
	create_tween().tween_property(_saves, "modulate:a", 1.0, 0.2)


func _on_saves_closed() -> void:
	if not _open or _leaving:
		return
	_set_menu_enabled(true)
	_refresh_saves()
	create_tween().tween_property(_menu, "modulate:a", 1.0, 0.15)
	var button := _save_button if _saves.saving else _load_button
	(_resume if button.disabled else button).grab_focus()


func _on_slot_chosen(slot: String) -> void:
	if _leaving:
		return
	_confirm.play()
	if _saves.saving:
		var problem := SaveGame.save(get_tree(), slot, _picture)
		_saves.refresh(slot)
		_saves.say(problem if problem != "" else "Saved to %s." % SaveGame.title_of(slot).to_lower(), problem != "")
		return
	var trouble := SaveGame.prepare(slot)
	if trouble != "":
		_saves.say(trouble, true)
		return
	_leave_for(SaveGame.GAME_SCENE)


## Asks once, saying what's kept of the run, then a second press within a few
## seconds goes back to the title screen.
func _on_quit_title() -> void:
	if _leaving:
		return
	_confirm.play()
	if _confirm_left <= 0.0:
		_quit_title.text = _quit_warning()
		_confirm_left = CONFIRM_TIMEOUT
		return
	AutoSave.save_now(get_tree(), _picture)
	_leave_for(TITLE_SCENE)


func _quit_warning() -> String:
	if AutoSave.can_save_now(get_tree()):
		return "SURE? YOUR PLACE IS KEPT"
	if SaveGame.saved_at < 0:
		return "SURE? NOT SAVED"
	var minutes := int((Time.get_ticks_msec() - SaveGame.saved_at) / 60000.0)
	return "SURE? SAVED JUST NOW" if minutes < 1 else "SURE? SAVED %d MIN AGO" % minutes


## Fades to black, then changes scene.
func _leave_for(scene: String) -> void:
	_leaving = true
	_set_menu_enabled(false)
	GameSettings.save()
	var tween := create_tween()
	tween.tween_property(_fade, "color:a", 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_change_scene.bind(scene))


func _change_scene(scene: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(scene)


func _on_quit() -> void:
	GameSettings.save()
	AutoSave.save_now(get_tree(), _picture)
	get_tree().quit()


func _set_menu_enabled(enabled: bool) -> void:
	for button: Button in _buttons:
		_set_enabled(button, enabled)


func _set_enabled(button: Button, enabled: bool) -> void:
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE

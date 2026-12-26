class_name DialogueBox
extends CanvasLayer
## The conversation window: the speaker's name, their line typed out with
## their voice (DialogueVoice), and the player's replies as numbered choices.
## The voice follows the line's words and punctuation (DialogueVoice.plan);
## the box has its own soft open, close, move and pick sounds, and the music
## dips while it's open (GameMusic.duck).
## Conversations come from DialogueLibrary.
##
## Replies sit in a short scrolling list. Keys: Up/Down (or the mouse wheel)
## to move through them, E / Space / Enter to pick (or to skip the typing),
## 1-9 or click to pick directly, Esc to walk away. Replies already said to
## this person stay available but are greyed out. The player can't move while
## it's open.

signal closed

const GROUP := "dialogue_box"
## Nodes in this group are asked to carry out a choice's "do", with
## dialogue_action(action, player) -> String: the node to go to next, or "".
const ACTION_GROUP := "dialogue_actions"
const OPEN_SOUND := "res://assets/audio/ui/dialogue_open.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const PICK_SOUND := "res://assets/audio/ui/dialogue_pick.ogg"
## Characters of extra pause after a sentence, and after a comma.
const SENTENCE_PAUSE := 5.0
const COMMA_PAUSE := 2.0
## Voice level, and how much quieter the UI sounds sit.
const VOICE_DB := -2.0
const UI_DB := -6.0
## Ignore keys for this long after opening, so the E that opened it doesn't
## also skip the first line.
const OPEN_GRACE_MS := 200
const WIDTH := 820.0
## Replies visible at once; more scroll.
const VISIBLE_CHOICES := 3
const SAID_COLOR := Color(0.55, 0.52, 0.46)
## The conversation camera: over the player's shoulder, looking at the NPC.
const SHOT_SHOULDER := 0.8
const SHOT_BACK := 0.9
const SHOT_HEIGHT := 1.7
const SHOT_BLEND := 0.45

## An Npc, or a fighter who talks like one (KingsEnforcer).
var _npc: Node3D
var _player: Node
var _conversation := {}
var _node := {}
## Choices on screen: [choice Dictionary, affordable bool].
var _choices: Array = []
var _reveal := 0.0
## The line's syllables (DialogueVoice.plan) and the next one to say.
var _speech: Array[Dictionary] = []
var _next_syllable := 0
var _opened_at := 0
var _had_mouse_captured := false
var _camera: Camera3D
var _previous_camera: Camera3D

var _panel: PanelContainer
var _name_label: Label
var _line: Label
var _choice_list: VBoxContainer
var _choice_scroll: ScrollContainer
## Highlighted reply for keyboard picking, -1 for none.
var _selected := -1
var _hint: Label
## Two voice players taking turns, so each syllable's tail rings out under
## the next instead of being cut off or bent by its pitch.
var _voices: Array[AudioStreamPlayer] = []
var _voice_turn := 0
var _ui_sound: AudioStreamPlayer


## Opens a conversation between the player and an NPC, making the box the
## first time it's needed.
static func open_for(npc: Node3D, player: Node) -> void:
	var box := player.get_tree().get_first_node_in_group(GROUP) as DialogueBox
	if box == null:
		box = DialogueBox.new()
		box.name = "DialogueBox"
		player.get_tree().current_scene.add_child(box)
	box.start(npc, player)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 5
	visible = false
	_build()
	for i in 2:
		var voice := AudioStreamPlayer.new()
		voice.name = "Voice%d" % (i + 1)
		voice.bus = &"Voices"
		add_child(voice)
		_voices.append(voice)
	_ui_sound = AudioStreamPlayer.new()
	_ui_sound.bus = &"SFX"
	_ui_sound.max_polyphony = 2
	add_child(_ui_sound)


func is_open() -> bool:
	return _npc != null


func start(npc: Node3D, player: Node) -> void:
	if is_open():
		return
	_conversation = DialogueLibrary.get_conversation(npc.dialogue_id)
	if _conversation.is_empty():
		return
	_npc = npc
	_player = player
	_opened_at = Time.get_ticks_msec()
	npc.in_conversation = true
	npc.stop()
	npc.stop_action()
	npc.face(player.global_position)
	npc.talk_started.emit()
	player.set("input_locked", true)
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DialogueVoice.warm_up(npc.voice)
	GameMusic.duck(get_tree(), true)
	_play_ui(OPEN_SOUND)
	_frame_shot()
	visible = true
	Disguise.look(npc.dialogue_id, player)
	_go(_opening())


## The node to open at: the first of the conversation's "openings" whose flags
## fit, else "again" for someone you know, else "start".
func _opening() -> String:
	for opening: Dictionary in _conversation.get("openings", []):
		if _is_offered(opening):
			return opening["next"]
	return "again" if DialogueState.knows(_npc.npc_id) and _conversation.has("again") else "start"


func close() -> void:
	if not is_open():
		return
	var npc := _npc
	_npc = null
	visible = false
	for voice in _voices:
		voice.stop()
	GameMusic.duck(get_tree(), false)
	_play_ui(CLOSE_SOUND)
	if is_instance_valid(npc):
		npc.in_conversation = false
		npc.talk_ended.emit()
	if is_instance_valid(_player):
		_player.set("input_locked", false)
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if _camera:
		_camera.queue_free()
		_camera = null
	if is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	closed.emit()


## Turns the player to the NPC and cuts to a camera over their shoulder,
## blending from the game camera.
func _frame_shot() -> void:
	var player_3d := _player as Node3D
	if player_3d == null:
		return
	var to_npc := _npc.global_position - player_3d.global_position
	to_npc.y = 0.0
	if to_npc.length_squared() < 0.01:
		return
	to_npc = to_npc.normalized()
	var body := player_3d.get_node_or_null("Model") as Node3D
	if body:
		body.rotation.y = atan2(-to_npc.x, -to_npc.z)
	_previous_camera = get_viewport().get_camera_3d()
	var right := to_npc.cross(Vector3.UP)
	var eye := player_3d.global_position + Vector3.UP * SHOT_HEIGHT + right * SHOT_SHOULDER - to_npc * SHOT_BACK
	var target: Vector3 = _npc.global_position + Vector3.UP * (1.05 * _npc.model.scale.y)
	_camera = Camera3D.new()
	_camera.name = "ConversationCamera"
	_camera.fov = 50.0
	_camera.far = 600.0
	get_tree().current_scene.add_child(_camera)
	var shot := Transform3D(Basis.IDENTITY, eye).looking_at(target)
	if _previous_camera:
		_camera.global_transform = _previous_camera.global_transform
		_camera.fov = _previous_camera.fov
		var tween := _camera.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(_camera, "global_transform", shot, SHOT_BLEND)
		tween.tween_property(_camera, "fov", 50.0, SHOT_BLEND)
	else:
		_camera.global_transform = shot
	_camera.make_current()


func _go(node_id: String) -> void:
	if node_id == "" or not _conversation.has(node_id):
		close()
		return
	_node = _conversation[node_id]
	_apply(_node)
	_name_label.text = _npc.shown_name().to_upper()
	var text: Variant = _node.get("text", "...")
	if text is Array:
		text = (text as Array).pick_random()
	_line.text = String(text).format({"name": _npc.display_name}).format(DialogueState.words)
	_line.visible_characters = 0
	_reveal = 0.0
	_speech = DialogueVoice.plan(_line.text, _npc.voice)
	_next_syllable = 0
	_choices = _available_choices()
	_clear_choices()
	_hint.text = "[E] Skip"


## Effects of reaching a node: introductions, flags, gifts.
func _apply(node: Dictionary) -> void:
	if node.get("intro", false):
		DialogueState.meet(_npc.npc_id)
	_set_flags(node.get("set", []))
	_story(node)
	var gifts: Dictionary = node.get("give", {})
	for id: String in gifts:
		var inventory: Inventory = _player.get("inventory")
		var given := inventory.add(id, gifts[id]) if inventory else 0
		var item := Items.display_name(id).to_lower()
		_tell_player("Received %s" % item if given > 0 else "No room for the %s" % item)


func _available_choices() -> Array:
	var result: Array = []
	var source: Dictionary = _node
	if not _node.has("choices") and _node.has("choices_from"):
		source = _conversation.get(_node["choices_from"], {})
	for choice: Dictionary in source.get("choices", []):
		if not _is_offered(choice):
			continue
		result.append([choice, _can_pay(choice.get("cost", {}))])
	return result


## True if the flags allow a choice (or an opening): its "if" and "unless".
static func _is_offered(choice: Dictionary) -> bool:
	return _flags_of(choice, "if").all(DialogueState.has_flag) and not _flags_of(choice, "unless").any(DialogueState.has_flag)


## A choice's "if" or "unless": one flag or several.
static func _flags_of(choice: Dictionary, key: String) -> Array:
	var flags: Variant = choice.get(key, [])
	return flags if flags is Array else [flags]


func _process(delta: float) -> void:
	if not is_open():
		return
	if not is_instance_valid(_npc):
		close()
		return
	_npc.face(_player.global_position)
	var total := _line.get_total_character_count()
	if _line.visible_characters >= total or _line.visible_characters < 0:
		return
	_reveal += DialogueVoice.chars_per_second(_npc.voice) * delta
	# Pauses pull _reveal back; never hide letters already shown.
	var shown := clampi(int(_reveal), _line.visible_characters, total)
	var text := _line.text
	for i in range(_line.visible_characters, shown):
		if i >= text.length():
			break
		if text[i] in ".!?" and (i + 1 >= text.length() or not text[i + 1] in ".!?"):
			_reveal -= SENTENCE_PAUSE  # A beat at the end of a sentence.
		elif text[i] in ",;:":
			_reveal -= COMMA_PAUSE
	_line.visible_characters = shown
	while _next_syllable < _speech.size() and int(_speech[_next_syllable]["at"]) < shown:
		_say(_speech[_next_syllable])
		_next_syllable += 1
	if shown >= total:
		_show_choices()


func _say(syllable: Dictionary) -> void:
	var player := _voices[_voice_turn]
	_voice_turn = (_voice_turn + 1) % _voices.size()
	var said := DialogueVoice.speak(player, _npc.voice, syllable["id"], syllable["pitch"], VOICE_DB + float(syllable["db"]))
	var face := CharacterFace.of(_npc)
	if face:
		face.speak(said, syllable["pitch"], syllable["db"])


func _finish_reveal() -> void:
	_line.visible_characters = -1
	_next_syllable = _speech.size()
	_show_choices()


func _show_choices() -> void:
	if _choice_list.get_child_count() > 0:
		return
	if _choices.is_empty():
		var label := "Continue" if _node.has("next") else "Leave"
		_add_choice_button(1, label, true, false, _advance)
		_hint.text = "[E] %s" % label
		_fit_scroll()
		return
	for i in _choices.size():
		var choice: Dictionary = _choices[i][0]
		var affordable: bool = _choices[i][1]
		var text: String = choice["text"]
		if choice.has("cost"):
			text += "  (%s)" % _cost_text(choice["cost"])
		var said := _was_said(choice)
		if said:
			text += "   - said"
		_add_choice_button(i + 1, text, affordable, said, _pick.bind(i))
	_hint.text = "[Up/Down] [E] Reply   [Esc] Leave"
	_fit_scroll()
	# Start on the first reply not said yet.
	var first := 0
	for i in _choices.size():
		if not _was_said(_choices[i][0]) and _choices[i][1]:
			first = i
			break
	_select(first)


func _advance() -> void:
	_play_ui(PICK_SOUND)
	_go(_node.get("next", ""))


func _pick(index: int) -> void:
	if index < 0 or index >= _choices.size() or not _choices[index][1]:
		return
	var choice: Dictionary = _choices[index][0]
	_play_ui(PICK_SOUND)
	var cost: Dictionary = choice.get("cost", {})
	var inventory: Inventory = _player.get("inventory")
	for id: String in cost:
		inventory.remove(id, cost[id])
	if not cost.is_empty():
		_tell_player("Gave %s" % _cost_text(cost))
	if _greys_out(choice):
		DialogueState.set_flag(_said_flag(choice))
	_set_flags(choice.get("set", []))
	_story(choice)
	if choice.has("shop"):
		# Straight on to the trading window, still facing them.
		var npc := _npc
		var player := _player
		close()
		ShopWindow.open_for(choice["shop"], player, npc)
		return
	var next: String = choice.get("next", "")
	if choice.has("do"):
		for node in get_tree().get_nodes_in_group(ACTION_GROUP):
			var instead: String = node.call("dialogue_action", choice["do"], _player)
			next = instead if instead != "" else next
	_go(next)


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	var key := (event as InputEventKey).physical_keycode
	if event.is_action("release_mouse"):
		close()
	elif event.is_action("interact") or key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if _line.visible_characters >= 0 and _line.visible_characters < _line.get_total_character_count():
			_finish_reveal()
		elif _choices.is_empty():
			_advance()
		elif _selected >= 0:
			_pick(_selected)
	elif key in [KEY_UP, KEY_W] and not _choices.is_empty():
		_select(wrapi(_selected - 1, 0, _choices.size()))
		_play_ui(MOVE_SOUND)
	elif key in [KEY_DOWN, KEY_S] and not _choices.is_empty():
		_select(wrapi(_selected + 1, 0, _choices.size()))
		_play_ui(MOVE_SOUND)
	elif key >= KEY_1 and key <= KEY_9:
		if _line.visible_characters >= 0 and _line.visible_characters < _line.get_total_character_count():
			_finish_reveal()
		elif _choices.is_empty() and key == KEY_1:
			_advance()
		else:
			_pick(key - KEY_1)


func _can_pay(cost: Dictionary) -> bool:
	var inventory: Inventory = _player.get("inventory")
	for id: String in cost:
		if inventory == null or inventory.count(id) < int(cost[id]):
			return false
	return true


func _cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for id: String in cost:
		var item := Items.display_name(id).to_lower()
		parts.append("%d %s" % [cost[id], item])
	return ", ".join(parts)


func _said_flag(choice: Dictionary) -> String:
	return "said:%s:%s" % [_npc.npc_id, choice["text"]]


## Questions and remarks grey out once said; goodbyes and trades don't.
func _greys_out(choice: Dictionary) -> bool:
	if choice.has("cost"):
		return false
	var next: Dictionary = _conversation.get(choice.get("next", ""), {})
	return not next.is_empty() and (next.has("choices") or next.has("choices_from") or next.has("next"))


func _was_said(choice: Dictionary) -> bool:
	return _greys_out(choice) and DialogueState.has_flag(_said_flag(choice))


func _set_flags(flags: Variant) -> void:
	if flags is String:
		DialogueState.set_flag(flags)
	elif flags is Array:
		for flag: String in flags:
			DialogueState.set_flag(flag)


## Quests moved on and standing changed by a node or a choice.
func _story(entry: Dictionary) -> void:
	if entry.has("quest"):
		var quests: QuestLog = _player.get("quests")
		var step: Array = entry["quest"]
		if quests:
			quests.set_stage(step[0], step[1])
	var standings: Dictionary = entry.get("relation", {})
	var relations: Relations = _player.get("relations")
	for faction: String in standings:
		if relations:
			relations.change(faction, int(standings[faction]))


func _tell_player(text: String) -> void:
	if _player.has_signal("message"):
		_player.emit_signal("message", text)


func _play_ui(path: String, volume_db := UI_DB) -> void:
	if ResourceLoader.exists(path):
		_ui_sound.stream = load(path)
		_ui_sound.volume_db = volume_db
		_ui_sound.play()




# --- Layout ----------------------------------------------------------------

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.window_box())
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -WIDTH / 2.0
	_panel.offset_right = WIDTH / 2.0
	_panel.offset_bottom = -36.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(_panel)

	var grunge := TextureRect.new()
	grunge.texture = UiStyle.grunge()
	grunge.stretch_mode = TextureRect.STRETCH_TILE
	grunge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grunge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(grunge)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_panel.add_child(column)

	var header := HBoxContainer.new()
	column.add_child(header)
	_name_label = UiStyle.title("", 18)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_name_label)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 13)
	_hint.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	header.add_child(_hint)

	var rule := ColorRect.new()
	rule.color = UiStyle.EDGE_DIM
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	column.add_child(rule)

	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(WIDTH - 40.0, 54.0)
	_line.add_theme_font_size_override("font_size", 19)
	_line.add_theme_color_override("font_color", UiStyle.TEXT)
	_line.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_line.add_theme_constant_override("shadow_offset_y", 1)
	column.add_child(_line)

	_choice_scroll = ScrollContainer.new()
	_choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choice_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var grabber := UiStyle.box(Color(0.9, 0.72, 0.38, 0.5), Color(0.9, 0.72, 0.38, 0.5), 0, 2)
	grabber.content_margin_left = 3.0
	grabber.content_margin_right = 3.0
	var track := UiStyle.box(Color(0.0, 0.0, 0.0, 0.25), Color(0.0, 0.0, 0.0, 0.0), 0, 2)
	track.content_margin_left = 3.0
	track.content_margin_right = 3.0
	var bar := _choice_scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", grabber)
	bar.add_theme_stylebox_override("grabber_highlight", grabber)
	bar.add_theme_stylebox_override("grabber_pressed", grabber)
	column.add_child(_choice_scroll)
	_choice_list = VBoxContainer.new()
	_choice_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_list.add_theme_constant_override("separation", 2)
	_choice_scroll.add_child(_choice_list)


func _clear_choices() -> void:
	for child in _choice_list.get_children():
		_choice_list.remove_child(child)
		child.queue_free()
	_selected = -1
	_choice_scroll.custom_minimum_size.y = 0.0


## Sizes the reply list to show up to VISIBLE_CHOICES rows; the rest scroll.
func _fit_scroll() -> void:
	var rows := _choice_list.get_children()
	var height := 0.0
	for i in mini(rows.size(), VISIBLE_CHOICES):
		height += (rows[i] as Control).get_combined_minimum_size().y + 2.0
	if rows.size() > VISIBLE_CHOICES:
		height += 12.0  # A peek at the next row, so it's clear there's more.
	_choice_scroll.custom_minimum_size.y = height
	_choice_scroll.scroll_vertical = 0


## Highlights a reply for the keyboard and scrolls it into view.
func _select(index: int) -> void:
	var rows := _choice_list.get_children()
	if index < 0 or index >= rows.size():
		return
	if _selected >= 0 and _selected < rows.size():
		(rows[_selected] as Button).add_theme_stylebox_override("normal", rows[_selected].get_meta("plain"))
	_selected = index
	var button := rows[index] as Button
	button.add_theme_stylebox_override("normal", button.get_meta("highlight"))
	_choice_scroll.ensure_control_visible.call_deferred(button)


func _add_choice_button(number: int, text: String, enabled: bool, said: bool, action: Callable) -> void:
	var button := Button.new()
	button.text = "%d.  %s" % [number, text]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", SAID_COLOR if said else UiStyle.ACCENT)
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.7))
	button.add_theme_color_override("font_disabled_color", UiStyle.TEXT_DIM.darkened(0.3))
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 8.0
	empty.content_margin_top = 4.0
	empty.content_margin_bottom = 4.0
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("disabled", empty)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var hover := UiStyle.box(Color(0.9, 0.72, 0.38, 0.12), Color(0.9, 0.72, 0.38, 0.35), 1, 2)
	hover.content_margin_left = 8.0
	hover.content_margin_top = 4.0
	hover.content_margin_bottom = 4.0
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.set_meta("plain", empty)
	button.set_meta("highlight", hover)
	var index := number - 1
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			_select(index)
			_play_ui(MOVE_SOUND))
	button.pressed.connect(action)
	_choice_list.add_child(button)

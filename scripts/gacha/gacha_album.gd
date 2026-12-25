class_name GachaAlbum
extends CanvasLayer
## Nose to the glass of the gacha alley's cabinet (GachaCabinet): everything
## you've collected, a row to a set, and whichever you pick turning on a
## stand beside it with its story. What you haven't found is only a shadow.
## Arrow keys or the mouse to look about, Esc to step back.

const GROUP := "gacha_album"
const TICK_SOUND := "res://assets/audio/ui/hover.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const OPEN_GRACE_MS := 200
const VIEW := Vector2i(400, 380)

var picked := ""

var _player: Node
var _opened_at := 0
var _had_mouse_captured := false
var _panel: Control
var _slots := {}
var _stage: GachaStage
var _toy: Node3D
var _name: Label
var _rarity: Label
var _text: Label
var _sound: AudioStreamPlayer


static func open_for(player: Node) -> void:
	var album := player.get_tree().get_first_node_in_group(GROUP) as GachaAlbum
	if album == null:
		album = GachaAlbum.new()
		album.name = "GachaAlbum"
		player.get_tree().current_scene.add_child(album)
	album.start(player)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	visible = false
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.volume_db = -12.0
	add_child(_sound)


func is_open() -> bool:
	return _player != null


func start(player: Node) -> void:
	if is_open():
		return
	_player = player
	_opened_at = Time.get_ticks_msec()
	player.set("input_locked", true)
	player.prompt_changed.emit("")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_toy = null
	_build()
	visible = true
	# The first thing they've got, or else the first thing they haven't.
	var first := ""
	for id: String in _slots:
		if first == "" and GachaCollection.count(id) > 0:
			first = id
	pick(first if first != "" else _slots.keys()[0])


func close() -> void:
	if not is_open():
		return
	_sound.stream = load(CLOSE_SOUND)
	_sound.play()
	_panel.queue_free()
	_slots.clear()
	visible = false
	var player := _player
	_player = null
	if is_instance_valid(player):
		player.set("input_locked", false)
		if player.has_method("refresh_prompt"):
			player.refresh_prompt()
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func pick(id: String) -> void:
	picked = id
	for other: String in _slots:
		(_slots[other] as GachaSlot).show_count(GachaCollection.count(other), other == id)
	var have := GachaCollection.count(id) > 0
	var tier := GachaSets.rarity(id)
	_name.text = GachaSets.item(id)["name"] if have else "Not found yet"
	_rarity.text = "%s  %s" % [GachaKit.stars(id), tier["label"]] + ("   x%d" % GachaCollection.count(id) if GachaCollection.count(id) > 1 else "")
	_rarity.add_theme_color_override("font_color", tier["color"])
	_text.text = GachaSets.item(id)["text"] if have else "It's in the %s machine somewhere, under all the ones you've got already." % GachaSets.SETS[GachaSets.set_of(id)]["title"]
	if _toy:
		_toy.free()
	_toy = GachaToys.make(id)
	_toy.rotation.y = 0.3
	if not have:
		var shadow := StandardMaterial3D.new()
		shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow.albedo_color = Color(0.05, 0.01, 0.04)
		(_toy as MeshInstance3D).material_override = shadow
	_stage.world.add_child(_toy)


func _process(delta: float) -> void:
	if not is_open():
		return
	if not is_instance_valid(_player) or _player.stats.dead:
		close()
		return
	_toy.rotation.y += delta * 0.7


# --- Layout --------------------------------------------------------------------------

func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.03, 0.005, 0.03, 0.8)
	_panel.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(centre)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	centre.add_child(column)
	var heading := HBoxContainer.new()
	var title := GachaKit.label("コレクション", 30, Color(1.0, 0.95, 0.86), 10)
	heading.add_child(title)
	var under := GachaKit.label("  YOUR COLLECTION", 16, GachaKit.PINK.lightened(0.3))
	under.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(under)
	heading.add_child(GachaKit.label("%d / %d" % [GachaCollection.found(), GachaCollection.size()], 26, GachaKit.YELLOW, 8))
	column.add_child(heading)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	row.add_child(_build_shelves())
	row.add_child(_build_stand())


## A shelf to a set, as in the cabinet.
func _build_shelves() -> Control:
	var shelves := VBoxContainer.new()
	shelves.add_theme_constant_override("separation", 6)
	for set_id: String in GachaSets.ids():
		var entry: Dictionary = GachaSets.SETS[set_id]
		var done := GachaCollection.is_finished(set_id)
		var shelf := PanelContainer.new()
		var tone: Color = entry["tone"]
		var style := UiStyle.box(tone.darkened(0.75), GachaKit.YELLOW if done else tone.darkened(0.35), 2, 10, 6.0)
		style.content_margin_left = 14
		shelf.add_theme_stylebox_override("panel", style)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		shelf.add_child(line)
		var names := VBoxContainer.new()
		names.custom_minimum_size.x = 176
		names.alignment = BoxContainer.ALIGNMENT_CENTER
		names.add_theme_constant_override("separation", 0)
		names.add_child(GachaKit.label(entry["kanji"], 17, Color(1.0, 0.95, 0.86)))
		names.add_child(GachaKit.label(entry["title"], 10, tone.lightened(0.5)))
		names.add_child(GachaKit.label("COMPLETE" if done else "%d OF %d" % [GachaCollection.found(set_id), GachaSets.items(set_id).size()], 11, GachaKit.YELLOW if done else Color(0.75, 0.68, 0.7)))
		line.add_child(names)
		for id: String in GachaSets.items(set_id):
			var slot := GachaSlot.new(id, 76.0)
			slot.picked.connect(func(which: String) -> void:
				_tick()
				pick(which))
			_slots[id] = slot
			line.add_child(slot)
		shelves.add_child(shelf)
	return shelves


func _build_stand() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = VIEW.x
	column.add_theme_constant_override("separation", 8)
	var frame := PanelContainer.new()
	var style := UiStyle.box(Color(0.12, 0.05, 0.1), GachaKit.PINK.darkened(0.3), 3, 16, 0.0)
	style.shadow_color = Color(GachaKit.PINK, 0.22)
	style.shadow_size = 16
	frame.add_theme_stylebox_override("panel", style)
	frame.clip_contents = true
	var stack := Control.new()
	stack.custom_minimum_size = VIEW
	frame.add_child(stack)
	var burst := GachaScreen.Burst.new()
	burst.position = Vector2(VIEW) / 2.0
	burst.modulate = Color(GachaKit.PINK, 0.32)
	stack.add_child(burst)
	_stage = GachaStage.new(VIEW)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.look(Vector3(0.0, 0.7, 3.4), Vector3(0.0, 0.47, 0.0), 21.0)
	stack.add_child(_stage)
	column.add_child(frame)
	_name = GachaKit.label("", 22, Color(1.0, 0.97, 0.9))
	column.add_child(_name)
	_rarity = GachaKit.label("", 13, GachaKit.CREAM)
	column.add_child(_rarity)
	_text = UiStyle.label("", 14, Color(0.88, 0.82, 0.8))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(VIEW.x, 62)
	column.add_child(_text)
	column.add_child(GachaKit.button("STEP BACK  [ESC]", Color(0.24, 0.2, 0.25), close))
	return column


# --- Input ----------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	if event.is_action_pressed("release_mouse") or key.physical_keycode == KEY_E and not key.echo:
		close()
		return
	match key.physical_keycode:
		KEY_LEFT, KEY_A:
			_step(-1)
		KEY_RIGHT, KEY_D:
			_step(1)
		KEY_UP, KEY_W:
			_step(-6)
		KEY_DOWN, KEY_S:
			_step(6)


func _step(by: int) -> void:
	var all := _slots.keys()
	_tick()
	pick(all[posmod(all.find(picked) + by, all.size())])


func _tick() -> void:
	_sound.stream = load(TICK_SOUND)
	_sound.play()

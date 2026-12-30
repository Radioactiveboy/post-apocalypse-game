class_name UnclaimedBook
extends CanvasLayer
## Up close to the rack at Unclaimed Effects (UnclaimedRack): everybody's
## shelf, and whatever you pick off it held up to the light with what there
## is to say about it. When you've got all of somebody's things you can read
## how it was, too. Arrow keys or the mouse to look about, Esc to step back.

const GROUP := "unclaimed_book"
const TICK_SOUND := "res://assets/audio/ui/hover.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const OPEN_GRACE_MS := 200
const VIEW := Vector2i(400, 330)
const SLOT := 78.0

var picked := ""

var _player: Node
var _opened_at := 0
var _had_mouse_captured := false
var _panel: Control
var _slots := {}
var _stage: UnclaimedStage
var _thing: MeshInstance3D
var _name: Label
var _listing: Label
var _text: Label
var _who: Label
var _story: Label
var _sound: AudioStreamPlayer


static func open_for(player: Node) -> void:
	var book := player.get_tree().get_first_node_in_group(GROUP) as UnclaimedBook
	if book == null:
		book = UnclaimedBook.new()
		book.name = "UnclaimedBook"
		player.get_tree().current_scene.add_child(book)
	book.start(player)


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
	_thing = null
	_build()
	visible = true
	# The first thing there is, or else the first thing there isn't.
	var first := ""
	for id: String in _slots:
		if first == "" and UnclaimedLedger.has(id):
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
		(_slots[other] as UnclaimedSlot).show_found(UnclaimedLedger.has(other), other == id)
	var have := UnclaimedLedger.has(id)
	var hand := UnclaimedFiles.hand_of(id)
	var file: Dictionary = UnclaimedFiles.HANDS[hand]
	_name.text = UnclaimedFiles.item(id)["name"] if have else "Not found"
	_listing.text = UnclaimedFiles.listing(id)
	_text.text = UnclaimedFiles.item(id)["text"] if have else "Still in a tin. Try the %s machine." % file["site"]
	_who.text = "%s, %s" % [file["name"], file["site"]]
	_story.text = file["story"] if UnclaimedLedger.is_closed(hand) else file["status"]
	if _thing:
		_thing.free()
	_thing = UnclaimedThings.make(id)
	_thing.rotation.y = 0.3
	if not have:
		var shadow := StandardMaterial3D.new()
		shadow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shadow.albedo_color = Color(0.025, 0.016, 0.01)
		_thing.material_override = shadow
	_stage.world.add_child(_thing)
	var box := _thing.get_aabb()
	var middle := box.get_center()
	_stage.look(middle + Vector3(0.0, 0.9, 3.2), middle, rad_to_deg(2.0 * atan(maxf(box.size.y, box.size.x * 0.85) * 0.68 / 3.2)))


func _process(delta: float) -> void:
	if not is_open():
		return
	if not is_instance_valid(_player) or _player.stats.dead:
		close()
		return
	_thing.rotation.y = 0.2 + sin(Time.get_ticks_msec() * 0.0005) * 0.6


# --- Layout --------------------------------------------------------------------------

func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.012, 0.006, 0.86)
	_panel.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	centre.add_child(row)
	row.add_child(_build_shelves())
	row.add_child(_build_detail())


func _build_shelves() -> Control:
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", UiStyle.box(Color(0.085, 0.055, 0.035), Color(0.26, 0.16, 0.085), 3, 2, 14.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	board.add_child(column)
	var heading := HBoxContainer.new()
	var title := UnclaimedKit.label("無縁仏", 32, UnclaimedKit.BONE, UnclaimedKit.BRUSH)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var tally := UnclaimedKit.label("%d OF %d" % [UnclaimedLedger.found(), UnclaimedLedger.size()], 18, UnclaimedKit.SODIUM, UnclaimedKit.STENCIL)
	tally.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_child(tally)
	column.add_child(heading)
	for hand: String in UnclaimedFiles.ids():
		var shelf := HBoxContainer.new()
		shelf.add_theme_constant_override("separation", 6)
		var photo := TextureRect.new()
		photo.texture = UnclaimedKit.portrait(hand)
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.custom_minimum_size = Vector2(SLOT * 0.75, SLOT)
		if not UnclaimedLedger.is_closed(hand):
			photo.modulate = Color(0.5, 0.46, 0.42)
		photo.tooltip_text = UnclaimedFiles.HANDS[hand]["name"]
		shelf.add_child(photo)
		for id: String in UnclaimedFiles.items(hand):
			var slot := UnclaimedSlot.new(id, SLOT)
			slot.picked.connect(func(which: String) -> void:
				_tick()
				pick(which))
			_slots[id] = slot
			shelf.add_child(slot)
		column.add_child(shelf)
	return board


func _build_detail() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = VIEW.x
	column.add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.box(Color(0.075, 0.048, 0.03), Color(0.3, 0.18, 0.09), 3, 2, 0.0))
	_stage = UnclaimedStage.new(VIEW)
	frame.add_child(_stage)
	column.add_child(frame)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UnclaimedKit.form())
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(sheet)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 5)
	sheet.add_child(lines)
	_name = UnclaimedKit.label("", 22, UnclaimedKit.INK)
	lines.add_child(_name)
	_listing = UnclaimedKit.label("", 13, UnclaimedKit.RED, UnclaimedKit.STENCIL)
	lines.add_child(_listing)
	_text = _wrapped()
	lines.add_child(_text)
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	lines.add_child(gap)
	_who = UnclaimedKit.label("", 15, UnclaimedKit.RED)
	lines.add_child(_who)
	_story = _wrapped()
	lines.add_child(_story)
	column.add_child(UnclaimedKit.button("STEP BACK  [ESC]", close))
	return column


func _wrapped() -> Label:
	var result := UnclaimedKit.label("", 14, UnclaimedKit.INK)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.custom_minimum_size.x = VIEW.x - 34
	return result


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

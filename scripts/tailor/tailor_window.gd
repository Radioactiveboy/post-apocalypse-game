class_name TailorWindow
extends CanvasLayer
## Having clothes worked on by Orie Kasuga (KasugaTailor). What she can sew
## of yours is on the left, worn or packed; in the middle you, in it, as it
## would be; on the right what she can do to it, the dyes, what it'll come to
## and the button. What the work does is in Tailoring.
##
## Keys: Up/Down (or W/S) change garment, 1 to 3 pick the work, Enter sews,
## Esc or E leaves. The player can't move while it's open.

const GROUP := "tailor_window"
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const OPEN_SOUND := "res://assets/audio/ui/dialogue_open.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const DENIED_SOUND := "res://assets/audio/ui/card_denied.ogg"
const SEWING_SOUND := "res://assets/tailor/sewing.ogg"
const OPEN_GRACE_MS := 200
const PREVIEW_SIZE := Vector2i(270, 400)
const KIN_COLOR := Color(0.9, 0.7, 0.32)
const BAD := Color(0.95, 0.45, 0.35)
const GOOD := Color(0.6, 0.82, 0.5)
const PLAYER_MODEL := "res://assets/characters/player.glb"

var _player: Node
var _npc: Npc
var _opened_at := 0
var _had_mouse_captured := false
## What she can work on: [{"worn": bool, "key": slot name or index, "id": String}]
var _garments: Array[Dictionary] = []
var _picked := 0
var _works: Array[String] = []
var _dye := ""

var _window: Control
var _dummy: Equipment
var _quote: Label
var _kin_label: Label
var _list: VBoxContainer
var _name: Label
var _work_buttons := {}
var _work_notes := {}
var _swatches := {}
var _dye_label: Label
var _stats: RichTextLabel
var _total: Label
var _sew: Button
var _sound: AudioStreamPlayer


static func open_for(player: Node, npc: Npc = null) -> void:
	var window := player.get_tree().get_first_node_in_group(GROUP) as TailorWindow
	if window == null:
		window = TailorWindow.new()
		window.name = "TailorWindow"
		player.get_tree().current_scene.add_child(window)
	window.start(player, npc)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	visible = false
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.max_polyphony = 3
	add_child(_sound)


func is_open() -> bool:
	return _player != null


func start(player: Node, npc: Npc = null) -> void:
	if is_open():
		return
	_player = player
	_npc = npc
	_opened_at = Time.get_ticks_msec()
	player.set("input_locked", true)
	player.prompt_changed.emit("")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(npc):
		npc.in_conversation = true
		npc.stop()
		npc.face(player.global_position)
	visible = true
	_picked = 0
	_clear_order()
	_play(OPEN_SOUND, -8.0)
	_build()
	_refresh_list()
	_say(TailorLines.HELLO.pick_random() if not _garments.is_empty() else TailorLines.NOTHING)


func close() -> void:
	if not is_open():
		return
	_play(CLOSE_SOUND, -8.0)
	for child in get_children():
		if child != _sound:
			child.queue_free()
	_window = null
	_dummy = null
	_work_buttons.clear()
	_work_notes.clear()
	_swatches.clear()
	visible = false
	if is_instance_valid(_npc):
		_npc.in_conversation = false
		_npc.talk_ended.emit()
	_npc = null
	var player := _player
	_player = null
	if is_instance_valid(player):
		player.set("input_locked", false)
		if player.has_method("refresh_prompt"):
			player.refresh_prompt()
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	if is_open() and (not is_instance_valid(_player) or _player.stats.dead):
		close()


func _input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	var key := (event as InputEventKey).physical_keycode
	if event.is_action("release_mouse") or event.is_action("interact"):
		close()
	elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		sew()
	elif key in [KEY_UP, KEY_W, KEY_DOWN, KEY_S] and not _garments.is_empty():
		pick(wrapi(_picked + (-1 if key in [KEY_UP, KEY_W] else 1), 0, _garments.size()))
	elif key >= KEY_1 and key < KEY_1 + Tailoring.WORKS.size():
		toggle_work(Tailoring.WORKS.keys()[key - KEY_1])


# --- The order --------------------------------------------------------------------------

## Everything the player's wearing or carrying that she'll work on.
static func garments_of(player: Node) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var equipment: Equipment = player.get("equipment")
	for slot: String in Equipment.SLOTS:
		if Tailoring.can_work(equipment.get_item(slot)):
			found.append({"worn": true, "key": slot, "id": equipment.get_item(slot)})
	var inventory: Inventory = player.get("inventory")
	for i in Inventory.SLOT_COUNT:
		var id: String = inventory.get_slot(i).get("id", "")
		if Tailoring.can_work(id):
			found.append({"worn": false, "key": i, "id": id})
	return found


func pick(index: int) -> void:
	if index < 0 or index >= _garments.size():
		return
	_picked = index
	_clear_order()
	_play(MOVE_SOUND, -12.0)
	_refresh_list()


func toggle_work(work: String) -> void:
	if _garments.is_empty() or Tailoring.has_work(_current(), work) or not Tailoring.takes(_current(), work):
		return
	if work in _works:
		_works.erase(work)
	else:
		_works.append(work)
	_play(MOVE_SOUND, -12.0)
	_refresh()


func choose_dye(dye: String) -> void:
	if _garments.is_empty() or not Tailoring.takes(_current(), "dye"):
		return
	_dye = "" if dye == _dye or dye == Tailoring.dye_of(_current()) else dye
	_play(MOVE_SOUND, -12.0)
	_refresh()


## Has the work done, if it can be paid for.
func sew() -> void:
	if _garments.is_empty() or _target() == _current():
		return
	var inventory: Inventory = _player.get("inventory")
	var garment := _garments[_picked]
	var target := _target()
	var price := Tailoring.price(_current(), target, KasugaTailor.price_scale())
	if inventory.count(Traders.KIN) < int(price["kin"]):
		_refuse(TailorLines.BROKE)
		return
	if inventory.count("scrap") < int(price["scrap"]):
		_refuse(TailorLines.NO_SCRAP)
		return
	if not garment["worn"]:
		# The scrap that goes into it comes out of the same pack.
		var added := float(Tailoring.definition(target)["weight"]) - Items.weight(_current()) - Items.weight("scrap") * int(price["scrap"])
		if inventory.total_weight() + added > inventory.max_weight() + 0.0001:
			_refuse(TailorLines.TOO_HEAVY)
			return
	if not Tailoring.make(target):
		return
	inventory.remove(Traders.KIN, price["kin"])
	inventory.remove("scrap", price["scrap"])
	if garment["worn"]:
		(_player.get("equipment") as Equipment).wear(garment["key"], target)
	else:
		inventory.take_from_slot(garment["key"], 1)
		inventory.put_in_slot(garment["key"], target, 1)
	_clear_order()
	_play(SEWING_SOUND, -5.0)
	_say(TailorLines.DONE.pick_random())
	_player.message.emit("Sewn: %s" % Items.display_name(target))
	_refresh_list()


func _refuse(why: String) -> void:
	_play(DENIED_SOUND, -10.0)
	_say(why)


func _clear_order() -> void:
	_works = []
	_dye = ""


func _current() -> String:
	return _garments[_picked]["id"]


func _target() -> String:
	return Tailoring.id_with(_current(), _works, _dye)


# --- What's shown --------------------------------------------------------------------------

func _refresh_list() -> void:
	_garments = garments_of(_player)
	_picked = clampi(_picked, 0, maxi(_garments.size() - 1, 0))
	for child in _list.get_children():
		child.queue_free()
	for i in _garments.size():
		_list.add_child(_row(i))
	if _garments.is_empty():
		var none := UiStyle.label("Nothing she can work on.", 13, UiStyle.TEXT_DIM)
		_list.add_child(none)
	_refresh()


func _refresh() -> void:
	var inventory: Inventory = _player.get("inventory")
	_kin_label.text = str(inventory.count(Traders.KIN))
	var has := not _garments.is_empty()
	var worn := (_player.get("equipment") as Equipment).save_state()
	if has:
		worn[Items.equip_slot(Tailoring.base(_current()))] = _target()
	_dress(worn)
	_name.text = String(Tailoring.definition(_target()).get("name", "")) if has else "Nothing picked out"
	for work: String in Tailoring.WORKS:
		var button: Button = _work_buttons[work]
		var done := has and Tailoring.has_work(_current(), work)
		var can := has and Tailoring.takes(_current(), work)
		button.disabled = done or not can
		button.set_pressed_no_signal(done or work in _works)
		var note: Label = _work_notes[work]
		if done:
			note.text = "DONE"
		elif not can:
			note.text = "NOT ON THIS" if has else ""
		else:
			var price := Tailoring.price(_current(), Tailoring.id_with(_current(), [work]), KasugaTailor.price_scale())
			note.text = "%d KIN" % price["kin"] + ("  +  %d SCRAP" % price["scrap"] if price["scrap"] > 0 else "")
		note.add_theme_color_override("font_color", KIN_COLOR if can and not done else UiStyle.TEXT_DIM)
	var dyes := has and Tailoring.takes(_current(), "dye")
	var shown := Tailoring.dye_of(_target()) if has else ""
	for dye: String in _swatches:
		var swatch: Button = _swatches[dye]
		swatch.disabled = not dyes
		swatch.modulate.a = 1.0 if dyes else 0.35
		_ink_swatch(swatch, dye, dye == shown)
	_dye_label.text = (Tailoring.DYES[shown]["name"] if shown != "" else "As it is") if dyes else "Won't take a dye"
	_refresh_stats(has)
	if not has or _target() == _current():
		_total.text = "Pick some work" if has else ""
		_total.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
		_sew.disabled = true
		return
	var whole := Tailoring.price(_current(), _target(), KasugaTailor.price_scale())
	var afford := inventory.count(Traders.KIN) >= int(whole["kin"]) and inventory.count("scrap") >= int(whole["scrap"])
	_total.text = "%d KIN" % whole["kin"]
	if whole["scrap"] > 0:
		_total.text += "  +  %d SCRAP (HAVE %d)" % [whole["scrap"], inventory.count("scrap")]
	_total.add_theme_color_override("font_color", KIN_COLOR if afford else BAD)
	_sew.disabled = false


## Puts the clothes on the figure in the middle, only touching what's changed.
func _dress(worn: Dictionary) -> void:
	for slot: String in Equipment.SLOTS:
		var id: String = worn.get(slot, "")
		if _dummy.get_item(slot) == id:
			continue
		if id == "":
			_dummy.clear_slot(slot)
		else:
			_dummy.wear(slot, id)


## Before and after, for whatever's different.
func _refresh_stats(has: bool) -> void:
	if not has:
		_stats.text = ""
		return
	var before := Tailoring.definition(_current())
	var after := Tailoring.definition(_target())
	var lines: PackedStringArray = []
	for kind: String in Armour.KINDS:
		var a := roundi(float((before.get("protect", {}) as Dictionary).get(kind, 0.0)) * 100.0)
		var b := roundi(float((after.get("protect", {}) as Dictionary).get(kind, 0.0)) * 100.0)
		if a > 0 or b > 0:
			lines.append(_change(Armour.KINDS[kind], "%d%%" % a, "%d%%" % b, b >= a))
	var carries := float(before.get("carry", 0.0))
	var would := float(after.get("carry", 0.0))
	if would > 0.0:
		lines.append(_change("Carry", "+%d kg" % carries, "+%d kg" % would, true))
	lines.append(_change("Weight", "%.1f kg" % before.get("weight", 0.0), "%.1f kg" % after.get("weight", 0.0), false))
	var slow := roundi(float(before.get("bulk", 0.0)) * 100.0)
	var slower := roundi(float(after.get("bulk", 0.0)) * 100.0)
	if slower > 0:
		lines.append(_change("Tiring", "+%d%%" % slow, "+%d%%" % slower, false))
	_stats.text = "[table=4]" + "".join(lines) + "[/table]"


static func _change(what: String, from: String, to: String, good: bool) -> String:
	var value := to if from == to else "%s to [color=#%s]%s[/color]" % [from, (GOOD if good else BAD).to_html(false), to]
	return "[cell][color=#%s]%s  [/color][/cell][cell]%s    [/cell]" % [UiStyle.TEXT_DIM.to_html(false), what, value]


# --- Layout -----------------------------------------------------------------------------

func _build() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0, 0, 0, 0.5)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", MenuArt.frame_box(26.0))
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(frame)
	_window = frame
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	frame.add_child(column)

	var header := HBoxContainer.new()
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(MenuStyle.label("SEWING  ·  MENDED, PLATED, LINED AND DYED", 10, MenuStyle.AMBER_DIM, 700, 4))
	names.add_child(MenuStyle.label("KASUGA THE TAILOR", 22, UiStyle.TEXT, 800, 2))
	header.add_child(names)
	header.add_child(_build_kin())
	column.add_child(header)
	_quote = UiStyle.label("", 15, UiStyle.TEXT)
	_quote.custom_minimum_size = Vector2(900, 22)
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_quote)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	row.add_child(_build_garments())
	row.add_child(_build_figure())
	row.add_child(_build_works())

	var footer := HBoxContainer.new()
	var note := UiStyle.label("Up and Down change garment  ·  1 to 3 pick the work  ·  Enter sews  ·  drag the figure to turn it", 12, UiStyle.TEXT_DIM)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(note)
	var done := Button.new()
	done.text = "LEAVE  [ESC]"
	UiStyle.style_button(done)
	done.focus_mode = Control.FOCUS_NONE
	done.pressed.connect(close)
	footer.add_child(done)
	column.add_child(footer)
	frame.modulate.a = 0.0
	frame.create_tween().tween_property(frame, "modulate:a", 1.0, 0.15)


func _build_kin() -> Control:
	var plate := PanelContainer.new()
	var style := UiStyle.box(Color(0.05, 0.045, 0.04, 0.9), Color(0.45, 0.34, 0.16), 1, 2)
	style.border_width_left = 3
	style.set_content_margin_all(6)
	style.content_margin_left = 12
	style.content_margin_right = 14
	plate.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	plate.add_child(row)
	row.add_child(KinChit.new(28.0))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", -2)
	stack.add_child(MenuStyle.label("YOUR KIN", 9, MenuStyle.AMBER_DIM, 700, 3))
	_kin_label = MenuStyle.label("0", 22, KIN_COLOR, 800, 1)
	stack.add_child(_kin_label)
	row.add_child(stack)
	return plate


func _build_garments() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(250, 440)
	scroll.follow_focus = true
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	return MenuArt.framed(scroll, "Your clothes")


## One garment in the list: its picture, its name, and where it is.
func _row(index: int) -> Control:
	var garment := _garments[index]
	var id: String = garment["id"]
	var button := Button.new()
	button.custom_minimum_size = Vector2(240, 66)
	button.focus_mode = Control.FOCUS_NONE
	var here := index == _picked
	for state: String in ["normal", "hover", "pressed"]:
		var lit := here or state != "normal"
		button.add_theme_stylebox_override(state, UiStyle.box(Color(0.16, 0.13, 0.08, 0.9) if here else Color(0, 0, 0, 0.45 if not lit else 0.65), UiStyle.ACCENT if here else UiStyle.EDGE_DIM, 1, 3))
	button.pressed.connect(pick.bind(index))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	var icon := TextureRect.new()
	icon.texture = ItemIcons.icons.get(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2(56, 56)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 0)
	var title := UiStyle.label(Items.display_name(id), 13, UiStyle.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(title)
	words.add_child(MenuStyle.label("WORN" if garment["worn"] else "IN YOUR PACK", 9, MenuStyle.AMBER_DIM, 700, 2))
	row.add_child(words)
	button.add_child(row)
	return button


func _build_figure() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	_dummy = Equipment.new()
	column.add_child(CharacterPreview.new(PLAYER_MODEL, _dummy, PREVIEW_SIZE))
	_name = MenuStyle.label("", 13, UiStyle.TEXT, 700, 1)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.custom_minimum_size = Vector2(PREVIEW_SIZE.x, 36)
	column.add_child(_name)
	return MenuArt.framed(column, "How it'll look")


func _build_works() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.custom_minimum_size.x = 330
	for work: String in Tailoring.WORKS:
		var does: Dictionary = Tailoring.WORKS[work]
		var button := Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(330, 70)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var on := state.contains("pressed")
			button.add_theme_stylebox_override(state, UiStyle.box(Color(0.16, 0.13, 0.08, 0.9) if on else Color(0, 0, 0, 0.6 if state == "hover" else 0.42), UiStyle.ACCENT if on else UiStyle.EDGE_DIM, 1, 3))
		button.pressed.connect(toggle_work.bind(work))
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 1)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title := MenuStyle.label(String(does["name"]).to_upper(), 13, UiStyle.TEXT, 700, 1)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)
		var note := MenuStyle.label("", 11, KIN_COLOR, 700, 1)
		top.add_child(note)
		box.add_child(top)
		var says := UiStyle.label(does["says"], 12, UiStyle.TEXT_DIM)
		says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(says)
		button.add_child(box)
		column.add_child(button)
		_work_buttons[work] = button
		_work_notes[work] = note
	var dyes := HBoxContainer.new()
	dyes.add_theme_constant_override("separation", 7)
	dyes.add_child(UiStyle.title("Dye", 11, UiStyle.TEXT_DIM))
	for dye: String in Tailoring.DYES:
		var swatch := Button.new()
		swatch.custom_minimum_size = Vector2(30, 30)
		swatch.focus_mode = Control.FOCUS_NONE
		swatch.tooltip_text = "%s, %d Kin" % [Tailoring.DYES[dye]["name"], ceili(Tailoring.DYE_KIN * KasugaTailor.price_scale())]
		swatch.pressed.connect(choose_dye.bind(dye))
		dyes.add_child(swatch)
		_swatches[dye] = swatch
	_dye_label = UiStyle.label("", 12, UiStyle.TEXT_DIM)
	_dye_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dye_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dyes.add_child(_dye_label)
	column.add_child(dyes)
	_stats = RichTextLabel.new()
	_stats.bbcode_enabled = true
	_stats.scroll_active = false
	_stats.custom_minimum_size = Vector2(330, 92)
	_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.add_theme_font_size_override("normal_font_size", 13)
	_stats.add_theme_color_override("default_color", UiStyle.TEXT)
	column.add_child(_stats)
	_total = MenuStyle.label("", 13, KIN_COLOR, 700, 1)
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_total)
	_sew = Button.new()
	_sew.text = "SEW IT  [ENTER]"
	UiStyle.style_button(_sew)
	_sew.focus_mode = Control.FOCUS_NONE
	_sew.add_theme_font_size_override("font_size", 15)
	_sew.custom_minimum_size.y = 34
	_sew.add_theme_color_override("font_disabled_color", Color(UiStyle.TEXT_DIM, 0.5))
	_sew.pressed.connect(sew)
	column.add_child(_sew)
	return MenuArt.framed(column, "The work")


func _ink_swatch(swatch: Button, dye: String, chosen: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		swatch.add_theme_stylebox_override(state, UiStyle.box(Tailoring.DYES[dye]["color"], UiStyle.TEXT if chosen else (UiStyle.ACCENT if state == "hover" else UiStyle.EDGE_DIM), 2 if chosen else 1, 3))


func _say(text: String) -> void:
	_quote.text = "Orie Kasuga: \"%s\"" % text


func _play(path: String, volume_db: float) -> void:
	_sound.stream = load(path)
	_sound.volume_db = volume_db
	_sound.play()

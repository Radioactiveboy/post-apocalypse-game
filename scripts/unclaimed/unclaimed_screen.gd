class_name UnclaimedScreen
extends CanvasLayer
## Up close to one of the tin dispensers (UnclaimedDispenser): the machine on
## the left, and on the right the form Dagbore filled in about whoever it
## was, with a pocket for each thing they had.
##
## Pull the lever (E, or click the machine) and a tin drops in the tray;
## prise the lid up (E again) to see what's in it. E puts it by and Esc walks
## off. It's yours once the coin's in, whatever you skip. The player can't
## move while it's open.

const GROUP := "unclaimed_screen"
const CLINK_SOUND := "res://assets/audio/ui/kin_clink.ogg"
const DENIED_SOUND := "res://assets/audio/ui/card_denied.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const OPEN_GRACE_MS := 200
const VIEW := Vector2i(560, 620)
const SIDE := 420.0
## Where you hold the tin.
const HELD := Vector3(0.23, 0.93, 1.25)
const LEVER_REST := -0.25

enum Step { READY, PULLING, HOLDING, OPENING, SHOWING }

var step := Step.READY

var _hand := ""
var _player: Node
var _opened_at := 0
var _had_mouse_captured := false
var _got := {}
var _time := 0.0
var _shown_at := 0.0
var _tween: Tween

var _panel: Control
var _stage: UnclaimedStage
var _machine: Node3D
var _lever: Node3D
var _tin: Node3D
var _thing: Node3D
var _dark: MeshInstance3D
var _dimmer: StandardMaterial3D
var _name: Label
var _listing: Label
var _text: Label
var _closed: Label
var _story: Label
var _card: PanelContainer
var _kin: Label
var _issue: Label
var _go: Button
var _slots := {}
var _stamp: Stamp


static func open_for(machine: UnclaimedDispenser, player: Node) -> void:
	var screen := player.get_tree().get_first_node_in_group(GROUP) as UnclaimedScreen
	if screen == null:
		screen = UnclaimedScreen.new()
		screen.name = "UnclaimedScreen"
		player.get_tree().current_scene.add_child(screen)
	screen.start(machine.hand, player)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	visible = false


func is_open() -> bool:
	return _player != null


func start(hand: String, player: Node) -> void:
	if is_open():
		return
	_hand = hand
	_player = player
	_opened_at = Time.get_ticks_msec()
	_got = {}
	step = Step.READY
	player.set("input_locked", true)
	player.prompt_changed.emit("")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	visible = true
	var paid := UnclaimedLedger.pay_out(player.inventory)
	if paid > 0:
		player.message.emit("The tray's got the %d Kin you were owed in it" % paid)
	_refresh()


func close() -> void:
	if not is_open():
		return
	_play(CLOSE_SOUND, -8.0)
	if _tween:
		_tween.kill()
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


func _process(delta: float) -> void:
	if not is_open():
		return
	if not is_instance_valid(_player) or _player.stats.dead:
		close()
		return
	_time += delta
	if step == Step.HOLDING:
		_tin.position.y = HELD.y + sin(_time * 1.6) * 0.006
	elif step == Step.SHOWING:
		_thing.rotation.y = 0.15 + sin(_time * 0.5 - _shown_at) * 0.5


# --- Buying -------------------------------------------------------------------------

func _finished() -> bool:
	return UnclaimedLedger.all_closed() if _hand == "" else UnclaimedLedger.is_closed(_hand)


func _price_met() -> bool:
	if _finished():
		return false
	if _hand == "":
		return UnclaimedLedger.issue() >= UnclaimedLedger.RETURNS
	return _player.inventory.count(UnclaimedLedger.KIN) >= UnclaimedLedger.PRICE


## E, or a click: the next thing there is to do.
func next() -> void:
	match step:
		Step.READY:
			_pull()
		Step.HOLDING:
			_open_tin()
		Step.SHOWING:
			_put_by()


func _pull() -> void:
	if not _price_met():
		_play(DENIED_SOUND, -8.0)
		var stuck := create_tween()
		for turn: float in [0.12, 0.0, 0.05, 0.0]:
			stuck.tween_property(_lever, "rotation:x", LEVER_REST + turn, 0.06)
		return
	_got = UnclaimedLedger.hand_in(_player.inventory) if _hand == "" else UnclaimedLedger.buy(_hand, _player.inventory)
	if _got.is_empty():
		return
	step = Step.PULLING
	_refresh()
	_play(CLINK_SOUND, -6.0)
	_play(UnclaimedKit.SOUNDS % "lever", -3.0)
	if _tin:
		_tin.free()
	var hand := UnclaimedFiles.hand_of(_got["item"])
	_tin = UnclaimedThings.tin(UnclaimedFiles.HANDS[hand if hand != "" else _hand]["tone"])
	_tin.visible = false
	_tin.scale = Vector3.ONE * 0.3
	_tin.rotation = Vector3(0.35, 0.1, 0.0)
	_stage.world.add_child(_tin)
	_tween = create_tween()
	_tween.tween_property(_lever, "rotation:x", LEVER_REST + 1.5, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(func() -> void:
		_play(UnclaimedKit.SOUNDS % "tin", -3.0)
		_tin.visible = true)
	_tween.tween_property(_tin, "position", Vector3(-0.17, 0.285, 0.37), 0.24).from(Vector3(-0.17, 0.44, 0.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_property(_lever, "rotation:x", LEVER_REST, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(0.25)
	_tween.tween_property(_tin, "position", HELD, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.parallel().tween_property(_tin, "scale", Vector3.ONE * 0.62, 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	# Tipped up, to read what it says.
	_tween.parallel().tween_property(_tin, "rotation", Vector3(1.0, 0.0, 0.0), 0.65)
	_tween.tween_callback(func() -> void:
		step = Step.HOLDING
		_refresh())


func _open_tin() -> void:
	step = Step.OPENING
	_refresh()
	_play(UnclaimedKit.SOUNDS % "lid", -2.0)
	_thing = UnclaimedThings.make(_got["item"])
	_thing.position = HELD + Vector3(0.0, -0.16, 0.0)
	_thing.scale = Vector3.ONE * 0.2
	_thing.rotation.y = -0.6
	_thing.visible = false
	_stage.world.add_child(_thing)
	_dark.visible = true
	_dimmer.albedo_color.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_tin.get_node("Lid"), "rotation:x", -1.9, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_tin, "rotation:x", 0.42, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_tin, "position:y", HELD.y - 0.18, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_dimmer, "albedo_color:a", 0.86, 0.6)
	_tween.tween_callback(func() -> void:
		_thing.visible = true
		_play(UnclaimedKit.SOUNDS % ("issue" if _got["issue"] else "closed" if _got["paid"] > 0 else "hidden" if UnclaimedFiles.item(_got["item"])["rarity"] == "rare" else "found"), -4.0))
	_tween.tween_property(_thing, "position:y", HELD.y - 0.03, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_thing, "scale", Vector3.ONE * 0.52, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_thing, "rotation:y", 0.15, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_tin, "position", HELD + Vector3(0.0, -0.34, -0.24), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void:
		step = Step.SHOWING
		_shown_at = _time * 0.5
		_present())


func _present() -> void:
	var id: String = _got["item"]
	_name.text = UnclaimedFiles.item(id)["name"]
	_text.text = UnclaimedFiles.item(id)["text"]
	_listing.text = UnclaimedFiles.listing(id)
	var hand := UnclaimedFiles.hand_of(id)
	_closed.visible = _got["paid"] > 0
	_story.visible = _closed.visible
	if _closed.visible:
		_story.text = UnclaimedFiles.HANDS[hand]["story"]
		var owed := int(UnclaimedLedger.state.get("owed", 0))
		_closed.text = "%s  %s" % ["ALL FILES CLOSED." if UnclaimedLedger.all_closed() else "FILE CLOSED.", "Settlement: %d Kin." % _got["paid"] if owed == 0 else "Your bag's full, so you're owed %d Kin." % owed]
	_card.visible = true
	_card.modulate.a = 0.0
	create_tween().tween_property(_card, "modulate:a", 1.0, 0.25)
	_refresh()


func _put_by() -> void:
	step = Step.READY
	_thing.queue_free()
	_thing = null
	_tin.queue_free()
	_tin = null
	_card.visible = false
	_dark.visible = false
	_refresh()


# --- Layout --------------------------------------------------------------------------

func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.012, 0.006, 0.8)
	_panel.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	centre.add_child(row)
	row.add_child(_build_stage())
	row.add_child(_build_side())


func _build_stage() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiStyle.box(Color(0.055, 0.035, 0.022), Color(0.3, 0.18, 0.09), 3, 2, 0.0))
	frame.clip_contents = true
	var stack := Control.new()
	stack.custom_minimum_size = VIEW
	frame.add_child(stack)
	_stage = UnclaimedStage.new(VIEW)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.look(Vector3(0.5, 1.3, 3.25), Vector3(0.06, 1.06, 0.0), 38.0)
	_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stage.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			next())
	stack.add_child(_stage)
	_machine = Node3D.new()
	_stage.world.add_child(_machine)
	UnclaimedKit.dispenser(_machine, _hand)
	_lever = _machine.get_node("Lever")
	_tin = null
	_thing = null
	_build_wall()
	var grunge := UiStyle.grunge_overlay()
	grunge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(grunge)

	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UnclaimedKit.form(14.0))
	_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_card.offset_left = 22.0
	_card.offset_right = -22.0
	_card.offset_bottom = -18.0
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.visible = false
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_card)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	_card.add_child(lines)
	var top := HBoxContainer.new()
	_name = UnclaimedKit.label("", 23, UnclaimedKit.INK)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_name)
	_listing = UnclaimedKit.label("", 13, UnclaimedKit.RED, UnclaimedKit.STENCIL)
	top.add_child(_listing)
	lines.add_child(top)
	_text = _wrapped("", 15, VIEW.x - 80)
	lines.add_child(_text)
	_closed = UnclaimedKit.label("", 17, UnclaimedKit.RED)
	lines.add_child(_closed)
	_story = _wrapped("", 15, VIEW.x - 80)
	lines.add_child(_story)
	return frame


## A bit of the wall behind it, and the dark that comes down over it all when
## there's something to look at.
func _build_wall() -> void:
	var batch := MeshBatch.new()
	batch.box(MegablockKit.concrete(), Vector3(6.0, 5.0, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.5, -0.42)), false)
	batch.box(MegablockKit.concrete_floor(), Vector3(6.0, 0.1, 5.0), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.05, 1.0)), false)
	batch.build(_stage.world, "Wall")
	_dimmer = StandardMaterial3D.new()
	_dimmer.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dimmer.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dimmer.albedo_color = Color(0.02, 0.012, 0.007, 0.0)
	var veil := MeshBatch.new()
	veil.quad(_dimmer, Vector2(6.0, 6.0), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.72)))
	_dark = veil.build(_stage.world, "Dark", false)
	_dark.visible = false


func _build_side() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = SIDE
	column.add_theme_constant_override("separation", 9)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", UnclaimedKit.form())
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(sheet)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 6)
	sheet.add_child(lines)
	var head := HBoxContainer.new()
	var title := UnclaimedKit.label("DAGBORE INDUSTRIES", 17, UnclaimedKit.INK, UnclaimedKit.STENCIL)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UnclaimedKit.label("無縁品 記録", 19, UnclaimedKit.INK, UnclaimedKit.BRUSH))
	lines.add_child(head)
	lines.add_child(_rule())
	if _hand != "":
		_fill_form(lines)
	else:
		lines.add_child(UnclaimedKit.label("Return of company issue", 21, UnclaimedKit.INK))
		lines.add_child(_wrapped("Spoons, buttons, laces and tokens remain the property of Dagbore Industries. Five pieces will be accepted against one item from stock.\n\nThe item will be somebody's.", 15, SIDE - 40))
		var list := GridContainer.new()
		list.columns = 6
		list.add_theme_constant_override("h_separation", 6)
		list.add_theme_constant_override("v_separation", 6)
		for hand: String in UnclaimedFiles.ids():
			for id: String in UnclaimedFiles.items(hand):
				list.add_child(_slot(id, 52.0))
		lines.add_child(list)
	_stamp = Stamp.new()
	_stamp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(_stamp)
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 10)
	purse.add_child(KinChit.new(26.0))
	_kin = UnclaimedKit.label("", 19, UnclaimedKit.SODIUM, UnclaimedKit.STENCIL)
	_kin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	purse.add_child(_kin)
	_issue = UnclaimedKit.label("", 15, UnclaimedKit.BONE)
	purse.add_child(_issue)
	column.add_child(purse)
	_go = UnclaimedKit.button("", next)
	column.add_child(_go)
	column.add_child(UnclaimedKit.button("WALK AWAY  [ESC]", close))
	return column


func _fill_form(lines: VBoxContainer) -> void:
	var file: Dictionary = UnclaimedFiles.HANDS[_hand]
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 14)
	var photo := TextureRect.new()
	photo.texture = UnclaimedKit.portrait(_hand)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.custom_minimum_size = Vector2(99, 132)
	who.add_child(photo)
	var facts := VBoxContainer.new()
	facts.add_theme_constant_override("separation", 3)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_child(UnclaimedKit.label(file["name"], 23, UnclaimedKit.INK))
	facts.add_child(UnclaimedKit.label("No. %s" % file["number"], 15, UnclaimedKit.INK))
	facts.add_child(UnclaimedKit.label("%s  %s" % [file["site"], file["kanji"]], 15, UnclaimedKit.INK))
	facts.add_child(_wrapped(file["status"], 15, SIDE - 150))
	who.add_child(facts)
	lines.add_child(who)
	lines.add_child(_rule())
	lines.add_child(UnclaimedKit.label("Effects. No kin came forward within ninety days.", 13, UnclaimedKit.INK))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	for id: String in UnclaimedFiles.items(_hand):
		grid.add_child(_slot(id, 124.0))
	lines.add_child(grid)


func _slot(id: String, side: float) -> UnclaimedSlot:
	var slot := UnclaimedSlot.new(id, side)
	_slots[id] = slot
	return slot


static func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color(UnclaimedKit.INK, 0.7)
	line.custom_minimum_size.y = 2
	return line


static func _wrapped(text: String, size: int, width: float) -> Label:
	var result := UnclaimedKit.label(text, size, UnclaimedKit.INK)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.custom_minimum_size.x = width
	return result


func _refresh() -> void:
	if not is_open():
		return
	# Don't give away what's in the tin before it's open.
	var hidden: bool = step in [Step.PULLING, Step.HOLDING, Step.OPENING]
	for id: String in _slots:
		var latest: bool = id == _got.get("item", "")
		(_slots[id] as UnclaimedSlot).show_found(UnclaimedLedger.has(id) and not (latest and hidden), latest and step == Step.SHOWING)
	_kin.text = "%d KIN" % _player.inventory.count(UnclaimedLedger.KIN)
	_issue.text = "Dagbore issue: %d" % UnclaimedLedger.issue()
	_stamp.visible = _finished() and not hidden
	match step:
		Step.READY:
			if _finished():
				_go.text = "NOTHING LEFT ON FILE"
			elif _hand == "":
				_go.text = "TIP IN %d PIECES  [E]" % UnclaimedLedger.RETURNS if _price_met() else "IT WANTS %d PIECES OF ISSUE" % UnclaimedLedger.RETURNS
			else:
				_go.text = "PULL THE LEVER  1 KIN  [E]" if _price_met() else "1 KIN A TIN"
		Step.PULLING, Step.OPENING:
			_go.text = "..."
		Step.HOLDING:
			_go.text = "PRISE THE LID UP  [E]"
		Step.SHOWING:
			_go.text = "PUT IT IN YOUR BAG  [E]" if _got["issue"] else "PUT IT ON THE RACK  [E]"
	_go.disabled = step in [Step.PULLING, Step.OPENING] or (step == Step.READY and not _price_met())


# --- Input ----------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or key.echo or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	if event.is_action_pressed("release_mouse"):
		close()
		return
	match key.physical_keycode:
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			next()


## Each sound gets a player of its own, so none cuts another off.
func _play(path: String, volume_db: float) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = load(path)
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


## CLOSED, across the whole form.
class Stamp:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ink := Color(0.5, 0.07, 0.04, 0.82)
		draw_set_transform(size * Vector2(0.55, 0.62), -0.24)
		draw_rect(Rect2(-150.0, -44.0, 300.0, 88.0), ink, false, 6.0)
		draw_string(load(UnclaimedKit.STENCIL), Vector2(-150.0, 24.0), "CLOSED", HORIZONTAL_ALIGNMENT_CENTER, 300.0, 70, ink)

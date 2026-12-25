class_name GachaScreen
extends CanvasLayer
## Up close to one of the capsule machines (GachaMachine): the machine itself
## on the left, and on the right what's in the drum, with the ones you've got
## and gaps for the ones you haven't.
##
## Turn the crank (E, or click it), a capsule rattles down into the chute;
## crack it (E again) and there's your toy, turning in the light. E puts it
## away for another go; Esc walks off. It's already yours once the coin's in,
## whatever you skip. The player can't move while it's open.

const GROUP := "gacha_screen"
const CLINK_SOUND := "res://assets/audio/ui/kin_clink.ogg"
const DENIED_SOUND := "res://assets/audio/ui/card_denied.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const OPEN_GRACE_MS := 200
const VIEW := Vector2i(560, 600)
## Where the capsule comes to rest, in front of your nose.
const HELD := Vector3(0.0, 1.02, 1.25)

enum Step { READY, TURNING, HOLDING, OPENING, SHOWING }

var step := Step.READY

var _set := ""
var _player: Node
var _opened_at := 0
var _had_mouse_captured := false
var _got := {}
var _time := 0.0
var _shown_at := 0.0
var _tween: Tween

var _panel: Control
var _stage: GachaStage
var _machine: Node3D
var _drum: Node3D
var _crank: Node3D
var _capsule: Node3D
var _toy: Node3D
var _rays: MeshInstance3D
var _glow: StandardMaterial3D
var _dimmer: StandardMaterial3D
var _banner: Label
var _name: Label
var _text: Label
var _rarity: Label
var _card: PanelContainer
var _kin: Label
var _spares: Label
var _go: Button
var _slots := {}
var _prize: Label


static func open_for(machine: GachaMachine, player: Node) -> void:
	var screen := player.get_tree().get_first_node_in_group(GROUP) as GachaScreen
	if screen == null:
		screen = GachaScreen.new()
		screen.name = "GachaScreen"
		player.get_tree().current_scene.add_child(screen)
	screen.start(machine.set_id, player)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	visible = false


func is_open() -> bool:
	return _player != null


func start(set_id: String, player: Node) -> void:
	if is_open():
		return
	_set = set_id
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
	var paid := GachaCollection.pay_out(player.inventory)
	if paid > 0:
		player.message.emit("The machine coughs up the %d Kin it owed you" % paid)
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
	match step:
		Step.TURNING:
			# The whole drum shudders while the crank's going round.
			_drum.position = Vector3(sin(_time * 71.0), sin(_time * 93.0), 0.0) * 0.004
		Step.HOLDING:
			_capsule.rotation.z = sin(_time * 9.0) * 0.12 * maxf(0.0, sin(_time * 2.3))
			_capsule.position.y = HELD.y + sin(_time * 2.0) * 0.008
		Step.SHOWING:
			_toy.rotation.y = 0.15 + sin(_time * 0.8 - _shown_at) * 0.6
			_rays.rotation.z += delta * 0.12


# --- Playing ------------------------------------------------------------------------

func _price_met() -> bool:
	if _set == "":
		return GachaCollection.spares() >= GachaCollection.SWAP and not GachaCollection.is_complete()
	return _player.inventory.count(GachaCollection.KIN) >= GachaCollection.PRICE


## E, or a click: the next thing there is to do.
func next() -> void:
	match step:
		Step.READY:
			_turn()
		Step.HOLDING:
			_crack()
		Step.SHOWING:
			_put_away()


func _turn() -> void:
	if not _price_met():
		_play(DENIED_SOUND, -8.0)
		_shake_crank()
		return
	_got = GachaCollection.swap(_player.inventory) if _set == "" else GachaCollection.turn(_set, _player.inventory)
	if _got.is_empty():
		return
	step = Step.TURNING
	_refresh()
	_play(CLINK_SOUND, -4.0)
	_play(GachaKit.SOUNDS % "crank", -2.0)
	_make_capsule()
	_tween = create_tween()
	_tween.tween_property(_crank, "rotation:z", _crank.rotation.z - PI, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT).set_delay(0.12)
	_tween.tween_property(_crank, "rotation:z", _crank.rotation.z - TAU, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(func() -> void:
		_drum.position = Vector3.ZERO
		_play(GachaKit.SOUNDS % "drop", -2.0)
		_capsule.visible = true)
	# Down the chute, one bounce, and up to look at.
	_tween.tween_property(_capsule, "position", Vector3(0.19, 0.33, 0.37), 0.22).from(Vector3(0.19, 0.42, 0.24)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(_capsule, "position:y", 0.365, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_capsule, "position:y", 0.33, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_interval(0.25)
	_tween.tween_property(_capsule, "position", HELD, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_capsule, "scale", Vector3.ONE * 0.3, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_capsule, "rotation", Vector3(0.12, 0.4, 0.0), 0.5)
	_tween.tween_callback(func() -> void:
		step = Step.HOLDING
		_refresh())


## Two halves, so that they can come apart.
func _make_capsule() -> void:
	if _capsule:
		_capsule.free()
	_capsule = Node3D.new()
	_capsule.visible = false
	_capsule.scale = Vector3.ONE * 0.125
	_capsule.rotation = Vector3(0.6, 0.0, 0.9)
	var tone: Color = GachaSets.SETS[GachaSets.set_of(_got["item"])]["tone"]
	for half: Array in [["Bottom", tone.lightened(0.15), -90.0, 4.0], ["Top", Color(0.95, 0.94, 0.9), 0.0, 90.0]]:
		var batch := MeshBatch.new()
		var profile := PackedVector2Array()
		for i in 9:
			var a := deg_to_rad(lerpf(half[2], half[3], i / 8.0))
			profile.append(Vector2(maxf(cos(a), 0.0001) * (0.5 if half[0] == "Top" else 0.49), sin(a) * 0.5))
		var skin := MegablockKit.flat(half[1], 0.18)
		batch.lathe(skin, profile, Transform3D.IDENTITY, 36)
		if half[0] == "Top":
			batch.lathe(skin, PackedVector2Array([Vector2(0.5, -0.03), Vector2(0.52, 0.0), Vector2(0.5, 0.03)]), Transform3D.IDENTITY, 36)
		batch.build(_capsule, half[0])
	_stage.world.add_child(_capsule)


func _crack() -> void:
	step = Step.OPENING
	_refresh()
	var rare: bool = GachaSets.item(_got["item"])["rarity"] == "rare"
	var fresh: bool = _got["new"]
	_play(GachaKit.SOUNDS % "pop", 0.0)
	_toy = GachaToys.make(_got["item"])
	_toy.position = HELD + Vector3(0.0, -0.2, 0.0)
	_toy.scale = Vector3.ONE * 0.05
	_toy.rotation.y = -1.6
	_stage.world.add_child(_toy)
	var top := _capsule.get_node("Top") as Node3D
	var bottom := _capsule.get_node("Bottom") as Node3D
	_glow.albedo_color = Color(GachaSets.rarity(_got["item"])["color"], 0.0)
	_rays.visible = true
	_dimmer.albedo_color.a = 0.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(top, "position", Vector3(-0.9, 2.6, -0.4), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(top, "rotation:z", 3.0, 0.55)
	_tween.tween_property(bottom, "position", Vector3(0.5, -3.2, 0.3), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(bottom, "rotation:z", -1.5, 0.55)
	_tween.tween_property(_toy, "scale", Vector3.ONE * 0.52, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.06)
	_tween.tween_property(_toy, "rotation:y", 0.15, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(0.06)
	_tween.tween_property(_dimmer, "albedo_color:a", 0.9, 0.3)
	_tween.tween_property(_glow, "albedo_color:a", 0.8 if rare else 0.4, 0.4)
	_tween.chain().tween_callback(func() -> void:
		_capsule.visible = false
		step = Step.SHOWING
		_shown_at = _time * 0.8
		_play(GachaKit.SOUNDS % ("set" if _got["prize"] > 0 else "rare" if rare else "new" if fresh else "spare"), -3.0)
		_present())


func _present() -> void:
	var id: String = _got["item"]
	var tier := GachaSets.rarity(id)
	_name.text = GachaSets.item(id)["name"]
	_text.text = GachaSets.item(id)["text"]
	_rarity.text = "%s  %s" % [GachaKit.stars(id), tier["label"]]
	_rarity.add_theme_color_override("font_color", tier["color"])
	_banner.text = "NEW!" if _got["new"] else "SPARE  x%d" % (GachaCollection.count(id) - 1)
	_banner.add_theme_color_override("font_color", GachaKit.YELLOW if _got["new"] else GachaKit.CREAM)
	_card.visible = true
	_banner.visible = true
	_prize.visible = _got["prize"] > 0
	if _prize.visible:
		_prize.text = "%s  %d KIN PAID" % ["THE WHOLE COLLECTION!" if GachaCollection.is_complete() else "SET COMPLETE!", _got["prize"]]
		var owed := int(GachaCollection.state.get("owed", 0))
		if owed > 0:
			_prize.text = "SET COMPLETE!  YOUR BAG'S FULL, SO IT OWES YOU %d KIN" % owed
	_card.modulate.a = 0.0
	_banner.pivot_offset = _banner.size / 2.0
	_banner.scale = Vector2.ONE * 1.6
	var tween := create_tween().set_parallel()
	tween.tween_property(_card, "modulate:a", 1.0, 0.2)
	tween.tween_property(_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh()


func _put_away() -> void:
	step = Step.READY
	_toy.queue_free()
	_toy = null
	_card.visible = false
	_banner.visible = false
	_prize.visible = false
	_rays.visible = false
	_refresh()


func _shake_crank() -> void:
	var tween := create_tween()
	for turn: float in [0.12, -0.1, 0.06, 0.0]:
		tween.tween_property(_crank, "rotation:z", turn, 0.05)


# --- Layout --------------------------------------------------------------------------

func _build() -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.03, 0.005, 0.03, 0.72)
	_panel.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(centre)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	centre.add_child(row)
	row.add_child(_build_stage())
	row.add_child(_build_side())


func _build_stage() -> Control:
	var tone: Color = GachaSets.SETS[_set]["tone"] if _set != "" else Color(0.85, 0.35, 0.55)
	var frame := PanelContainer.new()
	var style := UiStyle.box(tone.darkened(0.78), tone.darkened(0.2), 4, 18, 0.0)
	style.shadow_color = Color(tone, 0.3)
	style.shadow_size = 22
	frame.add_theme_stylebox_override("panel", style)
	frame.clip_contents = true
	var stack := Control.new()
	stack.custom_minimum_size = VIEW
	frame.add_child(stack)
	var burst := Burst.new()
	burst.position = Vector2(VIEW) / 2.0
	burst.modulate = Color(tone, 0.16)
	stack.add_child(burst)
	_stage = GachaStage.new(VIEW)
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.look(Vector3(0.0, 1.13, 3.1), Vector3(0.0, 0.9, 0.0), 38.0)
	_stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_stage.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			next())
	stack.add_child(_stage)
	_machine = Node3D.new()
	_stage.world.add_child(_machine)
	GachaKit.big_machine(_machine, _set)
	_crank = _machine.get_node("Crank")
	_drum = _machine.get_node("Drum")
	_capsule = null
	_toy = null
	_make_rays()

	_banner = GachaKit.label("", 40, GachaKit.YELLOW, 12)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 22.0
	_banner.visible = false
	stack.add_child(_banner)
	_prize = GachaKit.label("", 17, GachaKit.YELLOW, 8)
	_prize.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prize.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_prize.offset_top = 80.0
	_prize.visible = false
	stack.add_child(_prize)

	_card = PanelContainer.new()
	var paper := UiStyle.box(Color(0.07, 0.03, 0.06, 0.93), tone.lightened(0.2), 2, 12, 14.0)
	_card.add_theme_stylebox_override("panel", paper)
	_card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_card.offset_left = 20.0
	_card.offset_right = -20.0
	_card.offset_bottom = -18.0
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.visible = false
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_card)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 4)
	_card.add_child(lines)
	var top := HBoxContainer.new()
	_name = GachaKit.label("", 23, Color(1.0, 0.97, 0.9))
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_name)
	_rarity = GachaKit.label("", 13, GachaKit.CREAM)
	top.add_child(_rarity)
	lines.add_child(top)
	_text = UiStyle.label("", 14, Color(0.9, 0.84, 0.8))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = VIEW.x - 80
	lines.add_child(_text)
	return frame


## Light coming off the toy, and the dark that drops over the machine
## behind it.
func _make_rays() -> void:
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.vertex_color_use_as_albedo = true
	_glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_dimmer = _glow.duplicate()
	_dimmer.albedo_color = Color(0.06, 0.015, 0.05, 0.0)
	_dimmer.render_priority = -1
	var batch := MeshBatch.new()
	batch.quad(_dimmer, Vector2(6.0, 6.0), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.02)))
	for i in 14:
		var a := TAU * i / 14.0
		batch.triangle(_glow, Vector3.ZERO, Vector3(cos(a), sin(a), 0.0) * 1.5, Vector3(cos(a + 0.22), sin(a + 0.22), 0.0) * 1.5, Transform3D.IDENTITY, Color(1.0, 1.0, 1.0, 0.6))
	_rays = batch.build(_stage.world, "Rays", false)
	_rays.position = HELD + Vector3(0.0, 0.0, -0.55)
	_rays.visible = false


func _build_side() -> Control:
	var tone: Color = GachaSets.SETS[_set]["tone"] if _set != "" else Color(0.85, 0.35, 0.55)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 390
	column.add_theme_constant_override("separation", 10)
	column.add_child(GachaKit.label(GachaSets.SETS[_set]["kanji"] if _set != "" else "おまけ交換", 34, Color(1.0, 0.95, 0.86), 10))
	column.add_child(GachaKit.label((GachaSets.SETS[_set]["title"] if _set != "" else "Swap machine").to_upper(), 16, tone.lightened(0.45)))
	var blurb := UiStyle.label(GachaSets.SETS[_set]["blurb"] if _set != "" else "Feed it five spares, any five, and it'll give you something you haven't got. Nobody knows what it does with them.", 14, Color(0.82, 0.76, 0.74))
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size.x = 390
	column.add_child(blurb)
	if _set != "":
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 9)
		grid.add_theme_constant_override("v_separation", 9)
		for id: String in GachaSets.items(_set):
			var slot := GachaSlot.new(id, 122.0)
			_slots[id] = slot
			grid.add_child(slot)
		column.add_child(grid)
	else:
		var list := GridContainer.new()
		list.columns = 6
		for set_id: String in GachaSets.ids():
			for id: String in GachaSets.items(set_id):
				var slot := GachaSlot.new(id, 58.0)
				_slots[id] = slot
				list.add_child(slot)
		column.add_child(list)
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 10)
	purse.add_child(KinChit.new(28.0))
	_kin = GachaKit.label("", 19, GachaKit.YELLOW)
	_kin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	purse.add_child(_kin)
	_spares = GachaKit.label("", 14, Color(0.8, 0.74, 0.74))
	purse.add_child(_spares)
	column.add_child(purse)
	_go = GachaKit.button("", tone, next)
	column.add_child(_go)
	column.add_child(GachaKit.button("WALK AWAY  [ESC]", Color(0.24, 0.2, 0.25), close))
	return column


func _refresh() -> void:
	if not is_open():
		return
	for id: String in _slots:
		# Don't give away what's in the capsule before it's open.
		var hidden: bool = id == _got.get("item", "") and step in [Step.TURNING, Step.HOLDING, Step.OPENING]
		var slot := _slots[id] as GachaSlot
		slot.show_count(GachaCollection.count(id) - (1 if hidden else 0), id == _got.get("item", "") and step == Step.SHOWING)
	_kin.text = "%d KIN" % _player.inventory.count(GachaCollection.KIN)
	_spares.text = "%d SPARES" % GachaCollection.spares()
	var able := _price_met()
	match step:
		Step.READY:
			if _set == "":
				_go.text = "FEED IT %d SPARES  [E]" % GachaCollection.SWAP if able else "NOTHING LEFT TO FIND" if GachaCollection.is_complete() else "IT WANTS %d SPARES" % GachaCollection.SWAP
			else:
				_go.text = "TURN THE CRANK  1 KIN  [E]" if able else "NO KIN, NO CAPSULE"
		Step.TURNING, Step.OPENING:
			_go.text = "..."
		Step.HOLDING:
			_go.text = "CRACK IT OPEN  [E]"
		Step.SHOWING:
			_go.text = "KEEP IT  [E]"
	_go.disabled = step in [Step.TURNING, Step.OPENING] or (step == Step.READY and not able)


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


## Rays of light, coming out of the middle.
class Burst:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 14:
			var a := TAU * i / 14.0
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a) * 560.0, Vector2.from_angle(a + TAU / 28.0) * 560.0]), PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.12), Color(1, 1, 1, 0.12)]))

class_name PrizeCounter
extends ParlourScreen
## Tengoku's prize counter: Kin for trays of balls, and balls for whatever's in
## the case (Tengoku.PRIZES). The two Heaven plaques at the end are what
## everybody's really playing for, and nobody will say so.

const GROUP := "prize_counter"
const CARD := Vector2(196.0, 158.0)
const TONE := Color(1.0, 0.45, 0.25)

var _balls: Label
var _kin: Label
var _message: Label
var _buy: Button
var _cards: Array[Button] = []


static func open_for(player: Node) -> void:
	var screen := fetch(player.get_tree(), GROUP, func() -> ParlourScreen: return PrizeCounter.new()) as PrizeCounter
	if screen.is_open():
		return
	screen.open(player, TONE)
	screen.inventory().changed.connect(screen._refresh)
	screen._refresh()
	screen.play("stop", -6.0)


func _on_closing() -> void:
	if inventory() and inventory().changed.is_connected(_refresh):
		inventory().changed.disconnect(_refresh)
	_cards.clear()


func _process(_delta: float) -> void:
	if is_open() and player_gone():
		close()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not is_open() or key == null:
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or key.echo or just_opened():
		return
	if key.is_action_pressed("release_mouse") or key.physical_keycode == KEY_E:
		close()
	elif key.physical_keycode == KEY_B:
		buy()
	elif key.physical_keycode >= KEY_1 and key.physical_keycode < KEY_1 + Tengoku.PRIZES.size():
		claim(key.physical_keycode - KEY_1)


func buy() -> void:
	if Tengoku.buy_tray(inventory()):
		play("coins", -3.0)
		_message.text = "A tray of a hundred, warm from the last pair of hands."
	else:
		play_file(DENIED_SOUND, -10.0)
		_message.text = "You haven't got %d Kin." % Tengoku.TRAY_KIN
	_refresh()


func claim(index: int) -> void:
	var id: String = Tengoku.PRIZES[index][0]
	match Tengoku.claim(index, inventory()):
		"short":
			play_file(DENIED_SOUND, -10.0)
			_message.text = "You're %d balls short of that." % (int(Tengoku.PRIZES[index][1]) - Tengoku.balls())
		"full":
			play_file(DENIED_SOUND, -10.0)
			_message.text = "There's no room in your pack."
		_:
			play("pour", -4.0)
			play("pocket", -6.0, 1)
			_message.text = "\"A keepsake. It has no cash value. We are not permitted to know of anywhere that would tell you otherwise.\"" if id in Tengoku.PLAQUES else "%s, wrapped in yesterday's odds sheet." % Items.display_name(id)
	_refresh()


func _build() -> void:
	var box := PanelContainer.new()
	box.position = Vector2(150.0, 36.0)
	box.size = Vector2(980.0, 648.0)
	box.add_theme_stylebox_override("panel", panel(TengokuKit.GOLD.darkened(0.2), 22.0))
	_stage.add_child(box)
	box.add_child(UiStyle.grunge_overlay())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	box.add_child(column)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 14)
	heading.add_child(kanji("景品交換", 38, TengokuKit.GOLD))
	var english := MenuStyle.label("PRIZE COUNTER", 16, PAPER, 700, 4)
	english.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	english.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	english.size_flags_vertical = Control.SIZE_FILL
	heading.add_child(english)
	_kin = MenuStyle.label("", 18, TengokuKit.GOLD, 700)
	heading.add_child(KinChit.new(26.0))
	heading.add_child(_kin)
	column.add_child(heading)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in Tengoku.PRIZES.size():
		grid.add_child(_card(i))
	row.add_child(grid)

	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 12)
	row.add_child(side)
	var balls := counter("BALLS", TengokuKit.GOLD, 46)
	_balls = balls[1]
	(balls[0] as Control).size_flags_horizontal = Control.SIZE_FILL
	side.add_child(balls[0])
	_buy = button("%d BALLS FOR %d KIN  [B]" % [Tengoku.TRAY_BALLS, Tengoku.TRAY_KIN], TengokuKit.GOLD, buy)
	side.add_child(_buy)
	_message = MenuStyle.label("\"Prizes only. No Kin crosses this counter in your direction.\"", 14, PAPER, 500)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	side.add_child(_message)
	side.add_child(button("STEP AWAY  [ESC]", Color(0.7, 0.6, 0.55), close))


func _card(index: int) -> Button:
	var id: String = Tengoku.PRIZES[index][0]
	var card := button("", TengokuKit.GOLD if id in Tengoku.PLAQUES else TONE, claim.bind(index))
	card.custom_minimum_size = CARD
	card.tooltip_text = Items.DEFS[id].get("description", "")
	var icon := TextureRect.new()
	icon.texture = ItemIcons.icons.get(id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.position = Vector2(CARD.x / 2.0 - 48.0, 8.0)
	icon.size = Vector2(96.0, 92.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(icon)
	for line: Array in [[Items.display_name(id), 12, PAPER, 102.0], ["%d balls" % int(Tengoku.PRIZES[index][1]), 15, TengokuKit.GOLD, 122.0]]:
		var label := MenuStyle.label(line[0], line[1], line[2], 700)
		label.position = Vector2(0.0, line[3])
		label.size = Vector2(CARD.x, 22.0)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(label)
	_cards.append(card)
	return card


func _refresh() -> void:
	if not is_open():
		return
	_balls.text = str(Tengoku.balls())
	_kin.text = str(inventory().count(Tengoku.KIN))
	_buy.disabled = inventory().count(Tengoku.KIN) < Tengoku.TRAY_KIN
	for i in _cards.size():
		_cards[i].modulate = Color.WHITE if Tengoku.balls() >= int(Tengoku.PRIZES[i][1]) else Color(0.55, 0.5, 0.5)

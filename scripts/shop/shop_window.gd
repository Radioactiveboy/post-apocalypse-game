class_name ShopWindow
extends CanvasLayer
## Trading with someone for Imperial Kin (see Traders): their wares on the
## left with a brass price tag under each, your backpack on the right, and a
## ticket in between for whatever you've picked out, with how many, the
## total, and a Buy or Sell button. Your Kin sits in the corner and counts
## up or down as you deal; the trader has a word after each deal.
##
## Mouse: click a stack to put it on the ticket, right-click (or double
## click) to buy or sell one straight away, Shift+right-click for five.
## Keys: Enter or Space deals, A/D or -/+ change how many, Esc or E leaves.
## The player can't move while it's open.

const GROUP := "shop_window"
const MOVE_SOUND := "res://assets/audio/ui/dialogue_move.ogg"
const OPEN_SOUND := "res://assets/audio/ui/dialogue_open.ogg"
const CLOSE_SOUND := "res://assets/audio/ui/dialogue_close.ogg"
const CLINK_SOUND := "res://assets/audio/ui/kin_clink.ogg"
const DENIED_SOUND := "res://assets/audio/ui/card_denied.ogg"
const OPEN_GRACE_MS := 200
const WARES_COLUMNS := 4
const WARES_ROWS := 3
const BACKPACK_COLUMNS := 6
const KIN_COLOR := Color(0.9, 0.7, 0.32)
const BAD := Color(0.95, 0.45, 0.35)

var _trader := ""
var _player: Node
var _npc: Npc
var _opened_at := 0
var _had_mouse_captured := false
## What's on the ticket: "wares" or "backpack", and the item.
var _side := ""
var _item := ""
var _amount := 1

var _window: Control
var _ware_slots: Array[ItemSlot] = []
var _ware_tags: Array[Label] = []
var _pack_slots: Array[ItemSlot] = []
var _weight_bar: ProgressBar
var _weight_label: Label
var _kin_label: Label
var _kin_plate: PanelContainer
var _quote: Label
var _note: Label
var _ticket_icon: TextureRect
var _ticket_name: Label
var _ticket_text: Label
var _ticket_price: Label
var _ticket_total: Label
var _amount_label: Label
var _amount_row: Control
var _deal: Button
var _sound: AudioStreamPlayer
var _shown_kin := -1


## Opens the window onto a trader (a Traders id). `npc` is who's serving,
## if anyone: they're held in conversation while it's open. A shop that's
## shut for curfew (ShopHours) doesn't open; its keeper says so instead.
static func open_for(trader: String, player: Node, npc: Npc = null) -> void:
	if not ShopHours.is_trading(player.get_tree(), trader):
		if player.has_signal("message"):
			var keeper: String = Traders.DEFS.get(trader, {}).get("keeper", "")
			var line := Traders.line(trader, "closed")
			player.emit_signal("message", "%s: \"%s\"" % [keeper, line] if keeper != "" else line)
		return
	if Traders.is_barred(trader, player.get("relations") as Relations):
		player.emit_signal("message", "%s: \"%s\"" % [Traders.DEFS[trader]["keeper"], Traders.line(trader, "barred")])
		return
	var window := player.get_tree().get_first_node_in_group(GROUP) as ShopWindow
	if window == null:
		window = ShopWindow.new()
		window.name = "ShopWindow"
		player.get_tree().current_scene.add_child(window)
	window.start(trader, player, npc)


func _ready() -> void:
	add_to_group(GROUP)
	layer = 6
	visible = false
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.max_polyphony = 3
	add_child(_sound)


func is_open() -> bool:
	return _trader != ""


func start(trader: String, player: Node, npc: Npc = null) -> void:
	if is_open() or not Traders.DEFS.has(trader):
		return
	_trader = trader
	_player = player
	_npc = npc
	_opened_at = Time.get_ticks_msec()
	_side = ""
	_item = ""
	player.set("input_locked", true)
	player.prompt_changed.emit("")
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(npc):
		npc.in_conversation = true
		npc.stop()
		npc.face(player.global_position)
	visible = true
	_play(OPEN_SOUND, -8.0)
	_build()
	_player.inventory.changed.connect(_refresh)
	_shown_kin = -1
	_refresh()
	_say(Traders.line(trader, "greeting"))


func close() -> void:
	if not is_open():
		return
	_play(CLOSE_SOUND, -8.0)
	if is_instance_valid(_player) and _player.inventory.changed.is_connected(_refresh):
		_player.inventory.changed.disconnect(_refresh)
	if _window:
		_window.queue_free()
		_window = null
	for child in get_children():
		if child != _sound:
			child.queue_free()
	_ware_slots.clear()
	_ware_tags.clear()
	_pack_slots.clear()
	visible = false
	_trader = ""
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


# --- Layout --------------------------------------------------------------------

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
	column.add_theme_constant_override("separation", 12)
	frame.add_child(column)

	# Who you're dealing with, and your Kin.
	var header := HBoxContainer.new()
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var def: Dictionary = Traders.DEFS[_trader]
	names.add_child(MenuStyle.label(("Trading  ·  " + String(def.get("kicker", ""))).to_upper(), 10, MenuStyle.AMBER_DIM, 700, 4))
	names.add_child(MenuStyle.label(String(def["title"]).to_upper(), 22, UiStyle.TEXT, 800, 2))
	if def.has("faction"):
		var tier := _relations().tier(def["faction"])
		names.add_child(MenuStyle.label(("Your standing: %s  ·  Shifts worked: %d" % [tier["name"], DagboreLabour.shifts_worked()]).to_upper(), 11, tier["color"], 700, 2))
	header.add_child(names)
	header.add_child(_build_kin_plate())
	column.add_child(header)

	_quote = UiStyle.label("", 15, UiStyle.TEXT)
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.custom_minimum_size = Vector2(900, 22)
	_quote.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_quote.add_theme_constant_override("shadow_offset_y", 1)
	column.add_child(_quote)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)
	row.add_child(_build_wares())
	row.add_child(_build_ticket())
	row.add_child(_build_backpack())

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	_note = UiStyle.label("Click to look  ·  right-click to buy or sell one, Shift for five  ·  Enter deals", 12, UiStyle.TEXT_DIM)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_note)
	var done := Button.new()
	done.text = "LEAVE  [ESC]"
	UiStyle.style_button(done)
	done.pressed.connect(close)
	footer.add_child(done)
	column.add_child(footer)

	frame.modulate.a = 0.0
	frame.create_tween().tween_property(frame, "modulate:a", 1.0, 0.15)


## Your balance: a brass chit and the count, like the HUD's.
func _build_kin_plate() -> Control:
	_kin_plate = PanelContainer.new()
	var style := UiStyle.box(Color(0.05, 0.045, 0.04, 0.9), Color(0.45, 0.34, 0.16), 1, 2)
	style.border_width_left = 3
	style.content_margin_left = 12
	style.content_margin_right = 14
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	_kin_plate.add_theme_stylebox_override("panel", style)
	_kin_plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_kin_plate.add_child(row)
	row.add_child(KinChit.new(28.0))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", -2)
	stack.add_child(MenuStyle.label("YOUR KIN", 9, MenuStyle.AMBER_DIM, 700, 3))
	_kin_label = MenuStyle.label("0", 22, KIN_COLOR, 800, 1)
	stack.add_child(_kin_label)
	row.add_child(stack)
	return _kin_plate


func _build_wares() -> Control:
	var grid := _grid(WARES_COLUMNS)
	grid.add_theme_constant_override("v_separation", 4)
	var count := maxi(WARES_COLUMNS * WARES_ROWS, ceili(Traders.listing(_trader).size() / float(WARES_COLUMNS)) * WARES_COLUMNS)
	for i in count:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		var slot := _slot("wares", i, 64.0)
		_ware_slots.append(slot)
		cell.add_child(slot)
		var tag := MenuStyle.label("", 11, KIN_COLOR, 700, 1)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.custom_minimum_size.y = 16
		_ware_tags.append(tag)
		cell.add_child(tag)
		grid.add_child(cell)
	var panel := MenuArt.framed(grid, "For sale")
	panel.custom_minimum_size.x = 340
	return panel


func _build_ticket() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.custom_minimum_size.x = 230
	var art := PanelContainer.new()
	art.add_theme_stylebox_override("panel", UiStyle.box(Color(0, 0, 0, 0.45), UiStyle.EDGE_DIM, 1, 3))
	art.custom_minimum_size = Vector2(230, 120)
	_ticket_icon = TextureRect.new()
	_ticket_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ticket_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ticket_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.add_child(_ticket_icon)
	column.add_child(art)
	_ticket_name = MenuStyle.label("", 15, UiStyle.TEXT, 700, 1)
	_ticket_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_ticket_name)
	_ticket_text = UiStyle.label("", 12, UiStyle.TEXT_DIM)
	_ticket_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticket_text.custom_minimum_size = Vector2(230, 50)
	_ticket_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_ticket_text)
	_ticket_price = UiStyle.label("", 13, UiStyle.TEXT)
	column.add_child(_ticket_price)

	var amount := HBoxContainer.new()
	amount.add_theme_constant_override("separation", 6)
	amount.alignment = BoxContainer.ALIGNMENT_CENTER
	amount.add_child(_small_button("-", _change_amount.bind(-1)))
	_amount_label = MenuStyle.label("1", 16, UiStyle.TEXT, 700, 1)
	_amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_amount_label.custom_minimum_size.x = 44
	amount.add_child(_amount_label)
	amount.add_child(_small_button("+", _change_amount.bind(1)))
	amount.add_child(_small_button("MAX", _max_amount))
	_amount_row = amount
	column.add_child(amount)
	_ticket_total = MenuStyle.label("", 13, KIN_COLOR, 700, 1)
	_ticket_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_ticket_total)
	_deal = Button.new()
	_deal.text = "BUY"
	UiStyle.style_button(_deal)
	_deal.add_theme_font_size_override("font_size", 15)
	_deal.custom_minimum_size.y = 34
	_deal.add_theme_color_override("font_disabled_color", Color(UiStyle.TEXT_DIM, 0.5))
	_deal.pressed.connect(_deal_ticket)
	column.add_child(_deal)
	return MenuArt.framed(column, "Ticket")


func _build_backpack() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	var grid := _grid(BACKPACK_COLUMNS)
	for i in Inventory.SLOT_COUNT:
		var slot := _slot("backpack", i, 50.0)
		_pack_slots.append(slot)
		grid.add_child(slot)
	column.add_child(grid)
	var weight := HBoxContainer.new()
	weight.add_theme_constant_override("separation", 8)
	weight.add_child(UiStyle.title("Weight", 11, UiStyle.TEXT_DIM))
	_weight_bar = ProgressBar.new()
	_weight_bar.max_value = Inventory.MAX_WEIGHT
	_weight_bar.show_percentage = false
	_weight_bar.custom_minimum_size = Vector2(90, 10)
	_weight_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weight_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_weight_bar.add_theme_stylebox_override("background", UiStyle.box(Color(0, 0, 0, 0.55), UiStyle.EDGE_DIM, 1, 2))
	_weight_bar.add_theme_stylebox_override("fill", UiStyle.box(Color(0.45, 0.65, 0.35), Color(0, 0, 0, 0), 1, 2))
	weight.add_child(_weight_bar)
	_weight_label = UiStyle.label("", 13)
	weight.add_child(_weight_label)
	column.add_child(weight)
	return MenuArt.framed(column, "Your backpack")


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	return grid


func _slot(kind: String, key: int, size: float) -> ItemSlot:
	var slot := ItemSlot.new(kind, key)
	slot.custom_minimum_size = Vector2(size, size)
	slot.click_to_act = true
	slot.clicked.connect(_on_slot_clicked)
	return slot


func _small_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	UiStyle.style_button(button)
	button.add_theme_font_size_override("font_size", 13)
	button.custom_minimum_size = Vector2(30, 26)
	button.pressed.connect(action)
	return button


# --- State -----------------------------------------------------------------------

func _refresh() -> void:
	if _window == null:
		return
	var listing := _listing()
	if listing.size() > _ware_slots.size():
		# More on offer than fits (the player sold a lot): rebuild bigger.
		var keep := [_side, _item]
		for child in get_children():
			if child != _sound:
				child.queue_free()
		_ware_slots.clear()
		_ware_tags.clear()
		_pack_slots.clear()
		_build()
		_side = keep[0]
		_item = keep[1]
	for i in _ware_slots.size():
		var entry: Array = listing[i] if i < listing.size() else []
		var id: String = entry[0] if not entry.is_empty() else ""
		var count: int = entry[1] if not entry.is_empty() else 0
		_ware_slots[i].set_item(id, maxi(count, 0))
		_ware_slots[i].selected = _side == "wares" and id != "" and id == _item
		_ware_slots[i].modulate = Color.WHITE
		var tag := _ware_tags[i]
		if id == "":
			tag.text = ""
		elif not Traders.unmet(_trader, id, _relations()).is_empty():
			_ware_slots[i].modulate = Color(0.55, 0.52, 0.5, 0.6)
			tag.text = "LOCKED"
			tag.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
		else:
			var price := Traders.buy_price(_trader, id, _relations())
			tag.text = "%d KIN" % price
			tag.add_theme_color_override("font_color", KIN_COLOR if _kin() >= price else Color(BAD, 0.8))
	var inventory: Inventory = _player.inventory
	for slot in _pack_slots:
		var stack := inventory.get_slot(slot.key)
		var id: String = stack.get("id", "")
		slot.set_item(id, stack.get("count", 0))
		slot.selected = _side == "backpack" and id != "" and id == _item
		# What this trader won't take is dimmed.
		slot.modulate = Color(1, 1, 1, 1) if id == "" or Traders.buys(_trader, id) else Color(0.55, 0.52, 0.5, 0.6)
	var weight := inventory.total_weight()
	_weight_bar.max_value = inventory.max_weight()
	_weight_bar.value = weight
	_weight_label.text = "%.1f / %.0f kg" % [weight, inventory.max_weight()]
	var ratio := weight / inventory.max_weight()
	(_weight_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Color(0.85, 0.3, 0.25) if ratio > 0.9 else (Color(0.85, 0.7, 0.3) if ratio > 0.7 else Color(0.45, 0.65, 0.35))
	_update_kin()
	_update_ticket()


func _relations() -> Relations:
	return _player.get("relations") as Relations if is_instance_valid(_player) else null


## The stock, with what they won't sell you yet at the end.
func _listing() -> Array:
	var open: Array = []
	var shut: Array = []
	for entry: Array in Traders.listing(_trader):
		(open if Traders.unmet(_trader, entry[0], _relations()).is_empty() else shut).append(entry)
	return open + shut


func _kin() -> int:
	return _player.inventory.count(Traders.KIN) if is_instance_valid(_player) else 0


func _update_kin() -> void:
	var balance := _kin()
	if _shown_kin >= 0 and balance != _shown_kin:
		var gained := balance > _shown_kin
		var from := _shown_kin
		# Bound to the label, so closing mid-count ends it.
		var tween := _kin_label.create_tween().set_parallel()
		tween.tween_method(func(value: float) -> void: _kin_label.text = str(roundi(value)), float(from), float(balance), 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_kin_plate.modulate = Color(1.6, 1.35, 0.8) if gained else Color(1.3, 0.6, 0.55)
		tween.tween_property(_kin_plate, "modulate", Color.WHITE, 0.8)
	else:
		_kin_label.text = str(balance)
	_shown_kin = balance


## How many of the ticket's item there are to deal in at most.
func _available() -> int:
	if _item == "":
		return 0
	if _side == "wares":
		var have := int(Traders.stock(_trader).get(_item, 0))
		return 99 if have < 0 else have
	return _player.inventory.count(_item)


func _update_ticket() -> void:
	if _item == "" or _available() == 0:
		_side = ""
		_item = ""
	var has := _item != ""
	_ticket_icon.texture = ItemIcons.icons.get(_item) if has else null
	_amount_row.visible = has
	_ticket_total.visible = has
	_deal.visible = has
	if not has:
		_ticket_name.text = "Nothing picked out"
		_ticket_text.text = "Click something on the counter to buy it, or something in your backpack to sell it."
		_ticket_price.text = ""
		return
	_amount = clampi(_amount, 1, maxi(_available(), 1))
	_ticket_name.text = Items.display_name(_item)
	var def: Dictionary = Items.DEFS.get(_item, {})
	var lines: PackedStringArray = []
	if def.has("description"):
		lines.append(def["description"])
	for key: String in ["eat", "drink", "heal"]:
		if def.has(key):
			lines.append({"eat": "Food +%d", "drink": "Water +%d", "heal": "Health +%d"}[key] % int(def[key]))
	if Armour.describe(_item) != "":
		lines.append("Protects: %s" % Armour.describe(_item))
	if def.has("carry"):
		lines.append("Carry %d kg more" % roundi(float(def["carry"])))
	_ticket_text.text = "\n".join(lines)
	_amount_label.text = str(_amount)
	if _side == "wares":
		var price := Traders.buy_price(_trader, _item, _relations())
		var have := int(Traders.stock(_trader).get(_item, 0))
		var each := "each" if Items.box(_item) == 1 else "for a box of %d" % Items.box(_item)
		_ticket_price.text = "%d Kin %s  ·  %s" % [price, each, "plenty left" if have < 0 else "%d on the shelf" % have]
		_ticket_total.text = "TOTAL  %d KIN" % (price * _amount)
		_ticket_total.add_theme_color_override("font_color", KIN_COLOR if _kin() >= price * _amount else BAD)
		_deal.text = "BUY  %d  [ENTER]" % _amount
		_deal.disabled = _kin() < price * _amount
		var unmet := Traders.unmet(_trader, _item, _relations())
		if not unmet.is_empty():
			_ticket_text.text += "\n\nThey want to see first:\n" + "\n".join(unmet)
			_ticket_total.text = "NOT FOR YOU YET"
			_ticket_total.add_theme_color_override("font_color", BAD)
			_deal.text = "LOCKED"
			_deal.disabled = true
			_amount_row.visible = false
	else:
		var price := Traders.sell_price(_trader, _item)
		if price <= 0:
			_ticket_price.text = "%s won't take it." % Traders.DEFS[_trader].get("keeper", "They")
			_ticket_total.text = ""
			_deal.text = "SELL"
			_deal.disabled = true
			return
		_ticket_price.text = "Offered %d Kin each  ·  you have %d" % [price, _available()]
		_ticket_total.text = "YOU GET  %d KIN" % (price * _amount)
		_ticket_total.add_theme_color_override("font_color", KIN_COLOR)
		_deal.text = "SELL  %d  [ENTER]" % _amount
		_deal.disabled = false


func _pick(side: String, id: String) -> void:
	if id == "":
		return
	if side != _side or id != _item:
		_amount = 1
	_side = side
	_item = id
	_play(MOVE_SOUND, -12.0)
	_refresh()


func _change_amount(step: int) -> void:
	if _item == "":
		return
	_amount = clampi(_amount + step, 1, maxi(_available(), 1))
	_play(MOVE_SOUND, -14.0)
	_update_ticket()


## As many as you have, or as many as you can afford.
func _max_amount() -> void:
	if _item == "":
		return
	var most := _available()
	if _side == "wares":
		most = mini(most, _kin() / maxi(Traders.buy_price(_trader, _item, _relations()), 1))
		most = mini(most, _player.inventory.how_many_fit(_item, most * Items.box(_item)) / Items.box(_item))
	_amount = maxi(most, 1)
	_play(MOVE_SOUND, -14.0)
	_update_ticket()


# --- Dealing -----------------------------------------------------------------------

func _deal_ticket() -> void:
	if _item == "":
		return
	if _side == "wares":
		_buy(_item, _amount)
	else:
		_sell(_item, _amount)


func _buy(id: String, amount: int) -> void:
	var why: Array = []
	var got := Traders.buy(_trader, id, amount, _player.inventory, why, _relations())
	if got > 0:
		_play(CLINK_SOUND, -4.0)
		_say(Traders.line(_trader, "bought"))
		_player.message.emit("Bought %s for %d Kin" % [_count_name(id, got * Items.box(id)), Traders.buy_price(_trader, id, _relations()) * got])
		_amount = 1
	if got < amount:
		if "locked" in why:
			_flash("Not yet: " + ", ".join(Traders.unmet(_trader, id, _relations())))
			_say(Traders.line(_trader, "locked"))
		elif "broke" in why:
			_flash("You can't afford that.")
			if got == 0:
				_say(Traders.line(_trader, "broke"))
		elif "full" in why:
			_flash("No room in your backpack.")
		elif "sold_out" in why and got == 0:
			_flash("Sold out.")
		if got == 0:
			_play(DENIED_SOUND, -10.0)
	_refresh()


func _sell(id: String, amount: int) -> void:
	var why: Array = []
	var price := Traders.sell_price(_trader, id)
	var went := Traders.sell(_trader, id, amount, _player.inventory, why)
	if went > 0:
		_play(CLINK_SOUND, -4.0)
		_say(Traders.line(_trader, "sold"))
		_player.message.emit("Sold %s for %d Kin" % [_count_name(id, went), price * went])
		_amount = 1
	elif "refused" in why:
		_say(Traders.line(_trader, "refuse"))
		_play(DENIED_SOUND, -10.0)
	elif "full" in why:
		_flash("No room in your backpack for the Kin.")
		_play(DENIED_SOUND, -10.0)
	_refresh()


func _count_name(id: String, count: int) -> String:
	var name := Items.display_name(id).to_lower()
	return name if count == 1 else "%d x %s" % [count, name]


func _say(text: String) -> void:
	if _quote == null or text == "":
		return
	var who: String = Traders.DEFS[_trader].get("keeper", "")
	_quote.text = "\u201c%s\u201d   \u2014 %s" % [text, who]
	_quote.visible_ratio = 0.0
	_quote.create_tween().tween_property(_quote, "visible_ratio", 1.0, 0.025 * text.length())
	if is_instance_valid(_npc):
		_npc.mutter(clampi(text.length() / 6, 3, 10))


func _flash(text: String) -> void:
	_note.text = text
	_note.add_theme_color_override("font_color", BAD)
	_note.modulate = Color(1.4, 1.2, 1.2)
	_note.create_tween().tween_property(_note, "modulate", Color.WHITE, 0.6)


func _on_slot_clicked(slot: ItemSlot, button: MouseButton, shift: bool) -> void:
	if slot.item_id == "":
		return
	var side := "wares" if slot.kind == "wares" else "backpack"
	if button == MOUSE_BUTTON_RIGHT:
		_side = side
		_item = slot.item_id
		if side == "wares":
			_buy(slot.item_id, 5 if shift else 1)
		else:
			_sell(slot.item_id, 5 if shift else 1)
	else:
		_pick(side, slot.item_id)


# --- Input -----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_open():
		return
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if not key.pressed or key.echo or Time.get_ticks_msec() - _opened_at < OPEN_GRACE_MS:
		return
	if event.is_action_pressed("release_mouse") or event.is_action_pressed("interact"):
		close()
		return
	match key.physical_keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not _deal.disabled:
				_deal_ticket()
		KEY_A, KEY_LEFT, KEY_MINUS, KEY_KP_SUBTRACT:
			_change_amount(-1)
		KEY_D, KEY_RIGHT, KEY_EQUAL, KEY_KP_ADD:
			_change_amount(1)


func _play(path: String, volume_db: float) -> void:
	if not ResourceLoader.exists(path):
		return
	_sound.stream = load(path)
	_sound.volume_db = volume_db
	_sound.play()

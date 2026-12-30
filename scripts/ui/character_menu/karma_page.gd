class_name KarmaPage
extends MarginContainer
## The Karma view on the Reputation page: the scales (KarmaScales) weighing
## the survivor's good deeds against their sins, with a readout of where the
## beam has settled and a ledger of recent deeds. Call bind() with the
## player's Karma.

const LEDGER_SHOWN := 8

var _karma: Karma
var _scales: KarmaScales
var _tier_name: Label
var _tier_text: Label
var _fortune: Label
var _balance: Label
var _bar: KarmaBar
var _ledger: VBoxContainer


func _init() -> void:
	name = "Karma"
	for side: String in ["left", "right", "bottom"]:
		add_theme_constant_override("margin_" + side, 24)
	add_theme_constant_override("margin_top", 8)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	add_child(row)

	var stage := PanelContainer.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var glass := UiStyle.box(Color(0.01, 0.025, 0.03, 0.82), Color(KarmaScales.GOOD, 0.28), 1, 4)
	glass.shadow_color = Color(KarmaScales.GOOD, 0.08)
	glass.shadow_size = 24
	stage.add_theme_stylebox_override("panel", glass)
	_scales = KarmaScales.new()
	stage.add_child(_scales)
	row.add_child(stage)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = 340
	row.add_child(scroll)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 8)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(side)

	side.add_child(MenuArt.heading_label("The weight of your deeds", 12))
	_tier_name = MenuStyle.label("", 30, UiStyle.TEXT, 900, 4)
	_tier_name.add_theme_constant_override("shadow_outline_size", 10)
	side.add_child(_tier_name)
	_bar = KarmaBar.new()
	side.add_child(_bar)
	_balance = MenuStyle.label("", 12, UiStyle.TEXT_DIM, 600, 2)
	side.add_child(_balance)
	_tier_text = _paragraph("", 15, UiStyle.TEXT)
	side.add_child(_tier_text)
	var note := _paragraph("Every choice you make out here lands on one side or the other. People in the block will come to judge you by where the beam settles.", 13, UiStyle.TEXT_DIM)
	side.add_child(note)
	_fortune = _paragraph("", 13, UiStyle.TEXT_DIM)
	side.add_child(_fortune)
	visibility_changed.connect(_show_fortune)

	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	side.add_child(gap)
	side.add_child(MenuArt.heading_label("Recent deeds", 12))
	_ledger = VBoxContainer.new()
	_ledger.add_theme_constant_override("separation", 4)
	side.add_child(_ledger)
	if OS.is_debug_build():
		side.add_child(_debug_row())
	_refresh()


func bind(karma: Karma) -> void:
	_karma = karma
	karma.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	var bad := _karma.bad if _karma else 0
	var good := _karma.good if _karma else 0
	var tilt := _karma.tilt() if _karma else 0.0
	var tier := Karma.tier_for(tilt)
	var color: Color = tier["color"]
	_scales.show_karma(bad, good, tilt)
	_bar.set_tilt(tilt)
	_tier_name.text = String(tier["name"]).to_upper()
	_tier_name.add_theme_color_override("font_color", color)
	_tier_name.add_theme_color_override("font_shadow_color", Color(color, 0.35))
	_tier_text.text = tier["text"]
	_show_fortune()
	var balance := good - bad
	_balance.text = "BALANCE  %s%d   ·   %d GOOD  /  %d SIN" % ["+" if balance > 0 else "", balance, good, bad]

	for child in _ledger.get_children():
		child.queue_free()
	var deeds: Array[Dictionary] = []
	if _karma:
		deeds = _karma.deeds
	if deeds.is_empty():
		_ledger.add_child(_paragraph("Nothing weighed yet. The scales hang level, waiting.", 13, UiStyle.TEXT_DIM))
		return
	for i in mini(deeds.size(), LEDGER_SHOWN):
		_ledger.add_child(_deed_row(deeds[deeds.size() - 1 - i]))


## The paper fortune you're carrying (Luck), which karma had a hand in.
func _show_fortune() -> void:
	_fortune.text = "No fortune drawn today. There's a machine in the Hall of Names that prints them, a Kin each. The scales lean on which one comes out."
	_fortune.add_theme_color_override("font_color", Luck.color() if Luck.has_fortune() else UiStyle.TEXT_DIM)
	if Luck.has_fortune():
		_fortune.text = "Fortune: %s, %d hours left. %s" % [Luck.title(), Luck.hours_left(), Luck.effect()]


func _deed_row(deed: Dictionary) -> Control:
	var weight: int = deed["weight"]
	var color := KarmaScales.GOOD if weight > 0 else KarmaScales.BAD
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var amount := MenuStyle.label("%s%d" % ["+" if weight > 0 else "\u2212", absi(weight)], 13, color, 800, 1)
	amount.custom_minimum_size.x = 44
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(amount)
	var text := _paragraph(deed["text"], 13, UiStyle.TEXT)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	return row


func _paragraph(value: String, font_size: int, color: Color) -> Label:
	var label := UiStyle.label(value, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 4)
	return label


## Debug builds only: buttons to load the pans by hand and watch them move.
func _debug_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var tag := MenuStyle.label("TEST", 10, UiStyle.TEXT_DIM, 700, 2)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(tag)
	for entry: Array in [["+ GOOD DEED", "Helped someone (test)", 6], ["+ SIN", "Hurt someone (test)", -6]]:
		var button := Button.new()
		button.text = entry[0]
		UiStyle.style_button(button)
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(func() -> void:
			if _karma:
				_karma.record(entry[1], entry[2]))
		row.add_child(button)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_child(row)
	return margin


## A thin digital bar from SIN to VIRTUE with a marker that glides to the tilt.
class KarmaBar:
	extends Control

	var _target := 0.0
	var _shown := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(0, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_tilt(tilt: float) -> void:
		_target = tilt

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or is_equal_approx(_shown, _target):
			return
		_shown = lerpf(_shown, _target, minf(1.0, delta * 4.0))
		if absf(_shown - _target) < 0.001:
			_shown = _target
		queue_redraw()

	func _draw() -> void:
		var cells := 21
		var gap := 2.0
		var width := (size.x - gap * (cells - 1)) / cells
		var lit := roundi((_shown + 1.0) * 0.5 * (cells - 1))
		var middle := floori(cells * 0.5)
		var neutral := Color(0.8, 0.78, 0.72)
		for i in cells:
			var t := float(i) / (cells - 1)
			var color := KarmaScales.BAD.lerp(neutral, t * 2.0) if t < 0.5 else neutral.lerp(KarmaScales.GOOD, (t - 0.5) * 2.0)
			var on := (i >= lit and i <= middle) or (i <= lit and i >= middle)
			var rect := Rect2(i * (width + gap), 4.0, width, size.y - 8.0)
			draw_rect(rect, Color(color, 0.85 if on else 0.14))
			if i == lit:
				draw_rect(rect.grow(3.0), Color(color, 0.9), false, 1.5)

class_name Hud
extends CanvasLayer
## On-screen survival bars, inventory, interaction prompt and death screen.
## Built in code; call bind() with the player's stats and inventory.

const BAR_COLORS := {
	"health": Color(0.8, 0.2, 0.2),
	"stamina": Color(0.85, 0.75, 0.25),
	"hunger": Color(0.75, 0.5, 0.25),
	"thirst": Color(0.3, 0.6, 0.9),
}
const BAR_LABELS := {"health": "Health", "stamina": "Stamina", "hunger": "Food", "thirst": "Water"}

var _stats: SurvivalStats
var _inventory: Inventory
var _bars := {}
var _inventory_label: Label
var _prompt_label: Label
var _message_label: Label
var _death_panel: ColorRect
var _message_time := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var bars := VBoxContainer.new()
	bars.position = Vector2(20, 20)
	bars.add_theme_constant_override("separation", 6)
	root.add_child(bars)
	for key: String in BAR_COLORS:
		bars.add_child(_make_bar(key))

	_inventory_label = _make_label(16)
	_inventory_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 20)
	_inventory_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(_inventory_label)

	_prompt_label = _make_label(20)
	_prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_KEEP_SIZE, 120)
	_prompt_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_prompt_label)

	_message_label = _make_label(18)
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_KEEP_SIZE, 40)
	_message_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_message_label)

	_death_panel = ColorRect.new()
	_death_panel.color = Color(0.15, 0.0, 0.0, 0.6)
	_death_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_panel.visible = false
	var death_label := _make_label(32)
	death_label.text = "You died.\nPress E to start again."
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	death_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_panel.add_child(death_label)
	root.add_child(_death_panel)


func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.text = ""


func bind(stats: SurvivalStats, inventory: Inventory) -> void:
	_stats = stats
	_inventory = inventory
	stats.changed.connect(_refresh_stats)
	inventory.changed.connect(_refresh_inventory)
	_refresh_stats()
	_refresh_inventory()


func set_prompt(text: String) -> void:
	_prompt_label.text = text


func show_message(text: String, seconds: float = 2.5) -> void:
	_message_label.text = text
	_message_time = seconds


func _refresh_stats() -> void:
	_bars["health"].value = _stats.health
	_bars["stamina"].value = _stats.stamina
	_bars["hunger"].value = _stats.hunger
	_bars["thirst"].value = _stats.thirst
	_bars["stamina"].modulate.a = 0.5 if _stats.exhausted else 1.0
	_death_panel.visible = _stats.dead


func _refresh_inventory() -> void:
	var lines: PackedStringArray = []
	for id: String in Items.DEFS:
		var count := _inventory.count(id)
		if count == 0:
			continue
		var key: String = Items.DEFS[id].get("key", "")
		var prefix := "[%s] " % key if key != "" else ""
		lines.append("%s%s x%d" % [prefix, Items.display_name(id), count])
	_inventory_label.text = "\n".join(lines) if not lines.is_empty() else "Inventory empty"


func _make_bar(key: String) -> Control:
	var row := HBoxContainer.new()
	var label := _make_label(14)
	label.text = BAR_LABELS[key]
	label.custom_minimum_size.x = 70
	row.add_child(label)

	var bar := ProgressBar.new()
	bar.max_value = SurvivalStats.MAX_VALUE
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(200, 14)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = BAR_COLORS[key]
	bar.add_theme_stylebox_override("background", background)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	_bars[key] = bar
	return row


func _make_label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	return label

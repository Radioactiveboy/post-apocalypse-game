class_name Hud
extends CanvasLayer
## Character card (headshot and survival icons), inventory, interaction prompt and death screen.
## Built in code; call bind() with the player's stats and inventory.

var _stats: SurvivalStats
var _inventory: Inventory
var _card: CharacterCard
var _inventory_label: Label
var _prompt_label: Label
var _message_label: Label
var _death_panel: ColorRect
var _hurt_flash: ColorRect
var _message_time := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_card = CharacterCard.new()
	_card.position = Vector2(16, 16)
	root.add_child(_card)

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

	_hurt_flash = ColorRect.new()
	_hurt_flash.color = Color(0.6, 0.02, 0.0, 0.0)
	_hurt_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hurt_flash)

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
	_card.bind(stats)
	_refresh_stats()
	_refresh_inventory()


## Shows this model's headshot, wearing this equipment, on the character card.
func set_portrait_model(model_path: String, equipment: Equipment = null) -> void:
	_card.set_model(model_path, equipment)


func set_prompt(text: String) -> void:
	_prompt_label.text = text


## A red flash over the screen when the player takes a blow; harder hits flash
## brighter.
func flash_hurt(damage: float) -> void:
	_hurt_flash.color.a = clampf(0.12 + damage * 0.015, 0.0, 0.35)
	var tween := _hurt_flash.create_tween()
	tween.tween_property(_hurt_flash, "color:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)


func show_message(text: String, seconds: float = 2.5) -> void:
	_message_label.text = text
	_message_time = seconds


func _refresh_stats() -> void:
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


func _make_label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	return label

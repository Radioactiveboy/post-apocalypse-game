class_name Hud
extends CanvasLayer
## Character card (headshot, health readout and survival gauges), the interact marker and death screen.
## Built in code; call bind() with the player's stats.

var _stats: SurvivalStats
var _card: CharacterCard
var _marker: InteractMarker
var _message_label: Label
var _death_screen: DeathScreen
var _hurt_flash: ColorRect
var _message_time := 0.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# First, so its grey dead-feed filter reads only the world and the
	# bio-monitor card stays sharp above it, showing NO SIGNAL.
	_death_screen = DeathScreen.new()
	root.add_child(_death_screen)

	_card = CharacterCard.new()
	_card.position = Vector2(16, 16)
	root.add_child(_card)

	_marker = InteractMarker.new()
	_marker.name = "InteractMarker"
	root.add_child(_marker)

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


func _process(delta: float) -> void:
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.text = ""


func bind(stats: SurvivalStats) -> void:
	_stats = stats
	_card.bind(stats)
	_death_screen.bind(stats)


## Pins the interact prompt to whatever the player can reach (InteractMarker).
func bind_player(player: Node) -> void:
	_marker.bind(player)


## Shows this model's headshot, wearing this equipment, on the character card.
func set_portrait_model(model_path: String, equipment: Equipment = null) -> void:
	_card.set_model(model_path, equipment)


func set_prompt(text: String) -> void:
	_marker.set_text(text)


## A red flash over the screen when the player takes a blow; harder hits flash
## brighter.
func flash_hurt(damage: float) -> void:
	_hurt_flash.color.a = clampf(0.12 + damage * 0.015, 0.0, 0.35)
	var tween := _hurt_flash.create_tween()
	tween.tween_property(_hurt_flash, "color:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)


func show_message(text: String, seconds: float = 2.5) -> void:
	_message_label.text = text
	# Long lines stay up long enough to read.
	_message_time = maxf(seconds, text.length() / 20.0)


func _make_label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	return label

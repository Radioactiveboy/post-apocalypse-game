class_name Hud
extends CanvasLayer
## Character card (headshot, health readout and survival gauges), the interact marker and death screen.
## Built in code; call bind() with the player's stats.

## How wide a message gets before it takes another line.
const MESSAGE_WIDE := 490.0

var _stats: SurvivalStats
var _card: CharacterCard
var _marker: InteractMarker
var _message_label: Label
var _death_screen: DeathScreen
var _hurt_flash: ColorRect
var _blood: BloodScreen
var _message_time := 0.0
## While a stim (Kronos) lasts: its timer under the card and an amber pulse
## round the screen edge.
var _stim_label: Label
var _stim_glow: ColorRect
## Medicines still working (SurvivalStats.boosts), listed under the stim's timer.
var _boost_label: RichTextLabel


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
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_KEEP_SIZE, 58)
	_message_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Between the Bio-Monitor and the quest panel, on as many lines as it takes.
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message_label.offset_left = -MESSAGE_WIDE / 2.0
	_message_label.offset_right = MESSAGE_WIDE / 2.0
	root.add_child(_message_label)

	_stim_glow = ColorRect.new()
	_stim_glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stim_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stim_glow.material = _edge_glow_material()
	_stim_glow.visible = false
	root.add_child(_stim_glow)

	_stim_label = _make_label(15)
	_stim_label.position = Vector2(24, 16 + CharacterCard.CARD_SIZE.y + 6)
	_stim_label.add_theme_color_override("font_color", Color(1.0, 0.68, 0.25))
	_stim_label.visible = false
	root.add_child(_stim_label)

	_boost_label = RichTextLabel.new()
	_boost_label.bbcode_enabled = true
	_boost_label.fit_content = true
	_boost_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_boost_label.scroll_active = false
	_boost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boost_label.add_theme_font_size_override("normal_font_size", 15)
	_boost_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_boost_label.add_theme_constant_override("outline_size", 4)
	_boost_label.visible = false
	root.add_child(_boost_label)

	_blood = BloodScreen.new()
	root.add_child(_blood)
	root.move_child(_blood, 0)

	_hurt_flash = ColorRect.new()
	_hurt_flash.color = Color(0.6, 0.02, 0.0, 0.0)
	_hurt_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hurt_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hurt_flash)


func _process(delta: float) -> void:
	var stim := _stats != null and _stats.stim_left > 0.0
	_stim_label.visible = stim
	_stim_glow.visible = stim
	if stim:
		var left := ceili(_stats.stim_left)
		_stim_label.text = "KRONOS  %d:%02d" % [left / 60, left % 60]
		# Pulses like a racing heart, fading in its last ten seconds.
		var beat := pow(absf(sin(Time.get_ticks_msec() / 1000.0 * PI * 1.6)), 6.0)
		var fade := clampf(_stats.stim_left / 10.0, 0.0, 1.0)
		(_stim_glow.material as ShaderMaterial).set_shader_parameter("strength", (0.12 + beat * 0.16) * fade)
	_show_boosts(stim)
	if _message_time > 0.0:
		_message_time -= delta
		if _message_time <= 0.0:
			_message_label.text = ""


## "NUMBREL  2:14", a line each, in the medicine's own colour.
func _show_boosts(below_stim: bool) -> void:
	_boost_label.visible = _stats != null and (not _stats.boosts.is_empty() or Luck.has_fortune())
	if not _boost_label.visible:
		return
	_boost_label.position = Vector2(24, 16 + CharacterCard.CARD_SIZE.y + (28 if below_stim else 6))
	var lines: PackedStringArray = []
	for id: String in _stats.boosts:
		var left := ceili(_stats.boosts[id]["left"])
		lines.append("[color=#%s]%s  %d:%02d[/color]" % [Items.color(id).lightened(0.15).to_html(false), String(_stats.boosts[id].get("label", Items.display_name(id))).to_upper(), left / 60, left % 60])
	if Luck.has_fortune():
		lines.append(Luck.hud_line())
	_boost_label.text = "\n".join(lines)


func bind(stats: SurvivalStats) -> void:
	_stats = stats
	_card.bind(stats)
	_blood.bind(stats)
	_death_screen.bind(stats)


## Pins the interact prompt to whatever the player can reach (InteractMarker).
func bind_player(player: Node) -> void:
	_marker.bind(player)
	_card.set_wounds_of.call_deferred(player)


## Shows this model's headshot, wearing this equipment, on the character card.
func set_portrait_model(model_path: String, equipment: Equipment = null) -> void:
	_card.set_model(model_path, equipment)


func set_prompt(text: String) -> void:
	_marker.set_text(text)


## A red flash over the screen when the player takes a blow; harder hits flash
## brighter.
func flash_hurt(damage: float) -> void:
	_blood.splash(damage)
	_hurt_flash.color.a = clampf(0.12 + damage * 0.015, 0.0, 0.35)
	var tween := _hurt_flash.create_tween()
	tween.tween_property(_hurt_flash, "color:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)


func show_message(text: String, seconds: float = 2.5) -> void:
	_message_label.text = text
	# Long lines stay up long enough to read.
	_message_time = maxf(seconds, text.length() / 20.0)


## An amber glow creeping in from the screen's edges.
static func _edge_glow_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float strength = 0.2;
void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float edge = smoothstep(0.55, 1.05, max(d.x, d.y) * 0.6 + length(d) * 0.4);
	COLOR = vec4(1.0, 0.55, 0.12, edge * strength);
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _make_label(size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	return label

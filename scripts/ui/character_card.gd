class_name CharacterCard
extends PanelContainer
## Top-left HUD card: a headshot of the player with small Health, Food and
## Water icons under it, and a thin stamina strip along the bottom of the
## portrait. Call bind() with the player's stats and set_model() with their
## model scene and equipment, so worn gear shows on the headshot.

const PORTRAIT_SIZE := 88
const HEALTH_COLOR := Color(0.85, 0.22, 0.2)
const FOOD_COLOR := Color(0.85, 0.58, 0.28)
const WATER_COLOR := Color(0.35, 0.65, 0.95)
const STAMINA_COLOR := Color(0.9, 0.8, 0.3)

var _stats: SurvivalStats
var _portrait: CharacterPortrait
var _health: StatIcon
var _food: StatIcon
var _water: StatIcon
var _stamina: ProgressBar


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.08, 0.07, 0.06, 0.55)
	panel.set_corner_radius_all(6)
	panel.set_content_margin_all(6)
	add_theme_stylebox_override("panel", panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)

	column.add_child(_build_portrait())

	var icons := HBoxContainer.new()
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.add_theme_constant_override("separation", 6)
	icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_health = StatIcon.new(StatIcon.Shape.HEART, HEALTH_COLOR, "Health")
	_food = StatIcon.new(StatIcon.Shape.FOOD, FOOD_COLOR, "Food")
	_water = StatIcon.new(StatIcon.Shape.WATER, WATER_COLOR, "Water")
	icons.add_child(_health)
	icons.add_child(_food)
	icons.add_child(_water)
	column.add_child(icons)


func bind(stats: SurvivalStats) -> void:
	_stats = stats
	stats.changed.connect(_refresh)
	_refresh()


func set_model(model_path: String, equipment: Equipment = null) -> void:
	_portrait.set_model_path(model_path)
	_portrait.set_equipment(equipment)


## Redraws the headshot. Gear changes already redraw it on their own.
func refresh_portrait() -> void:
	_portrait.refresh()


func _build_portrait() -> Control:
	var frame := Panel.new()
	frame.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop := StyleBoxFlat.new()
	backdrop.bg_color = Color(0.32, 0.28, 0.23, 0.9)
	backdrop.set_corner_radius_all(4)
	backdrop.set_border_width_all(1)
	backdrop.border_color = Color(0.0, 0.0, 0.0, 0.6)
	frame.add_theme_stylebox_override("panel", backdrop)

	_portrait = CharacterPortrait.new()
	# Rendered at twice the shown size so it stays sharp on high-DPI screens.
	_portrait.size = Vector2i(PORTRAIT_SIZE * 2, PORTRAIT_SIZE * 2)
	frame.add_child(_portrait)

	var picture := TextureRect.new()
	picture.texture = _portrait.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 1)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)

	_stamina = ProgressBar.new()
	_stamina.max_value = SurvivalStats.MAX_VALUE
	_stamina.show_percentage = false
	_stamina.custom_minimum_size.y = 3
	_stamina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = STAMINA_COLOR
	_stamina.add_theme_stylebox_override("background", track)
	_stamina.add_theme_stylebox_override("fill", fill)
	_stamina.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 1)
	_stamina.offset_top = -4
	frame.add_child(_stamina)
	return frame


func _refresh() -> void:
	_health.value = _stats.health / SurvivalStats.MAX_VALUE
	_food.value = _stats.hunger / SurvivalStats.MAX_VALUE
	_water.value = _stats.thirst / SurvivalStats.MAX_VALUE
	_stamina.value = _stats.stamina
	_stamina.modulate.a = 0.5 if _stats.exhausted else 1.0
	# Hide the strip while full, so the card stays quiet at rest.
	_stamina.visible = _stats.stamina < SurvivalStats.MAX_VALUE

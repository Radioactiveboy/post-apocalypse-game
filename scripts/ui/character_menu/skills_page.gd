class_name SkillsPage
extends PanelContainer
## The character menu's Skills page. On the left, a glowing gauge with the
## survivor's level and how far they are to the next; on the right, a card
## per skill with its ranks, what it gives now and a button to spend a skill
## point on it. Call bind() with the player's Progression and SurvivalStats.

const BACKGROUND := preload("res://assets/ui/character_menu/skills.jpg")
const ICONS := {
	"strength": preload("res://assets/ui/character_menu/skill_strength.png"),
	"endurance": preload("res://assets/ui/character_menu/skill_endurance.png"),
	"agility": preload("res://assets/ui/character_menu/skill_agility.png"),
	"toughness": preload("res://assets/ui/character_menu/skill_toughness.png"),
	"lockpicking": preload("res://assets/ui/character_menu/skill_lockpicking.png"),
	"metabolism": preload("res://assets/ui/character_menu/skill_metabolism.png"),
}
const GLOW := Color(1.0, 0.66, 0.24)
const DIAL_SIZE := 300.0

var _progression: Progression
var _stats: SurvivalStats
var _dial: LevelDial
var _xp_label: Label
var _health_label: Label
var _next_label: Label
var _ink_label: Label
var _points_chip: PanelContainer
var _points_label: Label
var _cards := {}  # skill id -> SkillCard
var _clock := 0.0


func _init() -> void:
	name = "Skills"
	add_theme_stylebox_override("panel", MenuArt.frame_box(16.0))
	var cover := MenuArt.cover(BACKGROUND)
	add_child(cover)
	add_child(_shade())

	var inset := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, 22)
	add_child(inset)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	inset.add_child(row)
	row.add_child(_build_level_column())
	row.add_child(_build_skill_column())
	_refresh()


func bind(progression: Progression, stats: SurvivalStats) -> void:
	_progression = progression
	_stats = stats
	progression.changed.connect(_refresh)
	progression.levelled_up.connect(func(_level: int) -> void: _dial.celebrate())
	_refresh()
	_dial.snap()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	# The points chip breathes while there's something to spend.
	if _points_chip.visible:
		var pulse := 0.5 + 0.5 * sin(_clock * 4.0)
		_points_chip.modulate = Color(1, 1, 1, 0.75 + 0.25 * pulse)
		(_points_chip.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = int(6 + 10 * pulse)
	if _stats:
		_health_label.text = "%d / %d" % [roundi(_stats.health), roundi(_stats.max_health)]


func _shade() -> TextureRect:
	var shade := TextureRect.new()
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.02, 0.015, 0.01, 0.15))
	ramp.set_color(1, Color(0.02, 0.015, 0.01, 0.7))
	ramp.add_point(0.42, Color(0.02, 0.015, 0.01, 0.35))
	var fade := GradientTexture2D.new()
	fade.gradient = ramp
	fade.fill_from = Vector2(0.0, 0.5)
	fade.fill_to = Vector2(1.0, 0.5)
	shade.texture = fade
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shade


# --- Level -------------------------------------------------------------------

func _build_level_column() -> Control:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = DIAL_SIZE + 40.0
	column.add_theme_constant_override("separation", 14)
	column.alignment = BoxContainer.ALIGNMENT_CENTER

	_dial = LevelDial.new()
	_dial.custom_minimum_size = Vector2(DIAL_SIZE, DIAL_SIZE)
	_dial.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_dial)

	_xp_label = MenuStyle.label("", 14, UiStyle.TEXT, 700, 2)
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_xp_label)

	var facts := VBoxContainer.new()
	facts.add_theme_constant_override("separation", 8)
	_health_label = _fact(facts, "MAX HEALTH", Color(0.95, 0.35, 0.3))
	_next_label = _fact(facts, "NEXT LEVEL", UiStyle.ACCENT)
	_ink_label = _fact(facts, "TATTOO", UiStyle.TEXT)
	var box := PanelContainer.new()
	var style := UiStyle.box(Color(0.03, 0.025, 0.02, 0.72), UiStyle.EDGE_DIM, 1, 3, 14.0)
	box.add_theme_stylebox_override("panel", style)
	box.add_child(facts)
	column.add_child(box)

	_points_chip = PanelContainer.new()
	var chip_style := UiStyle.box(Color(GLOW, 0.16), GLOW, 1, 3, 0.0)
	chip_style.content_margin_top = 8
	chip_style.content_margin_bottom = 8
	chip_style.shadow_color = Color(GLOW, 0.35)
	chip_style.shadow_size = 8
	_points_chip.add_theme_stylebox_override("panel", chip_style)
	_points_label = MenuStyle.label("", 13, Color(1.0, 0.85, 0.6), 800, 2)
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_points_chip.add_child(_points_label)
	column.add_child(_points_chip)
	return column


func _fact(parent: Container, title: String, color: Color) -> Label:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	var name_label := MenuStyle.label(title, 11, UiStyle.TEXT_DIM, 700, 2)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	var value := MenuStyle.label("", 12, color, 700, 1)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(value)
	parent.add_child(line)
	return value


# --- Skills ------------------------------------------------------------------

func _build_skill_column() -> Control:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)

	var title := HBoxContainer.new()
	title.add_theme_constant_override("separation", 12)
	title.add_child(MenuArt.icon_rect("skills", 24, UiStyle.ACCENT))
	title.add_child(MenuStyle.label("CONDITIONING", 20, UiStyle.TEXT, 800, 2))
	column.add_child(title)
	var text := UiStyle.label("Knock people out, pick locks and see things through to earn experience. Every level brings more health and a skill point to spend.", 14, UiStyle.TEXT_DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)

	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	column.add_child(gap)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	for id: String in Progression.ORDER:
		var card := SkillCard.new(id, ICONS[id])
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Same minimum for every card, so both columns come out the same width.
		card.custom_minimum_size.x = 400.0
		card.raise_pressed.connect(_on_raise)
		grid.add_child(card)
		_cards[id] = card
	column.add_child(_build_rewards())
	return column


## A strip along the bottom: what earns experience, and how much.
func _build_rewards() -> Control:
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	strip.add_child(MenuStyle.label("EXPERIENCE", 11, UiStyle.TEXT_DIM, 700, 3))
	for deed: Array in [
		# More for a higher-level enemy (EnemyLevel).
		["Knockout", "%d+" % EnemyLevel.experience(1)],
		["Lock picked", "+%d" % Progression.XP_REWARDS["lock_picked"]],
		["Quest step", "+%d" % Progression.XP_REWARDS["quest_stage"]],
	]:
		var chip := PanelContainer.new()
		var style := UiStyle.box(Color(0.03, 0.025, 0.02, 0.75), UiStyle.EDGE_DIM, 1, 3, 0.0)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 5
		style.content_margin_bottom = 5
		chip.add_theme_stylebox_override("panel", style)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.add_child(MenuStyle.label(String(deed[0]).to_upper(), 11, UiStyle.TEXT, 600, 1))
		line.add_child(MenuStyle.label("%s XP" % String(deed[1]).to_upper(), 11, GLOW, 800, 1))
		chip.add_child(line)
		strip.add_child(chip)
	return strip


func _on_raise(skill: String) -> void:
	if _progression and _progression.raise(skill):
		_cards[skill].flash()


func _refresh() -> void:
	var level := _progression.level if _progression else 1
	var xp := _progression.xp if _progression else 0
	var need := _progression.xp_to_next() if _progression else Progression.XP_BASE
	var maxed := _progression.is_max_level() if _progression else false
	var points := _progression.points if _progression else 0
	_dial.set_level(level, 1.0 if maxed else float(xp) / float(need))
	_xp_label.text = "MAX LEVEL" if maxed else "%d / %d XP" % [xp, need]
	_next_label.text = "MAXED" if maxed else "+%d HEALTH  ·  +%d POINT" % [roundi(Progression.HEALTH_PER_LEVEL), Progression.POINTS_PER_LEVEL]
	_points_chip.visible = points > 0
	_points_label.text = "%d SKILL POINT%s TO SPEND" % [points, "" if points == 1 else "S"]
	var ink := _progression.ink if _progression else ""
	(_ink_label.get_parent() as Control).visible = ink != ""
	if ink != "":
		_ink_label.text = Tattoos.describe(ink).to_upper()
		_ink_label.tooltip_text = Tattoos.title(ink)
		_ink_label.add_theme_color_override("font_color", Tattoos.DEFS[ink]["color"])
	for id: String in _cards:
		var rank := _progression.rank(id) if _progression else 0
		var can_raise := _progression.can_raise(id) if _progression else false
		_cards[id].show_rank(rank, can_raise)


## The big level gauge: a ticked bezel, a glowing arc for experience into the
## level and the level number in the middle. The arc eases towards its
## target; a level-up sweeps it round and flares.
class LevelDial:
	extends Control

	const TRACK := Color(1.0, 1.0, 1.0, 0.08)
	const FONT_SIZE := 92

	var _level := 1
	var _target := 0.0
	var _shown := 0.0
	var _flare := 0.0
	var _spin := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_level(level: int, fraction: float) -> void:
		if level > _level:
			_shown = 0.0  # Wrap round from empty after a level-up.
		_level = level
		_target = clampf(fraction, 0.0, 1.0)

	## Jumps straight to the target (on first show).
	func snap() -> void:
		_shown = _target

	func celebrate() -> void:
		_flare = 1.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_spin = fmod(_spin + delta * 0.15, TAU)
		_shown = move_toward(_shown, _target, delta * maxf(0.4, absf(_target - _shown) * 3.0))
		_flare = maxf(_flare - delta * 0.6, 0.0)
		queue_redraw()

	func _draw() -> void:
		var centre := size / 2.0
		var radius := minf(size.x, size.y) / 2.0
		var glow := SkillsPage.GLOW
		# Soft disc and bloom behind everything.
		for k in 6:
			draw_circle(centre, radius * (0.95 - k * 0.08), Color(glow, 0.025 + _flare * 0.03))
		draw_circle(centre, radius * 0.62, Color(0.03, 0.025, 0.02, 0.85))
		# Bezel ticks, a slow turning ring of dashes outside them.
		for k in 60:
			var angle := TAU * k / 60.0 - PI / 2.0
			var long := k % 5 == 0
			var inner := radius * (0.86 if long else 0.9)
			var direction := Vector2.from_angle(angle)
			draw_line(centre + direction * inner, centre + direction * radius * 0.95, Color(glow, 0.55 if long else 0.22), 2.0 if long else 1.0, true)
		for k in 24:
			var start := _spin + TAU * k / 24.0
			draw_arc(centre, radius * 0.99, start, start + TAU / 48.0, 4, Color(glow, 0.3), 1.5, true)
		# Experience track and arc, with a bloom of wider, fainter strokes.
		var ring := radius * 0.75
		draw_arc(centre, ring, 0.0, TAU, 96, TRACK, 12.0, true)
		var from := -PI / 2.0
		var to := from + TAU * _shown
		if _shown > 0.002:
			for k in 4:
				draw_arc(centre, ring, from, to, 96, Color(glow, 0.07 + _flare * 0.08), 12.0 + (4 - k) * 7.0, true)
			draw_arc(centre, ring, from, to, 96, glow, 12.0, true)
			draw_arc(centre, ring, from, to, 96, Color(1.0, 0.92, 0.75, 0.85), 3.0, true)
			var tip := centre + Vector2.from_angle(to) * ring
			draw_circle(tip, 11.0, Color(glow, 0.3))
			draw_circle(tip, 6.0, Color(1.0, 0.95, 0.85))
		draw_arc(centre, radius * 0.64, 0.0, TAU, 96, Color(glow, 0.35 + _flare * 0.5), 1.5, true)
		# Level number.
		var font := MenuStyle.font(900, 2)
		var small := MenuStyle.font(700, 4)
		var caption := "LEVEL"
		var caption_size := small.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		draw_string(small, centre + Vector2(-caption_size.x / 2.0, -radius * 0.3), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(UiStyle.TEXT_DIM, 0.9))
		var number := str(_level)
		var number_size := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		var base := centre + Vector2(-number_size.x / 2.0, number_size.y * 0.3)
		var flare := Color(glow, 0.25 + _flare * 0.6)
		for offset: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
			draw_string(font, base + offset, number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, flare)
		draw_string(font, base, number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color(1.0, 0.93, 0.8).lerp(Color.WHITE, _flare))


## One skill: its glyph, name, a row of rank pips, what it gives now and
## next, and a button to spend a point on it.
class SkillCard:
	extends PanelContainer

	signal raise_pressed(skill: String)

	var skill := ""
	var _color: Color
	var _style: StyleBoxFlat
	var _rank_label: Label
	var _now_label: Label
	var _next_label: Label
	var _pips: Pips
	var _button: Button
	var _glyph: TextureRect
	var _flash := 0.0

	func _init(id: String, icon: Texture2D) -> void:
		skill = id
		var def: Dictionary = Progression.SKILLS[id]
		_color = def["color"]
		_style = UiStyle.box(Color(0.03, 0.028, 0.025, 0.82), Color(_color, 0.35), 1, 4, 14.0)
		_style.border_width_left = 3
		_style.shadow_color = Color(_color, 0.0)
		_style.shadow_size = 12
		add_theme_stylebox_override("panel", _style)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		add_child(row)

		var badge := PanelContainer.new()
		badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var badge_style := UiStyle.box(Color(_color, 0.12), Color(_color, 0.5), 1, 30, 8.0)
		badge.add_theme_stylebox_override("panel", badge_style)
		_glyph = TextureRect.new()
		_glyph.texture = icon
		_glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_glyph.custom_minimum_size = Vector2(40, 40)
		_glyph.modulate = _color
		badge.add_child(_glyph)
		row.add_child(badge)

		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 5)
		row.add_child(column)

		var heading := HBoxContainer.new()
		var name_label := MenuStyle.label(String(def["name"]).to_upper(), 15, UiStyle.TEXT, 800, 2)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.add_child(name_label)
		_rank_label = MenuStyle.label("", 12, _color, 700, 1)
		heading.add_child(_rank_label)
		column.add_child(heading)

		var blurb := UiStyle.label(String(def["blurb"]), 12, UiStyle.TEXT_DIM)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(blurb)

		_pips = Pips.new()
		_pips.color = _color
		_pips.custom_minimum_size.y = 14
		column.add_child(_pips)

		var effects := HBoxContainer.new()
		effects.add_theme_constant_override("separation", 14)
		_now_label = MenuStyle.label("", 11, UiStyle.TEXT, 700, 1)
		effects.add_child(_now_label)
		_next_label = MenuStyle.label("", 11, UiStyle.TEXT_DIM, 500, 1)
		_next_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_next_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		effects.add_child(_next_label)
		column.add_child(effects)

		_button = Button.new()
		_button.text = "+"
		_button.tooltip_text = "Spend a skill point on %s" % def["name"]
		_button.focus_mode = Control.FOCUS_NONE
		_button.custom_minimum_size = Vector2(42, 42)
		_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_button.add_theme_font_override("font", MenuStyle.font(900))
		_button.add_theme_font_size_override("font_size", 30)
		var normal := UiStyle.box(Color(_color, 0.18), _color, 1, 21, 0.0)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color(_color, 0.4)
		hover.shadow_color = Color(_color, 0.5)
		hover.shadow_size = 10
		var pressed := normal.duplicate() as StyleBoxFlat
		pressed.bg_color = Color(_color, 0.6)
		var disabled := UiStyle.box(Color(0, 0, 0, 0.3), Color(1, 1, 1, 0.08), 1, 21, 0.0)
		_button.add_theme_stylebox_override("normal", normal)
		_button.add_theme_stylebox_override("hover", hover)
		_button.add_theme_stylebox_override("pressed", pressed)
		_button.add_theme_stylebox_override("disabled", disabled)
		_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		_button.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
		_button.add_theme_color_override("font_hover_color", Color.WHITE)
		_button.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.15))
		_button.pressed.connect(func() -> void: raise_pressed.emit(skill))
		row.add_child(_button)

		mouse_entered.connect(func() -> void: _style.border_color = Color(_color, 0.8))
		mouse_exited.connect(func() -> void: _style.border_color = Color(_color, 0.35))

	func show_rank(rank: int, can_raise: bool) -> void:
		_rank_label.text = "RANK %d / %d" % [rank, Progression.MAX_RANK]
		_pips.rank = rank
		_pips.queue_redraw()
		_now_label.text = Progression.describe(skill, rank).to_upper() if rank > 0 else "UNTRAINED"
		_now_label.modulate = Color.WHITE if rank > 0 else Color(1, 1, 1, 0.5)
		if rank >= Progression.MAX_RANK:
			_next_label.text = "MASTERED"
		else:
			_next_label.text = "NEXT  " + Progression.describe(skill, rank + 1).get_slice(" ", 0)
		_button.disabled = not can_raise
		_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if can_raise else Control.CURSOR_ARROW

	## A burst of colour round the card after a point goes in.
	func flash() -> void:
		_flash = 1.0
		_pips.flash = 1.0
		set_process(true)

	func _ready() -> void:
		set_process(false)

	func _process(delta: float) -> void:
		_flash = maxf(_flash - delta * 1.6, 0.0)
		_style.shadow_color = Color(_color, 0.55 * _flash)
		_style.bg_color = Color(0.03, 0.028, 0.025, 0.82).lerp(Color(_color, 0.82), 0.25 * _flash)
		_glyph.modulate = _color.lerp(Color.WHITE, _flash)
		_pips.flash = _flash
		_pips.queue_redraw()
		if _flash <= 0.0:
			set_process(false)


## A row of slanted segments, lit up to the skill's rank.
class Pips:
	extends Control

	var color := Color.WHITE
	var rank := 0
	var flash := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var count := Progression.MAX_RANK
		var gap := 4.0
		var slant := 5.0
		var width := (size.x - gap * (count - 1) - slant) / count
		var height := size.y
		for k in count:
			var x := k * (width + gap)
			var points := PackedVector2Array([
				Vector2(x + slant, 0), Vector2(x + slant + width, 0),
				Vector2(x + width, height), Vector2(x, height),
			])
			if k < rank:
				var fill := color
				if k == rank - 1:
					fill = color.lerp(Color.WHITE, flash * 0.8)
				draw_colored_polygon(points, fill)
				draw_colored_polygon(PackedVector2Array([points[0], points[1], points[1] + Vector2(-1, 3), points[0] + Vector2(-1, 3)]), Color(1, 1, 1, 0.35))
			else:
				draw_colored_polygon(points, Color(1, 1, 1, 0.06))
				points.append(points[0])
				draw_polyline(points, Color(color, 0.25), 1.0, true)

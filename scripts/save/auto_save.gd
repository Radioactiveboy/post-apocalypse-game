class_name AutoSave
extends CanvasLayer
## Saves the run by itself, to two slots:
## - SaveGame.AUTO_SLOT at milestones: a quest moving on, getting to another
##   floor (place_of()), a sleep, a shift's pay. It waits for a quiet moment:
##   never in a fight, a menu, a conversation or the air. A small note in the
##   corner says when it has. Dying goes back to this, or to a save of your own.
## - SaveGame.LEFT_SLOT, without a word, on quitting and every EVERY seconds
##   in case the game's cut short. Only Continue and Load Game offer it, so the
##   autosave stays where the last milestone was.
## Also counts the time played.

const GROUP := "auto_save"
const EVERY := 300.0
## Between something worth saving happening and saving it.
const DELAY := 1.5
const RETRY := 1.0
## Off the ground longer than this (s) is a fall, not a jump: no saving it.
const FALLING := 2.0
## Areas that count as somewhere new. Everywhere else is part of the place it
## opens off, so going in and out of a shop saves nothing.
const PLACES: Array[String] = [
	FloorTwo.AREA, FloorThree.AREA, FloorFour.AREA, Sewers.AREA,
	DagboreDepot.AREA, MineWorkings.AREA, FoundryFloor.AREA,
]
const NOTE_TIME := 1.8

var _player: CharacterBody3D
var _loader: AreaLoader
## Seconds till LEFT_SLOT is next written.
var _left_in := EVERY
## Seconds till the milestone that's been reached is saved, or -1 for none.
var _due_in := -1.0
## Seconds off the ground.
var _in_air := 0.0
## The place (place_of()) they were last in.
var _place := ""
var _note: Label


## Asks for a save soon.
static func request(tree: SceneTree) -> void:
	var saver := tree.get_first_node_in_group(GROUP) as AutoSave
	if saver and (saver._due_in < 0.0 or saver._due_in > DELAY):
		saver._due_in = DELAY


func _ready() -> void:
	add_to_group(GROUP)
	layer = 3
	_note = MenuStyle.label("AUTOSAVED", 11, MenuStyle.AMBER, 600, 4)
	_note.add_theme_color_override("font_outline_color", Color.BLACK)
	_note.add_theme_constant_override("outline_size", 4)
	_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_note.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_note.position += Vector2(-24, -20)
	_note.modulate.a = 0.0
	add_child(_note)


## `area` is where a save being loaded was made: going back in there isn't
## getting anywhere new.
func bind(player: CharacterBody3D, loader: AreaLoader, area := "megablock") -> void:
	_player = player
	_loader = loader
	_place = place_of(area)
	(player.get("quests") as QuestLog).updated.connect(func(_id: String, _started: bool) -> void: request(get_tree()))
	# What you'd done in the fight that killed you isn't saved over what you had.
	(player.get("stats") as SurvivalStats).died.connect(func() -> void: _due_in = -1.0)
	loader.area_changed.connect(_on_area_changed)


## The place an area's in: one of PLACES, or the block itself.
static func place_of(area: String) -> String:
	if area == Sabos.AREA:
		return FloorTwo.AREA
	return area if area in PLACES else "megablock"


func _on_area_changed(area: String) -> void:
	var place := place_of(area)
	if place == _place:
		return
	_place = place
	# Fallen off a floor, or starting again after dying on it, isn't arriving.
	if _loader.is_busy():
		request(get_tree())


## Keeps the player's place, if it can be done, for when they're about to quit.
static func save_now(tree: SceneTree, picture: Image = null) -> void:
	var saver := tree.get_first_node_in_group(GROUP) as AutoSave
	if saver and not saver.get_parent().has_node("SaveRestorer") and saver.is_processing():
		saver._keep_place(picture)


## Whether save_now() would.
static func can_save_now(tree: SceneTree) -> bool:
	var saver := tree.get_first_node_in_group(GROUP) as AutoSave
	return saver != null and saver._in_air < FALLING and SaveGame.blocked_reason(tree) == ""


func _keep_place(picture: Image = null) -> bool:
	if not can_save_now(get_tree()):
		return false
	return SaveGame.save(get_tree(), SaveGame.LEFT_SLOT, picture if picture else SaveGame.take_picture(get_viewport())) == ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now(get_tree())


func _process(delta: float) -> void:
	SaveGame.playtime += delta
	_in_air = 0.0 if _player.is_on_floor() else _in_air + delta
	_left_in -= delta
	if _left_in <= 0.0:
		_left_in = EVERY if not _player.get("input_locked") and _keep_place() else RETRY
	if _due_in < 0.0:
		return
	_due_in = maxf(_due_in - delta, 0.0)
	if _due_in > 0.0:
		return
	if bool(_player.get("input_locked")) or _in_air > 0.0 or SaveGame.blocked_reason(get_tree()) != "":
		_due_in = RETRY
		return
	_due_in = -1.0
	if SaveGame.save(get_tree(), SaveGame.AUTO_SLOT, SaveGame.take_picture(get_viewport())) == "":
		var tween := create_tween()
		tween.tween_property(_note, "modulate:a", 0.9, 0.3)
		tween.tween_interval(NOTE_TIME)
		tween.tween_property(_note, "modulate:a", 0.0, 0.6)

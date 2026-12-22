class_name AutoSave
extends CanvasLayer
## Saves the run to its own slot (SaveGame.AUTO_SLOT) by itself: when a
## quest moves on, on going into or out of somewhere, after a sleep, and
## every EVERY seconds besides. It waits for a quiet moment: never in a
## fight, a menu or a conversation. Shows a small note in the corner when it
## has. Also counts the time played.

const GROUP := "auto_save"
const EVERY := 300.0
## Between something worth saving happening and saving it.
const DELAY := 1.5
const RETRY := 1.0
const NOTE_TIME := 1.8

var _player: Node
var _since := 0.0
var _due_in := -1.0
var _note: Label


## Asks for a save soon.
static func request(tree: SceneTree) -> void:
	var saver := tree.get_first_node_in_group(GROUP) as AutoSave
	if saver and saver._due_in < 0.0:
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


func bind(player: Node, loader: AreaLoader) -> void:
	_player = player
	(player.get("quests") as QuestLog).updated.connect(func(_id: String, _started: bool) -> void: request(get_tree()))
	loader.area_changed.connect(func(_area: String) -> void: request(get_tree()))


func _process(delta: float) -> void:
	SaveGame.playtime += delta
	_since += delta
	if _due_in < 0.0:
		if _since < EVERY:
			return
		_due_in = 0.0
	_due_in = maxf(_due_in - delta, 0.0)
	if _due_in > 0.0:
		return
	if bool(_player.get("input_locked")) or SaveGame.blocked_reason(get_tree()) != "":
		_due_in = RETRY
		return
	_due_in = -1.0
	_since = 0.0
	if SaveGame.save(get_tree(), SaveGame.AUTO_SLOT, SaveGame.take_picture(get_viewport())) == "":
		var tween := create_tween()
		tween.tween_property(_note, "modulate:a", 0.9, 0.3)
		tween.tween_interval(NOTE_TIME)
		tween.tween_property(_note, "modulate:a", 0.0, 0.6)

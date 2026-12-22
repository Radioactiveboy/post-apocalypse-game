class_name SaveRestorer
extends CanvasLayer
## Finishes loading a save, behind a black screen: once the level is built
## and everyone in it has turned up (some arrive a frame late), hands each
## thing in SaveGame.GROUP its saved state back, puts dropped items back on
## the floor, and takes the player back inside if they saved in an interior
## (they start at its door). The game is paused until that's done.

## Frames for the level's late arrivals (call_deferred) to turn up.
const SETTLE_FRAMES := 3
const FADE := 0.6

var _data := {}
var _player: Node3D
var _cover: ColorRect


func _init(data: Dictionary, player: Node3D) -> void:
	_data = data
	_player = player


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = Color.BLACK
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_cover)
	var label := MenuStyle.label("DESCENDING INTO THE UNDERHIVE", 16, MenuStyle.AMBER_DIM, 600, 6)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cover.add_child(label)
	_player.set("input_locked", true)
	get_tree().paused = true
	_run()


func _run() -> void:
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	_restore_world(_data.get("world", {}))
	_restore_pickups(_data.get("pickups", []))
	# Quest markers depend on what's been done in the world.
	(_player.get("quests") as QuestLog).restored.emit()
	get_tree().paused = false
	_player.set("input_locked", false)
	var going_in := _go_inside(_data.get("area", "megablock"))
	if not OS.has_feature("web"):  # Browsers only allow it after a click.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Under the loading card, if there is one; else a moment to settle.
	await get_tree().create_timer(LoadingScreen.FADE + 0.1 if going_in else 0.15).timeout
	var tween := create_tween()
	tween.tween_property(_cover, "modulate:a", 0.0, FADE)
	await tween.finished
	queue_free()


func _restore_world(world: Dictionary) -> void:
	for node in get_tree().get_nodes_in_group(SaveGame.GROUP):
		var key: String = node.call("save_key")
		if key != "" and world.has(key):
			node.call("load_state", world[key])


func _restore_pickups(pickups: Array) -> void:
	for entry: Array in pickups:
		if not Items.DEFS.has(entry[0]):
			continue
		var pickup := Pickup.new()
		pickup.item_id = entry[0]
		pickup.amount = entry[1]
		get_parent().add_child(pickup)
		pickup.global_position = entry[2]


## Back into the interior they saved in. False if they were outside (or the
## place is gone, which leaves them at its door).
func _go_inside(area: String) -> bool:
	var loader := get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if loader == null or area == "megablock":
		return false
	loader.go_back_to(area)
	return loader.is_busy()

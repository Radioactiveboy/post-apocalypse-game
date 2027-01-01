class_name LockPick
extends CanvasLayer
## Puts LockpickGame, or DigilockGame, on the screen by itself, for a lock that
## isn't on a Stash or a flat's door (those have menus of their own). Holds the
## player still meanwhile, and calls `on_picked` if they do it.

var _player: Node
var _on_picked: Callable
var _had_mouse_captured := false


static func open_for(player: Node, title: String, level: int, on_picked: Callable) -> void:
	_open(player, title, level, on_picked, false)


## The same for a Digi-Lock. Says so and stops there if they haven't the
## equipment (DigiLock.TOOL).
static func open_digital(player: Node, title: String, level: int, on_picked: Callable) -> void:
	if not DigiLock.has_tool(player.inventory):
		player.message.emit("A Digi-Lock, and you've nothing to hack it with")
		return
	_open(player, title, level, on_picked, true)


static func _open(player: Node, title: String, level: int, on_picked: Callable, digital: bool) -> void:
	var pick := LockPick.new()
	pick.name = "LockPick"
	pick._player = player
	pick._on_picked = on_picked
	player.get_tree().current_scene.add_child(pick)
	pick._start(title, level, digital)


func _start(title: String, level: int, digital: bool) -> void:
	layer = 6
	_player.set("input_locked", true)
	_had_mouse_captured = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if digital:
		var hack := DigilockGame.new()
		hack.finished.connect(_done)
		add_child(hack)
		hack.start(level, title, _player.progression.bonus("lockpicking"))
		return
	var game := LockpickGame.new()
	game.finished.connect(_done)
	add_child(game)
	game.start(level, _player.inventory, title, _player.progression.bonus("lockpicking"))


## The Emperor takes no interest in a dead man's lock.
func _process(_delta: float) -> void:
	if _player.stats.dead:
		_done(false)


func _done(success: bool) -> void:
	set_process(false)
	if _had_mouse_captured:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_player.set("input_locked", false)
	if success:
		_player.progression.reward("lock_picked")
		_on_picked.call()
	_player.refresh_prompt()
	queue_free()

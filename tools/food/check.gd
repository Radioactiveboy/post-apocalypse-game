extends SceneTree
## Checks Fuku-Man in the real game scene: trading, the curfew, robbing the
## kitchen past Tetsu, waking him, holding Fukuda up, paying for it, and
## killing Tetsu. Exits with 1 if anything's wrong. With a real renderer it
## can save pictures too:
##
##     godot --headless --path . --script res://tools/food/check.gd
##     godot --path . --script res://tools/food/check.gd -- shots=/tmp/food-shots
##     (and again with --rendering-method gl_compatibility)

const NIGHT := 5.5
const MORNING := 8.5
## From that morning to the same time the next night.
const NEXT_NIGHT := 15.5

var _shots := ""
var _only := ""
var _failed := 0
var _player: Node3D
var _shop: FukuBuns
var _clock: HiveClock
var _camera: Camera3D
var _said: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	if _shots != "":
		await _new_game()
		await _take_shots()
		quit(0)
		return
	for part: Array in [["trade", _check_trade], ["quiet", _check_quiet_night], ["loud", _check_loud_night], ["till", _check_stick_up], ["dead", _check_killing]]:
		if _only == "" or _only == part[0]:
			print("- ", part[0])
			await _new_game()
			await part[1].call()
	print("Fuku-Man: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


func _new_game() -> void:
	root.disable_3d = true  # (Until there's a picture to take.)
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_clock = HiveClock.find(self)
	_shop = FukuBuns.find(self)
	_said.clear()
	_player.message.connect(func(text: String) -> void: _said.append(text))
	await _frames(10)


func _check_trade() -> void:
	var bag: Inventory = _player.inventory
	for id: String in ["steamed_bun", "rice_ball", "grilled_skewer", "barley_tea"]:
		_check(ItemIcons.icons.has(id) and Traders.stock("buns").has(id), "%s has art and is in stock" % id)
	_check(_shop.keeper != null and _shop.keeper.visible, "Fukuda's in")
	_check(_shop.to_local(_shop.keeper.global_position).z > FukuBuns.COUNTER_Z, "behind his counter")
	_check(_shop.guard != null and not _shop.guard.asleep and _shop.to_local(_shop.guard.global_position).distance_to(FukuBuns.POST) < 0.5, "Tetsu's on his feet in the shop")
	bag.add(Traders.KIN, 40)
	var buns := bag.count("steamed_bun")
	_check(Traders.buy("buns", "steamed_bun", 2, bag) == 2 and bag.count("steamed_bun") == buns + 2, "he sells buns, %d Kin each" % Traders.buy_price("buns", "steamed_bun"))
	_check(Traders.buys("buns", "canned_food") and not Traders.buys("buns", "scrap"), "he buys food, not scrap")
	for id: String in ["bun_seller", "kitchen_hand", "electrician", "cook"]:
		_check(not DialogueLibrary.get_conversation(id).is_empty(), "%s has something to say" % id)
	_check(NpcErrands.is_open(self, "buy_buns"), "townsfolk can eat there")
	_put(Vector3(0.4, 0.05, 3.3))
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == _shop.keeper, "you can talk to him over the counter (%s)" % _player.focus_target())
	_put(FukuBuns.POST + Vector3(-1.0, 0.05, -0.9))
	await _physics(20)
	_check(_player.focus_target() != null and _player.focus_target().get_parent() == _shop.guard, "and to Tetsu (%s)" % _player.focus_target())
	# In at the door on foot.
	_put(Vector3(2.6, 0.05, -1.6))
	await _physics(5)
	for i in 90:
		_player.velocity = _shop.global_basis * Vector3(0.0, 0.0, 2.0)
		_player.move_and_slide()
		await physics_frame
	_check(_shop.to_local(_player.global_position).z > 1.0, "you can walk in at the door (z %.1f)" % _shop.to_local(_player.global_position).z)
	_clock.advance(NIGHT)
	await _seconds(1.5)
	_check(_shop.hours.is_open and _said.any(func(t: String) -> bool: return t.contains("Curfew")), "he waits for you to leave at curfew")
	_put(Vector3(0.0, 0.05, -4.0))
	await _seconds(2.6)
	_check(not _shop.hours.is_open and not ShopHours.is_trading(self, "buns"), "then the shutter comes down")
	_check(not _shop.keeper.visible and _shop.guard.asleep, "Fukuda goes home and Tetsu goes to bed")
	_clock.advance(MORNING)
	await _seconds(2.6)
	_check(_shop.hours.is_open and _shop.keeper.visible and not _shop.guard.asleep, "open again in the morning")
	_check(not DialogueState.has_flag("food_forced") and not DialogueState.has_flag("food_robbed"), "a quiet night leaves no mark")
	_check(int(Traders.stock("buns")["steamed_bun"]) == 12, "and there's a fresh batch")


## Shuts the shop, with the player out in the corridor and the lock picked.
func _break_in(hours := NIGHT) -> void:
	_put(Vector3(-2.4, 0.05, 10.2))
	_clock.advance(hours)
	await _seconds(1.8)
	Apartments.state_of(FukuBackDoor.UNIT)["unlocked"] = true
	_shop.back_door.enter()
	await _seconds(0.9)


## In past Tetsu while he snores, everything taken, nobody the wiser.
func _check_quiet_night() -> void:
	var door := _shop.back_door
	var tetsu := _shop.guard
	_check(door.pick_blocked() != "", "no picking the back door while they're in")
	await _break_in()
	_check(door.is_open() and tetsu.asleep, "after curfew it opens, and Tetsu sleeps on")
	_check(int(_shop.cold_store.contents.get("steamed_bun", 0)) == 12, "the day's leftovers are in the cold store")
	_check(tetsu.stir_rate(1.8) < 0.0 or not tetsu.snoring, "walking's safe while he snores")
	# Walk about in the snores, stand still between them.
	_put(Vector3(-2.4, 0.05, 7.6))
	var worst := 0.0
	var walked := 0
	for i in 900:
		var go := tetsu.snoring and tetsu._breath > 0.2
		_player.velocity = _shop.global_basis * Vector3(1.8 if (walked / 30) % 2 == 0 else -1.8, 0.0, 0.0) if go else Vector3.ZERO
		walked += 1 if go else 0
		await physics_frame
		worst = maxf(worst, tetsu.stir)
	_check(tetsu.asleep and walked > 200 and worst < 0.5, "moving in the snores doesn't wake him (stirred %.2f)" % worst)
	_check(_said.any(func(t: String) -> bool: return t.contains("snoring")), "and you're told how it works")
	for stash: Stash in [_shop.till, _shop.cold_store, _shop.offering]:
		_put(stash.position + {_shop.till: Vector3(0.0, 0.05, 0.5), _shop.cold_store: Vector3(-0.5, 0.05, 0.0), _shop.offering: Vector3(0.6, 0.05, 0.0)}[stash])
		await _physics(12)
		_check(_player.focus_target() == stash, "the %s in reach (%s)" % [stash.label, _player.focus_target()])
	var kin: int = _player.inventory.count(Traders.KIN)
	_shop.till.take(Traders.KIN, 999, _player.inventory)
	_shop.offering.take(Traders.KIN, 999, _player.inventory)
	_shop.cold_store.take("steamed_bun", 5, _player.inventory)
	await _seconds(0.8)
	_check(_player.inventory.count(Traders.KIN) == kin + FukuBuns.TILL + FukuBuns.OFFERING, "%d Kin in it" % (FukuBuns.TILL + FukuBuns.OFFERING))
	_check(Traders.stock("buns")["steamed_bun"] == 7, "what you took is what he's short of")
	_check(DialogueState.has_flag("food_tonight") and DialogueState.has_flag("food_offering"), "and it's noted")
	_put(Vector3(-2.4, 0.05, 11.2))
	_clock.advance(MORNING)
	await _seconds(2.0)
	_check(DialogueState.has_flag("food_robbed") and not DialogueState.has_flag("food_barred"), "robbed, but he doesn't know by whom")
	_check(not door.is_open() and int(door.unit()["lock"]) == FukuBackDoor.BETTER_LOCK, "the door's shut, with a better lock on")
	_check(int(Traders.stock("buns")["steamed_bun"]) == 12 and int(_shop.till.contents[Traders.KIN]) == FukuBuns.TILL, "and he's cooked again")
	await _break_in(NEXT_NIGHT)
	_check(door.is_open() and tetsu.asleep, "it can be done again another night")


## Running wakes him, he comes for you, and Fukuda hears all about it.
func _check_loud_night() -> void:
	var tetsu := _shop.guard
	await _break_in()
	_put(Vector3(-2.4, 0.05, 7.6))
	for i in 240:
		_player.velocity = _shop.global_basis * Vector3(6.0 if (i / 8) % 2 == 0 else -6.0, 0.0, 0.0)
		await physics_frame
		if not tetsu.asleep:
			break
	_check(not tetsu.asleep, "running wakes him")
	await _seconds(KitchenHand.RISE_TIME + 0.3)
	_check(tetsu.is_engaged(), "he gets up and fights")
	_check(DialogueState.has_flag("food_seen") and not DialogueState.has_flag("food_barred"), "he's seen your face, and Fukuda doesn't know yet")
	# Out of the back door and away, with him after you.
	_put(Vector3(-2.4, 0.05, 12.0))
	var nearest := INF
	for i in 600:
		await physics_frame
		_player.stats.health = 100.0
		nearest = minf(nearest, tetsu.global_position.distance_to(_player.global_position))
		if nearest < 2.0:
			break
	_check(nearest < 2.0, "he can follow you out of the kitchen (%.1f m)" % nearest)
	_put(Vector3(0.0, 0.05, -14.0))
	_player.stats.health = 100.0
	_clock.advance(MORNING)
	for i in 40:
		await _seconds(0.5)
		_player.stats.health = 100.0
		if not tetsu.is_engaged() and DialogueState.has_flag("food_barred"):
			break
	_check(DialogueState.has_flag("food_barred"), "by morning he's told his uncle")
	_check(not DialogueState.has_flag("food_seen") and not _shop.back_door.is_open(), "and the door's shut")
	_shop.dialogue_action("food_square", _player)
	_check(not DialogueState.has_flag("food_barred"), "paying up squares it")


## To his face.
func _check_stick_up() -> void:
	_put(Vector3(0.4, 0.05, 3.3))
	_player.stats.health = 20.0
	await _physics(5)
	var kin: int = _player.inventory.count(Traders.KIN)
	_shop.dialogue_action("food_scald", _player)
	_check(_player.stats.health > 1.0 and _player.stats.health < 12.0, "the broth hurts but doesn't kill (%.0f)" % _player.stats.health)
	_player.input_locked = true
	_shop.dialogue_action("food_stick_up", _player)
	_check(_player.inventory.count(Traders.KIN) == kin + FukuBuns.TILL, "he empties the till")
	_check(DialogueState.has_flag("food_barred") and DialogueState.has_flag("food_stuckup"), "and won't forget it")
	await _seconds(0.5)
	_check(not _shop.guard.is_engaged(), "Tetsu waits till you've finished talking")
	_player.input_locked = false
	await _seconds(0.3)
	_check(_shop.guard.is_engaged(), "then he comes")


## Tetsu killed in the night: mourned, the door boarded, and he stays dead.
func _check_killing() -> void:
	await _break_in()
	_shop.guard.stats.damage(1000.0)
	await _seconds(0.3)
	_check(DialogueState.has_flag("food_tetsu_dead"), "Tetsu's dead")
	_put(Vector3(-2.4, 0.05, 12.0))
	_clock.advance(MORNING)
	await _seconds(2.0)
	_check(_shop.back_door.is_sealed() and not _shop.guard.visible, "in the morning he's gone and the door's boarded")
	_check(not DialogueState.has_flag("food_barred"), "and Fukuda doesn't know it was you")
	_clock.advance(NEXT_NIGHT)
	await _seconds(2.0)
	_check(not _shop.hours.is_open and not _shop.guard.visible, "nobody's asleep in there the next night")


# --- Pictures ------------------------------------------------------------------------

func _take_shots() -> void:
	(current_scene.find_children("*", "QuestTracker", true, false)[0] as CanvasLayer).visible = false
	_camera = Camera3D.new()
	_camera.fov = 62.0
	current_scene.add_child(_camera)
	_camera.make_current()
	_put(Vector3(-14.0, 0.05, -8.0))
	# Let the steam get going first.
	root.disable_3d = false
	await _frames(12)
	# "only=1" starts with the night.
	for shot: Array in [] if _only.begins_with("1") else [
		["01-front", Vector3(-2.6, 2.0, -9.0), Vector3(0.2, 3.2, 0.0)],
		["02-hatch", Vector3(-0.2, 1.7, -2.7), Vector3(-1.2, 1.4, 0.6)],
		["03-inside", Vector3(-3.4, 1.8, 1.35), Vector3(1.4, 1.4, 4.4)],
		["04-counter", Vector3(0.6, 1.7, 2.7), Vector3(0.0, 1.35, 5.0)],
		["05-tetsu", Vector3(0.9, 1.7, 1.5), Vector3(3.4, 1.4, 3.3)],
		["06-street", Vector3(-9.0, 2.2, -9.0), Vector3(3.0, 2.8, -1.0)],
		["07-above", Vector3(1.6, 1.7, -5.2), Vector3(-0.4, 4.6, 0.0)],
	]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	if _only.begins_with("0") and _only < "08":
		return
	_clock.advance(NIGHT)
	await _seconds(3.0)
	for shot: Array in [["08-shut", Vector3(-2.6, 2.0, -9.0), Vector3(0.2, 3.0, 0.0)], ["09-back-door", Vector3(-3.6, 1.7, 11.6), Vector3(-2.3, 1.6, 8.8)]]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])
	_shop.back_door.enter()
	await _seconds(1.0)
	for shot: Array in [["10-asleep", Vector3(-3.1, 1.75, 8.2), Vector3(0.8, 0.5, 6.0)], ["11-kitchen", Vector3(-2.9, 1.8, 4.9), Vector3(2.2, 0.9, 7.6)], ["12-shrine", Vector3(-1.6, 1.7, 6.9), Vector3(-3.6, 1.3, 5.4)]]:
		if _wanted(shot[0]):
			await _look(shot[0], shot[1], shot[2])


func _wanted(shot: String) -> bool:
	return _only == "" or shot.begins_with(_only)


func _look(shot: String, from: Vector3, at: Vector3) -> void:
	_camera.look_at_from_position(_shop.to_global(from), _shop.to_global(at))
	root.disable_3d = false
	await _frames(6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shots.path_join(shot + ".png"))
	print("saved ", shot)


# --- Helpers -------------------------------------------------------------------------

## Stands the player at a point in the shop's space.
func _put(at: Vector3) -> void:
	_player.global_position = _shop.to_global(at)
	_player.velocity = Vector3.ZERO


func _seconds(time: float) -> void:
	# (Nothing to see meanwhile, and drawing it is slow without a GPU.)
	root.disable_3d = true
	await _physics(roundi(time * Engine.physics_ticks_per_second))
	root.disable_3d = false


func _physics(count: int) -> void:
	for i in count:
		await physics_frame


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  WRONG ") + what)
	if not ok:
		_failed += 1

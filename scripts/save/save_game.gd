class_name SaveGame
extends RefCounted
## Saving and loading a run (see docs/saving.md). A save is one file in
## user://saves: a short summary for the menus (place, level, picture), then
## everything the run needs to carry on.
##
## What's in it comes from three places:
## - the player: Player.save_state(), which asks the inventory, quests and so on;
## - run-wide state kept in static variables (_capture_statics());
## - things in the world that change: any node in GROUP, which has
##       save_key() -> String        a name that's the same every run, or ""
##       save_state() -> Dictionary  what's changed, or {} for nothing
##       load_state(state)           puts it back, on a freshly built level
##   plus items lying about (Pickup).
##
## Loading rebuilds the game scene from scratch: prepare() reads the file,
## World calls begin_run() before it builds anything, and SaveRestorer puts
## the world's own changes back once it's standing.

const GAME_SCENE := "res://scenes/main.tscn"
const DIR := "user://saves"
const MAGIC := "HIVESAVE"
## Raise this when old saves need converting, and convert them in _upgrade().
const VERSION := 2
const GROUP := "saved"
const AUTO_SLOT := "auto"
## Where the last run's autosave goes when a new run makes its first.
const OLD_AUTO_SLOT := "auto_previous"
## Where the player was when they quit, and the last run's (AutoSave).
const LEFT_SLOT := "left_off"
const OLD_LEFT_SLOT := "left_off_previous"
## The ones the game writes by itself, in the order Load Game lists them.
const OWN_SLOTS: Array[String] = [AUTO_SLOT, LEFT_SLOT, OLD_AUTO_SLOT, OLD_LEFT_SLOT]
const SLOTS: Array[String] = ["slot_1", "slot_2", "slot_3", "slot_4", "slot_5"]
const THUMBNAIL := Vector2i(256, 144)

## Seconds played in this run, over every sitting (AutoSave counts it).
static var playtime := 0.0
## Tells one run's autosaves from another's.
static var run_id := 0
## When this run was last saved (Time.get_ticks_msec()), or -1 for not yet.
static var saved_at := -1
## The slot dying goes back to: the last autosave or save of the player's own,
## or the one they loaded if they haven't saved since. "" for none.
static var last_slot := ""
## A save that's been read and is waiting for the game scene.
static var _pending := {}


# --- Slots ------------------------------------------------------------------------

static func path_of(slot: String) -> String:
	return "%s/%s.sav" % [DIR, slot]


static func title_of(slot: String) -> String:
	match slot:
		AUTO_SLOT:
			return "Autosave"
		OLD_AUTO_SLOT:
			return "Autosave, previous run"
		LEFT_SLOT:
			return "Where you left off"
		OLD_LEFT_SLOT:
			return "Where you left off, previous run"
	return slot.capitalize()


## A slot's summary, or {} if it's empty. One that can't be read comes back
## as {"broken": why}.
static func summary(slot: String) -> Dictionary:
	if not FileAccess.file_exists(path_of(slot)):
		return {}
	return _read(slot, false)


static func has_saves() -> bool:
	return latest_slot() != ""


## The slot saved most recently that can be loaded, or "".
static func latest_slot() -> String:
	var best := ""
	var best_time := -1.0
	for slot: String in OWN_SLOTS + SLOTS:
		var info := summary(slot)
		if info.is_empty() or info.has("broken"):
			continue
		if float(info.get("time", 0.0)) > best_time:
			best_time = float(info.get("time", 0.0))
			best = slot
	return best


## The save dying goes back to, or "": last_slot, or if that's gone the
## newest of this run's. Where they left off only if there's nothing else, as
## it's rewritten all the time.
static func latest_of_run() -> String:
	if last_slot != "" and _is_this_run(last_slot):
		return last_slot
	var best := ""
	var best_time := -1.0
	for slot: String in [AUTO_SLOT, OLD_AUTO_SLOT] + SLOTS:
		if not _is_this_run(slot):
			continue
		var info := summary(slot)
		if float(info.get("time", 0.0)) > best_time:
			best_time = float(info.get("time", 0.0))
			best = slot
	if best == "" and _is_this_run(LEFT_SLOT):
		return LEFT_SLOT
	return best


static func _is_this_run(slot: String) -> bool:
	var info := summary(slot)
	return not info.is_empty() and not info.has("broken") and int(info.get("run", 0)) == run_id


static func delete(slot: String) -> void:
	if FileAccess.file_exists(path_of(slot)):
		DirAccess.remove_absolute(path_of(slot))


# --- Saving ------------------------------------------------------------------------

## Why the game can't be saved right now, or "" if it can.
static func blocked_reason(tree: SceneTree) -> String:
	var player := _player(tree)
	if player == null:
		return "There's nothing to save"
	if (player.get("stats") as SurvivalStats).dead:
		return "You can't save while you're dead"
	if PodSleep.asleep:
		return "You can't save in your sleep"
	if MoraDocSession.busy:
		return "You can't save in the Mora-Doc's chair"
	var loader := _loader(tree)
	if loader and loader.is_busy():
		return "You can't save on the way somewhere"
	for enemy in tree.get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if enemy.has_method("is_engaged") and enemy.call("is_engaged"):
			return "You can't save in the middle of a fight"
	for person in tree.get_nodes_in_group(Nameplates.GROUP):
		# is_fighting() is also true of somebody who's down, asleep, walking back
		# to his post or fighting someone else, so is_engaged() comes first.
		var asked := "is_engaged" if person.has_method("is_engaged") else "is_fighting"
		if person.has_method(asked) and person.call(asked):
			return "You can't save in the middle of a fight"
	return ""


## Writes the run to `slot`. Returns "" or what went wrong.
static func save(tree: SceneTree, slot: String, picture: Image = null) -> String:
	var reason := blocked_reason(tree)
	if reason != "":
		return reason
	if slot == AUTO_SLOT:
		_keep_previous_run(AUTO_SLOT, OLD_AUTO_SLOT)
	elif slot == LEFT_SLOT:
		_keep_previous_run(LEFT_SLOT, OLD_LEFT_SLOT)
	var player := _player(tree)
	var clock := HiveClock.find(tree)
	var info := {
		"version": VERSION,
		"run": run_id,
		"last": last_slot,
		"time": Time.get_unix_time_from_system(),
		"place": _place(tree, player),
		"level": (player.get("progression") as Progression).level,
		"hour": clock.hour if clock else 12.0,
		"playtime": playtime,
		"picture": picture.save_jpg_to_buffer(0.8) if picture else PackedByteArray(),
	}
	var error := _write(slot, info, _capture(tree, player))
	if error != OK:
		push_warning("Couldn't save to %s: %s" % [slot, error_string(error)])
		return "Couldn't write the save (%s)" % error_string(error).to_lower()
	saved_at = Time.get_ticks_msec()
	if slot != LEFT_SLOT:
		last_slot = slot
	return ""


## The screen as it was last drawn, small, for a save's picture. Null when
## there's no screen.
static func take_picture(viewport: Viewport) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var image := viewport.get_texture().get_image()
	if image == null or image.is_empty():
		return null
	image.convert(Image.FORMAT_RGB8)
	# The middle of the screen, in the picture's shape.
	var size := image.get_size()
	var width := mini(size.x, size.y * THUMBNAIL.x / THUMBNAIL.y)
	var height := mini(size.y, size.x * THUMBNAIL.y / THUMBNAIL.x)
	image = image.get_region(Rect2i((size.x - width) / 2, (size.y - height) / 2, width, height))
	image.resize(THUMBNAIL.x, THUMBNAIL.y, Image.INTERPOLATE_BILINEAR)
	return image


static func _capture(tree: SceneTree, player: Node3D) -> Dictionary:
	# Interiors keep some things on their own nodes till you leave.
	tree.call_group("saved_interior", "remember")
	var loader := _loader(tree)
	var world := {}
	for node in tree.get_nodes_in_group(GROUP):
		if loader and loader.is_inside(node):
			continue  # Built afresh from the static state when you go in.
		var key: String = node.call("save_key")
		if key == "":
			continue
		var state: Dictionary = node.call("save_state")
		if not state.is_empty():
			world[key] = state
	var pickups: Array = []
	for node in tree.get_nodes_in_group(Pickup.GROUP):
		var pickup := node as Pickup
		if pickup and not pickup.is_queued_for_deletion():
			pickups.append([pickup.item_id, pickup.amount, pickup.global_position])
	var clock := HiveClock.find(tree)
	return {
		"playtime": playtime,
		"run": run_id,
		"hour": clock.hour if clock else 12.0,
		"area": loader.current if loader else "megablock",
		"player": player.call("save_state", loader.way_out() if loader and loader.current != "megablock" else null),
		"statics": _capture_statics(),
		"world": world,
		"pickups": pickups,
	}


## Run-wide state that lives in static variables. Anything added here must
## be put back in _apply_statics() too, which also clears it for a new run.
static func _capture_statics() -> Dictionary:
	return {
		"flags": DialogueState.flags.duplicate(),
		"words": DialogueState.words.duplicate(),
		"apartments": Apartments.state.duplicate(true),
		"laundrette": Laundrette.state.duplicate(true),
		"boozer_toilets": BoozerToilets.state.duplicate(true),
		"floor_two": FloorTwo.state.duplicate(true),
		"floor_three": FloorThree.state.duplicate(true),
		"floor_four": FloorFour.state.duplicate(true),
		"sewers": Sewers.state.duplicate(true),
		"tailored": Tailoring.save_state(),
		"luck": Luck.state.duplicate(true),
		"hall_ledger": HallLedger.state.duplicate(true),
		"trader_stock": Traders.save_state(),
		"terminal": TerminalShift.save_state(),
		"unclaimed": UnclaimedLedger.state.duplicate(true),
		"residents": ResidentsErrands.state.duplicate(true),
		"tengoku": Tengoku.state.duplicate(true),
		"news": NewsDesk.save_state(),
	}


static func _apply_statics(state: Dictionary) -> void:
	DialogueState.flags = (state.get("flags", {}) as Dictionary).duplicate()
	DialogueState.words = (state.get("words", {}) as Dictionary).duplicate()
	Apartments.load_state(state.get("apartments", {}))
	Laundrette.state = (state.get("laundrette", {}) as Dictionary).duplicate(true)
	BoozerToilets.state = (state.get("boozer_toilets", {}) as Dictionary).duplicate(true)
	FloorTwo.state = (state.get("floor_two", {}) as Dictionary).duplicate(true)
	FloorThree.state = (state.get("floor_three", {}) as Dictionary).duplicate(true)
	FloorFour.state = (state.get("floor_four", {}) as Dictionary).duplicate(true)
	Sewers.state = (state.get("sewers", {}) as Dictionary).duplicate(true)
	Tailoring.load_state(state.get("tailored", []))  # Before anything that holds clothes.
	Luck.state = (state.get("luck", {}) as Dictionary).duplicate(true)
	HallLedger.state = (state.get("hall_ledger", {}) as Dictionary).duplicate(true)
	Traders.load_state(state.get("trader_stock", {}))
	TerminalShift.load_state(state.get("terminal", {}))
	UnclaimedLedger.load_state(state.get("unclaimed", {}))
	ResidentsErrands.load_state(state.get("residents", {}))
	Tengoku.state = (state.get("tengoku", {}) as Dictionary).duplicate(true)
	NewsDesk.load_state(state.get("news", {}))


# --- Loading ------------------------------------------------------------------------

## Forgets any save waiting to load, so the game scene starts a new run.
static func prepare_new() -> void:
	_pending = {}


## Reads a slot, ready for the game scene to be (re)started. Returns "" or
## what went wrong, in which case nothing has changed.
static func prepare(slot: String) -> String:
	var data := _read(slot, true)
	if data.is_empty():
		return "That slot is empty"
	if data.has("broken"):
		return data["broken"]
	# Where they left off isn't a save to die back to: what was then, is.
	data["last"] = summary(slot).get("last", "") if slot in [LEFT_SLOT, OLD_LEFT_SLOT] else slot
	_pending = data
	return ""


## The first thing World does: clears what the last run left in static
## variables and, when loading, puts the save's in their place and hands back
## the save ({} for a new run). Done here and not in prepare(), as the
## old scene can still write to them on its way out.
static func begin_run() -> Dictionary:
	var data := _pending
	_pending = {}
	_apply_statics(data.get("statics", {}))
	playtime = float(data.get("playtime", 0.0))
	run_id = int(data.get("run", randi()))
	last_slot = data.get("last", "")
	saved_at = Time.get_ticks_msec() if not data.is_empty() else -1
	return data


# --- Files ----------------------------------------------------------------------------

## The summary, or with `whole` the run itself; {"broken": why} if it can't
## be read.
static func _read(slot: String, whole: bool) -> Dictionary:
	var file := FileAccess.open(path_of(slot), FileAccess.READ)
	if file == null:
		return {}
	var broken := {"broken": "This save is damaged and can't be loaded"}
	if file.get_length() < MAGIC.length() + 8 or file.get_buffer(MAGIC.length()).get_string_from_ascii() != MAGIC:
		return broken
	var info: Variant = file.get_var()
	if not info is Dictionary:
		return broken
	if int(info.get("version", 0)) > VERSION:
		return {"broken": "This save is from a newer version of the game"}
	if not whole:
		return info
	var data: Variant = file.get_var()
	if not data is Dictionary or not (data as Dictionary).has("player"):
		return broken
	return _upgrade(data, int(info.get("version", 0)))


## Brings a save from an older VERSION up to date.
static func _upgrade(data: Dictionary, from: int) -> Dictionary:
	if from < 2:
		_without_lifts(data)
	return data


## The lift works and Lift 2 were taken out of the game, to be done again.
## Runs saved while they were in lose their flags, the works' permit and the
## quest's page in the journal, so nothing's half done if they come back. (The
## quest itself, and the wheel for the gearbox, go by themselves: QuestLog,
## Inventory and Stash all leave out what they don't know.) A run saved inside
## the works picks up outside it.
static func _without_lifts(data: Dictionary) -> void:
	if data.get("area", "") == "lift_works":
		data["area"] = "megablock"
	var flags: Dictionary = (data.get("statics", {}) as Dictionary).get("flags", {})
	for flag: Variant in flags.keys():
		if String(flag).begins_with("lift_") or String(flag) in ["permit_lift_works", "heard_hanada_lifts"]:
			flags.erase(flag)
	var journal: Dictionary = (data["player"] as Dictionary).get("journal", {})
	var kept: Array = []
	for entry: Dictionary in journal.get("entries", []):
		if entry.get("id", "") == "quest_going_up":
			continue
		if entry.get("id", "") == "permit_book":
			var lines := String(entry.get("text", "")).split("\n")
			entry["text"] = "\n".join(Array(lines).filter(func(line: String) -> bool: return not line.begins_with("Lift plant permit")))
		kept.append(entry)
	if not journal.is_empty():
		journal["entries"] = kept


## Written beside the old file and swapped in, so a crash part way leaves the
## old save alone.
static func _write(slot: String, info: Dictionary, data: Dictionary) -> Error:
	var made := DirAccess.make_dir_recursive_absolute(DIR)
	if made != OK:
		return made
	var temp := path_of(slot) + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_var(info)
	file.store_var(data)
	var error := file.get_error()
	file.close()
	if error != OK:
		DirAccess.remove_absolute(temp)
		return error
	return DirAccess.rename_absolute(temp, path_of(slot))


## A new run's first autosave mustn't wipe out the last run's: that moves to
## `old`.
static func _keep_previous_run(slot: String, old: String) -> void:
	var info := summary(slot)
	if info.is_empty() or info.has("broken") or int(info.get("run", run_id)) == run_id:
		return
	DirAccess.rename_absolute(path_of(slot), path_of(old))


# --- Helpers ----------------------------------------------------------------------------

## A key for something that stays put: what it is and where, to 10 cm.
static func place_key(kind: String, node: Node3D) -> String:
	var at := node.global_position.snappedf(0.1)
	return "%s@%.1f,%.1f,%.1f" % [kind, at.x + 0.0, at.y + 0.0, at.z + 0.0]


static func _player(tree: SceneTree) -> Node3D:
	return tree.get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D


static func _loader(tree: SceneTree) -> AreaLoader:
	return tree.get_first_node_in_group(AreaLoader.GROUP) as AreaLoader


## Where the player is, for the menus.
static func _place(tree: SceneTree, player: Node3D) -> String:
	var loader := _loader(tree)
	if loader and loader.current != "megablock":
		return loader.current_title
	var y := player.global_position.y
	if y > KingsStair.TOP_Y - 0.6:
		return "Happy Heights, Floor 2"
	if y > FirstFloor.FLOOR_Y - 0.6:
		return "Happy Heights, Floor 1"
	return "Happy Heights, ground floor"

extends SceneTree
## Plays Floor 1's flats through in the real game scene: every door and what's
## behind it, being let in, and what happens when you help yourself. Exits with
## 1 if anything's wrong.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/apartments/check.gd
##
## With a display, `-- shots=/some/folder` takes pictures instead (add
## only=1-10,1-20 for some of them, or only=doors or gallery for the outside). Keep
## --fixed-fps 60: nothing's drawn except the frames that get saved.

const LIMIT := 30.0

var _failed := 0
var _shots := ""
var _only: PackedStringArray = []
var _player: Node3D
var _loader: AreaLoader


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
	# Undrawn frames are quick, so this needs --fixed-fps for the waits to mean
	# anything. Take it out if a picture ever depends on GPU particles.
	RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	current_scene.get_node("Megablock/AtriumEvents").set_process(false)
	_player = current_scene.get_node("Player")
	_loader = get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	await _pause(1.0)
	if _shots != "":
		await _take_shots()
		quit(0)
		return
	_check_lines()
	_check_doors()
	await _check_host()
	await _check_burglar()
	await _check_rooms()
	print("Flats: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## Every id's used once, every tenant exists, and every reply goes somewhere.
func _check_lines() -> void:
	var seen := {}
	for entry in Apartments.units():
		var id: String = entry["id"]
		_check(not seen.has(id), "%s is one flat" % id)
		seen[id] = true
		for key: String in entry["stashes"]:
			_check(ApartmentInterior.STASH_SPOTS.has(key), "%s has somewhere for its %s" % [id, key])
			for item: String in entry["stashes"][key]["contents"]:
				_check(Items.DEFS.has(item), "%s in %s is a real thing" % [item, id])
		if entry["occupant"] != "":
			var kind := Occupant.kind_of(entry["occupant"])
			_check(not kind.is_empty(), "%s has somebody in it" % id)
			for item: String in kind.get("loot", {}):
				_check(Items.DEFS.has(item), "%s on %s is a real thing" % [item, kind["name"]])
			if entry.get("welcome", false):
				_check(not DialogueLibrary.get_conversation(kind.get("dialogue", "")).is_empty(), "%s has something to say" % kind["name"])
	for id: String in FlatLines.CONVERSATIONS:
		var nodes: Dictionary = FlatLines.CONVERSATIONS[id]
		for key: String in nodes:
			if key == "openings":
				for way: Dictionary in nodes[key]:
					_check(nodes.has(way["next"]), "%s opens at %s" % [id, way["next"]])
				continue
			var node: Dictionary = nodes[key]
			_check(not node.has("choices_from") or nodes.has(node["choices_from"]), "%s/%s has its menu" % [id, key])
			for choice: Dictionary in node.get("choices", []):
				_check(nodes.has(choice["next"]), "%s/%s leads to %s" % [id, key, choice["next"]])


## Each has its door, clear of the ways through the fronts and of each other.
func _check_doors() -> void:
	var taken := {}
	for entry in Apartments.units():
		var side := Apartments.side_of(entry)
		var x: float = entry["x"]
		var spot := "%d:%.1f" % [side, x]
		_check(not taken.has(spot), "%s has a door to itself" % entry["id"])
		taken[spot] = true
		for gap in FirstFloor.openings(side):
			_check(x + 0.7 < gap.x or x - 0.7 > gap.y, "%s isn't in a way through" % entry["id"])
		_check(_door(entry["id"]) != null, "%s has a door" % entry["id"])
	_check(not taken.has("%d:%.1f" % [Laundrette.SIDE, Laundrette.FRONT_DOOR_X]), "nobody lives in the laundrette")


## Knock, get asked in, talk, steal, and get thrown out.
func _check_host() -> void:
	var id := "1-10"
	_check(not Apartments.state_of(id)["unlocked"], "it's locked to start with")
	_knock(id)
	_check(Apartments.is_welcome(id) and Apartments.state_of(id)["unlocked"], "knock and she lets you in")
	var flat := await _enter(id)
	await _pause(AreaLoader.MIN_LOAD_TIME + 1.5)
	var host := flat.occupant
	_check(host.dialogue_id == "flat_pellow" and not host.is_fighting() and host.mood == Occupant.Mood.CALM, "she's pleased to see you")
	_check(not Apartments.state_of(id)["broken_in"], "it wasn't a break-in")
	_check(NpcActionMenu.options_for(host)[0][0] == "talk", "you can talk to her")
	await _leave()
	flat = await _enter(id)
	await _pause(AreaLoader.MIN_LOAD_TIME + 1.5)
	_check(flat.occupant.mood == Occupant.Mood.CALM, "and she is the second time")
	(flat.get_node("Tin") as Stash).take("imperial_kin", 5, _player.get("inventory"))
	_check(Apartments.state_of(id)["occupant"] == "angry" and flat.occupant.mood == Occupant.Mood.COWER, "but not once you've been in the tin")
	_check(NpcActionMenu.options_for(flat.occupant)[0][0] != "talk", "she won't talk to you now")
	var kept: Dictionary = Apartments.state.duplicate(true)
	Apartments.load_state(kept)
	_check(Apartments.state_of(id)["occupant"] == "angry" and not Apartments.state_of(id)["unlocked"], "and it's saved that she's locked the door")
	_knock(id)
	_check(not Apartments.state_of(id)["unlocked"], "she doesn't open it again")
	await _leave()


## Pick a welcoming door instead of knocking, and it isn't one.
func _check_burglar() -> void:
	var id := "1-24"
	Apartments.state_of(id)["unlocked"] = true
	var flat := await _enter(id)
	await _pause(AreaLoader.MIN_LOAD_TIME + 2.5)
	_check(flat.occupant.is_fighting(), "break in on Sister Oda and she comes for you")
	_check(flat.occupant.dialogue_id == "", "with nothing to say about it")
	flat.occupant.take_hit(9999.0, _player, Vector3.FORWARD)
	await _pause(0.5)
	_check(Apartments.state_of(id)["occupant"] == "dead", "and it can be the end of her")
	await _leave()
	await _enter(id)
	_check((_loader.interior() as ApartmentInterior).occupant == null, "she's gone when you come back")
	await _leave()


## Everything's reachable: you fit between the front door and each box, the
## tenant and the other room.
func _check_rooms() -> void:
	for entry in FlatTenants.UNITS:
		var id: String = entry["id"]
		var flat := await _enter(id)
		await physics_frame
		await physics_frame
		var open := _floor_from(flat, Vector3(0.0, 0.0, -1.7))
		_check(_near(open, Vector3(FlatSideRooms.RIGHT - 0.5, 0.0, -3.7), 0.4), "%s: you can get into the other room" % id)
		for key: String in entry["stashes"]:
			_check(_near(open, ApartmentInterior.STASH_SPOTS[key], 1.35), "%s: you can reach the %s" % [id, key])
		if flat.occupant:
			flat.occupant.collision_layer = 0
			_check(_near(open, flat.to_local(flat.occupant.global_position), 0.9), "%s: you can reach %s" % [id, flat.occupant.display_name])
			var spots: Array = FlatTenants.HOME_SPOTS[entry["occupant"]]
			_check(_free(flat, spots[0], [flat.occupant.get_rid()]), "%s: they aren't stood in the furniture" % id)
			if spots[2] != Vector3.INF:
				_check(_free(flat, spots[2], [flat.occupant.get_rid()]), "%s: nor do they hide in it" % id)
		await _leave()


## Steps of floor you can walk to from `start`, in the flat's space.
func _floor_from(flat: Node3D, start: Vector3) -> Dictionary:
	const STEP := 0.2
	var skip: Array[RID] = [(_player as CollisionObject3D).get_rid()]
	if (flat as ApartmentInterior).occupant:
		skip.append((flat as ApartmentInterior).occupant.get_rid())
	var found := {}
	var queue: Array[Vector2i] = [Vector2i(roundi(start.x / STEP), roundi(start.z / STEP))]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		if found.has(cell):
			continue
		var at := Vector3(cell.x * STEP, 0.0, cell.y * STEP)
		if at.x < FlatSideRooms.LEFT or at.x > ApartmentInterior.HALF_WIDTH or at.z > 0.0 or at.z < -ApartmentInterior.DEPTH or not _free(flat, at, skip):
			continue
		found[cell] = at
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			queue.append(cell + step)
	return found


func _free(flat: Node3D, at: Vector3, skip: Array[RID]) -> bool:
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.transform = Transform3D(Basis.IDENTITY, flat.to_global(at + Vector3.UP * 0.95))
	query.collision_mask = 1
	query.exclude = skip
	return flat.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _near(open: Dictionary, spot: Vector3, reach: float) -> bool:
	for at: Vector3 in open.values():
		if Vector2(at.x - spot.x, at.z - spot.z).length() < reach:
			return true
	return false


func _door(id: String) -> ApartmentDoor:
	return current_scene.get_node_or_null("Megablock/FirstFloorFlats/Door" + id.replace("-", "_")) as ApartmentDoor


func _knock(id: String) -> void:
	DoorMenu.open_for(_door(id), _player)
	var menu := get_first_node_in_group(DoorMenu.GROUP) as DoorMenu
	menu._do_knock()
	menu.close()


func _enter(id: String) -> ApartmentInterior:
	_door(id).enter()
	await _settled(Apartments.area_name(id))
	return _loader.interior() as ApartmentInterior


func _leave() -> void:
	_loader.travel("megablock")
	await _settled("megablock")


func _settled(area: String) -> void:
	var started := Time.get_ticks_msec()
	while _loader.current != area or _loader.is_busy():
		if Time.get_ticks_msec() - started > LIMIT * 1000.0:
			_check(false, "got to %s" % area)
			return
		await process_frame


func _pause(seconds: float) -> void:
	await create_timer(seconds).timeout


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAILED: ", what)


# --- Pictures ----------------------------------------------------------------

func _take_shots() -> void:
	DirAccess.make_dir_recursive_absolute(_shots)
	var camera := Camera3D.new()
	camera.fov = 78.0
	current_scene.add_child(camera)
	for hud in current_scene.find_children("*", "CanvasLayer", true, false):
		(hud as CanvasLayer).visible = false
	if _only.is_empty() or "gallery" in _only:
		for side in [0, 2, 3]:
			for x: float in [-13.0, 11.0]:
				var frame := Megablock.side_frame(side)
				var away := signf(x)
				_player.global_position = frame * Vector3(x, FirstFloor.FLOOR_Y + 0.1, 19.0)
				camera.global_position = frame * Vector3(x - away * 4.0, FirstFloor.FLOOR_Y + 1.7, 18.6)
				camera.look_at(frame * Vector3(x + away * 2.0, FirstFloor.FLOOR_Y + 1.3, 20.6))
				await _snap(camera, "gallery-%d-%d" % [side, int(x)])
	if "doors" in _only:
		await _shoot_doors(camera)
	for entry in Apartments.units():
		var id: String = entry["id"]
		if (not _only.is_empty() and not id in _only) or int(entry["lock"]) == 0:
			continue
		if entry.get("welcome", false):
			_knock(id)
		var flat := await _enter(id)
		await _pause(0.4)
		var views: Array = [["main", Vector3(1.1, 1.7, -0.35), Vector3(-0.5, 1.05, -5.0)], ["side", Vector3(-3.1, 1.7, -2.0), Vector3(-5.0, 0.95, -5.6)], ["back", Vector3(-3.4, 1.7, -4.3), Vector3(-4.9, 1.2, -1.5)], ["door", Vector3(0.2, 1.7, -4.4), Vector3(-0.1, 1.3, 0.0)]]
		if not (entry["room"] as Dictionary).has("side"):
			views = [views[0], views[3]]
		for view: Array in views:
			_player.global_position = flat.to_global(Vector3(1.6, 0.1, -0.9) if view[0] != "main" else Vector3(-1.9, 0.1, -3.4))
			camera.global_position = flat.to_global(view[1])
			camera.look_at(flat.to_global(view[2]))
			await _snap(camera, "%s-%s" % [id, view[0]])
		await _leave()


## Every door on the floor from across the gallery, name plate and all.
func _shoot_doors(camera: Camera3D) -> void:
	for entry in Apartments.units():
		var frame := Megablock.side_frame(Apartments.side_of(entry))
		var x: float = entry["x"]
		_player.global_position = frame * Vector3(x, FirstFloor.FLOOR_Y + 0.1, 18.4)
		camera.global_position = frame * Vector3(x + 0.3, FirstFloor.FLOOR_Y + 1.6, 18.5)
		camera.look_at(frame * Vector3(x + 0.3, FirstFloor.FLOOR_Y + 1.5, 21.2))
		await _snap(camera, "door-%s" % entry["id"])


func _snap(camera: Camera3D, file: String) -> void:
	_player.visible = false
	camera.make_current()
	for hud in current_scene.find_children("*", "CanvasLayer", true, false):
		(hud as CanvasLayer).visible = false
	RenderingServer.render_loop_enabled = true
	for i in 6:
		camera.make_current()
		await process_frame
	RenderingServer.render_loop_enabled = false
	root.get_texture().get_image().save_jpg(_shots.path_join(file + ".jpg"), 0.9)

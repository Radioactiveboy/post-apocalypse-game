class_name Nameplates
extends CanvasLayer
## Hangs a Nameplate over everyone worth reading: people you walk up to get a
## small tag, anyone fighting you gets a threat plate with their health on it.
## One of these serves the whole game, interiors included; call bind() with
## the player.
##
## Anyone in GROUP is considered. They need nameplate_info(), returning:
##   "title"     what to call them.
##   "detail"    a small line under it.
##   "faction"   a key of Nameplate.FACTIONS.
##   "tag"       false to stay unmarked until there's a fight (an ambusher).
##   "height"    where its head is (m), for a creature with no CharacterModel.
##   "fighting", "down", "health" (0 to 1), "level" (see EnemyLevel;
##   the skulls are how far it is above the player's).
##   "after_you" false if it's somebody else they're fighting.
## and a child called "Model" (CharacterModel), whose head the plate follows.
##
## You have to be close to see how a fight's going: PLATE_RANGE if it's you
## they're fighting, RESULT_RANGE if it isn't.
##
## Whoever's fighting you out of view keeps their plate, pinned to the edge of the screen
## with a chevron towards them. Plates never overlap: the nearest person's
## stays put and the others stack above it.

const GROUP := "nameplates"
## Tags unfold inside this many metres, and fold again a little further out.
const TAG_RANGE := 6.5
const TAG_RANGE_OUT := 7.5
## Further for someone speaking, so you can see who said that (OverheardLines).
const SPEAKING_RANGE := 12.0
## At most this many tags at once, nearest first, so a crowd stays readable.
const MAX_TAGS := 4
## Threat plates show inside this, on whoever's fighting you, and inside the
## other on people fighting each other, or down.
const PLATE_RANGE := 14.0
const RESULT_RANGE := 7.0
## Further out than they come in, so they don't flicker at the edge.
const RANGE_SLACK := 1.15
## How long a threat plate stays after a fight breaks off.
const LINGER := 2.0
## Clear of the head (m).
const HEAD_ROOM := 0.3
const FALLBACK_HEAD := 1.7
## Seconds between checks for walls in the way.
const SIGHT_INTERVAL := 0.15
## Threat plates of people behind a wall.
const HIDDEN_ALPHA := 0.45
const MARGIN := 16.0
## The bio-monitor card's corner, which plates keep out of.
const CARD_CORNER := Vector2(376.0, 172.0)
## The time at the top centre (HiveClockDisplay), likewise.
const CLOCK_SIZE := Vector2(140.0, 62.0)
const STACK_GAP := 6.0

var _player: Node3D
## Node3D -> {"plate", "head" (bone index), "skeleton", "seen", "at", "linger", "alpha"}
var _entries := {}
var _sight_in := 0.0


func _ready() -> void:
	# Under the HUD, over the world and its screen effects.
	layer = 0


func bind(player: Node3D) -> void:
	_player = player


func _physics_process(delta: float) -> void:
	_sight_in -= delta
	if _sight_in > 0.0:
		return
	_sight_in = SIGHT_INTERVAL
	var camera := get_viewport().get_camera_3d()
	if camera == null or _player == null:
		return
	for target: Variant in _entries:
		if is_instance_valid(target):
			_entries[target]["seen"] = _in_sight(camera, target, _entries[target])


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_instance_valid(_player):
		return
	_forget_gone()
	var focus := _focused_person()
	var busy: bool = _player.get("input_locked") or _player.get("stats").dead
	var player_level: int = _player.get("progression").level
	var fights: Array = []
	var tags: Array = []
	for node in get_tree().get_nodes_in_group(GROUP):
		var target := node as Node3D
		var distance := target.global_position.distance_to(_player.global_position)
		var known := _entries.has(target)
		if not known and (distance > 40.0 or not target.is_visible_in_tree()):
			continue
		var info: Dictionary = target.call("nameplate_info")
		if info.has("level"):
			info["threat"] = EnemyLevel.skulls(info["level"], player_level)
		var speaking := distance < SPEAKING_RANGE and OverheardLines.is_speaking(target)
		var in_range := speaking or distance < (TAG_RANGE_OUT if known else TAG_RANGE)
		var after_you: bool = info.get("after_you", true)
		var down: bool = info.get("down", false)
		var reach := (PLATE_RANGE if after_you and not down else RESULT_RANGE) * (RANGE_SLACK if known else 1.0)
		var fighting: bool = info.get("fighting", false) and (known or distance < reach)
		if not known and not fighting and (not in_range or info.get("down", false) or not info.get("tag", true)):
			continue
		var entry := _entry(target)
		if fighting:
			entry["after_you"] = after_you
			entry["linger"] = LINGER
			entry["fought"] = true
		else:
			entry["linger"] = maxf(entry["linger"] - delta, 0.0)
		var after_fight: bool = entry["fought"] and entry["linger"] > 0.0
		# Broken off but not over: hold the threat plate up a moment.
		if after_fight and not down:
			info["fighting"] = true
		var plate: Nameplate = entry["plate"]
		plate.show_info(info, target == focus)
		plate.speaking = speaking
		entry["height"] = info.get("height", FALLBACK_HEAD)
		var row := {"target": target, "entry": entry, "distance": distance}
		if not target.is_visible_in_tree():
			plate.set_wanted(false)
		elif down:
			plate.set_wanted(entry["fought"] and distance < reach and not plate.is_finished())
			fights.append(row)
		elif fighting or after_fight:
			plate.set_wanted(distance < reach and (entry["after_you"] or entry["seen"]))
			fights.append(row)
		else:
			entry["fought"] = false
			tags.append(row)
			row["wanted"] = in_range and not busy and info.get("tag", true) and (entry["seen"] or target == focus)
	var by_distance := func(a: Dictionary, b: Dictionary) -> bool: return a["distance"] < b["distance"]
	fights.sort_custom(by_distance)
	tags.sort_custom(by_distance)
	var shown := 0
	for row: Dictionary in tags:
		var wanted: bool = row["wanted"] and shown < MAX_TAGS and not camera.is_position_behind(row["target"].global_position)
		row["entry"]["plate"].set_wanted(wanted)
		if wanted:
			shown += 1
	var clock_left := (get_viewport().get_visible_rect().size.x - CLOCK_SIZE.x) / 2.0
	var placed: Array[Rect2] = [Rect2(Vector2.ZERO, CARD_CORNER), Rect2(Vector2(clock_left, 0.0), CLOCK_SIZE)]
	for row: Dictionary in fights + tags:
		_place(camera, row["target"], row["entry"], fights.has(row) and row["entry"]["after_you"], placed, delta)


# --- Who ------------------------------------------------------------------------

func _entry(target: Node3D) -> Dictionary:
	if _entries.has(target):
		return _entries[target]
	var plate := Nameplate.new()
	plate.visible = false
	add_child(plate)
	var model := target.get_node_or_null("Model") as CharacterModel
	var skeleton := model.get_skeleton() if model else null
	_entries[target] = {
		"plate": plate, "height": FALLBACK_HEAD, "skeleton": skeleton, "head": _head_bone(skeleton),
		"seen": false, "at": Vector3.INF, "linger": 0.0, "fought": false, "after_you": true, "alpha": 1.0,
	}
	return _entries[target]


func _forget_gone() -> void:
	for target: Variant in _entries.keys():
		var plate: Nameplate = _entries[target]["plate"]
		if not is_instance_valid(target) or not (target as Node).is_inside_tree():
			plate.queue_free()
			_entries.erase(target)
		elif plate.is_gone() and _entries[target]["linger"] <= 0.0 and (target as Node3D).global_position.distance_to(_player.global_position) > TAG_RANGE_OUT:
			plate.queue_free()
			_entries.erase(target)


## Whoever the interact key would talk to.
func _focused_person() -> Node3D:
	var area: Node = _player.call("focus_target")
	return area.get_parent() as Node3D if area else null


static func _head_bone(skeleton: Skeleton3D) -> int:
	if skeleton == null:
		return -1
	for bone in skeleton.get_bone_count():
		if skeleton.get_bone_name(bone).to_lower() == "head":
			return bone
	return -1


## No wall between the camera and their head. People in the way don't count.
func _in_sight(camera: Camera3D, target: Node3D, entry: Dictionary) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, _head_position(target, entry), 1)
	var exclude: Array[RID] = []
	for attempt in 4:
		ray.exclude = exclude
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty():
			return true
		if not hit["collider"] is CharacterBody3D:
			return false
		exclude.append(hit["rid"])
	return true


# --- Where ----------------------------------------------------------------------

func _head_position(target: Node3D, entry: Dictionary) -> Vector3:
	var skeleton: Variant = entry["skeleton"]
	if is_instance_valid(skeleton) and entry["head"] >= 0:
		return (skeleton as Skeleton3D).global_transform * (skeleton as Skeleton3D).get_bone_global_pose(entry["head"]).origin
	return target.global_position + Vector3.UP * entry["height"]


func _place(camera: Camera3D, target: Node3D, entry: Dictionary, threat: bool, placed: Array[Rect2], delta: float) -> void:
	var plate: Nameplate = entry["plate"]
	if plate.is_gone():
		plate.visible = false
		entry["at"] = Vector3.INF
		return
	# Follows the head, a touch behind, so breathing and footwork don't jitter it.
	var head := _head_position(target, entry) + Vector3.UP * HEAD_ROOM
	var at: Vector3 = entry["at"]
	at = head if at == Vector3.INF or at.distance_to(head) > 2.0 else at.lerp(head, 1.0 - exp(-14.0 * delta))
	entry["at"] = at

	var view := get_viewport().get_visible_rect().size
	var behind := camera.is_position_behind(at)
	var point := camera.unproject_position(at)
	var bounds := plate.bounds
	var away := Vector2.ZERO
	if threat and (behind or point.x < 0.0 or point.x > view.x or point.y > view.y + 60.0):
		# Out of view: pinned to the side they're on.
		var side := signf(camera.global_basis.x.dot(at - camera.global_position))
		away = Vector2(side if side != 0.0 else 1.0, 0.0)
		point = Vector2(view.x if away.x > 0.0 else 0.0, view.y * 0.5)
		point.x += -bounds.end.x - 44.0 if away.x > 0.0 else -bounds.position.x + 44.0
	elif behind:
		plate.visible = false
		return
	plate.off_screen = away

	if threat:
		point.x = clampf(point.x, MARGIN - bounds.position.x, view.x - MARGIN - bounds.end.x)
		point.y = clampf(point.y, bounds.size.y + MARGIN, view.y - MARGIN)
	var rect := Rect2(point + bounds.position, bounds.size)
	rect = _find_room(rect, placed)
	placed.append(rect)
	plate.position = (rect.position - bounds.position).round()
	plate.visible = true
	var alpha := HIDDEN_ALPHA if threat and away == Vector2.ZERO and not entry["seen"] else 1.0
	entry["alpha"] = move_toward(entry["alpha"], alpha, delta * 4.0)
	plate.modulate.a = entry["alpha"]


## The nearest free place above `rect`, or below it if the top's full.
func _find_room(rect: Rect2, placed: Array[Rect2]) -> Rect2:
	for direction: float in [-1.0, 1.0]:
		var spot := rect
		for attempt in placed.size() + 1:
			var blocker := Rect2()
			for other in placed:
				if other.grow(STACK_GAP / 2.0).intersects(spot):
					blocker = other
					break
			if not blocker.has_area():
				if spot.position.y >= 0.0:
					return spot
				break
			spot.position.y = blocker.position.y - spot.size.y - STACK_GAP if direction < 0.0 else blocker.end.y + STACK_GAP
	return rect

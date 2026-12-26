class_name NightThug
extends Thug
## One of the local thugs, nobody's gang, who come out on the concourses once
## the curfew shutters are down (NightProwlers). The back-alley thug's
## fighting brain and look, but instead of lurking round a corner he walks a
## beat, `patrol`, a loop of points round `home`, stopping now and then to
## look about. He jumps the player when he sees them: anywhere close, or
## further off if they're in front of him and in the open. After giving up
## on someone he leaves them be for a few seconds before he'll start again.
##
## Some go about in twos: one has the other for his `leader` and keeps beside
## him. Start on one of a `pack` and they all come.

## He spots the player up to this far away in front of him, and this close
## from any side. Less if they're crouched (Crouch.visibility()).
const SIGHT := 12.0
const NEAR_SIGHT := 3.5
## Cosine of half his field of view.
const VIEW_COS := 0.35
## Seconds after giving up before he'll go for the player again.
const CALM_TIME := 6.0
## Pause at each point on his beat.
const PAUSE := Vector2(1.5, 4.0)
## Trying to reach one point this long, he gives up on it for the next.
const POINT_TIMEOUT := 15.0
## Tougher than the alley thug: each comes out at a level in this range.
const LEVELS := Vector2i(3, 6)
const NIGHT_LOOT := {"scrap": 1, "kaff_can": 1}
## A leader's mate keeps this near him, and hurries if he's further than HURRY.
const BESIDE := 1.7
const HURRY := 4.5
## They come to each other's help from this far.
const EARSHOT := 16.0
const NIGHT_BODY := "Some thug or other, sprawled where the lamps don't reach. No colours, no crew worth the name. Came out after the shutters went down and won't be going home."
const NIGHT_AMBUSH_LINES: Array[String] = ["Curfew, rat. Nobody's coming.", "Lights are down. You're mine.", "Should be in your hab.", "Out late with full pockets? Lovely."]
const NIGHT_WIN_LINES: Array[String] = ["Curfew's curfew.", "Should've stayed home."]

## The beat he walks, in world space.
var patrol: Array[Vector3] = []
## Whose beat it is, if he's only keeping him company.
var leader: NightThug
## Everyone he's out with (himself too, or empty).
var pack: Array[NightThug] = []

var _point := 0
var _pause := 0.0
var _on_point := 0.0
var _calm := 0.0
var _heading := Vector3.FORWARD


func _init() -> void:
	display_name = "Curfew thug"
	level = randi_range(LEVELS.x, LEVELS.y)
	body_description = NIGHT_BODY
	loot = NIGHT_LOOT
	ambush_lines = NIGHT_AMBUSH_LINES
	win_lines = NIGHT_WIN_LINES
	look = ThugLook.random()


func _ready() -> void:
	super._ready()
	# They go about together, and don't stand inside each other.
	collision_mask = 1 | 2


## Something nobody in `others` has on. Before he's added.
func dress_unlike(others: Array) -> void:
	look = ThugLook.random(others.filter(func(other: Thug) -> bool: return other != null and is_instance_valid(other)).map(func(other: Thug) -> Dictionary: return other.look))


## There's a fresh crew every night, so they aren't saved.
func save_key() -> String:
	return ""


## Back to the start of his beat, calm (NightProwlers, when he's sent out).
func reset_to_home() -> void:
	global_position = home
	velocity = Vector3.ZERO
	state = State.LURK
	_point = 0
	_pause = 0.0
	_on_point = 0.0
	_calm = 0.0
	_model.snap_facing(lurk_facing)
	_heading = lurk_facing


func _lurk() -> Vector3:
	var delta := get_physics_process_delta_time()
	_calm = maxf(_calm - delta, 0.0)
	if _spots_player():
		_start_chase()
		return Vector3.ZERO
	if leader and is_instance_valid(leader) and leader.is_visible_in_tree() and leader.state != State.DOWN:
		return _keep_up(delta)
	if patrol.is_empty():
		return Vector3.ZERO
	if _pause > 0.0:
		_pause -= delta
		return Vector3.ZERO
	var target := _snapped(patrol[_point])
	_on_point += delta
	if _flat(target - global_position).length() < 0.6 or _on_point > POINT_TIMEOUT:
		_point = (_point + 1) % patrol.size()
		_on_point = 0.0
		_pause = randf_range(PAUSE.x, PAUSE.y)
		return Vector3.ZERO
	var heading := _path_direction(target)
	if heading != Vector3.ZERO:
		_heading = heading
		_model.face_direction(heading, delta)
	return heading * WALK_SPEED


## Beside whoever he's out with.
func _keep_up(delta: float) -> Vector3:
	var gap := _flat(leader.global_position - global_position).length()
	if gap < BESIDE:
		_model.face_direction(leader._heading, delta * 0.5)
		return Vector3.ZERO
	var heading := _path_direction(leader.global_position)
	if heading == Vector3.ZERO:
		return Vector3.ZERO
	_heading = heading
	_model.face_direction(heading, delta)
	return heading * WALK_SPEED * (1.8 if gap > HURRY else 1.1)


## Whoever he's after, the rest of them are too.
func _engage() -> void:
	var fresh := not _engaged
	super()
	if not fresh:
		return
	for other in pack:
		if other == self or not is_instance_valid(other) or other.is_brawling() or not other.is_visible_in_tree():
			continue
		if other.global_position.distance_to(global_position) > EARSHOT:
			continue
		if _quarry:
			other.go_for(_player)
		else:
			other.provoke()


## Walking back to his beat is just walking his beat.
func _return_home(_delta: float) -> Vector3:
	state = State.LURK
	return _lurk()


func _disengage() -> void:
	super()
	_calm = CALM_TIME


func _spots_player() -> bool:
	if _calm > 0.0 or not _player_alive():
		return false
	var to_player := _flat(_player.global_position - global_position)
	var distance := to_player.length()
	var seen := Crouch.visibility(_player)
	if distance > SIGHT * seen or _flat(_player.global_position - home).length() > LEASH - 2.0:
		return false
	if absf(_player.global_position.y - global_position.y) > 2.5:
		return false
	if distance > NEAR_SIGHT * seen * seen and _heading.dot(to_player / distance) < VIEW_COS:
		return false
	return _can_see_player()


## The nearest point to `point` on his navigation mesh, once it's baked.
func _snapped(point: Vector3) -> Vector3:
	var map := navigation_map()
	if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0:
		return NavigationServer3D.map_get_closest_point(map, point)
	return point

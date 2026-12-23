class_name NightThug
extends Thug
## One of the Kronos Kings' night crew, who come out on the concourses once
## the curfew shutters are down (NightProwlers). The back-alley thug's
## fighting brain and look, but instead of lurking round a corner he walks a
## beat, `patrol`, a loop of points round `home`, stopping now and then to
## look about. He jumps the player when he sees them: anywhere close, or
## further off if they're in front of him and in the open. After giving up
## on someone he leaves them be for a few seconds before he'll start again.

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
const NIGHT_BODY := "One of the Kings' night crew, sprawled where the lamps don't reach. Came out after the shutters went down and won't be going home."
const NIGHT_AMBUSH_LINES: Array[String] = ["Curfew, rat. Nobody's coming.", "Lights are down. You're mine.", "Should be in your hab.", "Night toll. Pay up."]
const NIGHT_WIN_LINES: Array[String] = ["Curfew's curfew.", "Should've stayed home."]

## The beat he walks, in world space.
var patrol: Array[Vector3] = []

var _point := 0
var _pause := 0.0
var _on_point := 0.0
var _calm := 0.0
var _heading := Vector3.FORWARD


func _init() -> void:
	display_name = "Kings night crew"
	faction = "kronos_kings"
	level = randi_range(LEVELS.x, LEVELS.y)
	body_description = NIGHT_BODY
	loot = NIGHT_LOOT
	ambush_lines = NIGHT_AMBUSH_LINES
	win_lines = NIGHT_WIN_LINES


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

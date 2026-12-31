class_name FirstPerson
extends Node
## The player seen from their own eyes, for whoever has chosen it
## (GameSettings.first_person: V, or Options). The camera goes to where the
## eyes really are, through every punch, crouch and stagger, so what shows is
## the survivor's own body, sleeves, fists and gun. The head's tucked away
## (HeadTuck) while the view is inside it, and something else casts its shadow.
##
## The player's own camera still works out the view over the shoulder, and
## place() moves it in from there, so changing over slides in and out. Dying,
## being knocked out, and anything with a camera of its own (a conversation, the
## MoraDoc's chair) are seen from outside, head and all.

## Seconds to change over.
const CHANGE_TIME := 0.22
## So near to being all the way in, the head would be in the way.
const INSIDE := 0.8
## How quickly the eyes settle where the head goes (per second), when it's this
## near and this far from them (m): a boxer's bounce or a stride hardly shows,
## or it'd turn your stomach, but they go all the way with a punch or a crouch.
const SETTLE := Vector2(2.5, 16.0)
const SETTLE_FROM := Vector2(0.05, 0.2)
## The furthest the eyes lean out from the middle of the body (m), and the room
## they keep from a wall and from what's overhead.
const LEAN := 0.42
const WALL_GAP := 0.16
const HEADROOM := 0.1
const LOWEST := 0.3
## A roll's seen as a dip this low (m), without the somersault.
const ROLL_LOW := 0.75
## The body's out of sight till it's turned back at least this near the view
## after a roll (radians).
const ROLLED_BACK := deg_to_rad(40.0)
## While something else has the player's hands (a pickaxe, a valve) the view
## turns with the body, this quickly (per second).
const FOLLOW := 7.0
## The body lags this far behind a quick turn at most (radians).
const LAG := deg_to_rad(35.0)
## Something to use behind you counts as this many times further off.
const BEHIND := 5.0
## Behind a raised guard the eyes sit back this far (m), or a fist at the cheek
## would be all there is to see. Not looking down, over their own neck.
const GUARD_BACK := 0.15
## How far up a gun's kept between shots, to be in view (Gun.carried_up).
const GUN_UP := 0.8
const WORLD_MASK := 1

var _player: CharacterBody3D
var _model: CharacterModel
var _camera: Camera3D
var _pivot: Node3D
var _tuck: HeadTuck
var _dot: Control
var _in := 0.0
var _eyes := Vector3.INF
## Which way the body last faced with nothing else in charge of it.
var _free_yaw := 0.0
var _rolling := false


func bind(player: CharacterBody3D, model: CharacterModel, camera: Camera3D, pivot: Node3D) -> void:
	_player = player
	_model = model
	_camera = camera
	_pivot = pivot
	_in = 1.0 if GameSettings.first_person else 0.0
	var skeleton := model.get_skeleton()
	if skeleton:
		_tuck = HeadTuck.new()
		_tuck.name = "HeadTuck"
		if _tuck.setup(skeleton, model):
			skeleton.add_child(_tuck)
		else:
			_tuck.free()
			_tuck = null
	_build_dot()


## Seeing through their own eyes, or on the way there.
func is_on() -> bool:
	return GameSettings.first_person and _tuck != null and not _is_down()


## All the way in: nothing of the view over the shoulder's left.
func is_inside() -> bool:
	return _in >= 1.0


## Every physics frame, once the body has been moved and the camera put over
## the shoulder: brings it in to the eyes. `roll` is how far through a roll
## they are, 0 to 1, or below 0 when they aren't.
func place(delta: float, roll: float) -> void:
	_in = move_toward(_in, 1.0 if is_on() else 0.0, delta / CHANGE_TIME)
	_rolling = roll >= 0.0 or (_rolling and _off_view() > ROLLED_BACK)
	if _in > 0.0 and _tuck:
		var goal := _find_eyes(roll)
		if _eyes == Vector3.INF:
			_eyes = goal
		var pace := lerpf(SETTLE.x, SETTLE.y, smoothstep(SETTLE_FROM.x, SETTLE_FROM.y, _eyes.distance_to(goal)))
		_eyes = _eyes.lerp(goal, 1.0 - exp(-pace * delta))
		var eye := _clear_of_walls(_eyes.rotated(Vector3.UP, _pivot.global_rotation.y))
		_camera.global_position = _camera.global_position.lerp(eye, smoothstep(0.0, 1.0, _in))
	else:
		_eyes = Vector3.INF
	_turn_with_body(delta)


func _process(_delta: float) -> void:
	if _tuck == null:
		return
	var inside := _in > INSIDE and _camera.is_current()
	_tuck.tucked = inside
	_camera.set_cull_mask_value(CharacterModel.PLAYER_LAYER_NUMBER, not (inside and _rolling))
	_dot.visible = inside and not _player.get("input_locked") and (_player.get("gun") as Gun).gun == ""


## Keeps the body behind the view. In a hurry it lags, but never so far that
## you'd see down your own back.
func face_view(delta: float) -> void:
	var ahead := -_pivot.global_basis.z
	_model.face_direction(ahead, delta * 1.8)
	if _rolling:
		return
	var view := atan2(-ahead.x, -ahead.z)
	var off := angle_difference(view, _model.rotation.y)
	if absf(off) > LAG:
		_model.rotation.y = view + clampf(off, -LAG, LAG)


## How much further off something at `at` seems for not being looked at: 1
## straight ahead, up to BEHIND.
func out_of_sight(at: Vector3) -> float:
	var away := at - _player.global_position
	away.y = 0.0
	if away.length_squared() < 0.04:
		return 1.0
	var ahead := -_pivot.global_basis.z
	return remap(ahead.dot(away.normalized()), 1.0, -1.0, 1.0, BEHIND)


## Where the eyes should be from the player's feet, with the view ahead along
## -Z: the body may be a step behind it.
func _find_eyes(roll: float) -> Vector3:
	var local := _tuck.eyes
	var eyes := Vector3(local.x, 0.0, local.z).limit_length(LEAN)
	if _player.call("is_blocking"):
		eyes.z += GUARD_BACK * smoothstep(-0.7, -0.25, _camera.global_rotation.x)
	eyes.y = local.y
	if roll >= 0.0:
		eyes = Vector3(0.0, lerpf(HeadTuck.STANDING, ROLL_LOW, sin(clampf(roll, 0.0, 1.0) * PI)), 0.0)
	elif _rolling:
		eyes = Vector3(0.0, eyes.y, 0.0)
	return eyes


func _clear_of_walls(eyes: Vector3) -> Vector3:
	var space := _player.get_world_3d().direct_space_state
	var exclude: Array[RID] = [_player.get_rid()]
	var feet := _player.global_position
	var low := feet + Vector3.UP * minf(LOWEST, eyes.y)
	var top := feet + Vector3.UP * eyes.y
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(low, top + Vector3.UP * HEADROOM, WORLD_MASK, exclude))
	if hit:
		top.y = maxf(hit.position.y - HEADROOM, low.y)
	var out := Vector3(eyes.x, 0.0, eyes.z)
	if out.length() < 0.01:
		return top
	hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + out + out.normalized() * WALL_GAP, WORLD_MASK, exclude))
	if hit:
		out = out.normalized() * maxf(top.distance_to(hit.position) - WALL_GAP, 0.0)
	return top + out


## Something else has turned the body (a pickaxe to its seam, somebody talking
## to them): the view goes round with it.
func _turn_with_body(delta: float) -> void:
	if not _player.get("input_locked"):
		_free_yaw = _model.rotation.y
	elif is_on() and absf(angle_difference(_free_yaw, _model.rotation.y)) > 0.02:
		_pivot.rotation.y = lerp_angle(_pivot.rotation.y, _model.rotation.y, 1.0 - exp(-FOLLOW * delta))


func _off_view() -> float:
	return absf(angle_difference(_pivot.rotation.y, _model.rotation.y))


func _is_down() -> bool:
	return (_player.get("stats") as SurvivalStats).dead or Reactions.is_down(_player)


## A dot in the middle of the view, to steady it and to aim a fist by. A gun
## has sights of its own (GunSight).
func _build_dot() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	_dot = Control.new()
	_dot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.visible = false
	_dot.draw.connect(func() -> void:
		_dot.draw_circle(_dot.size / 2.0, 3.0, Color(0.0, 0.0, 0.0, 0.35))
		_dot.draw_circle(_dot.size / 2.0, 1.8, Color(0.93, 0.96, 0.88, 0.6)))
	layer.add_child(_dot)

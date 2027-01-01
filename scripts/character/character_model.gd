class_name CharacterModel
extends Node3D
## The visible body of a character, kept separate from movement and physics so
## the same code drives the player and every NPC.
##
## Point `model_path` at a rigged humanoid .glb (see docs/characters.md). Its
## AnimationPlayer is found automatically and locomotion clips are picked by
## name, so models from MPFB/MakeHuman, Mixamo, Quaternius or Character Creator
## all work as long as their clips are called something like Idle/Walk/Run/Jump.
## With no model file present, a plain capsule stands in.

const IDLE_NAMES: Array[String] = ["idle", "idle_loop", "standing idle"]
const WALK_NAMES: Array[String] = ["walk", "walk_loop", "walking", "walk_fwd_loop"]
const RUN_NAMES: Array[String] = ["run", "jog_fwd_loop", "sprint", "sprint_loop", "running"]
const AIR_NAMES: Array[String] = ["jump", "jump_loop", "fall", "falling", "jump_idle"]
const JUMP_NAMES: Array[String] = ["jump_start", "jumpstart"]
const LAND_NAMES: Array[String] = ["jump_land", "land", "landing"]
## One-shot actions (play_action), by key -> accepted clip names.
const ACTION_NAMES := {
	"punch_jab": ["punch_jab", "jab"],
	"punch_cross": ["punch_cross", "cross", "punch"],
	"punch_hook": ["punch_hook"],
	"punch_haymaker": ["punch_haymaker"],
	"punch_uppercut": ["punch_uppercut"],
	"punch_body": ["punch_body"],
	"punch_body_cross": ["punch_body_cross"],
	"kick_front": ["kick_front"],
	"hit": ["hit", "hit_chest", "hit_reaction"],
	"death": ["death", "death01", "dying"],
}
## Blend into a punch quickly so it reads as a snap, not a wind-up.
const ACTION_BLEND := 0.08
const BLEND_TIME := 0.2
## Ground speed (m/s) each clip was animated for. Playback is sped up or slowed
## down to match the character's real speed, so the feet don't skate. Measured
## from the root motion of Quaternius' clips, scaled to the survivor's legs.
const CLIP_SPEEDS := {"walk": 1.12, "run": 5.4}
## Everyday movement from real motion capture (tools/character/mocap_clips.py),
## shared by every character on the survivor's skeleton. Its Idle, Walk, Jog
## and Run replace the model's own; the rest are there for use_clip().
const MOTION_PATH := "res://assets/characters/motion.glb"
## Ground speed (m/s) each motion clip was captured at, as mocap_clips.py
## prints them.
const MOTION_SPEEDS := {
	"Walk": 1.26, "Walk_Casual": 1.18, "Jog": 4.02, "Run": 6.79, "Walk_Left": 0.49, "Walk_Right": 0.71, "Walk_Back": 0.75,
	"Jog_Left": 1.54, "Jog_Right": 1.33, "Jog_Back": 1.36,
	# Personal walks (npc_clips.glb, tools/character/npc_motion.py).
	"Walk_Stick": 0.71, "Walk_Heavy": 1.04, "Walk_Strut": 0.61, "Walk_Limp": 0.75, "Walk_Weary": 0.7, "Walk_Drunk": 1.0,
	"Walk_Rushed": 2.21, "Walk_Proud": 1.24, "Walk_Pockets": 1.01, "Walk_Hands_Behind": 1.04, "Walk_Stiff": 0.76, "Walk_Easy": 1.0,
	"Walk_Swagger": 0.66, "Walk_Cool": 0.92, "Walk_Carry": 1.04,
}
## Which way each stride goes: X to the character's right, Y ahead.
const STRIDES := {
	"walk": Vector2(0.0, 1.0), "jog": Vector2(0.0, 1.0), "run": Vector2(0.0, 1.0),
	"walk_left": Vector2(-1.0, 0.0), "walk_right": Vector2(1.0, 0.0), "walk_back": Vector2(0.0, -1.0),
	"jog_left": Vector2(-1.0, 0.0), "jog_right": Vector2(1.0, 0.0), "jog_back": Vector2(0.0, -1.0),
}
## The slowest and the fastest strides all the way round, in order: between
## them the blend space can match a speed exactly.
const INNER_RING: Array[String] = ["walk", "walk_right", "walk_back", "walk_left"]
const OUTER_RING: Array[String] = ["run", "jog_right", "jog_back", "jog_left"]
## Heading off by less than this (radians) from where they face, they just walk
## forwards: slow, and at a run, where nobody goes sideways.
const FORWARD_CONE := deg_to_rad(15.0)
const FORWARD_CONE_FAST := deg_to_rad(60.0)
## How quickly the strides swing round to a new direction (per second).
const STEER := 10.0
## Turning on the spot, they step round: from and fully at these speeds, and
## how fast each clip turns (radians a second, as mocap_clips.py prints).
const TURN_START := deg_to_rad(25.0)
const TURN_FULL := deg_to_rad(70.0)
const TURN_CLIP_SPEEDS := {"turn_left": deg_to_rad(71.0), "turn_right": deg_to_rad(66.0)}
## As fast as anyone turns to face something (radians a second).
const TURN_LIMIT := deg_to_rad(420.0)
const MIN_PLAYBACK := 0.7
const MAX_PLAYBACK := 2.0
## Standing blends into striding between these speeds (m/s), over at least
## MOVE_FADE seconds, so starting and stopping ease in and out.
const MOVE_START := 0.1
const MOVE_FULL := 0.9
const MOVE_FADE := 0.25
## Jump_Start opens with a crouch; by the time it plays the body is already
## leaving the ground, so playback skips ahead to the push-off.
const JUMP_START_SKIP := 0.15
## Landing plays only from a standstill; moving off cuts it short.
const LAND_MAX_SPEED := 0.5
## Of the clips' own account of how far they go (_travels), a second.
const TRAVEL_RATE := 30.0
## Locomotion (standing, walking, jogging, running) as one blended state.
const LOCO := "loco"
const CROUCH_NAMES: Array[String] = ["crouch"]
const CROUCH_WALK_NAMES: Array[String] = ["crouch_walk"]
## Ground speed (m/s) of the crouched walk, read off its planted foot.
const CROUCH_WALK_SPEED := 0.85
## Seconds to get down or up.
const CROUCH_FADE := 0.22
## Actions crossfade from one slot to the next, so a jab can blend into a
## cross while the jab is still fading out.
const ACTION_SLOTS := 3

## Render layer bit for every character's meshes (the player, NPCs, enemies),
## so lights can leave characters out of shadows that would never show: see
## Atmosphere._budget_lights(). Characters are on this layer only, but for the
## player, who has one of their own so their flashlight can pass over them.
const RENDER_LAYER := 1 << 1
const PLAYER_LAYER := 1 << 2
## The same, as cameras count layers.
const PLAYER_LAYER_NUMBER := 3
## Mesh parts too small to throw a shadow worth drawing (each of the eyes and
## teeth alone are thousands of triangles).
const NO_SHADOW_PARTS: Array[String] = ["eyebrow", "eyelash", "high-poly", "low-poly", "eye", "teeth", "tongue", "moustache", "beard", "goatee"]

## Parts of the face, and how far off each is a pixel or so and not worth its
## draw call (m).
const FINE_PARTS := {"high-poly": 22.0, "low-poly": 22.0, "eyebrow": 24.0, "eyelash": 9.0, "teeth": 12.0, "tongue": 7.0}

## How far off people move every second frame, and every fourth (m).
const MIDDLING := 16.0
const MIDDLING_EVERY := 2
const FAR := 30.0
const FAR_EVERY := 4
## Out of view, and no nearer than this: they might step into it, or their
## shadow might be.
const OUT_OF_VIEW_FROM := 6.0
const OUT_OF_VIEW_EVERY := 8
const VIEW_MARGIN := 2.5

@export_file("*.glb", "*.gltf", "*.tscn") var model_path := ""
## Extra clips for the same skeleton, kept in their own file (such as the
## fighting moves in player_combat.glb) so they can be rebuilt without
## re-exporting the whole character. Tracks are matched to bones by name.
@export_file("*.glb", "*.gltf") var extra_clips_path := ""
## glTF models face +Z while Godot's forward is -Z, so models are turned around.
@export var yaw_offset := PI
@export var fallback_color := Color(0.25, 0.35, 0.3)
## Set before it's added to the tree to have a crouched way of standing and
## walking as well (see `crouched`); left out otherwise, to save blending it.
@export var can_crouch := false
## The render layer for all of its meshes: RENDER_LAYER or PLAYER_LAYER. Set
## before it's added to the tree.
var render_layer := RENDER_LAYER
## Set before it's added to the tree for a body whose limbs aren't the
## survivor's length (the mutants): clips then only turn its bones, and leave
## them as long as they are.
var own_bones := false

## Loaded scenes (the model and clip files) by path, kept for the session.
## Godot drops a resource from its cache once nothing holds it, and a spawned
## character doesn't hold its scene, so without this every character read
## and parsed player.glb and the clip files afresh when it was made.
static var _scenes := {}
## Clip files' animations fitted to a skeleton (clip name -> Animation), by
## file, where the skeleton is and its bones. Everybody built alike shares
## them, so never change one: see _set_loop().
static var _fitted := {}
## Copies of shared animations that don't loop (they're made looping):
## Animation -> its copy.
static var _unlooped := {}
## How far clips that carry it move the body and turn it, a thirtieth of a
## second apart: clip name -> X and Z against where they face, with Y the turn.
static var _travels := {}

var _anim: AnimationPlayer
## Plays everything: an idle and a speed-blended walk/jog/run, and action
## slots crossfaded over them (see _build_tree).
var _tree: AnimationTree
var _tree_root: AnimationNodeBlendTree
var _rig: CharacterRig
## Blinks, looks about, talks and winces. Null for the capsule stand-in.
var face: CharacterFace
var _clips := {}  # "idle"/"walk"/"run"/"air" -> clip name in _anim
var _current := ""
## Stride -> ground speed it was made at.
var _stride_speeds := {}
var _stride_points := {}  # stride (a key of STRIDES) -> blend point index
var _move := 0.0
## Where they're heading against where they face, as STRIDES has it, smoothed.
var _heading := Vector2(0.0, 1.0)
var _last_position := Vector3.INF
var _last_yaw := NAN
var _turn := 0.0
var _turn_speed := 0.0
var _lean: MomentumLean
var _flinch: Flinch
var _last_velocity := Vector3.ZERO
var _on_floor := true
var _idle_input := 0
var _slot := 0
var _action_time := 0.0
var _action_length := 0.0
var _action_speed := 1.0
var _action_loops := false
## Action keys added with add_action(..., finish = true): like the punches in
## ACTION_NAMES, locomotion waits for them to end (a weapon's swings).
var _finishing := {}
## Moved every frame however far off they are, such as a figure in a menu.
var always_smooth := false
## The tree's only moved when _pace_animation() says; how much time it's owed,
## and which of every few frames is theirs.
var _by_hand := false
var _owed := 0.0
var _turn_to_move := hash(get_instance_id()) % 64
## Down low: locomotion uses the crouched clips. Needs `can_crouch`.
var crouched := false
var _crouch := 0.0
## On guard: fists up, side-on, moving in guard steps. Needs enable_guard().
var fighting := false
var _guard: GuardStance
## Ways of standing and stepping added with add_stance().
var _stances: Array[LocoStance] = []
## The node locomotion comes out of, into the first input of "top". A stance
## blended over all of it takes this one in and puts its own here.
var _loco_out := "move"


func _ready() -> void:
	# Clothes and gear are attached after the body loads, by whoever dresses
	# the character, so meshes are set up as they arrive.
	child_entered_tree.connect(_on_descendant_added)
	if model_path != "" and ResourceLoader.exists(model_path):
		_load_model()
	else:
		_build_fallback()
	for node in find_children("*", "", true, false):
		_on_descendant_added(node)


func _on_descendant_added(node: Node) -> void:
	if node is GeometryInstance3D:
		_setup_geometry.call_deferred(node)
	if not node.child_entered_tree.is_connected(_on_descendant_added):
		node.child_entered_tree.connect(_on_descendant_added)
	# A subtree added in one go only signals its root.
	for child in node.get_children():
		_on_descendant_added(child)


## Puts a part of the character on its render_layer, and stops the tiny parts
## casting shadows. `node` is untyped as it may have been freed by now: a
## default garment that NpcOutfit has already swapped out.
func _setup_geometry(node: Variant) -> void:
	if not is_instance_valid(node) or node is Label3D:
		return
	var geometry := node as GeometryInstance3D
	geometry.layers = render_layer
	var part := String(geometry.name).to_lower()
	for small in NO_SHADOW_PARTS:
		if part.contains(small):
			geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			break
	for fine: String in FINE_PARTS:
		if part.contains(fine) and geometry.visibility_range_end == 0.0:
			geometry.visibility_range_end = FINE_PARTS[fine]
			break


## Call every physics frame with the character's horizontal speed and, for
## jumps, its vertical speed.
func update_locomotion(horizontal_speed: float, on_floor: bool, run_speed: float, vertical_speed := 0.0) -> void:
	if _tree == null:
		return
	_on_floor = on_floor
	_drive_crouch(horizontal_speed)
	if _guard:
		_guard.drive(horizontal_speed, get_physics_process_delta_time())
	_drive_stances()
	if (ACTION_NAMES.has(_current) or _finishing.has(_current)) and not is_action_done():
		return  # Let a punch (or other one-shot) finish.
	var state := _pick_state(horizontal_speed, on_floor, run_speed, vertical_speed)
	if state == LOCO:
		_drive_strides(horizontal_speed)
		if _current != LOCO:
			_current = LOCO
			_transition(0, BLEND_TIME)
	elif state != _current and _clips.has(state):
		_start_action(state, 1.0, BLEND_TIME, JUMP_START_SKIP if state == "jump" else 0.0)


## Walks the legs backwards (someone keeping a gun on what they back away
## from) whatever way the body seems to be going.
var backwards := false


## Sets which strides show and how much of them over standing, so the steps
## change gradually with speed and direction instead of snapping between clips.
func _drive_strides(speed: float) -> void:
	var delta := get_physics_process_delta_time()
	var velocity := _ground_velocity(delta)
	_drive_turn(speed, delta)
	if _lean and delta > 0.0:
		_lean.acceleration = _lean.acceleration.lerp((velocity - _last_velocity) / delta, 0.25)
	_last_velocity = velocity
	var moving := smoothstep(MOVE_START, MOVE_FULL, speed) if not _stride_speeds.is_empty() else 0.0
	_move = move_toward(_move, moving, delta / MOVE_FADE)
	_tree.set("parameters/move/blend_amount", _move)
	if _stride_speeds.is_empty():
		return
	var heading := _heading_of(velocity, speed)
	# From standing there's nothing to swing round from.
	_heading = heading if _move < 0.05 else Vector2.from_angle(lerp_angle(_heading.angle(), heading.angle(), 1.0 - exp(-STEER * delta)))
	var slowest := _ring_radius(INNER_RING, _heading)
	var pace := clampf(speed, slowest, maxf(_ring_radius(OUTER_RING, _heading), slowest))
	_tree.set("parameters/stride/blend_position", _heading * pace)
	# Within the blend the clips' own pace matches the speed; outside it,
	# playback is sped up or slowed down so the feet don't skate.
	_tree.set("parameters/stride_speed/scale", clampf(speed / pace, MIN_PLAYBACK, MAX_PLAYBACK) if speed > 0.05 else 1.0)


## How fast the character really crosses the ground: its body's velocity, or
## for one that's moved about by hand, how far it has come.
func _ground_velocity(delta: float) -> Vector3:
	var moved := Vector3.ZERO
	if _last_position != Vector3.INF and delta > 0.0:
		moved = (global_position - _last_position) / delta
	_last_position = global_position
	var body := get_parent() as CharacterBody3D
	if body and body.velocity.length_squared() > 0.01:
		moved = body.velocity
	moved.y = 0.0
	return moved.limit_length(12.0)


## Which stride direction suits a velocity (see STRIDES).
func _heading_of(velocity: Vector3, speed: float) -> Vector2:
	if backwards:
		return Vector2(0.0, -1.0)
	if velocity.length_squared() < 0.0025 or not _stride_points.has("walk_back"):
		return Vector2(0.0, 1.0) if _move < 0.05 else _heading
	var local := global_basis.orthonormalized().inverse() * velocity
	var off := atan2(local.x, -local.z)
	var cone := lerpf(FORWARD_CONE, FORWARD_CONE_FAST, smoothstep(2.0, 4.5, speed))
	if absf(off) < PI * 0.5:
		off = signf(off) * maxf(absf(off) - cone, 0.0) / (PI * 0.5 - cone) * PI * 0.5
	return Vector2(sin(off), cos(off))


## How far from the middle of the blend space a ring of strides lies, going
## `heading`: on the straight line between the two strides either side.
func _ring_radius(ring: Array[String], heading: Vector2) -> float:
	if not _stride_points.has("walk_back"):
		var speeds: Array = _stride_speeds.values()
		return speeds.min() if ring == INNER_RING else speeds.max()
	var ahead: float = _stride_speeds[ring[0 if heading.y >= 0.0 else 2]]
	var side: float = _stride_speeds[ring[1 if heading.x >= 0.0 else 3]]
	return 1.0 / (absf(heading.y) / ahead + absf(heading.x) / side)


## Steps round when the body turns on the spot, as fast as it turns.
func _drive_turn(speed: float, delta: float) -> void:
	var yaw := global_rotation.y
	if not is_nan(_last_yaw) and delta > 0.0:
		var now := clampf(angle_difference(_last_yaw, yaw) / delta, -TURN_LIMIT, TURN_LIMIT)
		_turn_speed = lerpf(_turn_speed, now, 1.0 - exp(-12.0 * delta))
	_last_yaw = yaw
	if not _tree_root.has_node("turn"):
		return
	var wanted := smoothstep(TURN_START, TURN_FULL, absf(_turn_speed)) if speed < MOVE_FULL else 0.0
	_turn = move_toward(_turn, wanted, delta / BLEND_TIME)
	_tree.set("parameters/turn/blend_amount", _turn)
	if wanted > 0.0:
		var way := "turn_left" if _turn_speed > 0.0 else "turn_right"
		if _tree.get("parameters/turn_way/current_state") != way:
			_tree.set("parameters/turn_way/transition_request", way)
		_tree.set("parameters/turn_speed/scale", clampf(absf(_turn_speed) / float(TURN_CLIP_SPEEDS[way]), MIN_PLAYBACK, MAX_PLAYBACK))


## Gives the character a fighting stance (see `fighting` and GuardStance), any
## time after the model's up. False if it hasn't the clips (player_combat.glb).
func enable_guard() -> bool:
	if _guard == null and _tree != null:
		_guard = GuardStance.build(self)
	return _guard != null


## True while the crouched stance is what's playing, not an action over it.
func shows_crouch() -> bool:
	return can_crouch and crouched and _current == LOCO


## Blends another way of standing and stepping about over the ordinary one
## (and over any added before). Only once the model's loaded. False if it
## hasn't the clips.
func add_stance(stance: LocoStance) -> bool:
	if _tree == null:
		return false
	_tree_root.disconnect_node("top", 0)
	var out := stance.build(_tree, _tree_root, _anim, _loco_out)
	if out != "":
		_loco_out = out
		_stances.append(stance)
	_tree_root.connect_node("top", 0, _loco_out)
	return out != ""


## True while one of the ways of standing from add_stance() is wanted.
func in_stance() -> bool:
	return _stances.any(func(stance: LocoStance) -> bool: return stance.goal > 0.0)


func _drive_stances() -> void:
	if _stances.is_empty():
		return
	var body := get_parent() as CharacterBody3D
	var local := global_basis.orthonormalized().inverse() * (body.velocity if body else Vector3.ZERO)
	for stance in _stances:
		stance.drive(get_physics_process_delta_time(), Vector2(local.x, -local.z), _turn_speed)


## Eases down or up, and keeps the crouched steps to the speed.
func _drive_crouch(speed: float) -> void:
	if not can_crouch:
		return
	_crouch = move_toward(_crouch, 1.0 if crouched else 0.0, get_physics_process_delta_time() / CROUCH_FADE)
	_tree.set("parameters/stance/blend_amount", smoothstep(0.0, 1.0, _crouch))
	_tree.set("parameters/crouch_move/blend_amount", smoothstep(MOVE_START, CROUCH_WALK_SPEED * 0.7, speed))
	_tree.set("parameters/crouch_speed/scale", clampf(speed / CROUCH_WALK_SPEED, MIN_PLAYBACK, MAX_PLAYBACK))


func _pick_state(horizontal_speed: float, on_floor: bool, _run_speed: float, vertical_speed: float) -> String:
	var clip_done := is_action_done()
	if not on_floor:
		if _current == "jump" and not clip_done:
			return "jump"
		if _current not in ["jump", "air"] and vertical_speed > 0.5 and _clips.has("jump"):
			return "jump"
		return "air" if _clips.has("air") else _current
	# Going into a crouch, or behind a gun, cuts a landing short.
	var landing := horizontal_speed < LAND_MAX_SPEED and not in_stance()
	if _current in ["jump", "air"] and landing and _clips.has("land"):
		return "land"
	if _current == "land" and landing and not clip_done:
		return "land"
	return LOCO


## True while an action (a swing, a roll, a jump) has the body, and not
## standing or stepping about.
func is_acting() -> bool:
	return _current != LOCO


## The key of the action playing, or LOCO while they stand or stride. One that's
## over can still be here for a moment: see is_action_done().
func current_action() -> String:
	return _current


## True while they're walking or running rather than standing about.
func is_moving() -> bool:
	return _current == LOCO and _move > 0.3


## The point they were told to look at (look_at_point), or Vector3.INF.
func look_goal() -> Vector3:
	return _rig.look_goal() if _rig else Vector3.INF


## True if the model has a clip for this action key (see ACTION_NAMES).
func has_action(key: String) -> bool:
	return _clips.has(key)


## Plays a one-shot action such as "punch_jab" over the locomotion, at
## `speed` times normal, from `skip` seconds in. Locomotion takes over again
## once it ends.
func play_action(key: String, speed := 1.0, skip := 0.0) -> void:
	if key == "hit" and _flinch:
		flinch()
		return
	if _tree == null or not _clips.has(key):
		return
	_start_action(key, speed, ACTION_BLEND, skip)


## Gives where a blow going `direction` lands (`at`, in the world), over
## whatever they're doing. Left out, it came from in front. See Reactions for
## being sent back by it as well.
func flinch(direction := Vector3.ZERO, at := Vector3.INF, force := 0.9) -> void:
	if _flinch:
		_flinch.hit(direction, at, force)
	if face:
		face.wince()


## How far into clip `key` has moved the body by `time` seconds, and turned it
## (_travels). Nothing for a clip that stays put.
func travel_at(key: String, time: float) -> Vector3:
	var travel: PackedVector3Array = _travels.get(String(_clips.get(key, "")).get_file(), PackedVector3Array())
	if travel.is_empty():
		return Vector3.ZERO
	var at := clampf(time * TRAVEL_RATE, 0.0, travel.size() - 1.0)
	var low := int(at)
	return travel[low].lerp(travel[mini(low + 1, travel.size() - 1)], at - low)


## How long the action playing is, at its own speed (s).
func action_length() -> float:
	return _action_length


## Lets locomotion have the body back now, however much of the action is left.
func end_action() -> void:
	if _current != LOCO:
		_action_time = _action_length
		_action_loops = false
		if _rig:
			_rig.restep()


## Goes straight to the end of a one-shot action and holds it (a body that
## fell some time ago).
func hold_end(key: String) -> void:
	if _tree == null or not _clips.has(key):
		return
	_start_action(key, 1.0, 0.0, maxf(_anim.get_animation(_clips[key]).length - 0.05, 0.0))


## Turns the body to face a world-space direction at once (to throw a punch
## where the camera looks).
func snap_facing(direction: Vector3) -> void:
	rotation.y = atan2(-direction.x, -direction.z)


## Turns the body smoothly to face a world-space direction.
func face_direction(direction: Vector3, delta: float) -> void:
	var target := atan2(-direction.x, -direction.z)
	var step := angle_difference(rotation.y, target) * minf(10.0 * delta, 1.0)
	rotation.y += clampf(step, -TURN_LIMIT * delta, TURN_LIMIT * delta)


## Turns the head (and a little of the neck) towards a point in the world,
## within what a neck can do. Call every frame it should keep looking;
## look_ahead() lets the head go back to the animation.
func look_at_point(point: Vector3) -> void:
	if _rig:
		_rig.look_at_point(point)


func look_ahead() -> void:
	if _rig:
		_rig.look_ahead()


func _process(delta: float) -> void:
	_pace_animation(delta)
	if _current != LOCO:
		_action_time += delta * _action_speed
	if _rig:
		var planted := _on_floor and _current not in ["jump", "air", "death", "roll"] and not _current.begins_with("fall_") and not _current.begins_with("get_up_")
		_rig.set_stepping(_current == "hit_step" or _current.begins_with("stagger_") or _current.begins_with("stumble_"))
		_rig.update(delta, planted)


## Plays clip `key` in the next free action slot, crossfading over `blend`.
func _start_action(key: String, speed: float, blend: float, skip := 0.0) -> void:
	var clip: String = _clips[key]
	_slot = _slot % ACTION_SLOTS + 1
	_tree_root.get_node("act%d" % _slot).animation = clip
	_tree.set("parameters/act%d_speed/scale" % _slot, speed)
	_tree.set("parameters/act%d_seek/seek_request" % _slot, skip)
	var animation := _anim.get_animation(clip)
	_action_length = animation.length
	_action_loops = animation.loop_mode != Animation.LOOP_NONE
	_action_time = skip
	_action_speed = speed
	_current = key
	_transition(_slot, blend)


func _transition(input: int, blend: float) -> void:
	(_tree_root.get_node("top") as AnimationNodeTransition).xfade_time = blend
	_tree.set("parameters/top/transition_request", "s%d" % input)


func _load_model() -> void:
	var scene := _scene(model_path)
	if scene == null:
		push_warning("CharacterModel: %s is not a scene, using fallback." % model_path)
		_build_fallback()
		return
	var model := scene.instantiate() as Node3D
	model.rotation.y = yaw_offset
	add_child(model)
	_anim = _find_animation_player(model)
	if _anim == null:
		return
	_clips["idle"] = _find_clip(IDLE_NAMES)
	_clips["walk"] = _find_clip(WALK_NAMES)
	_clips["run"] = _find_clip(RUN_NAMES)
	_clips["air"] = _find_clip(AIR_NAMES)
	_clips["jump"] = _find_clip(JUMP_NAMES)
	_clips["land"] = _find_clip(LAND_NAMES)
	_load_clips(model, MOTION_PATH, "motion")
	for state: String in ["idle", "turn_left", "turn_right"] + STRIDES.keys():
		var clip := "motion/" + state.capitalize().replace(" ", "_")
		if _anim.has_animation(clip):
			_clips[state] = clip
	_load_clips(model, extra_clips_path, "extra")
	for key: String in ACTION_NAMES:
		var names: Array[String] = []
		names.assign(ACTION_NAMES[key])
		_clips[key] = _find_clip(names)
	for key: String in _clips.keys():
		if _clips[key] == "":
			_clips.erase(key)
		else:
			_set_loop(_clips[key], not (key in ["jump", "land"] or ACTION_NAMES.has(key)))
	CharacterLook.apply(model)
	_build_tree()
	var skeleton := _find_skeleton(model)
	if skeleton and can_crouch:
		# Before the rig's modifiers, so the head still looks where it's told.
		var lift := CrouchPose.new()
		lift.name = "CrouchPose"
		lift.character = self
		skeleton.add_child(lift)
	if skeleton:
		_lean = MomentumLean.new()
		_lean.name = "MomentumLean"
		_lean.character = self
		skeleton.add_child(_lean)
		# Before the feet are seen to.
		_flinch = Flinch.new()
		_flinch.name = "Flinch"
		_flinch.character = self
		skeleton.add_child(_flinch)
		if not _flinch.setup(skeleton):
			_flinch.queue_free()
			_flinch = null
		_rig = CharacterRig.new()
		_rig.name = "Rig"
		add_child(_rig)
		_rig.setup(self, skeleton)
		face = CharacterFace.new()
		face.name = "Face"
		add_child(face)
		face.setup(self, skeleton)
		for node in skeleton.get_children():
			if node is MeshInstance3D:
				LooseCloth.apply(skeleton, node as MeshInstance3D)


## Builds the AnimationTree that plays the model:
##
##   top (Transition): s0 = locomotion (with can_crouch, blended with the
##   crouched stance: _add_crouch), s1..s3 = action slots
##   locomotion = move (Blend2) of idle (Transition of two idles, so an NPC's
##   way of standing can crossfade, with stepping round on the spot blended
##   over it: turn) and stride_speed (TimeScale) of stride, a 2D blend space
##   of STRIDES by the way they go and their ground speed. Its cyclic sync
##   keeps every stride on the same foot while blending, so pace and
##   direction change smoothly.
func _build_tree() -> void:
	_tree_root = AnimationNodeBlendTree.new()
	var idle := AnimationNodeTransition.new()
	idle.input_count = 2
	idle.xfade_time = BLEND_TIME * 2.0
	for i in 2:
		idle.set_input_name(i, "s%d" % i)
		idle.set_input_reset(i, false)
		_tree_root.add_node("idle%d" % i, _clip_node(_clips.get("idle", "")))
	_tree_root.add_node("idle", idle)
	for i in 2:
		_tree_root.connect_node("idle", i, "idle%d" % i)

	var stride := AnimationNodeBlendSpace2D.new()
	stride.sync_mode = AnimationNodeBlendSpace2D.SYNC_MODE_CYCLIC_MUTABLE
	stride.min_space = Vector2(-10.0, -10.0)
	stride.max_space = Vector2(10.0, 10.0)
	for state: String in STRIDES:
		if not _clips.has(state):
			continue
		var speed := _clip_speed(state, _clips[state])
		if speed <= 0.0 or (state not in ["walk", "run"] and not String(_clips[state]).begins_with("motion/")):
			continue
		_stride_points[state] = stride.get_blend_point_count()
		stride.add_blend_point(_clip_node(_clips[state]), STRIDES[state] * speed, -1, state)
		_stride_speeds[state] = speed
	_tree_root.add_node("stride", stride)
	_tree_root.add_node("stride_speed", AnimationNodeTimeScale.new())
	_tree_root.connect_node("stride_speed", 0, "stride")
	_tree_root.add_node("move", AnimationNodeBlend2.new())
	_tree_root.connect_node("move", 0, "turn" if _add_turn() else "idle")
	_tree_root.connect_node("move", 1, "stride_speed")

	can_crouch = can_crouch and _add_crouch()

	var top := AnimationNodeTransition.new()
	top.input_count = ACTION_SLOTS + 1
	top.allow_transition_to_self = true
	for i in ACTION_SLOTS + 1:
		top.set_input_name(i, "s%d" % i)
		top.set_input_reset(i, i > 0)
	_tree_root.add_node("top", top)
	_loco_out = "stance" if can_crouch else "move"
	_tree_root.connect_node("top", 0, _loco_out)
	for i in range(1, ACTION_SLOTS + 1):
		_tree_root.add_node("act%d" % i, _clip_node(_clips.get("idle", "")))
		_tree_root.add_node("act%d_seek" % i, AnimationNodeTimeSeek.new())
		_tree_root.add_node("act%d_speed" % i, AnimationNodeTimeScale.new())
		_tree_root.connect_node("act%d_seek" % i, 0, "act%d" % i)
		_tree_root.connect_node("act%d_speed" % i, 0, "act%d_seek" % i)
		_tree_root.connect_node("top", i, "act%d_speed" % i)
	_tree_root.connect_node("output", 0, "top")

	_tree = AnimationTree.new()
	_tree.name = "AnimationTree"
	_anim.stop()
	_anim.add_sibling(_tree)
	_tree.anim_player = _tree.get_path_to(_anim)
	_tree.root_node = _tree.get_path_to(_anim.get_node(_anim.root_node))
	_tree.tree_root = _tree_root
	_tree.set("parameters/stride_speed/scale", 1.0)
	_tree.set("parameters/move/blend_amount", 0.0)
	_current = LOCO


## Stepping round on the spot, blended over standing. False if the model
## hasn't the clips.
func _add_turn() -> bool:
	if not _clips.has("turn_left") or not _clips.has("turn_right"):
		return false
	var way := AnimationNodeTransition.new()
	way.input_count = 2
	way.xfade_time = BLEND_TIME
	_tree_root.add_node("turn_way", way)
	for i in 2:
		var side: String = ["turn_left", "turn_right"][i]
		way.set_input_name(i, side)
		_tree_root.add_node(side, _clip_node(_clips[side]))
		_tree_root.connect_node("turn_way", i, side)
	_tree_root.add_node("turn_speed", AnimationNodeTimeScale.new())
	_tree_root.connect_node("turn_speed", 0, "turn_way")
	_tree_root.add_node("turn", AnimationNodeBlend2.new())
	_tree_root.connect_node("turn", 0, "idle")
	_tree_root.connect_node("turn", 1, "turn_speed")
	return true


## The crouched stance, blended over standing and striding: a still pose and
## a walk. False if the model hasn't the clips.
func _add_crouch() -> bool:
	var still := _find_clip(CROUCH_NAMES)
	var walk := _find_clip(CROUCH_WALK_NAMES)
	if still == "" or walk == "":
		return false
	for clip: String in [still, walk]:
		_set_loop(clip, true)
	_tree_root.add_node("crouch_still", _clip_node(still))
	_tree_root.add_node("crouch_walk", _clip_node(walk))
	_tree_root.add_node("crouch_speed", AnimationNodeTimeScale.new())
	_tree_root.add_node("crouch_move", AnimationNodeBlend2.new())
	_tree_root.add_node("stance", AnimationNodeBlend2.new())
	_tree_root.connect_node("crouch_speed", 0, "crouch_walk")
	_tree_root.connect_node("crouch_move", 0, "crouch_still")
	_tree_root.connect_node("crouch_move", 1, "crouch_speed")
	_tree_root.connect_node("stance", 0, "move")
	_tree_root.connect_node("stance", 1, "crouch_move")
	return true


func _clip_node(clip: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = clip
	return node


## Ground speed (m/s) `clip` was made at, or 0 for one that stands still.
func _clip_speed(state: String, clip: String) -> float:
	var speed: float = CLIP_SPEEDS.get("run" if state == "jog" else state, 0.0)
	if clip.begins_with("motion/"):
		speed = MOTION_SPEEDS.get(clip.trim_prefix("motion/"), speed)
	elif clip.begins_with("extra/"):
		speed = MOTION_SPEEDS.get(clip.trim_prefix("extra/"), speed)
	return speed


## Puts the clips of the .glb at `clips_path` into the model's AnimationPlayer as
## library `library`, pointing each track at the model's skeleton by bone name.
## Clips that move none of this model's bones are left out.
func _load_clips(model: Node3D, clips_path: String, library_name: String) -> void:
	if clips_path == "" or not ResourceLoader.exists(clips_path):
		return
	var skeleton := _find_skeleton(model)
	if skeleton == null:
		return
	var skeleton_path := String(_anim.get_node(_anim.root_node).get_path_to(skeleton))
	var bones := PackedStringArray()
	for bone in skeleton.get_bone_count():
		if not LooseCloth.is_loose_bone(skeleton.get_bone_name(bone)):
			bones.append(skeleton.get_bone_name(bone))
	var key := "%s|%s|%d" % [clips_path, skeleton_path, (",".join(bones) + ("+own" if own_bones else "")).hash()]
	if not _fitted.has(key):
		_fitted[key] = _fit_clips(clips_path, skeleton, skeleton_path, own_bones)
	var clips: Dictionary = _fitted[key]
	var library := AnimationLibrary.new()
	for clip: String in clips:
		library.add_animation(clip, clips[clip])
	_anim.add_animation_library(library_name, library)


## The clips of a file, fitted to `skeleton`: clip name -> Animation, looping.
static func _fit_clips(clips_path: String, skeleton: Skeleton3D, skeleton_path: String, only_turns := false) -> Dictionary:
	var fitted := {}
	var scene := _scene(clips_path)
	if scene == null:
		return fitted
	var source := scene.instantiate()
	var players := source.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		var source_anim := players[0] as AnimationPlayer
		for clip in source_anim.get_animation_list():
			var animation := source_anim.get_animation(clip).duplicate(true) as Animation
			_take_travel(animation, clip.get_file())
			for track in range(animation.get_track_count() - 1, -1, -1):
				var path := animation.track_get_path(track)
				# Bone tracks name the bone after ":"; a skeleton imported as plain
				# nodes names it as the last node instead.
				var bone := path.get_concatenated_subnames()
				if bone == "" and path.get_name_count() > 0:
					bone = String(path.get_name(path.get_name_count() - 1))
				if skeleton.find_bone(bone) == -1 or only_turns and bone != "pelvis" and animation.track_get_type(track) != Animation.TYPE_ROTATION_3D:
					animation.remove_track(track)
				else:
					animation.track_set_path(track, NodePath("%s:%s" % [skeleton_path, bone]))
			if animation.get_track_count() > 0:
				animation.loop_mode = Animation.LOOP_LINEAR
				fitted[clip.get_slice("/", clip.get_slice_count("/") - 1)] = animation
	source.free()
	return fitted


## Takes how far a clip goes out of it (hit_clips.py puts that on the bone
## "Root") and into _travels, so the body can be moved by it instead.
static func _take_travel(animation: Animation, clip: String) -> void:
	var moves := -1
	var turns := -1
	for track in animation.get_track_count():
		if animation.track_get_path(track).get_concatenated_subnames() == "Root":
			if animation.track_get_type(track) == Animation.TYPE_POSITION_3D:
				moves = track
			elif animation.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				turns = track
	if moves == -1:
		return
	var travel := PackedVector3Array()
	var upright := animation.rotation_track_interpolate(turns, 0.0).inverse() if turns != -1 else Quaternion.IDENTITY
	for i in ceili(animation.length * TRAVEL_RATE) + 1:
		var time := minf(i / TRAVEL_RATE, animation.length)
		var at := animation.position_track_interpolate(moves, time)
		var turn := Basis(animation.rotation_track_interpolate(turns, time) * upright).get_euler().y if turns != -1 else 0.0
		# The model faces the other way from the character (yaw_offset).
		travel.append(Vector3(-at.x, turn, -at.z))
	_travels[clip] = travel
	animation.remove_track(maxi(moves, turns))
	if turns != -1:
		animation.remove_track(mini(moves, turns))


## Makes `clip` loop, or not, for this character. Clips from files of their
## own (a library's) are shared by everyone, so this one gets the other kind
## of copy rather than changing the one they all play.
func _set_loop(clip: String, looping: bool) -> void:
	var animation := _anim.get_animation(clip)
	var mode := Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	if animation.loop_mode == mode:
		return
	if not clip.contains("/"):
		animation.loop_mode = mode
		return
	var other: Animation = null
	if looping:
		other = _unlooped.find_key(animation)
	else:
		if not _unlooped.has(animation):
			var copy := animation.duplicate() as Animation
			copy.loop_mode = mode
			_unlooped[animation] = copy
		other = _unlooped[animation]
	if other == null:  # Not from _fit_clips().
		animation.loop_mode = mode
		return
	var library := _anim.get_animation_library(clip.get_slice("/", 0))
	var short := clip.get_slice("/", 1)
	library.remove_animation(short)
	library.add_animation(short, other)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found:
			return found
	return null


func _find_clip(candidates: Array[String]) -> String:
	var clips := _anim.get_animation_list()
	for wanted in candidates:
		for clip in clips:
			# Clips can carry a library prefix ("Mixamo/Walk") or a rig prefix
			# ("Armature|Walk"); compare only the last part.
			var short := clip.get_slice("/", clip.get_slice_count("/") - 1)
			short = short.get_slice("|", short.get_slice_count("|") - 1)
			if short.to_lower() == wanted:
				return clip
	return ""


## The scene at `path`, loaded once and then kept (see _scenes). Null if it
## isn't one.
static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		var scene := load(path) as PackedScene
		if scene == null:
			return null
		_scenes[path] = scene
	return _scenes[path]


func _build_fallback() -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.4
	mesh.height = 1.8
	var material := StandardMaterial3D.new()
	material.albedo_color = fallback_color
	mesh.material = material
	var body := MeshInstance3D.new()
	body.mesh = mesh
	body.position.y = 0.9
	add_child(body)


## Registers another clip under `key` for play_action(), such as an NPC's
## "crouch" or "interact". Returns false if the model has no such clip.
## Looping actions keep playing until locomotion takes over again. With
## `finish`, a one-shot plays to its end even while the character moves.
func add_action(key: String, names: Array[String], looping := false, finish := false) -> bool:
	if _tree == null:
		return false
	var clip := _find_clip(names)
	if clip == "":
		return false
	_clips[key] = clip
	_set_loop(clip, looping)
	if finish and not looping:
		_finishing[key] = true
	return true


## Loads another file's clips (made for the same skeleton) after the model
## is up, under `library_name`, so add_action() can find them.
func add_clip_library(clips_path: String, library_name: String) -> void:
	if _anim == null or _anim.has_animation_library(library_name):
		return
	_load_clips(self, clips_path, library_name)


## True once a one-shot action started with play_action() has (nearly) ended.
func is_action_done() -> bool:
	if _tree == null or _current == LOCO:
		return true
	if _action_loops:
		return false
	return _action_time >= _action_length - BLEND_TIME


## The skeleton of the loaded model, or null for the capsule stand-in.
func get_skeleton() -> Skeleton3D:
	return _find_skeleton(self)


## Like play_action(), with a slower blend for calm moves such as crouching
## down or reaching for something. `at_end` goes straight to the clip's last
## pose and holds it.
func play_action_smooth(key: String, blend := 0.35, at_end := false) -> void:
	if _tree == null or not _clips.has(key):
		return
	_start_action(key, 1.0, blend, _anim.get_animation(_clips[key]).length - 0.05 if at_end else 0.0)


## Swaps the clip behind a locomotion state ("idle", "walk", "run") for
## another one, such as an NPC's own way of standing. Returns false if the
## model has no clip called `clip` (in the motion clips, the extra ones or
## its own, in that order).
func use_clip(state: String, clip: String) -> bool:
	if _tree == null:
		return false
	var full := ""
	for candidate: String in ["motion/" + clip, "extra/" + clip, clip]:
		if _anim.has_animation(candidate):
			full = candidate
			break
	if full == "":
		return false
	_set_loop(full, true)
	_clips[state] = full
	if state == "idle":
		# Crossfade into the new way of standing on the other idle input.
		_idle_input = 1 - _idle_input
		(_tree_root.get_node("idle%d" % _idle_input) as AnimationNodeAnimation).animation = full
		_tree.set("parameters/idle/transition_request", "s%d" % _idle_input)
	elif _stride_points.has(state):
		var stride := _tree_root.get_node("stride") as AnimationNodeBlendSpace2D
		var point: int = _stride_points[state]
		(stride.get_blend_point_node(point) as AnimationNodeAnimation).animation = full
		var speed := _clip_speed(state, full)
		if speed > 0.0:
			stride.set_blend_point_position(point, STRIDES[state] * speed)
			_stride_speeds[state] = speed
	return true


## Jumps the current clip to a random point, so a crowd doesn't move in step.
func scatter_phase() -> void:
	if _tree == null or not _clips.has("idle"):
		return
	var length := _anim.get_animation(_clips["idle"]).length
	_tree.advance(randf() * length)


## Moves people less often the less it shows: everybody close by every frame,
## those further off every second or fourth, and anyone out of view
## only now and then. Nothing's skipped for the player or in a fight, where a
## hand or a head has to be where it looks.
func _pace_animation(delta: float) -> void:
	if _tree == null or always_smooth:
		return
	var camera := get_viewport().get_camera_3d()
	var every := 1
	if camera and not fighting and not is_acting_in_a_fight():
		var to_me := global_position + Vector3.UP - camera.global_position
		var distance := to_me.length()
		if distance > OUT_OF_VIEW_FROM and (to_me.dot(-camera.global_basis.z) < -1.0 or not _in_view(camera)):
			every = OUT_OF_VIEW_EVERY
		elif distance > FAR:
			every = FAR_EVERY
		elif distance > MIDDLING:
			every = MIDDLING_EVERY
		if OS.has_feature("web") and distance > MIDDLING * 0.6:
			every = mini(every * 2, OUT_OF_VIEW_EVERY)
	if every == 1:
		if _by_hand:
			_by_hand = false
			_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
			_tree.advance(_owed)
			_owed = 0.0
		return
	if not _by_hand:
		_by_hand = true
		_owed = 0.0
		_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_owed += delta
	# Each on a different frame from the next, so they don't all come at once.
	if (Engine.get_process_frames() + _turn_to_move) % every == 0:
		_tree.advance(_owed)
		_owed = 0.0


## Being knocked about, or knocking somebody about.
func is_acting_in_a_fight() -> bool:
	return _current != LOCO and (ACTION_NAMES.has(_current) or _finishing.has(_current) or _current.begins_with("stagger_") or _current.begins_with("stumble_") \
		or _current.begins_with("fall_") or _current.begins_with("get_up_") or _current == "hit_step")


## Whether any of them could be on the screen, or their shadow near its edge.
func _in_view(camera: Camera3D) -> bool:
	var middle := global_position + Vector3.UP
	for plane in camera.get_frustum():
		if plane.distance_to(middle) > VIEW_MARGIN:
			return false
	return true

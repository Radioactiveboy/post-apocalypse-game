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
const MOTION_SPEEDS := {"Walk": 1.26, "Walk_Casual": 1.18, "Jog": 4.02, "Run": 6.79}
const STRIDES: Array[String] = ["walk", "jog", "run"]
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
## Mesh parts too small to throw a shadow worth drawing (each of the eyes and
## teeth alone are thousands of triangles).
const NO_SHADOW_PARTS: Array[String] = ["eyebrow", "eyelash", "high-poly", "low-poly", "eye", "teeth", "tongue", "moustache", "beard", "goatee"]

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

## Loaded scenes (the model and clip files) by path, kept for the session.
## Godot drops a resource from its cache once nothing holds it, and a spawned
## character doesn't hold its scene, so without this every character read
## and parsed player.glb and the clip files afresh when it was made.
static var _scenes := {}

var _anim: AnimationPlayer
## Plays everything: an idle and a speed-blended walk/jog/run, and action
## slots crossfaded over them (see _build_tree).
var _tree: AnimationTree
var _tree_root: AnimationNodeBlendTree
var _rig: CharacterRig
var _clips := {}  # "idle"/"walk"/"run"/"air" -> clip name in _anim
var _current := ""
## Blend point index in the stride blend space -> ground speed it was made at.
var _stride_speeds: Array[float] = []
var _stride_points := {}  # "walk"/"jog"/"run" -> blend point index
var _move := 0.0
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
## Down low: locomotion uses the crouched clips. Needs `can_crouch`.
var crouched := false
var _crouch := 0.0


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


## Call every physics frame with the character's horizontal speed and, for
## jumps, its vertical speed.
func update_locomotion(horizontal_speed: float, on_floor: bool, run_speed: float, vertical_speed := 0.0) -> void:
	if _tree == null:
		return
	_on_floor = on_floor
	_drive_crouch(horizontal_speed)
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


## Walks the legs backwards (someone keeping a gun on what they back away from).
var backwards := false


## Sets the walk/jog/run blend and how much of it shows over standing, so
## the stride changes gradually with speed instead of snapping between clips.
func _drive_strides(speed: float) -> void:
	var delta := get_physics_process_delta_time()
	var moving := smoothstep(MOVE_START, MOVE_FULL, speed) if _stride_speeds.size() > 0 else 0.0
	_move = move_toward(_move, moving, delta / MOVE_FADE)
	_tree.set("parameters/move/blend_amount", _move)
	if _stride_speeds.is_empty():
		return
	var slowest: float = _stride_speeds.min()
	var fastest: float = _stride_speeds.max()
	var position := clampf(speed, slowest, fastest)
	_tree.set("parameters/stride/blend_position", position)
	# Within the blend the clips' own pace matches the speed; outside it,
	# playback is sped up or slowed down so the feet don't skate.
	var scale := clampf(speed / position, MIN_PLAYBACK, MAX_PLAYBACK) if speed > 0.05 else 1.0
	_tree.set("parameters/stride_speed/scale", -scale if backwards else scale)


## True while the crouched stance is what's playing, not an action over it.
func shows_crouch() -> bool:
	return can_crouch and crouched and _current == LOCO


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
	if _current in ["jump", "air"] and horizontal_speed < LAND_MAX_SPEED and _clips.has("land"):
		return "land"
	if _current == "land" and horizontal_speed < LAND_MAX_SPEED and not clip_done:
		return "land"
	return LOCO


## True if the model has a clip for this action key (see ACTION_NAMES).
func has_action(key: String) -> bool:
	return _clips.has(key)


## Plays a one-shot action such as "punch_jab" over the locomotion, at
## `speed` times normal, from `skip` seconds in. Locomotion takes over again
## once it ends.
func play_action(key: String, speed := 1.0, skip := 0.0) -> void:
	if _tree == null or not _clips.has(key):
		return
	_start_action(key, speed, ACTION_BLEND, skip)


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
	rotation.y = lerp_angle(rotation.y, target, 10.0 * delta)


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
	if _current != LOCO:
		_action_time += delta * _action_speed
	if _rig:
		var planted := _on_floor and _current not in ["jump", "air", "death"]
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
	for state: String in ["idle", "walk", "jog", "run"]:
		var clip := "motion/" + state.capitalize()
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
			var animation := _anim.get_animation(_clips[key])
			var one_shot: bool = key in ["jump", "land"] or ACTION_NAMES.has(key)
			animation.loop_mode = Animation.LOOP_NONE if one_shot else Animation.LOOP_LINEAR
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
		_rig = CharacterRig.new()
		_rig.name = "Rig"
		add_child(_rig)
		_rig.setup(self, skeleton)


## Builds the AnimationTree that plays the model:
##
##   top (Transition): s0 = locomotion (with can_crouch, blended with the
##   crouched stance: _add_crouch), s1..s3 = action slots
##   locomotion = move (Blend2) of idle (Transition of two idles, so an NPC's
##   way of standing can crossfade) and stride_speed (TimeScale) of stride,
##   a 1D blend space of walk/jog/run by ground speed. Its cyclic sync keeps
##   every stride on the same foot while blending, so pace changes smoothly.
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

	var stride := AnimationNodeBlendSpace1D.new()
	stride.sync_mode = AnimationNodeBlendSpace1D.SYNC_MODE_CYCLIC_MUTABLE
	stride.min_space = 0.0
	stride.max_space = 10.0
	for state: String in STRIDES:
		if not _clips.has(state):
			continue
		var speed := _clip_speed(state, _clips[state])
		if speed <= 0.0 or (state == "jog" and not String(_clips[state]).begins_with("motion/")):
			continue
		_stride_points[state] = stride.get_blend_point_count()
		stride.add_blend_point(_clip_node(_clips[state]), speed, -1, state)
		_stride_speeds.append(speed)
	_tree_root.add_node("stride", stride)
	_tree_root.add_node("stride_speed", AnimationNodeTimeScale.new())
	_tree_root.connect_node("stride_speed", 0, "stride")
	_tree_root.add_node("move", AnimationNodeBlend2.new())
	_tree_root.connect_node("move", 0, "idle")
	_tree_root.connect_node("move", 1, "stride_speed")

	can_crouch = can_crouch and _add_crouch()

	var top := AnimationNodeTransition.new()
	top.input_count = ACTION_SLOTS + 1
	top.allow_transition_to_self = true
	for i in ACTION_SLOTS + 1:
		top.set_input_name(i, "s%d" % i)
		top.set_input_reset(i, i > 0)
	_tree_root.add_node("top", top)
	_tree_root.connect_node("top", 0, "stance" if can_crouch else "move")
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


## The crouched stance, blended over standing and striding: a still pose and
## a walk. False if the model hasn't the clips.
func _add_crouch() -> bool:
	var still := _find_clip(CROUCH_NAMES)
	var walk := _find_clip(CROUCH_WALK_NAMES)
	if still == "" or walk == "":
		return false
	for clip: String in [still, walk]:
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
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
	return speed


## Copies the clips of the .glb at `clips_path` into the model's AnimationPlayer as
## library `library`, pointing each track at the model's skeleton by bone name.
## Clips that move none of this model's bones are left out.
func _load_clips(model: Node3D, clips_path: String, library_name: String) -> void:
	if clips_path == "" or not ResourceLoader.exists(clips_path):
		return
	var scene := _scene(clips_path)
	var skeleton := _find_skeleton(model)
	if scene == null or skeleton == null:
		return
	var source := scene.instantiate()
	var source_anim := _find_animation_player(source)
	if source_anim:
		var skeleton_path := String(_anim.get_node(_anim.root_node).get_path_to(skeleton))
		var library := AnimationLibrary.new()
		for clip in source_anim.get_animation_list():
			var animation := source_anim.get_animation(clip).duplicate(true) as Animation
			for track in range(animation.get_track_count() - 1, -1, -1):
				var path := animation.track_get_path(track)
				# Bone tracks name the bone after ":"; a skeleton imported as plain
				# nodes names it as the last node instead.
				var bone := path.get_concatenated_subnames()
				if bone == "" and path.get_name_count() > 0:
					bone = String(path.get_name(path.get_name_count() - 1))
				if skeleton.find_bone(bone) == -1:
					animation.remove_track(track)
				else:
					animation.track_set_path(track, NodePath("%s:%s" % [skeleton_path, bone]))
			var short := clip.get_slice("/", clip.get_slice_count("/") - 1)
			if animation.get_track_count() > 0:
				library.add_animation(short, animation)
		_anim.add_animation_library(library_name, library)
	source.free()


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
	_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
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
	_anim.get_animation(full).loop_mode = Animation.LOOP_LINEAR
	_clips[state] = full
	if state == "idle":
		# Crossfade into the new way of standing on the other idle input.
		_idle_input = 1 - _idle_input
		(_tree_root.get_node("idle%d" % _idle_input) as AnimationNodeAnimation).animation = full
		_tree.set("parameters/idle/transition_request", "s%d" % _idle_input)
	elif _stride_points.has(state):
		var stride := _tree_root.get_node("stride") as AnimationNodeBlendSpace1D
		var point: int = _stride_points[state]
		(stride.get_blend_point_node(point) as AnimationNodeAnimation).animation = full
		var speed := _clip_speed(state, full)
		if speed > 0.0:
			stride.set_blend_point_position(point, speed)
			_stride_speeds[point] = speed
	return true


## Jumps the current clip to a random point, so a crowd doesn't move in step.
func scatter_phase() -> void:
	if _tree == null or not _clips.has("idle"):
		return
	var length := _anim.get_animation(_clips["idle"]).length
	_tree.advance(randf() * length)

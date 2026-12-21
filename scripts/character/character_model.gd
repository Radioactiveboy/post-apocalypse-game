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
## Below this speed a runner jogs, if the model has a jog.
const JOG_BELOW := 5.4
const STRIDES: Array[String] = ["walk", "jog", "run"]
const MIN_PLAYBACK := 0.7
const MAX_PLAYBACK := 2.0
## Jump_Start opens with a crouch; by the time it plays the body is already
## leaving the ground, so playback skips ahead to the push-off.
const JUMP_START_SKIP := 0.15
## Landing plays only from a standstill; moving off cuts it short.
const LAND_MAX_SPEED := 0.5

## Render layer bit for every character's meshes (the player, NPCs, enemies),
## so lights can leave characters out of shadows that would never show: see
## Atmosphere._budget_lights(). Characters are on this layer only.
const RENDER_LAYER := 1 << 1
## Mesh parts too small to throw a shadow worth drawing (each of the eyes and
## teeth alone are thousands of triangles).
const NO_SHADOW_PARTS: Array[String] = ["eyebrow", "eyelash", "high-poly", "low-poly", "eye", "teeth", "tongue", "moustache", "beard"]

@export_file("*.glb", "*.gltf", "*.tscn") var model_path := ""
## Extra clips for the same skeleton, kept in their own file (such as the
## fighting moves in player_combat.glb) so they can be rebuilt without
## re-exporting the whole character. Tracks are matched to bones by name.
@export_file("*.glb", "*.gltf") var extra_clips_path := ""
## glTF models face +Z while Godot's forward is -Z, so models are turned around.
@export var yaw_offset := PI
@export var fallback_color := Color(0.25, 0.35, 0.3)

var _anim: AnimationPlayer
var _clips := {}  # "idle"/"walk"/"run"/"air" -> clip name in _anim
var _current := ""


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


## Puts a part of the character on RENDER_LAYER, and stops the tiny parts
## casting shadows.
func _setup_geometry(geometry: GeometryInstance3D) -> void:
	if not is_instance_valid(geometry) or geometry is Label3D:
		return
	geometry.layers = RENDER_LAYER
	var part := String(geometry.name).to_lower()
	for small in NO_SHADOW_PARTS:
		if part.contains(small):
			geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			break


## Call every physics frame with the character's horizontal speed and, for
## jumps, its vertical speed.
func update_locomotion(horizontal_speed: float, on_floor: bool, run_speed: float, vertical_speed := 0.0) -> void:
	if _anim == null:
		return
	if ACTION_NAMES.has(_current) and _anim.is_playing() and _anim.current_animation_position < _anim.current_animation_length - BLEND_TIME:
		return  # Let a punch (or other one-shot) finish.
	var state := _pick_state(horizontal_speed, on_floor, run_speed, vertical_speed)
	if state == "run" and horizontal_speed < JOG_BELOW and _clips.has("jog"):
		state = "jog"
	if not _clips.has(state):
		return
	if state != _current:
		# Walk, jog and run all start on the same foot, so one carries on
		# from where in the stride the other left off.
		var stride := -1.0
		if state in STRIDES and _current in STRIDES and _clips[state].begins_with("motion/") and _anim.current_animation_length > 0.0:
			stride = _anim.current_animation_position / _anim.current_animation_length
		_current = state
		_anim.play(_clips[state], BLEND_TIME)
		if state == "jump":
			_anim.seek(JUMP_START_SKIP, true)
		elif stride >= 0.0:
			_anim.seek(stride * _anim.current_animation_length, true)
	var clip: String = _clips[state]
	var clip_speed: float = CLIP_SPEEDS.get("run" if state == "jog" else state, 0.0)
	if clip.begins_with("motion/"):
		clip_speed = MOTION_SPEEDS.get(clip.trim_prefix("motion/"), clip_speed if state != "idle" else 0.0)
	_anim.speed_scale = clampf(horizontal_speed / clip_speed, MIN_PLAYBACK, MAX_PLAYBACK) if clip_speed > 0.0 else 1.0


func _pick_state(horizontal_speed: float, on_floor: bool, run_speed: float, vertical_speed: float) -> String:
	var clip_done := not _anim.is_playing() or _anim.current_animation_position >= _anim.current_animation_length - BLEND_TIME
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
	var state := "idle"
	if horizontal_speed > run_speed * 0.75:
		state = "run"
	elif horizontal_speed > 0.2:
		state = "walk"
	if not _clips.has(state):
		state = "walk" if state == "run" and _clips.has("walk") else "idle"
	return state


## True if the model has a clip for this action key (see ACTION_NAMES).
func has_action(key: String) -> bool:
	return _clips.has(key)


## Plays a one-shot action such as "punch_jab" over the locomotion, at
## `speed` times normal. Locomotion takes over again once it ends.
func play_action(key: String, speed := 1.0) -> void:
	if _anim == null or not _clips.has(key):
		return
	_current = key
	_anim.speed_scale = 1.0
	_anim.play(_clips[key], ACTION_BLEND, speed)


## Turns the body to face a world-space direction at once (to throw a punch
## where the camera looks).
func snap_facing(direction: Vector3) -> void:
	rotation.y = atan2(-direction.x, -direction.z)


## Turns the body smoothly to face a world-space direction.
func face_direction(direction: Vector3, delta: float) -> void:
	var target := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, target, 10.0 * delta)



func _load_model() -> void:
	var scene := load(model_path) as PackedScene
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
	update_locomotion(0.0, true, 1.0)


## Copies the clips of the .glb at `clips_path` into the model's AnimationPlayer as
## library `library`, pointing each track at the model's skeleton by bone name.
## Clips that move none of this model's bones are left out.
func _load_clips(model: Node3D, clips_path: String, library_name: String) -> void:
	if clips_path == "" or not ResourceLoader.exists(clips_path):
		return
	var scene := load(clips_path) as PackedScene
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
## Looping actions keep playing until locomotion takes over again.
func add_action(key: String, names: Array[String], looping := false) -> bool:
	if _anim == null:
		return false
	var clip := _find_clip(names)
	if clip == "":
		return false
	_clips[key] = clip
	_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if looping else Animation.LOOP_NONE
	return true


## True once a one-shot action started with play_action() has (nearly) ended.
func is_action_done() -> bool:
	if _anim == null or not _anim.is_playing():
		return true
	if _anim.get_animation(_anim.current_animation).loop_mode != Animation.LOOP_NONE:
		return false
	return _anim.current_animation_position >= _anim.current_animation_length - BLEND_TIME


## The skeleton of the loaded model, or null for the capsule stand-in.
func get_skeleton() -> Skeleton3D:
	return _find_skeleton(self)


## Like play_action(), with a slower blend for calm moves such as crouching
## down or reaching for something.
func play_action_smooth(key: String, blend := 0.35) -> void:
	if _anim == null or not _clips.has(key):
		return
	_current = key
	_anim.speed_scale = 1.0
	_anim.play(_clips[key], blend)


## Swaps the clip behind a locomotion state ("idle", "walk", "run") for
## another one, such as an NPC's own way of standing. Returns false if the
## model has no clip called `clip` (in the motion clips, the extra ones or
## its own, in that order).
func use_clip(state: String, clip: String) -> bool:
	if _anim == null:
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
	if _current == state:
		_anim.play(full, BLEND_TIME * 2.0)
	return true


## Jumps the current clip to a random point, so a crowd doesn't move in step.
func scatter_phase() -> void:
	if _anim and _anim.is_playing() and _anim.current_animation_length > 0.0:
		_anim.seek(randf() * _anim.current_animation_length, true)

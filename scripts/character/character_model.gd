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
const BLEND_TIME := 0.2
## Ground speed (m/s) each clip was animated for. Playback is sped up or slowed
## down to match the character's real speed, so the feet don't skate. Measured
## from the root motion of Quaternius' clips, scaled to the survivor's legs.
const CLIP_SPEEDS := {"walk": 1.12, "run": 6.2}
const MIN_PLAYBACK := 0.7
const MAX_PLAYBACK := 2.0
## Jump_Start opens with a crouch; by the time it plays the body is already
## leaving the ground, so playback skips ahead to the push-off.
const JUMP_START_SKIP := 0.15
## Landing plays only from a standstill; moving off cuts it short.
const LAND_MAX_SPEED := 0.5

@export_file("*.glb", "*.gltf", "*.tscn") var model_path := ""
## glTF models face +Z while Godot's forward is -Z, so models are turned around.
@export var yaw_offset := PI
@export var fallback_color := Color(0.25, 0.35, 0.3)

var _anim: AnimationPlayer
var _clips := {}  # "idle"/"walk"/"run"/"air" -> clip name in _anim
var _current := ""


func _ready() -> void:
	if model_path != "" and ResourceLoader.exists(model_path):
		_load_model()
	else:
		_build_fallback()


## Call every physics frame with the character's horizontal speed and, for
## jumps, its vertical speed.
func update_locomotion(horizontal_speed: float, on_floor: bool, run_speed: float, vertical_speed := 0.0) -> void:
	if _anim == null:
		return
	var state := _pick_state(horizontal_speed, on_floor, run_speed, vertical_speed)
	if not _clips.has(state):
		return
	if state != _current:
		_current = state
		_anim.play(_clips[state], BLEND_TIME)
		if state == "jump":
			_anim.seek(JUMP_START_SKIP, true)
	var clip_speed: float = CLIP_SPEEDS.get(state, 0.0)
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
	for key: String in _clips.keys():
		if _clips[key] == "":
			_clips.erase(key)
		else:
			var animation := _anim.get_animation(_clips[key])
			animation.loop_mode = Animation.LOOP_NONE if key in ["jump", "land"] else Animation.LOOP_LINEAR
	CharacterLook.apply(model)
	update_locomotion(0.0, true, 1.0)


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

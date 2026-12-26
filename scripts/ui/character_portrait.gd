class_name CharacterPortrait
extends SubViewport
## Renders a headshot of a character model into a small texture for the HUD.
## The model gets its own little world (camera, lights, no sky), is posed with
## its idle clip, and is drawn once; call refresh() to draw it again after the
## model's look changes (new hat, new face). With set_equipment(), worn gear
## shows on the headshot and it redraws whenever the gear changes.

## Bone to frame. MPFB, Mixamo and most humanoid rigs call it "head".
const HEAD_BONES: Array[String] = ["head", "Head", "mixamorig:Head", "DEF-spine.006"]
## Fallback eye height when the model has no head bone.
const FALLBACK_HEAD_HEIGHT := 1.7
## Where the camera looks, relative to the head bone (which sits at the base
## of the skull): a little up, to the middle of the face.
const FACE_OFFSET := Vector3(0.0, 0.05, 0.0)
const CAMERA_DISTANCE := 0.62
## Turns the camera off the model's front for a three-quarter view.
const CAMERA_YAW := deg_to_rad(18.0)
const CAMERA_FOV := 30.0
## Milliseconds between redraws while wounds change.
const WOUNDS_EVERY := 1500

var _camera: Camera3D
var _model: Node3D
var _equipment: Equipment
var _gear: GearVisuals
var _wounds_drawn := -WOUNDS_EVERY


func _init() -> void:
	own_world_3d = true
	transparent_bg = true
	size = Vector2i(128, 128)
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.7, 0.62)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# Warm key light from the front-left, cool rim from behind.
	_add_light(Vector3(-25.0, -35.0, 0.0), Color(1.0, 0.9, 0.75), 1.4)
	_add_light(Vector3(-10.0, 160.0, 0.0), Color(0.6, 0.7, 0.9), 0.5)

	_camera = Camera3D.new()
	_camera.fov = CAMERA_FOV
	_camera.near = 0.05
	_camera.far = 10.0
	_camera.current = true
	add_child(_camera)


## Shows a model scene (.glb/.tscn). With no model, the portrait stays empty
## and the card shows its placeholder silhouette.
func set_model_path(path: String) -> bool:
	if _model:
		_model.queue_free()
		_model = null
	if path == "" or not ResourceLoader.exists(path):
		return false
	var scene := load(path) as PackedScene
	if scene == null:
		return false
	_model = scene.instantiate() as Node3D
	add_child(_model)
	_pose_idle(_model)
	_bind_gear()
	refresh()
	return true


## Shows the items worn in this equipment on the headshot.
func set_equipment(equipment: Equipment) -> void:
	if _equipment:
		_equipment.changed.disconnect(refresh)
	_equipment = equipment
	if equipment:
		equipment.changed.connect(refresh)
	_bind_gear()
	refresh()


## Shows `who`'s Wounds on it, and redraws as they change: a moment after, once
## the blood's run.
func set_wounds_of(who: Node) -> void:
	if _model == null:
		return
	var shown := Wounds.mirror(who, _model)
	if shown:
		shown._source.changed.connect(_on_wounds_changed)
		refresh()


func _on_wounds_changed() -> void:
	var now := Time.get_ticks_msec()
	if now - _wounds_drawn > WOUNDS_EVERY:
		_wounds_drawn = now
		refresh()


## Draws the portrait again on the next frame.
func refresh() -> void:
	if _model == null:
		return
	# Wait so the idle pose, bone attachments and swapped gear (freed at the
	# end of a frame) are all in place first.
	for i in 2:
		if not is_inside_tree():
			return  # The scene's closing.
		await get_tree().process_frame
	if not is_instance_valid(_model):
		return
	var face := _face_position()
	var offset := Vector3(sin(CAMERA_YAW), 0.0, cos(CAMERA_YAW)) * CAMERA_DISTANCE
	_camera.look_at_from_position(face + offset, face, Vector3.UP)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _bind_gear() -> void:
	if _gear:
		_gear.queue_free()
		_gear = null
	if _model == null or _equipment == null:
		return
	_gear = GearVisuals.new()
	add_child(_gear)
	_gear.bind(_model, _equipment)


func _face_position() -> Vector3:
	var skeleton := _find_skeleton(_model)
	if skeleton:
		for bone_name in HEAD_BONES:
			var bone := skeleton.find_bone(bone_name)
			if bone >= 0:
				return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin + FACE_OFFSET
	return Vector3(0.0, FALLBACK_HEAD_HEIGHT, 0.0)


func _pose_idle(model: Node) -> void:
	var anim := _find_of_type(model, "AnimationPlayer") as AnimationPlayer
	if anim == null:
		return
	for clip in anim.get_animation_list():
		if clip.to_lower().ends_with("idle"):
			anim.play(clip)
			anim.seek(0.0, true)
			anim.pause()
			return


func _find_skeleton(node: Node) -> Skeleton3D:
	return _find_of_type(node, "Skeleton3D") as Skeleton3D


func _find_of_type(node: Node, type_name: String) -> Node:
	if node.is_class(type_name):
		return node
	for child in node.get_children():
		var found := _find_of_type(child, type_name)
		if found:
			return found
	return null


func _add_light(rotation_deg: Vector3, color: Color, energy: float) -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = rotation_deg
	light.light_color = color
	light.light_energy = energy
	add_child(light)

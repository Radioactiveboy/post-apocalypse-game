class_name NightFigure
extends Node3D
## Somebody stood where there's nobody (NightWatch): the end of the run, the
## skybridge, a chair in 4-31. Nothing to touch. It goes when you look away,
## or when you get near, or when your light does.

var _model: CharacterModel


func _ready() -> void:
	_model = CharacterModel.new()
	_model.name = "Model"
	_model.model_path = Npc.MODEL_PATH
	_model.extra_clips_path = Npc.CLIPS_PATH
	add_child(_model)
	var look := NightShift.shift_look(41)
	# The foreman's: a good coat, and the mask with the window in it.
	look["outfit"] = ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"]
	look["top"] = Color(0.16, 0.17, 0.18)
	look["height"] = 1.1
	look["build"] = 0.92
	look["gear"] = [["weld_plate", Color(0.3, 0.29, 0.28)], ["apron", Color(0.07, 0.06, 0.06)]]
	NpcLook.apply(_model, look)
	_model.use_clip("idle", "Idle_Weary")
	_model.add_action("sit", ["Sit"], true)
	visible = false


## Puts it at `at`, facing `toward`; `seated`, on something there.
func show_at(at: Vector3, toward: Vector3, seated := false) -> void:
	global_position = at
	var way := Vector3(toward.x - at.x, 0.0, toward.z - at.z).normalized()
	_model.snap_facing(way)
	if seated:
		_model.play_action_smooth("sit", 0.0)
	else:
		_model.end_action()
	visible = true


func vanish() -> void:
	visible = false


## Whether the camera could be looking at it.
func is_watched() -> bool:
	if not visible:
		return false
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return false
	var chest := global_position + Vector3.UP * 1.2
	if not eye.is_position_in_frustum(chest):
		return false
	var query := PhysicsRayQueryParameters3D.create(eye.global_position, chest, 1)
	# (Your own back's in the way, from behind you.)
	for player: CollisionObject3D in get_tree().get_nodes_in_group("player"):
		query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

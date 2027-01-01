class_name NightFigure
extends Node3D
## Somebody watching (NightWatch): at the end of the run, over the skybridge, in
## a chair in 4-31, writing. A good dark suit, and a mask nobody on this floor
## could afford. Who it is nobody says. They're gone when you look away, or get
## near, or when your light goes.

var _model: CharacterModel


func _ready() -> void:
	_model = CharacterModel.new()
	_model.name = "Model"
	_model.model_path = Npc.MODEL_PATH
	_model.extra_clips_path = Npc.CLIPS_PATH
	add_child(_model)
	NpcLook.apply(_model, {
		"outfit": ["toigo_male_suit_3", "shoes02", "toigo_gloves_short"], "top": Color(0.1, 0.1, 0.12), "legs": Color(0.1, 0.1, 0.12), "wraps": Color(0.05, 0.05, 0.05), "boots": Color(0.05, 0.05, 0.05),
		"hair": Color(0.5, 0.5, 0.52), "height": 1.06, "build": 0.88, "skin": Color(0.95, 0.9, 0.88),
		"gear": [["respirator", Color(0.85, 0.87, 0.9)], ["goggles", Color(0.8, 0.9, 1.0)]],
		"face": NpcCast.face_for({"seed": 7741, "race": "caucasian", "age": 0.6}),
	})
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

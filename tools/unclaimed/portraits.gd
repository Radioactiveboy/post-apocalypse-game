extends SceneTree
## Photographs the dead of Unclaimed Effects (UnclaimedFiles), and a few more
## people for the notices on its wall, as Dagbore's hiring office would have:
## against a stained wall, under one hard lamp. The sitters are the game's own
## people (CharacterModel, NpcLook), so they belong here. Clean pictures go to
## tools/unclaimed/photos, and print.py ages them. Needs a real renderer:
##
##     godot --path . --script res://tools/unclaimed/portraits.gd
##     godot --path . --script res://tools/unclaimed/portraits.gd -- only=krail,vey

const OUT := "res://tools/unclaimed/photos"
const SIZE := Vector2i(576, 768)
const CLIPS := "res://assets/characters/npc_clips.glb"
const HELMET := "res://assets/characters/helmet/miners_helmet.glb"

## "race" and "age" as NpcFace has them, "shapes" on top, "turn" of the head
## in degrees, and "lamp" how far round the light is.
const SITTERS := {
	"krail": {"race": "caucasian", "age": 0.35, "seed": 12, "features": 0, "turn": 9.0, "lamp": -48.0, "helmet": true, "outfit": ["male_worksuit01"], "top": Color(0.62, 0.52, 0.4), "hair": Color(0.7, 0.5, 0.35),
		"shapes": {"head-oval": 0.8, "chin-width-decr": 0.6, "chin-height-decr": 0.4, "chin-prominent-decr": 0.4, "nose-scale-horiz-decr": 0.6, "nose-scale-vert-decr": 0.45, "nose-point-width-decr": 0.4, "mouth-upperlip-volume-incr": 0.4, "mouth-lowerlip-volume-incr": 0.35, "eye-scale-incr": 0.35, "eyebrows-trans-up": 0.4, "neck-scale-horiz-decr": 0.6, "cheek-bones-incr": 0.4, "eye-bag-incr": 0.3}},
	"vey": {"race": "caucasian", "age": 0.5, "seed": 5, "turn": -8.0, "lamp": 50.0, "outfit": ["toigo_basic_tucked_t-shirt"], "top": Color(0.55, 0.5, 0.42), "hair": Color(0.45, 0.35, 0.28), "gear": [["scarf", Color(0.32, 0.27, 0.2)]]},
	"renn": {"race": "african", "age": 0.66, "seed": 21, "turn": 6.0, "lamp": -55.0, "shapes": {"age-old": 0.9, "head-age-incr": 0.9}, "outfit": ["male_casualsuit03"], "top": Color(0.6, 0.55, 0.48), "hair": Color(0.3, 0.29, 0.28)},
	"nishida": {"race": "asian", "age": 0.97, "seed": 8, "features": 0, "turn": -5.0, "lamp": 42.0, "outfit": ["toigo_fisherman_sweater"], "top": Color(0.55, 0.5, 0.46), "hair": Color(1.7, 1.7, 1.7), "gear": [["scarf", Color(0.4, 0.35, 0.3)]],
		"shapes": {"head-oval": 1.0, "nose-scale-vert-decr": 0.5, "nose-scale-horiz-decr": 0.4, "chin-width-decr": 0.9, "chin-height-decr": 0.4, "chin-prominent-decr": 0.4, "head-fat-decr": 0.4, "neck-scale-horiz-decr": 0.5, "cheek-bones-incr": 0.6, "eye-bag-incr": 0.6, "mouth-angles-up": 0.3, "age-old": 1.5, "head-age-incr": 1.4}},
	"stack": {"race": "caucasian", "age": 0.42, "seed": 33, "turn": 0.0, "lamp": -40.0, "outfit": ["male_worksuit01"], "top": Color(0.35, 0.4, 0.5), "hair": Color(0.25, 0.22, 0.2),
		"shapes": {"head-square": 0.6, "eye-bag-incr": 0.7, "mouth-angles-down": 0.4, "ear-flap-incr": 0.4}},
	"dray": {"race": "caucasian", "age": 0.78, "seed": 17, "turn": 10.0, "lamp": 55.0, "outfit": ["male_worksuit01"], "top": Color(0.45, 0.42, 0.38), "hair": Color(1.6, 1.55, 1.5), "shapes": {"age-old": 1.2, "head-age-incr": 1.2, "eye-bag-incr": 0.8}, "skin": "old_bearded", "gear": [["beanie", Color(0.26, 0.24, 0.22)]]},
	"wall_1": {"race": "asian", "age": 0.2, "seed": 41, "turn": -6.0, "lamp": 45.0, "outfit": ["sweatshirt"], "top": Color(0.5, 0.45, 0.4)},
	"wall_2": {"race": "african", "age": 0.4, "seed": 52, "turn": 7.0, "lamp": -50.0, "outfit": ["male_worksuit01"], "top": Color(0.5, 0.45, 0.35), "helmet": true},
	"wall_3": {"race": "asian", "age": 0.6, "seed": 63, "turn": 3.0, "lamp": -42.0, "outfit": ["male_casualsuit01"], "top": Color(0.45, 0.42, 0.4), "hair": Color(0.3, 0.3, 0.3)},
	"wall_4": {"race": "caucasian", "age": 0.15, "seed": 74, "turn": -9.0, "lamp": 52.0, "outfit": ["toigo_fisherman_sweater"], "top": Color(0.6, 0.52, 0.42), "hair": Color(1.2, 0.8, 0.5)},
	"wall_5": {"race": "african", "age": 0.9, "seed": 85, "turn": 5.0, "lamp": -48.0, "shapes": {"age-old": 1.2, "head-age-incr": 1.2}, "outfit": ["male_casualsuit05"], "top": Color(0.5, 0.46, 0.42), "hair": Color(1.8, 1.8, 1.8)},
	"wall_6": {"race": "caucasian", "age": 0.55, "seed": 96, "turn": 0.0, "lamp": 45.0, "outfit": ["male_worksuit01"], "top": Color(0.4, 0.42, 0.4), "bald": true},
}

var _only := ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
	_run.call_deferred()


func _run() -> void:
	for id: String in SITTERS:
		if _only == "" or id in _only.split(","):
			await _sit(id, SITTERS[id])
	if _only == "" or "child" in _only.split(","):
		await _window()
	quit()


func _studio(key_turn: float, backdrop: Color) -> SubViewport:
	var studio := SubViewport.new()
	studio.size = SIZE
	studio.own_world_3d = true
	studio.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	studio.msaa_3d = Viewport.MSAA_4X
	root.add_child(studio)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = backdrop
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.07
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_radius = 0.12
	env.ssao_intensity = 3.0
	var holder := WorldEnvironment.new()
	holder.environment = env
	studio.add_child(holder)
	if key_turn != 0.0:
		_lamp(studio, Vector3(0.0, 1.62, 0.0) + Basis(Vector3.UP, deg_to_rad(key_turn)) * Vector3(0.0, 0.36, 1.0), 0.85, 0.06)
		_lamp(studio, Vector3(0.0, 1.62, 0.0) + Basis(Vector3.UP, deg_to_rad(-key_turn)) * Vector3(0.0, 0.0, 1.5), 0.13, 0.3)
		_lamp(studio, Vector3(0.35 * signf(key_turn), 2.05, -0.55), 0.22, 0.1)
	return studio


func _lamp(studio: SubViewport, at: Vector3, energy: float, across: float) -> void:
	var light := SpotLight3D.new()
	light.spot_range = 6.0
	light.spot_angle = 50.0
	light.light_energy = energy
	light.light_size = across
	light.light_specular = 0.03
	light.shadow_enabled = true
	light.shadow_bias = 0.02
	light.shadow_normal_bias = 0.4
	studio.add_child(light)
	light.look_at_from_position(at, Vector3(0.0, 1.6, 0.0))


func _person(studio: SubViewport, sitter: Dictionary, clip := "Idle") -> CharacterModel:
	var rng := RandomNumberGenerator.new()
	rng.seed = sitter["seed"]
	var face := NpcFace.random(rng, {"race": sitter["race"], "age": sitter["age"]})
	if sitter.get("features", 1) == 0:
		# Only what's asked for, and where they're from.
		for shape: String in (face["shapes"] as Dictionary).keys():
			if not shape.begins_with("race") and not "age" in shape:
				face["shapes"].erase(shape)
	# Tired, not cross.
	face["shapes"].erase("eyebrows-angle-down")
	face["shapes"]["eyebrows-angle-up"] = 0.8
	(face["shapes"] as Dictionary).merge(sitter.get("shapes", {}), true)
	face["skin_texture"] = sitter.get("skin", "%s_%s" % ["young" if sitter["age"] < 0.3 else "middleage" if sitter["age"] < 0.7 else "old", sitter["race"]])
	var look := {"face": face, "outfit": sitter["outfit"], "gear": sitter.get("gear", []), "bald": sitter.get("bald", false) or sitter.get("helmet", false)}
	for key: String in ["top", "hat", "hair"]:
		if sitter.has(key):
			look[key] = sitter[key]
	var model := CharacterModel.new()
	model.model_path = "res://assets/characters/player.glb"
	studio.add_child(model)
	model.add_clip_library(CLIPS, "npc")
	NpcLook.apply(model, look)
	model.snap_facing(Vector3.BACK)
	model.use_clip("idle", clip)
	return model


func _sit(id: String, sitter: Dictionary) -> void:
	var studio := _studio(sitter["lamp"], Color(0.12, 0.12, 0.12))
	var wall := MeshInstance3D.new()
	var board := BoxMesh.new()
	board.size = Vector3(4.0, 4.0, 0.1)
	wall.mesh = board
	wall.material_override = MegablockKit.concrete()
	wall.position = Vector3(0.0, 1.6, -0.75)
	studio.add_child(wall)
	var model := _person(studio, sitter)
	for i in 20:
		await process_frame
	model.set_process(false)
	for tree: AnimationTree in model.find_children("*", "AnimationTree", true, false):
		tree.active = false
	# Chin level, turned a little, and looking down the lens.
	var skeleton := model.get_skeleton()
	var head := _level(skeleton, sitter["turn"])
	if sitter.get("helmet", false):
		var hat := GearVisuals.make_miners_helmet()
		studio.add_child(hat)
		var turned := Basis(Vector3.UP, deg_to_rad(sitter["turn"]))
		hat.global_transform = Transform3D(turned * Basis(Vector3.RIGHT, deg_to_rad(GearVisuals.HELMET_TILT)), skeleton.global_transform * skeleton.get_bone_global_pose(head).origin + turned * GearVisuals.HELMET_OFFSET)
	var camera := Camera3D.new()
	camera.fov = 13.5
	studio.add_child(camera)
	var face := skeleton.global_transform * skeleton.get_bone_global_pose(head).origin + Vector3(0.0, 0.055, 0.0)
	camera.look_at_from_position(face + Vector3(0.0, 0.02, 1.55), face)
	await _develop(studio, id)


## Squares the head up, `turn` degrees round. Returns its bone.
func _level(skeleton: Skeleton3D, turn: float) -> int:
	var head := skeleton.find_bone("head")
	var pose := skeleton.get_bone_global_pose(head)
	pose.basis = Basis(Vector3.UP, deg_to_rad(turn)) * skeleton.get_bone_global_rest(head).basis
	skeleton.set_bone_global_pose(head, pose)
	return head


## Swings a bone so that the next one along lies in direction `way`.
func _aim(skeleton: Skeleton3D, bone: String, next: String, way: Vector3) -> void:
	var id := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(id)
	var now := (skeleton.get_bone_global_pose(skeleton.find_bone(next)).origin - pose.origin).normalized()
	pose.basis = Basis(Quaternion(now, way.normalized())) * pose.basis
	skeleton.set_bone_global_pose(id, pose)


## Anselm Dray's photograph: a child behind a dirty hab window, a hand up.
func _window() -> void:
	var studio := _studio(0.0, Color(0.05, 0.05, 0.05))
	var sitter := {"race": "caucasian", "age": 0.0, "seed": 3, "features": 0, "outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants"], "top": Color(0.6, 0.5, 0.4), "hair": Color(0.9, 0.7, 0.5),
		"shapes": {"age-young": 1.0, "head-round": 1.0, "chin-width-decr": 0.6, "chin-height-decr": 0.5, "chin-prominent-decr": 0.6, "nose-scale-vert-decr": 0.6, "nose-scale-horiz-decr": 0.5, "eye-scale-incr": 0.8, "neck-scale-horiz-decr": 0.6, "cheek-volume-incr": 0.6, "eyebrows-trans-up": 0.4}}
	var model := _person(studio, sitter)
	for i in 20:
		await process_frame
	model.set_process(false)
	for tree: AnimationTree in model.find_children("*", "AnimationTree", true, false):
		tree.active = false
	model.scale = Vector3.ONE * 0.62
	var skeleton := model.get_skeleton()
	var head := _level(skeleton, 0.0)
	skeleton.set_bone_pose_scale(head, Vector3.ONE * 1.32)
	_aim(skeleton, "upperarm_l", "lowerarm_l", Vector3(0.55, -0.35, 0.6))
	_aim(skeleton, "lowerarm_l", "hand_l", Vector3(0.15, 1.0, 0.25))
	_aim(skeleton, "hand_l", "middle_01_l", Vector3(0.0, 1.0, 0.05))
	for finger: String in ["index", "middle", "ring", "pinky"]:
		for k in 2:
			_aim(skeleton, "%s_0%d_l" % [finger, k + 1], "%s_0%d_l" % [finger, k + 2], Vector3({"index": 0.12, "middle": 0.02, "ring": -0.08, "pinky": -0.2}[finger] * -1.0, 1.0, 0.0))
	var batch := MeshBatch.new()
	var frame := UnclaimedKit.rust()
	for x: float in [-0.46, 0.0, 0.46]:
		batch.box(frame, Vector3(0.045, 1.4, 0.06), Transform3D(Basis.IDENTITY, Vector3(x - 0.12, 0.95, 0.36)), false)
	for y: float in [0.45, 0.78, 1.4]:
		batch.box(frame, Vector3(1.05, 0.045, 0.06), Transform3D(Basis.IDENTITY, Vector3(-0.12, y, 0.36)), false)
	for s: float in [-1.0, 1.0]:
		batch.box(MegablockKit.concrete(), Vector3(1.0, 3.0, 0.2), Transform3D(Basis.IDENTITY, Vector3(-0.12 + s * 1.0, 1.0, 0.32)), false)
	batch.box(MegablockKit.concrete(), Vector3(3.0, 1.0, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.92, 0.32)), false)
	batch.box(MegablockKit.concrete(), Vector3(3.0, 1.0, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.08, 0.32)), false)
	batch.box(MegablockKit.concrete(), Vector3(4.0, 3.0, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, -1.6)), false)
	var place := Node3D.new()
	studio.add_child(place)
	batch.build(place, "Window")
	_lamp(studio, Vector3(-0.9, 1.7, 2.4), 1.3, 0.2)
	_lamp(studio, Vector3(0.7, 1.7, -0.9), 1.5, 0.1)
	var camera := Camera3D.new()
	camera.fov = 15.5
	studio.add_child(camera)
	camera.look_at_from_position(Vector3(0.1, 1.05, 2.7), Vector3(0.1, 0.97, 0.36))
	await _develop(studio, "child")


func _develop(studio: SubViewport, id: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	studio.get_texture().get_image().save_jpg(OUT.path_join(id + ".jpg"), 0.95)
	print(id)
	studio.free()

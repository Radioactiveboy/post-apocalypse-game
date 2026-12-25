extends SceneTree
## Stands a crew in a row and photographs them, front and back: every thug's
## kit (ThugLook.KITS), the Kings on guard, the Kings in the gym, the ones with
## names, and a thug stripped a piece at a time. Needs a real renderer.
##
##     godot --path . --script res://tools/combat/lookbook.gd -- shots=/tmp/looks
##     (and again with --rendering-method gl_compatibility; "only=thugs,guards" picks rows)
##
## With "turn" each of them is photographed close up instead, all the way
## round and in the middle of a walk, a run, a punch and being hit, to look
## for clipping. "clips" paints the skin magenta, trousers green and belts
## yellow while it's at it, so anything poking through stands out, and
## "which=0,3" does only those in the row.

const SPACING := 0.95
const COMBAT_CLIPS := "res://assets/characters/player_combat.glb"

var _shots := "/tmp/looks"
var _only := ""
var _turn := false
var _clips := false
var _which := ""
## Clip and how far into it, for "turn".
const POSES: Array[Array] = [["Idle_Tough", 0.0], ["Walk", 0.3], ["Run", 0.5], ["Punch_Cross", 0.3], ["Hit", 0.3], ["Idle_Hands_On_Hips", 0.0]]


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
		elif arg.begins_with("only="):
			_only = arg.trim_prefix("only=")
		elif arg == "turn":
			_turn = true
		elif arg == "clips":
			_clips = true
		elif arg.begins_with("which="):
			_which = arg.trim_prefix("which=")
	DirAccess.make_dir_recursive_absolute(_shots)
	_run.call_deferred()


func _run() -> void:
	_build_studio()
	var rows := {
		"thugs": range(ThugLook.KITS.size()).map(func(k: int) -> Dictionary: return ThugLook.kitted(k)),
		"guards": range(KingsLook.GUARD_KITS.size()).map(func(k: int) -> Dictionary: return KingsLook.guard(k, _king(k))),
		"gym": range(KingsLook.GYM_KITS.size()).map(func(k: int) -> Dictionary: return KingsLook.gym(k, _king(k + 20))),
		"named": [TheKing.new().look, _with_face(PitFighter.LOOK, PitFighter.FACE), _with_face(EventLines.KING["look"], EventLines.KING["face"]),
			_with_face(EventLines.COLLECTOR["look"], EventLines.COLLECTOR["face"]), _with_face(EventLines.MUSCLE["look"], EventLines.MUSCLE["face"]), _with_face(EventLines.THUG["look"], EventLines.THUG["face"])],
		"stripped": [0, 1, 2, 3, 4, 5].map(func(gone: int) -> Array: return [ThugLook.kitted(3), gone]),
	}
	for row: String in rows:
		if _only == "" or row in _only.split(","):
			if _turn:
				await _shoot_turning(row, rows[row])
			else:
				await _shoot(row, rows[row])
	quit()


static func _king(k: int) -> Dictionary:
	return {"height": 1.04 + 0.015 * (k % 5), "build": 1.18 + 0.03 * (k % 5), "face": NpcCast.face_for({"seed": 6101 + k * 11, "race": NpcFace.RACES[k % 3], "age": 0.25 + 0.05 * (k % 5)})}


static func _with_face(look: Dictionary, face: Dictionary) -> Dictionary:
	var whole := look.duplicate(true)
	whole["face"] = NpcCast.face_for(face)
	return whole


func _shoot(row: String, looks: Array) -> void:
	var line := Node3D.new()
	root.add_child(line)
	for i in looks.size():
		var model := CharacterModel.new()
		model.model_path = "res://assets/characters/player.glb"
		line.add_child(model)
		model.add_clip_library(KingsEnforcer.NPC_CLIPS, "npc")
		model.use_clip("idle", ["Idle_Tough", "Idle", "Idle_Hands_On_Hips"][i % 3])
		model.position.x = (i - (looks.size() - 1) / 2.0) * SPACING
		model.snap_facing(Vector3.BACK)
		if looks[i] is Array:
			NpcLook.apply(model, looks[i][0])
			var worn := Equipment.new()
			var outfit := ThugLook.outfit_of(looks[i][0])
			for slot: String in outfit.keys().slice(looks[i][1]):
				worn.wear(slot, outfit[slot])
			NpcLook.apply(model, ThugLook.stripped(looks[i][0], worn))
		else:
			NpcLook.apply(model, looks[i])
	var camera := root.get_node("Camera") as Camera3D
	camera.size = looks.size() * SPACING * 9.0 / 16.0 + 0.1
	for side: Array in [["front", 1.0], ["back", -1.0]]:
		camera.position = Vector3(0.0, 1.35, 6.0 * side[1])
		camera.look_at(Vector3(0.0, 1.0, 0.0))
		for i in 12:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(_shots.path_join("%s-%s.jpg" % [row, side[0]]), 0.92)
		if row == "stripped":
			break
	# And their faces, a few at a time.
	for first in range(0, looks.size() if row != "stripped" else 0, 5):
		var middle := line.get_child(mini(first + 2, looks.size() - 1)) as Node3D
		camera.size = 2.5
		camera.position = Vector3(middle.position.x, 1.7, 5.0)
		camera.look_at(Vector3(middle.position.x, 1.5, 0.0))
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(_shots.path_join("%s-close-%d.jpg" % [row, first / 5 + 1]), 0.92)
	line.queue_free()
	await process_frame


## One sheet each: four of him side by side, turned a quarter each, a row per pose.
func _shoot_turning(row: String, looks: Array) -> void:
	root.size = Vector2i(1600, 1000)
	var camera := root.get_node("Camera") as Camera3D
	camera.size = 1.8
	for i in looks.size():
		if _which != "" and not str(i) in _which.split(","):
			continue
		var line := Node3D.new()
		root.add_child(line)
		var models: Array[CharacterModel] = []
		for side in 4:
			var model := CharacterModel.new()
			model.model_path = "res://assets/characters/player.glb"
			model.extra_clips_path = COMBAT_CLIPS
			line.add_child(model)
			NpcLook.apply(model, looks[i])
			model.position.x = (side - 1.5) * 0.72
			model.snap_facing(Vector3.BACK.rotated(Vector3.UP, side * PI / 2.0))
			model.set_process(false)
			if _clips:
				_paint_parts(model)
			models.append(model)
		camera.position = Vector3(0.0, 1.12, 6.0)
		camera.look_at(Vector3(0.0, 1.12, 0.0))
		for pose: Array in POSES:
			for model in models:
				_hold(model, pose[0], pose[1])
			for f in 4:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(_shots.path_join("%s-%d-%s%s.jpg" % [row, i, pose[0], "-clips" if _clips else ""]), 0.9)
		line.queue_free()
		await process_frame


## Stops him `part` of the way through a clip.
static func _hold(model: CharacterModel, clip: String, part: float) -> void:
	var tree := model.find_children("*", "AnimationTree", true, false)
	if not tree.is_empty():
		(tree[0] as AnimationTree).active = false
	for player: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
		for clip_name in player.get_animation_list():
			if clip_name.get_file() == clip:
				player.play(clip_name, 0.0)
				player.seek(player.get_animation(clip_name).length * part, true)
				player.pause()
				return
	push_warning("lookbook: no clip " + clip)


static func _paint_parts(model: CharacterModel) -> void:
	for mesh_instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var key: String = mesh_instance.get_meta("look_key", "")
		if mesh_instance.name == "WeightBelt":
			key = "waist"
		if key in ["skin", "legs", "waist"]:
			var paint := StandardMaterial3D.new()
			paint.albedo_color = {"skin": Color(1.0, 0.0, 1.0), "legs": Color(0.0, 0.8, 0.1), "waist": Color(1.0, 0.9, 0.0)}[key]
			for s in mesh_instance.mesh.get_surface_count():
				mesh_instance.set_surface_override_material(s, paint)


func _build_studio() -> void:
	root.size = Vector2i(1600, 900)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.21, 0.23)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.4
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.add_child(world)
	for spec: Array in [[Vector3(-35.0, 35.0, 0.0), 0.75], [Vector3(-30.0, 215.0, 0.0), 0.5]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.shadow_enabled = true
		root.add_child(light)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	ground.mesh = plane
	var floor_paint := StandardMaterial3D.new()
	floor_paint.albedo_color = Color(0.22, 0.22, 0.23)
	plane.material = floor_paint
	root.add_child(ground)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.make_current()

extends SceneTree
## Checks that faces wake, blink, look, talk, wince and go back to how they
## were, and how long it all takes. Fails with a non-zero exit code.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/character/check_faces.gd

const CROWD := 14

var _failed := 0
var _camera: Camera3D


func _initialize() -> void:
	seed(3)
	_run.call_deferred()


func _check(what: String, ok: bool) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1


func _npc(at: Vector3, look := {}) -> Npc:
	var npc := Npc.new()
	npc.anchored = true
	npc.look = look if not look.is_empty() else {"outfit": ["gym_tee", "joggers", "trainers"], "face": NpcCast.face_for({"seed": randi() % 900})}
	npc.position = at
	root.add_child(npc)
	npc.model.snap_facing(Vector3.BACK)
	return npc


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


## The most each shape is seen at over some frames.
func _peaks(face: CharacterFace, frames: int) -> Dictionary:
	var peaks := {}
	for f in frames:
		await process_frame
		for part in face._parts:
			for b in (part[1] as PackedInt32Array).size():
				var shape := CharacterFace.SHAPES[part[1][b]]
				peaks[shape] = maxf(peaks.get(shape, 0.0), (part[0] as MeshInstance3D).get_blend_shape_value(b))
	return peaks


func _meshes(npc: Npc) -> Dictionary:
	var found := {}
	for node in npc.model.get_skeleton().get_children():
		if node is MeshInstance3D and not node.is_queued_for_deletion():
			found[str(node.name)] = (node as MeshInstance3D).mesh
	return found


func _run() -> void:
	_camera = Camera3D.new()
	root.add_child(_camera)
	_camera.position = Vector3(0.0, 1.7, 40.0)
	_camera.make_current()
	var npc := _npc(Vector3.ZERO)
	var face := CharacterFace.of(npc.get_node("Voice"))
	_check("found from the voice", face != null and face == npc.model.face)
	await _wait(40)
	_check("asleep from afar", not face._ready_to_move and face._parts.is_empty())
	var before := _meshes(npc)

	_camera.position.z = 2.0
	var frames := 0
	while not face._ready_to_move and frames < 200:
		await process_frame
		frames += 1
	print("      ready in ", frames, " frames")
	_check("wakes up close", face._ready_to_move)
	_check("the face and the body share out the triangles", _triangles(face._skin.mesh) + _triangles(face._skin_of.mesh) == _triangles(before["survivor_npcbody"]))
	var idle: Dictionary = await _peaks(face, 600)
	_check("blinks", idle.get("blink", 0.0) > 0.35)
	_check("looks about", maxf(idle.get("look_left", 0.0), idle.get("look_right", 0.0)) > 0.15)
	_check("keeps its mouth shut", idle.get("say_aa", 0.0) < 0.05 and idle.get("jaw", 0.0) < 0.05)

	npc.say("Water's gone up again, and what are we going to do about it?")
	var talk: Dictionary = await _peaks(face, 90)
	var spoken := 0
	for shape: String in talk:
		if shape.begins_with("say_") and talk[shape] > 0.3:
			spoken += 1
	_check("says it with %d mouth shapes" % spoken, spoken >= 3)
	await _wait(120)
	var quiet: Dictionary = await _peaks(face, 5)
	_check("stops talking", quiet.get("say_aa", 0.0) < 0.05 and quiet.get("say_E", 0.0) < 0.05)
	CombatText.say(npc, "Get lost!")
	var shout: Dictionary = await _peaks(face, 60)
	_check("shouts without a voice", shout.get("say_E", 0.0) + shout.get("say_O", 0.0) > 0.3)

	npc.play_action("hit")
	var hit: Dictionary = await _peaks(face, 20)
	_check("winces", hit.get("bare", 0.0) > 0.4 and hit.get("brow_down", 0.0) > 0.5)
	npc.play_action("death")
	await _wait(90)
	var out: Dictionary = await _peaks(face, 5)
	_check("eyes shut lying down", out.get("blink", 0.0) > 0.35)
	npc.stop_action()

	npc.look = {"outfit": ["male_worksuit01", "shoes02", "wdg_scruffy_beard", "ski_mask"], "face": NpcCast.face_for({"seed": 5})}
	NpcLook.apply(npc.model, npc.look)
	var dressed := _meshes(npc)
	_check("lets go to be dressed again", not dressed.has("FaceSkin") and not dressed.values().any(func(mesh: ArrayMesh) -> bool: return mesh.get_blend_shape_count() > 0))
	await _wait(120)
	_check("and wakes in the new clothes", face._ready_to_move and face._muffle < 1.0)
	_camera.position.z = 40.0
	await _wait(60)
	_check("put back as it was", _meshes(npc) == dressed)

	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	floor_shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)
	var thug := Thug.new()
	thug.position = Vector3(20.0, 0.0, 0.0)
	root.add_child(thug)
	_camera.position = Vector3(20.0, 1.7, 2.0)
	await _wait(90)
	var scowl: CharacterFace = CharacterFace.of(thug)
	_check("a thug has one too", scowl != null and scowl._ready_to_move)
	thug.engaged_changed.emit(true)
	var angry: Dictionary = await _peaks(scowl, 60)
	_check("scowls in a fight", angry.get("brow_down", 0.0) > 0.8)
	thug.take_hit(5.0, npc, Vector3.BACK)
	var struck: Dictionary = await _peaks(scowl, 15)
	_check("winces when it lands", struck.get("bare", 0.0) > angry.get("bare", 0.0) + 0.15)
	thug.stats.damage(9999.0)
	await _wait(90)
	_check("and goes slack when he's dead", scowl._state == "dead" and scowl._lids > 0.6)
	thug.queue_free()
	_camera.position = Vector3(0.0, 1.7, 40.0)
	await _wait(60)

	var crowd: Array[Npc] = []
	for i in CROWD:
		crowd.append(_npc(Vector3(i * 0.7 - 5.0, 0.0, 0.0)))
	_camera.position.z = 3.0
	var worst := 0.0
	for i in 400:
		await process_frame
		worst = maxf(worst, float(CharacterFace.slowest_job) / 1000.0)
	_check("no more than %d awake" % CharacterFace.MOST, CharacterFace._awake.size() == CharacterFace.MOST)
	var began := Time.get_ticks_usec()
	for i in 100:
		for person in crowd:
			person.model.face._process(1.0 / 60.0)
	print("      %d faces take %.2f ms a frame; the slowest step of getting one ready took %.1f ms" % [CROWD, (Time.get_ticks_usec() - began) / 100000.0, worst])
	for person in crowd:
		person.queue_free()
	npc.queue_free()
	await _wait(3)
	_check("nobody left behind", CharacterFace._awake.is_empty())
	print("faces: ", "all fine" if _failed == 0 else "%d failed" % _failed)
	quit(1 if _failed > 0 else 0)


func _triangles(mesh: ArrayMesh) -> int:
	return mesh.surface_get_array_index_len(0) / 3

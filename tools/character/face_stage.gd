extends SceneTree
## Films faces close up, to check them and to compare one version of the game
## with another. Needs a real renderer.
##
##     godot --path . --script res://tools/character/face_stage.gd -- out=/tmp/faces take=shapes
##     (also with --rendering-method gl_compatibility)
##     ffmpeg -framerate 30 -i /tmp/faces/talk-%04d.jpg talk.mp4
##
## take=shapes  one still of every shape and mood, on one head
## take=lids    the same head shutting its eyes, a tenth at a time
## take=idle    three people waiting about
## take=talk    three people talking in turn, with what they say in talk.wav
## take=fight   three thugs squaring up, hit and knocked out
## before       leaves the faces as they were before they could move
## seconds=N    how long the film is; who=N the head for the stills

const FPS := 30

var _out := "/tmp/faces"
var _take := "idle"
var _seconds := 8.0
var _who := 0
var _before := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):
			_out = arg.trim_prefix("out=")
		elif arg.begins_with("take="):
			_take = arg.trim_prefix("take=")
		elif arg.begins_with("seconds="):
			_seconds = float(arg.trim_prefix("seconds="))
		elif arg.begins_with("who="):
			_who = int(arg.trim_prefix("who="))
		elif arg == "before":
			_before = true
	DirAccess.make_dir_recursive_absolute(_out)
	seed(7)
	_run.call_deferred()


static func _people() -> Array[Dictionary]:
	var people: Array[Dictionary] = []
	for id: String in ["fukuda", "shimizu", "grue"]:
		for person: Dictionary in NpcCast.ATRIUM:
			if person["id"] == id:
				var look: Dictionary = person["look"].duplicate(true)
				look["face"] = NpcCast.face_for(person["face"])
				people.append({"look": look, "voice": person.get("voice", {})})
	for face: Array in [[14, "caucasian", 0.2], [23, "african", 0.5], [93, "asian", 0.95]]:
		people.append({"look": {"outfit": ["gym_tee", "joggers", "trainers"], "face": NpcCast.face_for({"seed": face[0], "race": face[1], "age": face[2]})}, "voice": {}})
	return people


static func _thugs() -> Array[Dictionary]:
	var thugs: Array[Dictionary] = []
	for i in 3:
		thugs.append({"look": {"outfit": ["gym_singlet", "joggers", "trainers"], "bald": i != 1, "build": 1.15, "height": 1.03,
			"face": NpcCast.face_for({"seed": [6112, 73, 41][i], "race": ["african", "caucasian", "asian"][i], "age": 0.4})}, "voice": {}})
	return thugs


func _run() -> void:
	var cast := _thugs() if _take == "fight" else _people()
	if _take == "talk":
		cast = cast.slice(0, 3)
	elif _take == "idle":
		cast = [cast[0], cast[3], cast[4]]
	elif _take in ["shapes", "lids"]:
		cast = [cast[_who]]
	var columns := mini(cast.size(), 3)
	var rows := ceili(cast.size() / 3.0)
	root.size = Vector2i(1260, 420 * rows) if _take not in ["shapes", "lids"] else Vector2i(480, 560)
	root.msaa_3d = Viewport.MSAA_DISABLED
	# Each in a window of their own, all at the same distance.
	var people: Array[Npc] = []
	for i in cast.size():
		var view := SubViewport.new()
		view.own_world_3d = true
		view.size = Vector2i(root.size.x / columns, root.size.y / rows)
		view.msaa_3d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var picture := TextureRect.new()
		picture.texture = view.get_texture()
		picture.position = Vector2(i % columns, i / columns) * Vector2(view.size)
		root.add_child(picture)
		_light(view)
		var npc := Npc.new()
		npc.look = cast[i]["look"]
		npc.voice = cast[i]["voice"]
		npc.npc_id = "stage_%d" % i
		npc.idle = "Idle"
		npc.anchored = true
		view.add_child(npc)
		npc.model.snap_facing(Vector3.BACK)
		if _before:
			CharacterFace.of(npc).set_process(false)
		var camera := Camera3D.new()
		camera.fov = 18.0
		view.add_child(camera)
		var tall := npc.model.scale.y
		camera.look_at_from_position(Vector3(0.16, 1.73 * tall, 1.02), Vector3(0.0, 1.70 * tall, 0.05))
		camera.make_current()
		people.append(npc)
	for i in 60:
		await process_frame
	if _take in ["shapes", "lids"]:
		await _stills(people[0])
	else:
		await _film(people)
	quit()


func _film(people: Array[Npc]) -> void:
	const LINES: Array[String] = ["You look like somebody who could use a hot meal. Sit down, before it goes cold!", "Water's gone up again. Three chits a litre, and what are we going to do about it?", "I saw them. Down by the old pumps, moving about in the dark... Nobody believes me."]
	for i in people.size():
		if _take == "talk":
			DialogueVoice.warm_up(people[i].voice)
	if _take == "talk":
		for i in 60:
			await process_frame
	var said: Array = people.map(func(npc: Npc) -> Array: return DialogueVoice.plan(LINES[people.find(npc) % 3], npc.voice))
	var sound := PackedFloat32Array()
	sound.resize(int(_seconds * DialogueVoice.MIX_RATE))
	# One after another.
	var starts: Array[float] = []
	var next := 0.4
	for i in people.size():
		starts.append(next)
		if not said[i].is_empty():
			next += float(said[i][-1]["at"]) / DialogueVoice.chars_per_second(people[i].voice) + 0.7
	for f in int(_seconds * FPS):
		var t := float(f) / FPS
		for i in people.size():
			var npc := people[i]
			var face := CharacterFace.of(npc)
			if _take == "talk":
				npc.model.look_at_point(Vector3(0.1, 1.7, 1.4))
				while not said[i].is_empty() and float(said[i][0]["at"]) / DialogueVoice.chars_per_second(npc.voice) < t - starts[i]:
					var syllable: Dictionary = said[i].pop_front()
					var stream := DialogueVoice.speak(npc.get_node("Voice"), npc.voice, syllable["id"], syllable["pitch"], syllable["db"]) as AudioStreamWAV
					_mix(sound, stream, t, syllable["pitch"], db_to_linear(syllable["db"]))
			elif _take == "fight" and face:
				npc.model.look_at_point(Vector3(0.1, 1.7, 1.4))
				face.mood = "" if f < FPS else "angry"
				if f == int((2.2 + i * 0.25) * FPS):
					face.talk("You're DEAD! Come here!")
				if f in [int((3.8 + i * 0.3) * FPS), int((5.2 + i * 0.3) * FPS)]:
					face.wince()
				if t > 6.6 + i * 0.3:
					face.mood = "dead"
		await _save("%s-%04d" % [_take, f])
	if _take == "talk":
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = DialogueVoice.MIX_RATE
		var data := PackedByteArray()
		data.resize(sound.size() * 2)
		for n in sound.size():
			data.encode_s16(n * 2, int(clampf(sound[n], -1.0, 1.0) * 32767.0))
		wav.data = data
		wav.save_to_wav(_out.path_join("talk.wav"))


func _mix(sound: PackedFloat32Array, stream: AudioStreamWAV, at: float, pitch: float, gain: float) -> void:
	var from := int(at * DialogueVoice.MIX_RATE)
	for n in int(stream.data.size() / 2.0 / pitch):
		if from + n < sound.size():
			sound[from + n] += stream.data.decode_s16(int(n * pitch) * 2) / 32768.0 * gain * 0.7


func _stills(npc: Npc) -> void:
	var face := CharacterFace.of(npc)
	face.set_process(false)
	(npc.model.find_children("*", "AnimationTree", true, false)[0] as AnimationTree).active = false
	var none := PackedFloat32Array()
	none.resize(CharacterFace.SHAPES.size())
	var number := 0
	print("shuts at ", face._lid_reach)
	var shots := {"calm": {}, "half shut": {"lids": 0.5}, "shut": {"lids": 1.0}}
	if _take == "lids":
		shots = {}
		for i in 11:
			shots["lids %d" % (i * 10)] = {"lids": i / 10.0}
	for shape: String in CharacterFace.SHAPES if _take == "shapes" else []:
		if not shape.begins_with("blink"):
			shots[shape] = {shape: 1.0}
	for feeling: String in CharacterFace.MOODS if _take == "shapes" else {}:
		if feeling != "calm":
			shots["mood " + feeling] = CharacterFace.MOODS[feeling]
	for shot: String in shots:
		face._feel = CharacterFace._pose(shots[shot])
		face._lids = shots[shot].get("lids", 0.0)
		face._say = none.duplicate()
		face._aim = {"look_up": Vector2(0, 1), "look_down": Vector2(0, -1), "look_left": Vector2(1, 0), "look_right": Vector2(-1, 0)}.get(shot, Vector2.ZERO) * CharacterFace.LOOK_FULL
		face._blink = -1.0
		face._show()
		for i in 2:
			await process_frame
		await _save("%02d-%s" % [number, shot.replace(" ", "_")])
		number += 1


func _save(file: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(_out.path_join(file + ".jpg"), 0.93)


func _light(view: SubViewport) -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.12, 0.125, 0.14)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.7, 0.78, 0.9)
	world.environment.ambient_light_energy = 0.35
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	view.add_child(world)
	for spec: Array in [[Vector3(-32.0, 42.0, 0.0), 0.55, Color(1.0, 0.95, 0.88)], [Vector3(-20.0, 205.0, 0.0), 0.8, Color(0.75, 0.85, 1.0)]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.light_color = spec[2]
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 6.0
		view.add_child(light)

extends SceneTree
## Films townsfolk going about it on an empty floor: a street of people walking,
## then people busy at things. For before and after films, and to measure how
## far feet slide.
##
##     godot --path . --fixed-fps 30 --write-movie people.avi --script res://tools/character/npc_stage.gd
##
## With --headless and --fixed-fps 60 it prints how far planted feet slide.
## "body=heavy" gives everybody that sort of body (BodyShape). "part=walks" or "part=tasks" runs one of them. "shots=/folder" saves a picture every
## other second instead of filming.

const WALK_TIME := 13.0
const TASK_TIME := 26.0
const LOW := 0.05

var _part := ""
var _shots := ""
var _body := ""
var _stage: Node3D
var _camera: Camera3D
var _people: Array[Npc] = []
var _aim := Vector3.ZERO  # What the camera is following


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("part="):
			_part = arg.trim_prefix("part=")
		elif arg.begins_with("body="):
			_body = arg.trim_prefix("body=")
		elif arg.begins_with("shots="):
			_shots = arg.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(_shots)
	_run.call_deferred()


func _run() -> void:
	seed(5)
	_build()
	for i in 5:
		await physics_frame
	if _part in ["", "walks"]:
		await _walks()
	for person in _people:
		person.queue_free()
	_people.clear()
	if _part in ["", "tasks"]:
		await _tasks()
	quit()


## Eight of the cast come down the street, turn and go back.
func _walks() -> void:
	var cast := NpcCast.atrium()
	var ids := ["pip", "dunmore", "aske", "rook", "grue", "drifter", "drifter", "drifter"]
	var lane := 0
	for id: String in ids:
		for entry: Dictionary in cast:
			if String(entry["id"]).begins_with(id):
				cast.erase(entry)
				var person := _person(entry, Vector3(-6.0 + lane * 0.95, 0.0, -0.45 if lane % 2 == 0 else 0.45))
				person.model.rotation.y = -PI * 0.5
				person.walk_to(person.position + Vector3(6.0, 0.0, 0.0))
				var back := person.position - Vector3(3.0, 0.0, 0.0)
				person.arrived.connect(func() -> void: person.walk_to(back), CONNECT_ONE_SHOT)
				lane += 1
				break
	await _film(WALK_TIME, "walks", true)


## The same people busy at the atrium's tasks, by themselves.
func _tasks() -> void:
	var town := Townsfolk.new()  # Never added: only hands out the pair's turns.
	var cast := NpcCast.atrium()
	var jobs := [["drifter", "chat"], ["drifter", "chat"], ["rook", "lean"], ["drifter", "sit"], ["ozzo", "cook"],
		["oster", "eat"], ["pip", "scavenge"], ["aske", "pray"], ["dunmore", "fix"], ["drifter", "warm"]]
	for i in jobs.size():
		var job: Array = jobs[i]
		var along := i * 1.5
		for entry: Dictionary in cast:
			if not String(entry["id"]).begins_with(job[0]):
				continue
			cast.erase(entry)
			var spot := Marker3D.new()
			var at := Vector3(along, 0.0, 0.0)
			var toward := at + Vector3(0.35, 0.0, 1.0)
			if job[1] == "chat":
				toward = Vector3(1.5 - along, 0.0, 0.3)
			spot.position = at
			spot.set_meta("task", job[1])
			spot.set_meta("face", toward)
			_stage.add_child(spot)
			if job[1] in ["sit", "lean"]:
				var behind := Node3D.new()
				_stage.add_child(behind)
				behind.position = at
				behind.look_at(toward)
				_block(behind, Vector3(1.4, 0.49, 0.45) if job[1] == "sit" else Vector3(1.2, 2.4, 0.1), 0.47 if job[1] == "sit" else 0.38)
				spot.set_meta("perch", at)
			var person := _person(entry, at)
			person.look_at_from_position(at, at + Vector3.FORWARD)
			person.model.rotation.y = atan2(at.x - toward.x, at.z - toward.z)
			var routine := NpcRoutine.new()
			routine.town = town
			routine.post = spot
			if "_routines" in town:
				town._routines.append(routine)
			person.add_child(routine)
			routine.begin_at(spot)
			break
	await _film(TASK_TIME, "tasks", false)
	town.free()


func _person(entry: Dictionary, at: Vector3) -> Npc:
	var person := Npc.new()
	person.npc_id = entry["id"]
	person.look = (entry["look"] as Dictionary).duplicate()
	if _body != "":
		person.look["body"] = _body
	person.idle = entry.get("idle", "")
	person.faction = entry.get("faction", person.faction)
	if "walk" in person:
		person.set("walk", entry.get("walk", ""))
	person.position = at
	_stage.add_child(person)
	_people.append(person)
	return person


func _film(time: float, part: String, measure: bool) -> void:
	var was := {}
	var slide := {}
	var balls := {}  # Npc -> the balls of their feet, after the rig has had its say
	for person in _people:
		balls[person] = []
		for bone: String in ["ball_l", "ball_r"]:
			var ball := BoneAttachment3D.new()
			person.model.get_skeleton().add_child(ball)
			ball.bone_name = bone
			balls[person].append(ball)
	for tick in int(time * 60.0):
		await physics_frame
		_follow(tick / 60.0 / time, part)
		if _shots != "" and tick % 120 == 59:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [_shots, part, tick / 60], 0.9)
		if not measure:
			continue
		for person in _people:
			var best := INF
			for ball: BoneAttachment3D in balls[person]:
				var foot := ball.global_position
				if was.has(ball) and foot.y < LOW:
					best = minf(best, Vector2(foot.x - was[ball].x, foot.z - was[ball].z).length() * 60.0)
				was[ball] = foot
			if best < INF and person.velocity.length() > 0.3:
				(slide.get_or_add(person, []) as Array).append(best)
	for person: Npc in slide:
		var list: Array = slide[person]
		print("%-18s %-18s planted foot slides %.2f m/s, still %d%% of the time" % [person.npc_id, person.get("walk"),
			list.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / list.size(), 100 * list.filter(func(v: float) -> bool: return v < 0.15).size() / list.size()])


## Walkers are followed side on, by the middle of the group; the busy are passed
## slowly from one end of the row to the other.
func _follow(done: float, part: String) -> void:
	if part == "walks":
		var middle := Vector3.ZERO
		for person in _people:
			middle += person.position / _people.size()
		_aim = middle if done == 0.0 else _aim.lerp(middle, 0.05)
		_camera.fov = 38.0
		_camera.position = Vector3(_aim.x + 1.6, 1.5, 8.2)
	else:
		_aim.x = lerpf(1.2, 12.3, clampf(done * 1.1 - 0.05, 0.0, 1.0))
		_camera.fov = 38.0
		_camera.position = Vector3(_aim.x, 1.5, 5.2)
	_camera.look_at(Vector3(_aim.x, 0.85, 0.0))


func _block(parent: Node3D, size: Vector3, back: float) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	box.mesh = mesh
	box.position = Vector3(0.0, size.y * 0.5, back)
	parent.add_child(box)


func _build() -> void:
	root.size = Vector2i(1280, 720)
	_stage = Node3D.new()
	root.add_child(_stage)
	current_scene = _stage
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.2, 0.21, 0.23)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.6
	_stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.shadow_enabled = true
	_stage.add_child(sun)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.33, 0.33, 0.34)
	plane.material = paint
	floor_mesh.mesh = plane
	ground.add_child(floor_mesh)
	_stage.add_child(ground)
	var region := NavigationRegion3D.new()
	var mesh := NavigationMesh.new()
	mesh.vertices = PackedVector3Array([Vector3(-20, 0, -20), Vector3(-20, 0, 20), Vector3(20, 0, 20), Vector3(20, 0, -20)])
	mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	region.navigation_mesh = mesh
	_stage.add_child(region)
	_camera = Camera3D.new()
	_camera.fov = 48.0
	_stage.add_child(_camera)
	_camera.make_current()

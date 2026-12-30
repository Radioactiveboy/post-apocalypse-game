extends SceneTree
## Puts fighters on an empty floor in front of a camera that doesn't move, to
## see how they fight and to measure it.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/fight_stage.gd
##
## throws every punch at somebody stood still and prints how far the fist was
## from where it's meant to land; then lets two thugs, then two Kings, fight, and
## prints how far their planted feet slid. To film it, leave out --headless
## and add --write-movie fight.avi --fixed-fps 30. "only=moves,thugs,kings"
## picks parts, "seconds=12" says how long they fight, "seed=3" picks the fight.
## "slow=3" plays the moves that many times slower, "wide=640" films it smaller.

const LOW := 0.05

var _only: PackedStringArray = []
var _seconds := 12.0
var _seed := 3
var _slow := 1.0
var _size := Vector2i(1280, 720)
var _camera: Camera3D
var _label: Label
var _stage: Node3D
## Stands in for the player, too far off for anyone to mind.
var _nobody := Node3D.new()
var _dead := SurvivalStats.new()


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
		elif arg.begins_with("seconds="):
			_seconds = float(arg.trim_prefix("seconds="))
		elif arg.begins_with("seed="):
			_seed = int(arg.trim_prefix("seed="))
		elif arg.begins_with("slow="):
			_slow = float(arg.trim_prefix("slow="))
		elif arg.begins_with("wide="):
			_size = Vector2i(int(arg.trim_prefix("wide=")), int(arg.trim_prefix("wide=")) * 9 / 16)
	_run.call_deferred()


func _run() -> void:
	seed(_seed)
	_build()
	if _wants("moves"):
		await _throw_everything()
	if _wants("thugs"):
		await _brawl("Two thugs", [_thug(0), _thug(4)])
	if _wants("kings"):
		await _brawl("Two Kings", [_king(0), _king(3)])
	quit()


func _wants(part: String) -> bool:
	return _only.is_empty() or part in _only


## Every blow in Fists.MOVES, at somebody 1.3 m away.
func _throw_everything() -> void:
	var hitter := _thug(0)
	var other := _thug(4)
	for who: Thug in [hitter, other]:
		_enter(who)
	await _ticks(20)
	Engine.time_scale = 1.0 / _slow
	hitter._fists.set("wary", true)
	other._fists.set("wary", true)
	var landings := []
	var tips := {}
	for limb: String in StrikeReach.LIMBS:
		var tip := BoneAttachment3D.new()
		hitter._model.get_skeleton().add_child(tip)
		tip.bone_name = StrikeReach.LIMBS[limb][3]
		tips[limb] = tip
	hitter._fists.landed.connect(func(_who: Node3D, _damage: float) -> void: landings.append(true))
	for move: String in Fists.MOVES:
		if hitter._model.has_action(move):
			_label.text = move.replace("_", " ")
			var way := Vector3.RIGHT
			hitter.global_position = Vector3(-0.65, 0.0, 0.0)
			other.global_position = Vector3(0.65, 0.0, 0.0)
			for who: Thug in [hitter, other]:
				who.stats.health = 10000.0
				who.stats.stamina = 100.0
				who.set_physics_process(false)
				who.velocity = Vector3.ZERO
			hitter._model.snap_facing(way)
			other._model.snap_facing(-way)
			landings.clear()
			for i in 45:
				await _stand([hitter, other])
			hitter._fists.punch(way, move)
			var def: Dictionary = Fists.MOVES[move]
			var nearest := INF
			var from := hitter.global_position
			for i in 70:
				await _stand([hitter, other])
				if def.has("limb") and i < 40:
					nearest = minf(nearest, (tips[def["limb"]] as Node3D).global_position.distance_to(hitter._fists._reacher.point))
			print("%-17s %s, %.2f m from where it's meant to land, having stepped in %.2f m" % [move, "lands" if not landings.is_empty() else "MISSES", nearest, hitter.global_position.distance_to(from)])
	Engine.time_scale = 1.0
	hitter.queue_free()
	other.queue_free()
	await _ticks(2)


## A tick for people whose own thinking is switched off.
func _stand(people: Array) -> void:
	for who: Thug in people:
		var lunge: Vector3 = who._fists.lunge
		who.velocity = Vector3(lunge.x, -1.0, lunge.z)
		who.move_and_slide()
		who._model.update_locomotion(Vector2(lunge.x, lunge.z).length(), true, 6.5)
	await physics_frame


func _brawl(title: String, pair: Array) -> void:
	_label.text = title
	for i in 2:
		var who: Thug = pair[i]
		who.position = Vector3(-1.4 + 2.8 * i, 0.0, 0.0)
		who.home = who.position
		who.lurk_facing = Vector3.RIGHT * (1.0 - 2.0 * i)
		who.faction = ["local_thugs", "kronos_kings"][i]
		_enter(who)
		who._rng.seed = _seed + i
		who.stats.health = 100000.0
		who.max_health = 100000.0
	await _ticks(15)
	(pair[0] as Thug).go_for(pair[1])
	(pair[1] as Thug).go_for(pair[0])
	var balls: Array[BoneAttachment3D] = []
	for who: Thug in pair:
		for side: String in ["l", "r"]:
			var ball := BoneAttachment3D.new()
			who._model.get_skeleton().add_child(ball)
			ball.bone_name = "ball_" + side
			balls.append(ball)
	var was: Array[Vector3] = []
	var slide := 0.0
	var still := 0
	var count := 0
	var closest := INF
	var thrown := []
	var landed := []
	for i in 2:
		var who: Thug = pair[i]
		var other: Thug = pair[1 - i]
		who._fists.swung.connect(func(_move: String) -> void: thrown.append(who.global_position.distance_to(other.global_position)))
		who._fists.landed.connect(func(_who: Node3D, _damage: float) -> void: landed.append(true))
	var parts := {}
	for tick in int(_seconds * 60.0):
		await physics_frame
		var middle: Vector3 = (pair[0].global_position + pair[1].global_position) * 0.5
		closest = minf(closest, pair[0].global_position.distance_to(pair[1].global_position))
		_aim_camera(Vector3(middle.x, 0.0, middle.z), 1.0 - exp(-0.05))
		var now: Array[Vector3] = []
		for ball in balls:
			now.append(ball.global_position)
		if not was.is_empty():
			for i in 2:
				var best := INF
				for k in 2:
					if now[i * 2 + k].y < LOW * 1.2:
						var step := now[i * 2 + k] - was[i * 2 + k]
						best = minf(best, Vector2(step.x, step.z).length() * 60.0)
				if best < INF:
					slide += best
					still += 1 if best < 0.15 else 0
					count += 1
					var who: Thug = pair[i]
					var doing: String = "swinging" if who._fists.is_swinging() else Thug.State.keys()[who.state].to_lower()
					if doing == "fight":
						doing = Thug.Plan.keys()[who._plan].to_lower()
					var tally: Array = parts.get_or_add(doing, [0, 0.0, 0, 0.0])
					tally[0] += 1
					tally[1] += best
					tally[2] += 1 if best < 0.15 else 0
					tally[3] += Vector2(who.velocity.x, who.velocity.z).length()
		was = now
	print("%s: the foot they stand on slides %.2f m/s on average, and is still %d%% of the time; nearest they got, %.2f m" % [title, slide / maxi(count, 1), roundi(100.0 * still / maxi(count, 1)), closest])
	print("    %d blows thrown, from %.2f m on average; %d landed" % [thrown.size(), thrown.reduce(func(sum: float, gap: float) -> float: return sum + gap, 0.0) / maxi(thrown.size(), 1), landed.size()])
	for doing: String in parts:
		var tally: Array = parts[doing]
		print("    %-9s %3d%% of the time, moving at %.1f m/s: slides %.2f m/s, still %d%%" % [doing, roundi(100.0 * tally[0] / count), tally[3] / tally[0], tally[1] / tally[0], roundi(100.0 * tally[2] / tally[0])])
	for who: Thug in pair:
		who.queue_free()
	await _ticks(2)


func _thug(k: int) -> Thug:
	var who := Thug.new()
	who.look = ThugLook.kitted(k)
	return who


func _king(k: int) -> Thug:
	var who := KingsSentry.new()
	who.armed = false
	who.look = KingsLook.guard(k, {"height": 1.05, "build": 1.2, "face": NpcCast.face_for({"seed": 6101 + k * 11, "age": 0.35})})
	return who


func _enter(who: Thug) -> void:
	_stage.add_child(who)
	who.bind(_nobody, _dead)


func _aim_camera(middle: Vector3, ease_to: float) -> void:
	var at := middle + Vector3(0.0, 1.35, 4.3)
	_camera.global_position = _camera.global_position.lerp(at, ease_to)
	_camera.rotation = Vector3(-0.09, 0.0, 0.0)


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _build() -> void:
	root.size = _size
	_stage = Node3D.new()
	_stage.name = "Stage"
	root.add_child(_stage)
	_stage.add_child(_nobody)
	_nobody.position = Vector3(0.0, 0.0, 500.0)
	_dead.has_needs = false
	_stage.add_child(_dead)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.17, 0.18, 0.2)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	world.environment.ambient_light_energy = 0.5
	_stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.shadow_enabled = true
	_stage.add_child(sun)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(60.0, 1.0, 60.0)
	shape.position.y = -0.5
	ground.add_child(shape)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60.0, 60.0)
	var paint := StandardMaterial3D.new()
	var tile := Image.create(64, 64, false, Image.FORMAT_RGB8)
	tile.fill(Color(0.32, 0.32, 0.33))
	tile.fill_rect(Rect2i(0, 0, 64, 2), Color(0.16, 0.16, 0.17))
	tile.fill_rect(Rect2i(0, 0, 2, 64), Color(0.16, 0.16, 0.17))
	tile.generate_mipmaps()
	paint.albedo_texture = ImageTexture.create_from_image(tile)
	paint.uv1_scale = Vector3(120.0, 120.0, 1.0)
	plane.material = paint
	floor_mesh.mesh = plane
	ground.add_child(floor_mesh)
	_stage.add_child(ground)
	_camera = Camera3D.new()
	_camera.fov = 38.0
	_stage.add_child(_camera)
	_aim_camera(Vector3.ZERO, 1.0)
	_camera.make_current()
	_label = Label.new()
	_label.position = Vector2(24.0, 18.0)
	_label.add_theme_font_size_override("font_size", 34)
	root.add_child(_label)

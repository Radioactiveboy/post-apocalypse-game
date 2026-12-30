extends SceneTree
## Checks that where a blow lands matters (HitZones), in the real game scene:
## each part of the body is found where it is, front and back, standing and on
## the floor; weak spots hurt more, limbs less; armour only helps where it is,
## and better armour helps more; for the player and for others, with fists,
## weapons and guns. Exits with 1 if anything's wrong. With "rolls" it prints
## what each weapon averages instead:
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/hit_zones_check.gd
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/hit_zones_check.gd -- rolls

## Open concourse floor.
const SPOT := Vector3(-16.0, 0.1, 27.0)

var _failed := 0
var _player: Node3D
var _stats: SurvivalStats


## Stands in for somebody with a gun.
class Shooter:
	extends Node3D

	func attack_kind() -> String:
		return Armour.BULLET


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	seed(5)
	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	_stats = _player.stats
	_player.global_position = SPOT
	await _ticks(40)
	if "rolls" in OS.get_cmdline_user_args():
		await _roll()
		quit(0)
		return
	await _check_places()
	await _check_thug_armour()
	await _check_player()
	await _check_swings()
	await _check_gun()
	await _check_others()
	print("Hit zones: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## Every part, from in front and behind, by what's nearest and by a shot at it.
func _check_places() -> void:
	var thug := _add_thug(2.0)
	await _ticks(20)
	thug.set_physics_process(false)
	var skeleton := Wounds.skeleton_of(thug)
	for part: Array in HitZones.PARTS:
		var bone := skeleton.find_bone(part[1])
		var at := HitZones._posed(skeleton, bone) * ((part[2] as Vector3).lerp(part[3], 0.5))
		var near := HitZones.at_point(thug, at, Vector3.FORWARD)
		var expected: Array = {HitZones.HEAD: [HitZones.HEAD, HitZones.FACE], HitZones.CHEST: [HitZones.CHEST, HitZones.BACK], HitZones.BELLY: [HitZones.BELLY, HitZones.KIDNEYS]}.get(part[0], [part[0]])
		_check(near in expected, "%s is where it should be (%s)" % [part[1], near])
	var head := _bone(thug, "head")
	var ahead := -thug._model.global_basis.z
	for case: Array in [[1.76, 1.0, HitZones.FACE], [1.86, 1.0, HitZones.HEAD], [1.67, 1.0, HitZones.JAW], [1.76, -1.0, HitZones.HEAD], [1.4, 1.0, HitZones.CHEST], [1.4, -1.0, HitZones.BACK], [1.13, 1.0, HitZones.BELLY], [1.13, -1.0, HitZones.KIDNEYS]]:
		var bone_name: String = "head" if case[0] > 1.5 else ("spine_03" if case[0] > 1.3 else "spine_01")
		var at := HitZones._posed(skeleton, skeleton.find_bone(bone_name)) * Vector3(0.0, case[0], 0.05)
		# Level with his face, wherever he's tipped it.
		var front := (HitZones._posed(skeleton, skeleton.find_bone(bone_name)).basis * Vector3.BACK).normalized()
		var from := at + front * 6.0 * float(case[1])
		var found := HitZones.along(thug, from, at - from)
		# His own hands may be in the way of it from in front.
		_check(found["zone"] == case[2], "a shot %s at %.2f m goes in the %s (%s)" % ["from in front" if case[1] > 0.0 else "from behind", case[0], case[2], found["zone"]])
	_check(HitZones.along(thug, head + Vector3(3.0, 0.02, 0.0), Vector3.LEFT)["zone"] == HitZones.HEAD, "and from the side, the head")
	thug.set_physics_process(true)
	thug.state = Thug.State.STAGGER
	thug._reactions.knock_down(20.0, -ahead)
	await _ticks(75)
	var low := _bone(thug, "head")
	_check(low.y - thug.global_position.y < 0.9 and HitZones.along(thug, low + Vector3.UP * 3.0, Vector3.DOWN)["zone"] in [HitZones.HEAD, HitZones.FACE, HitZones.JAW], "on the floor, his head is down there with him (%.2f m up, %s)" % [low.y - thug.global_position.y, HitZones.along(thug, low + Vector3.UP * 3.0, Vector3.DOWN)["zone"]])
	thug.queue_free()
	await _ticks(3)


func _check_thug_armour() -> void:
	var bare := _add_thug(2.0)
	bare._body.equipment.clear()
	bare.look = {}
	var helmeted := _add_thug(4.0, ThugLook.kitted(6))
	await _ticks(20)
	for thug: Thug in [bare, helmeted]:
		thug.set_physics_process(false)
	var chest := _deal(bare, HitZones.CHEST, null)
	for zone: String in HitZones.DAMAGE:
		var got := _deal(bare, zone, null)
		_check(absf(got - chest * float(HitZones.DAMAGE[zone])) < 0.01, "10 to a bare %s takes %.1f" % [zone, got])
	var shooter := Shooter.new()
	current_scene.add_child(shooter)
	_check(_deal(bare, HitZones.HEAD, shooter) > _deal(bare, HitZones.HEAD, null), "a bullet to the head is worse")
	_check(_deal(helmeted, HitZones.HEAD, null) < _deal(bare, HitZones.HEAD, null) * 0.7, "a helmet takes the sting out")
	_check(absf(_deal(helmeted, HitZones.THROAT, null) - _deal(bare, HitZones.THROAT, null)) < 0.01, "but not for the throat")
	bare._body.equipment.wear("torso", "padded_vest")
	var padded := _deal(bare, HitZones.CHEST, shooter)
	bare._body.equipment.wear("torso", "plate_vest")
	var plated := _deal(bare, HitZones.CHEST, shooter)
	_check(plated < padded and padded < 10.0, "10 to the chest: %.1f through padding, %.1f through plate" % [padded, plated])
	for thug: Thug in [bare, helmeted]:
		thug.queue_free()
	shooter.queue_free()
	await _ticks(3)


func _check_player() -> void:
	var worn: Equipment = _player.equipment
	var before := worn.save_state()
	worn.clear()
	_check(_deal(_player, HitZones.JAW, null) > _deal(_player, HitZones.CHEST, null) and _deal(_player, HitZones.LEG, null) < _deal(_player, HitZones.CHEST, null), "the same goes for the player")
	var head := _deal(_player, HitZones.HEAD, null)
	var chest := _deal(_player, HitZones.CHEST, null)
	worn.wear("head", "ballistic_helmet")
	_check(absf(_deal(_player, HitZones.HEAD, null) - head * 0.6) < 0.01 and absf(_deal(_player, HitZones.CHEST, null) - chest) < 0.01, "a helmet looks after the head and nothing else")
	worn.load_state(before)
	# Behind a guard, it's the arms that take it.
	var thug := _add_thug(1.2)
	await _ticks(3)
	var facing: Vector3 = -(_player.get_node("Model") as Node3D).global_basis.z
	thug.global_position = _player.global_position + facing
	_player._defence.is_raised = true
	_stats.stamina = 100.0
	if _player.guards_against(thug, -facing):
		_stats.health = _stats.max_health
		Wounds.strike(_player, 10.0, thug, -facing, "", _bone(_player, "head"))
		_check(_stats.max_health - _stats.health < 10.0, "a guard keeps it off the head")
	else:
		_check(false, "the guard was up")
	_player._defence.is_raised = false
	thug.queue_free()
	await _ticks(60)


## Real swings.
func _check_swings() -> void:
	var tally := await _swing("", 24)
	_check(tally["zones"].keys().all(func(zone: String) -> bool: return zone not in HitZones.LIMBS) and tally["zones"].has(HitZones.FACE) and tally["zones"].has(HitZones.JAW), "fists land on %s" % [tally["zones"]])
	_check(tally["zones"].has(HitZones.BELLY) or tally["zones"].has(HitZones.CHEST), "and on the body")


func _check_gun() -> void:
	var thug := _add_thug(5.0)
	thug._body.equipment.clear()
	thug.look = {}
	await _ticks(20)
	thug.set_physics_process(false)
	thug._reactions.can_be_floored = false
	_player.set_physics_process(false)
	_player.equipment.wear("weapon", "rune_pistol")
	await _ticks(3)
	var gun: Gun = _player.gun
	var took := {}
	for bone_name: String in ["head", "spine_03", "calf_l"]:
		var lost := 0.0
		for i in 6:
			gun.loaded["rune_pistol"] = 5
			gun._bloom = 0.0
			gun.aiming = true
			thug.stats.health = 500.0
			var camera: Camera3D = gun._camera
			camera.top_level = true
			var at := _bone(thug, bone_name) + (Vector3(0.0, 0.06, 0.0) if bone_name == "head" else Vector3(0.0, -0.05 if bone_name == "calf_l" else 0.12, 0.0))
			camera.global_position = gun._shoulder() + Vector3(0.0, 0.05, 0.2)
			camera.look_at(at)
			gun._raise = 1.0
			gun._fire()
			lost += (500.0 - thug.stats.health) / 6.0
			await _ticks(1)
		took[bone_name] = lost
	_check(took["head"] > took["spine_03"] * 1.4 and took["spine_03"] > took["calf_l"] and took["calf_l"] > 0.0, "a pistol takes %.0f to the head, %.0f to the chest, %.0f to the shin" % [took["head"], took["spine_03"], took["calf_l"]])
	gun.aiming = false
	_player.equipment.clear_slot("weapon")
	_player._camera.top_level = false
	_player.set_physics_process(true)
	thug.queue_free()
	await _ticks(3)


func _check_others() -> void:
	var dummy := TrainingDummy.new()
	current_scene.add_child(dummy)
	dummy.global_position = SPOT + Vector3(3.0, 0.0, 0.0)
	Wounds.strike(dummy, 10.0, null, Vector3.FORWARD, "", dummy.global_position + Vector3(0.0, 1.7, 0.3))
	_check(absf(dummy.health - 86.0) < 0.01, "the training dummy has a head")
	dummy.queue_free()
	var rat := SubRat.new()
	current_scene.add_child(rat)
	await _ticks(2)
	_check(HitZones.at_point(rat, rat.global_position, Vector3.FORWARD) == "" and HitZones.scale("", Armour.BLUNT) == 1.0, "a rat's the same all over")
	rat.queue_free()
	for person in get_nodes_in_group("npcs"):
		if person is SecurityOfficer:
			var officer := person as SecurityOfficer
			var start := officer._health
			Wounds.strike(officer, 20.0, _player, Vector3.FORWARD, "", officer.global_position, {HitZones.CHEST: 20.0})
			var chest := start - officer._health
			start = officer._health
			Wounds.strike(officer, 20.0, _player, Vector3.FORWARD, "", officer.global_position, {HitZones.THROAT: 20.0})
			_check(start - officer._health > chest * 4.0, "an officer's plate stops at the neck")
			officer._give_up()
			break
	await _ticks(3)


# --- Averages -------------------------------------------------------------------------

func _roll() -> void:
	for weapon: String in ["", "shiv", "lead_pipe", "meat_cleaver", "nail_bat"]:
		var tally := await _swing(weapon, 40)
		print("%-13s x%.2f of its damage: %s" % [weapon if weapon != "" else "fists", tally["average"], tally["zones"]])


## Swings `weapon` at a bare thug `times`. {"zones": zone -> times, "average":
## what where it landed made of the damage}.
func _swing(weapon: String, times: int) -> Dictionary:
	var thug := _add_thug(1.0)
	thug._body.equipment.clear()
	thug.look = {}
	await _ticks(20)
	thug.set_physics_process(false)
	thug._reactions.can_be_floored = false
	if weapon == "":
		_player.equipment.clear_slot("weapon")
	else:
		_player.equipment.wear("weapon", weapon)
	var zones := {}
	var dealt := [0.0]
	var note := func(_who: Node3D, damage: float) -> void: dealt[0] += damage
	_player._fists.landed.connect(note)
	var seen := func(_health: float, _most: float) -> void: zones[HitZones.struck] = int(zones.get(HitZones.struck, 0)) + 1
	thug.health_changed.connect(seen)
	var lost := 0.0
	for i in times:
		thug.stats.health = 500.0
		_stats.stamina = 100.0
		_player.global_position = SPOT
		_player._fists.punch(Vector3.FORWARD)
		while _player._fists.is_swinging():
			await _ticks(1)
		# In time for the next to follow on from it, or for another combo.
		await _ticks(4 if i % 4 != 3 else 24)
		lost += 500.0 - thug.stats.health
	await _ticks(40)
	_player._fists.landed.disconnect(note)
	_player.equipment.clear_slot("weapon")
	thug.queue_free()
	await _ticks(3)
	return {"zones": zones, "average": lost / maxf(dealt[0], 0.001)}


# --- Helpers ----------------------------------------------------------------------------

## What a blow of 10 to `zone` takes off `who`.
func _deal(who: Node3D, zone: String, attacker: Node3D) -> float:
	var stats: SurvivalStats = who.get("stats")
	stats.health = 90.0
	Wounds.strike(who, 10.0, attacker, Vector3.FORWARD, "", who.global_position + Vector3.UP, {zone: 10.0})
	return 90.0 - stats.health


func _bone(who: Node, bone_name: String) -> Vector3:
	var skeleton := Wounds.skeleton_of(who)
	return skeleton.global_transform * LimpBody.pose_of(skeleton, skeleton.find_bone(bone_name)).origin


func _add_thug(away: float, look := {}) -> Thug:
	var thug := Thug.new()
	thug.look = look
	thug.home = SPOT + Vector3(0.0, 0.0, -away)
	thug.position = thug.home
	thug.lurk_facing = Vector3.BACK
	current_scene.add_child(thug)
	thug.bind(_player, _stats)
	return thug


func _ticks(count: int) -> void:
	for i in count:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1

extends SceneTree
## Checks that gunfire and blows are heard, in the real game scene: that every
## sound's there, that a round sounds of what it landed on (Surfaces, CombatAudio),
## that flesh, heads, plate and padding differ, that one going past your ear
## cracks, and each gun's reload. Prints what the walls and floors round the atrium
## and Floor 3 are taken for. Exits with 1 if anything's wrong.
##
##     godot --headless --fixed-fps 60 --path . --script res://tools/combat/sound_check.gd
##
## With "play=guns" or "play=hits" it acts one out instead, to listen to: every
## gun fired and loaded, or rounds into everything and then hands. There's nothing
## to see, but the mix is the game's own (needs a real renderer):
##
##     godot --path . --fixed-fps 60 --write-movie /tmp/guns.avi --script res://tools/combat/sound_check.gd -- play=guns

const COUNTS := {
	"shot_pistol": 3, "shot_pipe": 3, "shot_smg": 3, "shot_rattler": 3, "shot_shotgun": 3, "shot_slam": 3, "shot_rivet": 3, "far_light": 3, "far_heavy": 3,
	"crack": 3, "whizz": 3, "ricochet": 3, "casing": 3, "hull": 3, "dry": 1, "pump": 1, "shell": 3,
	"hit_flesh": 3, "hit_head": 3, "hit_plate": 3, "hit_vest": 3,
	"blow_light": 3, "blow_heavy": 3, "blow_blade": 3, "blow_blunt": 3, "blow_crush": 3,
}

var _failed := 0
var _player: CharacterBody3D


## Something to shoot at that's made of one thing.
class Target:
	extends StaticBody3D

	static func make(material: Material) -> Target:
		var target := Target.new()
		var batch := MeshBatch.new()
		batch.box_at(material, Vector3(2.0, 2.4, 0.2), Vector3.UP * 1.2)
		batch.build(target, "Wall")
		return target


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_size = Vector2i(1280, 720)
	InputSetup.register()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("play="):
			_play.call_deferred(arg.trim_prefix("play="))
			return
	_run.call_deferred()


func _run() -> void:
	for name: String in COUNTS:
		_check(CombatAudio.takes(name).streams_count >= COUNTS[name], "%s: %d takes" % [name, CombatAudio.takes(name).streams_count])
	for kind in Surfaces.KINDS:
		_check(CombatAudio.takes("hit_" + kind).streams_count >= 3, "something for a round in " + kind)
	for works: String in GunSounds.WORKS:
		for sound: String in GunSounds.WORKS[works]:
			_check(sound == "" or CombatAudio.takes(sound).streams_count > 0, "%s: %s" % [works, sound])
	for id: String in Armour.SOFT:
		_check(Armour.PIECES.has(id) or Items.DEFS.get(id, {}).has("protect"), id + " is something to wear")

	SaveGame.prepare_new()
	change_scene_to_file(SaveGame.GAME_SCENE)
	await scene_changed
	current_scene.get_node("AutoSave").set_process(false)
	_player = current_scene.get_node("Player")
	await _frames(20)
	_survey("the atrium", _player.global_position + Vector3.UP * 1.4)
	await _check_surfaces()
	await _check_people()
	_check_misses()
	await _check_reloads()
	await _check_war()
	print("Sounds: %s" % ("OK" if _failed == 0 else "%d FAILED" % _failed))
	quit(0 if _failed == 0 else 1)


## What a few hundred rounds let off in every direction would sound like.
func _survey(where: String, from: Vector3) -> void:
	var space := _player.get_world_3d().direct_space_state
	var found := {}
	var eg := {}
	for ring in 5:
		for k in 120:
			var start := from + Vector3.RIGHT.rotated(Vector3.UP, ring * 1.3) * ring * 3.0
			var way := Vector3.FORWARD.rotated(Vector3.RIGHT, sin(k * 1.7) * 0.7).rotated(Vector3.UP, TAU * k / 120.0)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + way * 45.0, 1))
			if hit.is_empty():
				continue
			var kind := Surfaces.of(hit)
			found[kind] = int(found.get(kind, 0)) + 1
			var name := String((hit["collider"] as Node).name).rstrip("0123456789")
			if not name.begins_with("@"):
				eg.get_or_add(kind, {})[name] = true
	print("  Round %s: %s" % [where, found])
	for kind: String in eg:
		print("    %s: %s" % [kind, ", ".join(PackedStringArray(eg[kind].keys().slice(0, 14)))])
	_check(found.size() >= 3, where + " isn't all made of one thing")


func _check_surfaces() -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var made := {
		Surfaces.CONCRETE: [MegablockKit.concrete(), MegablockKit.old_concrete(), SewerKit.brick()],
		Surfaces.METAL: [MegablockKit.metal_panel(), MegablockKit.rusted_metal(), FurnitureKit.bright_metal(), GrimeMaterials.floor_plate()],
		Surfaces.SHEET: [GrimeMaterials.shutter_metal(), GrimeMaterials.container_metal()],
		Surfaces.WOOD: [BoozerKit.wood()],
		Surfaces.GLASS: [glass, FurnitureKit.glass()],
		Surfaces.SOFT: [FurnitureKit.cloth(Color.RED), BrutalistKit.sacking()],
	}
	var at := Vector3(0.0, 300.0, 0.0)
	for kind: String in made:
		for material: Material in made[kind]:
			var target := Target.make(material)
			current_scene.add_child(target)
			target.global_position = at
			await _physics(2)
			var hit := _ray(at + Vector3(0.0, 1.2, 4.0), at + Vector3(0.0, 1.2, -4.0))
			_check(Surfaces.of(hit) == kind, "%s is %s (%s)" % [_named(material), kind, Surfaces.of(hit)])
			CombatAudio.bullet(_player, hit)
			_check(_heard("hit_" + kind), "  and sounds it")
			target.free()
	for prop: Array in [["barrel_03", Surfaces.SHEET], ["cardboard_box_01", Surfaces.SOFT], ["old_military_crate", Surfaces.WOOD], ["concrete_road_barrier_02", Surfaces.CONCRETE], ["old_tyre", Surfaces.SOFT]]:
		var thing := GrimeKit.model(current_scene, prop[0], at)
		await _physics(2)
		var middle := GrimeKit.bounds_of(thing).get_center()
		var hit := _ray(middle + Vector3(0.3, 4.0, 0.1) if prop[0] == "old_tyre" else middle + Vector3(0.0, 0.0, 4.0), middle)
		_check(not hit.is_empty() and Surfaces.of(hit) == prop[1], "%s is %s (%s)" % [prop[0], prop[1], Surfaces.of(hit)])
		thing.free()


func _check_people() -> void:
	var thug := (load("res://scripts/combat/thug.gd") as GDScript).new() as Node3D
	current_scene.add_child(thug)
	_player.equipment.clear()
	await _frames(2)
	_player.equipment.wear("weapon", "rune_pistol")
	for blow: Array in [[HitZones.CHEST, "hit_flesh"], [HitZones.HEAD, "hit_head"]]:
		_shoot(thug, blow[0])
		_check(_heard(blow[1]), "a thug's %s: %s" % [blow[0], blow[1]])
	# And the player, by somebody else with a gun.
	var other := Node3D.new()
	other.set_script(_gunman())
	current_scene.add_child(other)
	for worn: Array in [["", "hit_flesh"], ["padded_vest", "hit_vest"], ["plate_vest", "hit_plate"]]:
		if worn[0] != "":
			_player.equipment.wear("torso", worn[0])
		_player.stats.health = 100.0
		Wounds.strike(_player, 2.0, other, Vector3.FORWARD, "bullet", _player.global_position + Vector3.UP * 1.4, {HitZones.CHEST: 2.0})
		_check(_heard(worn[1]), "the player in %s: %s" % [worn[0] if worn[0] != "" else "nothing", worn[1]])
	_player.equipment.clear()
	_player.stats.health = 100.0
	thug.queue_free()
	other.queue_free()


static func _gunman() -> GDScript:
	var script := GDScript.new()
	script.source_code = "extends Node3D\nfunc attack_kind() -> String:\n\treturn Armour.BULLET\n"
	script.reload()
	return script


func _shoot(target: Node3D, zone: String) -> void:
	Wounds.strike(target, 1.0, _player, Vector3.FORWARD, "bullet", target.global_position + Vector3.UP * 1.4, {zone: 1.0})


func _check_misses() -> void:
	var ear := root.get_camera_3d().global_position
	var side := Vector3.RIGHT * 0.8
	_forget()
	CombatAudio.passing(_player, ear + side + Vector3.FORWARD * 15.0, ear + side + Vector3.BACK * 15.0, true)
	_check(_heard("crack"), "one past your ear cracks")
	_forget()
	CombatAudio.passing(_player, ear + side * 8.0 + Vector3.FORWARD * 15.0, ear + side * 8.0 + Vector3.BACK * 15.0, true)
	_check(not _heard("crack"), "one well wide doesn't")
	CombatAudio.passing(_player, ear + side + Vector3.BACK, ear + side + Vector3.BACK * 15.0, true)
	_check(not _heard("crack"), "nor does your own")
	CombatAudio.passing(_player, ear + side + Vector3.FORWARD * 15.0, ear + side + Vector3.BACK * 15.0, false)
	_check(_heard("whizz"), "shot only zips")


func _check_reloads() -> void:
	var gun: Gun = _player.gun
	for id: String in Guns.DEFS:
		var def: Dictionary = Guns.DEFS[id]
		_player.equipment.wear("weapon", id)
		_player.inventory.add(def["ammo"], 2)
		await _physics(5)
		gun.loaded[id] = int(def["magazine"]) - 1
		var heard: Array[String] = []
		gun.reload()
		for k in int(float(def["reload"]) * 60.0) + 30:
			for sound: String in GunSounds.WORKS[def["works"]]:
				if sound != "" and gun._clatter[gun._next_clatter].stream == CombatAudio.takes(sound) and not sound in heard:
					heard.append(sound)
			await physics_frame
		var wanted := (GunSounds.WORKS[def["works"]] as Array).filter(func(sound: String) -> bool: return sound != "")
		_check(heard == wanted, "%s: %s" % [id, ", ".join(heard)])
		_player.inventory.remove(def["ammo"], _player.inventory.count(def["ammo"]))


## Floor 3, where everybody else has a gun too.
func _check_war() -> void:
	var loader := current_scene.get_node("AreaLoader") as AreaLoader
	loader.travel(FloorThree.AREA)
	while loader.is_busy():
		await process_frame
	await _frames(5)
	_survey("Floor 3", _player.global_position + Vector3.UP * 1.4)
	var floor_three := current_scene.find_child("FloorThree", true, false) as FloorThree
	var guns: Array = floor_three.crew.fighters.filter(func(who: WarFighter) -> bool: return who.piece != "")
	var shot: WarFighter = guns[0]
	shot._raise = 1.0
	_forget()
	var heard := {}
	for k in 40:
		shot._raise = 1.0
		shot._fire_at(guns[1], 12.0)
		var audio := current_scene.get_node(CombatAudio.NODE_NAME) as CombatAudio
		for speaker in audio._speakers:
			for kind in Surfaces.KINDS:
				if speaker.stream == CombatAudio.takes("hit_" + kind):
					heard[kind] = true
	_check(not heard.is_empty(), "the war's rounds land on %s" % ", ".join(PackedStringArray(heard.keys())))


# --- Something to listen to ---------------------------------------------------------

func _play(what: String) -> void:
	root.disable_3d = true
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var floor_batch := MeshBatch.new()
	floor_batch.box_at(MegablockKit.concrete_floor(), Vector3(60.0, 0.4, 60.0), Vector3(0.0, -0.2, 0.0))
	floor_batch.build(stage, "Floor")
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	stage.add_child(sun)
	_player = (load("res://scripts/player.gd") as GDScript).new()
	stage.add_child(_player)
	var gun: Gun = _player.gun
	await _physics(40)
	var wall := Target.make(MegablockKit.concrete())
	stage.add_child(wall)
	wall.position = Vector3(0.0, 0.0, -9.0)
	for id: String in Guns.DEFS if what == "guns" else {}:
		var def: Dictionary = Guns.DEFS[id]
		print("%.1f %s" % [Engine.get_physics_frames() / 60.0, id])
		_player.equipment.wear("weapon", id)
		_player.inventory.add(def["ammo"], 40)
		gun.loaded[id] = int(def["magazine"])
		gun.aiming = true
		await _physics(40)
		for k in 14 if def["auto"] and float(def["interval"]) < 0.2 else 3:
			gun.pull()
			await _physics(int(float(def["interval"]) * 60.0) + (1 if def["auto"] else 20))
			if gun.rounds() == 0:
				break
		await _physics(50)
		if not def.has("by_shell"):
			gun.loaded[id] = mini(gun.rounds(), int(def["magazine"]) - 1)
		else:
			gun.loaded[id] = maxi(int(def["magazine"]) - 2, 0)
		gun.reload()
		await _physics(int(float(def["reload"]) * (2.0 if def.has("by_shell") and int(def["magazine"]) > 1 else 1.0) * 60.0) + 60)
		_player.inventory.remove(def["ammo"], _player.inventory.count(def["ammo"]))
	wall.free()
	if what == "guns":
		quit(0)
		return
	_player.equipment.wear("weapon", "rune_pistol")
	gun.aiming = true
	for made: Array in [["concrete", MegablockKit.concrete()], ["metal", MegablockKit.metal_panel()], ["sheet metal", GrimeMaterials.shutter_metal()], ["wood", BoozerKit.wood()], ["glass", FurnitureKit.glass()], ["sandbags", BrutalistKit.sacking()]]:
		print("%.1f into %s" % [Engine.get_physics_frames() / 60.0, made[0]])
		wall = Target.make(made[1])
		stage.add_child(wall)
		wall.position = Vector3(0.0, 0.0, -6.0)
		await _physics(15)
		for k in 3:
			gun.loaded["rune_pistol"] = 10
			gun.pull()
			await _physics(34)
		await _physics(20)
		wall.free()
	gun.aiming = false
	for hit: Array in [["hit_flesh", "flesh"], ["hit_head", "the head"], ["hit_vest", "a padded vest"], ["hit_plate", "plate"], ["crack", "past your ear"], ["whizz", "shot past your ear"], ["ricochet", "ricochets"]]:
		print("%.1f %s" % [Engine.get_physics_frames() / 60.0, hit[1]])
		for k in 3:
			CombatAudio.play(_player, hit[0], _player.global_position + Vector3(1.0 - k, 1.5, -2.5), CombatAudio.BODY_DB)
			await _physics(30)
		await _physics(20)
	for blow: Array in [["blow_light", "jab"], ["blow_heavy", "cross"], ["blow_blade", "blade"], ["blow_blunt", "pipe"], ["blow_crush", "wrench"]]:
		print("%.1f %s" % [Engine.get_physics_frames() / 60.0, blow[1]])
		for k in 3:
			CombatAudio.play(_player, blow[0], _player.global_position + Vector3(0.0, 1.5, -1.5), -1.0)
			await _physics(26)
		await _physics(20)
	quit(0)


# --- -------------------------------------------------------------------------------------

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## Whether `name` has been played since the last time anybody asked.
func _heard(name: String) -> bool:
	var audio := current_scene.get_node_or_null(CombatAudio.NODE_NAME) as CombatAudio
	var found := false
	for speaker in audio._speakers if audio else []:
		found = found or speaker.stream == CombatAudio.takes(name)
	_forget()
	return found


func _forget() -> void:
	CombatAudio._last_miss = -1000
	var audio := current_scene.get_node_or_null(CombatAudio.NODE_NAME) as CombatAudio
	for speaker in audio._speakers if audio else []:
		speaker.stream = null


static func _named(material: Material) -> String:
	var plain := material as BaseMaterial3D
	return plain.albedo_texture.resource_path.get_file() if plain and plain.albedo_texture else material.get_class()


func _frames(count: int) -> void:
	for k in count:
		await process_frame


func _physics(count: int) -> void:
	for k in count:
		await physics_frame


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failed += 1
	print("%s  %s" % ["ok  " if passed else "FAIL", what])

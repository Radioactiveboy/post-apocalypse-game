class_name Gun
extends Node3D
## Shooting, for the player: the gun in the weapon slot (Guns), the rounds in
## it, aiming, firing and reloading.
##
## Add as a child of the player and call bind(). pull() is a click of the
## trigger; hold `trigger` for an automatic, and `aiming` to keep it raised.
## A shot goes where the camera's looking, from the shoulder, so it never
## goes through a wall the survivor's standing behind. Anything it reaches
## with `take_hit(damage, attacker, direction)` gets hit, as with Fists.
##
## Rounds come out of the backpack when it's reloaded. What's in each gun
## stays in it when it's put away, and is saved (save_state).
##
## Everybody in the HEARS_SHOTS group is told of each shot:
## `heard_shot(at: Vector3, shooter: Node3D)`.

signal fired(id: String)
signal landed(target: Node3D, damage: float)
## The gun, its rounds or the reload changed (GunSight).
signal changed
signal message(text: String)
## It throws the view up by this much (radians).
signal kicked(up: float, across: float)

const HEARS_SHOTS := "hears_shots"
const RAISE_TIME := 0.13
const LOWER_TIME := 0.3
## It stays up this long after a shot from the hip.
const STAY_UP := 1.1
## A click this long before it can fire is remembered.
const BUFFER_TIME := 0.3
## The world and people, and those who fight (Thug).
const HIT_MASK := 3
const SHOULDER := 1.45
const CROUCHED_SHOULDER := 0.98
## How long an empty case is in the air, and a shell once it's pumped out (s).
const CASE_FALLS := 0.42
const HULL_FALLS := 0.75
const BLOOM_MAX := 4.0
const BLOOM_SETTLE := 7.0

## The gun in hand (a Guns id), or "".
var gun := ""
var aiming := false
## The trigger's held down.
var trigger := false
## Rounds in each gun: Guns id -> how many.
var loaded := {}
## Won't fire while this is false: dead, in a menu, mid-punch.
var ready_to_fire := true
## How far up the arms keep it between shots, 0 to 1: high enough to be in
## view, for the first person view. It fires no sooner for it.
var carried_up := 0.0

var _player: CharacterBody3D
var _inventory: Inventory
var _camera: Camera3D
var _model: CharacterModel
var _arms: GunArms
var _left_hand: GripModifier
var _fx: GunFx
var _def := {}
var _raise := 0.0
var _carry := 0.0
var _up_left := 0.0
var _cooldown := 0.0
var _buffer := 0.0
var _bloom := 0.0
var _reload_left := -1.0
var _reload_time := 1.0
## How many of this reload's sounds (GunSounds.WORKS) have been.
var _reload_heard := 0
var _shot_sound: AudioStreamPlayer3D
## Taken in turn, so one click doesn't cut off the last.
var _clatter: Array[AudioStreamPlayer3D] = []
var _next_clatter := 0


func bind(player: CharacterBody3D, inventory: Inventory, camera: Camera3D, model: CharacterModel) -> void:
	_player = player
	_inventory = inventory
	_camera = camera
	_model = model
	_inventory.changed.connect(changed.emit)
	_fx = GunFx.new()
	_fx.name = "GunFx"
	add_child(_fx)
	_shot_sound = _speaker(4.0, 80.0, 6)
	for k in 3:
		_clatter.append(_speaker(0.0, 16.0, 1))


## Takes up a gun, or puts it away with anything that isn't one.
func arm(id: String) -> void:
	if not Guns.is_gun(id):
		id = ""
	if id == gun:
		return
	_stop_reload()
	gun = id
	_def = Guns.DEFS.get(id, {})
	_raise = 0.0
	_up_left = 0.0
	_buffer = 0.0
	_bloom = 0.0
	_cooldown = 0.3
	if gun != "":
		_shot_sound.stream = GunSounds.shot(_def["sound"])
		GunSounds.warm(_def)
		if _arms == null:
			_add_arms()
	if _arms:
		_arms.take(_def)
	changed.emit()


## Rounds in the gun in hand, and spare for it in the backpack.
func rounds() -> int:
	return int(loaded.get(gun, 0))


func spare() -> int:
	return _inventory.count(_def["ammo"]) if gun != "" else 0


func is_up() -> bool:
	return gun != "" and (aiming or _up_left > 0.0)


func is_reloading() -> bool:
	return _reload_left >= 0.0


## 0 to 1 through the reload.
func reload_progress() -> float:
	return clampf(1.0 - _reload_left / _reload_time, 0.0, 1.0) if is_reloading() else 0.0


## How far off a shot can go now (degrees), for the sights.
func spread() -> float:
	if gun == "":
		return 0.0
	var range_of: Vector2 = _def["spread"]
	var moving := clampf(Vector2(_player.velocity.x, _player.velocity.z).length() / 4.0, 0.0, 1.0)
	return lerpf(range_of.y, range_of.x, _raise if aiming else 0.0) * (1.0 + 0.5 * moving) + _bloom


## Where the end of the barrel is.
func muzzle() -> Vector3:
	var held := _find_model()
	return held.global_transform * (_def["muzzle"] as Vector3) if held else _shoulder()


## A click of the trigger. False if there's nothing to shoot with, in it or
## in the backpack: it clicks, and you'd better use your fists.
func pull() -> bool:
	if gun == "":
		return false
	if rounds() <= 0 and not is_reloading():
		_play("dry")
		if spare() <= 0:
			message.emit("Click. No %s left." % Items.display_name(_def["ammo"]).to_lower())
			return false
		reload()
		return true
	_buffer = BUFFER_TIME
	if rounds() > 0 and is_reloading() and _def.has("by_shell"):
		# One in the pipe's enough.
		_stop_reload()
	return true


func reload() -> void:
	if gun == "" or is_reloading() or rounds() >= int(_def["magazine"]):
		return
	if spare() <= 0:
		message.emit("No %s in your backpack" % Items.display_name(_def["ammo"]).to_lower())
		return
	_buffer = 0.0
	_start_reload()


func save_state() -> Dictionary:
	return {"loaded": loaded.duplicate()}


func load_state(state: Dictionary) -> void:
	loaded.clear()
	for id: String in state.get("loaded", {}):
		if Guns.is_gun(id):
			loaded[id] = clampi(int(state["loaded"][id]), 0, int(Guns.DEFS[id]["magazine"]))
	changed.emit()


## Dead, and everything they had is gone.
func reset() -> void:
	_stop_reload()
	loaded.clear()
	_buffer = 0.0
	_up_left = 0.0
	changed.emit()


func _physics_process(delta: float) -> void:
	if _player == null or gun == "":
		return
	_cooldown -= delta
	_buffer -= delta
	_up_left -= delta
	_bloom = move_toward(_bloom, 0.0, BLOOM_SETTLE * delta)
	if not ready_to_fire:
		_buffer = 0.0
		_up_left = 0.0
	if is_reloading():
		_reload_left -= delta
		_hear_reload()
		if _reload_left < 0.0:
			_finish_reload()
	var wanted: bool = _buffer > 0.0 or (trigger and _def["auto"])
	if wanted and ready_to_fire and not is_reloading():
		if rounds() > 0:
			_up_left = STAY_UP
			if _raise >= 0.95 and _cooldown <= 0.0:
				_fire()
		elif trigger and spare() > 0:
			reload()
	var up := is_up() and ready_to_fire
	_raise = move_toward(_raise, 1.0 if up else 0.0, delta / (RAISE_TIME if up else LOWER_TIME))
	if _arms:
		_arms.hold = move_toward(_arms.hold, 1.0 if ready_to_fire else 0.0, delta / 0.15)
		_carry = move_toward(_carry, carried_up, delta / LOWER_TIME)
		_arms.raise = maxf(_raise if not is_reloading() else maxf(_raise, 0.55), _carry)
		_arms.aim = aim_point() - _shoulder()
		_arms.reloading = reload_progress() if is_reloading() else -1.0
		_left_hand.influence = _arms.hold * (1.0 if float(_def["stock"]) > 0.0 else _arms.raise)
		_left_hand.active = _left_hand.influence > 0.0


func _fire() -> void:
	_buffer = 0.0
	var ahead := _sight(0.0)
	var in_front: Object = _trace(ahead[0], ahead[1]).get("collider")
	if in_front is Npc and not in_front.has_method("take_hit"):
		message.emit("Not %s. You've some standards left." % (in_front as Npc).shown_name())
		_cooldown = 0.6
		return
	loaded[gun] = rounds() - 1
	_cooldown = _def["interval"]
	if randf() < Luck.bad(float(_def.get("misfire", 0.0))):
		_play("dry")
		message.emit("Click. That one was a dud.")
		_cooldown += 0.25
		changed.emit()
		return
	_shot_sound.play()
	var from := muzzle()
	_fx.flash(muzzle, ahead[1], 1.8 if int(_def["pellets"]) > 1 else 1.0)
	# Added up, so a cloud of shot is one blow to each of whoever it hits.
	var hurt := {}  # Node3D -> damage
	var landed_at := {}  # Node3D -> where the first of it went in
	var zones := {}  # Node3D -> {the part of them (HitZones): damage}
	for pellet in int(_def["pellets"]):
		var line := _sight(spread())
		var hit := _trace(line[0], line[1])
		var to: Vector3 = hit.get("position", line[0] + line[1] * float(_def["range"]))
		_fx.tracer(from, to)
		if hit.is_empty():
			continue
		var target := hit["collider"] as Node3D
		var person := target is CharacterBody3D
		if pellet < 4:
			_fx.impact(to, hit["normal"], not person)
			if not person and not (target and target.has_method("take_hit")):
				CombatAudio.bullet(self, hit, 1.0 if int(_def["pellets"]) == 1 else 0.4)
		if target and target.has_method("take_hit"):
			var into := HitZones.along(target, line[0], line[1])
			if not landed_at.has(target):
				landed_at[target] = into["at"] if into["zone"] != "" else to
				zones[target] = {}
			hurt[target] = float(hurt.get(target, 0.0)) + float(_def["damage"])
			zones[target][into["zone"]] = float(zones[target].get(into["zone"], 0.0)) + float(_def["damage"])
	for target: Node3D in hurt:
		Wounds.strike(target, hurt[target], _player, ahead[1], "shot" if int(_def["pellets"]) > 1 else "bullet", landed_at[target], zones[target])
		landed.emit(target, hurt[target])
	_bloom = minf(_bloom + float(_def["bloom"]), BLOOM_MAX)
	kicked.emit(deg_to_rad(float(_def["kick"])) * randf_range(0.8, 1.1), deg_to_rad(float(_def["kick"])) * randf_range(-0.35, 0.35))
	if _arms:
		_arms.kick(1.0 if float(_def["kick"]) > 1.0 else 0.6)
	if _def.has("pump"):
		_work_pump()
	if _def.has("drops"):
		_drop_case()
	fired.emit(gun)
	changed.emit()
	get_tree().call_group(HEARS_SHOTS, "heard_shot", _player.global_position, _player)


func _work_pump() -> void:
	var id := gun
	get_tree().create_timer(0.32, false).timeout.connect(func() -> void:
		if gun == id:
			_play("pump")
			if _arms:
				_arms.pump())


## The empty, landing on whatever they're stood on.
func _drop_case() -> void:
	var what: String = _def["drops"]
	get_tree().create_timer(HULL_FALLS if what == "hull" else CASE_FALLS, false).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var out := _player.global_position - _player.global_basis.z * 0.2 + Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.7, 0.7))
		var floor_hit := _trace_down(out)
		if not floor_hit.is_empty() and Surfaces.of(floor_hit) != Surfaces.SOFT:
			CombatAudio.play(self, what, floor_hit["position"], -2.0, 14.0))


func _trace_down(from: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.6, from + Vector3.DOWN * 3.0, 1, [_player.get_rid()])
	return _player.get_world_3d().direct_space_state.intersect_ray(query)


## Where a shot starts and which way it goes, up to `off` degrees out: from
## the shoulder to whatever's under the middle of the screen.
func _sight(off: float) -> Array[Vector3]:
	var from := _shoulder()
	var way := (aim_point() - from).normalized()
	if off > 0.0:
		var side := way.cross(Vector3.UP).normalized()
		var lean := deg_to_rad(off) * sqrt(randf())
		way = way.rotated(side, lean).rotated(way, randf() * TAU)
	return [from, way.normalized()]


func _shoulder() -> Vector3:
	return _player.global_position + Vector3.UP * (CROUCHED_SHOULDER if Crouch.is_crouching(_player) else SHOULDER)


## What the middle of the screen is on, ignoring anything between the camera
## and the survivor.
func aim_point() -> Vector3:
	var look := -_camera.global_basis.z
	var eye := _camera.global_position
	var abreast := maxf((_shoulder() - eye).dot(look), 0.0) + 0.3
	var hit := _trace(eye + look * abreast, look, 80.0)
	return hit.get("position", eye + look * 80.0)


func _trace(from: Vector3, way: Vector3, reach := -1.0) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + way * (reach if reach > 0.0 else float(_def["range"])), HIT_MASK, [_player.get_rid()])
	return _player.get_world_3d().direct_space_state.intersect_ray(query)


# --- Reloading ------------------------------------------------------------------

func _start_reload() -> void:
	_reload_time = _def["reload"]
	_reload_left = _reload_time
	_reload_heard = 0
	_hear_reload()
	changed.emit()


## Out, in and shut, as the hands get to each.
func _hear_reload() -> void:
	var works: Array = GunSounds.WORKS[_def["works"]]
	var leads: Array = GunSounds.LEADS[_def["works"]]
	var half := 0.0 if _def.has("by_shell") else _reload_time * 0.5
	var due: Array[float] = [INF, half + float(leads[0]), float(leads[1])]
	while _reload_heard < works.size() and _reload_left <= due[_reload_heard]:
		if works[_reload_heard] != "":
			_play(works[_reload_heard])
		_reload_heard += 1


func _finish_reload() -> void:
	_reload_left = -1.0
	var room := int(_def["magazine"]) - rounds()
	var taken := mini(1 if _def.has("by_shell") else room, spare())
	if taken > 0 and _inventory.remove(_def["ammo"], taken):
		loaded[gun] = rounds() + taken
	if _def.has("by_shell"):
		if rounds() < int(_def["magazine"]) and spare() > 0:
			_start_reload()
			return
		_work_pump()
	changed.emit()


func _stop_reload() -> void:
	_reload_left = -1.0
	changed.emit()


# --- The body -------------------------------------------------------------------

func _add_arms() -> void:
	var skeleton := _model.get_skeleton()
	if skeleton == null:
		return
	_arms = GunArms.new()
	_arms.name = "GunArms"
	if not _arms.setup(skeleton):
		_arms.free()
		_arms = null
		return
	skeleton.add_child(_arms)
	skeleton.move_child(_arms, 0)
	_left_hand = GripModifier.new()
	_left_hand.name = "GunGripL"
	skeleton.add_child(_left_hand)
	_left_hand.setup(skeleton, "l")
	_left_hand.active = false


## The model in the hand (GearVisuals).
func _find_model() -> Node3D:
	var skeleton := _model.get_skeleton()
	return skeleton.find_child("GunModel", true, false) as Node3D if skeleton else null


func _speaker(volume_db: float, reach: float, voices: int) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.bus = &"SFX"
	speaker.volume_db = volume_db
	speaker.unit_size = 6.0
	speaker.max_db = volume_db
	speaker.max_distance = reach
	speaker.max_polyphony = voices
	speaker.position.y = SHOULDER
	add_child(speaker)
	return speaker


func _play(kind: String) -> void:
	_next_clatter = (_next_clatter + 1) % _clatter.size()
	_clatter[_next_clatter].stream = GunSounds.clatter(kind)
	_clatter[_next_clatter].play()

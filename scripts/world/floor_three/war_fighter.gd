class_name WarFighter
extends KingsSentry
## Somebody fighting over Floor 3 (WarCrew), for the Kronos Kings or for
## Jakob's Boyz. He has a gun, and keeps down behind his cover between shots
## at the other side, or he hasn't, and goes over the top when he's told to
## (advance(), then go_for()).
##
## Both sides take shots at long range without breaking off for it: only
## somebody close enough to hit back gets chased. The player's let alone, if
## not warned about it, until they start something or a side's had enough of
## them (WarCrew), but nobody up here looks past what he's shooting at to see who's
## stood in the way.

const BOYZ := "jakobs_boyz"
const KINGS := "kronos_kings"
## Health and blows of the two sides, made to come out about even. The Kings
## up here have been living on tins for three weeks.
const KING_LEVEL := 9
const KING_HEALTH := 1.3
const KING_DAMAGE := 1.1
const BOY_LEVEL := 7
const BOY_HEALTH := 1.25
const BOY_DAMAGE := 1.15

## What anybody up here's shooting at from further than this he's shooting at,
## and nearer he puts it down and uses his hands.
const TOO_NEAR := 3.8
const GUN_LEASH := 46.0
## How far he'll leave his post to get a shot at somebody.
const GUN_ROAM := 9.0
const HAND_LEASH := 26.0
## How far off a shot can go (degrees), at the other side and at the player.
const WILD := 2.7
const WILD_AT_PLAYER := 3.4
## The share of the gun's damage that's done to each: the other side, the
## player on purpose, and the player for being in the way.
const HARM := 0.75
const HARM_AIMED := 0.26
const HARM_STRAY := 0.24
## The most of them shooting at the player at the same time.
const AT_ONCE := 3
const DUDS := {
	"jakobs_boyz": ["It's JAMMED!", "Dud! DUD!", "Bleed it! BLEED it!", "Who signed this one off?"],
	"kronos_kings": ["Misfire!", "Reloading!", "Cheap rounds!"],
}
const MISFIRE := 0.09
const SHOT_REACH := 60.0
## Shots before he gets down again, seconds up before the first, and down.
const BURSTS := {"pipe_pistol": Vector2i(1, 2), "slam_gun": Vector2i(1, 1), "rattler": Vector2i(4, 9), "final_notice": Vector2i(2, 4), "drax_carbine": Vector2i(3, 5)}
const RELOADS := {"pipe_pistol": 1.1, "slam_gun": 1.4, "rattler": 0.12, "final_notice": 0.5, "drax_carbine": 0.13}
const LOOK_FIRST := Vector2(0.45, 0.9)
const STAY_DOWN := Vector2(1.6, 4.4)
const STANDING := 1.8
const DOWN_LOW := 1.12
const RUN_IN := 4.6
const BLADES: Array[String] = ["shiv", "meat_cleaver"]

## What he shoots with (a key of Guns.DEFS), "" for a pole or a blade.
var piece := ""
## What he cuts with, if he's one of the Boyz.
var blade := ""
## Whether there's something in front of him to get down behind.
var has_cover := false
## Told to shoot, and at whom (WarCrew).
var firing := false
var target: Node3D
## Flashes, tracers and bangs, shared (WarFx).
var fx: WarFx
## Where he belongs, whatever `home` says while he's off on a push.
var post := Vector3.ZERO
var post_facing := Vector3.FORWARD
## One with a name, who stays dead.
var is_named := false

var _going := Vector3.INF
var _gun_arms: GunArms
var _gun_left: GripModifier
var _gun_model: Node3D
var _raise := 0.0
## Up over the cover (or stood out in the open), and for how much longer
## before he does something about it.
var _up := false
var _wait := 0.0
var _shots := 0
var _low := 0.0
var _dead_for := 0.0



## One of the Kings on three. `with` is a gun, or "" for a pole.
func make_king(with: String) -> void:
	piece = with
	armed = with == ""
	level = KING_LEVEL
	health_build = KING_HEALTH
	damage_build = KING_DAMAGE
	display_name = "Kronos King"
	role = "Kronos King"
	nameplate_detail = "Holding three"
	body_description = "One of the Kings who came up to take three back. Thinner than the ones downstairs. There's a tally in biro up his forearm, and it's days, not reps."
	examine = "A King, a bit less of one than he was when he came up. He's stopped flinching at bangs and started flinching at quiet."
	voice_pitch = 0.74
	loot = {"imperial_kin": 8, "bandage_roll": 1} if with == "" else {"imperial_kin": 6, _ammo(with): 5, with: 1}
	ambush_lines = ["KINGS!", "Get off my FLOOR!", "For two! For the bench!", "Come here, pipe boy!"]
	taunt_lines = ["You're so SMALL.", "Lift something!", "Put the pipe down and fight!", "Eleventy of you! Come on!"]
	win_lines = ["Get him in the pile.", "That's one. That's... one.", "KINGS' three!"]
	give_up_lines = ["Yeah! Back in your hole!", "Hold! HOLD the line. Where's the line?"]
	if with != "":
		loot.erase("bandage_roll")


## One of Jakob's Boyz. `with` is a gun or one of BLADES.
func make_boy(with: String) -> void:
	armed = false
	if Guns.is_gun(with):
		piece = with
	else:
		blade = with
	faction = BOYZ
	level = BOY_LEVEL
	health_build = BOY_HEALTH
	damage_build = BOY_DAMAGE
	display_name = "Jakob's Boy"
	role = "Jakob's Boy"
	nameplate_detail = "Came down from four"
	body_description = "One of Jakob's Boyz. The boilersuit's got MECHANICATOR across the back with a line of green paint through it. He's three fingers short, and only one of those is recent."
	examine = "An ex-Mechanicator, in works issue and whatever he's bolted to it since. He used to keep the lights on. He's looking at you the way you'd look at a leak."
	voice_pitch = 0.9
	loot = {"imperial_kin": 7, "scrap": 1, with: 1}
	if piece != "":
		loot[_ammo(piece)] = 7
	ambush_lines = ["BOYZ!", "Cut him DOWN!", "Shut him OFF!", "Strip him for parts!"]
	hurt_lines = ["Agh! Me good arm!", "Missed!", "I've had worse off a boiler!"]
	armor_lines = ["Hah! Again!", "That's rated for more than YOU!"]
	taunt_lines = ["I've scrapped bigger than you!", "Something's loose. Oh, it's YOU.", "Lefty loosey!", "Out of service! OUT OF SERVICE!"]
	dodge_lines = ["Mind the gap!", "Too slow!", "Nope!"]
	haymaker_lines = ["'Ave it!", "Lights OUT!"]
	win_lines = ["Boots! Shotgun the boots!", "Tag him. He's out of order.", "BOYZ!"]
	give_up_lines = ["Run then! It's bigger than you are!", "We'll send a man round!"]


static func _ammo(id: String) -> String:
	return Guns.DEFS[id]["ammo"]


func _ready() -> void:
	_crouches = true
	super._ready()
	collision_mask |= ThirdFloor.RAIL_LAYER
	post = home
	post_facing = lurk_facing
	if not is_named:
		remove_from_group(SaveGame.GROUP)
	if faction == BOYZ:
		_model.use_clip("idle", ["Idle", "Idle_Tough", "Idle_Arms_Crossed"][absi(hash(name)) % 3] if piece == "" else "Idle")
	if blade != "":
		_fists.arm(blade)
		_hold(blade, Weapons.GRIP_TILT)
	if piece != "":
		_hold(piece, 0.0)
		_take_aim()
	_wait = randf_range(0.0, STAY_DOWN.y)


## What he's stripped of: a boy's clothes are his own, a King's aren't.
func _outfit() -> Dictionary:
	return ThugLook.outfit_of(look) if look.has("wear") else super._outfit()


func _show_worn(model_node: Node3D, worn: Equipment) -> void:
	if look.has("wear"):
		NpcLook.apply(model_node as CharacterModel, ThugLook.stripped(look, worn))


func _hold(id: String, tilt: float) -> void:
	var skeleton := _model.get_skeleton()
	if skeleton == null:
		return
	var hand := BoneAttachment3D.new()
	hand.name = "Held"
	hand.bone_name = "hand_r"
	skeleton.add_child(hand)
	_gun_model = Weapons.make_model(id)
	_gun_model.transform = Weapons.grip_in_hand(skeleton, "r", tilt)
	hand.add_child(_gun_model)
	var fingers := GripModifier.new()
	fingers.name = "GripR"
	skeleton.add_child(fingers)
	fingers.setup(skeleton, "r")


func _take_aim() -> void:
	var skeleton := _model.get_skeleton()
	if skeleton == null:
		return
	_gun_arms = GunArms.new()
	_gun_arms.name = "GunArms"
	if not _gun_arms.setup(skeleton):
		_gun_arms.free()
		_gun_arms = null
		return
	skeleton.add_child(_gun_arms)
	skeleton.move_child(_gun_arms, 0)
	_gun_arms.take(Guns.DEFS[piece])
	_gun_left = GripModifier.new()
	_gun_left.name = "GripL"
	skeleton.add_child(_gun_left)
	_gun_left.setup(skeleton, "l")


## Which way he's hurting people, for armour.
func attack_kind() -> String:
	return Armour.BULLET if WarFx.is_shooting else Weapons.kind(_fists.weapon)


func save_state() -> Dictionary:
	return super.save_state() if is_named else {}


# --- Orders (WarCrew) ---------------------------------------------------------------

## Has he time to do what he's told?
func is_free() -> bool:
	return state == State.LURK and not in_conversation and not is_queued_for_deletion()


## Off to `spot` at a run, to fight whoever's there. `home` goes with him, so
## his leash is from there, till recall().
func advance(spot: Vector3) -> void:
	_going = spot
	home = spot


func has_arrived() -> bool:
	return _going == Vector3.INF


## Back to his post, once he's done.
func recall() -> void:
	_going = Vector3.INF
	home = post
	lurk_facing = post_facing
	if state == State.LURK and _flat(home - global_position).length() > 0.5:
		state = State.RETURN


## Seconds he's been dead, for clearing him away.
func dead_for() -> float:
	return _dead_for


## A bit of his strength back, while it's quiet.
func patch_up(amount: float) -> void:
	if state == State.LURK and stats.health < max_health:
		stats.health = minf(stats.health + amount, max_health)
		health_changed.emit(stats.health, max_health)


# --- On his post --------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DOWN:
		_dead_for += delta
	super._physics_process(delta)
	if state == State.DOWN:
		if _gun_arms:
			_gun_arms.hold = 0.0
			_gun_left.influence = 0.0
		return
	# Down behind it unless he's shooting, talking or going somewhere.
	var low := has_cover and not _up and state in [State.LURK, State.CHASE] and not in_conversation and Vector2(velocity.x, velocity.z).length() < 0.4 and (firing or state == State.CHASE)
	_model.crouched = low
	_low = move_toward(_low, 1.0 if low else 0.0, delta * 5.0)
	var shape := ($Collision as CollisionShape3D).shape as CapsuleShape3D
	var tall := lerpf(STANDING, DOWN_LOW, _low)
	if absf(shape.height - tall) > 0.01:
		shape.height = tall
		$Collision.position.y = tall / 2.0
	_point_it(delta)


func _lurk() -> Vector3:
	if _going != Vector3.INF:
		if in_conversation:
			return Vector3.ZERO
		if _flat(_going - global_position).length() < 1.0:
			_going = Vector3.INF
			if home == post:
				lurk_facing = post_facing
			return Vector3.ZERO
		var heading := _path_direction(_going)
		if heading != Vector3.ZERO:
			lurk_facing = heading
			_model.face_direction(heading, get_physics_process_delta_time())
		return heading * RUN_IN
	if piece != "" and not in_conversation:
		_work_the_line(get_physics_process_delta_time())
	return super._lurk()


## Up, a look, a shot or a few, and down again.
func _work_the_line(delta: float) -> void:
	_wait -= delta
	if not firing or not _worth_shooting(target):
		_up = false
		if _wait < 0.0:
			_wait = randf_range(STAY_DOWN.x, STAY_DOWN.y)
		lurk_facing = post_facing
		return
	lurk_facing = _flat(target.global_position - global_position).normalized()
	if _wait > 0.0:
		return
	if not _up:
		_up = true
		var burst: Vector2i = BURSTS[piece]
		_shots = randi_range(burst.x, burst.y)
		_wait = randf_range(LOOK_FIRST.x, LOOK_FIRST.y)
		return
	if _shots <= 0:
		_up = false
		_wait = randf_range(STAY_DOWN.x, STAY_DOWN.y)
		return
	_shots -= 1
	_wait = float(RELOADS[piece]) * randf_range(0.85, 1.2)
	_fire_at(target, WILD)


static func _worth_shooting(who: Node3D) -> bool:
	if not is_instance_valid(who) or not who.is_inside_tree():
		return false
	return not (who.get("stats") as SurvivalStats).dead


## After somebody with a gun in his hand: from where he is, if he can see
## them and they're not on top of him.
func _chase(delta: float) -> Vector3:
	if piece == "":
		return super._chase(delta)
	var gap := _flat(_player.global_position - global_position)
	if gap.length() <= TOO_NEAR:
		return super._chase(delta)
	if not _check_chase(delta):
		return Vector3.ZERO
	if not _can_see_player():
		_up = false
		if _flat(global_position - post).length() > GUN_ROAM:
			return Vector3.ZERO
		var heading := _path_direction(_player.global_position)
		if heading != Vector3.ZERO:
			_model.face_direction(heading, delta)
		return heading * WALK_SPEED * 1.6
	_model.face_direction(gap.normalized(), delta)
	_wait -= delta
	if _wait > 0.0:
		return Vector3.ZERO
	if not _up or _shots <= 0:
		if not _up and _others_aiming() >= AT_ONCE:
			_wait = randf_range(0.3, 0.6)
			return Vector3.ZERO
		_up = not _up
		var burst: Vector2i = BURSTS[piece]
		_shots = randi_range(burst.x, mini(burst.y, 5))
		_wait = randf_range(0.55, 0.9) if _up else randf_range(1.1, 2.2)
		return Vector3.ZERO
	_shots -= 1
	_wait = float(RELOADS[piece]) * randf_range(0.95, 1.4)
	_fire_at(_player, WILD_AT_PLAYER)
	return Vector3.ZERO


## How many more of them have got a gun up at the player just now.
func _others_aiming() -> int:
	var crew := get_parent() as WarCrew
	if crew == null:
		return 0
	var count := 0
	for other in crew.fighters:
		if other != self and other.piece != "" and other._up and other.is_up() and other.is_engaged():
			count += 1
	return count


## As Thug's, on a longer leash: people get shot at from right across the shaft.
func _check_chase(delta: float) -> bool:
	if not _player_alive():
		if _player_stats and _player_stats.dead:
			_say(win_lines)
		_disengage()
		return false
	_unseen = 0.0 if _can_see_player() else _unseen + delta
	if _flat(_player.global_position - home).length() > (GUN_LEASH if piece != "" else HAND_LEASH) or _unseen > LOST_TIME:
		_say(give_up_lines)
		_disengage()
		return false
	return true


## Nobody up here's as good as new after a fight.
func _disengage() -> void:
	var left := stats.health
	super._disengage()
	if not stats.dead:
		stats.health = left
		health_changed.emit(stats.health, max_health)


# --- Shooting ---------------------------------------------------------------------------

func muzzle() -> Vector3:
	return _gun_model.global_transform * (Guns.DEFS[piece]["muzzle"] as Vector3) if _gun_model and _gun_model.is_inside_tree() else global_position + Vector3.UP * 1.4


func _point_it(delta: float) -> void:
	if _gun_arms == null:
		return
	var at: Node3D = _player if state == State.CHASE and _engaged else target if firing and state == State.LURK else null
	var up := at != null and is_instance_valid(at) and _up
	_raise = move_toward(_raise, 1.0 if up else 0.0, delta / 0.22)
	_gun_arms.raise = _raise
	_gun_arms.hold = move_toward(_gun_arms.hold, 1.0 if state in [State.LURK, State.CHASE, State.RETURN] else 0.0, delta / 0.15)
	_gun_left.influence = _gun_arms.hold * (1.0 if float(Guns.DEFS[piece]["stock"]) > 0.0 else _raise)
	if up:
		_gun_arms.aim = _chest(at) - (global_position + Vector3.UP * 1.42)


static func _chest(who: Node3D) -> Vector3:
	if who is WarFighter:
		return who.global_position + Vector3.UP * lerpf(1.3, 0.95, (who as WarFighter)._low)
	return who.global_position + Vector3.UP * Crouch.sight_height(who, 1.2)


## One pull of the trigger: a line out from his shoulder, a bit off, and
## whoever's at the end of it.
func _fire_at(who: Node3D, wild: float) -> void:
	var from := global_position + Vector3.UP * 1.42
	var way := (_chest(who) - from).normalized()
	if _raise < 0.8:
		_shots += 1
		_wait = 0.08
		return
	if Guns.DEFS[piece].has("misfire") and randf() < MISFIRE:
		fx.click(from)
		if randf() < 0.4:
			var said: Array[String] = []
			said.assign(DUDS[faction])
			_say(said)
		_wait += 0.8
		return
	var def: Dictionary = Guns.DEFS[piece]
	var pellets := int(def["pellets"])
	fx.bang(muzzle, way, def["sound"], float(def["kick"]) > 2.0)
	_gun_arms.kick(1.0 if float(def["kick"]) > 1.0 else 0.6)
	var hurt := {}
	var at := {}
	var lines := mini(pellets, 5)
	for k in lines:
		var side := way.cross(Vector3.UP).normalized()
		var line := way.rotated(side, deg_to_rad(wild if pellets == 1 else wild * 1.3) * sqrt(randf())).rotated(way, randf() * TAU).normalized()
		var query := PhysicsRayQueryParameters3D.create(from, from + line * SHOT_REACH, Gun.HIT_MASK, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		CombatAudio.passing(self, from, hit.get("position", from + line * SHOT_REACH), pellets == 1)
		if hit.is_empty():
			continue
		var struck := hit["collider"] as Node3D
		var person := struck is CharacterBody3D
		if k < 3:
			fx.fly(muzzle(), hit, person, 1.0 if pellets == 1 else 0.4)
		if person and struck.has_method("take_hit") and not _on_his_side(struck):
			hurt[struck] = float(hurt.get(struck, 0.0)) + float(def["damage"]) * pellets / lines
			at[struck] = hit["position"]
	for struck: Node3D in hurt:
		var share := HARM
		if struck.is_in_group(Npc.PLAYER_GROUP):
			share = HARM_AIMED if who == struck else HARM_STRAY
			# On the way up the stair (StairClimb), or talking.
			if struck.get("input_locked"):
				continue
		WarFx.is_shooting = true
		Wounds.strike(struck, float(hurt[struck]) * share, self, way, "shot" if pellets > 1 else "bullet", at[struck])
		WarFx.is_shooting = false


## A shot from the other side: it hurts, and he stays where he is.
func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if not WarFx.is_shooting:
		super.take_hit(damage, attacker, direction)
		return
	if state == State.DOWN or _on_his_side(attacker):
		return
	_last_damage = damage
	_last_way = direction
	stats.damage(damage)
	health_changed.emit(stats.health, max_health)
	if stats.dead:
		return
	_reactions.flinch(damage, direction)
	_vocals.hurt()
	# Gets his head down.
	if has_cover and state == State.LURK:
		_up = false
		_wait = randf_range(STAY_DOWN.x, STAY_DOWN.y)

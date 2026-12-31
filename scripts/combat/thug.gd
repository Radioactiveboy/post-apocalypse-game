class_name Thug
extends CharacterBody3D
## A back-alley thug who waits out of sight round a corner, jumps whoever
## comes down his alley and fights with his fists. He's the survivor model in
## darker rags (ThugLook) and uses the same Fists as the player, so both sides
## follow the same rules: punches cost stamina, land partway through the swing,
## and a hit breaks off the other fighter's swing.
##
## Set `home` (where he lurks) and `ambush_zone` (where walking in sets him
## off) before adding him, then call bind() with the player.
##
## Getting about: he bakes his own small navigation mesh round his patch from
## the level's collision (NpcNavigation) and follows paths on it, so he goes
## round corners and props instead of grinding into them. If he stops making
## headway anyway he steps sideways to whichever side is clear and asks for a
## fresh path.
##
## The fight: he hangs just out of reach and circles, switching direction and
## steering away from walls, then rushes in and throws a jab, often followed
## by a cross, and backs off again. Now and then he feints a rush to draw a
## swing, or winds up a heavier haymaker (shouted, so it can be read). He
## reads the player's punches as they start and often covers up against them, or
## slips them to the clear side and comes straight back with a counter. He presses harder
## when the player is hurt or out of breath. Each hit you land staggers him
## and cancels his punch; take a couple in a row and he shrugs the next ones
## off for a moment and swings back. Get far enough away and he gives up and
## goes back to his spot.
##
## Somebody other than the player can be the one he's fighting (go_for(), or
## hitting him: _turn_on()): a guard, a rival gang. His own faction's blows pass
## him by.
##
## Killed, he stays dead: he lies where he fell, you can go through his
## pockets and strip his clothes off him (Corpse), and passers-by who see the
## body remark on it (he joins BODY_GROUP, see NpcRoutine). Before long a
## Recycler Crew comes and carts him away (RecyclerCrew, cart_away()).

signal health_changed(health: float, max_health: float)
## True when he starts a fight, false when it's over (either way).
signal engaged_changed(engaged: bool)
signal defeated
## The Recycler Crew have bagged the body and carted it off (RecyclerCrew).
signal carted_away

enum State { LURK, CHASE, FIGHT, DODGE, STAGGER, RETURN, DOWN }
## What he's up to between punches in a fight.
enum Plan { CIRCLE, RUSH, BACK_OFF, FEINT }

const DISPLAY_NAME := "Back-alley thug"
## Dead bodies NPCs notice and remark on (NpcRoutine).
const BODY_GROUP := "dead_bodies"
const LEVEL := 2
const WALK_SPEED := 1.6
## Quicker than the player's walk; slower than a sprint, which costs stamina.
const RUN_SPEED := 5.4
## Speed at which the model switches from walk to run clips (as Player.SPRINT_SPEED).
const RUN_CLIP_SPEED := 6.5
## His grunts are lower and rougher than the player's (same takes, pitched).
const VOICE_PITCH := 0.82
const ACCELERATION := 12.0
## On guard: he gathers himself and settles, so his feet can keep up.
const GUARD_ACCELERATION := 5.0
## He throws punches from this far (centre to centre); his fist reaches about 1.6 m.
const PUNCH_RANGE := 1.35
## He only lets fly at somebody this much further off than that, which the step
## into the blow makes up; a haymaker he's shouted about he throws regardless.
const STEP_THROUGH := 0.3
const HAYMAKER_CHASE := 0.8
## Closer than this he backs off a step, so he doesn't crowd into you.
const TOO_CLOSE := 0.95
## No two bodies get closer than this, whoever's doing the pushing.
const ELBOW_ROOM := 0.66
## Where he hangs between attacks: just outside the player's reach.
const SPACING := 2.4
const CIRCLE_SPEED := 1.35
const BACK_OFF_SPEED := 2.2
## He rushes in from this far or closer, and how fast.
const RUSH_RANGE := 3.6
const RUSH_SPEED := 4.6
## The last of it he comes in on guard, stepping, not running (m, m/s).
const STEP_IN_RANGE := 2.7
const STEP_IN_SPEED := 2.9
## Pause before each attack, so the player can read it coming (shorter out of a rush).
const WINDUP := 0.3
const RUSH_WINDUP := 0.12
const HAYMAKER_WINDUP := 0.55
const HAYMAKER_CHANCE := 0.2
## How much harder the haymaker hits than his ordinary cross.
const HAYMAKER_POWER := 1.6
const FEINT_CHANCE := 0.2
const COOLDOWN_MIN := 0.7
const COOLDOWN_MAX := 1.5
const COMBO_CHANCE := 0.6
## And of carrying on to a third.
const THIRD_CHANCE := 0.25
## How often he opens with a kick instead, and from how far.
const KICK_CHANCE := 0.15
const KICK_RANGE := 1.75
const STAGGER_TIME := 0.45
## Longer, when his punch meets a perfect block (Defence).
const PARRIED_TIME := 1.1
## He goes for a haymaker this often against a raised guard, to break it.
const GUARD_HAYMAKER_CHANCE := 0.5
## Lurking, he notices someone creeping about in his ambush zone this close,
## and this far off if they're in front of him.
const CREEP_NEAR := 1.05
const CREEP_AHEAD := 4.5
## A blow from a crouch, from behind someone who hasn't noticed you, does
## this much more.
const SNEAK_DAMAGE := 2.0
## No blow shoves harder than this many times an ordinary one, not even a shotgun's.
const MAX_SHOVE := 3.0
## After this many hits close together he ignores stagger for ARMOR_TIME.
const HITS_TO_ARMOR := 2
const HIT_MEMORY := 2.0
const ARMOR_TIME := 1.4
## When he sees a punch coming and isn't committed to his own, he may slip it.
## The player's fist lands 0.16 s into the swing, so the step is quick.
const DODGE_CHANCE := 0.5
const DODGE_SPEED := 2.4
const DODGE_TIME := 0.42
## The slip's clip, sped up to be out of the way in time.
const SLIP_PLAYBACK := 1.9
## Of the punches he reads, how many he covers up against instead: what gets
## through, and for how long his arms are up.
const COVER_SHARE := 0.45
const COVER_THROUGH := 0.35
const COVER_TIME := 0.6
## Beckoning you on, now and then, with his guard down.
const BECKON_CHANCE := 0.3
const BECKON_PLAYBACK := 1.25
const DODGE_STAMINA := 8.0
## Reacting to the cross that follows a jab is harder.
const FOLLOW_UP_DODGE_FACTOR := 0.6
## He won't chase further than this from home, nor keep after someone he
## hasn't seen for LOST_TIME.
const LEASH := 20.0
const LOST_TIME := 6.0
## Making no headway this long while trying to move counts as stuck.
const STUCK_TIME := 0.5
const UNSTICK_TIME := 0.45
const REPATH_TIME := 0.3
## What's in his pockets.
const LOOT := {"scrap": 2, "canned_food": 1}
const BODY_DESCRIPTION := "A back-alley thug, face down in his own alley. Knuckles split, teeth gone, already going cold. Nobody's coming for him, except maybe the recyclers."

const AMBUSH_LINES: Array[String] = ["Oi! Pockets. Now.", "Wrong alley, rat.", "Hand it over. All of it.", "Nice boots. Take 'em off."]
const HURT_LINES: Array[String] = ["Argh!", "Lucky...", "That all you got?"]
const ARMOR_LINES: Array[String] = ["Enough!", "My turn."]
const TAUNT_LINES: Array[String] = ["Come on then!", "Getting tired?", "I'll break you in half.", "Nowhere to run, rat.", "You're done.", "Keep your guard up... oh wait."]
const DODGE_LINES: Array[String] = ["Too slow!", "Missed.", "Ha!"]
const HAYMAKER_LINES: Array[String] = ["Hrraagh!", "Night night!"]
const WIN_LINES: Array[String] = ["Should've stayed in the light.", "Thanks for the scraps."]
const GIVE_UP_LINES: Array[String] = ["Yeah, run.", "Don't come back."]

@export var home := Vector3.ZERO
## Which way he faces while lurking (flat, world space).
@export var lurk_facing := Vector3.RIGHT
## World-space box: the player stepping inside it sets him off.
@export var ambush_zone := AABB()

## Tuning, from the constants above; a tougher kind of enemy (KingsEnforcer)
## changes these before it's added to the tree.
## His level and build set his health, damage and worth (EnemyLevel). At level
## 2 that's 90 health and punches of 6 and 10, softer than the player's.
var level := LEVEL
var health_build := 1.0
var damage_build := 1.0
## Worked out from those in _ready().
var max_health := 0.0
var damage_scale := 0.0
var display_name := DISPLAY_NAME
var body_description := BODY_DESCRIPTION
var loot: Dictionary = LOOT
var voice_pitch := VOICE_PITCH
## Who he answers to: a key of Nameplate.FACTIONS.
var faction := "local_thugs"
## Nameplate: whether he's named before a fight starts, with this line under it.
var shows_tag := false
var nameplate_detail := ""
var ambush_lines: Array[String] = AMBUSH_LINES
var hurt_lines: Array[String] = HURT_LINES
var armor_lines: Array[String] = ARMOR_LINES
var taunt_lines: Array[String] = TAUNT_LINES
var dodge_lines: Array[String] = DODGE_LINES
var haymaker_lines: Array[String] = HAYMAKER_LINES
var win_lines: Array[String] = WIN_LINES
var give_up_lines: Array[String] = GIVE_UP_LINES
## NpcLook he's dressed in, with ThugLook's "wear"; empty for the back-alley
## thug's rags. Set before he's added.
var look := {}
var stats: SurvivalStats
var state := State.LURK

var _player: Node3D
var _player_stats: SurvivalStats
## The player, while he's busy with somebody else (_take_on()).
var _quarry: Node3D
var _quarry_stats: SurvivalStats
var _model: CharacterModel
var _vocals: Vocals
var _fists: Fists
var _rng := RandomNumberGenerator.new()
## How he takes a blow, and goes down.
var _reactions: Reactions
## The last one: what it did, and which way it went.
var _last_damage := 0.0
var _last_way := Vector3.ZERO
var _timer := 0.0
var _cooldown := 0.0
var _windup := -1.0
var _haymaker := false
var _beckoning := 0.0
## Not everybody kicks.
var _kicks := true
## He can get down behind something. Set before he's added.
var _crouches := false
## Punches still to follow the one he's throwing.
var _follow_ups := 0
## What he opens with ("" the start of a combo), and from how far.
var _opener := ""
var _punch_range := PUNCH_RANGE
## Arms up in front of his face for this much longer.
var _cover_left := 0.0
var _covering := false
var _cover: GuardPose
var _thud: AudioStreamPlayer3D
var _plan := Plan.CIRCLE
var _plan_time := 0.0
var _circle_dir := 1.0
var _circle_flip := 0.0
var _taunt_in := 0.0
var _dodge_dir := Vector3.ZERO
## A dodge earns a quick counter.
var _counter := false
var _recent_hits := 0
var _since_hit := INF
var _armor_left := 0.0
var _engaged := false
## Seconds since he last had a clear line to the player.
var _unseen := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _body: Corpse
## The Recycler Crew have been.
var _carted := false
## Rays look through the player (they're not a wall).
var _ray_exclude: Array[RID] = []
## Somebody with the same patch: his navigation mesh does for both, if he's
## been told of him before he's added and it's baked already.
var mate: Thug
var navmesh: NavigationMesh
# Navigation: his own map, so the townsfolk's mesh and his don't overlap.
var _nav_map := RID()
var _nav_region := RID()
var _path := PackedVector3Array()
var _path_index := 0
var _path_goal := Vector3.INF
var _repath_in := 0.0
var _stuck_for := 0.0
var _unstick_left := 0.0
var _unstick_dir := Vector3.ZERO


func _ready() -> void:
	_rng.randomize()
	add_to_group(Nameplates.GROUP)
	add_to_group(SaveGame.GROUP)
	max_health = EnemyLevel.health(level, health_build)
	damage_scale = EnemyLevel.damage(level, damage_build)
	# Enemy layer (see player.gd ENEMY_LAYER): the camera's spring arm ignores it.
	collision_layer = 2
	collision_mask = 1
	stats = SurvivalStats.new()
	stats.name = "Stats"
	stats.has_needs = false
	add_child(stats)
	stats.health = max_health
	stats.died.connect(_on_died)

	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.name = "Collision"
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)

	_model = CharacterModel.new()
	_model.name = "Model"
	_model.model_path = "res://assets/characters/player.glb"
	_model.extra_clips_path = "res://assets/characters/player_combat.glb"
	_model.can_crouch = _crouches
	add_child(_model)
	_apply_look(_model)
	_model.snap_facing(lurk_facing)
	_build_body()

	_fists = Fists.new()
	_fists.name = "Fists"
	add_child(_fists)
	_fists.bind(self, stats, _model)
	_fists.damage_scale = damage_scale
	_reactions = Reactions.on(self, _model)
	_model.add_action("slip_left", ["slip_left"], false, true)
	_model.add_action("slip_right", ["slip_right"], false, true)
	_model.add_action("taunt", ["taunt"])
	_model.add_action("taunt_2", ["taunt_2"])
	var skeleton := _model.get_skeleton()
	if skeleton:
		_cover = GuardPose.new()
		_cover.name = "GuardPose"
		_cover.character = _model
		skeleton.add_child(_cover)
	_thud = AudioStreamPlayer3D.new()
	_thud.bus = &"SFX"
	_thud.position.y = Fists.HIT_HEIGHT
	_thud.volume_db = -5.0
	_thud.pitch_scale = 0.9
	_thud.stream = CombatSounds.hit(false)
	add_child(_thud)

	var footsteps := Footsteps.new()
	footsteps.name = "Footsteps"
	add_child(footsteps)
	footsteps.bind(self, _model, 1.0)
	_vocals = Vocals.new()
	_vocals.name = "Vocals"
	_vocals.pitch = voice_pitch
	add_child(_vocals)

	# Once the rest of the level is in the tree.
	_build_navigation.call_deferred()


func _exit_tree() -> void:
	if _nav_region.is_valid():
		NavigationServer3D.free_rid(_nav_region)
		_nav_region = RID()
	if _nav_map.is_valid():
		NavigationServer3D.free_rid(_nav_map)
		_nav_map = RID()


## Bakes a navigation mesh over his patch (everything he can reach on the
## leash, and a bit) into a map of his own.
func _build_navigation() -> void:
	if get_parent() == null:
		return
	navmesh = mate.navmesh if mate and mate.navmesh else _bake()
	_nav_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_nav_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_nav_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_nav_map, true)
	_nav_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_nav_region, _nav_map)
	NavigationServer3D.region_set_navigation_mesh(_nav_region, navmesh)


func _bake() -> NavigationMesh:
	var reach := LEASH + 4.0
	return NpcNavigation.bake_mesh(get_parent(), AABB(home - Vector3(reach, 0.5, reach), Vector3(reach * 2.0, 3.5, reach * 2.0)))


## What's left of him once he's down: pockets and clothes to go through.
func _build_body() -> void:
	_body = Corpse.new()
	_body.name = "Body"
	_body.display_name = display_name
	_body.description = body_description
	_body.model_path = _model.model_path
	_body.model = _model
	_body.look = func(model: Node3D, worn: Equipment) -> void:
		_apply_look(model)
		_show_worn(model, worn)
	add_child(_body)
	_dress()
	_body.equipment.changed.connect(func() -> void: _show_worn(_model, _body.equipment))


## Fills his pockets and dresses him.
func _dress() -> void:
	_body.active = false
	_body.searched = false
	_body.contents = loot.duplicate()
	_body.equipment.clear()
	var outfit := _outfit()
	for slot: String in outfit:
		_body.equipment.wear(slot, outfit[slot])


# --- Look: overridden by other kinds of enemy -----------------------------------

## Dresses the model (also the one left lying when he's down).
func _apply_look(model: Node3D) -> void:
	if look.is_empty():
		ThugLook.apply(model)
	else:
		NpcLook.apply(model as CharacterModel, look)


## Shows only what's still worn of `_outfit()` on a looted body.
func _show_worn(model: Node3D, worn: Equipment) -> void:
	if look.is_empty():
		ThugLook.show_worn(model, worn)
	elif look.has("wear"):
		NpcLook.apply(model as CharacterModel, ThugLook.stripped(look, worn))


## What he has on: equipment slot -> item id.
func _outfit() -> Dictionary:
	return ThugLook.OUTFIT if look.is_empty() else ThugLook.outfit_of(look)


func bind(player: Node3D, player_stats: SurvivalStats) -> void:
	_player = player
	_player_stats = player_stats
	_set_ray_exclude()
	var player_fists := player.get_node_or_null("Fists") as Fists
	if player_fists:
		player_fists.swung.connect(_on_player_swung)


## In a fight with the player: what the music, saving and sleeping go by.
func is_engaged() -> bool:
	return _engaged and _quarry == null


## In a fight with anybody.
func is_brawling() -> bool:
	return _engaged


## For Nameplates. He's unmarked until he jumps you.
func nameplate_info() -> Dictionary:
	return {
		"title": display_name, "detail": nameplate_detail, "faction": faction, "tag": shows_tag,
		"fighting": _engaged, "after_you": is_engaged(), "down": state == State.DOWN, "health": stats.health / max_health, "level": level,
	}


## Sets him on the player now, wherever they are (a fight picked from a
## menu, or a friend of his getting hit).
func provoke() -> void:
	if state in [State.LURK, State.RETURN] and _player_alive():
		_start_chase()


## Sets him on somebody other than the player (anyone with `stats`).
func go_for(foe: Node3D) -> void:
	if state in [State.LURK, State.RETURN] and foe.get("stats") is SurvivalStats:
		_take_on(foe)
		_start_chase()


## Called by Fists when the player's punch lands.
func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if state == State.DOWN or _on_his_side(attacker):
		return
	if state in [State.LURK, State.RETURN] and struck_unseen(self, _model, attacker):
		damage *= SNEAK_DAMAGE
	var covered := guards_against(attacker, direction)
	if covered:
		damage *= COVER_THROUGH
		_cover.jolt()
		_thud.play()
	_last_damage = damage
	_last_way = direction
	stats.damage(damage)
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	health_changed.emit(stats.health, max_health)
	if stats.dead:
		return  # _on_died takes it from here.
	if covered:
		_reactions.flinch(damage, direction)
		return  # Rides it out, and comes back at you.
	_vocals.hurt()
	_turn_on(attacker)
	if state in [State.LURK, State.RETURN]:
		_engage()
	_recent_hits = _recent_hits + 1 if _since_hit < HIT_MEMORY else 1
	_since_hit = 0.0
	if _armor_left > 0.0 or Reactions.is_floored(self):
		_reactions.flinch(damage * 0.6, direction)
		return  # Shrugs it off, or he's on the floor already.
	_stop_attack()
	# What he was doing with his feet, he isn't now.
	velocity *= Vector3(0.2, 1.0, 0.2)
	state = State.STAGGER
	if _reactions.should_fall(damage, stats.health / max_health, _rng):
		_reactions.knock_down(damage, direction)
		_recent_hits = 0
		_cooldown = 0.3
		_set_plan(Plan.CIRCLE)
		return
	_timer = maxf(_reactions.hit(damage, direction), STAGGER_TIME)
	if _recent_hits >= HITS_TO_ARMOR:
		# Had enough of being pushed around: soak the next few and hit back.
		_armor_left = _timer + ARMOR_TIME
		_recent_hits = 0
		_cooldown = 0.0
		_haymaker = _rng.randf() < 0.5
		_say(armor_lines)
	else:
		# Smarting from it: sometimes gives himself room before going again.
		_set_plan(Plan.BACK_OFF if _rng.randf() < 0.5 else Plan.CIRCLE)
		if _rng.randf() < 0.25:
			_say(hurt_lines)


## Whether a blow going the way of `direction` would meet his arms.
func guards_against(attacker: Node3D, direction: Vector3) -> bool:
	if _cover_left <= 0.0 or state != State.FIGHT or not Defence.is_fighter(attacker):
		return false
	return _flat(direction).normalized().dot(-_model.global_basis.z) < -Defence.FACING


## True while blows go past him: slipping one.
func is_evading() -> bool:
	return state == State.DODGE


func slip(_attacker: Node3D) -> void:
	pass


## His punch met a perfect block: he's wide open.
func parried(_by: Node3D) -> void:
	if state == State.DOWN or Reactions.is_floored(self):
		return
	_stop_attack()
	velocity *= Vector3(0.2, 1.0, 0.2)
	_reactions.flinch(8.0, _model.global_basis.z)
	_reactions.stagger("stagger_back")
	state = State.STAGGER
	_timer = PARRIED_TIME
	_armor_left = 0.0
	_cooldown = 0.5
	_set_plan(Plan.CIRCLE)


## Whether `attacker`'s blow on `victim`, who hasn't noticed anything, came
## out of a crouch and from outside what they can see. Says so if it did.
static func struck_unseen(victim: Node3D, model: Node3D, attacker: Node3D) -> bool:
	if attacker == null or not attacker.has_method("is_sneak_attack") or not attacker.call("is_sneak_attack"):
		return false
	var to_attacker := _flat(attacker.global_position - victim.global_position).normalized()
	if to_attacker.dot(-model.global_basis.z) > 0.3:
		return false
	CombatText.popup(victim, "SNEAK ATTACK", Color(1.0, 0.75, 0.3), 0.9, 2.0)
	return true


## One of his own lot, who wouldn't mean it.
func _on_his_side(other: Node3D) -> bool:
	return other != null and other.get("faction") == faction


## Fights back against whoever hit him: a guard (anyone with `stats`) takes the
## player's place until the fight's over, or until the player hits him too. He
## sees off one before he starts on the next.
func _turn_on(attacker: Node3D) -> void:
	if attacker == null or attacker == _player:
		return
	if attacker == _quarry:
		_drop_rival()
		return
	if attacker.get("stats") is SurvivalStats and (_quarry == null or _rival_gone() or _player_stats.dead):
		_take_on(attacker)


## Puts `rival` in the player's place.
func _take_on(rival: Node3D) -> void:
	if _quarry == null:
		_quarry = _player
		_quarry_stats = _player_stats
	_player = rival
	_player_stats = rival.get("stats")
	_set_ray_exclude()


## Whoever he was fighting instead of the player has cleared off, or given in.
func _rival_gone() -> bool:
	if _quarry == null:
		return false
	return not is_instance_valid(_player) or not _player.is_visible_in_tree() or (_player.has_method("is_beaten") and _player.call("is_beaten"))


## Back to minding the player.
func _drop_rival() -> void:
	if _quarry == null:
		return
	_player = _quarry
	_player_stats = _quarry_stats
	_quarry = null
	_quarry_stats = null
	_set_ray_exclude()


func _set_ray_exclude() -> void:
	_ray_exclude = [get_rid()]
	if _player is CollisionObject3D:
		_ray_exclude.append((_player as CollisionObject3D).get_rid())


func _physics_process(delta: float) -> void:
	if _rival_gone() and not Reactions.is_floored(self):
		if state == State.DOWN:
			_drop_rival()
		else:
			_disengage()
	# Keeps his eyes on the player once he's after them.
	if _engaged and state != State.DOWN and _player != null:
		_model.look_at_point(_player.global_position + Vector3.UP * 1.6)
	else:
		_model.look_ahead()
	if state == State.DOWN:
		return  # Lies where he fell: no collision, so no physics either.
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	_since_hit += delta
	_armor_left = maxf(_armor_left - delta, 0.0)
	_cooldown = maxf(_cooldown - delta, 0.0)
	_cover_left = maxf(_cover_left - delta, 0.0) if state == State.FIGHT else 0.0
	if _cover:
		_cover.goal = 1.0 if _cover_left > 0.0 else 0.0
	_fists.wary = _engaged and state != State.CHASE
	_repath_in -= delta
	var wanted := Vector3.ZERO
	match state:
		State.LURK:
			wanted = _lurk()
		State.CHASE:
			wanted = _chase(delta)
		State.FIGHT:
			wanted = _fight(delta)
		State.DODGE:
			wanted = _dodge(delta)
		State.STAGGER:
			_timer -= delta
			if Reactions.is_floored(self):
				if _reactions.advance(delta):
					state = State.FIGHT
			elif _timer <= 0.0:
				state = State.FIGHT
		State.RETURN:
			wanted = _return_home(delta)
	wanted = _unstick(wanted, delta)
	if state == State.DODGE:
		# A dodge is a quick step, not a run-up.
		velocity.x = wanted.x
		velocity.z = wanted.z
	else:
		var accel := (GUARD_ACCELERATION if state == State.FIGHT else ACCELERATION) * maxf(wanted.length(), WALK_SPEED) * delta
		velocity.x = move_toward(velocity.x, wanted.x, accel)
		velocity.z = move_toward(velocity.z, wanted.z, accel)
	var push := _reactions.push(delta) + _fists.lunge + _give_room()
	velocity += push
	move_and_slide()
	velocity -= push
	_model.update_locomotion(Vector2(velocity.x, velocity.z).length(), is_on_floor(), RUN_CLIP_SPEED, velocity.y)


func _lurk() -> Vector3:
	if _walked_in():
		_start_chase()
	return Vector3.ZERO


## The player's in his ambush zone, and not creeping about unnoticed.
func _walked_in() -> bool:
	if not _player_alive() or not ambush_zone.has_point(_player.global_position):
		return false
	if not Crouch.is_crouching(_player):
		return true
	var to_player := _flat(_player.global_position - global_position)
	var distance := to_player.length()
	return distance < CREEP_NEAR or (distance < CREEP_AHEAD and to_player.normalized().dot(-_model.global_basis.z) > 0.3 and _can_see_player())


func _start_chase() -> void:
	_engage()
	state = State.CHASE
	_unseen = 0.0
	_say(ambush_lines)


## Running the player down.
func _chase(delta: float) -> Vector3:
	if not _check_chase(delta):
		return Vector3.ZERO
	var to_player := _flat(_player.global_position - global_position)
	if to_player.length() <= RUSH_RANGE and _can_see_player():
		state = State.FIGHT
		# Arriving at a run, he goes straight in.
		_set_plan(Plan.RUSH)
		_cooldown = 0.0
		return to_player.normalized() * RUN_SPEED
	var heading := _path_direction(_player.global_position)
	if heading != Vector3.ZERO:
		_model.face_direction(heading, delta)
	return heading * RUN_SPEED


func _fight(delta: float) -> Vector3:
	if not _check_chase(delta):
		return Vector3.ZERO
	var to_player := _flat(_player.global_position - global_position)
	var distance := to_player.length()
	var facing := to_player.normalized() if distance > 0.01 else -global_basis.z
	if not _fists.is_swinging():
		_model.face_direction(facing, delta)

	# Swinging: keep at it, and ask for the next one if there's more to come.
	if _fists.is_swinging():
		if _follow_ups > 0 and _fists.chains_in() < 0.1:
			_follow_ups -= 1
			if distance > PUNCH_RANGE + STEP_THROUGH:
				_follow_ups = 0
			else:
				_fists.punch(facing)
		return facing * 0.3
	# Covered up, or busy telling you to come and get it.
	if _cover_left > 0.0:
		_covering = true
		return Vector3.ZERO
	if _covering:
		# Straight out from behind his arms with one of his own.
		_covering = false
		_counter = true
		_cooldown = 0.0
		_haymaker = false
		_opener = ""
		_punch_range = PUNCH_RANGE
		_set_plan(Plan.RUSH)
	if _beckoning > 0.0:
		_beckoning -= delta
		if distance > TOO_CLOSE + 0.5:
			return Vector3.ZERO
		_beckoning = 0.0
	if _fists.damage_scale != damage_scale:
		_fists.damage_scale = damage_scale  # The haymaker's done.
	# Winding up: plant the feet (or keep coming, out of a rush), then let fly.
	if _windup >= 0.0:
		_windup -= delta
		if _windup < 0.0:
			if distance > _punch_range + (HAYMAKER_CHASE if _haymaker else STEP_THROUGH):
				_set_plan(Plan.RUSH)  # They've stepped off: after them.
			else:
				_throw(facing)
		if distance > _punch_range:
			return facing * STEP_IN_SPEED
		return Vector3.ZERO

	# Lost sight of them round a corner, or they've run: go after them.
	if distance > RUSH_RANGE + 1.5 or not _can_see_player():
		state = State.CHASE
		return _path_direction(_player.global_position) * RUN_SPEED

	_plan_time -= delta
	_taunt(delta)
	match _plan:
		Plan.RUSH:
			if distance <= _punch_range:
				_windup = HAYMAKER_WINDUP if _haymaker else (0.02 if _counter else RUSH_WINDUP)
				if _haymaker:
					_say(haymaker_lines)
				_counter = false
				return Vector3.ZERO
			if _plan_time <= 0.0:
				_set_plan(Plan.CIRCLE)  # Couldn't get there; reset.
			return _clear(_path_direction(_player.global_position), facing) * (RUSH_SPEED if distance > STEP_IN_RANGE else STEP_IN_SPEED)
		Plan.FEINT:
			# Darts in to draw a swing, then hops back out.
			if distance <= PUNCH_RANGE + 0.5 or _plan_time <= 0.0:
				_set_plan(Plan.BACK_OFF)
			return facing * STEP_IN_SPEED
		Plan.BACK_OFF:
			if distance >= SPACING or _plan_time <= 0.0:
				_set_plan(Plan.CIRCLE)
			return _clear(-facing, facing) * BACK_OFF_SPEED
	# Circling: hold just out of reach, sidestepping, until there's an opening.
	if _cooldown <= 0.0 and distance <= RUSH_RANGE and not stats.exhausted and stats.stamina > Fists.MOVES["punch_jab"]["stamina"] * 2.0:
		_choose_attack()
		return Vector3.ZERO
	return _circle(facing, distance, delta)


## Picks how to go in: a plain rush, a feint, or a big haymaker.
func _choose_attack() -> void:
	if _rng.randf() < FEINT_CHANCE:
		_set_plan(Plan.FEINT)
		_cooldown = 0.4
		return
	var guarding: bool = _player.has_method("is_blocking") and _player.call("is_blocking")
	_haymaker = _haymaker or _rng.randf() < (GUARD_HAYMAKER_CHANCE if guarding else HAYMAKER_CHANCE)
	_opener = "kick_front" if not _haymaker and _kicks and _rng.randf() < KICK_CHANCE else ""
	_punch_range = KICK_RANGE if _opener != "" else PUNCH_RANGE
	_set_plan(Plan.RUSH)


func _throw(facing: Vector3) -> void:
	var landed := false
	if _haymaker:
		_fists.damage_scale = damage_scale * HAYMAKER_POWER
		landed = _fists.punch(facing, "punch_haymaker")
		_follow_ups = 0
	else:
		landed = _fists.punch(facing, _opener)
		_follow_ups = 0
		if landed and _opener == "" and _rng.randf() < COMBO_CHANCE:
			_follow_ups = 2 if _rng.randf() < THIRD_CHANCE else 1
	_haymaker = false
	_opener = ""
	_punch_range = PUNCH_RANGE
	var pressing := _pressing()
	_cooldown = _rng.randf_range(COOLDOWN_MIN, COOLDOWN_MAX) * (0.5 if pressing else 1.0)
	# Hit and run, unless they're on the ropes.
	_set_plan(Plan.CIRCLE if pressing else Plan.BACK_OFF)


## Nobody stands inside anybody else: too close, and he's shoved off them, on
## top of not pressing any further in.
func _give_room() -> Vector3:
	if not _engaged or not is_instance_valid(_player) or Reactions.is_floored(self) or Reactions.is_floored(_player):
		return Vector3.ZERO
	var away := _flat(global_position - _player.global_position)
	var gap := away.length()
	if gap >= ELBOW_ROOM or gap < 0.001 or absf(global_position.y - _player.global_position.y) > 1.5:
		return Vector3.ZERO
	away /= gap
	var into := velocity.dot(-away) + _fists.lunge.dot(-away)
	return away * (maxf(into, 0.0) + (ELBOW_ROOM - gap) * 8.0)


## Moves round the player at SPACING, changing direction now and then and
## whenever a wall is in the way.
func _circle(facing: Vector3, distance: float, delta: float) -> Vector3:
	_circle_flip -= delta
	if _circle_flip <= 0.0:
		_circle_flip = _rng.randf_range(0.8, 2.0)
		if _rng.randf() < 0.45:
			_circle_dir = -_circle_dir
	var side := facing.cross(Vector3.UP) * _circle_dir
	if _room(side, 1.0) < 0.9:
		_circle_dir = -_circle_dir
		side = -side
		_circle_flip = _rng.randf_range(0.8, 1.6)
	if distance < TOO_CLOSE:
		return _clear(-facing, side) * WALK_SPEED
	# Pull in or ease out towards the ring (a tighter one when pressing).
	var spacing := SPACING * (0.75 if _pressing() else 1.0)
	var radial := clampf((distance - spacing) * 1.5, -1.0, 1.0)
	var move := side + facing * radial
	if move.length_squared() < 0.0001:
		return Vector3.ZERO
	return _clear(move.normalized(), side) * CIRCLE_SPEED


## He's after blood: the player's hurt, out of breath or just took a beating.
func _pressing() -> bool:
	if _player_stats == null:
		return false
	return _player_stats.exhausted or _player_stats.stamina < 25.0 or _player_stats.health < 35.0 or _armor_left > 0.0


func _taunt(delta: float) -> void:
	_taunt_in -= delta
	if _taunt_in <= 0.0:
		_taunt_in = _rng.randf_range(6.0, 11.0)
		if _rng.randf() < 0.6:
			_say(taunt_lines)
			var gap := _flat(_player.global_position - global_position).length()
			if _rng.randf() < BECKON_CHANCE and gap > SPACING * 0.9 and _plan == Plan.CIRCLE:
				_beckoning = 2.6 / BECKON_PLAYBACK
				_model.play_action("taunt" if _rng.randf() < 0.5 else "taunt_2", BECKON_PLAYBACK)


func _set_plan(plan: Plan) -> void:
	_plan = plan
	match plan:
		Plan.RUSH:
			_plan_time = 1.4
		Plan.FEINT:
			_plan_time = 0.5
		Plan.BACK_OFF:
			_plan_time = _rng.randf_range(0.4, 0.8)
		_:
			_plan_time = 0.0


## The player's started a swing (each punch of a combo). If he's close enough
## to be hit and isn't committed to a punch of his own, he may slip it.
func _on_player_swung(move: String) -> void:
	if state != State.FIGHT or _fists.is_swinging() or _player == null or _quarry != null:
		return
	var to_player := _flat(_player.global_position - global_position)
	if to_player.length() > PUNCH_RANGE + 0.9:
		return
	var chance := DODGE_CHANCE
	if move != Fists.COMBO[0]:
		chance *= FOLLOW_UP_DODGE_FACTOR
	if _windup >= 0.0:
		chance *= 0.5  # Caught setting his feet.
	if stats.stamina < DODGE_STAMINA * 2.0:
		chance *= 0.3
	if _rng.randf() >= Luck.bad(chance):
		return
	var facing := to_player.normalized()
	_beckoning = 0.0
	if _cover_left > 0.0 or _rng.randf() < COVER_SHARE:
		_windup = -1.0
		_cover_left = COVER_TIME
		return
	var dir := _pick_dodge(facing)
	if dir == Vector3.ZERO or not stats.use_stamina(DODGE_STAMINA):
		return
	_windup = -1.0
	_haymaker = false
	_dodge_dir = dir
	_timer = DODGE_TIME
	state = State.DODGE
	_model.play_action("slip_right" if dir.dot(facing.cross(Vector3.UP)) > 0.0 else "slip_left", SLIP_PLAYBACK)


## A slip to one side and a little back, towards whichever side has room;
## straight back if both sides are walled in. Zero when he's cornered.
func _pick_dodge(facing: Vector3) -> Vector3:
	var side := facing.cross(Vector3.UP) * (1.0 if _rng.randf() < 0.5 else -1.0)
	var need := DODGE_SPEED * DODGE_TIME + 0.2
	for option: Vector3 in [side, -side]:
		var dir := (option - facing * 0.5).normalized()
		if _room(dir, need) >= need:
			return dir
	if _room(-facing, need) >= need:
		return -facing
	return Vector3.ZERO


func _dodge(delta: float) -> Vector3:
	_timer -= delta
	if _player != null:
		_model.face_direction(_flat(_player.global_position - global_position).normalized(), delta)
	if _timer <= 0.0:
		state = State.FIGHT
		# Straight back in while they're over-extended.
		_counter = true
		_cooldown = 0.0
		_set_plan(Plan.RUSH)
		if _rng.randf() < 0.3:
			_say(dodge_lines)
		return Vector3.ZERO
	return _dodge_dir * DODGE_SPEED * clampf(_timer / DODGE_TIME + 0.4, 0.0, 1.0)


func _return_home(delta: float) -> Vector3:
	if _walked_in():
		_start_chase()
		return Vector3.ZERO
	var to_home := _flat(home - global_position)
	if to_home.length() < 0.3:
		state = State.LURK
		_model.snap_facing(lurk_facing)
		return Vector3.ZERO
	var heading := _path_direction(home)
	if heading != Vector3.ZERO:
		_model.face_direction(heading, delta)
	return heading * WALK_SPEED


## True if the fight is still on. Otherwise ends it and heads home.
func _check_chase(delta: float) -> bool:
	if not _player_alive():
		if _player_stats and _player_stats.dead:
			_say(win_lines)
		_disengage()
		return false
	_unseen = 0.0 if _can_see_player() else _unseen + delta
	if _flat(_player.global_position - home).length() > LEASH or _unseen > LOST_TIME:
		_say(give_up_lines)
		_disengage()
		return false
	return true


func _engage() -> void:
	if not _engaged:
		_engaged = true
		engaged_changed.emit(true)
		health_changed.emit(stats.health, max_health)
	_taunt_in = _rng.randf_range(4.0, 7.0)


func _disengage() -> void:
	state = State.RETURN
	_stop_attack()
	_drop_rival()
	_counter = false
	if _engaged:
		_engaged = false
		engaged_changed.emit(false)
	# Back home, he patches himself up.
	if not stats.dead:
		stats.health = max_health
		health_changed.emit(stats.health, max_health)


func _stop_attack() -> void:
	_fists.cancel()
	_fists.damage_scale = damage_scale
	_windup = -1.0
	_follow_ups = 0
	_cover_left = 0.0
	_covering = false
	_beckoning = 0.0
	_haymaker = false


func _on_died() -> void:
	state = State.DOWN
	_drop_rival()
	_stop_attack()
	_reactions.die(_last_damage, _last_way)
	_vocals.death()
	CombatText.popup(self, "KO", Color(1.0, 0.3, 0.2), 1.5)
	_body.active = true
	set_meta("died_at", Time.get_ticks_msec())
	add_to_group(BODY_GROUP)
	remove_from_group(GameMusic.ENEMY_GROUP)
	defeated.emit()
	if _engaged:
		_engaged = false
		engaged_changed.emit(false)


# --- Once he's dead (RecyclerCrew) ---------------------------------------------

## Where the body lies: under the hips of the fallen model.
func body_position() -> Vector3:
	var at := _body.marker_position()
	at.y = global_position.y
	return at


## His own navigation map, which covers his patch and no more.
func navigation_map() -> RID:
	return _nav_map


## Bagged and loaded on the Recycler Crew's cart: gone from the floor for
## good, with whatever was still on him.
func cart_away() -> void:
	remove_from_group(BODY_GROUP)
	_carted = true
	_body.active = false
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED
	carted_away.emit()


# --- Saves (SaveGame) -----------------------------------------------------------

## Whoever this is, by the name whoever posted him gave him.
func save_key() -> String:
	return "enemy:" + name


## Only once he's dead: until then he's at home and in one piece, as you
## can't save in the middle of a fight.
func save_state() -> Dictionary:
	if state != State.DOWN:
		return {}
	if _carted:
		return {"carted": true}
	return {
		"carted": false, "position": global_position, "facing": _model.rotation.y,
		"contents": _body.contents.duplicate(), "worn": _body.equipment.save_state(), "searched": _body.searched,
		"wounds": Wounds.save_of(self), "lies": _reactions.save_state(),
	}


## Dead already: lying where he fell with whatever's left on him, or gone.
## The recyclers start their wait again.
func load_state(saved: Dictionary) -> void:
	state = State.DOWN
	stats.health = 0.0
	stats.dead = true
	$Collision.set_deferred("disabled", true)
	set_meta("xp_given", true)
	remove_from_group(GameMusic.ENEMY_GROUP)
	if saved.get("carted", false):
		cart_away()
		return
	global_position = saved["position"]
	_model.rotation.y = saved["facing"]
	_reactions.load_state(saved.get("lies", {}))
	_body.contents = (saved["contents"] as Dictionary).duplicate()
	_body.equipment.load_state(saved["worn"])
	_body.searched = saved["searched"]
	_body.active = true
	Wounds.load_onto(self, saved.get("wounds", []))
	set_meta("died_at", Time.get_ticks_msec())
	add_to_group(BODY_GROUP)


# --- Getting about ----------------------------------------------------------

## Which way to head (flat, unit) to get to `target` along his navigation
## mesh. Straight at it if there's no mesh yet or no path.
func _path_direction(target: Vector3) -> Vector3:
	var me := global_position
	if _nav_map.is_valid() and NavigationServer3D.map_get_iteration_id(_nav_map) > 0:
		if _repath_in <= 0.0 or _path_goal.distance_to(target) > 0.75 or _path_index >= _path.size():
			_path = NavigationServer3D.map_get_path(_nav_map, me, target, true)
			_path_index = 1 if _path.size() > 1 else 0
			_path_goal = target
			_repath_in = REPATH_TIME
		while _path_index < _path.size() - 1 and _flat(_path[_path_index] - me).length() < 0.5:
			_path_index += 1
		if _path_index < _path.size():
			var step := _flat(_path[_path_index] - me)
			if step.length_squared() > 0.0025:
				return step.normalized()
	var direct := _flat(target - me)
	return direct.normalized() if direct.length_squared() > 0.0001 else Vector3.ZERO


## Watches for running into something and making no headway; when that
## happens, steps off to the clearer side for a moment and finds a new path.
func _unstick(wanted: Vector3, delta: float) -> Vector3:
	if _unstick_left > 0.0:
		_unstick_left -= delta
		return _unstick_dir * WALK_SPEED * 1.3
	var trying := wanted.length() > 1.0 and state in [State.CHASE, State.FIGHT, State.RETURN] and not _fists.is_swinging()
	var moving := Vector2(velocity.x, velocity.z).length() > wanted.length() * 0.3
	_stuck_for = _stuck_for + delta if trying and not moving else 0.0
	if _stuck_for < STUCK_TIME:
		return wanted
	_stuck_for = 0.0
	var side := wanted.normalized().cross(Vector3.UP)
	_unstick_dir = (side if _room(side, 1.5) >= _room(-side, 1.5) else -side)
	_unstick_dir = (_unstick_dir - wanted.normalized() * 0.4).normalized()
	_unstick_left = UNSTICK_TIME
	_repath_in = 0.0
	return _unstick_dir * WALK_SPEED * 1.3


## `dir`, or if a wall is right there, `dir` slid along it (or `fallback`).
func _clear(dir: Vector3, fallback: Vector3) -> Vector3:
	if _room(dir, 0.8) >= 0.8:
		return dir
	var hit := _wall_normal(dir, 0.8)
	var slid := _flat(dir - hit * dir.dot(hit))
	if slid.length_squared() > 0.04 and _room(slid.normalized(), 0.8) >= 0.6:
		return slid.normalized()
	return fallback.normalized() if _room(fallback.normalized(), 0.8) >= 0.6 else Vector3.ZERO


## How far he could go along `dir` (flat, unit) before hitting the level,
## checked at knee and chest height from the edge of his body; at most `limit`.
func _room(dir: Vector3, limit: float) -> float:
	var best := limit
	for height: float in [0.35, 1.1]:
		var hit := _ray(dir, limit, height)
		if not hit.is_empty():
			best = minf(best, (hit["position"] as Vector3 - (global_position + Vector3.UP * height)).length() - 0.4)
	return maxf(best, 0.0)


func _wall_normal(dir: Vector3, limit: float) -> Vector3:
	var hit := _ray(dir, limit, 0.6)
	return _flat(hit["normal"]).normalized() if not hit.is_empty() else Vector3.ZERO


func _ray(dir: Vector3, limit: float, height: float) -> Dictionary:
	var from := global_position + Vector3.UP * height
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * (limit + 0.4), 1, _ray_exclude)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _can_see_player() -> bool:
	return _player != null and _can_see(_player)


## A clear line from his eyes to somebody's chest, through the level.
func _can_see(who: Node3D) -> bool:
	var from := global_position + Vector3.UP * 1.6
	var to := who.global_position + Vector3.UP * Crouch.sight_height(who, 1.2)
	var query := PhysicsRayQueryParameters3D.create(from, to, 1, _ray_exclude)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _player_alive() -> bool:
	return _player != null and _player_stats != null and not _player_stats.dead


func _say(lines: Array[String]) -> void:
	CombatText.say(self, lines[_rng.randi_range(0, lines.size() - 1)])


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

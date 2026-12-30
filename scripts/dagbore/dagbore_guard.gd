class_name DagboreGuard
extends SecurityOfficer
## Site Warden Harrow, the heavy on the door of the Dagbore Employment
## Centre by night (Warden Tull has the days, see GuardCast): a Wesland officer's build and fighting drill in Dagbore's own
## plate (SecurityArmour's "dagbore" livery), with a riot shield on his left
## arm (RiotShield, held up by ShieldArm) and a shock baton in his fist.
##
## He goes for any thug (Thug) who comes within WATCH_RANGE of his post where
## he can see them, whoever they're after, and beats them down: one of
## the NightProwlers walks past every curfew. The thug fights back (Thug._turn_on),
## not that it helps. Led away further than `leash` he gives up and walks
## back. People on somebody's door themselves (KingsEnforcer) he leaves be.
##
## Blows from in front stop dead on the shield. Picking a fight with him goes
## as it does with any SecurityOfficer: badly.
##
## Megablock._post_guards puts him at EmploymentCentre's guard post.

const WATCH_RANGE := 11.0
const WATCH_TIME := 0.3
const EYE_HEIGHT := 1.7
## What a swing takes off a thug, and how much of it is the shove.
const THUG_DAMAGE := 48.0
const THUG_SHOVE := 13.0
const JOLT_TIME := 0.8
## He runs at a thug further off than CHARGE_FROM.
const CHARGE_SPEED := 4.7
const CHARGE_FROM := 3.0
const STEP_IN_FROM := 1.4
## A blow from within this of straight ahead (cosine) meets the shield.
const SHIELD_COVER := 0.25
const SHIELD_SIZE := 1.1
const GIRTH := 0.55
## The shield swings aside for a blow in this long, and stays there this long
## after it, while his arm comes back.
const OPEN_TIME := 0.25
const OPEN_LINGER := 0.45
## How far aside it is as he closes in, so the baton swings past it as he runs.
const OPEN_RUNNING := 0.5
const EXAMINE_HIM := "A wall with a man in it. Blackened iron plate as thick as your thumb, edged in bronze, and a pair of bull's horns bolted to the helmet. The shield comes up to his chin and has teeth marks in the rim. Whoever Dagbore are expecting, they aren't expecting them to be polite."

const SPOT_LINES: Array[String] = ["You. Thug. Wrong window.", "Not on my doorstep.", "Company ground. Come here.", "Oh, good."]
const DOWN_LINES: Array[String] = ["Next.", "Sweep that up.", "Fire waits for no man.", "And stay off the step."]
const LOST_LINES: Array[String] = ["Run, then.", "Not worth the walk."]

## So a thug has somebody to fight back at (Thug._turn_on). His health is
## SecurityOfficer's `_health`; this only says he's alive and in good wind.
var stats: SurvivalStats

var _watch := 0.0
var _shield: RiotShield
var _arm: ShieldArm
var _open_left := 0.0
var _clang: AudioStreamPlayer3D


func _init() -> void:
	super._init()
	npc_id = "dagbore_guard"
	display_name = "Warden Harrow"
	role = "Dagbore site guard"
	dialogue_id = "dagbore_guard"
	faction = "dagbore"
	idle = "Idle_Tough"
	voice = {"pitch": 68.0, "vowels": "oua", "rasp": 0.65, "rate": 0.75}
	look["height"] = 1.15
	look["build"] = 1.36
	look["top"] = Color(0.13, 0.12, 0.11)
	# Whatever shows between the plates is undersuit, not skin.
	look["skin"] = Color(0.07, 0.065, 0.06)
	livery = "dagbore"
	examine = EXAMINE_HIM
	level = 24
	leash = 18.0
	baton_color = Color(1.0, 0.44, 0.1)
	baton_glow = 1.1
	draw_lines = ["Your funeral. I'll dock you for it.", "Right. Shield's been bored.", "Big mistake. Little you."]
	shrug_lines = ["That's the shield. I'm behind it.", "Mind the paintwork.", "Ow. No, wait. No."]
	strike_lines = ["Down.", "Sit.", "Clocked off."]
	ko_lines = ["Sleep it off. You'll be billed.", "And that's a dockage."]
	give_up_lines = LOST_LINES


func _ready() -> void:
	stats = SurvivalStats.new()
	stats.name = "Stats"
	stats.has_needs = false
	add_child(stats)
	super._ready()
	# As wide as his shield, so nobody ends up inside it.
	for child in get_children():
		var shape := child as CollisionShape3D
		if shape and shape.shape is CapsuleShape3D:
			(shape.shape as CapsuleShape3D).radius = GIRTH
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	var grip := GripModifier.new()
	grip.name = "GripL"
	skeleton.add_child(grip)
	grip.setup(skeleton, "l")
	_shield = RiotShield.new()
	_shield.name = "RiotShield"
	_shield.top_level = true
	add_child(_shield)
	_arm = ShieldArm.new()
	_arm.name = "ShieldArm"
	skeleton.add_child(_arm)
	_arm.held.connect(func(at: Transform3D) -> void: _shield.global_transform = at.scaled_local(Vector3.ONE * SHIELD_SIZE))
	_clang = AudioStreamPlayer3D.new()
	_clang.name = "Clang"
	_clang.stream = CombatSounds.weapon_hit("heavy")
	_clang.bus = &"SFX"
	_clang.unit_size = 3.0
	_clang.max_distance = 25.0
	_clang.position.y = 1.3
	add_child(_clang)
	_draw_baton(false)


func _process(delta: float) -> void:
	super._process(delta)
	if _arm:
		_arm.raise = move_toward(_arm.raise, 1.0 if _fight != Fight.NONE and _fight != Fight.RETURN else 0.0, delta * 4.0)
		if _fight == Fight.WINDUP or _fight == Fight.SWING:
			_open_left = OPEN_LINGER
		else:
			_open_left -= delta
		_arm.open = move_toward(_arm.open, 1.0 if _open_left > 0.0 else (OPEN_RUNNING if _fight == Fight.CLOSE_IN else 0.0), delta / OPEN_TIME)


func _physics_process(delta: float) -> void:
	_watch -= delta
	if _watch <= 0.0:
		_watch = WATCH_TIME
		_look_out()
	super._physics_process(delta)


## Goes for the nearest thug in sight of his post, unless he's busy.
func _look_out() -> void:
	if in_conversation or _knocked_out or (_fight != Fight.NONE and _fight != Fight.RETURN):
		return
	var post := global_position if _fight == Fight.NONE else _post
	var nearest: Thug = null
	var nearest_distance := WATCH_RANGE
	for node in get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		var thug := node as Thug
		if thug == null or thug is KingsEnforcer or thug.state == Thug.State.DOWN or not thug.is_visible_in_tree():
			continue
		var away := thug.global_position - post
		if absf(away.y) > 2.0 or Vector2(away.x, away.z).length() > nearest_distance or not _sees(thug):
			continue
		nearest = thug
		nearest_distance = Vector2(away.x, away.z).length()
	if nearest:
		start_fight(nearest)


func _sees(thug: Thug) -> bool:
	var exclude: Array[RID] = [get_rid()]
	var player := get_tree().get_first_node_in_group(PLAYER_GROUP) as CollisionObject3D
	if player:
		exclude.append(player.get_rid())
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * EYE_HEIGHT, thug.global_position + Vector3.UP * 1.3, 1, exclude)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func start_fight(foe: Node3D) -> void:
	var lines := draw_lines
	if foe is Thug:
		draw_lines = SPOT_LINES
	super.start_fight(foe)
	draw_lines = lines


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	var facing := -model.global_basis.z
	facing.y = 0.0
	direction.y = 0.0
	if facing.normalized().dot(-direction.normalized()) < SHIELD_COVER:
		super.take_hit(damage, attacker, direction)
		return
	_clang.play()
	CombatText.popup(self, "BLOCKED", Color(0.9, 0.66, 0.36), 0.8, 2.1)
	if attacker and (_fight == Fight.NONE or _fight == Fight.RETURN):
		start_fight(attacker)
	elif _rng.randf() < 0.2:
		_say(shrug_lines)


func _foe_gone() -> bool:
	# (He's told so by _strike when it's his doing.)
	return super._foe_gone() or not _foe.is_visible_in_tree()


func _strike(to_foe: Vector3) -> void:
	var thug := _foe as Thug if is_instance_valid(_foe) else null
	if thug == null:
		super._strike(to_foe)
		return
	var facing := -model.global_basis.z
	facing.y = 0.0
	if thug.state == Thug.State.DOWN or to_foe.length() > HIT_REACH or facing.normalized().dot(to_foe.normalized()) < 0.3:
		return
	_crack.stream = ShockSounds.zap()
	_crack.play()
	_clang.play()
	_sparks.restart()
	# The charge first, then the shove; only the shove knocks him about.
	thug.stats.damage(THUG_DAMAGE - THUG_SHOVE)
	Wounds.mark(thug, THUG_DAMAGE - THUG_SHOVE, self, to_foe.normalized(), "burn")
	if not thug.stats.dead:
		thug.take_hit(THUG_SHOVE, self, to_foe.normalized())
	ShockJolt.play(thug, baton_color, JOLT_TIME)
	if thug.stats.dead:
		_say(DOWN_LINES)
		_holster()
		_foe = null
		_action = ""
		_fight = Fight.RETURN
	elif _rng.randf() < 0.4:
		_say(strike_lines)


func _close_speed(distance: float) -> float:
	return CHARGE_SPEED if _foe is Thug and distance > CHARGE_FROM else super._close_speed(distance)


## A thug walking past doesn't stop to be hit, so he keeps up with him.
func _step_in(distance: float) -> float:
	return clampf((distance - STEP_IN_FROM) * 6.0, 0.0, CHARGE_SPEED) if _foe is Thug else 0.0


## Round the pillars and barrows by the townsfolk's navigation mesh, or
## straight there when it's close.
func _heading(point: Vector3) -> Vector3:
	var direct := super._heading(point)
	if global_position.distance_to(point) < 2.5:
		return direct
	if agent.target_position.distance_to(point) > 0.5:
		agent.target_position = point
	var next := agent.get_next_path_position() - global_position
	next.y = 0.0
	return next.normalized() if next.length_squared() > 0.01 and not agent.is_navigation_finished() else direct


## The baton never leaves his fist; drawing it only sets it alight.
func _draw_baton(out: bool) -> void:
	super._draw_baton(out)
	if _baton == null:
		return
	_baton.visible = true
	_grip.active = true
	_baton_light.visible = out
	var holstered := model.find_child(SecurityArmour.HOLSTER, true, false) as Node3D
	if holstered:
		holstered.visible = false

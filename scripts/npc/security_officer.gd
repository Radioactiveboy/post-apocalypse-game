class_name SecurityOfficer
extends Npc
## A Wesland security officer: a big man in thick orange plate and a visored
## helmet (SecurityArmour), standing his post. He doesn't wander; he stands
## where he is put, hands behind his back, and watches whoever comes near.
##
## Press the interact key on him for a menu (NpcActionMenu): talk to him (a
## few curt words about the Terminus), examine him, or pick a fight.
##
## Picking a fight (or just punching him) is a very bad idea, for now: he
## draws a shock baton that crackles with electric light, walks you down and
## lays into you. Your fists barely mark his plate (FIST_SHARE of each blow
## gets through, and he doesn't even flinch); his baton stuns you on the
## first hit and knocks you out on the next. Knocked out, you come to where
## you fell with a little health and everything you had, and he's back at his
## post. Run far enough and he lets you go.
##
## Drop scenes/npc/security_officer.tscn anywhere, or let Megablock spawn one
## at each Marker3D in the GUARD_POST_GROUP group (meta "face": a point to
## look towards).

enum Fight { NONE, DRAW, CLOSE_IN, WINDUP, SWING, RECOVER, RETURN }

const GUARD_POST_GROUP := "guard_post"
const EXAMINE := "A slab of a man sealed in thick orange plate, WESLAND and his badge number sprayed across it. Behind the mirrored visor a sight sweeps slowly back and forth. A shock baton hangs at his hip, humming faintly. You'd need a lot more than your fists."

## Health he has, and the share of each punch that gets through his plate.
const LEVEL := 25
const MAX_HEALTH := 1000.0
const FIST_SHARE := 0.03
## The rubber seal at his neck is the one place there isn't any.
const THROAT_SHARE := 0.15
## His baton: damage of the first blow (which also stuns) and how long the
## stun locks you up; any blow that would finish you knocks you out instead.
const BATON_DAMAGE := 70.0
const STUN_TIME := 1.1
## How much of the blow is passed on as a hit (for the flinch and shove,
## which scale with it); the rest of the damage is the shock.
const FLINCH_DAMAGE := 12.0
## Heavy, but steady: slower than your sprint, so you can get away.
const CLOSE_SPEED := 3.2
const STRIKE_RANGE := 1.7
## How far the blow reaches when it lands (centre to centre).
const HIT_REACH := 2.2
const WINDUP_TIME := 0.35
## His swings, by turns: the cleaver's one-handed cuts (see Weapons), across
## and then down. "impact" and "length" are seconds into the clip.
const SWINGS := {
	"swing": {"clip": "cleaver_hack", "impact": 0.34, "length": 0.85},
	"chop": {"clip": "cleaver_chop", "impact": 0.46, "length": 0.95},
}
const SWING_SPEED := 1.1
const RECOVER_TIME := 0.7
const DRAW_TIME := 0.9
## He gives up once you're this far from his post.
const LEASH := 14.0
## How long you're out for.
const KO_TIME := 2.8
## Health you come to with.
const WAKE_HEALTH := 12.0

const DRAW_LINES: Array[String] = ["Bad choice, citizen.", "Wrong door to knock on.", "Resisting. Noted."]
const SHRUG_LINES: Array[String] = ["Was that meant to hurt?", "You'll break your hand.", "Done yet?", "..."]
const STRIKE_LINES: Array[String] = ["Down.", "Compliance.", "Stay down."]
const KO_LINES: Array[String] = ["Stay down, citizen.", "Next time, the cells.", "Wesland thanks you for your cooperation."]
const GIVE_UP_LINES: Array[String] = ["And stay out.", "Run along."]

## What a different company's guard changes (DagboreGuard), before he's added.
var livery := "wesland"
var examine := EXAMINE
var level := LEVEL
var leash := LEASH
var baton_color := Color(0.45, 0.72, 1.0)
## How bright its coils are.
var baton_glow := 3.0
var draw_lines := DRAW_LINES
var shrug_lines := SHRUG_LINES
var strike_lines := STRIKE_LINES
var ko_lines := KO_LINES
var give_up_lines := GIVE_UP_LINES

var _fight := Fight.NONE
## The baton is out and live.
var _drawn := false
var _timer := 0.0
var _hit_done := false
var _foe: Node3D
var _post := Vector3.ZERO
var _post_face := Vector3.INF
var _health := MAX_HEALTH
var _baton: Node3D
## Closes his fist round it while it's drawn.
var _grip: GripModifier
## The swing he's on (a key of SWINGS); the first goes across.
var _swing := "chop"
var _baton_light: OmniLight3D
var _sparks: CPUParticles3D
var _hum: AudioStreamPlayer3D
var _crack: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()
## Still to walk through, going on or off shift (GuardRota), and whether it's
## straight there or by the townsfolk's navigation.
var _legs: Array[Vector3] = []
var _direct := false
var _note := ""
## True while the player is out cold (KO_TIME and the fades round it).
var _knocked_out := false


func _init() -> void:
	npc_id = "wesland_guard"
	display_name = "Officer Vosk"
	role = "Wesland security officer"
	dialogue_id = "wesland_guard"
	faction = "wesland"
	idle = "Idle_Hands_Behind"
	anchored = true
	# A deep, gravelly voice, slow and clipped through the helmet.
	voice = {"pitch": 76.0, "vowels": "aou", "rasp": 0.55, "rate": 0.8}
	look = {
		# Big: a head taller and much broader than anyone else in the atrium.
		"height": 1.13, "build": 1.3, "body": BodyShape.NONE,  # The plates are cut to it.
		"outfit": ["male_worksuit01", "rehmanpolanski_viking_boots", "toigo_gloves_short"],
		"top": Color(0.17, 0.17, 0.19), "boots": Color(0.3, 0.29, 0.28), "wraps": Color(0.22, 0.22, 0.22),
		"bald": true,
	}


func _ready() -> void:
	super._ready()
	_rng.randomize()
	SecurityArmour.apply(model, livery)
	model.add_clip_library(Weapons.CLIPS_PATH, "weapons")
	for key: String in SWINGS:
		model.add_action(key, [SWINGS[key]["clip"]])
	_build_baton()


func examine_text() -> String:
	return examine


## For Nameplates.
func nameplate_info() -> Dictionary:
	var info := super.nameplate_info()
	if _note != "":
		info["detail"] = _note
	info.merge({"fighting": _fight != Fight.NONE and _fight != Fight.RETURN, "after_you": is_engaged(), "health": _health / MAX_HEALTH, "level": level}, true)
	return info


func is_fighting() -> bool:
	return _fight != Fight.NONE


## True while he's after you: not when it's somebody else he's fighting, nor
## on the way back to his post. Saving waits for this (SaveGame).
func is_engaged() -> bool:
	return _fight != Fight.NONE and _fight != Fight.RETURN and is_instance_valid(_foe) and _foe.is_in_group(PLAYER_GROUP)


## Starts a fight with `foe` (the player): he draws his baton and comes for
## them.
func start_fight(foe: Node3D) -> void:
	if _fight != Fight.NONE and _fight != Fight.RETURN:
		return
	if _fight == Fight.NONE:
		_post = global_position
		_post_face = _face_point
	_foe = foe
	anchored = false
	collision_mask = 1
	_fight = Fight.DRAW
	_timer = DRAW_TIME
	play_action("interact")
	_say(draw_lines)


## A punch (or anything else) landing on him. Barely scratches the plate,
## and starts a fight if there wasn't one.
func take_hit(damage: float, attacker: Node3D, _direction: Vector3) -> void:
	var through := damage * (THROAT_SHARE if HitZones.struck == HitZones.THROAT else FIST_SHARE)
	_health = maxf(_health - through, 1.0)
	CombatText.popup(self, "%d" % roundi(through), Color(0.7, 0.7, 0.72), 1.0, 2.1)
	if _fight == Fight.NONE or _fight == Fight.RETURN:
		if attacker:
			start_fight(attacker)
	elif _rng.randf() < 0.3:
		_say(shrug_lines)


func _physics_process(delta: float) -> void:
	if _fight == Fight.NONE:
		if not _legs.is_empty() and _walk_on(delta):
			return
		super._physics_process(delta)
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	var wanted := Vector3.ZERO
	var to_foe := Vector3.ZERO
	if is_instance_valid(_foe):
		to_foe = _foe.global_position - global_position
		to_foe.y = 0.0
	_timer -= delta
	match _fight:
		Fight.DRAW:
			_face_toward(to_foe, delta)
			if _timer <= DRAW_TIME - 0.45 and not _drawn:
				_draw_baton(true)
			if _timer <= 0.0:
				_fight = Fight.CLOSE_IN
		Fight.CLOSE_IN:
			if _foe_gone():
				_give_up()
			elif to_foe.length() <= STRIKE_RANGE:
				_fight = Fight.WINDUP
				_timer = WINDUP_TIME
				_crack.stream = ShockSounds.ignite()
				_crack.play()
			else:
				var heading := _heading(_foe.global_position)
				wanted = heading * _close_speed(to_foe.length())
				_face_toward(heading, delta)
		Fight.WINDUP:
			_face_toward(to_foe, delta)
			wanted = to_foe.normalized() * _step_in(to_foe.length())
			if _timer <= 0.0:
				_fight = Fight.SWING
				_swing = "chop" if _swing == "swing" else "swing"
				_timer = SWINGS[_swing]["length"] / SWING_SPEED
				_hit_done = false
				_action = _swing
				model.play_action(_action, SWING_SPEED)
		Fight.SWING:
			if not _hit_done:
				wanted = to_foe.normalized() * _step_in(to_foe.length())
			if not _hit_done and _timer <= (SWINGS[_swing]["length"] - SWINGS[_swing]["impact"]) / SWING_SPEED:
				_hit_done = true
				_strike(to_foe)
			if _timer <= 0.0:
				_action = ""
				_fight = Fight.RECOVER
				_timer = RECOVER_TIME
		Fight.RECOVER:
			_face_toward(to_foe, delta)
			if _timer <= 0.0:
				_fight = Fight.CLOSE_IN
		Fight.RETURN:
			var home := _post - global_position
			home.y = 0.0
			if home.length() < 0.15:
				_stand_post()
			else:
				var heading := _heading(_post)
				wanted = heading * minf(WALK_SPEED, home.length() * 4.0)
				_face_toward(heading, delta)
	velocity.x = move_toward(velocity.x, wanted.x, ACCELERATION * 2.0 * delta)
	velocity.z = move_toward(velocity.z, wanted.z, ACCELERATION * 2.0 * delta)
	move_and_slide()
	_look_at_player()
	if _action != "" and not model.is_action_done():
		return
	_action = ""
	model.update_locomotion(Vector3(velocity.x, 0.0, velocity.z).length(), true, RUN_SPEED)


func _process(delta: float) -> void:
	super._process(delta)
	if _baton != null and _drawn:
		# The charge flickers and spits.
		_baton_light.light_energy = _rng.randf_range(0.6, 2.4) if _rng.randf() < 0.35 else _baton_light.light_energy
		if _rng.randf() < delta * 3.0:
			_sparks.restart()


## Which way to walk (flat, unit) to get to `point`: straight at it.
func _heading(point: Vector3) -> Vector3:
	var to := point - global_position
	to.y = 0.0
	return to.normalized()


## How fast he follows a foe who's `distance` off and moving away as he swings.
## He stands and swings: a step back is how you get out of it.
func _step_in(_distance: float) -> float:
	return 0.0


## How fast he comes at someone `_distance` metres off.
func _close_speed(_distance: float) -> float:
	return CLOSE_SPEED


func _face_toward(direction: Vector3, delta: float) -> void:
	if direction.length_squared() > 0.01:
		model.face_direction(direction, delta * 1.4)


func _foe_gone() -> bool:
	if not is_instance_valid(_foe):
		return true
	var stats: SurvivalStats = _foe.get("stats")
	if stats and stats.dead:
		return true
	return _foe.global_position.distance_to(_post) > leash


## The baton comes down: if they're still in front of him and in reach, it
## lands. A blow that would finish them knocks them out instead.
func _strike(to_foe: Vector3) -> void:
	if not is_instance_valid(_foe) or to_foe.length() > HIT_REACH:
		return
	var facing := -model.global_basis.z
	facing.y = 0.0
	if facing.normalized().dot(to_foe.normalized()) < 0.3:
		return
	if _foe.has_method("is_evading") and _foe.call("is_evading"):
		_foe.call("slip", self)
		return
	var stats: SurvivalStats = _foe.get("stats")
	if stats == null:
		return
	_crack.stream = ShockSounds.zap()
	_crack.play()
	_sparks.restart()
	var knockout := stats.health - BATON_DAMAGE <= 0.0
	var damage := minf(BATON_DAMAGE, stats.health - 1.0)
	# The flinch and shove of an ordinary blow; the rest is the charge.
	var blow := minf(FLINCH_DAMAGE, damage)
	if _foe.has_method("take_hit"):
		Wounds.strike(_foe, blow, self, to_foe.normalized(), "burn")
	stats.damage(damage - blow)
	ShockJolt.play(_foe, baton_color, STUN_TIME)
	if knockout:
		_knock_out()
	else:
		_say(strike_lines)
		_stun(STUN_TIME)


## Locks the player up for a moment, twitching with the charge.
func _stun(seconds: float) -> void:
	var foe := _foe
	if foe == null or foe.get("input_locked") == true:
		return
	foe.set("input_locked", true)
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if is_instance_valid(foe) and not _knocked_out:
			foe.set("input_locked", false))


## Lights out: a white flash, black, then they come to where they fell with a
## little health and he's back on his post.
func _knock_out() -> void:
	var foe := _foe
	_say(ko_lines)
	_knocked_out = true
	foe.set("input_locked", true)
	if foe.has_method("go_down"):
		# After the blow that did it has had its flinch.
		foe.call_deferred("go_down")
	var layer := CanvasLayer.new()
	layer.layer = 20
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.75, 0.88, 1.0, 0.0)
	layer.add_child(shade)
	var caption := UiStyle.label("KNOCKED OUT", 30, Color(0.85, 0.85, 0.85))
	caption.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caption.modulate.a = 0.0
	layer.add_child(caption)
	get_tree().current_scene.add_child(layer)
	var tween := layer.create_tween()
	tween.tween_property(shade, "color", Color(0.75, 0.88, 1.0, 0.9), 0.06)
	tween.tween_property(shade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.5)
	tween.tween_property(caption, "modulate:a", 1.0, 0.4)
	tween.tween_interval(KO_TIME)
	tween.tween_callback(func() -> void:
		_holster()
		global_position = _post
		_stand_post()
		var stats: SurvivalStats = foe.get("stats") if is_instance_valid(foe) else null
		if stats and not stats.dead:
			stats.heal(WAKE_HEALTH - stats.health)
			stats.stamina = SurvivalStats.MAX_VALUE * 0.5
		if foe and foe.has_signal("message"):
			foe.emit_signal("message", "You come to on the cold floor. Everything hurts."))
	tween.tween_property(caption, "modulate:a", 0.0, 0.3)
	tween.tween_property(shade, "color", Color(0.0, 0.0, 0.0, 0.0), 1.2)
	tween.tween_callback(func() -> void:
		layer.queue_free()
		if is_instance_valid(foe) and foe.has_method("come_round"):
			await foe.call("come_round")
		_knocked_out = false
		if is_instance_valid(foe):
			foe.set("input_locked", false))
	_fight = Fight.RETURN
	_foe = null


func _give_up() -> void:
	_say(give_up_lines)
	_holster()
	_foe = null
	_fight = Fight.RETURN


func _holster() -> void:
	_draw_baton(false)


## Back on his post: anchored, hands behind his back, looking where he was.
func _stand_post() -> void:
	_fight = Fight.NONE
	_action = ""
	velocity = Vector3.ZERO
	anchored = true
	collision_mask = 0
	_draw_baton(false)
	if _post_face != Vector3.INF:
		face(_post_face)


# --- Shifts (what GuardRota asks of a guard) -----------------------------------------

## Within this of a point on the way, he makes for the next.
const LEG_REACHED := 0.45
const DIRECT_PACE := 1.2


func report_in(at: Vector3, facing: Vector3) -> void:
	turn_out(at)
	_note = ""
	face(at + facing * 10.0 + Vector3.UP * 1.6)
	model.snap_facing(facing)
	_stand_still()


func turn_out(at: Vector3) -> void:
	_legs.clear()
	stop()
	_stand_still()
	global_position = at
	process_mode = Node.PROCESS_MODE_INHERIT
	show()


func turn_in() -> void:
	_legs.clear()
	stop()
	tire(false)
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


func set_off(points: Array[Vector3], note: String) -> void:
	_legs = points.duplicate()
	_note = note
	stop()


## Has him walk straight from point to point, where there's no navigation.
func walk_direct() -> void:
	_direct = true


func is_on_the_way() -> bool:
	return not _legs.is_empty()


func is_spoken_for() -> bool:
	return in_conversation or _fight != Fight.NONE or _knocked_out


func is_lost() -> bool:
	return false


func tire(tired: bool) -> void:
	var way := "Idle_Weary" if tired else idle
	if _idles[0] == way:
		return
	_idles[0] = way
	_idle = way
	if not in_conversation:
		model.use_clip("idle", way)


## Npc's face() for a while: the rota only has them do it for a word.
func face_toward(target: Node3D, _seconds := 8.0) -> void:
	face(target.global_position)


func _stand_still() -> void:
	velocity = Vector3.ZERO
	anchored = true
	collision_mask = 0
	agent.avoidance_enabled = false


## On towards the next point. True if that's him moved for this frame.
func _walk_on(delta: float) -> bool:
	if in_conversation:
		return false
	anchored = false
	collision_mask = 1
	agent.avoidance_enabled = not _direct
	if _flat_distance(_legs[0]) < LEG_REACHED:
		_legs.remove_at(0)
		stop()
		if _legs.is_empty():
			return false
	if _direct:
		_face_point = _legs[0]
		var way := _legs[0] - global_position
		way.y = 0.0
		var turned := (-model.global_basis.z).angle_to(way) < TURN_DONE
		var goal := way.normalized() * DIRECT_PACE if turned else Vector3.ZERO
		velocity.x = move_toward(velocity.x, goal.x, ACCELERATION * delta)
		velocity.z = move_toward(velocity.z, goal.z, ACCELERATION * delta)
		velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
		move_and_slide()
		_turn_and_animate(Vector3(velocity.x, 0.0, velocity.z), delta)
		return true
	if not is_walking():
		walk_to(_legs[0])
	return false


func _say(lines: Array[String]) -> void:
	say(lines[_rng.randi_range(0, lines.size() - 1)], 2.5)


# --- The shock baton -----------------------------------------------------------

## Out (in his right hand, live and crackling) or back on his hip.
func _draw_baton(out: bool) -> void:
	if _baton == null:
		return
	_drawn = out
	_baton.visible = out
	_grip.active = out
	var holstered := model.find_child(SecurityArmour.HOLSTER, true, false) as Node3D
	if holstered:
		holstered.visible = not out
	if out:
		_hum.play()
		_crack.stream = ShockSounds.ignite()
		_crack.play()
		_sparks.restart()
	else:
		_hum.stop()


## A stun baton in his right fist: grip, steel shaft, glowing coils and tip,
## a flickering blue light and a spit of sparks. Held as
## Weapons are, the shaft out of the fist past the forefinger.
func _build_baton() -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	var bone := skeleton.find_bone("hand_r")
	if bone == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "Baton"
	attachment.bone_name = "hand_r"
	skeleton.add_child(attachment)
	_baton = Node3D.new()
	_baton.transform = Weapons.grip_in_hand(skeleton)
	attachment.add_child(_baton)
	_grip = GripModifier.new()
	_grip.name = "GripR"
	skeleton.add_child(_grip)
	_grip.setup(skeleton, "r")
	_grip.active = false
	var arc := baton_color
	var parts := [
		[-0.07, 0.07, 0.02, SecurityArmour._material("trim")],
		[0.07, 0.42, 0.013, SecurityArmour._metal(SecurityArmour.STEEL)],
		[0.26, 0.28, 0.017, SecurityArmour._glow(arc, baton_glow)],
		[0.32, 0.34, 0.017, SecurityArmour._glow(arc, baton_glow)],
		[0.38, 0.4, 0.017, SecurityArmour._glow(arc, baton_glow)],
		[0.42, 0.45, 0.02, SecurityArmour._glow(arc.lerp(Color.WHITE, 0.4), baton_glow * 1.35)],
	]
	for part: Array in parts:
		var tube := CylinderMesh.new()
		tube.top_radius = part[2]
		tube.bottom_radius = part[2]
		tube.height = part[1] - part[0]
		tube.radial_segments = 12
		tube.rings = 1
		var piece := MeshInstance3D.new()
		piece.mesh = tube
		piece.material_override = part[3]
		piece.transform = Transform3D(Basis.IDENTITY, Vector3.UP * (part[0] + part[1]) * 0.5)
		_baton.add_child(piece)
	var tip := Vector3.UP * 0.43
	_baton_light = OmniLight3D.new()
	_baton_light.light_color = arc
	_baton_light.omni_range = 2.2
	_baton_light.light_energy = 1.4
	_baton_light.position = tip
	_baton.add_child(_baton_light)
	_sparks = CPUParticles3D.new()
	_sparks.position = tip
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 18
	_sparks.lifetime = 0.3
	_sparks.explosiveness = 0.9
	_sparks.direction = Vector3.UP
	_sparks.spread = 180.0
	_sparks.initial_velocity_min = 0.8
	_sparks.initial_velocity_max = 2.6
	_sparks.gravity = Vector3(0.0, -6.0, 0.0)
	_sparks.scale_amount_min = 0.5
	_sparks.scale_amount_max = 1.0
	var spark := BoxMesh.new()
	spark.size = Vector3(0.006, 0.006, 0.025)
	spark.material = SecurityArmour._glow(arc.lerp(Color.WHITE, 0.5), 6.0)
	_sparks.mesh = spark
	_sparks.local_coords = false
	_baton.add_child(_sparks)
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = ShockSounds.hum()
	_hum.bus = &"SFX"
	_hum.volume_db = -14.0
	_hum.unit_size = 2.0
	_hum.max_distance = 14.0
	_hum.position = tip
	_baton.add_child(_hum)
	_crack = AudioStreamPlayer3D.new()
	_crack.bus = &"SFX"
	_crack.volume_db = -2.0
	_crack.unit_size = 3.0
	_crack.max_distance = 25.0
	_crack.position.y = 1.4
	add_child(_crack)
	_baton.visible = false

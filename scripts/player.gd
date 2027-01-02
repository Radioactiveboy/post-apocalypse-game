extends CharacterBody3D
## The player, seen over the shoulder or, with V, from their own eyes
## (FirstPerson): WASD to move, Shift to sprint, Space to jump,
## mouse to look, E to use doors, talk, or open the menu on a container or a
## body (search it, examine it, pick its lock: see LootMenu), 1/2/3 to eat, drink or heal,
## F for the flashlight,
## U for the character menu (Tab or I opens it on the backpack, J on the
## journal, M on the map), left click to punch, or to fire the gun in your hand
## (right click to aim it, R to reload: see Gun). Click the window to capture
## the mouse, Alt to free it again (PauseMenu), Esc to pause.
## Hold right click to block, Q to roll out of the way (Defence), C to crouch
## and creep about unnoticed (Crouch).

signal prompt_changed(text: String)
signal message(text: String)
## Took a blow (from Fists or anything else that calls take_hit).
signal hurt(damage: float)

## Matches the walk clip at about 1.6x, so steps keep up with the ground.
const WALK_SPEED := 1.8
const SPRINT_SPEED := 6.5
const JUMP_VELOCITY := 5.0
const ACCELERATION := 12.0
const MOUSE_SENSITIVITY := 0.0025
const MIN_PITCH := deg_to_rad(-70.0)
## High enough to look up the megablock atrium to the sky.
const MAX_PITCH := deg_to_rad(70.0)
const SPRINT_STAMINA_PER_SECOND := 15.0
const JUMP_STAMINA := 10.0
const INTERACT_RADIUS := 1.8
const DROP_DISTANCE := 1.2
## What a fresh survivor carries.
const STARTING_ITEMS := {"straw_hat": 1, "lockpick": 5, "flashlight": 1, "batteries": 2}
## Drop a rigged humanoid here to replace the capsule (see docs/characters.md).
const MODEL_PATH := "res://assets/characters/player.glb"
## Fighting clips retargeted onto the same skeleton (tools/character/combat.py).
const COMBAT_CLIPS_PATH := "res://assets/characters/player_combat.glb"
## Share of normal speed while throwing a punch.
const PUNCH_MOVE_FACTOR := 0.3
## And swinging a weapon, which steps where the blow does (Weapons.step_speed).
const SWING_MOVE_FACTOR := 0.12
## A weapon stays up this long after a blow, thrown or taken (s).
const STAY_READY := 4.0
## And behind a raised guard.
const GUARD_MOVE_FACTOR := 0.65
## Share of a blow's shove that comes through a guard.
## Shove from a 10-damage punch, in m/s, and how fast it dies away.
## Sent staggering, how much of your own pace you keep.
const REELING_PACE := 0.35
## Camera shake when hit: metres of offset and how long it lasts.
const SHAKE_AMOUNT := 0.06
const SHAKE_TIME := 0.25
## How far behind the shoulder the camera sits when nothing is in the way (m).
const CAMERA_DISTANCE := 4.0
## Room kept clear round the camera, so its near plane never pokes through
## a wall or ceiling it has been pulled up against (m).
const CAMERA_RADIUS := 0.3
## How sharply the camera pulls in when something's coming up behind it (per
## second), and how close it may cut it to a wall while it does (m).
const CAMERA_PULL_IN := 18.0
const CAMERA_HARD_GAP := 0.1
## With less room than this behind the shoulder (m) the camera moves in over
## the head if it's clearer there, this sharply (per second).
const CAMERA_CRAMPED := 1.5
const CAMERA_SIDESTEP := 8.0
## Once the way is clear the camera waits this long (s), then eases back out
## at no more than this speed (m/s), so passing clutter doesn't pump it.
const CAMERA_HOLD := 0.2
const CAMERA_RETURN_SPEED := 5.0
## Enemies (such as Thug) sit on this physics layer, so the camera
## passes through them but the player still bumps into them.
const ENEMY_LAYER := 2
## What the camera bumps into: the world, not enemies or the player.
const CAMERA_MASK := 1

## Aiming a gun (Gun): where the camera comes in to, how much it magnifies,
## how long that takes, and how fast you walk meanwhile.
const AIM_CAMERA_DISTANCE := 1.9
const AIM_ZOOM := 1.35
const AIM_TIME := 0.18
const AIM_SPEED := 0.8

## Standing with the flashlight on, the body turns to follow the beam once
## it's this far round, until it's within the second angle.
const BEAM_TURN_START := deg_to_rad(65.0)
const BEAM_TURN_STOP := deg_to_rad(12.0)

## Group the player is in, so NPCs can find whom to look at.
const GROUP := "player"
## How far ahead of the camera the head looks (m).
const LOOK_DISTANCE := 8.0

var stats: SurvivalStats
var inventory := Inventory.new()
var equipment := Equipment.new()
var journal := Journal.new()
## Quests under way (see QuestLog); written into the journal as they move on.
var quests := QuestLog.new()
## Standing with each faction (see Factions); shown under Reputation.
var relations := Relations.new()
## Level, experience and skills; shown on the Skills page.
var progression := Progression.new()
## The weight of good and bad deeds (see Karma); shown under Reputation.
var karma := Karma.new()
## On the chest, F to switch on; lit only while there's charge in it.
var flashlight: Flashlight
## True while a menu (the character menu, a conversation, a search) is open:
## no moving, looking or hotkeys, and no interact prompt.
var input_locked := false:
	set(value):
		if value == input_locked:
			return
		input_locked = value
		if not is_inside_tree():
			return
		if value:
			prompt_changed.emit("")
		else:
			refresh_prompt()

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _spawn: Vector3
var _pivot: Node3D
var _boom: Node3D
var _shoulder_probe: SphereShape3D
var _camera_probe: SphereShape3D
var _camera_length := CAMERA_DISTANCE
var _camera_hold := 0.0
## How much of the way out to the shoulder the camera's boom starts.
var _shoulder_share := 1.0
var _camera: Camera3D
var _first_person: FirstPerson
## How you take a blow, and go down.
var _reactions: Reactions
var _shake_left := 0.0
var _model: CharacterModel
var _vocals: Vocals
var _fists: Fists
var _moves: PlayerMoves
## The swing under way, and how far into its clip (s).
var _swing := ""
var _swing_time := 0.0
var _weapon_arms: WeaponArms
var _weapon_hand: GripModifier
var _ready_left := 0.0
## The gun in the weapon slot, if it is one.
var gun: Gun
## 0 to 1 as the camera comes in to aim.
var _aiming := 0.0
var _field_of_view := 75.0
var _defence: Defence
var _crouch: Crouch
## The punch being thrown came out of a crouch (Thug.struck_unseen()).
var _sneak_attack := false
## They've been told how to block and dodge (saved).
var _defence_hinted := false
var _interact_area: Area3D
var _turning_to_beam := false
## The door, container, body or dropped item the interact key acts on.
var _focused: Area3D


func _ready() -> void:
	add_to_group(GROUP)
	_spawn = global_position
	stats = SurvivalStats.new()
	stats.name = "SurvivalStats"
	add_child(stats)
	_build_body()
	_build_camera()
	_crouch = Crouch.new()
	_crouch.name = "Crouch"
	add_child(_crouch)
	_crouch.bind(self, $Collision, _model, $Footsteps, _pivot)
	_first_person = FirstPerson.new()
	_first_person.name = "FirstPerson"
	add_child(_first_person)
	_first_person.bind(self, _model, _camera, _pivot)
	_build_interact_area()
	_build_gun()
	_build_flashlight()
	_give_starting_items()
	journal.add_starting_entries()
	quests.journal = journal
	quests.updated.connect(_on_quest_updated)
	progression.changed.connect(_apply_progression)
	progression.levelled_up.connect(_on_levelled_up)
	_fists.landed.connect(_on_punch_landed)
	_apply_progression()
	collision_mask |= ENEMY_LAYER | ThirdFloor.RAIL_LAYER


func _give_starting_items() -> void:
	for id: String in STARTING_ITEMS:
		inventory.add(id, STARTING_ITEMS[id])


func _build_body() -> void:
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
	_model.model_path = MODEL_PATH
	_model.extra_clips_path = COMBAT_CLIPS_PATH
	_model.render_layer = CharacterModel.PLAYER_LAYER
	add_child(_model)

	_fists = Fists.new()
	_fists.name = "Fists"
	add_child(_fists)
	_fists.bind(self, stats, _model)
	_reactions = Reactions.on(self, _model)
	_reactions.can_be_floored = false
	_defence = Defence.new()
	_defence.name = "Defence"
	add_child(_defence)
	_defence.bind(stats, _model, _fists)
	_moves = PlayerMoves.new(_model)

	var footsteps := Footsteps.new()
	footsteps.name = "Footsteps"
	add_child(footsteps)
	footsteps.bind(self, _model)
	_vocals = Vocals.new()
	_vocals.name = "Vocals"
	add_child(_vocals)
	# Starving or thirsting to death cries out too, not only a fatal blow.
	stats.died.connect(_vocals.death)
	stats.stim_changed.connect(func(active: bool) -> void:
		message.emit("Kronos floods your veins. Your fists feel like hammers." if active else "The Kronos wears off. Your mouth's dry and your hands won't stop shaking."))

	stats.queasy.connect(func() -> void:
		_vocals.hurt()
		message.emit("Your stomach turns right over. That wasn't only water."))

	var gear := GearVisuals.new()
	gear.name = "Gear"
	add_child(gear)
	gear.bind(_model, equipment)
	add_child(BadAir.new())
	_build_weapon_arms()
	# A weapon in the hand changes what the attack button swings.
	equipment.changed.connect(func() -> void: _fists.arm(equipment.get_item("weapon")))


func _build_camera() -> void:
	_pivot = Node3D.new()
	_pivot.position.y = 1.6
	add_child(_pivot)

	# The camera hangs off a boom behind the shoulder; _update_camera pulls it
	# in when something is in the way.
	_boom = Node3D.new()
	_boom.position.x = 0.6  # Over-the-shoulder offset.
	_pivot.add_child(_boom)
	_shoulder_probe = SphereShape3D.new()
	_shoulder_probe.radius = CAMERA_RADIUS
	# A touch smaller, so a wall the shoulder is against doesn't count as in
	# the way when the camera slides back along it.
	_camera_probe = SphereShape3D.new()
	_camera_probe.radius = CAMERA_RADIUS - 0.04

	_camera = Camera3D.new()
	_camera.current = true
	_camera.far = 600.0
	_camera.position.z = CAMERA_DISTANCE
	_boom.add_child(_camera)


func _build_gun() -> void:
	_field_of_view = _camera.fov
	gun = Gun.new()
	gun.name = "Gun"
	add_child(gun)
	gun.bind(self, inventory, _camera, _model)
	gun.message.connect(message.emit)
	gun.landed.connect(_on_punch_landed)
	gun.kicked.connect(func(up: float, across: float) -> void:
		_boom.rotation.x = clampf(_boom.rotation.x + up, MIN_PITCH, MAX_PITCH)
		_pivot.rotation.y += across)
	equipment.pack = inventory
	equipment.changed.connect(func() -> void: gun.arm(equipment.get_item("weapon")))


func _build_flashlight() -> void:
	flashlight = Flashlight.new()
	flashlight.name = "Flashlight"
	add_child(flashlight)
	flashlight.bind(inventory, _camera, _model)
	flashlight.follow(gun)
	flashlight.message.connect(message.emit)
	stats.died.connect(flashlight.switch_off)
	equipment.changed.connect(func() -> void:
		flashlight.wear_over(BodyArmour.VEST_DEPTH if BodyArmour.is_vest(equipment.get_item("torso")) else 0.0))


func _build_interact_area() -> void:
	_interact_area = Area3D.new()
	_interact_area.monitorable = false
	var shape := SphereShape3D.new()
	shape.radius = INTERACT_RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	_interact_area.add_child(collision)
	add_child(_interact_area)


func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# The first click only grabs the mouse; it doesn't throw a punch.
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("attack"):
		# A gun with nothing left for it leaves you your fists.
		if not stats.dead and not _defence.is_dodging() and not gun.pull():
			_attack()
	elif event.is_action_pressed("reload"):
		if not stats.dead:
			gun.reload()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_pivot.rotation.y -= event.relative.x * MOUSE_SENSITIVITY * GameSettings.mouse_sensitivity
		_boom.rotation.x = clampf(_boom.rotation.x - event.relative.y * MOUSE_SENSITIVITY * GameSettings.mouse_sensitivity, MIN_PITCH, MAX_PITCH)
	elif event.is_action_pressed("interact"):
		if stats.dead:
			# Wait for the death screen to offer it, so a stray E mid-fight
			# doesn't skip straight past it.
			if stats.time_dead >= DeathScreen.PROMPT_DELAY:
				_respawn()
		else:
			interact_focused()
	elif stats.dead and event.is_action_pressed("load_last_save"):
		if stats.time_dead >= DeathScreen.PROMPT_DELAY:
			_load_last_save()
	elif event.is_action_pressed("first_person"):
		GameSettings.set_first_person(not GameSettings.first_person)
	elif event.is_action_pressed("crouch"):
		if not stats.dead and not _crouch.toggle():
			message.emit("No room to stand up here")
	elif event.is_action_pressed("dodge"):
		_dodge()
	elif event.is_action_pressed("flashlight"):
		if not stats.dead:
			flashlight.toggle()
	else:
		for action: String in Items.USABLE:
			if event.is_action_pressed(action):
				_use_item(Items.USABLE[action])


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump") and not stats.dead and not input_locked and not _defence.is_dodging():
		if _crouch.is_down:
			_crouch.stand()  # Up on their feet first.
		elif stats.use_stamina(JUMP_STAMINA * Armour.stamina_scale(equipment)):
			velocity.y = JUMP_VELOCITY
			_moves.leap(Vector2(velocity.x, velocity.z).length())

	var input := Vector2.ZERO
	if not stats.dead and not input_locked:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := _heading(input)

	if input_locked or stats.dead:
		_defence.end_dodge()
	_defence.update(delta, _can_block() and Input.is_action_pressed("block"))
	var dodging := _defence.is_dodging()
	var guarding := _defence.is_raised
	var moving := direction.length_squared() > 0.0
	var punching := _fists.is_swinging()
	_handle_gun(delta, punching)
	_handle_weapon(delta, punching)
	if not punching:
		_sneak_attack = false
	var own_eyes := _first_person.is_on()
	# Facing the way you look, there's no running backwards.
	var can_run := not own_eyes or input.y <= 0.0
	var sprinting := moving and can_run and not input_locked and not punching and not dodging and not guarding and not gun.is_up() and Input.is_action_pressed("sprint") and stats.can_sprint() and _crouch.stand()
	if sprinting:
		stats.use_stamina(SPRINT_STAMINA_PER_SECOND * Armour.stamina_scale(equipment) * delta)
	var speed := SPRINT_SPEED if sprinting else (Crouch.WALK_SPEED if _crouch.is_down else WALK_SPEED)
	speed *= 1.0 + progression.bonus("agility")
	if punching:
		speed *= PUNCH_MOVE_FACTOR if _fists.weapon == "" else SWING_MOVE_FACTOR
	elif gun.is_up():
		speed *= AIM_SPEED
	elif guarding:
		speed *= GUARD_MOVE_FACTOR
	var target := direction * speed
	if _reactions.is_reeling():
		target *= REELING_PACE
	velocity.x = move_toward(velocity.x, target.x, ACCELERATION * speed * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCELERATION * speed * delta)
	if dodging:
		var roll := _defence.dodge_velocity()
		velocity.x = roll.x
		velocity.z = roll.z
	# The step in on something low is on top, like being shoved.
	var push := _reactions.push(delta) + _fists.lunge + _swing_step(delta, punching)
	var own := velocity
	velocity += push

	if dodging:
		pass  # Turned the way of the roll already.
	elif own_eyes:
		if not punching and not input_locked:
			_first_person.face_view(delta)
	elif gun.is_up() and not punching and not stats.dead:
		_face_aim(delta)
	elif guarding:
		_model.face_direction(-_pivot.global_basis.z, delta * 1.6)
	elif moving and not punching:
		_model.face_direction(direction, delta)
	elif not punching:
		_face_beam(delta)

	move_and_slide()
	# Not `velocity -= push`: a wall may have stopped the push already.
	if push != Vector3.ZERO:
		velocity = Vector3(own.x, velocity.y, own.z)
	_update_shake(delta)
	if _first_person.is_inside():
		# Eases back out from the head, not from wherever it was.
		_camera_length = 0.0
		_shoulder_share = 0.0
	_update_camera(delta)
	_first_person.place(delta, _defence.dodge_progress())
	if not stats.dead:  # Leave the death fall where it lands.
		_moves.update(_crouch.is_down, (gun.is_up() and not punching) or _is_squaring_up())
		_model.update_locomotion(Vector2(velocity.x, velocity.z).length(), is_on_floor(), SPRINT_SPEED, velocity.y)
		# The head turns to where the camera looks (it lets go when the
		# camera swings round to the face).
		_model.look_at_point(_camera.global_position - _camera.global_basis.z * LOOK_DISTANCE)
	else:
		_model.look_ahead()
	_update_focus()


## Says what the gun should be doing, and brings the camera in to aim.
func _handle_gun(delta: float, punching: bool) -> void:
	var free := not stats.dead and not input_locked and not punching and not _defence.is_dodging()
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	gun.ready_to_fire = free
	gun.aiming = free and captured and Input.is_action_pressed("aim") and gun.gun != ""
	gun.carried_up = FirstPerson.GUN_UP if _first_person.is_on() and Vector2(velocity.x, velocity.z).length() < WALK_SPEED * 1.5 else 0.0
	gun.trigger = free and captured and Input.is_action_pressed("attack")
	_aiming = move_toward(_aiming, 1.0 if gun.aiming else 0.0, delta / AIM_TIME)
	var zoom := lerpf(1.0, AIM_ZOOM, smoothstep(0.0, 1.0, _aiming))
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_field_of_view) / 2.0) / zoom))


## Says how a melee weapon should be held: over the shoulder, or up in a fight.
func _handle_weapon(delta: float, punching: bool) -> void:
	_ready_left = STAY_READY if punching or _defence.is_raised else maxf(_ready_left - delta, 0.0)
	if _weapon_arms == null:
		return
	# Nobody runs with it up.
	var running := Vector2(velocity.x, velocity.z).length() > WALK_SPEED * 1.5 and not punching
	_weapon_arms.raised = _ready_left > 0.0 and not running
	_weapon_arms.in_view = _first_person.is_on() and not running
	_weapon_arms.hold = 0.0 if stats.dead or _model.is_acting() or _defence.is_raised else 1.0
	_weapon_hand.influence = _weapon_arms.left_on()
	_weapon_hand.active = _weapon_hand.influence > 0.0


## On guard with a melee weapon: knees bent, one foot ahead of the other.
func _is_squaring_up() -> bool:
	return _weapon_arms != null and _weapon_arms.raised and _fists.weapon != ""


## How fast the blow being swung steps forward.
func _swing_step(delta: float, punching: bool) -> Vector3:
	if not punching or _fists.weapon == "":
		return Vector3.ZERO
	var playback: float = Weapons.DEFS[_fists.weapon]["playback"]
	var speed := Weapons.step_speed(_fists.weapon, _swing, _swing_time) * playback
	_swing_time += delta * playback
	return -_model.global_basis.z * speed


func _build_weapon_arms() -> void:
	_fists.swung.connect(func(move: String) -> void:
		_swing = move
		_swing_time = 0.0)
	var skeleton := _model.get_skeleton()
	if skeleton == null:
		return
	_weapon_arms = WeaponArms.new()
	_weapon_arms.name = "WeaponArms"
	if not _weapon_arms.setup(skeleton):
		_weapon_arms.free()
		_weapon_arms = null
		return
	_fists.weapon_stances = true
	skeleton.add_child(_weapon_arms)
	skeleton.move_child(_weapon_arms, 0)
	_weapon_hand = GripModifier.new()
	_weapon_hand.name = "WeaponGripL"
	skeleton.add_child(_weapon_hand)
	_weapon_hand.setup(skeleton, "l")
	_weapon_hand.active = false
	equipment.changed.connect(func() -> void: _weapon_arms.take(equipment.get_item("weapon")))


## Keeps the body square behind the gun, whichever way the feet go.
func _face_aim(delta: float) -> void:
	_model.face_direction(-_pivot.global_basis.z, delta * 1.6)


## Standing still, turns the body round after the flashlight's beam so it isn't
## shining out of their back.
func _face_beam(delta: float) -> void:
	if not flashlight.is_on or stats.dead or input_locked:
		_turning_to_beam = false
		return
	var ahead := -_pivot.global_basis.z
	var off := absf(angle_difference(_model.rotation.y, atan2(-ahead.x, -ahead.z)))
	if off > BEAM_TURN_START:
		_turning_to_beam = true
	elif off < BEAM_TURN_STOP:
		_turning_to_beam = false
	if _turning_to_beam:
		_model.face_direction(ahead, delta * 0.6)


## Keeps the camera out of walls and ceilings. A ball is swept from the head
## out to the shoulder, then back along the boom, and the camera eases in to
## where it stops. A ray down the middle is the hard limit: whatever the
## easing says, the camera never goes through a wall.
func _update_camera(delta: float) -> void:
	var exclude := _camera_passes_through()
	var head := _pivot.global_position
	var aside := _boom.global_position - head
	var boom := _boom.global_basis.z * lerpf(CAMERA_DISTANCE, AIM_CAMERA_DISTANCE, smoothstep(0.0, 1.0, _aiming))
	var clear := _clear_way(head, aside, _shoulder_probe, exclude)
	var share := clear.x / aside.length()
	# With something right behind that shoulder, look over the head instead if
	# that's a good deal clearer.
	var behind := _clear_way(head + aside * share, boom, _camera_probe, exclude).x
	if behind < CAMERA_CRAMPED and _clear_way(head, boom, _camera_probe, exclude).x > behind + 1.0:
		share = 0.0
	var ease_in := 1.0 - exp(-CAMERA_PULL_IN * delta)
	_shoulder_share = minf(lerpf(_shoulder_share, share, 1.0 - exp(-CAMERA_SIDESTEP * delta)), clear.y / aside.length())
	var shoulder := head + aside * _shoulder_share

	clear = _clear_way(shoulder, boom, _camera_probe, exclude)
	if clear.x < _camera_length:
		_camera_length = lerpf(_camera_length, clear.x, ease_in)
		_camera_hold = CAMERA_HOLD
	elif _camera_hold > 0.0:
		_camera_hold -= delta
	else:
		# Slowing down as it gets there.
		var speed := clampf((clear.x - _camera_length) * 5.0, 0.2, CAMERA_RETURN_SPEED)
		_camera_length = move_toward(_camera_length, clear.x, speed * delta)
	_camera_length = minf(_camera_length, clear.y)
	_camera.global_position = shoulder + _boom.global_basis.z * _camera_length


## How far along `way` from `from` the camera can go (m): x with room to
## spare all round it, and y at the very most, before it's in a wall.
func _clear_way(from: Vector3, way: Vector3, probe: SphereShape3D, exclude: Array[RID]) -> Vector2:
	var space := get_world_3d().direct_space_state
	var far := way.length()
	var ray := PhysicsRayQueryParameters3D.create(from, from + way * (1.0 + CAMERA_RADIUS / far), CAMERA_MASK, exclude)
	ray.hit_from_inside = true
	var hit := space.intersect_ray(ray)
	var room := far
	var most := far
	if hit:
		var distance := from.distance_to(hit.position)
		room = clampf(distance - CAMERA_RADIUS, 0.0, far)
		most = clampf(distance - CAMERA_HARD_GAP, 0.0, far)
	var sweep := PhysicsShapeQueryParameters3D.new()
	sweep.shape = probe
	sweep.transform = Transform3D(Basis.IDENTITY, from)
	sweep.motion = way
	sweep.collision_mask = CAMERA_MASK
	sweep.exclude = exclude
	var share := space.cast_motion(sweep)[0]
	# Nothing at all means it started out touching something (tight
	# stairwells, low ceilings), which says nothing about the way ahead.
	if share > 0.0:
		room = minf(room, far * share)
	return Vector2(room, most)


## Who and what the camera doesn't bump into: the player, people walking by
## behind them, and anything marked MeshBatch.CAMERA_IGNORES.
func _camera_passes_through() -> Array[RID]:
	var rids: Array[RID] = [get_rid()]
	for person: Node in get_tree().get_nodes_in_group("npcs"):
		if person is CollisionObject3D and global_position.distance_squared_to(person.global_position) < 64.0:
			rids.append(person.get_rid())
	for body: CollisionObject3D in get_tree().get_nodes_in_group(MeshBatch.CAMERA_IGNORES):
		rids.append(body.get_rid())
	return rids


## True while a punch is being thrown (enemies read this to dodge).
func is_punching() -> bool:
	return _fists.is_swinging()


## Which way (flat, unit) the movement keys point, from where the camera looks.
func _heading(input: Vector2) -> Vector3:
	var direction := _pivot.global_basis * Vector3(input.x, 0.0, input.y)
	direction.y = 0.0
	return direction.normalized()


# --- Blocking, dodging and crouching (Defence, Crouch) ------------------------------

func is_blocking() -> bool:
	return _defence.is_raised


func is_dodging() -> bool:
	return _defence.is_dodging()


## True for the part of a dodge that blows go over (whoever strikes checks it
## first, then calls slip() instead of take_hit()).
func is_evading() -> bool:
	return _defence.is_evading()


func slip(attacker: Node3D) -> void:
	_defence.slip(attacker)


func guards_against(attacker: Node3D, direction: Vector3) -> bool:
	return _defence.guards_against(attacker, direction)


## Rising out of a crouch into a punch still counts, till it lands.
func is_crouching() -> bool:
	return _crouch.is_down or is_sneak_attack()


## The punch being thrown came out of a crouch.
func is_sneak_attack() -> bool:
	return _sneak_attack and _fists.is_swinging()


## How far off they're noticed, against standing up (see Crouch).
func visibility() -> float:
	if not is_crouching():
		return 1.0
	if flashlight.is_on:
		return Crouch.SEEN_LIT
	return Crouch.SEEN_STILL if Vector2(velocity.x, velocity.z).length() < Crouch.STILL_SPEED else Crouch.SEEN_MOVING


## Whether the block button raises a guard just now. With a gun in hand it aims.
func _can_block() -> bool:
	return not stats.dead and not input_locked and gun.gun == ""


func _attack() -> void:
	var crouched := _crouch.is_down
	if _fists.punch(-_pivot.global_basis.z) and crouched:
		_sneak_attack = true
		_crouch.stand()


func _dodge() -> void:
	if stats.dead or not is_on_floor():
		return
	var ahead := -_pivot.global_basis.z
	ahead.y = 0.0
	_reactions.stop()
	_defence.dodge(_heading(Input.get_vector("move_left", "move_right", "move_forward", "move_back")), ahead.normalized())


## Called by Fists (and anything else that hurts): loses health, staggers back
## along `direction` and breaks off any punch being thrown, unless it's only
## something small at your ankles.
func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if stats.dead:
		return
	if _defence.is_evading() and Defence.is_fighter(attacker):
		_defence.slip(attacker)
		return
	var guarded := _defence.guards_against(attacker, direction)
	if guarded:
		damage = _defence.absorb(damage, attacker)
		if damage <= 0.0:
			return
		guarded = _defence.is_raised  # Not if that broke it.
	damage *= (1.0 - progression.bonus("toughness")) * stats.boost_scale("hurt")
	damage *= Armour.let_through(equipment, attacker, HitZones.struck)
	stats.damage(damage)
	if guarded and not stats.dead:
		# Behind the guard you only give a little.
		_reactions.flinch(damage * 0.5, direction)
		_shake_left = SHAKE_TIME * 0.4
		return
	_shake_left = SHAKE_TIME
	if Defence.is_fighter(attacker):
		_ready_left = STAY_READY
		_fists.put_up()
	_defence.end_dodge()
	if not _defence_hinted and not stats.dead and Defence.is_fighter(attacker):
		_defence_hinted = true
		message.emit("Hold right click to block, press [Q] to dodge")
	if stats.dead or not (attacker is SubRat and _fists.is_swinging()):
		_fists.cancel()
		if stats.dead:
			_reactions.die(damage, direction, true)
		elif attacker is SubRat or attacker is SecurityOfficer:
			_reactions.flinch(damage, direction)
		else:
			_reactions.hit(damage, direction)
	if not stats.dead:
		_vocals.hurt()
	hurt.emit(damage)


## Knocked out cold, but not dead (KingsBout).
func go_down() -> void:
	_fists.cancel()
	_reactions.die(Reactions.GOOD_PUNCH, _model.global_basis.z, true)
	_vocals.death()


## Back on their feet at once, while nobody's looking.
func stand_up() -> void:
	_reactions.reset()


## Comes round on the floor and gets up. Await it; keep input_locked till then.
func come_round() -> void:
	_reactions.come_round()
	while not _reactions.advance(get_physics_process_delta_time()):
		await get_tree().physics_frame


## Something heavy landed nearby: the camera jolts, `times` as hard as a punch.
func shake(times := 1.0) -> void:
	_shake_left = maxf(_shake_left, SHAKE_TIME * times)


func _update_shake(delta: float) -> void:
	if _shake_left <= 0.0:
		return
	_shake_left = maxf(_shake_left - delta, 0.0)
	var amount := SHAKE_AMOUNT * _shake_left / SHAKE_TIME
	_camera.h_offset = randf_range(-amount, amount)
	_camera.v_offset = randf_range(-amount, amount)


func _update_focus() -> void:
	if input_locked:
		return
	var nearest: Area3D = null
	var nearest_distance := INF
	if not stats.dead:
		for area in _interact_area.get_overlapping_areas():
			# Dropped items, plus anything with prompt() and interact(player), such as Door, Stash and Corpse.
			if not (area is Pickup or area.has_method("interact")) or area.prompt() == "":
				continue
			var distance := global_position.distance_squared_to(area.global_position)
			if _first_person.is_on():
				distance *= _first_person.out_of_sight(area.global_position)
			if distance < nearest_distance:
				nearest = area
				nearest_distance = distance
	if nearest != _focused:
		_focused = nearest
		prompt_changed.emit(nearest.prompt() if nearest else "")


## The door, container, body or item in reach that E would act on, or null.
func focus_target() -> Area3D:
	return _focused if is_instance_valid(_focused) else null


## Uses whatever is in reach: E, or a click on its marker (InteractMarker).
func interact_focused() -> void:
	if stats.dead or input_locked or not is_instance_valid(_focused):
		return
	if _focused is Pickup:
		_pick_up(_focused as Pickup)
		return
	_focused.interact(self)
	# The prompt may change (open/close) or go away. A menu that opened
	# (LootMenu, DialogueBox) hides it and puts it back when it closes.
	if not input_locked:
		refresh_prompt()


## Shows the prompt for whatever is in reach again, after a menu changed it
## (a lock picked, a body stripped bare).
func refresh_prompt() -> void:
	var text: String = _focused.prompt() if is_instance_valid(_focused) else ""
	if text == "":
		_focused = null
	prompt_changed.emit(text)


func _pick_up(pickup: Pickup) -> void:
	var added := inventory.add(pickup.item_id, pickup.amount)
	var item_name := Items.display_name(pickup.item_id)
	if added == 0:
		message.emit("No room in your backpack for %s" % item_name.to_lower())
		return
	if added < pickup.amount:
		pickup.amount -= added
		message.emit("Picked up %d %s, backpack full" % [added, item_name.to_lower()])
		prompt_changed.emit(pickup.prompt())
		return
	message.emit("Picked up %s" % item_name)
	_focused = null
	prompt_changed.emit("")
	pickup.queue_free()


## Uses the item in a backpack slot (from the backpack screen).
func use_slot(index: int) -> void:
	var id: String = inventory.get_slot(index).get("id", "")
	if id == "" or stats.dead or not Items.is_usable(id):
		return
	if Items.DEFS[id].has("read"):
		NewsReader.open_for(self)
		return
	if Items.DEFS[id].has("tool"):
		flashlight.toggle()
		return
	if Items.DEFS[id].has("fits"):
		flashlight.change_batteries()
		return
	if Items.DEFS[id].has("opens"):
		inventory.take_from_slot(index, 1)
		AtriumEvents.open_package(id, self)
		return
	inventory.take_from_slot(index, 1)
	# Said first, so what the item does (a stim's rush) can have the last word.
	message.emit("Used %s" % Items.display_name(id).to_lower())
	Items.apply(id, stats)


## Drops a whole backpack stack, or a worn item, on the ground in front.
func drop(kind: String, key: Variant) -> void:
	var id := ""
	var amount := 1
	if kind == "equipment":
		id = equipment.get_item(key)
		if id == "":
			return
		equipment.clear_slot(key)
	else:
		var taken := inventory.take_from_slot(key, 999)
		if taken.is_empty():
			return
		id = taken["id"]
		amount = taken["count"]
	var pickup := Pickup.new()
	pickup.item_id = id
	pickup.amount = amount
	var forward := -_model.global_basis.z
	forward.y = 0.0
	get_parent().add_child(pickup)
	pickup.global_position = global_position + forward.normalized() * DROP_DISTANCE
	message.emit("Dropped %s" % Items.display_name(id).to_lower())


func _use_item(id: String) -> void:
	if stats.dead:
		return
	if not inventory.remove(id):
		message.emit("No %s left" % Items.display_name(id).to_lower())
		return
	message.emit("Used %s" % Items.display_name(id).to_lower())
	Items.apply(id, stats)


# --- Levelling ------------------------------------------------------------------

## Puts the level and skills into effect: max health, punch damage and so on.
## Agility and Toughness are read as they're needed.
func _apply_progression() -> void:
	stats.set_max_health(SurvivalStats.MAX_VALUE + progression.bonus_health())
	stats.stamina_regen_scale = 1.0 + progression.bonus("endurance")
	stats.needs_scale = 1.0 - progression.bonus("metabolism")
	_fists.damage_scale = 1.0 + progression.bonus("strength")
	TattooInk.apply(_model, progression.ink)


func _on_levelled_up(level: int) -> void:
	message.emit("Level %d  ·  +%d max health  ·  skill point to spend [U]" % [level, roundi(Progression.HEALTH_PER_LEVEL)])


## Knocking someone out is worth experience by their level, once per body.
func _on_punch_landed(target: Node3D, _damage: float) -> void:
	var target_stats: Variant = target.get("stats")
	if target_stats is SurvivalStats and target_stats.dead and not target.has_meta("xp_given"):
		target.set_meta("xp_given", true)
		var gained := EnemyLevel.experience(int(target.get("level")))
		CombatText.popup(target, "+%d XP" % gained, Color(0.55, 0.9, 1.0), 0.8, 1.3, true)
		progression.add_xp(gained)


func _on_quest_updated(_quest_id: String, started: bool) -> void:
	if not started:
		progression.reward("quest_stage")


# --- Saves (SaveGame) ------------------------------------------------------------

## Everything about the survivor. `stand_at` (a Transform3D) is where to
## start them from instead of here: outside the door, if they're indoors.
func save_state(stand_at: Variant = null) -> Dictionary:
	var yaw := _pivot.rotation.y
	var at := global_position
	if stand_at is Transform3D:
		var forward := -(stand_at as Transform3D).basis.z
		yaw = atan2(-forward.x, -forward.z)
		at = (stand_at as Transform3D).origin
	return {
		"position": at, "yaw": yaw, "pitch": _boom.rotation.x, "facing": _model.rotation.y,
		"stats": stats.save_state(), "inventory": inventory.save_state(), "equipment": equipment.save_state(),
		"journal": journal.save_state(), "quests": quests.save_state(), "quest_choice": quests.save_choice(), "relations": relations.save_state(),
		"progression": progression.save_state(), "karma": karma.save_state(),
		"flashlight": flashlight.save_state(), "gun": gun.save_state(), "defence_hinted": _defence_hinted,
		"wounds": Wounds.save_of(self),
	}


## Before the HUD and quests are bound (World), so none of it is announced.
## Dying still puts them back at the gate, not here.
func load_state(state: Dictionary) -> void:
	inventory.load_state(state.get("inventory", []))
	equipment.load_state(state.get("equipment", {}))
	# The level sets max health, which the health goes under.
	progression.load_state(state.get("progression", {}))
	stats.load_state(state.get("stats", {}))
	journal.load_state(state.get("journal", {}))
	var last_written := journal.last_written
	quests.load_state(state.get("quests", []))
	quests.load_choice(state.get("quest_choice", {}))
	journal.last_written = last_written
	relations.load_state(state.get("relations", {}))
	karma.load_state(state.get("karma", {}))
	if not state.has("flashlight"):
		# Saved before there were any: they'd never have been given one.
		for id: String in [Flashlight.ITEM, Flashlight.BATTERIES]:
			inventory.add(id, STARTING_ITEMS[id])
	flashlight.load_state(state.get("flashlight", {}))
	gun.load_state(state.get("gun", {}))
	_defence_hinted = state.get("defence_hinted", false)
	Wounds.load_onto(self, state.get("wounds", []))
	global_position = state.get("position", _spawn)
	_pivot.rotation.y = state.get("yaw", 0.0)
	_boom.rotation.x = clampf(state.get("pitch", 0.0), MIN_PITCH, MAX_PITCH)
	_model.rotation.y = state.get("facing", 0.0)


## Dead: back to how things were when this run was last saved, if it was.
func _load_last_save() -> void:
	var slot := SaveGame.latest_of_run()
	if slot != "" and SaveGame.prepare(slot) == "":
		get_tree().change_scene_to_file(SaveGame.GAME_SCENE)


## Put down at the gate as you are, out of wherever you've fallen (AreaLoader).
func back_to_gate() -> void:
	global_position = _spawn
	velocity = Vector3.ZERO


func _respawn() -> void:
	inventory.clear()
	equipment.clear()
	_give_starting_items()
	flashlight.reset()
	gun.reset()
	stats.reset()
	Wounds.load_onto(self, [])
	_fists.cancel()
	_defence.reset()
	_crouch.reset()
	global_position = _spawn
	velocity = Vector3.ZERO
	_reactions.reset()
	_model.update_locomotion(0.0, true, SPRINT_SPEED)

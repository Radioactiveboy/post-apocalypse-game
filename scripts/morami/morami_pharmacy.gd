class_name MoramiPharmacy
extends Node3D
## The Morami Corporation Pharmacy, a double-width unit on the north concourse
## beside the lift lobby, and the only clean thing in the block. Morami are
## physicians to House Takahashi, and have kept the Emperor alive for
## generations; down here they sell pills.
##
## Built like the other shops (the node on the front line, centred on its two
## slots, concourse toward -Z, the unit running back to +Z). You go in through
## a scanner airlock (MoramiAirlock) that won't pass a drawn weapon, watched
## by a guard outside (MoramiGuard) and shock turrets under the ceiling
## (MoramiTurret). Inside, to the left as you enter, is the dispensary: Renji
## Seto (MoramiKeeper) behind a glass counter, selling from the "morami"
## trader. To the right is the Mora-Doc (MoraDoc). Straight ahead is the
## Takahashi Reserve (MoramiReserve), which you may look at.
##
## Draw a weapon in here, start on the pharmacist or reach for the Reserve and
## the turrets punish() you; if that would finish you, you're put out on the
## concourse instead.
##
## At curfew the guard walks in, thick shutters (MoramiShutter) come down over
## the windows and door, and a force field (MoramiField) lights up in front of
## the door. At first shift it all goes the other way.

const SIDE := 2
## Its two slots (Megablock skips the shops there).
const SLOTS: Array[int] = [1, 2]
const WIDTH := Megablock.SLOT_WIDTH * 2.0
const HALF := WIDTH / 2.0
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const CEILING := 4.0
const DOOR_HALF := MoramiAirlock.LEAF
const DOOR_HEIGHT := MoramiAirlock.HEIGHT
## Display windows either side of the door.
const WINDOW_X := Vector2(2.5, 7.35)
const WINDOW_Y := Vector2(0.55, 3.2)
## The dispensary counter.
const COUNTER_X := 2.4
const COUNTER_Z := 5.3
const COUNTER_DEPTH := 0.7
const COUNTER_HEIGHT := 1.05
const GLASS_TOP := 2.7
const KEEPER_SPOT := Vector3(5.0, 0.03, 6.55)
const DOC_SPOT := Vector3(-4.75, 0.02, 5.4)
const RESERVE_SPOT := Vector3(0.0, 0.0, 7.45)
const GUARD_SPOT := Vector3(2.15, 0.0, -0.75)
## Where he spends curfew, and the way there through the airlock.
const GUARD_NIGHT_SPOT := Vector3(1.0, 0.0, 4.1)
const GUARD_ROUTE: Array[Vector3] = [Vector3(1.2, 0.0, -1.15), Vector3(0.0, 0.0, -0.9), Vector3(0.0, 0.0, 3.7)]
const TURRETS: Array[Vector3] = [Vector3(1.9, CEILING, 4.3), Vector3(-1.9, CEILING, 4.3)]
## Seconds you get to put a weapon away once you've drawn it inside.
const GRACE := 5.0
## A burst from the turrets, once they've wound up. The damage of all those
## rounds is dealt in a few lumps, evenly through it.
const BURST_HITS := 5
const HIT_DAMAGE := 11.0
const HIT_GAP := 0.4
## Curfew, and somebody's still in the shop: they're told twice, with this
## many seconds to go after each, then the turrets see them out. If one burst
## doesn't do it there's another after EVICT_GAP.
const NOTICE_TIMES: Array[float] = [15.0, 10.0]
const NOTICES: Array[String] = [
	"Renji Seto: \"It's curfew, I'm afraid. Do take your symptoms outside.\"",
	"Renji Seto: \"Final notice. The door is behind you. The ceiling has fewer manners than I do.\"",
]
const EVICT_GAP := 3.0
## Health you're left with when they throw you out.
const EJECT_HEALTH := 10.0

@export var frontage_height := Megablock.CEILING

var keeper: MoramiKeeper
var airlock: MoramiAirlock

var _rng := RandomNumberGenerator.new()
var _turrets: Array[MoramiTurret] = []
## The rounds landing.
var _strike: AudioStreamPlayer3D
## How many of NOTICES they've had tonight, and seconds until the next step.
var _notices := 0
var _overstay := 0.0
var _told_to_stand_clear := false
var _hours: ShopHours
var _shutters: Array[MoramiShutter] = []
var _door_shutter: MoramiShutter
var _field: MoramiField
## Whichever of the two is on (GuardRota).
var _guard: MoramiGuard
var rota: GuardRota
## Goes up each time it opens or shuts, so a routine left behind gives up.
var _shift := 0
var _scan_line: Node3D
var _lights: Array[OmniLight3D] = []
var _light_levels: Array[float] = []
var _player: Node3D
var _was_open := true
## True once the clock has said whether it's curfew at the start.
var _settled := false
var _warning := 0.0
var _punishing := false
var _ejecting := false
var _holo: Node3D


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot in SLOTS


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOTS[0] + 1.0)


## True for anything `margin` metres or nearer to the front at `x` along
## `side`, so the megablock keeps its posters, tags and rubbish off it.
static func keeps_clear(side: int, x: float, margin := 0.6) -> bool:
	return side == SIDE and absf(x - center_x()) < HALF + margin


func _ready() -> void:
	_rng.seed = 7741
	_build_front()
	_build_shell()
	_build_dispensary()
	_build_window_display()
	_build_clinic()
	_build_centre()
	_build_lights()
	airlock = MoramiAirlock.new()
	airlock.name = "Airlock"
	airlock.passed.connect(func() -> void: keeper.greet())
	add_child(airlock)
	for spot in TURRETS:
		var turret := MoramiTurret.new()
		turret.name = "Turret"
		turret.position = spot
		add_child(turret, true)
		_turrets.append(turret)
	_strike = WorldSounds.emitter(self, 0.0, 1.0, 24.0)
	_strike.stream = WorldSounds.takes("morami_turret_hit", 3, 1.12)
	_add_keeper()
	_add_hours()
	_add_guard.call_deferred()


# --- Security ---------------------------------------------------------------------

func is_player_inside() -> bool:
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		return false
	var at := to_local(_player.global_position)
	return absf(at.x) < HALF and at.z > FRONT_WALL and at.z < DEPTH and absf(at.y) < 3.0


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
		return
	if _hours.is_open != _was_open:
		_set_open(_hours.is_open)
	_settled = true
	var distance := global_position.distance_to(_player.global_position)
	if distance > 30.0:
		return
	_holo.rotate_y(delta * 0.6)
	_scan_line.position.y = 2.0 + 0.98 * sin(Time.get_ticks_msec() * 0.0009)
	var inside := is_player_inside()
	for turret in _turrets:
		turret.track(_player.global_position + Vector3.UP * 1.2 if inside else Vector3.INF, delta)
	_police(delta, inside)
	_clear_out(delta, inside)


## A weapon out in the shop: a warning, then the ceiling.
func _police(delta: float, inside: bool) -> void:
	var armed := inside and to_local(_player.global_position).z > MoramiAirlock.INNER_Z and MoramiAirlock.armed(_player)
	if not armed:
		_warning = 0.0
		if not _punishing and _notices < NOTICES.size():
			_alert(false)
		return
	if _punishing or _ejecting or _player.get("input_locked"):
		return
	if _warning <= 0.0:
		_warning = GRACE
		_alert(true)
		keeper.say("Weapon away, please. The ceiling is counting.", 3.5)
		_player.emit_signal("message", "Morami security: \"Weapon drawn. You have five seconds.\"")
		return
	_warning -= delta
	if _warning <= 0.0:
		punish(_player)


## At curfew, sees off anybody still in the shop: two notices, then the
## ceiling. The front stays open for them till they're gone (ShopHours,
## _close_up()).
func _clear_out(delta: float, inside: bool) -> void:
	if not HiveClock.is_curfew(get_tree()):
		_notices = 0
		_overstay = 0.0
		_told_to_stand_clear = false
		return
	if not inside:
		# Back in again tonight, and they only get the last one.
		_notices = mini(_notices, NOTICES.size() - 1)
		_overstay = 0.0
		if not _told_to_stand_clear and _guard and _in_the_way():
			_told_to_stand_clear = true
			_guard.say("Curfew. Stand clear of the shutters.", 3.0)
		return
	# Their time doesn't run while they're in the chair, or can't move.
	if _punishing or _ejecting or MoraDocSession.busy or _player.get("input_locked"):
		return
	_overstay -= delta
	if _overstay > 0.0:
		return
	if _notices < NOTICES.size():
		_player.emit_signal("message", NOTICES[_notices])
		keeper.say("Curfew. Outside, please." if _notices == 0 else "Out. Now. Please.", 3.5)
		_overstay = NOTICE_TIMES[_notices]
		_notices += 1
		if _notices == NOTICES.size():
			_alert(true)
	else:
		_overstay = EVICT_GAP
		punish(_player)


## In the shop, or under where the shutters and field come down.
func _in_the_way() -> bool:
	return is_instance_valid(_player) and _hours.keep_clear.has_point(to_local(_player.global_position))


func _alert(on: bool) -> void:
	for turret in _turrets:
		turret.set_alert(on)


## Both turrets hose `foe` down. It isn't meant to kill, only to be
## remembered: anyone it would finish wakes up outside.
func punish(foe: Node) -> void:
	if _punishing or _ejecting:
		return
	var stats: SurvivalStats = foe.get("stats")
	if stats == null or stats.dead:
		return
	_punishing = true
	_alert(true)
	for turret in _turrets:
		turret.open_fire(foe as Node3D)
	await get_tree().create_timer(MoramiTurret.SPIN_UP + 0.1).timeout
	for hit in BURST_HITS:
		if not is_instance_valid(foe) or stats.dead or not is_player_inside():
			break
		ShockJolt.play(foe as Node3D, MoramiTurret.CHARGE, HIT_GAP + 0.3)
		_strike.global_position = (foe as Node3D).global_position + Vector3.UP
		_strike.play()
		if stats.health <= HIT_DAMAGE + 1.0:
			_eject(foe as Node3D, stats)
			break
		var turret := _turrets[hit % _turrets.size()]
		Wounds.strike(foe as Node3D, HIT_DAMAGE, self, (foe as Node3D).global_position - turret.global_position, "burn")
		await get_tree().create_timer(HIT_GAP).timeout
	for turret in _turrets:
		turret.cease()
	_punishing = false
	_warning = 0.0
	_alert(false)


## Out cold, and out on the concourse.
func _eject(foe: Node3D, stats: SurvivalStats) -> void:
	_ejecting = true
	foe.set("input_locked", true)
	var layer := CanvasLayer.new()
	layer.layer = 20
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.75, 0.95, 1.0, 0.0)
	layer.add_child(shade)
	get_tree().current_scene.add_child(layer)
	var tween := layer.create_tween()
	tween.tween_property(shade, "color", Color(0.75, 0.95, 1.0, 0.9), 0.06)
	tween.tween_property(shade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.5)
	tween.tween_interval(1.4)
	await tween.finished
	if is_instance_valid(foe):
		foe.global_position = to_global(Vector3(0.0, 0.1, -2.4))
		foe.set("velocity", Vector3.ZERO)
		if not stats.dead:
			stats.heal(maxf(EJECT_HEALTH - stats.health, 0.0))
		foe.set("input_locked", false)
		foe.emit_signal("message", "You come to on the concourse. Somebody has straightened your collar.")
	_ejecting = false
	var back := layer.create_tween()
	back.tween_property(shade, "color:a", 0.0, 1.0)
	back.tween_callback(layer.queue_free)


# --- Hours -------------------------------------------------------------------------

func _add_hours() -> void:
	_hours = ShopHours.new()
	_hours.name = "ShopHours"
	_hours.trader = "morami"
	# The shop, and the strip of concourse the shutters and field come down on.
	_hours.keep_clear = AABB(Vector3(-HALF, -1.0, -1.1), Vector3(WIDTH, 5.0, DEPTH + 1.1))
	add_child(_hours)
	for side: float in [-1.0, 1.0]:
		_shutters.append(_add_shutter(side * (WINDOW_X.x + WINDOW_X.y) / 2.0, WINDOW_X.y - WINDOW_X.x + 0.2, 3.5, 2.5))
	_door_shutter = _add_shutter(0.0, DOOR_HALF * 2.0 + 0.2, 3.2, 1.7)
	_field = MoramiField.new()
	_field.name = "ForceField"
	_field.position = Vector3(0.0, 0.0, -0.36)
	add_child(_field)


func _add_shutter(x: float, width: float, height: float, crest_size: float) -> MoramiShutter:
	var shutter := MoramiShutter.new()
	shutter.name = "Shutter"
	shutter.width = width
	shutter.height = height
	shutter.crest_size = crest_size
	shutter.position = Vector3(x, 0.0, -0.11)
	add_child(shutter, true)
	return shutter


func _set_open(open: bool) -> void:
	_was_open = open
	_shift += 1
	# Already curfew when the level loads: no show.
	var animate := _settled
	airlock.set_shop_open(open)
	for i in _lights.size():
		_lights[i].light_energy = _light_levels[i] * (1.0 if open else 0.3)
	if not animate and not open and _in_the_way():
		# Loaded a game saved in here after curfew: they can still get out.
		_close_up(_shift)
	elif not animate:
		_shut_front(not open, false)
		if _guard:
			_place_guard(open)
	elif open:
		_open_up(_shift)
	else:
		_close_up(_shift)


func _shut_front(shut: bool, animate: bool) -> void:
	for shutter in _shutters:
		shutter.set_open(not shut, animate)
	_door_shutter.set_open(not shut, animate)
	_field.set_on(shut, animate)


## Windows first, then the door once the guard's through it, then the field.
func _close_up(shift: int) -> void:
	for shutter in _shutters:
		shutter.set_open(false)
	if _guard:
		# He finishes any argument he's in before he goes.
		while is_instance_valid(_guard) and _guard.is_fighting():
			await get_tree().create_timer(0.5).timeout
			if shift != _shift:
				return
		_guard.say("Curfew. Morami is closed.", 3.0)
		await _march_guard(false)
		if shift != _shift or not is_inside_tree():
			return
	# Somebody may have slipped in behind him: don't shut them in.
	while _in_the_way():
		await get_tree().create_timer(0.5).timeout
		if shift != _shift:
			return
	_door_shutter.set_open(false)
	await get_tree().create_timer(MoramiShutter.TIME).timeout
	if shift == _shift:
		_field.set_on(true)


func _open_up(shift: int) -> void:
	_field.set_on(false)
	await get_tree().create_timer(0.8).timeout
	if shift != _shift:
		return
	for shutter in _shutters:
		shutter.set_open(true)
	_door_shutter.set_open(true)
	await get_tree().create_timer(MoramiShutter.TIME).timeout
	if shift == _shift and _guard:
		await _march_guard(true)


## Walks him through the airlock, which is held open for him.
func _march_guard(out: bool) -> void:
	var points: Array[Vector3] = []
	for point in GUARD_ROUTE:
		points.append(to_global(point))
	points.append(to_global(GUARD_NIGHT_SPOT))
	if out:
		points.reverse()
		points.append(to_global(GUARD_SPOT))
	airlock.hold_open = true
	_guard.march(points, to_global(_guard_facing(out)))
	while is_inside_tree() and is_instance_valid(_guard) and _guard.is_marching():
		await get_tree().physics_frame
	airlock.hold_open = false


func _place_guard(outside: bool) -> void:
	_guard.global_position = to_global(GUARD_SPOT if outside else GUARD_NIGHT_SPOT)
	var facing := to_global(_guard_facing(outside))
	_guard.model.face_direction(facing - _guard.global_position, 0.1)
	_guard.face(facing)


## A point to look at: out over the concourse, or back at the door.
static func _guard_facing(outside: bool) -> Vector3:
	return GUARD_SPOT + Vector3(-0.25, 0.0, -5.0) if outside else Vector3(0.3, 0.0, 0.0)


# --- People -------------------------------------------------------------------------

func _add_keeper() -> void:
	keeper = MoramiKeeper.new()
	keeper.name = "RenjiSeto"
	keeper.pharmacy = self
	keeper.position = KEEPER_SPOT
	add_child(keeper)
	# Npc turns in world space, so undo the side's turn.
	keeper.global_rotation = Vector3.ZERO
	keeper.face(to_global(Vector3(KEEPER_SPOT.x, 1.5, 0.0)))
	keeper.model.face_direction(to_global(Vector3(KEEPER_SPOT.x, 0.0, 0.0)) - keeper.global_position, 0.1)


func _add_guard() -> void:
	var guard := MoramiGuard.new()
	guard.name = "MoramiGuard"
	# On the level itself, so he can walk about after you in a fight.
	var level: Node = self
	while level and not level is Megablock:
		level = level.get_parent()
	(level if level else get_parent()).add_child(guard)
	var relief := MoramiGuard.new()
	relief.name = "MoramiNightGuard"
	GuardCast.recast(relief, GuardCast.COMPANIES["morami"]["set"])
	(level if level else get_parent()).add_child(relief)
	var post := to_global(GUARD_SPOT)
	var facing := to_global(_guard_facing(true)) - post
	facing.y = 0.0
	rota = GuardCast.rota("morami", guard, relief, post, facing.normalized())
	rota.way_home = [GuardCast.nearest_way_out(post)] as Array[Vector3]
	# Not once he's shut in for the night, or on his way in or out.
	rota.ready_to_change = func() -> bool: return _was_open and not _guard.is_marching()
	rota.changed.connect(_on_guard_changed)
	add_child(rota)


## Another of them has the post, which for the night is inside.
func _on_guard_changed(who: Node3D) -> void:
	_guard = who as MoramiGuard
	if not _was_open:
		_place_guard(false)


# --- Front ----------------------------------------------------------------------------

func _build_front() -> void:
	var white := MoramiKit.porcelain()
	var black := MoramiKit.lacquer()
	var gold := MoramiKit.gold()
	var z := FRONT_WALL / 2.0
	# Each half on its own, so the web renderer's light limit goes further.
	for side: float in [-1.0, 1.0]:
		var batch := MeshBatch.new()
		var win_w := WINDOW_X.y - WINDOW_X.x
		var win_x := side * (WINDOW_X.x + WINDOW_X.y) / 2.0
		var win_h := WINDOW_Y.y - WINDOW_Y.x
		var win_y := (WINDOW_Y.x + WINDOW_Y.y) / 2.0
		# Piers beside the door and at the end, sill and head.
		_block(batch, black, side * DOOR_HALF, side * WINDOW_X.x, 0.0, 3.6)
		_block(batch, white, side * WINDOW_X.y, side * HALF, 0.0, 3.6)
		_block(batch, black, side * WINDOW_X.x, side * WINDOW_X.y, 0.0, WINDOW_Y.x)
		_block(batch, black, side * WINDOW_X.x, side * WINDOW_X.y, WINDOW_Y.y, 3.6)
		# Armoured glass, frameless but for a gold line.
		batch.box(MoramiKit.glass(), Vector3(win_w, win_h, 0.05), _at(win_x, win_y, 0.1))
		batch.box(gold, Vector3(win_w, 0.025, 0.06), _at(win_x, WINDOW_Y.x + 0.012, 0.03), false)
		batch.box(gold, Vector3(win_w, 0.025, 0.06), _at(win_x, WINDOW_Y.y - 0.012, 0.03), false)
		batch.box(MoramiKit.jade(1.8), Vector3(win_w, 0.03, 0.02), _at(win_x, 0.12, -0.005), false)
		# Etched band across the glass at waist height.
		batch.box(MoramiKit.glass(Color(0.85, 1.0, 0.97, 0.2)), Vector3(win_w, 0.34, 0.012), _at(win_x, 1.0, 0.066), false)
		# White fins up the wall above the sign.
		var x := 2.2
		while x < HALF - 0.1:
			batch.box(white, Vector3(0.1, frontage_height - 5.75, 0.22), _at(side * x, (frontage_height + 5.75) / 2.0, -0.1), false)
			x += 0.52
		_block(batch, MoramiKit.ash(), side * 1.9, side * HALF, 3.6, frontage_height)
		# A blade of light down the door pier and at the far end.
		batch.box(MoramiKit.jade(2.4), Vector3(0.03, 3.5, 0.02), _at(side * (WINDOW_X.x - 0.2), 1.8, -0.008), false)
		batch.box(MoramiKit.jade(2.4), Vector3(0.03, 3.5, 0.02), _at(side * (HALF - 0.12), 1.8, -0.008), false)
		batch.build(self, "Front%s" % ("Left" if side > 0.0 else "Right"))

	var batch := MeshBatch.new()
	# Over the door, and the black panel the crest hangs on.
	_block(batch, black, -DOOR_HALF, DOOR_HALF, DOOR_HEIGHT, 3.6)
	_block(batch, black, -1.9, 1.9, 3.6, frontage_height)
	# The sign band, standing proud, a gold line top and bottom.
	batch.box(black, Vector3(WIDTH - 0.1, 1.9, 0.34), _at(0.0, 4.65, -0.14), false)
	for y: float in [3.7, 5.6]:
		batch.box(gold, Vector3(WIDTH - 0.1, 0.03, 0.36), _at(0.0, y, -0.14), false)
	# A white canopy over the door, lit underneath.
	batch.bevel_box(white, Vector3(3.6, 0.12, 1.1), _at(0.0, 3.3, -0.55), 0.03, false)
	batch.box(MoramiKit.light_panel(1.4), Vector3(3.2, 0.012, 0.7), _at(0.0, 3.234, -0.55), false)
	batch.box(gold, Vector3(3.6, 0.02, 0.012), _at(0.0, 3.3, -1.106), false)
	MoramiKit.crest(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 7.65, -0.12)), 1.25, gold, MoramiKit.light_panel(2.6), MoramiKit.jade(4.0))
	# Black stone at the threshold, a jade line leading in.
	batch.box(black, Vector3(3.4, 0.02, 1.7), _at(0.0, 0.01, -0.9), false)
	for x: float in [-1.35, 1.35]:
		batch.box(MoramiKit.jade(1.8), Vector3(0.025, 0.012, 1.7), _at(x, 0.018, -0.9), false)
	# Bollards: nobody drives a hauler through this window.
	for x: float in [-6.6, -4.9, -3.2, 3.2, 4.9, 6.6]:
		batch.cylinder(black, 0.09, 0.85, _at(x, 0.425, -1.5), true, true, 20)
		batch.cylinder(MoramiKit.jade(2.4), 0.092, 0.025, _at(x, 0.7, -1.5), false, false, 20)
		batch.cylinder(gold, 0.095, 0.02, _at(x, 0.85, -1.5), true, false, 20)
	# House Takahashi's taste: an upswept eave over the sign, and lacquer
	# tablets either side of the crest that read "never ageing, long life".
	MoramiKit.eave(batch, Vector3(0.0, 5.72, -0.3), WIDTH - 0.3, 0.6)
	for x: float in [-3.3, 3.3]:
		batch.box(gold, Vector3(1.24, 2.74, 0.1), _at(x, 7.75, -0.27), false)
		batch.box(black, Vector3(1.18, 2.68, 0.12), _at(x, 7.75, -0.275), false)
	# "Pharmacy" on lit paper lanterns, one each side of the door.
	for x: float in [-2.15, 2.15]:
		batch.box(MegablockKit.glow(Color(0.95, 0.93, 0.84), 1.0), Vector3(0.4, 0.84, 0.3), _at(x, 2.62, -0.2), false)
		for y: float in [2.17, 3.07]:
			batch.box(black, Vector3(0.46, 0.06, 0.36), _at(x, y, -0.2), false)
	batch.build(self, "FrontCentre")
	# Read right to left, the old way.
	MoramiKit.kanji(self, "furo", Vector3(-3.3, 7.75, -0.345), 2.3, MoramiKit.GOLD, 180.0)
	MoramiKit.kanji(self, "choju", Vector3(3.3, 7.75, -0.345), 2.3, MoramiKit.GOLD, 180.0)
	for x: float in [-2.15, 2.15]:
		MoramiKit.kanji(self, "yakkyoku", Vector3(x, 2.62, -0.36), 0.7, Color(0.05, 0.03, 0.03), 180.0)

	MoramiKit.lettering(self, "MORAMI", Vector3(0.0, 4.84, -0.34), 0.95, MoramiKit.light_panel(2.6), 180.0, 500, 14, 0.06)
	MoramiKit.lettering(self, "PHARMACY", Vector3(0.0, 4.02, -0.33), 0.24, MoramiKit.jade(2.6), 180.0, 500, 22, 0.03)
	MoramiKit.label(self, "PHYSICIANS TO HOUSE TAKAHASHI", Vector3(5.1, 4.02, -0.32), 180.0, 0.15, MoramiKit.GOLD, 500)
	MoramiKit.label(self, "LONGER LIVES SINCE BEFORE YOURS", Vector3(-5.1, 4.02, -0.32), 180.0, 0.15, MoramiKit.GOLD, 500)
	MoramiKit.label(self, "DISPENSARY", Vector3(4.9, 1.0, 0.055), 180.0, 0.13, Color(0.04, 0.1, 0.1, 0.9), 700)
	MoramiKit.label(self, "MORA-DOC  ·  SEEN IN SECONDS", Vector3(-4.9, 1.0, 0.055), 180.0, 0.13, Color(0.04, 0.1, 0.1, 0.9), 700)
	MoramiKit.label(self, "WEAPONS AWAY\nHANDS VISIBLE", Vector3(1.84, 1.45, -0.01), 180.0, 0.042, MoramiKit.JADE)
	GrimeKit.security_camera(self, Vector3(2.0, 3.45, -0.02), 180.0)
	GrimeKit.security_camera(self, Vector3(-2.0, 3.45, -0.02), 180.0)


## A solid stretch of the front wall between two x's and two heights.
func _block(batch: MeshBatch, material: Material, x0: float, x1: float, y0: float, y1: float) -> void:
	batch.box(material, Vector3(absf(x1 - x0), y1 - y0, FRONT_WALL), _at((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0))


# --- Shell ------------------------------------------------------------------------------

func _build_shell() -> void:
	var white := MoramiKit.porcelain()
	var deep := DEPTH - FRONT_WALL
	var mid := FRONT_WALL + deep / 2.0
	for side: float in [-1.0, 1.0]:
		# Floor, ceiling and side wall of each half.
		var batch := MeshBatch.new()
		var cx := side * HALF / 2.0
		batch.box(MegablockKit.flat(Color(0.66, 0.69, 0.69), 0.12), Vector3(HALF, 0.02, deep), _at(cx, 0.005, mid), false)
		var seam := MegablockKit.flat(Color(0.2, 0.23, 0.24), 0.4)
		for k in range(1, 9):
			batch.box(seam, Vector3(0.012, 0.004, deep), _at(side * k * 1.0, 0.0155, mid), false)
		for k in range(1, 9):
			batch.box(seam, Vector3(HALF, 0.004, 0.012), _at(cx, 0.0155, FRONT_WALL + k * 0.95), false)
		batch.box(white, Vector3(HALF, 0.3, deep), _at(cx, CEILING + 0.15, mid))
		# Ceiling panels in black shadow gaps.
		for z: float in [2.2, 4.4, 6.6]:
			batch.box(MoramiKit.lacquer(), Vector3(4.9, 0.02, 0.62), _at(side * 4.7, CEILING - 0.01, z), false)
			batch.box(MoramiKit.light_panel(1.25), Vector3(4.8, 0.02, 0.5), _at(side * 4.7, CEILING - 0.018, z), false)
		# The left wall is this unit's own; on the right the lift lobby's wall
		# stands a hand's breadth beyond, so face that too.
		var wall_x := -HALF + SIDE_WALL / 2.0 if side < 0.0 else HALF - 0.05
		var wall_w := SIDE_WALL if side < 0.0 else 0.1
		batch.box(MoramiKit.ash(), Vector3(wall_w, CEILING, deep), _at(wall_x, CEILING / 2.0, mid))
		var face_x := side * (HALF - (SIDE_WALL if side < 0.0 else 0.1))
		for k in 8:
			batch.bevel_box(white, Vector3(0.05, 3.5, deep / 8.0 - 0.03), _at(face_x - side * 0.02, 2.0, FRONT_WALL + deep * (k + 0.5) / 8.0), 0.012, false)
		# Three shoji screens let into the panels.
		for z: float in [1.9, 4.2, 6.5]:
			MoramiKit.shoji(batch, Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(face_x - side * 0.06, 2.35, z)), Vector2(1.6, 2.1), 4, 6)
		batch.box(MoramiKit.jade(1.6), Vector3(0.02, 0.03, deep), _at(face_x - side * 0.02, 0.12, mid), false)
		batch.box(MoramiKit.gold(), Vector3(0.02, 0.02, deep), _at(face_x - side * 0.05, 1.12, mid), false)
		# The back wall, up to the concourse ceiling, solid.
		batch.box(MegablockKit.old_concrete(), Vector3(HALF, frontage_height, BACK_WALL), _at(cx, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0))
		batch.box(white, Vector3(HALF, CEILING, 0.04), _at(cx, CEILING / 2.0, DEPTH - 0.02), false)
		batch.build(self, "Shell%s" % ("Left" if side > 0.0 else "Right"))
	# The dividing wall carries on up behind the front, like its neighbours'.
	var upper := MeshBatch.new()
	upper.box(MegablockKit.old_concrete(), Vector3(SIDE_WALL, frontage_height - CEILING, deep), _at(-HALF + SIDE_WALL / 2.0, (frontage_height + CEILING) / 2.0, mid))
	# A staff door onto the service corridor: white, seamless, no handle.
	var out := DEPTH + BACK_WALL
	upper.box(MoramiKit.porcelain(), Vector3(1.3, 2.4, 0.06), _at(5.0, 1.2, out + 0.02))
	upper.box(MoramiKit.jade(1.5), Vector3(1.34, 0.03, 0.03), _at(5.0, 2.42, out + 0.04), false)
	upper.box(MoramiKit.lacquer(), Vector3(0.16, 0.26, 0.06), _at(5.95, 1.3, out + 0.03), false)
	upper.box(MegablockKit.glow(MoramiKit.WARN, 4.0), Vector3(0.03, 0.03, 0.02), _at(5.95, 1.38, out + 0.06), false)
	MoramiKit.crest(upper, _at(5.0, 1.75, out + 0.06), 0.16, MoramiKit.gold(), MoramiKit.gold(), MoramiKit.jade())
	upper.build(self, "Upper")
	var staff := CardLockDoor.new()
	staff.name = "StaffDoor"
	staff.owner_name = "Morami Corporation"
	staff.card_item = "morami_keycard"
	staff.description = "A white door, wiped clean this morning by the look of it, in a corridor nobody has wiped in thirty years. No handle, no hinge, no gap. The reader's red light looks at you the way the ceiling does inside."
	staff.position = Vector3(5.2, 0.0, out + 0.6)
	add_child(staff)


# --- The dispensary ---------------------------------------------------------------------

func _build_dispensary() -> void:
	var white := MoramiKit.porcelain()
	var black := MoramiKit.lacquer()
	var right := HALF - 0.1
	var length := right - COUNTER_X
	var cx := (COUNTER_X + right) / 2.0
	var cz := COUNTER_Z + COUNTER_DEPTH / 2.0
	var batch := MeshBatch.new()
	# The counter: white, floating on a line of jade, black glass on top.
	batch.box(black, Vector3(length - 0.1, 0.14, COUNTER_DEPTH - 0.14), _at(cx, 0.07, cz), false)
	batch.box(MoramiKit.jade(2.0), Vector3(length - 0.1, 0.02, 0.02), _at(cx, 0.13, COUNTER_Z + 0.06), false)
	batch.bevel_box(white, Vector3(length, COUNTER_HEIGHT - 0.16, COUNTER_DEPTH), _at(cx, 0.14 + (COUNTER_HEIGHT - 0.16) / 2.0, cz), 0.03, false)
	batch.bevel_box(black, Vector3(length + 0.04, 0.04, COUNTER_DEPTH + 0.1), _at(cx, COUNTER_HEIGHT, cz), 0.01, false)
	for k in 4:
		batch.box(MoramiKit.gold(), Vector3(0.012, 0.8, 0.01), _at(COUNTER_X + length * (k + 1) / 5.0, 0.57, COUNTER_Z - 0.004), false)
	MoramiKit.crest(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(cx, 0.6, COUNTER_Z - 0.01)), 0.2, MoramiKit.gold(), MoramiKit.gold(), MoramiKit.jade())
	batch.add_solid(Vector3(length, COUNTER_HEIGHT, COUNTER_DEPTH), _at(cx, COUNTER_HEIGHT / 2.0, cz))
	# Armoured glass across it, and down the open end to the back wall.
	var glass_h := GLASS_TOP - COUNTER_HEIGHT
	batch.box(MoramiKit.glass(), Vector3(length, glass_h, 0.04), _at(cx, COUNTER_HEIGHT + glass_h / 2.0, cz))
	batch.box(MoramiKit.gold(), Vector3(length, 0.025, 0.05), _at(cx, GLASS_TOP, cz), false)
	var end_z := (cz + DEPTH) / 2.0
	batch.box(MoramiKit.glass(Color(0.7, 0.95, 0.9, 0.16)), Vector3(0.04, GLASS_TOP, DEPTH - cz), _at(COUNTER_X, GLASS_TOP / 2.0, end_z))
	batch.box(MoramiKit.gold(), Vector3(0.05, 0.025, DEPTH - cz), _at(COUNTER_X, GLASS_TOP, end_z), false)
	for x: float in [COUNTER_X, COUNTER_X + length / 2.0, right - 0.02]:
		batch.box(MoramiKit.gold(), Vector3(0.03, glass_h, 0.05), _at(x, COUNTER_HEIGHT + glass_h / 2.0, cz), false)
	batch.box(MoramiKit.gold(), Vector3(0.03, GLASS_TOP, 0.03), _at(COUNTER_X, GLASS_TOP / 2.0, DEPTH - 0.06), false)
	# A drawer that runs through the glass, and a speaking slot beside it.
	var tray_x := KEEPER_SPOT.x
	batch.box(MoramiKit.chrome(), Vector3(0.44, 0.07, 0.56), _at(tray_x, COUNTER_HEIGHT + 0.045, cz), false)
	batch.box(black, Vector3(0.4, 0.02, 0.5), _at(tray_x, COUNTER_HEIGHT + 0.075, cz), false)
	for k in 5:
		batch.box(black, Vector3(0.16, 0.008, 0.012), _at(tray_x + 0.6, 1.45 + k * 0.022, cz - 0.022), false)
	# His terminal, and a rack of samples.
	batch.box(black, Vector3(0.5, 0.32, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(tray_x + 1.15, 1.32, cz + 0.2)), false)
	batch.box(MoramiKit.jade(0.7), Vector3(0.46, 0.28, 0.004), Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(tray_x + 1.15, 1.322, cz + 0.214)), false)
	batch.build(self, "Counter", false)

	# The wall of medicine behind him: lit from behind, edged in gold.
	var wall := MeshBatch.new()
	var x0 := COUNTER_X + 0.35
	var x1 := right - 0.2
	var back := DEPTH - 0.06
	wall.box(black, Vector3(x1 - x0 + 0.16, 2.75, 0.06), _at((x0 + x1) / 2.0, 1.95, back), false)
	wall.box(MegablockKit.glow(Color(0.8, 0.95, 0.95), 0.75), Vector3(x1 - x0, 2.6, 0.02), _at((x0 + x1) / 2.0, 1.95, back - 0.035), false)
	for k in 5:
		var y := 0.72 + k * 0.5
		wall.box(white, Vector3(x1 - x0, 0.025, 0.3), _at((x0 + x1) / 2.0, y, back - 0.18), false)
		wall.box(MoramiKit.gold(), Vector3(x1 - x0, 0.012, 0.008), _at((x0 + x1) / 2.0, y, back - 0.334), false)
		MoramiKit.stock_row(wall, Vector3(x1, y + 0.013, back - 0.2), Vector3(x0, y + 0.013, back - 0.2), _rng)
	for k in 4:
		wall.box(black, Vector3(0.03, 2.65, 0.32), _at(lerpf(x0, x1, k / 3.0), 1.95, back - 0.17), false)
	wall.box(white, Vector3(x1 - x0 + 0.16, 0.56, 0.5), _at((x0 + x1) / 2.0, 0.28, back - 0.22))
	wall.build(self, "MedicineWall", false)
	MoramiKit.lettering(self, "DISPENSARY", Vector3((x0 + x1) / 2.0, 3.6, DEPTH - 0.06), 0.2, MoramiKit.jade(2.4), 180.0, 500, 16, 0.03)
	MoramiKit.label(self, "SPEAK CLEARLY. PAY PROMPTLY.", Vector3(tray_x, 2.5, cz - 0.03), 180.0, 0.05, Color(0.8, 1.0, 0.95, 0.85))


## What the concourse sees in the left-hand window: three plinths, a capsule
## turning in the air over the middle one.
func _build_window_display() -> void:
	var batch := MeshBatch.new()
	var black := MoramiKit.lacquer()
	for k in 3:
		var x := 3.5 + k * 1.4
		var h := 0.95 if k == 1 else 0.75
		batch.bevel_box(MoramiKit.porcelain(), Vector3(0.6, h, 0.6), _at(x, h / 2.0, 1.0), 0.02)
		batch.box(MoramiKit.gold(), Vector3(0.61, 0.015, 0.61), _at(x, h - 0.05, 1.0), false)
		batch.box(black, Vector3(0.56, 0.02, 0.56), _at(x, h + 0.01, 1.0), false)
		if k == 1:
			batch.cylinder(MoramiKit.jade(3.0), 0.16, 0.012, _at(x, h + 0.025, 1.0), true, false, 28)
		elif k == 2:
			MoramiKit.bonsai(batch, Vector3(x, h + 0.02, 1.0))
		else:
			MoramiKit.stock_row(batch, Vector3(x + 0.28, h + 0.02, 0.92), Vector3(x - 0.4, h + 0.02, 0.92), _rng)
	# A bench to wait on, facing the counter.
	batch.bevel_box(MoramiKit.porcelain(), Vector3(2.6, 0.1, 0.46), _at(5.4, 0.42, 2.5), 0.03, false)
	batch.bevel_box(MoramiKit.cushion(), Vector3(2.5, 0.05, 0.42), _at(5.4, 0.48, 2.5), 0.02, false)
	for x: float in [4.5, 6.3]:
		batch.box(black, Vector3(0.08, 0.38, 0.36), _at(x, 0.19, 2.5), false)
	batch.add_solid(Vector3(2.6, 0.5, 0.46), _at(5.4, 0.25, 2.5))
	batch.build(self, "Display", false)
	_holo = Node3D.new()
	_holo.name = "HoloCapsule"
	_holo.position = Vector3(4.9, 1.62, 1.0)
	add_child(_holo)
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.15
	capsule.height = 0.62
	capsule.radial_segments = 20
	capsule.rings = 6
	capsule.material = MegablockKit.holo_material(MoramiKit.JADE, 0.22)
	var pill := MeshInstance3D.new()
	pill.mesh = capsule
	pill.rotation.z = 0.7
	pill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_holo.add_child(pill)


# --- The clinic ----------------------------------------------------------------------------

func _build_clinic() -> void:
	var doc := MoraDoc.new()
	doc.name = "MoraDoc"
	doc.position = DOC_SPOT
	add_child(doc)
	var black := MoramiKit.lacquer()
	var batch := MeshBatch.new()
	# A black circle on the white floor, ringed in jade.
	batch.cylinder(MoramiKit.jade(1.4), 1.72, 0.01, _at(DOC_SPOT.x, 0.017, DOC_SPOT.z), true, false, 56)
	batch.cylinder(black, 1.68, 0.012, _at(DOC_SPOT.x, 0.018, DOC_SPOT.z), true, false, 56)
	# Its record of you, on the wall behind: screens either side of the crest.
	batch.box(black, Vector3(4.6, 2.5, 0.05), _at(DOC_SPOT.x, 2.0, DEPTH - 0.06), false)
	MoramiKit.crest(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(DOC_SPOT.x, 2.35, DEPTH - 0.1)), 0.5, MoramiKit.gold(), MoramiKit.jade(2.0), MoramiKit.jade(3.0))
	for side: float in [-1.0, 1.0]:
		# The scan's own screen is darker, so the figure stands out.
		var glow := FurnitureKit.screen(MoramiKit.JADE, 0.22 if side > 0.0 else 0.045)
		batch.quad(glow, Vector2(1.3, 2.1), Transform3D(Basis(Vector3.UP, PI), Vector3(DOC_SPOT.x + side * 1.5, 2.0, DEPTH - 0.09)))
	# A heartbeat along the left-hand one, the anatomical scan on the right.
	var ink := MoramiKit.jade(2.6)
	var beat: Array[Vector2] = [Vector2(-0.55, 0.0), Vector2(-0.25, 0.0), Vector2(-0.18, 0.1), Vector2(-0.12, 0.0), Vector2(-0.04, 0.0), Vector2(0.02, 0.36), Vector2(0.09, -0.2), Vector2(0.14, 0.0), Vector2(0.28, 0.0), Vector2(0.36, 0.08), Vector2(0.43, 0.0), Vector2(0.55, 0.0)]
	for k in beat.size() - 1:
		batch.rod(ink, 0.008, Vector3(DOC_SPOT.x + 1.5 - beat[k].x, 2.45 + beat[k].y, DEPTH - 0.1), Vector3(DOC_SPOT.x + 1.5 - beat[k + 1].x, 2.45 + beat[k + 1].y, DEPTH - 0.1))
	# Steel worktop along the end wall, instruments laid out exactly.
	var wx := -HALF + SIDE_WALL + 0.32
	batch.bevel_box(MoramiKit.porcelain(), Vector3(0.55, 0.86, 2.6), _at(wx, 0.43, 6.4), 0.02)
	batch.box(black, Vector3(0.58, 0.03, 2.64), _at(wx, 0.875, 6.4), false)
	MoramiKit.stock_row(batch, Vector3(wx - 0.1, 0.89, 5.2), Vector3(wx - 0.1, 0.89, 7.6), _rng)
	for k in 6:
		batch.box(MoramiKit.chrome(), Vector3(0.18, 0.008, 0.014), _at(wx + 0.14, 0.895, 5.5 + k * 0.09), false)
	# A low glass balustrade with a way through, so the queue knows its place.
	for span: Vector2 in [Vector2(-7.6, -5.9), Vector2(-3.6, -1.9)]:
		var mid_x := (span.x + span.y) / 2.0
		batch.box(MoramiKit.glass(Color(0.7, 0.95, 0.9, 0.14)), Vector3(span.y - span.x, 0.9, 0.03), _at(mid_x, 0.5, 3.35))
		batch.box(MoramiKit.gold(), Vector3(span.y - span.x, 0.025, 0.05), _at(mid_x, 0.96, 3.35), false)
	batch.build(self, "Clinic", false)
	_build_scan(Vector3(DOC_SPOT.x - 1.5, 2.0, DEPTH - 0.1))
	MoramiKit.lettering(self, "MORA-DOC", Vector3(DOC_SPOT.x, 3.6, DEPTH - 0.06), 0.2, MoramiKit.jade(2.4), 180.0, 500, 16, 0.03)
	MoramiKit.label(self, "PATIENT: NEXT\nPROGNOSIS: IMPROVABLE", Vector3(DOC_SPOT.x + 1.5, 1.6, DEPTH - 0.1), 180.0, 0.05, MoramiKit.JADE)
	MoramiKit.label(self, "QUICK ONCE-OVER   %d KIN" % MoraDocSession.PRICE, Vector3(DOC_SPOT.x, 1.55, DEPTH - 0.1), 180.0, 0.055, MoramiKit.GOLD)
	MoramiKit.label(self, "FULL SERVICE   %d KIN" % MoraDocSession.FULL_PRICE, Vector3(DOC_SPOT.x, 1.4, DEPTH - 0.1), 180.0, 0.055, MoramiKit.GOLD)


## The anatomical figure on the right-hand screen (tools/morami/anatomy.py),
## with callouts and a line that sweeps up and down it.
func _build_scan(at: Vector3) -> void:
	var figure := Sprite3D.new()
	figure.name = "Anatomy"
	figure.texture = load("res://assets/signs/morami_anatomy.png")
	figure.pixel_size = 1.96 / figure.texture.get_height()
	figure.double_sided = false
	figure.modulate = Color(1.6, 1.6, 1.6)
	figure.position = at
	figure.rotation.y = PI
	figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(figure)
	# Heights up the screen from its middle, and which way the note sits.
	for note: Array in [["SKULL", 0.86, 1.0], ["HEART", 0.48, -1.0], ["SPINE", 0.24, 1.0], ["PELVIS", 0.07, -1.0], ["KNEE", -0.48, 1.0]]:
		var side: float = note[2]
		MoramiKit.label(self, note[0], at + Vector3(side * 0.52, note[1], -0.005), 180.0, 0.032, MoramiKit.JADE, 700)
	var batch := MeshBatch.new()
	batch.box(MoramiKit.jade(2.4), Vector3(1.24, 0.008, 0.004), Transform3D.IDENTITY, false)
	_scan_line = batch.build(self, "ScanLine", false)
	_scan_line.position = at + Vector3(0.0, 0.0, -0.01)


# --- Straight ahead ---------------------------------------------------------------------------

func _build_centre() -> void:
	var batch := MeshBatch.new()
	var black := MoramiKit.lacquer()
	# A black niche, and the Emperor's line in gold.
	batch.box(black, Vector3(3.2, CEILING, 0.06), _at(0.0, CEILING / 2.0, DEPTH - 0.07), false)
	for x: float in [-1.6, 1.6]:
		batch.box(MoramiKit.gold(), Vector3(0.05, CEILING, 0.12), _at(x, CEILING / 2.0, DEPTH - 0.1), false)
	batch.build(self, "Niche", false)
	MoramiKit.lettering(self, "THE EMPEROR ENDURES", Vector3(0.0, 3.2, DEPTH - 0.12), 0.125, MoramiKit.gold(), 180.0, 600, 5, 0.03)
	MoramiKit.label(self, "SO CAN YOU.", Vector3(0.0, 2.92, DEPTH - 0.115), 180.0, 0.08, Color(0.85, 0.95, 0.92))
	var reserve := MoramiReserve.new()
	reserve.name = "TakahashiReserve"
	reserve.pharmacy = self
	reserve.position = RESERVE_SPOT
	add_child(reserve)


# --- Lights ---------------------------------------------------------------------------------------

func _build_lights() -> void:
	for spec: Array in [
		[Vector3(5.0, 3.4, 3.2), MoramiKit.DAYLIGHT, 1.5, 6.5],
		[Vector3(5.0, 3.0, 7.0), Color(0.9, 1.0, 0.97), 1.1, 4.5],
		[Vector3(-4.8, 3.4, 2.6), MoramiKit.DAYLIGHT, 1.3, 6.5],
		[Vector3(0.0, 2.6, 6.6), Color(1.0, 0.86, 0.6), 0.9, 4.0],
		# Out front: under the canopy, and washing up over the sign.
		[Vector3(0.0, 2.9, -1.2), MoramiKit.DAYLIGHT, 1.8, 6.0],
		[Vector3(0.0, 6.4, -2.2), Color(0.75, 1.0, 0.94), 1.4, 9.0],
	]:
		var light := OmniLight3D.new()
		light.position = spec[0]
		light.light_color = spec[1]
		light.light_energy = spec[2]
		light.omni_range = spec[3]
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
		light.distance_fade_length = 12.0
		add_child(light)
		_lights.append(light)
		_light_levels.append(spec[2])


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

class_name RuneTech
extends Node3D
## RuneTech: a middling corporation's branch on the west concourse, selling
## cheap guns, ammunition and armour (Traders, "runetech"; the goods are in
## Items, and Guns has how the guns shoot). Built like the other single units
## (the node on the front line, centred, concourse toward -Z, the unit
## running back to +Z). Magnus Thole (RuneLines) serves through a hatch in
## the armoured glass.
##
## For a shop full of guns it's well looked after:
##  - a contractor on the door, day and night, two of them by turns (RuneGuard);
##  - a scanner arch inside it (RuneScanner). Being armed is no crime in here;
##  - two turrets (MoramiTurret, in RuneTech's colours) that punish() anyone
##    who fires a shot inside. If that would finish you, you're put out on
##    the concourse instead;
##  - at curfew a blast shutter and three locking bars over the whole front
##    (RuneShutter). Anybody still inside is told, and then shown out;
##  - a vault door on the service corridor with no way in (RuneBackDoor).
##
## Shooting in or at the shop, or starting on the guard, gets you barred:
## Thole won't trade until you've paid to be let back in.
##
## DialogueState flags: "runetech_barred" (you're not welcome),
## "heard_runetech_turrets" (he's warned you).

const GROUP := "runetech"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 3
const SLOT := 6
const TRADER := "runetech"
const KEEPER := "magnus"
const WIDTH := Shop.WIDTH
const HALF := WIDTH / 2.0
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
const DOOR := Vector2(1.45, 3.05)
const DOOR_HEIGHT := 2.6
const WINDOW := Vector2(-3.2, 0.75)
const WINDOW_Y := Vector2(0.75, 2.55)
const SCANNER_Z := 1.25
const COUNTER_Z := 4.35
const COUNTER_HEIGHT := 1.05
const GLASS_TOP := 2.75
## The hole in the glass he serves through.
const HATCH := Vector2(-0.35, 0.75)
const HATCH_TOP := 2.0
const TURRETS: Array[Vector3] = [Vector3(-1.9, 3.55, 3.5), Vector3(1.9, 3.55, 3.5)]
const BACK_DOOR_X := -0.6
const GUARD_SPOT := Vector3(3.62, 0.0, -1.05)

## A burst from the turrets, once they've wound up, dealt in lumps.
const BURST_HITS := 5
const HIT_DAMAGE := 13.0
const HIT_GAP := 0.35
## Health you're left with when they throw you out.
const EJECT_HEALTH := 10.0
## A shot this close to the front counts as shooting at the shop.
const EARSHOT := 7.0
## Seconds after closing time before the turrets are woken, and before they fire.
const OVERSTAY_NOTICE := 14.0
const OVERSTAY_FIRE := 9.0
const BARRED_KARMA := -3
const BARRED_STANDING := -4

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var shutter: RuneShutter
var scanner: RuneScanner
var keeper: Npc

var _turrets: Array[MoramiTurret] = []
var _strike: AudioStreamPlayer3D
var _player: Node3D
var _day_lights: Array[Light3D] = []
var _status: MeshInstance3D
var _status_label: Label3D
var _punishing := false
var _ejecting := false
var _greeted := false
var _overstay := 0.0
var _warned := false
var _concrete: Material


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True for anything `margin` metres or nearer to the front at `x` along
## `side`, so the megablock keeps its posters, tags, vents and rubbish off it.
static func covers(side: int, x: float, margin := 0.6) -> bool:
	return side == SIDE and absf(x - center_x()) < HALF + margin


static func find(tree: SceneTree) -> RuneTech:
	return tree.get_first_node_in_group(GROUP) as RuneTech if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	add_to_group(Gun.HEARS_SHOTS)
	_concrete = MegablockKit.old_concrete()
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Fascia", _build_fascia], ["Shell", _build_shell], ["Window", _build_window_display], ["Floor", _build_shop_floor], ["Counter", _build_counter], ["Stockroom", _build_stockroom]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_signs()
	_build_goods()
	_build_lights()
	_build_security()
	_place_keeper()
	_post_guard()
	_build_hours()


# --- Trouble ----------------------------------------------------------------------

## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	if action == "runetech_bar":
		bar(player)
	if action == "runetech_reinstate":
		DialogueState.clear_flag("runetech_barred")
		scanner.barred = false
		(player.get("relations") as Relations).change("heights_dwellers", -BARRED_STANDING)
	return ""


## They know it was you.
func bar(player: Node) -> void:
	if DialogueState.has_flag("runetech_barred"):
		return
	if not DialogueState.has_flag("runetech_masked"):
		(player.get("karma") as Karma).record("Caused an incident at RuneTech", BARRED_KARMA)
	if Disguise.fooled("runetech", player):
		return
	DialogueState.set_flag("runetech_barred")
	scanner.barred = true
	(player.get("relations") as Relations).change("heights_dwellers", BARRED_STANDING)
	player.emit_signal("message", "RuneTech: \"Incident logged. Your account has been suspended.\"")


## Somebody's fired a gun (Gun tells everyone in Gun.HEARS_SHOTS).
func heard_shot(at: Vector3, shooter: Node3D) -> void:
	if shooter == null or not shooter.is_in_group(Npc.PLAYER_GROUP):
		return
	var inside := is_inside(at)
	var here := to_local(at)
	if not inside and (here.z > 0.0 or here.z < -EARSHOT or absf(here.x) > HALF or absf(here.y) > 3.0):
		return
	if inside:
		bar(shooter)
		punish(shooter)
	elif _aimed_at_us(shooter):
		bar(shooter)
		var guard := _guard()
		if guard and not guard.is_fighting():
			guard.start_fight(shooter)


## Out on the concourse, and pointing it at the front.
func _aimed_at_us(shooter: Node3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and (-camera.global_basis.z).dot(global_basis.z) > 0.6


func is_inside(at: Vector3) -> bool:
	var here := to_local(at)
	return absf(here.x) < HALF and here.z > FRONT_WALL and here.z < DEPTH and absf(here.y) < 3.0


func is_player_inside() -> bool:
	return is_instance_valid(_player) and _player.is_inside_tree() and is_inside(_player.global_position)


## The turrets' rounds are what they look like (Protection).
func attack_kind() -> String:
	return "bullet"


## Both turrets hose `foe` down. It isn't meant to kill, only to be put in
## the incident book: anyone it would finish wakes up outside.
func punish(foe: Node3D) -> void:
	if _punishing or _ejecting:
		return
	var stats: SurvivalStats = foe.get("stats")
	if stats == null or stats.dead:
		return
	_punishing = true
	_alert(true)
	if keeper and keeper.visible:
		CombatText.say(keeper, "Incident. Head down, please, valued customers.")
	for turret in _turrets:
		turret.open_fire(foe)
	await get_tree().create_timer(MoramiTurret.SPIN_UP + 0.1).timeout
	for hit in BURST_HITS:
		if not is_instance_valid(foe) or stats.dead or not is_inside(foe.global_position):
			break
		_strike.global_position = foe.global_position + Vector3.UP
		_strike.play()
		if stats.health <= HIT_DAMAGE + 1.0:
			_eject(foe, stats)
			break
		Wounds.strike(foe, HIT_DAMAGE, self, foe.global_position - _turrets[hit % _turrets.size()].global_position, "bullet")
		await get_tree().create_timer(HIT_GAP).timeout
	for turret in _turrets:
		turret.cease()
	_punishing = false
	_alert(false)


## Out cold, and out on the concourse.
func _eject(foe: Node3D, stats: SurvivalStats) -> void:
	_ejecting = true
	foe.set("input_locked", true)
	var layer := CanvasLayer.new()
	layer.layer = 20
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.85, 1.0, 0.7, 0.0)
	layer.add_child(shade)
	get_tree().current_scene.add_child(layer)
	var tween := layer.create_tween()
	tween.tween_property(shade, "color", Color(0.85, 1.0, 0.7, 0.9), 0.06)
	tween.tween_property(shade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.5)
	tween.tween_interval(1.4)
	await tween.finished
	if is_instance_valid(foe):
		_put_outside(foe)
		if not stats.dead:
			stats.heal(maxf(EJECT_HEALTH - stats.health, 0.0))
		foe.set("input_locked", false)
		foe.emit_signal("message", "You come to on the concourse. There's an invoice in your top pocket for the ammunition.")
	_ejecting = false
	var back := layer.create_tween()
	back.tween_property(shade, "color:a", 0.0, 1.0)
	back.tween_callback(layer.queue_free)


func _put_outside(who: Node3D) -> void:
	who.global_position = to_global(Vector3((DOOR.x + DOOR.y) / 2.0, 0.1, -2.2))
	who.set("velocity", Vector3.ZERO)


func _alert(on: bool) -> void:
	for turret in _turrets:
		turret.set_alert(on)


func _guard() -> RuneGuard:
	for node in get_tree().get_nodes_in_group("npcs"):
		if node is RuneGuard and (node as RuneGuard).visible:
			return node
	return null


func _process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
		scanner.barred = DialogueState.has_flag("runetech_barred")
		return
	if keeper == null:
		_keeper_in(hours.is_open)
	if global_position.distance_to(_player.global_position) > 30.0:
		return
	var inside := is_player_inside()
	for turret in _turrets:
		turret.track(_player.global_position + Vector3.UP * 1.2 if inside else Vector3.INF, delta)
	_see_out(delta, inside)


## At curfew, sees off anybody still in the shop: Thole asks (ShopHours),
## then the ceiling does. The front stays open for them till they've gone.
func _see_out(delta: float, inside: bool) -> void:
	if not hours.is_open or not HiveClock.is_curfew(get_tree()) or not inside:
		_overstay = 0.0
		if _warned:
			_warned = false
			if not _punishing:
				_alert(false)
		return
	if _punishing or _ejecting or _player.get("input_locked"):
		return
	_overstay += delta
	if not _warned and _overstay > OVERSTAY_NOTICE:
		_warned = true
		_alert(true)
		_player.emit_signal("message", "RuneTech: \"We are now closed. The ceiling will count to %d.\"" % int(OVERSTAY_FIRE))
	elif _warned and _overstay > OVERSTAY_NOTICE + OVERSTAY_FIRE:
		_overstay = OVERSTAY_NOTICE
		punish(_player)


# --- Hours --------------------------------------------------------------------------

func _on_hours_changed(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	_keeper_in(open)
	# The first time is the level starting up, not a show for anybody.
	var animate := Engine.get_process_frames() > 0 and _greeted
	_greeted = true
	shutter.set_open(open, animate)
	_status.material_override = RuneKit.light(2.2) if open else MegablockKit.glow(RuneKit.RED, 2.6)
	_status_label.text = "OPEN" if open else "SECURED"
	_status_label.modulate = RuneKit.LIME if open else RuneKit.RED
	if not open and is_instance_valid(_player) and hours.keep_clear.has_point(to_local(_player.global_position)):
		# Loaded a game saved in here, after closing time.
		_put_outside(_player)


## Thole's at his counter by day and wherever Associates go by night.
func _keeper_in(here: bool) -> void:
	if keeper == null:
		for node in get_tree().get_nodes_in_group("npcs"):
			if node is Npc and (node as Npc).npc_id == KEEPER:
				keeper = node
	if keeper == null:
		return
	keeper.visible = here
	keeper.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


func _build_hours() -> void:
	shutter = RuneShutter.new()
	shutter.name = "Shutter"
	shutter.position = Vector3(0.0, 0.0, -0.17)
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = TRADER
	hours.hurry_message = "Magnus Thole: \"We're closing. The shutter weighs four tonnes and has right of way.\""
	hours.keep_clear = AABB(Vector3(-HALF, -1.0, -0.85), Vector3(WIDTH, 4.0, DEPTH + 0.85))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


# --- Security -------------------------------------------------------------------------

func _build_security() -> void:
	scanner = RuneScanner.new()
	scanner.name = "Scanner"
	scanner.position = Vector3((DOOR.x + DOOR.y) / 2.0, 0.0, SCANNER_Z)
	add_child(scanner)
	for spot in TURRETS:
		var turret := MoramiTurret.new()
		turret.name = "Turret"
		turret.position = spot
		turret.shell = RuneKit.plate()
		turret.trim = RuneKit.light(0.9)
		turret.idle_eye = RuneKit.light(4.0)
		turret.charge = Color(1.0, 0.72, 0.3)
		add_child(turret, true)
		_turrets.append(turret)
	_strike = WorldSounds.emitter(self, 0.0, 1.0, 24.0)
	_strike.stream = WorldSounds.takes("morami_turret_hit", 3, 1.12)
	for at: Array in [[Vector3(-3.4, 3.3, 0.75), 35.0], [Vector3(3.4, 3.3, COUNTER_Z - 0.35), 205.0], [Vector3(-3.5, 2.95, -0.35), 160.0], [Vector3(1.1, 2.95, -0.35), 200.0]]:
		GrimeKit.model(self, "security_camera_01", at[0], at[1], 1.0, false)
	var vault := RuneBackDoor.new()
	vault.name = "VaultDoor"
	vault.position = Vector3(BACK_DOOR_X, 0.0, DEPTH + BACK_WALL)
	add_child(vault)


func _post_guard() -> void:
	var post := Marker3D.new()
	post.name = "RuneTechPost"
	post.position = GUARD_SPOT
	post.set_meta("company", "runetech")
	add_child(post)
	post.set_meta("face", to_global(GUARD_SPOT + Vector3(-0.6, 0.0, -5.0)))
	post.add_to_group(SecurityOfficer.GUARD_POST_GROUP)


func _place_keeper() -> void:
	var middle := (HATCH.x + HATCH.y) / 2.0
	var spot := Marker3D.new()
	spot.name = "RuneTechClerk"
	spot.position = Vector3(middle, 0.05, COUNTER_Z + 0.8)
	spot.set_meta("task", TRADER)
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(middle + 0.4, 1.6, 1.0)))
	spot.set_meta("customers", to_global(Vector3(middle, 1.6, COUNTER_Z - 0.9)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	var door := (DOOR.x + DOOR.y) / 2.0
	NpcInterior.add(self, AABB(Vector3(-HALF, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, COUNTER_Z - FRONT_WALL)), Vector3(door, 0.0, -1.4), Vector3(door, 0.0, SCANNER_Z + 1.0))
	Townsfolk.add_spot(self, "rune_counter", Vector3(middle, 0.0, COUNTER_Z - 0.85), Vector3(middle, 1.5, COUNTER_Z + 0.8))


# --- Front ------------------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var h := frontage_height
	for span: Vector2 in [Vector2(-HALF, WINDOW.x), Vector2(WINDOW.y, DOOR.x), Vector2(DOOR.y, HALF)]:
		_wall(batch, span.x, span.y, 0.0, h)
	_wall(batch, DOOR.x, DOOR.y, DOOR_HEIGHT, h)
	_wall(batch, WINDOW.x, WINDOW.y, 0.0, WINDOW_Y.x)
	_wall(batch, WINDOW.x, WINDOW.y, WINDOW_Y.y, h)
	# Glass as thick as a book, and bars behind it anyway.
	var z := FRONT_WALL / 2.0
	var size := Vector2(WINDOW.y - WINDOW.x, WINDOW_Y.y - WINDOW_Y.x)
	var mid := Vector3((WINDOW.x + WINDOW.y) / 2.0, (WINDOW_Y.x + WINDOW_Y.y) / 2.0, z)
	batch.box(FurnitureKit.glass(), Vector3(size.x, size.y, 0.1), Transform3D(Basis.IDENTITY, mid))
	for k in 7:
		var x := WINDOW.x + size.x * (k + 0.5) / 7.0
		batch.rod(FurnitureKit.gunmetal(), 0.013, Vector3(x, WINDOW_Y.x, z + 0.12), Vector3(x, WINDOW_Y.y, z + 0.12))
	for y: float in [WINDOW_Y.x, WINDOW_Y.y]:
		batch.box(RuneKit.shell(), Vector3(size.x + 0.24, 0.12, FRONT_WALL + 0.08), Transform3D(Basis.IDENTITY, Vector3(mid.x, y, z)), false)
	for x: float in [WINDOW.x, WINDOW.y]:
		batch.box(RuneKit.shell(), Vector3(0.12, size.y, FRONT_WALL + 0.08), Transform3D(Basis.IDENTITY, Vector3(x, mid.y, z)), false)
	# Plate up to the sign, ribbed, with a strip of light round the door.
	var steel := RuneKit.plate()
	for span: Vector2 in [Vector2(-3.7, WINDOW.x - 0.06), Vector2(WINDOW.y + 0.06, DOOR.x - 0.1), Vector2(DOOR.y + 0.1, 3.7)]:
		batch.box(steel, Vector3(span.y - span.x, 3.2, 0.04), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 1.6, -0.02)), false)
	batch.box(steel, Vector3(size.x + 0.12, WINDOW_Y.x - 0.06, 0.04), Transform3D(Basis.IDENTITY, Vector3(mid.x, (WINDOW_Y.x - 0.06) / 2.0, -0.02)), false)
	batch.box(steel, Vector3(size.x + 0.12, 0.6, 0.04), Transform3D(Basis.IDENTITY, Vector3(mid.x, WINDOW_Y.y + 0.36, -0.02)), false)
	batch.box(steel, Vector3(DOOR.y - DOOR.x + 0.2, 0.55, 0.04), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, DOOR_HEIGHT + 0.33, -0.02)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(size.x, 0.1, 0.012), Transform3D(Basis.IDENTITY, Vector3(mid.x, 0.12, -0.046)), false)
	for x: float in [DOOR.x - 0.05, DOOR.y + 0.05]:
		batch.box(RuneKit.shell(), Vector3(0.1, DOOR_HEIGHT, FRONT_WALL + 0.06), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, z)), false)
		batch.box(RuneKit.light(2.0), Vector3(0.03, DOOR_HEIGHT, 0.012), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, -0.045)), false)
	batch.box(RuneKit.light(2.0), Vector3(DOOR.y - DOOR.x + 0.13, 0.03, 0.012), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, DOOR_HEIGHT + 0.03, -0.045)), false)


## The sign, which hides where the shutter goes, and what's over it.
func _build_fascia(batch: MeshBatch) -> void:
	batch.bevel_box(RuneKit.shell(), Vector3(WIDTH - 0.06, 1.35, 0.52), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.93, -0.3)), 0.04, false)
	batch.box(RuneKit.dark(), Vector3(WIDTH - 0.4, 1.02, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.97, -0.565)), false)
	for y: float in [3.36, 4.56]:
		batch.box(RuneKit.light(2.4), Vector3(WIDTH - 0.3, 0.035, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.57)), false)
	# The plate the open sign and its lamp are on, hung off the bottom.
	batch.box(RuneKit.dark(), Vector3(1.05, 0.28, 0.05), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, 3.19, -0.545)), false)
	RuneKit.rune(batch, "raido", RuneKit.light(2.6), RuneKit.facing_out(Vector3(3.15, 3.97, -0.59)), 0.72, 0.13)
	# Over it, panels up to the ceiling pipes, and the rune again, bigger, in
	# case anybody on the far side of the atrium feels unsafe.
	for k in 4:
		batch.bevel_box(RuneKit.plate(), Vector3(1.92, 3.1, 0.08), Transform3D(Basis.IDENTITY, Vector3(-2.94 + k * 1.96, 6.3, -0.05)), 0.03, false)
	batch.bevel_box(RuneKit.shell(), Vector3(2.5, 2.9, 0.22), Transform3D(Basis.IDENTITY, Vector3(2.2, 6.3, -0.2)), 0.05, false)
	batch.box(RuneKit.dark(), Vector3(2.24, 2.64, 0.02), Transform3D(Basis.IDENTITY, Vector3(2.2, 6.3, -0.32)), false)
	RuneKit.rune(batch, "raido", RuneKit.light(2.8), RuneKit.facing_out(Vector3(2.2, 6.3, -0.36)), 2.1, 0.11)
	batch.box(RuneKit.dark(), Vector3(4.3, 1.5, 0.12), Transform3D(Basis.IDENTITY, Vector3(-1.55, 6.35, -0.15)), false)
	batch.box(MegablockKit.glow(Color(0.8, 0.9, 0.72), 0.5), Vector3(4.16, 1.36, 0.012), Transform3D(Basis.IDENTITY, Vector3(-1.55, 6.35, -0.215)), false)
	for x: float in [-3.5, 0.4]:
		batch.rod(FurnitureKit.gunmetal(), 0.03, Vector3(x, 7.1, -0.1), Vector3(x, 8.2, -0.05))


func _build_signs() -> void:
	var ink := Color(0.05, 0.06, 0.05)
	var sign_node := _words("RUNETECH", Vector3(-0.35, 4.03, -0.59), 0.78, RuneKit.LIME.lerp(Color.WHITE, 0.15))
	sign_node.name = "ShopSign"
	_words("ADEQUATE PROTECTION.  AFFORDABLE PRICE.", Vector3(-0.35, 3.57, -0.59), 0.13, RuneKit.PALE)
	_words("SHOP WITH\nCONFIDENCE.*", Vector3(-1.55, 6.5, -0.23), 0.4, ink)
	_words("*Confidence not included.", Vector3(-1.55, 5.8, -0.23), 0.13, ink)
	_words("NO SHOOTING IN STORE", Vector3((DOOR.x + DOOR.y) / 2.0, 2.92, -0.05), 0.105, RuneKit.AMBER)
	_words("LOW, LOW PRICES.\nLOWER EXPECTATIONS.", Vector3(-1.2, 0.42, -0.05), 0.13, RuneKit.PALE)
	# Inside.
	_words("SALES & CEASEFIRES", Vector3(0.2, GLASS_TOP + 0.24, COUNTER_Z - 0.13), 0.2, ink)
	_words("AMMUNITION\nSOLD SEPARATELY", Vector3(-2.2, 0.62, COUNTER_Z - 0.29), 0.11, RuneKit.LIME)
	_words("THE CEILING\nIS ARMED", Vector3(2.5, 0.62, COUNTER_Z - 0.29), 0.11, RuneKit.AMBER)
	_words("STAY SAFE", Vector3(-HALF + SIDE_WALL + 0.05, 2.95, 2.2), 0.2, RuneKit.LIME, 90.0)
	_words("STAY SAFER", Vector3(HALF - 0.05, 2.95, 2.75), 0.2, RuneKit.LIME, -90.0)


## Lettering in the brand's own hand, facing the concourse unless told otherwise.
func _words(words: String, at: Vector3, size: float, color: Color, turn := 180.0) -> Label3D:
	var label := BoozerKit.text(self, words, at, turn, 96, color, true, size / 96.0)
	label.font = MenuStyle.font(900, 2)
	label.line_spacing = -12.0
	return label


# --- Inside -----------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(-HALF + SIDE_WALL / 2.0, frontage_height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	batch.box(_concrete, Vector3(WIDTH, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0)))
	var left := -HALF + SIDE_WALL
	var width := HALF - left
	batch.box(FurnitureKit.vinyl(Color(0.1, 0.108, 0.112)), Vector3(width, 0.02, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((left + HALF) / 2.0, 0.002, mid_z)), false)
	# A green line on the floor from the scanner to the till.
	var door := (DOOR.x + DOOR.y) / 2.0
	var till := (HATCH.x + HATCH.y) / 2.0
	batch.box(RuneKit.light(0.7), Vector3(0.07, 0.012, 1.35), Transform3D(Basis.IDENTITY, Vector3(door, 0.012, SCANNER_Z + 1.0)), false)
	batch.box(RuneKit.light(0.7), Vector3(door - till + 0.07, 0.012, 0.07), Transform3D(Basis.IDENTITY, Vector3((door + till) / 2.0, 0.012, SCANNER_Z + 1.67)), false)
	batch.box(RuneKit.light(0.7), Vector3(0.07, 0.012, 0.95), Transform3D(Basis.IDENTITY, Vector3(till, 0.012, SCANNER_Z + 2.13)), false)
	# Panelled walls, lit along the top, and a gantry for the turrets.
	for side: float in [-1.0, 1.0]:
		var x := left + 0.02 if side < 0.0 else HALF - 0.02
		for k in 6:
			batch.box(RuneKit.plate() if k % 2 == 0 else RuneKit.shell(), Vector3(0.04, 3.3, 1.3), Transform3D(Basis.IDENTITY, Vector3(x, 1.65, FRONT_WALL + 0.68 + k * 1.34)), false)
		batch.box(RuneKit.light(1.4), Vector3(0.03, 0.04, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x - side * 0.02, 3.32, mid_z)), false)
	batch.bevel_box(RuneKit.shell(), Vector3(width, 0.24, 0.6), Transform3D(Basis.IDENTITY, Vector3((left + HALF) / 2.0, 3.67, TURRETS[0].z)), 0.03, false)
	batch.bevel_box(RuneKit.shell(), Vector3(width, 0.18, 0.4), Transform3D(Basis.IDENTITY, Vector3((left + HALF) / 2.0, 3.7, 1.4)), 0.03, false)
	for spot in TURRETS:
		batch.box(RuneKit.dark(), Vector3(0.12, INSIDE_HEIGHT - 3.75, 0.12), Transform3D(Basis.IDENTITY, Vector3(spot.x, (INSIDE_HEIGHT + 3.75) / 2.0, spot.z)), false)
	for x: float in [-2.2, 0.0, 2.2]:
		batch.box(MegablockKit.glow(Color(0.9, 1.0, 0.86), 2.0), Vector3(1.2, 0.02, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, 3.6, 1.4)), false)


## Behind the window: a plinth for what they want you to look at.
func _build_window_display(batch: MeshBatch) -> void:
	var mid := (WINDOW.x + WINDOW.y) / 2.0
	var width := WINDOW.y - WINDOW.x
	batch.box(RuneKit.shell(), Vector3(width, WINDOW_Y.x + 0.02, 0.8), Transform3D(Basis.IDENTITY, Vector3(mid, (WINDOW_Y.x + 0.02) / 2.0, FRONT_WALL + 0.4)))
	batch.box(RuneKit.light(1.0), Vector3(width, 0.02, 0.02), Transform3D(Basis.IDENTITY, Vector3(mid, WINDOW_Y.x + 0.0, FRONT_WALL + 0.805)), false)
	batch.add_solid(Vector3(width, 1.4, 0.8), Transform3D(Basis.IDENTITY, Vector3(mid, WINDOW_Y.x + 0.7, FRONT_WALL + 0.4)))
	# The board the guns hang on.
	batch.box(RuneKit.dark(), Vector3(1.9, 1.35, 0.05), Transform3D(Basis.IDENTITY, Vector3(-0.35, WINDOW_Y.x + 0.75, FRONT_WALL + 0.7)), false)
	for spot: float in [-2.7, -1.85]:
		_stand(batch, Vector3(spot, WINDOW_Y.x + 0.02, FRONT_WALL + 0.42), 0.62)


## A shop dummy's middle on a post, for a vest: `up` metres to its waist.
func _stand(batch: MeshBatch, foot: Vector3, up: float) -> void:
	batch.cylinder(RuneKit.dark(), 0.14, 0.03, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.015))
	batch.cylinder(FurnitureKit.gunmetal(), 0.02, up, Transform3D(Basis.IDENTITY, foot + Vector3.UP * up / 2.0))
	var form := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.72)), foot + Vector3.UP * (up + 0.24))
	batch.cylinder(MegablockKit.flat(Color(0.13, 0.14, 0.14), 0.8), 0.155, 0.5, form, true, false, 24)
	batch.cylinder(MegablockKit.flat(Color(0.13, 0.14, 0.14), 0.8), 0.06, 0.12, Transform3D(Basis.IDENTITY, foot + Vector3.UP * (up + 0.55)), true, false, 16)


## Glass cases down both walls.
func _build_shop_floor(batch: MeshBatch) -> void:
	for case: Array in [[-HALF + SIDE_WALL + 0.3, 2.65, 2.3], [HALF - 0.3, 3.0, 1.7]]:
		var x: float = case[0]
		var z: float = case[1]
		var length: float = case[2]
		batch.bevel_box(RuneKit.shell(), Vector3(0.56, 0.82, length), Transform3D(Basis.IDENTITY, Vector3(x, 0.41, z)), 0.02)
		batch.box(RuneKit.dark(), Vector3(0.5, 0.02, length - 0.08), Transform3D(Basis.IDENTITY, Vector3(x, 0.83, z)), false)
		batch.box(FurnitureKit.glass(), Vector3(0.54, 0.34, length - 0.02), Transform3D(Basis.IDENTITY, Vector3(x, 1.0, z)), false)
		batch.box(RuneKit.light(1.6), Vector3(0.02, 0.02, length - 0.1), Transform3D(Basis.IDENTITY, Vector3(x - signf(x) * 0.26, 1.16, z)), false)
		batch.add_solid(Vector3(0.56, 1.2, length), Transform3D(Basis.IDENTITY, Vector3(x, 0.6, z)))


## The counter, ten centimetres of glass up from it, and a hatch.
func _build_counter(batch: MeshBatch) -> void:
	var left := -HALF + SIDE_WALL
	var width := HALF - left
	var cx := (left + HALF) / 2.0
	batch.bevel_box(RuneKit.shell(), Vector3(width, COUNTER_HEIGHT - 0.06, 0.55), Transform3D(Basis.IDENTITY, Vector3(cx, (COUNTER_HEIGHT - 0.06) / 2.0, COUNTER_Z)), 0.02)
	batch.box(FurnitureKit.steel(), Vector3(width, 0.06, 0.72), Transform3D(Basis.IDENTITY, Vector3(cx, COUNTER_HEIGHT - 0.03, COUNTER_Z)), false)
	batch.box(RuneKit.light(1.6), Vector3(width, 0.025, 0.012), Transform3D(Basis.IDENTITY, Vector3(cx, 0.93, COUNTER_Z - 0.283)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(width, 0.12, 0.012), Transform3D(Basis.IDENTITY, Vector3(cx, 0.1, COUNTER_Z - 0.283)), false)
	# Nobody gets over it.
	batch.add_solid(Vector3(width, INSIDE_HEIGHT - COUNTER_HEIGHT, 0.12), Transform3D(Basis.IDENTITY, Vector3(cx, (INSIDE_HEIGHT + COUNTER_HEIGHT) / 2.0, COUNTER_Z)))
	for pane: Rect2 in [
		Rect2(left, COUNTER_HEIGHT, HATCH.x - left, GLASS_TOP - COUNTER_HEIGHT),
		Rect2(HATCH.x, HATCH_TOP, HATCH.y - HATCH.x, GLASS_TOP - HATCH_TOP),
		Rect2(HATCH.y, COUNTER_HEIGHT, HALF - HATCH.y, GLASS_TOP - COUNTER_HEIGHT),
	]:
		var c := pane.get_center()
		batch.box(FurnitureKit.glass(), Vector3(pane.size.x, pane.size.y, 0.1), Transform3D(Basis.IDENTITY, Vector3(c.x, c.y, COUNTER_Z)), false)
	for x: float in [left + 0.04, -2.05, HATCH.x, HATCH.y, 2.35, HALF - 0.04]:
		batch.box(RuneKit.shell(), Vector3(0.08, GLASS_TOP - COUNTER_HEIGHT, 0.16), Transform3D(Basis.IDENTITY, Vector3(x, (GLASS_TOP + COUNTER_HEIGHT) / 2.0, COUNTER_Z)), false)
	batch.box(RuneKit.shell(), Vector3(HATCH.y - HATCH.x, 0.07, 0.16), Transform3D(Basis.IDENTITY, Vector3((HATCH.x + HATCH.y) / 2.0, HATCH_TOP, COUNTER_Z)), false)
	batch.box(RuneKit.light(1.8), Vector3(HATCH.y - HATCH.x - 0.08, 0.02, 0.012), Transform3D(Basis.IDENTITY, Vector3((HATCH.x + HATCH.y) / 2.0, HATCH_TOP - 0.045, COUNTER_Z - 0.085)), false)
	batch.box(RuneKit.shell(), Vector3(width, 0.5, 0.22), Transform3D(Basis.IDENTITY, Vector3(cx, GLASS_TOP + 0.25, COUNTER_Z)), false)
	batch.box(RuneKit.light(0.8), Vector3(4.6, 0.36, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.2, GLASS_TOP + 0.24, COUNTER_Z - 0.117)), false)


## Behind the glass: the racks on the back wall, and shelves of boxes.
func _build_stockroom(batch: MeshBatch) -> void:
	var back := DEPTH
	batch.box(RuneKit.dark(), Vector3(5.0, 2.5, 0.06), Transform3D(Basis.IDENTITY, Vector3(-0.2, 1.75, back - 0.04)), false)
	for y: float in [0.95, 1.6, 2.25, 2.9]:
		batch.box(RuneKit.light(1.3), Vector3(5.0, 0.02, 0.02), Transform3D(Basis.IDENTITY, Vector3(-0.2, y, back - 0.09)), false)
	for x: float in [-2.7, 2.3]:
		batch.box(RuneKit.shell(), Vector3(0.1, 2.6, 0.2), Transform3D(Basis.IDENTITY, Vector3(x, 1.75, back - 0.1)), false)
	# Cartons, all alike, on steel shelving to one side.
	var card := MegablockKit.flat(Color(0.075, 0.082, 0.085), 0.8)
	var far := HALF - 0.3
	for y: float in [0.2, 0.75, 1.3, 1.85, 2.4]:
		batch.box(FurnitureKit.steel(), Vector3(0.5, 0.03, 2.2), Transform3D(Basis.IDENTITY, Vector3(far, y, 6.3)), false)
		for k in 9:
			if (k * 7 + int(y * 20.0)) % 5 == 0:
				continue
			var at := Vector3(far - 0.02, y + 0.115, 5.35 + k * 0.235)
			batch.box(card, Vector3(0.36, 0.2, 0.2), Transform3D(Basis.IDENTITY, at), false)
			batch.box(RuneKit.light(0.55), Vector3(0.006, 0.04, 0.2), Transform3D(Basis.IDENTITY, at + Vector3(-0.183, 0.07, 0.0)), false)
	batch.add_solid(Vector3(0.55, 2.6, 2.3), Transform3D(Basis.IDENTITY, Vector3(far, 1.3, 6.3)))
	_stand(batch, Vector3(-3.1, 0.0, 6.4), 1.05)
	# His till: a screen on an arm, showing him something he's not allowed to say.
	batch.box(RuneKit.dark(), Vector3(0.5, 0.34, 0.04), Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(1.35, COUNTER_HEIGHT + 0.32, COUNTER_Z + 0.22)), false)
	batch.box(MegablockKit.glow(RuneKit.LIME, 0.8), Vector3(0.44, 0.28, 0.01), Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(1.35, COUNTER_HEIGHT + 0.325, COUNTER_Z + 0.245)), false)
	batch.rod(FurnitureKit.gunmetal(), 0.02, Vector3(1.35, COUNTER_HEIGHT, COUNTER_Z + 0.2), Vector3(1.35, COUNTER_HEIGHT + 0.25, COUNTER_Z + 0.2))


## The stock itself, on show: the same models you carry away.
func _build_goods() -> void:
	var goods := Node3D.new()
	goods.name = "Goods"
	add_child(goods)
	# Side on, muzzle to the left as you look at them.
	var hung := Basis(Vector3.UP, PI / 2.0)
	var z := FRONT_WALL + 0.62
	_show_item(goods, "rune_shotgun", Transform3D(hung, Vector3(-0.52, 1.85, z)))
	_show_item(goods, "rune_smg", Transform3D(hung, Vector3(-0.6, 1.4, z)))
	_show_item(goods, "rune_pistol", Transform3D(hung, Vector3(0.28, 1.38, z)))
	_show_item(goods, "rune_baton", Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.25, 1.02, z)))
	var out := Basis(Vector3.UP, PI)
	for vest: Array in [["padded_vest", Vector3(-2.7, 0.0, FRONT_WALL + 0.42), WINDOW_Y.x + 0.64], ["plate_vest", Vector3(-1.85, 0.0, FRONT_WALL + 0.42), WINDOW_Y.x + 0.64], ["plate_vest", Vector3(-3.1, 0.0, 6.4), 1.05]]:
		# The vests' models are as high up as he wears them.
		_show_item(goods, vest[0], Transform3D(out, (vest[1] as Vector3) + Vector3(0.0, float(vest[2]) - 1.08, -0.03)))
	_show_item(goods, "ballistic_helmet", Transform3D(out, Vector3(-1.85, WINDOW_Y.x + 1.33, FRONT_WALL + 0.42)))
	_show_item(goods, "ballistic_helmet", Transform3D(out, Vector3(-3.1, 1.78, 6.4)))
	# The racks behind him.
	for k in 3:
		_show_item(goods, "rune_shotgun", Transform3D(hung, Vector3(-1.75 + k * 1.55, 2.42, DEPTH - 0.13)))
		_show_item(goods, "rune_smg", Transform3D(hung, Vector3(-1.85 + k * 1.55, 1.8, DEPTH - 0.13)))
	for k in 6:
		_show_item(goods, "rune_pistol", Transform3D(hung, Vector3(-2.2 + k * 0.76, 1.2, DEPTH - 0.13)))
	# In the cases: pistols and rounds one side, batons and a helmet the other.
	var flat := Basis(Vector3.BACK, PI / 2.0)
	var left := -HALF + SIDE_WALL + 0.32
	for k in 3:
		_show_item(goods, "rune_pistol", Transform3D(flat * Basis(Vector3.RIGHT, 0.4), Vector3(left, 0.87, 1.85 + k * 0.4)))
	for k in 2:
		_show_item(goods, "pistol_rounds", Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.2 * k), Vector3(left, 0.84, 3.1 + k * 0.32)))
	for k in 2:
		_show_item(goods, "shotgun_shells", Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.25 * k), Vector3(HALF - 0.32, 0.84, 2.42 + k * 0.32)))
	_show_item(goods, "ballistic_helmet", Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(HALF - 0.3, 0.95, 3.45)))


func _show_item(parent: Node3D, id: String, at: Transform3D) -> void:
	var model := Weapons.make_model(id)
	model.name = id.to_pascal_case()
	model.transform = at
	model.visibility_range_end = 26.0
	parent.add_child(model, true)


func _build_lights() -> void:
	_day_lights.append(_lamp("ShopLight", Vector3(0.0, 3.1, 2.3), Color(0.92, 1.0, 0.86), 3.6, 6.5))
	_day_lights.append(_lamp("WindowLight", Vector3(-1.2, 2.45, 0.6), Color(0.95, 1.0, 0.88), 1.6, 3.2))
	_day_lights.append(_lamp("RackLight", Vector3(-0.2, 2.6, 6.8), Color(0.86, 1.0, 0.78), 2.6, 5.0))
	# The signs stay on. Somebody might feel unsafe at night.
	_lamp("SignLight", Vector3(0.0, 4.2, -2.0), RuneKit.LIME.lerp(Color.WHITE, 0.35), 1.7, 6.5)
	_lamp("StandbyLight", Vector3(0.0, 2.2, 5.6), RuneKit.LIME, 0.5, 4.5)
	_lamp("VaultLamp", Vector3(BACK_DOOR_X, 2.6, DEPTH + BACK_WALL + 0.9), RuneKit.LIME.lerp(Color.WHITE, 0.5), 1.4, 4.0)
	# Whether it's open, over the door.
	_status = MeshInstance3D.new()
	_status.name = "StatusLamp"
	var bar := BoxMesh.new()
	bar.size = Vector3(0.95, 0.04, 0.012)
	_status.mesh = bar
	_status.position = Vector3((DOOR.x + DOOR.y) / 2.0, 3.1, -0.574)
	_status.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_status)
	_status_label = _words("OPEN", Vector3((DOOR.x + DOOR.y) / 2.0, 3.23, -0.59), 0.12, RuneKit.LIME)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15
	add_child(light)
	return light


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))

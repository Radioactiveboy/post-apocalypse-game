class_name Breakout
extends DagboreSpot
## Number Two furnace letting go low down: metal runs out across the floor
## until somebody rams the hole shut with the clay gun. PUSHES goes on the
## gun, and don't stand in the metal. Take too long and the foreman's people
## do it, and it comes out of your pay.
##
## The node is on the floor behind the gun, with -Z toward the furnace.

signal stopped(in_time: bool)

const PUSHES := 4
const PUSH_TIME := 0.85
const STAMINA := 6.0
const PATIENCE := 40.0
const BURN := 6.0
const BURN_EVERY := 0.6
## The hole, and how far the metal gets from it (from this node).
const HOLE := Vector3(1.25, 0.75, -1.15)
const REACH := 4.2
const WIDE := 1.9

var is_running := false

var _pushed := 0
var _busy := false
var _left := PATIENCE
var _burn_in := 0.0
var _spread := 0.0
var _gun: Node3D
var _pool: Node3D
var _pool_skin: ShaderMaterial
var _jet: Node3D
var _sparks: CPUParticles3D
var _glow: OmniLight3D
var _noise: AudioStreamPlayer3D
var _hud: CanvasLayer
var _warning: Control
## Eases after _pushed, so the clay's seen going in.
var _packed := 0.0


func _init() -> void:
	name = "Breakout"
	verb = "Ram"
	label = "Clay gun"
	size = Vector3(1.9, 2.2, 1.9)
	marker = Vector3(0.3, 1.25, -0.4)


func _ready() -> void:
	super()
	use = _ram
	_gun = Node3D.new()
	_gun.name = "ClayGun"
	add_child(_gun)
	var aim := HOLE - Vector3(0.0, 0.85, 0.35)
	aim.y = 0.0
	_gun.transform = Transform3D(Basis.looking_at(aim.normalized()), Vector3(0.12, 0.0, -0.35))
	var iron := MegablockKit.metal_panel(Color(0.42, 0.28, 0.15))
	var dark := MegablockKit.metal_panel(Color(0.18, 0.17, 0.165))
	var batch := MeshBatch.new()
	batch.rod(iron, 0.13, Vector3(0.0, 0.85, 0.45), Vector3(0.0, 0.85, -0.45), true)
	batch.rod(dark, 0.07, Vector3(0.0, 0.85, -0.4), Vector3(0.0, 0.8, -0.85), true)
	batch.rod(dark, 0.03, Vector3(-0.3, 1.0, 0.5), Vector3(0.3, 1.0, 0.5), true)
	batch.rod(dark, 0.05, Vector3(0.0, 0.8, 0.0), Vector3(0.0, 0.2, 0.0))
	for s: float in [-1.0, 1.0]:
		batch.cylinder(dark, 0.2, 0.07, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * 0.3, 0.2, 0.0)), true, false, 16)
	batch.build(_gun, "Gun")
	_pool_skin = FoundryKit.molten(0.9, Vector2(0.0, 0.35))
	_pool = Node3D.new()
	_pool.position = HOLE * Vector3(1.0, 0.0, 1.0) + Vector3(0.0, 0.015, 0.1)
	_pool.visible = false
	add_child(_pool)
	var outline := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		var y := (0.5 - 0.5 * cos(a)) * REACH
		outline.append(Vector2(sin(a) * WIDE * 0.5 * (0.55 + 0.45 * y / REACH) * (1.0 + 0.12 * sin(k * 2.3)), -y))
	var metal := MeshBatch.new()
	metal.prism(_pool_skin, outline, 0.03, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO), false)
	metal.build(_pool, "Pool", false)
	_jet = Node3D.new()
	_jet.visible = false
	add_child(_jet)
	var jet := MeshBatch.new()
	jet.rod(_pool_skin, 0.09, HOLE, HOLE + Vector3(0.0, -0.25, 0.3))
	jet.rod(_pool_skin, 0.08, HOLE + Vector3(0.0, -0.25, 0.3), HOLE + Vector3(0.0, -0.75, 0.42))
	jet.build(_jet, "Jet", false)
	_sparks = FoundryKit.sparks(60, Vector3(0.0, 0.6, 1.0), 4.5)
	_sparks.position = HOLE + Vector3(0.0, -0.3, 0.35)
	add_child(_sparks)
	_glow = OmniLight3D.new()
	_glow.light_color = FoundryKit.HOT
	_glow.light_energy = 0.0
	_glow.visible = false
	_glow.omni_range = 8.0
	_glow.position = HOLE + Vector3(0.0, 0.8, 1.6)
	add_child(_glow)
	_noise = FoundryKit.loop(self, "furnace_loop", HOLE)
	_hud = CanvasLayer.new()
	_hud.layer = 2
	_hud.visible = false
	add_child(_hud)
	_warning = Control.new()
	_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warning.set_anchors_preset(Control.PRESET_FULL_RECT)
	_warning.draw.connect(_draw_warning)
	_hud.add_child(_warning)


## It goes. `sudden` with the bang; without, it's been going a while.
func start(sudden := true) -> void:
	is_running = true
	_hud.visible = true
	_packed = 0.0
	_pushed = 0
	_left = PATIENCE
	_pool.visible = true
	_jet.visible = true
	_sparks.emitting = true
	_noise.volume_db = 2.0
	_glow.light_energy = 5.0
	_glow.visible = true
	_spread = 0.05 if sudden else 1.0
	_pool.scale = Vector3(_spread, 1.0, _spread)
	_pool_skin.set_shader_parameter("heat", 0.9)
	if sudden:
		FoundryKit.play(self, "breakout", HOLE, 6.0)


func prompt() -> String:
	return super() if is_running and not _busy else ""


func prompt_info() -> Dictionary:
	var info := super()
	info["tag"] = "%d%%" % roundi(100.0 * _pushed / PUSHES) if _pushed > 0 else ""
	return info


func _physics_process(delta: float) -> void:
	if not is_running:
		return
	_spread = minf(_spread + delta / 3.5, 1.0)
	_pool.scale = Vector3(lerpf(0.4, 1.0, _spread), 1.0, _spread)
	_left -= delta
	_packed = move_toward(_packed, _pushed, delta * 2.5)
	_warning.queue_redraw()
	if _left <= 0.0 and not _busy:
		_stop(false)
		return
	_burn_in -= delta
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player == null or _burn_in > 0.0 or not in_metal(player.global_position):
		return
	_burn_in = BURN_EVERY
	FoundryKit.play(self, "sizzle", to_local(player.global_position), 0.0)
	var side := signf(to_local(player.global_position).x - _pool.position.x)
	Wounds.strike(player, BURN, self, global_basis * Vector3(side if side != 0.0 else 1.0, 0.0, 0.0), "burn", player.global_position + Vector3(randf_range(-0.2, 0.2), randf_range(0.15, 0.6), randf_range(-0.2, 0.2)))


## Whether somebody standing at `point` (world space) is standing in it.
func in_metal(point: Vector3) -> bool:
	if not is_running:
		return false
	var at := to_local(point) - _pool.position
	return at.y < 0.6 and at.z > 0.0 and at.z < REACH * _spread and absf(at.x) < WIDE * 0.42


func _ram(player: Node) -> void:
	if not is_running or _busy:
		return
	if not (player.get("stats") as SurvivalStats).use_stamina(STAMINA):
		player.emit_signal("message", "Your arms won't do it. Get your breath back.")
		return
	_busy = true
	player.set("input_locked", true)
	var towards := (to_global(HOLE) - (player as Node3D).global_position) * Vector3(1.0, 0.0, 1.0)
	(player.get_node("Model") as CharacterModel).snap_facing(towards.normalized())
	FoundryKit.play(self, "clay", _gun.position + Vector3.UP, 2.0)
	var home := _gun.position
	var tween := create_tween()
	tween.tween_property(_gun, "position", home - _gun.basis.z * 0.22, PUSH_TIME * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void: player.call("shake", 0.8))
	tween.tween_property(_gun, "position", home, PUSH_TIME * 0.7).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_busy = false
	if not (player.get("stats") as SurvivalStats).dead:
		player.set("input_locked", false)
	_pushed += 1
	_noise.volume_db = 2.0 - 5.0 * _pushed
	if _pushed >= PUSHES:
		_stop(true)


func _stop(in_time: bool) -> void:
	is_running = false
	_hud.visible = false
	_jet.visible = false
	_sparks.emitting = false
	_noise.volume_db = -60.0
	var tween := create_tween().set_parallel()
	tween.tween_method(func(heat: float) -> void: _pool_skin.set_shader_parameter("heat", heat), 0.9, 0.12, 6.0)
	tween.tween_property(_glow, "light_energy", 0.0, 5.0)
	tween.chain().tween_callback(func() -> void: _glow.visible = is_running)
	stopped.emit(in_time)


## A striped alarm across the top of the screen: how long there is before the
## foreman's people do it, and the taphole in section with the clay going in.
func _draw_warning() -> void:
	FoundryArt.sharpness = 1.0
	var view := _warning.size
	var ms := Time.get_ticks_msec() / 1000.0
	var alarm := 0.5 + 0.5 * sin(ms * 7.0)
	FoundryArt.scorch(_warning, view, 0.35 + 0.3 * alarm)
	var plate := Rect2(view.x / 2.0 - 250.0, 56.0, 500.0, 104.0)
	FoundryArt.plate(_warning, plate, 14.0, false)
	for y: float in [plate.position.y + 7.0, plate.end.y - 17.0]:
		FoundryArt.hazard(_warning, Rect2(plate.position.x + 16.0, y, plate.size.x - 32.0, 10.0), ms * 40.0)
	# The clock.
	var at := plate.position + Vector2(56.0, 52.0)
	var left := clampf(_left / PATIENCE, 0.0, 1.0)
	_warning.draw_circle(at, 29.0, Color(0.04, 0.03, 0.03), true, -1.0, true)
	_warning.draw_arc(at, 25.0, -PI / 2.0, -PI / 2.0 + TAU * left, 48, FoundryArt.BAD if left < 0.35 else DagboreEmblem.EMBER, 6.0, true)
	FoundryArt.centred(_warning, at + Vector2(0.0, 7.0), str(ceili(maxf(_left, 0.0))), 19, FoundryArt.PALE, 900, 0)
	FoundryArt.cast(_warning, plate.position + Vector2(200.0, 48.0), "BREAKOUT", 26, FoundryArt.BAD.lerp(FoundryArt.PALE, alarm * 0.6), 3)
	FoundryArt.centred(_warning, plate.position + Vector2(200.0, 70.0), "RAM IT SHUT. MIND THE METAL", 9, FoundryArt.ENAMEL, 800, 1)
	# The hole, in section: brick, and metal running until the clay's in.
	var brick := Rect2(plate.end.x - 184.0, plate.position.y + 26.0, 160.0, 52.0)
	_warning.draw_rect(brick, Color(0.34, 0.16, 0.1))
	for row in 4:
		for k in 6:
			_warning.draw_rect(Rect2(brick.position.x + k * 28.0 - (14.0 if row % 2 else 0.0), brick.position.y + row * 13.0, 27.0, 12.0).intersection(brick), Color(0.5, 0.25, 0.15), false, 1.0)
	var hole := Rect2(brick.position + Vector2(0.0, 15.0), Vector2(brick.size.x, 22.0))
	_warning.draw_rect(hole, FoundryArt.heat_color(0.8))
	for k in 9:
		var x := hole.position.x + fposmod(k * 23.0 + ms * 130.0, hole.size.x - 14.0)
		_warning.draw_rect(Rect2(x, hole.position.y + 4.0 + (k * 7) % 14, 14.0, 2.5), Color(1.0, 0.97, 0.8))
	var clay := hole.size.x * _packed / PUSHES
	if clay > 0.5:
		_warning.draw_rect(Rect2(hole.end.x - clay, hole.position.y, clay, hole.size.y), Color(0.45, 0.38, 0.32))
	for k in range(1, PUSHES):
		var x := hole.end.x - hole.size.x * k / PUSHES
		_warning.draw_line(Vector2(x, hole.position.y - 4.0), Vector2(x, hole.end.y + 4.0), Color(0.0, 0.0, 0.0, 0.5), 2.0)
	_warning.draw_rect(brick, FoundryArt.BRASS_DARK, false, 2.0)

class_name FarFire
extends Node3D
## The war on Floor 3 as it's seen from every other floor, looking up from the
## ground or down from above: tracers across the shaft, muzzle flashes, sparks
## off the concrete, smoke, and no people. Part of FloorThreeFronts, so it's
## there whenever the real thing (WarCrew) isn't, and any floor built in place
## over the block sees it without asking, whatever's above Floor 4 too.
##
## Everybody fires from where he's posted up there (WarCrew's KING_POSTS and
## BOY_POSTS), in the same rounds: a firefight, a lull, and now and then a
## longer stop for the kettle. Most of it goes across. Jakob's Boyz put some
## of it down at the Kings on 1 and 2, where it stops in the boards
## (KingsBoards), and the Kings send some back up at Floor 4. None of it hurts.
##
## It all stops for good once the flag WarCrew.WAR_OVER is set.
##
## Nothing's simulated past where a round lands: land() works that out from
## the shape of the shaft, and only the boards are asked with a ray.

enum Phase { LULL, FIREFIGHT, TRUCE }

const LULL_TIME := Vector2(8.0, 14.0)
const FIRE_TIME := Vector2(22.0, 38.0)
## Shorter than the real one (WarCrew.TRUCE_TIME): from down here it'd only
## look as if it had finished.
const TRUCE_TIME := Vector2(30.0, 50.0)
const ROUNDS := Vector2i(3, 4)
## Seconds between one man's bursts.
const REST := Vector2(1.8, 5.5)
## Up to this high (degrees) for what's fired at nothing.
const STEEP := Vector2(12.0, 50.0)
## Further than this from the middle of the shaft, nobody's looking.
const FAR := 70.0

const TRACERS := 28
const SPEED := 105.0
const LONG := 6.0
## How wide a tracer's drawn, for each metre off it is (about three pixels), and
## the least and most of that.
const THIN := 0.0062
const WIDTHS := Vector2(0.02, 0.24)
const FLASHES := 6
const FLASH_TIME := 0.07
## Each costs every surface near it a light.
const LIGHTS := 2
const SPARKS := 5
const CHIPS := 4
const HOLES := 14
const VOICES := 6
## Two shots closer together than this (s) make one bang.
const BANG_GAP := 0.07
const LOUD := -9.0
## Quieter in off the shaft, by this much at most.
const MUFFLED := -12.0


class Shooter:
	var at := Vector3.ZERO
	var king := false
	var piece := ""
	var by_rail := false
	var wait := 0.0
	var shots := 0
	var aim := Vector3.ZERO


var phase := Phase.LULL
## Everything fired so far, for tools/world/check_far_fire.gd.
var fired := 0

var _shooters: Array[Shooter] = []
var _left := 3.0
var _rounds := ROUNDS.x
var _rng := RandomNumberGenerator.new()
var _tracers: Array[MeshInstance3D] = []
## Each tracer's [from, to, metres flown, land()'s answer], or empty.
var _flights: Array[Array] = []
var _next_tracer := 0
var _flashes: Array[MeshInstance3D] = []
var _flash_left: Array[float] = []
var _next_flash := 0
var _lights: Array[OmniLight3D] = []
var _next_light := 0
var _sparks: Array[CPUParticles3D] = []
var _next_spark := 0
var _chips: Array[CPUParticles3D] = []
var _next_chip := 0
var _holes: Array[MeshInstance3D] = []
var _next_hole := 0
var _smoke: Array[CPUParticles3D] = []
var _voices: Array[AudioStreamPlayer3D] = []
var _next_voice := 0
var _quiet_for := 0.0


func _ready() -> void:
	_muster(WarCrew.KING_POSTS, Megablock.side_frame(0), true)
	_muster(WarCrew.BOY_POSTS, Megablock.side_frame(2), false)
	var streak := _streak()
	for k in TRACERS:
		_tracers.append(_piece(streak))
		_flights.append([])
	var star := GunFx.star()
	for k in FLASHES:
		_flashes.append(_piece(star))
		_flash_left.append(0.0)
	for k in LIGHTS:
		var light := OmniLight3D.new()
		light.name = "Muzzle%d" % k
		light.light_color = Color(1.0, 0.75, 0.4)
		light.omni_range = 11.0
		light.visible = false
		add_child(light)
		_lights.append(light)
	for k in SPARKS:
		_sparks.append(_burst(MegablockKit.glow(Color(1.0, 0.62, 0.25), 3.0), 12, 0.45, Vector2(2.0, 7.0)))
	for k in CHIPS:
		_chips.append(_burst(MegablockKit.flat(KingsBoards.SPLINTERS * 0.75), 14, 0.7, Vector2(1.0, 4.0)))
	for k in HOLES:
		_holes.append(_piece(KingsBoards.hole()))
	for side: int in [0, 2]:
		_smoke.append(_haze(side))
	for k in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"SFX"
		voice.unit_size = 7.0
		voice.max_distance = 75.0
		add_child(voice)
		_voices.append(voice)
	visibility_changed.connect(_clear)


func _muster(posts: Array, frame: Transform3D, king: bool) -> void:
	for post: Array in posts:
		# Whoever's got a gun and something in front of him.
		if not Guns.is_gun(post[5]) or not post[6]:
			continue
		var shooter := Shooter.new()
		shooter.at = frame * Vector3(post[1], ThirdFloor.FLOOR_Y + 1.42, post[2])
		shooter.king = king
		shooter.piece = post[5]
		shooter.by_rail = float(post[2]) < ThirdFloor.FACADE_Z
		shooter.wait = _rng.randf_range(0.0, REST.y)
		_shooters.append(shooter)


# --- Who's firing ------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_quiet_for += delta
	if DialogueState.has_flag(WarCrew.WAR_OVER):
		if phase == Phase.FIREFIGHT:
			hold_fire()
		return
	_left -= delta
	if _left <= 0.0:
		if phase != Phase.FIREFIGHT:
			open_fire()
		else:
			_rounds -= 1
			if _rounds <= 0:
				_rounds = _rng.randi_range(ROUNDS.x, ROUNDS.y)
				hold_fire(Phase.TRUCE)
			else:
				hold_fire(Phase.LULL)
	if phase != Phase.FIREFIGHT or not _watched():
		return
	for shooter in _shooters:
		shooter.wait -= delta
		if shooter.wait > 0.0:
			continue
		if shooter.shots <= 0:
			var burst: Vector2i = WarFighter.BURSTS[shooter.piece]
			shooter.shots = _rng.randi_range(burst.x, burst.y)
			shooter.aim = _pick(shooter)
		_shoot(shooter)
		shooter.shots -= 1
		shooter.wait = float(WarFighter.RELOADS[shooter.piece]) * _rng.randf_range(0.85, 1.3) if shooter.shots > 0 else _rng.randf_range(REST.x, REST.y)


func open_fire() -> void:
	phase = Phase.FIREFIGHT
	_left = _rng.randf_range(FIRE_TIME.x, FIRE_TIME.y)
	for smoke in _smoke:
		smoke.emitting = true


func hold_fire(into := Phase.LULL) -> void:
	phase = into
	var time := TRUCE_TIME if into == Phase.TRUCE else LULL_TIME
	_left = _rng.randf_range(time.x, time.y)
	for smoke in _smoke:
		smoke.emitting = false


func _watched() -> bool:
	if not is_visible_in_tree():
		return false
	var eye := get_viewport().get_camera_3d()
	return eye != null and Vector2(eye.global_position.x, eye.global_position.z).length() < FAR


## Somewhere for his next burst to go.
func _pick(shooter: Shooter) -> Vector3:
	var roll := _rng.randf()
	if shooter.by_rail and roll > 0.5:
		if roll > 0.9:
			# At nothing: up the shaft.
			var out := -signf(shooter.at.z)
			var way := Vector3(_rng.randf_range(-0.7, 0.7), 0.0, out).normalized()
			return shooter.at + (way + Vector3.UP * tan(deg_to_rad(_rng.randf_range(STEEP.x, STEEP.y)))) * 20.0
		if shooter.king:
			# At where the other lot come from.
			return Megablock.side_frame(_rng.randi_range(1, 3)) * Vector3(_rng.randf_range(-14.0, 14.0), FourthFloor.FLOOR_Y + _rng.randf_range(-0.4, 2.6), FourthFloor.EDGE_Z)
		return _at_the_boards()
	var other := _shooters.filter(func(one: Shooter) -> bool: return one.king != shooter.king)
	return (other[_rng.randi() % other.size()] as Shooter).at + Vector3.DOWN * 0.25


## Somewhere there's a board, and not a gap in them.
func _at_the_boards() -> Vector3:
	var side: int = [0, 0, 1, 3][_rng.randi() % 4]
	var frame := Megablock.side_frame(side)
	var floor_y := FirstFloor.FLOOR_Y if _rng.randf() < 0.45 else SecondFloor.FLOOR_Y
	return frame * Vector3(_rng.randf_range(-15.0, 15.0) if side == 0 else _rng.randf_range(-9.0, 9.0), floor_y + _rng.randf_range(0.5, 3.1), KingsBoards.SHEET_Z)


func _shoot(shooter: Shooter) -> void:
	fired += 1
	var def: Dictionary = Guns.DEFS[shooter.piece]
	var way := (shooter.aim - shooter.at).normalized()
	var big := float(def["kick"]) > 2.0
	_flash(shooter.at + way * 0.7, way, big)
	_bang(shooter.at, def["sound"])
	for k in 3 if int(def["pellets"]) > 1 else 1:
		var across := way.cross(Vector3.UP).normalized()
		var line := way.rotated(across, deg_to_rad(WarFighter.WILD) * sqrt(_rng.randf())).rotated(way, _rng.randf() * TAU).normalized()
		var end := land(shooter.at, line)
		if end["on"] == "boards" and not _boarded(shooter.at, line, end):
			continue
		_flights[_next_tracer] = [shooter.at + line * 0.8, end["position"], 0.0, end]
		_next_tracer = (_next_tracer + 1) % TRACERS
		if end["position"].distance_to(shooter.at) > 2.0:
			CombatAudio.passing(self, shooter.at, end["position"], k == 0 and not big)


## Where a round from `from` going `way` ends up: {position, normal, on}, `on`
## one of "boards", "edge" (of a gallery), "front", "roof" (under the next
## gallery up), "bridge" and "ground".
static func land(from: Vector3, way: Vector3) -> Dictionary:
	# The Floor 4 skybridge, from underneath.
	var deck := FourthFloor.FLOOR_Y - 1.5
	if way.y > 0.0 and from.y < deck:
		var under := from + way * ((deck - from.y) / way.y)
		if absf(under.x) < FourthFloor.EDGE_Z and absf(under.z - FourthFloor.BRIDGE_Z) < FourthFloor.BRIDGE_WIDE / 2.0:
			return {"position": under, "normal": Vector3.DOWN, "on": "bridge"}
	var out := _leave(from, way, Megablock.ATRIUM_HALF)
	var at: Vector3 = out["position"]
	if at.y < FirstFloor.FLOOR_Y - 2.0:
		return {"position": from + way * (from.y / -way.y), "normal": Vector3.UP, "on": "ground"} if at.y < 0.0 else out.merged({"on": "edge"})
	var level := floori((at.y - FirstFloor.FLOOR_Y) / Megablock.FLOOR_HEIGHT)
	var above := at.y - FirstFloor.FLOOR_Y - level * Megablock.FLOOR_HEIGHT
	if level < 0 or above > Megablock.FLOOR_HEIGHT - 0.5:
		return out.merged({"on": "edge"})
	if level < 2:
		var side: Vector3 = out["normal"]
		return {"position": at + side * (Megablock.ATRIUM_HALF - KingsBoards.SHEET_Z + 0.01), "normal": side, "on": "boards"}
	# In over the railing, to the fronts or the slab overhead.
	var deep := _leave(from, way, FirstFloor.FACADE_Z)
	var roof := FirstFloor.FLOOR_Y + (level + 1) * Megablock.FLOOR_HEIGHT - 0.5
	if (deep["position"] as Vector3).y > roof:
		return {"position": from + way * ((roof - from.y) / way.y), "normal": Vector3.DOWN, "on": "roof"}
	var deck_y := roof + 0.5 - Megablock.FLOOR_HEIGHT
	if (deep["position"] as Vector3).y < deck_y:
		return {"position": from + way * ((deck_y - from.y) / way.y), "normal": Vector3.UP, "on": "front"}
	return deep.merged({"on": "front"})


## Where a line gets out of the square `half` either side of the middle.
static func _leave(from: Vector3, way: Vector3, half: float) -> Dictionary:
	var along := INF
	var normal := Vector3.ZERO
	for axis: int in [Vector3.AXIS_X, Vector3.AXIS_Z]:
		if absf(way[axis]) < 0.0001:
			continue
		var t := (half * signf(way[axis]) - from[axis]) / way[axis]
		if t < along:
			along = t
			normal = Vector3.ZERO
			normal[axis] = -signf(way[axis])
	return {"position": from + way * along, "normal": normal}


## Is there wood there, and not a slot or a hole already? The rest don't go
## off: whoever's behind it is meant to be safe there. Moves `end` up to it.
func _boarded(from: Vector3, way: Vector3, end: Dictionary) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(end["position"] - way * 1.0, end["position"] + way * 0.4, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty() or not String((hit["collider"] as Node).name).begins_with("Bays"):
		return false
	end["position"] = hit["position"]
	end["hit"] = hit
	return from.distance_to(hit["position"]) > 1.0


# --- What it looks like ------------------------------------------------------------

func _process(delta: float) -> void:
	for k in FLASHES:
		if _flash_left[k] > 0.0:
			_flash_left[k] -= delta
			_flashes[k].visible = _flash_left[k] > 0.0
	for light in _lights:
		if light.visible:
			light.light_energy = move_toward(light.light_energy, 0.0, delta * 60.0)
			light.visible = light.light_energy > 0.0
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	for k in TRACERS:
		var flight := _flights[k]
		_tracers[k].visible = not flight.is_empty()
		if flight.is_empty():
			continue
		var from: Vector3 = flight[0]
		var way: Vector3 = (flight[1] as Vector3) - from
		var whole := way.length()
		var head := minf(float(flight[2]) + LONG * 0.4, whole)
		var tail := maxf(head - LONG, 0.0)
		way /= maxf(whole, 0.01)
		var middle := from + way * (head + tail) / 2.0
		var wide := clampf(middle.distance_to(eye.global_position) * THIN, WIDTHS.x, WIDTHS.y)
		_tracers[k].global_transform = Transform3D(GunFx.upright(-way) * Basis.from_scale(Vector3(wide, maxf(head - tail, 0.1), wide)), from + way * head)
		flight[2] = float(flight[2]) + SPEED * delta
		if float(flight[2]) > whole:
			_flights[k] = []
			_strike(flight[3], eye.global_position)


func _flash(at: Vector3, way: Vector3, big: bool) -> void:
	var eye := get_viewport().get_camera_3d().global_position
	var size := clampf(at.distance_to(eye) * 0.16, 1.5, 6.0) * (1.5 if big else 1.0) * _rng.randf_range(0.8, 1.2)
	_flashes[_next_flash].global_transform = Transform3D((GunFx.upright(way) * Basis(Vector3.UP, _rng.randf() * TAU)).scaled(Vector3.ONE * size), at)
	_flashes[_next_flash].visible = true
	_flash_left[_next_flash] = FLASH_TIME
	_next_flash = (_next_flash + 1) % FLASHES
	var light := _lights[_next_light]
	_next_light = (_next_light + 1) % LIGHTS
	light.global_position = at + way * 0.3
	light.light_energy = 6.0 if big else 4.5
	light.visible = true


## A round getting there.
func _strike(end: Dictionary, eye: Vector3) -> void:
	var at: Vector3 = end["position"]
	var off := at.distance_to(eye)
	if end["on"] != "boards":
		_go_off(_sparks[_next_spark], at, end["normal"], off)
		_next_spark = (_next_spark + 1) % SPARKS
		if off < 30.0:
			CombatAudio.play(self, "hit_concrete", at, -4.0, 35.0)
		return
	CombatAudio.bullet(self, end["hit"])
	# Right in front of whoever's behind it, it comes through.
	var inward: Vector3 = -end["normal"]
	var behind := (eye - at).dot(inward) > 0.0
	if end["hit"] and Surfaces.of(end["hit"]) != Surfaces.WOOD:
		_go_off(_sparks[_next_spark], at, end["normal"], off)
		_next_spark = (_next_spark + 1) % SPARKS
		return
	var through := at + inward * (KingsBoards.THICK + 0.006)
	_go_off(_chips[_next_chip], through if behind else at, inward if behind else end["normal"], off)
	_next_chip = (_next_chip + 1) % CHIPS
	var hole := _holes[_next_hole]
	_next_hole = (_next_hole + 1) % HOLES
	hole.global_transform = Transform3D(Basis.looking_at(-inward if behind else -end["normal"]), through if behind else at + end["normal"] * 0.004)
	hole.visible = true


func _go_off(puff: CPUParticles3D, at: Vector3, normal: Vector3, off: float) -> void:
	puff.global_transform = Transform3D(GunFx.upright(normal), at)
	# No smaller than a pixel or two from here.
	var size := maxf(1.0, off * 0.17)
	puff.scale_amount_min = size * 0.6
	puff.scale_amount_max = size * 1.5
	puff.restart()


func _bang(at: Vector3, sound: String) -> void:
	if _quiet_for < BANG_GAP:
		return
	_quiet_for = 0.0
	var eye := get_viewport().get_camera_3d().global_position
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.global_position = at
	voice.stream = GunSounds.shot(sound, INF)
	voice.pitch_scale = _rng.randf_range(0.82, 1.1)
	# Through a front or a shop wall, there's only the thump of it.
	var indoors := smoothstep(Megablock.CONCOURSE_INNER + 1.0, Megablock.SHOP_FRONT + 3.0, maxf(absf(eye.x), absf(eye.z)))
	voice.volume_db = LOUD + MUFFLED * indoors
	voice.play()


## Nothing's left hanging in the air for when it's next looked at.
func _clear() -> void:
	for k in TRACERS:
		_flights[k] = []
		_tracers[k].visible = false
	for k in FLASHES:
		_flash_left[k] = 0.0
		_flashes[k].visible = false
	for light in _lights:
		light.visible = false


## A metre long, a metre wide and hot at the front, which is the origin. The
## tail's up +Y.
func _streak() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const BELLY := 0.12
	for k in 4:
		var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 4.0) * 0.5 + Vector3.UP * BELLY
		var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (k + 1) / 4.0) * 0.5 + Vector3.UP * BELLY
		for point: Vector3 in [Vector3.ZERO, a, b, a, Vector3.UP, b]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(point)
	var mesh := tool.commit()
	var hot := MegablockKit.glow(Color(1.0, 0.62, 0.2), 6.0).duplicate() as StandardMaterial3D
	# It shows through the murk in the shaft, which is what it's for.
	hot.disable_fog = true
	hot.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, hot)
	return mesh


func _piece(mesh: Mesh) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.visible = false
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	return piece


func _burst(material: Material, amount: int, life: float, speed: Vector2) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.amount = amount
	puff.lifetime = life
	puff.explosiveness = 0.95
	puff.direction = Vector3.UP
	puff.spread = 50.0
	puff.initial_velocity_min = speed.x
	puff.initial_velocity_max = speed.y
	puff.gravity = Vector3(0.0, -9.0, 0.0)
	puff.local_coords = false
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bit := BoxMesh.new()
	bit.size = Vector3(0.012, 0.03, 0.012)
	bit.material = material
	puff.mesh = bit
	puff.particle_flag_align_y = true
	add_child(puff)
	return puff


## Gunsmoke hanging along the edge of one of the fronts.
func _haze(side: int) -> CPUParticles3D:
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke" + Megablock.SIDE_NAMES[side].capitalize()
	smoke.emitting = false
	smoke.amount = 14
	smoke.lifetime = 7.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(13.0, 0.4, 0.5)
	smoke.direction = Vector3(0.0, 0.5, -1.0)
	smoke.spread = 30.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 0.15
	smoke.initial_velocity_max = 0.5
	smoke.scale_amount_min = 1.6
	smoke.scale_amount_max = 3.4
	var fade := Gradient.new()
	fade.set_color(0, Color(0.5, 0.45, 0.4, 0.0))
	fade.set_color(1, Color(0.4, 0.38, 0.36, 0.0))
	fade.add_point(0.25, Color(0.5, 0.44, 0.38, 0.13))
	smoke.color_ramp = fade
	var card := QuadMesh.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = MegablockKit.soft_blot()
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	card.material = paint
	smoke.mesh = card
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.transform = Megablock.side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(0.0, ThirdFloor.FLOOR_Y + 1.9, ThirdFloor.EDGE_Z - 0.2))
	add_child(smoke)
	return smoke

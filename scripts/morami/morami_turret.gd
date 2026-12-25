class_name MoramiTurret
extends Node3D
## A shock turret under the pharmacy's ceiling: a white dome with a black
## eye that follows whoever's in the shop, over a rotary cluster of barrels.
## The shop decides when it fires (MoramiPharmacy): open_fire() winds the
## barrels up and then pours charged darts into somebody until cease(). The
## node sits on the ceiling, hanging down.
##
## The rounds are only for show; the shop deals the damage. The sounds are
## rendered by tools/audio/morami_sounds.py, whose fire loop has the same RATE.
##
## RuneTech buys the same model and paints it: set the colours before adding it.

## Rounds a second, from each turret.
const RATE := 50.0
## Seconds the barrels take to wind up before the first round.
const SPIN_UP := 0.5
const SPIN_DOWN := 1.1
## Barrel speed at full tilt (radians a second), kept off multiples of the
## frame rate so they never look still.
const SPIN := 47.0
const BARRELS := 6
const TRACERS := 12
const TRACER_SPEED := 26.0
const TRACER_LENGTH := 0.36
## The share that go past them into the floor.
const STRAY := 0.35
const CHARGE := Color(0.6, 0.88, 1.0)

var shell: Material = MoramiKit.porcelain()
var trim: Material = MoramiKit.gold()
var idle_eye: Material = MoramiKit.jade(4.0)
var charge := CHARGE

var _head: Node3D
var _cluster: Node3D
var _muzzle: Node3D
var _eye: MeshInstance3D
var _flash: MeshInstance3D
var _light: OmniLight3D
var _sparks: CPUParticles3D
var _tracers: Array[MeshInstance3D] = []
## Each tracer's [from, to, metres flown], or empty when it's spare.
var _flights: Array[Array] = []
var _next_tracer := 0
var _target: Node3D
## How fast the barrels are going, 0 to 1.
var _spun := 0.0
var _due := 0.0
## Rounds fired since it was built.
var rounds := 0
var _motor: AudioStreamPlayer3D
var _roar: AudioStreamPlayer3D
var _alert := false


func _ready() -> void:
	var mount := MeshBatch.new()
	mount.cylinder(shell, 0.2, 0.06, _at(0.0, -0.03, 0.0), true, false, 24)
	mount.cylinder(trim, 0.205, 0.012, _at(0.0, -0.065, 0.0), true, false, 24)
	mount.cylinder(MoramiKit.lacquer(), 0.06, 0.12, _at(0.0, -0.12, 0.0), true, false, 16)
	mount.build(self, "Mount", false)
	_head = Node3D.new()
	_head.position.y = -0.24
	add_child(_head)
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.24
	ball.radial_segments = 24
	ball.rings = 12
	ball.material = shell
	dome.mesh = ball
	_head.add_child(dome)
	# It looks along its -Z: a ring of barrels under a dark lens.
	var gun := MeshBatch.new()
	gun.cylinder(MoramiKit.lacquer(), 0.066, 0.06, _along(Vector3(0.0, 0.0, -0.105)), true, false, 20)
	gun.cylinder(MoramiKit.lacquer(), 0.058, 0.1, _along(Vector3(0.0, -0.085, -0.09)), true, false, 20)
	gun.cylinder(trim, 0.06, 0.008, _along(Vector3(0.0, -0.085, -0.142)), true, false, 20)
	gun.build(_head, "Gun", false)
	_cluster = Node3D.new()
	_cluster.position.y = -0.085
	_head.add_child(_cluster)
	var barrels := MeshBatch.new()
	for k in BARRELS:
		var round_it := Vector2.from_angle(TAU * k / BARRELS) * 0.034
		barrels.cylinder(MoramiKit.chrome(), 0.0105, 0.2, _along(Vector3(round_it.x, round_it.y, -0.23)), true, false, 10)
	for z: float in [-0.2, -0.3]:
		barrels.cylinder(MoramiKit.lacquer(), 0.05, 0.012, _along(Vector3(0.0, 0.0, z)), true, false, 20)
	barrels.build(_cluster, "Barrels", false)
	_eye = MeshInstance3D.new()
	var lens := SphereMesh.new()
	lens.radius = 0.026
	lens.height = 0.052
	lens.radial_segments = 12
	lens.rings = 6
	_eye.mesh = lens
	_eye.position.z = -0.13
	_eye.material_override = idle_eye
	_head.add_child(_eye)
	_muzzle = Node3D.new()
	_muzzle.position = Vector3(0.0, -0.085, -0.35)
	_head.add_child(_muzzle)
	_light = OmniLight3D.new()
	_light.light_color = charge
	_light.omni_range = 3.5
	_light.light_specular = 0.2
	# Out ahead, or it bleaches the ceiling.
	_light.position.z = -0.6
	_light.visible = false
	_muzzle.add_child(_light)
	var glow := MegablockKit.glow(Color(0.25, 0.62, 1.0) if charge == CHARGE else charge, 3.5)
	_flash = MeshInstance3D.new()
	var star := SphereMesh.new()
	star.radius = 0.05
	star.height = 0.1
	star.radial_segments = 8
	star.rings = 4
	star.material = glow
	_flash.mesh = star
	_flash.visible = false
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_muzzle.add_child(_flash)
	var streak := BoxMesh.new()
	streak.size = Vector3(0.018, 0.018, TRACER_LENGTH)
	streak.material = glow
	for k in TRACERS:
		var tracer := MeshInstance3D.new()
		tracer.mesh = streak
		tracer.visible = false
		tracer.top_level = true
		tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tracer)
		_tracers.append(tracer)
		_flights.append([])
	_build_sparks(glow)
	_motor = WorldSounds.emitter(self, -2.0, -0.2, 26.0)
	_roar = WorldSounds.emitter(self, -6.0, -0.2, 40.0)
	_roar.stream = WorldSounds.one("morami_turret_fire")
	# A pair of them beat against each other.
	_roar.pitch_scale = 1.0 if position.x > 0.0 else 1.05


## What comes off wherever the rounds are landing.
func _build_sparks(glow: Material) -> void:
	_sparks = CPUParticles3D.new()
	_sparks.top_level = true
	_sparks.emitting = false
	_sparks.amount = 36
	_sparks.lifetime = 0.28
	_sparks.direction = Vector3.UP
	_sparks.spread = 80.0
	_sparks.initial_velocity_min = 1.2
	_sparks.initial_velocity_max = 4.0
	_sparks.gravity = Vector3(0.0, -9.0, 0.0)
	_sparks.scale_amount_min = 0.5
	_sparks.scale_amount_max = 1.0
	var spark := BoxMesh.new()
	spark.size = Vector3(0.012, 0.012, 0.012)
	spark.material = glow
	_sparks.mesh = spark
	add_child(_sparks)


## Red eye: it's thinking about it.
func set_alert(on: bool) -> void:
	if on == _alert:
		return
	_alert = on
	_eye.material_override = MegablockKit.glow(MoramiKit.WARN, 5.0) if on else idle_eye
	if on:
		_play("morami_turret_arm")


## Follows `point`, or with Vector3.INF sweeps the room.
func track(point: Vector3, delta: float) -> void:
	var wanted: Basis
	if point == Vector3.INF:
		var sweep := sin(Time.get_ticks_msec() / 1000.0 * 0.5 + position.x) * 1.1
		wanted = Basis.from_euler(Vector3(-0.45, sweep, 0.0))
	else:
		var to := global_basis.inverse() * (point - _head.global_position)
		if to.length_squared() < 0.01 or absf(to.normalized().y) > 0.995:
			return
		wanted = Basis.looking_at(to)
	_head.basis = _head.basis.orthonormalized().slerp(wanted, 1.0 - exp(-delta * (7.0 if _alert else 3.0)))


## Winds up and fires at `who` until cease().
func open_fire(who: Node3D) -> void:
	_target = who
	_due = 0.0
	_play("morami_turret_spin")


func cease() -> void:
	if _target == null:
		return
	_target = null
	_roar.stop()
	_sparks.emitting = false
	_play("morami_turret_down")


func _process(delta: float) -> void:
	var firing := is_instance_valid(_target)
	if _target != null and not firing:
		cease()
	_spun = move_toward(_spun, 1.0 if firing else 0.0, delta / (SPIN_UP if firing else SPIN_DOWN))
	if _spun > 0.0:
		_cluster.rotate_z(SPIN * _spun * _spun * delta)
	firing = firing and _spun >= 1.0
	if firing:
		if not _roar.playing:
			_roar.play()
		_due += delta * RATE
		while _due >= 1.0:
			_due -= 1.0
			_round(_due / RATE)
	_flash.visible = firing and randf() < 0.75
	_flash.scale = Vector3(1.0, 1.0, randf_range(1.0, 2.6)) * randf_range(0.5, 0.9)
	_light.visible = firing
	_light.light_energy = randf_range(0.4, 1.3)
	_fly(delta)


## One round on its way, `ago` seconds since it left: most into them, some past them into the floor.
func _round(ago: float) -> void:
	rounds += 1
	var from := _muzzle.global_position
	var to := _target.global_position + Vector3(randf_range(-0.2, 0.2), randf_range(0.6, 1.6), randf_range(-0.2, 0.2))
	if randf() < STRAY:
		to += Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.35, 0.35))
		var way := to - from
		if way.y < -0.05:
			to = from + way * ((from.y - _target.global_position.y - 0.02) / -way.y)
	_flights[_next_tracer] = [from, to, ago * TRACER_SPEED]
	_next_tracer = (_next_tracer + 1) % TRACERS
	_sparks.global_position = to
	_sparks.emitting = true


func _fly(delta: float) -> void:
	for k in TRACERS:
		var flight := _flights[k]
		var tracer := _tracers[k]
		tracer.visible = not flight.is_empty()
		if flight.is_empty():
			continue
		var from: Vector3 = flight[0]
		var way: Vector3 = (flight[1] as Vector3) - from
		# Starts half a streak out of the muzzle and stops when its nose lands.
		var along: float = flight[2] + TRACER_LENGTH / 2.0
		if along + TRACER_LENGTH / 2.0 > way.length() or way.length_squared() < 0.01:
			_flights[k] = []
			tracer.visible = false
			continue
		tracer.global_transform = Transform3D(Basis.looking_at(way), from + way.normalized() * along)
		flight[2] += TRACER_SPEED * delta


func _play(sound: String) -> void:
	_motor.stream = WorldSounds.one(sound)
	_motor.play()


## Lying along Z.
static func _along(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at)


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

class_name OpeningRide
extends CarrierRide
## Dagbore's crew carrier taking the survivor home, for OpeningFilm: the road
## CarrierRide films any other time, from the depot to Happy Heights. Its
## shots: up off Happy Heights and into the smog (which is the way out to
## orbit), alongside, in his seat, home coming up ahead, the works it's all
## for, the street with the shift coming off, the crew in the back, and what's
## on his handset.

## Where the survivor sits (CarrierCabin): the empty place by the window.
const SEAT_AT := Vector3(-1.27, CarrierCabin.FLOOR, 1.0)

## How far the hive goes on round the road once you can see over it: a block
## every so often, as far as the smog lets you.
const SPRAWL := Vector2(2700.0, 1900.0)
const PITCH := 205.0
## Where the camera comes to rest, straight down.
const ABOVE := -120.0

var handset: OpeningHandset
var _sprawl: RideSkyline
var _moon: DirectionalLight3D

var _you: CharacterModel
var _pose: OpeningPose
var _facing: Transform3D
var _passing: OmniLight3D


func _init() -> void:
	super()
	from_home = false


func _build() -> void:
	super()
	_you = _survivor(Vector3(SEAT_AT.x, SEAT_AT.y, CarrierCabin.BACK - 0.2 - 2.5 * CarrierCabin.BAY + 0.25), -90.0)
	_cabin.add_child(_you)
	_pose = OpeningPose.new()
	_pose.character = _you
	_pose.seat = CarrierCabin.SEAT + 0.02
	_you.get_skeleton().add_child(_pose)
	handset = OpeningHandset.new()
	_cabin.add_child(handset)
	_pose.take(handset)
	# Whoever's beside him keeps his arms to himself.
	for pose: RidePose in _cabin.find_children("*", "RidePose", true, false):
		if pose.character and Vector2(pose.character.position.x, pose.character.position.z).distance_to(Vector2(_you.position.x, _you.position.z)) < 0.7:
			pose.right_grip = Vector3(-0.17, 0.66, 0.4)
			pose.left_grip = Vector3(0.17, 0.66, 0.4)
	_moon = find_children("*", "DirectionalLight3D", false, false)[0]
	_build_sprawl()
	_facing = _you.transform
	_passing = lamp(_cabin, Vector3.ZERO, LAMP_COLOR, 0.0, 4.5)
	_passing.light_specular = 0.3


func _film(along: float, delta: float) -> void:
	var shot := int(along)
	var part := along - shot
	if _cut_to(shot):
		var inside := shot in [2, 6, 7]
		_outside.visible = not inside
		_sprawl.visible = shot == 0
		_cabin.visible = inside
		environment.fog_density = 0.0019
		environment.tonemap_exposure = 0.58 if shot in [2, 7] else 1.0
		environment.fog_light_color = HAZE
		_moon.light_energy = 0.7
	for i in _trains.size():
		_trains[i].position.z = wrapf(time * (46.0 if i % 2 == 0 else -38.0) + i * 330.0, -900.0, 400.0)
	var bump := _rattle(1.0)
	var z: float = [-240.0, lerpf(-60.0, -172.0, part), lerpf(-150.0, -250.0, part), lerpf(-296.0, -396.0, 1.0 - pow(1.0 - part, 1.7)), lerpf(-60.0, -90.0, part), lerpf(70.0, 12.0, part), lerpf(-180.0, -300.0, part), lerpf(-120.0, -170.0, part)][shot]
	_carrier.position = Vector3(0.0, 0.05 + bump.y * 0.8, z)
	_carrier.rotation.z = bump.x * 0.12
	_wash.position = Vector3(ROAD_HALF - 1.4, 5.6, roundf((z - 1.0) / LAMP_GAP) * LAMP_GAP)
	match shot:
		0:
			_rise(part)
		1:
			camera.fov = 58.0
			var ahead := lerpf(-15.0, 12.0, smoothstep(0.0, 1.0, part))
			camera.position = Vector3(lerpf(-12.0, -9.0, part), lerpf(1.4, 5.2, part), z + ahead) + _rattle(0.6)
			camera.look_at(Vector3(0.4, lerpf(3.8, 8.0, part), z + ahead * 0.1 - 7.0 * part))
			_traffic.patrol.position = Vector3(17.0, lerpf(12.0, 17.0, part), z + lerpf(34.0, -46.0, part))
			_traffic.patrol.rotation = Vector3(-0.05, 0.0, sin(time * 0.8) * 0.06)
		2:
			_sit(part, smoothstep(0.35, 0.65, part))
			_light_him(delta, bump)
		3:
			camera.fov = 56.0
			camera.position = Vector3(lerpf(9.0, 6.4, part), lerpf(3.0, 13.0, smoothstep(0.0, 1.0, part)), lerpf(-262.0, -300.0, part))
			camera.look_at(Vector3(0.0, lerpf(22.0, 46.0, part), GATE_Z))
			for i in _doors.size():
				_doors[i].position.x = (-1.0 if i == 0 else 1.0) * lerpf(3.4, 9.6, smoothstep(0.2, 0.85, part))
		4:
			# Dagbore's front, and whose name's over it.
			camera.fov = 48.0
			camera.position = Vector3(lerpf(-46.0, -26.0, part), lerpf(30.0, 52.0, part), lerpf(-96.0, -84.0, part))
			camera.look_at(Vector3(lerpf(6.0, 0.0, part), lerpf(56.0, 68.0, part), 40.0))
		5:
			# Everybody else who does what he does.
			camera.fov = 36.0
			camera.position = Vector3(lerpf(-10.6, -9.8, part), lerpf(1.9, 2.5, part), lerpf(6.0, 1.0, part))
			camera.look_at(Vector3(lerpf(1.5, 0.0, part), lerpf(6.5, 3.4, part), lerpf(74.0, 40.0, part)))
		6:
			camera.fov = 62.0
			camera.position = _carrier.position + Vector3(lerpf(0.30, 0.16, part), 2.0, lerpf(3.3, 2.2, part)) + _rattle(1.0)
			camera.look_at(_carrier.position + Vector3(-0.1 + sin(time * 0.5) * 0.12, 1.72, -4.0) + _rattle(1.8))
			_cabin.sway(delta, bump)
			_passing.light_energy = 0.0
			_sit_still()
		7:
			_read(part)
			_light_him(delta, bump)
	_wheels_dust.emitting = shot in [1, 3, 5] and delta > 0.0


## Off the front of Happy Heights, back and up till the hive's a floor of lights.
func _rise(part: float) -> void:
	var up := pow(part, 2.3)
	camera.fov = lerpf(52.0, 64.0, part)
	camera.position = Vector3(lerpf(7.0, 0.0, part), 24.0 + 1250.0 * up, lerpf(-318.0, ABOVE, smoothstep(0.0, 1.0, part)))
	var down := smoothstep(0.16, 0.85, part)
	camera.look_at(camera.position + Vector3(lerpf(-0.05, 0.0, down), lerpf(0.30, -1.0, down), lerpf(-1.0, -0.24, down)).normalized(), Vector3(0.0, 1.0, -0.01).lerp(Vector3(0.0, 0.3, -1.0), down).normalized())
	# Thin enough to see down through, till it isn't.
	environment.fog_density = lerpf(0.0019, 0.00058, smoothstep(0.1, 0.5, part))
	environment.fog_light_color = HAZE.lerp(Color(0.40, 0.235, 0.14), smoothstep(0.2, 0.8, part))
	_moon.light_energy = lerpf(0.7, 0.34, smoothstep(0.2, 0.7, part))


## Every block there is, out to where the smog has them, and lit streets
## between them. Only for looking down on.
func _build_sprawl() -> void:
	_sprawl = RideSkyline.new()
	add_child(_sprawl)
	_sprawl.name = "Sprawl"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4040
	var across := int(SPRAWL.x / PITCH)
	var down := int(SPRAWL.y / PITCH)
	for i in range(-across, across + 1):
		for k in range(-down, down + 1):
			var at := Vector3(i * PITCH + rng.randf_range(-26.0, 26.0), RideSkyline.FOOT, ABOVE + k * PITCH + rng.randf_range(-26.0, 26.0))
			# Not on top of what CarrierRide's put there.
			if absf(at.x) < 660.0 and at.z < 540.0 and at.z > -1400.0:
				if absf(at.x) < 560.0 or at.z > 380.0:
					continue
			var size := Vector3(rng.randf_range(85.0, 150.0), rng.randf_range(240.0, 640.0), rng.randf_range(85.0, 150.0))
			_sprawl.megablock(at, size, rng.randf_range(-9.0, 9.0), float(rng.randf() < 0.3), true)
			_sprawl.add(RideSkyline.Part.HAB, Vector3(PITCH * 0.92, rng.randf_range(70.0, 150.0), PITCH * 0.92), at + Vector3.UP * 40.0)
	# Packed in round the feet of the ones along the road, under the street.
	for i in 24:
		for k in 46:
			var at := Vector3((-1.0 if i % 2 == 0 else 1.0) * (52.0 + (i / 2) * 46.0), RideSkyline.FOOT, 520.0 - k * 42.0)
			var top := rng.randf_range(-44.0, -26.0) if absf(at.x) < 90.0 else rng.randf_range(-30.0, 26.0)
			var size := Vector3(rng.randf_range(30.0, 42.0), top - RideSkyline.FOOT, rng.randf_range(28.0, 38.0))
			_sprawl.add(RideSkyline.Part.HAB, size, at + Vector3.UP * size.y / 2.0)
			_sprawl.add(RideSkyline.Part.LIT, Vector3(size.x + 1.5, 1.2, size.z + 1.5), at + Vector3.UP * (size.y - 3.0), Transform3D.IDENTITY, float(rng.randf() < 0.2), rng.randf_range(0.8, 2.4))
			_sprawl.add(RideSkyline.Part.BARE, Vector3(size.x * 0.4, 6.0, size.z * 0.3), at + Vector3(rng.randf_range(-8.0, 8.0), size.y + 2.0, rng.randf_range(-8.0, 8.0)))
	for i in range(-across, across + 1):
		for s: float in [-1.0, 1.0]:
			_street(Vector3((i + 0.5) * PITCH + s * 5.0, 0.0, ABOVE), Vector3(4.0, 2.0, SPRAWL.y * 2.0), absf((i + 0.5) * PITCH) < 620.0)
	for k in range(-down, down + 1):
		for s: float in [-1.0, 1.0]:
			_street(Vector3(0.0, 0.0, ABOVE + (k + 0.5) * PITCH + s * 5.0), Vector3(SPRAWL.x * 2.0, 2.0, 4.0), false)
	# What the roofs have on them, near enough to make out.
	for k in 900:
		var at := Vector3(rng.randf_range(-1.0, 1.0) * SPRAWL.x, rng.randf_range(20.0, 120.0), ABOVE + rng.randf_range(-1.0, 1.0) * SPRAWL.y)
		if absf(at.x) > 110.0:
			_sprawl.add(RideSkyline.Part.BEACON if k % 9 == 0 else RideSkyline.Part.LIT, Vector3(rng.randf_range(3.0, 7.0), 2.0, rng.randf_range(3.0, 22.0)), at, Transform3D.IDENTITY, float(k % 4 == 0), 1.6)
	_sprawl.add(RideSkyline.Part.BARE, Vector3(SPRAWL.x * 2.4, 4.0, SPRAWL.y * 2.4), Vector3(0.0, RideSkyline.FOOT - 8.0, ABOVE))
	_sprawl.finish()


## Lamps either side of somewhere you could drive down.
func _street(at: Vector3, size: Vector3, broken: bool) -> void:
	if not broken:
		_sprawl.add(RideSkyline.Part.LIT, size, at, Transform3D.IDENTITY, 0.0, 2.6)
		return
	# Either end, and not through the middle of the canyon.
	for s: float in [-1.0, 1.0]:
		_sprawl.add(RideSkyline.Part.LIT, Vector3(size.x, size.y, 760.0), Vector3(at.x, at.y, ABOVE + s * (SPRAWL.y - 380.0)), Transform3D.IDENTITY, 0.0, 2.6)


static func _survivor(pos: Vector3, facing_deg: float) -> CharacterModel:
	var model := CharacterModel.new()
	model.model_path = "res://assets/characters/player.glb"
	model.extra_clips_path = Npc.CLIPS_PATH
	model.always_smooth = true
	model.position = pos
	model.rotation_degrees.y = facing_deg
	return model


func _light_him(delta: float, bump: Vector3) -> void:
	_cabin.sway(delta, bump)
	# He's right under the tubes.
	_cabin._tubes.light_energy *= 0.24
	# Street lamps, going by outside.
	var by := fmod(time * 1.15, 1.0)
	_passing.light_energy = 1.7 * smoothstep(0.0, 0.2, by) * (1.0 - smoothstep(0.35, 0.75, by))
	_passing.position = _facing * Vector3(lerpf(2.2, -2.2, by), 1.75, -1.15)


## Over what he's reading.
func _read(part: float) -> void:
	_sit_still()
	var into := _cabin.global_transform * _facing
	camera.fov = lerpf(46.0, 38.0, part)
	var screen := handset.global_transform
	camera.global_position = screen * Vector3(0.085, 0.015, 0.27) + _rattle(0.25)
	camera.look_at(screen * Vector3(0.0, 0.008, 0.0), (into.basis.y + screen.basis.y * 0.6).normalized())


## Head down over the handset.
func _sit_still() -> void:
	_hold(0.0)


func _sit(part: float, away: float) -> void:
	var into := _cabin.global_transform * _facing
	var rock := _rattle(1.0)
	camera.fov = 40.0
	camera.global_position = into * Vector3(lerpf(0.62, 0.50, part), 1.30, lerpf(-1.36, -1.22, part)) + rock * 0.5
	camera.look_at(into * Vector3(-0.05, 1.10, -0.1) + rock * 0.8)
	_hold(away)


## At the handset, and then, as `away` goes to 1, at nothing.
func _hold(away: float) -> void:
	var into := _cabin.global_transform * _facing
	_pose.lean = 0.10 - 0.12 * away
	_pose.bow = lerpf(0.3, 0.02, away)
	_pose.left_at = into * Vector3(-0.19, 0.67, -0.36)
	_pose.left_way = into.basis * Vector3(0.9, 0.05, -0.4)
	_pose.left_fingers = into.basis * Vector3(0.35, -0.2, -0.9)
	_pose.cradle(into * Vector3(0.09, lerpf(1.04, 0.84, away), -0.36), into.basis * Vector3(-0.06, 0.66, 0.75))
	_you.update_locomotion(0.0, true, 6.5)
	_you.look_at_point(handset.global_position if away < 0.4 else into * Vector3(-2.6, 1.7, -3.0))
	handset.visible = true

class_name OpeningShift
extends Node3D
## Everybody and everything else at work on the floor while OpeningFilm's
## there: the pouring line running, a smith at an anvil, hands hauling slag
## and carrying, a load going over on the crane, and the big furnaces letting
## go in the pit. Stands in FoundryFloor's own space and uses its stations.
## OpeningFoundry calls work() with the time; nothing here moves by itself
## but fire and smoke.

## The pouring line: moulds on the belt, and seconds for each.
const MOULDS := 9
const BEAT := 3.1
const POURS := 2.2
const ANVIL := Vector3(1.7, 0.0, -25.0)
const BLOW := 1.15
const HAUL_FROM := Vector3(-1.2, 0.0, -31.0)
const HAUL_TO := Vector3(-0.4, 0.0, -9.0)
const HAUL_TIME := 17.0
const GRINDER := Vector3(-2.4, 0.0, -22.6)
const LOAD_X := 3.7
const LOAD_Y := 5.4

## Each: who, from, to, seconds to cross, how far on they start, what they've got.
var _walkers: Array[Dictionary] = []
var _floor: FoundryFloor
var _ladle: FoundryLadle
var _moulds: Array[Dictionary] = []
var _smith: CharacterModel
var _smith_pose: OpeningPose
var _hammer: Node3D
var _hit: CPUParticles3D
var _billet: OmniLight3D
var _blows := 0
var _hauler: CharacterModel
var _haul_pose: OpeningPose
var _cart: Node3D
var _load: Node3D
var _beacon: OmniLight3D
var _fountains: Array[CPUParticles3D] = []
var _flash: OmniLight3D
var _grind: CPUParticles3D
var _grind_light: OmniLight3D
var _vents: Array[CPUParticles3D] = []


func _init(place: FoundryFloor) -> void:
	name = "OpeningShift"
	_floor = place


func _ready() -> void:
	_build_pour()
	_build_smith()
	_build_haul()
	_build_load()
	_build_grinder()
	_build_walkers()
	_build_pit()
	_build_air()


func work(time: float, delta: float) -> void:
	_pour(time + 1.6)
	_forge(time)
	_haul(time)
	_run_grinder(time)
	_carry_load(time)
	_walk(time)
	# The pit goes up in turns.
	for i in _fountains.size():
		_fountains[i].emitting = fmod(time + 4.2 * i + 2.6, 8.4) < 4.6
	_flash.light_energy = 7.0 + 5.0 * (0.5 + 0.5 * sin(time * 11.0)) * (0.5 + 0.5 * sin(time * 4.3 + 1.0))
	for i in _vents.size():
		_vents[i].emitting = fmod(time + i * 1.7, 5.1) < 2.4
	var stack := _floor.stack
	stack._phase = time * 1.3
	stack.crane_x = sin(time * 0.35) * 1.4
	stack._show_crane()
	if delta > 0.0:
		for model: CharacterModel in [_smith]:
			model.update_locomotion(0.0, true, 6.5)


# --- The pouring line ---------------------------------------------------------

func _build_pour() -> void:
	var pour := _floor.pour
	_ladle = FoundryLadle.new()
	_floor.add_child(_ladle)
	_ladle.transform = _floor._hung_at(pour, PourGame.HANG)
	_ladle.level = 0.9
	for mould in pour.moulds:
		(mould["node"] as Node3D).queue_free()
	pour.moulds.clear()
	for i in MOULDS:
		_moulds.append(pour._build_mould(1.0))
	pour.ladle = _ladle
	# Whoever's on the lever.
	var at := pour.transform * pour.stand
	var hand := RideStage.hand(self, at, 0.0, 701, "Fix_Screw")
	hand.rotation.y = pour.rotation.y
	_kit(hand)
	var mate := RideStage.hand(self, pour.transform * Vector3(-2.6, 0.0, 1.5), 0.0, 709, "Talk_Argue")
	mate.rotation.y = pour.rotation.y - 0.9
	_kit(mate)


func _pour(time: float) -> void:
	var pour := _floor.pour
	var count := floorf(time / BEAT)
	var into := fmod(time, BEAT)
	var on := smoothstep(0.0, 0.3, into) * (1.0 - smoothstep(POURS - 0.35, POURS, into))
	_ladle.tilt = 0.27 + 0.62 * on
	var along := count + smoothstep(POURS + 0.05, BEAT, into)
	for i in MOULDS:
		var spot := wrapf(along - i, -3.0, MOULDS - 3.0)
		var mould := _moulds[i]
		(mould["node"] as Node3D).position = Vector3(spot * PourGame.GAP, PourGame.BELT_Y, 0.0)
		mould["fill"] = clampf(into / POURS, 0.0, 0.97) if absf(spot) < 0.01 else float(spot > 0.0) * 0.97
		pour._show_fill(mould)
	for roller in pour._rollers:
		roller.rotation.y = -along * PourGame.GAP / 0.13
	pour._show_stream(on)
	if on > 0.0:
		var foot := PourGame.BELT_Y + PourGame.DEEP * into / POURS
		var from := pour.transform.affine_inverse() * _ladle.lip()
		pour._stream.scale.y = from.y - foot
		pour._splash.position.y = foot + 0.05


# --- The anvil ------------------------------------------------------------------

func _build_smith() -> void:
	var iron := MegablockKit.metal_panel(Color(0.2, 0.19, 0.185))
	var batch := MeshBatch.new()
	batch.bevel_box(MegablockKit.flat(Color(0.2, 0.14, 0.09), 0.95), Vector3(0.62, 0.5, 0.62), _put(ANVIL + Vector3.UP * 0.25), 0.03, false)
	batch.bevel_box(iron, Vector3(0.34, 0.2, 0.26), _put(ANVIL + Vector3.UP * 0.6), 0.03, false)
	batch.bevel_box(iron, Vector3(0.86, 0.14, 0.3), _put(ANVIL + Vector3.UP * 0.76), 0.02, false)
	batch.bevel_box(MegablockKit.glow(Color(1.0, 0.42, 0.1), 4.5), Vector3(0.5, 0.07, 0.11), _put(ANVIL + Vector3.UP * 0.865), 0.015, false)
	# What's been done already, still warm.
	for k in 5:
		batch.bevel_box(MegablockKit.glow(Color(0.9, 0.16, 0.03), 1.3) if k < 2 else iron, Vector3(0.5, 0.08, 0.12), _put(ANVIL + Vector3(-1.1 + 0.03 * k, 0.05 + 0.085 * (k / 2), 0.5 + 0.16 * (k % 2))), 0.015, false)
	batch.build(self, "Anvil", false)
	_smith = RideStage.hand(self, ANVIL + Vector3(0.1, 0.0, 0.78), 0.0, 733, "Idle")
	_kit(_smith)
	_smith_pose = _pose(_smith)
	_hammer = Node3D.new()
	add_child(_hammer)
	var tool := MeshBatch.new()
	tool.rod(MegablockKit.flat(Color(0.36, 0.24, 0.14), 0.8), 0.018, Vector3(0.0, -0.2, 0.0), Vector3(0.0, 0.52, 0.0), true)
	tool.bevel_box(iron, Vector3(0.1, 0.11, 0.24), _put(Vector3(0.0, 0.52, 0.0)), 0.015, false)
	tool.build(_hammer, "Hammer", false)
	_hit = ShiftFx.chips(34, Color(1.0, 0.6, 0.2), true)
	_hit.direction = Vector3.UP
	_hit.spread = 75.0
	_hit.initial_velocity_max = 5.5
	_hit.scale_amount_min = 0.2
	_hit.scale_amount_max = 0.8
	_hit.position = ANVIL + Vector3.UP * 0.92
	add_child(_hit)
	_billet = RideStage.lamp(self, ANVIL + Vector3(0.0, 1.35, 0.1), FoundryKit.HOT, 1.6, 4.5)


func _forge(time: float) -> void:
	var beat := fmod(time + 0.3, BLOW) / BLOW
	# Up slowly, down all at once, and a rest on it.
	var up := smoothstep(0.12, 0.62, beat) * (1.0 - smoothstep(0.76, 0.9, beat))
	var down := ANVIL + Vector3(0.02, 1.06, 0.50)
	var high := ANVIL + Vector3(0.26, 1.78, 0.80)
	var at := down.lerp(high, up) + Vector3(0.0, 0.0, 0.1) * sin(up * PI)
	var way := Vector3(-0.05, -0.28, -1.0).lerp(Vector3(0.1, 1.0, 0.55), up).normalized()
	_smith_pose.right_at = at
	_smith_pose.right_way = way
	_smith_pose.right_fingers = Vector3(-1.0, 0.1, 0.0)
	_smith_pose.left_at = at - way * 0.13
	_smith_pose.left_way = way
	_smith_pose.left_fingers = Vector3(1.0, 0.1, 0.0)
	_smith_pose.lean = lerpf(0.42, 0.02, up)
	_smith.look_at_point(ANVIL + Vector3.UP * 0.8)
	var side := Vector3.RIGHT
	_hammer.transform = Transform3D(Basis(side, way, side.cross(way).normalized()).orthonormalized(), at)
	var struck := int((time + 0.3) / BLOW + 0.11)
	if struck != _blows:
		_blows = struck
		_hit.restart()
		var ring := WorldSounds.emitter(self, -3.0, 1.0, 60.0)
		ring.position = ANVIL + Vector3.UP
		ring.stream = load("res://assets/audio/dagbore/pick_%d.ogg" % (struck % 4 + 1))
		ring.bus = OpeningScript.DIN
		ring.pitch_scale = 0.8
		ring.finished.connect(ring.queue_free)
		ring.play()
	_billet.light_energy = 1.5 + 3.0 * exp(-fmod(beat + 0.11, 1.0) * 9.0)


# --- Slag, going out --------------------------------------------------------------

func _build_haul() -> void:
	_cart = Node3D.new()
	add_child(_cart)
	var iron := MegablockKit.metal_panel(Color(0.34, 0.22, 0.14))
	var dark := MegablockKit.metal_panel(Color(0.16, 0.15, 0.145))
	var batch := MeshBatch.new()
	# A tub on four wheels. It goes toward -Z.
	batch.bevel_box(iron, Vector3(0.95, 0.08, 1.35), _put(Vector3(0.0, 0.36, 0.0)), 0.02, false)
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.05, 0.5, 1.35), Transform3D(Basis(Vector3.BACK, -s * 0.16), Vector3(s * 0.5, 0.62, 0.0)), false)
		batch.box(iron, Vector3(1.0, 0.5, 0.05), _put(Vector3(0.0, 0.62, s * 0.66)), false)
		batch.rod(dark, 0.022, Vector3(s * 0.32, 0.5, 0.66), Vector3(s * 0.32, 1.02, 1.02))
		for z: float in [-0.45, 0.45]:
			batch.cylinder(dark, 0.17, 0.08, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * 0.44, 0.17, z)), true, false, 14)
	batch.rod(dark, 0.022, Vector3(-0.42, 1.02, 1.02), Vector3(0.42, 1.02, 1.02), true)
	batch.box(FoundryKit.molten(0.62), Vector3(0.96, 0.04, 1.26), _put(Vector3(0.0, 0.76, 0.0)), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 9:
		batch.bevel_box(dark, Vector3.ONE * rng.randf_range(0.14, 0.28), Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0)), Vector3(rng.randf_range(-0.3, 0.3), 0.8, rng.randf_range(-0.48, 0.48))), 0.03, false)
	batch.build(_cart, "Tub", false)
	RideStage.pin(_cart)
	RideStage.lamp(_cart, Vector3(0.0, 1.3, 0.0), FoundryKit.HOT, 2.2, 4.0)
	var smoke := _puffs(14, 0.5, Color(0.12, 0.08, 0.06, 0.3), 2.2)
	smoke.position.y = 0.9
	_cart.add_child(smoke)
	_hauler = RideStage.hand(self, HAUL_FROM, 0.0, 757, "Idle")
	_kit(_hauler)
	_haul_pose = _pose(_hauler)
	_haul_pose.lean = 0.3


func _haul(time: float) -> void:
	var gone := clampf((time + 3.0) / HAUL_TIME, 0.0, 1.0)
	var at := HAUL_FROM.lerp(HAUL_TO, gone)
	var way := (HAUL_TO - HAUL_FROM).normalized()
	# It goes the way he's walking: from the rail to the door, +Z.
	var frame := Transform3D(Basis.looking_at(way), at)
	_cart.transform = frame * Transform3D(Basis(Vector3.BACK, 0.008 * sin(time * 13.0)), Vector3(0.0, 0.006 * absf(sin(time * 9.0)), 0.0))
	_hauler.position = frame * Vector3(0.0, 0.0, 1.52)
	_hauler.rotation.y = frame.basis.get_euler().y
	_hauler.update_locomotion(HAUL_FROM.distance_to(HAUL_TO) / HAUL_TIME, true, 6.5)
	_haul_pose.right_at = frame * Vector3(0.24, 1.02, 1.02)
	_haul_pose.left_at = frame * Vector3(-0.24, 1.02, 1.02)
	_haul_pose.right_way = frame.basis * Vector3.LEFT
	_haul_pose.left_way = frame.basis * Vector3.RIGHT
	_haul_pose.right_fingers = frame.basis * Vector3(0.0, 0.35, -1.0)
	_haul_pose.left_fingers = frame.basis * Vector3(0.0, 0.35, -1.0)


# --- The grinder ----------------------------------------------------------------------

## Somebody taking the edges off a casting, and a yard of sparks with it.
func _build_grinder() -> void:
	var iron := MegablockKit.metal_panel(Color(0.3, 0.26, 0.22))
	var batch := MeshBatch.new()
	batch.bevel_box(iron, Vector3(0.5, 0.86, 0.5), _put(GRINDER + Vector3.UP * 0.43), 0.03, false)
	batch.cylinder(MegablockKit.metal_panel(Color(0.5, 0.47, 0.43)), 0.24, 0.09, Transform3D(Basis(Vector3.BACK, PI / 2.0), GRINDER + Vector3(0.0, 1.02, 0.0)), true, false, 24)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.62, 0.36, 0.12)), Vector3(0.18, 0.2, 0.5), _put(GRINDER + Vector3(0.0, 1.19, 0.0)), 0.04, false)
	batch.build(self, "Grinder", false)
	var hand := RideStage.hand(self, GRINDER + Vector3(0.0, 0.0, 0.72), 0.0, 907, "Fix_Screw")
	_kit(hand)
	_grind = FoundryKit.sparks(130, Vector3(-1.0, 0.42, 0.1), 7.0)
	_grind.spread = 13.0
	_grind.lifetime = 0.85
	_grind.scale_amount_min = 0.12
	_grind.scale_amount_max = 0.42
	_grind.position = GRINDER + Vector3(-0.2, 1.1, 0.0)
	add_child(_grind)
	_grind_light = RideStage.lamp(self, GRINDER + Vector3(-0.9, 1.4, 0.0), Color(1.0, 0.68, 0.34), 0.0, 5.0)


func _run_grinder(time: float) -> void:
	var on := fmod(time + 0.4, 3.4) < 2.6
	_grind.emitting = on
	_grind_light.light_energy = (2.6 + 1.4 * sin(time * 61.0) * sin(time * 23.0)) if on else 0.0


# --- Overhead -----------------------------------------------------------------------

## A girder fresh out of the mould, going down the hall on the crane.
func _build_load() -> void:
	_load = Node3D.new()
	add_child(_load)
	var iron := MegablockKit.metal_panel(Color(0.3, 0.25, 0.2))
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		batch.rod(iron, 0.022, Vector3(0.0, 0.1, s * 1.1), Vector3(0.0, 2.1, s * 0.12))
		batch.rod(iron, 0.03, Vector3(s * 0.06, 2.2, 0.0), Vector3(s * 0.06, FoundryFloor.HEIGHT - 3.2 - LOAD_Y, 0.0))
		batch.box(MegablockKit.glow(Color(1.0, 0.36, 0.07), 3.2), Vector3(0.5, 0.07, 3.1), _put(Vector3(0.0, s * 0.2, 0.0)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.27, 0.04), 2.2), Vector3(0.09, 0.4, 3.1), _put(Vector3.ZERO), false)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.62, 0.36, 0.12)), Vector3(0.34, 0.4, 0.34), _put(Vector3(0.0, 2.2, 0.0)), 0.04, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(1.5, 0.4, 0.9), _put(Vector3(0.0, FoundryFloor.HEIGHT - 3.0 - LOAD_Y, 0.0)), false)
	batch.box(MegablockKit.glow(Color(1.0, 0.55, 0.1), 6.0), Vector3(0.16, 0.16, 0.16), _put(Vector3(0.0, 2.5, 0.0)), false)
	batch.build(_load, "Load", false)
	RideStage.pin(_load)
	RideStage.lamp(_load, Vector3(0.0, -0.9, 0.0), FoundryKit.HOT, 3.0, 7.0)
	_beacon = RideStage.lamp(_load, Vector3(0.0, 2.6, 0.5), Color(1.0, 0.5, 0.08), 0.0, 6.0)
	var rail := MeshBatch.new()
	rail.box(iron, Vector3(0.3, 0.5, FoundryFloor.WALK), _put(Vector3(LOAD_X, FoundryFloor.HEIGHT - 2.9, -FoundryFloor.WALK / 2.0)), false)
	rail.build(self, "LoadRail", false)
	FoundryKit.play(self, "crane", Vector3(LOAD_X, LOAD_Y, -20.0), -2.0)


func _carry_load(time: float) -> void:
	_load.position = Vector3(LOAD_X, LOAD_Y + 0.04 * sin(time * 1.4), lerpf(-30.0, -10.0, clampf(time / 16.5, 0.0, 1.0)))
	_load.rotation = Vector3(0.02 * sin(time * 1.3), 0.35 + 0.22 * sin(time * 0.5), 0.03 * sin(time * 1.1 + 1.0))
	_beacon.light_energy = 5.0 * pow(maxf(sin(time * 7.0), 0.0), 3.0)


# --- Hands ------------------------------------------------------------------------------

func _build_walkers() -> void:
	for row: Array in [
		[Vector3(-2.6, 0.0, -17.6), Vector3(5.4, 0.0, -28.4), 8.6, 0.25, 811, "sack"],
		[Vector3(6.2, 0.0, -15.2), Vector3(1.2, 0.0, -31.0), 12.0, 0.1, 823, "rods"],
		[Vector3(4.9, 0.0, -31.2), Vector3(5.2, 0.0, -11.5), 14.0, 0.05, 839, ""],
		[Vector3(-4.2, 0.0, -31.0), Vector3(3.2, 0.0, -18.0), 11.0, 0.3, 853, "rods"],
	]:
		var who := RideStage.hand(self, row[0], 0.0, row[4], "Idle")
		_kit(who)
		var walker := {"who": who, "from": row[0], "to": row[1], "takes": row[2], "on": row[3], "pose": null}
		if row[5] != "":
			var pose := _pose(who)
			var held := _burden(row[5])
			who.add_child(held)
			walker["pose"] = pose
			pose.lean = 0.14 if row[5] == "sack" else 0.04
		_walkers.append(walker)
	# Leaning on the rail, looking at what they'll be doing tomorrow.
	for row: Array in [[Vector3(-1.9, 0.0, -31.7), 871, "Idle_Weary"], [Vector3(-0.9, 0.0, -31.8), 883, "Talk_Explain"], [Vector3(8.4, 0.0, -31.6), 887, "Idle_Hands_On_Hips"]]:
		_kit(RideStage.hand(self, row[0], 0.0, row[1], row[2]))


## Something over the right shoulder, in the carrier's own space: they face -Z.
func _burden(what: String) -> Node3D:
	var held := Node3D.new()
	var batch := MeshBatch.new()
	if what == "sack":
		var cloth := MegablockKit.flat(Color(0.34, 0.26, 0.17), 0.95)
		batch.bevel_box(cloth, Vector3(0.36, 0.28, 0.74), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.19, 1.63, 0.1)), 0.11, false)
	else:
		for k in 5:
			var at := Vector3(0.2 + 0.035 * (k % 3), 1.52 + 0.035 * (k / 3), 0.0)
			batch.rod(MegablockKit.metal_panel(Color(0.36, 0.25, 0.18)), 0.016, at + Vector3(0.0, -0.1, -1.5), at + Vector3(0.0, 0.14, 1.6), true)
	batch.build(held, "Burden", false)
	RideStage.pin(held)
	return held


func _walk(time: float) -> void:
	for walker in _walkers:
		var who := walker["who"] as CharacterModel
		var from: Vector3 = walker["from"]
		var to: Vector3 = walker["to"]
		var gone := clampf(time / float(walker["takes"]) * 0.8 + float(walker["on"]), 0.0, 1.0)
		var way := to - from
		who.position = from.lerp(to, gone)
		who.rotation.y = atan2(-way.x, -way.z)
		who.update_locomotion(0.8 * way.length() / float(walker["takes"]) if gone < 1.0 else 0.0, true, 6.5)
		var pose := walker["pose"] as OpeningPose
		if pose:
			var frame := who.global_transform
			pose.right_at = frame * Vector3(0.24, 1.47, -0.24)
			pose.right_way = frame.basis * Vector3(0.0, 0.1, -1.0)
			pose.right_fingers = frame.basis * Vector3(-0.3, 1.0, 0.0)


## The works' own kit.
func _kit(who: CharacterModel) -> void:
	NpcGear.attach(who.get_skeleton(), "apron", Color(0.28, 0.18, 0.11))


func _pose(who: CharacterModel) -> OpeningPose:
	var pose := OpeningPose.new()
	pose.character = who
	pose.lean = 0.0
	who.get_skeleton().add_child(pose)
	return pose


# --- Fire and smoke -----------------------------------------------------------------------

func _build_pit() -> void:
	for spot: Vector3 in [Vector3(-7.0, -3.5, -48.0), Vector3(5.6, -3.5, -46.0)]:
		var up := FoundryKit.sparks(160, Vector3(0.1, 1.0, 0.25), 17.0)
		up.position = spot
		up.lifetime = 2.1
		up.spread = 24.0
		up.scale_amount_min = 1.2
		up.scale_amount_max = 3.6
		add_child(up)
		_fountains.append(up)
	_flash = RideStage.lamp(self, Vector3(-4.0, 2.0, -40.0), Color(1.0, 0.46, 0.14), 8.0, 26.0)
	var bank := _puffs(26, 4.0, Color(0.16, 0.085, 0.05, 0.34), 9.0)
	bank.position = Vector3(0.0, -4.0, -40.0)
	bank.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bank.emission_box_extents = Vector3(11.0, 1.0, 5.0)
	bank.initial_velocity_min = 0.9
	bank.initial_velocity_max = 1.8
	add_child(bank)


func _build_air() -> void:
	# Embers, everywhere, all the time.
	var embers := CPUParticles3D.new()
	embers.amount = 150
	embers.lifetime = 7.0
	embers.preprocess = 7.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(11.0, 3.5, 12.0)
	embers.position = Vector3(-1.0, 3.2, -22.0)
	embers.direction = Vector3(0.4, 1.0, 0.5)
	embers.spread = 60.0
	embers.gravity = Vector3(0.06, 0.08, 0.05)
	embers.initial_velocity_min = 0.1
	embers.initial_velocity_max = 0.6
	embers.scale_amount_min = 0.25
	embers.scale_amount_max = 1.0
	embers.color = Color(1.0, 0.5, 0.14)
	embers.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.15, 0.6)
	var dot := ShiftFx.fire_mesh().duplicate() as QuadMesh
	dot.size = Vector2.ONE * 0.045
	embers.mesh = dot
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(embers)
	for vent: Array in [[Vector3(-12.2, 6.3, -16.5), Vector3(1.0, -0.5, 0.0)], [Vector3(12.2, 6.3, -24.7), Vector3(-1.0, -0.4, 0.0)], [Vector3(-12.2, 6.3, -29.0), Vector3(1.0, -0.3, 0.3)]]:
		var steam := _puffs(22, 0.15, Color(0.62, 0.5, 0.42, 0.22), 1.9)
		steam.position = vent[0]
		steam.direction = vent[1]
		steam.spread = 9.0
		steam.initial_velocity_min = 3.0
		steam.initial_velocity_max = 5.0
		steam.damping_min = 1.6
		steam.damping_max = 2.2
		add_child(steam)
		_vents.append(steam)


static func _puffs(amount: int, size: float, color: Color, lasts: float) -> CPUParticles3D:
	var puffs := CPUParticles3D.new()
	puffs.amount = amount
	puffs.lifetime = lasts
	puffs.preprocess = lasts
	puffs.direction = Vector3.UP
	puffs.spread = 20.0
	puffs.gravity = Vector3(0.0, 0.25, 0.0)
	puffs.initial_velocity_min = 0.3
	puffs.initial_velocity_max = 0.7
	puffs.scale_amount_min = maxf(size, 0.5)
	puffs.scale_amount_max = maxf(size, 0.5) * 2.4
	puffs.color = color
	puffs.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.15, 0.4)
	puffs.mesh = ShiftFx.puff_mesh()
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puffs


static func _put(at: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, at)

class_name StairClimb
extends RideStage
## The way up to Floor 3, as RideScreen films it: through your own eyes, past
## everything the Kings have put on the stair. Three shots. Brick's lads
## swing the plate aside; up the flight between sandbags, wire and the ones
## sat waiting their turn; and over the last bags at the top, with the war
## going on through the doorway ahead.
##
## A straight stair going up along -Z, y 0 its foot. It isn't the real one,
## which turns.

const SHOTS: Array[float] = [0.0, 0.27, 0.68]
const HALF := 2.1
const RISE := 0.17
const TREAD := 0.31
const STEPS := 17
## Where the first flight starts, its landing, and the second.
const FOOT := -3.4
const FLIGHT := TREAD * STEPS
const CLIMB := RISE * STEPS
const LANDING := FOOT - FLIGHT
const LANDING_DEEP := 3.2
const TOP := LANDING - LANDING_DEEP - FLIGHT
const TOP_Y := CLIMB * 2.0
const GATE := TOP - 7.0
const EYE := 1.62
const TALL := 3.4
## Paces up the stair in a shot, for the bob.
const PACES := 13.0
const FLASH := Color(1.0, 0.78, 0.48)

var _plate: Node3D
var _hauler: CharacterModel
var _flashes: Array[OmniLight3D] = []
var _tracers: Array[MeshInstance3D] = []
var _next := 0.6
var _left := 3
var _bangs: AudioStreamPlayer
var _steps: AudioStreamPlayer
var _pace := 0.0
var _dust: CPUParticles3D


func _build() -> void:
	environment.background_color = Color(0.012, 0.01, 0.01)
	environment.ambient_light_color = Color(0.62, 0.42, 0.34)
	environment.ambient_light_energy = 0.32
	environment.fog_light_color = Color(0.17, 0.075, 0.045)
	environment.fog_density = 0.035
	camera.far = 90.0
	_shell()
	_defences()
	_garrison()
	_no_mans_land()
	_bangs = AudioStreamPlayer.new()
	_bangs.bus = &"SFX"
	_bangs.max_polyphony = 6
	add_child(_bangs)
	_steps = AudioStreamPlayer.new()
	_steps.bus = &"SFX"
	_steps.volume_db = -9.0
	add_child(_steps)


func _film(along: float, delta: float) -> void:
	var shot := 0
	for i in SHOTS.size():
		if along >= SHOTS[i]:
			shot = i
	var ends := SHOTS[shot + 1] if shot + 1 < SHOTS.size() else 1.0
	var part := clampf((along - SHOTS[shot]) / (ends - SHOTS[shot]), 0.0, 1.0)
	_cut_to(shot)
	# A breath and a heartbeat, and the odd one close enough to feel.
	var sway := Vector3(sin(time * 0.9) * 0.014, sin(time * 1.7) * 0.012, 0.0)
	match shot:
		0:
			var open := smoothstep(0.28, 0.72, part)
			_plate.rotation.y = -1.62 * open
			_hauler.position = Vector3(-1.72, 0.0, -1.72) + Vector3(-0.02, 0.0, 1.1) * open
			camera.fov = 64.0
			var step := smoothstep(0.66, 1.0, part)
			_walk(step * 2.6, delta)
			camera.position = Vector3(0.3 - 0.2 * step, EYE + _bob(), 2.6 - 0.5 * part - 2.4 * step) + sway
			camera.look_at(Vector3(-0.25 + 0.3 * open, 1.4 + 0.5 * step, -3.4) + sway * 2.0)
		1:
			camera.fov = 70.0
			var walked := smoothstep(0.0, 1.0, part) * 0.35 + part * 0.65
			_walk(walked * PACES, delta)
			var z := lerpf(FOOT + 1.3, LANDING - LANDING_DEEP + 0.4, walked)
			camera.position = Vector3(sin(walked * 5.0) * 0.28, _ground(z) + EYE + _bob(), z) + sway
			# Eyes on each of them going by, then on what's ahead.
			var glance := sin(walked * TAU * 1.12) * lerpf(1.1, 0.5, walked)
			camera.look_at(Vector3(glance, _ground(z - 3.4) + lerpf(1.15, 1.5, walked), z - 3.4) + sway * 2.0)
		2:
			camera.fov = 66.0
			var up := smoothstep(0.0, 0.62, part)
			_walk(up * PACES * 0.7, delta)
			var z := lerpf(LANDING - LANDING_DEEP - 0.5, TOP - 2.1, up)
			# Down behind the last of the bags, and then a look over them.
			var duck := smoothstep(0.42, 0.62, part) * (1.0 - smoothstep(0.78, 0.94, part))
			camera.position = Vector3(-0.35 * up, _ground(z) + EYE - 0.72 * duck - 0.12 * up + _bob(), z) + sway
			camera.look_at(Vector3(0.1, lerpf(_ground(z - 5.0) + 1.5, TOP_Y + 1.35, up) - 0.25 * duck, z - 6.0) + sway * 2.0)
	_shoot(delta, shot)


## How high the floor is under `z`, up the slope of the steps.
func _ground(z: float) -> float:
	if z > FOOT:
		return 0.0
	if z > LANDING:
		return CLIMB * (FOOT - z) / FLIGHT
	if z > LANDING - LANDING_DEEP:
		return CLIMB
	if z > TOP:
		return CLIMB + CLIMB * (LANDING - LANDING_DEEP - z) / FLIGHT
	return TOP_Y


func _bob() -> float:
	return -absf(sin(_pace * PI)) * 0.045 + 0.02


## A footfall for each pace gone.
func _walk(paces: float, _delta: float) -> void:
	if floori(paces) != floori(_pace) and paces > 0.1:
		_steps.stream = CombatSounds.hit(false)
		_steps.pitch_scale = randf_range(0.42, 0.5)
		_steps.play()
	_pace = paces


## Bursts of it from the top, louder and brighter the nearer you are.
func _shoot(delta: float, shot: int) -> void:
	for i in _flashes.size():
		_flashes[i].light_energy = move_toward(_flashes[i].light_energy, 0.0, delta * 90.0)
		var tracer := _tracers[i]
		if tracer.visible:
			tracer.position.z += delta * (70.0 if i % 2 == 0 else -70.0)
			tracer.visible = tracer.position.z < GATE + 1.0 and tracer.position.z > GATE - 22.0
	_next -= delta
	if _next > 0.0:
		return
	_left -= 1
	_next = randf_range(0.07, 0.2)
	if _left <= 0:
		_left = randi_range(3, 9)
		_next = randf_range(0.5, 1.5) / (1.0 + shot * 0.6)
	var i := randi() % _flashes.size()
	_flashes[i].light_energy = [4.0, 6.0, 9.0][shot]
	_flashes[i].position.x = randf_range(-1.6, 1.6)
	_tracers[i].position = Vector3(randf_range(-1.3, 1.3), TOP_Y + randf_range(1.0, 2.1), GATE - (20.0 if i % 2 == 0 else 0.0))
	_tracers[i].visible = shot > 0
	_bangs.stream = GunSounds.shot(["pistol", "smg", "smg", "shotgun"][randi() % 4])
	_bangs.volume_db = [-21.0, -15.0, -7.0][shot]
	_bangs.pitch_scale = randf_range(0.7, 1.0) if shot < 2 else randf_range(0.85, 1.1)
	_bangs.play()
	if _dust and randf() < 0.25:
		_dust.restart()


# --- The set ----------------------------------------------------------------------------

func _shell() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var slab := MegablockKit.concrete_floor()
	var black := FurnitureKit.black_iron()
	var pieces: Array = [[4.0, FOOT, 0.0], [LANDING, LANDING - LANDING_DEEP, CLIMB], [TOP, GATE - 0.4, TOP_Y]]
	for piece: Array in pieces:
		var deep: float = piece[0] - piece[1]
		var mid: float = (piece[0] + piece[1]) / 2.0
		batch.box_at(slab, Vector3(HALF * 2.0, 0.3, deep), Vector3(0.0, piece[2] - 0.15, mid), false)
		batch.box_at(concrete, Vector3(HALF * 2.0, 0.3, deep), Vector3(0.0, piece[2] + TALL + 0.15, mid), false)
		for s: float in [-1.0, 1.0]:
			batch.box_at(concrete, Vector3(0.3, TALL + 0.6, deep), Vector3(s * (HALF + 0.15), piece[2] + TALL / 2.0, mid), false)
			batch.box_at(FloorGrime.iron(Color(0.36, 0.16, 0.13)), Vector3(0.02, 0.9, deep), Vector3(s * (HALF - 0.01), piece[2] + 0.45, mid), false)
	for flight: Array in [[FOOT, 0.0], [LANDING - LANDING_DEEP, CLIMB]]:
		for k in STEPS:
			var top: float = flight[1] + RISE * (k + 1)
			var z: float = flight[0] - TREAD * (k + 0.5)
			batch.box_at(slab, Vector3(HALF * 2.0, 0.5, TREAD), Vector3(0.0, top - 0.25, z), false)
			batch.box_at(black, Vector3(HALF * 2.0, 0.03, 0.045), Vector3(0.0, top - 0.012, z + TREAD * 0.45), false)
			for s: float in [-1.0, 1.0]:
				batch.box_at(concrete, Vector3(0.3, TALL + 0.8, TREAD), Vector3(s * (HALF + 0.15), top + TALL / 2.0, z), false)
		# The roof over it goes up in one.
		var tilt := atan2(CLIMB, FLIGHT)
		batch.box(concrete, Vector3(HALF * 2.0, 0.3, Vector2(CLIMB, FLIGHT).length() + 0.3), Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(0.0, float(flight[1]) + CLIMB / 2.0 + TALL + 0.1, float(flight[0]) - FLIGHT / 2.0)), false)
	# Pipes along the roof of the first bit, and rails up the walls.
	for s: float in [-1.0, 1.0]:
		batch.rod(MegablockKit.rusted_metal(), 0.04, Vector3(s * (HALF - 0.1), 0.95, FOOT), Vector3(s * (HALF - 0.1), CLIMB + 0.95, LANDING))
		batch.rod(MegablockKit.rusted_metal(), 0.04, Vector3(s * (HALF - 0.1), CLIMB + 0.95, LANDING - LANDING_DEEP), Vector3(s * (HALF - 0.1), TOP_Y + 0.95, TOP))
	batch.rod(MegablockKit.rusted_metal(), 0.1, Vector3(1.6, 3.1, 4.0), Vector3(1.6, 3.1, FOOT))
	# The doorway at the top.
	for s: float in [-1.0, 1.0]:
		batch.box_at(concrete, Vector3(HALF - 1.2, TALL, 0.5), Vector3(s * (HALF + 1.2) / 2.0, TOP_Y + TALL / 2.0, GATE), false)
	batch.box_at(concrete, Vector3(2.4, TALL - 2.5, 0.5), Vector3(0.0, TOP_Y + (TALL + 2.5) / 2.0, GATE), false)
	batch.build(self, "Shell", false)
	for spot: Array in [[Vector3(0.0, 2.9, 0.4), Color(1.0, 0.5, 0.28), 2.2, 6.5], [Vector3(-1.2, CLIMB * 0.5 + 2.8, FOOT - 2.6), Color(1.0, 0.2, 0.12), 2.4, 6.0], [Vector3(1.0, CLIMB + 2.7, LANDING - 1.4), Color(1.0, 0.55, 0.3), 1.8, 6.0], [Vector3(0.8, TOP_Y + 1.7, TOP + 0.2), Color(1.0, 0.26, 0.13), 1.9, 5.5], [Vector3(-1.5, TOP_Y + 0.7, TOP - 3.4), Color(1.0, 0.46, 0.16), 2.0, 5.0]]:
		add_child(PracticalLight.make(_light(spot[0], spot[1], spot[2], spot[3]), PracticalLight.Kind.FLUORESCENT if (spot[0] as Vector3).x > 0.9 else PracticalLight.Kind.STEADY))
	for at: Array in [[Vector3(0.0, 3.2, 0.4), Color(1.0, 0.5, 0.28)], [Vector3(1.0, CLIMB + 3.2, LANDING - 1.4), Color(1.0, 0.55, 0.3)]]:
		GrimeKit.cage_lamp(self, at[0], at[1])


static func _light(pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = pos
	return light


func _defences() -> void:
	# Brick's end of it: half of it swings.
	FurnitureKit.plate_barricade(self, Vector3(1.6, 0.0, -2.2), 0.0, 1.4, 2.5, 611)
	_plate = Node3D.new()
	_plate.name = "Plate"
	_plate.position = Vector3(-1.95, 0.0, -2.2)
	add_child(_plate)
	var plate := FurnitureKit.plate_barricade(_plate, Vector3(1.45, 0.0, 0.0), 0.0, 2.9, 2.5, 612)
	plate.name = "Swings"
	MegablockKit.wall_decal(_plate, "kings_3_shut", Vector3(1.35, 1.35, 0.12), RoomGrid.painted_size("kings_3_shut", 1.7), 0.0)
	var batch := MeshBatch.new()
	BrutalistKit.sandbags(batch, Vector3(1.0, 0.0, 0.2), Vector3(2.0, 0.0, 0.2), 5, false)
	BrutalistKit.sandbags(batch, Vector3(-2.0, 0.0, 0.9), Vector3(-1.2, 0.0, 0.9), 4, false)
	# Bags by turns on either side of the first flight, so nobody runs up it.
	for k in 3:
		var step := 4 + k * 5
		var s := 1.0 if k % 2 == 0 else -1.0
		BrutalistKit.sandbags(batch, Vector3(s * 0.75, RISE * step, FOOT - TREAD * step), Vector3(s * 2.0, RISE * step, FOOT - TREAD * step), 4, false)
	# String and tins, at the height of a shin.
	for k in 2:
		var step := 7 + k * 5
		var y := RISE * step + 0.22
		var z := FOOT - TREAD * step
		batch.rod(FurnitureKit.black_iron(), 0.005, Vector3(-HALF, y, z), Vector3(HALF, y + 0.05, z))
		for n in 4:
			batch.cylinder(MegablockKit.flat(Color(0.6, 0.58, 0.52), 0.4, 0.8), 0.035, 0.1, Transform3D(Basis(Vector3.BACK, 0.2 * (n % 3 - 1)), Vector3(-1.5 + n * 0.95, y - 0.06, z)), true, false, 9)
	BrutalistKit.razor_wire(batch, Vector3(-2.0, CLIMB + 0.25, LANDING - 0.3), Vector3(-0.7, CLIMB + 0.25, LANDING - 0.5), 0.26)
	BrutalistKit.razor_wire(batch, Vector3(0.9, TOP_Y - 1.0, TOP + 1.8), Vector3(2.0, TOP_Y - 0.9, TOP + 1.7), 0.26)
	BrutalistKit.razor_wire(batch, Vector3(-2.0, CLIMB + TALL - 0.5, LANDING - 2.9), Vector3(2.0, CLIMB + TALL - 0.45, LANDING - 2.9), 0.28)
	# The last of the bags, up in the hall, with a gap to look through.
	BrutalistKit.sandbags(batch, Vector3(-2.0, TOP_Y, TOP - 3.0), Vector3(2.0, TOP_Y, TOP - 3.0), 5, false)
	BrutalistKit.sandbags(batch, Vector3(-2.0, TOP_Y, GATE + 0.7), Vector3(-0.9, TOP_Y, GATE + 0.7), 6, false)
	BrutalistKit.sandbags(batch, Vector3(1.0, TOP_Y, GATE + 0.7), Vector3(2.0, TOP_Y, GATE + 0.7), 5, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 613
	WarDamage.cases(batch, Rect2(-1.9, -1.9, 3.8, 5.6), 40, rng)
	batch.build(self, "Defences", false)
	var up := MeshBatch.new()
	WarDamage.cases(up, Rect2(-1.9, GATE + 0.6, 3.8, 6.0), 130, rng)
	WarDamage.rubble(up, Rect2(-1.9, GATE - 0.6, 3.8, 6.4), 60, rng)
	for k in 9:
		var s := 1.0 if k % 2 == 0 else -1.0
		WarDamage.on_wall(up, WarDamage.HOLES[k % 4], Vector3(s * (HALF - 0.03 - k * 0.001), 1.5 + rng.randf() * 0.8, GATE + 0.9 + k * 0.62), Vector3(-s, 0.0, 0.0), Vector2(1.1, 1.1) if k % 4 != 2 else Vector2(1.9, 0.6))
	up.build(self, "Up", false).position.y = TOP_Y
	# A gun tied to a stool, looking down the stair.
	GrimeKit.model(self, "metal_stool_01", Vector3(1.3, CLIMB, LANDING - 2.1), 0.0)
	var trap := Weapons.make_model("slam_gun")
	trap.transform = Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, 0.32), Vector3(1.3, CLIMB + 0.66, LANDING - 2.3))
	add_child(trap)
	for mark: Array in [
		["war_hold", Vector3(-HALF + 0.03, 1.9, 0.4), 2.2, 90.0], ["kings_crown", Vector3(HALF - 0.03, 1.9, -0.9), 1.6, -90.0], ["war_nine", Vector3(-HALF + 0.03, CLIMB + 1.7, LANDING - 1.8), 2.0, 90.0],
		["war_duck", Vector3(0.0, TOP_Y + 2.95, GATE + 0.27), 1.7, 0.0], ["war_blood_hand", Vector3(HALF - 0.03, CLIMB + 1.2, LANDING - 0.9), 0.36, -90.0], ["war_blood_spray", Vector3(-HALF + 0.035, TOP_Y + 1.2, TOP - 1.4), 1.6, 90.0],
	]:
		MegablockKit.wall_decal(self, mark[0], mark[1], RoomGrid.painted_size(mark[0], mark[2]), mark[3])
	MegablockKit.crate(self, Vector3(-1.5, TOP_Y, TOP - 1.0), 12.0, "military")
	_dust = CPUParticles3D.new()
	_dust.one_shot = true
	_dust.amount = 40
	_dust.lifetime = 1.6
	_dust.explosiveness = 0.8
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(1.8, 0.05, 2.5)
	_dust.gravity = Vector3(0.0, -2.6, 0.0)
	_dust.scale_amount_min = 0.4
	_dust.scale_amount_max = 1.3
	var grit := BoxMesh.new()
	grit.size = Vector3.ONE * 0.022
	grit.material = MegablockKit.flat(Color(0.5, 0.46, 0.4), 1.0)
	_dust.mesh = grit
	_dust.position = Vector3(0.0, TOP_Y + 3.2, TOP - 2.4)
	add_child(_dust)


## The Kings on it, from the man on the plate to the ones at the last bags.
func _garrison() -> void:
	_hauler = _king(Vector3(-1.72, 0.0, -1.72), 160.0, 0, "", false)
	_king(Vector3(1.55, 0.0, -0.75), 200.0, 1, "", false)
	_king(Vector3(1.6, RISE * 6, FOOT - TREAD * 5.5), 40.0, 3, "slam_gun", true)
	_king(Vector3(-1.6, RISE * 11, FOOT - TREAD * 10.5), -30.0, 4, "", true)
	_king(Vector3(-1.45, CLIMB, LANDING - 2.0), -60.0, 5, "pipe_pistol", true)
	_king(Vector3(1.55, CLIMB, LANDING - 0.7), 70.0, 6, "", false)
	_king(Vector3(1.35, TOP_Y, TOP - 2.45), 176.0, 7, "rattler", true)
	_king(Vector3(-1.5, TOP_Y, GATE + 1.35), 168.0, 2, "slam_gun", true)
	_king(Vector3(1.6, TOP_Y, GATE + 1.35), 190.0, 8, "pipe_pistol", true)


## `turn` 0 has him facing down the stair, at you.
func _king(pos: Vector3, turn: float, k: int, gun: String, down: bool) -> CharacterModel:
	var model := CharacterModel.new()
	model.model_path = Npc.MODEL_PATH
	model.extra_clips_path = Npc.CLIPS_PATH
	model.position = pos
	add_child(model)
	var body := {"height": 1.05, "build": 1.2, "face": NpcCast.face_for({"seed": 7200 + k * 9, "race": BoyzLook.RACES[k % 3], "age": 0.3 + 0.06 * (k % 4)})}
	NpcLook.apply(model, KingsLook.guard(k, body) if gun == "" else KingsLook.gym(k, body))
	model.use_clip("idle", "Idle_Tough" if k % 2 == 0 else "Idle_Arms_Crossed")
	model.scatter_phase()
	model.rotation_degrees.y = turn
	if down:
		model.play_action("crouch")
	var skeleton := model.get_skeleton()
	if gun == "" or skeleton == null:
		return model
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_r"
	skeleton.add_child(hand)
	var held := Weapons.make_model(gun)
	held.transform = Weapons.grip_in_hand(skeleton, "r", 0.0)
	hand.add_child(held)
	var arms := GunArms.new()
	if arms.setup(skeleton):
		skeleton.add_child(arms)
		skeleton.move_child(arms, 0)
		arms.take(Guns.DEFS[gun])
		arms.hold = 1.0
		arms.aim = Vector3.FORWARD
		arms.raise = 1.0 if pos.z < TOP - 3.5 else 0.0
	else:
		arms.free()
	for side: String in ["r", "l"] if float(Guns.DEFS[gun]["stock"]) > 0.0 else ["r"]:
		var fingers := GripModifier.new()
		skeleton.add_child(fingers)
		fingers.setup(skeleton, side)
	return model


## What's through the doorway: the shaft, and the far side of it shooting back.
func _no_mans_land() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	batch.box_at(MegablockKit.concrete_floor(), Vector3(16.0, 0.3, 4.0), Vector3(0.0, TOP_Y - 0.15, GATE - 2.2), false)
	batch.box_at(concrete, Vector3(16.0, 0.3, 4.0), Vector3(0.0, TOP_Y + 3.4, GATE - 2.2), false)
	batch.rod(MegablockKit.rusted_metal(), 0.05, Vector3(-8.0, TOP_Y + 1.05, GATE - 4.0), Vector3(8.0, TOP_Y + 1.05, GATE - 4.0))
	for k in 17:
		batch.rod(MegablockKit.rusted_metal(), 0.018, Vector3(-8.0 + k, TOP_Y, GATE - 4.0), Vector3(-8.0 + k, TOP_Y + 1.05, GATE - 4.0))
	BrutalistKit.sandbags(batch, Vector3(0.6, TOP_Y, GATE - 3.6), Vector3(3.4, TOP_Y, GATE - 3.6), 5, false)
	var far := GATE - 24.0
	for floor_at in 3:
		var y := TOP_Y + (floor_at - 1) * 4.0
		batch.box_at(concrete, Vector3(34.0, 0.6, 3.0), Vector3(0.0, y - 0.3, far + 1.5), false)
		batch.box_at(concrete, Vector3(34.0, 3.4, 0.3), Vector3(0.0, y + 1.7, far), false)
		for k in 6:
			var lit := (k * 7 + floor_at * 3) % 5
			batch.box_at(MegablockKit.glow([Color(0.25, 0.75, 0.55), Color(1.0, 0.42, 0.13), Color(1.0, 0.42, 0.13), Color(0.03, 0.03, 0.03), Color(0.2, 0.18, 0.16)][lit], 1.2), Vector3(1.6, 2.2, 0.05), Vector3(-12.5 + k * 5.0, y + 1.2, far + 0.18), false)
	batch.build(self, "Across", false)
	WarDamage.fire(self, Vector3(-3.4, TOP_Y, far + 1.4), 0.7)
	MegablockKit.wall_decal(self, "boyz_tag", Vector3(2.6, TOP_Y + 1.8, far + 0.2), RoomGrid.painted_size("boyz_tag", 4.4), 0.0)
	var streak := BoxMesh.new()
	streak.size = Vector3(0.025, 0.025, 2.4)
	streak.material = MegablockKit.glow(Color(1.0, 0.8, 0.45), 4.0)
	for i in 4:
		var flash := _light(Vector3(0.0, TOP_Y + 1.6, GATE - (1.2 if i < 2 else 3.0)), FLASH, 0.0, 13.0)
		add_child(flash)
		_flashes.append(flash)
		var tracer := MeshInstance3D.new()
		tracer.mesh = streak
		tracer.visible = false
		tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(tracer)
		_tracers.append(tracer)

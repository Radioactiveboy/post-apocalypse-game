class_name MoraDoc
extends Node3D
## The Mora-Doc: Morami's quick-fix doctor. A porcelain-faced machine hung
## from a rail in the ceiling over a black reclining chair, one jade eye and
## four arms, each with something different and unwelcome on the end. It
## watches whoever comes near. Use the chair and it leans in over you
## (MoraDocSession): scan, stitch, dose, bill.
##
## The node sits on the floor under the middle of the chair: the patient's
## head is toward +Z, their feet toward -Z, and it hangs over their knees.

const GROUP := "mora_doc"
## Paid for at the counter; the chair honours it (DialogueLibrary "pharmacist").
const PREPAID_FLAG := "moradoc_paid"
const CEILING := 4.0
## Where the lying patient's eyes are, and what they look at.
const EYES := Vector3(0.0, 1.3, 0.98)
const LOOK := Vector3(0.0, 2.0, -0.5)
const UPPER := 0.56
const LOWER := 0.62
const REST_BODY := Vector3(0.0, 2.78, -0.75)
const LEAN_BODY := Vector3(0.0, 2.42, -0.72)
## Shoulders on the body: upper pair, lower pair.
const SHOULDERS: Array[Vector3] = [Vector3(-0.3, 0.1, 0.0), Vector3(0.3, 0.1, 0.0), Vector3(-0.24, -0.14, 0.05), Vector3(0.24, -0.14, 0.05)]
## Arms folded away, in the body's frame.
const FOLDED: Array[Vector3] = [Vector3(-0.42, -0.42, 0.3), Vector3(0.42, -0.42, 0.3), Vector3(-0.2, -0.56, 0.34), Vector3(0.2, -0.56, 0.34)]
## Arms poised over the patient, in the chair's frame.
const POISED: Array[Vector3] = [Vector3(-0.62, 1.72, 0.3), Vector3(0.62, 1.72, 0.3), Vector3(-0.36, 1.42, 0.12), Vector3(0.36, 1.42, 0.12)]

## 0 idle, 1 leaning over the chair with its arms out (MoraDocSession).
var lean := 0.0
## 0 still, 1 hard at work.
var working := 0.0

var _body: Node3D
var _head: Node3D
var _column: MeshInstance3D
var _arms: Array = []
var _saw: Node3D
var _scan_sheet: MeshInstance3D
var _lamp: OmniLight3D
var _spark: OmniLight3D
var _servo: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _time := 0.0
var _yaw := 0.0
var _player: Node3D
## Each arm's smoothed target, in the chair's frame.
var _targets: Array[Vector3] = []


static func find(tree: SceneTree) -> MoraDoc:
	return tree.get_first_node_in_group(GROUP) as MoraDoc if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	_build_chair()
	_build_machine()
	var seat := MoraDocSeat.new()
	seat.name = "Seat"
	seat.doc = self
	seat.position = Vector3(0.0, 0.0, 0.0)
	add_child(seat)


## Says something in its own bright little voice.
func chirp(syllables := 4) -> void:
	DialogueVoice.babble(_voice, {"pitch": 235.0, "vowels": "ie", "rasp": 0.0, "rate": 1.35}, syllables)


func servo() -> void:
	_servo.pitch_scale = randf_range(0.85, 1.2)
	_servo.play()


## Runs the scanning sheet along the patient: 0 head, 1 feet; below 0 is off.
func scan(along: float) -> void:
	_scan_sheet.visible = along >= 0.0
	if along >= 0.0:
		_scan_sheet.position.z = lerpf(1.2, -1.2, along)


func _process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	var near := _player != null and _player.is_visible_in_tree() and to_local(_player.global_position).length() < 9.0
	if lean <= 0.0 and not near:
		return  # Nobody to look at; hold the pose.
	_body.position = REST_BODY.lerp(LEAN_BODY, smoothstep(0.0, 1.0, lean)) + Vector3(sin(_time * 0.6) * 0.02, sin(_time * 0.9) * 0.015, 0.0)
	var wanted_yaw := 0.0
	if lean <= 0.0 and near:
		var to := to_local(_player.global_position) - _body.position
		wanted_yaw = atan2(to.x, to.z)
	_yaw = lerp_angle(_yaw, wanted_yaw, 1.0 - exp(-delta * 1.8))
	_body.rotation.y = _yaw
	_column.scale.y = CEILING - _body.position.y - 0.1
	_column.position = Vector3(_body.position.x, (CEILING + _body.position.y + 0.1) / 2.0, _body.position.z)
	_aim_head(delta, near)
	_move_arms(delta)
	_saw.rotate_object_local(Vector3.BACK, delta * (3.0 + working * 40.0))
	_spark.light_energy = randf_range(0.0, 2.6) * working if randf() < 0.5 else 0.0


func _aim_head(delta: float, near: bool) -> void:
	var at := to_global(EYES)
	if lean <= 0.0 and near:
		at = _player.global_position + Vector3.UP * 1.6
	var to := _body.global_basis.inverse() * (at - _head.global_position)
	if to.length_squared() < 0.01:
		return
	# It faces along +Z, and cocks its head as it thinks.
	var wanted := Basis.looking_at(-to.normalized()) * Basis(Vector3.BACK, sin(_time * 0.7) * 0.16)
	_head.basis = _head.basis.orthonormalized().slerp(wanted.orthonormalized(), 1.0 - exp(-delta * 4.0))


func _move_arms(delta: float) -> void:
	for i in 4:
		var folded := _body.transform * (FOLDED[i] + Vector3(0.0, sin(_time * 0.8 + i * 1.7) * 0.025, 0.0))
		var poised := POISED[i]
		if working > 0.0:
			# Darting about over the patient, each arm to its own beat.
			var beat := floorf(_time * (1.3 + i * 0.27) + i * 0.4)
			var jab := Vector3(_noise(beat, i), _noise(beat, i + 7), _noise(beat, i + 13))
			poised += jab * Vector3(0.2, 0.14, 0.26) * working
		var target := folded.lerp(poised, smoothstep(0.0, 1.0, lean))
		_targets[i] = _targets[i].lerp(target, 1.0 - exp(-delta * lerpf(4.0, 11.0, working)))
		_pose_arm(i, _body.transform.affine_inverse() * _targets[i])


static func _noise(beat: float, seed_value: int) -> float:
	return fposmod(sin(beat * 12.9898 + seed_value * 78.233) * 43758.5453, 1.0) * 2.0 - 1.0


## Two-bone reach from shoulder `i` to `target` (body space), elbow out and up.
func _pose_arm(i: int, target: Vector3) -> void:
	var from := SHOULDERS[i]
	var reach := target - from
	var length := clampf(reach.length(), 0.2, UPPER + LOWER - 0.01)
	var along := reach.normalized()
	target = from + along * length
	var out := Vector3(signf(from.x), 0.55, -0.35)
	out = (out - along * out.dot(along)).normalized()
	var a := (UPPER * UPPER - LOWER * LOWER + length * length) / (2.0 * length)
	var elbow := from + along * a + out * sqrt(maxf(UPPER * UPPER - a * a, 0.0))
	var arm: Array = _arms[i]
	(arm[0] as Node3D).transform = Transform3D(_aim(elbow - from), from)
	(arm[1] as Node3D).transform = Transform3D(_aim(target - elbow), elbow)


static func _aim(direction: Vector3) -> Basis:
	var up := Vector3.UP if absf(direction.normalized().y) < 0.98 else Vector3.BACK
	return Basis.looking_at(direction, up)


# --- The machine --------------------------------------------------------------------

func _build_machine() -> void:
	# The ceiling mount, and a telescoping column (scaled to reach).
	var mount := MeshBatch.new()
	mount.bevel_box(MoramiKit.lacquer(), Vector3(0.5, 0.08, 2.6), _at(0.0, CEILING - 0.04, -0.2), 0.02, false)
	mount.box(MoramiKit.jade(1.6), Vector3(0.02, 0.01, 2.5), _at(-0.2, CEILING - 0.085, -0.2), false)
	mount.box(MoramiKit.jade(1.6), Vector3(0.02, 0.01, 2.5), _at(0.2, CEILING - 0.085, -0.2), false)
	mount.cylinder(MoramiKit.porcelain(), 0.2, 0.14, _at(REST_BODY.x, CEILING - 0.14, REST_BODY.z), true, false, 24)
	mount.build(self, "Rail", false)
	var column := MeshBatch.new()
	column.cylinder(MoramiKit.chrome(), 0.05, 1.0, _at(0.0, 0.0, 0.0), false, false, 16)
	_column = column.build(self, "Column", false)

	_body = Node3D.new()
	_body.name = "Body"
	_body.position = REST_BODY
	add_child(_body)
	var trunk := MeshBatch.new()
	trunk.cylinder(MoramiKit.lacquer(), 0.1, 0.2, _at(0.0, 0.16, 0.0), true, false, 20)
	trunk.cylinder(MoramiKit.gold(), 0.105, 0.015, _at(0.0, 0.2, 0.0), true, false, 20)
	trunk.box(MoramiKit.lacquer(), Vector3(0.6, 0.09, 0.1), _at(0.0, 0.1, 0.0), false)
	trunk.box(MoramiKit.lacquer(), Vector3(0.48, 0.07, 0.1), _at(0.0, -0.14, 0.05), false)
	for shoulder in SHOULDERS:
		trunk.cylinder(MoramiKit.chrome(), 0.055, 0.11, Transform3D(Basis(Vector3.BACK, PI / 2.0), shoulder), true, false, 16)
	MoramiKit.crest(trunk, _at(0.0, 0.02, 0.178), 0.05, MoramiKit.gold(), MoramiKit.gold(), MoramiKit.jade(2.0))
	trunk.build(_body, "Trunk", false)
	_ball(_body, MoramiKit.porcelain(), Vector3(0.0, 0.0, 0.0), Vector3(0.21, 0.24, 0.17))

	# Its face: a smooth white mask, one big jade eye off the centre line,
	# and a row of small ones where a mouth would be.
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, -0.3, 0.2)
	_body.add_child(_head)
	_ball(_head, MoramiKit.lacquer(), Vector3(0.0, 0.02, -0.04), Vector3(0.125, 0.165, 0.12))
	_ball(_head, MoramiKit.porcelain(), Vector3(0.0, 0.0, 0.01), Vector3(0.13, 0.175, 0.105))
	var face := MeshBatch.new()
	var forward := Basis(Vector3.RIGHT, PI / 2.0)
	face.cylinder(MoramiKit.lacquer(), 0.058, 0.03, Transform3D(forward, Vector3(0.0, 0.035, 0.105)), true, false, 28)
	face.cylinder(MoramiKit.gold(), 0.062, 0.014, Transform3D(forward, Vector3(0.0, 0.035, 0.104)), true, false, 28)
	face.cylinder(MoramiKit.jade(3.4), 0.034, 0.012, Transform3D(forward, Vector3(0.0, 0.035, 0.118)), true, false, 24)
	face.cylinder(MoramiKit.lacquer(), 0.013, 0.012, Transform3D(forward, Vector3(0.0, 0.035, 0.121)), true, false, 16)
	for k in 5:
		face.box(MoramiKit.jade(1.8), Vector3(0.01, 0.004, 0.012), _at(-0.032 + k * 0.016, -0.088, 0.098), false)
	# A fine gold seam down the mask.
	face.box(MoramiKit.gold(), Vector3(0.002, 0.05, 0.01), _at(0.0, 0.128, 0.085), false)
	face.build(_head, "Face", false)
	var neck := MeshBatch.new()
	neck.rod(MoramiKit.lacquer(), 0.04, Vector3(0.0, -0.12, 0.08), Vector3(0.0, -0.27, 0.15))
	for side: float in [-1.0, 1.0]:
		neck.rod(MoramiKit.jade(1.0), 0.007, Vector3(side * 0.05, -0.1, 0.1), Vector3(side * 0.04, -0.25, 0.17))
	neck.build(_body, "Neck", false)

	for i in 4:
		_targets.append(_body.transform * FOLDED[i])
		_arms.append(_build_arm(i))
	_spark = OmniLight3D.new()
	_spark.light_color = Color(0.6, 1.0, 0.9)
	_spark.light_energy = 0.0
	_spark.omni_range = 2.0
	_spark.position = Vector3(0.0, 1.45, 0.3)
	add_child(_spark)
	# The lamp over the patient.
	_lamp = OmniLight3D.new()
	_lamp.name = "ChairLamp"
	_lamp.light_color = MoramiKit.DAYLIGHT
	_lamp.light_energy = 1.5
	_lamp.omni_range = 4.5
	_lamp.position = Vector3(0.0, 3.1, 0.7)
	add_child(_lamp)
	var sheet := MeshBatch.new()
	var ray := MegablockKit.holo_material(MoramiKit.JADE, 0.8).duplicate() as ShaderMaterial
	ray.set_shader_parameter("flat_fill", 1.0)
	sheet.quad(ray, Vector2(1.3, 1.7), _at(0.0, 1.55, 0.0), Color.WHITE, true)
	sheet.box(ray, Vector3(1.3, 0.012, 0.012), _at(0.0, 0.95, 0.0), false)
	_scan_sheet = sheet.build(self, "ScanSheet", false)
	_scan_sheet.visible = false
	_servo = WorldSounds.emitter(self, -14.0, 2.4, 10.0)
	_servo.stream = WorldSounds.one("moradoc_servo")
	_voice = AudioStreamPlayer3D.new()
	_voice.bus = &"Voices"
	_voice.volume_db = -8.0
	_voice.max_distance = 14.0
	_voice.position.y = 2.4
	add_child(_voice)
	for i in 4:
		_pose_arm(i, FOLDED[i])


## [upper, forearm] nodes, each reaching along its own -Z, the tool on the end.
func _build_arm(i: int) -> Array:
	var upper := Node3D.new()
	upper.name = "Upper%d" % i
	_body.add_child(upper)
	var a := MeshBatch.new()
	var lie := Basis(Vector3.RIGHT, PI / 2.0)
	a.cylinder(MoramiKit.porcelain(), 0.034, UPPER - 0.12, Transform3D(lie, Vector3(0.0, 0.0, -UPPER / 2.0)), true, false, 16)
	a.rod(MoramiKit.chrome(), 0.012, Vector3(0.0, 0.045, -0.06), Vector3(0.0, 0.045, -UPPER + 0.06))
	a.cylinder(MoramiKit.lacquer(), 0.044, 0.1, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.0, 0.0, -UPPER)), true, false, 16)
	a.cylinder(MoramiKit.gold(), 0.03, 0.106, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.0, 0.0, -UPPER)), true, false, 16)
	a.build(upper, "Mesh", false)
	var lower := Node3D.new()
	lower.name = "Lower%d" % i
	_body.add_child(lower)
	var b := MeshBatch.new()
	b.cylinder(MoramiKit.porcelain(), 0.026, LOWER - 0.24, Transform3D(lie, Vector3(0.0, 0.0, -LOWER / 2.0 + 0.06)), true, false, 16)
	b.cylinder(MoramiKit.lacquer(), 0.03, 0.05, Transform3D(lie, Vector3(0.0, 0.0, -LOWER + 0.17)), true, false, 16)
	b.cylinder(MoramiKit.jade(1.8), 0.0305, 0.008, Transform3D(lie, Vector3(0.0, 0.0, -LOWER + 0.17)), false, false, 16)
	var tip := -LOWER + 0.14
	match i:
		0:  # A dose, and the needle it comes down.
			b.cylinder(MoramiKit.jade(2.2), 0.017, 0.09, Transform3D(lie, Vector3(0.0, 0.0, tip - 0.045)), true, false, 12)
			b.cylinder(MoramiKit.chrome(), 0.021, 0.012, Transform3D(lie, Vector3(0.0, 0.0, tip - 0.09)), true, false, 12)
			b.cylinder(MoramiKit.chrome(), 0.003, 0.09, Transform3D(lie, Vector3(0.0, 0.0, tip - 0.14)), true, false, 6)
		1:  # The saw (its disc is a node of its own, so it can spin).
			b.box(MoramiKit.lacquer(), Vector3(0.02, 0.05, 0.1), _at(0.03, 0.0, tip - 0.03), false)
		2:  # Three fine fingers.
			for k in 3:
				var turn := Basis(Vector3.BACK, TAU * k / 3.0)
				b.rod(MoramiKit.chrome(), 0.006, turn * Vector3(0.0, 0.016, 0.0) + Vector3(0.0, 0.0, tip), turn * Vector3(0.0, 0.034, 0.0) + Vector3(0.0, 0.0, tip - 0.06))
				b.rod(MoramiKit.chrome(), 0.005, turn * Vector3(0.0, 0.034, 0.0) + Vector3(0.0, 0.0, tip - 0.06), turn * Vector3(0.0, 0.008, 0.0) + Vector3(0.0, 0.0, tip - 0.12))
		_:  # A cautery with a hot tip.
			b.cylinder(MoramiKit.chrome(), 0.014, 0.08, Transform3D(lie, Vector3(0.0, 0.0, tip - 0.04)), true, false, 12)
			b.cylinder(MegablockKit.glow(Color(1.0, 0.5, 0.2), 4.0), 0.005, 0.05, Transform3D(lie, Vector3(0.0, 0.0, tip - 0.1)), true, false, 8)
	b.build(lower, "Mesh", false)
	if i == 1:
		_saw = Node3D.new()
		_saw.name = "Saw"
		_saw.position = Vector3(0.045, 0.0, tip - 0.07)
		_saw.rotation.y = PI / 2.0
		lower.add_child(_saw)
		var disc := MeshBatch.new()
		disc.cylinder(MoramiKit.chrome(), 0.045, 0.004, Transform3D(lie, Vector3.ZERO), true, false, 24)
		for k in 12:
			var turn := Basis(Vector3.BACK, TAU * k / 12.0)
			disc.box(MoramiKit.chrome(), Vector3(0.012, 0.012, 0.003), Transform3D(turn * Basis(Vector3.BACK, 0.6), turn * Vector3(0.0, 0.046, 0.0)), false)
		disc.build(_saw, "Disc", false)
	return [upper, lower]


static func _ball(parent: Node3D, material: Material, pos: Vector3, radii: Vector3) -> void:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 32
	sphere.rings = 16
	sphere.material = material
	var node := MeshInstance3D.new()
	node.mesh = sphere
	node.position = pos
	node.scale = radii
	parent.add_child(node)


# --- The chair -----------------------------------------------------------------------

func _build_chair() -> void:
	var batch := MeshBatch.new()
	var pad := MoramiKit.cushion()
	var shell := MoramiKit.porcelain()
	# A round foot, a post, a jade ring.
	batch.cylinder(MoramiKit.lacquer(), 0.52, 0.05, _at(0.0, 0.025, 0.0), true, false, 36)
	batch.cylinder(MoramiKit.jade(1.6), 0.535, 0.012, _at(0.0, 0.03, 0.0), false, false, 36)
	batch.cylinder(MoramiKit.chrome(), 0.12, 0.46, _at(0.0, 0.26, 0.0), false, false, 24)
	# Seat, reclined back, headrest, and the leg rest sloping away; each a
	# black pad in a white shell.
	for part: Array in [
		[Vector3(0.0, 0.58, 0.0), Vector3(0.62, 0.1, 0.62), 0.0],
		[Vector3(0.0, 0.76, 0.62), Vector3(0.6, 0.1, 0.8), -0.42],
		[Vector3(0.0, 1.0, 1.13), Vector3(0.36, 0.1, 0.28), -0.42],
		[Vector3(0.0, 0.5, -0.66), Vector3(0.54, 0.1, 0.78), -0.17],
	]:
		var size: Vector3 = part[1]
		var at := Transform3D(Basis(Vector3.RIGHT, part[2]), part[0])
		batch.bevel_box(shell, size + Vector3(0.08, -0.02, 0.04), at * _at(0.0, -0.06, 0.0), 0.03, false)
		# Channelled upholstery.
		var ribs := maxi(int(size.z / 0.13), 2)
		for k in ribs:
			batch.bevel_box(pad, Vector3(size.x, size.y, size.z / ribs - 0.008), at * _at(0.0, 0.03, -size.z / 2.0 + size.z * (k + 0.5) / ribs), 0.03, false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(shell, Vector3(0.1, 0.06, 0.62), _at(side * 0.42, 0.84, 0.18), 0.02, false)
		batch.bevel_box(pad, Vector3(0.09, 0.03, 0.56), _at(side * 0.42, 0.88, 0.18), 0.012, false)
		batch.rod(MoramiKit.chrome(), 0.018, Vector3(side * 0.42, 0.82, 0.1), Vector3(side * 0.3, 0.54, 0.0))
		# Wrist cuffs, open. For your comfort.
		batch.box(MoramiKit.gold(), Vector3(0.11, 0.012, 0.045), _at(side * 0.42, 0.9, 0.0), false)
		batch.box(MoramiKit.gold(), Vector3(0.012, 0.07, 0.045), _at(side * 0.478, 0.93, 0.0), false)
	batch.add_solid(Vector3(0.8, 0.95, 2.1), _at(0.0, 0.475, 0.1))
	batch.build(self, "Chair")


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

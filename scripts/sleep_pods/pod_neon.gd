class_name PodNeon
extends Node3D
## The neon over Crake's Sleep Pods: somebody in a drawer, fast asleep, with
## three Zs coming off them that light one after another. Faces +Z, centred on
## its origin, which goes on the wall.

const SIZE := Vector2(4.3, 1.75)
## How far off the wall the tubes are.
const OUT := 0.2
const TUBE := 0.021
const BLUE := Color(0.03, 0.22, 1.0)
const PINK := Color(1.0, 0.05, 0.14)
const GOLD := Color(1.0, 0.38, 0.04)
const LIT := 1.1
const UNLIT := 0.03
## Seconds for all three Zs to come and go.
const SNORE := 3.6
## Beyond this from the camera they stay as they are (m).
const SEEN := 60.0

var _letters: Array[StandardMaterial3D] = []
var _time := 0.0


func _ready() -> void:
	var frame := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	for y: float in [-0.62, 0.1]:
		frame.box(iron, Vector3(SIZE.x, 0.05, 0.04), PodKit.at(0.0, y, OUT - 0.07), false)
	for x: float in [-1.95, -0.65, 0.65, 1.95]:
		frame.box(iron, Vector3(0.05, 1.0, 0.04), PodKit.at(x, -0.26, OUT - 0.07), false)
		frame.rod(iron, 0.018, Vector3(x, 0.1, 0.0), Vector3(x, 0.1, OUT - 0.07))
		frame.rod(iron, 0.018, Vector3(x, -0.62, 0.0), Vector3(x, -0.62, OUT - 0.07))
	# What the Zs are fixed to.
	frame.rod(iron, 0.014, Vector3(-1.95, 0.2, OUT - 0.07), Vector3(-0.45, 0.98, OUT - 0.07))
	frame.rod(iron, 0.014, Vector3(-0.65, 0.1, OUT - 0.07), Vector3(-0.65, 0.88, OUT - 0.07))
	var blue := PodKit.bulb(BLUE, LIT)
	var pink := PodKit.bulb(PINK, LIT)
	# The drawer: its tray, its front swung down the far end, and the handle.
	_tube(frame, blue, [Vector2(-2.0, -0.12), Vector2(-2.0, -0.62), Vector2(1.72, -0.62), Vector2(1.72, -0.12)])
	_tube(frame, blue, [Vector2(1.84, 0.12), Vector2(1.84, -0.74), Vector2(2.0, -0.74), Vector2(2.0, 0.12), Vector2(1.84, 0.12)])
	_tube(frame, blue, [Vector2(2.0, -0.2), Vector2(2.12, -0.2), Vector2(2.12, -0.42), Vector2(2.0, -0.42)])
	_tube(frame, blue, [Vector2(-1.9, -0.36), Vector2(-1.2, -0.36), Vector2(-1.12, -0.44), Vector2(1.6, -0.44)])
	# A head on the pillow, and the rest of them under a blanket.
	var head: Array[Vector2] = []
	for i in 19:
		head.append(Vector2(-1.52, -0.13) + Vector2.from_angle(TAU * i / 18.0) * 0.2)
	_tube(frame, pink, head)
	var blanket: Array[Vector2] = [Vector2(-1.2, -0.34)]
	for i in 21:
		var t := i / 20.0
		blanket.append(Vector2(lerpf(-1.16, 1.5, t), -0.02 + 0.1 * sin(t * TAU * 1.25 + 0.4) + 0.12 * smoothstep(0.86, 0.97, t)))
	blanket.append(Vector2(1.56, -0.34))
	_tube(frame, pink, blanket)
	frame.build(self, "Tubes", false)
	for i in 3:
		var gold := PodKit.bulb(GOLD, LIT)
		_letters.append(gold)
		var letter := MeshBatch.new()
		var s := 0.13 + i * 0.05
		var c := Vector2(-1.42 + i * 0.42, 0.36 + i * 0.2)
		_tube(letter, gold, [c + Vector2(-s, s), c + Vector2(s, s), c + Vector2(-s, -s), c + Vector2(s, -s)])
		letter.build(self, "Z%d" % (i + 1), false)


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > SEEN * SEEN:
		return
	_time = fmod(_time + delta, SNORE)
	for i in _letters.size():
		var on := _time > i * 0.7 and _time < SNORE - 0.7
		_letters[i].emission_energy_multiplier = LIT if on else UNLIT


static func _tube(batch: MeshBatch, light: Material, points: Array[Vector2]) -> void:
	for i in points.size() - 1:
		batch.rod(light, TUBE, Vector3(points[i].x, points[i].y, OUT), Vector3(points[i + 1].x, points[i + 1].y, OUT), true)

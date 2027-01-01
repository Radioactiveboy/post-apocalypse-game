class_name LiftShaft
extends Node3D
## What goes past the lift car's window between floors: a length of the shaft,
## built once and run round and round, with its lamps, pipes, landings nobody
## stops at and windows people live behind. It stands by itself a long way from
## the block (PassengerLift puts the car in it with everyone aboard while the
## floors are changed over), and is only there while somebody's riding.
##
## The car's origin is its origin.

const STEP := 4.0
const MODULES := 6
const HALF := Vector2(1.72, 1.62)
## The far wall of it, past the glass.
const BACK := 2.9

var _modules: Array[Node3D] = []
var _lamp: OmniLight3D
var _weight: Node3D
## Where the counterweight is, past the window.
var _weight_at := 40.0


func _ready() -> void:
	visible = false
	for k in MODULES:
		_modules.append(_module(k))
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.72, 0.42)
	_lamp.light_energy = 4.5
	_lamp.omni_range = 5.0
	add_child(_lamp)
	_weight = Node3D.new()
	_weight.name = "Counterweight"
	add_child(_weight)
	var batch := MeshBatch.new()
	for k in 7:
		batch.bevel_box(LiftKit.vermilion() if k % 2 == 0 else LiftKit.dark(), Vector3(1.3, 0.34, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.36 * k, 0.0)), 0.03, false)
	for s: float in [-1.0, 1.0]:
		batch.rod(LiftKit.brass(), 0.02, Vector3(s * 0.4, 2.4, 0.0), Vector3(s * 0.4, 14.0, 0.0))
	batch.build(_weight, "Iron", false)
	show_at(0.0, 0.0)


## Starts a ride going `way` (1 up, -1 down): the counterweight's on its way
## to meet you.
func begin(way: int) -> void:
	_weight_at = 13.0 * way
	visible = true


## Puts everything where it is after `gone` metres; `step` of them just now.
func show_at(gone: float, step: float) -> void:
	var around := STEP * MODULES
	for k in MODULES:
		_modules[k].position.y = fposmod(k * STEP - gone + around / 2.0, around) - around / 2.0
	_lamp.position = Vector3(-1.1, fposmod(1.7 - gone + STEP / 2.0, STEP) - STEP / 2.0 + 0.9, BACK - 0.5)
	_weight_at -= step * 2.0
	_weight.visible = absf(_weight_at) < 16.0
	_weight.position = Vector3(0.0, _weight_at, BACK - 0.55)


func _module(k: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Module%d" % k
	add_child(root)
	var batch := MeshBatch.new()
	var wall := MegablockKit.old_concrete()
	var iron := LiftKit.dark()
	batch.box_at(wall, Vector3(HALF.x * 2.0 + 0.6, STEP, 0.3), Vector3(0.0, STEP / 2.0, BACK + 0.15), false)
	batch.box_at(iron, Vector3(HALF.x * 2.0 + 0.6, STEP, 0.3), Vector3(0.0, STEP / 2.0, -HALF.y - 0.35), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(wall, Vector3(0.3, STEP, BACK + HALF.y + 0.6), Vector3(s * (HALF.x + 0.25), STEP / 2.0, (BACK - HALF.y) / 2.0), false)
		batch.box_at(FurnitureKit.bright_metal(), Vector3(0.06, STEP, 0.1), Vector3(s * (HALF.x + 0.03), STEP / 2.0, 1.75), false)
		batch.box_at(MegablockKit.glow(LiftKit.CYAN if k % 2 == 0 else LiftKit.RED, 1.6), Vector3(0.03, 1.1, 0.03), Vector3(s * (HALF.x + 0.08), 1.0, 2.3), false)
	# A ring beam, its lamp, and the pipes that run the height of the block.
	batch.bevel_box(iron, Vector3(HALF.x * 2.0 + 0.3, 0.34, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.2, BACK - 0.13)), 0.04, false)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(HALF.x * 2.0, 0.1, 0.02), Vector3(0.0, 0.2, BACK - 0.29), false)
	batch.bevel_box(iron, Vector3(0.5, 0.2, 0.16), Transform3D(Basis.IDENTITY, Vector3(-1.1, 2.6, BACK - 0.08)), 0.03, false)
	batch.box_at(MegablockKit.glow(LiftKit.LAMP, 5.0), Vector3(0.4, 0.08, 0.04), Vector3(-1.1, 2.6, BACK - 0.17), false)
	for p in 3:
		batch.cylinder(ServiceFittings.rusty() if p != 1 else ServiceFittings.painted(), 0.07 + 0.02 * p, STEP, Transform3D(Basis.IDENTITY, Vector3(0.95 + 0.25 * p, STEP / 2.0, BACK - 0.14)), false, false, 10)
	match k % 3:
		0:
			# Somebody's window.
			batch.box_at(iron, Vector3(1.1, 0.86, 0.06), Vector3(-0.05, 1.5, BACK - 0.02), false)
			batch.quad(MegablockKit.window_glow(), Vector2(0.98, 0.74), Transform3D(Basis(Vector3.UP, PI), Vector3(-0.05, 1.5, BACK - 0.06)), [Color(1.0, 0.6, 0.25), Color(0.4, 0.9, 0.8)][k / 3 % 2])
			batch.box_at(iron, Vector3(0.05, 0.74, 0.02), Vector3(-0.05, 1.5, BACK - 0.07), false)
		1:
			# A landing that's been bricked up.
			batch.box_at(MegablockKit.rusted_metal(), Vector3(1.5, 2.2, 0.06), Vector3(0.0, 1.6, BACK - 0.03), false)
			for y in 3:
				batch.box_at(iron, Vector3(1.6, 0.1, 0.05), Vector3(0.0, 0.9 + 0.7 * y, BACK - 0.08), false)
		2:
			batch.bevel_box(LiftKit.green(), Vector3(1.0, 1.5, 0.2), Transform3D(Basis.IDENTITY, Vector3(-0.05, 1.5, BACK - 0.1)), 0.04, false)
			for n in 8:
				batch.box_at(MegablockKit.glow([LiftKit.JADE, LiftKit.LAMP, LiftKit.RED][n % 3], 2.6), Vector3(0.05, 0.05, 0.02), Vector3(-0.4 + 0.1 * n, 1.9, BACK - 0.21), false)
	batch.build(root, "Length", false)
	return root

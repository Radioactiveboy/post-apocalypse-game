class_name LiftWinder
extends Node3D
## One of the lifts' winding machines: a rope drum the size of a car on a
## concrete bed, a motor at one end, a worm gearbox at the other and a pair
## of brake shoes over the top. The node's on the floor under the middle of
## the drum, which turns about X; you stand on the +Z side to work on it.
##
## spin() turns it. What it's missing is up to `kind` and the setters.

enum Kind {
	## Seized, but all there: Lift 1's.
	SEIZED,
	## Sound, less its gear wheel and its rope: Lift 2's.
	WAITING,
	## Stripped for scrap: Lift 3's.
	STRIPPED,
}

const RADIUS := 1.35
const WIDE := 2.0
const AXLE := 2.05
## The gearbox, and where the bronze wheel shows in its open side.
const GEARBOX := Vector3(1.95, AXLE - 0.05, 0.0)
const WHEEL_RADIUS := 0.62
const SLACK := 6

var kind := Kind.WAITING
var number := 2

var _drum: Node3D
var _gear: Node3D
var _worm: Node3D
var _wound: Node3D
var _shoes: Array[Node3D] = []
var _lamp: StandardMaterial3D


func _ready() -> void:
	_lamp = LiftKit.bulb(LiftKit.RED, true, 2.4)
	_build_bed()
	_build_drum()
	if kind != Kind.STRIPPED:
		_build_motor()
	_build_gearbox()
	_build_brake()
	set_gear(kind == Kind.SEIZED)
	set_rope(kind == Kind.SEIZED)


## Turns the drum by `angle` (radians), and all that's geared to it.
func spin(angle: float) -> void:
	_drum.rotation.x += angle
	_gear.rotation.x += angle
	_worm.rotation.z += angle * 9.0


func set_gear(on: bool) -> void:
	_gear.visible = on
	_worm.visible = on or kind == Kind.WAITING


func set_rope(on: bool) -> void:
	_wound.visible = on


## The tell-tale on its nameplate: red till it's fit to run.
func set_ready(on: bool) -> void:
	_lamp.set_meta("color", LiftKit.JADE if on else LiftKit.RED)
	_lamp.emission = LiftKit.JADE if on else LiftKit.RED
	LiftKit.light_bulb(_lamp, true)


## Lets the shoes off the drum, or puts them on.
func set_brake(on: bool) -> void:
	for i in _shoes.size():
		var s := -1.0 if i == 0 else 1.0
		_shoes[i].position.z = s * (0.0 if on else 0.07)


func _build_bed() -> void:
	var batch := MeshBatch.new()
	var stone := MegablockKit.concrete()
	batch.bevel_box(stone, Vector3(5.7, 0.42, 3.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.21, 0.0)), 0.05)
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(5.6, 0.1, 0.012), Vector3(0.0, 0.34, 1.756), false)
	var green := LiftKit.green()
	var dark := LiftKit.dark()
	for s: float in [-1.0, 1.0]:
		# A pedestal at each end, ribbed, with a split bearing on it.
		var x := s * (WIDE / 2.0 + 0.28)
		var side := PackedVector2Array([Vector2(-1.25, 0.0), Vector2(1.25, 0.0), Vector2(0.34, AXLE - 0.5), Vector2(-0.34, AXLE - 0.5)])
		batch.prism(green, side, 0.26, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(x, 0.42, 0.0)))
		for z: float in [-0.5, 0.5]:
			batch.box(green, Vector3(0.36, 1.3, 0.08), Transform3D(Basis(Vector3.RIGHT, -z * 0.98), Vector3(x, 1.0, z * 1.35)), false)
		batch.bevel_box(dark, Vector3(0.36, 0.5, 0.72), Transform3D(Basis.IDENTITY, Vector3(x, AXLE - 0.02, 0.0)), 0.06, false)
		batch.cylinder(LiftKit.brass(), 0.25, 0.4, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(x, AXLE, 0.0)), true, false, 20)
		batch.cylinder(LiftKit.brass(), 0.05, 0.12, Transform3D(Basis.IDENTITY, Vector3(x, AXLE + 0.3, 0.0)), true, false, 10)
	batch.add_solid(Vector3(WIDE, AXLE + RADIUS - 0.4, RADIUS * 1.9), Transform3D(Basis.IDENTITY, Vector3(0.0, (AXLE + RADIUS + 0.4) / 2.0, 0.0)))
	# The nameplate, on a post at the front.
	var post := Vector3(-1.9, 0.42, 1.5)
	batch.rod(dark, 0.035, post, post + Vector3.UP * 0.9)
	batch.bevel_box(LiftKit.cream(), Vector3(0.62, 0.42, 0.05), Transform3D(Basis(Vector3.RIGHT, -0.3), post + Vector3(0.0, 1.02, 0.0)), 0.015, false)
	batch.cylinder(_lamp, 0.035, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.3), post + Vector3(0.22, 1.12, 0.0)), true, false, 12)
	batch.build(self, "Bed")
	var words := Node3D.new()
	words.position = post + Vector3(0.0, 1.02, 0.0)
	words.rotation.x = -0.3
	add_child(words)
	LiftKit.lettering(words, "%d号機" % number, Vector3(-0.06, 0.05, 0.03), 0.0, 0.16, LiftKit.INK)
	LiftKit.caption(words, ["SEIZED. DO NOT START", "LIFT 2 WINDER", "STRIPPED. NO PARTS LEFT"][kind], Vector3(0.0, -0.12, 0.03), 0.0, 0.034, LiftKit.VERMILION if kind != Kind.WAITING else LiftKit.INK)


func _build_drum() -> void:
	_drum = Node3D.new()
	_drum.name = "Drum"
	_drum.position.y = AXLE
	add_child(_drum)
	var batch := MeshBatch.new()
	var iron := FurnitureKit.paint(Color(0.36, 0.19, 0.12) if kind != Kind.WAITING else Color(0.4, 0.3, 0.22))
	var bright := FurnitureKit.bright_metal()
	var along := Basis(Vector3.BACK, PI / 2.0)
	batch.cylinder(iron, RADIUS - 0.16, WIDE, Transform3D(along, Vector3.ZERO), false, false, 32)
	batch.cylinder(bright, 0.13, WIDE + 1.3, Transform3D(along, Vector3.ZERO), true, false, 16)
	for s: float in [-1.0, 1.0]:
		# Rims, and spokes in the open ends.
		var x := s * WIDE / 2.0
		batch.cylinder(iron, 0.34, 0.2, Transform3D(along, Vector3(x, 0.0, 0.0)), true, false, 20)
		for i in 36:
			var a := TAU * i / 36.0
			var way := Vector3(0.0, cos(a), sin(a))
			batch.box(iron, Vector3(0.12, 0.24, TAU * RADIUS / 36.0 + 0.02), Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, 0.0, 0.0) + way * (RADIUS - 0.1)), false)
		for i in 8:
			var a := TAU * i / 8.0
			batch.bevel_box(iron, Vector3(0.1, RADIUS - 0.3, 0.2), Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, 0.0, 0.0) + Vector3(0.0, cos(a), sin(a)) * (RADIUS / 2.0)), 0.03, false)
	batch.box_at(MegablockKit.flat(LiftKit.VERMILION, 0.5), Vector3(0.13, 0.18, 0.3), Vector3(-WIDE / 2.0, RADIUS - 0.08, 0.0), false)
	if kind == Kind.STRIPPED:
		# What was worth having's gone, in a hurry.
		for i in 3:
			batch.box(LiftKit.void_black(), Vector3(0.5, 0.02, 0.34), Transform3D(Basis(Vector3.RIGHT, 0.5 + i * 0.35), Vector3(-0.4 + i * 0.42, 0.0, 0.0) + Vector3(0.0, cos(0.5 + i * 0.35), sin(0.5 + i * 0.35)) * (RADIUS - 0.155)), false)
	batch.build(_drum, "Iron")
	_wound = Node3D.new()
	_wound.name = "Wound"
	_drum.add_child(_wound)
	var rope := MeshBatch.new()
	var turns := 26
	for i in turns:
		var x := -WIDE / 2.0 + 0.12 + i * (WIDE - 0.24) / (turns - 1)
		rope.cylinder(LiftKit.rope(), RADIUS - 0.1 + (0.012 if i % 2 == 0 else 0.0), 0.062, Transform3D(along, Vector3(x, 0.0, 0.0)), true, false, 32)
	rope.build(_wound, "Rope", false)


## The motor, down at the left, with its windings showing through the end.
func _build_motor() -> void:
	var batch := MeshBatch.new()
	var along := Basis(Vector3.BACK, PI / 2.0)
	var at := Vector3(-2.35, 1.3, 0.0)
	batch.bevel_box(LiftKit.dark(), Vector3(0.9, 0.5, 1.0), Transform3D(Basis.IDENTITY, Vector3(at.x, 0.62, 0.0)), 0.04, false)
	batch.cylinder(LiftKit.green(), 0.52, 0.86, Transform3D(along, at), true, false, 26)
	for i in 14:
		var a := TAU * i / 14.0
		batch.box(LiftKit.green(), Vector3(0.74, 0.1, 0.035), Transform3D(Basis(Vector3.RIGHT, a), at + Vector3(0.0, cos(a), sin(a)) * 0.55), false)
	batch.cylinder(MegablockKit.flat(Color(0.62, 0.3, 0.14), 0.4, 0.6), 0.4, 0.04, Transform3D(along, at + Vector3(-0.44, 0.0, 0.0)), true, false, 24)
	batch.cylinder(LiftKit.dark(), 0.16, 0.08, Transform3D(along, at + Vector3(-0.46, 0.0, 0.0)), true, false, 16)
	batch.bevel_box(LiftKit.dark(), Vector3(0.34, 0.24, 0.3), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.6, 0.0)), 0.03, false)
	batch.rod(GrimeMaterials.rubber(), 0.035, at + Vector3(0.0, 0.6, -0.1), at + Vector3(-0.2, -0.7, -1.4))
	batch.add_solid(Vector3(1.0, 1.7, 1.1), Transform3D(Basis.IDENTITY, Vector3(at.x, 0.95, 0.0)))
	batch.build(self, "Motor")


## A round-shouldered case, its front cover off, with the worm along the
## bottom. The bronze wheel goes in the top.
func _build_gearbox() -> void:
	var batch := MeshBatch.new()
	var green := LiftKit.green()
	var at := GEARBOX
	batch.bevel_box(green, Vector3(0.7, 1.0, 1.7), Transform3D(Basis.IDENTITY, Vector3(at.x, 0.9, 0.0)), 0.06, false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(green, Vector3(0.6, 1.5, 0.1), Vector3(at.x, 1.8, s * 0.82), false)
	batch.box_at(green, Vector3(0.6, 0.1, 1.74), Vector3(at.x, 2.86, 0.0), false)
	batch.box_at(LiftKit.void_black(), Vector3(0.04, 1.44, 1.56), Vector3(at.x - 0.26, 2.1, 0.0), false)
	batch.cylinder(FurnitureKit.bright_metal(), 0.12, 0.34, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(at.x, AXLE, 0.0)), true, false, 16)
	for y: float in [1.46, 2.8]:
		for i in 7:
			batch.cylinder(LiftKit.brass(), 0.024, 0.05, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(at.x + 0.31, y, -0.75 + i * 0.25)), true, false, 6)
	batch.add_solid(Vector3(0.7, 2.6, 1.8), Transform3D(Basis.IDENTITY, Vector3(at.x, 1.6, 0.0)))
	batch.build(self, "Gearbox")
	_gear = Node3D.new()
	_gear.name = "GearWheel"
	_gear.position = Vector3(at.x + 0.08, AXLE, 0.0)
	add_child(_gear)
	gear_wheel(_gear, WHEEL_RADIUS, kind == Kind.WAITING)
	_worm = Node3D.new()
	_worm.name = "Worm"
	_worm.position = Vector3(at.x + 0.08, AXLE - WHEEL_RADIUS - 0.13, 0.0)
	add_child(_worm)
	var worm := MeshBatch.new()
	var steel := FurnitureKit.bright_metal()
	worm.cylinder(steel, 0.075, 1.6, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 14)
	for i in 34:
		var a := i * 0.62
		worm.box(steel, Vector3(0.07, 0.05, 0.035), Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0.0) * 0.1 + Vector3(0.0, 0.0, -0.36 + i * 0.022)), false)
	worm.build(_worm, "Thread", false)


## A toothed bronze wheel about X.
static func gear_wheel(parent: Node3D, radius: float, fresh := true) -> void:
	var batch := MeshBatch.new()
	var metal: Material = LiftKit.bronze() if fresh else MegablockKit.flat(Color(0.42, 0.27, 0.14), 0.5, 0.6)
	var along := Basis(Vector3.BACK, PI / 2.0)
	batch.cylinder(metal, radius * 0.22, 0.2, Transform3D(along, Vector3.ZERO), true, false, 20)
	for i in 40:
		var a := TAU * i / 40.0
		var way := Vector3(0.0, cos(a), sin(a))
		var long := TAU * radius / 40.0
		batch.box(metal, Vector3(0.15, radius * 0.2, long + 0.004), Transform3D(Basis(Vector3.RIGHT, a), way * radius * 0.84), false)
		batch.box(metal, Vector3(0.16, radius * 0.12, long * 0.5), Transform3D(Basis(Vector3.RIGHT, a), way * radius * 0.98), false)
	for i in 6:
		var a := TAU * i / 6.0
		batch.bevel_box(metal, Vector3(0.09, radius * 0.62, radius * 0.2), Transform3D(Basis(Vector3.RIGHT, a), Vector3(0.0, cos(a), sin(a)) * radius * 0.48), 0.02, false)
	batch.build(parent, "Wheel", false)


func _build_brake() -> void:
	var frame := MeshBatch.new()
	var red := LiftKit.vermilion()
	var x := -WIDE / 2.0 - 0.02
	frame.box_at(LiftKit.dark(), Vector3(0.12, 0.12, 2.6), Vector3(x, AXLE + RADIUS + 0.34, 0.0), false)
	frame.cylinder(LiftKit.brass(), 0.11, 0.4, Transform3D(Basis.IDENTITY, Vector3(x, AXLE + RADIUS + 0.5, 0.0)), true, false, 16)
	frame.build(self, "BrakeFrame", false)
	for s: float in [-1.0, 1.0]:
		var shoe := Node3D.new()
		shoe.name = "Shoe"
		add_child(shoe)
		_shoes.append(shoe)
		var batch := MeshBatch.new()
		for i in 7:
			var a := s * lerpf(0.75, 2.2, i / 6.0)
			batch.box(red, Vector3(0.2, 0.12, 0.36), Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, AXLE, 0.0) + Vector3(0.0, cos(a), sin(a)) * (RADIUS + 0.1)), false)
		batch.rod(red, 0.06, Vector3(x, 0.45, s * 1.25), Vector3(x, AXLE + 0.2, s * (RADIUS + 0.24)))
		batch.rod(red, 0.06, Vector3(x, AXLE + 0.2, s * (RADIUS + 0.24)), Vector3(x, AXLE + RADIUS + 0.34, s * 1.2))
		batch.build(shoe, "Arm", false)

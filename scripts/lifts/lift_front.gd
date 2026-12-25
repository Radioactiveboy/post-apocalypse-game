class_name LiftFront
extends Node3D
## One lift's doors on one floor: the surround, the dial over them and the
## call plate (LiftKit.lift_front), with the panel that works it
## (LiftCallPanel). All three lifts have one in the lobby, and Lift 2 has one
## on the first and second floor galleries.
##
## Lift 2's lights up once it runs, and its doors part when it's called.

## Where each lift's doors are along the north side, and how high each
## floor is.
const ACROSS: Array[float] = [-4.5, 0.0, 4.5]
const OPEN := 0.9
## How far the dial shows the floors that are open, of the 47 on it.
const DIAL_FLOORS := 8.0

var number := 2
var stop := 0

var _leaves: Array = []
var _needle: Node3D
var _lamp: StandardMaterial3D
var _face: StandardMaterial3D
var _light: OmniLight3D
var _shows := 0.0
var _at := 0.0


## Where a front goes: its foot, facing into the block along +Z (world space).
static func frame(lift: int, floor_number: int) -> Transform3D:
	var side := Megablock.side_frame(2)
	var z := Megablock.OUTER - 0.18 if floor_number == 0 else FirstFloor.FACADE_Z - 0.1
	var y: float = [0.0, FirstFloor.FLOOR_Y, SecondFloor.FLOOR_Y][floor_number]
	return side * Transform3D(Basis(Vector3.UP, PI), Vector3(ACROSS[lift - 1], y, z))


static func make(lift: int, floor_number: int) -> LiftFront:
	var front := LiftFront.new()
	front.name = "Lift%dFloor%d" % [lift, floor_number]
	front.number = lift
	front.stop = floor_number
	return front


func _ready() -> void:
	transform = frame(number, stop)
	_lamp = LiftKit.bulb(LiftKit.JADE if number == 2 else LiftKit.RED, false, 3.0)
	_face = LiftKit.bulb(Color(1.0, 0.78, 0.45), false, 0.6)
	var forced := number == 3
	var behind: Material = LiftKit.void_black() if number != 2 else BoozerKit.lit_paper(Color(0.9, 0.5, 0.24), 0.8)
	var parts := LiftKit.lift_front(self, Transform3D.IDENTITY, number, _lamp, _face, behind, 0.34 if forced else 0.0)
	_needle = parts["needle"]
	_leaves = parts["leaves"]
	if stop == 1:
		LiftKit.lettering(self, "一階", Vector3(-2.2, 2.05, -0.085), 0.0, 0.46, LiftKit.VERMILION, false, true)
	var panel := LiftCallPanel.new()
	panel.name = "LiftCall%d" % number
	panel.lift_number = number
	panel.stop = stop
	panel.forced = forced
	panel.front = self
	panel.position = Vector3(0.0 if forced else 0.7, 0.0, 1.0)
	add_child(panel)
	_light = OmniLight3D.new()
	_light.light_color = LiftKit.LAMP
	_light.omni_range = 5.5
	_light.position = Vector3(0.0, 2.3, 1.1)
	add_child(_light)
	visibility_changed.connect(refresh)
	refresh()


## Alight or dead, as things stand in the works.
func refresh() -> void:
	var on := number == 2 and LiftService.is_running()
	LiftKit.light_bulb(_lamp, on)
	LiftKit.light_bulb(_face, on)
	_light.visible = on
	_light.light_energy = 0.9
	set_process(on)
	if not on:
		# Stuck where they stopped: Lift 2's at six, if you believe it.
		_needle.rotation.z = [1.4, 0.35, -0.9][number - 1]


## The doors slide apart, or together.
func part(open: bool) -> void:
	LiftKit.sound(self, "gate", Vector3(0.0, 1.4, 0.0), -4.0, 20.0)
	for i in _leaves.size():
		var s := -1.0 if i == 0 else 1.0
		create_tween().tween_property(_leaves[i], "position:x", s * (OPEN if open else 0.0), 0.7).set_trans(Tween.TRANS_SINE)


## The needle wanders as other people use it.
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if absf(_shows - _at) < 0.02 and randf() < delta * 0.12:
		_at = float(randi() % 3)
	_shows = move_toward(_shows, _at, delta * 0.4)
	_needle.rotation.z = lerpf(1.4, -1.4, _shows / DIAL_FLOORS)

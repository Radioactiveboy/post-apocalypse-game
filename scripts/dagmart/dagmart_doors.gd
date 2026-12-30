class_name DagMartDoors
extends Node3D
## The Dag-Mart's sliding doors: two panes that part for anybody who comes
## near, player, customer or thug, with a chime that's pleased to see all of
## them. The node sits on the floor in the middle of the doorway, which runs
## along X.

const SPEED := 2.6
## How near you have to be, either side.
const REACH := 1.9
const PANE := 0.035
## Not a chime for every step in and out.
const CHIME_GAP := 4.0
## The player and townsfolk, and thugs (Thug.collision_layer).
const PEOPLE := 1 | 2

var width := 1.9
var height := 2.45

## 0 shut to 1 open.
var opened := 0.0

var _panes: Array[AnimatableBody3D] = []
var _eye: Area3D
var _chime: AudioStreamPlayer3D
var _slide: AudioStreamPlayer3D
var _wanted := false
var _hush := 0.0


func _ready() -> void:
	_eye = Area3D.new()
	_eye.name = "Eye"
	_eye.collision_layer = 0
	_eye.collision_mask = PEOPLE
	_eye.monitorable = false
	var zone := BoxShape3D.new()
	zone.size = Vector3(width + 0.5, 2.0, REACH * 2.0)
	var collision := CollisionShape3D.new()
	collision.shape = zone
	collision.position.y = 1.0
	_eye.add_child(collision)
	add_child(_eye)
	for side: float in [-1.0, 1.0]:
		_panes.append(_pane(side))
	_chime = WorldSounds.emitter(self, -9.0, 2.6, 20.0)
	_chime.stream = load("res://assets/audio/dagmart/chime.ogg")
	_slide = WorldSounds.emitter(self, -15.0, 1.2, 12.0)
	_slide.stream = WorldSounds.one("morami_door")


func _physics_process(delta: float) -> void:
	_hush -= delta
	var wanted := _someone_near()
	if wanted != _wanted:
		_wanted = wanted
		_slide.play()
		if wanted and _hush <= 0.0:
			_chime.play()
			_hush = CHIME_GAP
	var goal := 1.0 if wanted else 0.0
	if opened == goal:
		return
	opened = move_toward(opened, goal, delta * SPEED)
	for i in _panes.size():
		_panes[i].position.x = _place(-1.0 if i == 0 else 1.0)


func _someone_near() -> bool:
	for body in _eye.get_overlapping_bodies():
		if body is CharacterBody3D:
			return true
	return false


func _place(side: float) -> float:
	return side * width * (0.25 + 0.46 * smoothstep(0.0, 1.0, opened))


func _pane(side: float) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.name = "Pane"
	body.sync_to_physics = false
	body.position.x = _place(side)
	add_child(body, true)
	var size := Vector3(width / 2.0, height, PANE)
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height / 2.0
	body.add_child(collision)
	var batch := MeshBatch.new()
	batch.box(FurnitureKit.glass(), Vector3(size.x - 0.06, size.y - 0.08, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.0, height / 2.0, 0.0)), false)
	var frame := FurnitureKit.bright_metal()
	for x: float in [-1.0, 1.0]:
		batch.box(frame, Vector3(0.05, height, PANE), Transform3D(Basis.IDENTITY, Vector3(x * (size.x / 2.0 - 0.025), height / 2.0, 0.0)), false)
	for y: float in [0.05, height - 0.03]:
		batch.box(frame, Vector3(size.x, 0.1 if y < 1.0 else 0.06, PANE), Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false)
	# The three bands across the glass, so nobody walks into it.
	var bands: Array[Array] = [[DagMartKit.AMBER, 0.07, 1.2], [DagMartKit.OX, 0.04, 1.14], [DagMartKit.IRON, 0.025, 1.105]]
	for band in bands:
		batch.box(DagMartKit.enamel(band[0]), Vector3(size.x - 0.1, band[1], 0.016), Transform3D(Basis.IDENTITY, Vector3(0.0, band[2], 0.0)), false)
	batch.build(body, "Glass", false)
	return body

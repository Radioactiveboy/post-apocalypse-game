class_name TransitGate
extends Node3D
## The transit gate's blast doors, at the back of the gate hall: two steel
## leaves on a track that slide apart into the wall. Everyone in the Heights
## says they're welded; only the crown bead is, for show. Dagbore opens them
## for its crew carrier (DagboreShift), and for whoever's paid to have them
## opened: let_visitors() is Drax Industries' way in and out (DraxVisit).
##
## Behind them is the outer lock: a bare concrete bay with the carrier
## waiting nose-in. It's only drawn while the leaves are apart. In world
## space: the gate side's frame is the world's.

const GROUP := "transit_gate"
## Half the width of the gap in the wall, and how high it goes.
const OPENING := Vector2(6.0, 8.0)
const LEAF := Vector3(6.05, 8.05, 0.34)
## The leaves run in the thickness of the hall's end wall
## (BackOfHouse.build_corridor_wall).
const TRACK_Z := Megablock.OUTER + 0.3
const TRAVEL := 5.75
const OPEN_TIME := 4.3
const SHUT_TIME := 3.6
## The bolts go before the leaves move, as in gate_open.ogg.
const UNBOLT_TIME := 1.0
const LOCK_HALF := 5.85
const LOCK_END := 52.6
const CARRIER := Vector3(0.0, 0.0, 49.0)
const SOUNDS := "res://assets/audio/dagbore/%s.ogg"

## Across the opening, so nobody walks out while the leaves are apart.
var barrier: StaticBody3D

var _leaves: Array[Node3D] = []
var _lock: Node3D
var _carrier: Node3D
## Drax's own, built the first time it's needed.
var _visitors: Node3D
var _for_visitors := false
var _sound: AudioStreamPlayer3D
var _horn: AudioStreamPlayer3D
var _tween: Tween


static func find(tree: SceneTree) -> TransitGate:
	return tree.get_first_node_in_group(GROUP) as TransitGate if tree else null


## Where the carrier sets you down: inside the gate, looking up the hall.
static func set_down() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 40.6))


func _ready() -> void:
	add_to_group(GROUP)
	for side: float in [-1.0, 1.0]:
		_leaves.append(_build_leaf(side))
	_build_surround()
	barrier = Scenery.blocker(self, Vector3(12.4, 8.0, 0.2), Vector3(0.0, 4.0, Megablock.OUTER + 0.05))
	_build_lock()
	_lock.visible = false
	_sound = _player(4.0)
	_horn = _player(2.0)
	_horn.stream = load(SOUNDS % "klaxon")


func _player(volume_db: float) -> AudioStreamPlayer3D:
	var player := WorldSounds.emitter(self, volume_db, 3.0, 70.0)
	player.unit_size = 12.0
	player.position.z = TRACK_Z
	return player


func sound_horn() -> void:
	_horn.play()


## Drags the leaves apart. Await it.
func open() -> void:
	_dress(false)
	_lock.visible = true
	_sound.stream = load(SOUNDS % "gate_open")
	_sound.play()
	await _slide(TRAVEL, OPEN_TIME, UNBOLT_TIME)


## Shuts them again (the carrier's gone). Await it.
func close() -> void:
	_sound.stream = load(SOUNDS % "gate_shut")
	_sound.play()
	await _slide(0.0, SHUT_TIME, 0.0)
	_lock.visible = false


## Open or shut at once, without a sound.
func set_open(on: bool) -> void:
	if _tween:
		_tween.kill()
	_lock.visible = on
	_put(TRAVEL if on else 0.0)
	_dress(false)


## Opens for somebody who isn't Dagbore's, with their carrier in the lock.
## False if the gate's in use. They've OPEN_TIME + UNBOLT_TIME to wait.
func let_visitors() -> bool:
	if _lock.visible or (_tween and _tween.is_running()):
		return false
	_horn.play()
	open()
	_dress(true)
	return true


## Shuts it behind them, unless Dagbore's wanted it since.
func visitors_done() -> void:
	if _for_visitors:
		close()


func _dress(visitors: bool) -> void:
	_for_visitors = visitors
	if visitors and _visitors == null:
		_visitors = CrewCarrier.build(_lock, CARRIER, 0.0, true, true)
	_carrier.visible = not visitors
	if _visitors:
		_visitors.visible = visitors



func _slide(to: float, seconds: float, wait: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if wait > 0.0:
		_tween.tween_interval(wait)
	_tween.tween_method(_put, absf(_leaves[1].position.x), to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await _tween.finished


func _put(travel: float) -> void:
	_leaves[0].position.x = -travel
	_leaves[1].position.x = travel


func _build_leaf(side: float) -> Node3D:
	var leaf := Node3D.new()
	leaf.name = "Leaf" + ("L" if side < 0.0 else "R")
	leaf.position.z = TRACK_Z
	add_child(leaf)
	var steel := MegablockKit.metal_panel(Color(0.38, 0.38, 0.36))
	var batch := MeshBatch.new()
	var x := side * LEAF.x / 2.0
	var face := -LEAF.z / 2.0
	batch.box(MegablockKit.metal_panel(Color(0.3, 0.32, 0.33)), LEAF, Transform3D(Basis.IDENTITY, Vector3(x, LEAF.y / 2.0, 0.0)))
	batch.box(MegablockKit.hazard_stripes(), Vector3(5.7, 0.6, 0.03), Transform3D(Basis.IDENTITY, Vector3(x, 0.6, face - 0.01)), false)
	for k in 4:
		batch.box(steel, Vector3(5.7, 0.14, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, 2.0 + k * 1.6, face - 0.02)), false)
	for k in 3:
		batch.box(steel, Vector3(0.16, 7.6, 0.05), Transform3D(Basis.IDENTITY, Vector3(side * (0.9 + k * 2.1), 4.0, face - 0.015)), false)
	# The meeting edge, with the bead of weld everyone points at.
	batch.box(MegablockKit.rusted_metal(), Vector3(0.16, 8.0, 0.07), Transform3D(Basis.IDENTITY, Vector3(side * 0.08, 4.0, face - 0.03)), false)
	batch.build(leaf, "Leaf")
	return leaf


## Steel over the gaps round the opening, so nothing shows past the frame.
func _build_surround() -> void:
	var batch := MeshBatch.new()
	var plate := MegablockKit.metal_panel(Color(0.27, 0.27, 0.26))
	for side: float in [-1.0, 1.0]:
		batch.box(plate, Vector3(1.4, Megablock.CEILING, 0.1), Transform3D(Basis.IDENTITY, Vector3(side * 7.2, Megablock.CEILING / 2.0, Megablock.OUTER + 0.02)))
	batch.box(plate, Vector3(15.6, 2.0, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 9.0, Megablock.OUTER + 0.02)))
	batch.box(MegablockKit.floor_grate(), Vector3(12.4, 0.02, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, TRACK_Z)), false)
	batch.build(self, "Surround")


## The outer lock, the light from outside and the carrier standing in it.
func _build_lock() -> void:
	_lock = Node3D.new()
	_lock.name = "OuterLock"
	add_child(_lock)
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.metal_panel(Color(0.3, 0.3, 0.29))
	for side: float in [-1.0, 1.0]:
		for k in 3:
			batch.box(steel, Vector3(0.35, 7.6, 0.4), Transform3D(Basis.IDENTITY, Vector3(side * (LOCK_HALF - 0.17), 3.8, 45.6 + k * 2.8)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.06, 0.5, 7.6), Transform3D(Basis.IDENTITY, Vector3(side * (LOCK_HALF - 0.03), 1.0, 48.6)), false)
		batch.box(MegablockKit.glow(Color(1.0, 0.62, 0.28), 3.0), Vector3(0.06, 0.12, 6.0), Transform3D(Basis.IDENTITY, Vector3(side * (LOCK_HALF - 0.06), 5.4, 48.8)), false)
	batch.box(steel, Vector3(LOCK_HALF * 2.0, 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(0.0, 7.4, 47.0)), false)
	batch.box(concrete, Vector3(LOCK_HALF * 2.0, 2.4, 0.4), Transform3D(Basis.IDENTITY, Vector3(0.0, 8.8, 46.8)), false)
	# The way out: haze and sodium light.
	batch.quad(MegablockKit.window_glow(), Vector2(9.0, 6.4), Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 3.2, LOCK_END)), Color(1.0, 0.55, 0.24) * 0.28)
	for x: float in [-4.6, 4.6]:
		batch.box(steel, Vector3(0.5, 6.6, 0.4), Transform3D(Basis.IDENTITY, Vector3(x, 3.3, LOCK_END - 0.2)), false)
	batch.build(_lock, "Lock")
	var stencil := Label3D.new()
	stencil.text = "OUTER LOCK 14-S"
	stencil.font_size = 96
	stencil.pixel_size = 0.007
	stencil.modulate = Color(0.95, 0.78, 0.5)
	stencil.outline_size = 0
	stencil.position = Vector3(0.0, 7.95, 46.56)
	stencil.rotation.y = PI
	_lock.add_child(stencil)
	_carrier = CrewCarrier.build(_lock, CARRIER)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.3)
	glow.light_energy = 2.4
	glow.omni_range = 9.0
	glow.position = Vector3(0.0, 5.0, 46.2)
	_lock.add_child(glow)
	var fumes := CPUParticles3D.new()
	fumes.amount = 26
	fumes.lifetime = 5.0
	fumes.preprocess = 3.0
	fumes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fumes.emission_box_extents = Vector3(4.5, 0.3, 2.5)
	fumes.position = Vector3(0.0, 0.4, 46.2)
	fumes.direction = Vector3(0.0, 0.6, -1.0)
	fumes.initial_velocity_min = 0.2
	fumes.initial_velocity_max = 0.7
	fumes.gravity = Vector3(0.0, 0.08, 0.0)
	fumes.scale_amount_min = 1.6
	fumes.scale_amount_max = 3.4
	fumes.color = Color(0.75, 0.6, 0.45, 0.10)
	fumes.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.3, 0.6)
	fumes.mesh = ShiftFx.puff_mesh()
	_lock.add_child(fumes)

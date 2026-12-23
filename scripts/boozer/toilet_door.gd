class_name ToiletDoor
extends Node3D
## The way out the back of the Baseline Boozer: a steel door bolted top and
## bottom, with something scratching behind it. Agree to clear the toilets
## (BoozerLines "toilets_job") and Goro has the bolts off, and it's a loading
## door to BoozerToilets. Once he's paid you it's just the toilets.
##
## The node is at the foot of the back wall, the bar toward +Z.

const CHECK_TIME := 0.3
const SCRATCH_TIME := Vector2(9.0, 22.0)

## The sign over the door and its light: out in a power cut.
var glow: Array[Node3D] = []

var _way: AreaDoor
var _bolts: Array[Node3D] = []
var _open := false
var _check_in := CHECK_TIME
var _scratch_in := 5.0


func _ready() -> void:
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	batch.bevel_box(MegablockKit.metal_panel(Color(0.26, 0.28, 0.3)), Vector3(1.05, 2.15, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.075, 0.07)), 0.015, false)
	for side: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.09, 2.26, 0.13), Vector3(side * 0.57, 1.13, 0.065), false)
	batch.box_at(iron, Vector3(1.23, 0.09, 0.13), Vector3(0.0, 2.21, 0.065), false)
	batch.box_at(FurnitureKit.steel(), Vector3(0.95, 0.24, 0.01), Vector3(0.0, 0.2, 0.115), false)
	batch.rod(FurnitureKit.bright_metal(), 0.014, Vector3(0.4, 0.95, 0.17), Vector3(0.4, 1.22, 0.17), true)
	for y: float in [0.95, 1.22]:
		batch.rod(FurnitureKit.bright_metal(), 0.012, Vector3(0.4, y, 0.1), Vector3(0.4, y, 0.17))
	batch.build(self, "Door", false)
	BoozerKit.lettering(self, "便所", Vector3(0.0, 1.78, 0.115), 0.0, 0.22, Color(0.9, 0.86, 0.74), true).shaded = true
	glow.append(BoozerKit.neon(self, "便所", Vector3(-0.3, 2.5, 0.03), 0.0, 0.3, BoozerKit.TEAL))
	var light := OmniLight3D.new()
	light.light_color = BoozerKit.TEAL.lerp(Color.WHITE, 0.35)
	light.light_energy = 1.1
	light.omni_range = 3.2
	light.position = Vector3(-0.1, 2.35, 0.75)
	add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
	glow.append(light)
	if not DialogueState.has_flag("toilets_paid"):
		BoozerKit.lettering(self, "故障中", Vector3(-0.08, 1.42, 0.118), 0.0, 0.22, Color(0.95, 0.14, 0.1), true).shaded = true
		var since := BoozerKit.text(self, "OUT OF ORDER SINCE FLOOR 9", Vector3(-0.06, 1.22, 0.118), 0.0, 32, Color(0.8, 0.76, 0.66))
		FurnitureKit.fit_label(since, Vector2(0.7, INF))
	_way = AreaDoor.new()
	_way.name = "Way"
	_way.label = "Try the toilets"
	_way.locked_message = "Bolted, top and bottom. Something on the other side stops scratching, and listens."
	_way.position = Vector3(0.0, 0.0, 0.5)
	_way.size = Vector3(1.0, 2.0, 0.9)
	add_child(_way)
	if DialogueState.has_flag("toilets_job"):
		_unlock()
	else:
		for y: float in [0.62, 1.98]:
			_bolts.append(_bolt(y))


func _process(delta: float) -> void:
	if _open:
		if DialogueState.has_flag("toilets_clear"):
			set_process(false)
			return
	else:
		_check_in -= delta
		if _check_in <= 0.0:
			_check_in = CHECK_TIME
			if DialogueState.has_flag("toilets_job"):
				_draw_bolts()
	_scratch_in -= delta
	if _scratch_in <= 0.0:
		_scratch_in = randf_range(SCRATCH_TIME.x, SCRATCH_TIME.y)
		var voice := WorldSounds.emitter(self, -7.0, 0.4, 9.0)
		voice.stream = WorldSounds.takes("sub_rat_chitter", 3) if randf() < 0.5 else WorldSounds.one("sub_rat_scurry")
		voice.finished.connect(voice.queue_free)
		voice.play()


## A hazard-striped bar across the door in two keeps.
func _bolt(y: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Bolt"
	root.position = Vector3(0.0, y, 0.15)
	add_child(root)
	var batch := MeshBatch.new()
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(1.35, 0.12, 0.03), Vector3.ZERO, false)
	batch.build(root, "Bar", false)
	return root


## Goro's had the bolts off: they slide back into the wall.
func _draw_bolts() -> void:
	BoozerKit.sound(self, "bolt", Vector3(0.0, 1.2, 0.2), 2.0)
	for bolt in _bolts:
		var tween := bolt.create_tween()
		tween.tween_property(bolt, "position:x", -1.2, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(bolt.queue_free)
	_bolts.clear()
	_unlock()


func _unlock() -> void:
	_open = true
	_way.label = "Go into the toilets"
	_way.locked_message = ""
	_way.target = BoozerToilets.AREA

class_name ResidentsErrandSpot
extends DagboreSpot
## One of the places a job from the Residents' Association can send you
## (ResidentsErrands.PLACES): a pillar for a notice, a meter, a letterbox, a
## fuse box or a heap of rubbish. The meters, letterboxes and fuse boxes are
## always there; the interact key only works on them when there's a job to do
## (`wanted`), and the heaps only turn up then. A fuse box's lamp is out
## until it's mended.

const SEEN_FROM := 36.0

var kind := ""
var index := 0
var errands: ResidentsErrands
var wanted := false:
	set(value):
		wanted = value
		_refresh()

## Where the thing itself is, against its wall, facing out along +Z.
var _face := Transform3D.IDENTITY
var _heap: Node3D
var _lamp: OmniLight3D
var _bulb: MeshInstance3D


## Stands the spot on the floor in front of `face`.
func setup(face: Transform3D) -> void:
	_face = face
	var reach := 0.5 if kind == "rubbish" else 0.75
	var floor_y := ResidentsErrands.UP if kind == "post" else 0.0
	var at := face.origin + face.basis.z * (0.0 if kind == "rubbish" else reach)
	transform = Transform3D(face.basis, Vector3(at.x, floor_y, at.z))
	size = Vector3(1.7, 2.0, 1.5)
	marker = Vector3(0.0, 0.5, 0.0) if kind == "rubbish" else Vector3(0.0, face.origin.y - floor_y, 0.1 - reach)
	var def: Dictionary = ResidentsErrands.KINDS[kind]
	verb = def["verb"]
	label = def["label"]
	tag = String(ResidentsErrands.PLACES[kind][index][3]).to_upper()


func _ready() -> void:
	super()
	var batch := MeshBatch.new()
	match kind:
		"meters":
			_build_meter(batch)
		"post":
			_build_letterbox(batch)
		"fuse":
			_build_fuse_box(batch)
	if not batch.is_empty():
		var mesh := batch.build(self, "Fitting", false)
		mesh.visibility_range_end = SEEN_FROM
	_refresh()


func use_it(player: Node) -> void:
	errands.do_place(self, player)


func interact(player: Node) -> void:
	use_it(player)


## A sound, and whatever it leaves behind.
func finish() -> void:
	match kind:
		"fuse":
			_play("res://assets/audio/sfx/wire_spark_2.ogg", -6.0)
		"rubbish":
			_play("res://assets/audio/dagbore/ore_1.ogg", -10.0)
		_:
			_play("res://assets/audio/boozer/tap.ogg", -2.0)


func _play(path: String, volume_db: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = load(path)
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.max_distance = 14.0
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()


func _refresh() -> void:
	if not is_inside_tree():
		return
	set_deferred("monitorable", wanted)
	if kind == "rubbish":
		if wanted and _heap == null:
			_heap = MegablockKit.rubbish_pile(self, Vector3.ZERO, 0.6, 1300 + index)
		elif not wanted and _heap != null:
			_heap.queue_free()
			_heap = null
	if _lamp:
		_lamp.visible = not wanted
		_bulb.visible = not wanted


## Marks on the wall are in `_face`'s space; this is that space seen from here.
func _wall(offset: Vector3) -> Transform3D:
	return transform.affine_inverse() * _face * Transform3D(Basis.IDENTITY, offset)


## A round dial in a grey case, with its pipes.
func _build_meter(batch: MeshBatch) -> void:
	var case := ResidentsKit.aged(Color(0.24, 0.28, 0.25), 0.5)
	var iron := MegablockKit.rusted_metal()
	batch.bevel_box(case, Vector3(0.42, 0.56, 0.2), _wall(Vector3(0.0, 0.0, 0.1)), 0.03, false)
	var out := _wall(Vector3(0.0, 0.1, 0.2))
	batch.cylinder(BoozerKit.brass(), 0.15, 0.04, out * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 24)
	batch.cylinder(MegablockKit.flat(Color(0.52, 0.48, 0.38), 0.5), 0.13, 0.044, out * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), true, false, 24)
	for i in 10:
		var a := TAU * i / 10.0
		batch.box(ResidentsKit.paper(), Vector3(0.008, 0.028, 0.003), out * Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a) * 0.108, cos(a) * 0.108, 0.024)), false, ResidentsKit.INK)
	batch.box(ResidentsKit.paper(), Vector3(0.012, 0.1, 0.004), out * Transform3D(Basis(Vector3.BACK, 0.9 + index), Vector3(-sin(0.9 + index) * 0.04, cos(0.9 + index) * 0.04, 0.026)), false, ResidentsKit.RED)
	batch.box(ResidentsKit.paper(), Vector3(0.24, 0.07, 0.01), _wall(Vector3(0.0, -0.15, 0.202)), false, ResidentsKit.INK)
	for i in 5:
		batch.box(ResidentsKit.paper(), Vector3(0.036, 0.052, 0.01), _wall(Vector3(-0.092 + i * 0.046, -0.15, 0.206)), false, Color(0.5, 0.47, 0.38) if i < 4 else ResidentsKit.RED)
	for side: float in [-1.0, 1.0]:
		var top := _wall(Vector3(side * 0.12, 0.28, 0.1)).origin
		batch.rod(iron, 0.03, top, top + Vector3.UP * 1.2)
		var foot := _wall(Vector3(side * 0.12, -0.28, 0.1)).origin
		batch.rod(iron, 0.03, foot, Vector3(foot.x, 0.0, foot.z))


## A small red enamel post box, its flap up.
func _build_letterbox(batch: MeshBatch) -> void:
	var red := ResidentsKit.aged(Color(0.45, 0.06, 0.04), 0.4)
	batch.bevel_box(red, Vector3(0.26, 0.36, 0.14), _wall(Vector3(0.0, 0.0, 0.07)), 0.025, false)
	batch.bevel_box(red, Vector3(0.3, 0.05, 0.18), _wall(Vector3(0.0, 0.2, 0.08)), 0.015, false)
	batch.box(FurnitureKit.black_iron(), Vector3(0.18, 0.022, 0.01), _wall(Vector3(0.0, 0.1, 0.14)), false)
	# The post office's mark: 〒, in three strokes.
	for stroke: Array in [[Vector3(0.0, 0.02, 0.143), Vector2(0.12, 0.014)], [Vector3(0.0, -0.02, 0.143), Vector2(0.12, 0.014)], [Vector3(0.0, -0.07, 0.143), Vector2(0.016, 0.1)]]:
		batch.box(ResidentsKit.paper(), Vector3(stroke[1].x, stroke[1].y, 0.006), _wall(stroke[0]), false, Color(0.62, 0.56, 0.42))


## A cutout box and the caged lamp it feeds.
func _build_fuse_box(batch: MeshBatch) -> void:
	var case := ResidentsKit.aged(Color(0.36, 0.3, 0.12), 0.55)
	batch.bevel_box(case, Vector3(0.5, 0.66, 0.18), _wall(Vector3(0.0, 0.0, 0.09)), 0.02, false)
	batch.box(FurnitureKit.black_iron(), Vector3(0.4, 0.3, 0.02), _wall(Vector3(0.0, 0.1, 0.18)), false)
	for i in 4:
		batch.cylinder(MegablockKit.flat(Color(0.55, 0.52, 0.44), 0.3), 0.03, 0.2, _wall(Vector3(-0.14 + i * 0.093, 0.1, 0.2)))
	batch.rod(FurnitureKit.black_iron(), 0.018, _wall(Vector3(0.29, -0.05, 0.1)).origin, _wall(Vector3(0.33, 0.16, 0.14)).origin, true)
	batch.rod(MegablockKit.rusted_metal(), 0.02, _wall(Vector3(0.0, 0.33, 0.06)).origin, _wall(Vector3(0.0, 1.35, 0.06)).origin)
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.24, 0.1, 0.16), _wall(Vector3(0.0, 1.4, 0.08)), 0.02, false)
	var glow := MeshBatch.new()
	glow.box(MegablockKit.glow(ResidentsKit.LAMP, 2.4), Vector3(0.18, 0.12, 0.1), _wall(Vector3(0.0, 1.3, 0.09)), false)
	_bulb = glow.build(self, "Bulb", false)
	_lamp = OmniLight3D.new()
	_lamp.name = "Lamp"
	_lamp.light_color = ResidentsKit.LAMP
	_lamp.light_energy = 1.6
	_lamp.omni_range = 5.0
	_lamp.position = _wall(Vector3(0.0, 1.2, 0.5)).origin
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 24.0
	add_child(_lamp)


func prompt() -> String:
	return "[E] %s the %s" % [verb, label.to_lower()] if wanted else ""


func prompt_info() -> Dictionary:
	return {"verb": verb, "name": label, "tag": tag, "tag_color": ResidentsKit.MARIGOLD}

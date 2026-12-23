class_name RuneShutter
extends Area3D
## What comes down over the whole of RuneTech's front at curfew: a blast door
## in thick overlapping slabs, then three locking bars that slam across it
## into sockets either side, one after another, a lamp by each going from
## green to red. In the morning it all goes the other way.
##
## The node sits at the bottom centre of the front, facing -Z (the concourse).
## Worked by RuneTech with set_open(). Trying it while it's down tells you
## what you're up against (REFUSALS, by turns).

const SLABS := 5
const THICKNESS := 0.2
const ROLL_TIME := 2.4
const BAR_TIME := 0.28
const BAR_GAP := 0.35
const BAR_HEIGHTS: Array[float] = [0.55, 1.5, 2.45]
## Where the slabs stack, behind the sign.
const STOWED_Y := 3.32
const REFUSALS: Array[String] = [
	"Twenty centimetres of plate and three bars as thick as your leg. A small speaker says: \"RuneTech is closed. Adequate protection resumes at first shift.\"",
	"You give it a shove. Somewhere inside, something with a motor in it turns to look at you.",
	"No keyhole. No handle. No seam. The speaker says: \"Attempt logged. Thank you for testing our shutter.\"",
]

@export var width := 7.5
@export var height := 3.25

var is_open := true

var _slabs: Array[Node3D] = []
var _bars: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _body: AnimatableBody3D
var _tween: Tween
var _roll: AudioStreamPlayer3D
var _clank: AudioStreamPlayer3D
## 0 is down, 1 is stowed.
var _raised := 1.0
var _tries := 0


func _ready() -> void:
	monitoring = false
	var zone := BoxShape3D.new()
	zone.size = Vector3(width, 2.0, 2.4)
	var zone_collision := CollisionShape3D.new()
	zone_collision.shape = zone
	zone_collision.position = Vector3(0.0, 1.0, -0.6)
	add_child(zone_collision)
	var tall := height / SLABS
	for i in SLABS:
		var slab := Node3D.new()
		slab.name = "Slab%d" % i
		add_child(slab)
		_slabs.append(slab)
		var batch := MeshBatch.new()
		# Each a hair in front of the one above, so they pass while stacking.
		var z := -0.008 * (SLABS - i)
		batch.bevel_box(RuneKit.plate(), Vector3(width, tall - 0.015, THICKNESS), Transform3D(Basis.IDENTITY, Vector3(0.0, tall / 2.0, z)), 0.03, false)
		for x: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			batch.box(RuneKit.shell(), Vector3(0.95, tall * 0.5, 0.02), Transform3D(Basis.IDENTITY, Vector3(x, tall * 0.5, z - THICKNESS / 2.0 - 0.006)), false)
		if i == 0:
			batch.box(MegablockKit.hazard_stripes(), Vector3(width - 0.1, 0.14, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, z - THICKNESS / 2.0 - 0.01)), false)
		batch.build(slab, "Mesh")
	_body = AnimatableBody3D.new()
	_body.name = "Body"
	_body.sync_to_physics = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, THICKNESS + 0.06)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height / 2.0
	_body.add_child(collision)
	add_child(_body)
	_build_bars()
	_roll = WorldSounds.emitter(self, 1.0, height * 0.6, 45.0)
	_roll.pitch_scale = 0.5
	_clank = WorldSounds.emitter(self, -1.0, 1.5, 45.0)
	_clank.stream = GunSounds.clatter("pump")
	_clank.pitch_scale = 0.32
	_clank.max_polyphony = 3
	_apply(1.0)
	_set_bars(0.0)


## The bars live in a housing down one side and slide across to the other.
func _build_bars() -> void:
	var frame := MeshBatch.new()
	var z := -THICKNESS / 2.0 - 0.13
	for side: float in [-1.0, 1.0]:
		frame.bevel_box(RuneKit.shell(), Vector3(0.26, height, 0.34), Transform3D(Basis.IDENTITY, Vector3(side * (width / 2.0 + 0.1), height / 2.0, -0.12)), 0.02)
		for y in BAR_HEIGHTS:
			frame.bevel_box(FurnitureKit.steel(), Vector3(0.32, 0.36, 0.1), Transform3D(Basis.IDENTITY, Vector3(side * (width / 2.0 + 0.1), y, z - 0.06)), 0.015, false)
	frame.build(self, "BarHousing")
	for y in BAR_HEIGHTS:
		var bar := Node3D.new()
		bar.name = "Bar"
		add_child(bar, true)
		_bars.append(bar)
		var batch := MeshBatch.new()
		batch.bevel_box(FurnitureKit.steel(), Vector3(width, 0.17, 0.13), Transform3D(Basis.IDENTITY, Vector3(width / 2.0, y, z)), 0.03, false)
		for k in 6:
			batch.box(RuneKit.dark(), Vector3(0.06, 0.18, 0.135), Transform3D(Basis.IDENTITY, Vector3(width * (k + 0.5) / 6.0, y, z)), false)
		batch.build(bar, "Mesh")
		bar.position.x = -width / 2.0
		var lamp := MeshInstance3D.new()
		var bulb := BoxMesh.new()
		bulb.size = Vector3(0.12, 0.06, 0.03)
		lamp.mesh = bulb
		lamp.position = Vector3(width / 2.0 + 0.1, y + 0.1, z - 0.12)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
		_lamps.append(lamp)


func prompt() -> String:
	return "" if is_open else "[E] Try the shutter"


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 1.5, -0.4))


func interact(player: Node) -> void:
	if is_open:
		return
	player.emit_signal("message", REFUSALS[_tries % REFUSALS.size()])
	_tries += 1
	_clank.play()


## Down and barred.
func is_secured() -> bool:
	return not is_open and _raised <= 0.0 and _bars.all(func(bar: Node3D) -> bool: return bar.scale.x > 0.99)


func set_open(open: bool, animate := true) -> void:
	if open == is_open:
		return
	is_open = open
	if _tween:
		_tween.kill()
	if not animate:
		_apply(1.0 if open else 0.0)
		_set_bars(0.0 if open else 1.0)
		return
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	if open:
		_throw_bars(false)
	_tween.tween_callback(func() -> void:
		_roll.stream = WorldSounds.one("shutter_up" if open else "shutter_down")
		_roll.play())
	_tween.tween_method(_apply, _raised, 1.0 if open else 0.0, ROLL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not open:
		_throw_bars(true)


func _throw_bars(shut: bool) -> void:
	for i in _bars.size():
		_tween.tween_interval(BAR_GAP)
		_tween.tween_method(_slide_bar.bind(i), _bars[i].scale.x, 1.0 if shut else 0.0, BAR_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_tween.tween_callback(_clank.play)


func _set_bars(across: float) -> void:
	for i in _bars.size():
		_slide_bar(across, i)


func _slide_bar(across: float, i: int) -> void:
	_bars[i].scale.x = maxf(across, 0.001)
	_bars[i].visible = across > 0.01
	_lamps[i].material_override = MegablockKit.glow(RuneKit.RED, 3.0) if across > 0.99 else RuneKit.light(1.6)


func _apply(raised: float) -> void:
	_raised = raised
	var tall := height / SLABS
	# The bottom slab lifts and gathers the rest on its way up.
	var bottom := raised * STOWED_Y
	for i in SLABS:
		_slabs[i].position.y = maxf(i * tall, bottom)
		_slabs[i].visible = raised < 1.0
	_body.position.y = bottom

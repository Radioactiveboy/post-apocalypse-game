class_name MoramiShutter
extends Node3D
## One of the pharmacy's curfew shutters: thick lacquered plates, edged in
## gold and stencilled with the camellia, that stack out of sight behind the
## sign by day and grind down to the floor at curfew. The node sits at the
## bottom centre of the opening, facing -Z (the concourse). Worked by
## MoramiPharmacy with set_open().

const PLATES := 6
const THICKNESS := 0.14
const TIME := 2.6
## Where the plates stack, behind the sign band.
const STOWED_Y := 3.95

@export var width := 4.0
@export var height := 3.5
## How big the camellia is across.
@export var crest_size := 2.4

var is_open := true

var _plates: Array[Node3D] = []
var _body: AnimatableBody3D
var _sound: AudioStreamPlayer3D
var _tween: Tween
## 0 is down, 1 is stowed.
var _raised := 1.0


func _ready() -> void:
	var tall := height / PLATES
	var texture: Texture2D = load("res://assets/signs/morami_crest.png")
	for i in PLATES:
		var plate := Node3D.new()
		plate.name = "Plate%d" % i
		add_child(plate)
		_plates.append(plate)
		var batch := MeshBatch.new()
		# Each a hair in front of the one above, so they pass while stacking.
		var z := -0.006 * (PLATES - i)
		batch.bevel_box(MoramiKit.lacquer(), Vector3(width, tall - 0.012, THICKNESS), Transform3D(Basis.IDENTITY, Vector3(0.0, tall / 2.0, z)), 0.025, false)
		batch.box(MoramiKit.gold(), Vector3(width - 0.06, 0.02, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, tall - 0.045, z - THICKNESS / 2.0)), false)
		for side: float in [-1.0, 1.0]:
			# Bolt housings at the ends.
			batch.box(MoramiKit.chrome(), Vector3(0.1, tall * 0.5, 0.03), Transform3D(Basis.IDENTITY, Vector3(side * (width / 2.0 - 0.1), tall / 2.0, z - THICKNESS / 2.0 - 0.01)), false)
		if i == 0:
			batch.box(MoramiKit.jade(2.0), Vector3(width - 0.3, 0.02, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.07, z - THICKNESS / 2.0)), false)
		batch.build(plate, "Mesh")
		_stencil(plate, texture, i * tall, tall, z - THICKNESS / 2.0 - 0.004)
	_body = AnimatableBody3D.new()
	_body.name = "Body"
	_body.sync_to_physics = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, THICKNESS + 0.04)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height / 2.0
	_body.add_child(collision)
	add_child(_body)
	_sound = WorldSounds.emitter(self, 0.0, height * 0.6, 40.0)
	# A heavier roll than the other shops'.
	_sound.pitch_scale = 0.62
	_apply(1.0)


## The slice of the camellia that falls on the plate `low` metres up.
func _stencil(plate: Node3D, texture: Texture2D, low: float, tall: float, z: float) -> void:
	var foot := height * 0.52 - crest_size / 2.0
	var from := maxf(low, foot)
	var to := minf(low + tall - 0.012, foot + crest_size)
	if to <= from:
		return
	var pixels := texture.get_height() / crest_size
	var slice := Sprite3D.new()
	slice.texture = texture
	slice.region_enabled = true
	slice.region_rect = Rect2(0.0, (foot + crest_size - to) * pixels, texture.get_width(), (to - from) * pixels)
	slice.pixel_size = 1.0 / pixels
	slice.modulate = MoramiKit.GOLD
	slice.double_sided = false
	slice.shaded = false
	slice.position = Vector3(0.0, (from + to) / 2.0 - low, z)
	slice.rotation.y = PI
	slice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.add_child(slice)


func set_open(open: bool, animate := true) -> void:
	if open == is_open:
		return
	is_open = open
	if _tween:
		_tween.kill()
	var target := 1.0 if open else 0.0
	if not animate:
		_apply(target)
		return
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_method(_apply, _raised, target, TIME)
	_sound.stream = WorldSounds.one("shutter_up" if open else "shutter_down")
	_sound.play()


func _apply(raised: float) -> void:
	_raised = raised
	var tall := height / PLATES
	# The bottom plate lifts and gathers the rest on its way up.
	var bottom := raised * STOWED_Y
	for i in PLATES:
		_plates[i].position.y = maxf(i * tall, minf(bottom, STOWED_Y))
		_plates[i].visible = raised < 1.0
	_body.position.y = bottom

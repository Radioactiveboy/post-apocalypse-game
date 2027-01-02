class_name HomePicture
extends SubViewportContainer
## Mum and Dad on the line (PhoneScreen): the two of them stood at the phone
## in the flat on Floor 15, with the lamp on and a chair under the door
## handle, sent through phone_line.gdshader.

const SIZE := Vector2i(640, 400)
## Placeholder looks, for the day the survivor gets home and meets them.
const LOOKS := {
	HomeCall.MUM: {"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes03"], "top": Color(0.62, 0.4, 0.36), "hair": Color(0.85, 0.8, 0.76), "height": 0.9, "build": 0.86,
		"gear": [["hair_bun", Color(0.55, 0.5, 0.47)], ["scarf", Color(0.5, 0.42, 0.28)]]},
	HomeCall.DAD: {"outfit": ["male_casualsuit05", "shoes02"], "top": Color(0.46, 0.48, 0.44), "hair": Color(1.05, 1.05, 1.02), "height": 0.98, "build": 1.0, "gear": [["spectacles", Color(0.35, 0.28, 0.16)]]},
}
const FACES := {HomeCall.MUM: {"seed": 44, "race": "caucasian", "age": 0.62, "skin": "middleage_caucasian"}, HomeCall.DAD: {"seed": 52, "race": "caucasian", "age": 0.74}}
const PLACES := {HomeCall.MUM: Vector3(-0.17, 0.0, 0.12), HomeCall.DAD: Vector3(0.24, 0.0, -0.2)}
## Softens her face the way HallFaces does.
const SOFTER := {"head-oval": 0.9, "chin-width-decr": 0.8, "chin-prominent-decr": 0.5, "nose-scale-horiz-decr": 0.5, "neck-scale-horiz-decr": 0.7, "eye-scale-incr": 0.4, "mouth-upperlip-volume-incr": 0.4, "eyebrows-trans-up": 0.4}

var lost := 1.0
var jolt := 0.0
var shown := 0.0

var _view: SubViewport
var _people := {}
var _camera: Camera3D
var _lamp: OmniLight3D
var _line: ShaderMaterial
var _clock := 0.0
var _who := HomeCall.MUM


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line = ShaderMaterial.new()
	_line.shader = load("res://scripts/phones/phone_line.gdshader")
	material = _line


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = SIZE
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	_build_room()
	for who: String in LOOKS:
		var model := CharacterModel.new()
		model.model_path = "res://assets/characters/player.glb"
		model.always_smooth = true
		_view.add_child(model)
		model.position = PLACES[who]
		model.add_clip_library("res://assets/characters/npc_clips.glb", "npc")
		var look: Dictionary = LOOKS[who].duplicate(true)
		look["face"] = NpcCast.face_for(FACES[who])
		if who == HomeCall.MUM:
			(look["face"]["shapes"] as Dictionary).merge(SOFTER, true)
		NpcLook.apply(model, look)
		model.snap_facing((Vector3(0.03, 0.0, 1.42) - PLACES[who]).normalized())
		model.use_clip("idle", "Idle")
		_people[who] = model


## Who's talking, and how they're taking it. The other one's listening.
func look(who: String, mood: String) -> void:
	_who = who
	for one: String in _people:
		var face := CharacterFace.of(_people[one])
		if face:
			face.mood = mood if one == who or mood in ["scared", "hurting"] else "calm"


func speak(said: AudioStream, pitch: float, db: float) -> void:
	var face := CharacterFace.of(_people.get(_who))
	if face and said:
		face.speak(said, pitch, db)


func _process(delta: float) -> void:
	_clock += delta
	jolt = move_toward(jolt, 0.0, delta * 1.8)
	shown = move_toward(shown, 1.0, delta * 1.6)
	_line.set_shader_parameter("clock", _clock)
	_line.set_shader_parameter("lost", lost)
	_line.set_shader_parameter("jolt", jolt)
	_line.set_shader_parameter("shown", shown)
	# Held in somebody's hand, and turned to whoever's talking.
	var at := Vector3(0.03 + 0.012 * sin(_clock * 0.9), 1.56 + 0.009 * sin(_clock * 1.3), 1.42)
	var to := Vector3((PLACES[_who] as Vector3).x * 0.35 + 0.03, 1.545, 0.0)
	var turn := _camera.global_basis.slerp(Basis.looking_at(to - at), 1.0 - exp(-3.0 * delta))
	_camera.global_transform = Transform3D(turn.orthonormalized(), at)
	_lamp.light_energy = 1.7 + 0.12 * sin(_clock * 11.0) * sin(_clock * 2.3)


func _build_room() -> void:
	var room := Node3D.new()
	_view.add_child(room)
	var batch := MeshBatch.new()
	var paper := MegablockKit.flat(Color(0.42, 0.36, 0.26))
	var wood := BoozerKit.wood(Color(0.5, 0.4, 0.32), 0.7)
	batch.box_at(paper, Vector3(5.0, 3.0, 0.1), Vector3(0.0, 1.5, -1.5), false)
	batch.box_at(MegablockKit.flat(Color(0.3, 0.24, 0.17)), Vector3(5.0, 0.95, 0.12), Vector3(0.0, 0.47, -1.48), false)
	# The way out, with a chair under the handle and a bar across.
	batch.box_at(wood, Vector3(0.95, 2.1, 0.08), Vector3(-0.8, 1.05, -1.42), false)
	for x: float in [-1.32, -0.28]:
		batch.box_at(MegablockKit.metal_panel(Color(0.2, 0.18, 0.16)), Vector3(0.1, 2.2, 0.14), Vector3(x, 1.1, -1.42), false)
	batch.box(wood, Vector3(1.5, 0.14, 0.06), Transform3D(Basis(Vector3.BACK, 0.05), Vector3(-0.8, 1.5, -1.34)), false)
	batch.box(wood, Vector3(0.4, 0.1, 0.03), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(-0.75, 1.24, -1.28)), false)
	for x: float in [-0.93, -0.57]:
		batch.rod(wood, 0.018, Vector3(x, 1.3, -1.3), Vector3(x, 0.4, -1.0))
	# Coats, a shelf with the best plates, and a picture of somebody smaller.
	for k in 2:
		batch.box_at(FurnitureKit.cloth([Color(0.16, 0.18, 0.2), Color(0.3, 0.16, 0.12)][k]), Vector3(0.3, 0.8, 0.12), Vector3(0.1 + k * 0.28, 1.35, -1.38), false)
	batch.box_at(wood, Vector3(1.1, 0.03, 0.2), Vector3(1.25, 1.62, -1.35), false)
	for k in 5:
		batch.cylinder(MegablockKit.flat(Color(0.66, 0.62, 0.52), 0.4), 0.09, 0.015, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.15), Vector3(0.85 + k * 0.2, 1.74, -1.4)))
	batch.box_at(wood, Vector3(0.28, 0.34, 0.03), Vector3(0.95, 2.05, -1.43), false)
	batch.box_at(MegablockKit.flat(Color(0.6, 0.55, 0.45)), Vector3(0.22, 0.28, 0.01), Vector3(0.95, 2.05, -1.41), false)
	# The lamp she says she'll leave on.
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.68, 0.32), 1.6), 0.13, 0.2, Transform3D(Basis.IDENTITY, Vector3(0.85, 1.42, -0.95)))
	batch.rod(wood, 0.02, Vector3(0.85, 0.7, -0.95), Vector3(0.85, 1.35, -0.95))
	batch.build(room, "Flat", false)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(0.95, 1.55, -0.5)
	_lamp.light_color = Color(1.0, 0.74, 0.44)
	_lamp.omni_range = 4.5
	_view.add_child(_lamp)
	var screen := OmniLight3D.new()
	screen.position = Vector3(-0.35, 1.75, 1.3)
	screen.light_color = Color(0.72, 0.95, 1.0)
	screen.light_energy = 0.7
	screen.omni_range = 3.2
	_view.add_child(screen)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.015, 0.01)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.45, 0.4)
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var around := WorldEnvironment.new()
	around.environment = env
	_view.add_child(around)
	_camera = Camera3D.new()
	_camera.fov = 34.0
	_view.add_child(_camera)
	_camera.look_at_from_position(Vector3(0.03, 1.56, 1.42), Vector3(0.0, 1.545, 0.0))

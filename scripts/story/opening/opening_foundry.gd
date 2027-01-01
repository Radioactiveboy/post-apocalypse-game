class_name OpeningFoundry
extends RideStage
## The end of the survivor's shift, for OpeningFilm: skimming Number Two
## ladle on the floor of Foundry 9 (the real one, FoundryFloor, with the rest
## of the shift at it, OpeningShift), and then the handset goes. Five shots:
## the hall, the pouring line, across the ladle, the handset, and who's
## looking at it.

## Off the floor, to see into the ladle.
const STEP := 0.3
const WARM := Color(0.30, 0.185, 0.11)

var handset: OpeningHandset
## Somebody's saying something on the line.
var speaking := false
var ringing := false

var _floor: FoundryFloor
var _you: CharacterModel
var _pose: OpeningPose
var _rake: Node3D
var _sparks: CPUParticles3D
var _scraped := 0
var _head := Vector3.INF
var _shift: OpeningShift
var _held := Transform3D.IDENTITY


func _make_air() -> void:
	super()
	environment.background_color = WARM * 0.35
	environment.ambient_light_color = Color(0.62, 0.46, 0.34)
	environment.ambient_light_energy = 0.6
	environment.fog_light_color = WARM
	environment.fog_density = 0.011
	environment.glow_intensity = 0.55
	environment.tonemap_exposure = 1.5


func _build() -> void:
	_floor = FoundryFloor.new()
	add_child(_floor)
	for child in _floor.get_children():
		if child is CanvasLayer:
			child.queue_free()
	_floor.ladle.transform = _floor.skim.transform * Transform3D(Basis.IDENTITY, Vector3(0.0, FoundryLadle.FLOOR_Y, 0.0))
	_floor.ladle.level = 0.92
	_floor.ladle.hooked = false
	# Turned down further than for the job itself: the camera's right on top of it.
	_floor.ladle._skin.set_shader_parameter("glare", 0.24)
	_floor.skim.lay_slag()
	_floor._great_time = 6.4
	_shift = OpeningShift.new(_floor)
	add_child(_shift)
	var step := MeshBatch.new()
	step.box(MegablockKit.metal_panel(Color(0.2, 0.18, 0.17)), Vector3(1.3, 0.04, 0.95), Transform3D(Basis.IDENTITY, Vector3(0.0, STEP - 0.02, 2.05)), false)
	step.box(MegablockKit.metal_panel(Color(0.25, 0.22, 0.2)), Vector3(1.26, STEP - 0.05, 0.9), Transform3D(Basis.IDENTITY, Vector3(0.0, STEP / 2.0 - 0.03, 2.05)), false)
	step.build(_floor.skim, "Step", false)
	_you = survivor(_floor.skim, Vector3(0.0, STEP, 2.02), 0.0)
	NpcGear.attach(_you.get_skeleton(), "apron", Color(0.28, 0.18, 0.11))
	_pose = OpeningPose.new()
	_pose.character = _you
	_pose.lean = 0.16
	_you.get_skeleton().add_child(_pose)
	_build_rake()
	# What the big furnaces throw up out of the pit.
	lamp(self, Vector3(-3.0, 1.0, -39.0), Color(1.0, 0.42, 0.12), 9.0, 30.0)
	lamp(self, Vector3(7.0, 0.0, -38.0), Color(1.0, 0.5, 0.18), 6.0, 24.0)
	handset = OpeningHandset.new()
	add_child(handset)
	handset.visible = false


## You, as you are in the game.
static func survivor(parent: Node3D, pos: Vector3, facing_deg: float) -> CharacterModel:
	var model := CharacterModel.new()
	model.model_path = "res://assets/characters/player.glb"
	model.extra_clips_path = Npc.CLIPS_PATH
	model.always_smooth = true
	model.position = pos
	parent.add_child(model)
	model.rotation_degrees.y = facing_deg
	return model


func _build_rake() -> void:
	_rake = Node3D.new()
	add_child(_rake)
	var iron := MegablockKit.metal_panel(Color(0.42, 0.38, 0.35))
	var batch := MeshBatch.new()
	batch.rod(iron, 0.017, Vector3.ZERO, Vector3(0.0, 0.0, 2.7), true)
	batch.bevel_box(iron, Vector3(0.36, 0.14, 0.035), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.0)), 0.01, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.33, 0.06), 2.2), Vector3(0.35, 0.05, 0.037), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.07, 0.0)), false)
	batch.build(_rake, "Rake", false)
	pin(_rake)
	_sparks = FoundryKit.sparks(26, Vector3.UP, 1.7)
	_sparks.scale_amount_min = 0.08
	_sparks.scale_amount_max = 0.3
	_rake.add_child(_sparks)


func _film(along: float, delta: float) -> void:
	var shot := int(along)
	var part := along - shot
	var skim := _floor.skim
	var frame := skim.global_transform
	if _cut_to(shot):
		handset.visible = shot >= 3
		_sparks.emitting = shot < 3
		_you.use_clip("idle", "Idle")
		environment.tonemap_exposure = [1.5, 1.35, 1.4, 1.2, 1.05][shot]
	_you.update_locomotion(0.0, true, 6.5)
	_shift.work(time, delta)
	if shot < 3:
		_work(frame, delta)
	else:
		_answer(frame, shot, part)
	handset.loud = move_toward(handset.loud, 1.0 if speaking else 0.0, delta * 7.0)
	var drift := Vector3(sin(time * 0.7), sin(time * 1.1 + 1.0), sin(time * 0.6 + 2.0))
	match shot:
		0:
			# Down out of the roof, over everybody's heads.
			var on := smoothstep(0.0, 1.0, part) * 0.6 + part * 0.4
			camera.fov = 50.0
			camera.position = Vector3(4.7, 5.6, -13.4).lerp(Vector3(0.9, 2.2, -17.2), on)
			camera.look_at(Vector3(-0.8, 0.9, -28.0).lerp(Vector3(-1.9, 1.7, -28.0), on))
		1:
			# Along the moulds, with the stream coming down.
			camera.fov = 40.0
			camera.position = Vector3(lerpf(11.3, 10.9, part), lerpf(2.5, 2.1, part), lerpf(-17.9, -18.9, part)) + drift * 0.01
			camera.look_at(Vector3(8.5, 1.45, -21.5))
		2:
			camera.fov = 36.0
			camera.position = frame * (Vector3(lerpf(0.75, 0.35, part), lerpf(1.72, 1.66, part), -1.35) + drift * 0.008)
			camera.look_at(frame * Vector3(0.0, 1.38, 1.4))
		3:
			# Where it's about to be: it isn't put there till the hand is.
			var face := _held
			camera.fov = 42.0
			camera.position = face * Vector3(lerpf(0.10, 0.06, part), lerpf(0.055, 0.03, part), lerpf(0.27, 0.225, part)) + drift * 0.0015
			camera.look_at(face * Vector3(0.004, 0.008, 0.0), face.basis.y)
		4:
			camera.fov = 30.0
			var head := _pose.mouth + Vector3(0.0, 0.06, 0.0)
			_head = head if _head == Vector3.INF else _head.lerp(head, 1.0 - exp(-delta * 3.0))
			camera.position = _head + frame.basis * Vector3(lerpf(-0.62, -0.46, part), -0.06, lerpf(-1.05, -0.92, part)) + drift * 0.004
			camera.look_at(_head + frame.basis * Vector3(0.05, -0.07, 0.0))


## Dragging the slag to the lip, and round behind it again.
func _work(frame: Transform3D, delta: float) -> void:
	var stroke := fmod(time * 0.42, 1.0)
	var pull := smoothstep(0.0, 0.62, stroke)
	var back := smoothstep(0.68, 1.0, stroke)
	var still := smoothstep(OpeningScript.RINGS + 0.2, OpeningScript.RINGS + 0.7, time)
	var across := lerpf(-0.42 + 0.72 * pull - 0.72 * back, 0.0, still)
	var up := 0.16 * sin(back * PI) * (1.0 - still)
	var tip := Vector3(across, _floor.skim.surface() + 0.05 + up, 0.16)
	var rear := Vector3(-across * 0.1 + 0.2, 1.36 + STEP + up * 0.2, 1.93)
	var pole := (rear - tip).normalized()
	_rake.global_transform = frame * Transform3D(Basis.looking_at(-pole, Vector3.UP), tip)
	_sparks.emitting = still < 0.5 and pull > 0.05 and stroke < 0.62
	# What it's up against goes with it.
	if _sparks.emitting:
		_floor.skim.rake = Vector2(tip.x, tip.z)
		_floor.skim._push()
	_floor.skim._settle()
	_floor.skim._place_crusts(delta)
	var count := int(time * 0.42)
	if count != _scraped and still <= 0.0:
		_scraped = count
		FoundryKit.play(_floor.skim, "scrape_%d" % (count % 3 + 1), tip, -4.0)
	var front := rear - pole * 0.44
	_pose.right_at = frame * rear
	_pose.left_at = frame * front
	_pose.right_way = frame.basis * -pole
	_pose.left_way = frame.basis * -pole
	_pose.right_fingers = frame.basis * Vector3(-0.8, 0.5, -0.3)
	_pose.left_fingers = frame.basis * Vector3(0.8, 0.55, -0.2)
	_pose.lean = 0.14 + 0.05 * sin(stroke * TAU)
	_you.look_at_point(frame * (tip if still < 0.5 else Vector3(0.35, 1.0, 1.5)))


## The rake's left on the ladle, and the handset's up.
func _answer(frame: Transform3D, shot: int, part: float) -> void:
	_rake.global_transform = frame * Transform3D(Basis.looking_at(Vector3(-0.12, -0.42, -1.0), Vector3.UP), Vector3(0.52, _floor.skim.surface() + 0.1, 0.1))
	_pose.left_at = Vector3.INF
	_pose.lean = 0.02
	_pose.bow = 0.16 if shot == 3 else lerpf(0.2, 0.05, smoothstep(0.55, 0.95, part))
	_pose.take(handset)
	var breath := 0.006 * sin(time * 1.6)
	var at := frame * Vector3(0.05, 1.34 + STEP + breath, 1.57)
	# Tipped back, to face the face.
	var to := (frame.basis * Vector3(-0.06, 0.62, 0.78)).normalized()
	_pose.cradle(at, to)
	_held = Transform3D(Basis(_pose.handset_up.cross(to), _pose.handset_up, to), at)
	_you.look_at_point(at)

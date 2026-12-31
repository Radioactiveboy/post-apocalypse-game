class_name NewsTv
extends Node3D
## A television, or a wall of them, showing the Administration's newsreel
## (NewsReel). They're all on the one channel (NewsStation), which draws the
## picture once for all of them; every set shows it, or a part of it, through
## a different fault (news_tv.gdshader). The sound comes from this node.
##
## For one set anywhere, NewsTv.put(). For more, add this and use set_at().

const SHADER: Shader = preload("res://shaders/news_tv.gdshader")
## Beyond this nobody's watching.
const SEEN := 24.0
const REACH := 12.0
const WHOLE := Rect2(0.0, 0.0, 1.0, 1.0)
## The picture with its sides off, for a set that isn't wide.
const SQUARE := Rect2(0.06, 0.0, 0.88, 1.0)

## No sound, for a shop that's shut. The picture carries on.
var muted := false:
	set(to):
		muted = to
		if voice:
			voice.volume_db = -80.0 if to else loudness
## Set before it's added.
var loudness := -7.0
var reach := REACH

var voice: AudioStreamPlayer3D
var station: NewsStation
var reel: NewsReel:
	get:
		return station.reel

var _count := 0
var _near := false
var _glass: ShaderMaterial
var _screens: Array[VisibleOnScreenNotifier3D] = []


## One set in `parent`, facing +Z of `xform`, its screen `size` across and
## centred there, hung on poles from a ceiling at `ceiling`. Heard for `heard`
## metres.
static func put(parent: Node3D, xform: Transform3D, ceiling: float, size: Vector2, fault := "", deep := 0.36, loud := -13.0, heard := 7.0) -> NewsTv:
	var tv := NewsTv.new()
	tv.name = "NewsTv"
	tv.loudness = loud
	tv.reach = heard
	tv.transform = xform
	parent.add_child(tv, true)
	var batch := MeshBatch.new()
	tv.set_at(batch, Transform3D.IDENTITY, size, fault, WHOLE if size.x / size.y > 1.6 else SQUARE, deep, tv)
	# A cage under and behind it, and its poles, which hang straight however it's turned.
	var iron := FurnitureKit.black_iron()
	var back := -0.07 - deep * 0.25
	batch.box(iron, Vector3(size.x + 0.2, 0.03, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, -size.y / 2.0 - 0.09, back)), false)
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * (size.x / 2.0 + 0.1), -size.y / 2.0 - 0.09, back)
		var head := Vector3(foot.x, size.y / 2.0 + 0.09, back)
		batch.rod(iron, 0.014, foot, head)
		var top := xform * head
		top.y = ceiling
		batch.rod(iron, 0.014, head, xform.affine_inverse() * top)
	batch.build(tv, "Set", false)
	return tv


func _ready() -> void:
	voice = WorldSounds.emitter(self, loudness, 0.0, reach)
	voice.unit_size = reach / 3.0


func _enter_tree() -> void:
	station = NewsStation.tune(self)


func _exit_tree() -> void:
	_near = false
	if is_instance_valid(station):
		station.leave(self)


## What the station's just started saying, from here.
func speak() -> void:
	if _near:
		_join()


## Whether there's anybody near enough to watch. The station asks, and the
## sound stops and starts to suit.
func tend(camera: Camera3D) -> bool:
	var near := camera != null and _has_power() and is_visible_in_tree() and camera.global_position.distance_squared_to(global_position) < SEEN * SEEN
	if near != _near:
		_near = near
		if near:
			_join()
		else:
			voice.stop()
	return near


## Picks up what's being said, wherever it's got to.
func _join() -> void:
	voice.stream = station.clip
	if station.clip and reel.time < station.clip.get_length():
		voice.play(reel.time)


## How far through the station's clip its sound has got, or -1 if it's quiet.
func said() -> float:
	return voice.get_playback_position() if voice.playing and voice.stream == station.clip else -1.0


func _has_power() -> bool:
	return _glass == null or float(_glass.get_shader_parameter("energy")) > 0.05


## Whether any of its screens are in front of the camera.
func in_view() -> bool:
	return _screens.any(func(screen: VisibleOnScreenNotifier3D) -> bool: return screen.is_on_screen())


## A set facing +Z of `xform`, its screen `size` across and centred there.
## `fault` is one of FAULTS; `part` is how much of the picture it shows.
## Built into `batch`, which must be built under `under`: this node's parent
## unless you say.
func set_at(batch: MeshBatch, xform: Transform3D, size: Vector2, fault := "", part := WHOLE, deep := 0.4, under: Node3D = null) -> void:
	_count += 1
	var shell := FurnitureKit.paint([Color(0.16, 0.16, 0.17), Color(0.22, 0.19, 0.15), Color(0.12, 0.15, 0.17), Color(0.24, 0.22, 0.2)][_count % 4])
	var rim := minf(size.x, size.y) * 0.1 + 0.015
	var at := func(x: float, y: float, z: float) -> Transform3D: return xform * Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.bevel_box(shell, Vector3(size.x + rim * 2.0, size.y + rim * 2.0, 0.07), at.call(0.0, 0.0, -0.045), 0.018, false)
	if deep > 0.15:
		# The tube goes back a good way, narrowing.
		batch.bevel_box(shell, Vector3(size.x + rim, size.y + rim, deep * 0.5), at.call(0.0, 0.0, -0.07 - deep * 0.25), 0.03, false)
		batch.bevel_box(NewsKit.casing(), Vector3(size.x * 0.6, size.y * 0.6, deep * 0.5), at.call(0.0, 0.0, -0.07 - deep * 0.7), 0.03, false)
	batch.box(MegablockKit.flat(Color(0.008, 0.01, 0.012), 0.2), Vector3(size.x + 0.02, size.y + 0.02, 0.004), at.call(0.0, 0.0, -0.01), false)
	for k in 2:
		batch.cylinder(FurnitureKit.bright_metal(), rim * 0.2, 0.014, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(size.x * (0.32 + k * 0.1), -size.y / 2.0 - rim * 0.5, -0.004)), true, false, 8)
	batch.box(MegablockKit.glow(NewsKit.HOT if fault != "dead" else Color(0.05, 0.02, 0.02), 2.0), Vector3(0.012, 0.012, 0.004), at.call(-size.x * 0.42, -size.y / 2.0 - rim * 0.5, -0.008), false)
	if fault == "dead":
		return
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("reel", station.picture())
	material.set_shader_parameter("part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
	material.set_shader_parameter("seed", _count * 3.7)
	# Said outright, so that a power cut can find it (PowerCut).
	material.set_shader_parameter("energy", 1.2)
	_glass = material
	match fault:
		"teal", "amber":
			material.set_shader_parameter("mono", 1.0)
			material.set_shader_parameter("phosphor", NewsKit.TEAL if fault == "teal" else NewsKit.AMBER)
		"slip":
			material.set_shader_parameter("slip", 1.0)
		"snow":
			material.set_shader_parameter("snow", 0.55)
	var screen := MeshInstance3D.new()
	screen.name = "Screen%d" % _count
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	screen.mesh = quad
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(under if under else get_parent()).add_child(screen)
	screen.transform = xform
	var notifier := VisibleOnScreenNotifier3D.new()
	notifier.aabb = AABB(Vector3(-size.x / 2.0, -size.y / 2.0, -0.05), Vector3(size.x, size.y, 0.1))
	screen.add_child(notifier)
	_screens.append(notifier)

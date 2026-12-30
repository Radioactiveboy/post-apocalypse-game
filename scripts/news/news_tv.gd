class_name NewsTv
extends Node3D
## The televisions at the Kawaraban, all showing the Administration's newsreel
## (NewsReel). It's drawn once, into one small picture, a few times a second
## and only while there's somebody near enough to watch; every set shows that
## picture, or a part of it, through a different fault (news_tv.gdshader).
##
## Add sets with set_at(), then play() an edition's bulletin. The sound comes
## from this node.

const SHADER: Shader = preload("res://shaders/news_tv.gdshader")
const FRAMES := 14.0
## Beyond this nobody's watching, and it isn't drawn.
const SEEN := 24.0
const REACH := 12.0
const WHOLE := Rect2(0.0, 0.0, 1.0, 1.0)

## Quiet when the shop's shut. The picture carries on.
var muted := false:
	set(to):
		muted = to
		if voice:
			voice.volume_db = -80.0 if to else -7.0

var reel: NewsReel
var voice: AudioStreamPlayer3D

var _view: SubViewport
var _wait := 0.0
var _behind := 0.0
var _count := 0


func _ready() -> void:
	_view = SubViewport.new()
	_view.name = "Picture"
	_view.size = Vector2i(NewsReel.SIZE)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	reel = NewsReel.new()
	_view.add_child(reel)
	voice = WorldSounds.emitter(self, -7.0, 0.0, REACH)
	reel.spoken.connect(_speak)


## Plays the bulletin for `edition` of the Tile, if it isn't already.
func play(edition: Dictionary) -> void:
	reel.start(edition)


func _speak(clip: AudioStream) -> void:
	voice.stream = clip
	voice.play()


func _process(delta: float) -> void:
	_behind += delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0 / FRAMES
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_squared_to(global_position) > SEEN * SEEN:
		_behind = 0.0
		if voice.playing:
			voice.stream_paused = true
		return
	voice.stream_paused = false
	reel.advance(_behind)
	_behind = 0.0
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


## A set facing +Z of `xform`, its screen `size` across and centred there.
## `fault` is one of FAULTS; `part` is how much of the picture it shows.
## Built into `batch`, which must be built under this node's parent.
func set_at(batch: MeshBatch, xform: Transform3D, size: Vector2, fault := "", part := WHOLE, deep := 0.4) -> void:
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
	material.set_shader_parameter("reel", _view.get_texture())
	material.set_shader_parameter("part", Vector4(part.position.x, part.position.y, part.size.x, part.size.y))
	material.set_shader_parameter("seed", _count * 3.7)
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
	get_parent().add_child(screen)
	screen.transform = xform

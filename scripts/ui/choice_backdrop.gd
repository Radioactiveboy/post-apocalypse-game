class_name ChoiceBackdrop
extends Control
## The picture behind a choice that weighs on you: what comes of whichever
## option you're looking at, filling the screen, graded by which way it tips
## the scales. Cold and grey with ash coming down for something you'll answer
## for, warm with embers going up for something you won't.
##
## Put it behind whatever the choice is made on and call show_choice() as the
## player moves from one option to the next. The pictures are
## assets/ui/choices/<quest>_<option>.jpg, taken in the game by
## tools/ui/choice_shots.gd. With no picture of an option it shows nothing,
## so a choice doesn't have to have one.

const PICTURES := "res://assets/ui/choices/%s.jpg"
const FADE := 0.55
const MOTES := 54

## How dark it's kept under the words, from the left, the right and the
## bottom (0 to 1).
var shade := Vector3(0.0, 0.0, 0.75)

var _old: TextureRect
var _new: TextureRect
var _shown := ""
var _fade := 1.0
var _clock := 0.0
## -1 for the worst thing you could do, 1 for the best.
var _weighs := 0.0
var _tilt := 0.0
var _lean := Vector2.ZERO
var _motes: Control
var _title := ""
var _words := ""
var _said := 0.0


func _init() -> void:
	name = "ChoiceBackdrop"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	_old = _picture()
	_new = _picture()
	_motes = Control.new()
	_motes.name = "Motes"
	_motes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_motes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motes.draw.connect(_draw_over)
	add_child(_motes)


static func has_picture(id: String) -> bool:
	return ResourceLoader.exists(PICTURES % id)


## Fades to the picture of `id`. `weighs` is which way it tips the scales, -1
## to 1.
func show_choice(id: String, weighs: float) -> void:
	_weighs = clampf(weighs, -1.0, 1.0)
	if id == _shown:
		return
	_shown = id
	_old.texture = _new.texture
	_old.material = _new.material
	_new.texture = load(PICTURES % id) if has_picture(id) else null
	_new.material = _grade()
	_fade = 0.0
	if _old.texture == null:
		_tilt = _weighs


## Words of its own, low on the left: for a picture with nothing in front.
func say(title: String, words: String) -> void:
	_title = title
	_words = words
	_said = 0.0


func _process(delta: float) -> void:
	_clock += delta
	_said += delta
	_fade = move_toward(_fade, 1.0, delta / FADE)
	_tilt = lerpf(_tilt, _weighs, 1.0 - exp(-3.0 * delta))
	# It leans after the mouse, and breathes, so it's a place and not a poster.
	var want := Vector2.ZERO
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and size.x > 0.0:
		want = (get_local_mouse_position() / size - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_lean = _lean.lerp(want + Vector2(sin(_clock * 0.23), cos(_clock * 0.19)) * 0.2, 1.0 - exp(-2.5 * delta))
	_old.modulate.a = 1.0
	_new.modulate.a = smoothstep(0.0, 1.0, _fade)
	for picture: TextureRect in [_old, _new]:
		if picture.material:
			var grade := picture.material as ShaderMaterial
			grade.set_shader_parameter("lean", _lean)
			grade.set_shader_parameter("clock", _clock)
			grade.set_shader_parameter("weighs", _tilt)
			grade.set_shader_parameter("shade", shade)
			grade.set_shader_parameter("screen", size)
	_motes.queue_redraw()


func _picture() -> TextureRect:
	var picture := TextureRect.new()
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	return picture


func _grade() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://scripts/ui/choice_backdrop.gdshader")
	return material


## Ash coming down, or embers going up, nearer than the picture.
func _draw_over() -> void:
	if _new.texture == null and _old.texture == null:
		return
	var good := _tilt > 0.0
	for n in MOTES:
		var near := 0.35 + 0.65 * fposmod(n * 0.37, 1.0)
		var drift := _clock * (16.0 + 30.0 * near) * (-1.0 if good else 1.0)
		var at := Vector2(
			fposmod(n * 211.7 + sin(_clock * 0.5 + n) * 26.0 * near - _lean.x * 90.0 * near, size.x + 40.0) - 20.0,
			fposmod(n * 97.3 + drift - _lean.y * 60.0 * near, size.y + 40.0) - 20.0)
		var tone := Color(1.0, 0.62, 0.24) if good else Color(0.72, 0.78, 0.84)
		tone.a = absf(_tilt) * (0.16 + 0.4 * near) * (0.6 + 0.4 * sin(_clock * 2.0 + n * 1.7))
		_motes.draw_circle(at, 0.8 + 1.9 * near, tone)
	if _title == "":
		return
	var bold := MenuStyle.font(900, 2)
	var plain := MenuStyle.font(500, 0)
	var come := smoothstep(0.5, 1.3, _said)
	var left := 72.0
	var wide := minf(size.x - 144.0, 760.0)
	var low := size.y - 84.0 - plain.get_multiline_string_size(_words, HORIZONTAL_ALIGNMENT_LEFT, wide, 19).y
	_motes.draw_rect(Rect2(left - 22.0, low - 42.0, 3.0, size.y - 84.0 - low + 48.0), Color(1.0, 0.42, 0.22, come))
	_motes.draw_string(bold, Vector2(left, low - 22.0), _title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1.0, 0.92, 0.84, come))
	_motes.draw_multiline_string(plain, Vector2(left, low + plain.get_ascent(19)), _words, HORIZONTAL_ALIGNMENT_LEFT, wide, 19, -1, Color(0.9, 0.92, 0.9, smoothstep(0.9, 1.8, _said)))

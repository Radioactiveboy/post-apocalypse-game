class_name OverheardLines
extends CanvasLayer
## What people nearby say when nobody's talking to them: call-outs, gossip,
## a thug's taunts. Shown as film-style captions low in the middle of the
## screen, the speaker's name in their faction's colour, so nothing hangs in
## the world over anyone's head. (Real conversations have the DialogueBox.)
##
## Call hear(); it makes the layer the first time it's needed. Captions fade
## with distance, and carry a chevron to one side when the speaker is out of
## view. Nameplates marks whoever is speaking on their nameplate.

const GROUP := "overheard_lines"
## Captions at once; the oldest makes way.
const MAX_LINES := 3
## Lines are caught inside this many metres, and fade beyond NEAR to FAR_ALPHA.
const HEARING := 16.0
const NEAR := 5.0
const FAR_ALPHA := 0.6
## A floor up or down is further away than it measures.
const FLOOR_WEIGHT := 2.5
## Long enough to read: a moment to notice it, then so many letters a second.
const NOTICE_TIME := 1.2
const READ_SPEED := 17.0
const FADE_IN := 0.18
const FADE_OUT := 0.45
const BOTTOM_MARGIN := 44.0
const GAP := 4.0
const MAX_TEXT_WIDTH := 560.0
const TEXT_SIZE := 17
const NAME_SIZE := 12

## Newest last.
var _lines: Array[Caption] = []
var _root: Control
var _player: Node3D


## `speaker` says `text` out loud. Replaces whatever they were saying.
static func hear(speaker: Node3D, text: String, seconds: float) -> void:
	if text == "" or not speaker.is_inside_tree():
		return
	var tree := speaker.get_tree()
	var layer := tree.get_first_node_in_group(GROUP) as OverheardLines
	if layer == null:
		if tree.current_scene == null:
			return
		layer = OverheardLines.new()
		layer.name = "OverheardLines"
		tree.current_scene.add_child(layer)
	layer._add(speaker, text, seconds)


## Is this person's line on screen now?
static func is_speaking(speaker: Node3D) -> bool:
	var layer := speaker.get_tree().get_first_node_in_group(GROUP) as OverheardLines
	if layer == null:
		return false
	for line in layer._lines:
		if line.speaker == speaker and line.time_left > 0.0:
			return true
	return false


func _ready() -> void:
	add_to_group(GROUP)
	# Over the nameplates; under every menu, the dialogue box and loading screens.
	layer = 1
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)


func _add(speaker: Node3D, text: String, seconds: float) -> void:
	if not speaker.is_visible_in_tree() or _distance(speaker) > HEARING:
		return
	var info: Dictionary = speaker.call("nameplate_info") if speaker.has_method("nameplate_info") else {}
	for old in _lines:
		if old.speaker == speaker:
			old.time_left = 0.0
	var line := Caption.new()
	line.speaker = speaker
	line.time_left = maxf(seconds, NOTICE_TIME + text.length() / READ_SPEED)
	line.build(String(info.get("title", "")), Nameplate.FACTIONS[info.get("faction", "")]["color"], text)
	_root.add_child(line)
	_lines.append(line)
	var speaking := _lines.filter(func(l: Caption) -> bool: return l.time_left > 0.0)
	if speaking.size() > MAX_LINES:
		speaking[0].time_left = 0.0


func _process(delta: float) -> void:
	var box := get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox
	_root.visible = box == null or not box.is_open()
	var view := _root.size
	# Above whatever the game has to say (Notices).
	var bottom := view.y - BOTTOM_MARGIN - Notices.room_taken(get_tree())
	for i in range(_lines.size() - 1, -1, -1):
		var line := _lines[i]
		if not is_instance_valid(line.speaker) or not line.speaker.is_visible_in_tree():
			line.time_left = 0.0
		line.time_left = maxf(line.time_left - delta, 0.0)
		var talking := line.time_left > 0.0
		line.shown = move_toward(line.shown, 1.0 if talking else 0.0, delta / (FADE_IN if talking else FADE_OUT))
		if line.shown <= 0.0 and not talking:
			_lines.remove_at(i)
			line.queue_free()
			continue
		if talking:
			var far := clampf((_distance(line.speaker) - NEAR) / (HEARING - NEAR), 0.0, 1.0)
			line.loudness = lerpf(1.0, FAR_ALPHA, far)
			line.side = _side_of(line.speaker)
		line.modulate.a = line.shown * line.loudness
		# Newest at the bottom; the ones above ease up to make room, and a
		# line that's done gives its room up as it goes.
		var top := bottom - line.size.y
		if line.at == INF:
			line.at = top + 10.0
		line.at = lerpf(line.at, top, 1.0 - exp(-14.0 * delta))
		line.position = Vector2((view.x - line.size.x) / 2.0, line.at).round()
		bottom -= (line.size.y + GAP) * (1.0 if talking else line.shown)


func _distance(speaker: Node3D) -> float:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
		if _player == null:
			return 0.0
	var offset := speaker.global_position - _player.global_position
	offset.y *= FLOOR_WEIGHT
	return offset.length()


## -1 or 1 when they're out of view to the left or right, 0 when in view.
func _side_of(speaker: Node3D) -> int:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return 0
	var head := speaker.global_position + Vector3.UP * 1.5
	if not camera.is_position_behind(head):
		var x := camera.unproject_position(head).x
		if x >= 0.0 and x <= get_viewport().get_visible_rect().size.x:
			return 0
	return 1 if camera.global_basis.x.dot(head - camera.global_position) >= 0.0 else -1


## One line: name and words on a dark band that fades out at both ends.
class Caption:
	extends Control

	const PAD := Vector2(64.0, 5.0)
	const NAME_GAP := 12.0

	var speaker: Node3D
	var time_left := 0.0
	var shown := 0.0
	var loudness := 1.0
	var at := INF
	var side := 0:
		set(value):
			if value != side:
				side = value
				queue_redraw()

	var _color := Color.WHITE

	func build(who: String, color: Color, text: String) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_color = color.lightened(0.15)
		modulate.a = 0.0
		var x := PAD.x
		var words := UiStyle.label(text, TEXT_SIZE, UiStyle.TEXT.lerp(Color.WHITE, 0.35))
		_outline(words)
		var font := words.get_theme_font("font")
		var line_height := font.get_height(TEXT_SIZE)
		if who != "":
			var label := MenuStyle.label(who.to_upper(), NAME_SIZE, _color, 750, 2)
			_outline(label)
			var name_font := label.get_theme_font("font")
			add_child(label)
			# On the words' baseline.
			label.position = Vector2(x, PAD.y + font.get_ascent(TEXT_SIZE) - name_font.get_ascent(NAME_SIZE))
			x += name_font.get_string_size(who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x + NAME_GAP
		var width := ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_SIZE).x) + 2.0
		var height := line_height
		if width > MAX_TEXT_WIDTH:
			width = MAX_TEXT_WIDTH
			words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			height = font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, TEXT_SIZE).y + 6.0
		add_child(words)
		words.position = Vector2(x, PAD.y)
		words.size = Vector2(width, height)
		size = Vector2(x + width + PAD.x, height + PAD.y * 2.0)

	func _outline(label: Label) -> void:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.75))
		label.add_theme_constant_override("outline_size", 4)

	func _draw() -> void:
		var dark := Color(0.02, 0.02, 0.025, 0.62)
		var none := Color(dark, 0.0)
		var stops: Array[float] = [0.0, PAD.x, size.x - PAD.x, size.x]
		var shades: Array[Color] = [none, dark, dark, none]
		for i in 3:
			draw_polygon(PackedVector2Array([
				Vector2(stops[i], 0.0), Vector2(stops[i + 1], 0.0), Vector2(stops[i + 1], size.y), Vector2(stops[i], size.y),
			]), PackedColorArray([shades[i], shades[i + 1], shades[i + 1], shades[i]]))
		if side == 0:
			return
		# They're off to this side.
		var tip := Vector2(PAD.x - 26.0 if side < 0 else size.x - PAD.x + 26.0, size.y / 2.0)
		for k in 2:
			var point := tip - Vector2(side * k * 7.0, 0.0)
			draw_polyline(PackedVector2Array([point + Vector2(-side * 6.0, -6.0), point, point + Vector2(-side * 6.0, 6.0)]), Color(_color, 1.0 - k * 0.45), 2.0, true)

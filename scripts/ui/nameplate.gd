class_name Nameplate
extends Control
## One person's holographic ID tag, as the survivor's bio-monitor reads it off
## them: hung over their head by Nameplates, in the HUD's gunmetal and
## Orbitron, tinted with the colour of whoever they answer to.
##
## Two forms of the same plate:
##   the tag    an emblem, a name and what they do, for anyone you walk up to.
##   the threat a bigger armoured plate with a segmented health bar and a
##              their level and a danger rating in skulls, for anyone fighting
##              you.
## The name decodes out of garbled glyphs when the plate appears and again when
## you learn who somebody is. Blows tear the plate into its colour channels;
## a kill flatlines it, then it collapses like a dying screen.
##
## Drawn with its origin at the tip of the pointer, just over the head.
## Nameplates calls show_info() and sets the position.

const TAG_HEIGHT := 30.0
const THREAT_HEIGHT := 40.0
const TAG_MIN_WIDTH := 100.0
const THREAT_MIN_WIDTH := 184.0
## From the bottom of the plate down to the tip of the pointer.
const POINTER := 10.0
const SEGMENTS := 15
const SEGMENT_GAP := 2.0
const SEGMENT_SLANT := 3.0
const BAR_HEIGHT := 6.0
const MAX_THREAT := 5
## Seconds for the plate to unfold, and for its name to decode.
const OPEN_TIME := 0.28
const DECODE_TIME := 0.45
## The pale trail behind a blow waits, then drains (share of the bar a second).
const GHOST_HOLD := 0.4
const GHOST_DRAIN := 0.6
const HIT_TIME := 0.32
## How long a kill shows FLATLINE, and how long the plate then takes to die.
const FLATLINE_TIME := 1.5
const COLLAPSE_TIME := 0.35
const LOW := 0.3

const HEALTH := Color(0.93, 0.17, 0.15)
const HEALTH_EMPTY := Color(0.24, 0.05, 0.05, 0.9)
const GHOST := Color(1.0, 0.86, 0.62)
const GARBLE := "#%&/<>=+*0123456789XZKVΔΛΞ"

## Who people answer to: plate colour, and a name for the small line of a tag.
## "" is nobody in particular.
const FACTIONS := {
	"": {"color": Color(0.72, 0.74, 0.78), "name": "Unaligned"},
	"heights_dwellers": {"color": Color(0.36, 0.8, 0.76), "name": "Heights dweller"},
	"kronos_kings": {"color": Color(1.0, 0.64, 0.2), "name": "Kronos Kings"},
	"jakobs_boyz": {"color": Color(0.36, 0.86, 0.68), "name": "Jakob's Boyz"},
	"local_thugs": {"color": Color(0.95, 0.34, 0.27), "name": "Local thugs"},
	"wesland": {"color": Color(1.0, 0.45, 0.16), "name": "Wesland security"},
	"morami": {"color": Color(0.3, 1.0, 0.78), "name": "Morami Corporation"},
	"dagbore": {"color": Color(0.90, 0.62, 0.32), "name": "Dagbore Industries"},
	"drax": {"color": Color(0.78, 0.96, 0.2), "name": "Drax Industries"},
	"vermin": {"color": Color(0.74, 0.72, 0.42), "name": "Vermin"},
	"recyclers": {"color": Color(0.66, 0.82, 0.34), "name": "Recycler crew"},
}

## The space the plate takes up round its origin, for keeping plates apart.
var bounds := Rect2()
## Pointing off screen: the direction to them, or ZERO when they're in view.
var off_screen := Vector2.ZERO
## Saying something (OverheardLines): a little voice meter runs on the plate.
var speaking := false

var _title := ""
var _detail := ""
var _faction := ""
var _color := Color.WHITE
var _threat := 0
var _level := 0
var _fighting := false
var _down := false
var _focused := false

var _wanted := false
var _open := 0.0
## 0 a tag, 1 a full threat plate.
var _form := 0.0
var _decode := 0.0
var _time := 0.0
var _hit := 0.0
var _fraction := 1.0
var _ghost := 1.0
var _ghost_hold := 0.0
var _down_time := 0.0
var _focus := 0.0
var _voice := 0.0
var _tag_width := TAG_MIN_WIDTH
var _threat_width := THREAT_MIN_WIDTH


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time = randf() * 10.0


## What the plate says, from a target's nameplate_info() (see Nameplates).
func show_info(info: Dictionary, focused: bool) -> void:
	var title := String(info["title"]).to_upper()
	if title != _title:
		_title = title
		_decode = 0.0
	_faction = info.get("faction", "")
	_color = FACTIONS[_faction]["color"]
	_detail = String(info.get("detail", "")).to_upper()
	_threat = info.get("threat", 0)
	_level = info.get("level", 0)
	_focused = focused
	_fighting = info.get("fighting", false)
	_down = info.get("down", false)
	var fraction: float = clampf(info.get("health", 1.0), 0.0, 1.0)
	if fraction < _fraction - 0.0001:
		_hit = 1.0
		_ghost_hold = GHOST_HOLD
	elif fraction > _fraction:
		_ghost = fraction
	_fraction = fraction
	_measure()


## Unfolds the plate, or folds it away.
func set_wanted(on: bool) -> void:
	if on and _open <= 0.0:
		_decode = 0.0
		_ghost = _fraction
		_hit = 0.0
		_down_time = 0.0
		_form = 1.0 if _fighting else 0.0
	_wanted = on


func is_gone() -> bool:
	return not _wanted and _open <= 0.0


## The kill has been shown for long enough.
func is_finished() -> bool:
	return _down_time >= FLATLINE_TIME + COLLAPSE_TIME


func _process(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, 1.0 if _wanted else 0.0, delta / OPEN_TIME)
	_form = move_toward(_form, 1.0 if _fighting or _down else 0.0, delta * 5.0)
	_focus = move_toward(_focus, 1.0 if _focused else 0.0, delta * 6.0)
	_voice = move_toward(_voice, 1.0 if speaking and not _down else 0.0, delta * 6.0)
	_decode = minf(_decode + delta / DECODE_TIME, 1.0)
	_hit = maxf(_hit - delta / HIT_TIME, 0.0)
	if _ghost_hold > 0.0:
		_ghost_hold -= delta
	else:
		_ghost = move_toward(_ghost, _fraction, delta * GHOST_DRAIN)
	_ghost = maxf(_ghost, _fraction)
	_down_time = _down_time + delta if _down else 0.0
	var plate := _plate_size()
	# The emblem cell sticks out past the left end.
	var cell := lerpf(5.0, 13.0, _form)
	bounds = Rect2(-plate.x / 2.0 - cell, -POINTER - plate.y, plate.x + cell, plate.y + POINTER)
	queue_redraw()


func _measure() -> void:
	var name_width := _title_font().get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var detail_width := _small_font().get_string_size(_detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	_tag_width = maxf(TAG_MIN_WIDTH, maxf(name_width, detail_width) + 52.0)
	var big_width := _title_font().get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	_threat_width = maxf(THREAT_MIN_WIDTH, big_width + 58.0)


func _plate_size() -> Vector2:
	var form := smoothstep(0.0, 1.0, _form)
	return Vector2(roundf(lerpf(_tag_width, _threat_width, form)), roundf(lerpf(TAG_HEIGHT, THREAT_HEIGHT, form)))


static func _title_font() -> Font:
	return MenuStyle.font(800, 2)


static func _small_font() -> Font:
	return MenuStyle.font(650, 2)


# --- Drawing --------------------------------------------------------------------

func _draw() -> void:
	if _open <= 0.0:
		return
	var open := ease(_open, 0.35)
	var plate := _plate_size()
	var collapse := clampf((_down_time - FLATLINE_TIME) / COLLAPSE_TIME, 0.0, 1.0)
	if collapse >= 1.0:
		return
	# Unfolds sideways from the middle; dies like an old screen, squashed to a
	# bright line that shrinks to a dot.
	var squash := Vector2(open, 1.0)
	if collapse > 0.0:
		squash = Vector2(1.0 - smoothstep(0.55, 1.0, collapse), maxf(1.0 - collapse * 2.0, 0.03))
	var shake := Vector2.ZERO
	if _hit > 0.0:
		shake = Vector2(sin(_time * 95.0), cos(_time * 71.0)) * 4.0 * _hit
	var middle := Vector2(0.0, -POINTER - plate.y / 2.0) + shake
	draw_set_transform(middle, 0.0, squash)
	var rect := Rect2(-plate / 2.0, plate)
	_draw_plate(rect, open)
	_draw_emblem_cell(rect, open)
	if open > 0.5:
		var fade := (open - 0.5) * 2.0
		_draw_words(rect, fade)
		if _voice > 0.0:
			_draw_voice(rect, fade * _voice)
		if _form > 0.6:
			_draw_bar(rect, fade * (_form - 0.6) / 0.4)
	if collapse > 0.0:
		draw_rect(rect, Color(1.0, 0.75, 0.7, 0.9 * collapse))
	draw_set_transform(Vector2.ZERO)
	if collapse <= 0.0:
		_draw_pointer(open)


## The accent: the faction's colour, washed red by a blow or a flatline.
func _accent() -> Color:
	var accent := _color
	if _down:
		accent = HEALTH
	return accent.lerp(Color(1.0, 0.9, 0.85), _hit * 0.7)


func _draw_plate(rect: Rect2, open: float) -> void:
	var accent := _accent()
	var cut := lerpf(6.0, 9.0, _form)
	var left := rect.position.x
	var right := rect.end.x
	var top := rect.position.y
	var bottom := rect.end.y
	# Dark glass, solid by the emblem and thinning out to the right.
	var glass := PackedVector2Array([
		Vector2(left + cut, top), Vector2(right - cut, top), Vector2(right, top + cut),
		Vector2(right, bottom), Vector2(left + cut, bottom), Vector2(left, bottom - cut), Vector2(left, top + cut),
	])
	var near := Color(0.02, 0.022, 0.028, lerpf(0.78, 0.88, _form) * open)
	var far := Color(near, lerpf(0.42, 0.72, _form) * open)
	draw_polygon(glass, PackedColorArray([near, far, far, far, near, near, near]))
	# A wash of the faction's colour rising off the bottom edge.
	var glow := Color(accent, (0.16 + 0.1 * _focus + 0.3 * _hit) * open)
	draw_polygon(PackedVector2Array([
		Vector2(left + cut, top + rect.size.y * 0.35), Vector2(right, top + rect.size.y * 0.35), Vector2(right, bottom), Vector2(left + cut, bottom),
	]), PackedColorArray([Color(accent, 0.0), Color(accent, 0.0), Color(accent, 0.0), glow]))
	# Projector scanlines, and a bright band that rolls up now and then.
	var y := top + 2.0
	while y < bottom - 1.0:
		draw_line(Vector2(left + cut, y), Vector2(right - 2.0, y), Color(0.0, 0.0, 0.0, 0.2 * open), 1.0)
		y += 3.0
	var roll := fmod(_time * 0.35, 1.6)
	if roll < 1.0:
		var at := lerpf(bottom - 5.0, top, roll)
		draw_rect(Rect2(left + cut, at, rect.size.x - cut - 2.0, 5.0), Color(accent.lightened(0.4), 0.09 * open))
	# Edges: a lit rail underneath that fades to the right, corner brackets.
	var edge := Color(accent, (0.8 + 0.2 * _focus) * open)
	var none := Color(accent, 0.12 * open)
	draw_polyline_colors(PackedVector2Array([Vector2(left + cut, bottom), Vector2(right, bottom)]), PackedColorArray([edge, none]), 2.0)
	draw_polyline_colors(PackedVector2Array([Vector2(left + cut, top), Vector2(right - cut, top)]), PackedColorArray([Color(edge, 0.55 * open), none]), 1.0)
	draw_polyline(PackedVector2Array([Vector2(right - cut - 10.0, top), Vector2(right - cut, top), Vector2(right, top + cut), Vector2(right, top + cut + 7.0)]), edge, 1.5)
	if _form > 0.5:
		# Hazard hatching off the corner: this one means you harm.
		for i in 4:
			var x := right - 8.0 - i * 7.0
			draw_line(Vector2(x, bottom + 5.0), Vector2(x + 5.0, bottom + 1.0), Color(accent, 0.75 * open * _form), 2.0)


## The hexagonal cell at the left end with the faction's mark in it.
func _draw_emblem_cell(rect: Rect2, open: float) -> void:
	var accent := _accent()
	var radius := lerpf(15.0, 23.0, _form)
	var centre := Vector2(rect.position.x + lerpf(11.0, 13.0, _form), rect.get_center().y)
	var hexagon := _hexagon(centre, radius)
	draw_colored_polygon(hexagon, Color(0.03, 0.032, 0.038, 0.96 * open))
	draw_colored_polygon(_hexagon(centre, radius - 3.0), Color(accent.darkened(0.72), 0.9 * open))
	hexagon.append(hexagon[0])
	draw_polyline(hexagon, Color(accent, open), 2.0, true)
	if _form > 0.5 and not _down:
		# A sweep hunting round the rim while they're after you.
		var start := _time * 2.6
		for k in 2:
			draw_arc(centre, radius + 3.0, start + k * PI, start + k * PI + 0.9, 12, Color(accent, 0.8 * _form * open), 2.0, true)
	var mark := Color(accent.lightened(0.3), open)
	if _down:
		_draw_skull(centre, radius * 0.5, mark)
	else:
		_draw_emblem(_faction, centre, radius * 0.52, mark)


func _draw_words(rect: Rect2, fade: float) -> void:
	var accent := _accent()
	var font_size := 12
	var x := rect.position.x + lerpf(32.0, 43.0, _form)
	var baseline := rect.position.y + lerpf(13.0, 14.0, _form)
	var text := _decoded()
	var ink := Color(UiStyle.TEXT.lerp(Color.WHITE, 0.4), fade)
	# Torn into colour channels by a blow, or while it's still decoding.
	var tear := maxf(_hit * 5.0, (1.0 - _decode) * 3.0)
	if tear > 0.3:
		draw_string(_title_font(), Vector2(x - tear, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.1, 0.15, 0.7 * fade))
		draw_string(_title_font(), Vector2(x + tear, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.1, 0.85, 1.0, 0.7 * fade))
	draw_string(_title_font(), Vector2(x + 1.0, baseline + 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.8 * fade))
	draw_string(_title_font(), Vector2(x, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	var small_y := rect.end.y - lerpf(6.0, 5.0, _form)
	if _form <= 0.5:
		draw_string(_small_font(), Vector2(x, small_y), _detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(accent.lightened(0.15), 0.95 * fade))
		return
	if _down:
		if fmod(_down_time, 0.3) < 0.2:
			draw_string(_title_font(), Vector2(x, small_y), "FLATLINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(HEALTH.lightened(0.25), fade))
		return
	draw_string(_small_font(), Vector2(x, small_y), "LEVEL %d" % _level, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(accent.lightened(0.15), 0.95 * fade))
	# Danger rating: a row of little skulls, lit up to how bad this is.
	for i in MAX_THREAT:
		var at := Vector2(rect.end.x - 10.0 - (MAX_THREAT - 1 - i) * 11.0, small_y - 3.0)
		var lit := i < _threat
		_draw_skull(at, 4.0, Color(HEALTH.lightened(0.2), fade) if lit else Color(0.4, 0.4, 0.42, 0.4 * fade))


## Four bars bouncing like a voice on a meter, standing on the plate's top
## right corner, clear of the name.
func _draw_voice(rect: Rect2, fade: float) -> void:
	var color := Color(_accent().lightened(0.35), fade)
	for i in 4:
		var beat := absf(sin(_time * (7.0 + i * 2.3) + i * 1.7)) * absf(sin(_time * 3.1 + i))
		var height := (3.0 + 8.0 * beat) * _voice
		draw_rect(Rect2(rect.end.x - 34.0 + i * 5.0, rect.position.y - 3.0 - height, 3.0, height), color)


## The name so far: decoded letters, then garble, resolving left to right.
func _decoded() -> String:
	if _decode >= 1.0:
		return _title
	var known := int(_title.length() * _decode)
	var text := _title.left(known)
	var tick := int(_time * 30.0)
	for i in range(known, _title.length()):
		text += " " if _title[i] == " " else GARBLE[absi(hash(tick * 97 + i * 31)) % GARBLE.length()]
	return text


func _draw_bar(rect: Rect2, fade: float) -> void:
	var left := rect.position.x + 43.0
	var width := rect.end.x - 7.0 - left
	var top := rect.position.y + 18.5
	if _down:
		_draw_flatline(left, top + BAR_HEIGHT / 2.0, width, fade)
		return
	var step := (width - SEGMENT_SLANT + SEGMENT_GAP) / SEGMENTS
	var fill := HEALTH.lerp(Color.WHITE, _hit * 0.6)
	if _fraction <= LOW:
		fill = fill.lerp(Color(1.0, 0.6, 0.5), 0.5 + 0.5 * sin(_time * 12.0))
	for i in SEGMENTS:
		var x := left + i * step
		_draw_segment(x, top, step - SEGMENT_GAP, 1.0, Color(HEALTH_EMPTY, HEALTH_EMPTY.a * fade))
		_draw_segment(x, top, step - SEGMENT_GAP, _ghost * SEGMENTS - i, Color(GHOST, fade))
		_draw_segment(x, top, step - SEGMENT_GAP, _fraction * SEGMENTS - i, Color(fill, fade))
	# A lit lip along the top of what's left.
	if _fraction > 0.01:
		draw_line(Vector2(left + SEGMENT_SLANT, top + 1.0), Vector2(left + SEGMENT_SLANT + (width - SEGMENT_SLANT) * _fraction, top + 1.0), Color(1.0, 0.8, 0.75, 0.35 * fade), 1.0)


## One slanted segment, filled from the left by `part`.
func _draw_segment(x: float, top: float, width: float, part: float, color: Color) -> void:
	var filled := width * clampf(part, 0.0, 1.0)
	if filled < 0.5:
		return
	draw_colored_polygon(PackedVector2Array([
		Vector2(x + SEGMENT_SLANT, top), Vector2(x + SEGMENT_SLANT + filled, top),
		Vector2(x + filled, top + BAR_HEIGHT), Vector2(x, top + BAR_HEIGHT),
	]), color)


## Where the bar was: a last heartbeat running off the end of a flat trace.
func _draw_flatline(left: float, y: float, width: float, fade: float) -> void:
	var spike := left + width * minf(_down_time * 1.6, 1.4)
	var points := PackedVector2Array([Vector2(left, y)])
	if spike < left + width - 14.0:
		points.append_array([Vector2(spike, y), Vector2(spike + 4.0, y - 5.0), Vector2(spike + 9.0, y + 4.0), Vector2(spike + 13.0, y)])
	points.append(Vector2(left + width, y))
	draw_polyline(points, Color(HEALTH, 0.3 * fade), 5.0)
	draw_polyline(points, Color(HEALTH.lightened(0.35), fade), 1.5)


## The pointer down to their head; or, when they're out of view, a chevron
## beside the plate towards where they are.
func _draw_pointer(open: float) -> void:
	var accent := _accent()
	if off_screen != Vector2.ZERO:
		var half := bounds.size / 2.0
		var centre := bounds.get_center()
		var side := signf(off_screen.x) if absf(off_screen.x) > 0.01 else 1.0
		var tip := centre + Vector2(side * (half.x + 20.0 + 3.0 * sin(_time * 7.0)), 0.0)
		for k in 2:
			var at := tip - Vector2(side * k * 8.0, 0.0)
			draw_polyline(PackedVector2Array([at + Vector2(-side * 8.0, -9.0), at, at + Vector2(-side * 8.0, 9.0)]), Color(accent, (1.0 - k * 0.45) * open), 3.0, true)
		return
	var bob := sin(_time * 3.0) * 1.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6.0, -POINTER + 4.0 + bob), Vector2(6.0, -POINTER + 4.0 + bob), Vector2(0.0, -2.0 + bob),
	]), Color(accent, 0.95 * open))


# --- Marks ----------------------------------------------------------------------

static func _hexagon(centre: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 6:
		points.append(centre + Vector2.from_angle(TAU * k / 6.0 + PI / 6.0) * radius)
	return points


## A faction's mark, about 2 x `r` across.
func _draw_emblem(faction: String, c: Vector2, r: float, color: Color) -> void:
	match faction:
		"kronos_kings":
			# The Kings' three-point crown.
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-0.8, 0.35) * r, c + Vector2(-1.0, -0.5) * r, c + Vector2(-0.45, -0.05) * r,
				c + Vector2(0.0, -0.8) * r, c + Vector2(0.45, -0.05) * r, c + Vector2(1.0, -0.5) * r, c + Vector2(0.8, 0.35) * r,
			]), color)
			draw_rect(Rect2(c + Vector2(-0.8, 0.5) * r, Vector2(1.6, 0.28) * r), color)
		"jakobs_boyz":
			# The skull in a welder's mask, under half a saw blade.
			var blade := PackedVector2Array()
			for k in 7:
				var from := deg_to_rad(-194.0 + k * 29.8)
				blade.append(c + Vector2.from_angle(from) * 0.8 * r)
				blade.append(c + Vector2.from_angle(from + 0.1) * 1.12 * r)
			blade.append(c + Vector2.from_angle(deg_to_rad(14.6)) * 0.8 * r)
			for k in 9:
				blade.append(c + Vector2.from_angle(deg_to_rad(14.6 - k * 26.1)) * 0.64 * r)
			draw_colored_polygon(blade, color)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -0.5) * r, c + Vector2(0.42, -0.36) * r, c + Vector2(0.5, 0.2) * r, c + Vector2(0.3, 0.56) * r,
				c + Vector2(-0.3, 0.56) * r, c + Vector2(-0.5, 0.2) * r, c + Vector2(-0.42, -0.36) * r,
			]), color)
			var glass := Color(0.02, 0.06, 0.05, color.a)
			for side: float in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(side * 0.06, 0.12) * r, c + Vector2(side * 0.38, -0.14) * r, c + Vector2(side * 0.36, 0.16) * r]), glass)
			for k in 3:
				draw_rect(Rect2(c + Vector2(-0.27 + k * 0.2, 0.66) * r, Vector2(0.14, 0.3) * r), color)
		"local_thugs":
			# A spiked knuckle duster.
			var hole := Color(0.08, 0.03, 0.03, color.a)
			draw_rect(Rect2(c + Vector2(-0.8, 0.5) * r, Vector2(1.6, 0.3) * r), color)
			for k in 4:
				var knuckle := c + Vector2(-0.75 + k * 0.5, 0.0) * r
				draw_colored_polygon(PackedVector2Array([knuckle + Vector2(-0.16, -0.25) * r, knuckle + Vector2(0.0, -0.85) * r, knuckle + Vector2(0.16, -0.25) * r]), color)
				draw_circle(knuckle, r * 0.33, color)
			for k in 4:
				draw_circle(c + Vector2(-0.75 + k * 0.5, 0.0) * r, r * 0.17, hole)
			for side: float in [-0.65, 0.65]:
				draw_line(c + Vector2(side, 0.2) * r, c + Vector2(side, 0.6) * r, color, r * 0.22)
		"heights_dwellers":
			# The megablock: a tall tower between two shorter ones, lit windows.
			draw_rect(Rect2(c + Vector2(-0.35, -0.95) * r, Vector2(0.7, 1.75) * r), color)
			draw_rect(Rect2(c + Vector2(-0.95, -0.2) * r, Vector2(0.45, 1.0) * r), color)
			draw_rect(Rect2(c + Vector2(0.5, -0.45) * r, Vector2(0.45, 1.25) * r), color)
			for row in 3:
				draw_rect(Rect2(c + Vector2(-0.17, -0.65 + row * 0.45) * r, Vector2(0.34, 0.16) * r), Color(0.03, 0.05, 0.05, color.a))
		"wesland":
			# A riot shield with a visor slit.
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-0.8, -0.8) * r, c + Vector2(0.8, -0.8) * r, c + Vector2(0.8, 0.2) * r, c + Vector2(0.0, 1.0) * r, c + Vector2(-0.8, 0.2) * r,
			]), color)
			draw_rect(Rect2(c + Vector2(-0.52, -0.42) * r, Vector2(1.04, 0.26) * r), Color(0.05, 0.03, 0.02, color.a))
		"morami":
			# The camellia: five petals round a drop.
			for k in 5:
				draw_circle(c + Vector2.from_angle(-PI / 2.0 + TAU * k / 5.0) * r * 0.62, r * 0.34, color)
			draw_circle(c, r * 0.24, color)
		"dagbore":
			# The bull on the cog, in one colour.
			DagboreEmblem.draw_badge(self, c, r * 0.72, 0.0, color)
		"vermin":
			# Three claw marks.
			for k in 3:
				var top := c + Vector2(-0.35 + k * 0.55, -0.9 + absf(k - 1.0) * 0.2) * r
				draw_colored_polygon(PackedVector2Array([top, top + Vector2(0.12, 0.8) * r, top + Vector2(-0.5, 1.7) * r, top + Vector2(-0.2, 0.75) * r]), color)
		"recyclers":
			# Three arrows chasing each other round.
			for k in 3:
				var start := TAU * k / 3.0
				draw_arc(c, r * 0.72, start, start + 1.35, 8, color, maxf(r * 0.24, 1.5), true)
				var tip := start + 1.75
				var out := Vector2.from_angle(start + 1.3)
				draw_colored_polygon(PackedVector2Array([c + out * r * 1.08, c + Vector2.from_angle(tip) * r * 0.76, c + out * r * 0.36]), color)
		_:
			# Nobody in particular: a head and shoulders.
			draw_circle(c + Vector2(0.0, -0.4) * r, r * 0.4, color)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-0.8, 0.8) * r, c + Vector2(-0.5, 0.15) * r, c + Vector2(0.5, 0.15) * r, c + Vector2(0.8, 0.8) * r,
			]), color)


func _draw_skull(c: Vector2, r: float, color: Color) -> void:
	draw_circle(c + Vector2(0.0, -0.2) * r, r * 0.85, color)
	draw_rect(Rect2(c + Vector2(-0.45, 0.4) * r, Vector2(0.9, 0.6) * r), color)
	var hollow := Color(0.05, 0.02, 0.02, color.a)
	draw_circle(c + Vector2(-0.35, -0.12) * r, r * 0.25, hollow)
	draw_circle(c + Vector2(0.35, -0.12) * r, r * 0.25, hollow)
	if r > 8.0:
		for k in 2:
			draw_line(c + Vector2(-0.15 + k * 0.3, 0.6) * r, c + Vector2(-0.15 + k * 0.3, 1.0) * r, hollow, 1.5)

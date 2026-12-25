class_name FoundryArt
extends RefCounted
## What Foundry 9's instruments are drawn with: cast iron plates, brass
## bezels, enamel, molten metal and stamped paper, on any canvas. Sizes are in
## the project's 720-line pixels, and the light comes from the upper left.

const IRON := Color(0.135, 0.12, 0.11)
const IRON_LIT := Color(0.25, 0.22, 0.2)
const BRASS := Color(0.8, 0.58, 0.28)
const BRASS_DARK := Color(0.3, 0.19, 0.08)
const PALE := Color(1.0, 0.9, 0.66)
const ENAMEL := Color(0.87, 0.81, 0.67)
const INK := Color(0.13, 0.09, 0.07)
const PAPER := Color(0.82, 0.74, 0.58)
const STAMP_RED := Color(0.68, 0.12, 0.06)
const GOOD := Color(0.5, 0.95, 0.42)
const BAD := Color(1.0, 0.3, 0.16)
const LIGHT := Vector2(-0.6, -0.8)


## How much bigger than drawn the canvas is being shown, so lettering's
## drawn sharp enough for it.
static var sharpness := 1.0


# --- Words -----------------------------------------------------------------------

static func write(canvas: CanvasItem, font: Font, at: Vector2, text: String, align: HorizontalAlignment, width: float, size: int, color: Color) -> void:
	canvas.draw_string(font, at, text, align, width, size, color, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, sharpness)


## `text` with its middle at `at` (across) and its baseline there (down).
static func centred(canvas: CanvasItem, at: Vector2, text: String, size: int, color: Color, weight := 800, spacing := 1) -> void:
	var font := MenuStyle.font(weight, spacing)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	write(canvas, font, at - Vector2(wide / 2.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Raised lettering, as it's cast into a plate.
static func cast(canvas: CanvasItem, at: Vector2, text: String, size: int, color := BRASS, spacing := 2) -> void:
	centred(canvas, at + Vector2(1.5, 2.0), text, size, Color(0.0, 0.0, 0.0, 0.75 * color.a), 900, spacing)
	centred(canvas, at - Vector2(0.7, 0.9), text, size, Color(PALE, 0.5 * color.a), 900, spacing)
	centred(canvas, at, text, size, color, 900, spacing)


# --- Iron and brass ---------------------------------------------------------------------

static func chamfered(rect: Rect2, cut: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])


## A cast iron plate with a lit edge and a bolt in each corner.
static func plate(canvas: CanvasItem, rect: Rect2, cut := 12.0, bolts := true, alpha := 1.0) -> void:
	canvas.draw_colored_polygon(chamfered(Rect2(rect.position + Vector2(5.0, 7.0), rect.size), cut), Color(0.0, 0.0, 0.0, 0.45 * alpha))
	var edge := chamfered(rect, cut)
	var shades := PackedColorArray()
	for point in edge:
		shades.append(Color(IRON_LIT.lerp(IRON, clampf((point.y - rect.position.y) / rect.size.y * 1.4, 0.0, 1.0)), 0.97 * alpha))
	canvas.draw_polygon(edge, shades)
	# Sand-cast, so it's pitted.
	for k in int(rect.size.x * rect.size.y / 900.0):
		var pit := rect.position + Vector2(fposmod(k * 71.3, rect.size.x - 14.0) + 7.0, fposmod(k * 43.7, rect.size.y - 14.0) + 7.0)
		canvas.draw_rect(Rect2(pit, Vector2(2.0, 1.0)), Color(0.0, 0.0, 0.0, 0.2 * alpha))
	edge.append(edge[0])
	canvas.draw_polyline(edge, Color(0.04, 0.03, 0.025, alpha), 5.0, true)
	canvas.draw_polyline(edge, Color(BRASS.darkened(0.35), alpha), 2.0, true)
	canvas.draw_line(rect.position + Vector2(cut, 4.0), Vector2(rect.end.x - cut, rect.position.y + 4.0), Color(1.0, 0.85, 0.65, 0.22 * alpha), 1.5)
	if bolts:
		for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0)]:
			bolt(canvas, rect.position + Vector2(13.0, 13.0) + corner * (rect.size - Vector2(26.0, 26.0)), 5.0, corner.x + corner.y * 2.0, alpha)


static func bolt(canvas: CanvasItem, at: Vector2, r: float, turn := 0.0, alpha := 1.0) -> void:
	canvas.draw_circle(at + Vector2(1.0, 1.5), r + 1.0, Color(0.0, 0.0, 0.0, 0.6 * alpha), true, -1.0, true)
	var hex := PackedVector2Array()
	for k in 6:
		hex.append(at + Vector2.from_angle(turn + TAU * k / 6.0) * r)
	canvas.draw_colored_polygon(hex, Color(BRASS.darkened(0.3), alpha))
	canvas.draw_circle(at - Vector2(0.8, 0.8), r * 0.55, Color(BRASS.lightened(0.15), alpha), true, -1.0, true)


## A turned ring of metal, from `inner` to `outer`, bright where it's facing
## the light.
static func bezel(canvas: CanvasItem, centre: Vector2, inner: float, outer: float, color := BRASS, sides := 56) -> void:
	canvas.draw_circle(centre + Vector2(4.0, 7.0), outer + 2.0, Color(0.0, 0.0, 0.0, 0.5), true, -1.0, true)
	var middle := (inner + outer) / 2.0
	for k in sides:
		var a := Vector2.from_angle(TAU * k / sides)
		var b := Vector2.from_angle(TAU * (k + 1) / sides)
		var lit := (a + b).normalized().dot(LIGHT.normalized())
		var out := _shade(color, lit)
		var into := _shade(color, -lit)
		canvas.draw_colored_polygon(PackedVector2Array([centre + a * middle, centre + a * outer, centre + b * outer, centre + b * middle]), out)
		canvas.draw_colored_polygon(PackedVector2Array([centre + a * inner, centre + a * middle, centre + b * middle, centre + b * inner]), into)
	canvas.draw_arc(centre, outer, 0.0, TAU, sides, Color(0.05, 0.03, 0.02), 2.0, true)
	canvas.draw_arc(centre, inner, 0.0, TAU, sides, Color(0.05, 0.03, 0.02), 2.0, true)


static func _shade(color: Color, lit: float) -> Color:
	return color.lerp(PALE, lit * 0.7) if lit > 0.0 else color.darkened(-lit * 0.72)


## A brass bar, round in section: lit along one side.
static func tube(canvas: CanvasItem, rect: Rect2, color := BRASS) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(3.0, 5.0), rect.size), Color(0.0, 0.0, 0.0, 0.45))
	var across := rect.size.x > rect.size.y
	var stops: Array[float] = [0.0, 0.28, 0.5, 1.0]
	var tones: Array[Color] = [color.darkened(0.45), color.lerp(PALE, 0.75), color, color.darkened(0.7)]
	for i in 3:
		var from := stops[i]
		var to := stops[i + 1]
		if across:
			gradient(canvas, Rect2(rect.position + Vector2(0.0, rect.size.y * from), Vector2(rect.size.x, rect.size.y * (to - from))), tones[i], tones[i + 1])
		else:
			gradient(canvas, Rect2(rect.position + Vector2(rect.size.x * from, 0.0), Vector2(rect.size.x * (to - from), rect.size.y)), tones[i], tones[i + 1], true)
	canvas.draw_rect(rect, Color(0.05, 0.03, 0.02), false, 1.5)


## From `first` to `last`, down (or `across`).
static func gradient(canvas: CanvasItem, rect: Rect2, first: Color, last: Color, across := false) -> void:
	var a := rect.position
	var b := rect.end
	canvas.draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), PackedColorArray([first, last, last, first] if across else [first, first, last, last]))


static func hazard(canvas: CanvasItem, rect: Rect2, slide := 0.0, alpha := 1.0) -> void:
	canvas.draw_rect(rect, Color(0.07, 0.055, 0.04, alpha))
	var step := rect.size.y * 1.6
	var x := rect.position.x - rect.size.y - step * 2.0 + fposmod(slide, step * 2.0)
	while x < rect.end.x:
		var points := PackedVector2Array()
		for corner: Vector2 in [Vector2(x + rect.size.y, rect.position.y), Vector2(x + rect.size.y + step, rect.position.y), Vector2(x + step, rect.end.y), Vector2(x, rect.end.y)]:
			points.append(Vector2(clampf(corner.x, rect.position.x, rect.end.x), corner.y))
		if points[1].x - points[0].x + points[2].x - points[3].x > 1.0:
			canvas.draw_colored_polygon(points, Color(0.95, 0.6, 0.12, alpha))
		x += step * 2.0


## A jewelled pilot light.
static func lamp(canvas: CanvasItem, at: Vector2, r: float, color: Color, lit: float) -> void:
	canvas.draw_circle(at, r + 3.0, BRASS_DARK, true, -1.0, true)
	canvas.draw_arc(at, r + 2.0, PI, TAU, 16, BRASS, 1.5, true)
	canvas.draw_circle(at, r, color.darkened(0.78).lerp(color, lit), true, -1.0, true)
	if lit > 0.0:
		for k in 3:
			canvas.draw_circle(at, r * (1.6 + k * 0.7), Color(color, 0.12 * lit), true, -1.0, true)
	canvas.draw_circle(at - Vector2(r, r) * 0.3, r * 0.28, Color(1.0, 1.0, 1.0, 0.25 + 0.5 * lit), true, -1.0, true)


## Numbers on drums behind a slot, as a counter has them. `value` can be part
## way between two.
static func drums(canvas: CanvasItem, at: Vector2, value: float, digits: int, size := 26) -> void:
	var cell := Vector2(size * 0.92, size * 1.35)
	var from := at - Vector2(cell.x * digits / 2.0, cell.y / 2.0)
	canvas.draw_rect(Rect2(from, Vector2(cell.x * digits, cell.y)).grow(4.0), BRASS_DARK)
	canvas.draw_rect(Rect2(from, Vector2(cell.x * digits, cell.y)).grow(4.0), BRASS, false, 1.5)
	for k in digits:
		var place := pow(10.0, digits - 1 - k)
		var box := Rect2(from + Vector2(cell.x * k, 0.0), cell).grow(-1.0)
		canvas.draw_rect(box, Color(0.05, 0.045, 0.04))
		centred(canvas, Vector2(box.get_center().x, box.get_center().y + size * 0.36), str(int(value / place) % 10), size, ENAMEL, 700, 0)
		gradient(canvas, Rect2(box.position, Vector2(box.size.x, box.size.y * 0.4)), Color(0.0, 0.0, 0.0, 0.75), Color(0.0, 0.0, 0.0, 0.0))
		gradient(canvas, Rect2(box.position + Vector2(0.0, box.size.y * 0.6), Vector2(box.size.x, box.size.y * 0.4)), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.75))


# --- Heat ------------------------------------------------------------------------------

## What metal this hot looks like: black, red, orange, straw, white.
static func heat_color(heat: float) -> Color:
	var tones: Array[Color] = [Color(0.1, 0.05, 0.04), Color(0.55, 0.07, 0.02), Color(1.0, 0.3, 0.04), Color(1.0, 0.66, 0.16), Color(1.0, 0.95, 0.72)]
	var at := clampf(heat, 0.0, 1.0) * (tones.size() - 1)
	var i := mini(int(at), tones.size() - 2)
	return tones[i].lerp(tones[i + 1], at - i)


## Molten metal standing in `rect`, up to `level` of it, with its top
## slopping about by `slop` pixels.
static func pool(canvas: CanvasItem, rect: Rect2, level: float, heat: float, time: float, slop := 2.0) -> void:
	var tall := rect.size.y * clampf(level, 0.0, 1.0)
	if tall < 1.0:
		return
	var top := rect.end.y - tall
	const STEPS := 12
	for i in STEPS:
		var x0 := rect.position.x + rect.size.x * i / STEPS
		var x1 := rect.position.x + rect.size.x * (i + 1) / STEPS
		var y0 := maxf(top + _wave(i, time) * slop, rect.position.y)
		var y1 := maxf(top + _wave(i + 1, time) * slop, rect.position.y)
		var hot := heat_color(heat)
		var deep := heat_color(heat * 0.62)
		canvas.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, rect.end.y), Vector2(x0, rect.end.y)]), PackedColorArray([hot, hot, deep, deep]))
		canvas.draw_line(Vector2(x0, y0), Vector2(x1, y1), Color(1.0, 0.97, 0.82), 2.5)
	# Hotter swirls coming up through it.
	for k in 7:
		var rise := fposmod(time * (0.16 + 0.03 * k) + k * 0.37, 1.0)
		var r := (2.0 + k % 3) * (1.0 - rise * 0.4) * minf(rect.size.x / 60.0, 1.4)
		var at := Vector2(rect.position.x + rect.size.x * (0.14 + 0.12 * k) + sin(time * 1.3 + k) * 3.0, rect.end.y - tall * rise)
		if at.y > top + r + 4.0:
			canvas.draw_circle(at, r, Color(1.0, 0.92, 0.6, 0.55 * sin(rise * PI)), true, -1.0, true)


static func _wave(i: int, time: float) -> float:
	return sin(i * 1.3 + time * 5.0) * 0.6 + sin(i * 0.7 - time * 3.1) * 0.4


## The glow round something hot.
static func halo(canvas: CanvasItem, at: Vector2, r: float, color: Color, strength: float) -> void:
	if strength <= 0.01:
		return
	for k in 7:
		canvas.draw_circle(at, r * (1.0 + 0.09 * (k + 1)), Color(color, 0.055 * strength), true, -1.0, true)


## Heat coming in from the edges of the screen.
static func scorch(canvas: CanvasItem, view: Vector2, strength: float, color := Color(1.0, 0.32, 0.05)) -> void:
	if strength <= 0.01:
		return
	var hot := Color(color, 0.36 * strength)
	var none := Color(color, 0.0)
	var deep := view * 0.2
	gradient(canvas, Rect2(0.0, view.y - deep.y, view.x, deep.y), none, hot)
	gradient(canvas, Rect2(0.0, 0.0, view.x, deep.y * 0.7), Color(hot, hot.a * 0.6), none)
	gradient(canvas, Rect2(0.0, 0.0, deep.x * 0.7, view.y), hot, none, true)
	gradient(canvas, Rect2(view.x - deep.x * 0.7, 0.0, deep.x * 0.7, view.y), none, hot, true)


# --- Controls ----------------------------------------------------------------------------

## One control and what it does, from `at` (the left, and the middle of the
## line). `key` is "LMB", "MOUSE" or a key's name. Gives back how wide it was.
static func key_hint(canvas: CanvasItem, at: Vector2, key: String, words: String, down := false, alpha := 1.0) -> float:
	var wide := 24.0
	var rim := Color(BRASS, alpha)
	var face := Color(DagboreEmblem.EMBER if down else Color(0.09, 0.075, 0.065), 0.95 * alpha)
	if key == "LMB" or key == "MOUSE":
		var body := chamfered(Rect2(at.x, at.y - 15.0, 22.0, 30.0), 7.0)
		canvas.draw_colored_polygon(body, Color(0.09, 0.075, 0.065, 0.95 * alpha))
		if key == "LMB":
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(at.x + 7.0, at.y - 15.0), Vector2(at.x + 11.0, at.y - 15.0), Vector2(at.x + 11.0, at.y - 1.0), Vector2(at.x, at.y - 1.0), Vector2(at.x, at.y - 8.0)]), Color(DagboreEmblem.EMBER.lightened(0.35 if down else 0.0), alpha))
		body.append(body[0])
		canvas.draw_polyline(body, rim, 1.8, true)
		canvas.draw_line(Vector2(at.x + 11.0, at.y - 15.0), Vector2(at.x + 11.0, at.y - 1.0), rim, 1.5)
		canvas.draw_line(Vector2(at.x, at.y - 1.0), Vector2(at.x + 22.0, at.y - 1.0), rim, 1.5)
	else:
		var font := MenuStyle.font(800)
		wide = maxf(font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0, 26.0)
		var cap := chamfered(Rect2(at.x, at.y - 13.0, wide, 26.0), 5.0)
		canvas.draw_colored_polygon(cap, face)
		cap.append(cap[0])
		canvas.draw_polyline(cap, rim, 1.8, true)
		write(canvas, font, at + Vector2(0.0, 4.5), key, HORIZONTAL_ALIGNMENT_CENTER, wide, 12, Color(INK if down else PALE, alpha))
	if words == "":
		return wide + 8.0
	var text := MenuStyle.font(700, 1)
	canvas.draw_string_outline(text, at + Vector2(wide + 9.0, 5.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0.0, 0.0, 0.0, 0.8 * alpha), TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, sharpness)
	write(canvas, text, at + Vector2(wide + 9.0, 5.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(ENAMEL, alpha))
	return wide + 9.0 + text.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 26.0


static func hint_width(key: String, words: String) -> float:
	var wide := 24.0 if key == "LMB" or key == "MOUSE" else maxf(MenuStyle.font(800).get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0, 26.0)
	return wide + 8.0 if words == "" else wide + 35.0 + MenuStyle.font(700, 1).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x


# --- Paper --------------------------------------------------------------------------------------

## A works docket, thumbed at the edges. Set the canvas's transform first to
## have it lie crooked.
static func paper(canvas: CanvasItem, rect: Rect2, alpha := 1.0) -> void:
	canvas.draw_rect(Rect2(rect.position + Vector2(6.0, 9.0), rect.size), Color(0.0, 0.0, 0.0, 0.45 * alpha))
	gradient(canvas, rect, Color(PAPER.lightened(0.1), alpha), Color(PAPER.darkened(0.12), alpha))
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for k in 16:
		var at := rect.position + Vector2(rng.randf(), rng.randf()) * (rect.size - Vector2(24.0, 24.0)) + Vector2(12.0, 12.0)
		canvas.draw_circle(at, rng.randf_range(2.0, 11.0), Color(0.36, 0.22, 0.1, 0.045 * alpha), true, -1.0, true)
	# Scorched along the bottom.
	gradient(canvas, Rect2(rect.position + Vector2(0.0, rect.size.y - 18.0), Vector2(rect.size.x, 18.0)), Color(0.2, 0.08, 0.02, 0.0), Color(0.2, 0.08, 0.02, 0.4 * alpha))
	canvas.draw_rect(rect, Color(0.3, 0.2, 0.12, 0.8 * alpha), false, 1.5)


static func mark(canvas: CanvasItem, at: Vector2, good: bool, size: float, color: Color, width := 4.0) -> void:
	if good:
		canvas.draw_polyline(PackedVector2Array([at + Vector2(-0.9, 0.0) * size, at + Vector2(-0.25, 0.65) * size, at + Vector2(0.95, -0.7) * size]), color, width, true)
	else:
		canvas.draw_line(at + Vector2(-0.7, -0.7) * size, at + Vector2(0.7, 0.7) * size, color, width, true)
		canvas.draw_line(at + Vector2(0.7, -0.7) * size, at + Vector2(-0.7, 0.7) * size, color, width, true)


## The pictogram for one of the line's four jobs, `r` pixels out from `at`.
static func job_icon(canvas: CanvasItem, job: int, at: Vector2, r: float, color: Color) -> void:
	match job:
		0:
			_shape(canvas, at, r, [0.0, -1.0, 0.42, -0.3, 0.62, 0.2, 0.5, 0.72, 0.0, 0.95, -0.5, 0.72, -0.62, 0.2, -0.35, -0.12, -0.2, -0.42], color)
			_shape(canvas, at, r, [0.02, -0.02, 0.28, 0.42, 0.0, 0.78, -0.26, 0.42], Color(0.08, 0.05, 0.04, color.a))
		1:
			canvas.draw_line(at + Vector2(-0.8, -0.85) * r, at + Vector2(0.35, 0.4) * r, color, r * 0.2, true)
			_shape(canvas, at, r, [-0.1, 0.62, 0.62, -0.02, 0.78, 0.18, 0.06, 0.82], color)
			canvas.draw_arc(at + Vector2(-0.4, 0.75) * r, r * 0.26, 0.0, TAU, 12, color, r * 0.14, true)
		2:
			_shape(canvas, at, r, [-0.85, -0.55, 0.3, -0.85, 0.42, 0.0, -0.05, 0.3, -0.5, 0.25], color)
			_shape(canvas, at, r, [0.3, -0.85, 0.7, -0.78, 0.42, -0.4], color)
			canvas.draw_line(at + Vector2(0.62, -0.7) * r, at + Vector2(0.62, 0.62) * r, color, r * 0.16)
			_shape(canvas, at, r, [0.2, 0.62, 1.0, 0.62, 0.9, 0.95, 0.3, 0.95], color)
		3:
			canvas.draw_line(at + Vector2(0.0, -1.0) * r, at + Vector2(0.0, -0.55) * r, color, r * 0.14)
			_shape(canvas, at, r, [-0.4, -0.55, 0.4, -0.55, 0.4, -0.22, -0.4, -0.22], color)
			_shape(canvas, at, r, [-0.72, 0.08, 0.5, 0.08, 0.5, 0.46, -0.72, 0.46], color)
			_shape(canvas, at, r, [-0.6, 0.56, 0.72, 0.56, 0.72, 0.94, -0.6, 0.94], color)


static func _shape(canvas: CanvasItem, at: Vector2, r: float, xy: Array, fill: Color) -> void:
	var points := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		points.append(at + Vector2(xy[i], xy[i + 1]) * r)
	canvas.draw_colored_polygon(points, fill)


## One casting from the front, ribs and all.
static func ingot(canvas: CanvasItem, rect: Rect2, heat: float, cold := Color(0.34, 0.31, 0.29)) -> void:
	var skin := cold.lerp(heat_color(0.35 + heat * 0.5), clampf(heat * 1.6, 0.0, 1.0))
	canvas.draw_colored_polygon(chamfered(rect, minf(rect.size.y * 0.22, 5.0)), skin)
	canvas.draw_line(rect.position + Vector2(3.0, 1.5), Vector2(rect.end.x - 3.0, rect.position.y + 1.5), skin.lightened(0.45), 1.5)
	for s: float in [0.2, 0.8]:
		canvas.draw_rect(Rect2(rect.position.x + rect.size.x * s - rect.size.x * 0.06, rect.position.y + rect.size.y * 0.14, rect.size.x * 0.12, rect.size.y * 0.72), skin.darkened(0.35))

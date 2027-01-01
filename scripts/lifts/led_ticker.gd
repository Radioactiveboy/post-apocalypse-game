class_name LedTicker
extends Label3D
## A line of words crawling along an LED board a lamp at a time. The
## characters are all one or two cells wide in the board's font, so only as
## many as fit are ever shown, and nothing hangs off the ends.

## How many narrow characters fit along the board.
@export var cells := 48
## Cells a second.
@export var speed := 7.0
## What it says, over and over.
@export var message := "":
	set(value):
		message = value
		_lay_out()

## The message, one entry to a cell: wide characters take two, the second "".
var _tape := PackedStringArray()
var _at := 0.0
var _shown := -1


func _ready() -> void:
	font = load(LiftKit.LED_FONT)
	shaded = false
	double_sided = false
	outline_size = 0
	horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lay_out()


## Makes `size` metres of letter height fill a board `wide` metres across.
func fit(size: float, wide: float) -> void:
	font_size = 64
	pixel_size = size / 64.0
	cells = int(wide / (size / 2.0))


func _lay_out() -> void:
	_tape.clear()
	for letter in message:
		_tape.append(letter)
		if letter.unicode_at(0) > 0x2E7F:
			_tape.append("")
	_shown = -1


func _process(delta: float) -> void:
	if _tape.is_empty():
		return
	_at = fposmod(_at + delta * speed, _tape.size())
	var first := int(_at)
	if first == _shown:
		return
	_shown = first
	var line := ""
	for i in cells:
		var letter := _tape[(first + i) % _tape.size()]
		if letter == "":
			# The far half of a wide one that's already going off the end.
			if i == 0:
				line += " "
		elif i == cells - 1 and letter.unicode_at(0) > 0x2E7F:
			line += " "
		else:
			line += letter
	text = line

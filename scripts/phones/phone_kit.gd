class_name PhoneKit
extends RefCounted
## The look of the Civic Line, the House's public telephones (PayPhones,
## PhoneScreen): crimson enamel, old gold and a sea-green tube.
##
## The Japanese has fonts of its own, cut down to what scripts/phones and
## LandingUnit use: run tools/ui/phone_fonts.py after writing any more there.

const INK := Color(0.45, 1.0, 0.86)
const PALE := Color(0.88, 1.0, 0.96)
const DIM := Color(0.33, 0.6, 0.54)
const BACK := Color(0.012, 0.045, 0.042)
const GOLD := Color(1.0, 0.72, 0.28)
const CRIMSON := Color(0.5, 0.03, 0.035)
const RED := Color(1.0, 0.28, 0.18)
const SIGN_FONT := "res://assets/fonts/DelaGothicOne-Phone.ttf"
const LED_FONT := "res://assets/fonts/DotGothic16-Phone.ttf"


## Painted or lit lettering on something in the world, `size` metres high.
static func lettering(parent: Node3D, words: String, pos: Vector3, rot_y_deg: float, size: float, color: Color, lit := false, font := SIGN_FONT) -> Label3D:
	var label := BoozerKit.text(parent, words, pos, rot_y_deg, 96, color, lit, size / 96.0)
	label.font = load(font)
	return label


## House Takahashi's sun.
static func sun(on: CanvasItem, at: Vector2, r: float, color: Color) -> void:
	for k in 12:
		var out := Vector2.from_angle(TAU * k / 12.0)
		var side := out.orthogonal()
		on.draw_colored_polygon(PackedVector2Array([at + out * r * 0.38 - side * r * 0.05, at + out * r * 0.8 - side * r * 0.19, at + out * r, at + out * r * 0.8 + side * r * 0.19, at + out * r * 0.38 + side * r * 0.05]), color)
	on.draw_circle(at, r * 0.27, color)

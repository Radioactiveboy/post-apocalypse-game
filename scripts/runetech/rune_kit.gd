class_name RuneKit
extends RefCounted
## RuneTech's look, shared by the shop (RuneTech), its shutter and its
## scanner: gunmetal, acid green light and angular runes made of straight
## bars.

const LIME := Color(0.62, 1.0, 0.16)
const RED := Color(1.0, 0.12, 0.06)
const AMBER := Color(1.0, 0.55, 0.1)
const PALE := Color(0.86, 0.92, 0.82)

## Strokes on a unit square, [from, to], y up. The same runes as on the goods
## (tools/weapons/runetech.py).
const RUNES := {
	"tiwaz": [[Vector2(0.5, 0.0), Vector2(0.5, 1.0)], [Vector2(0.5, 1.0), Vector2(0.12, 0.62)], [Vector2(0.5, 1.0), Vector2(0.88, 0.62)]],
	"raido": [[Vector2(0.22, 0.0), Vector2(0.22, 1.0)], [Vector2(0.22, 1.0), Vector2(0.75, 0.76)], [Vector2(0.75, 0.76), Vector2(0.22, 0.5)], [Vector2(0.22, 0.5), Vector2(0.8, 0.0)]],
	"thurs": [[Vector2(0.3, 0.0), Vector2(0.3, 1.0)], [Vector2(0.3, 0.8), Vector2(0.78, 0.5)], [Vector2(0.78, 0.5), Vector2(0.3, 0.2)]],
	"algiz": [[Vector2(0.5, 0.0), Vector2(0.5, 1.0)], [Vector2(0.5, 0.45), Vector2(0.1, 0.95)], [Vector2(0.5, 0.45), Vector2(0.9, 0.95)]],
}


static func shell() -> StandardMaterial3D:
	return MegablockKit.metal_panel(Color(0.2, 0.215, 0.225))


static func plate() -> StandardMaterial3D:
	return MegablockKit.metal_panel(Color(0.34, 0.36, 0.37))


static func dark() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.035, 0.038, 0.042), 0.55, 0.3)


static func light(strength := 1.6) -> StandardMaterial3D:
	return MegablockKit.glow(LIME, strength)


## A rune centred on `xform`, facing its +Z, `size` tall.
static func rune(batch: MeshBatch, kind: String, material: Material, xform: Transform3D, size: float, stroke := 0.1) -> void:
	for bar: Array in RUNES[kind]:
		var from := ((bar[0] as Vector2) - Vector2(0.5, 0.5)) * Vector2(0.8, 1.0) * size
		var to := ((bar[1] as Vector2) - Vector2(0.5, 0.5)) * Vector2(0.8, 1.0) * size
		var way := to - from
		var turn := Basis(Vector3.BACK, way.angle() - PI / 2.0)
		var middle := (from + to) / 2.0
		batch.box(material, Vector3(size * stroke, way.length() + size * stroke * 0.6, size * 0.05), xform * Transform3D(turn, Vector3(middle.x, middle.y, 0.0)), false)


## Lying flat on a wall that faces -Z (the concourse).
static func facing_out(at: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI), at)

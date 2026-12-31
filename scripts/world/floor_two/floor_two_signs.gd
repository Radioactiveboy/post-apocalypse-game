class_name FloorTwoSigns
extends Node3D
## What the Kronos Kings have hung on the outside of Floor 2's railing for
## everyone below to read: bedsheets and sheet steel, painted by hand, each
## under a strip lamp. Part of the block, there whether or not Floor 2's
## loaded, as it shows from both.

## By side: [decal, x, size, on cloth and not steel].
const SIGNS: Array = [
	[["kings_three", 4.0, Vector2(3.7, 2.31), true], ["kings_crown", -9.0, Vector2(2.1, 1.89), false]],
	[["kings_tax", 9.6, Vector2(3.6, 2.25), true], ["kings_crown", -9.6, Vector2(2.1, 1.89), false]],
	[["kings_two", -2.4, Vector2(5.0, 2.5), true], ["kings_crown", 9.0, Vector2(2.2, 1.98), false]],
	[["kings_crown", -2.0, Vector2(2.4, 2.16), true], ["kings_skinnies", 8.4, Vector2(3.4, 1.7), false]],
]
## The top of them, just over the rail.
const TOP := 1.22
const SEEN_FROM := 90.0
const LAMP := Color(1.0, 0.8, 0.55)


func _ready() -> void:
	for side in 4:
		var root := Node3D.new()
		root.name = "Signs" + Megablock.SIDE_NAMES[side].capitalize()
		root.transform = Megablock.side_frame(side) * Transform3D(Basis.IDENTITY, Vector3(0.0, SecondFloor.FLOOR_Y, 0.0))
		add_child(root)
		var batch := MeshBatch.new()
		for entry: Array in SIGNS[side]:
			_hang(root, batch, entry[0], entry[1], entry[2], entry[3])
		batch.build(root, "Sheets", false)


func _hang(root: Node3D, batch: MeshBatch, decal: String, x: float, size: Vector2, cloth: bool) -> void:
	var iron := FurnitureKit.black_iron()
	var front := SecondFloor.EDGE_Z - 0.1
	var sheet := size + Vector2(0.5, 0.3)
	var middle := Vector3(x, TOP - sheet.y / 2.0, front)
	var lean := Basis(Vector3.BACK, 0.012 if x > 0.0 else -0.016)
	var under: Material = FurnitureKit.cloth(Color(0.4, 0.375, 0.33)) if cloth else MegablockKit.metal_panel(Color(0.33, 0.32, 0.3))
	batch.box(under, Vector3(sheet.x, sheet.y, 0.03), Transform3D(lean, middle), false)
	# Tied to the rail with wire, or bolted.
	for s: float in [-1.0, 0.0, 1.0]:
		var corner := Vector3(x + s * (sheet.x / 2.0 - 0.12), TOP - 0.06, front - 0.02)
		batch.rod(iron, 0.018, corner, corner + Vector3(0.0, 0.0, 0.22))
	# Two coats, or the paint's too thin to read from the atrium floor.
	for coat in 2:
		var art := MegablockKit.wall_decal(root, decal, middle + Vector3(0.0, 0.0, -0.017 - 0.004 * coat), size, 180.0) as MeshInstance3D
		art.basis = lean * art.basis
		art.visibility_range_end = SEEN_FROM
	# A strip lamp on two arms, looking down it.
	var bar := Vector3(x, TOP + 0.3, front - 0.55)
	for s: float in [-0.35, 0.35]:
		batch.rod(iron, 0.02, Vector3(x + s * size.x, TOP - 0.1, front), bar + Vector3(s * size.x, 0.05, 0.0))
	batch.box(iron, Vector3(size.x * 0.8, 0.05, 0.14), Transform3D(Basis.IDENTITY, bar + Vector3(0.0, 0.05, 0.0)), false)
	batch.box(MegablockKit.glow(LAMP, 2.2), Vector3(size.x * 0.76, 0.03, 0.06), Transform3D(Basis.IDENTITY, bar), false)
	var light := OmniLight3D.new()
	light.name = "SignLamp"
	light.light_color = LAMP
	light.light_energy = 0.9
	light.omni_range = 4.0
	# Seen from across the atrium, further than so small a lamp would be
	# (Atmosphere._budget_lights).
	light.distance_fade_enabled = true
	light.distance_fade_begin = 58.0
	light.distance_fade_length = 10.0
	light.set_meta("atmo_faded", true)
	light.position = bar + Vector3(0.0, -0.35, -0.5)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))

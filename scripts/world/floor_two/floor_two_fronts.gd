class_name FloorTwoFronts
extends Node3D
## What fills the gaps in the Floor 2 fronts, seen from the rest of the
## block, while Floor 2 itself isn't loaded: sheet steel and boards with the
## Kings' crown on, and the dark behind them. Part of the megablock; FloorTwo
## hides it while the real thing's there. The Kings' stair has its own doors.

const GROUP := "floor_two_fronts"


func _ready() -> void:
	add_to_group(GROUP)
	var batch := MeshBatch.new()
	var dark := MegablockKit.flat(Color(0.03, 0.03, 0.03))
	for side: int in SecondFloor.FACADE_OPENINGS:
		if side == KingsStair.SIDE:
			continue
		var frame := Megablock.side_frame(side)
		for gap in SecondFloor.openings(side):
			var wide := gap.y - gap.x
			var mid := (gap.x + gap.y) / 2.0
			var z := SecondFloor.FACADE_Z + 0.32
			batch.box(dark, Vector3(wide, 3.0, 0.04), frame * Transform3D(Basis.IDENTITY, Vector3(mid, SecondFloor.FLOOR_Y + 1.0, z)), false)
			var sheets := maxi(roundi(wide / 1.1), 2)
			for k in sheets:
				var tall := 2.1 + 0.18 * ((k * 5 + side) % 3)
				var at := Vector3(gap.x + wide * (k + 0.5) / sheets, SecondFloor.FLOOR_Y + tall / 2.0, z - 0.08 - 0.03 * (k % 2))
				batch.box(MegablockKit.metal_panel([Color(0.36, 0.28, 0.23), Color(0.28, 0.3, 0.3), Color(0.42, 0.36, 0.28)][(k + side) % 3]), Vector3(wide / sheets + 0.05, tall, 0.03), frame * Transform3D(Basis(Vector3.BACK, 0.03 * ((k % 3) - 1)), at), false)
			BrutalistKit.crown_tag(batch, frame * Transform3D(Basis(Vector3.UP, PI), Vector3(mid, SecondFloor.FLOOR_Y + 1.25, z - 0.15)), 1.1)
	batch.build(self, "Sheets", false)

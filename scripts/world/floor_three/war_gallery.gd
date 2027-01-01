class_name WarGallery
extends Node3D
## The Floor 3 gallery as the fight's left it (FloorThree): cover along the
## railing, barricades at the corners with a way past them, each side's paint
## up to where they hold, and the whole length of the fronts shot to pieces.
## The east gallery and the south-west corner are nobody's.
##
## Built in each side's own frame, y 0 the gallery floor.

const RAIL_BAGS := 18.55
## Sandbags along the railing, by side: x ranges.
const COVER: Array = [
	[Vector2(4.6, 8.2), Vector2(13.6, 17.0), Vector2(-13.2, -10.2), Vector2(-5.2, -3.0)],
	[Vector2(-9.6, -7.4), Vector2(4.0, 6.4)],
	[Vector2(3.2, 6.6), Vector2(-13.4, -10.0), Vector2(11.4, 14.4), Vector2(-3.6, -1.0)],
	[Vector2(-7.6, -5.0), Vector2(5.2, 7.6)],
]
## Plate across part of the gallery, by side: [x, width, seed]. The rest is
## the way past.
const PLATES: Array = [
	[[-14.6, 1.5, 51]],
	[[-10.2, 1.5, 52], [11.6, 1.5, 53]],
	[[-15.6, 1.5, 54]],
	[[-15.4, 1.5, 55], [10.6, 1.5, 56]],
]
## Fires on the gallery, by side: (x, z).
const FIRES: Array = [[], [Vector2(-3.6, 20.6), Vector2(-15.6, 20.6)], [], [Vector2(2.6, 20.6)]]
## [decal, x, y, width]. Clear of the pipes up the fronts (Tower._build_risers).
const MARKS: Array = [
	[["war_hold", 2.9, 1.7, 1.7], ["kings_crown", -4.0, 1.7, 1.5], ["kings_three", 11.6, 1.7, 2.0], ["war_duck", 0.0, 2.95, 1.3]],
	[["boyz_bleed", 4.9, 1.7, 2.2], ["boyz_scrap", -2.6, 1.65, 2.0], ["boyz_more", 11.3, 1.8, 1.7], ["kings_crown", 16.6, 1.8, 1.5]],
	# The front they hold: the big one, where the Kings can see it from theirs.
	[["boyz_mural", -6.8, 1.6, 4.2], ["boyz_three", 7.9, 1.8, 2.3], ["boyz_bleed", 11.3, 1.8, 2.0], ["boyz_mark", 2.4, 1.7, 1.6], ["boyz_count", -15.6, 1.9, 2.7], ["boyz_danger", 16.3, 1.8, 2.3]],
	[["boyz_running", -8.4, 1.8, 2.6], ["boyz_tag", 1.6, 1.8, 2.8], ["kings_three", 7.8, 1.7, 2.0], ["boyz_scrap", 11.8, 1.7, 1.8], ["boyz_mark", 18.2, 1.7, 1.9]],
]


func _ready() -> void:
	position.y = ThirdFloor.FLOOR_Y
	for side in 4:
		var root := Node3D.new()
		root.name = "War" + Megablock.SIDE_NAMES[side].capitalize()
		root.transform = Megablock.side_frame(side)
		add_child(root)
		_shoot_up(root, side)
		_fortify(root, side)


func _shoot_up(root: Node3D, side: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3700 + side
	var face := ThirdFloor.FACADE_Z
	var edge := ThirdFloor.EDGE_Z
	var tall := ThirdFloor.UPPER_Y - ThirdFloor.FLOOR_Y
	var gaps := ThirdFloor.openings(side)
	var grime := MeshBatch.new()
	for span in FirstFloor.spans_between(-face, face, gaps):
		var from := span.x
		while from < span.y - 0.01:
			var to := minf(from + 4.0, span.y)
			FloorGrime.coat_wall(grime, Vector2(to - from, tall), Transform3D(Basis(Vector3.UP, PI), Vector3((from + to) / 2.0, tall / 2.0, face - 0.012)), Color.WHITE, true)
			from = to
	for k in 9:
		var x := -edge + edge * (k + 0.5) / 4.0 if k < 8 else (edge + face) / 2.0
		var middle := (edge + face) / 2.0
		var wide := edge / 4.0 if k < 8 else face - edge
		FloorGrime.coat_floor(grime, Vector2(wide, face - edge), Vector3(x, 0.006, middle), true)
		FloorGrime.coat_ceiling(grime, Vector2(wide, face - edge), Vector3(x, tall, middle), true)
	for gap in gaps:
		FloorGrime.threshold(grime, gap, face)
	grime.build(root, "Grime", false)
	# In halves, for the web renderer's limit on lights per mesh.
	for half in 2:
		var batch := MeshBatch.new()
		var low := -17.5 + half * 17.5
		var damage: Array[String] = []
		for k in 14:
			damage.append(WarDamage.HOLES[k % 4])
		damage.append_array(["war_burn", "war_burn", "war_blood_spray", "war_blood_spray", "war_blood_hand"] as Array[String])
		for kind in damage:
			var size: Vector2 = WarDamage.SIZES[kind]
			var x := rng.randf_range(low + size.x / 2.0, low + 17.5 - size.x / 2.0)
			if gaps.any(func(gap: Vector2) -> bool: return x + size.x / 2.0 > gap.x and x - size.x / 2.0 < gap.y):
				continue
			var y := 1.32 if kind == "war_burn" else 1.1 if kind == "war_blood_hand" else rng.randf_range(0.8, 2.6)
			WarDamage.on_wall(batch, kind, Vector3(x, y, face - 0.05 - rng.randf() * 0.01), Vector3.FORWARD)
		for kind: String in ["scorch", "scorch", "war_blood_pool", "war_blood_drag", "war_blood_pool"]:
			WarDamage.on_floor(batch, kind, Vector3(rng.randf_range(low + 1.0, low + 16.5), 0.03 + rng.randf() * 0.006, 19.6), rng)
		var strip := Rect2(low, edge + 0.3, 17.5, face - edge - 0.6)
		WarDamage.cases(batch, strip, 70, rng)
		WarDamage.rubble(batch, strip, 44, rng)
		batch.build(root, "Damage%d" % half, false)
	var torn := MeshBatch.new()
	for gap in gaps:
		if gap.y - gap.x > 2.2 and not gap in [KingsFront.STAIR_GATE, BoyzFront.LINE_GATE, BoyzFront.STAIR_GATE]:
			WarDamage.breach(torn, gap, face + 0.2, rng)
	torn.build(root, "Breaches", false)
	for entry: Array in MARKS[side]:
		MegablockKit.wall_decal(root, entry[0], Vector3(entry[1], entry[2], face - 0.014), RoomGrid.painted_size(entry[0], entry[3]), 180.0)


func _fortify(root: Node3D, side: int) -> void:
	var batch := MeshBatch.new()
	for span: Vector2 in COVER[side]:
		BrutalistKit.sandbags(batch, Vector3(span.x, 0.0, RAIL_BAGS), Vector3(span.y, 0.0, RAIL_BAGS), 5)
	batch.build(root, "Cover", false)
	for entry: Array in PLATES[side]:
		# Turned across the gallery from the fronts, past the middle of it.
		FurnitureKit.plate_barricade(root, Vector3(entry[0], 0.0, ThirdFloor.FACADE_Z - 0.05 - float(entry[1]) / 2.0), 90.0, entry[1], 1.9, entry[2])
	for at: Vector2 in FIRES[side]:
		WarDamage.fire(root, Vector3(at.x, 0.0, at.y), 0.35)
	for k in 3:
		# Every third lamp still going, and none of them well.
		var x := -11.0 + k * 11.0
		var tint := Color(1.0, 0.42, 0.28) if side == 0 else Color(0.5, 0.95, 0.8) if side == 2 else Color(0.8, 0.82, 0.9)
		if (side + k) % 3 == 2:
			continue
		var light := OmniLight3D.new()
		light.name = "GalleryLamp"
		light.light_color = tint
		light.light_energy = 1.0
		light.omni_range = 7.5
		light.position = Vector3(x, 2.9, ThirdFloor.FACADE_Z - 0.9)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT if k != 1 else PracticalLight.Kind.STEADY))
	for at: Vector3 in [Vector3(-8.0, 1.5, 19.6), Vector3(9.0, 1.5, 19.6)]:
		var marker := Marker3D.new()
		marker.position = at
		marker.set_meta("extents", (root.transform.basis * Vector3(8.0, 1.5, 1.5)).abs())
		marker.set_meta("strength", 1.6)
		marker.add_to_group("atmo_dust")
		root.add_child(marker)

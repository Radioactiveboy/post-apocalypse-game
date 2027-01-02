class_name CrewCarrier
extends RefCounted
## Dagbore's crew carrier: a slab-sided armoured bus on six fat tyres that
## takes hands from the blocks to the depot. build() makes one standing on
## `pos` with its nose toward -Z; `lamps` lights its headlights. `drax` is the
## same thing in white, with somebody else's badge on.

const LENGTH := 7.2
const WIDTH := 3.0
const HEIGHT := 3.3


static func build(parent: Node3D, pos: Vector3, rot_y_deg := 0.0, lamps := true, drax := false) -> Node3D:
	var root := Node3D.new()
	root.name = "CrewCarrier"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	parent.add_child(root)
	var hull := DraxKit.bone() if drax else MegablockKit.metal_panel(Color(0.36, 0.25, 0.15))
	var plate := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var dark := MegablockKit.flat(Color(0.03, 0.03, 0.032), 0.35, 0.2)
	var rust := MegablockKit.flat(Color(0.05, 0.055, 0.05), 0.5, 0.3) if drax else MegablockKit.rusted_metal()
	var rubber := GrimeMaterials.rubber()
	var batch := MeshBatch.new()
	var half := LENGTH / 2.0
	# The hull: a wedge nose, high flat sides.
	var side_on := Basis(Vector3.UP, PI / 2.0)
	var profile := PackedVector2Array([
		Vector2(-half, 0.75), Vector2(half - 0.25, 0.75), Vector2(half, 1.15), Vector2(half - 0.12, 1.75),
		Vector2(half - 1.05, HEIGHT - 0.35), Vector2(half - 1.5, HEIGHT), Vector2(-half + 0.2, HEIGHT), Vector2(-half, HEIGHT - 0.3),
	])
	batch.prism(hull, profile, WIDTH, Transform3D(side_on, Vector3.ZERO))
	batch.box(plate, Vector3(WIDTH - 0.5, 0.4, LENGTH - 0.6), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.62, 0.0)), false)
	# Six wheels, half sunk in their arches.
	var axle := Basis(Vector3.BACK, PI / 2.0)
	for z: float in [-2.35, 0.75, 2.45]:
		for s: float in [-1.0, 1.0]:
			batch.box(plate, Vector3(0.1, 0.95, 1.5), Transform3D(Basis.IDENTITY, Vector3(s * (WIDTH / 2.0 + 0.02), 1.0, z)), false)
			batch.cylinder(rubber, 0.58, 0.44, Transform3D(axle, Vector3(s * (WIDTH / 2.0 - 0.08), 0.58, z)), true, false, 20)
			batch.cylinder(rust, 0.3, 0.48, Transform3D(axle, Vector3(s * (WIDTH / 2.0 - 0.08), 0.58, z)), true, false, 12)
			batch.cylinder(plate, 0.1, 0.54, Transform3D(axle, Vector3(s * (WIDTH / 2.0 - 0.08), 0.58, z)), true, false, 8)
	# Ribs and barred slits down each side, a hazard stripe under them.
	for s: float in [-1.0, 1.0]:
		var x := s * (WIDTH / 2.0 + 0.02)
		for k in 5:
			var z := -1.7 + k * 1.12
			batch.box(plate, Vector3(0.1, HEIGHT - 1.0, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, 2.05, z - 0.56)), false)
			batch.box(dark, Vector3(0.05, 0.34, 0.82), Transform3D(Basis.IDENTITY, Vector3(x, 2.5, z)), false)
			batch.box(MegablockKit.glow(Color(1.0, 0.6, 0.25), 0.7), Vector3(0.052, 0.1, 0.8), Transform3D(Basis.IDENTITY, Vector3(x, 2.4, z)), false)
			for b in 3:
				batch.box(plate, Vector3(0.09, 0.36, 0.035), Transform3D(Basis.IDENTITY, Vector3(x, 2.5, z - 0.22 + b * 0.22)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(0.04, 0.2, LENGTH - 1.0), Transform3D(Basis.IDENTITY, Vector3(x, 1.66, 0.35)), false)
		# Mirror arms and exhausts.
		batch.rod(plate, 0.03, Vector3(s * 1.4, 2.6, -half + 0.9), Vector3(s * 1.85, 2.7, -half + 0.6), true)
		batch.box(plate, Vector3(0.24, 0.42, 0.06), Transform3D(Basis.IDENTITY, Vector3(s * 1.9, 2.6, -half + 0.58)), false)
		batch.cylinder(rust, 0.1, 1.5, Transform3D(Basis.IDENTITY, Vector3(s * 1.25, HEIGHT + 0.35, half - 0.5)), true, false, 10)
	# The windscreen: two armoured slits under a brow.
	var rake := Basis(Vector3.RIGHT, 0.6)
	for s: float in [-1.0, 1.0]:
		batch.box(dark, Vector3(1.15, 0.5, 0.05), Transform3D(rake, Vector3(s * 0.68, 2.42, -half + 0.52)), false)
	batch.box(plate, Vector3(WIDTH - 0.1, 0.12, 0.5), Transform3D(rake, Vector3(0.0, 2.82, -half + 0.62)), false)
	# A ram bar, grille and lamps.
	for y: float in [0.72, 1.02]:
		batch.rod(rust, 0.08, Vector3(-1.5, y, -half - 0.28), Vector3(1.5, y, -half - 0.28), true)
	for x: float in [-1.2, -0.4, 0.4, 1.2]:
		batch.rod(rust, 0.05, Vector3(x, 0.6, -half - 0.24), Vector3(x, 1.25, -half + 0.0), true)
	for k in 5:
		batch.box(dark, Vector3(1.3, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.22 + k * 0.1, -half + 0.0)), false)
	var lamp_glow := MegablockKit.glow(Color(1.0, 0.86, 0.6), 6.0 if lamps else 0.15)
	var facing := Basis(Vector3.RIGHT, PI / 2.0)
	for s: float in [-1.0, 1.0]:
		batch.cylinder(plate, 0.24, 0.2, Transform3D(facing, Vector3(s * 1.08, 1.42, -half - 0.02)), true, false, 16)
		batch.cylinder(lamp_glow, 0.19, 0.22, Transform3D(facing, Vector3(s * 1.08, 1.42, -half - 0.03)), true, false, 16)
	batch.build(root, "Hull")
	if drax:
		DraxKit.show(root, "badge_two.png", Vector3(0.0, 1.98, -half + 0.08), 180.0, Vector2(0.75, 0.75), 0.6)
		for s: float in [-1.0, 1.0]:
			DraxKit.show(root, "badge_two.png", Vector3(s * (WIDTH / 2.0 + 0.1), 2.0, -2.6), s * 90.0, Vector2(0.9, 0.9), 0.3)
	else:
		DagboreEmblem.relief(root, Vector3(0.0, 1.98, -half + 0.16), 0.36, 180.0)
	var number := Label3D.new()
	number.text = "DRAX INDUSTRIES" if drax else "DAGBORE  14"
	number.font_size = 64
	number.pixel_size = 0.0052
	number.modulate = Color(0.05, 0.06, 0.05) if drax else Color(0.9, 0.72, 0.45)
	number.outline_size = 0
	for s: float in [-1.0, 1.0]:
		var side_number := number if s < 0.0 else number.duplicate() as Label3D
		side_number.position = Vector3(s * (WIDTH / 2.0 + 0.09), 2.98, 0.4)
		side_number.rotation_degrees.y = s * 90.0
		root.add_child(side_number)
	if lamps:
		for s: float in [-1.0, 1.0]:
			var beam := SpotLight3D.new()
			beam.name = "Headlight"
			beam.light_color = Color(1.0, 0.84, 0.6)
			beam.light_energy = 7.0
			beam.spot_range = 24.0
			beam.spot_angle = 30.0
			beam.position = Vector3(s * 1.08, 1.42, -half - 0.2)
			beam.rotation_degrees.x = -4.0
			root.add_child(beam)
	return root

class_name CourtGate
extends RefCounted
## The gate to the King's Court (KingsDistillery) from the gallery: scrap
## plate and girders bolted round the opening, spikes, chains and a pair of caged
## lamps, with THE COURT sprayed over whatever the sign used to say.
##
## Built in the side's frame with y 0 the gallery floor: the front is at z
## SecondFloor.FACADE_Z, and out from it is -Z.

const SIGN := Vector2(5.2, 1.056)
const SIGN_Y := 2.98


static func build(root: Node3D, gap: Vector2) -> void:
	var face := SecondFloor.FACADE_Z
	var mid := (gap.x + gap.y) / 2.0
	var out := Basis(Vector3.UP, PI)
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	var rust := GrimeMaterials.rusted_metal(Color(0.5, 0.42, 0.38))
	# Three sheets, none of them the same steel, make the sign.
	for k in 3:
		var tint: Color = [Color(0.22, 0.2, 0.17), Color(0.17, 0.19, 0.17), Color(0.24, 0.17, 0.13)][k]
		batch.bevel_box(MegablockKit.metal_panel(tint), Vector3(2.0, 1.0, 0.05), Transform3D(Basis(Vector3.BACK, [0.015, -0.01, 0.02][k]), Vector3(mid + (k - 1) * 1.82, SIGN_Y, face - 0.08 - 0.012 * (k % 2))), 0.01, false)
		for corner: Vector2 in [Vector2(-0.88, -0.42), Vector2(0.88, -0.42), Vector2(-0.88, 0.42), Vector2(0.88, 0.42)]:
			batch.cylinder(iron, 0.028, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(mid + (k - 1) * 1.82 + corner.x, SIGN_Y + corner.y, face - 0.125)), true, false, 6)
	MegablockKit.wall_decal(root, "kings_court", Vector3(mid, SIGN_Y, face - 0.128), SIGN, 180.0)
	# Girders up either side, plates nailed over them, plates nailed over those.
	for s: float in [-1.0, 1.0]:
		var x: float = (gap.x if s < 0.0 else gap.y) + s * 0.16
		BrutalistKit.girder(batch, Vector3(x, 0.0, face - 0.14), Vector3(x, 2.46, face - 0.14), 0.24, false)
		for k in 3:
			var size := Vector3([0.5, 0.42, 0.56][k], [0.7, 0.85, 0.55][k], 0.03)
			batch.box(rust if (k + int(s)) % 2 == 0 else MegablockKit.metal_panel(Color(0.2, 0.18, 0.16)), size, Transform3D(Basis(Vector3.BACK, [0.09, -0.06, 0.13][k] * s), Vector3(x + s * 0.12, [0.5, 1.25, 2.05][k], face - 0.27 - 0.015 * k)), false)
		BrutalistKit.weight_plate(batch, Transform3D(out, Vector3(x + s * 0.12, 1.62, face - 0.34)), 0.2)
		BrutalistKit.spikes(batch, Vector3(x - 0.2, 2.42, face - 0.2), Vector3(x + 0.2, 2.42, face - 0.2), Vector3(0.0, 0.1, -0.34), 0.13)
		# Chains off the sign, and what they've hung on them.
		for k in 2:
			var top := Vector3(x - s * (0.42 + k * 0.34), 2.52, face - 0.16)
			var drop := 0.34 + 0.2 * ((k + int(s)) % 2)
			for link in int(drop / 0.055):
				batch.box(iron, Vector3(0.032, 0.05, 0.012), Transform3D(Basis(Vector3.UP, PI / 2.0 * (link % 2)), top + Vector3.DOWN * link * 0.055), false)
			BrutalistKit.weight_plate(batch, Transform3D(out, top + Vector3.DOWN * (drop + 0.1)), 0.11)
		# A bare bulb in a cage on a bracket.
		var bulb := Vector3(x + s * 0.12, 2.3, face - 0.62)
		batch.rod(iron, 0.018, bulb + Vector3(0.0, 0.14, 0.0), bulb + Vector3(0.0, 0.3, 0.45))
		batch.cylinder(iron, 0.05, 0.08, Transform3D(Basis.IDENTITY, bulb + Vector3(0.0, 0.1, 0.0)), true, false, 8)
		batch.cylinder(MegablockKit.glow(Color(1.0, 0.45, 0.2), 2.5), 0.04, 0.11, Transform3D(Basis.IDENTITY, bulb), true, false, 8)
		for k in 6:
			var way := Vector3(cos(TAU * k / 6.0), 0.0, sin(TAU * k / 6.0)) * 0.07
			batch.rod(iron, 0.005, bulb + way + Vector3.UP * 0.08, bulb + way * 0.6 + Vector3.DOWN * 0.11)
		var light := OmniLight3D.new()
		light.name = "GateLamp"
		light.light_color = Color(1.0, 0.5, 0.26)
		light.light_energy = 0.9
		light.omni_range = 4.5
		light.position = bulb + Vector3(0.0, -0.1, -0.15)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY if s < 0.0 else PracticalLight.Kind.FLUORESCENT))
	batch.build(root, "Gate", false)
	# What gets carried in and out has left its mark.
	MegablockKit.decal(root, "oil", Vector3(mid - 0.4, 0.03, face - 1.2), Vector3(2.6, 0.0, 1.8), 20.0)
	MegablockKit.decal(root, "puddle", Vector3(mid + 1.5, 0.03, face - 1.9), Vector3(1.6, 0.0, 1.1), 70.0)
	GrimeKit.model(root, "old_tyre", Vector3(gap.y + 1.6, 0.0, face - 0.5), 20.0)
	GrimeKit.model(root, "trashbag", Vector3(gap.x - 2.1, 0.0, face - 0.45), 80.0)

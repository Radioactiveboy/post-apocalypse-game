class_name DripWell
extends Node3D
## The light well over the Drip, seven floors of other people's windows with a
## lid on. Nothing up there can be got to: it's what you see when you look up
## from the bottom (TunnelLooks dresses that). TunnelLife shows it only to
## somebody in the service ways, since there's nowhere else it can be seen from
## and DrawDistance would take it for the floors above.

const MIDDLE := Vector2(27.4, 33.4)
const HALF := 6.0
const TOP := 25.0
const LOW := FirstFloorBackways.HEIGHT + FirstFloorBackways.ROOF
const STOREY := 3.05
const TINTS: Array[Color] = [Color(1.0, 0.7, 0.36), Color(1.0, 0.82, 0.55), Color(0.55, 0.85, 1.0), Color(0.75, 1.0, 0.75), Color(1.0, 0.45, 0.3), Color(1.0, 0.6, 0.85)]


func _ready() -> void:
	add_to_group(DrawDistance.KEEP)
	position = Vector3(MIDDLE.x, FirstFloor.FLOOR_Y, MIDDLE.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 727
	for side in 4:
		_wall(side, rng)
	_across(rng)
	_lid()


func _wall(side: int, rng: RandomNumberGenerator) -> void:
	var batch := MeshBatch.new()
	var frame := Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)
	var concrete := TunnelLooks.finish_of("Drip")
	var face := -HALF + FirstFloorBackways.WALL / 2.0
	batch.box(concrete, Vector3(HALF * 2.0 + 0.3, TOP - LOW, 0.3), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, (LOW + TOP) / 2.0, -HALF)))
	var iron := FurnitureKit.black_iron()
	var y := LOW + 0.25
	while y + STOREY < TOP:
		# The edge of each floor, and what's run down the wall from it.
		batch.box(MegablockKit.concrete(), Vector3(11.7, 0.16, 0.12), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, y, face + 0.06)), false)
		for k in 5:
			var x := -4.6 + k * 2.3 + rng.randf_range(-0.12, 0.12)
			var at := frame * Transform3D(Basis.IDENTITY, Vector3(x, y + 1.6, face + 0.012))
			var roll := rng.randf()
			if roll < 0.56:
				var tint: Color = TINTS[rng.randi() % TINTS.size()] * rng.randf_range(0.45, 0.95)
				tint.a = 0.5
				batch.quad(MegablockKit.window_glow(), Vector2(1.3, 1.1), at, tint)
			elif roll < 0.86:
				batch.quad(MegablockKit.flat(Color(0.03, 0.035, 0.04), 0.15, 0.3), Vector2(1.3, 1.1), at)
			else:
				batch.quad(MegablockKit.rusted_metal(), Vector2(1.4, 1.2), at)
			batch.box(MegablockKit.concrete(), Vector3(1.5, 0.09, 0.2), at * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.6, 0.08)), false)
			var extra := rng.randf()
			if extra < 0.3:
				# Somewhere to put the plants, and the children.
				batch.box(iron, Vector3(1.6, 0.05, 0.7), at * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.72, 0.36)), false)
				for b in 9:
					batch.box(iron, Vector3(0.025, 0.7, 0.025), at * Transform3D(Basis.IDENTITY, Vector3(-0.76 + b * 0.19, -0.36, 0.69)), false)
				batch.box(iron, Vector3(1.6, 0.04, 0.04), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.69)), false)
				for s: float in [-0.78, 0.78]:
					batch.box(iron, Vector3(0.04, 0.04, 0.7), at * Transform3D(Basis.IDENTITY, Vector3(s, 0.0, 0.35)), false)
				if rng.randf() < 0.7:
					batch.box(FurnitureKit.cloth([Color(0.4, 0.14, 0.1), Color(0.55, 0.5, 0.4), Color(0.14, 0.24, 0.3)][rng.randi() % 3]), Vector3(rng.randf_range(0.6, 1.2), 0.6, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(0.1, -0.28, 0.73)), false)
			elif extra < 0.5:
				batch.bevel_box(_casing(), Vector3(0.75, 0.5, 0.35), at * Transform3D(Basis.IDENTITY, Vector3(0.1, -0.95, 0.18)), 0.03, false)
				batch.cylinder(iron, 0.19, 0.02, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, -0.95, 0.36)), true)
			elif extra < 0.62:
				batch.box(Scenery.wood(Color(0.35, 0.27, 0.18)), Vector3(1.5, 0.04, 0.7), at * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, 0.7, 0.3)), false)
		y += STOREY
	# Soil pipes, the whole way down.
	for x: float in [-5.4, -2.2 + side * 0.9, 5.2]:
		batch.rod(MegablockKit.rusted_metal(), 0.1, frame * Vector3(x, LOW - 0.1, face + 0.13), frame * Vector3(x, TOP, face + 0.13))
	batch.build(self, "Wall%d" % side, false)


static func _casing() -> StandardMaterial3D:
	return PlantFittings.enamel(Color(0.5, 0.5, 0.44), 0.2, 0.6)


## Washing and wires, from one side of it to the other.
func _across(rng: RandomNumberGenerator) -> void:
	var batch := MeshBatch.new()
	var reach := HALF - 0.2
	for k in 9:
		var y := 4.6 + k * 1.75
		var off := rng.randf_range(-4.4, 4.4)
		if k % 2 == 0:
			WashingLine.hang(batch, Vector3(-reach, y, off), Vector3(reach, y, off), rng, 0.35, 0.72)
		else:
			WashingLine.hang(batch, Vector3(off, y, -reach), Vector3(off, y, reach), rng, 0.35, 0.72)
	for k in 5:
		FloorGrime.sling(batch, Vector3(-reach, 4.2 + k * 2.6, -4.0 + k), Vector3(reach, 4.6 + k * 2.4, 3.0 - k * 1.4), 0.5, 3)
	batch.build(self, "Across", false)


## A grille over the top, and the little that comes down through it.
func _lid() -> void:
	var batch := MeshBatch.new()
	batch.box(MegablockKit.glow(Color(0.42, 0.6, 0.66), 0.8), Vector3(HALF * 2.0, 0.1, HALF * 2.0), Transform3D(Basis.IDENTITY, Vector3(0.0, TOP + 0.5, 0.0)), false)
	for k in 9:
		batch.box(PlantFittings.dark(), Vector3(0.3, 0.3, HALF * 2.0), Transform3D(Basis.IDENTITY, Vector3(-4.8 + k * 1.2, TOP, 0.0)), false)
		batch.box(PlantFittings.dark(), Vector3(HALF * 2.0, 0.2, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, TOP - 0.2, -4.8 + k * 1.2)), false)
	batch.build(self, "Lid", false)
	var down := SpotLight3D.new()
	down.name = "FromAbove"
	down.light_color = Color(0.6, 0.82, 0.9)
	down.light_energy = 5.0
	down.spot_range = 17.0
	down.spot_angle = 34.0
	down.spot_attenuation = 0.6
	down.position = Vector3(0.0, 14.0, 0.0)
	down.rotation_degrees.x = -90.0
	down.set_meta("atmo_driven", true)
	add_child(down)
	for lamp: Array in [[Vector3(-4.6, 3.9, -4.4), Color(1.0, 0.62, 0.3)], [Vector3(4.6, 3.9, 4.4), Color(0.4, 0.9, 1.0)], [Vector3(0.5, 9.5, 0.0), Color(1.0, 0.66, 0.4)]]:
		var light := OmniLight3D.new()
		light.name = "WindowLight"
		light.light_color = lamp[1]
		light.light_energy = 1.3
		light.omni_range = 8.5
		light.position = lamp[0]
		add_child(light)

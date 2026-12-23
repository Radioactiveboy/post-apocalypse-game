class_name Ores
extends RefCounted
## What's in the walls of Deep Shaft 7, by item id (see Items): three plain
## ores Dagbore have a use for, and three metals nobody has seen above
## ground, which they'd rather you didn't ask about. No Krylaton: that's
## deeper, and they haven't said it's what they're after.

enum Form { NUGGETS, SPARS, BEADS }

const PLAIN: Array[String] = ["iron_ore", "copper_ore", "silver_ore"]
const ALIEN: Array[String] = ["veyrite", "ossium", "lachrym"]
## How likely each is, against the others.
const WEIGHTS := {"iron_ore": 5.0, "copper_ore": 4.0, "silver_ore": 2.0, "veyrite": 1.4, "ossium": 1.1, "lachrym": 0.8}
const LOOKS := {
	"iron_ore": {"form": Form.NUGGETS, "color": Color(0.62, 0.22, 0.1), "metal": 0.45, "rough": 0.42, "glow": 0.05},
	"copper_ore": {"form": Form.NUGGETS, "color": Color(0.88, 0.4, 0.18), "metal": 0.75, "rough": 0.34, "glow": 0.05},
	"silver_ore": {"form": Form.NUGGETS, "color": Color(0.6, 0.63, 0.68), "metal": 0.7, "rough": 0.38, "glow": 0.03},
	"veyrite": {"form": Form.SPARS, "color": Color(0.08, 0.8, 0.66), "metal": 0.4, "rough": 0.16, "glow": 0.4},
	"ossium": {"form": Form.SPARS, "color": Color(0.78, 0.7, 0.52), "metal": 0.35, "rough": 0.4, "glow": 0.08},
	"lachrym": {"form": Form.BEADS, "color": Color(0.46, 0.14, 0.95), "metal": 0.85, "rough": 0.06, "glow": 0.5},
}

static var _materials := {}


static func all() -> Array[String]:
	return PLAIN + ALIEN


static func is_alien(id: String) -> bool:
	return id in ALIEN


static func color(id: String) -> Color:
	return LOOKS[id]["color"]


static func material(id: String) -> StandardMaterial3D:
	if not _materials.has(id):
		var look: Dictionary = LOOKS[id]
		var made := StandardMaterial3D.new()
		made.albedo_color = look["color"]
		made.metallic = look["metal"]
		made.metallic_specular = 0.7
		made.roughness = look["rough"]
		if float(look["glow"]) > 0.0:
			made.emission_enabled = true
			made.emission = look["color"]
			made.emission_energy_multiplier = look["glow"]
		_materials[id] = made
	return _materials[id]


## One at random. `strange` above 1 makes the alien metals likelier.
static func pick(rng: RandomNumberGenerator, strange := 1.0) -> String:
	var total := 0.0
	for id: String in WEIGHTS:
		total += WEIGHTS[id] * (strange if is_alien(id) else 1.0)
	var roll := rng.randf() * total
	for id: String in WEIGHTS:
		roll -= WEIGHTS[id] * (strange if is_alien(id) else 1.0)
		if roll <= 0.0:
			return id
	return PLAIN[0]


## How many pieces of it `inventory` is carrying: all kinds, or just the
## alien metals.
static func carried(inventory: Inventory, only_alien := false) -> int:
	var pieces := 0
	for id in ALIEN if only_alien else all():
		pieces += inventory.count(id)
	return pieces


## Bits of `id` growing out of the XY plane toward +Z under `parent`, within
## `reach` metres, as one mesh.
static func growth(parent: Node3D, id: String, count: int, reach: float, size: float, rng: RandomNumberGenerator) -> MeshInstance3D:
	var spots: Array[Vector3] = []
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * reach
		spots.append(Vector3(cos(a) * r * 1.25, sin(a) * r * 0.8, 0.0))
	match int(LOOKS[id]["form"]):
		Form.SPARS:
			var points: Array = []
			for spot in spots:
				var way := Vector3(spot.x * 1.1 + rng.randf_range(-0.3, 0.3), spot.y + rng.randf_range(-0.1, 0.5), 0.75)
				var long := size * rng.randf_range(1.4, 3.6)
				points.append([spot - Vector3(0.0, 0.0, 0.1), way, long, size * rng.randf_range(0.26, 0.5)])
			return RockKit.spars(parent, "Ore", points, material(id))
		Form.BEADS:
			var st := SurfaceTool.new()
			var ball := SphereMesh.new()
			ball.radial_segments = 18
			ball.rings = 9
			for spot in spots:
				var big := size * rng.randf_range(0.35, 1.0)
				# Hanging, as if it had run and thought better of it.
				st.append_from(ball, 0, Transform3D(Basis.from_scale(Vector3(big, big * rng.randf_range(1.0, 1.6), big)), spot + Vector3(0.0, 0.0, big * 0.2)))
			var beads := MeshInstance3D.new()
			beads.name = "Ore"
			beads.mesh = st.commit()
			beads.material_override = material(id)
			parent.add_child(beads)
			return beads
	var rocks: Array = []
	for spot in spots:
		rocks.append([spot, size * rng.randf_range(0.45, 1.0)])
	return RockKit.boulders(parent, "Ore", rocks, rng, material(id))

class_name ApartmentInterior
extends Node3D
## Inside one of the first-floor flats (Apartments.UNITS), loaded as its own
## area through AreaLoader like the Wesland Working Terminus. A hab unit is
## one bare room: a bunk behind a curtain, a table and a stool or two, a hot
## plate on a shelf, a water drum, a locker. Whatever the tenant cares about
## (a shrine, a mirror, a set of weights) is the only colour in it.
##
## Lockers and footlockers are Stashes whose contents and locks are kept in
## Apartments.state, so what you take stays taken. If someone's home they
## react to you coming in (Occupant); if you killed them, they're gone when
## you come back, and there's a stain where they were.
##
## Local layout, in metres, +Z toward the front door:
##   room   x -HALF_WIDTH .. HALF_WIDTH, z -DEPTH .. 0, ceiling HEIGHT
##   door   x -0.6 .. 0.6 in the front wall at z = 0

const HALF_WIDTH := 3.2
const DEPTH := 7.0
const HEIGHT := 2.8
const WALL := 0.25
## Where the stashes stand (local), by their key in the unit's "stashes".
const STASH_SPOTS := {
	"locker": Vector3(2.75, 0.0, -5.2),
	"footlocker": Vector3(-1.45, 0.0, -6.5),
	"tin": Vector3(-0.2, 1.05, -6.75),
	"crate": Vector3(2.4, 0.0, -1.3),
}
## Where the tenant is when you walk in, what they're looking at, and where a
## frightened one backs off to (local).
const HOME_SPOTS := {
	"widow": [Vector3(-0.2, 0.0, -5.6), Vector3(-0.2, 1.1, -7.0), Vector3(-2.55, 0.0, -3.9)],
	"docker": [Vector3(0.9, 0.0, -2.6), Vector3(0.0, 1.5, 0.0), Vector3.INF],
}

## Which unit (an id in Apartments.UNITS).
var unit_id := ""
var occupant: Occupant

var _unit: Dictionary
var _room: Dictionary
var _stashes := {}
var _wall: Material
var _concrete: Material
var _dark: Material
var _steel: Material
var _wood: Material


func _ready() -> void:
	_unit = Apartments.unit(unit_id)
	_room = _unit.get("room", {})
	_wall = MegablockKit.metal_panel(Color(0.42, 0.44, 0.4))
	_concrete = MegablockKit.concrete()
	_dark = MegablockKit.metal_panel(Color(0.2, 0.2, 0.2))
	_steel = MegablockKit.metal_panel(Color(0.45, 0.45, 0.43))
	_wood = MegablockKit.flat(Color(0.3, 0.22, 0.15), 0.85)
	_build_shell()
	_build_bunk()
	_build_kitchen()
	_build_table()
	_build_extras()
	_build_light()
	_add_stashes()
	_add_tenant()
	Apartments.state_of(unit_id)["broken_in"] = true


func _exit_tree() -> void:
	# Remember what was opened and searched (the contents are shared already).
	var saved: Dictionary = Apartments.state_of(unit_id)["stashes"]
	for key: String in _stashes:
		var stash := _stashes[key] as Stash
		if is_instance_valid(stash) and saved.has(key):
			saved[key]["locked"] = stash.locked
			saved[key]["searched"] = stash.searched
			saved[key]["picked"] = stash.picked


## Where the player appears: just inside the door, facing in.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, -1.7))


# --- The room -------------------------------------------------------------------

func _build_shell() -> void:
	var batch := MeshBatch.new()
	var mid := -DEPTH / 2.0
	batch.box(MegablockKit.concrete_floor(), Vector3(HALF_WIDTH * 2.0, 0.4, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.2, mid)))
	batch.box(_concrete, Vector3(HALF_WIDTH * 2.0, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT + 0.15, mid)))
	for side: float in [-1.0, 1.0]:
		batch.box(_wall, Vector3(WALL, HEIGHT, DEPTH), Transform3D(Basis.IDENTITY, Vector3(side * (HALF_WIDTH + WALL / 2.0), HEIGHT / 2.0, mid)))
		# Front wall either side of the door.
		var span := HALF_WIDTH - 0.6
		batch.box(_wall, Vector3(span, HEIGHT, WALL), Transform3D(Basis.IDENTITY, Vector3(side * (0.6 + span / 2.0), HEIGHT / 2.0, WALL / 2.0)))
		# A dark skirting band, scuffed.
		batch.box(_dark, Vector3(0.03, 0.25, DEPTH), Transform3D(Basis.IDENTITY, Vector3(side * (HALF_WIDTH - 0.015), 0.125, mid)), false)
	batch.box(_wall, Vector3(1.2, HEIGHT - 2.2, WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.2 + (HEIGHT - 2.2) / 2.0, WALL / 2.0)))
	batch.box(_wall, Vector3(HALF_WIDTH * 2.0 + WALL * 2.0, HEIGHT, WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT / 2.0, -DEPTH - WALL / 2.0)))
	# The inside of the front door, its bolts and a chain.
	batch.box(MegablockKit.metal_panel(Color(0.38, 0.36, 0.34)), Vector3(1.1, 2.2, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.0)))
	batch.box(_dark, Vector3(0.25, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.38, 1.05, -0.05)), false)
	batch.box(_dark, Vector3(0.18, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.38, 1.5, -0.05)), false)
	batch.rod(_steel, 0.01, Vector3(0.48, 1.6, -0.05), Vector3(0.62, 1.48, -0.05))
	# Pipes along the ceiling, a vent in the back wall.
	batch.rod(MegablockKit.rusted_metal(), 0.06, Vector3(HALF_WIDTH - 0.2, HEIGHT - 0.2, 0.0), Vector3(HALF_WIDTH - 0.2, HEIGHT - 0.2, -DEPTH))
	batch.rod(_steel, 0.035, Vector3(HALF_WIDTH - 0.4, HEIGHT - 0.15, 0.0), Vector3(HALF_WIDTH - 0.4, HEIGHT - 0.15, -DEPTH))
	batch.box(_dark, Vector3(0.6, 0.4, 0.05), Transform3D(Basis.IDENTITY, Vector3(1.8, 2.2, -DEPTH + 0.02)), false)
	for k in 5:
		batch.box(_steel, Vector3(0.56, 0.025, 0.03), Transform3D(Basis.IDENTITY, Vector3(1.8, 2.05 + k * 0.075, -DEPTH + 0.05)), false)
	batch.build(self, "Shell")
	MegablockKit.decal(self, "dirt", Vector3(0.0, 0.0, -1.2), Vector3(1.6, 0.0, 1.4), 0.0)
	MegablockKit.wall_decal(self, "dirt", Vector3(-HALF_WIDTH + 0.01, 1.0, -2.5), Vector2(1.8, 1.4), 90.0)
	# What the Block says on every wall, and a ration chit pinned by the door.
	_sign("WORK  ·  OBEY  ·  ENDURE", Vector3(HALF_WIDTH - 0.02, 1.9, -3.4), -90.0, 30, Color(0.75, 0.68, 0.55))
	var notice := MeshBatch.new()
	notice.quad(MegablockKit.flat(Color(0.82, 0.78, 0.66)), Vector2(0.22, 0.3), Transform3D(Basis.IDENTITY, Vector3(-0.9, 1.5, -0.01)))
	notice.quad(MegablockKit.flat(Color(0.7, 0.64, 0.5)), Vector2(0.3, 0.2), Transform3D(Basis(Vector3.BACK, 0.1), Vector3(-1.25, 1.35, -0.012)))
	notice.build(self, "Notices", false)
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Leave the apartment"
	exit.target = "megablock"
	exit.position = Vector3(0.0, 0.0, -0.6)
	exit.size = Vector3(1.2, 2.2, 1.0)
	add_child(exit)


## A steel bunk along the west wall behind a curtain on a wire: thin
## mattress, a folded blanket, a flat pillow.
func _build_bunk() -> void:
	var batch := MeshBatch.new()
	var bunk := Transform3D(Basis.IDENTITY, Vector3(-HALF_WIDTH + 0.5, 0.0, -5.95))
	batch.box(_steel, Vector3(0.9, 0.08, 2.0), bunk * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)))
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.95, 0.95]:
			batch.box(_dark, Vector3(0.05, 0.42, 0.05), bunk * Transform3D(Basis.IDENTITY, Vector3(x, 0.21, z)), false)
	batch.box(MegablockKit.flat(Color(0.55, 0.52, 0.45), 0.95), Vector3(0.84, 0.1, 1.94), bunk * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.51, 0.0)), false)
	var blanket: Color = _room.get("blanket", Color(0.3, 0.3, 0.3))
	batch.box(MegablockKit.flat(blanket, 0.95), Vector3(0.86, 0.04, 1.2), bunk * Transform3D(Basis(Vector3.UP, 0.04), Vector3(0.0, 0.575, 0.32)), false)
	batch.box(MegablockKit.flat(Color(0.7, 0.68, 0.62), 0.95), Vector3(0.55, 0.08, 0.32), bunk * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, -0.78)), false)
	# The curtain: a wire across, a stained sheet hung from half of it.
	var wire_z := -4.55
	batch.rod(_dark, 0.008, Vector3(-HALF_WIDTH, 2.1, wire_z), Vector3(-0.6, 2.1, wire_z))
	batch.quad(MegablockKit.flat(Color(0.5, 0.46, 0.38), 0.95), Vector2(1.5, 1.9), Transform3D(Basis.IDENTITY, Vector3(-HALF_WIDTH + 0.8, 1.15, wire_z)), Color.WHITE, true)
	for k in 6:
		batch.box(_dark, Vector3(0.02, 0.06, 0.02), Transform3D(Basis.IDENTITY, Vector3(-HALF_WIDTH + 0.1 + k * 0.27, 2.08, wire_z)), false)
	# A shelf over the bunk: a tin cup, a book of hymns, a pict.
	batch.box(_wood, Vector3(0.25, 0.03, 1.0), Transform3D(Basis.IDENTITY, Vector3(-HALF_WIDTH + 0.14, 1.5, -6.3)), false)
	batch.cylinder(_steel, 0.035, 0.08, Transform3D(Basis.IDENTITY, Vector3(-HALF_WIDTH + 0.14, 1.555, -6.6)))
	batch.box(MegablockKit.flat(Color(0.35, 0.1, 0.08)), Vector3(0.14, 0.2, 0.04), Transform3D(Basis(Vector3.UP, 0.2), Vector3(-HALF_WIDTH + 0.15, 1.615, -6.2)), false)
	batch.quad(MegablockKit.flat(Color(0.6, 0.55, 0.45)), Vector2(0.16, 0.2), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-HALF_WIDTH + 0.01, 1.85, -5.9)))
	batch.build(self, "Bunk")


## A hot plate and a pan on a steel shelf, a kettle, a water drum.
func _build_kitchen() -> void:
	var batch := MeshBatch.new()
	var x := HALF_WIDTH - 0.3
	batch.box(_steel, Vector3(0.5, 0.05, 1.3), Transform3D(Basis.IDENTITY, Vector3(x, 0.9, -3.2)))
	batch.box(_steel, Vector3(0.5, 0.05, 1.3), Transform3D(Basis.IDENTITY, Vector3(x, 0.3, -3.2)), false)
	for z: float in [-3.8, -2.6]:
		batch.box(_dark, Vector3(0.04, 0.9, 0.04), Transform3D(Basis.IDENTITY, Vector3(x - 0.22, 0.45, z)), false)
	batch.add_solid(Vector3(0.5, 0.9, 1.3), Transform3D(Basis.IDENTITY, Vector3(x, 0.45, -3.2)))
	batch.box(_dark, Vector3(0.4, 0.07, 0.35), Transform3D(Basis.IDENTITY, Vector3(x, 0.96, -3.5)), false)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.35, 0.12), 1.2), 0.1, 0.01, Transform3D(Basis.IDENTITY, Vector3(x, 1.0, -3.5)))
	batch.cylinder(_steel, 0.13, 0.07, Transform3D(Basis.IDENTITY, Vector3(x, 1.04, -3.5)))
	batch.cylinder(MegablockKit.metal_panel(Color(0.5, 0.42, 0.3)), 0.08, 0.16, Transform3D(Basis.IDENTITY, Vector3(x, 1.0, -2.95)))
	# Ration tins on the lower shelf.
	for k in 3:
		batch.cylinder(MegablockKit.metal_panel(Color(0.6, 0.5, 0.3)), 0.04, 0.1, Transform3D(Basis.IDENTITY, Vector3(x - 0.05, 0.38, -3.6 + k * 0.12)))
	# The water drum, with a tap.
	var drum := Vector3(x - 0.05, 0.0, -2.05)
	batch.cylinder(MegablockKit.metal_panel(Color(0.25, 0.35, 0.42)), 0.28, 0.85, Transform3D(Basis.IDENTITY, drum + Vector3(0.0, 0.425, 0.0)), true, true)
	batch.rod(_steel, 0.02, drum + Vector3(-0.28, 0.2, 0.0), drum + Vector3(-0.38, 0.18, 0.0))
	batch.build(self, "Kitchen")


## A small table, a stool or two, a bowl.
func _build_table() -> void:
	var batch := MeshBatch.new()
	var at := Vector3(0.6, 0.0, -3.6)
	batch.box(_wood, Vector3(1.0, 0.05, 0.7), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.75, 0.0)))
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.3, 0.3]:
			batch.box(_dark, Vector3(0.04, 0.73, 0.04), Transform3D(Basis.IDENTITY, at + Vector3(x, 0.365, z)), false)
	batch.add_solid(Vector3(1.0, 0.75, 0.7), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.375, 0.0)))
	batch.cylinder(MegablockKit.flat(Color(0.55, 0.5, 0.42)), 0.09, 0.05, Transform3D(Basis.IDENTITY, at + Vector3(0.2, 0.8, 0.05)))
	batch.box(MegablockKit.flat(Color(0.8, 0.76, 0.64)), Vector3(0.2, 0.01, 0.28), Transform3D(Basis(Vector3.UP, 0.4), at + Vector3(-0.25, 0.78, -0.05)), false)
	var stools := 1 if _unit["occupant"] == "" else 2
	for k in stools:
		var stool := at + Vector3(-0.2 + k * 0.7, 0.0, 0.6 - k * 1.2)
		batch.cylinder(_dark, 0.025, 0.45, Transform3D(Basis.IDENTITY, stool + Vector3(0.0, 0.225, 0.0)))
		batch.cylinder(_wood, 0.18, 0.05, Transform3D(Basis.IDENTITY, stool + Vector3(0.0, 0.47, 0.0)))
	batch.build(self, "Table")


## Whatever this tenant has that the others don't.
func _build_extras() -> void:
	var batch := MeshBatch.new()
	if _room.has("rug"):
		batch.quad(MegablockKit.flat(_room["rug"], 0.98), Vector2(1.6, 1.1), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.4, 0.012, -2.2)))
	if _room.get("shrine", false):
		# A shelf of candles under a tin aquila and a picture of the Emperor.
		var shelf := Vector3(-0.2, 1.0, -DEPTH + 0.18)
		batch.box(_wood, Vector3(1.2, 0.05, 0.32), Transform3D(Basis.IDENTITY, shelf))
		batch.box(_wood, Vector3(0.06, 0.25, 0.06), Transform3D(Basis.IDENTITY, shelf + Vector3(-0.5, -0.15, 0.0)), false)
		batch.box(_wood, Vector3(0.06, 0.25, 0.06), Transform3D(Basis.IDENTITY, shelf + Vector3(0.5, -0.15, 0.0)), false)
		var brass := MegablockKit.metal_panel(Color(0.75, 0.58, 0.25))
		batch.box(brass, Vector3(0.08, 0.3, 0.02), Transform3D(Basis.IDENTITY, shelf + Vector3(0.0, 0.75, -0.14)), false)
		for side: float in [-1.0, 1.0]:
			for k in 3:
				var span := 0.28 - k * 0.07
				batch.box(brass, Vector3(span, 0.035, 0.02), Transform3D(Basis(Vector3.BACK, side * (0.35 - k * 0.18)), shelf + Vector3(side * (0.04 + span / 2.0), 0.8 - k * 0.06, -0.14)), false)
		batch.quad(MegablockKit.flat(Color(0.75, 0.62, 0.35)), Vector2(0.4, 0.5), Transform3D(Basis.IDENTITY, shelf + Vector3(0.0, 0.4, -0.15)))
		batch.quad(MegablockKit.flat(Color(0.35, 0.06, 0.05), 0.95), Vector2(0.3, 0.6), Transform3D(Basis.IDENTITY, shelf + Vector3(-0.42, 0.45, -0.149)))
		var candles: int = _room.get("candles", 3)
		for k in candles:
			var c := shelf + Vector3(-0.5 + k * (1.0 / maxf(candles - 1, 1)), 0.0, 0.06)
			var tall := 0.08 + (k % 3) * 0.04
			batch.cylinder(MegablockKit.flat(Color(0.9, 0.85, 0.7)), 0.02, tall, Transform3D(Basis.IDENTITY, c + Vector3(0.0, 0.025 + tall / 2.0, 0.0)))
			batch.box(MegablockKit.glow(Color(1.0, 0.7, 0.3), 4.0), Vector3(0.012, 0.03, 0.012), Transform3D(Basis.IDENTITY, c + Vector3(0.0, 0.05 + tall, 0.0)), false)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.65, 0.3)
		glow.light_energy = 0.8
		glow.omni_range = 2.6
		glow.position = shelf + Vector3(0.0, 0.3, 0.3)
		add_child(PracticalLight.make(glow, PracticalLight.Kind.FIRE))
	if _room.get("mirror", false):
		# A cracked mirror over a basin.
		var at := Vector3(-HALF_WIDTH + 0.02, 1.5, -2.2)
		var face := Basis(Vector3.UP, PI / 2.0)
		batch.quad(MegablockKit.flat(Color(0.55, 0.6, 0.62), 0.1, 0.8), Vector2(0.4, 0.5), Transform3D(face, at))
		batch.box(_dark, Vector3(0.45, 0.02, 0.02), Transform3D(face * Basis(Vector3.BACK, 0.6), at + Vector3(0.005, 0.0, 0.0)), false)
		batch.box(_steel, Vector3(0.35, 0.12, 0.45), Transform3D(face, Vector3(-HALF_WIDTH + 0.2, 0.9, -2.2)))
	if _room.get("weights", false):
		# A bar with scrap-plate weights and a bench made of a crate.
		var bar := Vector3(-1.0, 0.12, -1.8)
		batch.rod(_steel, 0.02, bar + Vector3(-0.7, 0.0, 0.0), bar + Vector3(0.7, 0.0, 0.0))
		for side: float in [-1.0, 1.0]:
			batch.cylinder(_dark, 0.12, 0.06, Transform3D(Basis(Vector3.BACK, PI / 2.0), bar + Vector3(side * 0.55, 0.0, 0.0)))
			batch.cylinder(_dark, 0.12, 0.06, Transform3D(Basis(Vector3.BACK, PI / 2.0), bar + Vector3(side * 0.47, 0.0, 0.0)))
	var bottles: int = _room.get("bottles", 0)
	for k in bottles:
		var row := floori(k / 3.0)
		var at := Vector3(-0.6 + (k % 3) * 0.12 + row * 0.6, 0.0, -6.7 + row * 0.1)
		var standing := k % 4 != 3
		var xform := Transform3D(Basis.IDENTITY if standing else Basis(Vector3.BACK, PI / 2.0), at + Vector3(0.0, 0.13 if standing else 0.04, 0.0))
		batch.cylinder(MegablockKit.flat(Color(0.2, 0.32, 0.18), 0.2, 0.1), 0.04, 0.26, xform)
	if not batch.is_empty():
		batch.build(self, "Belongings")
	if _room.is_empty():
		return
	MegablockKit.litter(self, Vector3(0.5, 0.0, -4.0), 2.0, 8 if _unit["occupant"] == "" else 5, unit_id.hash())


## One bare bulb on a flex in the middle of the ceiling.
func _build_light() -> void:
	var batch := MeshBatch.new()
	var at := Vector3(0.3, HEIGHT - 0.55, -3.4)
	batch.rod(_dark, 0.008, at + Vector3(0.0, 0.55, 0.0), at + Vector3(0.0, 0.06, 0.0))
	batch.cylinder(_dark, 0.03, 0.05, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.05, 0.0)))
	var bulb := MegablockKit.glow(Color(1.0, 0.82, 0.55), 3.5).duplicate() as StandardMaterial3D
	batch.cylinder(bulb, 0.04, 0.09, Transform3D(Basis.IDENTITY, at + Vector3(0.0, -0.02, 0.0)))
	batch.build(self, "Bulb", false)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.55)
	light.light_energy = 1.8
	light.omni_range = 7.5
	light.shadow_enabled = true
	light.position = at + Vector3(0.0, -0.15, 0.0)
	var kind := PracticalLight.Kind.FLUORESCENT if _unit["occupant"] == "" else PracticalLight.Kind.STEADY
	add_child(PracticalLight.make(light, kind, bulb))
	# A little bounce off the floor so the corners aren't black.
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.6, 0.65, 0.7)
	fill.light_energy = 0.35
	fill.omni_range = 6.0
	fill.position = Vector3(0.0, 0.8, -1.4)
	add_child(fill)


# --- Things to search ------------------------------------------------------------

func _add_stashes() -> void:
	var specs: Dictionary = _unit.get("stashes", {})
	var saved: Dictionary = Apartments.state_of(unit_id)["stashes"]
	var batch := MeshBatch.new()
	for key: String in specs:
		var spec: Dictionary = specs[key]
		var keep: Dictionary = saved[key]
		var pos: Vector3 = STASH_SPOTS.get(key, Vector3(0.0, 0.0, -5.0))
		match key:
			"locker":
				var face := Transform3D(Basis(Vector3.UP, -PI / 2.0), pos + Vector3(0.15, 0.0, 0.0))
				batch.box(MegablockKit.metal_panel(Color(0.36, 0.4, 0.36)), Vector3(0.8, 1.95, 0.5), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.975, 0.0)))
				batch.box(_dark, Vector3(0.02, 1.8, 0.02), face * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.95, 0.26)), false)
				for k in 4:
					batch.box(_dark, Vector3(0.3, 0.02, 0.01), face * Transform3D(Basis.IDENTITY, Vector3(-0.2, 1.65 + k * 0.05, 0.255)), false)
				batch.box(MegablockKit.metal_panel(Color(0.7, 0.55, 0.28)), Vector3(0.04, 0.12, 0.04), face * Transform3D(Basis.IDENTITY, Vector3(0.08, 1.0, 0.27)), false)
				pos += Vector3(-0.35, 0.0, 0.0)
			"footlocker":
				batch.box(MegablockKit.metal_panel(Color(0.32, 0.34, 0.26)), Vector3(0.7, 0.4, 0.42), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.2, 0.0)))
				batch.box(_dark, Vector3(0.72, 0.03, 0.44), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.33, 0.0)), false)
				batch.box(MegablockKit.metal_panel(Color(0.6, 0.55, 0.45)), Vector3(0.06, 0.08, 0.03), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.3, 0.23)), false)
			"tin":
				batch.cylinder(MegablockKit.metal_panel(Color(0.55, 0.12, 0.1)), 0.09, 0.1, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.08, 0.0)))
				batch.cylinder(MegablockKit.metal_panel(Color(0.75, 0.58, 0.25)), 0.095, 0.015, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.135, 0.0)))
				pos += Vector3(0.0, -0.3, 0.0)
			"crate":
				MegablockKit.crate(self, pos, 15.0, "cargo")
		var stash := Stash.new()
		stash.name = key.to_pascal_case()
		stash.label = spec["label"]
		stash.description = spec["description"]
		stash.lock_level = spec["lock"]
		stash.contents = keep["contents"]
		stash.locked = keep["locked"]
		stash.searched = keep["searched"]
		stash.picked = keep["picked"]
		stash.position = pos
		add_child(stash)
		_stashes[key] = stash
	if not batch.is_empty():
		batch.build(self, "Stashes")


# --- Who's home -----------------------------------------------------------------

func _add_tenant() -> void:
	var kind: String = _unit["occupant"]
	if kind == "":
		return
	var state := Apartments.state_of(unit_id)
	if state["occupant"] == "dead":
		# They're gone; the recyclers have been. A stain where they lay.
		MegablockKit.decal(self, "oil", Vector3(-0.4, 0.0, -4.2), Vector3(1.4, 0.0, 1.0), 30.0)
		return
	var again: bool = state["broken_in"]
	var spots: Array = HOME_SPOTS[kind]
	occupant = Occupant.new()
	occupant.name = "Tenant"
	occupant.setup(kind, unit_id)
	occupant.position = spots[0]
	if spots[2] != Vector3.INF:
		occupant.cower_spot = to_global(spots[2])
	add_child(occupant)
	occupant.face(to_global(spots[1]))
	var bar := EnemyHealthBar.new()
	bar.name = "TenantHealthBar"
	add_child(bar)
	bar.bind(occupant)
	# Once the loading card has faded: they see you.
	get_tree().create_timer(AreaLoader.MIN_LOAD_TIME + 0.4).timeout.connect(func() -> void:
		if is_instance_valid(occupant) and occupant.is_inside_tree():
			var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
			if player:
				occupant.alarm(player, again))


func _sign(text: String, pos: Vector3, rot_y_deg: float, font_size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.004
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)

class_name ApartmentInterior
extends Node3D
## Inside one of the first-floor flats (Apartments.UNITS), loaded as its own
## area through AreaLoader like the Wesland Working Terminus. A hab unit is
## one bare room, or two (FlatSideRooms): a bunk behind a curtain, a table and a stool or two, a hot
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
	"case": Vector3(FlatSideRooms.LEFT + 0.5, 0.0, FlatSideRooms.FRONT - 0.55),
}
## Where the tenant is when you walk in, what they're looking at, and where a
## frightened one backs off to (local).
const HOME_SPOTS := {
	"widow": [Vector3(-0.2, 0.0, -5.6), Vector3(-0.2, 1.1, -7.0), Vector3(-2.55, 0.0, -3.9)],
	"docker": [Vector3(0.9, 0.0, -2.6), Vector3(0.0, 1.5, 0.0), Vector3.INF],
	"addict": [Vector3(-1.7, 0.0, -4.9), Vector3(-2.6, 0.3, -6.0), Vector3.INF],
	"veteran": [Vector3(-0.2, 0.0, -3.0), Vector3(0.0, 1.5, 0.0), Vector3.INF],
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
	_wall = MegablockKit.metal_panel(_room.get("wall", Color(0.42, 0.44, 0.4)))
	_concrete = MegablockKit.old_room()
	_dark = MegablockKit.metal_panel(Color(0.2, 0.2, 0.2))
	_steel = MegablockKit.metal_panel(Color(0.45, 0.45, 0.43))
	_wood = MegablockKit.flat(Color(0.3, 0.22, 0.15), 0.85)
	_build_shell()
	_build_bunk()
	_build_kitchen()
	_build_table()
	_build_extras()
	_build_light()
	if _room.has("side"):
		FlatSideRooms.build(self, _room["side"], _wall)
	_add_stashes()
	_add_tenant()
	if not Apartments.is_welcome(unit_id):
		Apartments.state_of(unit_id)["broken_in"] = true
	add_to_group("saved_interior")


func _exit_tree() -> void:
	remember()


## Notes what's been opened and searched (the contents are shared already),
## on the way out and when the game's saved.
func remember() -> void:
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
	batch.box(MegablockKit.old_room(), Vector3(HALF_WIDTH * 2.0, 0.4, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.2, mid)))
	batch.box(_concrete, Vector3(HALF_WIDTH * 2.0, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT + 0.15, mid)))
	for side: float in [-1.0, 1.0]:
		if side < 0.0 and _room.has("side"):
			_wall_with_doorway(batch)
		else:
			batch.box(_wall, Vector3(WALL, HEIGHT, DEPTH), Transform3D(Basis.IDENTITY, Vector3(side * (HALF_WIDTH + WALL / 2.0), HEIGHT / 2.0, mid)))
			# A dark skirting band, scuffed.
			batch.box(_dark, Vector3(0.03, 0.25, DEPTH), Transform3D(Basis.IDENTITY, Vector3(side * (HALF_WIDTH - 0.015), 0.125, mid)), false)
		# Front wall either side of the door.
		var span := HALF_WIDTH - 0.6
		batch.box(_wall, Vector3(span, HEIGHT, WALL), Transform3D(Basis.IDENTITY, Vector3(side * (0.6 + span / 2.0), HEIGHT / 2.0, WALL / 2.0)))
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
	# Structure: chamfered pilasters down the side walls, two beams across
	# the ceiling, and a steel threshold plate inside the door.
	var concrete := FurnitureKit.cast_concrete()
	for side: float in [-1.0, 1.0]:
		for z: float in [-1.0, -DEPTH + 0.15]:
			batch.bevel_box(concrete, Vector3(0.22, HEIGHT, 0.3), Transform3D(Basis.IDENTITY, Vector3(side * (HALF_WIDTH - 0.08), HEIGHT / 2.0, z)), 0.03, false)
	for z: float in [-1.0, -4.3]:
		batch.bevel_box(concrete, Vector3(HALF_WIDTH * 2.0, 0.28, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT - 0.14, z)), 0.03, false)
	batch.bevel_box(GrimeMaterials.floor_plate(), Vector3(1.3, 0.02, 0.7), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, -0.4)), 0.006, false)
	batch.build(self, "Shell")
	MegablockKit.decal(self, "dirt", Vector3(0.0, 0.0, -1.2), Vector3(1.6, 0.0, 1.4), 0.0)
	MegablockKit.wall_decal(self, "dirt", Vector3(-HALF_WIDTH + 0.01, 1.0, -2.1), Vector2(1.8, 1.4), 90.0)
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


## The west wall, with the way through to the other room in it.
func _wall_with_doorway(batch: MeshBatch) -> void:
	var x := -HALF_WIDTH - WALL / 2.0
	var door := FlatSideRooms.DOOR
	for span: Vector2 in [Vector2(-DEPTH, door.x), Vector2(door.y, 0.0)]:
		var length := span.y - span.x
		var z := (span.x + span.y) / 2.0
		batch.box(_wall, Vector3(WALL, HEIGHT, length), Transform3D(Basis.IDENTITY, Vector3(x, HEIGHT / 2.0, z)))
		batch.box(_dark, Vector3(0.03, 0.25, length), Transform3D(Basis.IDENTITY, Vector3(-HALF_WIDTH + 0.015, 0.125, z)), false)
	var top := FlatSideRooms.DOOR_HEIGHT
	batch.box(_wall, Vector3(WALL, HEIGHT - top, door.y - door.x), Transform3D(Basis.IDENTITY, Vector3(x, (HEIGHT + top) / 2.0, (door.x + door.y) / 2.0)))
	# Framed in angle iron, and no door: nobody has a door to spare.
	for z: float in [door.x + 0.03, door.y - 0.03]:
		batch.box(_dark, Vector3(WALL + 0.06, top, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, top / 2.0, z)), false)
	batch.box(_dark, Vector3(WALL + 0.06, 0.06, door.y - door.x), Transform3D(Basis.IDENTITY, Vector3(x, top - 0.03, (door.x + door.y) / 2.0)), false)


## A tube-frame bunk along the west wall behind a pleated curtain on a
## wire, and a shelf over it with a tin cup, a book of hymns and a pict.
func _build_bunk() -> void:
	var blanket: Color = _room.get("blanket", Color(0.3, 0.3, 0.3))
	var bed := Vector3(-HALF_WIDTH + 0.55, 0.0, -5.95)
	if _room.get("mattress", false):
		_build_floor_mattress(bed, blanket)
		return
	FurnitureKit.bunk(self, bed, 0.0, blanket)
	if _room.get("remains", false):
		_build_remains(bed + Vector3(0.0, 0.5, 0.0), blanket)
	var wire_z := -4.55
	# Somebody's pulled the curtain back to look, and left it.
	var drawn := 0.45 if _room.get("remains", false) else 1.5
	FurnitureKit.curtain(self, Vector3(-HALF_WIDTH, 2.1, wire_z), Vector3(-HALF_WIDTH + drawn, 2.1, wire_z), 1.95, Color(0.5, 0.46, 0.38))
	FurnitureKit.wall_shelf(self, Vector3(-HALF_WIDTH, 1.5, -6.3), 90.0, 1.0, false)
	var batch := MeshBatch.new()
	batch.cylinder(_steel, 0.035, 0.08, Transform3D(Basis.IDENTITY, Vector3(-HALF_WIDTH + 0.14, 1.555, -6.6)))
	batch.bevel_box(MegablockKit.flat(Color(0.35, 0.1, 0.08)), Vector3(0.04, 0.2, 0.14), Transform3D(Basis(Vector3.UP, 0.2), Vector3(-HALF_WIDTH + 0.15, 1.615, -6.2)), 0.008, false)
	batch.quad(MegablockKit.flat(Color(0.6, 0.55, 0.45)), Vector2(0.16, 0.2), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-HALF_WIDTH + 0.01, 1.85, -5.9)))
	batch.build(self, "Bunk")


## No bunk, just a stained mattress dragged onto the floor, a blanket in a
## heap, and the curtain torn down and used as a second blanket.
func _build_floor_mattress(at: Vector3, blanket: Color) -> void:
	var batch := MeshBatch.new()
	var ticking := MegablockKit.flat(Color(0.52, 0.48, 0.38), 0.95)
	batch.bevel_box(ticking, Vector3(0.9, 0.16, 1.9), Transform3D(Basis(Vector3.UP, 0.08), at + Vector3(0.1, 0.08, 0.0)), 0.05)
	var cloth := MegablockKit.flat(blanket, 0.95)
	batch.bevel_box(cloth, Vector3(0.8, 0.09, 0.9), Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.BACK, 0.06), at + Vector3(0.15, 0.2, 0.3)), 0.04, false)
	batch.bevel_box(cloth, Vector3(0.5, 0.14, 0.45), Transform3D(Basis(Vector3.UP, -0.5), at + Vector3(0.35, 0.22, -0.4)), 0.06, false)
	batch.bevel_box(MegablockKit.flat(Color(0.5, 0.46, 0.38), 0.95), Vector3(1.2, 0.05, 0.7), Transform3D(Basis(Vector3.UP, 1.2), at + Vector3(0.6, 0.025, 1.2)), 0.02, false)
	batch.bevel_box(MegablockKit.flat(Color(0.7, 0.68, 0.6), 0.95), Vector3(0.45, 0.1, 0.3), Transform3D(Basis(Vector3.UP, 0.15), at + Vector3(0.0, 0.21, -0.75)), 0.04, false)
	batch.build(self, "Mattress")
	MegablockKit.decal(self, "oil", at + Vector3(0.6, 0.0, 0.4), Vector3(1.2, 0.0, 0.9), 70.0)
	# The curtain wire's still up, with nothing on it.
	var wire := MeshBatch.new()
	wire.rod(_steel, 0.005, Vector3(-HALF_WIDTH, 2.1, -4.55), Vector3(-HALF_WIDTH + 1.5, 2.1, -4.55))
	wire.build(self, "Wire", false)


## Someone under the blanket on the bunk who isn't going to wake up: the
## shape of them, a hand out on the mattress, and the flies.
func _build_remains(top: Vector3, blanket: Color) -> void:
	var batch := MeshBatch.new()
	var cloth := MegablockKit.flat(blanket.darkened(0.5), 0.95)
	# What's soaked into the mattress under them.
	batch.box(MegablockKit.flat(Color(0.2, 0.13, 0.08), 0.6), Vector3(0.7, 0.01, 1.3), Transform3D(Basis.IDENTITY, top + Vector3(0.05, 0.005, 0.0)), false)
	# Head under the cloth, shoulders, hips, knees drawn up a little.
	batch.bevel_box(cloth, Vector3(0.28, 0.2, 0.3), Transform3D(Basis.IDENTITY, top + Vector3(0.0, 0.1, -0.72)), 0.09, false)
	batch.bevel_box(cloth, Vector3(0.52, 0.24, 0.6), Transform3D(Basis.IDENTITY, top + Vector3(0.0, 0.12, -0.25)), 0.1, false)
	batch.bevel_box(cloth, Vector3(0.46, 0.2, 0.45), Transform3D(Basis.IDENTITY, top + Vector3(0.02, 0.1, 0.25)), 0.09, false)
	batch.bevel_box(cloth, Vector3(0.38, 0.26, 0.4), Transform3D(Basis(Vector3.RIGHT, -0.3), top + Vector3(0.03, 0.12, 0.65)), 0.1, false)
	var skin := MegablockKit.flat(Color(0.55, 0.5, 0.42), 0.8)
	batch.bevel_box(skin, Vector3(0.07, 0.04, 0.18), Transform3D(Basis(Vector3.UP, 0.4), top + Vector3(0.36, 0.03, -0.25)), 0.015, false)
	batch.build(self, "Remains", false)
	MegablockKit.decal(self, "oil", Vector3(top.x + 0.3, 0.0, top.z - 0.2), Vector3(0.9, 0.0, 0.8), 20.0)
	var flies := CPUParticles3D.new()
	flies.name = "Flies"
	flies.amount = 14
	flies.lifetime = 3.0
	flies.position = top + Vector3(0.0, 0.5, -0.2)
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flies.emission_sphere_radius = 0.35
	flies.direction = Vector3.UP
	flies.spread = 180.0
	flies.gravity = Vector3.ZERO
	flies.initial_velocity_min = 0.2
	flies.initial_velocity_max = 0.5
	flies.orbit_velocity_min = 0.4
	flies.orbit_velocity_max = 0.9
	flies.scale_amount_min = 0.6
	flies.scale_amount_max = 1.0
	var speck := BoxMesh.new()
	speck.size = Vector3(0.012, 0.008, 0.012)
	speck.material = MegablockKit.flat(Color(0.03, 0.03, 0.03))
	flies.mesh = speck
	add_child(flies)


## A one-ring steel cooker against the east wall with a pan on it, a shelf
## of tins over it, and a water drum with a tap.
func _build_kitchen() -> void:
	var x := HALF_WIDTH - 0.38
	var cooker := FurnitureKit.cooking_range(self, Vector3(x, 0.0, -3.3), -90.0, 1.0, 1, false)
	for burner: Vector3 in cooker.get_meta("burners"):
		GrimeKit.model(self, "pot_enamel_01", cooker.position + cooker.basis * burner, 40.0, 1.2, false)
	FurnitureKit.wall_shelf(self, Vector3(HALF_WIDTH, 1.65, -3.3), -90.0, 1.0, true, unit_id.hash())
	var batch := MeshBatch.new()
	var drum := Vector3(x + 0.05, 0.0, -2.2)
	batch.cylinder(MegablockKit.metal_panel(Color(0.25, 0.35, 0.42)), 0.28, 0.85, Transform3D(Basis.IDENTITY, drum + Vector3(0.0, 0.425, 0.0)), true, true, 20)
	for y: float in [0.15, 0.7]:
		batch.cylinder(FurnitureKit.black_iron(), 0.29, 0.04, Transform3D(Basis.IDENTITY, drum + Vector3(0.0, y, 0.0)), false, false, 20)
	batch.rod(_steel, 0.02, drum + Vector3(-0.28, 0.2, 0.0), drum + Vector3(-0.38, 0.18, 0.0))
	batch.build(self, "Kitchen")


## A welded table, a chair or a stool, a bowl.
func _build_table() -> void:
	var at := Vector3(0.6, 0.0, -3.6)
	FurnitureKit.steel_table(self, at, 0.0, Vector2(1.0, 0.7), Color(0.5, 0.42, 0.32))
	var batch := MeshBatch.new()
	batch.cylinder(MegablockKit.flat(Color(0.55, 0.5, 0.42)), 0.09, 0.05, Transform3D(Basis.IDENTITY, at + Vector3(0.2, 0.805, 0.05)), true, false, 16)
	batch.box(MegablockKit.flat(Color(0.8, 0.76, 0.64)), Vector3(0.2, 0.01, 0.28), Transform3D(Basis(Vector3.UP, 0.4), at + Vector3(-0.25, 0.785, -0.05)), false)
	batch.build(self, "Table")
	GrimeKit.model(self, "SchoolChair_01", at + Vector3(-0.2, 0.0, 0.62), 180.0 + 12.0)
	if _unit["occupant"] != "":
		GrimeKit.model(self, "metal_stool_02", at + Vector3(0.5, 0.0, -0.62), 30.0)


## Whatever this tenant has that the others don't.
func _build_extras() -> void:
	var batch := MeshBatch.new()
	if _room.has("rug"):
		var rug_color: Color = _room["rug"]
		FurnitureKit.rug(self, Vector3(0.4, 0.0, -2.2), Vector2(1.6, 1.1), 4.0, rug_color, rug_color.lightened(0.35))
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
	if _room.get("terminal", false):
		# A shift terminal from the Terminus, still logged in.
		var screen: String = _room.get("screen", "WESLAND TERMINUS\nSHIFT ROTA\n> TARKO J. LOADER 3\n> 0600-1700 D1-6\n> LATE: 3 DOCKED\n> EMPEROR PROTECTS")
		FurnitureKit.terminal(self, Vector3(1.0, 0.0, -6.55), 0.0, Color(0.35, 1.0, 0.55), screen, true)
	if _room.get("tv", false):
		# A set on the tool chest, angled at the weights bench.
		GrimeKit.model(self, "metal_tool_chest", Vector3(-2.6, 0.0, -1.3), 90.0)
		GrimeKit.model(self, "Television_01", Vector3(-2.6, 0.66, -1.3), 70.0, 0.75, false)
	var bottles: int = _room.get("bottles", 0)
	for k in bottles:
		var row := floori(k / 3.0)
		var at := Vector3(-0.6 + (k % 3) * 0.12 + row * 0.6, 0.0, -6.7 + row * 0.1)
		var standing := k % 4 != 3
		var xform := Transform3D(Basis.IDENTITY if standing else Basis(Vector3.BACK, PI / 2.0), at + Vector3(0.0, 0.13 if standing else 0.04, 0.0))
		batch.cylinder(MegablockKit.flat(Color(0.2, 0.32, 0.18), 0.2, 0.1), 0.04, 0.26, xform)
	if _unit.get("stashes", {}).has("tin") and not _room.get("shrine", false):
		# Something for the tin to stand on.
		FurnitureKit.wall_shelf(self, Vector3(-0.2, 1.05, -DEPTH), 0.0, 0.8, false)
	if _room.get("banner", false):
		# His old regiment's colours over the shelf, kept brushed.
		FurnitureKit.banner(self, Vector3(-0.2, 2.5, -DEPTH + 0.06), 0.0, Color(0.2, 0.28, 0.16), Color(0.8, 0.65, 0.25), 0.8, 1.15, "214")
	if _room.get("rack", false):
		# A rack of everything worth selling, and some things that aren't.
		GrimeKit.model(self, "worn_metal_rack", Vector3(-HALF_WIDTH + 0.35, 0.0, -2.3), 90.0)
	if _room.get("sofa", false):
		# A real sofa, sagging but clean: a scribe's wages.
		GrimeKit.model(self, "sofa_02", Vector3(-HALF_WIDTH + 0.55, 0.0, -2.2), 90.0)
	if _room.get("chalkboard", false):
		# A board of tallies and dates in a tiny hand, half rubbed out.
		GrimeKit.model(self, "standing_chalkboard_01", Vector3(-0.8, 0.0, -5.0), 15.0)
	if not batch.is_empty():
		batch.build(self, "Belongings")
	if _room.is_empty() or _room.get("tidy", false):
		return
	var mess := 8 if _unit["occupant"] == "" else 5
	if _room.get("squalor", false):
		mess = 22
		MegablockKit.decal(self, "dirt", Vector3(-1.0, 0.0, -4.6), Vector3(2.2, 0.0, 2.0), 40.0)
		MegablockKit.wall_decal(self, "dirt", Vector3(HALF_WIDTH - 0.01, 0.9, -5.5), Vector2(1.6, 1.2), -90.0)
	MegablockKit.litter(self, Vector3(0.5, 0.0, -4.0), 2.0 if mess < 10 else 2.6, mess, unit_id.hash())


## An enamel shade on a flex in the middle of the ceiling.
func _build_light() -> void:
	var batch := MeshBatch.new()
	var at := Vector3(0.3, HEIGHT - 0.55, -3.4)
	# The HD enamel shade; its glass glows on its own.
	var shade := GrimeKit.model(self, "hanging_industrial_lamp", at + Vector3(0.0, -0.05, 0.0), 0.0, 0.8, false)
	var shade_top := GrimeKit.bounds_of(shade).end.y if shade else at.y
	batch.rod(_dark, 0.008, at + Vector3(0.0, 0.55, 0.0), Vector3(at.x, shade_top, at.z))
	batch.cylinder(_dark, 0.03, 0.05, Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.53, 0.0)))
	batch.build(self, "Flex", false)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.55)
	light.light_energy = 1.8
	light.omni_range = 7.5
	light.shadow_enabled = true
	light.position = at + Vector3(0.0, -0.25, 0.0)
	var kind := PracticalLight.Kind.FLUORESCENT if _unit["occupant"] == "" else PracticalLight.Kind.STEADY
	add_child(PracticalLight.make(light, kind))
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
				FurnitureKit.locker_bank(self, pos + Vector3(0.15, 0.0, 0.0), -90.0, 1, Color(0.36, 0.4, 0.36), unit_id.substr(unit_id.length() - 2).to_int())
				pos += Vector3(-0.35, 0.0, 0.0)
			"footlocker":
				batch.bevel_box(MegablockKit.metal_panel(Color(0.32, 0.34, 0.26)), Vector3(0.7, 0.4, 0.42), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.2, 0.0)), 0.02)
				batch.bevel_box(_dark, Vector3(0.72, 0.03, 0.44), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.33, 0.0)), 0.008, false)
				for side: float in [-1.0, 1.0]:
					batch.bevel_box(FurnitureKit.bright_metal(), Vector3(0.08, 0.36, 0.43), Transform3D(Basis.IDENTITY, pos + Vector3(side * 0.24, 0.2, 0.0)), 0.006, false)
				batch.bevel_box(MegablockKit.metal_panel(Color(0.6, 0.55, 0.45)), Vector3(0.06, 0.08, 0.03), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.3, 0.23)), 0.006, false)
			"tin":
				batch.cylinder(MegablockKit.metal_panel(Color(0.55, 0.12, 0.1)), 0.09, 0.1, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.08, 0.0)))
				batch.cylinder(MegablockKit.metal_panel(Color(0.75, 0.58, 0.25)), 0.095, 0.015, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.135, 0.0)))
				pos += Vector3(0.0, -0.3, 0.0)
			"crate":
				MegablockKit.crate(self, pos, 15.0, "cargo")
			"case":
				GrimeKit.model(self, "vintage_suitcase", pos, 75.0)
		var stash := Stash.new()
		stash.name = key.to_pascal_case()
		stash.label = spec["label"]
		stash.description = spec["description"]
		stash.lock_level = spec["lock"]
		stash.digital = spec.get("digital", false)
		stash.contents = keep["contents"]
		stash.locked = keep["locked"]
		stash.searched = keep["searched"]
		stash.picked = keep["picked"]
		stash.position = pos
		add_child(stash)
		stash.taken.connect(_on_taken)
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
	var spots: Array = HOME_SPOTS.get(kind, FlatTenants.HOME_SPOTS.get(kind, []))
	var invited := Apartments.is_welcome(unit_id)
	var been: bool = state.get("visited", false)
	state["visited"] = true
	occupant = Occupant.new()
	occupant.name = "Tenant"
	occupant.setup(kind, unit_id)
	occupant.position = spots[0]
	if spots[2] != Vector3.INF:
		occupant.cower_spot = to_global(spots[2])
	add_child(occupant)
	occupant.face(to_global(spots[1]))
	# Once the loading card has faded: they see you.
	get_tree().create_timer(AreaLoader.MIN_LOAD_TIME + 0.4).timeout.connect(func() -> void:
		if is_instance_valid(occupant) and occupant.is_inside_tree():
			var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
			if invited:
				occupant.welcome(been)
			elif player and Crouch.is_crouching(player):
				# Their back to the door: they haven't heard you.
				occupant.creep_past(player, again, to_global(spots[0] + Vector3(0.0, 1.5, -4.0)))
			elif player:
				occupant.alarm(player, again))


## Whoever's home may have something to say about that.
func _on_taken() -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if is_instance_valid(occupant) and player:
		occupant.robbed(player)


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

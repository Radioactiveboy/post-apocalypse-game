class_name WarRows
extends RoomGrid
## Flats along one of Floor 3's nobody's sides, the front blown out of most of
## them, with the maintenance tunnels behind and what's off those: EastRows
## and WestRows. This is what the two have in common. Neither gang holds them,
## so they're where you go to get out of it, or round it: the tunnels run from
## the Kings' back hall to the Boyz' rooms without crossing the gallery.
##
## In the side's own frame, +Z leading away from the gallery, y 0 the floor.

const HEIGHT := 3.2
const LOW := 2.8
const TUBE := KingsQuarter.TUBE
const SODIUM := KingsQuarter.SODIUM
const RED := KingsQuarter.RED
const GREEN := Color(0.5, 1.0, 0.65)
const WARM := Color(1.0, 0.74, 0.45)
const BURNT := Color(0.035, 0.033, 0.03)
## Places that get swept, or never had a front to blow in.
var swept: Array[String] = []
## [area, x, z, colour, energy, kind].
var lamps: Array = []
## [area, lots of holes, burns, blood].
var damage: Array = []
## Holes through walls: [x, z, width, along z].
var holes: Array = []
var rng_seed := 0


func _ready() -> void:
	lay_out()
	for i in areas.size():
		shell(i, GrimeMaterials.concrete_floor(FLOOR_TINT))
		if areas[i][1] == "service":
			corridor(i)
			pipework(i)
	_dress()
	for entry: Array in lamps:
		var i := index_of(entry[0])
		lamp(i, Vector3(entry[1], height(i) - 0.1, entry[2]), entry[3], entry[4], 6.5, entry[5], rect(i).size.y > rect(i).size.x)
	for k in damage.size():
		WarDamage.ravage(self, index_of(damage[k][0]), damage[k][1], damage[k][2], damage[k][3], rng_seed + k)
	for i in areas.size():
		var r := rect(i).grow(-0.35)
		FloorGrime.strew(self, i, r, int(r.get_area() * (0.25 if areas[i][0] in swept else 0.7)), rng_seed + 40 + i)
		FloorGrime.cables(self, i, r, 2, rng_seed + 80 + i)
	for k in holes.size():
		_torn(holes[k], rng_seed + 120 + k)
	finish()


func _dress() -> void:
	pass


## The ragged edges of a hole somebody's made through a wall.
func _torn(hole: Array, seed_number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	var batch := MeshBatch.new()
	var half := float(hole[2]) / 2.0
	WarDamage.breach(batch, Vector2(-half, half), 0.0, rng)
	var root := batch.build(self, "Hole", false)
	root.transform = Transform3D(Basis(Vector3.UP, PI / 2.0 if hole[3] else 0.0), Vector3(hole[0], 0.0, hole[1]))


## A flat with its front gone: what was between its rooms broken down, what
## was in it burned, and bags where whoever had it last shot from. `wall` is
## the x of the broken one, `gaps` where you can get through it.
func _gutted(i: int, wall: float, left: Array, colours: Array[Color], seed_number: int) -> void:
	var r := rect(i)
	var room := room_root(i)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	KingsBarrack.broken_wall(self, i, [Vector2(wall, r.position.y + 0.3), Vector2(wall, r.end.y - 0.2), left, colours[0], colours[1]], rng)
	var burnt := MegablockKit.flat(BURNT, 0.98)
	for k in 34:
		var at := Vector3(rng.randf_range(r.position.x + 0.5, r.end.x - 0.5), 0.05, rng.randf_range(r.position.y + 0.6, r.end.y - 0.5))
		batch_at(i, at).box(burnt, Vector3(rng.randf_range(0.1, 0.8), rng.randf_range(0.03, 0.1), rng.randf_range(0.05, 0.2)), Transform3D(Basis.from_euler(Vector3(0.0, rng.randf() * TAU, rng.randf_range(-0.2, 0.2))), at), false)
	var c := r.get_center()
	MegablockKit.decal(room, "scorch", Vector3(c.x + rng.randf_range(-1.0, 1.0), 0.05, c.y), Vector3(3.6, 0.0, 3.2), rng.randf() * 360.0)
	hook(i, "atmo_dust", Vector3(c.x, 1.6, c.y), {"extents": world_extents(Vector3(r.size.x / 2.0 - 0.3, 1.5, r.size.y / 2.0 - 0.3)), "strength": 1.7})


## Something stood on its edge to hide behind.
func _upended(i: int, at: Vector3, turn: float) -> void:
	var wood := Scenery.wood(Color(0.4, 0.28, 0.18))
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)
	batch_at(i, at).bevel_box(wood, Vector3(1.7, 1.0, 0.08), frame * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.0, 0.5, 0.0)), 0.01)
	for x: float in [-0.75, 0.75]:
		for y: float in [0.14, 0.88]:
			batch_at(i, at).rod(wood, 0.03, frame * Vector3(x, y, 0.05), frame * Vector3(x, y + 0.05, 0.72))


## The enamel number by a door, facing `rot`.
func _number(i: int, number: String, pos: Vector3, rot: float) -> void:
	var out := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.BACK
	var at := pos + out * (face_off(pos, out) + 0.02)
	batch_at(i, at).box(MegablockKit.flat(Color(0.1, 0.16, 0.24), 0.35), Vector3(0.46, 0.24, 0.02), Transform3D(Basis(Vector3.UP, deg_to_rad(rot)), at), false)
	UnclaimedKit.words(room_root(i), number, at + out * 0.014, rot, 0.15, Color(0.86, 0.83, 0.72), UnclaimedKit.STENCIL)


## Stencilled on a tunnel wall, to say where it goes.
func _way_sign(area: String, words: String, pos: Vector3, rot: float) -> void:
	var out := Basis(Vector3.UP, deg_to_rad(rot)) * Vector3.BACK
	UnclaimedKit.words(room_root(index_of(area)), words, pos + out * (face_off(pos, out) + 0.03), rot, 0.17, SealedLifts.YELLOW, UnclaimedKit.STENCIL)


func _box(i: int, title: String, words: String, contents: Dictionary, at: Vector3, lock := 0) -> void:
	stash(i, title, words, contents, at, lock).is_theirs = false


static func _at(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)

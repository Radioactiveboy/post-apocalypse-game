class_name LandingUnit
extends Node3D
## The empty unit off the Wesland landing (EastStair), on the left as you come
## up: a narrow front room with a counter, a back room behind it, and nobody
## in either. Whoever had it took everything that came off the walls. It's
## let to nobody and has nothing in it, so that something can move in.
##
## Built in the stair's frame, in the shut-off space between the stair hall
## and the service alley in the next slot. Two walls have to be let open for
## the way in: the stair's (EastStair._build_hall) and the alley slot's
## (BackOfHouse.build_alley), both through wall().

const FLOOR := EastStair.LANDING_Y
const HEIGHT := 2.7
## The inside: x and z.
const ROOM := Rect2(0.3, 33.2, 1.8, 7.3)
## The doorway (z, from and to) and how high it is off the landing.
const DOOR := Vector2(39.3, 40.3)
const DOOR_HEIGHT := 2.15
## What divides the front from the back, and the way through it (x).
const PARTITION := 36.5
const THROUGH := Vector2(0.95, 1.85)
const COUNTER := 38.35
const EMPTY := "EMPTY UNIT 7-F\nNo tenant. No stock. No water.\n\nEnquire: Housing Office.\nThe Housing Office is closed."
const POST := "Nine letters, pushed under the door and never picked up. They're all the same letter. The last one's been opened, read, and put back."
const SHELF := "Bare. There are clean shapes in the dust where things stood for years."

static var _walls: ShaderMaterial
static var _pale: StandardMaterial3D


## One of the two walls it's reached through, with the way in cut out of it.
static func wall(batch: MeshBatch, material: Material, x: float, wide: float, from_z: float, to_z: float, high: float) -> void:
	var top := FLOOR + DOOR_HEIGHT
	for part: Array in [[from_z, DOOR.x, 0.0, high], [DOOR.y, to_z, 0.0, high], [DOOR.x, DOOR.y, 0.0, FLOOR], [DOOR.x, DOOR.y, top, high]]:
		var size := Vector3(wide, float(part[3]) - float(part[2]), float(part[1]) - float(part[0]))
		batch.box_at(material, size, Vector3(x, (float(part[2]) + float(part[3])) / 2.0, (float(part[0]) + float(part[1])) / 2.0))


## If it's in the way of an alley's wall (BackOfHouse) at `x0` along `side`.
static func opens_off(side: int, x0: float) -> bool:
	return side == EastStair.SIDE and is_equal_approx(x0, EastStair.SLOT_X1)


func _ready() -> void:
	_build_shell()
	_build_front()
	_build_back()
	_build_outside()
	_build_light()
	FloorGrime.strew_under(self, Rect2(ROOM.position.x, PARTITION + 0.1, ROOM.size.x, ROOM.end.y - PARTITION - 0.1), 34, 7401, FLOOR, 16.0)
	FloorGrime.strew_under(self, Rect2(ROOM.position.x, ROOM.position.y, ROOM.size.x, PARTITION - ROOM.position.y - 0.1), 40, 7402, FLOOR, 16.0)
	LiftKit.keep(self, 24.0)


func _build_shell() -> void:
	if _walls == null:
		_walls = FloorGrime.solid("landing_unit", FLOOR, HEIGHT, {"paint": Color(0.2, 0.3, 0.27)})
	var batch := MeshBatch.new()
	var a := ROOM.position
	var b := ROOM.end
	var mid := ROOM.get_center()
	var skin := 0.04
	# The floor fills in over the dead space; the walls are skins on what's there.
	batch.box_at(MegablockKit.concrete_floor(), Vector3(ROOM.size.x, 0.3, ROOM.size.y), Vector3(mid.x, FLOOR - 0.15, mid.y))
	batch.box_at(MegablockKit.concrete(), Vector3(ROOM.size.x, 0.2, ROOM.size.y), Vector3(mid.x, FLOOR + HEIGHT + 0.1, mid.y))
	batch.box_at(_walls, Vector3(0.1, HEIGHT, ROOM.size.y), Vector3(b.x - 0.05, FLOOR + HEIGHT / 2.0, mid.y))
	batch.box_at(_walls, Vector3(ROOM.size.x, HEIGHT, 0.1), Vector3(mid.x, FLOOR + HEIGHT / 2.0, a.y + 0.05))
	batch.box_at(_walls, Vector3(ROOM.size.x, HEIGHT, 0.1), Vector3(mid.x, FLOOR + HEIGHT / 2.0, b.y - 0.05))
	batch.box_at(_walls, Vector3(skin, HEIGHT, DOOR.x - a.y), Vector3(a.x + skin / 2.0, FLOOR + HEIGHT / 2.0, (a.y + DOOR.x) / 2.0), false)
	batch.box_at(_walls, Vector3(skin, HEIGHT, b.y - DOOR.y), Vector3(a.x + skin / 2.0, FLOOR + HEIGHT / 2.0, (b.y + DOOR.y) / 2.0), false)
	batch.box_at(_walls, Vector3(skin, HEIGHT - DOOR_HEIGHT, DOOR.y - DOOR.x), Vector3(a.x + skin / 2.0, FLOOR + (HEIGHT + DOOR_HEIGHT) / 2.0, (DOOR.x + DOOR.y) / 2.0), false)
	# The partition, with the studs showing where the door frame was pulled out.
	var head := 2.1
	batch.box_at(_walls, Vector3(THROUGH.x - a.x, HEIGHT, 0.1), Vector3((THROUGH.x + a.x) / 2.0, FLOOR + HEIGHT / 2.0, PARTITION))
	batch.box_at(_walls, Vector3(b.x - THROUGH.y, HEIGHT, 0.1), Vector3((THROUGH.y + b.x) / 2.0, FLOOR + HEIGHT / 2.0, PARTITION))
	batch.box_at(_walls, Vector3(THROUGH.y - THROUGH.x, HEIGHT - head, 0.1), Vector3((THROUGH.x + THROUGH.y) / 2.0, FLOOR + (HEIGHT + head) / 2.0, PARTITION))
	batch.box_at(_bare_wood(), Vector3(0.05, head, 0.06), Vector3(THROUGH.x - 0.02, FLOOR + head / 2.0, PARTITION + 0.03), false)
	# The sill, over the thickness of the two walls.
	batch.box_at(_steel(), Vector3(0.66, 0.02, DOOR.y - DOOR.x), Vector3(0.0, FLOOR + 0.01, (DOOR.x + DOOR.y) / 2.0), false)
	batch.build(self, "Shell")


func _build_front() -> void:
	var batch := MeshBatch.new()
	var wood := _bare_wood()
	var right := ROOM.end.x - 0.1
	# The counter: boards off the front of it, and a clean square where the till was.
	var wide := 0.82
	var cx := right - wide / 2.0
	batch.box_at(wood, Vector3(wide + 0.04, 0.05, 0.54), Vector3(cx - 0.02, FLOOR + 0.98, COUNTER))
	batch.box_at(wood, Vector3(0.05, 0.96, 0.46), Vector3(cx - wide / 2.0 + 0.025, FLOOR + 0.48, COUNTER))
	for k: int in [0, 1, 3, 4, 6]:
		batch.box_at(_paint(), Vector3(0.11, 0.94, 0.02), Vector3(cx - wide / 2.0 + 0.1 + k * 0.116, FLOOR + 0.47, COUNTER + 0.235), false)
	batch.add_solid(Vector3(wide, 0.96, 0.5), Transform3D(Basis.IDENTITY, Vector3(cx, FLOOR + 0.48, COUNTER)))
	batch.box_at(_clean(), Vector3(0.34, 0.004, 0.3), Vector3(cx + 0.16, FLOOR + 1.007, COUNTER - 0.02), false)
	# A board that came off, leant where it fell.
	batch.box(_paint(), Vector3(0.13, 0.94, 0.02), Transform3D(Basis(Vector3.BACK, 1.3) * Basis(Vector3.RIGHT, 0.0), Vector3(cx - 0.05, FLOOR + 0.09, COUNTER + 0.42)), false)
	# Shelves behind it, one hanging by an end, and the shapes of what stood there.
	for k in 3:
		var y := FLOOR + 0.85 + k * 0.46
		var tip := Basis(Vector3.RIGHT, 0.34 if k == 1 else 0.0)
		batch.box(wood, Vector3(0.24, 0.03, 1.25), Transform3D(tip, Vector3(right - 0.12, y - (0.2 if k == 1 else 0.0), 37.35)), false)
		for z: float in [36.85, 37.85]:
			batch.box_at(_steel(), Vector3(0.2, 0.02, 0.025), Vector3(right - 0.1, y - 0.025, z), false)
			batch.box_at(_steel(), Vector3(0.02, 0.2, 0.025), Vector3(right - 0.01, y - 0.1, z), false)
	# Where pictures hung, or prices.
	for patch: Array in [[40.12, 1.72, 0.4, 0.56], [39.1, 1.9, 0.3, 0.36]]:
		batch.quad(_clean(), Vector2(patch[2], patch[3]), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(right - 0.004, FLOOR + float(patch[1]), float(patch[0]))))
		batch.box_at(_steel(), Vector3(0.03, 0.012, 0.012), Vector3(right - 0.015, FLOOR + float(patch[1]) + float(patch[3]) / 2.0 + 0.02, float(patch[0])), false)
	# The door, back against the end wall, with its glass out.
	var leaf := Vector3(0.84, FLOOR, ROOM.end.y - 0.16)
	for part: Array in [[Vector3(0.94, 0.9, 0.04), Vector3(0.0, 0.47, 0.0)], [Vector3(0.94, 0.14, 0.04), Vector3(0.0, 2.02, 0.0)], [Vector3(0.12, 1.05, 0.04), Vector3(-0.41, 1.43, 0.0)], [Vector3(0.12, 1.05, 0.04), Vector3(0.41, 1.43, 0.0)]]:
		batch.box_at(_paint(), part[0], leaf + (part[1] as Vector3), false)
	batch.box_at(_steel(), Vector3(0.03, 0.14, 0.07), leaf + Vector3(0.38, 1.0, -0.05), false)
	# Glass it lost, still along the bottom of the frame.
	for k in 6:
		batch.triangle(BoozerKit.clear_glass(), Vector3(-0.35 + k * 0.116, 0.92, 0.0), Vector3(-0.234 + k * 0.116, 0.92, 0.0), Vector3(-0.3 + k * 0.116, 0.97 + 0.09 * absf(sin(k * 2.3)), 0.0), Transform3D(Basis(Vector3.UP, PI), leaf))
	batch.build(self, "Front")
	_chair(Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI / 2.0), Vector3(0.95, FLOOR + 0.215, 37.5)))
	# The post: a drift of it just inside.
	var letters := MeshBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for k in 9:
		var at := Vector3(rng.randf_range(0.42, 0.85), FLOOR + 0.006 + k * 0.003, rng.randf_range(39.45, 39.95))
		letters.box(MegablockKit.flat(Color(0.62, 0.56, 0.44).darkened(rng.randf() * 0.25)), Vector3(0.22, 0.003, 0.11), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at), false)
	letters.build(self, "Post", false)
	_look_at("Post", "Look at the post", POST, Vector3(0.75, FLOOR, 39.5), Vector3(0.9, 1.2, 0.7))
	_look_at("Shelves", "Look along the shelves", SHELF, Vector3(1.5, FLOOR, 37.3), Vector3(1.0, 1.8, 1.0))
	GrimeKit.decal(self, "leak", Vector3(right - 0.01, FLOOR + 1.5, 38.65), Vector2(0.7, 2.1), -90.0, true)


func _build_back() -> void:
	var batch := MeshBatch.new()
	var wood := _bare_wood()
	# A rack with nothing on it, a shelf gone.
	for z: float in [33.5, 35.1]:
		for x: float in [0.4, 0.78]:
			batch.box_at(_steel(), Vector3(0.035, 1.9, 0.035), Vector3(x, FLOOR + 0.95, z), false)
	for y: float in [0.25, 0.8, 1.85]:
		batch.box_at(wood, Vector3(0.44, 0.025, 1.66), Vector3(0.59, FLOOR + y, 34.3), false)
	batch.add_solid(Vector3(0.46, 1.9, 1.7), Transform3D(Basis.IDENTITY, Vector3(0.57, FLOOR + 0.95, 34.3)))
	# The fuse box, its door hanging and the wires pulled for what's in them.
	var box := Vector3(ROOM.end.x - 0.15, FLOOR + 1.6, 35.4)
	batch.box_at(_steel(), Vector3(0.1, 0.5, 0.36), box, false)
	batch.box_at(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(0.01, 0.42, 0.28), box + Vector3(-0.052, 0.0, 0.0), false)
	batch.box(_steel(), Vector3(0.015, 0.5, 0.34), Transform3D(Basis(Vector3.UP, 0.35), box + Vector3(-0.11, -0.01, 0.34)), false)
	for k in 5:
		var from := box + Vector3(-0.05, -0.12 + k * 0.05, -0.08 + k * 0.035)
		batch.rod([MegablockKit.flat(Color(0.4, 0.08, 0.05)), MegablockKit.flat(Color(0.08, 0.08, 0.09))][k % 2], 0.006, from, from + Vector3(-0.1 - 0.02 * k, -0.18 + 0.05 * (k % 3), 0.05 - 0.03 * k))
	# What's coming in through the ceiling, and what was put under it.
	batch.cylinder(MegablockKit.rusted_metal(), 0.15, 0.28, Transform3D(Basis.IDENTITY, Vector3(1.45, FLOOR + 0.14, 34.1)), false, true, 14)
	batch.cylinder(MegablockKit.flat(Color(0.03, 0.035, 0.03), 0.08), 0.142, 0.01, Transform3D(Basis.IDENTITY, Vector3(1.45, FLOOR + 0.25, 34.1)), true, false, 14)
	batch.build(self, "Back")
	GrimeKit.decal(self, "puddle", Vector3(1.4, FLOOR + 0.008, 34.2), Vector2(1.1, 1.5))
	GrimeKit.decal(self, "leak", Vector3(1.2, FLOOR + 1.5, ROOM.position.y + 0.11), Vector2(1.1, 2.2), 0.0, true)
	GrimeKit.decal(self, "rust_streak", Vector3(ROOM.end.x - 0.11, FLOOR + 0.9, 35.4), Vector2(0.4, 1.0), -90.0, true)


func _build_outside() -> void:
	var batch := MeshBatch.new()
	var face := -EastStair.WALL
	var mid := (DOOR.x + DOOR.y) / 2.0
	for z: float in [DOOR.x - 0.05, DOOR.y + 0.05]:
		batch.box_at(_paint(), Vector3(0.08, DOOR_HEIGHT + 0.1, 0.12), Vector3(face - 0.03, FLOOR + DOOR_HEIGHT / 2.0 + 0.05, z), false)
	batch.box_at(_paint(), Vector3(0.08, 0.12, DOOR.y - DOOR.x + 0.2), Vector3(face - 0.03, FLOOR + DOOR_HEIGHT + 0.06, mid), false)
	# The sign: dead tubes behind it, and paler shapes where the letters were.
	var sign_at := Vector3(face - 0.08, FLOOR + DOOR_HEIGHT + 0.5, mid)
	batch.box_at(_steel(), Vector3(0.16, 0.5, 1.5), sign_at, false)
	batch.box_at(MegablockKit.flat(Color(0.2, 0.19, 0.16)), Vector3(0.01, 0.42, 1.42), sign_at + Vector3(-0.083, 0.0, 0.0), false)
	for k: int in [0, 1, 2, 4, 5, 6]:
		var at := sign_at + Vector3(-0.09, 0.01 * (k % 2), -0.54 + k * 0.18)
		batch.box_at(MegablockKit.flat(Color(0.33, 0.31, 0.25)), Vector3(0.002, 0.24, 0.12), at, false)
		for dot: float in [-0.09, 0.09]:
			batch.box_at(_steel(), Vector3(0.012, 0.014, 0.014), at + Vector3(-0.004, dot, 0.0), false)
	batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05)), 0.01, sign_at + Vector3(-0.06, -0.24, 0.6), sign_at + Vector3(-0.1, -0.52, 0.66))
	batch.build(self, "Doorway")
	LiftKit.notice(self, Vector3(face - 0.006, FLOOR + 1.55, 40.72), -90.0, 2.5, "", EMPTY, Vector2(0.42, 0.56))
	PhoneKit.lettering(self, "空室", Vector3(face - 0.012, FLOOR + 2.02, 40.72), -90.0, 0.17, Color(0.62, 0.12, 0.07))


## One tube that hasn't noticed they've gone.
func _build_light() -> void:
	var at := Vector3(1.15, FLOOR + HEIGHT - 0.09, 39.0)
	var glow := MegablockKit.glow(Color(0.72, 0.95, 0.86), 1.7).duplicate() as StandardMaterial3D
	var batch := MeshBatch.new()
	batch.box_at(_steel(), Vector3(0.16, 0.06, 1.1), at + Vector3(0.0, 0.05, 0.0), false)
	batch.box_at(glow, Vector3(0.035, 0.035, 1.0), at + Vector3(0.035, 0.0, 0.0), false)
	batch.box_at(MegablockKit.flat(Color(0.14, 0.14, 0.13)), Vector3(0.035, 0.035, 1.0), at + Vector3(-0.035, 0.0, 0.0), false)
	# And one in the back that came down.
	batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05)), 0.007, Vector3(1.2, FLOOR + HEIGHT, 35.6), Vector3(1.2, FLOOR + 2.0, 35.5))
	batch.box(_steel(), Vector3(0.16, 0.06, 1.1), Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3(1.2, FLOOR + 1.68, 35.15)), false)
	batch.build(self, "Tubes", false)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0.0, -0.25, 0.0)
	light.light_color = Color(0.74, 0.95, 0.86)
	light.light_energy = 0.9
	light.omni_range = 5.5
	add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT, glow))


func _chair(at: Transform3D) -> void:
	var batch := MeshBatch.new()
	batch.box(_paint(), Vector3(0.4, 0.04, 0.4), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), false)
	batch.box(_paint(), Vector3(0.4, 0.2, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, -0.19)), false)
	for x: float in [-0.18, 0.18]:
		batch.rod(_steel(), 0.013, at * Vector3(x, 0.5, -0.19), at * Vector3(x, -0.45, -0.19))
		batch.rod(_steel(), 0.013, at * Vector3(x, 0.0, 0.18), at * Vector3(x, -0.45, 0.19))
	batch.build(self, "Chair")


func _look_at(called: String, label: String, words: String, at: Vector3, size: Vector3) -> void:
	var spot := AreaDoor.new()
	spot.name = called + "Spot"
	spot.label = label
	spot.locked_message = words
	spot.position = at
	spot.size = size
	add_child(spot)


static func _steel() -> Material:
	return MegablockKit.metal_panel(Color(0.24, 0.23, 0.21))


static func _paint() -> Material:
	return MegablockKit.metal_panel(Color(0.17, 0.25, 0.22))


static func _bare_wood() -> Material:
	return BoozerKit.wood(Color(0.62, 0.56, 0.48), 0.85)


## The wall as it was, where something kept the years off it.
static func _clean() -> Material:
	if _pale == null:
		_pale = StandardMaterial3D.new()
		_pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_pale.albedo_color = Color(0.72, 0.74, 0.62, 0.2)
		_pale.roughness = 0.95
	return _pale

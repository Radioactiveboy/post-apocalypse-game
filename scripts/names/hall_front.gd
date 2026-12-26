class_name HallFront
extends Node3D
## The front of the Hall of Names: charred boards, a tiled eave with its ends
## turned up, the name over the door, white paper lanterns, and tags where
## there's room for them. It's never shut, so there's no door. Same space as
## the hall itself (HallOfNames).

const GAP := 2.4
const GAP_HEIGHT := 3.05
const BOARDS_TOP := 6.5
const SIGN_SIZE := Vector2(4.4, 1.21)
const SIGN_AT := Vector3(0.0, 5.32, -0.3)
## The front of a side's shop row faces its -Z.
const OUT := Basis(Vector3.UP, PI)
const INK := Color(0.05, 0.03, 0.025)
const LANTERN_WHITE := Color(0.8, 0.6, 0.36)
## The other one went out, and nobody's got a ladder.
const LANTERN_DEAD := Color(0.1, 0.075, 0.05)

var height := Megablock.CEILING

var _rng := RandomNumberGenerator.new()
var _timber: Material


func _ready() -> void:
	_rng.seed = 4104
	_timber = BoozerKit.wood(Color(0.5, 0.36, 0.27), 0.85)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Wall", _build_wall], ["Boards", _build_boards], ["Eave", _build_eave], ["Sign", _build_sign], ["Rope", _build_rope], ["Flowers", _build_flowers]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_hang_tags()
	_hang_curtain()
	HallGrime.dress_front(self)
	for x: float in [-2.75, 2.75]:
		var lantern := BoozerKit.lantern(self, Vector3(x, 3.16, -1.15), 0.86, LANTERN_WHITE if x < 0.0 else LANTERN_DEAD, "", 180.0)
		for side: float in [1.0, -1.0]:
			HallKit.lettering(lantern, "御霊", Vector3(0.0, -0.43, side * 0.305), 0.0 if side > 0.0 else 180.0, 0.25, INK, true, false)
		HallKit.lamp(self, "LanternLight", Vector3(x, 2.65, -1.75), Color(1.0, 0.7, 0.42), 1.7 if x < 0.0 else 0.7, 4.6)
	HallKit.lamp(self, "SignLight", Vector3(0.0, 4.75, -1.75), Color(1.0, 0.76, 0.5), 2.0, 4.8)


func _build_wall(batch: MeshBatch) -> void:
	var half := HallOfNames.WIDTH / 2.0
	var deep := HallOfNames.FRONT_WALL
	var concrete := MegablockKit.concrete()
	for side: float in [-1.0, 1.0]:
		batch.box_at(concrete, Vector3(half - GAP, height, deep), Vector3(side * (half + GAP) / 2.0, height / 2.0, deep / 2.0))
	batch.box_at(concrete, Vector3(GAP * 2.0, height - GAP_HEIGHT, deep), Vector3(0.0, (height + GAP_HEIGHT) / 2.0, deep / 2.0))
	# Posts and a lintel that runs on past them.
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(_timber, Vector3(0.26, GAP_HEIGHT + 0.1, 0.62), Transform3D(Basis.IDENTITY, Vector3(side * (GAP + 0.03), (GAP_HEIGHT + 0.1) / 2.0, 0.17)), 0.02)
		batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.3, 0.3, 0.66), Transform3D(Basis.IDENTITY, Vector3(side * (GAP + 0.03), 0.15, 0.17)), 0.02, false)
	batch.bevel_box(_timber, Vector3(6.2, 0.26, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, GAP_HEIGHT + 0.12, 0.05)), 0.03, false)
	batch.box_at(MegablockKit.flat(Color(0.13, 0.125, 0.115), 0.8), Vector3(5.6, 0.04, 0.9), Vector3(0.0, 0.015, -0.1), false)


## Boards burnt black to keep the damp out, some split, one or two since
## replaced with whatever there was.
func _build_boards(batch: MeshBatch) -> void:
	var chars: Array[Material] = [BoozerKit.wood(Color(0.13, 0.115, 0.11), 0.7), BoozerKit.wood(Color(0.17, 0.14, 0.13), 0.75), BoozerKit.wood(Color(0.1, 0.095, 0.1), 0.6)]
	var fresh := BoozerKit.wood(Color(0.45, 0.33, 0.25), 0.9)
	var wide := 0.2
	for i in 40:
		var x := -HallOfNames.WIDTH / 2.0 + (i + 0.5) * wide
		var skew := Basis(Vector3.BACK, _rng.randf_range(-0.006, 0.006))
		var out := -0.02 - _rng.randf() * 0.012
		if absf(x) > GAP + 0.1:
			var foot := _rng.randf_range(0.02, 0.18) if _rng.randf() < 0.4 else 0.02
			batch.box(fresh if i in [3, 37] else chars[_rng.randi() % 3], Vector3(wide - 0.008, 3.4 - foot, 0.04), Transform3D(skew, Vector3(x, (3.4 + foot) / 2.0, out)), false)
		var top := BOARDS_TOP - (_rng.randf_range(0.1, 0.5) if i in [6, 29] else 0.0)
		batch.box(fresh if i == 31 else chars[_rng.randi() % 3], Vector3(wide - 0.008, top - 3.4, 0.04), Transform3D(skew, Vector3(x, (3.4 + top) / 2.0, out)), false)
	for y: float in [4.42, 6.3]:
		batch.bevel_box(_timber, Vector3(HallOfNames.WIDTH - 0.05, 0.14, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.06)), 0.015, false)


func _build_eave(batch: MeshBatch) -> void:
	_roof(batch, Vector2(4.16, 0.02), Vector2(3.42, -1.75), 3.92, 0.3)
	_roof(batch, Vector2(6.86, 0.02), Vector2(6.56, -0.72), 3.45, 0.18)


## A tiled roof between two lines along the front, each (height, z), `half`
## a width either way, its ends turned up by `lift`.
func _roof(batch: MeshBatch, high: Vector2, low: Vector2, half: float, lift: float) -> void:
	var tile := MegablockKit.flat(Color(0.105, 0.12, 0.14), 0.4, 0.15)
	var pan := MegablockKit.flat(Color(0.06, 0.07, 0.08), 0.6)
	var odd := MegablockKit.flat(Color(0.2, 0.105, 0.07), 0.6)
	var fall := high - low
	var pitch := Basis(Vector3.RIGHT, -atan2(fall.x, fall.y))
	var run := fall.length()
	var count := int(half * 2.0 / 0.196)
	var step := half * 2.0 / count
	for i in count + 1:
		var x := -half + i * step
		var up := lift * pow(absf(x) / half, 5.0)
		var middle := Vector3(x, (high.x + low.x) / 2.0 + up, (high.y + low.y) / 2.0)
		if i < count:
			batch.box(pan, Vector3(step + 0.01, 0.03, run), Transform3D(pitch, middle + Vector3(step / 2.0, -0.05, 0.0)), false)
		# The covers, in lengths with a lip where each laps the next.
		var courses := maxi(int(run / 0.42), 1)
		for k in courses:
			if _rng.randf() < 0.012:
				continue  # Slipped.
			var a := Vector3(x, lerpf(high.x, low.x, float(k) / courses) + up, lerpf(high.y, low.y, float(k) / courses))
			var b := Vector3(x, lerpf(high.x, low.x, float(k + 1) / courses) + up + 0.012, lerpf(high.y, low.y, float(k + 1) / courses))
			batch.rod(odd if _rng.randf() < 0.05 else tile, 0.068, a, b, true)
		var rim := Vector3(x, low.x + up, low.y)
		batch.cylinder(tile, 0.082, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), rim), true, false, 14)
		# Rafters under it, their ends painted.
		if i % 2 == 0:
			var tail := rim + Vector3(0.0, -0.14, 0.12)
			var root := Vector3(x, high.x - 0.14 + up, 0.0)
			batch.box(_timber, Vector3(0.07, 0.09, run - 0.1), Transform3D(pitch, (tail + root) / 2.0), false)
			batch.box(FukuGrime.dirty(HallKit.BONE), Vector3(0.074, 0.094, 0.01), Transform3D(pitch, tail + pitch * Vector3(0.0, 0.0, -0.01)), false)
	batch.bevel_box(tile, Vector3(half * 2.0 - 0.1, 0.2, 0.22), Transform3D(Basis.IDENTITY, Vector3(0.0, high.x + 0.08, -0.08)), 0.05, false)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(tile, Vector3(0.12, 0.36, 0.3), Transform3D(Basis(Vector3.BACK, -side * 0.25), Vector3(side * (half - 0.06), high.x + lift * 0.7 + 0.1, -0.1)), 0.04, false)


func _build_sign(batch: MeshBatch) -> void:
	var lean := Transform3D(Basis(Vector3.RIGHT, -0.12), SIGN_AT)
	batch.bevel_box(_timber, Vector3(SIGN_SIZE.x + 0.02, SIGN_SIZE.y + 0.02, 0.08), lean, 0.01, false)
	batch.quad_from_sheet(HallKit.art("sign"), SIGN_SIZE, lean * Transform3D(OUT, Vector3(0.0, 0.0, -0.045)), Rect2(0.0, 0.0, 1.0, 1.0))
	var trim := FukuGrime.dirty(Color(0.3, 0.2, 0.08), 0.4)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(trim, Vector3(SIGN_SIZE.x + 0.24, 0.1, 0.15), lean * Transform3D(Basis.IDENTITY, Vector3(0.0, side * (SIGN_SIZE.y / 2.0 + 0.03), 0.0)), 0.02, false)
		batch.bevel_box(trim, Vector3(0.1, SIGN_SIZE.y + 0.12, 0.15), lean * Transform3D(Basis.IDENTITY, Vector3(side * (SIGN_SIZE.x / 2.0 + 0.04), 0.0, 0.0)), 0.02, false)
		batch.rod(FurnitureKit.black_iron(), 0.018, Vector3(side * 1.7, 6.3, 0.0), lean * Vector3(side * 1.7, SIGN_SIZE.y / 2.0, 0.0))


## A twisted straw rope under the lintel, with folded paper on it.
func _build_rope(batch: MeshBatch) -> void:
	var straw := FukuGrime.dirty(Color(0.4, 0.31, 0.16), 0.95)
	var paper := FukuGrime.dirty(Color(0.5, 0.45, 0.35), 0.95)
	var steps := 44
	for strand in 2:
		var last := Vector3.ZERO
		for i in steps + 1:
			var t := float(i) / steps
			var thick := 0.03 + 0.028 * sin(PI * t)
			var turn := t * 46.0 + strand * PI
			var at := _rope_at(t) + Vector3(0.0, cos(turn), sin(turn)) * thick * 0.8
			if i > 0:
				batch.rod(straw, thick, last, at)
			last = at
	for t: float in [0.09, 0.41, 0.59, 0.91]:
		var top := _rope_at(t) + Vector3(0.0, -0.05, -0.05)
		for k in 4:
			batch.quad(paper, Vector2(0.11, 0.12), Transform3D(OUT * Basis(Vector3.BACK, 0.35 if k % 2 == 0 else -0.35), top + Vector3(0.045 if k % 2 == 0 else -0.045, -0.05 - k * 0.095, -0.004 * k)), Color.WHITE, true)
	for t: float in [0.2, 0.8]:
		var tuft := PackedVector2Array([Vector2(0.0, -0.3), Vector2(0.075, -0.3), Vector2(0.03, -0.06), Vector2(0.0, 0.0)])
		batch.lathe(straw, tuft, Transform3D(Basis.IDENTITY, _rope_at(t)), 10)


func _rope_at(t: float) -> Vector3:
	return Vector3(lerpf(-2.45, 2.45, t), 3.02 - 0.16 * sin(PI * t), -0.42)


## Whatever people have brought, in tins.
func _build_flowers(batch: MeshBatch) -> void:
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(_timber, Vector3(1.1, 0.34, 0.36), Transform3D(Basis.IDENTITY, Vector3(side * 3.3, 0.17, -0.28)), 0.02)
		for i in 4:
			HallKit.flowers(self, batch, Vector3(side * (2.92 + i * 0.25), 0.34, -0.28 + _rng.randf_range(-0.06, 0.06)), _rng)
		for i in 3:
			HallKit.candle(batch, Vector3(side * (3.0 + i * 0.27), 0.34, -0.42), _rng.randf_range(0.05, 0.12), i != 1)
		HallKit.flowers(self, batch, Vector3(side * 2.95, 0.0, -0.62), _rng)
		HallKit.flowers(self, batch, Vector3(side * 3.5, 0.0, -0.58), _rng)


func _hang_tags() -> void:
	var places: Array[Transform3D] = []
	var cells: Array[int] = []
	var rails := MeshBatch.new()
	for side: float in [-1.0, 1.0]:
		# Beside the way in.
		for row in 6:
			var y := 2.92 - row * 0.31
			rails.rod(_timber, 0.012, Vector3(side * 2.68, y, -0.075), Vector3(side * 3.92, y, -0.075))
			for i in 10:
				if _rng.randf() < 0.06:
					continue
				places.append(Transform3D(OUT * Basis(Vector3.BACK, _rng.randf_range(-0.05, 0.05)) * Basis.from_scale(Vector3.ONE * 1.3), Vector3(side * (2.76 + i * 0.122), y, -0.1)))
				cells.append(HallKit.any_tag(_rng))
		# And big ones either side of the sign, for whoever paid for the roof.
		for row in 3:
			var y := 6.12 - row * 0.56
			rails.rod(_timber, 0.018, Vector3(side * 2.55, y, -0.09), Vector3(side * 3.92, y, -0.09))
			for i in 6:
				places.append(Transform3D(OUT * Basis.from_scale(Vector3.ONE * 2.4), Vector3(side * (2.68 + i * 0.226), y - 0.02, -0.12)))
				cells.append(_rng.randi() % HallKit.BRANNICK)
	rails.build(self, "Rails", false)
	HallKit.tags(self, "Tags", places, cells, _rng, 0.8)


func _hang_curtain() -> void:
	var cloth := MeshBatch.new()
	var pole := Transform3D(OUT, Vector3(0.0, GAP_HEIGHT - 0.09, 0.2))
	BoozerKit.noren(self, cloth, pole, Vector2(4.5, 0.66), "     ", Color(0.36, 0.31, 0.23), INK)
	cloth.build(self, "Curtain", false)
	for i in 3:
		HallKit.lettering(self, "慰霊堂"[i], pole * Vector3((i - 1) * 0.9, -0.35, 0.045), 180.0, 0.46, INK)

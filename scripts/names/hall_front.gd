class_name HallFront
extends Node3D
## The front of the Hall of Names: a shrine gate made of drainpipe and
## girder, wound in cable and neon, in front of a wall of drawers that goes up
## to the ceiling, most of them long since dark. It's never shut, so there's no
## door. Same space as the hall itself (HallOfNames).

const GAP := 2.4
const GAP_HEIGHT := 3.05
const GATE_Z := -1.05
const POST_X := 2.95
const POST_TOP := 5.5
## The front of a side's shop row faces its -Z.
const OUT := Basis(Vector3.UP, PI)

var height := Megablock.CEILING

var _rng := RandomNumberGenerator.new()
var _iron: Material
var _rust: Material
var _red: Material


func _ready() -> void:
	_rng.seed = 4104
	_iron = FukuGrime.dirty(Color(0.075, 0.072, 0.07), 0.6)
	_rust = FukuGrime.dirty(Color(0.19, 0.09, 0.05), 0.85)
	_red = FukuGrime.dirty(Color(0.24, 0.032, 0.022), 0.7)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Wall", _build_wall], ["Gate", _build_gate], ["Neon", _build_neon], ["Rope", _build_rope], ["Offerings", _build_offerings], ["Sign", _build_sign], ["Cables", _build_cables]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_fill_wall()
	HallGrime.dress_front(self)
	HallKit.lamp(self, "GateNeon", Vector3(0.0, 4.6, -1.9), HallKit.NEON, 2.6, 5.4, PracticalLight.Kind.NEON)
	HallKit.lamp(self, "SignGlow", Vector3(0.4, 6.8, -1.7), HallKit.GHOST, 1.5, 4.6)
	for x: float in [-1.0, 1.0]:
		HallKit.lamp(self, "OfferingGlow", Vector3(x * 3.3, 1.0, -1.5), Color(1.0, 0.36, 0.14), 1.3, 2.8, PracticalLight.Kind.FIRE)


func _build_wall(batch: MeshBatch) -> void:
	var half := HallOfNames.WIDTH / 2.0
	var deep := HallOfNames.FRONT_WALL
	var concrete := MegablockKit.old_concrete()
	for side: float in [-1.0, 1.0]:
		batch.box_at(concrete, Vector3(half - GAP, height, deep), Vector3(side * (half + GAP) / 2.0, height / 2.0, deep / 2.0))
	batch.box_at(concrete, Vector3(GAP * 2.0, height - GAP_HEIGHT, deep), Vector3(0.0, (height + GAP_HEIGHT) / 2.0, deep / 2.0))
	# A steel frame round the way in, and the frame the drawers are in.
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(_rust, Vector3(0.2, GAP_HEIGHT + 0.1, 0.6), Transform3D(Basis.IDENTITY, Vector3(side * GAP, (GAP_HEIGHT + 0.1) / 2.0, 0.17)), 0.015, false)
		batch.box_at(_iron, Vector3(1.5, 2.75, 0.03), Vector3(side * 3.2, 1.75, -0.015), false)
	batch.bevel_box(_rust, Vector3(GAP * 2.0 + 0.4, 0.26, 0.6), Transform3D(Basis.IDENTITY, Vector3(0.0, GAP_HEIGHT + 0.1, 0.17)), 0.015, false)
	batch.box_at(_iron, Vector3(7.9, 6.0, 0.03), Vector3(0.0, 6.4, -0.015), false)
	for i in 9:
		batch.box_at(_rust, Vector3(0.045, 6.1, 0.12), Vector3(-3.9 + i * 0.975, 6.4, -0.06), false)
	for y: float in [3.4, 5.4, 7.45, 9.42]:
		batch.box_at(_rust, Vector3(7.9, 0.06, 0.14), Vector3(0.0, y, -0.065), false)
	# Plate and grille either side of the way in.
	for side: float in [-1.0, 1.0]:
		batch.box(_rust, Vector3(1.3, 1.0, 0.03), Transform3D(Basis(Vector3.BACK, side * 0.012), Vector3(side * 3.22, 0.62, -0.05)), false)
		for k in 7:
			batch.box_at(_iron, Vector3(1.2, 0.03, 0.03), Vector3(side * 3.22, 0.3 + k * 0.1, -0.075), false)
	batch.box_at(MegablockKit.floor_grate(), Vector3(4.6, 0.02, 0.9), Vector3(0.0, 0.012, -0.15), false)


const PITCH := Vector2(0.325, 0.42)


## Whoever's family wanted them to have a view.
func _fill_wall() -> void:
	var places: Array[Transform3D] = []
	for row in 14:
		for column in 24:
			var at := Vector3(3.9 - (column + 0.5) * PITCH.x, 3.52 + (row + 0.5) * PITCH.y, -0.05)
			if _rng.randf() < 0.05:
				continue  # Fell off.
			places.append(Transform3D(OUT * Basis(Vector3.BACK, _rng.randf_range(-0.015, 0.015)), at))
	HallKit.light_wall(HallKit.drawers(self, "Drawers", places, 0.8), _rng, 0.58)
	for side: float in [-1.0, 1.0]:
		var beside: Array[Transform3D] = []
		for row in 4:
			for column in 4:
				beside.append(Transform3D(OUT, Vector3(side * 3.2 + (column - 1.5) * PITCH.x, 1.42 + row * PITCH.y, -0.05)))
		HallKit.light_wall(HallKit.drawers(self, "Drawers", beside, 0.95), _rng, 0.3)


## Two posts, a tie between them, and a lintel with its ends turned up.
func _build_gate(batch: MeshBatch) -> void:
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * (POST_X + 0.1), 0.0, GATE_Z)
		var head := Vector3(side * (POST_X - 0.08), POST_TOP, GATE_Z)
		batch.rod(_red, 0.17, foot, head)
		batch.add_solid(Vector3(0.36, 3.0, 0.36), Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 1.5, 0.0)))
		batch.cylinder(_iron, 0.27, 0.42, Transform3D(Basis.IDENTITY, foot + Vector3(0.0, 0.21, 0.0)), true, false, 14)
		for y: float in [1.3, 2.5, 3.7]:
			var at := foot.lerp(head, y / POST_TOP)
			batch.cylinder(_rust, 0.2, 0.07, Transform3D(Basis.IDENTITY, at), true, false, 14)
			for k in 6:
				var way := Vector2.from_angle(TAU * k / 6.0) * 0.2
				batch.box_at(_iron, Vector3(0.035, 0.035, 0.035), at + Vector3(way.x, 0.0, way.y), false)
		# Propped off the wall behind.
		batch.rod(_rust, 0.05, Vector3(head.x, 4.25, GATE_Z), Vector3(head.x, 4.6, 0.0))
	# The tie runs on through the posts, wedged.
	batch.bevel_box(_red, Vector3(POST_X * 2.0 + 0.9, 0.26, 0.17), Transform3D(Basis.IDENTITY, Vector3(0.0, 4.36, GATE_Z)), 0.015, false)
	for side: float in [-1.0, 1.0]:
		batch.box(_iron, Vector3(0.1, 0.2, 0.24), Transform3D(Basis(Vector3.BACK, 0.12 * side), Vector3(side * (POST_X + 0.22), 4.54, GATE_Z)), false)
	# The lintel, in lengths, two deep.
	var count := 14
	for i in count:
		var a := _lintel(float(i) / count)
		var b := _lintel(float(i + 1) / count)
		var turn := Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x))
		var middle := (a + b) / 2.0
		batch.box(_red, Vector3(a.distance_to(b) + 0.012, 0.24, 0.3), Transform3D(turn, middle), false)
		batch.box(_iron, Vector3(a.distance_to(b) + 0.012, 0.09, 0.46), Transform3D(turn, middle + turn.y * 0.165), false)
		batch.box(_rust, Vector3(0.03, 0.27, 0.32), Transform3D(turn, a), false)
	for side: float in [0.0, 1.0]:
		batch.box(_iron, Vector3(0.05, 0.36, 0.48), Transform3D(Basis(Vector3.BACK, 0.25 if side > 0.0 else -0.25), _lintel(side) + Vector3(0.0, 0.06, 0.0)), false)


func _lintel(t: float) -> Vector3:
	var x := t * 2.0 - 1.0
	return Vector3(x * 3.85, POST_TOP + 0.08 + 0.42 * pow(absf(x), 3.2), GATE_Z)


## Tube along the lintel and the tie and round the posts, some of it still
## going.
func _build_neon(batch: MeshBatch) -> void:
	var lit := MegablockKit.glow(HallKit.NEON, 2.8)
	var dead := MegablockKit.flat(Color(0.12, 0.05, 0.05), 0.25)
	for i in 28:
		var a := _lintel(i / 28.0) + Vector3(0.0, -0.02, -0.18)
		var b := _lintel((i + 1) / 28.0) + Vector3(0.0, -0.02, -0.18)
		batch.rod(dead if i in [5, 6, 7, 21] else lit, 0.018, a, b)
	batch.rod(lit, 0.016, Vector3(-2.7, 4.2, GATE_Z - 0.11), Vector3(1.1, 4.2, GATE_Z - 0.11), true)
	batch.rod(dead, 0.016, Vector3(1.16, 4.2, GATE_Z - 0.11), Vector3(2.7, 4.2, GATE_Z - 0.11), true)
	for side: float in [-1.0, 1.0]:
		var foot := Vector3(side * (POST_X + 0.1), 0.0, GATE_Z)
		var head := Vector3(side * (POST_X - 0.08), POST_TOP, GATE_Z)
		var last := Vector3.ZERO
		for i in 61:
			var t := i / 60.0
			var turn := t * TAU * 3.5
			var at := foot.lerp(head, 0.12 + t * 0.62) + Vector3(cos(turn), 0.0, sin(turn)) * 0.205
			if i > 0:
				batch.rod(dead if (side < 0.0 and i > 36) or (side > 0.0 and i < 14) else lit, 0.014, last, at)
			last = at


## A rope of stripped cable between the posts, with film cut and folded the way
## it's done in paper.
func _build_rope(batch: MeshBatch) -> void:
	var black := NewsKit.cable()
	var red := MegablockKit.flat(Color(0.3, 0.03, 0.02), 0.6)
	var steps := 52
	for strand in 3:
		var last := Vector3.ZERO
		for i in steps + 1:
			var t := float(i) / steps
			var thick := 0.035 + 0.045 * sin(PI * t)
			var turn := t * 40.0 + strand * TAU / 3.0
			var at := _rope_at(t) + Vector3(0.0, cos(turn), sin(turn)) * thick * 0.75
			if i > 0:
				batch.rod(red if strand == 0 else black, thick * 0.8, last, at)
			last = at
	var film := MegablockKit.holo_material(HallKit.GHOST, 0.3).duplicate() as ShaderMaterial
	film.set_shader_parameter("flat_fill", 1.0)
	for t: float in [0.12, 0.37, 0.63, 0.88]:
		var top := _rope_at(t) + Vector3(0.0, -0.08, -0.05)
		for k in 4:
			batch.quad(film, Vector2(0.17, 0.17), Transform3D(OUT * Basis(Vector3.BACK, 0.35 if k % 2 == 0 else -0.35), top + Vector3(0.065 if k % 2 == 0 else -0.065, -0.08 - k * 0.14, -0.004 * k)), Color.WHITE, true)
	for t: float in [0.25, 0.5, 0.75]:
		for k in 7:
			var at := _rope_at(t) + Vector3((k - 3) * 0.018, -0.05, 0.0)
			batch.rod(black if k % 3 else red, 0.01, at, at + Vector3((k - 3) * 0.02, -0.42 - 0.05 * (k % 2), 0.02 * (k % 2)))


func _rope_at(t: float) -> Vector3:
	return Vector3(lerpf(-POST_X + 0.1, POST_X - 0.1, t), 3.95 - 0.3 * sin(PI * t), GATE_Z - 0.02)


## Whatever people have brought: tins of flowers, joss sticks on a car battery,
## a drink for somebody who liked one.
func _build_offerings(batch: MeshBatch) -> void:
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(_iron, Vector3(1.05, 0.3, 0.34), Transform3D(Basis.IDENTITY, Vector3(side * 3.3, 0.15, -0.3)), 0.015)
		batch.bevel_box(FukuGrime.dirty(Color(0.05, 0.05, 0.055)), Vector3(0.26, 0.2, 0.18), Transform3D(Basis(Vector3.UP, 0.2), Vector3(side * 3.6, 0.4, -0.26)), 0.012, false)
		for i in 4:
			HallKit.flowers(self, batch, Vector3(side * (2.9 + i * 0.17), 0.3, -0.24 + _rng.randf_range(-0.05, 0.05)), _rng)
		for i in 9:
			HallKit.joss(batch, Vector3(side * (2.88 + i * 0.1), 0.3, -0.42), _rng.randf_range(0.16, 0.26), i % 5 != 2)
		HallKit.flowers(self, batch, Vector3(side * 3.35, 0.0, -0.66), _rng)
		HallKit.flowers(self, batch, Vector3(side * 3.6, 0.0, -0.6), _rng)


func _build_sign(batch: MeshBatch) -> void:
	# A tablet hung in the middle of the gate, as there ought to be.
	var at := Vector3(0.0, 4.95, GATE_Z - 0.05)
	batch.bevel_box(NewsKit.casing(), Vector3(1.9, 0.78, 0.16), Transform3D(Basis(Vector3.RIGHT, -0.08), at), 0.02, false)
	batch.bevel_box(_rust, Vector3(2.02, 0.07, 0.22), Transform3D(Basis(Vector3.RIGHT, -0.08), at + Vector3(0.0, 0.41, 0.0)), 0.015, false)
	batch.bevel_box(_rust, Vector3(2.02, 0.07, 0.22), Transform3D(Basis(Vector3.RIGHT, -0.08), at - Vector3(0.0, 0.41, 0.0)), 0.015, false)
	var plate := HallKit.sign_text(self, "慰霊堂", at + Vector3(0.0, -0.01, -0.1), 180.0, 0.56, Color(1.0, 0.34, 0.2), HallKit.FONT)
	plate.rotation.x = 0.08
	# The English, up on the drawers, some of it out.
	batch.bevel_box(_iron, Vector3(5.2, 0.86, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.3, 6.95, -0.24)), 0.02, false)
	for x: float in [-1.9, 0.3, 2.5]:
		batch.rod(_rust, 0.025, Vector3(x, 6.95, -0.24), Vector3(x, 7.45, 0.0))
	var words := "HALL OF NAMES"
	for i in words.length():
		var dead := i in [3, 10]
		HallKit.sign_text(self, words[i], Vector3(0.3 + 2.28 - i * 0.38, 6.95, -0.31), 180.0, 0.56, Color(0.07, 0.12, 0.12) if dead else HallKit.GHOST, HallKit.TECH, false, not dead)
	# And down the side, for people coming along the row.
	for face: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, face * PI / 2.0)
		if face < 0.0:
			batch.bevel_box(NewsKit.casing(), Vector3(0.14, 2.5, 0.52), Transform3D(Basis.IDENTITY, Vector3(-3.72, 7.6, -0.75)), 0.02, false)
			batch.rod(_rust, 0.03, Vector3(-3.72, 8.5, 0.0), Vector3(-3.72, 8.5, -0.6))
			batch.rod(_rust, 0.03, Vector3(-3.72, 6.7, 0.0), Vector3(-3.72, 6.7, -0.6))
		HallKit.sign_text(self, "故人預り", Vector3(-3.72, 7.6, -0.75) + turn * Vector3(0.0, 0.0, 0.08), rad_to_deg(turn.get_euler().y), 0.46, HallKit.OWING, HallKit.DOTS, true)


func _build_cables(batch: MeshBatch) -> void:
	for side: float in [-1.0, 1.0]:
		for k in 6:
			var on_gate := _lintel(0.5 + side * _rng.randf_range(0.1, 0.46)) + Vector3(0.0, 0.2, 0.0)
			NewsKit.hang(batch, Vector3(on_gate.x + _rng.randf_range(-0.6, 0.6), _rng.randf_range(6.4, 9.0), -0.1), on_gate, _rng.randf_range(0.2, 0.7), _rng.randf_range(0.012, 0.028))
		# In a bundle down each post, and in under the wall.
		for k in 4:
			var x := side * (POST_X + 0.12 + 0.03 * k)
			batch.rod(NewsKit.cable(), 0.016, Vector3(x - side * 0.12, 5.4, GATE_Z + 0.2), Vector3(x, 0.5, GATE_Z + 0.24))
			NewsKit.hang(batch, Vector3(x, 0.5, GATE_Z + 0.24), Vector3(side * (3.0 + k * 0.1), 0.05, -0.05), 0.12, 0.016)
	for k in 5:
		NewsKit.hang(batch, Vector3(-3.95, 9.2 - k * 0.12, -0.16), Vector3(3.95, 9.0 - k * 0.16, -0.18), 0.35 + k * 0.12, 0.018)

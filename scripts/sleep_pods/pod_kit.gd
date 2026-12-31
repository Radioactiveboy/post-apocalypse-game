class_name PodKit
extends RefCounted
## Parts for Crake's Sleep Pods (SleepPods): painted enamel, lamplit boards,
## papers, frost, lagged pipes and boots. The pictures are in
## assets/sleep_pods, painted by tools/sleep_pods/paint.py.
##
## Flat things take a transform whose +Z is the way they face, like
## MeshBatch.quad().

const ART := "res://assets/sleep_pods/"
## Where each paper is on papers.png, in cells of a four by four sheet.
const PAPERS: Dictionary[String, Rect2] = {
	"boots_off": Rect2(0, 0, 2, 1), "mind_the_drawer": Rect2(2, 0, 2, 1),
	"cold_store": Rect2(0, 1, 2, 1), "vacancies": Rect2(2, 1, 2, 1),
	"quiet": Rect2(0, 2, 1, 1), "tariff": Rect2(1, 2, 1, 1), "tag": Rect2(2, 2, 1, 1), "moon": Rect2(3, 2, 1, 1),
	"frost": Rect2(0, 3, 2, 1), "staff_only": Rect2(2, 3, 2, 1),
}
## Kept off a picture's edges, or its neighbour shows along them.
const INSET := 0.002
const FRONTS := Vector2i(3, 2)
const PANES := 5
## Which of the windows on panes.jpg is which.
const PANE_EMPTY := 0
const PANES_TAKEN: Array[int] = [1, 3, 2]
const PANE_BROKEN := 4

const ENAMEL := Color(0.50, 0.60, 0.55)
const WARM := Color(1.0, 0.72, 0.42)
const BOOTS: Array[Color] = [Color(0.17, 0.12, 0.08), Color(0.07, 0.07, 0.08), Color(0.34, 0.20, 0.09), Color(0.20, 0.22, 0.15), Color(0.36, 0.09, 0.06)]

static var _materials: Dictionary[String, StandardMaterial3D] = {}


## A painting, `lit` of it shining through by itself.
static func painted(file: String, lit := 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f" % [file, lit]
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(ART + file + ".jpg")
		material.roughness = 0.6
		if lit > 0.0:
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission_energy_multiplier = lit
		_materials[key] = material
	return _materials[key]


## The sheet of papers, cut out round their edges.
static func paper_material(lit := 0.0) -> StandardMaterial3D:
	var key := "papers_%.2f" % lit
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(ART + "papers.png")
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.9
		material.render_priority = 1
		if lit > 0.0:
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission_energy_multiplier = lit
		_materials[key] = material
	return _materials[key]


static func paper(batch: MeshBatch, what: String, size: Vector2, xform: Transform3D, lit := 0.0) -> void:
	var cell := PAPERS[what]
	var uv := Rect2(cell.position / 4.0, cell.size / 4.0).grow(-INSET)
	batch.quad_from_sheet(paper_material(lit), size, xform, uv)


## One of the six drawer fronts' paint.
static func front(batch: MeshBatch, which: int, size: Vector2, xform: Transform3D) -> void:
	var cell := Vector2(which % FRONTS.x, (which / FRONTS.x) % FRONTS.y)
	batch.quad_from_sheet(painted("fronts"), size, xform, Rect2(cell / Vector2(FRONTS), Vector2.ONE / Vector2(FRONTS)).grow(-INSET))


## A drawer's window, lit from in there. SleepPods makes one for each circuit.
static func pane_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(ART + "panes.jpg")
	material.albedo_color = Color(0.3, 0.3, 0.3)
	material.roughness = 0.25
	material.emission_enabled = true
	material.emission_texture = material.albedo_texture
	return material


static func pane_uv(which: int) -> Rect2:
	return Rect2(0.0, float(which) / PANES, 1.0, 1.0 / PANES).grow(-INSET)


static func at(x: float, y: float, z: float, rot_y_deg := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(rot_y_deg)), Vector3(x, y, z))


## A coloured light to look at: nothing but its own colour, and not so bright
## that the bloom washes that out, which it does to anything this small.
static func bulb(color: Color, strength: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.metallic_specular = 0.0
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = strength
	return material


# --- Plumbing ---------------------------------------------------------------------

## A cold pipe in its lagging, `radius` thick, taped every so often and
## furred with ice at the joints. Give it both ends in something solid.
static func lagged_pipe(batch: MeshBatch, from: Vector3, to: Vector3, radius: float) -> void:
	batch.rod(FurnitureKit.cloth(Color(0.42, 0.40, 0.33)), radius, from, to)
	var length := from.distance_to(to)
	var bands := maxi(roundi(length / 0.6), 1)
	var along := _along(to - from)
	for i in bands + 1:
		var spot := from.lerp(to, float(i) / bands)
		if i % 3 == 0:
			batch.cylinder(MegablockKit.rusted_metal(), radius * 1.3, 0.07, Transform3D(along, spot), true)
			if i > 0 and i < bands:
				batch.cylinder(ice(), radius * 1.16, 0.26, Transform3D(along, spot), true)
		else:
			batch.cylinder(MegablockKit.flat(Color(0.12, 0.11, 0.10), 0.7), radius * 1.03, 0.05, Transform3D(along, spot), false)


static func ice() -> StandardMaterial3D:
	return MegablockKit.flat(Color(0.60, 0.70, 0.76), 0.35)


## A pressure gauge facing +Z of `xform`, its needle at `turn` (radians).
static func gauge(batch: MeshBatch, xform: Transform3D, radius: float, turn: float) -> void:
	var out := xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	batch.cylinder(BoozerKit.brass(), radius, 0.06, out, true, false, 18)
	batch.cylinder(MegablockKit.flat(Color(0.72, 0.68, 0.55), 0.5), radius * 0.84, 0.01, out * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.032, 0.0)), true, false, 18)
	batch.box(MegablockKit.flat(Color(0.5, 0.06, 0.04)), Vector3(radius * 0.09, radius * 0.7, 0.006), xform * Transform3D(Basis(Vector3.BACK, turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0.0, radius * 0.25, 0.042)), false)


## A cold-store latch, a hand's length of lever on a cast block, facing +Z.
static func latch(batch: MeshBatch, xform: Transform3D, length: float) -> void:
	var bright := FurnitureKit.bright_metal()
	batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.075, 0.12, 0.035), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.015)), 0.01, false)
	batch.cylinder(bright, 0.022, 0.05, xform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.0, 0.05)), true)
	batch.bevel_box(bright, Vector3(0.028, length, 0.02), xform * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.0, -length * 0.42, 0.068)), 0.007, false)


# --- Left at the door -----------------------------------------------------------------

## One boot standing on `xform`'s origin, toe to +Z.
static func boot(batch: MeshBatch, xform: Transform3D, color: Color, tall: float, slump: float) -> void:
	var leather := MegablockKit.flat(color, 0.7)
	var sole := MegablockKit.flat(Color(0.025, 0.022, 0.02), 0.9)
	batch.bevel_box(sole, Vector3(0.098, 0.03, 0.285), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.05)), 0.01, false)
	batch.bevel_box(leather, Vector3(0.09, 0.075, 0.17), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.065, 0.10)), 0.03, false)
	batch.bevel_box(leather, Vector3(0.092, tall, 0.115), xform * Transform3D(Basis(Vector3.RIGHT, slump), Vector3(0.0, 0.03 + tall / 2.0, -0.025)), 0.028, false)
	batch.box(sole, Vector3(0.062, 0.006, 0.08), xform * Transform3D(Basis(Vector3.RIGHT, slump), Vector3(0.0, 0.03 + tall, -0.025 + slump * tall * 0.5)), false)


## The boot rack: pigeonholes standing on `xform`, facing +Z, somebody's
## boots in most of them.
static func boot_rack(batch: MeshBatch, xform: Transform3D, holes: Vector2i, hole: Vector2, rng: RandomNumberGenerator) -> void:
	var board := BoozerKit.wood(Color(0.75, 0.7, 0.62), 0.8)
	var size := Vector2(holes) * hole
	var deep := 0.34
	for i in holes.x + 1:
		batch.box(board, Vector3(0.022, size.y + 0.02, deep), xform * Transform3D(Basis.IDENTITY, Vector3(i * hole.x - size.x / 2.0, 0.06 + size.y / 2.0, deep / 2.0)), false)
	for j in holes.y + 1:
		batch.box(board, Vector3(size.x + 0.04, 0.022, deep + 0.012), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06 + j * hole.y, deep / 2.0)), false)
	batch.box(MegablockKit.flat(Color(0.05, 0.04, 0.03)), Vector3(size.x, size.y, 0.012), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06 + size.y / 2.0, 0.008)), false)
	batch.box(FurnitureKit.black_iron(), Vector3(size.x, 0.06, deep - 0.04), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, deep / 2.0)), false)
	batch.add_solid(Vector3(size.x + 0.04, size.y + 0.1, deep), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, (size.y + 0.1) / 2.0, deep / 2.0)))
	for i in holes.x:
		for j in holes.y:
			if rng.randf() < 0.2:
				continue
			var color := BOOTS[rng.randi() % BOOTS.size()]
			var tall := rng.randf_range(0.12, hole.y - 0.075)
			for side: float in [-1.0, 1.0]:
				var stand := Vector3((i + 0.5) * hole.x - size.x / 2.0 + side * 0.056, 0.072 + j * hole.y, 0.15)
				boot(batch, xform * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), stand), color, tall, rng.randf_range(-0.12, 0.05))


## A ladder leaning from `foot` to `head`, `across` its width.
static func ladder(batch: MeshBatch, foot: Vector3, head: Vector3, across: Vector3) -> void:
	var iron := FurnitureKit.paint(Color(0.45, 0.2, 0.12))
	for side: float in [-0.5, 0.5]:
		batch.rod(iron, 0.022, foot + across * side, head + across * side, true)
	var rungs := int(foot.distance_to(head) / 0.29)
	for k in rungs:
		var spot := foot.lerp(head, (k + 0.8) / (rungs + 0.6))
		batch.rod(FurnitureKit.bright_metal(), 0.014, spot - across * 0.5, spot + across * 0.5)


static func _along(axis: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, axis.normalized()))

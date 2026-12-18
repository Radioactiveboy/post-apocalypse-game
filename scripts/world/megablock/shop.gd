class_name Shop
extends Node3D
## One shop unit on the ground-floor concourse. The node sits on the shop's
## front line, centred, with the concourse toward -Z and the unit running
## back to +Z. The front has a roller-shutter entrance and a display window
## bolted over with a steel plate. Open units get a stripped interior with a
## flickering tube light; locked ones are just a frontage.
##
## The back wall faces the service corridor behind the row; open units have
## a small shutter there too.
##
## Each unit builds its own left (-X) dividing wall only, so neighbours never
## double up; whatever sits to the right closes the last one.

const WIDTH := 8.0
const DEPTH := 8.5
const BACK_WALL := 0.3
## The back door out to the service corridor (open units only).
const BACK_DOOR_X := -2.6
const BACK_DOOR_WIDTH := 1.6
const BACK_DOOR_HEIGHT := 2.5
const FRONT_WALL := 0.4
const SIDE_WALL := 0.3
const INSIDE_HEIGHT := 4.6
const DOOR_X := -1.2
const DOOR_WIDTH := 4.0
const DOOR_HEIGHT := 3.6
const WINDOW := Rect2(1.4, 1.0, 2.0, 1.8)

@export var title := "SHOP"
@export var sign_color := Color(0.2, 0.9, 1.0)
@export var sign_lit := true
@export var open := false
## What's left inside: "shelves", "counter", "workshop" or "shrine".
@export var interior := "shelves"
## Item id to amount, in a container left behind inside.
@export var stash_contents: Dictionary = {}
## Height of the concourse ceiling the frontage reaches up to.
@export var frontage_height := 10.0
@export var layout_seed := 0

var shutter: RollerShutter
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = layout_seed
	var batch := MeshBatch.new()
	_build_frontage(batch)
	_build_left_wall(batch)
	_build_back_wall(batch)
	if open:
		_build_interior(batch)
	batch.build(self, "Structure")
	_build_shutter()
	_build_sign()
	if open:
		_build_back_shutter()
		_build_light()
		_furnish()


func _build_frontage(batch: MeshBatch) -> void:
	var wall := MegablockKit.concrete()
	var z := FRONT_WALL / 2.0
	var half := WIDTH / 2.0
	var door_l := DOOR_X - DOOR_WIDTH / 2.0
	var door_r := DOOR_X + DOOR_WIDTH / 2.0
	var win_l := WINDOW.position.x
	var win_r := WINDOW.end.x
	var h := frontage_height
	# Columns of full-height wall between the openings.
	for span: Vector2 in [Vector2(-half, door_l), Vector2(door_r, win_l), Vector2(win_r, half)]:
		_wall(batch, wall, span.x, span.y, 0.0, h, z)
	_wall(batch, wall, door_l, door_r, DOOR_HEIGHT, h, z)
	_wall(batch, wall, win_l, win_r, 0.0, WINDOW.position.y, z)
	_wall(batch, wall, win_l, win_r, WINDOW.end.y, h, z)
	# A steel kick plate along the bottom and a ledge over the openings.
	var steel := MegablockKit.metal_panel(Color(0.5, 0.48, 0.45))
	for span: Vector2 in [Vector2(-half, door_l), Vector2(door_r, half)]:
		batch.box(steel, Vector3(span.y - span.x, 0.7, 0.06), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 0.35, -0.03)), false)
	batch.box(steel, Vector3(WIDTH, 0.15, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 5.6, -0.2)), false)

	# Display window, plated over with bolts round the edge.
	var plate := MegablockKit.metal_panel(Color(0.42, 0.4, 0.38))
	var center := Vector3((win_l + win_r) / 2.0, (WINDOW.position.y + WINDOW.end.y) / 2.0, -0.05)
	batch.box(plate, Vector3(WINDOW.size.x + 0.2, WINDOW.size.y + 0.2, 0.1), Transform3D(Basis.IDENTITY, center))
	batch.box(MegablockKit.rusted_metal(), Vector3(WINDOW.size.x - 0.2, 0.12, 0.04), Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.0, -0.07)), false)
	var bolt := MegablockKit.flat(Color(0.25, 0.24, 0.22), 0.5, 0.8)
	var face := Basis(Vector3.RIGHT, PI / 2.0)
	for i in 5:
		var x := lerpf(win_l, win_r, i / 4.0)
		for y: float in [WINDOW.position.y - 0.05, WINDOW.end.y + 0.05]:
			batch.cylinder(bolt, 0.03, 0.05, Transform3D(face, Vector3(x, y, -0.11)), true)


func _build_left_wall(batch: MeshBatch) -> void:
	# Full height either way: an open neighbour sees this wall from its side.
	var x := -WIDTH / 2.0 + SIDE_WALL / 2.0
	batch.box(MegablockKit.concrete(), Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, frontage_height / 2.0, FRONT_WALL + (DEPTH - FRONT_WALL) / 2.0)))


func _build_back_wall(batch: MeshBatch) -> void:
	var wall := MegablockKit.concrete()
	var z := DEPTH + BACK_WALL / 2.0
	var half := WIDTH / 2.0
	if not open:
		batch.box(wall, Vector3(WIDTH, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, frontage_height / 2.0, z)))
		return
	var l := BACK_DOOR_X - BACK_DOOR_WIDTH / 2.0
	var r := BACK_DOOR_X + BACK_DOOR_WIDTH / 2.0
	for span: Vector2 in [Vector2(-half, l), Vector2(r, half)]:
		batch.box(wall, Vector3(span.y - span.x, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, frontage_height / 2.0, z)))
	var above := frontage_height - BACK_DOOR_HEIGHT
	batch.box(wall, Vector3(BACK_DOOR_WIDTH, above, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT + above / 2.0, z)))
	# Hazard-striped frame on the corridor side.
	var hazard := MegablockKit.hazard_stripes()
	for x: float in [l - 0.06, r + 0.06]:
		batch.box(hazard, Vector3(0.12, BACK_DOOR_HEIGHT, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, BACK_DOOR_HEIGHT / 2.0, DEPTH + BACK_WALL + 0.03)), false)


func _build_interior(batch: MeshBatch) -> void:
	# Ceiling, with the void above it hidden by the frontage.
	batch.box(MegablockKit.concrete(), Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Tiled lower walls, mostly stripped.
	var tile := MegablockKit.metal_panel(Color(0.55, 0.6, 0.58))
	batch.box(tile, Vector3(3.6, 1.2, 0.04), Transform3D(Basis.IDENTITY, Vector3(1.9, 0.6, DEPTH - 0.02)), false)
	batch.box(tile, Vector3(0.04, 1.2, DEPTH - 1.0), Transform3D(Basis.IDENTITY, Vector3(-WIDTH / 2.0 + SIDE_WALL + 0.02, 0.6, DEPTH / 2.0 + 0.3)), false)
	# Exposed conduit and a dead fan in the ceiling.
	var pipe := MegablockKit.metal_panel(Color(0.5, 0.48, 0.44))
	batch.rod(pipe, 0.06, Vector3(-3.4, INSIDE_HEIGHT - 0.15, 0.6), Vector3(-3.4, INSIDE_HEIGHT - 0.15, DEPTH - 0.2))
	batch.rod(pipe, 0.04, Vector3(-3.4, INSIDE_HEIGHT - 0.15, DEPTH - 0.4), Vector3(3.6, INSIDE_HEIGHT - 0.15, DEPTH - 0.4))
	batch.cylinder(MegablockKit.flat(Color(0.12, 0.12, 0.12), 0.6, 0.5), 0.5, 0.06, Transform3D(Basis.IDENTITY, Vector3(1.5, INSIDE_HEIGHT - 0.1, 4.5)), false)


func _build_shutter() -> void:
	shutter = RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = DOOR_WIDTH
	shutter.height = DOOR_HEIGHT
	shutter.locked = not open
	# Some open units have been left half-forced, most are down.
	shutter.start_open = open and _rng.randf() < 0.5
	shutter.position = Vector3(DOOR_X, 0.0, -0.05)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)


func _build_back_shutter() -> void:
	var back := RollerShutter.new()
	back.name = "BackShutter"
	back.width = BACK_DOOR_WIDTH
	back.height = BACK_DOOR_HEIGHT
	back.start_open = _rng.randf() < 0.5
	back.position = Vector3(BACK_DOOR_X, 0.0, DEPTH + BACK_WALL + 0.05)
	add_child(back)


func _build_sign() -> void:
	var sign_node := MegablockKit.neon_sign(self, Vector3(0.0, 4.6, 0.0), title, sign_color, 180.0, 2.2, sign_lit)
	sign_node.name = "ShopSign"


func _build_light() -> void:
	var tube_glow := StandardMaterial3D.new()
	tube_glow.albedo_color = Color(0.85, 0.95, 0.9)
	tube_glow.emission_enabled = true
	tube_glow.emission = Color(0.8, 0.95, 0.9)
	tube_glow.emission_energy_multiplier = 2.5
	var tube := MeshBatch.new()
	tube.box(tube_glow, Vector3(1.6, 0.06, 0.12), Transform3D(Basis.IDENTITY, Vector3(-0.5, INSIDE_HEIGHT - 0.05, 4.2)), false)
	tube.box(MegablockKit.flat(Color(0.2, 0.2, 0.2), 0.5, 0.5), Vector3(1.8, 0.06, 0.3), Transform3D(Basis.IDENTITY, Vector3(-0.5, INSIDE_HEIGHT - 0.01, 4.2)), false)
	var fixture := tube.build(self, "TubeLight", false)
	var light := OmniLight3D.new()
	light.name = "InteriorLight"
	light.light_color = Color(0.75, 0.9, 0.85)
	light.light_energy = 1.1
	light.omni_range = 9.0
	light.position = Vector3(-0.5, INSIDE_HEIGHT - 0.5, 4.2)
	add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT, tube_glow))
	light.set_meta("emissive_mesh", light.get_path_to(fixture))


func _furnish() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.45, 0.47, 0.46))
	var dark := MegablockKit.metal_panel(Color(0.25, 0.25, 0.25))
	match interior:
		"counter":
			# Serving counter across the back third, a few bolted stools.
			batch.box(steel, Vector3(5.0, 1.05, 0.8), Transform3D(Basis.IDENTITY, Vector3(0.5, 0.525, 5.5)))
			batch.box(dark, Vector3(5.2, 0.06, 1.0), Transform3D(Basis.IDENTITY, Vector3(0.5, 1.08, 5.5)), false)
			for i in 4:
				var x := -1.3 + i * 1.2
				batch.cylinder(dark, 0.05, 0.7, Transform3D(Basis.IDENTITY, Vector3(x, 0.35, 4.4)), false)
				if _rng.randf() < 0.7:
					batch.cylinder(MegablockKit.flat(Color(0.4, 0.1, 0.08), 0.6), 0.2, 0.08, Transform3D(Basis.IDENTITY, Vector3(x, 0.72, 4.4)), true)
		"workshop":
			batch.box(steel, Vector3(3.0, 0.9, 1.0), Transform3D(Basis.IDENTITY, Vector3(1.8, 0.45, 7.5)))
			batch.box(MegablockKit.rusted_metal(), Vector3(3.2, 0.08, 1.1), Transform3D(Basis.IDENTITY, Vector3(1.8, 0.94, 7.5)), false)
			batch.box(dark, Vector3(2.4, 1.6, 0.05), Transform3D(Basis.IDENTITY, Vector3(1.8, 2.2, 8.4)), false)
			# Pegboard hooks with nothing left on them.
			for i in 8:
				batch.rod(steel, 0.012, Vector3(0.8 + i * 0.28, 2.4, 8.37), Vector3(0.8 + i * 0.28, 2.42, 8.2))
		"shrine":
			# A makeshift shrine to the crystal at the back: candles and a shard.
			batch.box(MegablockKit.rusted_metal(), Vector3(2.0, 1.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(0.8, 0.5, 7.9)))
			batch.box(MegablockKit.glow(Color(0.4, 0.9, 1.0), 3.0), Vector3(0.18, 0.6, 0.18), Transform3D(Basis(Vector3.FORWARD, 0.2), Vector3(0.8, 1.3, 7.9)), false)
			for i in 9:
				var spot := Vector3(0.8 + _rng.randf_range(-0.9, 0.9), 1.06, 7.9 + _rng.randf_range(-0.3, 0.3))
				var tall := _rng.randf_range(0.05, 0.2)
				batch.cylinder(MegablockKit.flat(Color(0.8, 0.75, 0.6)), 0.025, tall, Transform3D(Basis.IDENTITY, spot + Vector3(0.0, tall / 2.0 - 0.06, 0.0)), true)
			var candle := OmniLight3D.new()
			candle.light_color = Color(1.0, 0.65, 0.35)
			candle.light_energy = 0.8
			candle.omni_range = 4.0
			candle.position = Vector3(0.8, 1.5, 7.3)
			add_child(PracticalLight.make(candle, PracticalLight.Kind.FIRE))
		_:
			# Stripped shelving along the side and back walls.
			for i in 2:
				var z := 2.5 + i * 2.6
				_shelf(batch, steel, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-3.3, 0.0, z)))
			_shelf(batch, steel, Transform3D(Basis.IDENTITY, Vector3(1.4, 0.0, 8.0)))
			if _rng.randf() < 0.6:
				# One rack toppled over.
				_shelf(batch, steel, Transform3D(Basis(Vector3.FORWARD, PI / 2.2), Vector3(2.8, 0.25, 4.6)))
	batch.build(self, "Fittings")

	MegablockKit.litter(self, Vector3(0.0, 0.0, 4.5), 3.0, 40, layout_seed)
	MegablockKit.rubbish_pile(self, Vector3(2.8, 0.0, 7.3), 0.7, layout_seed + 1)
	MegablockKit.decal(self, "dirt", Vector3(-0.5, 0.0, 3.5), Vector3(4.0, 0.0, 3.0), _rng.randf() * 360.0)
	if not stash_contents.is_empty():
		var stash := Stash.new()
		stash.name = "Stash"
		stash.label = "locker"
		stash.contents = stash_contents
		stash.position = Vector3(3.2, 0.0, 6.7)
		add_child(stash)
		MegablockKit.crate(self, stash.position, 90.0, "military")


## A bare steel shelving unit, 2 m long, its back on the local +Z side.
func _shelf(batch: MeshBatch, material: Material, xform: Transform3D) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.2, 0.2]:
			batch.box(material, Vector3(0.05, 2.2, 0.05), xform * Transform3D(Basis.IDENTITY, Vector3(x, 1.1, z)), false)
	for y: float in [0.15, 0.75, 1.35, 1.95]:
		batch.box(material, Vector3(2.05, 0.04, 0.45), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false)
	batch.add_solid(Vector3(2.1, 2.2, 0.5), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.0)))


func _wall(batch: MeshBatch, material: Material, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(material, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, z)))

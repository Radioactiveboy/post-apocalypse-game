class_name Tower
extends Node3D
## The hab floors stacked above the ground floor, as seen from the atrium:
## a gallery round every floor with a railing, apartment doors and windows
## behind it, pipes running the full height, skybridges across the shaft and
## junk on the roof against the sky. Nothing up here is reachable yet, so it
## has no collision. Built in chunks of a few floors, each one mesh, so the
## whole stack costs a few dozen draw calls.
##
## The detailed chunks cast no shadows. Instead each chunk has a plain
## shadow-only stand-in (slabs, apartment fronts, bridge decks) in a single
## material, so the sun's cascades draw the tower in one call per chunk
## rather than one per material.
##
## Works in "side" frames: each of the four sides is built facing the atrium
## from +Z, then turned into place. Each side owns one corner, so nothing is
## built twice.

const FLOORS_PER_CHUNK := 6
const UNIT_SPACING := 4.0
## Floors with nobody left in them: dark windows, railings gone.
const DEAD_FLOORS: Array[int] = [7, 8, 21, 33, 34, 35]
const BRIDGE_FLOORS: Array[int] = [3, 10, 17, 25, 34, 42]
const WINDOW_TINTS: Array[Color] = [
	Color(1.0, 0.7, 0.35), Color(1.0, 0.62, 0.3), Color(0.95, 0.8, 0.55),
	Color(0.6, 0.85, 0.9), Color(0.7, 1.0, 0.75), Color(1.0, 0.35, 0.3), Color(0.8, 0.5, 1.0),
]

## Clear half-width of the shaft between the gallery railings.
var shaft_half := 18.0
## Where the apartment fronts stand, back from the railing.
var facade_z := 21.2
var base_y := 10.8
var floor_height := 4.0
var floors := 48

var _rng := RandomNumberGenerator.new()
## Shadow stand-in for the chunk being built.
var _shadow: MeshBatch


func _ready() -> void:
	# The tower shades the whole ground floor from the sun (see Atmosphere).
	add_to_group("atmo_sun_blocker")
	_rng.seed = 4096
	var chunk := 0
	while chunk * FLOORS_PER_CHUNK < floors:
		var batch := MeshBatch.new()
		_shadow = MeshBatch.new()
		var first := chunk * FLOORS_PER_CHUNK
		for f in range(first, mini(first + FLOORS_PER_CHUNK, floors)):
			for side in 4:
				_build_floor(batch, f, side)
			if f in BRIDGE_FLOORS:
				_build_bridge(batch, f)
		batch.build(self, "Floors%02d" % first, false)
		_build_shadow("Floors%02dShadow" % first)
		chunk += 1
	var extras := MeshBatch.new()
	_shadow = MeshBatch.new()
	for side in 4:
		_build_risers(extras, side)
	_build_roof(extras)
	extras.build(self, "RisersAndRoof", false)
	_build_shadow("RisersAndRoofShadow")
	_build_adverts()
	_build_cables()


## Adds a box to the detailed batch and to the chunk's shadow stand-in.
func _shadowed_box(batch: MeshBatch, material: Material, size: Vector3, xform: Transform3D) -> void:
	batch.box(material, size, xform, false)
	_shadow.box(MegablockKit.flat(Color(0.5, 0.5, 0.5)), size, xform, false)


func _build_shadow(node_name: String) -> void:
	var caster := _shadow.build(self, node_name)
	if caster:
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func top_y() -> float:
	return base_y + floors * floor_height


func _side(side: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)


func _build_floor(batch: MeshBatch, f: int, side: int) -> void:
	var frame := _side(side)
	var y := base_y + f * floor_height
	var dead := f in DEAD_FLOORS
	# Floor 1 is walked right through, and has the slab over it for a ceiling.
	var concrete: Material = MegablockKit.old_gallery() if f == 0 else MegablockKit.concrete()
	var slab: Material = MegablockKit.old_gallery() if f <= 1 else concrete
	var depth := facade_z - shaft_half
	# Gallery slab, owning the corner on this side's +X end.
	var slab_len := shaft_half + facade_z
	_shadowed_box(batch, slab, Vector3(slab_len, 0.5, depth), frame * Transform3D(Basis.IDENTITY, Vector3((facade_z - shaft_half) / 2.0, y - 0.25, shaft_half + depth / 2.0)))
	# Dirty fascia strip along the slab edge.
	batch.box(MegablockKit.metal_panel(Color(0.35, 0.33, 0.3)), Vector3(shaft_half * 2.0, 0.3, 0.05), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, y - 0.3, shaft_half - 0.03)), false)
	# Apartment fronts, likewise owning their corner.
	var wall_len := facade_z * 2.0 + 0.4
	# Ways back into the block come out through the fronts of the first
	# four floors.
	var gaps: Array[Vector2] = []
	if f == 0:
		gaps = FirstFloor.openings(side)
	elif f == 1:
		gaps = SecondFloor.openings(side)
	elif f == 2:
		gaps = ThirdFloor.openings(side)
	elif f == 3:
		gaps = FourthFloor.openings(side)
	var left := -wall_len / 2.0 + 0.2
	var right := wall_len / 2.0 + 0.2
	for span in FirstFloor.spans_between(left, right, gaps):
		_shadowed_box(batch, concrete, Vector3(span.y - span.x, floor_height, 0.4), frame * Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, y + floor_height / 2.0 - 0.5, facade_z + 0.2)))
	var lintel := 3.0
	for gap in gaps:
		# The floor carries on through, or there's a trough between the gallery and the room.
		batch.box(slab, Vector3(gap.y - gap.x, 0.5, 0.4), frame * Transform3D(Basis.IDENTITY, Vector3((gap.x + gap.y) / 2.0, y - 0.25, facade_z + 0.2)), false)
		_shadowed_box(batch, concrete, Vector3(gap.y - gap.x, floor_height - lintel, 0.4), frame * Transform3D(Basis.IDENTITY, Vector3((gap.x + gap.y) / 2.0, y - 0.5 + lintel + (floor_height - lintel) / 2.0, facade_z + 0.2)))
	_build_railing(batch, frame, y, dead, f <= 3, FourthFloor.bridge_gap(side) if f == 3 else Vector2.ZERO)
	_build_units(batch, frame, y, dead, gaps)
	# Some galleries have washing strung out over the shaft; the walkable
	# first floor always has some on the north and south sides.
	var washing := _rng.randf() < 0.3
	if f == 0:
		washing = side == 0 or side == 2
	if not dead and washing:
		_build_laundry(batch, frame, y, f * 4 + side)


## On the galleries you can walk (`walkable`: the first four floors)
## no length is missing, since the railing's collision runs all along; the
## roll still happens so the rest of the tower looks the same.
func _build_railing(batch: MeshBatch, frame: Transform3D, y: float, dead: bool, walkable := false, gap := Vector2.ZERO) -> void:
	var steel := MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	var z := shaft_half + 0.08
	var segments := int(shaft_half * 2.0 / 3.0)
	for i in segments:
		var x0 := -shaft_half + i * 3.0
		var missing := _rng.randf() < (0.45 if dead else 0.06)
		if missing and not walkable:
			continue
		if x0 <= gap.x or x0 >= gap.y or gap == Vector2.ZERO:
			batch.box(steel, Vector3(0.08, 1.1, 0.08), frame * Transform3D(Basis.IDENTITY, Vector3(x0, y + 0.55, z)), false)
		var sag := _rng.randf_range(-0.06, 0.0) if _rng.randf() < 0.2 else 0.0
		if gap != Vector2.ZERO and x0 < gap.y and x0 + 3.0 > gap.x:
			_short_rails(batch, frame, y, x0, gap)
			continue
		batch.box(steel, Vector3(3.0, 0.07, 0.1), frame * Transform3D(Basis(Vector3.FORWARD, sag), Vector3(x0 + 1.5, y + 1.1, z)), false)
		batch.quad(MegablockKit.railing_mesh(), Vector2(3.0, 0.9), frame * Transform3D(Basis(Vector3.UP, PI), Vector3(x0 + 1.5, y + 0.55, z)))


## What's left of a length of railing with a skybridge coming in across it.
func _short_rails(batch: MeshBatch, frame: Transform3D, y: float, x0: float, gap: Vector2) -> void:
	var steel := MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	var z := shaft_half + 0.08
	for span in FirstFloor.spans_between(x0, x0 + 3.0, [gap] as Array[Vector2]):
		var wide := span.y - span.x
		if wide < 0.1:
			continue
		var mid := (span.x + span.y) / 2.0
		batch.box(steel, Vector3(wide, 0.07, 0.1), frame * Transform3D(Basis.IDENTITY, Vector3(mid, y + 1.1, z)), false)
		batch.quad(MegablockKit.railing_mesh(), Vector2(wide, 0.9), frame * Transform3D(Basis(Vector3.UP, PI), Vector3(mid, y + 0.55, z)))
		for x: float in [span.x + 0.04, span.y - 0.04]:
			batch.box(steel, Vector3(0.08, 1.1, 0.08), frame * Transform3D(Basis.IDENTITY, Vector3(x, y + 0.55, z)), false)


## Units overlapping any of `gaps` (x ranges) are left out; their random
## rolls still happen, so the rest of the tower looks the same.
func _build_units(target: MeshBatch, frame: Transform3D, y: float, dead: bool, gaps: Array[Vector2] = []) -> void:
	var front := Basis(Vector3.UP, PI)
	var z := facade_z - 0.01
	var count := int(shaft_half * 2.0 / UNIT_SPACING)
	for i in count:
		var x := -shaft_half + UNIT_SPACING * (i + 0.5)
		var hidden := false
		for gap in gaps:
			hidden = hidden or (x - 1.5 < gap.y and x + 1.7 > gap.x)
		var batch := MeshBatch.new() if hidden else target
		# Door: plain steel, sometimes standing open on a dark room.
		var door_x := x - 0.9
		var door_material: Material
		if _rng.randf() < 0.12:
			door_material = MegablockKit.flat(Color(0.02, 0.02, 0.02))
		else:
			door_material = null
		var door_xform := frame * Transform3D(front, Vector3(door_x, y + 1.1, z))
		if door_material == null:
			# Each door a different shade of paint, all in one material.
			var tint := Color(0.5, 0.5, 0.5).lerp(Color(0.45, 0.3, 0.22), _rng.randf())
			batch.quad(MegablockKit.tinted_metal_panel(), Vector2(1.1, 2.2), door_xform, MegablockKit.panel_tint(tint))
		else:
			batch.quad(door_material, Vector2(1.1, 2.2), door_xform)
		batch.box(MegablockKit.metal_panel(Color(0.3, 0.3, 0.3)), Vector3(1.3, 0.12, 0.12), frame * Transform3D(Basis.IDENTITY, Vector3(door_x, y + 2.26, z - 0.02)), false)
		# Window: lit, dark, or plated over.
		var window_xform := frame * Transform3D(front, Vector3(x + 0.9, y + 1.6, z))
		var roll := _rng.randf()
		if not dead and roll < 0.45:
			var tint: Color = WINDOW_TINTS[_rng.randi() % WINDOW_TINTS.size()] * _rng.randf_range(0.5, 1.0)
			tint.a = 0.5
			batch.quad(MegablockKit.window_glow(), Vector2(1.4, 1.1), window_xform, tint)
			# Bars over about half the lit ones.
			if _rng.randf() < 0.5:
				for b in 4:
					batch.box(MegablockKit.flat(Color(0.06, 0.06, 0.06), 0.6, 0.5), Vector3(0.04, 1.1, 0.04), frame * Transform3D(Basis.IDENTITY, Vector3(x + 0.38 + b * 0.35, y + 1.6, z - 0.04)), false)
		elif roll < 0.8:
			batch.quad(MegablockKit.flat(Color(0.03, 0.035, 0.04), 0.15, 0.3), Vector2(1.4, 1.1), window_xform)
		else:
			batch.quad(MegablockKit.rusted_metal(), Vector2(1.5, 1.2), window_xform)
		batch.box(MegablockKit.concrete(), Vector3(1.6, 0.1, 0.2), frame * Transform3D(Basis.IDENTITY, Vector3(x + 0.9, y + 1.0, z - 0.08)), false)


## A washing line or two out over the shaft, tied to brackets clamped on
## the railing posts (every 3 m), so the washing hangs clear of the gallery.
func _build_laundry(batch: MeshBatch, frame: Transform3D, y: float, rng_seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7700 + rng_seed
	var steel := MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	var z := shaft_half + 0.08
	var arm := 0.55
	var lines := 1 if rng.randf() < 0.6 else 2
	var post := rng.randi_range(0, 4)
	for n in lines:
		var bays := rng.randi_range(1, 2)
		var x0 := -shaft_half + post * 3.0
		var x1 := x0 + bays * 3.0
		if x1 > shaft_half - 1.0:
			break
		for x: float in [x0, x1]:
			batch.rod(steel, 0.025, frame * Vector3(x, y + 1.1, z), frame * Vector3(x, y + 1.75, z))
			batch.rod(steel, 0.02, frame * Vector3(x, y + 1.72, z), frame * Vector3(x, y + 1.72, z - arm))
			batch.rod(steel, 0.015, frame * Vector3(x, y + 1.35, z), frame * Vector3(x, y + 1.7, z - arm + 0.05))
		var from := frame * Vector3(x0, y + 1.7, z - arm + 0.03)
		var to := frame * Vector3(x1, y + 1.7, z - arm + 0.03)
		WashingLine.hang(batch, from, to, rng, 0.06 * bays, 0.8)
		post += bays + rng.randi_range(2, 4)


## A covered skybridge across the shaft, alternating direction.
func _build_bridge(batch: MeshBatch, f: int) -> void:
	var frame := _side(f % 2)
	var y := base_y + f * floor_height
	var x := _rng.randf_range(-8.0, 8.0)
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	var length := shaft_half * 2.0
	_shadowed_box(batch, concrete, Vector3(4.0, 0.6, length), frame * Transform3D(Basis.IDENTITY, Vector3(x, y - 0.3, 0.0)))
	# Trusses underneath.
	for side: float in [-1.8, 1.8]:
		_shadowed_box(batch, steel, Vector3(0.25, 0.9, length), frame * Transform3D(Basis.IDENTITY, Vector3(x + side, y - 1.05, 0.0)))
	var bays := int(length / 4.0)
	for b in bays:
		var z0 := -shaft_half + b * 4.0
		for side: float in [-1.8, 1.8]:
			batch.rod(steel, 0.06, frame * Vector3(x + side, y - 1.5, z0), frame * Vector3(x + side, y - 0.6, z0 + 4.0))
			# Side panels, some knocked out.
			if _rng.randf() < 0.8:
				var face := Basis(Vector3.UP, PI / 2.0 if side > 0.0 else -PI / 2.0)
				batch.quad(MegablockKit.railing_mesh(), Vector2(4.0, 1.0), frame * Transform3D(face, Vector3(x + side * 1.1, y + 0.5, z0 + 2.0)), Color.WHITE, true)
	# A strip of lights under the deck.
	batch.box(MegablockKit.window_glow(), Vector3(0.15, 0.05, length - 2.0), frame * Transform3D(Basis.IDENTITY, Vector3(x, y - 0.62, 0.0)), false, Color(1.0, 0.6, 0.3) * 0.8)


## Big service pipes and cable risers running the full height.
func _build_risers(batch: MeshBatch, side: int) -> void:
	var frame := _side(side)
	var top := top_y()
	var steel := MegablockKit.metal_panel(Color(0.45, 0.42, 0.38))
	var rust := MegablockKit.rusted_metal()
	batch.rod(rust, 0.35, frame * Vector3(-6.5 + side * 1.5, base_y - 0.5, facade_z - 0.5), frame * Vector3(-6.5 + side * 1.5, top, facade_z - 0.5))
	batch.rod(steel, 0.18, frame * Vector3(9.5, base_y - 0.5, facade_z - 0.3), frame * Vector3(9.5, top, facade_z - 0.3))
	batch.rod(steel, 0.12, frame * Vector3(10.0, base_y - 0.5, facade_z - 0.25), frame * Vector3(10.0, top, facade_z - 0.25))
	# Brackets every few floors.
	var f := 0
	while f < floors:
		var y := base_y + f * floor_height + 2.8
		batch.box(steel, Vector3(1.2, 0.15, 0.6), frame * Transform3D(Basis.IDENTITY, Vector3(9.75, y, facade_z - 0.3)), false)
		f += 3
	# A huge corner duct, owned by this side's corner.
	_shadowed_box(batch, MegablockKit.metal_panel(Color(0.32, 0.33, 0.32)), Vector3(1.4, top - base_y, 1.4), frame * Transform3D(Basis.IDENTITY, Vector3(shaft_half + 0.4, (top + base_y) / 2.0, shaft_half + 0.4)))


## The roof edge, against the sky: a parapet, masts, a water tower and a
## crane arm reaching out over the shaft.
func _build_roof(batch: MeshBatch) -> void:
	var top := top_y()
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.metal_panel(Color(0.3, 0.3, 0.3))
	for side in 4:
		var frame := _side(side)
		_shadowed_box(batch, concrete, Vector3(shaft_half * 2.0 + 6.0, 2.0, 3.0), frame * Transform3D(Basis.IDENTITY, Vector3(3.0, top + 0.5, shaft_half + 1.5)))
		# Masts and dishes along the edge.
		for i in 3:
			var x := _rng.randf_range(-shaft_half, shaft_half)
			var height := _rng.randf_range(6.0, 18.0)
			batch.rod(steel, 0.12, frame * Vector3(x, top + 1.5, shaft_half + 2.0), frame * Vector3(x, top + 1.5 + height, shaft_half + 2.0))
			batch.box(MegablockKit.glow(Color(1.0, 0.1, 0.05), 4.0), Vector3(0.3, 0.3, 0.3), frame * Transform3D(Basis.IDENTITY, Vector3(x, top + 1.6 + height, shaft_half + 2.0)), false)
	# Water tower on the north-east corner.
	var tank := Transform3D(Basis.IDENTITY, Vector3(shaft_half + 2.0, top + 9.0, -shaft_half - 2.0))
	batch.cylinder(MegablockKit.rusted_metal(), 3.5, 6.0, tank, true)
	for leg: Vector3 in [Vector3(2.0, 0.0, 2.0), Vector3(-2.0, 0.0, 2.0), Vector3(2.0, 0.0, -2.0), Vector3(-2.0, 0.0, -2.0)]:
		batch.rod(steel, 0.15, tank.origin + leg + Vector3(0.0, -3.0, 0.0), tank.origin + leg + Vector3(0.0, -7.5, 0.0))
	# Crane arm over the shaft.
	var base := Vector3(-shaft_half - 2.0, top + 1.5, shaft_half - 4.0)
	_shadowed_box(batch, steel, Vector3(1.2, 14.0, 1.2), Transform3D(Basis.IDENTITY, base + Vector3(0.0, 7.0, 0.0)))
	_shadowed_box(batch, MegablockKit.hazard_stripes(), Vector3(26.0, 1.0, 1.0), Transform3D(Basis(Vector3.UP, 0.5), base + Vector3(11.0, 14.0, -6.0)))
	batch.rod(steel, 0.03, base + Vector3(20.0, 14.0, -11.0), base + Vector3(20.0, 2.0, -11.0))


## Huge corporate screens hung over the shaft.
func _build_adverts() -> void:
	_advert(Transform3D(Basis.IDENTITY, Vector3(0.0, base_y + 4.0 * 5.0, -shaft_half + 0.6)), Vector2(18.0, 7.0), "DAGBORE INDUSTRIES", "THE FIRE OF INDUSTRY WAITS FOR NO MAN", Color(1.0, 0.6, 0.15))
	_advert(Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(shaft_half - 0.6, base_y + 4.0 * 14.0, 4.0)), Vector2(12.0, 5.0), "WORK. OBEY. ASCEND.", "DAGBORE INDUSTRIES LABOUR OFFICE", Color(1.0, 0.35, 0.2))
	_advert(Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-shaft_half + 0.6, base_y + 4.0 * 26.0, -6.0)), Vector2(10.0, 6.0), "SYNTH-RATION", "NOW 12% PROTEIN", Color(0.6, 1.0, 0.4))
	_advert(Transform3D(Basis(Vector3.UP, PI), Vector3(-5.0, base_y + 4.0 * 9.0, shaft_half - 0.6)), Vector2(17.0, 5.5), "NOW HIRING", "DAGBORE INDUSTRIES  ::  DEEP SHAFT 7", Color(1.0, 0.75, 0.3))
	# The highest screen in the shaft, near the sky and mostly dead: the only
	# sign of the Emperor anyone down here will ever see.
	_advert(Transform3D(Basis(Vector3.UP, PI), Vector3(-3.0, base_y + 4.0 * 42.0, shaft_half - 0.6)), Vector2(16.0, 6.0), "HOUSE TAKAHASHI", "GLORY TO CROWN PRINCE ICHIRO", Color(0.6, 0.48, 0.2))


func _advert(xform: Transform3D, size: Vector2, headline: String, strapline: String, color: Color) -> void:
	var root := Node3D.new()
	root.name = "Advert"
	root.transform = xform
	add_child(root, true)
	var batch := MeshBatch.new()
	batch.box(MegablockKit.flat(Color(0.04, 0.04, 0.05), 0.4, 0.5), Vector3(size.x + 0.6, size.y + 0.6, 0.4), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.2)), false)
	batch.quad(MegablockKit.window_glow(), size, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.01)), color * 0.18)
	batch.build(root, "Screen", false)
	for line: Array in [[headline, size.y * 0.12, 0.022], [strapline, -size.y * 0.22, 0.012]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font_size = 128
		# Never wider than the screen it's on.
		var wide := ThemeDB.fallback_font.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x
		label.pixel_size = minf(line[2], (size.x - 1.0) / wide)
		label.outline_size = 0
		label.modulate = Color(color.r * 2.0, color.g * 2.0, color.b * 2.0)
		label.position = Vector3(0.0, line[1], 0.05)
		root.add_child(label)


## Power cables slung across the shaft between galleries.
func _build_cables() -> void:
	for i in 7:
		var y := base_y + _rng.randf_range(1.0, 14.0) * floor_height + 2.5
		var a := Vector3(_rng.randf_range(-shaft_half, shaft_half), y, -shaft_half)
		var b := Vector3(_rng.randf_range(-shaft_half, shaft_half), y + _rng.randf_range(-6.0, 6.0), shaft_half)
		if i % 2 == 1:
			a = Vector3(-shaft_half, y, a.x)
			b = Vector3(shaft_half, b.y, b.x)
		MegablockKit.cable_run(self, a, b, _rng.randf_range(1.5, 4.0), _rng.randi_range(1, 4))

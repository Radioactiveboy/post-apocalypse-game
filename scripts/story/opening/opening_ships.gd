class_name OpeningShips
extends RefCounted
## What's coming and going over Ichiro Prime in the opening film
## (OpeningOrbit): Dagbore's ore haulers, and the House's own frigates, with
## the Takahashi sun down their sides. Every one's nose is -Z.

const FRIGATE_LONG := 34.0

## The House's colours, as on its banners (RideStreet.CLOTH), on plate.
const ARMS := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec4 field : source_color = vec4(0.42, 0.025, 0.03, 1.0);
uniform vec4 gold : source_color = vec4(1.0, 0.68, 0.24, 1.0);
uniform vec2 size = vec2(4.0, 4.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 at = (UV - 0.5) * size;
	float least = min(size.x, size.y);
	vec2 sun = at / (least * 0.38);
	float r = length(sun);
	float a = atan(sun.y, sun.x);
	float petal = 0.8 + 0.2 * abs(cos(a * 6.0));
	float mark = step(r, petal) * step(0.36, r) * step(0.09, abs(sin(a * 6.0)) * r) + step(r, 0.26);
	mark = max(mark, step(1.06, r) * step(r, 1.14));
	vec2 in_by = size * 0.5 - abs(at);
	float edge = min(in_by.x, in_by.y);
	mark = clamp(max(mark, step(least * 0.025, edge) * step(edge, least * 0.05)), 0.0, 1.0);
	// Plates, and what re-entry's done to them.
	vec2 plate = at / (least * 0.19);
	vec2 seam = abs(fract(plate) - 0.5);
	float worn = (0.8 + 0.25 * hash(floor(plate))) * (1.0 - 0.4 * step(0.475, max(seam.x, seam.y)));
	vec3 dye = mix(field.rgb, gold.rgb, mark) * worn;
	ALBEDO = dye;
	ROUGHNESS = 0.45;
	METALLIC = 0.2 * mark;
	EMISSION = dye * mix(0.08, 0.22, mark);
}
"""

const PLUME := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(0.45, 0.7, 1.0, 1.0);
uniform float clock = 0.0;
void fragment() {
	float edge = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float along = 1.0 - UV.y * 2.0;
	float beat = 0.9 + 0.1 * sin(clock * 53.0 + UV.y * 40.0);
	ALBEDO = tint.rgb * pow(edge, 2.5) * pow(clamp(UV.y * 2.0, 0.0, 1.0), 2.0) * beat * 0.9;
}
"""

static var _plume: ShaderMaterial


## Keeps the drives flickering.
static func run(time: float) -> void:
	if _plume:
		_plume.set_shader_parameter("clock", time)


## The fire out of a drive `wide` across at `at`, going back along +Z.
static func _burn(ship: Node3D, at: Vector3, wide: float, long: float) -> void:
	if _plume == null:
		_plume = ShaderMaterial.new()
		_plume.shader = Shader.new()
		_plume.shader.code = PLUME
	var cone := CylinderMesh.new()
	# Its top's the end of it.
	cone.top_radius = wide * 0.12
	cone.bottom_radius = wide * 0.5
	cone.height = long
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 20
	cone.material = _plume
	var fire := MeshInstance3D.new()
	fire.mesh = cone
	fire.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.0, long / 2.0))
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(fire)


static func _arms(ship: Node3D, size: Vector2, at: Transform3D) -> void:
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = ARMS
	material.set_shader_parameter("size", size)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	var plate := MeshInstance3D.new()
	plate.mesh = quad
	plate.transform = at
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(plate)


## An ore hauler: a spine with Dagbore's hoppers hung down both sides of it,
## a bridge at one end and the drives at the other. About 22 long.
static func hauler(parent: Node3D) -> Node3D:
	var ship := Node3D.new()
	parent.add_child(ship)
	var hull := MegablockKit.metal_panel(Color(0.40, 0.31, 0.22))
	var dark := MegablockKit.metal_panel(Color(0.15, 0.145, 0.14))
	var rust := MegablockKit.rusted_metal()
	var warm := MegablockKit.glow(Color(1.0, 0.72, 0.4), 4.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var batch := MeshBatch.new()
	# The spine: four long rails, braced all the way.
	for x: float in [-0.28, 0.28]:
		for y: float in [-0.28, 0.28]:
			batch.rod(dark, 0.06, Vector3(x, y, -8.0), Vector3(x, y, 8.0))
	for k in 20:
		var z := -7.6 + k * 0.8
		var turn := 1.0 if k % 2 == 0 else -1.0
		batch.rod(dark, 0.035, Vector3(-0.28, 0.28 * turn, z), Vector3(-0.28, -0.28 * turn, z + 0.8))
		batch.rod(dark, 0.035, Vector3(0.28, 0.28 * turn, z), Vector3(0.28, -0.28 * turn, z + 0.8))
		batch.rod(dark, 0.035, Vector3(-0.28 * turn, 0.28, z), Vector3(0.28 * turn, 0.28, z + 0.8))
	for k in 9:
		var z := -6.0 + k * 1.52
		batch.box(dark, Vector3(2.9, 0.14, 0.14), _put(0.0, 0.0, z - 0.76), false)
		for s: float in [-1.0, 1.0]:
			for n: float in [-1.0, 1.0]:
				if rng.randf() < 0.06:
					continue
				var tone := MegablockKit.metal_panel([Color(0.46, 0.25, 0.12), Color(0.27, 0.27, 0.25), Color(0.37, 0.31, 0.2), Color(0.3, 0.13, 0.08)][rng.randi() % 4])
				var at := Vector3(s * 1.02, n * 0.66, z)
				batch.bevel_box(tone, Vector3(1.22, 1.12, 1.3), _put(at.x, at.y, at.z), 0.07, false)
				# Ribs, a hatch and a lamp to each.
				for r in 4:
					batch.box(tone, Vector3(1.3, 1.2, 0.07), _put(at.x, at.y, z - 0.48 + r * 0.32), false)
				batch.box(dark, Vector3(0.03, 0.5, 0.55), _put(at.x + s * 0.655, at.y, z), false)
				batch.box(warm, Vector3(0.03, 0.05, 0.12), _put(at.x + s * 0.67, at.y + n * 0.42, z), false)
	# The bridge.
	batch.bevel_box(hull, Vector3(2.5, 1.7, 2.0), _put(0.0, 0.1, -8.9), 0.25, false)
	batch.bevel_box(hull, Vector3(1.8, 1.2, 1.4), _put(0.0, -0.1, -10.3), 0.35, false)
	batch.bevel_box(hull, Vector3(1.5, 0.8, 1.3), _put(0.0, 1.3, -8.7), 0.12, false)
	batch.bevel_box(hull, Vector3(2.2, 0.36, 0.7), _put(0.0, 1.55, -9.0), 0.08, false)
	for k in 9:
		batch.box(warm, Vector3(0.15, 0.13, 0.03), _put(-0.8 + k * 0.2, 1.57, -9.36), false)
		for s: float in [-1.0, 1.0]:
			batch.box(warm, Vector3(0.03, 0.07, 0.1), _put(s * 1.26, 0.45 - 0.3 * (k % 3), -9.7 + k * 0.19), false)
	for s: float in [-1.0, 1.0]:
		batch.rod(dark, 0.03, Vector3(s * 0.5, 1.7, -8.4), Vector3(s * 0.8, 3.1, -8.2))
		batch.rod(rust, 0.16, Vector3(s * 0.95, -0.9, -8.0), Vector3(s * 0.95, -0.9, 8.4))
	batch.cylinder(hull, 0.55, 0.1, Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.0, 1.95, -8.2)), true, false, 20)
	# The drives.
	batch.bevel_box(hull, Vector3(3.4, 2.7, 1.8), _put(0.0, 0.0, 9.0), 0.25, false)
	batch.bevel_box(dark, Vector3(2.7, 2.1, 0.8), _put(0.0, 0.0, 10.1), 0.12, false)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(rust, Vector3(0.12, 1.3, 2.2), Transform3D(Basis(Vector3.BACK, -s * 0.5), Vector3(s * 2.0, 1.2, 9.2)), 0.03, false)
		for n: float in [-1.0, 1.0]:
			var at := Vector3(s * 0.75, n * 0.55, 10.7)
			batch.cylinder(dark, 0.56, 0.8, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at), true, false, 20)
			batch.cylinder(MegablockKit.glow(Color(0.6, 0.82, 1.0), 9.0), 0.42, 0.04, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.0, 0.41)), true, false, 20)
			_burn(ship, at + Vector3(0.0, 0.0, 0.4), 0.9, 5.5)
	for spot: Array in [[Vector3(1.75, 1.4, 8.3), Color(0.2, 1.0, 0.4)], [Vector3(-1.75, 1.4, 8.3), Color(1.0, 0.12, 0.06)], [Vector3(0.0, 2.6, -8.2), Color(1.0, 0.95, 0.8)]]:
		batch.box(MegablockKit.glow(spot[1], 9.0), Vector3.ONE * 0.13, _put(spot[0].x, spot[0].y, spot[0].z), false)
	batch.build(ship, "Hauler", false)
	RideStage.pin(ship)
	DagboreEmblem.relief(ship, Vector3(0.0, 0.1, -11.02), 0.6, 180.0)
	return ship


## One of the House's: a dagger of a hull in black and bone plate, its bridge
## a tower with a roof to every deck, and its arms on great shields either side.
static func frigate(parent: Node3D, rng_seed := 5) -> Node3D:
	var ship := Node3D.new()
	parent.add_child(ship)
	var plate := MegablockKit.metal_panel(Color(0.25, 0.235, 0.37))
	var bone := MegablockKit.metal_panel(Color(0.50, 0.43, 0.53))
	var dark := MegablockKit.metal_panel(Color(0.12, 0.115, 0.12))
	var crimson := MegablockKit.flat(Color(0.15, 0.004, 0.008), 0.55)
	var gold := MegablockKit.flat(Color(0.95, 0.62, 0.22), 0.35, 0.5)
	var warm := MegablockKit.glow(Color(1.0, 0.78, 0.48), 5.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var batch := MeshBatch.new()
	# The hull, in decks: [half the beam, from, to, its middle's height, how thick].
	for deck: Array in [[3.3, -17.0, 13.0, 0.0, 1.0, plate], [2.9, -14.6, 12.4, 0.95, 0.9, bone], [2.9, -14.0, 12.4, -0.95, 0.9, plate], [2.1, -10.5, 11.6, 1.75, 0.8, plate], [2.0, -9.0, 11.0, -1.8, 0.9, dark], [1.3, -5.5, 10.5, 2.5, 0.8, bone]]:
		_slab(batch, deck[5], deck[0], deck[1], deck[2], deck[3], deck[4])
	# The slot round its waist, and everybody in it.
	_slab(batch, dark, 3.36, -16.6, 12.6, 0.0, 0.34)
	for s: float in [-1.0, 1.0]:
		for k in 70:
			var z := -12.0 + k * 0.35
			var out := _beam(3.38, -16.6, 12.6, z)
			if rng.randf() < 0.62:
				batch.box(warm, Vector3(0.04, 0.07, 0.16), _put(s * out, rng.randf_range(-0.09, 0.09), z), false)
			if k % 3 == 0 and rng.randf() < 0.6:
				batch.box(warm, Vector3(0.05, 0.05, 0.1), _put(s * _beam(2.94, -14.6, 12.4, z), 0.9 + rng.randf_range(-0.2, 0.25), z), false)
		# A gold line down each deck, and crimson at the prow.
		for k in 24:
			var z := -14.0 + k * 1.1
			batch.box(gold, Vector3(0.06, 0.07, 1.12), Transform3D(Basis(Vector3.UP, s * (0.0 if z > -2.5 else -0.245)), Vector3(s * _beam(2.95, -14.6, 12.4, z), 1.32, z)), false)
		# Guns, in their mounts.
		for k in 5:
			var at := Vector3(s * (1.15 + 0.16 * k), 1.55 + 0.02 * k, -9.0 + k * 2.1)
			batch.cylinder(dark, 0.42, 0.36, _put(at.x, at.y, at.z), true, false, 14)
			batch.bevel_box(plate, Vector3(0.6, 0.3, 0.7), _put(at.x, at.y + 0.28, at.z), 0.06, false)
			for b: float in [-0.13, 0.13]:
				batch.rod(dark, 0.045, at + Vector3(b, 0.3, -0.3), at + Vector3(b + s * 0.12, 0.36, -1.7), true)
		# The shields its arms are on.
		batch.bevel_box(dark, Vector3(0.3, 4.9, 6.6), _put(s * 3.55, 0.25, 5.2), 0.1, false)
		batch.bevel_box(gold, Vector3(0.24, 5.1, 6.8), _put(s * 3.5, 0.25, 5.2), 0.1, false)
		for z: float in [2.6, 7.8]:
			batch.rod(dark, 0.2, Vector3(s * 2.0, 1.6, z), Vector3(s * 3.5, 1.9, z))
			batch.rod(dark, 0.2, Vector3(s * 2.0, -1.4, z), Vector3(s * 3.5, -1.3, z))
		_arms(ship, Vector2(6.2, 4.5), Transform3D(Basis(Vector3.UP, s * PI / 2.0), Vector3(s * 3.72, 0.25, 5.2)))
		# Sails at the stern, swept back and edged in gold.
		for n: float in [1.0, -1.0]:
			var sail := Transform3D(Basis(Vector3.BACK, -s * n * 0.5), Vector3(s * 1.7, n * 1.5, 11.4))
			var fin := PackedVector2Array([Vector2(-2.3, 0.0), Vector2(1.0, 0.0), Vector2(3.4, 4.4), Vector2(1.9, 4.4)])
			if n < 0.0:
				sail = Transform3D(Basis(Vector3.BACK, PI - s * n * 0.5), Vector3(s * 1.7, n * 1.5, 11.4))
			sail = sail * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO)
			batch.prism(crimson, fin, 0.16, sail, false)
			batch.rod(gold, 0.07, sail * Vector3(-2.3, 0.0, 0.0), sail * Vector3(1.9, 4.4, 0.0), true)
			batch.rod(gold, 0.07, sail * Vector3(1.9, 4.4, 0.0), sail * Vector3(3.4, 4.4, 0.0), true)
	_slab(batch, crimson, 3.38, -17.15, 24.0, 0.0, 0.62, -12.6)
	# What a hull gathers.
	for k in 240:
		var z := rng.randf_range(-11.0, 11.5)
		var upper := rng.randf() < 0.7
		var wide := _beam(2.9, -14.6, 12.4, z) * 0.92
		var x := rng.randf_range(-wide, wide)
		var y := (1.4 if absf(x) > _beam(2.1, -10.5, 11.6, z) else 2.15) if upper else -(1.4 if absf(x) > _beam(2.0, -9.0, 11.0, z) else 2.25)
		var size := Vector3(rng.randf_range(0.12, 0.55), rng.randf_range(0.06, 0.26), rng.randf_range(0.15, 1.0))
		batch.box([plate, dark, bone][rng.randi() % 3], size, _put(x, y + signf(y) * size.y / 2.0, z), false)
	# The tower: a roof to every deck, turned up at the eaves.
	var y := 2.8
	for k in 5:
		var wide := 2.5 - k * 0.38
		batch.bevel_box(plate if k % 2 else bone, Vector3(wide * 0.78, 0.72, wide * 1.05), _put(0.0, y + 0.36, 5.4), 0.05, false)
		for s: float in [-1.0, 1.0]:
			for n in 6:
				batch.box(warm, Vector3(0.03, 0.14, 0.11), _put(s * wide * 0.395, y + 0.36, 5.4 + (n - 2.5) * wide * 0.15), false)
				batch.box(warm, Vector3(0.11, 0.14, 0.03), _put((n - 2.5) * wide * 0.11, y + 0.36, 5.4 + s * wide * 0.53), false)
			batch.box(crimson, Vector3(wide * 0.62, 0.07, wide * 1.45), Transform3D(Basis(Vector3.BACK, -s * 0.24), Vector3(s * wide * 0.3, y + 0.78, 5.4)), false)
			batch.box(gold, Vector3(0.05, 0.09, wide * 1.47), _put(s * wide * 0.6, y + 0.73, 5.4), false)
		y += 0.92
	batch.rod(gold, 0.05, Vector3(0.0, y - 0.2, 5.4), Vector3(0.0, y + 1.9, 5.4))
	batch.box(MegablockKit.glow(Color(1.0, 0.14, 0.06), 9.0), Vector3.ONE * 0.16, _put(0.0, y + 1.9, 5.4), false)
	# The drives.
	batch.bevel_box(dark, Vector3(5.2, 2.6, 1.3), _put(0.0, 0.0, 13.2), 0.2, false)
	for spot: Vector3 in [Vector3(-1.75, 0.0, 0.85), Vector3(0.0, 0.0, 1.05), Vector3(1.75, 0.0, 0.85)]:
		var at := Vector3(spot.x, 0.0, 14.1)
		batch.cylinder(plate, spot.z * 0.95, 0.9, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at), true, false, 24)
		batch.cylinder(MegablockKit.glow(Color(1.0, 0.62, 0.34), 8.0), spot.z * 0.72, 0.04, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.0, 0.46)), true, false, 24)
		_burn(ship, at + Vector3(0.0, 0.0, 0.45), spot.z * 1.6, 9.0)
	batch.build(ship, "Frigate", false)
	RideStage.pin(ship)
	return ship


## How far out the hull's side is at `z`, for a dagger `half` across from `from` to `to`.
static func _beam(half: float, from: float, to: float, z: float) -> float:
	var shoulder := lerpf(from, to, 0.48)
	return half * clampf((z - from) / (shoulder - from), 0.0, 1.0)


## One deck of the dagger: pointed at the front, square at the back. `cut` stops it short.
static func _slab(batch: MeshBatch, material: Material, half: float, from: float, to: float, middle: float, thick: float, cut := INF) -> void:
	var shoulder := lerpf(from, to, 0.48)
	var outline := PackedVector2Array()
	# Seen from above, with the nose up the page.
	if cut < shoulder:
		var out := _beam(half, from, to, cut)
		outline = PackedVector2Array([Vector2(-out, -cut), Vector2(out, -cut), Vector2(0.02, -from), Vector2(-0.02, -from)])
	else:
		outline = PackedVector2Array([Vector2(-half, -to), Vector2(half, -to), Vector2(half, -shoulder), Vector2(0.06, -from), Vector2(-0.06, -from), Vector2(-half, -shoulder)])
	batch.prism(material, outline, thick, Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, middle, 0.0)), false)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

class_name OpeningShips
extends RefCounted
## What's coming and going over Ichiro Prime in the opening film
## (OpeningOrbit): Dagbore's ore haulers, and the fire out of anybody's drives.
## The House's own are OpeningFleet's. Noses are -Z.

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


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

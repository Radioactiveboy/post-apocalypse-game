class_name StartingArea
extends Node3D
## The hand-placed camp around the spawn point: the shack straight ahead, a
## campfire, a wrecked car, barrels, tyres, dead trees and a broken fence.
## Positions are in world space, with the spawn at the origin and the camera
## first looking toward -Z.

const SHACK_POSITION := Vector3(-1.5, 0.0, -11.0)
## Ground the random props and loot keep away from, as XZ rectangles.
const KEEP_CLEAR: Array[Rect2] = [
	Rect2(-4.6, -13.6, 6.4, 6.0),   # Shack and its doorstep.
	Rect2(5.2, -14.0, 6.6, 6.0),    # Car wreck.
	Rect2(1.6, -6.6, 4.0, 4.0),     # Campfire.
	Rect2(-6.6, -13.0, 2.2, 5.6),   # Water tank and pallets.
]

var _rng := RandomNumberGenerator.new()


## True if a world position is on one of the hand-placed features.
static func is_blocked(pos: Vector3) -> bool:
	var point := Vector2(pos.x, pos.z)
	for rect in KEEP_CLEAR:
		if rect.has_point(point):
			return true
	return false


func _ready() -> void:
	_rng.seed = 2077
	_add_ground_patches()
	var shack := Shack.new()
	shack.name = "Shack"
	shack.position = SHACK_POSITION
	add_child(shack)
	_add_water_tank(Vector3(-5.2, 0.0, -11.5))
	_add_pallets(Vector3(-5.3, 0.0, -8.4))
	_add_barrels(Vector3(1.9, 0.0, -9.2))
	_add_campfire(Vector3(3.6, 0.0, -4.6))
	_add_car_wreck(Vector3(8.5, 0.0, -11.0), 25.0)
	_add_tyre_pile(Vector3(-7.0, 0.0, -4.0))
	_add_signpost(Vector3(-2.6, 0.0, -3.4))
	_add_fence()
	for spot: Vector3 in [Vector3(-9.0, 0.0, -13.5), Vector3(10.5, 0.0, -1.5), Vector3(-5.5, 0.0, 5.0), Vector3(13.0, 0.0, -17.0)]:
		_add_dead_tree(spot)
	for spot: Vector3 in [Vector3(6.0, 0.0, 3.0), Vector3(-8.5, 0.0, -8.5), Vector3(4.0, 0.0, -15.0)]:
		_add_rubble(spot)


## Trampled dirt around the camp and a worn path up to the shack door.
func _add_ground_patches() -> void:
	var dirt := Scenery.flat(Color(0.3, 0.26, 0.2))
	var clearing := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 11.0
	disc.bottom_radius = 11.0
	disc.height = 0.01
	disc.radial_segments = 24
	disc.material = dirt
	clearing.mesh = disc
	clearing.position = Vector3(0.0, 0.005, -6.0)
	clearing.scale = Vector3(1.2, 1.0, 1.0)
	add_child(clearing)
	var path := Scenery.flat(Color(0.26, 0.22, 0.17))
	var door := SHACK_POSITION + Vector3(Shack.DOOR_X, 0.0, Shack.DEPTH / 2.0)
	var length := Vector2(door.x, door.z).length()
	Scenery.box(self, Vector3(1.4, 0.01, length), Vector3(door.x / 2.0, 0.012, door.z / 2.0), path, Vector3(0.0, rad_to_deg(atan2(door.x, door.z)), 0.0), false)


func _add_water_tank(pos: Vector3) -> void:
	var stand := Scenery.wood(Color(0.42, 0.34, 0.26))
	for dx: float in [-0.5, 0.5]:
		for dz: float in [-0.5, 0.5]:
			Scenery.box(self, Vector3(0.1, 1.2, 0.1), pos + Vector3(dx, 0.6, dz), stand, Vector3.ZERO, false)
	Scenery.box(self, Vector3(1.2, 0.08, 1.2), pos + Vector3(0.0, 1.22, 0.0), stand, Vector3.ZERO, false)
	Scenery.blocker(self, Vector3(1.2, 2.6, 1.2), pos + Vector3(0.0, 1.3, 0.0))
	Scenery.cylinder(self, 0.55, 1.3, pos + Vector3(0.0, 1.91, 0.0), Scenery.flat(Color(0.2, 0.32, 0.45), 0.6), Vector3.ZERO, false)
	Scenery.cylinder(self, 0.3, 0.06, pos + Vector3(0.0, 2.59, 0.0), Scenery.flat(Color(0.15, 0.24, 0.34), 0.6), Vector3.ZERO, false)
	# Pipe running over to the shack wall.
	var pipe := Scenery.flat(Color(0.4, 0.38, 0.35), 0.5, 0.7)
	Scenery.cylinder(self, 0.04, 1.6, pos + Vector3(0.8, 1.5, 0.0), pipe, Vector3(0.0, 0.0, 90.0), false)


func _add_pallets(pos: Vector3) -> void:
	var wood := Scenery.wood(Color(0.6, 0.5, 0.36))
	for layer in 3:
		var base := pos + Vector3(_rng.randf_range(-0.08, 0.08), layer * 0.15, _rng.randf_range(-0.08, 0.08))
		var turn := _rng.randf_range(-8.0, 8.0)
		var pallet := Node3D.new()
		pallet.position = base
		pallet.rotation_degrees.y = turn
		add_child(pallet)
		for dz: float in [-0.5, 0.0, 0.5]:
			Scenery.box(pallet, Vector3(1.2, 0.1, 0.1), Vector3(0.0, 0.05, dz), wood, Vector3.ZERO, false)
		for i in 5:
			Scenery.box(pallet, Vector3(0.2, 0.03, 1.1), Vector3(-0.48 + i * 0.24, 0.115, 0.0), wood, Vector3.ZERO, false)
	Scenery.blocker(self, Vector3(1.3, 0.45, 1.2), pos + Vector3(0.0, 0.225, 0.0))
	# One pallet leaning on the stack.
	var leaning := Node3D.new()
	leaning.position = pos + Vector3(0.0, 0.55, 0.75)
	leaning.rotation_degrees.x = 70.0
	add_child(leaning)
	for i in 5:
		Scenery.box(leaning, Vector3(0.2, 0.03, 1.1), Vector3(-0.48 + i * 0.24, 0.0, 0.0), wood, Vector3.ZERO, false)


func _add_barrels(pos: Vector3) -> void:
	var colors: Array[Color] = [Color(0.5, 0.18, 0.12), Color(0.2, 0.3, 0.4), Color(0.45, 0.4, 0.2), Color(0.5, 0.18, 0.12)]
	var spots: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(0.62, 0.0, 0.18), Vector3(0.3, 0.0, -0.55)]
	for i in spots.size():
		_add_barrel(pos + spots[i], colors[i], false)
	# One knocked over, rolled away from the others.
	_add_barrel(pos + Vector3(1.4, 0.0, 0.9), colors[3], true)


func _add_barrel(pos: Vector3, color: Color, tipped: bool) -> void:
	var barrel := Node3D.new()
	barrel.position = pos
	if tipped:
		barrel.position.y = 0.3
		barrel.rotation_degrees = Vector3(90.0, _rng.randf_range(0.0, 360.0), 0.0)
	else:
		barrel.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
	add_child(barrel)
	var paint := Scenery.flat(color, 0.7, 0.4)
	var y0 := 0.0 if tipped else 0.45
	var center := Vector3(0.0, y0, 0.0)
	Scenery.cylinder(barrel, 0.3, 0.9, center, paint)
	var band := Scenery.flat(color.darkened(0.35), 0.6, 0.5)
	for dy: float in [-0.3, 0.3]:
		Scenery.cylinder(barrel, 0.31, 0.04, center + Vector3(0.0, dy, 0.0), band, Vector3.ZERO, false)
	# Rust ring on the lid.
	Scenery.cylinder(barrel, 0.24, 0.01, center + Vector3(0.0, 0.455, 0.0), Scenery.flat(Color(0.45, 0.26, 0.15)), Vector3.ZERO, false)


func _add_campfire(pos: Vector3) -> void:
	var stone := Scenery.flat(Color(0.45, 0.44, 0.42))
	for i in 9:
		var angle := TAU * i / 9.0
		var size := Vector3(_rng.randf_range(0.18, 0.26), _rng.randf_range(0.12, 0.18), _rng.randf_range(0.16, 0.22))
		Scenery.box(self, size, pos + Vector3(cos(angle) * 0.55, size.y / 2.0, sin(angle) * 0.55), stone, Vector3(0.0, rad_to_deg(-angle) + _rng.randf_range(-15.0, 15.0), 0.0), false)
	Scenery.cylinder(self, 0.45, 0.02, pos + Vector3(0.0, 0.01, 0.0), Scenery.flat(Color(0.08, 0.07, 0.06)), Vector3.ZERO, false)
	var charred := Scenery.flat(Color(0.12, 0.09, 0.07))
	for i in 4:
		Scenery.cylinder(self, 0.06, 0.8, pos + Vector3(0.0, 0.12, 0.0), charred, Vector3(70.0, i * 45.0, 0.0), false)
	Scenery.box(self, Vector3(0.35, 0.06, 0.35), pos + Vector3(0.0, 0.05, 0.0), Scenery.glow(Color(1.0, 0.35, 0.08), 1.5), Vector3(0.0, 20.0, 0.0), false)
	Scenery.blocker(self, Vector3(1.0, 0.3, 1.0), pos + Vector3(0.0, 0.15, 0.0))
	_add_fire_particles(pos + Vector3(0.0, 0.15, 0.0))

	var light := FlickerLight.new()
	light.name = "CampfireLight"
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = 1.5
	light.omni_range = 6.0
	light.flicker = 0.2
	light.position = pos + Vector3(0.0, 0.6, 0.0)
	add_child(light)

	# Log benches either side.
	var log_wood := Scenery.flat(Color(0.35, 0.27, 0.2))
	Scenery.cylinder(self, 0.18, 1.6, pos + Vector3(-1.6, 0.18, 0.2), log_wood, Vector3(90.0, 15.0, 0.0))
	Scenery.cylinder(self, 0.18, 1.4, pos + Vector3(0.3, 0.18, -1.6), log_wood, Vector3(90.0, 80.0, 0.0))
	# A cooking pot on a stone.
	Scenery.cylinder(self, 0.14, 0.18, pos + Vector3(0.75, 0.2, 0.35), Scenery.flat(Color(0.2, 0.2, 0.2), 0.5, 0.8), Vector3.ZERO, false)


func _add_fire_particles(pos: Vector3) -> void:
	var flames := CPUParticles3D.new()
	flames.name = "Flames"
	flames.position = pos
	flames.amount = 24
	flames.lifetime = 0.8
	flames.mesh = _particle_quad(Color(1.0, 0.55, 0.15), true)
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.15
	flames.direction = Vector3.UP
	flames.spread = 12.0
	flames.gravity = Vector3(0.0, 1.2, 0.0)
	flames.initial_velocity_min = 0.3
	flames.initial_velocity_max = 0.7
	flames.scale_amount_min = 0.15
	flames.scale_amount_max = 0.3
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	flames.scale_amount_curve = shrink
	var fire_ramp := Gradient.new()
	fire_ramp.set_color(0, Color(1.0, 0.85, 0.4))
	fire_ramp.set_color(1, Color(0.8, 0.15, 0.02, 0.0))
	flames.color_ramp = fire_ramp
	add_child(flames)

	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.position = pos + Vector3(0.0, 0.5, 0.0)
	smoke.amount = 16
	smoke.lifetime = 4.0
	smoke.mesh = _particle_quad(Color(0.35, 0.33, 0.3), false)
	smoke.direction = Vector3.UP
	smoke.spread = 10.0
	smoke.gravity = Vector3(0.3, 0.25, 0.0)
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 0.6
	smoke.scale_amount_min = 0.4
	smoke.scale_amount_max = 0.7
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.4))
	grow.add_point(Vector2(1.0, 1.5))
	smoke.scale_amount_curve = grow
	var smoke_ramp := Gradient.new()
	smoke_ramp.set_color(0, Color(1.0, 1.0, 1.0, 0.35))
	smoke_ramp.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	smoke.color_ramp = smoke_ramp
	add_child(smoke)


## A camera-facing quad for particles, tinted by each particle's colour.
func _particle_quad(color: Color, emissive: bool) -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.albedo_texture = _soft_dot()
	if emissive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = material
	return quad


func _soft_dot() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 32
	texture.height = 32
	return texture


func _add_car_wreck(pos: Vector3, heading: float) -> void:
	var car := Node3D.new()
	car.name = "CarWreck"
	car.position = pos
	# Sagging on the corner with the missing wheel.
	car.rotation_degrees = Vector3(0.0, heading, 4.0)
	add_child(car)
	var paint := Scenery.flat(Color(0.32, 0.42, 0.4), 0.7, 0.4)
	var rust := Scenery.flat(Color(0.42, 0.24, 0.14), 0.9, 0.3)
	var dark := Scenery.flat(Color(0.08, 0.08, 0.08), 0.3, 0.2)
	var rubber := Scenery.flat(Color(0.1, 0.1, 0.1), 0.9)
	Scenery.box(car, Vector3(4.2, 0.7, 1.8), Vector3(0.0, 0.7, 0.0), paint, Vector3.ZERO, false)
	Scenery.box(car, Vector3(2.1, 0.6, 1.65), Vector3(-0.3, 1.35, 0.0), paint, Vector3.ZERO, false)
	# Empty windows and windscreen.
	Scenery.box(car, Vector3(1.8, 0.42, 1.67), Vector3(-0.3, 1.37, 0.0), dark, Vector3.ZERO, false)
	Scenery.box(car, Vector3(0.05, 0.42, 1.45), Vector3(0.77, 1.37, 0.0), dark, Vector3.ZERO, false)
	# Bonnet popped open, rust patches, a bumper hanging off.
	Scenery.box(car, Vector3(1.1, 0.04, 1.7), Vector3(1.55, 1.25, 0.0), paint, Vector3(0.0, 0.0, 35.0), false)
	Scenery.box(car, Vector3(0.9, 0.02, 0.6), Vector3(-1.4, 1.06, 0.4), rust, Vector3.ZERO, false)
	Scenery.box(car, Vector3(0.7, 0.4, 0.02), Vector3(0.6, 0.75, 0.91), rust, Vector3.ZERO, false)
	Scenery.box(car, Vector3(0.12, 0.18, 1.7), Vector3(2.15, 0.4, 0.15), Scenery.flat(Color(0.5, 0.5, 0.48), 0.4, 0.8), Vector3(12.0, 0.0, -10.0), false)
	for wheel: Vector3 in [Vector3(-1.4, 0.35, 0.85), Vector3(-1.4, 0.35, -0.85), Vector3(1.35, 0.35, -0.85)]:
		Scenery.cylinder(car, 0.35, 0.25, wheel, rubber, Vector3(90.0, 0.0, 0.0), false)
	Scenery.blocker(car, Vector3(4.3, 1.7, 1.9), Vector3(0.0, 0.85, 0.0))
	# The missing wheel lies flat nearby.
	var tyre := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.2
	torus.outer_radius = 0.36
	torus.material = rubber
	tyre.mesh = torus
	tyre.position = pos + Vector3(-1.5, 0.08, 2.4)
	add_child(tyre)


func _add_tyre_pile(pos: Vector3) -> void:
	var rubber := Scenery.flat(Color(0.1, 0.1, 0.1), 0.9)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.22
	torus.outer_radius = 0.4
	torus.material = rubber
	for i in 4:
		var tyre := MeshInstance3D.new()
		tyre.mesh = torus
		tyre.position = pos + Vector3(_rng.randf_range(-0.06, 0.06), 0.09 + i * 0.17, _rng.randf_range(-0.06, 0.06))
		tyre.rotation_degrees = Vector3(_rng.randf_range(-4.0, 4.0), 0.0, _rng.randf_range(-4.0, 4.0))
		add_child(tyre)
	var leaning := MeshInstance3D.new()
	leaning.mesh = torus
	leaning.position = pos + Vector3(0.75, 0.38, 0.1)
	leaning.rotation_degrees = Vector3(0.0, 20.0, 70.0)
	add_child(leaning)
	Scenery.blocker(self, Vector3(0.8, 0.7, 0.8), pos + Vector3(0.0, 0.35, 0.0))


func _add_signpost(pos: Vector3) -> void:
	var post := Scenery.wood(Color(0.45, 0.36, 0.27))
	var sign_root := Node3D.new()
	sign_root.position = pos
	sign_root.rotation_degrees = Vector3(0.0, 20.0, -5.0)
	add_child(sign_root)
	Scenery.cylinder(sign_root, 0.06, 2.0, Vector3(0.0, 1.0, 0.0), post)
	Scenery.box(sign_root, Vector3(1.3, 0.4, 0.05), Vector3(0.45, 1.65, 0.07), Scenery.wood(Color(0.62, 0.55, 0.42)), Vector3(0.0, 0.0, 4.0), false)
	var label := Label3D.new()
	label.text = "NORTH DAM 6 KM"
	label.font_size = 48
	label.outline_size = 0
	label.modulate = Color(0.12, 0.1, 0.08)
	label.pixel_size = 0.004
	label.position = Vector3(0.45, 1.65, 0.1)
	label.rotation_degrees.z = 4.0
	sign_root.add_child(label)


func _add_fence() -> void:
	var post := Scenery.flat(Color(0.45, 0.44, 0.42), 0.5, 0.7)
	const SPAN := 2.5
	const HEIGHT := 1.9
	var start := Vector3(-12.0, 0.0, -18.0)
	# Back fence runs east; a short return runs back along the west side.
	var runs: Array = [[start, Vector3.RIGHT, 10], [start, Vector3.BACK, 3]]
	for run: Array in runs:
		var origin: Vector3 = run[0]
		var dir: Vector3 = run[1]
		var count: int = run[2]
		# Quads span X; turn each panel to run along the fence line.
		var yaw := rad_to_deg(atan2(-dir.z, dir.x))
		for i in count + 1:
			var lean := _rng.randf_range(-6.0, 6.0)
			Scenery.cylinder(self, 0.04, HEIGHT + 0.1, origin + dir * SPAN * i + Vector3(0.0, (HEIGHT + 0.1) / 2.0, 0.0), post, Vector3(lean, 0.0, lean * 0.5))
			if i == count:
				break
			# Some panels are torn down or missing.
			var roll := _rng.randf()
			if roll < 0.2:
				continue
			var mid := origin + dir * SPAN * (i + 0.5)
			var tilt := 0.0 if roll > 0.35 else 75.0
			var panel_y := HEIGHT / 2.0 if tilt == 0.0 else 0.35
			var panel := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2(SPAN, HEIGHT)
			quad.material = Scenery.chain_link(Vector2(SPAN, HEIGHT) * 6.0)
			panel.mesh = quad
			panel.position = mid + Vector3(0.0, panel_y, 0.0)
			panel.rotation_degrees = Vector3(tilt, yaw, 0.0)
			add_child(panel)
			if tilt == 0.0:
				Scenery.blocker(self, Vector3(SPAN, HEIGHT, 0.05), panel.position, Vector3(0.0, yaw, 0.0))


func _add_dead_tree(pos: Vector3) -> void:
	var bark := Scenery.flat(Color(0.3, 0.26, 0.22))
	var height := _rng.randf_range(3.0, 4.5)
	var tree := Node3D.new()
	tree.position = pos
	tree.rotation_degrees = Vector3(_rng.randf_range(-4.0, 4.0), _rng.randf_range(0.0, 360.0), _rng.randf_range(-4.0, 4.0))
	add_child(tree)
	Scenery.cylinder(tree, 0.22, height, Vector3(0.0, height / 2.0, 0.0), bark, Vector3.ZERO, true, 0.07)
	for i in _rng.randi_range(3, 5):
		var length := _rng.randf_range(0.8, 1.6)
		var y := _rng.randf_range(height * 0.45, height * 0.85)
		var angle := _rng.randf_range(0.0, TAU)
		var pitch := _rng.randf_range(35.0, 60.0)
		var branch := Node3D.new()
		branch.position = Vector3(0.0, y, 0.0)
		branch.rotation = Vector3(0.0, angle, deg_to_rad(-pitch))
		tree.add_child(branch)
		Scenery.cylinder(branch, 0.06, length, Vector3(0.0, length / 2.0, 0.0), bark, Vector3.ZERO, false, 0.015)


func _add_rubble(pos: Vector3) -> void:
	var concrete := Scenery.flat(Color(0.52, 0.5, 0.47))
	var brick := Scenery.flat(Color(0.5, 0.3, 0.24))
	for i in 7:
		var size := Vector3(_rng.randf_range(0.2, 0.7), _rng.randf_range(0.1, 0.35), _rng.randf_range(0.2, 0.6))
		var offset := Vector3(_rng.randf_range(-1.0, 1.0), size.y / 2.0, _rng.randf_range(-1.0, 1.0))
		var rot := Vector3(_rng.randf_range(-15.0, 15.0), _rng.randf_range(0.0, 360.0), _rng.randf_range(-15.0, 15.0))
		Scenery.box(self, size, pos + offset, brick if i % 3 == 0 else concrete, rot, false)
	# Rebar sticking out of the biggest slab.
	var slab := Vector3(1.4, 0.25, 0.9)
	Scenery.box(self, slab, pos + Vector3(0.0, 0.12, 0.0), concrete, Vector3(0.0, _rng.randf_range(0.0, 360.0), 6.0))
	var rebar := Scenery.flat(Color(0.35, 0.22, 0.14), 0.8, 0.6)
	for i in 3:
		Scenery.cylinder(self, 0.015, 0.7, pos + Vector3(-0.4 + i * 0.3, 0.45, 0.1), rebar, Vector3(_rng.randf_range(-30.0, 30.0), 0.0, _rng.randf_range(-30.0, 30.0)), false)

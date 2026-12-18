extends Node3D
## A small street corner dressed with every piece of the grime kit, to see
## how they look together and to copy placements from. Open
## scenes/kit_showcase.tscn and press F6. Number keys 1-4 switch cameras.
##
## Screenshots: run with `-- --shots=<folder>` and it saves one PNG per
## camera there, then quits.

const VIEWS: Array[Array] = [
	[Vector3(0.5, 2.0, 8.5), Vector3(-0.5, 1.8, -4.0)],    # Whole corner.
	[Vector3(-2.2, 1.6, -0.6), Vector3(-4.0, 1.7, -6.0)],  # Shopfront and shutter.
	[Vector3(3.0, 1.4, 1.6), Vector3(6.5, 0.6, -2.5)],     # Rubbish and barrels.
	[Vector3(-4.5, 1.7, 1.5), Vector3(-9.0, 2.2, -2.0)],   # Pipes, vent, cables.
]

var _camera: Camera3D


func _ready() -> void:
	_add_environment()
	_build_street()
	_build_shopfront(Vector3(-4.0, 0.0, -6.0), "MEDIKIT", Color(0.2, 0.9, 0.6), 0.0, false)
	_build_shopfront(Vector3(3.0, 0.0, -6.0), "KRYL-FUEL", Color(1.0, 0.3, 0.15), 1.7, true)
	_build_left_wall()
	_build_dressing()
	_camera = Camera3D.new()
	_camera.fov = 62.0
	add_child(_camera)
	_use_view(0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_take_shots(arg.trim_prefix("--shots="))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		var index: int = (event as InputEventKey).keycode - KEY_1
		if index >= 0 and index < VIEWS.size():
			_use_view(index)


func _use_view(index: int) -> void:
	var view: Array = VIEWS[index]
	_camera.position = view[0]
	_camera.look_at(view[1])


func _take_shots(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for i in VIEWS.size():
		_use_view(i)
		for frame in 30:
			await get_tree().process_frame
		var image := get_viewport().get_texture().get_image()
		image.save_png(folder.path_join("kit_view_%d.png" % i))
	get_tree().quit()


func _add_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.06, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.33, 0.36)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.5
	env.ssr_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.2, 0.18)
	env.fog_density = 0.025
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.8
	env.adjustment_contrast = 1.08
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	# Cold, weak light falling down the atrium from far above.
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.7, 0.75, 0.85)
	sun.light_energy = 0.35
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-62.0, 25.0, 0.0)
	add_child(sun)


func _build_street() -> void:
	var ground := StaticBody3D.new()
	add_child(ground)
	GrimeKit.solid_box(ground, Vector3(22.0, 0.2, 18.0), Vector3(0.0, -0.1, 0.0), GrimeMaterials.concrete_floor())
	# Gutter of filthier concrete along the shopfronts, and a steel grate.
	GrimeKit.mesh_box(self, Vector3(18.0, 0.02, 1.2), Vector3(0.0, 0.005, -4.6), GrimeMaterials.dirty_concrete())
	GrimeKit.mesh_box(self, Vector3(1.4, 0.03, 0.8), Vector3(0.5, 0.012, -4.6), GrimeMaterials.floor_grate())
	GrimeKit.mesh_box(self, Vector3(4.0, 0.03, 2.5), Vector3(-6.5, 0.012, 3.5), GrimeMaterials.floor_plate())
	GrimeKit.model(self, "water_manhole_cover", Vector3(2.0, 0.0, 2.5), 20.0, 1.0, false)
	GrimeKit.hazard_kerb(self, Vector3(-1.5, 0.0, -3.9), 10.0)
	# Back wall with a high walkway along it.
	var wall := StaticBody3D.new()
	add_child(wall)
	var concrete := GrimeMaterials.concrete()
	GrimeKit.solid_box(wall, Vector3(22.0, 4.2, 0.5), Vector3(0.0, 5.9, -6.25), concrete)
	for span: Vector2 in [Vector2(-11.0, -5.6), Vector2(-2.4, 1.4), Vector2(4.6, 11.0)]:
		GrimeKit.solid_box(wall, Vector3(span.y - span.x, 3.8, 0.5), Vector3((span.x + span.y) / 2.0, 1.9, -6.25), concrete)
	GrimeKit.solid_box(wall, Vector3(22.0, 0.35, 2.2), Vector3(0.0, 4.6, -4.9), GrimeMaterials.floor_plate())
	GrimeKit.mesh_box(wall, Vector3(22.0, 0.08, 0.08), Vector3(0.0, 5.6, -3.85), GrimeMaterials.rusted_metal())
	for x in range(-10, 11, 2):
		GrimeKit.mesh_box(wall, Vector3(0.06, 1.0, 0.06), Vector3(x, 5.1, -3.85), GrimeMaterials.rusted_metal())
	GrimeKit.strip_light(self, Vector3(-4.0, 4.42, -4.6), 90.0, false)
	GrimeKit.strip_light(self, Vector3(3.0, 4.42, -4.6), 90.0, true)
	GrimeKit.pipe_run(self, Vector3(-11.0, 4.24, -5.85), Vector3(11.0, 4.24, -5.85), 0.12)
	GrimeKit.pipe_run(self, Vector3(-11.0, 3.98, -5.9), Vector3(11.0, 3.98, -5.9), 0.07)
	GrimeKit.cable_run(self, Vector3(-9.0, 4.3, -3.9), Vector3(9.0, 4.3, -3.9), 0.6, 3)
	GrimeKit.decal(self, "leak", Vector3(-7.5, 2.4, -6.0), Vector2(2.0, 3.0), 0.0, true)
	GrimeKit.decal(self, "rust_streak", Vector3(0.6, 2.6, -6.0), Vector2(1.6, 2.6), 0.0, true)
	GrimeKit.decal(self, "graffiti_1", Vector3(-0.6, 1.3, -6.0), Vector2(2.2, 2.2), 0.0, true)
	GrimeKit.decal(self, "stencil_sector", Vector3(7.5, 2.0, -6.0), Vector2(2.0, 2.0), 0.0, true)
	GrimeKit.decal(self, "graffiti_3", Vector3(8.0, 0.9, -6.0), Vector2(2.4, 2.4), 0.0, true)
	GrimeKit.security_camera(self, Vector3(9.0, 3.3, -6.0), 200.0)


## A shop opening in the back wall: a dark empty unit behind, a shutter
## (raised by `open_height`), its housing and rails, and a sign above.
func _build_shopfront(centre: Vector3, title: String, color: Color, open_height: float, flicker: bool) -> void:
	var width := 3.0
	var height := 2.8
	# Empty unit behind the opening.
	var unit := StaticBody3D.new()
	unit.position = centre + Vector3(0.0, 0.0, -2.2)
	add_child(unit)
	var inside := GrimeMaterials.concrete(Color(0.5, 0.48, 0.45))
	GrimeKit.solid_box(unit, Vector3(width + 0.6, 3.8, 0.2), Vector3(0.0, 1.9, -1.9), inside)
	GrimeKit.solid_box(unit, Vector3(0.2, 3.8, 4.0), Vector3(-(width + 0.6) / 2.0, 1.9, 0.0), inside)
	GrimeKit.solid_box(unit, Vector3(0.2, 3.8, 4.0), Vector3((width + 0.6) / 2.0, 1.9, 0.0), inside)
	GrimeKit.solid_box(unit, Vector3(width + 0.6, 0.2, 4.0), Vector3(0.0, 3.9, 0.0), inside)
	GrimeKit.cage_lamp(self, centre + Vector3(0.0, 3.8, -2.4))
	GrimeKit.model(self, "steel_frame_shelves_01", centre + Vector3(-0.9, 0.0, -3.7), 0.0)
	GrimeKit.litter(self, centre + Vector3(0.0, 0.0, -2.2), 1.5, 12, title.hash())
	# Lintel over the opening.
	var lintel := StaticBody3D.new()
	add_child(lintel)
	GrimeKit.solid_box(lintel, Vector3(width + 1.2, 1.0, 0.5), centre + Vector3(0.0, height + 0.5, -0.25), GrimeMaterials.concrete())
	var shutter := GrimeKit.shutter(width, height)
	shutter.position = centre + Vector3(0.0, open_height, -0.05)
	add_child(shutter)
	GrimeKit.decal(shutter, "stencil_warning" if open_height == 0.0 else "graffiti_2", Vector3(0.0, 1.4, 0.026), Vector2(2.0, 2.0), 0.0, true)
	GrimeKit.shutter_housing(self, centre + Vector3(0.0, height, 0.0), width, 0.0, height)
	GrimeKit.neon_sign(self, centre + Vector3(0.0, height + 0.75, 0.0), title, color, 0.0, flicker)
	GrimeKit.decal(self, "dirt", centre + Vector3(0.0, 0.0, 0.8), Vector2(3.5, 2.0))


func _build_left_wall() -> void:
	var wall := StaticBody3D.new()
	add_child(wall)
	GrimeKit.solid_box(wall, Vector3(0.4, 8.0, 18.0), Vector3(-9.2, 4.0, 0.0), GrimeMaterials.metal_panel(Color(0.55, 0.6, 0.58)))
	GrimeKit.mesh_box(wall, Vector3(0.05, 1.2, 18.0), Vector3(-8.98, 0.6, 0.0), GrimeMaterials.rusted_metal(Color(0.7, 0.65, 0.6)))
	for y in [0.6, 0.85, 1.1]:
		GrimeKit.pipe_run(self, Vector3(-8.8, y + 1.2, -6.0), Vector3(-8.8, y + 1.2, 8.0), 0.06)
	GrimeKit.pipe_run(self, Vector3(-8.75, 0.0, 1.0), Vector3(-8.75, 7.5, 1.0), 0.16)
	GrimeKit.vent(self, Vector3(-9.0, 3.4, -2.5), 90.0, true, 1.0)
	GrimeKit.aircon_unit(self, Vector3(-9.0, 3.0, 4.0), 90.0)
	GrimeKit.junction_box(self, Vector3(-8.95, 0.0, -1.0), 90.0, 1)
	GrimeKit.junction_box(self, Vector3(-8.95, 0.0, 3.0), 90.0, 2)
	GrimeKit.cable_run(self, Vector3(-8.9, 3.9, -1.6), Vector3(-8.9, 3.9, 6.0), 0.5, 4)
	GrimeKit.neon_sign(self, Vector3(-8.98, 4.5, 1.8), "ZONE K-14", Color(0.3, 0.6, 1.0), 90.0)
	GrimeKit.decal(self, "rust_streak", Vector3(-8.97, 5.2, -2.5), Vector2(1.4, 2.4), 90.0, true)
	GrimeKit.decal(self, "graffiti_2", Vector3(-8.97, 1.6, 6.0), Vector2(2.0, 2.0), 90.0, true)


func _build_dressing() -> void:
	GrimeKit.rubbish_pile(self, Vector3(6.5, 0.0, -2.6), 1.4, 1)
	GrimeKit.rubbish_pile(self, Vector3(-7.2, 0.0, -4.6), 0.9, 2)
	GrimeKit.burn_barrel(self, Vector3(3.6, 0.0, -1.0))
	GrimeKit.decal(self, "scorch", Vector3(3.6, 0.0, -1.0), Vector2(2.2, 2.2))
	GrimeKit.barrel(self, Vector3(8.4, 0.0, -0.6), 10.0)
	GrimeKit.barrel(self, Vector3(8.9, 0.0, 0.3), 70.0)
	GrimeKit.trash_can(self, Vector3(-1.4, 0.0, -4.5), 30.0)
	GrimeKit.trash_can(self, Vector3(-0.6, 0.0, -4.4), -40.0, true)
	GrimeKit.crate(self, Vector3(8.6, 0.0, -4.6), 8.0)
	GrimeKit.crate(self, Vector3(8.4, 1.0, -4.6), -5.0)
	GrimeKit.crate(self, Vector3(7.0, 0.0, -5.2), 85.0, "military")
	GrimeKit.crate(self, Vector3(-6.4, 0.0, 1.0), 20.0, "plastic")
	GrimeKit.crate(self, Vector3(-6.6, 0.38, 1.1), 35.0, "plastic")
	GrimeKit.model(self, "concrete_road_barrier_02", Vector3(1.0, 0.0, 5.5), 80.0)
	GrimeKit.model(self, "rusted_wheel_rim_01", Vector3(5.0, 0.0, 2.8), 40.0, 1.0, false)
	GrimeKit.model(self, "spray_paint_bottles_02", Vector3(-0.8, 0.0, -5.4), 0.0, 1.0, false)
	GrimeKit.decal(self, "puddle", Vector3(-2.5, 0.0, 1.5), Vector2(3.2, 2.2), 30.0)
	GrimeKit.decal(self, "puddle", Vector3(1.6, 0.0, -2.8), Vector2(2.0, 1.4), 110.0)
	GrimeKit.decal(self, "oil", Vector3(5.0, 0.0, 0.5), Vector2(1.6, 1.6), 0.0)
	GrimeKit.decal(self, "dirt", Vector3(-4.5, 0.0, 4.5), Vector2(5.0, 5.0), 40.0)
	GrimeKit.decal(self, "dirt", Vector3(4.5, 0.0, 4.0), Vector2(4.0, 4.0), 140.0)
	GrimeKit.litter(self, Vector3(0.0, 0.0, 0.0), 8.0, 90, 7)

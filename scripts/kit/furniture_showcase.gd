extends Node3D
## Every FurnitureKit piece and furniture scan in three little sets: a
## noodle bar, a hab room and a guarded checkpoint. Open
## scenes/furniture_showcase.tscn and press F6; keys 1-5 switch cameras.
## docs/furniture-kit.md lists the calls; this file is a worked example.
##
## Screenshots: run with `-- --shots=<folder>` and it saves one PNG per
## camera there, then quits.

const VIEWS: Array[Array] = [
	[Vector3(0.0, 3.2, 11.0), Vector3(0.0, 1.2, -2.0)],     # Everything.
	[Vector3(-7.0, 1.7, 3.6), Vector3(-8.0, 1.2, -2.5)],    # Noodle bar.
	[Vector3(0.6, 1.6, 3.2), Vector3(-0.2, 0.9, -2.5)],     # Hab room.
	[Vector3(8.5, 1.7, 5.5), Vector3(8.0, 1.6, -2.0)],      # Checkpoint.
	[Vector3(6.0, 1.0, 1.2), Vector3(9.0, 1.8, -2.4)],      # Barricade close up.
]

var _camera: Camera3D


func _ready() -> void:
	_add_environment()
	_build_stage()
	_build_noodle_bar(Vector3(-8.0, 0.0, -2.0))
	_build_hab(Vector3(0.0, 0.0, -2.0))
	_build_checkpoint(Vector3(8.0, 0.0, -2.0))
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
		image.save_png(folder.path_join("furniture_view_%d.png" % i))
	get_tree().quit()


func _add_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.05, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.33, 0.36)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 2.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.2, 0.18, 0.16)
	env.fog_density = 0.02
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.85
	env.adjustment_contrast = 1.08
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.7, 0.75, 0.85)
	sun.light_energy = 0.3
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-55.0, 20.0, 0.0)
	add_child(sun)


func _build_stage() -> void:
	var stage := StaticBody3D.new()
	add_child(stage)
	GrimeKit.solid_box(stage, Vector3(30.0, 0.2, 14.0), Vector3(0.0, -0.1, 0.0), GrimeMaterials.concrete_floor())
	GrimeKit.solid_box(stage, Vector3(30.0, 4.4, 0.4), Vector3(0.0, 2.2, -5.2), GrimeMaterials.concrete())
	for x: float in [-4.0, 4.0]:
		GrimeKit.solid_box(stage, Vector3(0.3, 4.4, 6.0), Vector3(x, 2.2, -2.2), GrimeMaterials.concrete(Color(0.6, 0.58, 0.55)))
	for x: float in [-11.5, 11.5]:
		FurnitureKit.wall_rib(self, Vector3(x, 0.0, -5.0), 4.4, 0.5)


## A street-food counter: steel range under a hood, pots on the burners,
## a fluted counter with stools, a menu screen and café tables in front.
func _build_noodle_bar(at: Vector3) -> void:
	var range_node := FurnitureKit.cooking_range(self, at + Vector3(0.0, 0.0, -2.4), 0.0, 2.6, 3, true, 4.4)
	var burners: Array = range_node.get_meta("burners")
	for b: Vector3 in burners:
		GrimeKit.model(self, "pot_enamel_01", range_node.to_global(b) , randf() * 360.0, 1.4, false)
	FurnitureKit.service_counter(self, at + Vector3(0.0, 0.0, -0.9), 0.0, 3.6)
	GrimeKit.model(self, "CashRegister_01", at + Vector3(1.3, 1.09, -0.85), 180.0, 0.8, false)
	for k in 4:
		GrimeKit.model(self, "metal_stool_01", at + Vector3(-1.3 + k * 0.85, 0.0, 0.0), k * 37.0)
	FurnitureKit.wall_screen(self, at + Vector3(-2.2, 2.6, -3.0), 0.0, Vector2(1.3, 0.75), Color(1.0, 0.45, 0.6), "SYNTH NOODLE  3 KIN\nBROTH  1 KIN\nKAFF  2 KIN")
	FurnitureKit.pendant_lamp(self, at + Vector3(-0.9, 4.4, -0.9), 1.8, Color(1.0, 0.7, 0.45), 2.0, 6.0)
	FurnitureKit.pendant_lamp(self, at + Vector3(0.9, 4.4, -0.9), 1.8, Color(1.0, 0.7, 0.45), 2.0, 6.0)
	FurnitureKit.ceiling_fan(self, at + Vector3(0.0, 4.4, 1.8))
	FurnitureKit.round_table(self, at + Vector3(-1.4, 0.0, 2.2), Color(0.5, 0.2, 0.15))
	FurnitureKit.round_table(self, at + Vector3(1.4, 0.0, 2.6), Color(0.2, 0.32, 0.36))
	GrimeKit.model(self, "plastic_monobloc_chair_01", at + Vector3(-2.1, 0.0, 2.5), 110.0)
	GrimeKit.model(self, "plastic_monobloc_chair_01", at + Vector3(-0.8, 0.0, 1.8), -60.0)
	GrimeKit.model(self, "metal_stool_02", at + Vector3(2.1, 0.0, 3.0), 20.0)
	GrimeKit.model(self, "standing_chalkboard_01", at + Vector3(2.6, 0.0, 0.8), -30.0)
	GrimeKit.model(self, "propane_tank", at + Vector3(-1.6, 0.0, -3.1), 0.0)
	GrimeKit.model(self, "russian_food_cans_01", at + Vector3(-0.3, 1.09, -0.75), 20.0, 1.0, false)
	GrimeKit.model(self, "street_rat", at + Vector3(2.2, 0.0, -0.2), 140.0, 1.0, false)


## A hab room: a double bunk behind a curtain, lockers, a steel table and
## chair, a terminal, a shelf of tins, a sofa and a rug.
func _build_hab(at: Vector3) -> void:
	FurnitureKit.bunk(self, at + Vector3(-2.9, 0.0, -1.8), 0.0, Color(0.35, 0.18, 0.14), true)
	FurnitureKit.curtain(self, at + Vector3(-3.8, 2.2, -0.6), at + Vector3(-2.2, 2.2, -0.6), 2.0, Color(0.42, 0.38, 0.3))
	FurnitureKit.locker_bank(self, at + Vector3(-0.6, 0.0, -2.75), 0.0, 3, Color(0.36, 0.42, 0.38), 12)
	FurnitureKit.wall_shelf(self, at + Vector3(1.9, 1.6, -3.0), 0.0, 1.4, true, 4)
	FurnitureKit.terminal(self, at + Vector3(2.8, 0.0, -2.4), -20.0, Color(0.35, 1.0, 0.55), "HAB 1-01 // RATION CYCLE 4471\n> WATER QUOTA: 2.1L\n> NEXT SHIFT: 0600\n> PRAISE THE EMPEROR")
	FurnitureKit.steel_table(self, at + Vector3(0.8, 0.0, -0.6), 8.0, Vector2(1.2, 0.75))
	GrimeKit.model(self, "SchoolChair_01", at + Vector3(0.6, 0.0, 0.2), 170.0)
	GrimeKit.model(self, "Television_01", at + Vector3(1.1, 0.78, -0.75), 10.0, 0.7, false)
	GrimeKit.model(self, "sofa_02", at + Vector3(-1.8, 0.0, 1.4), 160.0)
	FurnitureKit.rug(self, at + Vector3(-0.6, 0.0, 0.6), Vector2(2.0, 1.3), 5.0)
	GrimeKit.model(self, "drawer_cabinet", at + Vector3(3.2, 0.0, 0.6), -90.0, 0.8)
	FurnitureKit.planter(self, at + Vector3(2.4, 0.0, 2.0), -15.0, 1.4, true, 3)
	FurnitureKit.pendant_lamp(self, at + Vector3(0.0, 4.4, -0.5), 2.0, Color(1.0, 0.8, 0.55), 1.6, 6.0)


## A checkpoint at the foot of a stair: a concrete gate arch with a welded
## barricade across it, razor wire, jersey barriers, a floodlight and the
## gang's banners on the pillars.
func _build_checkpoint(at: Vector3) -> void:
	FurnitureKit.gate_arch(self, at + Vector3(0.0, 0.0, -2.2), 3.6, 3.2)
	FurnitureKit.plate_barricade(self, at + Vector3(0.0, 0.0, -1.6), 0.0, 3.6, 2.3, 7, "TOLL 20 KIN")
	FurnitureKit.razor_wire(self, at + Vector3(-1.8, 2.75, -1.5), at + Vector3(1.8, 2.75, -1.5), 0.25)
	FurnitureKit.jersey_barrier(self, at + Vector3(-1.5, 0.0, 0.6), 12.0)
	FurnitureKit.jersey_barrier(self, at + Vector3(1.6, 0.0, 0.9), -18.0)
	FurnitureKit.razor_wire(self, at + Vector3(-2.4, 0.85, 0.4), at + Vector3(-0.5, 0.85, 0.8), 0.2)
	FurnitureKit.pillar(self, at + Vector3(-3.4, 0.0, 0.2), 4.4, 0.8, 0.0, Color(1.0, 0.3, 0.15))
	FurnitureKit.pillar(self, at + Vector3(3.4, 0.0, 0.2), 4.4, 0.8)
	FurnitureKit.banner(self, at + Vector3(-3.4, 3.6, 0.72), 0.0, Color(0.35, 0.05, 0.05), Color(0.9, 0.7, 0.2), 0.9, 2.2, "KK")
	FurnitureKit.banner(self, at + Vector3(3.4, 3.6, 0.72), 0.0, Color(0.35, 0.05, 0.05), Color(0.9, 0.7, 0.2), 0.9, 2.2, "KK")
	FurnitureKit.floodlight(self, at + Vector3(2.4, 0.0, -0.6), 200.0, Color(1.0, 0.92, 0.75), 20.0)
	GrimeKit.model(self, "portable_generator", at + Vector3(3.0, 0.0, -1.3), 30.0)
	GrimeKit.model(self, "plastic_jerrycan", at + Vector3(2.6, 0.0, -1.6), 70.0)
	GrimeKit.model(self, "worn_metal_rack", at + Vector3(-2.6, 0.0, -3.6), 0.0)
	GrimeKit.model(self, "tool_cart", at + Vector3(-2.6, 0.0, -0.8), 80.0)
	GrimeKit.model(self, "portable_searchlight", at + Vector3(-1.5, 0.84, 0.6), 160.0, 1.0, false)
	GrimeKit.model(self, "metal_tool_chest", at + Vector3(3.0, 0.0, 1.8), -20.0)
	GrimeKit.model(self, "metal_office_desk", at + Vector3(-1.0, 0.0, 3.4), 180.0)
	GrimeKit.model(self, "industrial_wall_lamp", at + Vector3(2.2, 2.6, -4.95), 0.0, 1.0, false)

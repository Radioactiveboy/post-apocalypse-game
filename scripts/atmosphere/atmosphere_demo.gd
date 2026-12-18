extends Node3D
## A test bay for the atmosphere: a dim concrete hall under a tall open
## shaft, dressed only with atmo_* markers, so every effect can be seen and
## heard on its own. Run scenes/atmosphere_demo.tscn (F6 in the editor).
##
## 1 amber, 2 toxic, 3 neon, 4 wasteland (blended), G toggles the screen
## grime, Space pauses the camera.
##
## For screenshots: godot --path . scenes/atmosphere_demo.tscn -- --shot=/tmp/a.png
## (optional --preset=toxic, --orbit=radians, --look-up, --frames=N).

const HALL := Vector3(36.0, 6.0, 36.0)
const SHAFT := 14.0
const SHAFT_HEIGHT := 80.0

var _atmosphere: Atmosphere
var _camera: Camera3D
var _orbit := 0.6
var _paused := false
var _look_up := false
var _shot_path := ""
var _shot_frames := 90


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.substr(7)
		elif arg.begins_with("--frames="):
			_shot_frames = int(arg.substr(9))
		elif arg.begins_with("--orbit="):
			_orbit = float(arg.substr(8))
		elif arg == "--look-up":
			_look_up = true
	_build_hall()
	_build_lights()
	_build_markers()
	_camera = Camera3D.new()
	_camera.far = 400.0
	add_child(_camera)
	_camera.current = true
	_atmosphere = Atmosphere.new()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--preset="):
			_atmosphere.preset_name = arg.substr(9)
	add_child(_atmosphere)
	_update_camera()


func _process(delta: float) -> void:
	if not _paused and _shot_path.is_empty():
		_orbit += delta * 0.08
	_update_camera()
	if not _shot_path.is_empty():
		_shot_frames -= 1
		if _shot_frames == 0:
			get_viewport().get_texture().get_image().save_png(_shot_path)
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1:
			_atmosphere.blend_to("amber")
		KEY_2:
			_atmosphere.blend_to("toxic")
		KEY_3:
			_atmosphere.blend_to("neon")
		KEY_4:
			_atmosphere.blend_to("wasteland")
		KEY_G:
			_atmosphere.screen.intensity = 0.0 if _atmosphere.screen.intensity > 0.0 else 1.0
		KEY_SPACE:
			_paused = not _paused


func _update_camera() -> void:
	var radius := 13.0
	_camera.position = Vector3(cos(_orbit) * radius, 1.7, sin(_orbit) * radius)
	if _look_up:
		_camera.position = Vector3(3.0, 1.7, 2.0)
		_camera.look_at(Vector3(0.0, SHAFT_HEIGHT, -6.0))
	else:
		_camera.look_at(Vector3(0.0, 2.2, 0.0))


func _build_hall() -> void:
	var concrete := Scenery.flat(Color(0.32, 0.3, 0.28))
	var dark := Scenery.flat(Color(0.26, 0.24, 0.22))
	var metal := Scenery.flat(Color(0.25, 0.24, 0.23), 0.5, 0.7)
	Scenery.box(self, Vector3(HALL.x, 1.0, HALL.z), Vector3(0.0, -0.5, 0.0), dark)
	# Walls.
	for side in [-1.0, 1.0]:
		Scenery.box(self, Vector3(HALL.x, HALL.y, 0.6), Vector3(0.0, HALL.y / 2.0, side * HALL.z / 2.0), concrete)
		Scenery.box(self, Vector3(0.6, HALL.y, HALL.z), Vector3(side * HALL.x / 2.0, HALL.y / 2.0, 0.0), concrete)
	# Ceiling slab with the shaft cut out of the middle.
	var ring := (HALL.x - SHAFT) / 2.0
	for side in [-1.0, 1.0]:
		Scenery.box(self, Vector3(HALL.x, 0.8, ring), Vector3(0.0, HALL.y + 0.4, side * (SHAFT + ring) / 2.0), concrete)
		Scenery.box(self, Vector3(ring, 0.8, SHAFT), Vector3(side * (SHAFT + ring) / 2.0, HALL.y + 0.4, 0.0), concrete)
	# Shaft walls going up, with a ledge every floor so scale reads.
	for side in [-1.0, 1.0]:
		Scenery.box(self, Vector3(SHAFT + 1.0, SHAFT_HEIGHT, 0.5), Vector3(0.0, HALL.y + SHAFT_HEIGHT / 2.0, side * (SHAFT / 2.0 + 0.25)), concrete, Vector3.ZERO, false)
		Scenery.box(self, Vector3(0.5, SHAFT_HEIGHT, SHAFT), Vector3(side * (SHAFT / 2.0 + 0.25), HALL.y + SHAFT_HEIGHT / 2.0, 0.0), concrete, Vector3.ZERO, false)
	for floor_y in range(int(HALL.y) + 4, int(HALL.y + SHAFT_HEIGHT), 4):
		for side in [-1.0, 1.0]:
			Scenery.box(self, Vector3(SHAFT, 0.3, 0.8), Vector3(0.0, floor_y, side * (SHAFT / 2.0 - 0.4)), dark, Vector3.ZERO, false)
			Scenery.box(self, Vector3(0.8, 0.3, SHAFT), Vector3(side * (SHAFT / 2.0 - 0.4), floor_y, 0.0), dark, Vector3.ZERO, false)
	# Pillars, crates and pipes to catch light and fog.
	for x in [-9.0, 9.0]:
		for z in [-9.0, 9.0]:
			Scenery.box(self, Vector3(1.0, HALL.y, 1.0), Vector3(x, HALL.y / 2.0, z), concrete)
	Scenery.box(self, Vector3(1.2, 1.0, 1.2), Vector3(-4.0, 0.5, 5.0), metal, Vector3(0.0, 20.0, 0.0))
	Scenery.box(self, Vector3(1.0, 0.8, 1.0), Vector3(-3.0, 0.4, 6.2), metal, Vector3(0.0, 50.0, 0.0))
	Scenery.cylinder(self, 0.18, HALL.x - 1.0, Vector3(0.0, HALL.y - 0.6, -HALL.z / 2.0 + 0.8), metal, Vector3(0.0, 0.0, 90.0), false)


func _build_lights() -> void:
	# Fluorescent tubes under the ceiling ring.
	for i in 6:
		var pos := Vector3(-12.0 + i * 4.8, HALL.y - 0.2, 12.5)
		_tube(pos, Color(0.85, 0.95, 1.0), "fluorescent")
	for i in 3:
		_tube(Vector3(-12.0, HALL.y - 0.2, -10.0 + i * 6.0), Color(1.0, 0.6, 0.25), "sodium", 5.0)
	# Neon shop sign.
	_tube(Vector3(10.0, 3.2, -HALL.z / 2.0 + 0.4), Color(1.0, 0.15, 0.55), "neon", 2.5)
	_tube(Vector3(10.0, 2.7, -HALL.z / 2.0 + 0.4), Color(0.1, 0.9, 1.0), "neon", 2.5)


func _tube(pos: Vector3, color: Color, kind: String, energy := 3.0) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.6, 0.08, 0.12)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 4.0
	box.material = material
	mesh.mesh = box
	mesh.position = pos
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 11.0
	light.omni_attenuation = 1.4
	light.position = pos + Vector3(0.0, -0.25, 0.0)
	light.light_volumetric_fog_energy = 1.5
	light.set_meta("kind", kind)
	light.add_to_group("atmo_faulty_light")
	add_child(light)
	light.set_meta("emissive_mesh", light.get_path_to(mesh))


func _build_markers() -> void:
	_marker("atmo_dust", Vector3(0.0, 3.0, 0.0)).set_meta("extents", Vector3(16.0, 3.0, 16.0))
	_marker("atmo_falling_debris", Vector3(0.0, HALL.y + SHAFT_HEIGHT / 2.0, 0.0)).set_meta("extents", Vector3(SHAFT / 2.0 - 1.0, SHAFT_HEIGHT / 2.0 + 3.0, SHAFT / 2.0 - 1.0))
	_marker("atmo_steam_vent", Vector3(-6.0, 0.05, -4.0))
	var side_vent := _marker("atmo_steam_vent", Vector3(-HALL.x / 2.0 + 0.4, 4.6, 3.0))
	side_vent.set_meta("direction", Vector3(1.0, 0.2, 0.0))
	side_vent.set_meta("strength", 0.7)
	_marker("atmo_drip", Vector3(3.0, HALL.y - 0.1, 7.0))
	_marker("atmo_drip", Vector3(4.2, HALL.y - 0.1, 7.6))
	_marker("atmo_beacon", Vector3(HALL.x / 2.0 - 0.4, 3.6, 8.0)).rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_marker("atmo_hum", Vector3(-12.0, 1.0, -12.0))
	_marker("atmo_crowd", Vector3(0.0, HALL.y + 40.0, 0.0))


func _marker(group: String, pos: Vector3) -> Marker3D:
	var marker := Marker3D.new()
	marker.position = pos
	marker.add_to_group(group)
	add_child(marker)
	return marker

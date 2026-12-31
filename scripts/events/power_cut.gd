class_name PowerCut
extends Node3D
## Takes the power out of the whole megablock (the blackout event): every
## lamp, sign, screen and hologram, till it's put back or this node goes. What
## has its own supply stays lit: fires, warning beacons, Arata's alarm, Morami, the
## sleep pods, and anything people carry. A red emergency lamp comes on at each
## side of the atrium's pillars.
##
## Call prepare() a moment before, as it looks through the whole level. Round a
## loading screen, suspend() before anything's built and resume() once it has
## been: materials are shared, so an interior built in the dark would take
## copies of dead ones.

## Nodes in these stay lit, whatever's under them.
const OWN_SUPPLY: Array[String] = ["Alarm", "SleepPods", "MoramiPharmacy", "BurnBarrel", "BurnBarrels", "Townsfolk", "AtriumEvents", "Muzzle"]
## Shader parameters that say how bright an unlit shader is.
const SHADER_LEVELS: Array[String] = ["strength", "energy"]
## Lit windows up the tower: a few people have candles.
const WINDOWS_LEFT := 0.05
const LAMP_COLOR := Color(1.0, 0.09, 0.05)
const LAMP_HEIGHT := 3.4
const LAMP_LINE := 18.73
const LAMP_SPOTS: Array[float] = [-8.0, 8.0]
## Over the gallery fronts while you're on Floor 2.
const GALLERY_HEIGHT := SecondFloor.FLOOR_Y + 2.95
const GALLERY_LINE := SecondFloor.FACADE_Z - 0.18
## In an interior one lamp in this many is on the emergency circuit, and red.
const BACKUP_EVERY := 4

## Out for the block, whether or not you're where you can see it.
var is_out := false
var lamps_on := false

var _lights: Array[Light3D] = []
## StandardMaterial3D -> its emission energy; ShaderMaterial -> {param: value}.
var _glows := {}
var _shaders := {}
var _labels: Array[Label3D] = []
var _holograms: Array[Node3D] = []
var _lamps: Array[Node3D] = []
var _gallery_lamps: Array[Node3D] = []
## An interior's lamps on the emergency circuit, and their usual colours.
var _backups: Array[Light3D] = []
var _backup_colors: Array[Color] = []
## You're somewhere the block's power reaches, and not behind a loading card.
var _connected := true
var _is_dark := false


func prepare(level: Node) -> void:
	_look_in(level)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		for x in LAMP_SPOTS:
			_lamps.append(_emergency_lamp(turn * Vector3(x, LAMP_HEIGHT, LAMP_LINE), turn))


## Puts everything back for now, and forgets it.
func suspend() -> void:
	_connected = false
	_show()
	_lights.clear()
	_labels.clear()
	_holograms.clear()
	_glows.clear()
	_shaders.clear()
	_backups.clear()
	_backup_colors.clear()


## Picks up again as it was, in `level` and the interior you're in now (null
## for none).
func resume(level: Node, interior: Node) -> void:
	_look_in(level)
	if interior:
		var before := _lights.size()
		_look_in(interior)
		for i in range(_lights.size() - 1, before - 1, -1):
			if (i - before) % BACKUP_EVERY == 0:
				_backups.append(_lights[i])
				_backup_colors.append(_lights[i].light_color)
				_lights.remove_at(i)
	for lamp in _gallery_lamps:
		lamp.queue_free()
	_gallery_lamps.clear()
	if interior is FloorTwo:
		_hang_gallery_lamps(0.0)
	elif interior is FloorThree:
		_hang_gallery_lamps(ThirdFloor.FLOOR_Y - SecondFloor.FLOOR_Y)
	_connected = true
	_show()


## Along the gallery of the floor you're on, `up` metres above Floor 2's.
func _hang_gallery_lamps(up: float) -> void:
	for side in 4:
		var frame := Megablock.side_frame(side)
		for x in LAMP_SPOTS:
			_gallery_lamps.append(_emergency_lamp(frame * Vector3(x, GALLERY_HEIGHT + up, GALLERY_LINE), frame.basis))


func _look_in(node: Node) -> void:
	for child in node.get_children():
		if _is_exempt(child):
			continue
		if child is HoloTree:
			_holograms.append(child)
			continue
		if child is Light3D:
			if (child as Light3D).visible:
				_lights.append(child)
		elif child is Label3D:
			if not (child as Label3D).shaded:
				_labels.append(child)
		elif child is GeometryInstance3D:
			_note_materials(child)
		_look_in(child)


func _is_exempt(node: Node) -> bool:
	if node is WarningBeacon or node is FlickerLight or node is BarrelFire or node is CharacterBody3D:
		return true
	return OWN_SUPPLY.has(String(node.name).rstrip("0123456789"))


func _note_materials(part: GeometryInstance3D) -> void:
	_note(part.material_override)
	var mesh: Mesh = null
	if part is MeshInstance3D:
		mesh = (part as MeshInstance3D).mesh
		for i in (part as MeshInstance3D).get_surface_override_material_count():
			_note((part as MeshInstance3D).get_surface_override_material(i))
	elif part is MultiMeshInstance3D and (part as MultiMeshInstance3D).multimesh:
		mesh = (part as MultiMeshInstance3D).multimesh.mesh
	if mesh:
		for i in mesh.get_surface_count():
			_note(mesh.surface_get_material(i))


func _note(material: Material) -> void:
	if material is StandardMaterial3D:
		var standard := material as StandardMaterial3D
		if standard.emission_enabled and not _glows.has(standard):
			_glows[standard] = standard.emission_energy_multiplier
	elif material is ShaderMaterial and not _shaders.has(material):
		var levels := {}
		for uniform: Dictionary in (material as ShaderMaterial).shader.get_shader_uniform_list():
			if SHADER_LEVELS.has(String(uniform["name"])):
				levels[uniform["name"]] = (material as ShaderMaterial).get_shader_parameter(uniform["name"])
		_shaders[material] = levels


func set_out(out: bool) -> void:
	is_out = out
	_show()


func set_lamps(on: bool) -> void:
	lamps_on = on
	_show()


func _show() -> void:
	var red := lamps_on and _connected
	for lamp in _lamps + _gallery_lamps:
		lamp.visible = red
	var out := is_out and _connected
	for i in _backups.size():
		if is_instance_valid(_backups[i]):
			_backups[i].visible = red or not out
			_backups[i].light_color = LAMP_COLOR if out else _backup_colors[i]
	if out == _is_dark:
		return
	_is_dark = out
	for light: Variant in _lights:
		if is_instance_valid(light):
			light.visible = not out
	for material: StandardMaterial3D in _glows:
		material.emission_energy_multiplier = 0.0 if out else _glows[material]
	for material: ShaderMaterial in _shaders:
		for param: String in _shaders[material]:
			material.set_shader_parameter(param, (WINDOWS_LEFT if param == "energy" else 0.0) if out else _shaders[material][param])
	for label: Variant in _labels:
		if is_instance_valid(label):
			label.shaded = out
	for hologram: Variant in _holograms:
		if is_instance_valid(hologram):
			hologram.visible = not out
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.set_outage(1.0 if out else 0.0)


func _exit_tree() -> void:
	set_out(false)


func _emergency_lamp(at: Vector3, facing: Basis) -> Node3D:
	var lamp := Node3D.new()
	lamp.name = "EmergencyLamp"
	lamp.transform = Transform3D(facing, at)
	lamp.visible = false
	add_child(lamp, true)
	var batch := MeshBatch.new()
	batch.box(MegablockKit.metal_panel(Color(0.3, 0.3, 0.28)), Vector3(0.5, 0.26, 0.14), Transform3D(Basis.IDENTITY, Vector3.ZERO), false)
	var glow := MegablockKit.glow(LAMP_COLOR, 3.5).duplicate() as StandardMaterial3D
	batch.box(glow, Vector3(0.4, 0.14, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.08)), false)
	batch.build(lamp, "Case", false)
	var light := OmniLight3D.new()
	light.light_color = LAMP_COLOR
	light.light_energy = 5.0
	light.omni_range = 16.0
	light.omni_attenuation = 1.0
	light.position = Vector3(0.0, -0.2, -0.6)
	lamp.add_child(light)
	return lamp

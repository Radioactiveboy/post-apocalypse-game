class_name PowerCut
extends Node3D
## Takes the power out of the whole megablock (the blackout event): every
## lamp, sign, screen and hologram, till it's put back or this node goes. What
## has its own supply stays lit: fires, warning beacons, Arata's alarm, Morami, the
## sleep pods, and anything people carry. A red emergency lamp comes on at each
## side of the atrium's pillars.
##
## Call prepare() a moment before, as it looks through the whole level.

## Nodes in these stay lit, whatever's under them.
const OWN_SUPPLY: Array[String] = ["Alarm", "SleepPods", "MoramiPharmacy", "BurnBarrel", "BurnBarrels", "Townsfolk", "AtriumEvents"]
## Shader parameters that say how bright an unlit shader is.
const SHADER_LEVELS: Array[String] = ["strength", "energy"]
## Lit windows up the tower: a few people have candles.
const WINDOWS_LEFT := 0.05
const LAMP_COLOR := Color(1.0, 0.09, 0.05)
const LAMP_HEIGHT := 3.4
const LAMP_LINE := 18.73
const LAMP_SPOTS: Array[float] = [-8.0, 8.0]

var is_out := false

var _lights: Array[Light3D] = []
## StandardMaterial3D -> its emission energy; ShaderMaterial -> {param: value}.
var _glows := {}
var _shaders := {}
var _labels: Array[Label3D] = []
var _holograms: Array[Node3D] = []
var _lamps: Array[Node3D] = []


func prepare(level: Node) -> void:
	_look_in(level)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		for x in LAMP_SPOTS:
			_lamps.append(_emergency_lamp(turn * Vector3(x, LAMP_HEIGHT, LAMP_LINE), turn))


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
	if out == is_out:
		return
	is_out = out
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


func set_lamps(on: bool) -> void:
	for lamp in _lamps:
		lamp.visible = on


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

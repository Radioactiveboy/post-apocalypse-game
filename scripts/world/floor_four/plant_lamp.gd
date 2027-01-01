class_name PlantLamp
extends Node3D
## A strip lamp on one of Floor 4's circuits (FloorFour): dead till whatever
## feeds it is put back on, then lit, and not always steadily. "light" comes
## on with the switchroom, "air" with the fans, "water" with the pumps;
## "backup" is red, and comes on when "light" does where the rest have gone.

const GROUP := "plant_lamps"

var circuit := "light"
var color := Color(0.86, 0.95, 0.88)
var energy := 1.2
var reach := 8.0
## How likely it is to be one that flickers.
var faulty := false
var is_on := false

var _light: OmniLight3D
var _tube: StandardMaterial3D
var _next := 0.0
var _dip := 0.0


static func hang(q: RoomGrid, i: int, pos: Vector3, on_circuit: String, how_bright := 1.2, how_far := 8.0, along_z := false, colour := Color(0.86, 0.95, 0.88), is_faulty := false) -> PlantLamp:
	var lamp := PlantLamp.new()
	lamp.name = "PlantLamp"
	lamp.circuit = on_circuit
	lamp.energy = how_bright
	lamp.reach = how_far
	lamp.color = colour
	lamp.faulty = is_faulty
	lamp.position = pos
	lamp.rotation.y = PI / 2.0 if along_z else 0.0
	q.room_root(i).add_child(lamp, true)
	return lamp


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group("plant_" + circuit)
	_tube = StandardMaterial3D.new()
	_tube.albedo_color = Color(0.3, 0.31, 0.3)
	_tube.emission = color
	_tube.emission_energy_multiplier = 2.6
	GrimeKit.mesh_box(self, Vector3(1.3, 0.08, 0.26), Vector3(0.0, 0.02, 0.0), FurnitureKit.black_iron())
	GrimeKit.mesh_box(self, Vector3(1.18, 0.05, 0.1), Vector3(0.0, -0.04, 0.0), _tube)
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.omni_range = reach
	_light.position.y = -0.4
	_light.visible = false
	add_child(_light)
	set_process(false)


func switch(on: bool) -> void:
	is_on = on
	_show(1.0 if on else 0.0)
	set_process(on and faulty)


func _show(level: float) -> void:
	_light.visible = level > 0.02
	_light.light_energy = energy * 1.5 * level
	_tube.emission_enabled = level > 0.02
	_tube.emission_energy_multiplier = 2.6 * level


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	if _dip > 0.0:
		_dip = 0.0
		_next = randf_range(0.4, 5.0)
		_show(1.0)
	else:
		_dip = 1.0
		_next = randf_range(0.03, 0.22)
		_show(randf_range(0.0, 0.35))


## Every lamp on a circuit, at once.
static func switch_all(tree: SceneTree, which: String, on: bool) -> void:
	for lamp: PlantLamp in tree.get_nodes_in_group("plant_" + which):
		lamp.switch(on)

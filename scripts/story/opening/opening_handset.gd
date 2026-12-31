class_name OpeningHandset
extends Node3D
## The survivor's handset, in the opening film: a scuffed brick of a thing
## with a lit screen. Its middle's at the node, its screen faces +Z.

enum Screen { IDLE, RINGING, TALKING }

const SIZE := Vector3(0.082, 0.168, 0.02)
const PANE := Vector2(0.068, 0.108)
const PANE_Y := 0.016
const LIT := Color(0.32, 0.95, 0.86)
const BARS := 15
const OWN_LAYER := 1 << 17

var screen := Screen.IDLE:
	set(value):
		screen = value
		_write()
## How loud whoever's on the line is, 0 to 1.
var loud := 0.0

var _time := 0.0
var _pane: StandardMaterial3D
var _state: Label3D
var _who: Label3D
var _where: Label3D
var _foot: Label3D
var _wave: Array[MeshInstance3D] = []
var _glow: OmniLight3D


func _ready() -> void:
	var case := MegablockKit.flat(Color(0.13, 0.125, 0.115), 0.55)
	var worn := MegablockKit.flat(Color(0.36, 0.29, 0.2), 0.6, 0.3)
	var batch := MeshBatch.new()
	batch.bevel_box(case, SIZE, Transform3D.IDENTITY, 0.006, false)
	for y: float in [-SIZE.y / 2.0 + 0.004, SIZE.y / 2.0 - 0.004]:
		batch.bevel_box(worn, Vector3(SIZE.x + 0.004, 0.012, SIZE.z + 0.004), _put(0.0, y, 0.0), 0.003, false)
	batch.cylinder(case, 0.0055, 0.05, _put(-0.03, SIZE.y / 2.0 + 0.022, -0.003), true, false, 10)
	# What it says it is, tape over a crack, and its keys.
	batch.box(worn, Vector3(0.03, 0.004, 0.001), _put(0.0, 0.077, SIZE.z / 2.0 + 0.0004), false)
	for k in 6:
		batch.bevel_box(MegablockKit.flat(Color(0.24, 0.23, 0.21), 0.7), Vector3(0.017, 0.009, 0.003), _put((k % 3 - 1) * 0.022, -0.052 - (k / 3) * 0.014, SIZE.z / 2.0 + 0.001), 0.001, false)
	# Its own light doesn't fall on it.
	batch.build(self, "Case", false).layers = OWN_LAYER
	_pane = StandardMaterial3D.new()
	_pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pane.albedo_color = Color(0.012, 0.055, 0.055)
	_quad(PANE, Vector3(0.0, PANE_Y, SIZE.z / 2.0 + 0.0012), _pane)
	_state = _line(0.041, 0.0048, 700, LIT)
	_who = _line(0.024, 0.0082, 900, Color(0.85, 1.0, 0.96))
	_where = _line(0.0115, 0.0033, 600, LIT * 0.85)
	_foot = _line(-0.047, 0.0036, 600, LIT * 0.7)
	var bar := StandardMaterial3D.new()
	bar.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bar.albedo_color = LIT * 1.5
	for k in BARS:
		_wave.append(_quad(Vector2(0.0024, 1.0), Vector3((k - BARS / 2) * 0.0039, PANE_Y - 0.030, SIZE.z / 2.0 + 0.0016), bar))
	_glow = RideStage.lamp(self, Vector3(0.0, 0.03, 0.10), Color(0.45, 1.0, 0.92), 0.0, 0.8)
	# Even, or it burns out whatever's holding it.
	_glow.omni_attenuation = 0.0
	_glow.light_specular = 0.0
	_glow.light_cull_mask = 0xFFFFF & ~OWN_LAYER
	_write()


func _write() -> void:
	if _state == null:
		return
	_state.text = ["LAST CALL", "INCOMING CALL", "CONNECTED"][screen]
	_who.text = "MUM & DAD"
	_where.text = "HAPPY HEIGHTS   FLOOR 15"
	_foot.text = "YOU'VE BEEN AWAY 4 DAYS" if screen == Screen.IDLE else "11 MISSED CALLS"


func _process(delta: float) -> void:
	_time += delta
	var pulse := 1.0
	if screen == Screen.RINGING:
		pulse = 0.55 + 0.45 * sin(_time * 9.0)
	_state.modulate.a = pulse
	_pane.albedo_color = Color(0.012, 0.055, 0.055) * (0.7 + 0.9 * pulse if screen == Screen.RINGING else 1.0)
	_glow.light_energy = [0.12, 0.2 + 0.2 * pulse, 0.42 + 0.2 * loud][screen]
	for k in BARS:
		var tall := 0.0012
		if screen == Screen.TALKING:
			var middle := 1.0 - absf(k - BARS / 2) / (BARS / 2 + 1.0)
			tall += loud * 0.021 * middle * absf(sin(_time * (11.0 + k * 1.7) + k * 2.3))
		_wave[k].scale.y = tall
		_wave[k].visible = screen != Screen.IDLE


func _quad(size: Vector2, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = material
	var quad := MeshInstance3D.new()
	quad.mesh = mesh
	quad.position = pos
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)
	return quad


## A line of writing `tall` metres high, `up` from the middle of the screen.
func _line(up: float, tall: float, weight: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.font = MenuStyle.font(weight)
	label.font_size = 64
	label.pixel_size = tall / 64.0
	label.outline_size = 0
	label.modulate = color
	label.position = Vector3(0.0, PANE_Y + up, SIZE.z / 2.0 + 0.0018)
	add_child(label)
	return label


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

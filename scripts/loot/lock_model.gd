class_name LockModel
extends SubViewportContainer
## The lock LockpickGame is played on, in 3D: a pin tumbler lock sawn in half
## lengthways, lit by a work lamp. A steel housing over a brass plug that
## really turns; pins riding in bored chambers under coil springs; the pick
## and the tension wrench in the keyway.
##
## It only shows things. Each frame LockpickGame hands show_state() the pins
## and the pick, and asks pin_under() and point_on_screen() for the way back.
##
## Measures: the shear line is y = 0, the cut face is z = 0, and a pin's full
## travel is UNIT.

const UNIT := 0.8
const SPACING := 0.5
const PIN_RADIUS := 0.135
const BORE_RADIUS := 0.165
const CHAMBER_TOP := UNIT * 1.62
const DRIVER_AND_KEY := 1.3
const PLUG_RADIUS := UNIT * 0.86
## Bottom of the key pins at rest, and of the keyway under them.
const KEYWAY_BOTTOM := -UNIT * 1.46
const BODY_TOP := CHAMBER_TOP + 0.22
const BODY_BOTTOM := -PLUG_RADIUS * 2.0 - 0.2
const DEPTH := 0.95
const PICK_LENGTH := 3.3
## Where the camera stands with the mouse in the middle of the screen.
const VIEW := Vector3(0.05, 0.6, 9.5)

const SHEAR := Color(0.35, 0.95, 1.0)
const SET_GLOW := Color(1.0, 0.72, 0.25)
const DANGER := Color(1.0, 0.2, 0.1)

var _viewport: SubViewport
var _camera: Camera3D
var _lamp: SpotLight3D
var _lock: Node3D
## Turns about its own middle: the brass, the key pins and the tools.
var _plug: Node3D
var _pick: Node3D
var _pick_steel: StandardMaterial3D
var _seam: StandardMaterial3D
var _keys: Array[Node3D] = []
var _drivers: Array[Node3D] = []
var _springs: Array[Node3D] = []
var _marks: Array[StandardMaterial3D] = []
var _count := 0
var _look := Vector2.ZERO

static var _brushed: NoiseTexture2D
static var _pitted: NoiseTexture2D


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	_viewport.positional_shadow_atlas_size = 2048
	add_child(_viewport)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	_viewport.add_child(_camera)
	_light()


func _propagate_input_event(_event: InputEvent) -> bool:
	return false


## A lamp close by, a cold rim from behind, and soft boxes for the metal to
## reflect.
func _light() -> void:
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(1.0, 0.8, 0.56)
	_lamp.light_energy = 9.0
	_lamp.spot_range = 14.0
	_lamp.spot_angle = 42.0
	_lamp.spot_attenuation = 0.7
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.05
	_lamp.shadow_normal_bias = 1.5
	_lamp.shadow_blur = 1.5
	_viewport.add_child(_lamp)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-28.0, -118.0, 0.0)
	rim.light_color = Color(0.45, 0.75, 1.0)
	rim.light_energy = 0.7
	_viewport.add_child(rim)

	var room := Image.create_empty(128, 64, false, Image.FORMAT_RGBF)
	for y in 64:
		for x in 128:
			var up := 1.0 - y / 63.0
			var color := Color(0.16, 0.14, 0.13).lerp(Color(0.5, 0.42, 0.35), up)
			if y > 8 and y < 22 and (x % 64) > 14 and (x % 64) < 40:
				color = Color(3.2, 2.7, 2.1)
			elif y > 26 and y < 34 and (x % 64) > 46 and (x % 64) < 58:
				color = Color(0.5, 1.0, 1.3)
			room.set_pixel(x, y, color)
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = ImageTexture.create_from_image(room)
	var sky := Sky.new()
	sky.sky_material = panorama
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		# Forward+ makes far more of the sky, which washes the metal out.
		env.ambient_light_energy = 0.5
		env.background_energy_multiplier = 0.6
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.12
		env.adjustment_saturation = 1.2
		_lamp.light_energy = 13.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)


# --- Building ------------------------------------------------------------------

## Builds a lock for these pins ({"key": length, "spool": bool}).
func build(pins: Array[Dictionary]) -> void:
	if _lock:
		_lock.queue_free()
	_count = pins.size()
	_keys.clear()
	_drivers.clear()
	_springs.clear()
	_marks.clear()
	_lock = Node3D.new()
	_viewport.add_child(_lock)
	_plug = Node3D.new()
	_plug.position.y = -PLUG_RADIUS
	_lock.add_child(_plug)

	var steel := _metal(Color(0.2, 0.21, 0.235), 0.42, _pitted_texture(), Vector3.ONE * 0.9)
	var cut_steel := _metal(Color(0.5, 0.51, 0.55), 0.34, _brushed_texture(), Vector3(0.12, 5.0, 5.0))
	var brass := _metal(Color(0.88, 0.7, 0.42), 0.26, _brushed_texture(), Vector3(0.12, 5.0, 5.0))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.025, 0.02)
	dark.roughness = 0.9
	_build_housing(steel, cut_steel, dark)
	_build_plug(brass, dark)
	for i in _count:
		_build_pin(i, pins[i], brass)
	_build_tools()
	_aim(1.0)


func _left() -> float:
	return -_right()


func _right() -> float:
	return (_count - 1) * SPACING / 2.0 + 0.62


func pin_x(index: float) -> float:
	return (index - (_count - 1) / 2.0) * SPACING + 0.08


func _build_housing(steel: Material, cut: Material, dark: Material) -> void:
	var left := _left()
	var right := _right()
	var wide := right - left
	_mesh(_lock, _fluted(left, right, 0.0, CHAMBER_TOP), cut)
	# The block it's cut from: over the chambers, under the plug and behind.
	_box(_lock, Vector3(wide, BODY_TOP - CHAMBER_TOP, DEPTH), Vector3((left + right) / 2.0, (BODY_TOP + CHAMBER_TOP) / 2.0, -DEPTH / 2.0), cut)
	var floor_top := -PLUG_RADIUS * 2.0
	_box(_lock, Vector3(wide, floor_top - BODY_BOTTOM, DEPTH), Vector3((left + right) / 2.0, (floor_top + BODY_BOTTOM) / 2.0, -DEPTH / 2.0), cut)
	_box(_lock, Vector3(wide, BODY_TOP - BODY_BOTTOM, 0.1), Vector3((left + right) / 2.0, (BODY_TOP + BODY_BOTTOM) / 2.0, -DEPTH), dark)
	# A heavier case round the outside, standing proud of the cut.
	var lip := 0.16
	for y: float in [BODY_TOP + lip / 2.0, BODY_BOTTOM - lip / 2.0]:
		_box(_lock, Vector3(wide + lip * 2.0, lip, DEPTH + 0.2), Vector3((left + right) / 2.0, y, -DEPTH / 2.0 + 0.04), steel)
	_box(_lock, Vector3(lip, BODY_TOP - BODY_BOTTOM, DEPTH + 0.2), Vector3(right + lip / 2.0, (BODY_TOP + BODY_BOTTOM) / 2.0, -DEPTH / 2.0 + 0.04), steel)
	_box(_lock, Vector3(lip, BODY_TOP, DEPTH + 0.2), Vector3(left - lip / 2.0, BODY_TOP / 2.0, -DEPTH / 2.0 + 0.04), steel)
	# Screws along the case.
	for at: Vector2 in [Vector2(left + 0.12, BODY_TOP - 0.11), Vector2(right - 0.12, BODY_TOP - 0.11), Vector2(left + 0.12, BODY_BOTTOM + 0.1), Vector2(right - 0.12, BODY_BOTTOM + 0.1)]:
		var screw := _cylinder(_lock, 0.06, 0.05, Vector3(at.x, at.y, 0.01), steel)
		screw.rotation.x = PI / 2.0
		var slot := _box(screw, Vector3(0.1, 0.012, 0.016), Vector3(0.0, 0.026, 0.0), dark)
		slot.rotation.y = at.x * 7.0
	# The shear line: a thread of light where plug meets housing.
	_seam = _glow(SHEAR, 0.6)
	_box(_lock, Vector3(wide, 0.014, 0.012), Vector3((left + right) / 2.0, 0.0, 0.012), _seam)


## Everything in here is measured from the plug's axis, PLUG_RADIUS below the
## shear line.
func _build_plug(brass: Material, dark: Material) -> void:
	var left := _left() - 0.1
	var right := _right() - 0.04
	var up := Vector3(0.0, PLUG_RADIUS, 0.0)
	var face := _mesh(_plug, _fluted(left, right, -UNIT * 1.04, -0.012), brass)
	face.position = up
	var middle := (left + right) / 2.0
	# Under the keyway.
	var lip_bottom := -PLUG_RADIUS * 2.0 + 0.015
	_box(_plug, Vector3(right - left, KEYWAY_BOTTOM - lip_bottom, 0.12), Vector3(middle, (KEYWAY_BOTTOM + lip_bottom) / 2.0, -0.06) + up, brass)
	# The keyway itself: a slot the pick runs in.
	_box(_plug, Vector3(right - left, UNIT * 0.44, 0.04), Vector3(middle, -UNIT * 1.25, -0.24) + up, dark)
	_box(_plug, Vector3(right - left, 0.02, 0.24), Vector3(middle, KEYWAY_BOTTOM, -0.12) + up, brass)
	# Its round back, which comes into view as it turns.
	_mesh(_plug, _half_round(left, right, PLUG_RADIUS - 0.012), brass)
	# The flange at the front, uncut, where a key would go in.
	var flange := _mesh(_plug, _half_round(left - 0.16, left, PLUG_RADIUS + 0.1), brass)
	flange.position.z = 0.0
	for y: float in [0.5, -0.76]:
		_box(_plug, Vector3(0.16, 0.86 if y > 0.0 else 0.2, 0.03), Vector3(left - 0.08, 0.36 if y > 0.0 else y + 0.08, -0.012), brass)


func _build_pin(i: int, pin: Dictionary, brass: Material) -> void:
	var x := pin_x(i)
	var key_length := float(pin["key"]) * UNIT
	var key := Node3D.new()
	_plug.add_child(key)
	key.position.x = x
	var bright := _metal(Color(0.98, 0.78, 0.44), 0.18)
	var tip := 0.1
	_cylinder(key, PIN_RADIUS, key_length - tip, Vector3(0.0, tip + (key_length - tip) / 2.0, 0.0), bright)
	_cylinder(key, PIN_RADIUS, tip, Vector3(0.0, tip / 2.0, 0.0), bright, 0.035)
	_ring(key, Vector3(0.0, key_length - 0.02, 0.0), brass)
	_keys.append(key)

	var steel := _metal(Color(0.78, 0.8, 0.84), 0.18)
	var driver := Node3D.new()
	_lock.add_child(driver)
	driver.position.x = x
	var length := (DRIVER_AND_KEY - float(pin["key"])) * UNIT
	if pin["spool"]:
		# Waisted like a cotton reel, so it hangs up part way.
		var cap := 0.09
		_cylinder(driver, PIN_RADIUS, cap, Vector3(0.0, cap / 2.0, 0.0), steel)
		_cylinder(driver, PIN_RADIUS * 0.55, length - cap * 2.0, Vector3(0.0, length / 2.0, 0.0), steel)
		_cylinder(driver, PIN_RADIUS, cap, Vector3(0.0, length - cap / 2.0, 0.0), steel)
	else:
		_cylinder(driver, PIN_RADIUS, length, Vector3(0.0, length / 2.0, 0.0), steel)
		_ring(driver, Vector3(0.0, length - 0.03, 0.0), steel)
	_drivers.append(driver)

	var spring := _mesh(_lock, _coil(PIN_RADIUS * 0.82, 0.016, 8), _metal(Color(0.7, 0.72, 0.75), 0.25))
	spring.position = Vector3(x, CHAMBER_TOP, 0.0)
	_springs.append(spring)

	# Lit where this pin has to break.
	var mark := _glow(SHEAR, 1.0)
	for side: float in [-1.0, 1.0]:
		_box(_lock, Vector3(0.075, 0.03, 0.03), Vector3(x + side * (BORE_RADIUS + 0.035), 0.0, 0.015), mark)
	_marks.append(mark)


func _build_tools() -> void:
	var left := _left()
	# The wrench: flat steel in the bottom of the keyway, bent down outside.
	var flat := _metal(Color(0.62, 0.64, 0.7), 0.28)
	var wrench_y := KEYWAY_BOTTOM + PLUG_RADIUS + 0.045
	_box(_plug, Vector3(0.95, 0.055, 0.09), Vector3(left - 0.18, wrench_y, 0.02), flat)
	_box(_plug, Vector3(0.07, 1.05, 0.09), Vector3(left - 0.64, wrench_y - 0.5, 0.02), flat)

	# The pick hangs off its tip, so that's where the node is.
	_pick = Node3D.new()
	_lock.add_child(_pick)
	_pick_steel = _metal(Color(0.8, 0.83, 0.88), 0.16)
	_pick_steel.emission_enabled = true
	_pick_steel.emission = DANGER
	_pick_steel.emission_energy_multiplier = 0.0
	var path := PackedVector3Array([
		Vector3(0.0, -0.02, 0.0), Vector3(-0.015, -0.07, 0.0), Vector3(-0.06, -0.12, 0.0), Vector3(-0.14, -0.15, 0.0),
		Vector3(-0.3, -0.16, 0.0), Vector3(-PICK_LENGTH + 0.9, -0.16, 0.0)])
	_mesh(_pick, _tube(path, 0.026, 8), _pick_steel)
	var grip := Node3D.new()
	grip.position = Vector3(-PICK_LENGTH + 0.35, -0.16, 0.0)
	grip.rotation.z = PI / 2.0
	_pick.add_child(grip)
	var rag := StandardMaterial3D.new()
	rag.albedo_color = Color(0.42, 0.09, 0.05)
	rag.roughness = 0.95
	_cylinder(grip, 0.085, 1.25, Vector3.ZERO, rag)
	for k in 9:
		var wrap := _cylinder(grip, 0.098, 0.085, Vector3(0.0, -0.56 + k * 0.14, 0.0), rag)
		wrap.rotation.z = 0.24
	_cylinder(grip, 0.07, 0.08, Vector3(0.0, -0.66, 0.0), flat)


# --- Showing the game ------------------------------------------------------------

## `state`: pins, target, pick_x, binding (pin index or -1), lifting, strain
## (0 to 1), pick_in (0 to 1), turn (radians the plug has turned), won (0 to
## 1), time.
func show_state(state: Dictionary, delta: float) -> void:
	if _count == 0:
		return
	var time: float = state["time"]
	var won: float = state["won"]
	var pins: Array[Dictionary] = state["pins"]
	_plug.rotation.x = -float(state["turn"])
	for i in _count:
		_show_pin(i, pins[i], state)
	_seam.emission = SHEAR.lerp(SET_GLOW, won)
	_seam.emission_energy_multiplier = 0.5 + won * 2.5

	var target: int = state["target"]
	var pin := pins[target]
	var strain: float = state["strain"]
	var rest := -UNIT
	var lift := 0.0 if pin["set"] else float(pin["lift"]) * UNIT
	var slide := (1.0 - ease(float(state["pick_in"]), 0.35)) * 3.2 + won * 1.2
	var shiver := sin(time * 95.0) * strain * 0.012 if state["lifting"] else 0.0
	_pick.position = Vector3(pin_x(state["pick_x"]) - slide, rest + lift + shiver, 0.03)
	# The handle stays low in the hand, so lifting the tip tips the pick.
	_pick.rotation.z = lift * 0.26 - 0.03 + (strain * 0.05 if state["lifting"] else 0.0)
	_pick_steel.emission_energy_multiplier = pow(strain, 1.6) * 3.0
	_aim(1.0 - exp(-delta * 5.0))


func _show_pin(i: int, pin: Dictionary, state: Dictionary) -> void:
	var time: float = state["time"]
	var key_length := float(pin["key"]) * UNIT
	var length := DRIVER_AND_KEY * UNIT - key_length
	var binding: bool = i == state["binding"] and i == state["target"] and not pin["set"]
	var tremor := sin(time * (75.0 if state["lifting"] else 11.0)) * (0.006 if state["lifting"] else 0.0025) if binding else 0.0
	var drop := float(pin["drop"])
	var bounce := absf(sin(drop * PI * 3.0)) * drop * 0.045
	var bottom := -UNIT + float(pin["lift"]) * UNIT + tremor + bounce
	var driver_bottom := bottom + key_length
	if pin["set"]:
		# The driver's caught on the ledge; the key pin has dropped away.
		bottom = -UNIT + bounce
		driver_bottom = 0.0
	_keys[i].position.y = bottom + PLUG_RADIUS
	_drivers[i].position.y = driver_bottom
	_springs[i].scale.y = maxf(CHAMBER_TOP - driver_bottom - length, 0.02)

	var flash := float(pin["flash"])
	var gap := absf(driver_bottom) / UNIT
	var near := clampf(1.0 - gap / 0.3, 0.0, 1.0)
	var mark := _marks[i]
	var strength := 0.35
	var color := SHEAR
	if pin["set"]:
		color = SET_GLOW
		strength = 1.6 + flash * 5.0
	elif i == state["target"]:
		strength = 0.9 + near * near * 2.6
	mark.albedo_color = color
	mark.emission = color
	mark.emission_energy_multiplier = strength


## The camera and the lamp lean after the mouse, which is what sells the metal.
func _aim(weight: float) -> void:
	var mouse := get_local_mouse_position() / size.max(Vector2.ONE) if is_inside_tree() else Vector2(0.5, 0.5)
	var want := (mouse.clamp(Vector2.ZERO, Vector2.ONE) - Vector2(0.5, 0.5)) * 2.0
	_look = _look.lerp(want, weight)
	var at := VIEW + Vector3(_look.x * 0.75 - 1.1, -_look.y * 0.35, 0.0)
	_camera.look_at_from_position(at, Vector3(-0.28, 0.0, 0.0))
	_lamp.look_at_from_position(Vector3(-1.6 + _look.x * 2.2, 3.6 - _look.y * 0.9, 4.6), Vector3(0.0, -0.1, 0.0))


# --- Between the screen and the lock ------------------------------------------------

func point_on_screen(at: Vector3) -> Vector2:
	return _camera.unproject_position(at)


## Where a pin meets the shear line on the screen.
func shear_on_screen(index: int) -> Vector2:
	return point_on_screen(Vector3(pin_x(index), 0.0, PIN_RADIUS))


## Pixels on the screen that a pin's full travel covers.
func travel_pixels() -> float:
	return maxf(point_on_screen(Vector3.ZERO).distance_to(point_on_screen(Vector3(0.0, UNIT, 0.0))), 1.0)


## The pin nearest the mouse, or -1 when it's nowhere near the lock.
func pin_under(mouse: Vector2) -> int:
	if _count == 0:
		return -1
	var first := shear_on_screen(0).x
	var last := shear_on_screen(_count - 1).x
	var step := (last - first) / maxf(_count - 1, 1.0)
	if mouse.x < first - step * 1.5 or mouse.x > last + step * 1.5:
		return -1
	return clampi(roundi((mouse.x - first) / step), 0, _count - 1)


# --- Materials and meshes -----------------------------------------------------------

static func _metal(color: Color, rough: float, texture: Texture2D = null, scale := Vector3.ONE) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.95
	material.roughness = rough
	if texture:
		material.albedo_texture = texture
		material.roughness = rough * 1.35
		material.roughness_texture = texture
		material.uv1_triplanar = true
		material.uv1_scale = scale
	return material


static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


## Fine streaks, for machined faces.
static func _brushed_texture() -> Texture2D:
	if _brushed == null:
		_brushed = _noise(0.05, 2, 0.86)
	return _brushed


## Blotches and wear, for the case.
static func _pitted_texture() -> Texture2D:
	if _pitted == null:
		_pitted = _noise(0.05, 5, 0.72)
	return _pitted


static func _noise(frequency: float, octaves: int, darkest: float) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	var ramp := Gradient.new()
	ramp.set_color(0, Color(darkest, darkest, darkest))
	ramp.set_color(1, Color.WHITE)
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = noise
	texture.color_ramp = ramp
	return texture


static func _mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	parent.add_child(instance)
	return instance


static func _box(parent: Node3D, box_size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var instance := _mesh(parent, mesh, material)
	instance.position = at
	return instance


static func _cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, bottom := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius if bottom < 0.0 else bottom
	mesh.height = height
	mesh.radial_segments = 28
	mesh.rings = 1
	var instance := _mesh(parent, mesh, material)
	instance.position = at
	return instance


## A turned collar near the end of a pin.
static func _ring(parent: Node3D, at: Vector3, material: Material) -> void:
	_cylinder(parent, PIN_RADIUS + 0.008, 0.022, at, material)


## The cut face between two heights, with a half-round groove for each pin.
func _fluted(left: float, right: float, bottom: float, top: float) -> ArrayMesh:
	var line := PackedVector2Array([Vector2(left, 0.0)])
	for i in _count:
		for k in 13:
			var a := PI * k / 12.0
			line.append(Vector2(pin_x(i) - cos(a) * BORE_RADIUS, -sin(a) * BORE_RADIUS))
	line.append(Vector2(right, 0.0))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in line.size() - 1:
		var a := line[k]
		var b := line[k + 1]
		var along := (b - a).normalized()
		var normal := Vector3(-along.y, 0.0, along.x)
		_quad(tool, Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(b.x, bottom, b.y), Vector3(a.x, bottom, a.y), normal, normal)
	return tool.commit()


## The back half of a cylinder lying along x, with its ends closed.
static func _half_round(left: float, right: float, radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 28
	for k in steps:
		var a := PI * k / steps
		var b := PI * (k + 1) / steps
		var from := Vector3(0.0, cos(a), -sin(a))
		var to := Vector3(0.0, cos(b), -sin(b))
		var l := Vector3(left, 0.0, 0.0)
		var r := Vector3(right, 0.0, 0.0)
		_quad(tool, r + from * radius, l + from * radius, l + to * radius, r + to * radius, from, to)
		for end: Array in [[l, Vector3.LEFT, from, to], [r, Vector3.RIGHT, to, from]]:
			tool.set_normal(end[1])
			tool.add_vertex(end[0])
			tool.add_vertex(end[0] + end[2] * radius)
			tool.add_vertex(end[0] + end[3] * radius)
	return tool.commit()


## Two triangles facing the way of their normals, clockwise from the front.
static func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, near: Vector3, far: Vector3) -> void:
	for corner: Array in [[a, near], [b, near], [c, far], [a, near], [c, far], [d, far]]:
		tool.set_normal(corner[1])
		tool.add_vertex(corner[0])


## A spring one unit long, hanging from the origin; scale y to squash it.
static func _coil(radius: float, wire: float, turns: int) -> ArrayMesh:
	var path := PackedVector3Array()
	var steps := turns * 14
	for k in steps + 1:
		var a := TAU * turns * k / steps
		path.append(Vector3(cos(a) * radius, -float(k) / steps, sin(a) * radius))
	return _tube(path, wire, 5)


static func _tube(path: PackedVector3Array, radius: float, sides: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for k in path.size():
		var along := (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
		var across := along.cross(Vector3.BACK if absf(along.z) < 0.9 else Vector3.UP).normalized()
		var third := along.cross(across)
		var ring := PackedVector3Array()
		for s in sides:
			var a := TAU * s / sides
			ring.append(across * cos(a) + third * sin(a))
		rings.append(ring)
	for k in path.size() - 1:
		for s in sides:
			var n := (s + 1) % sides
			var points := [[k, s], [k, n], [k + 1, n], [k, s], [k + 1, n], [k + 1, s]]
			for point: Array in points:
				var out := rings[point[0]][point[1]]
				tool.set_normal(out)
				tool.add_vertex(path[point[0]] + out * radius)
	return tool.commit()

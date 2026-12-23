class_name BlastGame
extends StationGame
## Number Two furnace, and the job of melting what's in it: hold the blast
## valve open to drive the heat up, let go and it falls, and keep it in the
## green while the charge melts and the green creeps up. Too cold and nothing
## melts; too hot and it eats the lining. How steady you kept it is how
## freely the metal runs later (PourGame).
##
## The node is the furnace's middle, with local +Z the side it's worked from.
## Its runner goes out along +X to the ladle.

const RADIUS := 2.6
const TALL := 13.0
const MOUTH := Vector3(0.0, 1.75, RADIUS)
const VALVE := Vector3(-1.55, 1.25, 3.05)
const RUNNER_FROM := Vector3(2.3, 2.15, 0.9)
const RUNNER_TO := Vector3(9.15, 1.72, 1.4)
## Seconds in the green it takes to melt.
const MELT_TIME := 9.0
const LONGEST := 45.0
const RISE := 0.46
const FALL := -0.34
const BAND := 0.115
const TOO_HOT := 0.97

## Later shifts are run a little harder: 0 to 1.
var pace := 0.0
## 0 to 1, as the gauge has it.
var temperature := 0.0
var melted := 0.0

var _rate := 0.0
var _missed := 0.0
var _started := false
var _mouth: ShaderMaterial
var _fire: CPUParticles3D
var _glow: OmniLight3D
var _wheel: Node3D
var _runner: ShaderMaterial
var _runner_glow: OmniLight3D
var _roar: AudioStreamPlayer3D
var _idle_heat := 0.35


func _init() -> void:
	name = "Blast"
	title = "NUMBER TWO FURNACE  //  BLAST"
	how = "Hold LEFT MOUSE or SPACE to open the blast. Keep the needle in the green until the charge has melted."
	stand = Vector3(-1.55, 0.0, 4.0)
	view_from = Vector3(1.7, 2.3, 7.0)
	view_at = Vector3(-0.3, 1.75, 1.5)


func _ready() -> void:
	_build_furnace()
	_build_mouth()
	_build_runner()
	_roar = FoundryKit.loop(self, "furnace_loop", MOUTH, -10.0)


## Where the green is now.
func band() -> Vector2:
	var middle := lerpf(0.36, 0.76, melted) + sin(time * 1.1) * 0.05
	var half := BAND - pace * 0.03
	return Vector2(middle - half, middle + half)


func _begin() -> void:
	temperature = _idle_heat * 0.5
	melted = 0.0
	_rate = 0.0
	_missed = 0.0
	_started = false


func _abandon() -> void:
	temperature = 0.0


func _play(delta: float) -> void:
	_rate = lerpf(_rate, RISE if holding else FALL, 1.0 - exp(-delta * 3.2))
	temperature = clampf(temperature + _rate * delta, 0.0, 1.0)
	if temperature <= 0.0 or temperature >= 1.0:
		_rate = 0.0
	_wheel.rotation.z = lerpf(_wheel.rotation.z, -2.4 if holding else 0.0, 1.0 - exp(-delta * 5.0))
	var green := band()
	if temperature >= green.x and temperature <= green.y:
		_started = true
		melted = minf(melted + delta / MELT_TIME, 1.0)
	elif _started:
		_missed += delta * (2.0 if temperature > TOO_HOT else 1.0)
	if melted >= 1.0 or time >= LONGEST:
		var grade := clampf(1.1 - _missed / MELT_TIME, 0.15, 1.0) * clampf(melted + 0.1, 0.0, 1.0)
		_finish(grade, "RUNNING LIKE WATER" if grade > 0.85 else ("HOT ENOUGH" if grade >= 0.5 else "SLUGGISH. IT'LL POUR THICK"))


func _process(delta: float) -> void:
	super(delta)
	if state == State.IDLE:
		temperature = lerpf(temperature, _idle_heat, 1.0 - exp(-delta * 0.8))
	_mouth.set_shader_parameter("heat", 0.35 + temperature * 0.65)
	_glow.light_energy = (1.6 + temperature * 5.0) * (0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.013))
	_fire.speed_scale = 0.6 + temperature * 1.6
	_fire.color.a = 0.15 + temperature * 0.55
	_roar.volume_db = lerpf(-14.0, 3.0, temperature)
	_roar.pitch_scale = 0.8 + temperature * 0.45


## Knocks the plug out: metal down the runner for `seconds`. Await it.
func tap(seconds := 3.4) -> void:
	FoundryKit.play(self, "tap", RUNNER_FROM, 4.0)
	var tween := create_tween()
	tween.tween_method(_show_runner, 0.0, 1.0, 0.7)
	tween.tween_interval(seconds - 1.4)
	tween.tween_method(_show_runner, 1.0, 0.0, 0.7)
	await tween.finished


func _show_runner(heat: float) -> void:
	_runner.set_shader_parameter("heat", heat)
	_runner_glow.light_energy = heat * 3.0


func _draw_gauge(_canvas: Control, area: Rect2, unit: float) -> void:
	var green := band()
	var bar := Rect2(area.position + Vector2(96.0, 8.0) * unit, Vector2(area.size.x - 96.0 * unit, 24.0 * unit))
	_caption(area.position + Vector2(0.0, 26.0) * unit, "HEAT", unit)
	_draw_bar(bar, temperature, green, Color(1.0, 0.2, 0.05).lerp(Color(1.0, 0.75, 0.3), temperature), unit)
	bar.position.y += 38.0 * unit
	bar.size.y = 12.0 * unit
	_caption(area.position + Vector2(0.0, 57.0) * unit, "MELTED", unit)
	_draw_bar(bar, melted, Vector2.ZERO, DagboreEmblem.EMBER, unit)
	var in_green := temperature >= green.x and temperature <= green.y
	if _started and not in_green and int(time * 4.0) % 2 == 0:
		_caption(area.position + Vector2(0.0, 42.0) * unit, "TOO HOT" if temperature > green.y else "TOO COLD", unit, BAD, 11)


# --- The furnace --------------------------------------------------------------------

func _build_furnace() -> void:
	var plate := MegablockKit.metal_panel(Color(0.36, 0.25, 0.18))
	var dark := MegablockKit.metal_panel(Color(0.19, 0.17, 0.16))
	var rust := MegablockKit.rusted_metal()
	var body := MeshBatch.new()
	# In two lengths, so the lamps low down don't have to light the top.
	FoundryKit.lathe(body, plate, PackedVector2Array([Vector2(RADIUS + 0.35, 0.0), Vector2(RADIUS + 0.35, 0.5), Vector2(RADIUS, 0.62), Vector2(RADIUS, 4.6)]), Transform3D.IDENTITY, 36)
	for y: float in [0.9, 2.9, 4.4]:
		FoundryKit.hoop(body, rust, RADIUS + 0.02, 0.07, Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), 36)
	# The blast main round it, and a leg down to each nozzle.
	FoundryKit.hoop(body, dark, RADIUS + 0.62, 0.24, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.6, 0.0)), 36)
	for k in 10:
		var a := TAU * (k + 0.5) / 10.0
		var out := Vector3(cos(a), 0.0, sin(a))
		if absf(a - PI / 2.0) < 0.5:
			continue
		body.rod(dark, 0.11, out * (RADIUS + 0.62) + Vector3.UP * 3.5, out * (RADIUS + 0.5) + Vector3.UP * 2.3)
		body.rod(dark, 0.11, out * (RADIUS + 0.52) + Vector3.UP * 2.35, out * (RADIUS - 0.1) + Vector3.UP * 1.9)
	body.build(self, "Hearth")
	var stack := MeshBatch.new()
	FoundryKit.lathe(stack, plate, PackedVector2Array([Vector2(RADIUS, 4.6), Vector2(RADIUS, 6.0), Vector2(RADIUS * 0.72, 9.0), Vector2(RADIUS * 0.72, TALL)]), Transform3D.IDENTITY, 36)
	for y: float in [6.0, 9.0, 11.0]:
		FoundryKit.hoop(stack, rust, (RADIUS if y < 7.0 else RADIUS * 0.72) + 0.03, 0.09, Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), 36)
	# A gallery round the shoulder, and the ladder up to it.
	FoundryKit.lathe(stack, MegablockKit.floor_grate(), PackedVector2Array([Vector2(RADIUS, 5.94), Vector2(RADIUS + 0.95, 5.94), Vector2(RADIUS + 0.95, 6.0), Vector2(RADIUS, 6.0)]), Transform3D.IDENTITY, 36)
	FoundryKit.hoop(stack, rust, RADIUS + 0.9, 0.035, Transform3D(Basis.IDENTITY, Vector3(0.0, 7.0, 0.0)), 24)
	for k in 12:
		var out := Vector3(cos(TAU * k / 12.0), 0.0, sin(TAU * k / 12.0)) * (RADIUS + 0.9)
		stack.rod(rust, 0.03, out + Vector3.UP * 6.0, out + Vector3.UP * 7.0)
	stack.build(self, "Stack", false)
	var solid := StaticBody3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = RADIUS + 0.45
	shape.height = 5.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 2.5
	solid.add_child(collision)
	add_child(solid)
	var number := Label3D.new()
	number.text = "2"
	number.font = MenuStyle.font(900)
	number.font_size = 260
	number.pixel_size = 0.005
	number.modulate = Color(0.95, 0.72, 0.4)
	number.outline_size = 0
	number.position = Vector3(0.0, 5.2, RADIUS + 0.06)
	add_child(number)


## The charging door, open, with the fire behind it; and the valve.
func _build_mouth() -> void:
	var iron := MegablockKit.metal_panel(Color(0.24, 0.21, 0.19))
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(iron, Vector3(0.26, 1.5, 0.5), Transform3D(Basis.IDENTITY, MOUTH + Vector3(s * 0.8, 0.0, 0.1)), 0.05, false)
		# The doors, folded back.
		batch.bevel_box(iron, Vector3(0.08, 1.2, 0.8), Transform3D(Basis(Vector3.UP, s * 0.5), MOUTH + Vector3(s * 1.05, 0.0, 0.65)), 0.02, false)
	for y: float in [-0.72, 0.72]:
		batch.bevel_box(iron, Vector3(1.86, 0.24, 0.5), Transform3D(Basis.IDENTITY, MOUTH + Vector3(0.0, y, 0.1)), 0.05, false)
	batch.build(self, "Mouth", false)
	_mouth = FoundryKit.molten(0.6, Vector2(0.0, 0.5))
	var fire := MeshBatch.new()
	fire.quad(_mouth, Vector2(1.4, 1.3), Transform3D(Basis.IDENTITY, MOUTH + Vector3(0.0, 0.0, 0.12)))
	fire.build(self, "Fire", false)
	_fire = FoundryKit.flames(26, 1.0, Vector3(0.0, 0.7, 0.6), 2.0)
	_fire.position = MOUTH + Vector3(0.0, -0.1, 0.2)
	add_child(_fire)
	_glow = OmniLight3D.new()
	_glow.light_color = FoundryKit.HOT
	_glow.omni_range = 11.0
	_glow.shadow_enabled = true
	_glow.position = MOUTH + Vector3(0.0, 0.4, 1.5)
	add_child(_glow)
	var pipe := MeshBatch.new()
	pipe.rod(iron, 0.13, Vector3(VALVE.x, 0.0, VALVE.z - 0.1), Vector3(VALVE.x, 3.4, VALVE.z - 0.1))
	pipe.cylinder(iron, 0.22, 0.34, Transform3D(Basis.IDENTITY, VALVE - Vector3(0.0, 0.0, 0.1)), true, false, 16)
	pipe.rod(iron, 0.04, VALVE, VALVE + Vector3(0.0, 0.0, 0.3))
	pipe.build(self, "Valve", false)
	_wheel = Node3D.new()
	_wheel.position = VALVE + Vector3(0.0, 0.0, 0.3)
	add_child(_wheel)
	var rim := MeshBatch.new()
	var red := MegablockKit.metal_panel(Color(0.68, 0.13, 0.07))
	FoundryKit.hoop(rim, red, 0.28, 0.026, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO), 20)
	for k in 3:
		var a := TAU * k / 6.0
		rim.rod(red, 0.02, Vector3(cos(a), sin(a), 0.0) * -0.27, Vector3(cos(a), sin(a), 0.0) * 0.27)
	rim.build(_wheel, "Wheel", false)


## The trough the metal runs down to the ladle.
func _build_runner() -> void:
	var iron := MegablockKit.metal_panel(Color(0.27, 0.24, 0.22))
	var way := RUNNER_TO - RUNNER_FROM
	var frame := Transform3D(Basis.looking_at(way.normalized()), (RUNNER_FROM + RUNNER_TO) / 2.0)
	var batch := MeshBatch.new()
	batch.box(iron, Vector3(0.62, 0.08, way.length()), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.12, 0.0)), false)
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.08, 0.3, way.length()), frame * Transform3D(Basis.IDENTITY, Vector3(s * 0.31, 0.0, 0.0)), false)
	for part: float in [0.3, 0.62]:
		var foot := RUNNER_FROM + way * part
		for s: float in [-1.0, 1.0]:
			batch.rod(iron, 0.05, Vector3(foot.x, 0.0, foot.z + s * 0.45), Vector3(foot.x, foot.y - 0.12, foot.z + s * 0.28))
	batch.build(self, "Runner")
	Scenery.blocker(self, Vector3(way.length() - 1.0, 2.0, 1.0), Vector3(frame.origin.x, 1.0, frame.origin.z))
	_runner = FoundryKit.molten(0.0, Vector2(0.0, -1.8))
	var metal := MeshBatch.new()
	metal.box(_runner, Vector3(0.54, 0.02, way.length()), frame * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.0)), false)
	metal.build(self, "RunnerMetal", false)
	_runner_glow = OmniLight3D.new()
	_runner_glow.light_color = FoundryKit.HOT
	_runner_glow.light_energy = 0.0
	_runner_glow.omni_range = 7.0
	_runner_glow.position = frame.origin + Vector3(0.0, 1.0, 0.5)
	add_child(_runner_glow)

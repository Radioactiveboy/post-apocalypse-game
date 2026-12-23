class_name DeepShaft
extends Node3D
## Deep Shaft 7, eleven kilometres under the depot, loaded as its own area
## behind the cage ride (DagboreShift). A landing where the cage stands, a
## main drive blocked by three rockfalls, the face where the last crew was
## working, and beyond a fourth fall the hole that crew is hiding in.
##
## The first time, the drive's power goes as the third fall comes down and
## Sub-Rats come out of the face; with them dead you can hear somebody
## knocking behind the rock. After that story's over it's just a place of
## work: three falls, sometimes a rat, and pay at the top.
##
## Distances are metres in from the back of the landing, along -Z. What's
## been done is kept by DagboreShift, so leaving and loading put it back.

const AREA := "shaft_7"
const TITLE := "Deep Shaft 7"
const SUBTITLE := "Dagbore Industries // 11,000 m // Main drive"
const GROUP := "deep_shaft"
const LENGTH := 74.0
const FALLS: Array[float] = [17.0, 29.0, 41.0]
const HIDEOUT_FALL := 62.5
const HIDEOUT := 69.0
const FACE := 54.0
const CAGE := 2.4
const LAMPS: Array[float] = [5.5, 13.0, 21.5, 30.0, 38.0, 48.0, 57.0]
const RATS: Array[Vector2] = [Vector2(-3.4, 50.0), Vector2(0.4, 53.6), Vector2(-1.6, 55.2)]
const NEST := "shaft_7"
const RAT_LEVEL := 2
const TAP_EVERY := 6.5
## The last crew: name, where they are (x, distance in), what they're doing.
const CREW: Array = [
	["brannick", Vector2(0.4, 67.4), "", 58, 0.6],
	["odo", Vector2(-1.9, 69.6), "crouch", 21, 0.3],
	["tam", Vector2(2.0, 69.0), "", 33, 0.15],
	["ferris", Vector2(0.9, 70.6), "crouch", 71, 0.8],
]

var falls: Array[RockFall] = []
var hideout_fall: RockFall
var cage: DagboreSpot
var rats: Array[SubRat] = []
var leader: Npc

var _shift: DagboreShift
var _lamps: Array = []
var _tap: AudioStreamPlayer3D
var _tap_in := 3.0
var _dressing: Node3D


static func find(tree: SceneTree) -> DeepShaft:
	return tree.get_first_node_in_group(GROUP) as DeepShaft if tree else null


## Middle x, half width and height of the workings at `d` metres in.
static func shape(d: float) -> Vector3:
	var bend := 1.3 * sin((d - 9.0) * 0.085) * smoothstep(9.0, 16.0, d)
	var half := lerpf(4.3, 2.5, smoothstep(7.0, 11.0, d))
	var tall := lerpf(4.4, 3.4, smoothstep(6.0, 11.0, d))
	half = lerpf(half, 6.0, smoothstep(44.0, 49.0, d))
	tall = lerpf(tall, 5.0, smoothstep(44.0, 49.0, d))
	half = lerpf(half, 1.9, smoothstep(57.5, 61.0, d))
	tall = lerpf(tall, 2.8, smoothstep(57.5, 61.0, d))
	half = lerpf(half, 3.9, smoothstep(63.5, 67.0, d))
	tall = lerpf(tall, 3.3, smoothstep(63.5, 67.0, d))
	return Vector3(bend, half, tall)


## A point `x` metres right of the drive's middle, `d` in.
static func at(x: float, d: float, y := 0.0) -> Vector3:
	return Vector3(shape(d).x + x, y, -d)


func _init() -> void:
	name = "DeepShaft"


func _ready() -> void:
	add_to_group(GROUP)
	_shift = DagboreShift.find(get_tree())
	RockKit.tunnel(self, LENGTH, shape, 7007)
	_build_supports()
	_build_track()
	_build_cage()
	_build_face()
	_build_lamps()
	_build_falls()
	_tap = WorldSounds.emitter(self, 3.0, 1.0, 40.0)
	_tap.stream = load("res://assets/audio/dagbore/tapping.ogg")
	_tap.position = at(0.0, HIDEOUT_FALL, 1.0)
	refresh()


func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, at(0.0, CAGE + 2.4, 0.1))


# --- State ----------------------------------------------------------------------

## Puts the place as DagboreShift says it's been left. Quiet.
func refresh() -> void:
	for i in falls.size():
		if i < DagboreShift.cleared():
			falls[i].set_clear()
	if DagboreShift.is_story():
		if DagboreShift.cleared() >= FALLS.size():
			_set_power(false)
			if not DagboreShift.flag("shaft_rats_dead"):
				_add_rats(RATS.size())
		if DagboreShift.flag("shaft_opened"):
			hideout_fall.set_clear()
			_add_crew()
	elif DagboreShift.flag("shaft_reported"):
		hideout_fall.set_clear()
		_seal_hideout()
	_update_digging()


func _update_digging() -> void:
	for fall in falls:
		fall.can_dig = DagboreShift.flag("shaft_kit")
	var story := DagboreShift.is_story()
	hideout_fall.can_dig = story and DagboreShift.flag("shaft_kit") and DagboreShift.flag("shaft_rats_dead")
	if not story:
		hideout_fall.refusal = "Rock, packed tight, from this side and the other. You leave it be."
	elif not DagboreShift.flag("shaft_rats_dead"):
		hideout_fall.refusal = "The roof's come down here. All at once, by the look of it, and very neatly."


## Where the work is now (world space), for the quest's waypoint.
func work_position() -> Vector3:
	for fall in falls:
		if not fall.is_clear:
			return fall.marker_position()
	if DagboreShift.is_story():
		for rat in rats:
			if not rat.is_dead():
				return to_global(at(0.0, FACE, 1.4))
		if not hideout_fall.is_clear:
			return hideout_fall.marker_position()
		if leader and not DagboreShift.flag("shaft_found"):
			return leader.global_position + Vector3.UP * 1.5
	return cage.marker_position()


func _process(delta: float) -> void:
	if DagboreShift.is_story() and DagboreShift.flag("shaft_rats_dead") and not hideout_fall.is_clear:
		_tap_in -= delta
		if _tap_in <= 0.0:
			_tap_in = TAP_EVERY
			_tap.play()
	if not rats.is_empty() and not DagboreShift.flag("shaft_rats_dead") and rats.all(func(rat: SubRat) -> bool: return rat.is_dead()):
		_tap_in = 2.5
		_shift.rats_dead()
		_update_digging()


func _on_fall_cleared(index: int) -> void:
	_shift.fall_cleared(index + 1)
	if index < FALLS.size() - 1:
		return
	if DagboreShift.is_story():
		_lights_out()
	elif randf() < 0.5:
		_add_rats(1 + randi() % 2)
		_provoke()


## The power goes, lamp by lamp, from the cage inward. Then the rats.
func _lights_out() -> void:
	await get_tree().create_timer(1.3).timeout
	var sound := WorldSounds.emitter(self, 5.0, 2.0, 90.0)
	sound.position = at(0.0, 44.0, 2.0)
	sound.stream = load("res://assets/audio/dagbore/power_cut.ogg")
	sound.play()
	for lamp: Array in _lamps:
		_set_lamp(lamp, false)
		await get_tree().create_timer(0.3).timeout
	_shift.lights_out()
	_add_rats(RATS.size())
	await get_tree().create_timer(1.6).timeout
	_provoke()


func _provoke() -> void:
	for rat in rats:
		rat.provoke()


func _add_rats(count: int) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	for i in count:
		var rat := SubRat.new()
		rat.name = "ShaftRat%d" % (i + 1)
		rat.level = RAT_LEVEL
		rat.position = at(RATS[i].x, RATS[i].y, 0.05)
		rat.home = to_global(rat.position)
		rat.home_facing = Vector3.BACK
		rat.nest = NEST
		rat.add_to_group(GameMusic.ENEMY_GROUP)
		add_child(rat)
		if player:
			rat.bind(player, player.get("stats"))
		rats.append(rat)


func _on_hideout_cleared() -> void:
	_add_crew()
	_shift.crew_found()
	leader.say("Don't. Don't hit anything. Please.", 3.5)


# --- The crew -----------------------------------------------------------------------

func _add_crew() -> void:
	var rng := RandomNumberGenerator.new()
	for entry: Array in CREW:
		var person := Npc.new()
		person.name = (entry[0] as String).capitalize()
		person.npc_id = "shaft_" + entry[0]
		person.display_name = "Dov Brannick" if entry[0] == "brannick" else (entry[0] as String).capitalize()
		person.role = "Missing shaft hand"
		person.faction = "heights_dwellers"
		person.dialogue_id = "shaft_crew" if entry[0] == "brannick" else ""
		person.anchored = true
		person.idle = "Idle_Arms_Crossed" if entry[0] == "tam" else "Idle"
		rng.seed = entry[3]
		var look := NpcCast.random_look(rng)
		look["face"] = NpcCast.face_for({"seed": entry[3], "age": entry[4]})
		look["outfit"] = ["male_worksuit01", "toigo_ankle_boots_male"] + (["wdg_scruffy_beard"] if float(entry[4]) > 0.2 else [])
		look["top"] = Color(0.5, 0.42, 0.34)
		look["skin"] = Color(0.72, 0.66, 0.62)
		person.look = look
		person.voice = {"pitch": 95.0 + 14.0 * (rng.randi() % 4), "vowels": "aeo", "rasp": 0.45, "rate": 0.95}
		var spot: Vector2 = entry[1]
		person.position = at(spot.x, spot.y)
		add_child(person)
		person.face(to_global(at(0.0, HIDEOUT_FALL, 1.5)))
		if entry[2] != "":
			person.play_action(entry[2])
		if entry[0] == "brannick":
			leader = person
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.72, 0.4)
	glow.light_energy = 1.3
	glow.omni_range = 6.5
	glow.position = at(0.0, HIDEOUT, 1.1)
	add_child(PracticalLight.make(glow, PracticalLight.Kind.FIRE))
	var batch := MeshBatch.new()
	_lamp_on_floor(batch, at(-0.3, HIDEOUT))
	batch.build(self, "CrewLamp", false)
	var tin := at(-1.0, 68.2)
	GrimeKit.model(self, "plastic_jerrycan", tin, 40.0, 1.0, false)
	GrimeKit.model(self, "can_rusted", tin + Vector3(0.5, 0.0, 0.3), 10.0, 1.0, false)
	GrimeKit.model(self, "old_military_crate", at(2.7, 70.4), 70.0)


## After you told Vetch: nobody here now, and a notice.
func _seal_hideout() -> void:
	for y: float in [0.8, 1.3]:
		var tape := MeshInstance3D.new()
		var strip := BoxMesh.new()
		strip.size = Vector3(4.4, 0.09, 0.01)
		strip.material = MegablockKit.hazard_stripes()
		tape.mesh = strip
		tape.position = at(0.0, HIDEOUT_FALL + 0.6, y)
		tape.rotation.z = 0.05 if y > 1.0 else -0.06
		add_child(tape)
	Scenery.blocker(self, Vector3(5.0, 3.5, 0.3), at(0.0, HIDEOUT_FALL + 0.6, 1.7))
	_label("CLOSED BY ORDER\nCREW 41 REASSIGNED", at(0.0, HIDEOUT_FALL + 0.55, 1.85), 0.0, 44, Color(1.0, 0.62, 0.25))


# --- Fittings ------------------------------------------------------------------------

## Steel sets holding the roof up: legs, a cap and lagging boards.
func _build_supports() -> void:
	var steel := MegablockKit.rusted_metal()
	var timber := MegablockKit.flat(Color(0.23, 0.17, 0.12), 0.9)
	var d := 10.5
	var i := 0
	while d < 45.0:
		if FALLS.all(func(fall: float) -> bool: return absf(fall - d) > 1.6):
			var here := shape(d)
			var batch := MeshBatch.new()
			var half := here.y - 0.45
			var top := here.z - 0.55
			for s: float in [-1.0, 1.0]:
				batch.box(steel, Vector3(0.18, top, 0.2), Transform3D(Basis(Vector3.BACK, s * 0.05), at(s * half, d, top / 2.0)))
				batch.box(steel, Vector3(0.34, 0.05, 0.36), Transform3D(Basis.IDENTITY, at(s * half, d, 0.03)), false)
			batch.box(steel, Vector3(half * 2.0 + 0.4, 0.2, 0.22), Transform3D(Basis(Vector3.BACK, 0.02 * (i % 3 - 1)), at(0.0, d, top + 0.08)), false)
			for k in 4:
				batch.box(timber, Vector3(0.24, 0.05, 1.7), Transform3D(Basis(Vector3.UP, 0.03 * (k - 1)), at(-half * 0.7 + k * half * 0.47, d - 0.2, top + 0.21)), false)
			batch.build(self, "Set%d" % i, false)
		d += 3.4
		i += 1


## Rails from the cage to the face, an ore tub on them and pipes and cable
## along the walls.
func _build_track() -> void:
	var rail := MegablockKit.metal_panel(Color(0.42, 0.38, 0.34))
	var sleeper := MegablockKit.flat(Color(0.17, 0.13, 0.1), 0.95)
	var pipe := MegablockKit.rusted_metal()
	var cable := MegablockKit.flat(Color(0.05, 0.05, 0.055), 0.7)
	var batch := MeshBatch.new()
	var d := 5.0
	while d < 52.0:
		var next := d + 1.5
		for x: float in [-0.42, 0.42]:
			batch.rod(rail, 0.035, at(x, d, 0.07), at(x, next, 0.07))
		for k in 2:
			batch.box(sleeper, Vector3(1.25, 0.06, 0.18), Transform3D(Basis.IDENTITY, at(0.0, d + k * 0.75, 0.02)), false)
		if d < 44.0:
			for y: float in [1.9, 2.12]:
				batch.rod(pipe if y > 2.0 else cable, 0.06 if y > 2.0 else 0.03, at(-shape(d).y + 0.42, d, y), at(-shape(next).y + 0.42, next, y))
		d = next
	batch.build(self, "Track", false)
	_ore_tub(at(2.6, 7.4), 20.0, true)
	_ore_tub(at(-0.0, 51.5), 0.0, false)
	MegablockKit.decal(self, "puddle", at(0.6, 24.0), Vector3(2.4, 0.0, 3.2), 20.0)
	MegablockKit.decal(self, "oil", at(-0.5, 9.5), Vector3(2.0, 0.0, 1.6), 0.0)
	MegablockKit.decal(self, "puddle", at(-1.0, 35.0), Vector3(1.8, 0.0, 2.6), 70.0)


func _ore_tub(pos: Vector3, rot_y_deg: float, full: bool) -> void:
	var root := Node3D.new()
	root.name = "OreTub"
	root.position = pos
	root.rotation_degrees.y = rot_y_deg
	add_child(root)
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.4, 0.26, 0.14))
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.06, 0.75, 1.7), Transform3D(Basis(Vector3.BACK, -s * 0.22), Vector3(s * 0.56, 0.78, 0.0)))
		batch.box(steel, Vector3(1.12, 0.75, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.78, s * 0.84)))
		for z: float in [-0.5, 0.5]:
			batch.cylinder(dark, 0.17, 0.08, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * 0.42, 0.25, z)), true, false, 14)
	batch.box(dark, Vector3(0.9, 0.1, 1.7), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)))
	batch.build(root, "Tub")
	if full:
		var rng := RandomNumberGenerator.new()
		rng.seed = 12
		var rocks: Array = []
		for i in 14:
			rocks.append([Vector3(rng.randf_range(-0.42, 0.42), rng.randf_range(0.75, 1.15), rng.randf_range(-0.65, 0.65)), rng.randf_range(0.14, 0.28)])
		RockKit.boulders(root, "Ore", rocks, rng)


## The shaft cage, standing open at the landing.
func _build_cage() -> void:
	DagboreDepot.build_cage(self, at(0.0, CAGE), true, 4.2)
	var plate := MeshBatch.new()
	plate.bevel_box(MegablockKit.metal_panel(Color(0.2, 0.19, 0.18)), Vector3(1.1, 1.1, 0.08), Transform3D(Basis.IDENTITY, at(0.0, CAGE - 1.5, 3.55)), 0.03, false)
	plate.build(self, "NumberPlate", false)
	_label("7", at(0.0, CAGE - 1.5, 3.55) + Vector3(0.0, 0.0, 0.05), 0.0, 150, Color(1.0, 0.62, 0.25))
	cage = DagboreSpot.new()
	cage.name = "CageUp"
	cage.verb = "Ride"
	cage.label = "Cage up"
	cage.size = Vector3(2.6, 2.4, 2.4)
	cage.position = at(0.0, CAGE)
	cage.use = func(player: Node) -> void: _shift.ride_up(player)
	add_child(cage)
	FurnitureKit.bench(self, at(-3.2, 7.0), 70.0, 1.8)
	GrimeKit.model(self, "portable_generator", at(3.3, 4.4), -60.0)
	GrimeKit.model(self, "metal_tool_chest", at(-3.2, 4.6), 80.0)


## The face: a dead cutter with its head in the rock, and what the last
## crew put down when they stopped.
func _build_face() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.42, 0.28, 0.16))
	var dark := MegablockKit.metal_panel(Color(0.2, 0.19, 0.18))
	var tooth := MegablockKit.metal_panel(Color(0.55, 0.53, 0.5))
	var turn := Basis(Vector3.UP, 0.75)
	var body := Transform3D(turn, at(3.4, 54.0))
	batch.bevel_box(steel, Vector3(1.7, 1.3, 3.0), body * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0)), 0.08)
	batch.box(dark, Vector3(1.2, 0.5, 1.0), body * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.85, 0.7)), false)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(dark, Vector3(0.45, 0.65, 3.4), body * Transform3D(Basis.IDENTITY, Vector3(s * 1.05, 0.33, 0.0)), 0.12)
	batch.rod(dark, 0.22, body * Vector3(0.0, 1.2, -1.4), body * Vector3(0.0, 1.7, -2.7), true)
	var drum := body * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0.0, 1.7, -2.9))
	batch.cylinder(dark, 0.62, 1.9, drum, true, false, 18)
	for row in 7:
		for k in 9:
			var a := TAU * k / 9.0 + row * 0.35
			var out := Vector3(cos(a), 0.0, sin(a))
			var foot := drum * (out * 0.6 + Vector3.UP * (-0.8 + row * 0.27))
			batch.rod(tooth, 0.045, foot, drum * (out * 0.8 + Vector3.UP * (-0.8 + row * 0.27)), true)
	batch.build(self, "Cutter")
	_dressing = Node3D.new()
	_dressing.name = "LastCrew"
	add_child(_dressing)
	if DagboreShift.is_story():
		# Their lamps are still on.
		var lamps := MeshBatch.new()
		for spot: Vector2 in [Vector2(-2.6, 51.6), Vector2(-3.1, 53.0), Vector2(-2.2, 54.1), Vector2(-3.7, 54.8), Vector2(-1.4, 55.9)]:
			_lamp_on_floor(lamps, at(spot.x, spot.y))
		lamps.build(_dressing, "Lamps", false)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.8, 0.5)
		glow.light_energy = 0.9
		glow.omni_range = 5.5
		glow.position = at(-2.7, 53.6, 0.7)
		_dressing.add_child(glow)
	_label("CREW 41  IN 40  OUT", at(-shape(46.0).y + 1.17, 46.2, 1.7), 76.0, 40, Color(0.85, 0.8, 0.68))


static func _lamp_on_floor(batch: MeshBatch, pos: Vector3) -> void:
	batch.cylinder(MegablockKit.metal_panel(Color(0.6, 0.42, 0.18)), 0.075, 0.1, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.05, 0.0)), true, false, 12)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.8, 0.5), 5.0), 0.055, 0.13, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.16, 0.0)), true, false, 12)
	batch.cylinder(MegablockKit.metal_panel(Color(0.6, 0.42, 0.18)), 0.08, 0.04, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.245, 0.0)), true, false, 12)


func _build_lamps() -> void:
	for i in LAMPS.size():
		var d := LAMPS[i]
		var y := shape(d).z - 0.75
		var bulb := MegablockKit.glow(Color(1.0, 0.74, 0.42), 4.0).duplicate() as StandardMaterial3D
		var batch := MeshBatch.new()
		batch.rod(MegablockKit.flat(Color(0.05, 0.05, 0.05)), 0.012, at(0.0, d, y + 0.9), at(0.0, d, y + 0.1))
		batch.cylinder(bulb, 0.07, 0.17, Transform3D(Basis.IDENTITY, at(0.0, d, y)), true, false, 12)
		batch.cylinder(MegablockKit.metal_panel(Color(0.25, 0.25, 0.24)), 0.15, 0.05, Transform3D(Basis.IDENTITY, at(0.0, d, y + 0.11)), true, false, 14)
		batch.build(self, "Lamp%d" % i, false)
		var light := OmniLight3D.new()
		light.name = "LampLight%d" % i
		light.light_color = Color(1.0, 0.72, 0.42)
		# More of it at the face, which is twice as wide.
		var wide := shape(d).y > 4.5
		light.light_energy = 3.4 if wide else 1.9
		light.omni_range = 12.0 if wide else 9.0
		light.shadow_enabled = i % 2 == 1
		light.position = at(0.0, d, y - 0.2)
		add_child(light)
		_lamps.append([light, bulb])


func _set_power(on: bool) -> void:
	for lamp: Array in _lamps:
		_set_lamp(lamp, on)


func _set_lamp(lamp: Array, on: bool) -> void:
	(lamp[0] as OmniLight3D).visible = on
	(lamp[1] as StandardMaterial3D).emission_energy_multiplier = 4.0 if on else 0.0


func _build_falls() -> void:
	for i in FALLS.size():
		var fall := _fall(FALLS[i], 70 + i)
		fall.cleared.connect(_on_fall_cleared.bind(i))
		falls.append(fall)
	hideout_fall = _fall(HIDEOUT_FALL, 90)
	hideout_fall.label = "sealed rockfall"
	hideout_fall.cleared.connect(_on_hideout_cleared)


func _fall(d: float, rng_seed: int) -> RockFall:
	var here := shape(d)
	var fall := RockFall.new()
	fall.name = "RockFall%d" % int(d)
	fall.half_width = here.y + 0.1
	fall.height = here.z - 0.2
	fall.rng_seed = rng_seed
	fall.position = at(0.0, d)
	add_child(fall)
	return fall


func _label(text: String, pos: Vector3, rot_y_deg: float, font_size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.005
	label.modulate = color
	label.outline_size = 0
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)

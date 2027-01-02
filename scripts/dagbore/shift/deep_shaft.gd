class_name DeepShaft
extends MineWorkings
## The main drive of Deep Shaft 7, on a hand's first shift down it: the quest
## "The lost crew". Dig out a fall, shut off a burst steam main, start the
## generator at the great chasm to light it and let the bridge down, blow a
## fall that's too big to dig, and dig the last. Then the power goes and
## Sub-Rats come out of the face; with them dead you can hear somebody
## knocking behind the rock beyond it.
##
## Every shift after that is somewhere else down there (OreDrives).

const LENGTH := 126.0
## The falls that shut the drive, in order. BLAST is the one to blow.
const FALLS: Array[float] = [17.0, 80.0, 92.0]
const BLAST := 1
const STEAM := 27.0
const CAVERN := Vector2(35.0, 67.0)
const CHASM := Vector2(46.0, 58.0)
const GENERATOR := Vector2(6.6, 41.5)
const CHARGES := Vector2(-1.7, 73.4)
const FACE := 102.0
const HIDEOUT_FALL := 112.5
const HIDEOUT := 119.0
const RATS: Array[Vector2] = [Vector2(-3.4, 99.0), Vector2(0.4, 102.6), Vector2(-1.6, 104.2)]
const TAP_EVERY := 6.5
## Banks of lamps: from the cage to the cavern, the cavern's floods, the
## drive beyond it.
enum Bank { NEAR, FLOODS, FAR }
## The last crew: name, where they are (x, distance in), what they're doing.
const CREW: Array = [
	["brannick", Vector2(0.4, 117.4), "", 58, 0.6],
	["odo", Vector2(-1.9, 119.6), "crouch", 21, 0.3],
	["tam", Vector2(2.0, 119.0), "", 33, 0.15],
	["ferris", Vector2(0.9, 120.6), "crouch", 71, 0.8],
]

var falls: Array[RockFall] = []
var hideout_fall: RockFall
var steam: SteamLeak
var generator: MineGenerator
var charges: DagboreSpot
var leader: Npc

var _cutter: KitSpinner
var _tap: AudioStreamPlayer3D
var _tap_in := 3.0


func _init() -> void:
	name = "DeepShaft"


## See MineWorkings.shape().
func shape(d: float) -> Vector3:
	var bend := 1.3 * sin((d - 9.0) * 0.085) * smoothstep(9.0, 16.0, d)
	# Straight over the chasm.
	bend = lerpf(bend, 0.0, smoothstep(30.0, 38.0, d) * (1.0 - smoothstep(64.0, 74.0, d)))
	var half := lerpf(5.4, 2.7, smoothstep(7.0, 11.0, d))
	var tall := lerpf(5.6, 3.5, smoothstep(6.0, 11.0, d))
	var cavern := smoothstep(CAVERN.x - 1.5, CAVERN.x + 4.0, d) * (1.0 - smoothstep(CAVERN.y - 4.0, CAVERN.y + 1.5, d))
	half = lerpf(half, 13.5, cavern)
	tall = lerpf(tall, 17.0, cavern)
	var face := smoothstep(94.5, 98.5, d) * (1.0 - smoothstep(106.5, 110.5, d))
	half = lerpf(half, 7.0, face)
	tall = lerpf(tall, 6.0, face)
	var tight := smoothstep(106.5, 110.5, d)
	half = lerpf(half, 1.9, tight)
	tall = lerpf(tall, 2.8, tight)
	var hole := smoothstep(113.5, 117.0, d)
	return Vector3(bend, lerpf(half, 3.9, hole), lerpf(tall, 3.3, hole))


func _build() -> void:
	chasm = CHASM
	rock = RockKit.tunnel(self, LENGTH, shape, 7007, [CHASM])
	_build_landing()
	_build_drives()
	_build_cavern()
	_build_face()
	_build_falls()
	_tap = WorldSounds.emitter(self, 3.0, 1.0, 40.0)
	_tap.stream = load(SOUNDS + "tapping.ogg")
	_tap.position = at(0.0, HIDEOUT_FALL, 1.0)
	refresh()


# --- State ----------------------------------------------------------------------

static func steam_shut() -> bool:
	return DagboreShift.flag("shaft_steam") or DagboreShift.cleared() > BLAST


static func power_on() -> bool:
	return DagboreShift.flag("shaft_power") or DagboreShift.cleared() > BLAST


## Puts the place as DagboreShift says it's been left. Quiet.
func refresh() -> void:
	for i in falls.size():
		if i < DagboreShift.cleared():
			falls[i].set_clear()
	if steam_shut():
		steam.set_shut()
	if power_on():
		generator.set_running()
		_set_bridge_down()
		_cutter.turns_per_second = 0.05
	else:
		_set_power(false, Bank.FLOODS)
		_set_power(false, Bank.FAR)
	(falls[BLAST] as BlastFall).has_charge = DagboreShift.flag("shaft_charge")
	if DagboreShift.cleared() >= FALLS.size():
		_set_power(false, Bank.NEAR)
		_set_power(false, Bank.FAR)
		if not DagboreShift.flag("shaft_rats_dead"):
			_add_rats(RATS)
	if DagboreShift.flag("shaft_opened"):
		hideout_fall.set_clear()
		_add_crew()
	_update_digging()


func _update_digging() -> void:
	for fall in falls:
		fall.can_dig = DagboreShift.flag("shaft_kit")
	hideout_fall.can_dig = DagboreShift.flag("shaft_kit") and DagboreShift.flag("shaft_rats_dead")
	if not DagboreShift.flag("shaft_rats_dead"):
		hideout_fall.refusal = "The roof's come down here. All at once, by the look of it, and very neatly."


## See MineWorkings.work_position().
func work_position() -> Vector3:
	if not falls[0].is_clear:
		return falls[0].marker_position()
	if not steam.is_shut:
		return steam.valve.marker_position()
	if not generator.is_running:
		return generator.marker_position()
	var big := falls[BLAST] as BlastFall
	if not big.is_clear:
		return big.marker_position() if big.has_charge or big.is_lit else charges.marker_position()
	if not falls[2].is_clear:
		return falls[2].marker_position()
	for rat in rats:
		if not rat.is_dead():
			return to_global(at(0.0, FACE, 1.4))
	if not hideout_fall.is_clear:
		return hideout_fall.marker_position()
	if leader and not DagboreShift.flag("shaft_found"):
		return leader.global_position + Vector3.UP * 1.5
	return cage.marker_position()


func _process(delta: float) -> void:
	super(delta)
	if DagboreShift.flag("shaft_rats_dead") and not hideout_fall.is_clear:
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
	if index == BLAST:
		_tremor_in = 2.6
	if index == FALLS.size() - 1:
		_lights_out()


func _on_steam_shut() -> void:
	_shift.steam_shut()


## The great chamber comes up out of the dark.
func _on_generator() -> void:
	_shift.power_on()
	await get_tree().create_timer(1.4).timeout
	_reveal(at(9.6, 38.6, 5.4), at(-3.0, 60.0, 4.2), [Bank.FLOODS, Bank.FAR], func() -> void:
		create_tween().tween_property(_cutter, "turns_per_second", 0.05, 4.0))


func _take_charge(player: Node) -> void:
	var big := falls[BLAST] as BlastFall
	if big.is_clear or big.is_lit:
		player.message.emit("Leave the rest. You've made your hole")
	elif big.has_charge:
		player.message.emit("One's plenty. One's possibly too many")
	else:
		big.has_charge = true
		_shift.charge_taken()


## The power goes, lamp by lamp, from the cage inward. Then the rats.
func _lights_out() -> void:
	await get_tree().create_timer(1.3).timeout
	await _lamps_die([Bank.NEAR, Bank.FAR])
	_shift.lights_out()
	_add_rats(RATS)
	await get_tree().create_timer(1.6).timeout
	_provoke()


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
	var tin := at(-1.0, HIDEOUT - 0.8)
	GrimeKit.model(self, "plastic_jerrycan", tin, 40.0, 1.0, false)
	GrimeKit.model(self, "can_rusted", tin + Vector3(0.5, 0.0, 0.3), 10.0, 1.0, false)
	GrimeKit.model(self, "old_military_crate", at(2.7, 120.4), 70.0)


# --- The place ------------------------------------------------------------------------

func _build_drives() -> void:
	var clear: Array[float] = []
	clear.assign(FALLS + [STEAM, STEAM - 3.8, CHARGES.y])
	_build_supports(10.5, 33.0, clear)
	_build_supports(69.5, 94.0, clear)
	_build_track(5.0, 45.0, false)
	_build_track(59.5, 100.0, false)
	for d: float in [5.5, 13.0, 21.5, 30.5]:
		_lamp(d, Bank.NEAR, 4.2 if d < 8.0 else 2.8, 13.0 if d < 8.0 else 10.0, d > 20.0)
	for d: float in [71.0, 76.5, 86.0, 97.5, 103.5]:
		var wide := d > 95.0
		_lamp(d, Bank.FAR, 5.0 if wide else 2.8, 14.0 if wide else 10.0, wide)
	MegablockKit.decal(self, "puddle", at(0.6, 24.0), Vector3(2.4, 0.0, 3.2), 20.0)
	MegablockKit.decal(self, "oil", at(-0.5, 9.5), Vector3(2.0, 0.0, 1.6), 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	_rubble(9.0, 33.0, 26, 0.34, rng)
	_rubble(69.0, 94.0, 24, 0.34, rng)


## The great chamber: what ten years of digging fell into.
func _build_cavern() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1041
	_build_chasm(CHASM, 88)
	_rubble(CAVERN.x + 2.0, CHASM.x - 1.0, 16, 1.3, rng)
	_rubble(CHASM.y + 1.0, CAVERN.y - 1.0, 14, 1.3, rng)
	_flood(at(-6.2, 43.2), at(3.0, 66.0, 7.0), Bank.FLOODS)
	_flood(at(10.2, 61.6), at(-9.0, 64.0, 6.0), Bank.FLOODS)
	_flood(at(5.6, 61.0), at(-7.0, 40.0, 10.0), Bank.FLOODS)
	_flood(at(3.6, 43.8), at(-6.0, 52.0, 13.0), Bank.FLOODS)
	# One bulb by the generator that still works, off a battery.
	_lamp(38.5, Bank.NEAR, 2.2, 10.0, false, 4.2)
	_cutter = _build_great_cutter(at(-6.4, 63.4), -1.0)
	_waterfall(rock.wall(53.0, 1.0, 4.0), 3.4, 14.0, -16.0)
	for spot: Array in [["veyrite", 50.0, 1.0, 7.5, 1.1], ["veyrite", 41.0, -1.0, 6.0, 0.8], ["lachrym", 57.0, -1.0, 9.0, 0.9], ["ossium", 62.0, 1.0, 5.4, 0.9]]:
		_crystals(spot[0], rock.wall(spot[1], spot[2], spot[3]), spot[4], 9, rng, 3.0)
	generator = MineGenerator.new()
	generator.name = "Generator"
	generator.position = at(GENERATOR.x, GENERATOR.y)
	generator.rotation.y = -0.5
	generator.started.connect(_on_generator)
	add_child(generator)
	_taken.append(generator.position)
	_drips(CAVERN.x + 3.0, CAVERN.y - 3.0, 34, 3.0, rng)
	MegablockKit.barrel(self, at(9.4, 42.8), 10.0)
	MegablockKit.barrel(self, at(4.2, 38.0), 70.0)


## The face: a dead cutter with its head in the rock, and what the last
## crew put down when they stopped.
func _build_face() -> void:
	_build_cutter(at(4.0, 102.0), 0.75)
	_ore_tub(at(0.0, 99.5), 0.0, false)
	# Their lamps are still on.
	var lamps := MeshBatch.new()
	for spot: Vector2 in [Vector2(-2.6, 99.6), Vector2(-3.1, 101.0), Vector2(-2.2, 102.1), Vector2(-3.7, 102.8), Vector2(-1.4, 103.9)]:
		_lamp_on_floor(lamps, at(spot.x, spot.y))
	lamps.build(self, "Lamps", false)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.5)
	glow.light_energy = 0.9
	glow.omni_range = 5.5
	glow.position = at(-2.7, 101.6, 0.7)
	add_child(glow)
	_label("BRANNICK'S CREW  ALL IN  NONE OUT", rock.wall(97.5, -1.0, 1.7) * Vector3(0.0, 0.0, 0.3), 70.0, 28, Color(0.85, 0.8, 0.68))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	_drips(97.0, 107.0, 12, 2.5, rng)
	_rubble(96.0, 108.0, 14, 0.6, rng)


func _build_falls() -> void:
	for i in FALLS.size():
		var fall := _fall(FALLS[i], 70 + i, BlastFall.new() if i == BLAST else null)
		fall.cleared.connect(_on_fall_cleared.bind(i))
		falls.append(fall)
	falls[BLAST].label = "great rockfall"
	falls[BLAST].refusal = "You could swing at this until you retired. There's a crate of cutting charges back there"
	charges = _charge_crate(at(CHARGES.x, CHARGES.y), 12.0, _take_charge)
	steam = _steam_leak(STEAM)
	steam.shut.connect(_on_steam_shut)
	hideout_fall = _fall(HIDEOUT_FALL, 90)
	hideout_fall.label = "sealed rockfall"
	hideout_fall.cleared.connect(_on_hideout_cleared)

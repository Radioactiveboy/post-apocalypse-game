class_name FoundryFloor
extends Node3D
## Foundry 9, Number Two line: where hands on Dagbore's foundry line work
## their shift (FoundryShift). Loaded as its own area through the depot's
## foundry door. A hall as tall as a hab block with the work down both sides:
## the furnace and the skimming cradle on the left, the pouring belt and the
## stacking crane on the right, and the ladle carried across between them.
## Past the rail at the far end the floor drops away to the big furnaces.
##
## Local layout, in metres: x ±HALF, z 0 (the way in) to -WALK (the rail).
## What's been done is kept by FoundryShift, so leaving and loading put it
## back.

const AREA := "foundry_9"
const TITLE := "Foundry 9"
const SUBTITLE := "Dagbore Industries // Number Two line"
const GROUP := "foundry_floor"
const HALF := 13.0
const WALK := 33.0
const DEPTH := 66.0
const HEIGHT := 16.0
const DROP := 9.0
const BAY := 8.25
const FURNACE := Vector3(-9.6, 0.0, -11.0)
const CRADLE := Vector3(-8.2, 0.0, -21.0)
const MOULDS := Vector3(8.6, 0.0, -21.0)
const CRANE := Vector3(8.6, 0.0, -9.5)
const FOREMAN := Vector3(2.7, 0.0, -4.4)
const FAINTED := Vector3(3.0, 0.0, -30.6)
const BULL := Vector3(-HALF + 0.12, 2.3, -3.2)
## What to do when a station isn't wanted yet, by FoundryShift.Step.
const NOT_YET: Array[String] = ["The furnace wants melting first", "The ladle wants skimming first", "There's metal in the ladle. Pour it first", "There are castings waiting for the crane"]
const STATIONS: Array = [["Work", "Blast valve", "1 BLAST"], ["Work", "Slag rake", "2 SKIM"], ["Work", "Pouring lever", "3 POUR"], ["Work", "Casting crane", "4 STACK"]]

var blast: BlastGame
var skim: SkimGame
var pour: PourGame
var stack: StackGame
var ladle: FoundryLadle
var breakout: Breakout
var foreman: Npc
var fainted: Npc
var spots: Array[DagboreSpot] = []
var way_out: DagboreSpot

var _shift: FoundryShift
## Something's moving that the next job needs: the tap, or the crane.
var _waiting := false
var _lamps: Array[StandardMaterial3D] = []
## The order board, written on both sides.
var _board: Array[Label3D] = []
var _great: FoundryLadle
var _great_stream: MeshInstance3D
var _great_time := 0.0


static func find(tree: SceneTree) -> FoundryFloor:
	return tree.get_first_node_in_group(GROUP) as FoundryFloor if tree else null


func _init() -> void:
	name = "FoundryFloor"


func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, -2.2))


func loading_line() -> String:
	return ["Hands are reminded that the floor is also hot.", "Days since last incident: see furnace.", "The apron's still warm from the last one."].pick_random()


func _ready() -> void:
	add_to_group(GROUP)
	_shift = FoundryShift.find(get_tree())
	_build_hall()
	_build_far_end()
	_build_doorway()
	_build_stations()
	_build_clutter()
	_build_lights()
	_add_people()
	add_child(FoundryCounter.new())
	FoundryKit.loop(self, "hall_loop", Vector3(0.0, 6.0, -30.0), 3.0, 120.0).unit_size = 14.0
	refresh()


# --- State -------------------------------------------------------------------------

## Puts the place as FoundryShift says it's been left. Quiet.
func refresh() -> void:
	var step := FoundryShift.step()
	var size: Vector3 = FoundryShift.order()["size"]
	pour.size = size
	stack.size = size
	stack.order = FoundryShift.order()
	stack.set_finished(FoundryShift.number("foundry_stacked"))
	ladle.transform = _hung_at(pour, PourGame.HANG) if step == FoundryShift.Step.POUR else _in_cradle()
	ladle.tilt = 0.0
	ladle.level = 0.92 if step in [FoundryShift.Step.SKIM, FoundryShift.Step.POUR] else 0.0
	_set_up()
	if step == FoundryShift.Step.SKIM:
		skim.lay_slag()
	if FoundryShift.flag("foundry_breaking"):
		breakout.start(false)
	_show_incident()
	_show_work()


## Tells each job how the ones before it went.
func _set_up() -> void:
	for job: Node in [blast, skim, pour, stack]:
		job.set("pace", FoundryShift.pace())
	skim.with_tally = FoundryShift.is_story() and FoundryShift.number("foundry_heat") == FoundryShift.HEATS - 1 and not FoundryShift.flag("foundry_tally")
	pour.melt = FoundryShift.grade("foundry_melt")
	pour.skim = FoundryShift.grade("foundry_skim")
	pour.lay_moulds()
	stack.count = maxi(FoundryShift.number("foundry_sound"), 1)


## The lamps over the stations, the prompts and the board.
func _show_work() -> void:
	var now := -1 if FoundryShift.flag("foundry_done") or FoundryShift.flag("foundry_breaking") else int(FoundryShift.step())
	for i in spots.size():
		spots[i].tag = "NEXT" if i == now else ""
		_lamps[i].emission_energy_multiplier = 5.0 if i == now else 0.15
	var order := FoundryShift.order()
	var chalked := "%s\n%s\n\nHEAT %d OF %d     STACKED %d     WANTED %d" % [order["name"], order["note"], mini(FoundryShift.number("foundry_heat") + 1, FoundryShift.HEATS), FoundryShift.HEATS, FoundryShift.number("foundry_stacked"), FoundryShift.QUOTA]
	for side in _board:
		side.text = chalked


func _show_incident() -> void:
	var down := FoundryShift.number("foundry_incident") == FoundryShift.Incident.FAINT
	if down and fainted == null:
		_add_fainted()


## Where the work is now (world space), for the quest's waypoint.
func work_position() -> Vector3:
	if FoundryShift.flag("foundry_paid"):
		return way_out.marker_position()
	if FoundryShift.flag("foundry_done"):
		return foreman.global_position + Vector3.UP * 1.5
	if FoundryShift.flag("foundry_breaking"):
		return breakout.marker_position()
	return spots[FoundryShift.step()].marker_position()


func _game(step: int) -> StationGame:
	return [blast, skim, pour, stack][step]


func _work(player: Node, station: int) -> void:
	if FoundryShift.flag("foundry_done"):
		player.emit_signal("message", "The shift's over. Kolvane has your pay" if FoundryShift.owes_word() else "You've done your two heats. Leave it for the next poor soul")
	elif FoundryShift.flag("foundry_breaking"):
		player.emit_signal("message", "Not with that all over the floor. The clay gun's by the furnace")
	elif station != FoundryShift.step():
		player.emit_signal("message", NOT_YET[FoundryShift.step()])
	elif _waiting:
		player.emit_signal("message", "The ladle's on its way. Stand from under it")
	else:
		_game(station).open(player as Node3D)


func _on_blasted(grade: float) -> void:
	_shift.blasted(grade)
	_waiting = true
	_show_work()
	ladle.heat = 1.0
	create_tween().tween_property(ladle, "level", 0.92, 2.6).set_delay(0.6)
	await blast.tap()
	skim.lay_slag()
	_waiting = false


func _on_skimmed(grade: float) -> void:
	_shift.skimmed(grade)
	_set_up()
	_show_work()
	skim.clear_slag()
	await _carry(_hung_at(pour, PourGame.HANG), 5.0)


func _on_poured(_grade: float) -> void:
	_shift.poured(pour.sound_ones())
	stack.count = maxi(FoundryShift.number("foundry_sound"), 1)
	_show_work()
	_show_incident()
	_start_breakout()
	create_tween().tween_property(ladle, "level", 0.0, 1.0)
	await _carry(_in_cradle(), 5.0)
	pour.lay_moulds()


func _on_stacked(_grade: float) -> void:
	_put_down_docket(stack.kept)
	_shift.stacked(stack.kept)
	stack._clear()
	stack.set_finished(FoundryShift.number("foundry_stacked"))
	_set_up()
	_show_work()
	_show_incident()
	_start_breakout()


## How this heat went, job by job. `stacked` is what the crane kept.
func _put_down_docket(stacked: int) -> void:
	var sound := FoundryShift.number("foundry_sound")
	var melted := FoundryShift.grade("foundry_melt")
	var skimmed := FoundryShift.grade("foundry_skim")
	FoundryCounter.find(get_tree()).show_docket(FoundryShift.number("foundry_heat") + 1, [
		[melted, "RAN LIKE WATER" if melted > 0.85 else ("RAN WELL ENOUGH" if melted >= 0.5 else "RAN THICK")],
		[skimmed, "NOT A SPECK" if skimmed > 0.97 else ("SOME SLAG LEFT" if skimmed >= 0.5 else "MOSTLY SLAG")],
		[float(sound) / PourGame.MOULDS, "%d OF %d SOUND" % [sound, PourGame.MOULDS]],
		[float(stacked) / maxf(sound, 1.0), "%d OF %d UP" % [stacked, sound]],
	])


func _start_breakout() -> void:
	if not FoundryShift.flag("foundry_breaking"):
		return
	breakout.start()
	foreman.call("say", "Number Two! Clay! Now!", 3.0)
	var horn := WorldSounds.emitter(self, 2.0, 6.0, 90.0)
	horn.stream = load("res://assets/audio/dagbore/klaxon.ogg")
	horn.finished.connect(horn.queue_free)
	horn.play()


func _on_breakout_stopped(in_time: bool) -> void:
	_shift.breakout_stopped(in_time)
	_show_work()


# --- The ladle -----------------------------------------------------------------------

func _in_cradle() -> Transform3D:
	return _hung_at(skim, Vector3(0.0, FoundryLadle.FLOOR_Y, 0.0))


func _hung_at(station: Node3D, spot: Vector3) -> Transform3D:
	return station.transform * Transform3D(Basis.IDENTITY, spot)


## The ladle goes up, over and down again.
func _carry(to: Transform3D, seconds: float) -> void:
	_waiting = true
	FoundryKit.play(self, "crane", ladle.position + Vector3.UP * 4.0, 2.0)
	const LIFT := 4.6
	var turned := to.basis.get_euler().y
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(ladle, "position:y", LIFT, seconds * 0.28)
	tween.tween_property(ladle, "position", Vector3(to.origin.x, LIFT, to.origin.z), seconds * 0.44)
	tween.parallel().tween_property(ladle, "rotation:y", ladle.rotation.y + angle_difference(ladle.rotation.y, turned), seconds * 0.44)
	tween.tween_property(ladle, "position:y", to.origin.y, seconds * 0.28)
	await tween.finished
	ladle.transform = to
	_waiting = false


# --- Stations ----------------------------------------------------------------------------

func _build_stations() -> void:
	ladle = FoundryLadle.new()
	add_child(ladle)
	blast = BlastGame.new()
	skim = SkimGame.new()
	pour = PourGame.new()
	stack = StackGame.new()
	skim.ladle = ladle
	pour.ladle = ladle
	for entry: Array in [[blast, FURNACE, PI / 2.0, _on_blasted], [skim, CRADLE, PI / 2.0, _on_skimmed], [pour, MOULDS, -PI / 2.0, _on_poured], [stack, CRANE, -PI / 2.0, _on_stacked]]:
		var game := entry[0] as StationGame
		game.position = entry[1]
		game.rotation.y = entry[2]
		game.finished.connect(entry[3])
		add_child(game)
	skim.tally_found.connect(func() -> void: _shift.tally_found())
	for i in STATIONS.size():
		_build_spot(i)
	breakout = Breakout.new()
	breakout.position = Vector3(0.35, 0.0, 3.75)
	breakout.stopped.connect(_on_breakout_stopped)
	blast.add_child(breakout)


## Where you stand to work station `i`, and the lamp hung over it.
func _build_spot(i: int) -> void:
	var game := _game(i)
	var spot := DagboreSpot.new()
	spot.name = "Station%d" % (i + 1)
	spot.verb = STATIONS[i][0]
	spot.label = STATIONS[i][1]
	spot.size = Vector3(2.0, 2.2, 2.0)
	spot.position = game.stand
	spot.marker = Vector3(0.0, 1.35, -0.8)
	spot.use = _work.bind(i)
	game.add_child(spot)
	spots.append(spot)
	var at := to_local(game.to_global(game.stand)) + Vector3(0.0, 4.5, 0.0)
	var lamp := MegablockKit.glow(DagboreEmblem.EMBER, 4.9 + i * 0.01).duplicate() as StandardMaterial3D
	_lamps.append(lamp)
	var batch := MeshBatch.new()
	var dark := MegablockKit.metal_panel(Color(0.16, 0.15, 0.145))
	batch.bevel_box(dark, Vector3(2.0, 0.6, 0.1), _at(at.x, at.y, at.z), 0.02, false)
	for x: float in [-0.8, 0.8]:
		batch.rod(dark, 0.018, at + Vector3(x, 0.3, 0.0), at + Vector3(x, 7.0, 0.0))
		batch.box(lamp, Vector3(0.18, 0.12, 0.16), _at(at.x + x * 1.05, at.y + 0.38, at.z), false)
	batch.build(self, "Sign%d" % i, false)
	for turn: float in [0.0, 180.0]:
		_sign(STATIONS[i][2], at + Vector3(0.0, 0.0, 0.06 if turn == 0.0 else -0.06), turn, 76)


# --- The hall ---------------------------------------------------------------------------------

func _build_hall() -> void:
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.metal_panel(Color(0.31, 0.27, 0.24))
	var rust := MegablockKit.rusted_metal()
	# In bays, so no one mesh takes more lamps than the web renderer allows.
	for i in int(DEPTH / BAY):
		var z := -BAY * (i + 0.5)
		var batch := MeshBatch.new()
		var foot := 0.0 if z > -WALK else -DROP
		batch.box(MegablockKit.concrete_floor(), Vector3(HALF * 2.0, 0.4, BAY), _at(0.0, foot - 0.2, z))
		for s: float in [-1.0, 1.0]:
			var tall := HEIGHT - foot
			batch.box(concrete, Vector3(0.4, tall, BAY), _at(s * (HALF + 0.2), foot + tall / 2.0, z))
			batch.box(steel, Vector3(0.9, tall, 0.7), _at(s * (HALF - 0.45), foot + tall / 2.0, z - BAY / 2.0 + 0.35), foot == 0.0)
			batch.rod(rust, 0.22, Vector3(s * (HALF - 0.5), 7.2, z - BAY / 2.0), Vector3(s * (HALF - 0.5), 7.2, z + BAY / 2.0))
			batch.rod(rust, 0.12, Vector3(s * (HALF - 0.4), 6.5, z - BAY / 2.0), Vector3(s * (HALF - 0.4), 6.5, z + BAY / 2.0))
		batch.build(self, "Bay%d" % i)
		var roof := MeshBatch.new()
		roof.box(concrete, Vector3(HALF * 2.0, 0.4, BAY), _at(0.0, HEIGHT + 0.2, z), false)
		roof.box(steel, Vector3(HALF * 2.0, 0.5, 0.4), _at(0.0, HEIGHT - 1.0, z), false)
		roof.box(steel, Vector3(HALF * 2.0, 0.3, 0.4), _at(0.0, HEIGHT - 2.8, z), false)
		for k in 9:
			var x := -HALF + 1.4 + k * 2.9
			roof.rod(steel, 0.08, Vector3(x - 1.4, HEIGHT - 2.7, z), Vector3(x, HEIGHT - 1.1, z))
			roof.rod(steel, 0.08, Vector3(x, HEIGHT - 1.1, z), Vector3(x + 1.4, HEIGHT - 2.7, z))
		roof.build(self, "Roof%d" % i, false)
	var ends := MeshBatch.new()
	ends.box(concrete, Vector3(HALF * 2.0 + 0.8, HEIGHT, 0.4), _at(0.0, HEIGHT / 2.0, 0.2))
	ends.box(concrete, Vector3(HALF * 2.0 + 0.8, HEIGHT + DROP, 0.4), _at(0.0, (HEIGHT - DROP) / 2.0, -DEPTH - 0.2), false)
	ends.box(concrete, Vector3(HALF * 2.0, DROP, 0.4), _at(0.0, -DROP / 2.0 - 0.1, -WALK + 0.1), false)
	# The beam the ladle runs along.
	ends.box(steel, Vector3(HALF * 2.0, 0.5, 0.5), _at(0.0, FoundryLadle.BEAM + 0.25, CRADLE.z), false)
	ends.box(MegablockKit.hazard_stripes(), Vector3(6.0, 0.3, 0.52), _at(0.0, FoundryLadle.BEAM + 0.25, CRADLE.z), false)
	# The way through, painted on the floor.
	var paint := MegablockKit.flat(Color(0.62, 0.42, 0.1), 0.85)
	for x: float in [-3.0, 3.0]:
		ends.box(paint, Vector3(0.12, 0.006, WALK - 7.0), _at(x, 0.004, -WALK / 2.0 - 1.5), false)
	# The rail at the end of the floor.
	for y: float in [0.55, 1.1]:
		ends.rod(rust, 0.04, Vector3(-HALF, y, -WALK + 0.5), Vector3(HALF, y, -WALK + 0.5))
	for k in 14:
		ends.rod(rust, 0.045, Vector3(-HALF + 1.0 + k * 1.85, 0.0, -WALK + 0.5), Vector3(-HALF + 1.0 + k * 1.85, 1.12, -WALK + 0.5))
	ends.box(MegablockKit.hazard_stripes(), Vector3(HALF * 2.0, 0.16, 0.05), _at(0.0, 0.1, -WALK + 0.5), false)
	ends.build(self, "Ends", false)
	Scenery.blocker(self, Vector3(HALF * 2.0, 6.0, 0.3), Vector3(0.0, 3.0, -WALK + 0.5))


## Past the rail: the big furnaces, the channel they run into, and a ladle
## the size of a flat pouring into it over and over.
func _build_far_end() -> void:
	var plate := MegablockKit.metal_panel(Color(0.3, 0.21, 0.16))
	var rust := MegablockKit.rusted_metal()
	for entry: Array in [[-8.0, -55.0, 3.7], [8.0, -55.0, 3.7], [0.0, -61.0, 4.0]]:
		var foot := Transform3D(Basis.IDENTITY, Vector3(entry[0], -DROP, entry[1]))
		var wide: float = entry[2]
		var batch := MeshBatch.new()
		FoundryKit.lathe(batch, plate, PackedVector2Array([Vector2(wide * 1.1, 0.0), Vector2(wide * 1.1, 5.0), Vector2(wide, 6.0), Vector2(wide * 1.15, 11.0), Vector2(wide * 0.7, 19.0), Vector2(wide * 0.7, HEIGHT + DROP)]), foot, 24)
		for y: float in [2.0, 6.0, 11.0, 15.0]:
			FoundryKit.hoop(batch, rust, wide * (1.13 if y < 12.0 else 0.95), 0.18, foot.translated_local(Vector3.UP * y), 24)
		# Peepholes, all the way round, and the taphole.
		for k in 16:
			var a := TAU * k / 16.0
			var out := Vector3(cos(a), 0.0, sin(a))
			batch.box(MegablockKit.glow(FoundryKit.HOT, 5.0), Vector3(0.45, 0.45, 0.3), foot * Transform3D(Basis.looking_at(out), out * wide * 1.06 + Vector3.UP * 8.0), false)
		batch.box(MegablockKit.glow(FoundryKit.HOT, 6.0), Vector3(1.1, 1.3, 0.4), foot * _at(0.0, 1.4, wide * 1.05), false)
		batch.build(self, "Great%d" % int(entry[0]), false)
	var river := FoundryKit.molten(0.86, Vector2(0.0, -0.8))
	var channel := MeshBatch.new()
	channel.box(river, Vector3(5.0, 0.1, 24.0), _at(0.0, -DROP + 0.12, -WALK - 12.5), false)
	channel.box(river, Vector3(16.0, 0.1, 2.4), _at(0.0, -DROP + 0.11, -50.0), false)
	for s: float in [-1.0, 1.0]:
		channel.box(MegablockKit.concrete(), Vector3(0.6, 0.7, 24.0), _at(s * 2.8, -DROP + 0.35, -WALK - 12.5), false)
	channel.build(self, "River", false)
	for z: float in [-38.0, -49.0]:
		var glow := OmniLight3D.new()
		glow.light_color = FoundryKit.HOT
		glow.light_energy = 7.0
		glow.omni_range = 22.0
		glow.position = Vector3(0.0, -DROP + 5.0, z)
		add_child(glow)
	const BIG := 2.7
	_great = FoundryLadle.new()
	_great.name = "GreatLadle"
	_great.scale = Vector3.ONE * BIG
	_great.position = Vector3(-3.2, 2.0, -43.0)
	# Its chains are drawn bigger too, so its beam's worked out to match.
	_great.beam = _great.position.y + 1.9 + (HEIGHT - 2.0 - _great.position.y - 1.9 * BIG) / BIG
	add_child(_great)
	_great.level = 0.9
	var stream := MeshBatch.new()
	stream.cylinder(FoundryKit.molten(1.0, Vector2(0.0, 5.0)), 0.3, 1.0, _at(0.0, -0.5, 0.0), false, false, 14)
	_great_stream = stream.build(self, "GreatStream", false)
	_great_stream.visible = false


func _process(delta: float) -> void:
	_great_time = fmod(_great_time + delta, 19.0)
	_great.tilt = smoothstep(4.0, 7.0, _great_time) * (1.0 - smoothstep(12.5, 15.0, _great_time)) * 0.9
	_great_stream.visible = _great.tilt > 0.42
	if _great_stream.visible:
		var from := _great.lip()
		_great_stream.position = from
		var flow := smoothstep(0.42, 0.8, _great.tilt)
		_great_stream.scale = Vector3(lerpf(0.2, 1.0, flow), from.y + DROP - 0.1, lerpf(0.2, 1.0, flow))


## The door back to the depot, and where hands clock on.
func _build_doorway() -> void:
	var steel := MegablockKit.metal_panel(Color(0.3, 0.3, 0.29))
	var batch := MeshBatch.new()
	batch.box(MegablockKit.metal_panel(Color(0.38, 0.27, 0.17)), Vector3(2.8, 3.2, 0.16), _at(0.0, 1.6, -0.08), false)
	for s: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(0.3, 3.5, 0.5), _at(s * 1.55, 1.75, -0.2), false)
	batch.box(steel, Vector3(3.4, 0.35, 0.5), _at(0.0, 3.4, -0.2), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(3.4, 0.2, 0.52), _at(0.0, 3.4, -0.2), false)
	# The order board, hung where you see it coming in.
	batch.bevel_box(MegablockKit.metal_panel(Color(0.12, 0.11, 0.105)), Vector3(6.4, 2.0, 0.14), _at(0.0, 6.0, -12.5), 0.04, false)
	for x: float in [-2.8, 2.8]:
		batch.rod(steel, 0.03, Vector3(x, 7.0, -12.5), Vector3(x, HEIGHT - 2.8, -12.5))
	batch.build(self, "Doorway")
	_sign("DAGBORE DEPOT 9", Vector3(0.0, 3.95, -0.03), 180.0, 70)
	for turn: float in [0.0, 180.0]:
		var side := _sign("", Vector3(0.0, 6.0, -12.42 if turn == 0.0 else -12.58), turn, 62)
		side.line_spacing = 4.0
		_board.append(side)
	way_out = DagboreSpot.new()
	way_out.name = "WayOut"
	way_out.verb = "Go back to"
	way_out.label = "Depot 9"
	way_out.size = Vector3(2.8, 2.4, 1.6)
	way_out.position = Vector3(0.0, 0.0, -0.8)
	way_out.use = func(player: Node) -> void: _shift.go_out(player)
	add_child(way_out)
	DagboreEmblem.relief(self, BULL, 1.15, 90.0)
	var bull := DagboreSpot.new()
	bull.name = "BrassBull"
	bull.verb = "Touch"
	bull.label = "Brass bull"
	bull.tag = "FOR LUCK"
	bull.size = Vector3(1.8, 2.4, 2.2)
	bull.position = Vector3(BULL.x + 1.0, 0.0, BULL.z)
	bull.marker = Vector3(-0.7, 1.9, 0.0)
	bull.use = func(player: Node) -> void:
		if not FoundryShift.flag("foundry_luck"):
			FoundryKit.play(self, "sizzle", BULL, 2.0)
		_shift.touch_bull(player)
	add_child(bull)


func _build_clutter() -> void:
	FurnitureKit.locker_bank(self, Vector3(HALF - 0.35, 0.0, -2.2), -90.0, 4, Color(0.42, 0.32, 0.2), 201)
	FurnitureKit.bench(self, Vector3(HALF - 1.6, 0.0, -2.4), 90.0, 2.4)
	FurnitureKit.steel_table(self, Vector3(4.6, 0.0, -2.0), 0.0, Vector2(1.6, 0.8))
	GrimeKit.model(self, "tool_cart", Vector3(-5.0, 0.0, -2.0), 70.0)
	GrimeKit.model(self, "metal_tool_chest", Vector3(-7.0, 0.0, -1.2), 0.0)
	MegablockKit.barrel(self, Vector3(-12.0, 0.0, -17.0), 20.0)
	MegablockKit.barrel(self, Vector3(-11.4, 0.0, -17.8), 80.0)
	MegablockKit.barrel(self, Vector3(-12.1, 0.0, -18.3), 50.0)
	# Scrap and coke for the furnace.
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for heap: Array in [[Vector3(-10.8, 0.0, -26.5), Color(0.06, 0.055, 0.055)], [Vector3(-7.0, 0.0, -28.4), Color(0.3, 0.18, 0.12)]]:
		var lumps: Array = []
		for k in 34:
			var out := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 1.7
			lumps.append([(heap[0] as Vector3) + Vector3(out.x, maxf(0.95 - out.length() * 0.6, 0.0), out.y), rng.randf_range(0.14, 0.34)])
		RockKit.boulders(self, "Heap", lumps, rng, MegablockKit.flat(heap[1], 0.8, 0.2))
		Scenery.blocker(self, Vector3(2.8, 1.4, 2.8), (heap[0] as Vector3) + Vector3.UP * 0.7)
	MegablockKit.decal(self, "oil", Vector3(1.4, 0.0, -14.0), Vector3(3.0, 0.0, 2.4), 25.0)
	MegablockKit.decal(self, "dirt", Vector3(-1.0, 0.0, -24.0), Vector3(6.0, 0.0, 5.0), 40.0)
	MegablockKit.decal(self, "dirt", Vector3(4.0, 0.0, -9.0), Vector3(5.0, 0.0, 4.0), 110.0)
	_sign("THE FIRE OF INDUSTRY WAITS FOR NO MAN", Vector3(0.0, 12.0, -0.03), 180.0, 120)
	_sign("HANDS LOST ON THIS LINE\nARE THE PROPERTY OF THIS LINE", Vector3(HALF - 0.03, 4.6, -12.0), -90.0, 60)


func _build_lights() -> void:
	for spot: Vector3 in [Vector3(-4.6, 0.0, -4.5), Vector3(5.0, 0.0, -4.5), Vector3(4.4, 0.0, -12.5), Vector3(-3.4, 0.0, -17.0), Vector3(4.6, 0.0, -20.5), Vector3(-4.6, 0.0, -25.0), Vector3(4.4, 0.0, -28.5)]:
		FurnitureKit.pendant_lamp(self, Vector3(spot.x, 9.4, spot.z), 3.0, Color(1.0, 0.74, 0.46), 7.0, 12.0)


# --- People -----------------------------------------------------------------------------------------

func _add_people() -> void:
	foreman = Npc.new()
	foreman.name = "Kolvane"
	foreman.npc_id = "kolvane"
	foreman.display_name = "Berta Kolvane"
	foreman.role = "Line foreman"
	foreman.dialogue_id = "foundry_boss"
	foreman.faction = "dagbore"
	foreman.anchored = true
	foreman.idle = "Idle_Arms_Crossed"
	foreman.voice = {"pitch": 128.0, "vowels": "aeo", "rasp": 0.6, "rate": 1.05}
	foreman.look = {
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short", "culturalibre_motorcycle_helmet"],
		"face": NpcCast.face_for({"seed": 3119, "race": "african", "age": 0.62}),
		"top": Color(0.5, 0.24, 0.12), "boots": Color(0.2, 0.16, 0.13), "hat": Color(0.95, 0.9, 0.82),
		"gear": [["apron", Color(0.34, 0.2, 0.12)]],
	}
	foreman.position = FOREMAN
	foreman.ready.connect(func() -> void: foreman.face(to_global(Vector3(0.0, 1.5, -3.0))), CONNECT_ONE_SHOT)
	add_child(foreman)
	_hand(0, Vector3(-4.6, 0.0, -28.0), Vector3(-7.0, 1.0, -28.4), 611, "Idle_Hands_On_Hips")
	_hand(1, Vector3(5.6, 0.0, -26.6), Vector3(8.6, 1.0, -26.0), 624, "Idle")
	_hand(2, Vector3(10.4, 0.0, -4.0), Vector3(8.0, 1.5, -4.8), 637, "Idle_Smoke")


func _hand(i: int, pos: Vector3, facing: Vector3, rng_seed: int, idle: String) -> Npc:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var person := Npc.new()
	person.name = "FoundryHand%d" % i
	person.npc_id = "foundry_hand_%d" % i
	person.display_name = "Hand"
	person.role = "Foundry hand"
	person.dialogue_id = "foundry_hand"
	person.anchored = true
	person.idle = idle
	person.position = pos
	person.look = NpcCast.random_look(rng)
	person.look["face"] = NpcCast.face_for({"seed": rng_seed, "age": rng.randf_range(0.2, 0.8)})
	person.look["outfit"] = ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"]
	person.look["gear"] = [["goggles", Color(0.5, 0.36, 0.18)], ["apron", Color(0.28, 0.18, 0.11)]]
	person.voice = {"pitch": rng.randf_range(92.0, 140.0), "vowels": "aeo", "rasp": 0.45, "rate": 1.0}
	person.ready.connect(func() -> void: person.face(to_global(facing)), CONNECT_ONE_SHOT)
	add_child(person)
	return person


## Somebody who's been on since yesterday.
func _add_fainted() -> void:
	fainted = _hand(3, FAINTED, Vector3(0.0, 1.0, -26.0), 650, "Idle")
	fainted.display_name = "Ysolde"
	fainted.dialogue_id = "foundry_faint"
	fainted.play_action("crouch")


# --- Helpers --------------------------------------------------------------------------------------------

static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


func _sign(text: String, pos: Vector3, rot_y_deg: float, font_size: int, color := Color(1.0, 0.78, 0.45)) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = MenuStyle.font(800)
	label.font_size = font_size
	label.pixel_size = 0.005
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)
	return label

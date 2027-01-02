class_name TunnelProps
extends Node3D
## The things in the service ways that do something, or that somebody's done
## something to: the kitchen hatches on Tile Street, the man in the refuse
## chute, the loose panel in the shrine's back wall, Nell's door on the Lines,
## the wheel on the north way in, and the Kings' tap on the boiler's main.
## refresh() puts each right from the flags (TunnelQuests lists them).

const KEY := "nells_key"
const TICKET := "wash_ticket"
const BODY := Vector3(1.55, 0.0, 29.9)
const PANEL := Vector3(26.9, 0.0, 25.4)
const NELLS_DOOR := Vector3(9.25, 0.0, 36.75)
const STEAM_WHEEL := Vector3(27.6, 0.0, 10.55)
const TAP := Vector3(41.85, 0.0, 44.1)
const JUNCTION := Vector3(41.55, 0.0, 18.6)
## Seconds between one knock from inside the wall and the next, at night.
const KNOCKING := Vector2(18.0, 40.0)

static var _whistle: AudioStreamWAV

var life: TunnelLife
var _body: Node3D
var _stash: Stash
var _panel: StaticBody3D
var _panel_off: Node3D
var _panel_shape: CollisionShape3D
var _panel_spot: DagboreSpot
var _door_spot: DagboreSpot
var _wheel_spot: DagboreSpot
var _tap_spot: DagboreSpot
var _junction_spot: DagboreSpot
var _sweat: SteamVent
var _knock: AudioStreamPlayer3D
var _knock_in := 12.0
var _look_in := 0.0
var _heard := false


func _ready() -> void:
	_hatches()
	_chute()
	_shrine_wall()
	_nells_door()
	_wheels()
	refresh.call_deferred()


static func _at(at: Vector3, turn := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at + Vector3.UP * TunnelLooks.Y)


func _spot(called: String, verb: String, label: String, at: Vector3, size: Vector3, marker: Vector3, use: Callable) -> DagboreSpot:
	var spot := DagboreSpot.new()
	spot.name = called
	spot.verb = verb
	spot.label = label
	spot.size = size
	spot.marker = marker
	spot.use = use
	spot.position = at + Vector3.UP * TunnelLooks.Y
	add_child(spot)
	return spot


func _tell(text: String) -> void:
	life.tell(text)


static func _able(spot: DagboreSpot, on: bool) -> void:
	spot.monitorable = on
	spot.collision_layer = 1 if on else 0
	spot.visible = on


## Whether the panel's in the way: not for whoever's working out where people can walk.
func solid(on: bool) -> void:
	_panel.position.y = TunnelLooks.Y if on else -500.0
	_panel.collision_layer = 1 if on and not _is_off() else 0


func _is_off() -> bool:
	return DialogueState.has_flag("tun_panel_off") and not DialogueState.has_flag("tun_wen_kept")


func refresh() -> void:
	var flag := DialogueState.has_flag
	_body.visible = not flag.call("tun_nell_settled")
	_stash.collision_layer = 1 if _body.visible else 0
	_stash.monitorable = _body.visible
	_panel.visible = not _is_off()
	_panel_off.visible = _is_off()
	_panel.collision_layer = 0 if _is_off() else 1
	_able(_panel_spot, not _is_off())
	_panel_spot.verb = "Take off" if flag.call("tun_knocked") and not flag.call("tun_wen_kept") else "Knock on"
	_able(_door_spot, not flag.call("tun_nell_door"))
	_able(_wheel_spot, not flag.call("tun_steam_shut"))
	_able(_tap_spot, not flag.call("tun_tap_done"))
	_able(_junction_spot, flag.call("tun_tap_found") and not flag.call("tun_tap_done"))
	var warm: bool = not (flag.call("tun_tap_shut") or flag.call("tun_tap_books"))
	_sweat.visible = warm
	_sweat.process_mode = Node.PROCESS_MODE_INHERIT if warm else Node.PROCESS_MODE_DISABLED


func _process(delta: float) -> void:
	if not life.is_awake():
		return
	var at := life.player_at()
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.5
		if DialogueState.has_flag("tun_coke_job") and not DialogueState.has_flag("tun_tap_found") and Rect2(39.5, 43.5, 6.0, 6.0).has_point(Vector2(at.x, at.z)):
			life.did("tun_tap_found")
			_tell("The sacking pipe comes down through the wall, and into their sauna. This is where everybody's heat goes.")
			refresh()
	var night := life.hour() >= 20.0 or life.hour() < 6.0
	var in_wall := not _is_off() and not DialogueState.has_flag("tun_wen_sold") and not DialogueState.has_flag("tun_wen_home")
	if not night or not in_wall or at.distance_to(PANEL + Vector3.UP * TunnelLooks.Y) > 16.0:
		return
	_knock_in -= delta
	if _knock_in <= 0.0:
		_knock_in = randf_range(KNOCKING.x, KNOCKING.y)
		_knock.play()
		if not _heard:
			_heard = true
			life.did("tun_ansel_told")
			_tell("Three knocks. They came from inside the shrine's wall.")


# --- Tile Street's hatches ---------------------------------------------------------------------------

func _hatches() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.4, 0.38, 0.34))
	var wood := Scenery.wood(Color(0.42, 0.3, 0.2))
	for k in 3:
		var x := 12.4 + k * 3.0
		var shut := k == 1
		# A hole knocked in the wall, squared off with whatever there was.
		batch.box(steel, Vector3(2.0, 0.98, 0.16), _at(Vector3(x, 0.49, 27.4)))
		batch.bevel_box(wood, Vector3(2.0, 0.07, 0.62), _at(Vector3(x, 1.01, 27.52)), 0.015)
		batch.box(steel, Vector3(2.0, 0.9, 0.16), _at(Vector3(x, 2.75, 27.4)))
		batch.box(MegablockKit.rusted_metal(), Vector3(2.15, 0.05, 0.85), Transform3D(Basis(Vector3.RIGHT, 0.22), Vector3(x, TunnelLooks.Y + 2.42, 27.95)), false)
		for s: float in [-0.95, 0.95]:
			batch.rod(FurnitureKit.black_iron(), 0.014, Vector3(x + s, TunnelLooks.Y + 2.62, 27.5), Vector3(x + s, TunnelLooks.Y + 2.34, 28.34))
		if shut:
			for n in 9:
				batch.box(MegablockKit.metal_panel(Color(0.34, 0.3, 0.26)), Vector3(1.94, 0.13, 0.03), _at(Vector3(x, 1.13 + n * 0.143, 27.42)), false)
			batch.add_solid(Vector3(2.0, 1.4, 0.1), _at(Vector3(x, 1.7, 27.42)))
			UnclaimedKit.words(self, "SHUT. ASK HIM WHY", Vector3(x, TunnelLooks.Y + 1.66, 27.44), 0.0, 0.17, Color(0.9, 0.84, 0.7))
			continue
		# Somebody's kitchen, and no room in it.
		batch.box(MegablockKit.flat(Color(0.36, 0.3, 0.2) if k == 0 else Color(0.22, 0.28, 0.24), 0.9), Vector3(1.7, 2.3, 0.03), _at(Vector3(x, 1.15, 25.58)), false)
		for shelf in 3:
			batch.box(wood, Vector3(1.6, 0.03, 0.2), _at(Vector3(x, 1.25 + shelf * 0.4, 25.7)), false)
			for n in 7:
				var tone: Color = [Color(0.5, 0.2, 0.12), Color(0.55, 0.5, 0.3), Color(0.2, 0.32, 0.3), Color(0.6, 0.58, 0.5)][(n * 3 + shelf + k) % 4]
				batch.cylinder(MegablockKit.flat(tone, 0.5), 0.05 + 0.012 * (n % 3), 0.15 + 0.05 * ((n + shelf) % 3), _at(Vector3(x - 0.68 + n * 0.225, 1.35 + shelf * 0.4, 25.7)), true)
		batch.cylinder(FurnitureKit.black_iron(), 0.21, 0.24, _at(Vector3(x - 0.55, 1.17, 27.45)), true)
		batch.cylinder(MegablockKit.flat(Color(0.5, 0.3, 0.12), 0.3), 0.19, 0.01, _at(Vector3(x - 0.55, 1.285, 27.45)), true)
		for n in 3:
			batch.cylinder(MegablockKit.flat(Color(0.62, 0.58, 0.48), 0.5), 0.08, 0.045 + n * 0.0, _at(Vector3(x + 0.55, 1.07 + n * 0.045, 27.55)), true)
		BoozerKit.lantern(self, Vector3(x + 0.72, TunnelLooks.Y + 2.05, 27.95), 0.36, Color(1.0, 0.5, 0.2) if k == 0 else Color(1.0, 0.3, 0.18))
		var light := OmniLight3D.new()
		light.name = "HatchLight"
		light.light_color = Color(1.0, 0.66, 0.34)
		light.light_energy = 1.3
		light.omni_range = 4.2
		light.position = Vector3(x, TunnelLooks.Y + 1.95, 26.9)
		add_child(light)
		UnclaimedKit.words(self, ["HOT BOWLS", "", "THINGS ON STICKS"][k], Vector3(x, TunnelLooks.Y + 2.78, 27.49), 0.0, 0.27 if k == 0 else 0.22, Color(0.95, 0.8, 0.5))
		var vent := SteamVent.new()
		vent.name = "PotSteam"
		vent.strength = 0.22
		vent.pulse = false
		vent.position = Vector3(x - 0.55, TunnelLooks.Y + 1.3, 27.45)
		add_child(vent)
	UnclaimedKit.words(self, "BETTER THAN DILYS", Vector3(18.4, TunnelLooks.Y + 0.62, 27.49), 0.0, 0.13, Color(0.9, 0.84, 0.7))
	UnclaimedKit.words(self, "?", Vector3(19.15, TunnelLooks.Y + 0.6, 27.49), 0.0, 0.24, Color(0.9, 0.5, 0.4))
	batch.build(self, "Hatches", true)


# --- The chute -----------------------------------------------------------------------------------------

func _chute() -> void:
	_body = Node3D.new()
	_body.name = "InTheChute"
	add_child(_body)
	var batch := MeshBatch.new()
	var cloth := FurnitureKit.cloth(Color(0.12, 0.11, 0.13))
	# He didn't fit. His legs are out, and the tail of a good coat.
	for s: float in [-0.13, 0.15]:
		var knee := BODY + Vector3(0.55, 1.18 + s * 0.2, s)
		var foot := BODY + Vector3(0.82, 0.68 + absf(s) * 0.4, s * 1.5)
		batch.rod(cloth, 0.085, BODY + Vector3(0.05, 1.12, s) + Vector3.UP * TunnelLooks.Y, knee + Vector3.UP * TunnelLooks.Y, true)
		batch.rod(cloth, 0.07, knee + Vector3.UP * TunnelLooks.Y, foot + Vector3.UP * TunnelLooks.Y, true)
		var shoe := Transform3D(Basis(Vector3.UP, 0.3 * signf(s)) * Basis(Vector3.BACK, -0.5), foot + Vector3(0.06, -0.05, 0.0) + Vector3.UP * TunnelLooks.Y)
		batch.bevel_box(MegablockKit.flat(Color(0.05, 0.035, 0.03), 0.15, 0.1), Vector3(0.29, 0.1, 0.11), shoe, 0.035, false)
	batch.box(FurnitureKit.cloth(Color(0.3, 0.24, 0.17)), Vector3(0.03, 0.7, 0.55), _at(BODY + Vector3(0.14, 0.72, -0.34), 4.0), false)
	batch.box(cloth, Vector3(0.1, 0.5, 0.6), _at(BODY + Vector3(0.08, 1.2, 0.0)), false)
	batch.build(_body, "Legs", false)
	_stash = Stash.new()
	_stash.name = "TheManInTheChute"
	_stash.label = "man in the chute"
	_stash.description = "He's been fed in head first and he's stuck at the coat. It's a very good coat. Good shoes, too, and the soles are hardly worn: he's somebody who made other people do the walking.\n\nThere's a burn on his cheek, pointed at one end, like the front of an iron. In the pockets there's a wash house ticket, and a key. Not his own key. Somebody's filed it by hand from a copy."
	_stash.contents = {TICKET: 1, KEY: 1, "imperial_kin": 14}
	_stash.position = BODY + Vector3(0.9, 0.0, 0.0) + Vector3.UP * TunnelLooks.Y
	_body.add_child(_stash)


# --- The shrine's back wall -------------------------------------------------------------------------------

func _shrine_wall() -> void:
	_panel = StaticBody3D.new()
	_panel.name = "Panel"
	_panel.position = PANEL + Vector3.UP * TunnelLooks.Y
	add_child(_panel)
	_panel_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.0, 2.4, 0.24)
	_panel_shape.shape = box
	_panel_shape.position.y = 1.2
	_panel.add_child(_panel_shape)
	var sheet := func(parent: Node3D, at: Transform3D) -> void:
		var batch := MeshBatch.new()
		batch.box(MegablockKit.metal_panel(Color(0.36, 0.3, 0.25)), Vector3(1.0, 2.4, 0.05), at, false)
		for x: float in [-0.43, 0.43]:
			for y: float in [-1.1, 0.0, 1.1]:
				batch.cylinder(FurnitureKit.bright_metal(), 0.02, 0.07, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, y, 0.0)), true)
		batch.build(parent, "Sheet", false)
	sheet.call(_panel, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, -0.13)))
	_panel_off = Node3D.new()
	_panel_off.name = "PanelOff"
	_panel_off.position = Vector3(28.4, TunnelLooks.Y, 25.0)
	add_child(_panel_off)
	sheet.call(_panel_off, Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0.0, 1.19, 0.0)))
	_panel_spot = _spot("LoosePanel", "Knock on", "loose panel", PANEL + Vector3(0.0, 0.0, -0.65), Vector3(1.0, 2.0, 0.9), Vector3(0.0, 1.0, 0.5), _use_panel)
	_knock = AudioStreamPlayer3D.new()
	_knock.name = "Knock"
	_knock.stream = Apartments.knock_sound()
	_knock.pitch_scale = 0.8
	_knock.unit_size = 5.0
	_knock.max_distance = 24.0
	_knock.position = PANEL + Vector3(0.0, 0.7, 0.3) + Vector3.UP * TunnelLooks.Y
	add_child(_knock)


func _use_panel(_who: Node) -> void:
	if DialogueState.has_flag("tun_wen_kept"):
		_knock.play()
		_tell(["(From inside the wall.) \"Mind the step.\"", "(From inside the wall.) \"Goodnight. God bless.\"", "(From inside the wall.) \"...Is there any more of that tea?\""].pick_random())
		return
	if not DialogueState.has_flag("tun_knocked"):
		_knock.play()
		get_tree().create_timer(2.2, false).timeout.connect(func() -> void:
			_knock.play()
			life.did("tun_knocked")
			refresh()
			_tell("You knock three times. Something knocks three times back."))
		return
	life.did("tun_panel_off")
	refresh()
	_tell("The screws are only pushed in. The panel comes away in your hands, and the dark behind it breathes in.")


# --- Nell's door, on the Lines -------------------------------------------------------------------------------

func _nells_door() -> void:
	var batch := MeshBatch.new()
	var at := _at(NELLS_DOOR, -90.0)
	var paint := PlantFittings.enamel(Color(0.3, 0.4, 0.42), 0.1, 0.6)
	batch.box(MegablockKit.metal_panel(Color(0.3, 0.29, 0.27)), Vector3(1.04, 2.14, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.07, 0.0)), false)
	batch.bevel_box(paint, Vector3(0.86, 2.0, 0.05), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.02, 0.035)), 0.012)
	for y: float in [0.55, 1.45]:
		batch.bevel_box(PlantFittings.enamel(Color(0.25, 0.34, 0.36), 0.1, 0.6), Vector3(0.62, 0.66, 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.062)), 0.01, false)
	batch.cylinder(FurnitureKit.bright_metal(), 0.03, 0.06, at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.34, 1.0, 0.09)), true)
	batch.box(MegablockKit.flat(Color(0.05, 0.04, 0.03)), Vector3(0.012, 0.035, 0.004), at * Transform3D(Basis.IDENTITY, Vector3(0.34, 0.9, 0.062)), false)
	# Somebody's leant on the bottom of it with a good shoe.
	batch.box(MegablockKit.flat(Color(0.1, 0.08, 0.07), 1.0), Vector3(0.1, 0.22, 0.003), at * Transform3D(Basis(Vector3.BACK, 0.25), Vector3(-0.1, 0.3, 0.075)), false)
	batch.build(self, "NellsDoor", false)
	UnclaimedKit.words(self, "N. ARKIN", at * Vector3(0.0, 1.9, 0.064), -90.0, 0.085, Color(0.85, 0.82, 0.7), UnclaimedKit.STENCIL)
	_door_spot = _spot("NellsDoor", "Try", "door with the footprint", NELLS_DOOR + Vector3(-0.55, 0.0, 0.0), Vector3(0.9, 2.0, 1.0), Vector3(0.4, 1.1, 0.0), _use_door)


func _use_door(who: Node) -> void:
	var bag := who.get("inventory") as Inventory
	if bag == null or bag.count(KEY) == 0:
		_tell("Locked. There's a shoe print at the bottom of it, a big one, with a smart heel.")
		return
	life.did("tun_nell_door")
	refresh()
	_tell("His key turns. One room, and a bed. A chair's lying broken by the door: it had been wedged under the handle. There's a flat iron on the floor, and the boards round it have been scrubbed white. A man's hat is on the peg.")


# --- Wheels -----------------------------------------------------------------------------------------------------

func _wheels() -> void:
	var batch := MeshBatch.new()
	batch.rod(MegablockKit.rusted_metal(), 0.07, _up(Vector3(24.0, 1.25, 10.68)), _up(Vector3(27.6, 1.25, 10.68)), true)
	batch.rod(MegablockKit.rusted_metal(), 0.07, _up(Vector3(27.6, 1.25, 10.68)), _up(Vector3(27.6, 3.1, 10.68)), true)
	batch.cylinder(PlantFittings.dark(), 0.11, 0.12, _at(Vector3(25.4, 1.25, 10.68)) * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO), true)
	TunnelLooks.wheel(batch, _at(Vector3(27.6, 1.25, 10.72)), 0.19)
	batch.build(self, "SteamWheelPipes", false)
	# On the Kings' side of the wall, and where it goes by the scribe's.
	TunnelLooks.wheel(batch, _at(Vector3(41.85, 1.35, 43.62)), 0.19)
	batch.rod(MegablockKit.metal_panel(Color(0.55, 0.34, 0.2)), 0.05, _up(Vector3(41.85, 2.62, 43.7)), _up(Vector3(41.85, 1.35, 43.62)), true)
	batch.build(self, "KingsTapPipes", false)
	batch.rod(MegablockKit.metal_panel(Color(0.55, 0.34, 0.2)), 0.05, _up(Vector3(41.85, 2.55, 18.6)), _up(Vector3(41.68, 1.3, 18.6)), true)
	TunnelLooks.wheel(batch, _at(Vector3(41.66, 1.3, 18.6), 90.0), 0.17)
	batch.build(self, "JunctionPipes", false)
	UnclaimedKit.words(self, "NOT THIS ONE", _up(Vector3(41.565, 1.72, 18.6)), 90.0, 0.13, Color(0.8, 0.7, 0.45))
	_wheel_spot = _spot("SteamWheel", "Close", "steam wheel", STEAM_WHEEL + Vector3(0.0, 0.0, 0.5), Vector3(1.0, 2.0, 0.9), Vector3(0.0, 1.25, -0.2), func(_who: Node) -> void:
		life.did("tun_steam_shut")
		refresh()
		_tell("It fights you, and then it gives. The steam dies away to a dribble. The north way's clear."))
	_tap_spot = _spot("KingsTap", "Look at", "Kings' tap", TAP, Vector3(1.0, 2.0, 1.0), Vector3(0.0, 1.35, -0.3), _use_tap)
	_junction_spot = _spot("Junction", "Swing over", "junction to 1-09", JUNCTION + Vector3(0.6, 0.0, 0.0), Vector3(1.0, 2.0, 1.0), Vector3(-0.4, 1.3, 0.0), func(_who: Node) -> void:
		life.did("tun_tap_scribe")
		_tap_done("You swing it over. Somewhere above you Scribe Prakk's radiator ticks, and goes cold. Everybody else's starts to knock.", {"heights_dwellers": 3}))
	_sweat = SteamVent.new()
	_sweat.name = "SweatSteam"
	_sweat.strength = 0.5
	_sweat.pulse = false
	_sweat.position = _up(Vector3(42.6, 1.3, 45.6))
	add_child(_sweat)


static func _up(at: Vector3) -> Vector3:
	return at + Vector3.UP * TunnelLooks.Y


func _use_tap(_who: Node) -> void:
	if not DialogueState.has_flag("tun_tap_found"):
		_tell("A wheel on a copper pipe. It's the warm one, from the Bilge. Somebody's written OURS on it.")
		return
	life.did("tun_tap_shut")
	_tap_done("You close it. The coil ticks, and the steam thins, and somebody through the wall says, \"Is it me, or...?\"", {"kronos_kings": -6, "heights_dwellers": 5})


func _tap_done(text: String, standing: Dictionary) -> void:
	life.did("tun_tap_done")
	var relations := life.player().get("relations") as Relations
	for id: String in standing:
		relations.change(id, standing[id])
	refresh()
	_tell(text)


# --- The night market's ----------------------------------------------------------------------------------------

## What's spread out in front of each of them, about the middle of it. +Z is where you stand.
static func stall(parent: Node3D, k: int) -> void:
	var batch := MeshBatch.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 700 + k
	var here := func(x: float, y: float, z: float, turn := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, y, z))
	if k > 0:
		batch.bevel_box(FurnitureKit.cloth([Color(0.3, 0.1, 0.08), Color(0.24, 0.3, 0.2), Color(0.2, 0.22, 0.26), Color(0.12, 0.2, 0.26), Color(0.22, 0.07, 0.12)][k]), Vector3(1.7, 0.025, 0.95), here.call(0.0, 0.02, 0.0, rng.randf_range(-4.0, 4.0)), 0.01, false)
	match k:
		0:
			# A door on two crates, a stove made of a drum, and a pot you could bath in.
			batch.bevel_box(Scenery.wood(Color(0.36, 0.26, 0.17)), Vector3(1.7, 0.06, 0.6), here.call(0.0, 0.78, 0.1), 0.01)
			for x: float in [-0.6, 0.6]:
				GrimeKit.model(parent, "wooden_crate_01", Vector3(x, 0.0, 0.1), 90.0 * x, 0.8, false)
			batch.cylinder(FurnitureKit.black_iron(), 0.27, 0.32, here.call(-0.35, 0.97, 0.05), true)
			batch.cylinder(MegablockKit.flat(Color(0.5, 0.26, 0.1), 0.25), 0.245, 0.01, here.call(-0.35, 1.13, 0.05), true)
			for n in 8:
				batch.cylinder(MegablockKit.flat(Color(0.6, 0.55, 0.45), 0.5), 0.075, 0.05, here.call(0.35 + 0.17 * (n % 3), 0.84 + 0.05 * (n / 3), 0.05 + 0.02 * (n % 2)), true)
		1:
			for n in 9:
				var boot: Transform3D = here.call(-0.68 + (n % 5) * 0.34, 0.03, -0.2 + 0.42 * (n / 5), rng.randf_range(-12.0, 12.0))
				var tone := Color(0.16, 0.1, 0.06).lightened(rng.randf() * 0.12)
				batch.bevel_box(MegablockKit.flat(tone, 0.45), Vector3(0.11, 0.1, 0.29), boot * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)), 0.03, false)
				batch.bevel_box(MegablockKit.flat(tone, 0.5), Vector3(0.115, 0.2, 0.13), boot * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, -0.08)), 0.03, false)
		2:
			for n in 11:
				var tool: Transform3D = here.call(-0.72 + n * 0.145, 0.05, rng.randf_range(-0.08, 0.08), rng.randf_range(-6.0, 6.0))
				batch.rod(Scenery.wood(Color(0.45, 0.3, 0.18)) if n % 3 else FurnitureKit.paint(Color(0.5, 0.1, 0.07)), 0.014, tool * Vector3(0.0, 0.0, 0.3), tool * Vector3(0.0, 0.0, -0.1), true)
				batch.bevel_box(FurnitureKit.gunmetal(), Vector3([0.1, 0.05, 0.13][n % 3], 0.035, [0.05, 0.16, 0.04][n % 3]), tool * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.14)), 0.008, false)
			GrimeKit.model(parent, "metal_tool_chest", Vector3(0.95, 0.0, -0.3), 30.0, 0.7, false)
		3:
			GrimeKit.model(parent, "vintage_suitcase", Vector3(-0.5, 0.0, -0.1), 10.0, 1.0, false)
			for n in 3:
				var dish: Transform3D = here.call(-0.05 + n * 0.34, 0.05, 0.05 * (n % 2))
				batch.cylinder(BoozerKit.clear_glass() if n else PlantFittings.zinc(), 0.13, 0.04, dish, true)
				for p in 26:
					var a := rng.randf() * TAU
					batch.cylinder(MegablockKit.flat([Color(0.7, 0.1, 0.08), Color(0.85, 0.84, 0.8), Color(0.15, 0.3, 0.6)][n], 0.35), 0.011, 0.01, dish * Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5)), Vector3(cos(a) * rng.randf() * 0.1, 0.025 + rng.randf() * 0.015, sin(a) * rng.randf() * 0.1)), true)
		4:
			# In rows, each on its own square.
			for row in 4:
				for n in 11:
					var key: Transform3D = here.call(-0.75 + n * 0.15, 0.036, -0.33 + row * 0.22)
					batch.box(FurnitureKit.cloth(Color(0.3, 0.05, 0.09)), Vector3(0.12, 0.004, 0.18), key, false)
					var brass := BoozerKit.brass() if (n + row) % 3 else FurnitureKit.bright_metal()
					FoundryKit.hoop(batch, brass, 0.019, 0.005, key * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.008, 0.045)), 10)
					batch.rod(brass, 0.005, key * Vector3(0.0, 0.008, 0.026), key * Vector3(0.0, 0.008, -0.05))
					batch.box(brass, Vector3(0.025, 0.005, 0.012), key * Transform3D(Basis.IDENTITY, Vector3(0.012, 0.008, -0.042)), false)
	# A lamp with a rag over it, so it only shows from close to.
	batch.cylinder(PlantFittings.dark(), 0.06, 0.05, here.call(0.82, 0.05, 0.3), true)
	batch.cylinder(MegablockKit.glow([Color(1.0, 0.55, 0.22), Color(1.0, 0.7, 0.4), Color(0.5, 0.9, 1.0), Color(0.6, 1.0, 0.7), Color(1.0, 0.7, 0.4)][k], 3.0), 0.045, 0.13, here.call(0.82, 0.14, 0.3), true)
	batch.cylinder(PlantFittings.dark(), 0.065, 0.03, here.call(0.82, 0.22, 0.3), true)
	batch.build(parent, "Goods", false)


## A porter's handcart, held out in front.
static func cart(k: int) -> Node3D:
	var cart_root := Node3D.new()
	cart_root.name = "Cart"
	var batch := MeshBatch.new()
	var wood := Scenery.wood(Color(0.4, 0.28, 0.17) if k == 1 else Color(0.3, 0.3, 0.28))
	var iron := FurnitureKit.black_iron()
	var here := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
	batch.bevel_box(wood, Vector3(0.72, 0.05, 1.05), here.call(0.0, 0.52, -1.15), 0.01, false)
	for s: float in [-1.0, 1.0]:
		batch.bevel_box(wood, Vector3(0.04, 0.26, 1.05), here.call(s * 0.35, 0.66, -1.15), 0.01, false)
		batch.rod(iron, 0.018, Vector3(s * 0.33, 0.55, -0.66), Vector3(s * 0.25, 0.98, -0.3))
		FoundryKit.hoop(batch, iron, 0.25, 0.022, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(s * 0.43, 0.27, -1.35)), 20)
		for n in 3:
			var a := n * PI / 3.0
			batch.rod(iron, 0.01, Vector3(s * 0.43, 0.27 + sin(a) * 0.25, -1.35 + cos(a) * 0.25), Vector3(s * 0.43, 0.27 - sin(a) * 0.25, -1.35 - cos(a) * 0.25))
		batch.rod(iron, 0.02, Vector3(s * 0.3, 0.5, -0.72), Vector3(s * 0.3, 0.06, -0.72))
	batch.rod(iron, 0.02, Vector3(-0.27, 0.98, -0.3), Vector3(0.27, 0.98, -0.3))
	batch.rod(iron, 0.02, Vector3(-0.45, 0.27, -1.35), Vector3(0.45, 0.27, -1.35))
	if k == 1:
		for spot: Array in [[0.0, 0.72, -1.3, 0.4], [-0.12, 0.7, -0.9, 0.34], [0.05, 1.08, -1.2, 0.3]]:
			var size: float = spot[3]
			batch.bevel_box(MegablockKit.flat(Color(0.45, 0.34, 0.2).darkened(size - 0.3), 0.95), Vector3(size * 1.3, size, size), here.call(spot[0], spot[1] + size * 0.05, spot[2]), 0.015, false)
	else:
		for spot: Array in [[-0.15, -1.4, 0.19], [0.14, -1.1, 0.21], [-0.1, -0.85, 0.17]]:
			batch.cylinder(FurnitureKit.cloth(Color(0.42, 0.36, 0.26)), spot[2], 0.42, here.call(spot[0], 0.76, spot[1]), true)
		for n in 4:
			batch.bevel_box(MegablockKit.flat(Color(0.9, 0.35, 0.05), 0.6), Vector3(0.004, 0.07, 0.28 - n * 0.04), here.call(0.374, 0.62 + n * 0.02, -0.85 - n * 0.2), 0.001, false)
	batch.build(cart_root, "Cart", false)
	return cart_root


## Two fingers in the mouth: up, and then up again.
static func whistle() -> AudioStreamWAV:
	if _whistle:
		return _whistle
	var rate := 22050
	var long := 1.5
	var data := PackedByteArray()
	data.resize(int(rate * long) * 2)
	var phase := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in int(rate * long):
		var t := float(i) / rate
		var second := t > 0.62
		var u := t - 0.62 if second else t
		var held := 0.8 if second else 0.45
		var pitch := lerpf(1500.0, 2350.0, smoothstep(0.0, 0.16, u)) if not second else lerpf(1750.0, 2900.0, smoothstep(0.0, 0.3, u))
		phase += TAU * (pitch + sin(t * 46.0) * 24.0) / rate
		var loud := smoothstep(0.0, 0.03, u) * (1.0 - smoothstep(held - 0.12, held, u))
		var value := (sin(phase) * 0.7 + sin(phase * 2.0) * 0.08 + rng.randf_range(-1.0, 1.0) * 0.09) * loud
		data.encode_s16(i * 2, int(clampf(value * 0.75, -1.0, 1.0) * 32767.0))
	_whistle = AudioStreamWAV.new()
	_whistle.format = AudioStreamWAV.FORMAT_16_BITS
	_whistle.mix_rate = rate
	_whistle.data = data
	return _whistle

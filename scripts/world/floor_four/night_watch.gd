class_name NightWatch
extends Node3D
## Runs the dark side of Floor 4 (FloorFour): what the night shift can hear,
## the gas (PlantGas), the machinery and what starting it does, and everything
## up here that's only there to frighten you.
##
## Starting the fan clears the gas, and the gas is all that's keeping the night
## shift going: they scream, and then they drop, one at a time (_end_them()).
## Where each one fell is saved with the floor (FloorFour.state).
##
## Every sound the player makes is a radius (the constants), handed to each
## of the shift (NightShift.hear()). Running machinery hides it (QUIET).
##
## What's been done is in flags, so it's saved with everything else:
##
##   four_asked        Nan Tallow's asked you to go (conversation)
##   four_run          you've been through the plate into the run
##   four_breaker_0-2  the switchroom's breakers, and four_light, all three
##   four_crank        the fan's hand crank, out of 4-31
##   four_air          the fan's running, and the gas is going
##   four_quiet        the last of them's dropped
##   four_pump         the water's on (nobody asked you to)
##   four_stair        you've been up to the door to Floor 5
##   four_weld_open    the bar's off the door in the west weld
##   four_watch        you've the clipboard off the chair in 4-31, and Emery
##                     Tallow's watch, which was clipped to it
##   four_done         you've told her (conversation)
##   four_seen_*       something that only happens once

signal changed

const GROUP := "night_watch"
## How far a noise carries, in metres in the open.
const CREEP := 1.7
const TREAD := 5.5
const SPRINT := 15.0
const LANDING := 9.0
const BLOW := 8.0
const SHOT := 46.0
const CLICK := 2.4
const BREAKER := 24.0
const CRANKING := 13.0
const TANNOY := 26.0
const RINGING := 15.0
const FAN := 60.0
## The player's noise is taken this often.
const EVERY := 0.25
## What's left of a noise next to running machinery, or through Wick's carpets.
const QUIET := 0.38
const CARPET := 0.22
const HOOT_GAP := Vector2(70.0, 115.0)
const HOOT_FOR := 7.0
const CALL_AGAIN := 18.0
const FAN_TIME := 13.0
## From the fan's first breath to the first scream; how long they all scream;
## and how long between one dropping and the next, at the start and by the end.
const TILL_SCREAMS := 2.4
const SCREAMING := 8.0
const DROP_GAP := Vector2(1.5, 3.4)
## Filters in the box by the hatch: enough to have this many.
const FILTERS := 4
## How near one has to be for your heart to go.
const AFRAID := 11.0
## The shift: [name, standing with its nose to the wall till the lights come
## on, jobs: [grid, x, z, which way they face]].
const SHIFT: Array = [
	["Warden", false, [["north", -31.0, 33.9, 0.0], ["north", -19.6, 39.9, 0.0], ["north", -30.4, 43.0, 180.0]]],
	["Line0", true, [["north", -33.4, 47.4, 0.0], ["north", -33.0, 33.9, 0.0], ["north", -24.6, 37.0, 180.0]]],
	["Line1", true, [["north", -32.2, 47.4, 0.0], ["north", -21.0, 33.9, 0.0]]],
	["Line2", true, [["north", -31.0, 47.4, 0.0], ["north", -28.4, 39.9, 0.0], ["north", -16.0, 46.0, 90.0]]],
	["Line3", true, [["north", -29.8, 47.4, 0.0], ["north", -19.0, 43.0, 180.0]]],
	["Line4", true, [["north", -28.6, 47.4, 0.0], ["north", -33.0, 43.0, 180.0], ["north", -30.0, 37.0, 180.0]]],
	["Walker", false, [["east", 18.4, 20.5, 0.0], ["east", -1.6, 20.5, 0.0], ["east", 11.6, 20.5, 0.0]]],
	["Fitter0", false, [["east", 0.4, 32.3, 180.0], ["east", 11.0, 30.5, 0.0], ["east", 13.6, 39.6, 180.0]]],
	["Fitter1", false, [["east", 5.4, 40.7, 0.0], ["east", -2.0, 37.4, 0.0], ["east", 6.4, 36.1, 180.0]]],
	["Orderly", false, [["south", 15.4, 28.9, 90.0], ["south", -3.9, 29.6, 0.0], ["south", 7.9, 29.6, 0.0]]],
	["Pumpman", false, [["west", 12.2, 29.8, 0.0], ["west", 17.9, 29.8, 0.0], ["west", 14.9, 35.9, 0.0]]],
]
## What each of them's turned into (MutantLook), and the ones that go on their backs.
const KINDS: Dictionary[String, String] = {
	"Warden": "bloat",
	"Line0": "reacher",
	"Line1": "crawler",
	"Line2": "reacher",
	"Line3": "crawler",
	"Line4": "bloat",
	"Walker": "crawler",
	"Fitter0": "reacher",
	"Fitter1": "crawler",
	"Orderly": "reacher",
	"Pumpman": "bloat",
	"Sleeper0": "crawler",
	"Sleeper1": "reacher",
	"Sleeper2": "crawler",
	"Sleeper3": "bloat",
}
const FLIPPED: Array[String] = ["Line3", "Fitter1", "Sleeper2"]
## The ones out of the beds, once you've taken the crank: outside the door.
const RISEN: Array = [
	["Sleeper0", [["south", -0.9, 28.3, 0.0], ["south", -4.0, 23.0, 180.0]]],
	["Sleeper1", [["south", 4.6, 28.3, 0.0], ["south", 7.0, 24.9, 180.0]]],
	["Sleeper2", [["south", 8.6, 28.9, -90.0], ["south", 11.4, 32.6, 0.0]]],
	["Sleeper3", [["south", 13.0, 28.9, -90.0], ["south", 15.4, 25.2, 180.0]]],
]
## Buttons, and where the voice comes out: [grid, x, z, turn, grid, x, z].
const CALLS: Array = [
	["north", -35.9, 31.1, "north", -17.4, 47.6],
	["east", 15.6, 27.6, "east", -4.4, 44.6],
	["south", 9.9, 26.6, "south", -4.9, 22.4],
	["west", 9.9, 24.0, "west", 19.8, 40.2],
]
## Somebody who isn't there: [flag, flag it needs, where you've to be (grid,
## area), where they are (grid, x, y, z), how near you can get].
const FIGURES: Array = [
	["four_seen_run", "four_run", "north", "Run", ["north", -20.6, 0.0, 49.4], 14.0],
	["four_seen_bridge", "four_crank", "south", "EntryE", ["east", 18.0, 0.0, 19.6], 9.0],
	["four_seen_air", "four_air", "east", "Air", ["east", 4.9, 0.0, 22.6], 8.0],
	["four_seen_top", "four_air", "east", "Stair5", ["east", -13.6, 2.0, 32.6], 5.5],
	["four_seen_last", "four_quiet", "west", "WaterFront", ["west", 3.0, 0.0, 19.8], 6.5],
]
const ALL_BREAKERS: Array[String] = ["four_breaker_0", "four_breaker_1", "four_breaker_2"]

var floor_four: FloorFour
var hatch: PlantDoor
var shift: Array[NightShift] = []
var figure: NightFigure

var _player: CharacterBody3D
var _map := RID()
var _region := RID()
var _listen_in := 0.0
var _was_on_floor := true
var _was_falling := 0.0
var _was_punching := false
var _torch_was := false
var _dark := 0.0
var _dread: AudioStreamPlayer
var _heart: AudioStreamPlayer
var _hoot_in := 45.0
var _knock_in := 6.0
var _call_wait := 0.0
var _fan_speed := 0.0
var _cranked := 0
var _cranking := 0.0
var gas: PlantGas
## Seconds since the fan caught, or -1; and who's still to drop, first first.
var _ending := -1.0
var _dying: Array[NightShift] = []
var _drop_in := 0.0
var _bodies: Dictionary = {}
var _seat_shown := false
var _watched := 0.0
var _showing := -1
var _phone: AudioStreamPlayer3D
var _phone_left := 0.0
var _phone_wait := 0.0
var _phone_tick := 0.0
var _switches: Dictionary[String, PlantSwitch] = {}
var _crank_model: Node3D
var _watch_model: Node3D
var _fan_sound: AudioStreamPlayer3D
var _gun_heard := false


static func find(tree: SceneTree) -> NightWatch:
	return tree.get_first_node_in_group(GROUP) as NightWatch if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(SaveGame.GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as CharacterBody3D
	_dread = _flat_loop("dread_loop", -9.0)
	_heart = _flat_loop("heart", -5.0)
	gas = PlantGas.new()
	gas.name = "Gas"
	gas.watch = self
	add_child(gas)
	_hatch()
	_filter_box()
	_breakers()
	_crank()
	_fan()
	_water()
	_top()
	_phone_line()
	_call_points()
	floor_four.gallery.door.opened.connect(func() -> void: _done("four_weld_open"))
	floor_four.gallery.door.refuses = func(player: Node) -> String:
		var local := floor_four.west.to_local((player as Node3D).global_position)
		if local.x < WestDeck.WELD_X and not has("four_weld_open"):
			return "There's a door in it, and no handle this side. The bar's on the other. Somebody's written LISTEN FIRST at ear height, and there's a shine on the plate where people have."
		return ""
	for k in SHIFT.size():
		var entry: Array = SHIFT[k]
		_enlist(entry[0], k, entry[2], entry[1] and not has("four_light"))
	if has("four_crank"):
		_raise_the_rows(false)
	figure = NightFigure.new()
	figure.name = "Figure"
	add_child(figure)
	if has("four_seen_school"):
		_turn_the_chairs()
	_set_the_lamps()
	if _player:
		_player.gun.fired.connect(_on_shot)


func _exit_tree() -> void:
	if _region.is_valid():
		NavigationServer3D.free_rid(_region)
	if _map.is_valid():
		NavigationServer3D.free_rid(_map)
	_region = RID()
	_map = RID()
	GameMusic.drown(get_tree(), 1.0)
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.set_gloom(0.0)


## One navigation mesh for the floor, once it's all in the tree.
func bake() -> void:
	var from := Vector3(-43.0, FourthFloor.FLOOR_Y - 0.5, -52.0)
	var to := Vector3(47.0, FourthFloor.FLOOR_Y + 2.6, 40.0)
	var mesh := NpcNavigation.bake_mesh(get_parent(), AABB(from, to - from), 0.45)
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, NpcNavigation.CELL_SIZE)
	NavigationServer3D.map_set_cell_height(_map, NpcNavigation.CELL_HEIGHT)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_map(_region, _map)
	NavigationServer3D.region_set_navigation_mesh(_region, mesh)


func nav_map() -> RID:
	return _map


static func has(flag: String) -> bool:
	return DialogueState.has_flag(flag)


func _done(flag: String) -> void:
	if not has(flag):
		DialogueState.set_flag(flag)
		changed.emit()


func _tell(text: String) -> void:
	if _player:
		_player.message.emit(text)


func grid(called: String) -> RoomGrid:
	return {"north": floor_four.north, "east": floor_four.east, "south": floor_four.south, "west": floor_four.west}[called]


## A spot in one of the grids, in the world.
func at(called: String, x: float, z: float, y := 0.0) -> Vector3:
	return grid(called).to_global(Vector3(x, y, z))


## Which area of a grid `who` is stood in, or "".
func area_of(called: String, who: Vector3) -> String:
	var q := grid(called)
	var local := q.to_local(who)
	if local.y < -1.0 or local.y > 5.0:
		return ""
	for i in q.areas.size():
		if q.rect(i).has_point(Vector2(local.x, local.z)):
			return q.areas[i][0]
	return ""


## The Boyz' side of the weld.
func is_boyz_side(who: Vector3) -> bool:
	var north := floor_four.north.to_local(who)
	var west := floor_four.west.to_local(who)
	# In the lift, between floors (PassengerLift), is neither.
	if absf(north.x) > 120.0 or absf(north.z) > 120.0:
		return true
	if north.z > FourthFloor.EDGE_Z - 1.0:
		return north.x > NorthDeck.WELD_X and north.z < 45.4
	return west.z > FourthFloor.EDGE_Z - 1.0 and west.x < WestDeck.WELD_X


# --- Every frame ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_torch_clicks()
	_listen_in -= delta
	_watch_their_feet()
	if _listen_in <= 0.0:
		_listen_in = EVERY
		_hear_the_player()
		_switches["filters"].label = "Take filters" if has("four_asked") and not has("four_air") else ""
	var here := _player.global_position
	var dark := not is_boyz_side(here)
	_darken((0.72 if has("four_quiet") else 1.0) if dark else 0.3, delta)
	_pulse(delta, dark)
	_call_wait = maxf(_call_wait - delta, 0.0)
	_turn_the_fan(delta)
	_end_them(delta)
	_ring(delta)
	_haunt(delta)
	_sit(delta)
	if dark:
		if has("four_run") and not has("four_air"):
			_hoot_in -= delta
			if _hoot_in <= 0.0:
				hoot()
		if area_of("north", here) in ["Run", "Niche"]:
			_done("four_run")
		_see_to_the_school(here)
	if not has("four_air"):
		_knocks(delta, here)


## A noise, at a place: whoever can hear it does.
func noise(where: Vector3, reach: float) -> void:
	if area_of("south", where) == "Wick":
		reach *= CARPET
	for one in shift:
		one.hear(where, reach)


## How much of a noise is left where one of them's stood: machinery running.
func quiet_at(where: Vector3) -> float:
	if has("four_air") and area_of("east", where) in ["Air", "Plenum"]:
		return QUIET
	if has("four_light") and area_of("north", where) == "Light":
		return 0.6
	if has("four_pump") and area_of("west", where) in ["Water", "WaterFront"]:
		return QUIET
	return 1.0


func _hear_the_player() -> void:
	if _player.stats.dead or _player.input_locked or not _player.is_on_floor():
		return
	var pace := Vector2(_player.velocity.x, _player.velocity.z).length()
	if pace < 0.35:
		return
	var reach := CREEP if _player.is_crouching() else SPRINT if pace > 3.2 else TREAD
	noise(_player.global_position, reach)


## Landings, and blows.
func _watch_their_feet() -> void:
	var down := _player.is_on_floor()
	if down and not _was_on_floor and _was_falling < -3.0:
		noise(_player.global_position, LANDING)
	_was_on_floor = down
	_was_falling = _player.velocity.y
	var punching: bool = _player.is_punching()
	if punching and not _was_punching:
		noise(_player.global_position, BLOW)
	_was_punching = punching


func _torch_clicks() -> void:
	if _player.flashlight.is_on != _torch_was:
		_torch_was = _player.flashlight.is_on
		noise(_player.global_position, CLICK)


func _on_shot(_id: String) -> void:
	noise(_player.global_position, SHOT)
	if not _gun_heard and not is_boyz_side(_player.global_position):
		_gun_heard = true
		_tell("It goes round the whole floor and comes back. Then, everywhere, the tapping stops.")


func _darken(to: float, delta: float) -> void:
	var before := _dark
	_dark = move_toward(_dark, to, delta * 0.55)
	if not is_equal_approx(before, _dark):
		var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
		if atmosphere:
			atmosphere.set_gloom(_dark)
		GameMusic.drown(get_tree(), lerpf(1.0, 0.0, clampf((_dark - 0.3) / 0.5, 0.0, 1.0)))
	_dread.volume_db = linear_to_db(maxf((_dark - 0.3) / 0.7, 0.0001)) - 9.0


## Your heart, as loud as the nearest of them's close.
func _pulse(delta: float, dark: bool) -> void:
	var fear := 0.0
	if dark:
		for one in shift:
			if one.is_up() and one.state != NightShift.State.STILL:
				var near := 1.0 - one.global_position.distance_to(_player.global_position) / AFRAID
				fear = maxf(fear, near + (0.45 if one.is_engaged() and near > -1.0 else 0.0))
	var goal := linear_to_db(maxf(clampf(fear, 0.0, 1.0), 0.0005)) - 3.0
	_heart.volume_db = move_toward(_heart.volume_db, goal, delta * (40.0 if goal > _heart.volume_db else 16.0))
	_heart.pitch_scale = lerpf(0.9, 1.45, clampf(fear, 0.0, 1.0))


func _flat_loop(called: String, volume_db: float) -> AudioStreamPlayer:
	var stream := PlantKit.sound(called).duplicate() as AudioStreamOggVorbis
	stream.loop = true
	var player := AudioStreamPlayer.new()
	player.name = called.to_pascal_case()
	player.stream = stream
	player.bus = &"Ambience"
	player.volume_db = -80.0 if volume_db < 0.0 else volume_db
	add_child(player)
	player.play()
	return player


# --- The shift --------------------------------------------------------------------------

func _enlist(called: String, number: int, jobs: Array, still: bool, dozing := false) -> NightShift:
	var one := NightShift.new()
	one.name = called
	one.number = number
	one.kind = KINDS.get(called, "reacher")
	one.flipped = called in FLIPPED
	one.asleep = still
	one.dozing = dozing
	one.ground = nav_map
	one.quiet_at = quiet_at
	for job: Array in jobs:
		var q := grid(job[0])
		one.jobs.append([at(job[0], job[1], job[2]), (q.global_basis * Vector3.BACK.rotated(Vector3.UP, deg_to_rad(job[3]))).normalized()])
	add_child(one)
	# Already at it somewhere, not all at the start of their round.
	if not still:
		one.start_at(number % jobs.size())
	else:
		one.start_at(0)
	shift.append(one)
	return one


## Everything that was under those blankets.
func _raise_the_rows(just_now: bool) -> void:
	floor_four.south.asleep.visible = false
	floor_four.south.risen.visible = true
	for k in RISEN.size():
		var entry: Array = RISEN[k]
		var one := _enlist(entry[0], 20 + k, entry[1], just_now, just_now)
		if just_now:
			one.reset_physics_interpolation()


## Hooter: everybody stops, with their hands by their sides.
func hoot() -> void:
	_hoot_in = randf_range(HOOT_GAP.x, HOOT_GAP.y)
	PlantKit.once(self, "hooter", Vector3(0.0, FourthFloor.FLOOR_Y + 3.0, 0.0), 2.0, 45.0)
	for one in shift:
		one.halt(HOOT_FOR)


# --- The machinery ------------------------------------------------------------------------

func _hatch() -> void:
	hatch = PlantDoor.new()
	hatch.name = "Hatch"
	hatch.label = "Go through"
	hatch.self_closing = true
	hatch.position = NorthDeck.HATCH + Vector3(0.0, 0.0, 0.3)
	hatch.refuses = func(_by: Node) -> String:
		if has("four_asked"):
			return "" if has("four_air") or PlantGas.owns_mask(_player) else "Peg puts an arm across it. \"Where's your face? No mask, no door. There's a spare in the box, there. And take filters.\""
		return "Somebody's sat with their back against it, and they're not moving. \"Not without Nan Tallow says so. She's in 4-03, by the dials.\""
	floor_four.north.add_child(hatch)
	hatch.shut.connect(func() -> void:
		if not is_boyz_side(_player.global_position) and not has("four_seen_bar"):
			_done("four_seen_bar")
			_tell("Peg, through the steel: \"That's the bar down. Knock when you want in. Knock QUIET.\""))


## Peg's box of filters by the hatch, with a mask in it if you've lost yours.
func _filter_box() -> void:
	var spot := PlantSwitch.make(floor_four.north, "FilterBox", NorthDeck.FILTER_BOX, "", "Filters", Vector3(1.2, 1.8, 1.2))
	spot.marker_height = 1.1
	_switches["filters"] = spot
	spot.used.connect(func(_by: Node) -> void:
		var bag := _player.get("inventory") as Inventory
		var got := 0
		if not PlantGas.owns_mask(_player):
			got += bag.add(PlantGas.MASK, 1)
		var short := FILTERS - bag.count(PlantGas.FILTER)
		if short > 0:
			got += bag.add(PlantGas.FILTER, short)
		if got > 0:
			PlantKit.once(self, "filter_change", spot.global_position + Vector3.UP, -6.0, 4.0)
		_tell("You've %d filters. Peg counts them out loud anyway." % bag.count(PlantGas.FILTER) if got > 0 else "You've all the filters Peg'll let you have at once." if short <= 0 else "There's no room in your bag."))


func _breakers() -> void:
	for k in Switchroom.BREAKERS.size():
		var turn := Basis(Vector3.UP, deg_to_rad(Switchroom.BREAKER_TURNS[k]))
		var spot := PlantSwitch.make(floor_four.north, "Breaker%d" % k, Switchroom.BREAKERS[k] + turn * Vector3(0.0, 0.0, 0.6), "Throw the breaker", ["Incomer", "Lower block", "Plant deck"][k], Vector3(1.5, 2.2, 1.5))
		if has(ALL_BREAKERS[k]):
			spot.label = ""
		spot.used.connect(_throw.bind(k, spot))


func _throw(_by: Node, k: int, spot: PlantSwitch) -> void:
	spot.label = ""
	DialogueState.set_flag(ALL_BREAKERS[k])
	PlantKit.once(self, "breaker", spot.global_position + Vector3.UP, 4.0, 12.0, 1.0 - 0.06 * k)
	noise(spot.global_position, BREAKER)
	var left := ALL_BREAKERS.filter(func(flag: String) -> bool: return not has(flag)).size()
	if left > 0:
		_tell(["", "It goes over with a bang you feel in your teeth. One more.", "It goes over with a bang you feel in your teeth. Two more. Somewhere near, the tapping's stopped."][left])
	else:
		_lights_up()
	changed.emit()


## Bank by bank, from the far end, and then you can see what you've been in with.
func _lights_up() -> void:
	DialogueState.set_flag("four_light")
	PlantKit.once(self, "lights_up", at("north", -25.6, 39.4, 4.0), 2.0, 20.0)
	var banks: Array[PlantLamp] = []
	for node in get_tree().get_nodes_in_group("plant_light"):
		if area_of("north", (node as Node3D).global_position) == "Light":
			banks.append(node)
	banks.sort_custom(func(a: PlantLamp, b: PlantLamp) -> bool: return a.global_position.z > b.global_position.z)
	var wait := 0.7
	for lamp in banks:
		get_tree().create_timer(wait, false).timeout.connect(lamp.switch.bind(true))
		wait += 0.42
	get_tree().create_timer(wait + 0.3, false).timeout.connect(func() -> void:
		if is_inside_tree():
			PlantLamp.switch_all(get_tree(), "light", true)
			PlantKit.once(self, "sting_1", _player.global_position + Vector3.UP * 2.0, -3.0, 20.0))
	# They don't turn round. Then they do.
	get_tree().create_timer(wait + 3.6, false).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		for one in shift:
			if String(one.name).begins_with("Line"):
				one.wake())


func _set_the_lamps() -> void:
	PlantLamp.switch_all(get_tree(), "light", has("four_light"))
	PlantLamp.switch_all(get_tree(), "air", has("four_air"))
	PlantLamp.switch_all(get_tree(), "water", has("four_pump"))


## The hand crank in 4-31, on its two nails.
func _crank() -> void:
	var south := floor_four.south
	_crank_model = Node3D.new()
	_crank_model.name = "HandCrank"
	_crank_model.position = SouthDeck.CRANK + Vector3(0.0, 1.55, 1.3)
	south.add_child(_crank_model)
	var batch := MeshBatch.new()
	var steel := FurnitureKit.bright_metal()
	batch.rod(steel, 0.028, Vector3(-0.25, 0.0, 0.0), Vector3(0.2, 0.0, 0.0), true)
	batch.rod(steel, 0.024, Vector3(0.2, 0.0, 0.0), Vector3(0.2, -0.28, 0.0), true)
	batch.rod(FurnitureKit.paint(Color(0.55, 0.1, 0.06)), 0.032, Vector3(0.2, -0.28, 0.0), Vector3(0.38, -0.28, 0.0), true)
	batch.build(_crank_model, "Mesh", false)
	_crank_model.visible = not has("four_crank")
	var spot := PlantSwitch.make(south, "CrankHook", SouthDeck.CRANK, "Take the hand crank" if not has("four_crank") else "", "Fan, number one", Vector3(1.4, 2.2, 1.6))
	spot.used.connect(func(_by: Node) -> void:
		spot.label = ""
		_crank_model.visible = false
		_done("four_crank")
		PlantKit.once(self, "sting_2", _player.global_position + Vector3.UP * 1.5, -10.0, 8.0)
		_tell("The crank for the big fan. Behind you, out in the corridor, blankets slide off beds. Then hands on the floor. A lot of hands.")
		_raise_the_rows(true))
	# What's left on his chair, once he isn't in it.
	_watch_model = Node3D.new()
	_watch_model.name = "Clipboard"
	_watch_model.position = SouthDeck.FOREMAN + Vector3(0.0, 0.49, 0.1)
	_watch_model.rotation.y = 0.3
	south.add_child(_watch_model)
	var left_there := MeshBatch.new()
	left_there.box_at(FurnitureKit.paint(Color(0.1, 0.1, 0.11)), Vector3(0.24, 0.008, 0.33), Vector3.ZERO, false)
	left_there.box_at(MegablockKit.flat(Color(0.86, 0.86, 0.82)), Vector3(0.21, 0.004, 0.29), Vector3(0.0, 0.006, 0.01), false)
	for k in 9:
		left_there.box_at(MegablockKit.flat(Color(0.1, 0.1, 0.14)), Vector3(0.1 + 0.07 * sin(k * 2.3) * sin(k * 2.3), 0.001, 0.006), Vector3(-0.015, 0.0085, -0.09 + k * 0.024), false)
	left_there.box_at(steel, Vector3(0.1, 0.014, 0.03), Vector3(0.0, 0.01, -0.15), false)
	# The watch, in a bag with a tag on.
	left_there.cylinder(steel, 0.02, 0.01, Transform3D(Basis.IDENTITY, Vector3(0.05, 0.016, 0.06)), true, false, 16)
	left_there.box_at(FurnitureKit.vinyl(Color(0.16, 0.1, 0.06)), Vector3(0.018, 0.005, 0.16), Vector3(0.05, 0.012, 0.06), false)
	left_there.box_at(MegablockKit.flat(Color(0.75, 0.6, 0.1)), Vector3(0.05, 0.002, 0.03), Vector3(-0.03, 0.01, 0.13), false)
	left_there.build(_watch_model, "Mesh", false)
	var pick := PlantSwitch.make(south, "WatchBench", SouthDeck.FOREMAN + Vector3(0.0, 0.0, -0.3), "", "On the chair", Vector3(1.2, 1.6, 1.4))
	pick.marker_height = 0.75
	pick.used.connect(func(_by: Node) -> void:
		pick.label = ""
		_watch_model.visible = false
		_done("four_watch")
		_tell("\"DAY 3. Exposed 41. Dead in bed 11. Ambulant 15. Removed for study 15. Sight lost in all, hearing remarkable. They do not tire. CLIENT WILL BE PLEASED.\" No name, no firm. Clipped to it, in a bag with a tag on, a wristwatch: E.T., stopped at ten past four."))
	_switches["watch"] = pick
	_watch_model.visible = false


func _fan() -> void:
	var east := floor_four.east
	var spot := PlantSwitch.make(east, "FanCrank", EastDeck.CRANK + Vector3(0.0, 0.0, -0.5), "Turn the fan over", "Fan, number one", Vector3(1.6, 2.2, 1.6))
	if has("four_air"):
		spot.label = ""
		_start_running()
	spot.used.connect(_turn_over.bind(spot))
	_switches["fan"] = spot


## Three goes round by hand, and then the button. Everybody hears all of it.
func _turn_over(_by: Node, spot: PlantSwitch) -> void:
	if not has("four_light"):
		_tell("Dead. There's nothing getting this far from the switchroom.")
		return
	if not has("four_crank"):
		_tell("There's a square shaft where a handle goes, and no handle. A brass tag on a chain: HAND CRANK. RETURN TO 4-31.")
		return
	if _cranking > 0.0:
		return
	if _cranked < 3:
		_cranked += 1
		_cranking = 1.5
		_fan_speed = maxf(_fan_speed, 0.5 + _cranked * 0.35)
		PlantKit.once(self, "fan_crank", spot.global_position + Vector3.UP, 2.0, 9.0, 0.9 + 0.08 * _cranked)
		noise(spot.global_position, CRANKING)
		if _cranked == 3:
			spot.label = "Start the fan"
			_tell("She's over the stiff bit. The button's lit. It'll be LOUD.")
		return
	spot.label = ""
	_cranking = FAN_TIME
	PlantKit.once(self, "fan_start", at("east", EastDeck.FAN.x, EastDeck.FAN.z, 3.0), 4.0, 22.0)
	_tell("The belt slaps, slips, and catches. Every one of them heard that. Hold out till she's up to speed.")
	for k in 4:
		get_tree().create_timer(0.4 + k * 2.6, false).timeout.connect(func() -> void:
			if is_inside_tree():
				noise(_player.global_position if k > 0 else spot.global_position, FAN if k == 0 else 20.0))


func _turn_the_fan(delta: float) -> void:
	if _cranking > 0.0:
		_cranking -= delta
		if _cranked == 3 and _switches["fan"].label == "" and not has("four_air"):
			_fan_speed = move_toward(_fan_speed, 11.0, delta * 0.9)
			if _cranking <= 0.0:
				_done("four_air")
				_start_running()
				PlantLamp.switch_all(get_tree(), "air", true)
				gas.clear()
				_ending = 0.0
				_tell("She's up. The belt bites, the whole hall leans on you, and the yellow starts to go out of the air.")
	elif not has("four_air"):
		_fan_speed = move_toward(_fan_speed, 0.0, delta * 0.3)
	if _fan_speed > 0.0:
		floor_four.east.rotor.rotate_object_local(Vector3.BACK, _fan_speed * delta)


func _start_running() -> void:
	_fan_speed = 11.0
	_fan_sound = PlantKit.loop(floor_four.east, "fan_loop", EastDeck.FAN + Vector3(0.0, 3.0, -1.0), 2.0, 11.0, 60.0)
	_fan_sound.play()


func _water() -> void:
	var west := floor_four.west
	var spot := PlantSwitch.make(west, "Pumps", WestDeck.PUMP, "Start the pumps", "Water, lower block", Vector3(2.0, 2.2, 1.8))
	if has("four_pump"):
		spot.label = ""
		PlantKit.loop(west, "pump_loop", Vector3(14.9, 1.2, 32.0), 0.0, 7.0, 34.0).play()
	spot.used.connect(func(_by: Node) -> void:
		if not has("four_light"):
			_tell("The starter's dead. It wants the switchroom.")
			return
		spot.label = ""
		_done("four_pump")
		PlantLamp.switch_all(get_tree(), "water", true)
		PlantKit.once(self, "breaker", spot.global_position + Vector3.UP, 0.0, 9.0)
		noise(spot.global_position, 20.0)
		PlantKit.loop(west, "pump_loop", Vector3(14.9, 1.2, 32.0), 0.0, 7.0, 34.0).play()
		_player.karma.record("Started the pumps on the plant deck, and nobody asked you to", 8)
		_tell("The pipes shake themselves like a dog. Two floors down, a tap somebody left on starts running. In the tank, something stops knocking."))


## The door at the top of the stair.
func _top() -> void:
	var spot := PlantSwitch.make(floor_four.east, "TopDoor", EastDeck.TOP + Vector3(0.0, 0.0, 0.3), "Try the wheel", "Floor 5", Vector3(2.4, 2.2, 1.6))
	spot.used.connect(func(_by: Node) -> void:
		if not has("four_air"):
			return
		if not has("four_stair"):
			_done("four_stair")
			PlantKit.once(self, "knock", spot.global_position + Vector3(0.0, 1.4, 0.0), 3.0, 8.0, 0.85)
			_tell("It gives half an inch, and then it's turned back, gently, from the other side. Somebody up there's got hold of it. They knock. Three, and a gap, and one.")
		else:
			PlantKit.once(self, "knock", spot.global_position + Vector3(0.0, 1.4, 0.0), -4.0, 6.0, 0.8)
			_tell("Held shut from the Floor 5 side. Whoever's got it isn't letting go tonight."))


# --- The end of them ------------------------------------------------------------------------

## The gas goes, and they can't be without it: first they all scream, and then
## they drop, one by one, the furthest first, and the nearest last of all.
func _end_them(delta: float) -> void:
	if _ending < 0.0:
		return
	var before := _ending
	_ending += delta
	if before < TILL_SCREAMS and _ending >= TILL_SCREAMS:
		for one in shift:
			get_tree().create_timer(randf() * 1.1, false).timeout.connect(one.agonise)
		PlantKit.once(self, "far_howl", Vector3(0.0, FourthFloor.FLOOR_Y + 3.0, 0.0), 5.0, 45.0)
		PlantKit.once(self, "sting_2", _player.global_position + Vector3.UP * 2.0, -4.0, 20.0)
		_tell("They scream. All of them, all over the deck, at once.")
		_dying = shift.duplicate()
		_dying.sort_custom(func(a: NightShift, b: NightShift) -> bool: return a.global_position.distance_squared_to(_player.global_position) > b.global_position.distance_squared_to(_player.global_position))
		_drop_in = SCREAMING
	if _ending < TILL_SCREAMS:
		return
	_drop_in -= delta
	if _drop_in > 0.0:
		return
	if not _dying.is_empty():
		var one: NightShift = _dying.pop_front()
		one.expire()
		var gone := 1.0 - float(_dying.size()) / shift.size()
		_drop_in = lerpf(DROP_GAP.x, DROP_GAP.y, gone * gone) * randf_range(0.8, 1.2)
		if _dying.size() == 1:
			_drop_in += 2.5
			_tell("One left. It's stopped screaming. It's trying to say something.")
		elif _dying.is_empty():
			_drop_in = 4.5
		return
	_ending = -1.0
	_done("four_quiet")
	_tell("And then there's only the fan. They were fitters, and stokers, and somebody's husband. Nan Tallow ought to hear it from you.")


func save_key() -> String:
	return "night_watch"


## Where they all fell. (Leave while they're dying, and they'll have died.)
func save_state() -> Dictionary:
	if not has("four_air"):
		return {}
	var lie := {}
	for one in shift:
		if one.state == NightShift.State.DEAD:
			lie[String(one.name)] = one.save_body()
	return {"bodies": lie}


func load_state(saved: Dictionary) -> void:
	_bodies = saved.get("bodies", {})


## Dead where they dropped. After FloorFour's put everything back.
func lay_them_out() -> void:
	if not has("four_air") or _ending >= 0.0:
		return
	DialogueState.set_flag("four_quiet")
	for one in shift:
		one.lie_dead(_bodies.get(String(one.name), {}))


# --- The telephone, and the buttons ---------------------------------------------------------

func _phone_line() -> void:
	var at_wall := Vector3(-24.1, 0.0, Switchroom.PHONE.z)
	_phone = PlantKit.loop(floor_four.north, "phone_ring", at_wall + Vector3.UP * 1.5, 1.0, 7.0, 45.0)
	_phone.bus = &"SFX"
	var spot := PlantSwitch.make(floor_four.north, "Phone", at_wall + Vector3(0.3, 0.0, 0.0), "", "Internal line", Vector3(1.4, 2.2, 1.6))
	_switches["phone"] = spot
	spot.used.connect(func(_by: Node) -> void:
		_hang_up()
		_done("four_seen_phone")
		PlantKit.once(self, "phone_voice", spot.global_position + Vector3.UP * 1.5, 3.0, 4.0)
		_tell("A voice, quite polite, a long way down the wire. \"Is that one of ours?\" A page turns. \"No. Masked. It came in from the other side.\" Then, not into the phone: \"It's in the fuse store. Let it run.\""))


func _ring(delta: float) -> void:
	if not has("four_light") or has("four_seen_phone") or has("four_air"):
		return
	if _phone_left > 0.0:
		_phone_left -= delta
		_phone_tick -= delta
		if _phone_tick <= 0.0:
			_phone_tick = 2.8
			noise(_phone.global_position, RINGING)
		if _phone_left <= 0.0:
			_hang_up()
		return
	_phone_wait -= delta
	if _phone_wait <= 0.0 and area_of("north", _player.global_position) == "FuseStore":
		_phone_left = 26.0
		_phone_tick = 1.5
		_phone.play()
		_switches["phone"].label = "Answer it"


func _hang_up() -> void:
	_phone.stop()
	_phone_left = 0.0
	_phone_wait = 50.0
	_switches["phone"].label = ""


func _call_points() -> void:
	for k in CALLS.size():
		var call_at: Array = CALLS[k]
		var q := grid(call_at[0])
		var spot := PlantSwitch.make(q, "CallPoint%d" % k, Vector3(call_at[1], 0.0, call_at[2]), "Press the call button", "Tannoy", Vector3(1.3, 2.2, 1.3))
		# A red button on a post.
		var batch := MeshBatch.new()
		var post := Vector3(call_at[1], 0.0, call_at[2])
		batch.rod(FurnitureKit.black_iron(), 0.035, post, post + Vector3.UP * 1.1)
		batch.bevel_box(FurnitureKit.paint(Color(0.5, 0.42, 0.1)), Vector3(0.2, 0.26, 0.14), Transform3D(Basis.IDENTITY, post + Vector3.UP * 1.2), 0.02, false)
		batch.cylinder(MegablockKit.glow(Color(0.9, 0.08, 0.04), 1.4), 0.045, 0.17, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), post + Vector3.UP * 1.2), true, false, 14)
		batch.build(q, "CallPost%d" % k, false)
		var speaker := at(call_at[3], call_at[4], call_at[5], 2.4)
		spot.used.connect(func(_by: Node) -> void:
			if _call_wait > 0.0:
				_tell("It clicks. It wants a moment.")
				return
			_call_wait = CALL_AGAIN
			_tell("A click. Then, in a few seconds, from the far end, a voice that's been dead three nights starts reading out the shift.")
			get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
				if is_inside_tree():
					PlantKit.once(self, "tannoy", speaker, 4.0, 14.0))
			for n in 3:
				get_tree().create_timer(3.0 + n * 1.9, false).timeout.connect(func() -> void:
					if is_inside_tree():
						noise(speaker - Vector3.UP * 2.4, TANNOY)))


# --- Things that aren't there -----------------------------------------------------------------

func _haunt(delta: float) -> void:
	if _showing == -2:
		return  # The foreman's got it, in his chair.
	var here := _player.global_position
	if _showing >= 0:
		var entry: Array = FIGURES[_showing]
		var gap := figure.global_position.distance_to(here)
		_watched = _watched + delta if figure.is_watched() else maxf(_watched - delta * 0.5, 0.0)
		if gap < float(entry[5]) or _watched > 2.2:
			_gone(entry[0], gap)
		elif gap > 55.0:
			figure.vanish()
			_showing = -1
		return
	for k in FIGURES.size():
		var entry: Array = FIGURES[k]
		if has(entry[0]) or not has(entry[1]) or area_of(entry[2], here) != entry[3]:
			continue
		var spot: Array = entry[4]
		var stands := at(spot[0], spot[1], spot[3], spot[2])
		if stands.distance_to(here) < float(entry[5]) + 3.0:
			continue
		figure.show_at(stands, here)
		_watched = 0.0
		_showing = k
		return


## The light goes, and when it comes back there's nobody there.
func _gone(flag: String, gap: float) -> void:
	_done(flag)
	_showing = -1
	_player.flashlight.spook(1.1)
	PlantKit.once(self, "sting_%d" % (1 + FIGURES.size() % 3) if gap > 9.0 else "sting_3", figure.global_position + Vector3.UP * 1.5, -2.0, 16.0)
	get_tree().create_timer(0.45, false).timeout.connect(func() -> void:
		if is_inside_tree():
			figure.vanish())


## Emery Tallow's in his chair till you've got his crank and looked away.
func _sit(_delta: float) -> void:
	if has("four_watch") or has("four_seen_seat"):
		if has("four_seen_seat") and not has("four_watch") and _switches["watch"].label == "":
			_switches["watch"].label = "Read the clipboard"
			_watch_model.visible = true
		return
	var near := area_of("south", _player.global_position) in ["Rows", "Foreman"]
	if near and not _seat_shown and _showing == -1:
		_seat_shown = true
		_showing = -2
		figure.show_at(at("south", SouthDeck.FOREMAN.x, SouthDeck.FOREMAN.z, 0.0), at("south", 1.4, 28.0), true)
	elif not near and _seat_shown:
		_seat_shown = false
		_showing = -1
		figure.vanish()
	if _seat_shown and has("four_crank") and not figure.is_watched():
		figure.vanish()
		_seat_shown = false
		_showing = -1
		_done("four_seen_seat")
		PlantKit.once(self, "drag", at("south", SouthDeck.FOREMAN.x, SouthDeck.FOREMAN.z, 0.3), -12.0, 4.0, 1.5)


## All the little chairs face the board. Then you go in to see Wick.
func _see_to_the_school(here: Vector3) -> void:
	if has("four_seen_school"):
		return
	var area := area_of("south", here)
	if area == "School":
		set_meta("in_school", true)
	elif area == "Wick" and has_meta("in_school") and floor_four.south.to_local(here).z > 32.6:
		_done("four_seen_school")
		_turn_the_chairs()
		PlantKit.once(self, "drag", at("south", -11.6, 26.0, 0.4), -8.0, 5.0, 1.7)


func _turn_the_chairs() -> void:
	for chair in floor_four.south.chairs:
		var way := Vector3(-13.6, 0.0, 30.4) - chair.position
		chair.rotation.y = atan2(way.x, way.z)


## On the weld, from the far side of it; and in the tank.
func _knocks(delta: float, here: Vector3) -> void:
	_knock_in -= delta
	if _knock_in > 0.0:
		return
	_knock_in = 1.0
	var north := floor_four.north.to_local(here)
	var west := floor_four.west.to_local(here)
	if is_boyz_side(here):
		var spot := Vector3.INF
		if north.z < 22.0 and north.z > 17.0 and north.x < NorthDeck.WELD_X + 6.0:
			spot = at("north", NorthDeck.WELD_X - 0.4, 19.6, 1.3)
		elif west.z < 22.0 and west.x > WestDeck.WELD_X - 6.0:
			spot = at("west", WestDeck.WELD_X + 0.4, 19.0, 1.3)
		if spot != Vector3.INF:
			_knock_in = randf_range(24.0, 50.0)
			PlantKit.once(self, "knock", spot, 1.0, 7.0, randf_range(0.9, 1.05))
			if not has("four_seen_knock"):
				_done("four_seen_knock")
				_tell("Three, and a gap, and one. From the other side. It's very polite.")
	elif area_of("west", here) == "Water" and not has("four_pump"):
		_knock_in = randf_range(9.0, 17.0)
		PlantKit.once(self, "knock", at("west", 14.9, 38.0, 1.4), 0.0, 7.0, 0.62)

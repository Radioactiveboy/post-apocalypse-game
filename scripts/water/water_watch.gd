class_name WaterWatch
extends Node3D
## What guards Nigori Mizu (NigoriMizu) through curfew: Shimizu, asleep in his
## bunk, and cords strung across the back room at shin height with wooden
## clappers on them (naruko, what you'd keep birds off rice with). Jump them.
## Catch one and he stirs; the third time he wakes, sees who it is, and
## turns the hose on you till you've gone. The hose winds up before it fires
## at where you're standing, so keep moving; and it's nothing at all if
## you've shut the main (WaterStopcock).
##
## Sits at the shop's origin. The shop says when it's on (set_watch()).

signal woken

enum Phase { OFF, ASLEEP, AWAKE }

## Rattles it takes to wake him.
const WAKES_AT := 3
const STIRS: Array[Array] = [
	["Mmf. Unagi. Stop that.", "...hrm? ...two Kin... no refunds..."],
	["Who's there? ...Pipes. It's the pipes.", "If that's rats, I've a cat. I haven't, but I could."],
]
const WOKEN: Array[String] = ["THIEF! In my WATER!", "I KNEW it wasn't the pipes!"]
const DRY: Array[String] = ["Where's my pressure? What have you DONE to my PRESSURE?"]
const HOSING: Array[String] = ["OUT! Out, out, OUT!", "Have a WASH, you burglar!", "That's straight off the hot side!", "And there's more where that came from! I don't even know WHERE it comes from!"]
## The cords, along the floor (x, z to x, z): each way round the tub has one,
## between the first by the door and the last before the shelves.
const CORDS: Array[Vector4] = [
	Vector4(-1.2, 4.55, -1.2, 8.45),
	Vector4(0.3, 4.55, 0.3, 6.0),
	Vector4(0.3, 7.8, 0.3, 8.45),
	Vector4(1.35, 4.55, 1.3, 8.45),
]
const CORD_Y := 0.3
## Feet above this are over it.
const JUMP_CLEAR := 0.26
const FOOT := 0.2
const NOZZLE := Vector3(1.0, 1.35, 4.95)
const HOSE_EVERY := 2.4
const WIND_UP := 0.75
const HOSE_TIME := 0.7
const HOSE_WIDTH := 0.75
const HOSE_DAMAGE := 11.0

var shop: NigoriMizu
var stopcock: WaterStopcock
var phase := Phase.OFF
## Where counts as in the back room, in this node's space.
var room := AABB()
var rattles := 0
var is_shut := false

var _touching: Array[bool] = []
var _cords: Array[Node3D] = []
var _player: Node3D
var _next_jet := 0.0
var _aim := Vector3.INF
var _jet: WaterJet
var _jet_left := 0.0
var _jet_at := Vector3.ZERO
## He's put a light on.
var _lamp: OmniLight3D


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	var string := MegablockKit.flat(Color(0.78, 0.7, 0.48), 0.9)
	for cord in CORDS:
		_touching.append(false)
		var from := Vector3(cord.x, CORD_Y, cord.y)
		var to := Vector3(cord.z, CORD_Y, cord.w)
		var line := Node3D.new()
		line.name = "Cord"
		line.position = Vector3(0.0, CORD_Y, 0.0)
		add_child(line, true)
		_cords.append(line)
		var batch := MeshBatch.new()
		batch.rod(string, 0.009, from - line.position, to - line.position)
		var count := maxi(roundi(from.distance_to(to) / 0.42), 2)
		for i in count:
			var at := from.lerp(to, (i + 0.5) / count) - line.position
			batch.box(BoozerKit.wood(Color(1.1, 0.95, 0.75)), Vector3(0.02, 0.13, 0.09), Transform3D(Basis.IDENTITY, at + Vector3(0.0, -0.08, 0.0)), false)
			for side: float in [-1.0, 1.0]:
				batch.rod(string, 0.013, at + Vector3(side * 0.024, -0.13, -0.04), at + Vector3(side * 0.024, -0.13, 0.04), true)
		batch.build(line, "Clappers", false)
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(1.6, 3.0, 5.8)
	_lamp.light_color = Color(1.0, 0.82, 0.6)
	_lamp.light_energy = 2.6
	_lamp.omni_range = 7.0
	add_child(_lamp)
	_jet = WaterJet.new()
	_jet.visible = false
	add_child(_jet)
	_apply()


# --- What the shop tells it ---------------------------------------------------------

## On for curfew, or off once he's up.
func set_watch(on: bool) -> void:
	if on and phase == Phase.OFF:
		phase = Phase.ASLEEP
		rattles = 0
	elif not on:
		phase = Phase.OFF
		is_shut = false
	_apply()


## You've paid up: he puts the hose down.
func calm_down() -> void:
	_next_jet = INF
	_aim = Vector3.INF


func shut_main() -> void:
	is_shut = true
	_stop_jet()


func rattle(cord: int) -> void:
	WaterSounds.play(_cords[cord], "clappers_%d" % randi_range(1, 2), 0.0, 24.0).position = Vector3((CORDS[cord].x + CORDS[cord].z) / 2.0, 0.0, (CORDS[cord].y + CORDS[cord].w) / 2.0)
	var swing := _cords[cord].create_tween()
	for k in 5:
		swing.tween_property(_cords[cord], "position:x", 0.05 * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k / 5.0), 0.07)
	swing.tween_property(_cords[cord], "position:x", 0.0, 0.07)
	if phase != Phase.ASLEEP:
		return
	rattles += 1
	if rattles >= WAKES_AT:
		wake()
	else:
		_player.emit_signal("message", "From the bunk: \"%s\"" % STIRS[rattles - 1].pick_random())


func wake() -> void:
	if phase != Phase.ASLEEP:
		return
	phase = Phase.AWAKE
	_next_jet = 1.6
	_apply()
	woken.emit()
	CombatText.say(shop.keeper, (DRY if is_shut else WOKEN).pick_random())


# --- Saving -------------------------------------------------------------------------

func save_key() -> String:
	return "water_watch"


func save_state() -> Dictionary:
	if phase == Phase.OFF or (rattles == 0 and not is_shut):
		return {}
	return {"phase": phase, "rattles": rattles, "shut": is_shut}


func load_state(state: Dictionary) -> void:
	phase = state.get("phase", Phase.ASLEEP)
	rattles = state.get("rattles", 0)
	is_shut = state.get("shut", false)
	if phase == Phase.AWAKE:
		_next_jet = 2.0
		shop.keeper_in(true)
		shop._sleeper.visible = false
	_apply()


# --- Running ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if _jet_left > 0.0:
		_jet_left -= delta
		if _jet_left <= 0.0:
			_stop_jet()
	if _player == null:
		_player = shop.find_player()
		if _player == null:
			return
	if phase == Phase.OFF:
		if _jet_left <= 0.0:
			set_physics_process(false)
		return
	var at := to_local(_player.global_position)
	var here: bool = room.has_point(at) and not _player.get("stats").dead
	for i in CORDS.size():
		var cord := CORDS[i]
		var feet := Vector2(at.x, at.z)
		var near := Geometry2D.get_closest_point_to_segment(feet, Vector2(cord.x, cord.y), Vector2(cord.z, cord.w)).distance_to(feet)
		if not here or near > FOOT * 1.8:
			_touching[i] = false
		elif near < FOOT and at.y < JUMP_CLEAR and not _touching[i]:
			_touching[i] = true
			rattle(i)
	if phase == Phase.AWAKE and here and not is_shut and not _player.get("input_locked"):
		_work_hose(delta, at)


## Winds up at where you are, then lets go at where you were.
func _work_hose(delta: float, at: Vector3) -> void:
	_next_jet -= delta
	if _next_jet <= WIND_UP and _aim == Vector3.INF:
		_aim = Vector3(at.x, 0.9, at.z)
		shop.keeper.face(_player.global_position)
		WaterSounds.play(self, "pipe_gurgle", -4.0, 18.0).position = NOZZLE
	if _next_jet <= 0.0:
		_next_jet = HOSE_EVERY
		_spray(_aim)
		_aim = Vector3.INF
		if randf() < 0.5:
			CombatText.say(shop.keeper, HOSING.pick_random())
		if Vector2(at.x - _jet_at.x, at.z - _jet_at.z).length() < HOSE_WIDTH:
			_soak(_player, HOSE_DAMAGE)


func _spray(at: Vector3) -> void:
	_jet_at = at
	_jet.aim(NOZZLE, at)
	_jet.visible = true
	_jet_left = HOSE_TIME
	set_physics_process(true)
	WaterSounds.play(self, "hose_blast", 0.0, 24.0).position = at


func _stop_jet() -> void:
	_jet_left = 0.0
	_jet.visible = false


func _soak(who: Node3D, damage: float) -> void:
	var away := who.global_position - to_global(NOZZLE)
	who.call("take_hit", maxf(damage, 0.0), self, Vector3(away.x, 0.0, away.z).normalized())


## Over the counter, at somebody who's asked for it.
func hose(who: Node3D, damage: float) -> void:
	_spray(to_local(who.global_position) + Vector3.UP * 1.1)
	_soak(who, damage)


func _apply() -> void:
	set_physics_process(phase != Phase.OFF)
	_lamp.visible = phase == Phase.AWAKE
	for cord in _cords:
		cord.visible = phase != Phase.OFF
	if stopcock:
		stopcock.set_deferred("monitorable", phase != Phase.OFF)
	if phase == Phase.OFF:
		_stop_jet()
		_aim = Vector3.INF

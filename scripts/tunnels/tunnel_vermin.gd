class_name TunnelVermin
extends Node3D
## The rest of what lives in the service ways: rats that run for it along the
## foot of a wall as you come up, lamps that go out one after another down a
## whole corridor and come back, and a joint on the north way in that blows
## steam across your path until somebody closes the wheel.

## Hole to hole, along a wall.
const RUNS: Array = [
	[Vector2(3.0, 32.1), Vector2(16.2, 32.1)], [Vector2(29.75, 19.0), Vector2(29.75, 9.0)], [Vector2(22.6, 39.05), Vector2(33.1, 39.05)],
	[Vector2(8.0, 43.65), Vector2(24.0, 43.65)], [Vector2(34.4, 35.1), Vector2(44.8, 35.1)], [Vector2(6.75, 33.0), Vector2(6.75, 42.0)], [Vector2(41.75, 29.0), Vector2(41.75, 14.0)],
]
const SCARE := 4.6
const SPEED := 5.5
## Corridors whose lamps go, in order along them.
const ROWS: Array[String] = ["TileStreet", "Flues"]
const BLACKOUT := Vector2(70.0, 160.0)
const STEAM_AT := Vector3(25.4, 1.25, 10.75)
const STEAM_ON := 2.6
const STEAM_OFF := 2.4
const STEAM_HURTS := 9.0

var life: TunnelLife
var _rats: Array[Node3D] = []
var _run: Array[float] = []
var _back_in: Array[float] = []
var _scurry: AudioStreamPlayer3D
var _out_in := 40.0
var _row: Array[Light3D] = []
var _step := 0
var _step_in := 0.0
var _steam: SteamVent
var _jet: CPUParticles3D
var _puff := 0.0
var _burnt := 0.0


func _ready() -> void:
	for k in RUNS.size():
		var rat := Node3D.new()
		rat.name = "Rat%d" % k
		add_child(rat)
		GrimeKit.model(rat, "street_rat", Vector3.ZERO, 180.0, 1.0, false)
		_rats.append(rat)
		_run.append(0.0)
		_back_in.append(0.0)
		_sit(k)
	_scurry = AudioStreamPlayer3D.new()
	_scurry.name = "Scurry"
	_scurry.stream = load("res://assets/audio/sfx/sub_rat_scurry.ogg")
	_scurry.pitch_scale = 1.5
	_scurry.volume_db = -10.0
	_scurry.max_distance = 14.0
	add_child(_scurry)
	_out_in = randf_range(25.0, 60.0)
	_steam = SteamVent.new()
	_steam.name = "Burst"
	_steam.direction = Vector3(0.0, 0.1, 1.0)
	_steam.strength = 1.5
	_steam.pulse = false
	_steam.position = STEAM_AT + Vector3.UP * TunnelLooks.Y
	add_child(_steam)


## Whatever's off goes back on, for when nobody's looking.
func settle() -> void:
	for lamp in _row:
		lamp.visible = true
	_row = []


func _ends(k: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for end: Vector2 in RUNS[k]:
		out.append(Vector3(end.x, TunnelLooks.Y + 0.02, end.y))
	return out


## Somewhere in the first half of its run, minding its own business.
func _sit(k: int) -> void:
	var ends := _ends(k)
	_rats[k].position = ends[0].lerp(ends[1], randf_range(0.1, 0.5))
	_rats[k].rotation.y = randf() * TAU
	_rats[k].visible = true
	_run[k] = 0.0


func _process(delta: float) -> void:
	var at := life.player_at()
	for k in _rats.size():
		_mind_rat(k, at, delta)
	_lamps(delta)
	_blow(at, delta)


func _mind_rat(k: int, at: Vector3, delta: float) -> void:
	var rat := _rats[k]
	if not rat.visible:
		_back_in[k] -= delta
		if _back_in[k] <= 0.0 and at.distance_to(_ends(k)[0]) > 12.0:
			_sit(k)
		return
	var ends := _ends(k)
	if _run[k] == 0.0:
		if at.distance_to(rat.position) > SCARE:
			return
		# Whichever hole you're not stood in front of.
		_run[k] = 1.0 if at.distance_to(ends[1]) > at.distance_to(ends[0]) else -1.0
		_scurry.position = rat.position
		_scurry.play()
	var to := ends[1] if _run[k] > 0.0 else ends[0]
	rat.position = rat.position.move_toward(to, SPEED * delta)
	var way := to - rat.position
	if way.length() < 0.05:
		rat.visible = false
		_back_in[k] = randf_range(30.0, 70.0)
		return
	rat.rotation = Vector3(0.0, atan2(way.x, way.z), sin(Time.get_ticks_msec() * 0.03) * 0.06)


# --- Lamps ---------------------------------------------------------------------------------------

func _lamps(delta: float) -> void:
	if _row.is_empty():
		_out_in -= delta
		if _out_in <= 0.0:
			_out_in = randf_range(BLACKOUT.x, BLACKOUT.y)
			_row = life.ways.lamps_of(ROWS.pick_random())
			_step = 0
			_step_in = 0.0
		return
	_step_in -= delta
	if _step_in > 0.0:
		return
	if _step < _row.size():
		_row[_step].visible = false
		_step_in = 0.32
	elif _step == _row.size():
		_step_in = 1.6
	else:
		_row[_step - _row.size() - 1].visible = true
		_step_in = 0.18
	_step += 1
	if _step > _row.size() * 2:
		_row = []


# --- Steam ---------------------------------------------------------------------------------------

func _blow(at: Vector3, delta: float) -> void:
	if DialogueState.has_flag("tun_steam_shut"):
		_steam.visible = false
		_steam.process_mode = Node.PROCESS_MODE_DISABLED
		return
	_puff = fmod(_puff + delta, STEAM_ON + STEAM_OFF)
	var on := _puff < STEAM_ON
	if _jet == null:
		_jet = _steam.get_node_or_null("Steam") as CPUParticles3D
		if _jet == null:
			return
	if _jet.emitting != on:
		_jet.emitting = on
		var hiss := _steam.get_node_or_null("Hiss") as AudioStreamPlayer3D
		if hiss:
			hiss.stream_paused = not on
	_burnt -= delta
	if on and _puff > 0.35 and _burnt <= 0.0 and absf(at.x - STEAM_AT.x) < 0.75 and at.z > 10.4 and at.z < 12.9 and absf(at.y - TunnelLooks.Y) < 1.0:
		_burnt = 1.2
		(life.player().get("stats") as SurvivalStats).damage(STEAM_HURTS)
		life.tell("The steam catches you. Time it, or find the wheel.")

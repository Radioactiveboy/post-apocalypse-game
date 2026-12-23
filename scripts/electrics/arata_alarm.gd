class_name ArataAlarm
extends Node3D
## What guards Arata Denki (ArataDenki) through curfew. Copper strips across
## the workshop floor carry a charge that comes and goes, each in its turn:
## cross while a strip's dark, or jump it. Opening the back door starts the
## alarm pipping; unless its box (AlarmBox) is picked open within WAIT
## seconds, the siren goes, and anybody still in there has their picture
## taken. Picking the box kills the strips and the bell, siren and all.
##
## Sits at the shop's origin. The shop says when it's on (set_watch()) and
## hears about it from the signals.

signal rang
## The camera has the player's face.
signal photographed

enum Phase { OFF, WATCHING, WAITING, RINGING, CUT }

## Seconds from the door opening to the siren, and how long that goes on.
const WAIT := 30.0
const SIREN_TIME := 40.0
## The strips: where each crosses X, their width, and their run along Z.
const STRIPS: Array[float] = [-0.9, 0.2, 1.3]
const STRIP_WIDTH := 0.4
const STRIP_Z := Vector2(4.95, 8.45)
## Each is live for LIVE seconds in every PERIOD, a beat behind the last.
const PERIOD := 2.1
const LIVE := 0.9
const STAGGER := 0.7
## A strip flickers this long before it goes live.
const WARNING := 0.35
const SHOCK := 16.0
const SHOCK_REST := 0.7
## Feet above this are clear of the floor.
const JUMP_CLEAR := 0.16
const FOOT := 0.12
const CHARGE := Color(0.45, 0.8, 1.0)
const RED := Color(1.0, 0.12, 0.06)
const GREEN := Color(0.2, 1.0, 0.4)

var phase := Phase.OFF
## Where counts as in the workshop, in this node's space.
var room := AABB()
var box: AlarmBox
## Seconds left on the pips, then of siren.
var left := 0.0
var _seen := false
var _time := 0.0
var _rest := 0.0
var _next_pip := 0.0
var _glows: Array[StandardMaterial3D] = []
var _light: OmniLight3D
var _beacon: Node3D
var _beacon_glow: StandardMaterial3D
var _hum: AudioStreamPlayer3D
var _voice: AudioStreamPlayer3D
var _zap: AudioStreamPlayer3D
var _flash: OmniLight3D
var _player: Node3D


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	var batch := MeshBatch.new()
	var length := STRIP_Z.y - STRIP_Z.x
	var middle := (STRIP_Z.x + STRIP_Z.y) / 2.0
	for x in STRIPS:
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(0.62, 0.34, 0.18)
		glow.metallic = 0.7
		glow.roughness = 0.35
		glow.emission_enabled = true
		glow.emission = CHARGE
		glow.emission_energy_multiplier = 0.0
		_glows.append(glow)
		batch.box(FurnitureKit.black_iron(), Vector3(STRIP_WIDTH, 0.012, length), Transform3D(Basis.IDENTITY, Vector3(x, 0.021, middle)), false)
		for k: float in [-0.12, 0.0, 0.12]:
			batch.box(glow, Vector3(0.05, 0.02, length - 0.06), Transform3D(Basis.IDENTITY, Vector3(x + k, 0.026, middle)), false)
		for z: float in [STRIP_Z.x + 0.05, STRIP_Z.y - 0.05]:
			batch.box(FurnitureKit.vinyl(Color(0.08, 0.08, 0.09)), Vector3(STRIP_WIDTH + 0.04, 0.05, 0.1), Transform3D(Basis.IDENTITY, Vector3(x, 0.03, z)), false)
	_beacon_glow = StandardMaterial3D.new()
	_beacon_glow.albedo_color = Color(0.35, 0.04, 0.03)
	_beacon_glow.emission_enabled = true
	_beacon_glow.emission = RED
	_beacon_glow.emission_energy_multiplier = 0.0
	batch.build(self, "Strips", false)

	_light = _lamp(Vector3(0.2, 0.5, 6.6), CHARGE, 4.5)
	_flash = _lamp(Vector3(0.4, 2.6, 5.2), Color(0.95, 0.97, 1.0), 8.0)
	_beacon = Node3D.new()
	_beacon.name = "Beacon"
	_beacon.position = Vector3(-0.6, 3.0, 8.3)
	add_child(_beacon)
	var lens := MeshBatch.new()
	lens.cylinder(_beacon_glow, 0.09, 0.16, Transform3D(Basis.IDENTITY, Vector3.ZERO))
	lens.cylinder(FurnitureKit.gunmetal(), 0.12, 0.06, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.1, 0.0)))
	lens.build(_beacon, "Lens", false)
	var beam := SpotLight3D.new()
	beam.light_color = RED
	beam.light_energy = 16.0
	beam.spot_range = 9.0
	beam.spot_angle = 42.0
	beam.rotation.x = -0.25
	_beacon.add_child(beam)

	var wash := _lamp(Vector3(0.0, 0.0, -0.3), RED, 5.5, _beacon)
	wash.light_energy = 1.6

	_hum = WorldSounds.emitter(self, -22.0, 0.1, 7.0)
	_hum.stream = ShockSounds.hum()
	_hum.position = Vector3(0.2, 0.1, 6.7)
	_zap = WorldSounds.emitter(self, -4.0, 0.3, 18.0)
	_voice = WorldSounds.emitter(self, -8.0, 3.0, 45.0)
	_voice.position = _beacon.position
	_apply()


# --- What the shop tells it ---------------------------------------------------------

## On for curfew, or off when Arata's back.
func set_watch(on: bool) -> void:
	if on and phase == Phase.OFF:
		phase = Phase.WATCHING
		_seen = false
	elif not on:
		phase = Phase.OFF
	_apply()


## Somebody's opened the back door.
func trip() -> void:
	if phase != Phase.WATCHING:
		return
	phase = Phase.WAITING
	left = WAIT
	_next_pip = 0.0
	_apply()


## The box is open and its wires are cut: no more bell, no more floor.
func cut() -> void:
	if not is_live():
		return
	phase = Phase.CUT
	_play(WorldSounds.one("wire_spark_2"), -2.0)
	_apply()


func ring() -> void:
	if phase == Phase.RINGING:
		return
	phase = Phase.RINGING
	left = SIREN_TIME
	_apply()
	_play(AlarmSounds.siren(), -2.0)
	rang.emit()


## True while the floor's charged and there's still something to cut.
func is_live() -> bool:
	return phase in [Phase.WATCHING, Phase.WAITING, Phase.RINGING]


# --- Saving -------------------------------------------------------------------------

func save_key() -> String:
	return "arata_alarm"


func save_state() -> Dictionary:
	if phase in [Phase.OFF, Phase.WATCHING]:
		return {}
	return {"phase": phase, "left": left, "seen": _seen}


func load_state(state: Dictionary) -> void:
	phase = state.get("phase", Phase.WATCHING)
	left = state.get("left", 0.0)
	_seen = state.get("seen", false)
	if phase == Phase.RINGING:
		left = 0.0  # The siren's had its say.
	_apply()


# --- Running ------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_time += delta
	_rest = maxf(_rest - delta, 0.0)
	_flash.light_energy = maxf(_flash.light_energy - delta * 30.0, 0.0)
	_flash.visible = _flash.light_energy > 0.0
	var brightest := 0.0
	for i in STRIPS.size():
		var level := charge_at(i, _time)
		_glows[i].emission_energy_multiplier = level * 3.2
		brightest = maxf(brightest, level)
	_light.light_energy = brightest * 2.0
	match phase:
		Phase.WAITING:
			left -= delta
			_next_pip -= delta
			if _next_pip <= 0.0:
				# Quicker and quicker.
				_next_pip = lerpf(0.16, 1.0, clampf(left / WAIT, 0.0, 1.0))
				_play(AlarmSounds.pip(), -8.0)
			box.set_lamp(RED, 5.0 if fmod(_time, 0.5) < 0.25 else 0.3)
			if left <= 0.0:
				ring()
		Phase.RINGING:
			if left > 0.0:
				left -= delta
				_beacon.rotation.y += delta * 5.0
				if left <= 0.0:
					_apply()
	_watch_player()


## 0 to 1: how charged strip `i` is at `time`, with a flicker before it's live.
static func charge_at(i: int, time: float) -> float:
	var t := fposmod(time - i * STAGGER, PERIOD)
	if t < LIVE:
		return 0.85 + 0.15 * sin(time * 90.0)
	if t > PERIOD - WARNING:
		return 0.3 if fmod(time, 0.09) < 0.04 else 0.0
	return 0.0


static func is_charged(i: int, time: float) -> bool:
	return fposmod(time - i * STAGGER, PERIOD) < LIVE


func _watch_player() -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
	var at := to_local(_player.global_position)
	if not room.has_point(at) or _player.get("stats").dead:
		return
	if phase == Phase.RINGING and not _seen and left > 0.0:
		_seen = true
		_flash.light_energy = 12.0
		photographed.emit()
	if _rest > 0.0 or at.y > JUMP_CLEAR or at.z < STRIP_Z.x - FOOT or at.z > STRIP_Z.y + FOOT:
		return
	for i in STRIPS.size():
		if is_charged(i, _time) and absf(at.x - STRIPS[i]) < STRIP_WIDTH / 2.0 + FOOT:
			_rest = SHOCK_REST
			shock(_player, SHOCK, global_basis * Vector3(signf(at.x - STRIPS[i]), 0.0, 0.0))
			return


## Puts a charge through somebody, with the snap of it. Also the counter mat's.
func shock(who: Node3D, damage: float, away: Vector3) -> void:
	_zap.global_position = who.global_position + Vector3.UP * 0.3
	_zap.stream = ShockSounds.zap()
	_zap.play()
	ShockJolt.play(who, CHARGE, 0.9)
	who.call("take_hit", damage, self, away)


## Lights, sounds and the clock as `phase` has them.
func _apply() -> void:
	var live := is_live()
	set_physics_process(live)
	_light.visible = live
	_flash.visible = false
	if live and not _hum.playing:
		_hum.play()
	elif not live:
		_hum.stop()
		for glow in _glows:
			glow.emission_energy_multiplier = 0.0
	var ringing := phase == Phase.RINGING and left > 0.0
	for child in _beacon.get_children():
		if child is Light3D:
			(child as Light3D).visible = ringing
	_beacon_glow.emission_energy_multiplier = 5.0 if ringing else 0.0
	if not ringing and _voice.stream == AlarmSounds.siren():
		_voice.stop()
	if box:
		match phase:
			Phase.OFF:
				box.set_lamp(GREEN, 0.25)
			Phase.CUT:
				box.set_lamp(GREEN, 0.0)
			_:
				box.set_lamp(RED, 4.0)


func _play(sound: AudioStream, volume_db: float) -> void:
	_voice.stream = sound
	_voice.volume_db = volume_db
	_voice.play()


func _lamp(pos: Vector3, color: Color, reach: float, parent: Node3D = self) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.omni_range = reach
	light.light_energy = 0.0
	parent.add_child(light)
	return light

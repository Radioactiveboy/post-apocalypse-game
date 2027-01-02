class_name PhoneSounds
extends RefCounted
## What the pay phones sound like, synthesised once on first use like
## LootSounds: the bell in the box, and everything in your ear.

## The two notes of each key (DTMF): its row, then its column.
const ROWS: Array[float] = [697.0, 770.0, 852.0, 941.0]
const COLUMNS: Array[float] = [1209.0, 1336.0, 1477.0]
const KEYS := "123456789*0#"
const BUS := &"Phone"


## Everything down the line goes through a bus with no top or bottom to it.
static func bus() -> StringName:
	if AudioServer.get_bus_index(BUS) == -1:
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, BUS)
		AudioServer.set_bus_send(index, &"Voices")
		var low := AudioEffectHighPassFilter.new()
		low.cutoff_hz = 420.0
		AudioServer.add_bus_effect(index, low)
		var high := AudioEffectLowPassFilter.new()
		high.cutoff_hz = 3100.0
		AudioServer.add_bus_effect(index, high)
	return BUS


static func key(which: String) -> AudioStreamWAV:
	var k := maxi(KEYS.find(which), 0)
	var low := ROWS[k / 3]
	var high := COLUMNS[k % 3]
	return LootSounds._cached("phone_key_" + str(k), func(_i: int, t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		return (sin(TAU * low * t) + sin(TAU * high * t)) * 0.24 * minf(t * 200.0, 1.0), 0.13)


## Loops: two notes that beat against each other.
static func tone() -> AudioStreamWAV:
	return _loop("phone_tone", func(_i: int, t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		return (sin(TAU * 350.0 * t) + sin(TAU * 440.0 * t)) * 0.16, 1.0)


## Loops: the other end ringing, twice and a wait.
static func ringing() -> AudioStreamWAV:
	return _loop("phone_ringing", func(_i: int, t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var on := 1.0 if t < 0.4 or (t > 0.6 and t < 1.0) else 0.0
		return (sin(TAU * 400.0 * t) + sin(TAU * 450.0 * t)) * 0.2 * on, 3.0)


## Loops: engaged, or nobody left to talk to.
static func engaged() -> AudioStreamWAV:
	return _loop("phone_engaged", func(_i: int, t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		return sin(TAU * 400.0 * t) * 0.24 * (1.0 if fmod(t, 0.75) < 0.375 else 0.0), 1.5)


## Loops: fifteen floors of bad wire.
static func hiss() -> AudioStreamWAV:
	return _loop("phone_hiss", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var low: float = state.get("low", 0.0)
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.45
		state["low"] = low
		var crackle := rng.randf_range(-1.0, 1.0) if rng.randf() < 0.0012 else 0.0
		return low * 0.3 + sin(TAU * 50.0 * t) * 0.05 + sin(TAU * 150.0 * t) * 0.04 + crackle * 0.8, 2.0)


## The receiver coming off its hook.
static func lift() -> AudioStreamWAV:
	return LootSounds._cached("phone_lift", func(_i: int, t: float, rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var value := 0.0
		for at: float in [0.0, 0.07, 0.19]:
			if t > at:
				var u := t - at
				value += (rng.randf_range(-1.0, 1.0) * exp(-u * 320.0) + sin(TAU * 410.0 * u) * exp(-u * 60.0) * 0.4) * 0.5
		return value, 0.35)


## And going back on it, harder than it needed.
static func hang_up() -> AudioStreamWAV:
	return LootSounds._cached("phone_hang_up", func(_i: int, t: float, rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var bell := (sin(TAU * 1480.0 * t) + sin(TAU * 1870.0 * t)) * exp(-t * 9.0) * 0.09
		return rng.randf_range(-1.0, 1.0) * exp(-t * 150.0) * 0.7 + sin(TAU * 170.0 * t) * exp(-t * 34.0) * 0.6 + bell, 0.5)


## A chit going down through the box.
static func coin() -> AudioStreamWAV:
	return LootSounds._cached("phone_coin", func(_i: int, t: float, rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var value := 0.0
		for drop: Array in [[0.0, 3100.0, 0.5], [0.11, 2500.0, 0.4], [0.2, 2850.0, 0.35], [0.37, 1250.0, 0.6]]:
			var u: float = t - float(drop[0])
			if u > 0.0:
				value += (sin(TAU * float(drop[1]) * u) + 0.5 * sin(TAU * float(drop[1]) * 1.52 * u)) * exp(-u * 26.0) * float(drop[2])
				value += rng.randf_range(-1.0, 1.0) * exp(-u * 500.0) * 0.3
		return value * 0.7, 0.6)


## The line going: a click, and nothing behind it.
static func cut() -> AudioStreamWAV:
	return LootSounds._cached("phone_cut", func(_i: int, t: float, rng: RandomNumberGenerator, _state: Dictionary) -> float:
		return rng.randf_range(-1.0, 1.0) * (exp(-t * 90.0) + (exp(-(t - 0.09) * 60.0) * 0.6 if t > 0.09 else 0.0)) * 0.8, 0.3)


## Loops: two brass gongs with a hammer between them, and a wait.
static func bell() -> AudioStreamWAV:
	return _loop("phone_bell", func(i: int, t: float, _rng: RandomNumberGenerator, state: Dictionary) -> float:
		var burst := t < 0.5 or (t > 0.72 and t < 1.22)
		var level: float = state.get("level", 0.0)
		if burst and i % int(LootSounds.RATE / 24.0) == 0:
			level = 1.0
		level *= 1.0 - (5.0 if burst else 7.0) / LootSounds.RATE
		state["level"] = level
		return (sin(TAU * 1320.0 * t) * 0.5 + sin(TAU * 1655.0 * t) * 0.45 + sin(TAU * 3410.0 * t) * 0.18 + sin(TAU * 4270.0 * t) * 0.1) * level * 0.6, 3.2)


static func _loop(name: String, sample: Callable, seconds: float) -> AudioStreamWAV:
	var wav := LootSounds._cached(name, sample, seconds)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	# Short of the fade LootSounds puts on the end.
	wav.loop_end = int(LootSounds.RATE * (seconds - 0.012))
	return wav

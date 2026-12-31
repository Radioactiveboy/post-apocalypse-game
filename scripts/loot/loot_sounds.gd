class_name LootSounds
extends RefCounted
## Small sounds for searching and lock picking, synthesised once on first use
## (like CombatSounds), so there are no files to ship: the tick of a pick
## finding a pin, the click of a pin setting, the snap of a broken pick, the
## clunk of a lock giving way and the rustle of hands going through things.

const RATE := 22050

static var _cache := {}


## The pick brushing a pin: a tiny, high tick.
static func tick() -> AudioStreamWAV:
	return _cached("tick", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		return (sin(TAU * 3600.0 * t) * 0.5 + rng.randf_range(-0.5, 0.5)) * exp(-t * 400.0) * 0.6, 0.03)


## A pin setting on the shear line: a crisp click with a short metal ring.
static func set_pin() -> AudioStreamWAV:
	return _cached("set", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var click := rng.randf_range(-1.0, 1.0) * exp(-t * 600.0)
		var ring := (sin(TAU * 2350.0 * t) + 0.6 * sin(TAU * 3920.0 * t)) * exp(-t * 45.0) * 0.35
		return click * 0.9 + ring, 0.14)


## A spool hanging up short of the line: duller, with a double knock.
static func false_set() -> AudioStreamWAV:
	return _cached("false_set", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var u := t if t < 0.06 else t - 0.06
		var knock := rng.randf_range(-1.0, 1.0) * exp(-u * 420.0) * 0.6
		return knock + (sin(TAU * 540.0 * t) + 0.5 * sin(TAU * 1130.0 * t)) * exp(-u * 38.0) * 0.45, 0.2)


## Metal under load, over and over: a thin groan made of small slips. Loops.
static func creak() -> AudioStreamWAV:
	var wav := _cached("creak", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var low: float = state.get("low", 0.0)
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.12
		state["low"] = low
		var slip := pow(0.5 + 0.5 * sin(TAU * 38.0 * t), 6.0)
		return (sin(TAU * 410.0 * t) * 0.35 + sin(TAU * 1230.0 * t) * 0.18 + low * 1.4) * slip, 0.5)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = int(RATE * 0.5)
	return wav


## A pin falling back on its spring: soft and dull.
static func drop() -> AudioStreamWAV:
	return _cached("drop", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var low: float = state.get("low", 0.0)
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.2
		state["low"] = low
		return (low * 1.6 + sin(TAU * 820.0 * t) * 0.4) * exp(-t * 90.0), 0.06)


## The pick snapping: a hard crack, a bright ring and a little rattle.
static func snap() -> AudioStreamWAV:
	return _cached("snap", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var crack := rng.randf_range(-1.0, 1.0) * exp(-t * 180.0)
		var ring := sin(TAU * 5200.0 * t + sin(TAU * 31.0 * t) * 2.0) * exp(-t * 22.0) * 0.25
		var rattle := 0.0
		if t > 0.09 and t < 0.2:
			rattle = rng.randf_range(-1.0, 1.0) * exp(-(t - 0.09) * 70.0) * 0.4 * (1.0 if int(t * 140.0) % 3 == 0 else 0.2)
		return crack + ring + rattle, 0.35)


## The plug turning and the bolt drawing back: a heavy clunk.
static func unlock() -> AudioStreamWAV:
	return _cached("unlock", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var phase: float = state.get("phase", 0.0)
		phase += TAU * lerpf(150.0, 60.0, minf(t / 0.15, 1.0)) / RATE
		state["phase"] = phase
		var thump := sin(phase) * exp(-t * 18.0)
		var click := rng.randf_range(-1.0, 1.0) * exp(-t * 300.0) * 0.7
		var late := 0.0
		if t > 0.16:
			var u := t - 0.16
			late = (rng.randf_range(-1.0, 1.0) * exp(-u * 260.0) * 0.6 + sin(TAU * 640.0 * u) * exp(-u * 30.0) * 0.25)
		return thump * 0.9 + click + late, 0.55)


## Hands going through cloth and junk: a few rustling scrapes.
static func rummage() -> AudioStreamWAV:
	return _cached("rummage", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var low: float = state.get("low", 0.0)
		low += (rng.randf_range(-1.0, 1.0) - low) * 0.3
		state["low"] = low
		# Three overlapping strokes, each swelling and fading.
		var amount := 0.0
		for start: float in [0.0, 0.17, 0.34]:
			var u := (t - start) / 0.22
			if u > 0.0 and u < 1.0:
				amount += sin(PI * u) * (0.6 + 0.4 * sin(t * 90.0 + start * 20.0))
		return low * amount * 1.4, 0.6)


## Builds a sound from a sample function f(index, seconds, rng, state).
static func _cached(key: String, sample: Callable, seconds: float) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var state := {}
	var length := int(RATE * seconds)
	var data := PackedByteArray()
	data.resize(length * 2)
	for i in length:
		var value: float = sample.call(i, float(i) / RATE, rng, state)
		# A short fade at the end so nothing clicks off.
		value *= clampf(float(length - i) / (RATE * 0.01), 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	_cache[key] = wav
	return wav

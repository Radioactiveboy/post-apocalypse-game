class_name DigilockSounds
extends RefCounted
## What a Digi-Lock sounds like, synthesised once on first use like
## LootSounds: a hum to work over, clean notes as each ring falls in (they
## climb, so a lock coming open plays a chord), and rude ones when it doesn't.

## The note each ring locks on, as a multiple of the first.
const STEPS: Array[float] = [1.0, 1.2, 1.5, 1.8, 2.4]


## Moving from one ring to another.
static func blip() -> AudioStreamWAV:
	return LootSounds._cached("digi_blip", func(_i: int, t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		return sin(TAU * 1480.0 * t) * exp(-t * 90.0) * 0.4, 0.05)


## Taking hold of a ring.
static func hold() -> AudioStreamWAV:
	return LootSounds._cached("digi_hold", func(_i: int, t: float, _rng: RandomNumberGenerator, state: Dictionary) -> float:
		var phase: float = state.get("phase", 0.0)
		phase += TAU * lerpf(520.0, 170.0, minf(t / 0.16, 1.0)) / LootSounds.RATE
		state["phase"] = phase
		return (sin(phase) + 0.3 * sin(phase * 3.0)) * exp(-t * 14.0) * 0.45, 0.22)


## A ring falling in: glassy, with an echo. Pitch it with STEPS.
static func lock() -> AudioStreamWAV:
	return LootSounds._cached("digi_lock", func(_i: int, t: float, rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var value := rng.randf_range(-1.0, 1.0) * exp(-t * 500.0) * 0.5
		for echo: Array in [[0.0, 0.5], [0.13, 0.22], [0.26, 0.1]]:
			var u: float = t - echo[0]
			if u > 0.0:
				value += (sin(TAU * 440.0 * u) + 0.5 * sin(TAU * 881.5 * u) + 0.25 * sin(TAU * 1763.0 * u)) * exp(-u * 8.0) * echo[1]
		return value, 0.75)


## The wrong glyph.
static func deny() -> AudioStreamWAV:
	return LootSounds._cached("digi_deny", func(_i: int, t: float, rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var buzz := signf(sin(TAU * 98.0 * t)) * 0.3 + signf(sin(TAU * 104.0 * t)) * 0.3
		return (buzz + rng.randf_range(-0.2, 0.2)) * (1.0 if t < 0.09 or t > 0.13 else 0.0) * exp(-t * 5.0), 0.3)


## The sweep's nearly on you.
static func warn() -> AudioStreamWAV:
	return LootSounds._cached("digi_warn", func(_i: int, t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		return sin(TAU * 1860.0 * t) * (1.0 if fmod(t, 0.1) < 0.05 else 0.0) * 0.35, 0.2)


## All the rings in: up the chord and out.
static func granted() -> AudioStreamWAV:
	return LootSounds._cached("digi_granted", func(_i: int, t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var value := 0.0
		for k in STEPS.size():
			var u := t - k * 0.075
			if u > 0.0:
				var note := 440.0 * STEPS[k]
				value += (sin(TAU * note * u) + 0.4 * sin(TAU * note * 2.005 * u)) * exp(-u * 3.2) * 0.2
		return value + sin(TAU * 55.0 * t) * exp(-t * 4.0) * 0.5, 1.5)


## It's found you: everything running down.
static func traced() -> AudioStreamWAV:
	return LootSounds._cached("digi_traced", func(_i: int, t: float, rng: RandomNumberGenerator, state: Dictionary) -> float:
		var phase: float = state.get("phase", 0.0)
		phase += TAU * lerpf(420.0, 38.0, pow(minf(t / 1.0, 1.0), 0.6)) / LootSounds.RATE
		state["phase"] = phase
		return (fmod(phase, TAU) / PI - 1.0) * 0.45 * exp(-t * 1.6) + rng.randf_range(-1.0, 1.0) * exp(-t * 9.0) * 0.4, 1.2)


## What it does while you work. Loops; whole numbers of cycles, so no seam.
static func hum() -> AudioStreamWAV:
	var wav := LootSounds._cached("digi_hum", func(_i: int, t: float, _rng: RandomNumberGenerator, _state: Dictionary) -> float:
		var swell := 0.7 + 0.3 * sin(TAU * t)
		return (sin(TAU * 55.0 * t) * 0.4 + sin(TAU * 110.0 * t) * 0.2 + sin(TAU * 331.0 * t) * 0.05) * swell, 1.0)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	# Short of the fade LootSounds puts on the end.
	wav.loop_begin = 0
	wav.loop_end = LootSounds.RATE - 1
	return wav

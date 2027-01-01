class_name CombatSounds
extends RefCounted
## Short fight sounds: a whoosh of air for a swing, synthesised at start-up to
## fit its timing, and a recorded blow when it lands (CombatAudio). A few takes
## of each are built once and shared, and played through an
## AudioStreamRandomizer, so a flurry of punches doesn't sound like the same
## sample on repeat.

const RATE := 44100
## Takes per sound, picked at random (never the same twice running).
const VARIANTS := 4

static var _cache := {}


## A fist cutting the air. The rush builds as the arm speeds up and peaks
## `peak` seconds in, when the punch is fully out, then trails off; the pitch
## of the air rises and falls with it, like something passing close by.
static func swing(peak: float) -> AudioStreamRandomizer:
	var key := "swing_%d" % roundi(peak * 1000.0)
	if not _cache.has(key):
		var takes: Array[AudioStreamWAV] = []
		for v in VARIANTS:
			takes.append(_whoosh(peak, 100 + v))
		# Only a touch of pitch: it also stretches the whoosh off the arm's timing.
		_cache[key] = _randomizer(takes, 1.04)
	return _cache[key]


## A melee weapon cutting the air (see Weapons): a blade whistles high and
## thin, a pipe hums lower, and a wrench or a nailed plank drags a deep rush.
static func weapon_swing(peak: float, kind: String) -> AudioStreamRandomizer:
	var key := "swing_%s_%d" % [kind, roundi(peak * 1000.0)]
	if not _cache.has(key):
		var pitch: float = {"blade": 1.6, "blunt": 0.8, "heavy": 0.6}.get(kind, 1.0)
		var takes: Array[AudioStreamWAV] = []
		for v in VARIANTS:
			takes.append(_whoosh(peak, 500 + v, pitch))
		_cache[key] = _randomizer(takes, 1.04)
	return _cache[key]


## A melee weapon landing: "blade" is a short wet slice, "blunt" a pipe's
## crack on bone with a ring to it, "heavy" a deep crunch.
static func weapon_hit(kind: String) -> AudioStream:
	return CombatAudio.takes({"blade": "blow_blade", "blunt": "blow_blunt"}.get(kind, "blow_crush"), 1.06)


## A punch landing. `heavy` is a fuller, deeper blow (the cross) than the
## quick snap of a jab.
static func hit(heavy: bool) -> AudioStream:
	return CombatAudio.takes("blow_heavy" if heavy else "blow_light", 1.08)


static func _randomizer(takes: Array[AudioStreamWAV], pitch: float) -> AudioStreamRandomizer:
	var randomizer := AudioStreamRandomizer.new()
	randomizer.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	randomizer.random_pitch = pitch
	for i in takes.size():
		randomizer.add_stream(i, takes[i])
	return randomizer


static func _whoosh(peak: float, seed_value: int, pitch := 1.0) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tail := 0.16 * rng.randf_range(0.85, 1.15)
	var length := int(RATE * (peak + tail))
	var samples := PackedFloat32Array()
	samples.resize(length)
	var top := rng.randf_range(850.0, 1150.0) * pitch
	var air := BandPass.new()
	var cloth := BandPass.new()
	for i in length:
		var t := float(i) / RATE
		var level: float
		if t < peak:
			# Slow start, quick build: the arm accelerates into the punch.
			level = pow(t / peak, 2.2)
		else:
			level = exp(-(t - peak) / (tail * 0.3))
		var noise := rng.randf_range(-1.0, 1.0)
		air.band_pass(noise, lerpf(260.0 * pitch, top, level), 0.9 if pitch < 1.2 else 0.35)
		cloth.band_pass(noise, lerpf(140.0, 320.0, level) * minf(pitch, 1.0), 1.4)
		samples[i] = (air.band * 1.0 + cloth.band * 0.6) * level
	return _to_wav(_normalise(samples, 0.75))


## Scales so the loudest sample sits at `ceiling`.
static func _normalise(samples: PackedFloat32Array, ceiling: float) -> PackedFloat32Array:
	var loudest := 0.0
	for s in samples:
		loudest = maxf(loudest, absf(s))
	if loudest > 0.0:
		var gain := ceiling / loudest
		for i in samples.size():
			samples[i] *= gain
	return samples


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


## A state-variable filter, run one sample at a time; `band` holds the last
## band-passed output.
class BandPass:
	var low := 0.0
	var band := 0.0

	func band_pass(input: float, cutoff: float, damping: float) -> void:
		var f := 2.0 * sin(PI * minf(cutoff, RATE / 6.0) / RATE)
		var high := input - low - damping * band
		band += f * high
		low += f * band

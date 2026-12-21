class_name CombatSounds
extends RefCounted
## Short fight sounds synthesised at start-up, so there are no audio files to
## ship: a whoosh of air for a swing and a layered smack for a punch that
## lands. A few takes of each are built once and shared, and played through an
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


## A punch landing. `heavy` is a fuller, deeper blow (the cross) than the
## quick snap of a jab.
static func hit(heavy: bool) -> AudioStreamRandomizer:
	var key := "hit_heavy" if heavy else "hit_light"
	if not _cache.has(key):
		var takes: Array[AudioStreamWAV] = []
		for v in VARIANTS:
			takes.append(_smack(heavy, (200 if heavy else 300) + v))
		_cache[key] = _randomizer(takes, 1.08)
	return _cache[key]


## The take (as an AudioStreamWAV) a preview tool can render directly.
static func take(stream: AudioStreamRandomizer, index: int) -> AudioStreamWAV:
	return stream.get_stream(index % stream.streams_count) as AudioStreamWAV


static func _randomizer(takes: Array[AudioStreamWAV], pitch: float) -> AudioStreamRandomizer:
	var randomizer := AudioStreamRandomizer.new()
	randomizer.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	randomizer.random_pitch = pitch
	for i in takes.size():
		randomizer.add_stream(i, takes[i])
	return randomizer


static func _whoosh(peak: float, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tail := 0.16 * rng.randf_range(0.85, 1.15)
	var length := int(RATE * (peak + tail))
	var samples := PackedFloat32Array()
	samples.resize(length)
	var top := rng.randf_range(850.0, 1150.0)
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
		air.band_pass(noise, lerpf(260.0, top, level), 0.9)
		cloth.band_pass(noise, lerpf(140.0, 320.0, level), 1.4)
		samples[i] = (air.band * 1.0 + cloth.band * 0.6) * level
	return _to_wav(_normalise(samples, 0.75))


static func _smack(heavy: bool, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var length := int(RATE * (0.32 if heavy else 0.22))
	var samples := PackedFloat32Array()
	samples.resize(length)
	# Body: a short falling knock, low enough to feel, with an overtone so it
	# still comes through on small speakers.
	var start_hz := rng.randf_range(135.0, 155.0) * (0.8 if heavy else 1.0)
	var end_hz := start_hz * 0.5
	var body_decay := 0.075 if heavy else 0.05
	# Slap: skin and cloth, a band of noise around 1 kHz.
	var slap_hz := rng.randf_range(800.0, 1200.0) * (0.85 if heavy else 1.0)
	var slap_decay := 0.03 if heavy else 0.022
	var crack := BandPass.new()
	var slap := BandPass.new()
	var phase := 0.0
	for i in length:
		var t := float(i) / RATE
		# A millisecond's fade-in keeps the low end from clicking.
		var attack := minf(t / 0.001, 1.0)
		var frequency := lerpf(start_hz, end_hz, minf(t / 0.09, 1.0))
		phase += TAU * frequency / RATE
		var body := (sin(phase) + 0.35 * sin(phase * 2.0)) * exp(-t / body_decay)
		var noise := rng.randf_range(-1.0, 1.0)
		crack.band_pass(noise, 3200.0, 0.7)
		slap.band_pass(noise, slap_hz, 1.1)
		var snap := crack.band * exp(-t / 0.004)
		var smack := slap.band * exp(-t / slap_decay)
		var mix := body * (0.9 if heavy else 0.7) + smack * 2.6 + snap * 2.2
		# A little saturation glues the layers into one blow.
		samples[i] = tanh(mix * attack * 1.4)
	return _to_wav(_normalise(samples, 0.9))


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

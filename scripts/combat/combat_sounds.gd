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
## ringing crack on bone, "heavy" a deep crunch with a dull clank in it.
static func weapon_hit(kind: String) -> AudioStreamRandomizer:
	var key := "hit_" + kind
	if not _cache.has(key):
		var takes: Array[AudioStreamWAV] = []
		for v in VARIANTS:
			takes.append(_strike(kind, 600 + v))
		_cache[key] = _randomizer(takes, 1.06)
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


static func _strike(kind: String, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var blade := kind == "blade"
	var heavy := kind == "heavy"
	var length := int(RATE * (0.5 if not blade else 0.26))
	var samples := PackedFloat32Array()
	samples.resize(length)
	# Body: the thud of the blow into someone, deeper for heavier things.
	var start_hz := rng.randf_range(110.0, 130.0) * (0.75 if heavy else 1.0)
	var body_decay := 0.05 if blade else (0.09 if heavy else 0.07)
	# Ring: a few inharmonic partials of struck metal, quickly choked off.
	var ring_hz := rng.randf_range(620.0, 760.0) * (0.6 if heavy else 1.0)
	var ratios: Array[float] = [1.0, 2.76, 5.4, 8.93]
	var ring_level := 0.0 if blade else (0.35 if heavy else 0.55)
	var crack := BandPass.new()
	var slice := BandPass.new()
	var crunch := BandPass.new()
	var phase := 0.0
	var phases: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for i in length:
		var t := float(i) / RATE
		var attack := minf(t / 0.001, 1.0)
		var frequency := lerpf(start_hz, start_hz * 0.5, minf(t / 0.1, 1.0))
		phase += TAU * frequency / RATE
		var body := (sin(phase) + 0.3 * sin(phase * 2.0)) * exp(-t / body_decay)
		var ring := 0.0
		for k in ratios.size():
			phases[k] += TAU * ring_hz * ratios[k] / RATE
			ring += sin(phases[k]) * exp(-t / (0.12 / (1.0 + k))) / (1.0 + k)
		var noise := rng.randf_range(-1.0, 1.0)
		crack.band_pass(noise, 3600.0, 0.6)
		# A blade drags: a hiss that falls in pitch as it cuts through.
		slice.band_pass(noise, lerpf(5200.0, 1800.0, minf(t / 0.12, 1.0)), 0.5)
		crunch.band_pass(noise, 700.0, 1.2)
		var mix := body * (1.0 if heavy else 0.8) + crack.band * exp(-t / 0.005) * 2.0 + ring * ring_level
		if blade:
			mix += slice.band * exp(-t / 0.07) * 2.4
		else:
			mix += crunch.band * exp(-t / (0.04 if heavy else 0.025)) * 2.2
		samples[i] = tanh(mix * attack * 1.5)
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

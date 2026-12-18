class_name CombatSounds
extends RefCounted
## Short fight sounds synthesised at start-up, so there are no audio files to
## ship: a cloth-and-air whoosh for a swing and a dull thud for a punch that
## lands. Each is built once and shared.

const RATE := 22050

static var _cache := {}


## A quick rush of air: noise that swells and dies away, low-passed so it
## sounds like a sleeve, not hiss.
static func swing() -> AudioStreamWAV:
	if not _cache.has("swing"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var length := int(RATE * 0.2)
		var samples := PackedFloat32Array()
		samples.resize(length)
		var low := 0.0
		for i in length:
			var t := float(i) / length
			var envelope := sin(PI * pow(t, 0.6)) * (1.0 - t)
			# Cutoff sweeps down as the arm slows.
			var smoothing := lerpf(0.35, 0.08, t)
			low += (rng.randf_range(-1.0, 1.0) - low) * smoothing
			samples[i] = low * envelope * 1.8
		_cache["swing"] = _to_wav(samples)
	return _cache["swing"]


## A body blow: a falling low tone with a soft knock of noise on top.
static func thud() -> AudioStreamWAV:
	if not _cache.has("thud"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var length := int(RATE * 0.25)
		var samples := PackedFloat32Array()
		samples.resize(length)
		var phase := 0.0
		var low := 0.0
		for i in length:
			var t := float(i) / RATE
			var frequency := lerpf(120.0, 55.0, minf(t / 0.12, 1.0))
			phase += TAU * frequency / RATE
			var body := sin(phase) * exp(-t * 22.0)
			low += (rng.randf_range(-1.0, 1.0) - low) * 0.25
			var knock := low * exp(-t * 60.0)
			samples[i] = clampf(body * 0.9 + knock * 1.4, -1.0, 1.0)
		_cache["thud"] = _to_wav(samples)
	return _cache["thud"]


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

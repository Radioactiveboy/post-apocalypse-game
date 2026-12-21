class_name ShockSounds
extends RefCounted
## Electric sounds for the shock baton, synthesised once at start-up (like
## CombatSounds): the buzzing hum it makes while it's live, the crack of it
## switching on, and the snap of a strike that lands.

const RATE := 22050

static var _cache := {}


## A mains buzz with crackle in it, looping seamlessly.
static func hum() -> AudioStreamWAV:
	if not _cache.has("hum"):
		var rng := RandomNumberGenerator.new()
		rng.seed = 449
		var length := RATE  # 1 s, a whole number of buzz cycles.
		var data := PackedFloat32Array()
		data.resize(length)
		var crackle := 0.0
		for i in length:
			var t := float(i) / RATE
			var buzz := sin(TAU * 100.0 * t) * 0.35 + sin(TAU * 200.0 * t) * 0.2 + signf(sin(TAU * 50.0 * t)) * 0.08
			if rng.randf() < 0.0015:
				crackle = 1.0
			crackle *= 0.995
			data[i] = buzz * 0.5 + rng.randf_range(-1.0, 1.0) * (0.08 + crackle * 0.6)
		var stream := _wav(data)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = length
		_cache["hum"] = stream
	return _cache["hum"]


## The baton switching on: a sharp crack and a rising whine.
static func ignite() -> AudioStreamWAV:
	if not _cache.has("ignite"):
		_cache["ignite"] = _burst(0.55, 7, 900.0, 2400.0, 0.9)
	return _cache["ignite"]


## A strike landing: a hard snap of discharge.
static func zap() -> AudioStreamWAV:
	if not _cache.has("zap"):
		_cache["zap"] = _burst(0.4, 31, 1600.0, 600.0, 1.0)
	return _cache["zap"]


## Noise in fast stuttering bursts over a tone gliding from `from_hz` to
## `to_hz`, dying away over `seconds`.
static func _burst(seconds: float, seed_value: int, from_hz: float, to_hz: float, loudness: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var length := int(RATE * seconds)
	var data := PackedFloat32Array()
	data.resize(length)
	var phase := 0.0
	var gate := 1.0
	for i in length:
		var k := float(i) / length
		if i % 220 == 0:
			gate = 1.0 if rng.randf() < 0.7 - k * 0.4 else 0.15
		phase += TAU * lerpf(from_hz, to_hz, k) / RATE
		var envelope := (1.0 - k) * (1.0 - k) * minf(float(i) / 60.0, 1.0)
		data[i] = (rng.randf_range(-1.0, 1.0) * 0.8 * gate + sin(phase) * 0.35) * envelope * loudness
	return _wav(data)


static func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 32000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	return stream

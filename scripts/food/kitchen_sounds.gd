class_name KitchenSounds
extends RefCounted
## Tetsu's snore (KitchenHand), synthesised once and kept (as AlarmSounds).

const RATE := 22050

static var _cache := {}


## One long snore, in through the nose and out through the mouth, `seconds` long.
static func snore(seconds: float) -> AudioStreamWAV:
	var key := "snore_%.2f" % seconds
	if not _cache.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 12
		var length := int(RATE * seconds)
		var bytes := PackedByteArray()
		bytes.resize(length * 2)
		var phase := 0.0
		var air := 0.0
		for i in length:
			var t := float(i) / length
			# In for the first half, out and softer for the rest.
			var breath := sin(PI * t / 0.52) if t < 0.52 else 0.5 * sin(PI * clampf((t - 0.56) / 0.44, 0.0, 1.0))
			var pitch := lerpf(34.0, 46.0, t / 0.52) if t < 0.52 else 27.0
			phase += pitch * (1.0 + 0.12 * sin(i * 0.0021)) / RATE
			# The flap of it: a sharp-edged pulse opening on a rush of air.
			var flap := pow(1.0 - fmod(phase, 1.0), 3.0)
			air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.16 if t < 0.52 else 0.28)
			var throat := sin(TAU * phase * 5.0) * 0.35 + sin(TAU * phase * 9.0) * 0.16
			var sample := maxf(breath, 0.0) * (air * (0.35 + 1.5 * flap) + throat * flap)
			bytes.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 26000.0))
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = RATE
		stream.data = bytes
		_cache[key] = stream
	return _cache[key]

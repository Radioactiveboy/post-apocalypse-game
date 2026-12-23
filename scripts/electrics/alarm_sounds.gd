class_name AlarmSounds
extends RefCounted
## Arata Denki's burglar alarm, synthesised once and kept (as ShockSounds):
## the pip while it waits for the key, and the two-tone siren after.

const RATE := 22050

static var _cache := {}


## One dry electronic pip.
static func pip() -> AudioStreamWAV:
	if not _cache.has("pip"):
		var length := int(RATE * 0.09)
		var data := PackedFloat32Array()
		data.resize(length)
		for i in length:
			var t := float(i) / RATE
			var envelope := minf(minf(float(i) / 40.0, float(length - i) / 300.0), 1.0)
			data[i] = (sin(TAU * 1960.0 * t) * 0.6 + sin(TAU * 3920.0 * t) * 0.15) * envelope
		_cache["pip"] = _wav(data)
	return _cache["pip"]


## Two tones, up and down, through a cheap horn. Loops.
static func siren() -> AudioStreamWAV:
	if not _cache.has("siren"):
		var length := RATE
		var data := PackedFloat32Array()
		data.resize(length)
		var phase := 0.0
		for i in length:
			# Whole numbers of cycles in each half, so the loop doesn't click.
			phase += (880.0 if i * 2 < length else 660.0) / RATE
			var saw := fmod(phase, 1.0) * 2.0 - 1.0
			data[i] = clampf(saw * 0.7 + sin(TAU * phase * 2.0) * 0.5, -0.7, 0.7)
		var stream := _wav(data)
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = length
		_cache["siren"] = stream
	return _cache["siren"]


static func _wav(data: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clampf(data[i], -1.0, 1.0) * 30000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	return stream

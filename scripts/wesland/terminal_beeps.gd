class_name TerminalBeeps
extends RefCounted
## Soft cogitator beeps for the Wesland terminals, built in code as short
## 16-bit sample streams (no asset files). Each sound is a run of notes; a
## square/sine blend gives the thin old-terminal tone. Streams are made once
## and cached.

const MIX_RATE := 22050
## Peak level of a sound, 0..1.
const LEVEL := 0.42
## Each sound: notes of [frequency Hz, length seconds].
const SOUNDS := {
	"key": [[1500.0, 0.025]],
	"move": [[950.0, 0.03]],
	"pick": [[1200.0, 0.035], [1600.0, 0.045]],
	"good": [[880.0, 0.07], [1320.0, 0.12]],
	"bad": [[190.0, 0.12], [140.0, 0.22]],
	"open": [[420.0, 0.05], [640.0, 0.05], [980.0, 0.1]],
	"close": [[760.0, 0.05], [420.0, 0.1]],
	"done": [[660.0, 0.08], [880.0, 0.08], [1320.0, 0.2]],
	"void": [[300.0, 0.15], [200.0, 0.15], [120.0, 0.32]],
	"tick": [[2200.0, 0.012]],
}

static var _cache: Dictionary = {}


static func get_sound(sound: String) -> AudioStreamWAV:
	if _cache.has(sound):
		return _cache[sound]
	var notes: Array = SOUNDS.get(sound, SOUNDS["key"])
	var data := PackedByteArray()
	for note: Array in notes:
		var freq: float = note[0]
		var samples := int(float(note[1]) * MIX_RATE)
		var start := data.size()
		data.resize(start + samples * 2)
		for i in samples:
			var phase := fmod(float(i) * freq / MIX_RATE, 1.0)
			var square := 1.0 if phase < 0.5 else -1.0
			var wave := square * 0.3 + sin(TAU * phase) * 0.7
			var attack := minf(1.0, float(i) / (0.004 * MIX_RATE))
			var decay := pow(1.0 - float(i) / samples, 1.5)
			var value := clampf(wave * attack * decay * LEVEL, -1.0, 1.0)
			data.encode_s16(start + i * 2, int(value * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	_cache[sound] = wav
	return wav

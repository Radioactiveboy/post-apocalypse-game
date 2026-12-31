class_name GunSounds
extends RefCounted
## Gunfire and the clatter that goes with it, synthesised once and shared
## (see CombatSounds, whose tools this uses). There are no audio files.

const TAKES := 3
## Per kind: how deep the thump is (Hz), how long the crack, the thump and
## the echo round the walls last (s), and how loud the echo is; and what note it rings at, if it does (Hz).
const SHOTS := {
	"pistol": {"hz": 150.0, "crack": 0.012, "thump": 0.05, "tail": 0.16, "echo": 0.3, "length": 0.6},
	"smg": {"hz": 185.0, "crack": 0.009, "thump": 0.035, "tail": 0.09, "echo": 0.2, "length": 0.34},
	"shotgun": {"hz": 78.0, "crack": 0.022, "thump": 0.12, "tail": 0.28, "echo": 0.42, "length": 0.95},
	# A ram, not a cartridge: a thud and air, and the steel ringing after.
	"rivet": {"hz": 96.0, "crack": 0.007, "thump": 0.085, "tail": 0.2, "echo": 0.26, "length": 0.8, "ring": 1720.0},
}
## Small mechanical noises, as clicks: [seconds in, pitch (Hz), loudness, how long it rings (s)].
const CLATTER := {
	"dry": [[0.0, 2300.0, 0.6, 0.006], [0.018, 1500.0, 0.3, 0.008]],
	"magazine_out": [[0.0, 1700.0, 0.6, 0.01], [0.07, 620.0, 0.5, 0.03]],
	"magazine_in": [[0.0, 760.0, 0.7, 0.025], [0.05, 1900.0, 0.9, 0.012]],
	"slide": [[0.0, 1250.0, 0.6, 0.03], [0.11, 2100.0, 1.0, 0.016], [0.118, 900.0, 0.7, 0.03]],
	"shell": [[0.0, 980.0, 0.7, 0.02], [0.06, 1750.0, 0.8, 0.012]],
	"pump": [[0.0, 820.0, 0.8, 0.045], [0.05, 1500.0, 0.6, 0.02], [0.21, 700.0, 0.9, 0.05], [0.25, 1800.0, 0.9, 0.018]],
}

static var _cache := {}


static func shot(kind: String) -> AudioStreamRandomizer:
	if not _cache.has(kind):
		var takes: Array[AudioStreamWAV] = []
		for v in TAKES:
			takes.append(_bang(SHOTS[kind], 900 + v))
		_cache[kind] = CombatSounds._randomizer(takes, 1.05)
	return _cache[kind]


static func clatter(kind: String) -> AudioStreamWAV:
	if not _cache.has(kind):
		_cache[kind] = _clicks(CLATTER[kind], 40 + kind.length())
	return _cache[kind]


static func _bang(shape: Dictionary, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var length := int(CombatSounds.RATE * float(shape["length"]))
	var samples := PackedFloat32Array()
	samples.resize(length)
	var hz: float = float(shape["hz"]) * rng.randf_range(0.94, 1.06)
	var crack_time: float = shape["crack"]
	var thump_time: float = shape["thump"]
	var tail_time: float = shape["tail"]
	var echo: float = shape["echo"]
	var crack := CombatSounds.BandPass.new()
	var blast := CombatSounds.BandPass.new()
	var room := CombatSounds.BandPass.new()
	var clang := CombatSounds.BandPass.new()
	var note: float = shape.get("ring", 0.0)
	var phase := 0.0
	for i in length:
		var t := float(i) / CombatSounds.RATE
		var noise := rng.randf_range(-1.0, 1.0)
		phase += TAU * hz * (0.45 + 0.55 * exp(-t / 0.03)) / CombatSounds.RATE
		crack.band_pass(noise, 4200.0, 0.8)
		blast.band_pass(noise, hz * 6.0, 1.0)
		# What comes back off the concourse, duller and a moment later.
		room.band_pass(noise, lerpf(900.0, 260.0, minf(t / 0.4, 1.0)), 1.3)
		var mix := crack.band * exp(-t / crack_time) * 3.2
		mix += blast.band * exp(-t / (thump_time * 0.8)) * 2.2
		mix += sin(phase) * exp(-t / thump_time) * 1.3
		mix += room.band * echo * exp(-t / tail_time) * minf(t / 0.02, 1.0) * 3.0
		if note > 0.0:
			clang.band_pass(noise, note, 0.06)
			mix += clang.band * exp(-t / 0.13) * 1.1
		samples[i] = tanh(mix * minf(t / 0.0004, 1.0) * 1.8) * minf((length - i) / 800.0, 1.0)
	return CombatSounds._to_wav(CombatSounds._normalise(samples, 0.95))


static func _clicks(hits: Array, seed_value: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var last: Array = hits.back()
	var length := int(CombatSounds.RATE * (float(last[0]) + 0.12))
	var samples := PackedFloat32Array()
	samples.resize(length)
	for hit: Array in hits:
		var ring := CombatSounds.BandPass.new()
		var start := int(float(hit[0]) * CombatSounds.RATE)
		for i in range(start, length):
			var t := float(i - start) / CombatSounds.RATE
			ring.band_pass(rng.randf_range(-1.0, 1.0), hit[1], 0.25)
			samples[i] += ring.band * exp(-t / float(hit[3])) * float(hit[2])
	return CombatSounds._to_wav(CombatSounds._normalise(samples, 0.7))

class_name DialogueVoice
extends RefCounted
## Voices for dialogue: short synthesised syllables ("blips") played as text
## appears, so each character sounds like someone without recorded lines.
## Each voice is built once from its settings and cached as an
## AudioStreamRandomizer, which picks a syllable and nudges its pitch on
## every play. Everything plays on the Voices bus.
##
## A voice is a Dictionary; every key is optional:
##   "pitch": base pitch in Hz (90 gruff .. 180 young), default 125.
##   "vowels": which vowels the syllables use, e.g. "aou" for a dark voice.
##   "rasp": 0..1, breath and grit mixed into the tone.
##   "rate": speaking speed, 1 is normal; slower voices also drawl.
##   "wobble": 0..1, how much each syllable's pitch slides.

const MIX_RATE := 22050
const SYLLABLES := 6
## Vowel -> first two formants (Hz), from averaged adult speech.
const FORMANTS := {
	"a": Vector2(730.0, 1090.0),
	"e": Vector2(530.0, 1840.0),
	"i": Vector2(300.0, 2200.0),
	"o": Vector2(570.0, 840.0),
	"u": Vector2(320.0, 900.0),
}
const DEFAULT := {"pitch": 125.0, "vowels": "aeiou", "rasp": 0.15, "rate": 1.0, "wobble": 0.3}

static var _cache := {}


## Characters revealed per second for this voice.
static func chars_per_second(voice: Dictionary) -> float:
	return 42.0 * float(voice.get("rate", 1.0))


## The cached, randomised syllable stream for a voice.
static func stream_for(voice: Dictionary) -> AudioStreamRandomizer:
	var settings := DEFAULT.duplicate()
	settings.merge(voice, true)
	var key := var_to_str(settings)
	if _cache.has(key):
		return _cache[key]
	var randomizer := AudioStreamRandomizer.new()
	randomizer.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	randomizer.random_pitch = 1.07
	randomizer.random_volume_offset_db = 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var vowels: String = settings["vowels"]
	for i in SYLLABLES:
		var vowel := vowels[i % vowels.length()]
		randomizer.add_stream(-1, _syllable(settings, vowel, rng))
	_cache[key] = randomizer
	return randomizer


## Plays one syllable on `player` (2D or 3D), cutting off the last.
static func blip(player: Node, voice: Dictionary) -> void:
	if player == null or not player.is_inside_tree():
		return
	var stream := stream_for(voice)
	if player.get("stream") != stream:
		player.set("stream", stream)
	player.call("play")


## Mutters `syllables` blips in a row with natural gaps: background chatter.
static func babble(player: Node, voice: Dictionary, syllables: int) -> void:
	var rate: float = voice.get("rate", 1.0)
	for i in syllables:
		if player == null or not is_instance_valid(player) or not player.is_inside_tree():
			return
		blip(player, voice)
		var gap := randf_range(0.09, 0.16) / rate
		if randf() < 0.15:
			gap += 0.25  # A pause between words.
		await player.get_tree().create_timer(gap).timeout


static func _syllable(settings: Dictionary, vowel: String, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var rate: float = settings["rate"]
	var length := rng.randf_range(0.07, 0.1) / clampf(rate, 0.6, 1.5)
	var count := int(length * MIX_RATE)
	var pitch: float = settings["pitch"] * rng.randf_range(0.93, 1.08)
	var wobble: float = settings["wobble"]
	var rasp: float = settings["rasp"]
	var formants: Vector2 = FORMANTS.get(vowel, FORMANTS["a"])
	# Small speakers can't sound like big ones: shift formants with pitch a bit.
	formants *= lerpf(0.9, 1.15, clampf((pitch - 90.0) / 100.0, 0.0, 1.0))
	var consonant := rng.randf() < 0.6
	var r1 := _resonator(formants.x, 90.0)
	var r2 := _resonator(formants.y, 140.0)
	var y1 := [0.0, 0.0]
	var y2 := [0.0, 0.0]
	var phase := 0.0
	var samples := PackedFloat32Array()
	samples.resize(count)
	var peak := 0.0001
	for n in count:
		var t := float(n) / count
		# Pitch slides down through the syllable, like a spoken word.
		var f0 := pitch * (1.0 + wobble * 0.12 * (0.5 - t))
		phase = fmod(phase + f0 / MIX_RATE, 1.0)
		var source := (1.0 - 2.0 * phase) * (1.0 - rasp * 0.6) + rng.randf_range(-1.0, 1.0) * rasp * 0.8
		var noise := 0.0
		if consonant and t < 0.14:
			noise = rng.randf_range(-1.0, 1.0) * (1.0 - t / 0.14) * 1.5
			source *= t / 0.14
		var a: float = r1.z * source + r1.x * y1[0] + r1.y * y1[1]
		y1[1] = y1[0]
		y1[0] = a
		var b: float = r2.z * (source + noise) + r2.x * y2[0] + r2.y * y2[1]
		y2[1] = y2[0]
		y2[0] = b
		var envelope := minf(t / 0.06, 1.0) * (1.0 - smoothstep(0.55, 1.0, t))
		var value := (a + b * 0.6 + noise * 0.05) * envelope
		samples[n] = value
		peak = maxf(peak, absf(value))
	var data := PackedByteArray()
	data.resize(count * 2)
	var gain := 0.7 / peak
	for n in count:
		data.encode_s16(n * 2, int(clampf(samples[n] * gain, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


## Two-pole resonator at `frequency` with `bandwidth` (Hz): (a1, a2, gain).
static func _resonator(frequency: float, bandwidth: float) -> Vector3:
	var r := exp(-PI * bandwidth / MIX_RATE)
	var a1 := 2.0 * r * cos(TAU * frequency / MIX_RATE)
	var a2 := -r * r
	return Vector3(a1, a2, 1.0 - r)

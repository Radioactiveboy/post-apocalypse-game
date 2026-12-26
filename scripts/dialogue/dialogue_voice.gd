class_name DialogueVoice
extends RefCounted
## Voices for dialogue: a made-up language spoken as text appears, so each
## character sounds like someone without recorded lines.
##
## Each voice gets a bank of syllables, synthesised once like a tiny speech
## synthesiser: a glottal pulse (not a buzzy saw) with jitter and breath,
## shaped by four vocal-tract formants that glide from a consonant into the
## vowel (b, d, g, p, t, k, s, sh, f, h, m, n, l, r, w, y), sometimes into a
## second vowel or a nasal ending, and a touch of small-room echo.
##
## plan() turns a line into spoken syllables with intonation: one syllable per
## syllable of each word, the same word always "said" with the same sounds,
## pitch falling through a sentence, rising for questions and before commas,
## louder for exclamations and CAPS, trailing off on "...", and stressing the
## first syllable of longer words. speak() plays one.
##
## A voice is a Dictionary; every key is optional:
##   "pitch": base pitch in Hz (90 gruff .. 180 young), default 125.
##   "vowels": which vowels the syllables lean on, e.g. "aou" for a dark voice.
##   "rasp": 0..1, breath, grit and creak in the voice.
##   "rate": speaking speed, 1 is normal; slower voices also drawl.
##   "wobble": 0..1, how much pitch moves within and between syllables.
## Everything plays on the Voices bus.

const MIX_RATE := 22050
const SYLLABLES := 14
## Syllables built per frame while a bank fills (see warm_up).
const BUILD_PER_FRAME := 1
## On each syllable: its sounds and how long they last, for the speaker's face.
const MOUTH_META := &"mouth"
const DEFAULT := {"pitch": 125.0, "vowels": "aeiou", "rasp": 0.15, "rate": 1.0, "wobble": 0.3}
## Vowel -> F1, F2, F3 (Hz), averaged adult speech (Peterson & Barney).
const VOWELS := {
	"a": Vector3(730.0, 1090.0, 2440.0),
	"e": Vector3(530.0, 1840.0, 2480.0),
	"i": Vector3(300.0, 2200.0, 2950.0),
	"o": Vector3(570.0, 840.0, 2410.0),
	"u": Vector3(330.0, 950.0, 2250.0),
	"@": Vector3(500.0, 1450.0, 2500.0),
}
## Consonant onsets: kind, formant locus (F1, F2, F3) the vowel glides from,
## and for noisy ones the centre of their hiss or burst (Hz).
const CONSONANTS := {
	"b": ["voiced_stop", Vector3(250.0, 800.0, 2200.0), 600.0],
	"d": ["voiced_stop", Vector3(250.0, 1700.0, 2600.0), 3200.0],
	"g": ["voiced_stop", Vector3(250.0, 2000.0, 2300.0), 1800.0],
	"p": ["stop", Vector3(250.0, 800.0, 2200.0), 700.0],
	"t": ["stop", Vector3(250.0, 1700.0, 2600.0), 4200.0],
	"k": ["stop", Vector3(250.0, 2000.0, 2300.0), 2000.0],
	"s": ["fricative", Vector3(300.0, 1700.0, 2700.0), 6000.0],
	"sh": ["fricative", Vector3(300.0, 1900.0, 2400.0), 3000.0],
	"f": ["fricative", Vector3(300.0, 900.0, 2300.0), 5000.0],
	"h": ["breath", Vector3.ZERO, 0.0],
	"m": ["nasal", Vector3(250.0, 1000.0, 2200.0), 0.0],
	"n": ["nasal", Vector3(250.0, 1600.0, 2600.0), 0.0],
	"l": ["liquid", Vector3(360.0, 1100.0, 2700.0), 0.0],
	"r": ["liquid", Vector3(330.0, 1200.0, 1650.0), 0.0],
	"w": ["liquid", Vector3(300.0, 650.0, 2200.0), 0.0],
	"y": ["liquid", Vector3(270.0, 2100.0, 3000.0), 0.0],
}
## How often each onset comes up (repeats weight it); "" is a bare vowel.
const ONSETS: Array[String] = [
	"b", "d", "g", "p", "t", "t", "k", "k", "s", "s", "sh", "f", "h",
	"m", "m", "n", "n", "l", "l", "r", "r", "w", "y", "", "", "",
]
## Wet level and delays (seconds) of the small-room echo baked into syllables.
const ROOM_TAPS := [Vector2(0.011, 0.22), Vector2(0.019, 0.16), Vector2(0.029, 0.11), Vector2(0.043, 0.07)]
const ROOM_TAIL := 0.06
## Most syllables a second anyone says; extra syllables of long words are
## skipped rather than gabbled.
const MAX_SYLLABLES_PER_SECOND := 8.5
## Speech level, as RMS, every syllable is set to.
const TARGET_RMS := 0.16

## Voice key -> Array of AudioStreamWAV, filled over a few frames.
static var _banks := {}
static var _building := {}


## Characters revealed per second for this voice.
static func chars_per_second(voice: Dictionary) -> float:
	return 34.0 * float(voice.get("rate", 1.0))


## Starts building a voice's syllables in the background, a few per frame,
## so the first line doesn't hitch.
static func warm_up(voice: Dictionary) -> void:
	var key := _key(voice)
	if _building.has(key) or _bank(voice).size() >= SYLLABLES:
		return
	_building[key] = true
	var tree := Engine.get_main_loop() as SceneTree
	while _bank(voice).size() < SYLLABLES:
		for i in BUILD_PER_FRAME:
			_grow(voice)
		if tree == null:
			continue
		await tree.process_frame
	_building.erase(key)


## Plays syllable `id` (any int; the same id is the same sound) of a voice on
## `player` (an AudioStreamPlayer or AudioStreamPlayer3D), `pitch` times its
## natural pitch and `volume_db` louder than the player's own volume. If
## `player` belongs to a character their mouth moves with it; for one that
## doesn't (the conversation window's), the syllable is returned for that.
static func speak(player: Node, voice: Dictionary, id: int, pitch := 1.0, volume_db := 0.0) -> AudioStream:
	if player == null or not is_instance_valid(player) or not player.is_inside_tree():
		return null
	var bank := _bank(voice)
	if bank.is_empty():
		_grow(voice)
	elif bank.size() < SYLLABLES:
		warm_up(voice)
	var wobble: float = voice.get("wobble", DEFAULT["wobble"])
	player.set("stream", bank[absi(id) % bank.size()])
	player.set("pitch_scale", clampf(pitch, 0.6, 1.6) * (1.0 + (wobble - 0.3) * 0.03 * sin(float(id))))
	# Offsets are from the player's own level, remembered the first time.
	if not player.has_meta(&"voice_base_db"):
		player.set_meta(&"voice_base_db", player.get("volume_db"))
	player.set("volume_db", float(player.get_meta(&"voice_base_db")) + volume_db)
	player.call("play")
	var said := player.get("stream") as AudioStream
	var face := CharacterFace.of(player)
	if face:
		face.speak(said, pitch, volume_db)
	return said


## One random syllable at a natural pitch.
static func blip(player: Node, voice: Dictionary) -> void:
	speak(player, voice, randi(), randf_range(0.96, 1.05))


## How a line is spoken: one entry per syllable, in order, each
## {"at": index of the character that triggers it, "id": syllable,
## "pitch": pitch_scale, "db": volume offset}.
static func plan(text: String, voice: Dictionary) -> Array[Dictionary]:
	var wobble: float = voice.get("wobble", DEFAULT["wobble"])
	var swing := 0.6 + wobble
	var spoken: Array[Dictionary] = []
	var sentence: Array[Dictionary] = []
	var i := 0
	var length := text.length()
	while i < length:
		var c := text[i]
		if _is_letter(c):
			var start := i
			while i < length and (_is_letter(text[i]) or text[i] == "'"):
				i += 1
			_add_word(sentence, text.substr(start, i - start), start, swing)
			continue
		if c == "," or c == ";" or c == ":" or c == "-":
			if not sentence.is_empty():
				# Continuation rise before a pause.
				sentence[-1]["pitch"] += 0.05 * swing
				sentence[-1]["pause"] = true
		elif c == "." or c == "!" or c == "?":
			var mark := c
			var dots := 0
			while i < length and text[i] in ".!?":
				if text[i] == ".":
					dots += 1
				if text[i] != ".":
					mark = text[i]
				i += 1
			_shape_sentence(sentence, "..." if dots >= 2 and mark == "." else mark, swing)
			spoken.append_array(sentence)
			sentence = []
			continue
		i += 1
	_shape_sentence(sentence, "", swing)
	spoken.append_array(sentence)
	# Thin out syllables that would come too fast, but never a word's first.
	var min_gap := chars_per_second(voice) / MAX_SYLLABLES_PER_SECOND
	var kept: Array[Dictionary] = []
	var last_at := -1000.0
	for syllable in spoken:
		if syllable.get("first", false) or float(syllable["at"]) - last_at >= min_gap:
			kept.append(syllable)
			last_at = float(syllable["at"])
	return kept


## Mutters `syllables` syllables in a row with natural gaps and intonation:
## background chatter.
static func babble(player: Node, voice: Dictionary, syllables: int) -> void:
	var rate: float = voice.get("rate", 1.0)
	var question := randf() < 0.25
	var first_id := randi()
	for i in syllables:
		if player == null or not is_instance_valid(player) or not player.is_inside_tree():
			return
		var t := float(i) / maxf(syllables - 1, 1)
		var pitch := 1.06 - 0.12 * t + randf_range(-0.02, 0.02)
		if question and i >= syllables - 2:
			pitch += 0.1 * (i - syllables + 3)
		var volume := -2.5 * t * t if not question else 0.0
		speak(player, voice, first_id + i * 7919, pitch, volume)
		var gap := randf_range(0.1, 0.16) / rate
		if randf() < 0.18:
			gap += randf_range(0.18, 0.3)  # A pause between words.
		await player.get_tree().create_timer(gap).timeout


static func _add_word(sentence: Array[Dictionary], word: String, start: int, swing: float) -> void:
	var lower := word.to_lower()
	var count := _syllable_count(lower)
	var shouted := word.length() >= 2 and word == word.to_upper() and word != "I"
	for s in count:
		var syllable := {
			"at": start + int(float(s) * word.length() / count),
			"id": absi(hash(lower + ":" + str(s))),
			"pitch": 1.0,
			"db": 0.0,
			"first": s == 0,
		}
		if (count > 1 and s == 0) or (count == 1 and word.length() >= 5):
			syllable["pitch"] += 0.035 * swing
			syllable["db"] += 1.5
		if shouted:
			syllable["pitch"] += 0.07
			syllable["db"] += 3.0
		# A little life, the same every time the word is said.
		syllable["pitch"] += (float(syllable["id"] % 101) / 100.0 - 0.5) * 0.03 * swing
		sentence.append(syllable)


## Declination, then the shape of the ending: "?", "!", "..." or "." / "".
static func _shape_sentence(sentence: Array[Dictionary], ending: String, swing: float) -> void:
	var n := sentence.size()
	if n == 0:
		return
	for i in n:
		var t := float(i) / maxf(n - 1, 1)
		sentence[i]["pitch"] += (0.06 - 0.12 * t) * swing
	var last: Dictionary = sentence[n - 1]
	match ending:
		"?":
			last["pitch"] += 0.16 * swing
			if n > 1:
				sentence[n - 2]["pitch"] += 0.06 * swing
		"!":
			for syllable in sentence:
				syllable["pitch"] += 0.05
				syllable["db"] += 2.0
			last["pitch"] += 0.04
		"...":
			for k in mini(3, n):
				var syllable: Dictionary = sentence[n - 1 - k]
				syllable["pitch"] -= 0.03 * (3 - k)
				syllable["db"] -= 1.5 * (3 - k)
		_:
			last["pitch"] -= 0.03 * swing
			last["db"] -= 1.0


static func _syllable_count(word: String) -> int:
	var count := 0
	var in_vowel := false
	for c in word:
		var vowel := c in "aeiouy"
		if vowel and not in_vowel:
			count += 1
		in_vowel = vowel
	if count > 1 and word.ends_with("e") and not word.ends_with("le") and not word.ends_with("ee"):
		count -= 1
	return clampi(count, 1, 4)


static func _is_letter(c: String) -> bool:
	return c.to_lower() != c.to_upper() or c.is_valid_int()


static func _key(voice: Dictionary) -> String:
	var settings := DEFAULT.duplicate()
	settings.merge(voice, true)
	return var_to_str(settings)


static func _bank(voice: Dictionary) -> Array:
	var key := _key(voice)
	if not _banks.has(key):
		_banks[key] = []
	return _banks[key]


## Adds the next syllable to a voice's bank.
static func _grow(voice: Dictionary) -> void:
	var bank := _bank(voice)
	if bank.size() >= SYLLABLES:
		return
	var settings := DEFAULT.duplicate()
	settings.merge(voice, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(_key(voice)) + bank.size() * 7349
	bank.append(_syllable(settings, bank.size(), rng))


static func _syllable(settings: Dictionary, index: int, rng: RandomNumberGenerator) -> AudioStreamWAV:
	var rate := clampf(float(settings["rate"]), 0.6, 1.5)
	var base_pitch: float = settings["pitch"]
	var wobble: float = settings["wobble"]
	var rasp: float = settings["rasp"]
	var vowels: String = settings["vowels"]
	if vowels.is_empty():
		vowels = "a"
	# A smaller speaker has a shorter tract: higher formants.
	var tract := lerpf(0.94, 1.2, clampf((base_pitch - 90.0) / 100.0, 0.0, 1.0))

	var onset := ONSETS[rng.randi() % ONSETS.size()]
	var kind := ""
	var locus := Vector3.ZERO
	var noise_hz := 0.0
	if onset != "":
		var spec: Array = CONSONANTS[onset]
		kind = spec[0]
		locus = spec[1]
		noise_hz = spec[2]
	var letter_a := vowels[(index + rng.randi() % 2) % vowels.length()]
	if not VOWELS.has(letter_a):
		letter_a = "a"
	var letter_b := letter_a
	if rng.randf() < 0.22:
		letter_b = "iuei@"[rng.randi() % 5]
	var vowel_a: Vector3 = VOWELS[letter_a]
	var vowel_b: Vector3 = VOWELS[letter_b]
	var coda := rng.randf() < 0.22

	# Segment lengths (seconds).
	var onset_len := 0.0
	match kind:
		"stop", "voiced_stop":
			onset_len = 0.032
		"fricative":
			onset_len = 0.06 if onset == "s" or onset == "sh" else 0.04
		"breath":
			onset_len = 0.035
		"nasal", "liquid":
			onset_len = 0.04
	var vowel_len := rng.randf_range(0.055, 0.085) / rate
	var coda_len := 0.03 if coda else 0.0
	var voiced_end := onset_len + vowel_len + coda_len
	var total_len := voiced_end + ROOM_TAIL
	var count := int(total_len * MIX_RATE)

	var pitch := base_pitch * rng.randf_range(0.95, 1.05)
	var slide := wobble * rng.randf_range(0.04, 0.14)
	var breath := 0.04 + rasp * 0.45
	var jitter := 0.006 + rasp * 0.025
	var creak := maxf(rasp - 0.25, 0.0) * 0.9

	var samples := PackedFloat32Array()
	samples.resize(count)
	# Formant resonator states and coefficients (cascade, Klatt style).
	var y1a := 0.0
	var y1b := 0.0
	var y2a := 0.0
	var y2b := 0.0
	var y3a := 0.0
	var y3b := 0.0
	var y4a := 0.0
	var y4b := 0.0
	var c1 := Vector3.ZERO
	var c2 := Vector3.ZERO
	var c3 := Vector3.ZERO
	var c4 := _resonator(3400.0 * tract, 260.0)
	var noise_res := _resonator(maxf(noise_hz, 500.0), maxf(noise_hz * 0.35, 300.0))
	var na := 0.0
	var nb := 0.0
	var phase := 0.0
	var period_gain := 1.0
	var period_f0 := pitch
	var previous_flow := 0.0
	var dt := 1.0 / MIX_RATE
	var block := 0
	var av := 0.0
	var ah := 0.0
	var af := 0.0
	var nasal := 0.0
	for n in count:
		var t := n * dt
		if block == 0:
			block = 32
			# Where the tract is, and what's sounding, at this point.
			var formants := vowel_a
			var u := clampf((t - onset_len) / maxf(vowel_len, 0.001), 0.0, 1.0)
			if vowel_b != vowel_a:
				formants = vowel_a.lerp(vowel_b, smoothstep(0.35, 1.0, u))
			var into := t - onset_len
			if kind != "" and kind != "breath" and into < 0.045:
				var glide := smoothstep(-onset_len, 0.045, into)
				formants = locus.lerp(formants, glide)
			nasal = 0.0
			if kind == "nasal" and into < 0.0:
				nasal = 1.0
			if coda and t > onset_len + vowel_len:
				nasal = smoothstep(onset_len + vowel_len, onset_len + vowel_len + 0.015, t)
				formants = formants.lerp(Vector3(260.0, 1300.0, 2400.0), nasal)
			formants *= tract
			var widen := 1.0 + nasal * 1.5
			c1 = _resonator(formants.x, (70.0 + rasp * 40.0) * widen)
			c2 = _resonator(formants.y, 100.0 * widen)
			c3 = _resonator(formants.z, 160.0 * widen)
			# Source levels.
			av = 0.0
			ah = breath
			af = 0.0
			match kind:
				"stop":
					if into < -0.023:
						ah = 0.0  # Closure: silence.
					elif into < -0.016:
						af = 1.4  # Burst.
						ah = 0.0
					elif into < 0.0:
						ah = 0.9  # Aspiration.
				"voiced_stop":
					if into < -0.012:
						av = 0.12  # Voice bar under the closure.
						ah = 0.0
					elif into < -0.004:
						af = 0.8
						av = 0.3
				"fricative":
					if into < 0.0:
						af = 0.9 * smoothstep(-onset_len, -onset_len + 0.02, into)
						av = 0.25 if onset == "f" else 0.0
				"breath":
					if into < 0.0:
						ah = 1.0 * smoothstep(-onset_len, -onset_len + 0.015, into)
				"nasal":
					if into < 0.0:
						av = 0.45
				"liquid":
					if into < 0.0:
						av = 0.6 + 0.4 * smoothstep(-onset_len, 0.0, into)
			if into >= 0.0 and t < voiced_end:
				av = 1.0 - nasal * 0.45
				av *= minf(into / 0.012, 1.0) if kind == "" else 1.0
			if t >= voiced_end:
				av = 0.0
				ah = 0.0
				af = 0.0
			elif t > voiced_end - 0.025:
				var close := (voiced_end - t) / 0.025
				av *= close
				ah = maxf(ah * close, breath * 0.5 * (1.0 - close))
		block -= 1

		# Glottal pulse: an asymmetric flow pulse, differentiated (lip radiation).
		var u_t := clampf((t - onset_len) / maxf(vowel_len, 0.001), 0.0, 1.0)
		var f0 := pitch * (1.0 + slide * (0.6 - u_t) + 0.04 * (1.0 - minf(t / 0.03, 1.0)))
		phase += period_f0 * dt
		if phase >= 1.0:
			phase -= 1.0
			period_f0 = f0 * (1.0 + rng.randf_range(-jitter, jitter))
			period_gain = 1.0 + rng.randf_range(-0.08, 0.08) * (1.0 + rasp)
			if creak > 0.0 and rng.randf() < creak:
				period_gain *= 0.55
		var flow := 0.0
		if phase < 0.42:
			flow = 0.5 - 0.5 * cos(PI * phase / 0.42)
		elif phase < 0.62:
			flow = cos(PI * 0.5 * (phase - 0.42) / 0.2)
		var source := (flow - previous_flow) * 8.0 * period_gain
		previous_flow = flow
		var white := rng.randf_range(-1.0, 1.0)
		# Breath rides on the pulse, like air through vibrating folds.
		var aspiration := white * ah * (0.35 + 0.65 * flow)
		var excitation := source * av + aspiration * 0.5

		var o1 := c1.z * excitation + c1.x * y1a + c1.y * y1b
		y1b = y1a
		y1a = o1
		var o2 := c2.z * o1 + c2.x * y2a + c2.y * y2b
		y2b = y2a
		y2a = o2
		var o3 := c3.z * o2 + c3.x * y3a + c3.y * y3b
		y3b = y3a
		y3a = o3
		var o4 := c4.z * o3 + c4.x * y4a + c4.y * y4b
		y4b = y4a
		y4a = o4
		# Hiss and bursts go through their own resonance, past the vowel.
		var hiss := noise_res.z * white * af + noise_res.x * na + noise_res.y * nb
		nb = na
		na = hiss
		samples[n] = o4 + hiss * 0.35

	# Level: set the voiced part to a common loudness, then the room echo.
	var energy := 0.0
	var voiced := maxi(int(voiced_end * MIX_RATE), 1)
	for n in voiced:
		energy += samples[n] * samples[n]
	var gain := TARGET_RMS / maxf(sqrt(energy / voiced), 0.00001)
	var tap_at := PackedInt32Array()
	var tap_gain := PackedFloat32Array()
	for tap: Vector2 in ROOM_TAPS:
		tap_at.append(int(tap.x * MIX_RATE))
		tap_gain.append(tap.y)
	var dry := PackedFloat32Array()
	dry.resize(count)
	var lowpassed := 0.0
	var data := PackedByteArray()
	data.resize(count * 2)
	var fade_from := count - int(0.01 * MIX_RATE)
	for n in count:
		# A gentle top-end roll-off so nothing whistles.
		lowpassed += (samples[n] - lowpassed) * 0.55
		dry[n] = lowpassed * gain
		var value := dry[n]
		for k in tap_at.size():
			if n >= tap_at[k]:
				value += dry[n - tap_at[k]] * tap_gain[k]
		if n >= fade_from:
			value *= float(count - n) / (count - fade_from)
		# Soft clip: loud syllables round off instead of cracking.
		value = value / (1.0 + absf(value)) * 1.6
		data.encode_s16(n * 2, int(clampf(value, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	# What a mouth does to say it (CharacterFace).
	wav.set_meta(MOUTH_META, {"onset": onset, "vowel": letter_a, "to": letter_b, "coda": coda, "onset_len": onset_len, "vowel_len": vowel_len})
	return wav


## Two-pole resonator at `frequency` with `bandwidth` (Hz): (a1, a2, gain),
## scaled to unity gain at 0 Hz, as in a Klatt cascade synthesiser.
static func _resonator(frequency: float, bandwidth: float) -> Vector3:
	var f := minf(frequency, MIX_RATE * 0.45)
	var r := exp(-PI * bandwidth / MIX_RATE)
	var a1 := 2.0 * r * cos(TAU * f / MIX_RATE)
	var a2 := -r * r
	return Vector3(a1, a2, 1.0 - a1 - a2)

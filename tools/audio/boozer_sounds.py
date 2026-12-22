"""Renders the Baseline Boozer's sounds to Ogg Vorbis files.

    pub_murmur       a room of people talking over each other (loops)
    jukebox          the jukebox's one song: a koto over slow synth chords,
                     sub bass and a machine beat (loops)
    glass_clink_1..3 glasses knocked together or set down on the bar
    glass_smash      one that didn't make it
    pour             a drink poured, the note rising as the glass fills
    gulp             a long swallow and the breath after it
    bar_bell         the brass bell over the bar
    cheer            the whole room at once
    dice_roll        two dice out of a tin cup onto the table
    dart_1..3        a dart going into the board
    bolt             a stiff bolt drawn back and a steel door dragged open
    tap              a tap coughing, then running
    power_down       the lights and the coolers dying
    power_up         and coming back

    pip install numpy scipy
    python3 tools/audio/boozer_sounds.py assets/audio/boozer
    python3 tools/audio/boozer_sounds.py assets/audio/boozer jukebox  # just that
    python3 tools/audio/boozer_sounds.py assets/audio/boozer toilets  # bolt and tap
"""

import sys
from pathlib import Path

import numpy as np
from scipy import signal

sys.path.insert(0, str(Path(__file__).parent))
from world_sounds import SR, bandpass, fade_out, highpass, lowpass, noise, place, room, secs, thump, write  # noqa: E402

RNG = np.random.default_rng(1977)
VOWELS = [(700, 1150, 2500), (480, 1750, 2500), (320, 2200, 2900), (520, 900, 2400), (350, 780, 2300), (600, 1300, 2450)]


def add_wrapped(target: np.ndarray, x: np.ndarray, start: float, gain: float = 1.0) -> None:
	"""Mixes `x` in from `start` seconds, wrapping round the end so it loops."""
	index = (int(start * SR) + np.arange(len(x))) % len(target)
	np.add.at(target, index, x * gain)


def loop_room(x: np.ndarray, length: float, decay: float, wet: float, lo: float, hi: float) -> np.ndarray:
	"""room() for a loop: the tail runs round into the start."""
	wide = room(x, length, decay, wet, lo, hi)
	out = wide[:len(x)].copy()
	tail = wide[len(x):]
	out[:len(tail)] += tail
	return out


# --- Voices ---------------------------------------------------------------

def syllable(pitch: float, glide: float, length: float, vowel, breath: float = 0.15) -> np.ndarray:
	"""A voiced syllable: a buzzing throat through three formants."""
	n = int(length * SR)
	t = secs(n)
	f0 = pitch * (1.0 + glide * t / length) * (1.0 + 0.012 * np.sin(2 * np.pi * 5.2 * t + RNG.uniform(0, 6)))
	phase = np.cumsum(f0) / SR
	buzz = 1.0 - 2.0 * (phase % 1.0)
	source = lowpass(buzz, 1800.0, 1) + noise(length)[:n] * breath
	out = np.zeros(n)
	for k, f in enumerate(vowel):
		b, a = signal.iirpeak(f * RNG.uniform(0.95, 1.05), 5.0 + k * 2, fs=SR)
		out += signal.lfilter(b, a, source) * [1.0, 0.55, 0.22][k]
	attack = min(0.03, length * 0.25)
	return out * np.minimum(t / attack, 1.0) * np.minimum((length - t) / (length * 0.4), 1.0)


def pub_murmur(length: float = 24.0) -> np.ndarray:
	out = np.zeros(int(length * SR))
	for v in range(13):
		pitch = RNG.uniform(85, 150) if v < 10 else RNG.uniform(170, 220)
		gain = RNG.uniform(0.35, 1.0)
		t = RNG.uniform(0, length)
		end = t + length
		while t < end - 1.0:
			# A phrase: a run of syllables falling in pitch, then listening.
			count = RNG.integers(4, 13)
			for k in range(count):
				size = RNG.uniform(0.09, 0.22)
				stress = RNG.uniform(0.5, 1.0)
				p = pitch * (1.12 - 0.25 * k / count) * RNG.uniform(0.95, 1.07)
				add_wrapped(out, syllable(p, RNG.uniform(-0.12, 0.05), size, VOWELS[RNG.integers(len(VOWELS))]), t % length, gain * stress)
				t += size * RNG.uniform(0.85, 1.25)
			t += RNG.uniform(0.6, 3.2)
	out = loop_room(lowpass(out, 2200.0, 1), 0.7, 0.16, 0.8, 200, 3000)
	for _ in range(9):
		add_wrapped(out, glass_clink(), RNG.uniform(0, length), np.std(out) * RNG.uniform(0.8, 1.8))
	return out


def cheer() -> np.ndarray:
	out = np.zeros(int(2.4 * SR))
	for v in range(16):
		pitch = RNG.uniform(130, 230) * (1.5 if v % 5 == 0 else 1.0)
		length = RNG.uniform(1.0, 1.7)
		voice = syllable(pitch, RNG.uniform(0.1, 0.35), length, (560, 1700, 2500), 0.4)
		place(out, np.tanh(voice * 2.0), RNG.uniform(0.0, 0.28), RNG.uniform(0.4, 1.0))
	for _ in range(5):
		place(out, glass_clink(), RNG.uniform(0.2, 1.2), 0.8)
	return room(out, 0.7, 0.16, 0.6, 200, 4000)


def gulp() -> np.ndarray:
	out = np.zeros(int(1.5 * SR))
	for k in range(3):
		t = secs(int(0.11 * SR))
		f = 210 + 260 * np.exp(-((t - 0.05) / 0.025) ** 2)
		bubble = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-((t - 0.05) / 0.028) ** 2)
		place(out, bubble + bandpass(noise(0.11), 300, 1200)[:len(t)] * 0.25 * np.exp(-((t - 0.04) / 0.02) ** 2), 0.05 + k * 0.27, 1.0 - k * 0.12)
	breath = bandpass(noise(0.5), 500, 2600)
	t = secs(len(breath))
	place(out, breath * np.minimum(t / 0.05, 1.0) * np.exp(-t / 0.13), 0.88, 0.3)
	return room(out, 0.25, 0.05, 0.2)


# --- Glass, metal, wood -----------------------------------------------------

def ring(freqs, decays, gains, length: float) -> np.ndarray:
	t = secs(int(length * SR))
	out = np.zeros(len(t))
	for f, d, g in zip(freqs, decays, gains):
		out += np.sin(2 * np.pi * f * t + RNG.uniform(0, 6)) * np.exp(-t / d) * g
	return out * np.minimum(t / 0.0006, 1.0)


def glass_clink() -> np.ndarray:
	base = RNG.uniform(1700, 2600)
	ratios = np.array([1.0, 2.32, 4.25, 6.63])
	out = ring(base * ratios, [0.11, 0.07, 0.04, 0.02], [1.0, 0.6, 0.4, 0.25], 0.5)
	second = ring(base * 1.17 * ratios, [0.09, 0.05, 0.03, 0.02], [0.6, 0.4, 0.3, 0.2], 0.4)
	place(out, second, 0.004, 0.8)
	return out


def glass_smash() -> np.ndarray:
	out = np.zeros(int(1.4 * SR))
	burst = highpass(noise(0.12), 2200) * np.exp(-secs(int(0.12 * SR)) / 0.02)
	place(out, burst, 0.0, 0.7)
	for _ in range(46):
		at = RNG.exponential(0.16)
		f = RNG.uniform(2400, 8200)
		place(out, ring([f, f * 1.83, f * 2.6], [0.05, 0.03, 0.02], [1.0, 0.5, 0.3], 0.25), at, 0.35 * np.exp(-at / 0.35) * RNG.uniform(0.3, 1.0))
	return room(out, 0.5, 0.1, 0.35)


def bar_bell() -> np.ndarray:
	out = np.zeros(int(3.0 * SR))
	for k in range(3):
		strike = ring([880, 1056, 1320, 1760, 2390, 3520], [0.9, 0.7, 0.55, 0.5, 0.25, 0.12], [0.7, 0.5, 0.45, 0.6, 0.35, 0.25], 2.2)
		place(out, strike, k * 0.27, [0.8, 0.9, 1.0][k])
	return room(out, 0.6, 0.14, 0.3)


def pour() -> np.ndarray:
	length = 2.6
	n = int(length * SR)
	t = secs(n)
	splash = noise(length)[:n]
	out = np.zeros(n)
	# The air left in the glass sings higher as it fills: filter in short steps.
	step = int(0.04 * SR)
	window = np.hanning(step * 2)
	for i in range(0, n - step * 2, step):
		done = i / n
		f = 420 + 1500 * done ** 1.7
		b, a = signal.iirpeak(f, 5.0, fs=SR)
		out[i:i + step * 2] += signal.lfilter(b, a, splash[i:i + step * 2]) * window
	fizz = highpass(noise(length)[:n], 4000) * 0.05
	bubbles = np.zeros(n)
	for _ in range(150):
		f = RNG.uniform(500, 1700)
		place(bubbles, ring([f], [0.012], [1.0], 0.06), RNG.uniform(0.05, length - 0.3), RNG.uniform(0.02, 0.12))
	out = (out / np.max(np.abs(out)) + fizz + bubbles) * np.minimum(t / 0.08, 1.0) * np.minimum((length - t) / 0.25, 1.0)
	return room(out, 0.25, 0.05, 0.2)


def dice_roll() -> np.ndarray:
	out = np.zeros(int(1.3 * SR))
	for k in range(9):
		knock = ring([RNG.uniform(1500, 2100), RNG.uniform(3000, 3900)], [0.008, 0.005], [1.0, 0.7], 0.06)
		place(out, knock, k * 0.052 + RNG.uniform(0, 0.02), 0.45)
	at = 0.55
	gap = 0.13
	for k in range(9):
		knock = ring([RNG.uniform(900, 1500), RNG.uniform(2100, 3100)], [0.012, 0.006], [1.0, 0.6], 0.07)
		place(out, knock + np.pad(thump(0.05, 180, 0.01), (0, len(knock) - int(0.05 * SR))) * 0.5, at, 0.9 * 0.85 ** k)
		at += gap * RNG.uniform(0.4, 1.0)
		gap *= 0.8
	return room(out, 0.25, 0.05, 0.25)


def dart() -> np.ndarray:
	out = np.zeros(int(0.35 * SR))
	place(out, thump(0.12, RNG.uniform(150, 190), 0.018), 0.0, 1.0)
	place(out, bandpass(noise(0.03), 900, 4200) * np.exp(-secs(int(0.03 * SR)) / 0.005), 0.0, 0.8)
	t = secs(int(0.2 * SR))
	place(out, np.sin(2 * np.pi * 88 * t) * np.exp(-t / 0.05), 0.005, 0.25)
	return room(out, 0.2, 0.04, 0.2)


def bolt() -> np.ndarray:
	out = np.zeros(int(1.9 * SR))
	# The bolt grinds along its keep, sticking twice, and hits the stop.
	for at, size in ((0.0, 0.13), (0.2, 0.09), (0.34, 0.16)):
		grind = bandpass(noise(size), 500, 3200)
		t = secs(len(grind))
		teeth = 0.4 + 0.6 * (np.sin(2 * np.pi * 85 * t) > 0)
		place(out, grind * teeth * np.minimum(t / 0.01, 1.0) * np.minimum((size - t) / 0.02, 1.0), at, 0.35)
	place(out, ring([410, 965, 1730, 2890], [0.12, 0.09, 0.05, 0.03], [1.0, 0.7, 0.5, 0.3], 0.5), 0.5, 0.55)
	place(out, thump(0.15, 120, 0.03), 0.5, 0.9)
	# The door comes after it, hinges complaining.
	t = secs(int(1.0 * SR))
	f = 260 + 90 * np.sin(2 * np.pi * 0.9 * t) + 30 * np.sin(2 * np.pi * 7.0 * t)
	phase = np.cumsum(f) / SR
	creak = bandpass(1.0 - 2.0 * (phase % 1.0), 400, 3000) * (0.5 + 0.5 * lowpass(noise(1.0)[:len(t)], 14.0, 1) / 0.03).clip(0, 1)
	place(out, creak * np.sin(np.pi * t) ** 0.7, 0.72, 0.3)
	return room(out, 0.7, 0.16, 0.4)


def tap() -> np.ndarray:
	out = np.zeros(int(2.4 * SR))
	for at in (0.0, 0.13, 0.31):  # Air in the pipe.
		cough = bandpass(noise(0.09), 180, 1500)
		place(out, cough * np.exp(-secs(len(cough)) / 0.025), at, 0.9)
	water = bandpass(noise(1.6), 700, 6000)
	t = secs(len(water))
	place(out, water * np.minimum(t / 0.08, 1.0) * np.minimum((1.6 - t) / 0.35, 1.0), 0.45, 0.35)
	for _ in range(90):
		place(out, ring([RNG.uniform(500, 1600)], [0.014], [1.0], 0.06), RNG.uniform(0.5, 1.9), RNG.uniform(0.03, 0.14))
	return room(out, 0.6, 0.14, 0.35)


def power(up: bool) -> np.ndarray:
	length = 1.5
	t = secs(int(length * SR))
	k = np.clip(t / 0.9, 0, 1) if up else np.exp(-t / 0.4)
	phase = 2 * np.pi * np.cumsum(20 + 80 * k) / SR
	hum = (np.sin(phase) + 0.6 * np.sin(phase * 2) + 0.35 * np.sin(phase * 5)) * (0.2 + 0.8 * k)
	hum *= np.minimum(t / 0.02, 1.0) * np.minimum((length - t) / 0.5, 1.0)
	out = np.zeros(int((length + 0.2) * SR))
	place(out, hum, 0.0, 0.5)
	place(out, thump(0.15, 95, 0.04), 0.0, 1.0)
	place(out, highpass(noise(0.03), 1500) * np.exp(-secs(int(0.03 * SR)) / 0.005), 0.0, 0.7)
	if up:
		for at in (0.35, 0.47, 0.8):
			place(out, highpass(noise(0.03), 2500) * np.exp(-secs(int(0.03 * SR)) / 0.004), at, 0.35)
	return room(out, 0.4, 0.09, 0.3)


# --- The jukebox -------------------------------------------------------------

def key(midi: float) -> float:
	return 440.0 * 2 ** ((midi - 69) / 12)


def koto(midi: float, length: float, touch: float, bend: float = 0.0) -> np.ndarray:
	"""A plucked string (Karplus-Strong), with an optional press on the string
	after the pluck that raises it by `bend` semitones."""
	n = int(length * SR)
	hold = 0.42
	period = SR / key(midi) - hold  # The loop's filter adds the rest.
	size = int(period)
	pluck = RNG.uniform(-1, 1, size)
	# A soft pluck is a duller one, and plucking near the end thins it.
	pluck = lowpass(np.tile(pluck, 3), 1800 + 5200 * touch, 1)[size:size * 2]
	pluck -= 0.7 * np.roll(pluck, max(size // 6, 1))
	# The string as a comb filter with a gentle low-pass in its loop.
	frac = period - size
	loss = 0.996 if midi < 70 else 0.9935
	x = np.zeros(n)
	x[:size] = pluck
	a = np.zeros(size + 3)
	a[0] = 1.0
	for k, g in enumerate(((1 - hold) * (1 - frac), (1 - hold) * frac + hold * (1 - frac), hold * frac)):
		a[size + k] -= loss * g
	out = signal.lfilter([1.0], a, x)
	t = secs(n)
	if bend:
		press = bend * np.clip((t - 0.16) / 0.12, 0, 1) + 0.18 * np.sin(2 * np.pi * 5.0 * t) * np.clip((t - 0.35) / 0.3, 0, 1)
		at = np.cumsum(2 ** (press / 12)) - 1
		out = np.interp(at, np.arange(n), out, right=0.0)
	out += np.pad(thump(0.04, 320, 0.008), (0, max(n - int(0.04 * SR), 0)))[:n] * 0.2 * touch
	return out * touch * np.clip((length - t) / 0.2, 0, 1) / (np.max(np.abs(out)) + 1e-9)


def pad(notes: list[int], length: float) -> np.ndarray:
	"""A slow bank of detuned saws, opening and closing."""
	t = secs(int((length + 1.4) * SR))
	out = np.zeros(len(t))
	for note in notes:
		for cents in (-9, -3, 4, 10):
			f = key(note + cents / 100.0)
			out += 1.0 - 2.0 * ((f * t + RNG.uniform()) % 1.0)
	dark = lowpass(out, 420, 2)
	bright = lowpass(out, 1300, 2)
	swell = np.sin(np.pi * np.clip(t / (length + 1.4), 0, 1)) ** 2
	env = np.minimum(t / 1.1, 1.0) * np.clip((length + 1.4 - t) / 1.4, 0, 1)
	return (dark * (1 - swell) + bright * swell) * env / len(notes)


def sub(midi: float, length: float) -> np.ndarray:
	t = secs(int(length * SR))
	f = key(midi)
	out = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t) + 0.12 * np.sin(6 * np.pi * f * t)
	return out * np.minimum(t / 0.02, 1.0) * np.clip((length - t) / 0.25, 0, 1)


def kick() -> np.ndarray:
	t = secs(int(0.4 * SR))
	f = 46 + 90 * np.exp(-t / 0.03)
	return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.13)


def snare() -> np.ndarray:
	t = secs(int(0.5 * SR))
	return bandpass(noise(0.5), 700, 5200)[:len(t)] * np.exp(-t / 0.09) + np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.05) * 0.5


def hat(open_: bool) -> np.ndarray:
	x = highpass(noise(0.16), 6500)
	return x * np.exp(-secs(len(x)) / (0.05 if open_ else 0.016))


def jukebox() -> np.ndarray:
	"""Sixteen slow bars in the In scale on D (D Eb G A Bb): a koto tune
	twice, the second time an octave up with an echo."""
	beat = 60.0 / 70.0
	chords = [[50, 57, 62], [51, 58, 62], [43, 58, 62], [45, 57, 64], [50, 57, 62], [46, 58, 65], [51, 55, 62], [45, 55, 62]]
	roots = [38, 39, 43, 33, 38, 34, 39, 33]
	# (beat, note, length in beats, bend), two bars at a time.
	tune = [
		[(0, 74, 2, 0), (1.5, 70, 1, 0), (2, 69, 2, 0), (3.5, 67, 1, 0), (4, 69, 3, 1), (6.5, 63, 1, 0), (7, 62, 2, 0)],
		[(0.5, 67, 1, 0), (1, 69, 1, 0), (1.5, 70, 2, 0), (3, 69, 2, 0), (4, 67, 1, 0), (4.5, 63, 1, 0), (5, 62, 3, 0)],
		[(0, 74, 1, 0), (0.5, 75, 2, 0), (2, 74, 1, 0), (2.5, 70, 2, 0), (4, 69, 1, 0), (4.5, 70, 1, 0), (5, 69, 1, 0), (5.5, 67, 3, 0)],
		[(0, 63, 2, 0), (1.5, 67, 1, 0), (2, 69, 3, 1), (4.5, 67, 1, 0), (5, 63, 1, 0), (6, 62, 3, 0)],
	]
	out = np.zeros(int(round(beat * 4 * 16 * SR)))
	echo = np.zeros(len(out))
	for lap in range(2):
		for bar in range(8):
			start = (lap * 8 + bar) * beat * 4
			add_wrapped(out, pad(chords[bar], beat * 4), start, 0.05)
			for when, size in ((0.0, 1.4), (1.75, 0.6), (2.5, 1.3)):
				add_wrapped(out, sub(roots[bar], size * beat), start + when * beat, 0.13)
			for when in ((0.0, 2.5) if bar % 2 == 0 else (0.0, 1.75, 2.5)):
				add_wrapped(out, kick(), start + when * beat, 0.4)
			for when in (1.0, 3.0):
				add_wrapped(out, snare(), start + when * beat, 0.24)
				add_wrapped(echo, snare(), start + when * beat, 0.08)
			for k in range(8):
				late = 0.06 * beat if k % 2 else 0.0
				add_wrapped(out, hat(k == 7), start + k * beat / 2 + late, 0.1 if k % 2 else 0.06)
			# A low string answers each bar.
			for k, step in enumerate((0, 12, 19)):
				add_wrapped(out, koto(roots[bar] + 12 + step, 1.8, 0.5), start + (3.0 + k * 0.25) * beat, 0.14)
		for phrase, notes in enumerate(tune):
			for when, note, size, bend in notes:
				start = (lap * 8 + phrase * 2) * beat * 4 + when * beat + RNG.uniform(-0.006, 0.014)
				pluck = koto(note + 12 * lap, size * beat + 0.9, RNG.uniform(0.7, 1.0), bend)
				add_wrapped(out, pluck, start, 0.5)
				add_wrapped(echo, pluck, start, 0.2 + 0.1 * lap)
	# Dotted-eighth echo, going darker each time round.
	tail = echo
	for k in range(4):
		tail = lowpass(np.roll(tail, int(0.75 * beat * SR)), 3000 - k * 500, 1) * 0.62
		out += tail
	# Out of a scuffed cabinet, across a room.
	out = np.tanh(out / np.max(np.abs(out)) * 1.7)
	out = bandpass(out, 45, 7000, 1)
	return loop_room(out, 0.7, 0.15, 0.25, 200, 4500)


def write_loop(path: Path, x: np.ndarray, peak: float) -> None:
	"""write() trims and fades the ends, which a loop mustn't have; this
	keeps every sample."""
	import subprocess
	import tempfile
	import wave
	x = x / np.max(np.abs(x)) * peak
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(1)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes((x * 32767).astype(np.int16).tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name, "-c:a", "libvorbis", "-q:a", "4", str(path)], check=True)
	print(path, f"{len(x) / SR:.2f}s")


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	if sys.argv[2:] == ["jukebox"]:
		write_loop(out / "jukebox.ogg", jukebox(), 0.8)
		return
	if not sys.argv[2:] or sys.argv[2:] == ["toilets"]:
		write(out / "bolt.ogg", bolt(), 0.8)
		write(out / "tap.ogg", tap(), 0.6)
		if sys.argv[2:]:
			return
	write_loop(out / "pub_murmur.ogg", pub_murmur(), 0.7)
	write_loop(out / "jukebox.ogg", jukebox(), 0.8)
	for k in range(3):
		write(out / f"glass_clink_{k + 1}.ogg", glass_clink(), 0.6)
		write(out / f"dart_{k + 1}.ogg", dart(), 0.7)
	write(out / "glass_smash.ogg", glass_smash(), 0.8)
	write(out / "pour.ogg", fade_out(pour(), 0.1), 0.6)
	write(out / "gulp.ogg", gulp(), 0.6)
	write(out / "bar_bell.ogg", bar_bell(), 0.7)
	write(out / "cheer.ogg", cheer(), 0.8)
	write(out / "dice_roll.ogg", dice_roll(), 0.7)
	write(out / "power_down.ogg", power(False), 0.7)
	write(out / "power_up.ogg", power(True), 0.7)


if __name__ == "__main__":
	main()

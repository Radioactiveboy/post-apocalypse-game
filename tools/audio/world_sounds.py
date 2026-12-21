"""Renders the world's sound effects to short Ogg Vorbis files.

    footstep_walk_1..6   boots on gritty concrete, heel then toe
    footstep_run_1..6    the same, harder and quicker, with more grit
    land                 both feet coming down after a jump or a drop
    shutter_up           a roller shutter rattling up into its housing
    shutter_down         rattling down and slamming onto the floor
    shutter_rattle       a locked shutter shaken against its bolts
    hurt_1..4            a man winded by a blow
    death                a last cry that sinks into a groan, then a breath,
                         and the body hitting the floor as the Death clip lands

The voices are a source-filter synth: a glottal pulse train (with jitter,
shimmer and breath) through formant resonators, the pitch and vowel moving
over the sound. The thug reuses them pitched down.

    pip install numpy scipy
    python3 tools/audio/world_sounds.py assets/audio/sfx
"""

import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
from scipy import signal

SR = 44100
RNG = np.random.default_rng(11)


# --- Helpers --------------------------------------------------------------

def secs(n: int) -> np.ndarray:
	return np.arange(n) / SR


def noise(length: float) -> np.ndarray:
	return RNG.standard_normal(int(length * SR))


def bandpass(x: np.ndarray, lo: float, hi: float, order: int = 2) -> np.ndarray:
	sos = signal.butter(order, [lo, min(hi, SR * 0.45)], "bandpass", fs=SR, output="sos")
	return signal.sosfilt(sos, x)


def highpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
	return signal.sosfilt(signal.butter(order, cutoff, "highpass", fs=SR, output="sos"), x)


def lowpass(x: np.ndarray, cutoff: float, order: int = 2) -> np.ndarray:
	return signal.sosfilt(signal.butter(order, cutoff, "lowpass", fs=SR, output="sos"), x)


def place(target: np.ndarray, x: np.ndarray, start: float, gain: float = 1.0) -> None:
	"""Mixes `x` into `target` from `start` seconds, cutting what overhangs."""
	i = int(start * SR)
	if i >= len(target):
		return
	n = min(len(x), len(target) - i)
	target[i:i + n] += x[:n] * gain


def room(x: np.ndarray, length: float, decay: float, wet: float, lo: float = 150.0, hi: float = 6000.0) -> np.ndarray:
	"""A small concrete space: a burst of filtered decaying noise as the tail."""
	ir = noise(length) * np.exp(-secs(int(length * SR)) / decay)
	ir = bandpass(ir, lo, hi)
	ir /= np.sqrt(np.sum(ir ** 2))
	tail = signal.fftconvolve(x, ir)[:len(x) + len(ir) - 1]
	out = np.zeros(len(tail))
	out[:len(x)] += x
	return out + tail * wet


def fade_out(x: np.ndarray, length: float) -> np.ndarray:
	n = min(int(length * SR), len(x))
	x = x.copy()
	x[-n:] *= np.linspace(1.0, 0.0, n) ** 2
	return x


def trim(x: np.ndarray, floor_db: float = -55.0) -> np.ndarray:
	"""Cuts the silent end of a reverb tail."""
	loud = np.flatnonzero(np.abs(x) > np.max(np.abs(x)) * 10 ** (floor_db / 20))
	return x[:loud[-1] + 1] if len(loud) else x


def write(path: Path, x: np.ndarray, peak: float = 0.85) -> None:
	x = fade_out(trim(x), 0.01)
	x = x / np.max(np.abs(x)) * peak
	pcm = (np.clip(x, -1.0, 1.0) * 32767).astype(np.int16)
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(1)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes(pcm.tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
			"-c:a", "libvorbis", "-q:a", "5", str(path)], check=True)
	print(path, f"{len(x) / SR:.2f}s")


# --- Footsteps ------------------------------------------------------------

def thump(length: float, freq: float, decay: float) -> np.ndarray:
	"""The low knock of weight landing: a falling sine with a soft attack."""
	t = secs(int(length * SR))
	f = freq * (0.6 + 0.4 * np.exp(-t / 0.02))
	phase = 2 * np.pi * np.cumsum(f) / SR
	return np.sin(phase) * np.exp(-t / decay) * np.minimum(t / 0.0015, 1.0)


def grit(length: float, density: float, decay: float) -> np.ndarray:
	"""Crunching grit: sparse clicks of uneven size, bright and dry."""
	n = int(length * SR)
	t = secs(n)
	clicks = np.zeros(n)
	hits = RNG.random(n) < density / SR * np.exp(-t / decay)
	clicks[hits] = RNG.uniform(-1.0, 1.0, hits.sum()) * RNG.uniform(0.2, 1.0, hits.sum()) ** 2
	return highpass(clicks, 2500.0)


def footstep(run: bool) -> np.ndarray:
	total = 0.32 if run else 0.36
	out = np.zeros(int(total * SR))
	heavy = RNG.uniform(0.9, 1.1)
	# Heel: a thud of the body's weight and the scuff of a hard rubber sole.
	heel = thump(0.12, RNG.uniform(70, 90), 0.022 if run else 0.018) * (1.0 if run else 0.7) * heavy
	scuff = bandpass(noise(0.08), 180, 1400) * np.exp(-secs(int(0.08 * SR)) / (0.012 if run else 0.009))
	place(out, heel, 0.0)
	place(out, scuff, 0.0, 0.5 if run else 0.35)
	# Toe: a lighter slap as the foot rolls through, with the grit under it.
	gap = RNG.uniform(0.028, 0.04) if run else RNG.uniform(0.07, 0.1)
	toe = bandpass(noise(0.06), 500, 4500) * np.exp(-secs(int(0.06 * SR)) / 0.008)
	place(out, toe, gap, (0.35 if run else 0.22) * RNG.uniform(0.7, 1.2))
	place(out, grit(0.18, 260 if run else 140, 0.05), 0.002, 0.7 if run else 0.45)
	# A drag of the sole as it lifts off on the run.
	if run:
		drag = bandpass(noise(0.1), 1500, 6000) * np.sin(np.pi * np.linspace(0, 1, int(0.1 * SR))) * 0.06
		place(out, drag, gap + 0.03)
	out = lowpass(out, 9000)
	return room(out, 0.4, 0.07, 0.12)


def land() -> np.ndarray:
	out = np.zeros(int(0.55 * SR))
	place(out, thump(0.2, 62, 0.04), 0.0, 1.0)
	place(out, thump(0.2, 75, 0.035), 0.022, 0.8)
	place(out, bandpass(noise(0.12), 150, 1200) * np.exp(-secs(int(0.12 * SR)) / 0.02), 0.0, 0.6)
	place(out, grit(0.3, 500, 0.07), 0.0, 1.0)
	# Cloth and kit settling a moment after.
	rustle = bandpass(noise(0.2), 900, 5000) * np.sin(np.pi * np.linspace(0, 1, int(0.2 * SR))) ** 2
	place(out, rustle, 0.04, 0.12)
	return room(out, 0.5, 0.09, 0.18)


# --- Shutters -------------------------------------------------------------

def slat_click(bright: float) -> np.ndarray:
	"""One steel slat knocking in the guide rail: a few inharmonic modes."""
	n = int(0.05 * SR)
	t = secs(n)
	x = np.zeros(n)
	for ratio, amp, decay in ((1.0, 1.0, 0.012), (1.59, 0.7, 0.009), (2.41, 0.5, 0.006), (3.3, 0.35, 0.004)):
		f = 820 * bright * ratio * RNG.uniform(0.97, 1.03)
		x += np.sin(2 * np.pi * f * t + RNG.uniform(0, 2 * np.pi)) * amp * np.exp(-t / decay)
	return x * np.minimum(t / 0.0005, 1.0)


def clang(freq: float, decay: float) -> np.ndarray:
	"""A heavy sheet of steel struck: low modes that ring, a dull thump under."""
	n = int(decay * 6 * SR)
	t = secs(n)
	x = np.zeros(n)
	for ratio, amp, d in ((1.0, 1.0, 1.0), (1.73, 0.8, 0.7), (2.9, 0.6, 0.45), (4.1, 0.45, 0.3), (5.6, 0.3, 0.2), (7.3, 0.2, 0.12)):
		x += np.sin(2 * np.pi * freq * ratio * RNG.uniform(0.99, 1.01) * t) * amp * np.exp(-t / (decay * d))
	x += thump(len(t) / SR, 55, 0.05) * 1.5
	x += bandpass(noise(len(t) / SR), 1500, 7000) * np.exp(-t / 0.01) * 0.6
	return x * np.minimum(t / 0.0008, 1.0)


def roll(length: float, rising: bool) -> np.ndarray:
	"""The curtain rolling: slats clattering past the rails as fast as it
	moves (easing in and out, like the shutter itself), a low rumble of the
	drum and a scrape of steel on steel."""
	n = int(length * SR)
	t = secs(n)
	# Speed over the roll, sine-eased like the tween that moves it.
	speed = np.sin(np.pi * np.clip(t / length, 0, 1)) ** 1.2
	out = np.zeros(n)
	rate = 34.0  # Slats a second at full speed.
	clock = 0.0
	i = 0
	while i < n:
		clock += speed[i] * rate / SR
		if clock >= 1.0:
			clock -= 1.0
			click = slat_click(RNG.uniform(0.85, 1.25) * (1.06 if rising else 1.0))
			n_click = min(len(click), n - i)
			out[i:i + n_click] += click[:n_click] * RNG.uniform(0.3, 1.0) * speed[i]
		i += 1
	rumble = bandpass(noise(length), 60, 260) * speed * 1.6
	rumble *= 1.0 + 0.5 * np.sin(2 * np.pi * rate * 0.5 * t)
	scrape = bandpass(noise(length), 2200, 5200) * speed ** 2 * 0.25
	whine = np.sin(2 * np.pi * np.cumsum(180 + 120 * speed) / SR) * speed * 0.12  # The spring drum.
	return out * 0.55 + rumble + scrape + whine


def shutter_up() -> np.ndarray:
	length = 1.6
	out = np.zeros(int((length + 0.9) * SR))
	place(out, clang(140, 0.03)[:int(0.1 * SR)] * 0.5, 0.0)  # Lifted off the floor.
	place(out, roll(length, True), 0.0)
	# Into the housing: a hollow knock against the stops.
	place(out, clang(190, 0.08), length - 0.03, 0.9)
	return room(out, 1.2, 0.25, 0.35, 100, 5000)


def shutter_down() -> np.ndarray:
	length = 1.6
	out = np.zeros(int((length + 1.4) * SR))
	place(out, roll(length, False), 0.0)
	# The weighted bottom bar slams onto the concrete, the whole curtain
	# shuddering after it.
	place(out, clang(105, 0.16), length - 0.02, 2.2)
	shudder = np.zeros(int(0.35 * SR))
	for k in range(5):
		place(shudder, slat_click(RNG.uniform(0.7, 1.0)), 0.04 + k * 0.05 + RNG.uniform(0, 0.02), 0.6 * (0.7 ** k))
	place(out, shudder, length + 0.02)
	return room(out, 1.4, 0.3, 0.4, 100, 5000)


def shutter_rattle() -> np.ndarray:
	"""Three shakes (the shutter's 3 x 80 ms wobble), the bolts holding."""
	out = np.zeros(int(0.9 * SR))
	for k in range(3):
		start = k * 0.08
		place(out, clang(120 * RNG.uniform(0.95, 1.05), 0.035), start, 0.9 - 0.15 * k)
		for _ in range(7):
			place(out, slat_click(RNG.uniform(0.7, 1.3)), start + RNG.uniform(0, 0.06), RNG.uniform(0.2, 0.6))
	# The padlock or bolt knocking about.
	t = secs(int(0.15 * SR))
	for start in (0.05, 0.13, 0.2):
		bolt = (np.sin(2 * np.pi * 2600 * t) + 0.6 * np.sin(2 * np.pi * 4100 * t)) * np.exp(-t / 0.02)
		place(out, bolt, start, 0.25)
	return room(out, 1.0, 0.2, 0.35, 100, 5000)


# --- Voices ---------------------------------------------------------------

# Formant frequencies (Hz) and bandwidths for a man's vowels.
VOWELS = {
	"a": ((730, 1090, 2440, 3400), (90, 110, 160, 250)),
	"uh": ((620, 1200, 2550, 3400), (80, 100, 150, 250)),
	"er": ((490, 1350, 1700, 3300), (80, 100, 140, 250)),
	"oh": ((570, 840, 2410, 3400), (80, 90, 150, 250)),
	"ae": ((660, 1720, 2410, 3400), (90, 110, 160, 250)),
}


def glottal(f0: np.ndarray, jitter: float, shimmer: float, fry: np.ndarray) -> np.ndarray:
	"""A pulse train following `f0`, as the derivative of a Rosenberg pulse
	(which gives the voice's natural treble roll-off). `fry` (0..1) breaks
	the pulses up into the slow, uneven creak of a voice giving out."""
	n = len(f0)
	out = np.zeros(n)
	phase = 0.0
	period_scale = 1.0
	amp = 1.0
	for i in range(n):
		phase += f0[i] * period_scale / SR
		if phase >= 1.0:
			phase -= 1.0
			period_scale = 1.0 + RNG.normal(0, jitter) - fry[i] * RNG.uniform(0.0, 0.7)
			period_scale = max(period_scale, 0.2)
			amp = 1.0 + RNG.normal(0, shimmer) + fry[i] * RNG.uniform(-0.5, 0.3)
		p = phase
		if p < 0.4:
			g = 0.5 * (1 - np.cos(np.pi * p / 0.4))
		elif p < 0.56:
			g = np.cos(0.5 * np.pi * (p - 0.4) / 0.16)
		else:
			g = 0.0
		out[i] = g * amp
	return np.diff(out, prepend=0.0)


def formants(x: np.ndarray, track: list[tuple[float, str]], length: float) -> np.ndarray:
	"""Runs `x` through four resonators whose frequencies glide between the
	vowels in `track` ((time, vowel) pairs)."""
	n = len(x)
	t = secs(n)
	times = [k for k, _ in track]
	out = np.zeros(n)
	for f in range(4):
		freq = np.interp(t, times, [VOWELS[v][0][f] for _, v in track])
		bw = np.interp(t, times, [VOWELS[v][1][f] for _, v in track])
		# A time-varying two-pole resonator, run in blocks for speed.
		y = np.zeros(n)
		y1 = y2 = 0.0
		block = 64
		for s in range(0, n, block):
			r = np.exp(-np.pi * bw[s] / SR)
			c = 2 * r * np.cos(2 * np.pi * freq[s] / SR)
			a1, a2 = -c, r * r
			gain = 1 - r
			seg, zi = signal.lfilter([gain], [1, a1, a2], x[s:s + block], zi=signal.lfiltic([gain], [1, a1, a2], [y1, y2]))
			y[s:s + block] = seg
			y1 = seg[-1]
			y2 = seg[-2] if len(seg) > 1 else y1
		out += y * (1.0, 0.7, 0.35, 0.2)[f]
	return out


def voice(length: float, f0_track, vowel_track, amp_track, breath: float, fry_track=None, jitter=0.01) -> np.ndarray:
	n = int(length * SR)
	t = secs(n)
	f0 = np.interp(t, *zip(*f0_track))
	amp = np.interp(t, *zip(*amp_track))
	fry = np.interp(t, *zip(*fry_track)) if fry_track else np.zeros(n)
	src = glottal(f0, jitter, 0.08, fry)
	src = src / np.max(np.abs(src))
	# Breath: noise riding on the voice, more where the voice is weak.
	air = highpass(noise(length), 400) * breath
	excite = src * amp + air * np.maximum(amp, 0.15)
	x = formants(excite, vowel_track, length)
	# Strain: a little grit from overdriving the throat.
	x = np.tanh(x / np.max(np.abs(x)) * 1.5)
	return lowpass(x, 5500)


def exhale(length: float, vowel: str) -> np.ndarray:
	n = int(length * SR)
	env = np.sin(np.pi * np.linspace(0, 1, n)) ** 1.5 * np.exp(-np.linspace(0, 3, n))
	x = formants(highpass(noise(length), 300) * env, [(0, vowel), (length, vowel)], length)
	return x / np.max(np.abs(x))


def hurt(take: int) -> np.ndarray:
	"""A winded grunt: a glottal catch, a sharp rise as the blow lands, then
	the air pushed out of him."""
	kinds = [
		(0.26, "uh", "er", 175, 235, 140),
		(0.3, "a", "uh", 165, 220, 130),
		(0.22, "uh", "uh", 185, 250, 150),
		(0.34, "ae", "er", 160, 210, 125),
	]
	length, start_v, end_v, f_start, f_peak, f_end = kinds[take]
	f0 = [(0.0, f_start), (0.04, f_peak), (length * 0.6, f_peak * 0.85), (length, f_end)]
	vowels = [(0.0, start_v), (length * 0.5, start_v), (length, end_v)]
	amp = [(0.0, 0.0), (0.012, 1.0), (length * 0.35, 0.85), (length * 0.8, 0.35), (length, 0.0)]
	x = voice(length, f0, vowels, amp, 0.35, jitter=0.02)
	out = np.zeros(int((length + 0.25) * SR))
	place(out, x, 0.0)
	place(out, exhale(0.2, end_v), length - 0.05, 0.25)
	return room(out, 0.35, 0.06, 0.12)


def death() -> np.ndarray:
	"""A cry cut short that sinks into a groan, breaks into a creak as the
	voice gives out, and ends on a last breath."""
	length = 1.35
	f0 = [(0.0, 190), (0.05, 245), (0.3, 225), (0.55, 165), (0.95, 110), (1.35, 75)]
	vowels = [(0.0, "a"), (0.35, "a"), (0.7, "uh"), (1.0, "oh"), (1.35, "er")]
	amp = [(0.0, 0.0), (0.015, 1.0), (0.3, 0.9), (0.45, 0.55), (0.8, 0.45), (1.1, 0.25), (1.35, 0.0)]
	fry = [(0.0, 0.0), (0.6, 0.0), (0.95, 0.5), (1.35, 1.0)]
	x = voice(length, f0, vowels, amp, 0.45, fry, jitter=0.03)
	out = np.zeros(int((length + 0.9) * SR))
	place(out, x, 0.0)
	place(out, exhale(0.7, "uh"), length - 0.1, 0.3)
	# The body hitting the floor, when the death clip lands (about 0.95 s in).
	place(out, body_fall(), BODY_FALL, 1.1)
	return room(out, 0.5, 0.08, 0.14)


## When the Death clip's hips come to rest on the floor (s).
BODY_FALL = 0.95


def body_fall() -> np.ndarray:
	out = np.zeros(int(0.6 * SR))
	place(out, thump(0.3, 52, 0.06), 0.0, 1.0)
	place(out, thump(0.25, 68, 0.04), 0.07, 0.7)  # Shoulders after the hips.
	place(out, bandpass(noise(0.15), 120, 900) * np.exp(-secs(int(0.15 * SR)) / 0.03), 0.0, 0.5)
	place(out, grit(0.4, 400, 0.08), 0.0, 0.8)
	rustle = bandpass(noise(0.3), 800, 5000) * np.sin(np.pi * np.linspace(0, 1, int(0.3 * SR))) ** 2
	place(out, rustle, 0.03, 0.1)
	return out


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	for k in range(6):
		write(out / f"footstep_walk_{k + 1}.ogg", footstep(False))
		write(out / f"footstep_run_{k + 1}.ogg", footstep(True))
	write(out / "land.ogg", land())
	write(out / "shutter_up.ogg", shutter_up())
	write(out / "shutter_down.ogg", shutter_down())
	write(out / "shutter_rattle.ogg", shutter_rattle())
	for k in range(4):
		write(out / f"hurt_{k + 1}.ogg", hurt(k))
	write(out / "death.ogg", death())


if __name__ == "__main__":
	main()

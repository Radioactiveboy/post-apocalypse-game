"""Renders the Dag-Mart's sounds to short Ogg Vorbis files.

    python3 tools/audio/dagmart_sounds.py assets/audio/dagmart

chime: the door's far too cheerful hello. muzak: the shop's own tune, through
one bad ceiling speaker; it loops. fridges: compressors, also a loop. Needs
numpy and ffmpeg.
"""

import sys
from pathlib import Path

import numpy as np

from morami_sounds import bell
from shop_sounds import SR, place, t_of, write

RNG = np.random.default_rng(24)
BPM = 112.0


def hz(note: int) -> float:
	return 440.0 * 2 ** ((note - 69) / 12)


def chime() -> np.ndarray:
	"""Up, up, down, and a last note that's a shade flat."""
	out = np.zeros(int(2.6 * SR))
	for i, (note, at) in enumerate([(72, 0.0), (76, 0.16), (81, 0.32), (79, 0.56), (74, 0.72), (84, 0.96)]):
		freq = hz(note) * (0.993 if i == 5 else 1.0)
		place(out, bell(freq, 1.5, 0.42 if i < 5 else 0.6) + 0.3 * bell(freq * 2, 1.5, 0.2), at, 0.8)
	return out


def pluck(freq: float, length: float, bright: float) -> np.ndarray:
	t = t_of(length)
	tone = sum(np.sin(2 * np.pi * freq * k * t) * np.exp(-t * (3 + k * 2.5)) * bright ** (k - 1) / k for k in range(1, 6))
	return tone * np.minimum(t / 0.004, 1.0) * np.minimum((length - t) / 0.03, 1.0)


def muzak() -> np.ndarray:
	beat = 60.0 / BPM
	total = int(32 * beat * SR)
	out = np.zeros(total + SR * 2)
	chords = [(48, 64, 67, 71), (45, 60, 64, 67), (50, 60, 65, 69), (43, 59, 65, 67), (48, 64, 67, 71), (52, 59, 62, 67), (53, 60, 64, 69), (43, 59, 62, 65)]
	tune = [(0, 76, 1), (1, 79, .5), (1.5, 83, 1), (3, 81, 1), (4, 79, 1.5), (6, 76, 1), (7, 72, 1), (8, 74, 1), (9, 77, .5), (9.5, 81, 1), (11, 79, 1), (12, 74, 3),
		(16, 76, 1), (17, 79, .5), (17.5, 83, 1), (19, 84, 1), (20, 83, 1), (21, 79, 1), (22, 74, 1.5), (24, 81, 1), (25, 79, 1), (26, 77, .5), (26.5, 76, 1), (28, 74, 1), (29, 71, 1), (30, 67, 1.5)]
	for bar, (bass, *upper) in enumerate(chords):
		for b in (0, 2):
			place(out, pluck(hz(bass + (7 if b else 0)), beat * 1.6, 0.4), (bar * 4 + b) * beat, 0.6)
		for b in (0.5, 1.5, 2.5, 3.25):
			for note in upper:
				place(out, pluck(hz(note), beat * 0.6, 0.5), (bar * 4 + b) * beat, 0.13)
		for b in range(8):
			t = t_of(0.05)
			place(out, np.diff(RNG.normal(size=len(t)), prepend=0.0) * np.exp(-t * 90), (bar * 4 + b * 0.5) * beat, 0.05 if b % 2 else 0.025)
	for at, note, length in tune:
		t = t_of(length * beat + 0.12)
		wave = np.sin(2 * np.pi * hz(note) * t + 0.12 * np.sin(2 * np.pi * 5.2 * t)) + 0.25 * np.sin(2 * np.pi * hz(note) * 3 * t)
		place(out, wave * np.minimum(t / 0.02, 1.0) * np.minimum((t[-1] - t) / 0.1, 1.0), at * beat, 0.32)
	# What rings on past the end belongs at the start.
	out[:len(out) - total] += out[total:]
	out = out[:total]
	# One bad speaker: nothing low, nothing high, and a little torn.
	spectrum = np.fft.rfft(out)
	f = np.fft.rfftfreq(total, 1 / SR)
	spectrum *= (f / 330) ** 2 / (1 + (f / 330) ** 2) / (1 + (f / 3400) ** 4)
	out = np.fft.irfft(spectrum, total)
	return np.tanh(out / np.max(np.abs(out)) * 1.7)


def fridges() -> np.ndarray:
	"""Whole cycles only, so the ends meet."""
	length = 6.0
	t = t_of(length)
	out = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(50, .7, 0), (100, 1, 1), (100.5, .5, 2), (150, .3, .5), (200, .35, 2), (300, .12, 1), (417, .04, 0)])
	spectrum = np.fft.rfft(RNG.normal(size=len(t)))
	f = np.fft.rfftfreq(len(t), 1 / SR)
	air = np.fft.irfft(spectrum / (1 + (f / 700) ** 2), len(t))
	return out + air / np.std(air) * 0.35


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	for name, sound in {"chime": chime, "muzak": muzak, "fridges": fridges}.items():
		write(out / f"{name}.ogg", sound())


if __name__ == "__main__":
	main()

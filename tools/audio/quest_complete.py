"""Renders the Quest Complete sound (QuestComplete), a grim little rite for a
job done in the underhive: iron dragged up to an iron slam as the seal lands,
a great cracked bell tolling over it, and a low choir and grinding war-horns
leaning on a sour E flat until the bell's second toll drops them on to D
minor. A hammer falls for each reward, and it all dies away in a cathedral of
rockcrete.

    python3 tools/audio/quest_complete.py assets/audio/ui/quest_complete.ogg
"""

import subprocess
import sys
import tempfile
import wave

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

SR = 44100
LENGTH = 8.0
# When the seal lands and when each reward comes up: QuestComplete.STAMP and
# its _pose().
STAMP = 0.42
REWARDS = [1.3, 1.47, 1.64]
# The second toll, where the harmony falls from E flat to D minor.
FALL = 2.45

rng = np.random.default_rng(40)
t = np.arange(int(SR * LENGTH)) / SR


def band(x: np.ndarray, low: float, high: float, order: int = 2) -> np.ndarray:
	return sosfilt(butter(order, [low, high], "band", fs=SR, output="sos"), x)


def lowpass(x: np.ndarray, freq: float, order: int = 2) -> np.ndarray:
	return sosfilt(butter(order, freq, "low", fs=SR, output="sos"), x)


def peak(x: np.ndarray, level: float) -> np.ndarray:
	return x * (level / np.max(np.abs(x)))


def held(start: float, end: float, attack: float, release: float) -> np.ndarray:
	"""An envelope that swells in from `start` and lets go at `end`."""
	return np.clip((t - start) / attack, 0.0, 1.0) ** 1.5 * np.exp(-np.clip(t - end, 0.0, None) / release)


def saw(freq: float, wobble: float) -> np.ndarray:
	"""A band-limited sawtooth that drifts in pitch as a voice does."""
	drift = wobble * np.sin(2 * np.pi * rng.uniform(4.2, 5.4) * t + rng.uniform(0, 6)) + wobble * np.sin(2 * np.pi * rng.uniform(0.3, 0.8) * t + rng.uniform(0, 6))
	phase = 2 * np.pi * np.cumsum(freq * (1.0 + drift)) / SR + rng.uniform(0, 6)
	return sum(np.sin(k * phase) / k for k in range(1, int(min(40, 4500 / freq)) + 1))


def bell(start: float, pitch: float) -> np.ndarray:
	"""A church bell: the minor third in its partials is what makes it mourn.
	Pairs of close partials beat against each other, as if it's cracked."""
	tt = np.clip(t - start, 0.0, None)
	x = np.zeros_like(t)
	for ratio, level, decay in [(0.5, 0.7, 4.5), (1.0, 0.8, 3.2), (1.19, 0.75, 2.6), (1.5, 0.35, 1.8), (2.0, 0.8, 1.8), (2.52, 0.4, 1.1), (3.01, 0.35, 0.8), (4.1, 0.25, 0.5), (5.43, 0.1, 0.22)]:
		for detune in (-0.0022, 0.0022):
			x += 0.5 * level * np.sin(2 * np.pi * pitch * ratio * (1.0 + detune) * tt) * np.exp(-tt / decay)
	return x * (1.0 - np.exp(-tt / 0.003)) * (t >= start)


def slam(start: float) -> np.ndarray:
	"""A press coming down: a dropping sub, a crunch, and the plate it hits."""
	tt = np.clip(t - start, 0.0, None)
	on = t >= start
	sub = np.sin(2 * np.pi * (36.7 * tt + 3.2 * (1.0 - np.exp(-tt / 0.06)))) * np.exp(-tt / 0.55)
	crunch = np.tanh(3.0 * band(rng.standard_normal(t.size), 90.0, 1400.0)) * np.exp(-tt / 0.07)
	plate = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt / d) for f, d in [(187, 0.5), (311, 0.35), (463, 0.24), (742, 0.15), (1130, 0.08)])
	return on * (1.2 * sub + 0.9 * crunch + 0.2 * plate)


def choir(notes: list, start: float, end: float, release: float) -> np.ndarray:
	"""Low voices on an open "oh", several to a note and none quite in tune."""
	x = np.zeros_like(t)
	for freq, level in notes:
		voices = sum(saw(freq * (1.0 + rng.normal(0.0, 0.004)), 0.0035) for _ in range(5))
		x += level * voices / 5.0
	mouth = band(x, 330.0, 520.0) + 0.9 * band(x, 680.0, 900.0) + 0.4 * band(x, 2200.0, 2900.0) + 0.12 * lowpass(x, 260.0)
	return mouth * held(start, end, 0.55, release)


def horns(notes: list, start: float, end: float, release: float) -> np.ndarray:
	"""War-horns, overdriven until they growl, opening up as they're blown."""
	x = sum(level * (saw(freq, 0.001) + saw(freq * 1.006, 0.001)) for freq, level in notes)
	growl = np.tanh(1.8 * x * (1.0 + 0.25 * np.sin(2 * np.pi * 27.0 * t)))
	env = held(start, end, 0.22, release)
	return lowpass(growl, 420.0) * env + 0.55 * band(growl, 420.0, 1300.0) * env ** 2.5


def cathedral(x: np.ndarray, seed: int) -> np.ndarray:
	"""Four seconds of dark hall."""
	noise = np.random.default_rng(seed).standard_normal(int(SR * 4.0))
	tt = np.arange(noise.size) / SR
	hall = band(noise, 140.0, 1800.0) * np.exp(-tt / 0.95) * np.clip(tt / 0.02, 0.0, 1.0)
	return fftconvolve(x, hall / np.sqrt(np.sum(hall ** 2)))[:x.size]


def main() -> None:
	# Iron dragged across rockcrete, faster and louder until it lands.
	drag = band(rng.standard_normal(t.size), 220.0, 1600.0) * (0.55 + 0.45 * np.sin(2 * np.pi * (14.0 * t + 40.0 * t * t)))
	x = peak(drag * np.clip(t / STAMP, 0.0, 1.0) ** 2.0 * (t < STAMP), 0.3)
	# The two tolls stand well clear of everything else.
	x += peak(slam(STAMP), 0.95) + peak(bell(STAMP, 146.8), 0.55)
	x += peak(slam(FALL), 0.55) + peak(bell(FALL, 146.8), 0.5)
	for i, at in enumerate(REWARDS):
		tt = np.clip(t - at, 0.0, None)
		iron = sum(np.sin(2 * np.pi * f * (1.0 - 0.04 * i) * tt) * np.exp(-tt / d) for f, d in [(233, 0.16), (587, 0.2), (931, 0.12), (1490, 0.05)])
		x += peak((iron + 3.0 * band(rng.standard_normal(t.size), 200.0, 1800.0) * np.exp(-tt / 0.018)) * (t >= at), 0.26)
	# E flat against a D that never lets go, then down on to D minor.
	d1, d2, a2, d3 = 36.7, 73.4, 110.0, 146.8
	under = peak(horns([(d2, 0.6), (77.8, 0.45), (116.5, 0.35)], STAMP + 0.08, FALL - 0.1, 0.16), 0.15)
	under += peak(horns([(d1, 0.4), (d2, 0.7), (a2, 0.5)], FALL, FALL + 0.9, 0.7), 0.17)
	under += peak(choir([(116.5, 0.5), (155.6, 0.9), (196.0, 0.9), (233.1, 0.7)], STAMP + 0.15, FALL - 0.1, 0.2), 0.26)
	under += peak(choir([(d2, 0.3), (a2, 0.6), (d3, 0.9), (174.6, 1.0), (220.0, 0.7)], FALL - 0.12, FALL + 1.8, 0.8), 0.36)
	# The hive's own hum underneath.
	under += peak(lowpass(np.tanh(3.0 * saw(d1, 0.002)), 170.0) * held(STAMP, 4.6, 0.5, 1.1), 0.05)
	# It all shrinks back from each toll.
	for at in (STAMP, FALL):
		under *= 1.0 - 0.7 * np.exp(-np.clip(t - at, 0.0, None) / 0.4) * (t >= at)
	x += under

	sides = []
	for seed in (7, 8):
		side = np.tanh(0.9 * (x + 0.22 * cathedral(x, seed)))
		sides.append(side)
	stereo = np.stack(sides, 1)
	tail = int(SR * 2.0)
	stereo[-tail:] *= (np.linspace(1.0, 0.0, tail) ** 1.5)[:, None]
	stereo = stereo / np.max(np.abs(stereo)) * 0.85
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(2)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes((stereo * 32767).astype(np.int16).tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
			"-c:a", "libvorbis", "-q:a", "5", sys.argv[1]], check=True)


if __name__ == "__main__":
	main()

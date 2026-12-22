"""Renders the Quest Complete sound (QuestComplete), a grim little rite for a
job done in the underhive, as its machines would play it: a turbine winding
up, cut dead by a glitching iron slam as the seal lands, a great cracked bell
tolling over it, and a distorted bass pounding like a press under a choir
chopped up by a gate, all leaning on a sour E flat. The bell's second toll
drops them on to D minor, where slow synth brass slides down and hangs in
the smog over a muffled sequencer. Each reward is a low burst from a dying
terminal.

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
# A sixteenth note, so that the fall comes on a beat after the seal.
STEP = (FALL - STAMP) / 16.0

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


def sweep(x: np.ndarray, cutoff: np.ndarray) -> np.ndarray:
	"""A low-pass whose cutoff moves: crossfades between fixed ones, which
	is plenty for a synth filter and far quicker than running one."""
	steps = np.geomspace(90.0, 7000.0, 14)
	at = np.interp(np.log(np.clip(cutoff, steps[0], steps[-1])), np.log(steps), np.arange(steps.size))
	out = np.zeros_like(x)
	for i, freq in enumerate(steps):
		weight = np.clip(1.0 - np.abs(at - i), 0.0, 1.0)
		if weight.any():
			out += weight * lowpass(x, freq)
	return out


def crush(x: np.ndarray, hold: int, levels: int) -> np.ndarray:
	"""Cheap digital: fewer samples, fewer steps."""
	return np.round(np.repeat(x[::hold], hold)[:x.size] * levels) / levels


def bass(freq: float, start: float, end: float, release: float) -> np.ndarray:
	"""Detuned saws driven until they break, thumped out in eighths."""
	x = sum(saw(freq * d, 0.0004) for d in (0.991, 1.0, 1.008)) + 0.5 * saw(freq * 2.0 * 1.004, 0.0004)
	since = np.clip(t - start, 0.0, None) % (STEP * 2.0)
	thump = np.exp(-since / 0.13) * np.clip(since / 0.006, 0.0, 1.0)
	x = np.tanh(3.5 * sweep(x, 110.0 + 1100.0 * thump ** 2))
	return (0.45 * x + band(x, 200.0, 1600.0)) * (0.2 + 0.8 * thump) * held(start, end, 0.02, release)


def brass(notes: list, start: float, end: float, release: float, bend: float = 0.0) -> np.ndarray:
	"""An old analogue poly-synth playing brass: a slow swell, the filter
	rising and closing with it, a late vibrato, and `bend` semitones to
	slide down from on the way in."""
	tt = np.clip(t - start, 0.0, None)
	pitch = 2.0 ** (bend * np.exp(-tt / 0.16) / 12.0) * (1.0 + 0.0045 * np.sin(2 * np.pi * 5.1 * t) * np.clip((tt - 0.7) / 0.8, 0.0, 1.0))
	x = np.zeros_like(t)
	for freq in notes:
		for detune in (0.9945, 1.0, 1.0058):
			phase = 2 * np.pi * np.cumsum(freq * detune * pitch) / SR + rng.uniform(0, 6)
			x += sum(np.sin(k * phase) / k for k in range(1, int(min(30, 4000 / freq)) + 1))
	opening = np.clip(tt / 0.75, 0.0, 1.0) ** 1.4 * np.exp(-np.clip(t - start - 0.9, 0.0, None) / 1.3)
	return sweep(x, 170.0 + 1500.0 * opening) * held(start, end, 0.35, release)


def sequencer(notes: list, start: float, count: int) -> np.ndarray:
	"""Low plucks with the filter nearly shut, ticking away behind a wall."""
	x = np.zeros_like(t)
	for i in range(count):
		tt = np.clip(t - start - i * STEP, 0.0, None)
		phase = 2 * np.pi * notes[i % len(notes)] * tt
		pluck = sum(np.sin(k * phase) / k * np.exp(-tt * k / 0.22) for k in range(1, 10))
		x += (tt > 0.0) * pluck * np.exp(-tt / 0.12) * 0.94 ** i
	return lowpass(np.tanh(1.5 * x), 900.0)


def burst(start: float, freq: float) -> np.ndarray:
	"""A dying terminal's receipt: a rasp of low data and a sagging tone."""
	tt = np.clip(t - start, 0.0, None)
	bits = np.repeat(rng.integers(1, 5, t.size // 900 + 1), 900)[:t.size]
	data = np.sign(np.sin(2 * np.pi * np.cumsum(freq * bits) / SR)) * (tt < 0.09)
	sag = np.sin(2 * np.pi * freq * (tt - 0.12 * tt * tt) + 2.5 * np.sin(2 * np.pi * freq * 0.503 * tt)) * np.exp(-tt / 0.2)
	return lowpass(crush(data + 0.9 * sag, 6, 8), 1700.0) * (t >= start)


def stutter(x: np.ndarray, start: float, slice_time: float, repeats: int) -> np.ndarray:
	"""A slice of `x` caught and repeated, more broken each time."""
	n = int(SR * slice_time)
	at = int(SR * start)
	out = np.zeros_like(x)
	for i in range(repeats):
		piece = crush(x[at:at + n], 4 + 5 * i, 10) * np.hanning(n) ** 0.2
		out[at + (i + 1) * n:at + (i + 2) * n] = piece * 0.75 ** i
	return out


def cathedral(x: np.ndarray, seed: int) -> np.ndarray:
	"""Four seconds of dark hall."""
	noise = np.random.default_rng(seed).standard_normal(int(SR * 4.0))
	tt = np.arange(noise.size) / SR
	hall = band(noise, 140.0, 1300.0) * np.exp(-tt / 1.3) * np.clip(tt / 0.02, 0.0, 1.0)
	return fftconvolve(x, hall / np.sqrt(np.sum(hall ** 2)))[:x.size]


def main() -> None:
	# A turbine winding up, all growl and grit, cut dead as the seal lands.
	rise = np.clip(t / STAMP, 0.0, 1.0)
	whine = np.sign(np.sin(2 * np.pi * np.cumsum(38.0 * 7.0 ** rise) / SR))
	grit = crush(band(rng.standard_normal(t.size), 200.0, 2200.0), 9, 6)
	x = peak((lowpass(whine, 1100.0) + 0.7 * grit) * rise ** 2 * (t < STAMP - 0.015), 0.3)
	# The two tolls stand well clear of everything else.
	hit = slam(STAMP)
	x += peak(hit, 0.95) + peak(stutter(hit, STAMP, STEP / 2.0, 5), 0.3)
	x += peak(bell(STAMP, 146.8), 0.45)
	x += peak(slam(FALL), 0.6) + peak(bell(FALL, 146.8), 0.42)
	for i, at in enumerate(REWARDS):
		x += peak(burst(at, [233.1, 207.7, 146.8][i]), 0.2)
	# E flat against a D that never lets go, then down on to D minor.
	d1, d2, a2, d3 = 36.7, 73.4, 110.0, 146.8
	under = peak(bass(77.8, STAMP + 0.02, FALL - 0.12, 0.05), 0.3)
	under += peak(bass(d2, FALL, FALL + 1.3, 0.5), 0.3)
	under += peak(brass([77.8, 155.6, 233.1], STAMP + 0.1, FALL - 0.1, 0.12), 0.2)
	under += peak(brass([d2, d3, 220.0], FALL, FALL + 2.4, 0.9, 1.0), 0.26)
	# The one high voice, answering late: F, sliding down to D.
	under += peak(brass([349.2], FALL + 0.35, FALL + 1.15, 0.25, 2.0) + brass([293.7], FALL + 1.2, FALL + 2.5, 0.6, 3.0), 0.2)
	# The choir, chopped into sixteenths until the fall sets it free.
	gate = 0.15 + 0.85 * np.clip(np.sin(2 * np.pi * (t - STAMP) / (STEP * 2.0)) * 4.0 + 0.5, 0.0, 1.0)
	chant = choir([(116.5, 0.5), (155.6, 0.9), (196.0, 0.9), (233.1, 0.7)], STAMP + 0.1, FALL - 0.1, 0.12)
	under += peak(chant * lowpass(gate, 60.0), 0.2)
	under += peak(choir([(d2, 0.3), (a2, 0.6), (d3, 0.9), (174.6, 1.0), (220.0, 0.7)], FALL - 0.12, FALL + 1.8, 0.8), 0.2)
	under += peak(lowpass(np.tanh(3.0 * saw(d1, 0.002)), 170.0) * held(STAMP, 4.6, 0.5, 1.1), 0.05)
	# It all shrinks back from each toll.
	for at in (STAMP, FALL):
		under *= 1.0 - 0.7 * np.exp(-np.clip(t - at, 0.0, None) / 0.3) * (t >= at)
	x += 1.05 * under
	x += peak(sequencer([d2, d2, d3, d2, 87.3, d2, a2, 77.8], FALL + STEP * 2.0, 22), 0.13)

	sides = []
	for seed in (7, 8):
		side = np.tanh(0.9 * (x + 0.27 * cathedral(x, seed)))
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

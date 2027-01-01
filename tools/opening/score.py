#!/usr/bin/env python3
"""Writes the opening film's music, assets/audio/opening/score.ogg, to the
film's own clock (OpeningScript), and its odd sounds: the handset's call tone,
call.ogg, and a hand on thick cloth, pat_*.ogg. It's in D minor, and it ends on
the title screen's tune: the instruments are tools/audio/menu_music.py's.

    pip install numpy scipy
    python3 tools/opening/score.py        # and ffmpeg
"""

import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/audio"))
from menu_music import SR, adsr, braam, hz, pluck, reverb_ir, riser, static_filter, supersaw, sweep_lowpass, tom  # noqa: E402

LENGTH = 114.0
RNG = np.random.default_rng(1322)
# When each part of the film starts, as OpeningScript has it.
CALL, RISE, ORBIT, RIDE, BILLIONS, TITLE, GATE = 11.0, 20.6, 27.4, 45.0, 73.0, 94.5, 100.9
DM, BB, GM, A, F, C = (50, 53, 57), (46, 50, 53), (43, 46, 50), (45, 49, 52), (41, 45, 48), (48, 52, 55)


class Tape:
	def __init__(self):
		self.dry = np.zeros((2, int(LENGTH * SR)))
		self.wet = np.zeros_like(self.dry)

	def add(self, x, at, gain=1.0, pan=0.0, wet=0.3):
		start = int(at * SR)
		x = np.atleast_2d(x)[:, :max(self.dry.shape[1] - start, 0)] * gain
		sides = np.array([[np.sqrt((1 - pan) / 2)], [np.sqrt((1 + pan) / 2)]]) * np.sqrt(2)
		self.dry[:, start:start + x.shape[1]] += x * sides * (1 - wet * 0.5)
		self.wet[:, start:start + x.shape[1]] += x * sides * wet


def swell(n, up, down):
	t = np.arange(n) / SR
	return np.clip(t / up, 0, 1) ** 1.5 * np.clip((n / SR - t) / down, 0, 1) ** 1.3


def voices(note, length, up=1.6, down=2.0, bright=1.0):
	"""People, a long way off, singing "ah"."""
	n = int(length * SR)
	t = np.arange(n) / SR
	x = np.zeros(n)
	for k in range(6):
		f = hz(note) * 2 ** ((RNG.uniform(-9, 9) + 14 * np.sin(2 * np.pi * RNG.uniform(4.3, 5.6) * t + k) * np.clip(t - 0.6, 0, 1)) / 1200)
		phase = np.cumsum(f) / SR + RNG.random()
		x += 2 * (phase % 1) - 1
	out = np.zeros(n)
	for f, wide, much in ((620, 110, 1.0), (1080, 130, 0.55 * bright), (2600, 240, 0.16 * bright)):
		out += signal.sosfilt(signal.butter(2, [f - wide, f + wide], "band", fs=SR, output="sos"), x) * much
	return out * swell(n, up, down)


def strings(note, length, up=1.2, down=1.6, bright=1500.0):
	n = int(length * SR)
	return static_filter(supersaw(hz(note), n, voices=7, spread=14), "low", bright) * swell(n, up, down)


def brass(note, length):
	n = int(length * SR)
	t = np.arange(n) / SR
	x = supersaw(hz(note), n, voices=3, spread=7)
	return sweep_lowpass(x, 240 + 1500 * np.clip(t / (length * 0.55), 0, 1) ** 1.6 * np.clip((length - t) / 1.2, 0, 1), q=1.0) * swell(n, 0.35, 0.9)


def bell(note, length=4.0, soft=1.0):
	n = int(length * SR)
	t = np.arange(n) / SR
	x = sum(a * np.sin(2 * np.pi * hz(note) * m * t) * np.exp(-t / d) for m, a, d in ((1, 1, 1.5), (2, 0.32 * soft, 0.8), (3.01, 0.13 * soft, 0.4), (5.4, 0.06 * soft, 0.18)))
	return x * np.minimum(t / 0.006, 1)


def drone(note, length, up, down, bright=260.0):
	n = int(length * SR)
	t = np.arange(n) / SR
	x = supersaw(hz(note), n, voices=5, spread=9) + 0.9 * np.sin(2 * np.pi * hz(note) * t)
	return sweep_lowpass(x, bright * (1 + 0.45 * np.sin(2 * np.pi * 0.11 * t)), q=0.9) * swell(n, up, down)


def boom(weight=1.0):
	n = int(5.0 * SR)
	t = np.arange(n) / SR
	x = np.sin(2 * np.pi * np.cumsum(27 + 70 * np.exp(-t / 0.05)) / SR) * np.exp(-t / (1.1 * weight))
	return np.tanh((x + static_filter(RNG.standard_normal(n), "low", 380) * np.exp(-t / 0.12) * 0.7) * 1.7)


def anvil(note):
	n = int(2.4 * SR)
	t = np.arange(n) / SR
	x = sum(a * np.sin(2 * np.pi * hz(note) * m * t) * np.exp(-t / d) for m, a, d in ((1, 0.8, 0.5), (2.76, 0.6, 0.32), (5.4, 0.45, 0.16), (8.93, 0.25, 0.08)))
	return x + static_filter(RNG.standard_normal(n), "high", 3000) * np.exp(-t / 0.012) * 0.6


def score():
	tape = Tape()
	# --- The foundry: the works keep time.
	tape.add(drone(26, 24.0, 4.0, 5.0), 0.0, 0.42, wet=0.2)
	for k in range(6):
		at = 1.2 + k * 1.714
		tape.add(boom(0.5), at, 0.34 if k < 5 else 0.2, wet=0.35)
		if k % 2:
			tape.add(anvil(62), at + 0.857, 0.05, pan=0.35 if k % 4 == 1 else -0.35, wet=0.75)
	for note in DM:
		tape.add(strings(note, 8.0, 3.0, 3.0, 700), 3.4, 0.05, wet=0.5)
	# --- Home: a handful of notes, the title tune's, on their own.
	for at, note in ((0.7, 69), (2.1, 72), (2.85, 74), (4.6, 72), (5.4, 69), (7.0, 65), (8.0, 69)):
		tape.add(bell(note), CALL + at, 0.13, pan=0.12 * np.sin(at * 3), wet=0.8)
	for at, chord in ((0.3, DM), (4.4, BB)):
		for note in chord:
			tape.add(strings(note + 12, 5.6, 1.6, 1.8, 900), CALL + at, 0.055, wet=0.6)
	# --- Up, and up.
	tape.add(riser(ORBIT - RISE), RISE, 0.17, wet=0.5)
	tape.add(drone(38, ORBIT - RISE + 0.6, 3.5, 0.5, 700), RISE, 0.26)
	for k, note in enumerate((50, 57, 62, 65, 69)):
		tape.add(strings(note, ORBIT - RISE - k * 1.1 + 0.3, 2.6, 0.4, 1400 + k * 300), RISE + k * 1.1, 0.10, pan=(-1) ** k * 0.4, wet=0.5)
	for k in range(8):
		at = ORBIT - 3.4 + 3.4 * (1 - (1 - k / 8) ** 1.6)
		tape.add(tom(38), at, 0.10 + 0.045 * k, wet=0.5)
	# --- Ichiro Prime.
	tape.add(boom(1.4), ORBIT, 0.8, wet=0.5)
	tape.add(braam(50), ORBIT, 0.30, wet=0.5)
	chords(tape, ORBIT, [DM, BB, GM, A], 4.4, 1.0)
	tape.add(boom(1.0), ORBIT + 10.1, 0.42, wet=0.5)
	# The House gets brass.
	for at, note, long in ((9.9, 50, 1.5), (11.2, 53, 1.2), (12.5, 57, 4.2)):
		for low in (0, -12):
			tape.add(brass(note + low, long + 0.8), ORBIT + at, 0.12, wet=0.55)
	# --- The road: wheels and lamps.
	tape.add(boom(0.6), RIDE, 0.4, wet=0.4)
	beat, bar = 0.2727, 4.0
	for step in range(int((BILLIONS - RIDE - 0.6) / beat)):
		at = RIDE + step * beat
		chord = (DM, F, C, GM)[int(step * beat / bar) % 4]
		fade = min(1.0, step / 8, (BILLIONS - 0.6 - at) / 2.0)
		note = chord[(0, 2, 1, 2, 0, 1, 2, 1)[step % 8]] + 12 * (1 + (step % 8 in (3, 6)))
		tape.add(pluck(note, 1.0 if step % 4 == 0 else 0.6, 0.25 + 0.3 * min(step / 100, 1)), at, 0.15 * fade, pan=0.45 * np.sin(step * 0.9), wet=0.45)
		if step % 4 == 0:
			tape.add(boom(0.25), at, 0.17 * fade, wet=0.1)
	for k, chord in enumerate((DM, F, C, GM, DM, F, GM)):
		for note in chord:
			tape.add(strings(note, 5.0, 0.9, 1.1, 800), RIDE + k * bar, 0.08, wet=0.4)
		tape.add(drone(chord[0] - 12 if chord[0] > 45 else chord[0], 4.8, 0.5, 0.8), RIDE + k * bar, 0.20, wet=0.15)
	# The works, and who they're for.
	for k in range(4):
		tape.add(boom(0.5), RIDE + 5.2 + k * 1.714, 0.3, wet=0.4)
		tape.add(anvil(62), RIDE + 6.06 + k * 1.714, 0.045, pan=0.35 * (-1) ** k, wet=0.75)
	for at, note, long in ((7.4, 50, 2.0), (9.9, 53, 2.2)):
		tape.add(brass(note, long), RIDE + at, 0.07, wet=0.55)
	for at, note in ((22.4, 69), (23.5, 72), (24.6, 74), (26.1, 69)):
		tape.add(bell(note), RIDE + at, 0.11, wet=0.8)
	# --- One of billions: nearly nothing, then everything.
	chords(tape, BILLIONS, [DM, BB], 5.0, 0.55, low=False)
	chords(tape, BILLIONS + 10.0, [GM, DM, A], 3.6, 1.0)
	for at, note in ((2.6, 74), (4.2, 77), (5.7, 76), (7.2, 72), (8.6, 74), (10.8, 69)):
		tape.add(bell(note, soft=0.6), BILLIONS + at, 0.09, wet=0.9)
	fall = TITLE - 0.75
	tape.add(riser(5.2), fall - 5.2, 0.34, wet=0.35)
	for note in (45, 57, 61, 64, 69):
		tape.add(strings(note, 3.4, 2.4, 0.12, 2400), fall - 3.4, 0.11, wet=0.35)
	for k in range(12):
		tape.add(tom(36), fall - 2.6 + 2.6 * (1 - (1 - k / 12) ** 1.7), 0.12 + 0.03 * k, wet=0.4)
	# --- The title, on the title screen's own tune.
	tape.add(boom(1.8), TITLE, 1.0, wet=0.5)
	tape.add(braam(50), TITLE, 0.46, wet=0.5)
	for note in DM + (38, 62, 69):
		tape.add(strings(note, 7.5, 0.08, 5.0, 1900), TITLE, 0.08, wet=0.55)
		tape.add(voices(note + 12, 7.0, 0.2, 4.5), TITLE, 0.09, wet=0.7)
	for at, note in ((1.3, 69), (2.55, 72), (3.0, 74), (3.9, 72), (4.4, 69)):
		tape.add(bell(note, 5.0), TITLE + at, 0.17, wet=0.8)
	# --- And down to a hum, for the game to take over from.
	tape.add(drone(26, LENGTH - GATE + 1.5, 2.0, 7.0), GATE - 1.5, 0.15, wet=0.2)

	hall = reverb_ir(4.2, 3.4)
	wet = np.stack([signal.fftconvolve(tape.wet[k], hall[k])[:tape.dry.shape[1]] for k in range(2)])
	out = static_filter(tape.dry + wet * 0.75, "high", 26)
	out = np.tanh(out / np.percentile(np.abs(out), 99.9) * 0.95)
	return out * 0.86 / np.max(np.abs(out))


def chords(tape, at, row, each, much, low=True):
	for k, chord in enumerate(row):
		for i, note in enumerate(chord):
			pan = (-0.5, 0.0, 0.5)[i]
			tape.add(voices(note + 12, each + 1.3), at + k * each, 0.15 * much, pan=pan, wet=0.8)
			tape.add(strings(note, each + 1.0, 0.7, 1.1, 1200), at + k * each, 0.085 * much, pan=-pan, wet=0.5)
		tape.add(voices(chord[2] + 24, each + 1.3, 2.0, 1.6, 0.7), at + k * each, 0.05 * much, wet=0.9)
		if low:
			tape.add(drone(chord[0] - 12, each + 0.7, 0.4, 0.9, 330), at + k * each, 0.30 * much, wet=0.2)


def call():
	"""The handset: two notes and a buzz, twice, and the line opening."""
	x = np.zeros(int(2.3 * SR))
	for at in (0.0, 0.95):
		for k, note in enumerate((86, 81)):
			n = int(0.24 * SR)
			t = np.arange(n) / SR
			tone = np.sign(np.sin(2 * np.pi * hz(note) * t)) * 0.25 + np.sin(2 * np.pi * hz(note) * t) * 0.6
			start = int((at + k * 0.2) * SR)
			x[start:start + n] += tone * np.minimum(t / 0.004, 1) * np.exp(-t / 0.13) * 0.5
		n = int(0.42 * SR)
		t = np.arange(n) / SR
		start = int(at * SR)
		x[start:start + n] += np.sign(np.sin(2 * np.pi * 148 * t)) * 0.10 * np.minimum(1, (0.42 - t) / 0.05)
	n = int(0.35 * SR)
	t = np.arange(n) / SR
	x[-n:] += static_filter(RNG.standard_normal(n), "band", [900, 4200]) * np.exp(-t / 0.09) * 0.5
	return static_filter(x, "band", [300, 6000]) * 0.7


def pat(k):
	"""A flat hand on thick cloth."""
	n = int(0.22 * SR)
	t = np.arange(n) / SR
	thud = np.sin(2 * np.pi * np.cumsum(95 + 15 * k + 90 * np.exp(-t / 0.012)) / SR) * np.exp(-t / 0.032)
	cloth = static_filter(RNG.standard_normal(n), "band", [420 + 90 * k, 2600]) * np.exp(-t / (0.028 + 0.006 * k))
	brush = static_filter(RNG.standard_normal(n), "band", [1600, 5200]) * np.clip(t / 0.03, 0, 1) * np.exp(-t / 0.055)
	return (thud * 0.55 + cloth * 0.75 + brush * 0.28) * np.minimum(t / 0.002, 1) * 0.6


def write(x, name, quality):
	out = ROOT / "assets/audio/opening"
	out.mkdir(parents=True, exist_ok=True)
	with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
		wavfile.write(raw.name, SR, (np.clip(x.T, -1, 1) * 32767).astype(np.int16))
		subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", raw.name, "-c:a", "libvorbis", "-q:a", str(quality), str(out / f"{name}.ogg")], check=True)


if __name__ == "__main__":
	for take in range(3):
		write(pat(take), f"pat_{take + 1}", 4)
	write(call(), "call", 4)
	write(score(), "score", 5)

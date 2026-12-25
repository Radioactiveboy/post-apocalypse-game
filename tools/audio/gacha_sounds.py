#!/usr/bin/env python3
"""Renders the sounds of the gacha alley (scripts/gacha) to Ogg Vorbis files.

    tune_1..6     the machines' jingles, each a loop of the same eight bars on
                  a different cheap chip, so that all six at once is a racket
                  but not a mistake
    crank         the handle going round: ratchet, spring, clunk
    drop          a capsule down the chute and into the tray
    pop           twisting it open
    new, rare     what the machine thinks of you
    spare         what it thinks of you the second time
    set           a whole set

    pip install numpy scipy
    python3 tools/audio/gacha_sounds.py assets/audio/gacha
    python3 tools/audio/gacha_sounds.py assets/audio/gacha crank  # just that
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from boozer_sounds import add_wrapped, key, ring, write_loop  # noqa: E402
from world_sounds import SR, bandpass, highpass, lowpass, noise, place, room, secs, thump, write  # noqa: E402

RNG = np.random.default_rng(1221)
BEAT = 60.0 / 126.0
BARS = 8
## The tune they all play their own part of: a chord to a bar.
CHORDS = [(60, 64, 67), (57, 60, 64), (65, 69, 72), (67, 71, 74), (60, 64, 67), (64, 67, 71), (65, 69, 72), (67, 71, 74)]
MELODY = [
	(0.0, 76), (0.5, 79), (1.0, 84), (2.0, 81), (3.0, 79), (4.0, 76), (4.5, 74), (5.0, 72), (6.0, 74), (7.0, 76),
	(8.0, 81), (8.5, 79), (9.0, 77), (10.0, 81), (11.0, 84), (12.0, 83), (12.5, 81), (13.0, 79), (14.0, 74), (15.0, 79),
	(16.0, 76), (16.5, 79), (17.0, 84), (18.0, 86), (19.0, 84), (20.0, 83), (21.0, 79), (22.0, 76), (23.0, 79),
	(24.0, 81), (24.5, 84), (25.0, 81), (26.0, 77), (27.0, 81), (28.0, 79), (28.5, 81), (29.0, 83), (30.0, 86), (31.0, 83),
]


def chip(midi: float, length: float, duty: float, decay: float, vibrato: float = 0.0) -> np.ndarray:
	t = secs(int(length * SR))
	f = key(midi) * (1.0 + vibrato * np.sin(2 * np.pi * 6.0 * t))
	phase = np.cumsum(f) / SR % 1.0
	x = np.where(phase < duty, 1.0, -1.0) - (2.0 * duty - 1.0)
	return lowpass(x * np.exp(-t / decay) * np.minimum(t / 0.003, 1.0) * np.minimum((length - t) / 0.01, 1.0), 5200.0)


def tri(midi: float, length: float, decay: float) -> np.ndarray:
	t = secs(int(length * SR))
	phase = key(midi) * t % 1.0
	return (4.0 * np.abs(phase - 0.5) - 1.0) * np.exp(-t / decay) * np.minimum(t / 0.003, 1.0) * np.minimum((length - t) / 0.01, 1.0)


def box(midi: float, bright: float = 1.0) -> np.ndarray:
	"""One tooth of a music box."""
	f = key(midi)
	return ring([f, f * 2.0, f * 5.4], [0.5, 0.25, 0.06], [1.0, 0.25, 0.3 * bright], 1.6)


def tune(number: int) -> np.ndarray:
	out = np.zeros(int(BARS * 4 * BEAT * SR))

	def add(x: np.ndarray, beat: float, gain: float) -> None:
		add_wrapped(out, x, beat * BEAT, gain)

	gaps = [b[0] - a[0] for a, b in zip(MELODY, MELODY[1:] + [(32.0, 0)])]
	if number == 1:
		for (beat, note), gap in zip(MELODY, gaps):
			add(chip(note, gap * BEAT * 0.85, 0.5, 0.5, 0.004), beat, 0.5)
	elif number == 2:
		for (beat, note), _ in zip(MELODY, gaps):
			add(box(note + 12), beat, 0.6)
		for bar, chord in enumerate(CHORDS):
			add(box(chord[0], 0.4), bar * 4, 0.4)
	elif number == 3:
		for bar, chord in enumerate(CHORDS):
			for k in range(16):
				note = (*chord, chord[0] + 12)[k % 4]
				add(chip(note + 12, 0.11, 0.25, 0.09), bar * 4 + k * 0.25, 0.4)
	elif number == 4:
		for bar, chord in enumerate(CHORDS):
			for k, step in enumerate((0, 1.5, 2, 3)):
				add(tri(chord[0] - 12 + (7 if k == 2 else 0), 0.3, 0.2), bar * 4 + step, 0.7)
			for k in range(8):
				tick = highpass(noise(0.04), 5000.0) * np.exp(-secs(int(0.04 * SR)) / 0.009)
				add(tick, bar * 4 + k * 0.5, 0.25 if k % 2 else 0.12)
	elif number == 5:
		# Answers the tune half a bar late, bent, on a failing battery.
		for (beat, note), gap in zip(MELODY, gaps):
			if gap >= 1.0:
				add(chip(note - 12, gap * BEAT * 0.9, 0.125, 0.7, 0.012), beat + 0.5, 0.4)
	else:
		for bar, chord in enumerate(CHORDS):
			for step in (1, 3):
				for note in chord:
					add(chip(note + 12, 0.14, 0.5, 0.08), bar * 4 + step, 0.22)
			f = key(chord[2] + 24)
			add(ring([f, f * 2.76], [0.3, 0.12], [1.0, 0.4], 0.9), bar * 4 + 3.5, 0.35)
	# A two-inch speaker behind a grille.
	return bandpass(np.tile(out, 3), 260.0, 5200.0)[len(out):len(out) * 2]


def click(freq: float, decay: float) -> np.ndarray:
	x = ring([freq, freq * 2.3, freq * 4.1], [decay, decay * 0.5, decay * 0.3], [1.0, 0.6, 0.4], decay * 6)
	place(x, highpass(noise(0.004), 2500.0), 0.0, 0.5)
	return x


def crank() -> np.ndarray:
	out = np.zeros(int(1.3 * SR))
	at = 0.0
	for i in range(15):
		place(out, click(RNG.uniform(1500.0, 2100.0), 0.012), at, 0.5 + 0.3 * (i % 2))
		at += 0.055 + 0.018 * np.sin(i * 0.7)
	place(out, bandpass(noise(0.8), 500.0, 1800.0) * np.sin(np.pi * np.linspace(0, 1, int(0.8 * SR))), 0.0, 0.12)
	place(out, thump(0.3, 150.0, 0.06), 0.9, 1.0)
	place(out, click(640.0, 0.03), 0.9, 0.9)
	return room(out, 0.4, 0.1, 0.2, 200.0, 5000.0)


def drop() -> np.ndarray:
	out = np.zeros(int(1.1 * SR))
	at, gain = 0.12, 0.5
	place(out, bandpass(noise(0.2), 900.0, 3000.0) * np.linspace(0.2, 1.0, int(0.2 * SR)), 0.0, 0.12)
	for gap in (0.0, 0.1, 0.17, 0.13, 0.08, 0.05, 0.03):
		at += gap
		place(out, click(RNG.uniform(880.0, 1150.0), 0.022), at, gain)
		place(out, thump(0.12, 260.0, 0.02), at, gain * 0.7)
		gain *= 0.86 if gap < 0.15 else 1.5
	return room(out, 0.4, 0.1, 0.25, 200.0, 6000.0)


def pop() -> np.ndarray:
	out = np.zeros(int(0.5 * SR))
	t = secs(int(0.09 * SR))
	f = 300.0 + 900.0 * (t / 0.09) ** 0.6
	place(out, bandpass(noise(0.12), 1400.0, 3200.0), 0.0, 0.15)
	place(out, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.03), 0.12, 1.0)
	place(out, click(1700.0, 0.015), 0.12, 0.6)
	place(out, click(1300.0, 0.02), 0.2, 0.3)
	return room(out, 0.3, 0.08, 0.2, 200.0, 7000.0)


def fanfare(notes: list, step: float, tail: float) -> np.ndarray:
	out = np.zeros(int((len(notes) * step + tail + 0.8) * SR))
	for i, note in enumerate(notes):
		last = i == len(notes) - 1
		place(out, chip(note, tail if last else step * 0.95, 0.5, 0.5 if last else 0.3, 0.006 if last else 0.0), i * step, 0.35)
		place(out, box(note + 12), i * step, 0.5)
	return room(out, 0.6, 0.18, 0.2, 200.0, 7000.0)


def spare() -> np.ndarray:
	out = np.zeros(int(1.0 * SR))
	place(out, chip(67, 0.16, 0.5, 0.3), 0.0, 0.4)
	place(out, chip(63, 0.36, 0.5, 0.3, 0.02), 0.19, 0.4)
	return room(out, 0.4, 0.12, 0.15, 200.0, 5000.0)


ONCE = {
	"crank": crank, "drop": drop, "pop": pop, "spare": spare,
	"new": lambda: fanfare([72, 76, 79, 84], 0.09, 0.5),
	"rare": lambda: fanfare([72, 76, 79, 84, 79, 84, 88, 91], 0.095, 1.0),
	"set": lambda: fanfare([67, 67, 67, 72, 76, 74, 76, 79, 84, 88, 91, 96], 0.12, 1.5),
}


def main() -> None:
	out = Path(sys.argv[1])
	only = sys.argv[2:]
	out.mkdir(parents=True, exist_ok=True)
	for number in range(1, 7):
		if not only or f"tune_{number}" in only:
			write_loop(out / f"tune_{number}.ogg", tune(number), 0.6)
	for name, make in ONCE.items():
		if not only or name in only:
			write(out / f"{name}.ogg", make())


if __name__ == "__main__":
	main()

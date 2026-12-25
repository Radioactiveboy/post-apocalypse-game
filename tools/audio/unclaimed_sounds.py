#!/usr/bin/env python3
"""Renders the sounds of Unclaimed Effects (scripts/unclaimed) to Ogg Vorbis
files.

    room      a loop: the transformer, air in the ducts, the coats' chains
    lever     a dispenser's lever, down and back
    tin       a tin coming down behind the plate and into the tray
    lid       prising the lid up
    issue     nothing worth having
    found     somebody's: one low bell
    hidden    something they'd hidden
    closed    a file closed: the temple bell

    pip install numpy scipy
    python3 tools/audio/unclaimed_sounds.py assets/audio/unclaimed
    python3 tools/audio/unclaimed_sounds.py assets/audio/unclaimed lever  # just that
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from boozer_sounds import add_wrapped, loop_room, ring, write_loop  # noqa: E402
from world_sounds import SR, bandpass, clang, grit, lowpass, noise, place, room, secs, thump, write  # noqa: E402

RNG = np.random.default_rng(4117)


def link(gain: float = 1.0) -> np.ndarray:
	"""One link of a chain shifting on another."""
	f = RNG.uniform(1500, 2600)
	return ring([f, f * 1.61, f * 2.42], [0.05, 0.03, 0.02], [1.0, 0.6, 0.4], 0.25) * gain


def groan(length: float, pitch: float) -> np.ndarray:
	"""Weight turning on a dry hook."""
	t = secs(int(length * SR))
	f = pitch * (1.0 + 0.22 * np.sin(2 * np.pi * t / length * 0.8) + 0.03 * np.sin(2 * np.pi * 5.3 * t))
	slip = 1.0 - 2.0 * (np.cumsum(f) / SR % 1.0)
	return bandpass(slip, 350, 2200) * np.sin(np.pi * t / length) ** 1.5


def ambience(length: float = 26.0) -> np.ndarray:
	n = int(length * SR)
	t = secs(n)
	out = np.zeros(n)
	for f, g in ((50, 0.5), (100, 1.0), (150, 0.22), (200, 0.3), (300, 0.12)):
		# Whole cycles in the loop, so there's no tick at the join.
		f = round(f * length) / length
		out += np.sin(2 * np.pi * f * t) * g * 0.05
	air = lowpass(noise(length + 1.0), 260.0)
	fade = np.linspace(0, 1, SR)
	bed = air[:n].copy()
	bed[:SR] = air[:SR] * np.sqrt(fade) + air[n:n + SR] * np.sqrt(1 - fade)
	out += bed * 0.5 / np.max(np.abs(bed))
	for at, pitch in ((2.5, 74), (9.0, 58), (15.5, 83), (21.0, 64)):
		add_wrapped(out, groan(RNG.uniform(1.4, 2.4), pitch), at, 0.09)
		for k in range(RNG.integers(3, 7)):
			add_wrapped(out, link(), at + RNG.uniform(0.2, 2.6), RNG.uniform(0.02, 0.07))
	return loop_room(out, 1.2, 0.4, 0.5, 80.0, 2500.0)


def lever() -> np.ndarray:
	out = np.zeros(int(1.6 * SR))
	place(out, groan(0.5, 120), 0.0, 0.25)
	for k in range(9):
		place(out, ring([620, 1430, 2380], [0.02, 0.014, 0.01], [1.0, 0.7, 0.4], 0.12), 0.04 + k * 0.05, 0.35 + 0.03 * k)
	place(out, clang(190, 0.06), 0.52, 0.5)
	place(out, thump(0.3, 85, 0.07), 0.52, 1.0)
	place(out, bandpass(noise(0.35), 300, 1500) * np.linspace(1, 0, int(0.35 * SR)), 0.8, 0.1)
	place(out, clang(260, 0.03), 1.12, 0.3)
	return room(out, 0.7, 0.2, 0.35, 100.0, 4000.0)


def tin() -> np.ndarray:
	out = np.zeros(int(1.5 * SR))
	at, gain = 0.05, 0.4
	for gap in (0.0, 0.13, 0.1, 0.16, 0.07, 0.05, 0.035):
		at += gap
		f = RNG.uniform(520, 640)
		place(out, ring([f, f * 1.83, f * 2.71, f * 4.2], [0.05, 0.04, 0.025, 0.015], [1.0, 0.7, 0.5, 0.35], 0.3), at, gain)
		place(out, thump(0.15, 140, 0.03), at, gain * 1.2)
		gain *= 1.7 if gap == 0.1 else 0.78
	place(out, grit(0.5, 160, 0.2), at, 0.12)
	return room(out, 0.6, 0.18, 0.3, 120.0, 4500.0)


def lid() -> np.ndarray:
	out = np.zeros(int(1.2 * SR))
	place(out, bandpass(noise(0.3), 700, 3600) * np.linspace(0.1, 1, int(0.3 * SR)) ** 2, 0.0, 0.3)
	place(out, groan(0.3, 210), 0.02, 0.4)
	place(out, ring([410, 780, 1220, 2040], [0.12, 0.09, 0.06, 0.03], [1.0, 0.8, 0.6, 0.4], 0.7), 0.3, 0.6)
	place(out, lowpass(noise(0.35), 900) * np.exp(-secs(int(0.35 * SR)) / 0.1), 0.3, 0.7)
	place(out, ring([560, 1090, 1720], [0.05, 0.04, 0.03], [1.0, 0.6, 0.4], 0.3), 0.62, 0.3)
	return room(out, 0.5, 0.15, 0.25, 120.0, 5000.0)


def bowl(freq: float, decay: float, beat: float = 1.2) -> np.ndarray:
	"""A bronze bowl bell: each mode a pair, a little apart, so it beats."""
	freqs, decays, gains = [], [], []
	for ratio, d, g in ((1.0, 1.0, 1.0), (2.71, 0.55, 0.5), (5.1, 0.28, 0.22), (8.2, 0.12, 0.1)):
		freqs += [freq * ratio, freq * ratio + beat]
		decays += [decay * d] * 2
		gains += [g, g * 0.7]
	out = ring(freqs, decays, gains, decay * 3.2)
	place(out, bandpass(noise(0.05), 300, 1800) * np.exp(-secs(int(0.05 * SR)) / 0.01), 0.0, 0.5)
	return out


def issue() -> np.ndarray:
	out = np.zeros(int(0.8 * SR))
	place(out, thump(0.3, 95, 0.06), 0.0, 1.0)
	place(out, ring([330, 710, 1190], [0.04, 0.03, 0.02], [1.0, 0.6, 0.4], 0.3), 0.0, 0.4)
	place(out, ring([300, 640], [0.03, 0.02], [1.0, 0.5], 0.2), 0.11, 0.25)
	return room(out, 0.4, 0.12, 0.25, 100.0, 3000.0)


def hidden() -> np.ndarray:
	out = np.zeros(int(6.0 * SR))
	place(out, bowl(294.0, 1.6), 0.0, 0.7)
	place(out, bowl(220.0, 1.9, 0.8), 0.7, 0.9)
	return room(out, 1.4, 0.5, 0.35, 120.0, 3500.0)


def temple() -> np.ndarray:
	"""A bonsho hit with a log, some way off."""
	out = np.zeros(int(9.0 * SR))
	place(out, thump(0.6, 60, 0.16), 0.0, 1.0)
	place(out, ring([82, 82.7, 131, 197, 198.1, 263, 351, 447], [3.4, 3.2, 1.8, 1.5, 1.4, 0.8, 0.5, 0.3], [1.0, 0.8, 0.5, 0.55, 0.4, 0.3, 0.2, 0.12], 8.5), 0.0, 0.6)
	return room(out, 2.2, 0.8, 0.5, 60.0, 2200.0)


ONCE = {
	"lever": lever, "tin": tin, "lid": lid, "issue": issue, "hidden": hidden, "closed": temple,
	"found": lambda: room(bowl(392.0, 1.0), 1.0, 0.35, 0.3, 120.0, 4000.0),
}


def main() -> None:
	out = Path(sys.argv[1])
	only = sys.argv[2:]
	out.mkdir(parents=True, exist_ok=True)
	if not only or "room" in only:
		write_loop(out / "room.ogg", ambience(), 0.5)
	for name, make in ONCE.items():
		if not only or name in only:
			write(out / f"{name}.ogg", make())


if __name__ == "__main__":
	main()

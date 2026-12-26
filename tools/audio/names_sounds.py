"""Renders the Hall of Names' sounds to short Ogg files.

    python3 tools/audio/names_sounds.py assets/audio/names

bell: a bronze bowl struck once and left to ring. sticks: the fortune tube
shaken, then one stick sliding out. Needs numpy and ffmpeg.
"""

import sys
from pathlib import Path

import numpy as np

import shop_sounds
from shop_sounds import SR, place, t_of

RNG = np.random.default_rng(4242)


def bell() -> np.ndarray:
	t = t_of(6.0)
	out = np.zeros_like(t)
	# Each partial is a close pair, which is what makes a bowl throb.
	for freq, beat, gain, decay in ((312.0, 0.9, 1.0, 2.6), (861.0, 1.7, 0.55, 1.6), (1630.0, 2.3, 0.28, 0.9), (2570.0, 3.1, 0.14, 0.45)):
		pair = np.sin(2 * np.pi * freq * t) + 0.7 * np.sin(2 * np.pi * (freq + beat) * t)
		out += pair * gain * np.exp(-t / decay)
	knock = RNG.normal(0, 1, len(t)) * np.exp(-t * 350)
	return (out + knock * 0.3) * np.minimum(t / 0.002, 1) * np.minimum((6.0 - t) / 0.5, 1)


def tick(pitch: float) -> np.ndarray:
	t = t_of(0.05)
	return (np.sin(2 * np.pi * pitch * t) + 0.6 * np.sin(2 * np.pi * pitch * 2.63 * t)) * np.exp(-t * 130) + RNG.normal(0, 0.25, len(t)) * np.exp(-t * 500)


def sticks() -> np.ndarray:
	out = np.zeros(int(2.0 * SR))
	for shake in range(6):
		for _ in range(15):
			at = 0.05 + shake * 0.2 + abs(RNG.normal(0, 0.028))
			place(out, tick(RNG.uniform(900, 2300)), at, RNG.uniform(0.15, 0.6))
	for k in range(5):
		place(out, tick(1300 + k * 70), 1.42 + k * 0.05, 0.2 + k * 0.05)
	place(out, tick(1050), 1.74, 0.9)
	return out


def main() -> None:
	out = Path(sys.argv[1])
	shop_sounds.write(out / "bell.ogg", bell())
	shop_sounds.write(out / "sticks.ogg", sticks())


if __name__ == "__main__":
	main()
